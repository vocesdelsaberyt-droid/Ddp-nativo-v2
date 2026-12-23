package com.fuego.launcher.ui.screens

import android.graphics.BitmapFactory
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.ColorMatrixColorFilter
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.view.HapticFeedbackConstants
import com.fuego.launcher.R
import com.fuego.launcher.ui.state.PassDosis
import com.fuego.launcher.ui.state.PassStep
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.Roboto
import com.fuego.launcher.ui.theme.design
import kotlinx.coroutines.delay

/**
 * FUEGO v18.0.0 · EL RITUAL DEL PASE (el flujo que el Redmi no tenía).
 *
 * La verdad del bundle r85 (9e5a232613b6633b.r85.js, componente ab,
 * vista «passes»), extraída byte a byte del canon:
 *
 *   dosis elegida → TRIGGER (.pa-tzone): «¿QUÉ TE TRAJO AQUÍ?» Sora 400
 *     11px ls 4 + las 5 fichas de aj («URGENCIA REAL · ABURRIMIENTO ·
 *     ANSIEDAD · HÁBITO · ALGUIEN MÁS») con pa-row-in .48s escalonado
 *     55ms + «OMITIR» JBM 10 ink3 → breath.
 *   breath (aN, size 186, compact): el Aliento de la casa — anillo SVG
 *     r = n/2−14 con el progreso ember 1,4px girando 15 s lineales, el
 *     disco de la FOTO ANCLA a .667·n (=124px) que INHALA (escala
 *     .74 → 1 en 5 s, ease .5−.5·cos(π·t)) y EXHALA (1 → .74 en 10 s),
 *     la palabra INHALA/EXHALA (JBM… no: Sora 12 · ls 5 · ink2, mt 24
 *     compact) y la frase «…» itálica 11px ink2 .85 (compact: mt 12,
 *     max-w 260). Al respirar los 15 s → onDone (+460 ms del original).
 *   ENTREGA (.pa-entrega, overlay absoluto): el recibo — kicker ember
 *     11 ls 2,5, «N MIN» Sora 200 · 44px · ls −1,5 y el coste con la
 *     llama (12) y «−N». Fade .32s. La casa vuelve sola a los 2,4 s
 *     (la ley r128) y la dosis nace: ConcesionTranquila + la app.
 *
 * CERO RECOMPOSICIÓN POR FRAME: el anillo y la escala del disco leen
 * el Animatable dentro de Canvas/graphicsLayer (redraw directo); la
 * palabra respira con UNA recomposición (el latido de los 5 s).
 */

// ── Los colores propios del ritual (r85.css verbatim) ────────────────────
/** .breath-disc border: #ffb53d38. */
private val DiscBorder = Color(0x38FFB53D)

/** .breath-photo inset ring: #ffb53d1a. */
private val PhotoRing = Color(0x1AFFB53D)

/** #0009 — la sombra del disco. */
private val DiscShadow = Color(0x99000000)

/** #00000061 — el velo interior de la foto. */
private val PhotoVeil = Color(0x61000000)

/** La curva del original: cubic-bezier(.215, .61, .355, 1) — easeOutCubic. */
private val BreathIn = CubicBezierEasing(0.215f, 0.61f, 0.355f, 1f)

/** La respiración del original: .5 − .5·cos(π·t) (el coseno del aliento). */
private fun aliento(t: Float): Float = 0.5f - 0.5f * kotlin.math.cos(Math.PI.toFloat() * t.coerceIn(0f, 1f))

/**
 * EL PASO TRIGGER (.pa-tzone): «¿QUÉ TE TRAJO AQUÍ?» + las 5 fichas del
 * canon aj + OMITIR. Cada ficha nace escalonada 55 ms (pa-row-in .48s).
 */
