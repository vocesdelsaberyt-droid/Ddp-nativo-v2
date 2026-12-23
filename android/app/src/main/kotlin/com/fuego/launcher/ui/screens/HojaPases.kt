package com.fuego.launcher.ui.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.view.HapticFeedbackConstants
import com.fuego.launcher.ui.components.FuegoFlame
import com.fuego.launcher.ui.state.DrawerApp
import com.fuego.launcher.ui.state.FireCounterState
import com.fuego.launcher.ui.state.HomeUiEvent
import com.fuego.launcher.ui.state.PassDosis
import com.fuego.launcher.ui.state.PassStep
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.Roboto
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch

/**
 * FUEGO · LA HOJA DE PASES DEL WEB85, PÍXEL A PÍXEL (v17.9.13 · el defecto ⑤
 * del Redmi, segunda cura: la de la v17.9.12 no era la hoja del original).
 *
 * LA VERDAD: Playwright/Chromium @360×800 DPR3 abrió LA hoja real del web85
 * (r103 «EL PRECIO DE VERDAD» + r128 «EL CIERRE DEL PASE») y midió cada nodo:
 * work-analysis/hoja_pases/passes_boxes.json + 51d033…r85.css + r103.css.
 * Cada caja de esta hoja es ese getBoundingClientRect() (los valores de 360;
 * la hoja escala por s = ancho/360):
 *
 *   .passes-inner    pad 27,5/23,8 (30·0,916) · x=27,5 · w=305,1
 *   .pa-head         y=58,6 · h=41,3 · borde #EDEDED33 1px al pie
 *     PASES          Roboto 600 11 · ls 2 · y=63,9 (5,3 del head)
 *     · 5 AL DÍA     JBM 400 10,5 · ls 1,5 · x=74
 *     5 tokens       25,6 · gap 10,1 · right-aligned · y=58,6
 *   .pa-app          y=120,0 · Roboto 400 12,5 · ls 3,5 · #FFB53D · x=29,3
 *   .pass-opt ×4     y=151,9/223,4/295,0/366,6 · h=60,6 · radius 14
 *                    bg #161616 · borde #1F1F1F 1px · pad 17/20
 *       .mins        Roboto 400 16 · ls −0,1 · y=+19,3
 *       .cur          llama 27,5×38,5 a y=+5,5 · coste JBM 11 a y=+22,7
 *   .r103-oro        y=438,2 · h=51,7 · radius 13 · oro 5% · borde oro 36%
 *                    medalla 16,5 · TU MEDIDA Sora 600 11,5 · sub JBM 7
 *                    píldora JBM 6,5 · chevron Roboto 300 16
 *   .passes-mirror   y=504,5 · Roboto 400 12 italic · #8A8A8A · centrado
 *   .passes-cancel   y=533,1 · h=37,1 · Roboto 400 11 · ls 2 · #4A4A4A
 *
 * EL MOTOR DE LA LLAMA: la llama de cada dosis es EL MISMO flama.js de la home
 * (FuegoFlame, puerto verbatim), al nivel exacto que le quedaría al usuario
 * tras pagar: (fuego − coste)/100 — la dosis grande se ve cara porque su llama
 * se ve pequeña (la ley r103).
 *
 * LAS DOSIS VIVEN: 2/5/10/15 min disparan la concesión TRANQUILA (el bolsillo
 * honesto, las alarmas y la contabilidad diferida), la hoja muere y la app
 * enemiga nace. CANCELAR cierra. TU MEDIDA es la promesa «PRÓXIMAMENTE».
 */
/**
 * v18.0.0 · LA LEY DEL BOLSILLO, VERBATIM DEL CANON: el bundle r85 renderiza
 * «· passesTotal AL DÍA» con `passesTotal:3` («PASES · 3 AL DÍA» — el
 * comentario del propio chunk lo certifica). El «5» de la v17.9.13 pisaba
 * esa ley — el defecto ① del Redmi v18. La cabecera y los tokens beben de
 * esta constante.
 */
internal const val PASES_AL_DIA = 3

