package com.fuego.launcher.ui.components

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.calculateCentroid
import androidx.compose.foundation.gestures.calculatePan
import androidx.compose.foundation.gestures.calculateZoom
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.getTextLayoutResult
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import com.fuego.launcher.R
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HomeMetrics
import com.fuego.launcher.ui.state.AnchorState
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoMotion
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.design
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * FUEGO · El ancla de la casa (verdad del DOM web85 a 360×800).
 *
 *  - `.home-anchor`: la foto llena el aire elástico; `.anchor-outer` mide
 *    330,7 × 291,47 (margin 0 −8·s a cada lado del wrap) y NUNCA cambia de
 *    tamaño con la frase: el hueco de la frase (68,41) está reservado en
 *    reposo y en revelado. La foto no se encoge ni la frase la pisa.
 *  - LA FRASE (.anchor-phrase, r87): ESTÁTICA BAJO LA FOTO — jamás un velo
 *    encima de la fotografía. Bebas 24·s / lh 27,36·s / ls 1·s / --pearl /
 *    uppercase; padding-top 20·s y las dos líneas (o la una) centradas en el
 *    hueco. Tocarla abre el editor del original (visual_anchor.dart).
 *  - LA FOTO: grayscale(100%), ContentScale.Crop centrado (la 3:4 vertical
 *    del león se recorta centrada, como mide el original).
 *  - EL ANILLO: 0,5dp de --hairline y la sombra de la casa
 *    (0 22px 48px −20px #00000099) pintada a mano.
 *
 * v17.9.12 · EL ZOOM DE LA FOTO ANCLA (el defecto ② del Redmi — la orden
 * `fotoZoom: true` del canon, viva en GPU):
 *   · PINCH (dos dedos): escala continua 1..4 con pan, TODO en la capa
 *     `graphicsLayer` (escala/traslación leen FloatState DENTRO del bloque
 *     de la capa — cero recomposición, sólo invalidación de dibujo).
 *   · La imagen JAMÁS sale de su caja 1:1: |t| ≤ (k−1)/2 · caja en cada eje
 *     (la foto cubre SIEMPRE el marco; el clip del marco hace el resto).
 *   · DOBLE TOQUE: spring al 2,5× con el PUNTO TOCADO anclado bajo el dedo
 *     (un dedo explora con pan); otro doble toque vuelve al 1,0× suave.
 *   · CON ZOOM 1,0 EL GESTO NO SE CONSUME: el toque, la pulsación larga
 *     (ajustes) y el swipe al cajón de la casa respiran intactos.
 *
 * LEÓN POR DEFECTO (orden del Director): sin foto de galería, el marco
 * viste el bitmap real de la casa — assets/web85/img/anchor.png (LA NUBE).
 */
@Composable
fun AnchorPhoto(
    anchor: AnchorState,
    revealed: Boolean,
    s: Float,
    modifier: Modifier = Modifier,
    onLongPress: (() -> Unit)? = null,
    onEditPhrase: (() -> Unit)? = null,
) {
    val revealAlpha by animateFloatAsState(
        targetValue = if (revealed) 1f else 0f,
        animationSpec = tween(
            durationMillis = FuegoMotion.DUR_REVEAL,
            easing = FuegoMotion.Standard,
        ),
        label = "anchor-reveal",
    )
    val radius = (HomeMetrics.PHOTO_RADIUS * s).dp
    val shape = RoundedCornerShape(radius)
    val density = LocalDensity.current
    val measurer = rememberTextMeasurer()

    // ── v17.9.12 · EL ZOOM EN GPU (el defecto ② del Redmi) ──────────────
    // Escala y traslación viven en FloatState y SOLO se leen dentro del
    // bloque graphicsLayer: cada frame del gesto invalida el DIBUJO, jamás
    // la composición (la ley 120 FPS de la casa). Los Animatables dan el
    // spring del doble toque; el gesto pinta por snapTo (sin rerun).
    val scope = rememberCoroutineScope()
    val escala = remember { Animatable(1f) }
    val traX = remember { Animatable(0f) }
    val traY = remember { Animatable(0f) }
    // EL CANAL DEL GESTO VIVO: el scope de eventos (AwaitPointerEventScope)
    // está RESTRINGIDO — jamás llama a suspend ajenos (snapTo/stop del
    // Animatable). El gesto envía su verdad por el canal y la corrutina
    // pintora (scope normal de la composición) la aterriza en los
    // Animatables en el MISMO frame — la ley 120 FPS queda intacta: sólo
    // invalidación de dibujo, cero recomposición. CONFLATED: si el pintor
    // se retrasa, sólo el último frame del gesto importa.
    val canalPinta = remember { Channel<ZoomMsg>(Channel.CONFLATED) }
    var cajaPx by remember { mutableStateOf(IntSize.Zero) }
    // El zoom REPORTADO (semántica/E2E): se actualiza al TERMINAR el gesto
    // o la animación, jamás por frame.
    var zoomReportado by remember { mutableStateOf(1f) }
    val zoomDesc = "La foto ancla. Zoom " +
        ("%.1f".format(zoomReportado).replace('.', ',')) + "x"

    fun limiteTx(k: Float, w: Int): Float = if (w <= 0) 0f else (k - 1f) * w / 2f
    fun limiteTy(k: Float, h: Int): Float = if (h <= 0) 0f else (k - 1f) * h / 2f

    /** La traslación SUJETA a la caja: la imagen jamás sale del marco 1:1. */
    fun sujeta(x: Float, y: Float, k: Float): Offset {
        val maxX = limiteTx(k, cajaPx.width)
        val maxY = limiteTy(k, cajaPx.height)
        return Offset(x.coerceIn(-maxX, maxX), y.coerceIn(-maxY, maxY))
    }

    /** Doble toque: spring al 2,5× con el punto bajo el dedo (o de vuelta a 1). */
    fun dobleToque(pos: Offset) {
        scope.launch {
            val w = cajaPx.width
            val h = cajaPx.height
            val kActual = escala.value
            val kObjetivo: Float
            val tObjetivo: Offset
            if (kActual > 1.01f) {
                kObjetivo = 1f
                tObjetivo = Offset.Zero
            } else {
                kObjetivo = ZOOM_DOBLE_TOQUE
                // El punto tocado (contenido a 1×) queda bajo el dedo a 2,5×:
                // t = (f − centro) · (1 − k), luego se sujeta a la caja.
                val centro = Offset(w / 2f, h / 2f)
                tObjetivo = sujeta(
                    (pos.x - centro.x) * (1f - kObjetivo),
                    (pos.y - centro.y) * (1f - kObjetivo),
                    kObjetivo,
                )
            }
            coroutineScope {
                launch { escala.animateTo(kObjetivo, SPRING_ZOOM) }
                launch { traX.animateTo(tObjetivo.x, SPRING_ZOOM) }
                launch { traY.animateTo(tObjetivo.y, SPRING_ZOOM) }
            }
            zoomReportado = escala.value
        }
    }

    /** El pinch + pan del gesto vivo (awaitEachGesture propio: en 1,0× el
     *  gesto NO se consume y la casa respira: toque, long-press, swipe). */
    val gestoZoom = Modifier.pointerInput(Unit) {
        // LA CORRUTINA PINTORA (scope de la composición): consume la verdad
        // del gesto y ejecuta el stop/snapTo de los Animatables — la única
        // casa donde los suspend ajenos son legales. Muere con la composición.
        scope.launch {
            for (msg in canalPinta) {
                when (msg) {
                    ZoomMsg.Detener -> {
                        runCatching { escala.stop() }
                        runCatching { traX.stop() }
                        runCatching { traY.stop() }
                    }
                    is ZoomMsg.Pinta -> {
                        escala.snapTo(msg.k)
                        traX.snapTo(msg.x)
                        traY.snapTo(msg.y)
                    }
                }
            }
        }
        awaitEachGesture {
            awaitFirstDown(requireUnconsumed = false)
            // Una animación de doble toque en curso muere con el nuevo dedo
            // (el STOP viaja por el canal: aquí NADA de suspend).
            canalPinta.trySend(ZoomMsg.Detener)
            var vivo = false            // el zoom ya tomó el gesto
            var k = escala.value
            var tx = traX.value
            var ty = traY.value
            while (true) {
                val event = awaitPointerEvent()
                val pulsados = event.changes.count { it.pressed }
                if (pulsados >= 2) {
                    vivo = true
                    val zoomChange = event.calculateZoom()
                    val pan = event.calculatePan()
                    val cen = event.calculateCentroid(useCurrent = true)
                    val kViejo = k
                    val kNuevo = (k * zoomChange).coerceIn(1f, ZOOM_MAX)
                    if (kNuevo != kViejo || pan != Offset.Zero) {
                        val w = cajaPx.width
                        val h = cajaPx.height
                        val fx = cen.x - w / 2f
                        val fy = cen.y - h / 2f
                        val ratio = if (kViejo > 0f) kNuevo / kViejo else 1f
                        tx += fx - fx * ratio + pan.x
                        ty += fy - fy * ratio + pan.y
                        k = kNuevo
                        val suj = sujeta(tx, ty, k)
                        tx = suj.x; ty = suj.y
                        canalPinta.trySend(ZoomMsg.Pinta(k, tx, ty))
                        // El zoom vivo consume: la casa (pager, filas) no
                        // muerde el gesto mientras la foto está abierta.
                        event.changes.forEach { if (it.pressed) it.consume() }
                    }
                } else if (k > 1.001f) {
                    // Un dedo explorando con la foto abierta: pan sujeto.
                    val pan = event.calculatePan()
                    if (pan != Offset.Zero) {
                        vivo = true
                        tx += pan.x; ty += pan.y
                        val suj = sujeta(tx, ty, k)
                        tx = suj.x; ty = suj.y
                        canalPinta.trySend(ZoomMsg.Pinta(k, tx, ty))
                        event.changes.forEach { if (it.pressed) it.consume() }
                    }
                }
                // En 1,0× con un dedo: NADA se consume — la casa respira.
                if (event.changes.none { it.pressed }) break
            }
            if (vivo) {
                // El gesto murió bajo el mínimo: spring de vuelta al 1,0×.
                if (k <= 1.02f) {
                    scope.launch {
                        coroutineScope {
                            launch { escala.animateTo(1f, SPRING_ZOOM) }
                            launch { traX.animateTo(0f, SPRING_ZOOM) }
                            launch { traY.animateTo(0f, SPRING_ZOOM) }
                        }
                        zoomReportado = escala.value
                    }
                } else {
                    zoomReportado = k
                }
            }
        }
    }

    // ── v17.9.13 · LA FRASE COMPLETA EN 2 LÍNEAS (el defecto ④ del Redmi)
    // El hueco de la frase mide 68,41·s (el DOM) y su aire superior 18,33·s:
    // quedan 50,08dp para dos líneas de 25,06 = 50,12 — 0,04dp de sobra que
    // el Chromium del original deja sangrar (invisible). Compose, en cambio,
    // veía 2 líneas que NO cabían y las cortaba a UNA con «…». La casa mide la
    // frase con TextMeasurer a la talla DOM y, si no cabe entera en 2 líneas,
    // baja la talla (0,5sp por paso, piso 9sp) hasta que las DOS líneas
    // respiran completas — jamás puntos suspensivos. Frase corta: 1 línea
    // centrada. La caja de la frase sigue midiendo 68,41·s (la geometría del
    // DOM intacta); el Text mide sin tope (wrapContentHeight unbounded).
    BoxWithConstraints(
        modifier = modifier
            .fillMaxSize()
            .then(
                if (onLongPress != null) {
                    Modifier.pointerInput(Unit) {
                        detectTapGestures(onLongPress = { onLongPress() })
                    }
                } else {
                    Modifier
                },
            ),
    ) {
        val frase = anchor.phrase.uppercase()
        // v17.9.13 · la verdad del layout de la frase (el banco lee las
        // DOS líneas y su ausencia de «…» por la acción GetTextLayoutResult).
        var layoutFrase by remember { mutableStateOf<TextLayoutResult?>(null) }
        val anchoFrasePx = with(density) {
            (maxWidth - (HomeMetrics.PHRASE_PAD_SIDE * s).dp * 2f)
                .coerceAtLeast(1.dp).toPx()
        }.roundToInt()
        val estiloBase = FuegoType.AnchorPhrase.copy(
            fontSize = (HomeMetrics.PHRASE_FONT * s).sp,
            lineHeight = (HomeMetrics.PHRASE_LH / HomeMetrics.PHRASE_FONT).em,
        )
        val estiloFrase = remember(frase, anchoFrasePx, s) {
            var talla = HomeMetrics.PHRASE_FONT * s
            val piso = 9f * s
            var estilo = estiloBase.copy(fontSize = talla.sp)
            while (talla > piso) {
                val r = measurer.measure(
                    AnnotatedString(frase),
                    estilo,
                    constraints = Constraints(maxWidth = anchoFrasePx),
                    maxLines = 2,
                )
                if (r.lineCount <= 2 && !r.hasVisualOverflow) break
                talla -= 0.5f * s
                estilo = estiloBase.copy(fontSize = talla.sp)
            }
            estilo
        }
    Column(
        modifier = Modifier.fillMaxSize(),
    ) {
        // ── El marco de la foto: alto elástico menos el hueco de la frase ──
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .weight(1f),
            contentAlignment = Alignment.Center,
        ) {
            Box(
                modifier = Modifier
                    .requiredWidth((HomeMetrics.PHOTO_W * s).dp)
                    .fillMaxHeight()
                    .testTag(FuegoTestTags.HOME_ANCHOR_PHOTO)
                    // v17.9.12 · LA SEMÁNTICA DEL ZOOM: el banco y el E2E
                    // leen el nivel real (se reporta al morir el gesto).
                    .semantics { contentDescription = zoomDesc }
                    .onSizeChanged { cajaPx = it }
                    .then(gestoZoom)
                    // v17.9.12 · EL DOBLE TOQUE: spring al 2,5× (o de vuelta
                    // a 1,0×) con el punto tocado anclado — detectTapGestures
                    // separado del detector de pinch (el doble toque SON dos
                    // gestos de un dedo; el pinch, dos dedos a la vez).
                    .pointerInput(Unit) {
                        detectTapGestures(
                            onDoubleTap = { pos -> dobleToque(pos) },
                        )
                    }
                    // LA SOMBRA DE LA CASA (r81): 0 22px 48px −20px #00000099
                    .drawBehind {
                        drawIntoCanvas { canvas ->
                            val blurPx = (24f * s).dp.toPx()
                            val paint = android.graphics.Paint(
                                android.graphics.Paint.ANTI_ALIAS_FLAG,
                            ).apply {
                                color = 0x99000000.toInt()
                                maskFilter = android.graphics.BlurMaskFilter(
                                    blurPx,
                                    android.graphics.BlurMaskFilter.Blur.NORMAL,
                                )
                            }
                            val insetPx = (20f * s).dp.toPx()
                            val offsetY = (22f * s).dp.toPx()
                            canvas.nativeCanvas.drawRoundRect(
                                insetPx, insetPx + offsetY,
                                size.width - insetPx, size.height - insetPx + offsetY,
                                radius.toPx(), radius.toPx(), paint,
                            )
                        }
                    }
                    .clip(shape)
                    .background(FuegoColor.SurfaceAlt)
                    .border(0.5.dp, FuegoColor.Hairline, shape),
            ) {
                val defaultPhoto: ImageBitmap = ImageBitmap.imageResource(R.drawable.fuego_anchor_leon)
                val customPhoto: ImageBitmap? = remember(anchor.photoPath) {
                    decodeAnchorPhoto(anchor.photoPath)?.asImageBitmap()
                }
                Image(
                    bitmap = customPhoto ?: defaultPhoto,
                    contentDescription = null,
                    contentScale = ContentScale.Crop,
                    alignment = Alignment.Center,
                    colorFilter = remember { grayscaleFilter() },
                    // v17.9.12 · LA CAPA GPU DEL ZOOM: escala y traslación
                    // se leen DENTRO del bloque — invalidación de dibujo
                    // únicamente, cero recomposición (la ley 120 FPS).
                    modifier = Modifier
                        .fillMaxSize()
                        .graphicsLayer {
                            scaleX = escala.value
                            scaleY = escala.value
                            translationX = traX.value
                            translationY = traY.value
                            transformOrigin = TransformOrigin(0.5f, 0.5f)
                        },
                )

                // La racha (.anchor-streak): a 9px del borde inferior de la
                // foto, ley v14.38 — nace APAGADA, solo AJUSTES la enciende.
                if (anchor.showStreak) {
                    Text(
                        text = streakText(anchor.streakDays),
                        style = FuegoType.AnchorStreak.design(HomeMetrics.homeTextScale(s)),
                        color = FuegoColor.Ink2,
                        modifier = Modifier
                            .align(Alignment.BottomCenter)
                            .fillMaxWidth()
                            .padding(bottom = (9f * s).dp)
                            .alpha(revealAlpha),
                    )
                }
            }
        }

        // ── LA FRASE ANCLA: bloque PROPIO debajo de la foto (el hueco de
        // 68,41dp reservado SIEMPRE — frase corta de 1 línea y larga de 2
        // centradas en él, jamás sobre la fotografía).
        val phraseAlpha = if (anchor.showPhrase) 1f else revealAlpha
        // El hueco EXTERNO mide 68,41dp y es el que el banco y el UIAutomator
        // miden (la caja con padding reduce la caja de semántica al contenido).
        // El testTag vive en la caja exterior; el padding, en la interior.
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height((HomeMetrics.PHRASE_H * s).dp)
                .testTag(FuegoTestTags.HOME_ANCHOR_PHRASE),
        ) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(
                        top = (HomeMetrics.PHRASE_PAD_TOP * s).dp,
                        start = (HomeMetrics.PHRASE_PAD_SIDE * s).dp,
                        end = (HomeMetrics.PHRASE_PAD_SIDE * s).dp,
                    )
                    .then(
                        if (onEditPhrase != null && (revealed || anchor.showPhrase)) {
                            Modifier.pointerInput(anchor.phrase) {
                                detectTapGestures(onTap = { onEditPhrase() })
                            }
                        } else {
                            Modifier
                        },
                    ),
            ) {
                Text(
                    text = frase,
                    style = estiloFrase,
                    color = FuegoColor.Pearl,
                    textAlign = TextAlign.Center,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                    onTextLayout = { layoutFrase = it },
                    // v17.9.13 · el Text mide SIN tope: las dos líneas
                    // respiran completas (50,12dp sobre los 50,08 del hueco —
                    // el sangrado de 0,04dp del Chromium original). Sin este
                    // unbounded, Compose recortaba a una línea con «…».
                    modifier = Modifier
                        .fillMaxWidth()
                        .wrapContentHeight(unbounded = true)
                        .testTag(FuegoTestTags.HOME_PHRASE_TEXT)
                        .semantics {
                            getTextLayoutResult { lista ->
                                layoutFrase?.let(lista::add)
                                layoutFrase != null
                            }
                        }
                        .alpha(phraseAlpha),
                )
            }
        }
    }
    }
}