@Composable
internal fun PaseTriggerZone(
    onTrigger: (String?) -> Unit,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val view = LocalView.current
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier
            .fillMaxWidth()
            .testTag(FuegoTestTags.PA_TRIGGER)
            // .pa-tzone: padding-top 26px · anim pa-phase-in .38s.
            .padding(top = (26f * s).dp),
    ) {
        // .pa-q: Sora 400 · 11px · ls 4 · ink2 · centro.
        Text(
            text = "¿QUÉ TE TRAJO AQUÍ?",
            style = TxPaQ(fp(s)),
            color = FuegoColor.Ink2,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height((18f * s).dp))
        // .pa-triggers: columna con gap 8 · mt 18.
        Column(verticalArrangement = Arrangement.spacedBy((8f * s).dp)) {
            TRIGGERS.forEachIndexed { i, trigger ->
                // .pa-trigger: borde hairline .5 · ls 2 · ink · centro ·
                // padding 13/18 · 11,5px · pa-row-in .48s delay 55ms·i.
                Text(
                    text = trigger,
                    style = TxPaTrigger(fp(s)),
                    color = FuegoColor.Ink,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .entrarEscalonado(delayMs = 55 * i, s = s)
                        .clip(RoundedCornerShape((12f * s).dp))
                        .border(0.5.dp, FuegoColor.Hairline, RoundedCornerShape((12f * s).dp))
                        .clickable(
                            interactionSource = remember { MutableInteractionSource() },
                            indication = null,
                        ) {
                            view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                            onTrigger(trigger)
                        }
                        .padding(horizontal = (18f * s).dp, vertical = (13f * s).dp),
                )
            }
        }
        // .pa-omitir: centro · ls 2 · ink3 · mt 2 · pad 12 · 10px.
        Text(
            text = "OMITIR",
            style = TxPaOmitir(fp(s)),
            color = FuegoColor.Ink3,
            textAlign = TextAlign.Center,
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = (2f * s).dp)
                .clip(RoundedCornerShape((12f * s).dp))
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                ) {
                    view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                    onTrigger(null)
                }
                .padding(vertical = (12f * s).dp),
        )
    }
}

/** aj del bundle r85 — las cinco verdades del porqué. */
internal val TRIGGERS = listOf(
    "URGENCIA REAL",
    "ABURRIMIENTO",
    "ANSIEDAD",
    "HÁBITO",
    "ALGUIEN MÁS",
)

/**
 * EL ALIENTO (aN del bundle, size 186 · compact): foto ancla en disco,
 * anillo de 15 s y la palabra INHALA/EXHALA. La dosis viaja como key
 * desde la hoja: cambiarla reinicia el aliento (la ley del original).
 */
@Composable
internal fun PaseBreath(
    photoPath: String,
    phrase: String,
    s: Float,
    onDone: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val view = LocalView.current
    // v18.0.0-r3 · el contexto sale AQUÍ: dentro del remember no hay
    // contexto composable (el compilador lo rechaza, y tiene razón).
    val ctx = LocalContext.current

    // El latido único de los 15 s (el reloj del aliento).
    val ring = remember { Animatable(0f) }
    // La palabra respira UNA vez (0→INHALA, 5 s→EXHALA).
    var exhala by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        ring.animateTo(1f, tween(15_000, easing = LinearEasing))
        // El original deja el disco pequeño 460 ms antes de llamar onDone.
        delay(460L)
        onDone()
    }
    LaunchedEffect(Unit) {
        delay(5_000L)
        exhala = true
        // La vibración del cambio de fase (el original: [0,45,90,45]).
        view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
    }

    // .breath: columna centrada · padding 30/36/6 · breath-in .56s.
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier
            .fillMaxWidth()
            .testTag(FuegoTestTags.PA_BREATH)
            .entrarAliento(s),
    ) {
        // .breath-stage: 186×186 · centro relativo.
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier.size((186f * s).dp),
        ) {
            // .breath-ring: el fondo hairline + el progreso ember 1,4px.
            Canvas(
                modifier = Modifier
                    .fillMaxSize()
                    .padding((14f * s).dp),
            ) {
                val r = size.minDimension / 2f
                // El círculo base (stroke hairline 1px).
                drawCircle(color = FuegoColor.Hairline, radius = r, style = Stroke(width = 1.dp.toPx()))
                // El progreso: el arco ember que se consume (dasharray
                // 2πr · offset = p·d/15000 · rotate -90).
                drawArc(
                    color = FuegoColor.Ember,
                    startAngle = -90f,
                    sweepAngle = 360f * ring.value,
                    useCenter = false,
                    style = Stroke(width = 1.4.dp.toPx(), cap = androidx.compose.ui.graphics.StrokeCap.Round),
                )
            }
            // .breath-disc: .667·186 = 124px · borde #ffb53d38 · circle ·
            // sombra 0 18 54 #0009 · la escala del aliento SIN recomponer.
            Box(
                modifier = Modifier
                    .size((124f * s).dp)
                    .graphicsLayer {
                        val t = ring.value * 15f
                        scaleX = if (t < 5f) 0.74f + 0.26f * aliento(t / 5f)
                        else 1f - 0.26f * aliento((t - 5f) / 10f)
                        scaleY = scaleX
                    }
                    .shadow(elevation = 18.dp, shape = CircleShape, ambientColor = DiscShadow, spotColor = DiscShadow)
                    .clip(CircleShape)
                    .border(1.dp, DiscBorder, CircleShape)
                    .background(FuegoColor.Surface),
            ) {
                // .breath-photo: la foto cubre, gris + contraste + sombra.
                val bitmap = remember(photoPath) {
                    val raw = photoPath.takeIf { it.isNotBlank() }
                        ?.let { runCatching { BitmapFactory.decodeFile(it) }.getOrNull() }
                        ?: BitmapFactory.decodeResource(
                            ctx.resources,
                            R.drawable.fuego_anchor_leon,
                        )
                    raw?.asImageBitmap()
                }
                if (bitmap != null) {
                    Image(
                        bitmap = bitmap,
                        contentDescription = null,
                        contentScale = ContentScale.Crop,
                        colorFilter = ColorMatrixColorFilter(fotoDelAliento()),
                        modifier = Modifier.fillMaxSize(),
                    )
                }
                // El velo interior del original (inset 0 0 46px #00000061).
                Box(
                    Modifier
                        .fillMaxSize()
                        .background(
                            Brush.radialGradient(colors = listOf(Color.Transparent, PhotoVeil)),
                        ),
                )
                // El aro interior #ffb53d1a (inset ring).
                Box(
                    Modifier
                        .fillMaxSize()
                        .border(1.dp, PhotoRing, CircleShape),
                )
            }
        }
        // .breath-word: INHALA/EXHALA · Sora 12 · ls 5 · ink2 · mt 24.
        Text(
            text = if (exhala) "EXHALA" else "INHALA",
            style = TxBreathWord(fp(s)),
            color = FuegoColor.Ink2,
            modifier = Modifier.padding(top = (24f * s).dp),
        )
        // .breath-phrase (compact): «frase» · italic 11 · ink2 .85 · mt 12.
        Text(
            text = "«${phrase.ifBlank { "NO APAGARÉ MI FUEGO INTERIOR" }}»",
            style = TxBreathPhrase(fp(s)),
            color = FuegoColor.Ink2,
            textAlign = TextAlign.Center,
            modifier = Modifier
                .alpha(0.85f)
                .padding(top = (12f * s).dp)
                .width((260f * s).dp),
        )
    }
}