@Composable
fun HojaPases(
    app: DrawerApp,
    fire: FireCounterState,
    phrase: String,
    // v18.0.0 · EL RITUAL DEL PASE: la foto ancla del aliento y la fase
    // viva (Idle → Trigger → Breath → Entrega) con su dosis elegida.
    photoPath: String,
    passStep: PassStep,
    passDosis: PassDosis?,
    // v17.9.14 (ajuste 5) · EL FUEGO REAL del recibo, congelado en el
    // estado al nacer la entrega (ej. 45 → 25 tras pagar la dosis).
    fuegoAntes: Int,
    fuegoDespues: Int,
    onEvent: (HomeUiEvent) -> Unit,
    modifier: Modifier = Modifier,
) {
    val view = LocalView.current
    val haptic = LocalHapticFeedback.current
    val total = PASES_AL_DIA
    val vivos = fire.passesAvailable.coerceIn(0, total)
    val fireLevel = fire.value.coerceIn(0, fire.cap.coerceAtLeast(1)) / 100f
    // v18.0.0 · ¿el ritual respira? (el CANCELAR y el espejo cambian de ley)
    val enRitual = passStep != PassStep.Idle

    // v17.9.13 · LA ESCALA DE LA HOJA: el lienzo del web85 es 360 de ancho
    // (los valores medidos), y escala por el ancho del cristal — jamás un dp
    // suelto. La fuente del sistema no la deforma (como la casa).
    BoxWithConstraints(
        modifier = modifier
            .fillMaxSize()
            .background(PasesBg)
            .testTag(FuegoTestTags.HOJA_PASES),
    ) {
        val s = (maxWidth / 360.dp).coerceAtLeast(0.5f)
        val side = (27.5f * s).dp
        // El aire del original: 31,1 (su barra de estado) + 27,5 (el pad del
        // .passes-inner) — la MISMA geometría del DOM, sin depender del inset
        // del fabricante. La barra real del Redmi (~32dp) vive por debajo de
        // los 63,9 a los que esta hoja nace: el contenido jamás se solapa.
        val topPad = 31.1.dp + (27.5f * s).dp

        // La entrada de las filas (.pass-opt animation pa-row-in: 0,48 s,
        // cubic-bezier(.215,.61,.355,1), translateY 10→0 + opacity 0→1).
        val alphaFila = remember { Animatable(0f) }
        val subeFila = remember { Animatable(10f) }
        androidx.compose.runtime.LaunchedEffect(Unit) {
            kotlinx.coroutines.coroutineScope {
                launch {
                    alphaFila.animateTo(
                        1f,
                        tween(480, easing = CubicBezierEasing(0.215f, 0.61f, 0.355f, 1f)),
                    )
                }
                launch {
                    subeFila.animateTo(
                        0f,
                        tween(480, easing = CubicBezierEasing(0.215f, 0.61f, 0.355f, 1f)),
                    )
                }
            }
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(
                    top = topPad,
                    start = side,
                    end = side,
                    bottom = (26f * s).dp,
                ),
        ) {
            HojaHead(total = total, vivos = vivos, s = s)
            Spacer(Modifier.height((20.1f * s).dp))

            // ── .pa-app «EL PASE» ────────────────────────────────────────────
            Text(
                text = "EL PASE",
                style = TxPaApp(fp(s)),
                color = FuegoColor.Ember,
                modifier = Modifier
                    .padding(start = (1.8f * s).dp)
                    .testTag(FuegoTestTags.HOJA_PASES_APP),
            )
            Spacer(Modifier.height((14.7f * s).dp))

            // ── LAS CUATRO DOSIS (.pass-opt) ──────────────────────────────────
            val dosis = listOf(2 to 2, 5 to 5, 10 to 12, 15 to 20)
            dosis.forEachIndexed { i, (min, coste) ->
                DosisPase(
                    minutos = min,
                    coste = coste,
                    s = s,
                    first = i == 0,
                    evolution = fireLevel - coste / 100f,
                    alpha = alphaFila,
                    sube = subeFila,
                ) {
                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                    view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                    // v18.0.0 · el toque YA NO concede: abre el RITUAL del
                    // original (trigger → breath → entrega). Cambiar de dosis
                    // durante el aliento la reinicia («EL ALIENTO NACE DE NUEVO»).
                    onEvent(HomeUiEvent.PassDoseChosen(app, PassDosis(min, coste)))
                }
            }

            Spacer(Modifier.height((11f * s).dp))
            OroRow(s = s, alpha = alphaFila, sube = subeFila)

            // ── v18.0.0 · EL RITUAL (.pa-ritual, bajo las dosis) ────────────
            // dosis → breath (foto ancla + aliento 15 s) → ENTREGA (el recibo
            // con el FUEGO REAL 45→25 animado).
            // v17.9.14 (ajuste ③): el TRIGGER («¿QUÉ TE TRAJO AQUÍ?») solo
            // respira si el ajuste pedirMotivoEnPase lo manda — por defecto
            // la dosis cae DIRECTO al aliento (ley askTrigger:!1 del canon).
            // v17.9.14 (ajuste ④): la frase «TOCA OTRA DOSIS PARA CAMBIARLA ·
            // EL ALIENTO NACE DE NUEVO» (el .pa-switch-law del bundle,
            // offset 172479) MUERE por mandato del Director — override
            // deliberado del canon, aquí quedó escrito.
            if (passStep == PassStep.Trigger || passStep == PassStep.Breath) {
                Spacer(Modifier.height((14f * s).dp))
                if (passStep == PassStep.Trigger) {
                    PaseTriggerZone(
                        onTrigger = { onEvent(HomeUiEvent.PassTriggerChosen(it)) },
                        s = s,
                    )
                }
                if (passStep == PassStep.Breath && passDosis != null) {
                    // LA KEY DE LA DOSIS: cambiarla reinicia el aliento.
                    key(passDosis.mins) {
                        PaseBreath(
                            photoPath = photoPath,
                            phrase = phrase,
                            s = s,
                            onDone = { onEvent(HomeUiEvent.PassBreathDone) },
                        )
                    }
                }
            }

            // ── .passes-mirror: LA FRASE DE LA CASA (solo en reposo) ─────────
            if (!enRitual) {
                Text(
                    text = phrase.ifBlank { "NO APAGARÉ MI FUEGO INTERIOR" },
                    style = TxMirror(s),
                    color = FuegoColor.Ink2,
                    textAlign = TextAlign.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = (14.6f * s).dp)
                        .testTag(FuegoTestTags.HOJA_PASES_MIRROR),
                )
                Spacer(Modifier.height((11f * s).dp))
            }

            // ── .passes-cancel ────────────────────────────────────────────────
            Text(
                text = "CANCELAR",
                style = TxCancel(fp(s)),
                color = FuegoColor.Ink3,
                textAlign = TextAlign.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape((12f * s).dp))
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                    ) {
                        view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                        // v18.0.0 · en ritual, CANCELAR muere con «PASE SIN
                        // GASTAR» (el bolsillo jamás se toca); en reposo, la
                        // hoja entera se cierra.
                        if (enRitual) onEvent(HomeUiEvent.PassRitualCancel)
                        else onEvent(HomeUiEvent.ClosePassesSheet)
                    }
                    .testTag(FuegoTestTags.HOJA_PASES_CANCELAR)
                    .padding(vertical = (12f * s).dp),
            )
        }

        // ── v18.0.0 · LA ENTREGA (.pa-entrega, overlay absoluto) ────────────
        if (passStep == PassStep.Entrega && passDosis != null) {
            // v17.9.14 (ajuste 5): el recibo respira el FUEGO REAL (antes →
            // después del gasto) y su animación manda la concesión al final.
            PaseEntrega(
                appLabel = app.label,
                dosis = passDosis,
                fuegoAntes = fuegoAntes.coerceAtLeast(0),
                fuegoDespues = fuegoDespues.coerceAtLeast(0),
                s = s,
                onAnimacionCompleta = { onEvent(HomeUiEvent.PassEntregaDone) },
                modifier = Modifier.fillMaxSize(),
            )
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// .pa-head — PASES · 3 AL DÍA · LOS TRES TOKENES (passesTotal:3 del canon)
// ═══════════════════════════════════════════════════════════════════════════

/** La cabecera: 41,3 de alto, los tokens arriba y el borde al pie. */
@Composable
private fun HojaHead(total: Int, vivos: Int, s: Float) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height((41.3f * s).dp),
    ) {
        Text(
            text = "PASES",
            style = TxPaKicker(fp(s)),
            color = FuegoColor.Ink,
            modifier = Modifier.offset(x = 0.dp, y = (5.3f * s).dp),
        )
        Text(
            text = "· $PASES_AL_DIA AL DÍA",
            style = TxPaRule(fp(s)),
            color = FuegoColor.Ink2,
            modifier = Modifier.offset(x = (46.5f * s).dp, y = (5.6f * s).dp),
        )
        // Los tokens viven a la derecha, en el aire del head: los GASTADOS a
        // la izquierda (el original los pinta primero), los vivos al final.
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.align(Alignment.TopEnd),
        ) {
            val gastados = total - vivos
            repeat(total) { i ->
                if (i > 0) Spacer(Modifier.width((10.1f * s).dp))
                TokenPase(vivo = i >= gastados, s = s)
            }
        }
        Box(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .height(1.dp)
                .background(HairlinePases),
        )
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// .pass-opt — UNA DOSIS: la caja exacta, la llama que se paga y su precio
// ═══════════════════════════════════════════════════════════════════════════