/**
 * FASE 3: la foto del usuario (fuego_photo_path de la bóveda Dart) se
 * decodifica UNA sola vez por composición (remember por ruta). Ruta
 * vacía o ilegible → null → el león de la casa (la ley del original:
 * sin foto, el marco viste anchor.png, jamás un stock impuesto).
 */
private fun decodeAnchorPhoto(path: String): android.graphics.Bitmap? {
    if (path.isBlank()) return null
    return runCatching {
        val f = java.io.File(path)
        if (!f.exists() || !f.canRead()) return null
        android.graphics.BitmapFactory.decodeFile(f.absolutePath)
    }.getOrNull()
}

/** La casa habla: "N dias de consistencia" (verbatim de __telar.js). */
private fun streakText(days: Int): String =
    if (days == 1) "1 día de consistencia" else "$days días de consistencia"

/** grayscale(100%) tal cual el original: ColorMatrix(saturation = 0f). */
private fun grayscaleFilter(): ColorFilter =
    ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0f) })

// ── v17.9.12 · LA LEY DEL ZOOM DE LA CASA (el defecto ② del Redmi) ─────
/** Techo del pinch: 4× (la orden del Director: 1f..4f continuo). */
private const val ZOOM_MAX = 4f

/** El salto del doble toque: 2,5× con el punto bajo el dedo. */
private const val ZOOM_DOBLE_TOQUE = 2.5f

/** El spring del doble toque y del retorno (suave, jamás rebote seco). */
private val SPRING_ZOOM = spring<Float>(
    dampingRatio = 0.78f,
    stiffness = Spring.StiffnessMediumLow,
)

/** El mensaje del gesto vivo al pintor (el scope de eventos está
 *  RESTRINGIDO: sin suspend ajenos, la verdad viaja por el canal). */
private sealed interface ZoomMsg {
    /** El frame exacto del gesto: escala y traslación ya sujetas a la caja. */
    data class Pinta(val k: Float, val x: Float, val y: Float) : ZoomMsg

    /** Un dedo nuevo aterrizó: la animación del doble toque muere. */
    data object Detener : ZoomMsg
}