/**
 * EL RECIBO (.pa-entrega): overlay a sangre con fade .32s — kicker ember
 * («LA APP» de verdad, la ley r128), «N MIN» 44px w200 y el coste con
 * su llama. La casa vuelve sola 2,4 s después (el ViewModel manda).
 */
@Composable
internal fun PaseEntrega(
    appLabel: String,
    dosis: PassDosis,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val fade = remember { Animatable(0f) }
    LaunchedEffect(Unit) { fade.animateTo(1f, tween(320, easing = BreathIn)) }
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = modifier
            .fillMaxSize()
            .testTag(FuegoTestTags.PA_ENTREGA)
            .graphicsLayer { alpha = fade.value }
            .background(FuegoColor.Bg)
            .padding(horizontal = (30f * s).dp),
    ) {
        // .pa-entrega-kicker: ember · 11px · ls 2,5.
        Text(
            text = appLabel.uppercase(),
            style = TxEntregaKicker(fp(s)),
            color = FuegoColor.Ember,
        )
        Spacer(Modifier.height((16f * s).dp))
        // .pa-entrega-mins: Sora 200 · 44px · ls −1,5 · lh 1 · ink.
        Text(
            text = "${dosis.mins} MIN",
            style = TxEntregaMins(fp(s)),
            color = FuegoColor.Ink,
        )
        Spacer(Modifier.height((6f * s).dp))
        // .pa-entrega-cost: la llama (12) + «−N» · gap 6 · ink2.
        Row {
            Canvas(modifier = Modifier.size((12f * s).dp)) { drawLlamaRecibo(this) }
            Spacer(Modifier.width((6f * s).dp))
            Text(
                text = "−${dosis.cost}",
                style = TxEntregaCost(fp(s)),
                color = FuegoColor.Ink2,
            )
        }
    }
}

// ── La foto del aliento: grayscale() contrast(1.06) brightness(.86) ──────
private fun fotoDelAliento(): ColorMatrix {
    // grayscale (luminancia CSS) → contrast(1,06) → brightness(.86), todo en
    // UNA matriz manual (ColorMatrix de Compose no conoce postConcat):
    //   fila = coef · c · b ; offset = (0,5 − 0,5·c) · b
    val c = 1.06f
    val b = 0.86f
    val k = c * b
    val off = (0.5f - 0.5f * c) * b
    return ColorMatrix(
        floatArrayOf(
            0.213f * k, 0.715f * k, 0.072f * k, 0f, off,
            0.213f * k, 0.715f * k, 0.072f * k, 0f, off,
            0.213f * k, 0.715f * k, 0.072f * k, 0f, off,
            0f, 0f, 0f, 1f, 0f,
        ),
    )
}