/**
 * La tarjeta: 60,6 de alto, superficie #161616, borde #1F1F1F 1px, radius 14.
 * La caja interna mide 24,4 (60,6 − 34 de pad − 2 de borde): la etiqueta
 * (22) queda a 19,3 del techo, la llama nace a 5,5 y el coste a 22,7 —
 * las coordenadas medidas del DOM, sin un dp inventado.
 */
@Composable
private fun DosisPase(
    minutos: Int,
    coste: Int,
    s: Float,
    first: Boolean,
    evolution: Float,
    alpha: Animatable<Float, *>,
    sube: Animatable<Float, *>,
    onDosis: () -> Unit,
) {
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val escala by animateFloatAsState(
        targetValue = if (pressed) 0.985f else 1f,
        animationSpec = tween(120),
        label = "dosis-press",
    )
    val shape = RoundedCornerShape((14f * s).dp)
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = if (first) 0.dp else (11f * s).dp)
            .graphicsLayer {
                this.alpha = alpha.value
                translationY = sube.value * s
                scaleX = escala
                scaleY = escala
            }
            .height((60.6f * s).dp)
            .clip(shape)
            .background(FuegoColor.Surface)
            .border(1.dp, FuegoColor.Hairline, shape)
            .clickable(
                interactionSource = interaction,
                indication = null,
                onClick = onDosis,
            )
            .testTag(FuegoTestTags.HOJA_PASES_DOSIS),
    ) {
        // .mins: Roboto 400 16 · ls −0,1 · a 19,3 del techo (y 46,8 del cajón).
        Text(
            text = "$minutos MIN",
            style = TxMins(fp(s)),
            color = FuegoColor.Ink,
            modifier = Modifier.offset(x = (19.3f * s).dp, y = (19.3f * s).dp),
        )
        // La llama que se paga: el MISMO motor de la home (flama.js), 27,5×38,5,
        // a 5,5 del techo y 31,3 del borde derecho (canvas del original).
        FuegoFlame(
            evolution = evolution.coerceIn(0f, 1f),
            seed = 7,
            // v17.9.13 · ESTÁTICA: cuatro latidos de 120 fps sobre SwiftShader
            // mataban el GPU del emulador del CI. La forma y el color del canon
            // viven en un frame fijo; el latido queda para la llama de la home.
            animated = false,
            modifier = Modifier
                .align(Alignment.TopEnd)
                .offset(x = (-31.3f * s).dp, y = (5.5f * s).dp)
                .size(width = (27.5f * s).dp, height = (38.5f * s).dp),
        )
        // El coste (JBM 11, #8A8A8A) a 22,7 del techo y 19,4 del borde.
        Text(
            text = "−$coste",
            style = TxCost(fp(s)),
            color = FuegoColor.Ink2,
            modifier = Modifier
                .align(Alignment.TopEnd)
                .offset(x = (-19.4f * s).dp, y = (22.7f * s).dp),
        )
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// .pa-token — LA MONEDA DE FUEGO (viva o gastada), con su resuello
// ═══════════════════════════════════════════════════════════════════════════

/** 25,6: el vivo (radial de oro + brillo + sombras) y el gastado (brasa). */
@Composable
private fun TokenPase(vivo: Boolean, s: Float) {
    val breath = rememberInfiniteTransition(label = "token-glow")
    val glow by breath.animateFloat(
        initialValue = 0.45f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(1700, easing = CubicBezierEasing(0.42f, 0f, 0.58f, 1f)),
            repeatMode = RepeatMode.Reverse,
        ),
        label = "token-glow-alpha",
    )
    Box(
        modifier = Modifier
            .size((25.6f * s).dp)
            .testTag(
                if (vivo) FuegoTestTags.HOJA_PASES_TOKEN_VIVO
                else FuegoTestTags.HOJA_PASES_TOKEN_GASTADO
            ),
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val r = size.minDimension / 2f
            if (vivo) {
                // .pa-token.live:before — el halo que respira (radial inset −7).
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(
                            Color(0x61FFB53D).copy(alpha = 0.38f * glow),
                            Color.Transparent,
                        ),
                        center = Offset(size.width * 0.5f, size.height * 0.5f),
                        radius = r * 1.55f,
                    ),
                    radius = r * 1.55f,
                )
                // el cuerpo: radial(circle at 38% 30%, #ffe0a3, #ffb53d 48%, #c97f16)
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0xFFFFE0A3), Color(0xFFFFB53D), Color(0xFFC97F16)),
                        center = Offset(size.width * 0.38f, size.height * 0.30f),
                        radius = r * 1.35f,
                    ),
                    radius = r,
                )
                // inset 0 2px 4px #fff0d280 — el brillo superior
                drawOval(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0x80FFF0D2), Color.Transparent),
                        center = Offset(size.width * 0.42f, size.height * 0.22f),
                        radius = r * 0.75f,
                    ),
                    topLeft = Offset(size.width * 0.16f, size.height * 0.04f),
                    size = Size(size.width * 0.68f, size.height * 0.42f),
                )
                // inset 0 -5px 9px #60300073 — la sombra del pie
                drawOval(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0x73603000), Color.Transparent),
                        center = Offset(size.width * 0.5f, size.height * 0.92f),
                        radius = r * 0.95f,
                    ),
                    topLeft = Offset(size.width * 0.06f, size.height * 0.58f),
                    size = Size(size.width * 0.88f, size.height * 0.42f),
                )
                // :after — la lágrima de luz 7×5, blur 1,5, rotate −18°
                drawOval(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0xD9FFF8E6), Color.Transparent),
                        center = Offset(size.width * 0.26f, size.height * 0.22f),
                        radius = size.width * 0.18f,
                    ),
                    topLeft = Offset(size.width * 0.22f, size.height * 0.16f),
                    size = Size(size.width * 0.28f, size.height * 0.22f),
                )
            } else {
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0xFF4A3315), Color(0xFF2E1F0C), Color(0xFF191106)),
                        center = Offset(size.width * 0.40f, size.height * 0.32f),
                        radius = r * 1.35f,
                    ),
                    radius = r,
                )
                // borde 1px #ffb53d29
                drawCircle(
                    color = Color(0x29FFB53D),
                    radius = r - 0.5f,
                    style = androidx.compose.ui.graphics.drawscope.Stroke(width = 1.dp.toPx()),
                )
                // inset 0 2px 6px #0000008c — el pie apagado
                drawOval(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0x8C000000), Color.Transparent),
                        center = Offset(size.width * 0.5f, size.height * 0.96f),
                        radius = r * 0.95f,
                    ),
                    topLeft = Offset(size.width * 0.05f, size.height * 0.55f),
                    size = Size(size.width * 0.90f, size.height * 0.45f),
                )
            }
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// .r103-oro — TU MEDIDA: la fila del oro con su medalla y su píldora
// ═══════════════════════════════════════════════════════════════════════════

@Composable
private fun OroRow(s: Float, alpha: Animatable<Float, *>, sube: Animatable<Float, *>) {
    val view = LocalView.current
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val escala by animateFloatAsState(
        targetValue = if (pressed) 0.985f else 1f,
        animationSpec = tween(120),
        label = "oro-press",
    )
    val breath = rememberInfiniteTransition(label = "oro-breath")
    val aliento by breath.animateFloat(
        initialValue = 0.45f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(1700, easing = CubicBezierEasing(0.42f, 0f, 0.58f, 1f)),
            repeatMode = RepeatMode.Reverse,
        ),
        label = "oro-breath-alpha",
    )
    // .r103-oro-pill:after — el brillo que barre (−60% → 120% entre 55% y 80%)
    val brilloT = rememberInfiniteTransition(label = "oro-brillo")
    val brillo by brilloT.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            tween(3400, easing = androidx.compose.animation.core.LinearEasing),
        ),
        label = "oro-brillo-t",
    )
    val shape = RoundedCornerShape((11.9f * s).dp)
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .graphicsLayer {
                this.alpha = alpha.value
                translationY = sube.value * s
                scaleX = escala
                scaleY = escala
            }
            .height((51.7f * s).dp)
            .clip(shape)
            .background(Gold.copy(alpha = 0.05f))
            .border(1.dp, Gold.copy(alpha = 0.36f), shape)
            .clickable(
                interactionSource = interaction,
                indication = null,
            ) {
                // La medida propia aún no respira: la píldora lo dice.
                view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
            }
            .drawWithContent {
                drawContent()
                // .r103-oro:after — el aliento radial de oro (75% 130% a 50% −30%)
                drawRect(
                    brush = Brush.radialGradient(
                        colors = listOf(
                            Gold.copy(alpha = 0.16f * aliento),
                            Color.Transparent,
                        ),
                        center = Offset(size.width * 0.5f, -size.height * 0.30f),
                        radius = maxOf(size.width * 0.75f, size.height * 1.3f),
                    ),
                )
            }
            .testTag(FuegoTestTags.HOJA_PASES_ORO)
            .padding(horizontal = (13f * s).dp, vertical = (12f * s).dp),
    ) {
        // .r103-oro-med: la medalla exacta del r103 (el SVG de la casa).
        Box(
            modifier = Modifier
                .size((16.5f * s).dp)
                .graphicsLayer { this.alpha = aliento }
                .drawBehind {
                    // filter: drop-shadow(0 0 6px rgba(255,209,102,.45))
                    drawIntoCanvas { canvas ->
                        val paint = android.graphics.Paint(
                            android.graphics.Paint.ANTI_ALIAS_FLAG,
                        ).apply {
                            color = 0x73FFD166
                            maskFilter = android.graphics.BlurMaskFilter(
                                (6f * s).dp.toPx(),
                                android.graphics.BlurMaskFilter.Blur.NORMAL,
                            )
                        }
                        canvas.nativeCanvas.drawCircle(
                            size.width / 2f, size.height / 2f,
                            size.minDimension * 0.42f, paint,
                        )
                    }
                },
        ) {
            Image(
                imageVector = remember { medallaR103() },
                contentDescription = "medalla de la medida",
                colorFilter = ColorFilter.tint(Gold),
                modifier = Modifier.fillMaxSize(),
            )
        }
        Spacer(Modifier.width((10.08f * s).dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = "TU MEDIDA",
                style = TxOroTitle(fp(s)),
                color = FuegoColor.Pearl,
            )
            Spacer(Modifier.height((2.5f * s).dp))
            Text(
                text = "de 1 a 30 min · al precio justo de tu fuego",
                style = TxOroSub(fp(s)),
                color = FuegoColor.Ink2,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        Spacer(Modifier.width((10.08f * s).dp))
        // .r103-oro-pill: «PRÓXIMAMENTE» con su brillo que barre cada 3,4 s.
        // v17.9.13-r12 · LA CAJA EXACTA DEL DOM: 74,91 × 17,33 (rect de la
        // píldora) — la caja ya no depende de la métrica de la fuente; el
        // texto respira centrado dentro (el banco la mide por su testTag).
        Box(
            modifier = Modifier
                .width((74.91f * s).dp)
                .height((17.33f * s).dp)
                .testTag(FuegoTestTags.HOJA_PASES_PILL)
                .clip(RoundedCornerShape(99.dp))
                .background(Gold.copy(alpha = 0.13f))
                .border(1.dp, Gold.copy(alpha = 0.42f), RoundedCornerShape(99.dp))
                .drawWithContent {
                    drawContent()
                    // el barrido: −60% → 120% entre el 55% y el 80% del ciclo
                    val t = brillo
                    val x = when {
                        t < 0.55f -> -0.6f
                        t < 0.80f -> -0.6f + (t - 0.55f) / 0.25f * 1.8f
                        else -> 1.2f - (t - 0.80f) / 0.20f * 1.8f
                    }
                    drawRect(
                        brush = Brush.horizontalGradient(
                            colors = listOf(
                                Color.Transparent,
                                Color(0x59FFECB4),
                                Color.Transparent,
                            ),
                            startX = size.width * (x - 0.45f),
                            endX = size.width * (x + 0.45f),
                        ),
                    )
                }
                .padding(horizontal = (7f * s).dp, vertical = (3.5f * s).dp),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = "PRÓXIMAMENTE",
                style = TxPill(fp(s)),
                color = Gold,
            )
        }
        Spacer(Modifier.width((10.08f * s).dp))
        // .r103-oro-go «›»: la caja del DOM mide 4dp de ancho (el trazo del
        // glifo); el Text respira centrado en ella y su tinta sangra al aire
        // del padding, como el inline span del original.
        Box(
            modifier = Modifier.width((4f * s).dp),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = "›",
                style = TxOroGo(fp(s)),
                color = Gold.copy(alpha = 0.75f),
            )
        }
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// LOS ESTILOS (px CSS del web85, escalados por s)
// ═══════════════════════════════════════════════════════════════════════════

/**
 * v17.9.13-r12 · EL --fp-s DE LA HOJA (la cura de la tinta grande): el web85
 * vive en un lienzo de 393px de ancho escalado por transform a 360
 * (--fp-s = 360/393 = 0,916) — las CAJAS del DOM ya viajan escaladas (los
 * rects de Playwright) y aquí viven con s; pero el getComputedStyle de las
 * FUENTES reporta el px ANTES de la escala (11,5px), y pintar 11,5sp
 * directamente daba una hoja ~9% más grande que el original (medido en el
 * CI: «TU MEDIDA» 234px de tinta contra 210 del web85 · el sub de TU MEDIDA
 * trunca en «jus…» donde el web85 trunca en «justo…» · «PASES» 120 contra
 * 108). La tinta manda por fp = s · 360/393 — la MISMA ley de la casa
 * (HomeMetrics.homeTextScale). El espejo .passes-mirror se queda con s:
 * su cursiva verdadera ya casa 1:1 con la oblicua sintética del Chromium
 * (902 contra 883px, Δ2%) — escalarla la dejaba 6,5% corta.
 */
internal fun fp(s: Float): Float = s * HomeMetrics.DESIGN_W / HomeMetrics.WEB85_W

/** .pa-head .t «PASES»: Roboto 600 · 11px · ls 2. */
private fun TxPaKicker(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W600,
    fontSize = (11f * s).sp,
    lineHeight = (15.1f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (2f * s).sp,
)

/** .pa-rule «· 5 AL DÍA»: JBM 400 · 10,5 · ls 1,5. */
private fun TxPaRule(s: Float) = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = (10.5f * s).sp,
    lineHeight = (14.4f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (1.5f * s).sp,
)

/** .pa-app «EL PASE»: Roboto 400 · 12,5 · ls 3,5. */
private fun TxPaApp(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (12.5f * s).sp,
    lineHeight = (17.2f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (3.5f * s).sp,
)

/** .pass-opt .mins: Roboto 400 · 16 · ls −0,1. */
private fun TxMins(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (16f * s).sp,
    lineHeight = (22f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (-0.1f * s).sp,
)

/** .pass-opt .cur span: JBM 400 · 11. */
private fun TxCost(s: Float) = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = (11f * s).sp,
    lineHeight = (15.1f * s).sp,
    lineHeightStyle = CajaLinea,
)

/** .r103-oro-tx .t «TU MEDIDA»: Sora 600 · 11,5 · ls 1,6. */
private fun TxOroTitle(s: Float) = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.SemiBold,
    fontSize = (11.5f * s).sp,
    lineHeight = (15.8f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (1.6f * s).sp,
)

/** .r103-oro-tx .s: JBM 400 · 7 · ls 0,8. */
private fun TxOroSub(s: Float) = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = (7f * s).sp,
    lineHeight = (9.6f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (0.8f * s).sp,
)

/** .r103-oro-pill: JBM 400 · 6,5 · ls 1,1. */
private fun TxPill(s: Float) = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = (6.5f * s).sp,
    lineHeight = (10.3f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (1.1f * s).sp,
)

/** .r103-oro-go «›»: Roboto 300 · 16. */
private fun TxOroGo(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W300,
    fontSize = (16f * s).sp,
    lineHeight = (14.7f * s).sp,
    lineHeightStyle = CajaLinea,
)

/** .passes-mirror: Roboto 400 · 12 · italic. */
private fun TxMirror(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (12f * s).sp,
    lineHeight = (17.6f * s).sp,
    lineHeightStyle = CajaLinea,
    fontStyle = FontStyle.Italic,
)

/** .passes-cancel: Roboto 400 · 11 · ls 2. */
private fun TxCancel(s: Float) = TextStyle(
    fontFamily = Roboto,
    fontWeight = FontWeight.W400,
    fontSize = (11f * s).sp,
    lineHeight = (13.1f * s).sp,
    lineHeightStyle = CajaLinea,
    letterSpacing = (2f * s).sp,
)

// ── LA CAJA DE LÍNEA DEL CSS ────────────────────────────────────────────────
/** v17.9.13 · la mitad de leading del Chromium: la caja de cada línea mide
 *  el line-height del DOM (sin recorte) — la hoja fluye en las coordenadas
 *  exactas del web85 (el CANCELAR a 533,1, no 3,5dp arriba). */
private val CajaLinea = LineHeightStyle(
    alignment = LineHeightStyle.Alignment.Center,
    trim = LineHeightStyle.Trim.None,
)

// ── Los colores propios de la hoja (r103.css / r85.css verbatim) ─────────────
/** .passes sobre el f-screen del original: #050505. */
private val PasesBg = Color(0xFF050505)

/** var(--gold) del canon: el oro del precio de verdad. */
private val Gold = Color(0xFFFFD166)

/** .pa-head border-bottom: #ededed33. */
private val HairlinePases = Color(0x33EDEDED)

// ── LA MEDALLA r103: los paths EXACTOS de svgMedalla() ──────────────────────
private fun medallaR103(): ImageVector =
    ImageVector.Builder(
        name = "r103.medalla",
        defaultWidth = 24.dp,
        defaultHeight = 24.dp,
        viewportWidth = 24f,
        viewportHeight = 24f,
    ).apply {
        addPath(
            pathData = PathParser().parsePathString(
                "M6.9 9.4 a5.1 5.1 0 1 0 10.2 0 a5.1 5.1 0 1 0 -10.2 0",
            ).toNodes(),
            stroke = SolidColor(Color.White),
            strokeLineWidth = 1.3f,
            strokeLineCap = StrokeCap.Round,
            strokeLineJoin = StrokeJoin.Round,
        )
        addPath(
            pathData = PathParser().parsePathString(
                "M12 6.6 L12.9 8.3 L14.8 8.6 L13.4 9.9 L13.7 11.8 L12 10.9 " +
                    "L10.3 11.8 L10.6 9.9 L9.2 8.6 L11.1 8.3 Z",
            ).toNodes(),
            fill = SolidColor(Color.White),
        )
        addPath(
            pathData = PathParser().parsePathString(
                "M8.4 13.6 L6.4 20 L9.5 18.2 L11.3 21 L12.6 14.2",
            ).toNodes(),
            stroke = SolidColor(Color.White),
            strokeLineWidth = 1.2f,
            strokeLineCap = StrokeCap.Round,
            strokeLineJoin = StrokeJoin.Round,
        )
        addPath(
            pathData = PathParser().parsePathString(
                "M15.6 13.6 L17.6 20 L14.5 18.2 L12.7 21 L12.1 16.9",
            ).toNodes(),
            stroke = SolidColor(Color.White),
            strokeLineWidth = 1.2f,
            strokeLineCap = StrokeCap.Round,
            strokeLineJoin = StrokeJoin.Round,
        )
    }.build()