/** La entrada escalonada de las fichas (pa-row-in .48s both, delay 55ms). */
private fun Modifier.entrarEscalonado(delayMs: Int, s: Float): Modifier = composed {
    val n = remember(delayMs) { Animatable(0f) }
    LaunchedEffect(delayMs) {
        delay(delayMs.toLong())
        n.animateTo(1f, tween(480, easing = BreathIn))
    }
    graphicsLayer {
        alpha = n.value
        translationY = (1f - n.value) * (10f * s)
    }
}

/** La entrada del aliento (breath-in .56s cubic-bezier(.215,.61,.355,1)). */
private fun Modifier.entrarAliento(s: Float): Modifier = composed {
    val n = remember { Animatable(0f) }
    LaunchedEffect(Unit) { n.animateTo(1f, tween(560, easing = BreathIn)) }
    graphicsLayer {
        alpha = n.value
        translationY = (1f - n.value) * (12f * s)
    }
}

// ── Los estilos del ritual (la ley de tinta r12: Roboto clásico + la caja
// de línea del CSS; el fp real de la hoja viste cada talla) ────────────────

/** .pa-q: Roboto 400 · 11 · ls 4. */
private fun TxPaQ(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (11f * s).sp,
    lineHeight = (15.1f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = (4f * s).sp,
)

/** .pa-trigger: Roboto 400 · 11,5 · ls 2. */
private fun TxPaTrigger(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (11.5f * s).sp,
    lineHeight = (15.8f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = (2f * s).sp,
)

/** .pa-omitir (y la ley del aliento nuevo): Roboto 400 · 10 · ls 2. */
internal fun TxPaOmitir(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (10f * s).sp,
    lineHeight = (13.8f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = (2f * s).sp,
)

/** .breath-word: Roboto 400 · 12 · ls 5. */
private fun TxBreathWord(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (12f * s).sp,
    lineHeight = (16.6f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = (5f * s).sp,
)

/** .breath-phrase (compact): Roboto 400 · 11 · italic · lh 1,6. */
private fun TxBreathPhrase(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (11f * s).sp,
    lineHeight = (17.6f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    fontStyle = FontStyle.Italic,
)

/** .pa-entrega-kicker: Roboto 400 · 11 · ls 2,5. */
private fun TxEntregaKicker(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (11f * s).sp,
    lineHeight = (15.1f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = (2.5f * s).sp,
)

/** .pa-entrega-mins: Roboto 200 · 44 · ls −1,5 · lh 1. */
private fun TxEntregaMins(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W200,
    fontSize = (44f * s).sp,
    lineHeight = (44f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = (-1.5f * s).sp,
)

/** .pa-entrega-cost: JBM 400 · 11. */
private fun TxEntregaCost(s: Float) = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = (11f * s).sp,
    lineHeight = (15.1f * s).sp,
    lineHeightStyle = CajaLineaRitual,
    letterSpacing = 0.sp,
)

/** La caja de línea del CSS (Center + Trim), la misma ley de la hoja r12. */
private val CajaLineaRitual = LineHeightStyle(
    alignment = LineHeightStyle.Alignment.Center,
    trim = LineHeightStyle.Trim.None,
)

/** La llama del recibo (.fl-vida 12 de r103) — el goteo del precio de verdad. */
internal fun drawLlamaRecibo(scope: DrawScope) {
    val w = scope.size.width
    val h = scope.size.height
    scope.drawOval(
        brush = Brush.radialGradient(
            colors = listOf(Color(0xFFFF8A1F), Color(0xFFC24E00)),
            center = Offset(w * 0.5f, h * 0.38f),
            radius = w * 0.55f,
        ),
        topLeft = Offset(w * 0.08f, h * 0.04f),
        size = Size(w * 0.84f, h * 0.62f),
    )
    scope.drawOval(
        brush = Brush.radialGradient(
            colors = listOf(Color(0xFFFFE0A3), Color(0xFFFFB53D00)),
            center = Offset(w * 0.5f, h * 0.40f),
            radius = w * 0.30f,
        ),
        topLeft = Offset(w * 0.28f, h * 0.22f),
        size = Size(w * 0.44f, h * 0.34f),
    )
    scope.drawRoundRect(
        color = Color(0xFF3A2A12),
        topLeft = Offset(w * 0.30f, h * 0.86f),
        size = Size(w * 0.40f, h * 0.10f),
        cornerRadius = CornerRadius(w * 0.06f, w * 0.06f),
    )
}
