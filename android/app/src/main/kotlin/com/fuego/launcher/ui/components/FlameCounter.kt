package com.fuego.launcher.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import com.fuego.launcher.ui.state.FireCounterState
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HomeMetrics
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoMotion
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.LocalFuegoMotion
import com.fuego.launcher.ui.theme.design
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sign

/**
 * FUEGO · El contador de la llama (Tabla 12 #10, revisión visual 1:1).
 *
 * Puerto 1:1 de _flama/flama.js v14.21.0 (FUEGO_FLAMA v2, "EL FUEGO DE
 * VERDAD", modo 'full' de la home) para la caja REAL de la casa: la
 * ventana de la llama mide 108 x 148dp (au = round(108 · flameScale),
 * ah = round(148 · flameScale) del componente w del canon, con
 * flameScale 1) y el halo respira alrededor en su lienzo de 500px
 * logicos, con el numero debajo a margin-top -9px y separacion de 2px
 * entre cifra y unidad (Tabla 6 de medidas).
 *
 * El motor se respeta, no se reinterpreta:
 *  - PRNG mulberry32 por semilla (la de la home: 7) y 7331 para las brasas.
 *  - Escala C de 5 paletas interpolada por la evolucion (ley zip).
 *  - Tres lenguas de 12 segmentos con perfil (1-l)^1.4 * (1 + .15 sin) y
 *    wobble en suma de senos de 4 octavas (.5/.28/.14/.07 a 1/2.1/4.3/8.7).
 *  - Latido a 48fps con fisica a paso fijo 1/60 (como el original), pausa
 *    en ON_STOP (la ley visibilitychange) y frame estatico con movimiento
 *    reducido.
 *  - La VENTANA JUSTA del original: el lienzo 500 x (500+m) vive centrado
 *    y anclado a -m del borde inferior (m = ceil(0.95·max(l,r)) + 40 = 181
 *    para la caja de la home): su rectangulo se reproduce con clipRect y
 *    el halo se difumina suavemente hasta Color.Transparent puro, sin
 *    borde circular visible.
 *  - La escala del Director (transform scale del canon): la llama viste
 *    (0.78 + 0.30 · intensidad/100) con pivote en el CENTRO de la caja.
 *  - El numero viste la MISMA ley de color (colorNumero: color, glow y
 *    soft -> doble sombra 0 0 12px glow, 0 0 24px soft) y el destello
 *    barre cada 8,5s con la curva .45,0,.25,1.
 */
@Composable
fun FlameCounter(
    fire: FireCounterState,
    onOpen: () -> Unit,
    s: Float,
    modifier: Modifier = Modifier,
) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier
            // .home-fire-col: 110px CSS (×s) de ancho; la caja de la
            // llama (108 x 148) y el número respiran centrados dentro.
            .width((110f * s).dp)
            .semantics { contentDescription = "La llama. El fuego de hoy: ${fire.value} de ${fire.cap}" }
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
                onClick = onOpen,
            ),
    ) {
        FuegoFlame(
            evolution = fire.evolution,
            seed = fire.seed,
            modifier = Modifier
                // LA CAJA DEL DOM: .home-flame-box 108×148 px CSS del web85
                // ×0,916 = 98,9×135,56 dp (FLAME_W/FLAME_H — la conversión
                // 0,916 que viste toda la casa). El px CSS crudo jamás se
                // escribe como dp: el ancla NUM_TOP_DOM de la cabecera parte
                // de ESTA caja (v17.9.12-r4).
                .size(width = HomeMetrics.FLAME_W.dp * s, height = HomeMetrics.FLAME_H.dp * s)
                // r86: .home-fire-col .home-flame-box { transform:
                // translateY(8px) } — el aliento visual de cortesía que
                // separa el núcleo del número (7,33 visual).
                .graphicsLayer { translationY = (HomeMetrics.FLAME_SHIFT * s).dp.toPx() },
        )
        FireNumber(
            value = fire.value,
            s = s,
            // La casa mide margin-top: -0,64px vivo (r89 alianza): el
            // número abraza la base de la llama sin colgarse del aire.
            modifier = Modifier.offset(y = (HomeMetrics.NUM_OFFSET * s).dp),
        )
    }
}

/** .home-fire-num: fila baseline con gap 2px (×s) entre cifra y unidad.
 *  v17.9.12 · LA CAJA EXACTA del DOM: el nodo reporta 31,14·s de alto
 *  (NUM_LH) — bottom = 142,67 con el ancla NUM_TOP_DOM, 6,42dp de aire
 *  sobre la divisoria. La métrica viva de la fuente ya no empuja la cifra
 *  contra la línea (el defecto ① del Redmi). */
@Composable
private fun FireNumber(
    value: Int,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val density = LocalDensity.current
    val rowBoxH = with(density) { (HomeMetrics.NUM_LH * s).dp.roundToPx() }
    Row(
        modifier = modifier
            .testTag(FuegoTestTags.HOME_FIRE_NUMBER)
            .cajaExactaPx(rowBoxH),
    ) {
        DestelloNumber(
            value = value,
            s = s,
            modifier = Modifier.alignByBaseline(),
        )
        Spacer(Modifier.width((2f * s).dp))
        Text(
            text = "/100",
            style = FuegoType.FireUnit.design(HomeMetrics.homeTextScale(s)),
            color = FuegoColor.Ink3,
            maxLines = 1,
            modifier = Modifier.alignByBaseline(),
        )
    }
}

/**
 * La cifra con doble sombra apilada en dos TextRun (Tabla 11) y el
 * destello-sweep por encima: el brillo de 105deg que cruza el numero
 * cada 8,5s a opacity .3 (reducido: .135 y sin animacion).
 */
@Composable
private fun DestelloNumber(
    value: Int,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val law = remember(value) { fireNumberColor(value) }
    var textWidth by remember { mutableStateOf(0f) }
    var phase by remember { mutableStateOf(0f) }
    val motion = LocalFuegoMotion.current
    val density = LocalDensity.current

    // Doble sombra de la casa: 0 0 12px glow y 0 0 24px soft, resueltas en
    // px fisicos (Shadow pide Float, no Dp: Tabla 11, mismo criterio que
    // el 1.dp.toPx() del offset).
    val glowShadow = with(density) {
        Shadow(
            color = law.color.copy(alpha = law.glow),
            offset = Offset.Zero,
            blurRadius = (12f * s).dp.toPx(),
        )
    }
    val softShadow = with(density) {
        Shadow(
            color = law.color.copy(alpha = law.soft),
            offset = Offset.Zero,
            blurRadius = (24f * s).dp.toPx(),
        )
    }

    LaunchedEffect(motion.reduced) {
        if (motion.reduced) return@LaunchedEffect
        var last = -1L
        // El destello del canon es una animacion CSS del compositor; su
        // equivalente nativo escribe la fase a 30 fps (el barrido de 8,5 s
        // es un viaje lento y suave: 30 muestras por segundo sobran y el
        // texto no se invalida al ritmo del panel).
        var sinceSampleMs = 0f
        while (true) {
            withFrameNanos { now ->
                if (last > 0) {
                    sinceSampleMs += (now - last) / 1_000_000f
                    if (sinceSampleMs >= 33f) {
                        val dt = sinceSampleMs / 1000f
                        phase = (phase + dt / (FuegoMotion.DUR_DESTELLO / 1000f)) % 1f
                        sinceSampleMs = 0f
                    }
                }
                last = now
            }
        }
    }

    val shineAlpha = if (motion.reduced) 0.3f * 0.45f else 0.3f
    val eased = if (phase < 0.19f) cubicBezierY(0.45f, 0f, 0.25f, 1f, phase / 0.19f) else 1f
    // Con movimiento reducido el brillo queda fijo y tenue (ley del CSS:
    // opacity * .45 y animation: none).
    val position = if (motion.reduced) 0.15f else 1.4f - 1.8f * eased
    val w = if (textWidth > 0f) textWidth else 60f
    val brush = Brush.linearGradient(
        colorStops = arrayOf(
            0.38f to Color.Transparent,
            0.5f to FuegoColor.DestelloShine,
            0.62f to Color.Transparent,
        ),
        start = Offset((position - 0.7f) * w, 0f),
        end = Offset((position + 0.7f) * w, 0.27f * w),
    )

    Box(modifier = modifier) {
        Text(
            text = value.toString(),
            style = FuegoType.FireNumber.design(HomeMetrics.homeTextScale(s)).copy(
                color = law.color,
                shadow = softShadow,
            ),
            maxLines = 1,
            onTextLayout = { layout: TextLayoutResult -> textWidth = layout.size.width.toFloat() },
        )
        Text(
            text = value.toString(),
            style = FuegoType.FireNumber.design(HomeMetrics.homeTextScale(s)).copy(
                color = law.color,
                shadow = glowShadow,
            ),
            maxLines = 1,
        )
        Text(
            text = value.toString(),
            // El destello-sweep viste la misma ley tipografica de FireNumber
            // con el degradado: TextStyle.copy no acepta pinceles, se
            // construye desde el tema con el constructor de brush.
            style = FuegoType.FireNumberBrush(brush, HomeMetrics.homeTextScale(s)),
            maxLines = 1,
            modifier = Modifier.alpha(shineAlpha),
        )
    }
}

/** La llama procedural: latido 48fps, pausa en ON_STOP, estatica si reduce. */
@Composable
internal fun FuegoFlame(
    evolution: Float,
    seed: Int,
    modifier: Modifier = Modifier,
    // v17.9.13 · La hoja de pases pinta CUATRO llamas pequeñas: cuatro latidos
    // de 120 fps sobre SwiftShader (el CI) ahogaban el GPU del emulador y el
    // cristal moría tras la captura 07. La hoja viste la llama ESTÁTICA (el
    // mismo motor, un frame fijo): la forma y el color son los del canon; el
    // latido de 120 fps queda para la llama de la home.
    animated: Boolean = true,
) {
    if (!animated) {
        val motor = remember(seed) { FlamaEngine(seed) }
        Canvas(modifier = modifier) {
            drawFlame(motor, 1050f, evolution)
        }
        return
    }
    val lifecycleOwner = LocalLifecycleOwner.current
    var running by remember { mutableStateOf(true) }
    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            when (event) {
                Lifecycle.Event.ON_START -> running = true
                Lifecycle.Event.ON_STOP -> running = false
                else -> Unit
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    val motion = LocalFuegoMotion.current
    val engine = remember(seed) { FlamaEngine(seed) }
    var elapsedMs by remember { mutableStateOf(0f) }

    LaunchedEffect(running, motion.reduced) {
        if (!running || motion.reduced) return@LaunchedEffect
        var last = -1L
        // El LATIDO del canon: el bucle rAF del original solo pinta cuando
        // e − ea >= 1000/48 (la guardia del motor). Aqui el estado —y con el
        // la invalidacion del lienzo— solo se escribe en el mismo latido de
        // 48 fps: en un panel de 120 Hz la llama NO redibuja a 120, exactamente
        // como la casa web. La fisica interna (paso fijo 1/60, tope 4 pasos)
        // digiere el delta acumulado sin deriva.
        var sinceBeatMs = 0f
        val beatMs = 1000f / FLAME_FPS
        while (true) {
            withFrameNanos { now ->
                if (last > 0) {
                    sinceBeatMs += (now - last) / 1_000_000f
                    if (sinceBeatMs >= beatMs - 0.1f) {
                        elapsedMs = engine.advance(sinceBeatMs)
                        sinceBeatMs = 0f
                    }
                }
                last = now
            }
        }
    }

    val drawTime = if (motion.reduced) 1050f else elapsedMs
    Canvas(modifier = modifier) {
        drawFlame(engine, drawTime, evolution)
    }
}

// ═════════════════════════════════════════════════════════════════════════
// EL MOTOR · puerto verbatim de flama.js v2 (modo 'full' de la home)
// ═════════════════════════════════════════════════════════════════════════

/** Latido de la casa: el lienzo respira al ritmo del PANEL (FASE 4:
 * hasta 120 Hz en pantallas de alta tasa — la física sigue a paso fijo
 * 1/60 y el wobble es continuo en el tiempo, de modo que a 60 o a 120
 * la flama vive fluida, sin saltos; en 48 nunca fue el canon medido,
 * fue el teclado del telar). */
private const val FLAME_FPS = 120

/** br del modo 'full': min(1, r/165) con r = 148 — el desenfoque del motor. */
private const val FLAME_BLUR_BR = 0.89f

/** Ciclo de evolucion del cuerpo: 2500ms. */
private const val FLAME_CYCLE_MS = 2500f

/** Fisica a paso fijo 1/60 (verbatim del motor). */
private const val FLAME_STEP = 1f / 60f

/** Caja de la home en px de diseno: au x ah del canon (flameScale 1). */
private const val FLAME_W = 108f
private const val FLAME_H = 148f

/** La VENTANA JUSTA del modo 'full': lienzo 500 x (500 + m). */
private const val CANVAS_W = 500f

/** m = ceil(0.95 · max(l, r)) + 40: el halo por debajo de la caja. */
private const val CANVAS_BOTTOM_OVERHANG = 181f

/** Maximo de brasas vivas (verbatim). */
private const val EMBER_MAX = 12

/**
 * El stencil del desenfoque de 5 toques (la ley T.filter del original):
 * centro + 4 satelites; el alfa se reparte a partes iguales y el conjunto
 * lava los bordes como el blur(e . w . br) del motor, sin asignar nada.
 */
private val BLUR_TAPS = arrayOf(
    floatArrayOf(0f, 0f),
    floatArrayOf(0.9f, 0.35f),
    floatArrayOf(-0.8f, 0.5f),
    floatArrayOf(0.25f, -0.85f),
    floatArrayOf(-0.35f, -0.25f),
)

/** Latido de brillo de brasa: sin(t * PI * 14 + fase). */
private const val EMBER_FLICKER = 14f * Math.PI.toFloat()

private class Brasa(
    var x: Float,
    var y: Float,
    var vx: Float,
    var vy: Float,
    val flickerPhase: Float,
    val r: Float,
    val maxLife: Float,
    var life: Float,
    var color: Color,
)

/**
 * mulberry32 verbatim: el mismo PRNG del motor para que la semilla de la
 * home produzca la misma llama (determinista, sin deriva de fisica).
 */
private class Mulberry32(seed: Int) {
    private var a = seed

    fun next(): Float {
        a += 0x6D2B79F5.toInt()
        var t = (a xor (a ushr 15)) * (1 or a)
        t = (t + (t xor (t ushr 7)) * (61 or t)) xor t
        val u = (t xor (t ushr 14)).toLong() and 0xFFFFFFFFL
        return u.toFloat() / 4294967296f
    }
}

/** Paleta de la escala C de la casa (5 entradas, alphas literales). */
private class Escala(
    val core: Color,
    val innerHot: Color,
    val mid: Color,
    val outer: Color,
    val haze: Color,
    val halo: Color,
    val glow: Color,
    val spark: Color,
)

private fun escalaC(): List<Escala> = listOf(
    Escala(
        Color(0xFFFFE9B0), Color(0xFFFF9A3D), Color(0xFFE0421B), Color(0xFF7A1604),
        Color(0xFFE0421B).copy(alpha = 64f / 255f),
        Color(0xFFE0421B).copy(alpha = 0.40f),
        Color(0xFFE0421B).copy(alpha = 44f / 255f),
        Color(0xFFFFB050),
    ),
    Escala(
        Color(0xFFFFF4D6), Color(0xFFFFC24A), Color(0xFFFF6A1A), Color(0xFF8C1A06),
        Color(0xFFFF6A1A).copy(alpha = 85f / 255f),
        Color(0xFFFF6A1A).copy(alpha = 136f / 255f),
        Color(0xFFFF6A1A).copy(alpha = 64f / 255f),
        Color(0xFFFFC860),
    ),
    Escala(
        Color(0xFFFFFFFF), Color(0xFFFFE27A), Color(0xFFFF8A1F), Color(0xFFB21E0A),
        Color(0xFFFF8A1F).copy(alpha = 0.40f),
        Color(0xFFFF8A1F).copy(alpha = 0.60f),
        Color(0xFFFF8A1F).copy(alpha = 85f / 255f),
        Color(0xFFFFE080),
    ),
    Escala(
        Color(0xFFFFFFFF), Color(0xFFFFF1B0), Color(0xFFFFB53D), Color(0xFFE0421B),
        Color(0xFFFFB53D).copy(alpha = 119f / 255f),
        Color(0xFFFFB53D).copy(alpha = 170f / 255f),
        Color(0xFFFFB53D).copy(alpha = 0.40f),
        Color(0xFFFFF0A0),
    ),
    Escala(
        Color(0xFFFFFFFF), Color(0xFFD6F0FF), Color(0xFF7AC8FF), Color(0xFF2E6BFF),
        Color(0xFF7AC8FF).copy(alpha = 119f / 255f),
        Color(0xFF7AC8FF).copy(alpha = 170f / 255f),
        Color(0xFF7AC8FF).copy(alpha = 0.40f),
        Color(0xFFDCEEFF),
    ),
)

private fun lerpEscala(a: Escala, b: Escala, f: Float): Escala = Escala(
    lerpColor(a.core, b.core, f),
    lerpColor(a.innerHot, b.innerHot, f),
    lerpColor(a.mid, b.mid, f),
    lerpColor(a.outer, b.outer, f),
    lerpColor(a.haze, b.haze, f),
    lerpColor(a.halo, b.halo, f),
    lerpColor(a.glow, b.glow, f),
    lerpColor(a.spark, b.spark, f),
)

private fun lerpColor(a: Color, b: Color, f: Float): Color = androidx.compose.ui.graphics.lerp(a, b, f)

/** R(e) verbatim: RGB a HSL. */
private fun rgbToHsl(c: Color): FloatArray {
    val r = c.red
    val g = c.green
    val b = c.blue
    val maxC = max(r, max(g, b))
    val minC = min(r, min(g, b))
    val l = (maxC + minC) / 2f
    if (maxC == minC) return floatArrayOf(0f, 0f, l)
    val d = maxC - minC
    val s = if (l > 0.5f) d / (2f - maxC - minC) else d / (maxC + minC)
    val h = when (maxC) {
        r -> 60f * (((g - b) / d) + if (g < b) 6f else 0f)
        g -> 60f * (((b - r) / d) + 2f)
        else -> 60f * (((r - g) / d) + 4f)
    }
    return floatArrayOf(h, s, l)
}

/** O(e, a, s) verbatim: HSL a Color. */
private fun hslToColor(h: Float, s: Float, l: Float, alpha: Float): Color {
    val hh = ((h % 360f) + 360f) % 360f / 60f
    val chroma = (1f - abs(2f * l - 1f)) * s
    val x = chroma * (1f - abs(hh % 2f - 1f))
    val (r1, g1, b1) = when {
        hh < 1f -> floatArrayOf(chroma, x, 0f)
        hh < 2f -> floatArrayOf(x, chroma, 0f)
        hh < 3f -> floatArrayOf(0f, chroma, x)
        hh < 4f -> floatArrayOf(0f, x, chroma)
        hh < 5f -> floatArrayOf(x, 0f, chroma)
        else -> floatArrayOf(chroma, 0f, x)
    }
    val m = l - chroma / 2f
    return Color(r1 + m, g1 + m, b1 + m, alpha)
}

/**
 * El corazon del motor: estado mutable de brasas + PRNGs + acumulador de
 * latido. advance(dtMs) acumula y ejecuta pasos de fisica a 48fps con paso
 * fijo 1/60, tal como hace el bucle rAF del original.
 */
private class FlamaEngine(seed: Int) {
    private val prngSeed = Mulberry32(seed)
    private val prngEmber = Mulberry32(7331)
    private val embers = ArrayList<Brasa>(EMBER_MAX + 1)
    private var accumulator = 0f
    private var elapsed = 0f

    fun advance(dtMs: Float): Float {
        accumulator += dtMs
        val ee = 1000f / FLAME_FPS
        var steps = 0
        while (accumulator >= ee && steps < 4) {
            accumulator -= ee
            physicsStep()
            steps++
        }
        if (steps == 4) accumulator = 0f
        elapsed += dtMs
        return elapsed
    }

    private fun physicsStep() {
        // spawn verbatim: P = (3 + 21 * $) / 60 por paso, tope 12 vivas.
        val d = currentEvolution
        val dollar = smoothDollar(d)
        if (embers.size < EMBER_MAX && prngEmber.next() < FLAME_STEP * (3f + 21f * dollar)) {
            spawn(dollar)
        }
        // fisica verbatim: y += vy*c, x += vx*c*(1 + clamp(-vy/40)), vy *= (1-.18c)
        for (e in embers) {
            e.life -= FLAME_STEP / e.maxLife
            if (e.life <= 0f) continue
            e.y += e.vy * FLAME_STEP
            val boost = 1f + min(2.5f, max(0f, -e.vy / 40f))
            e.x += e.vx * FLAME_STEP * boost
            e.vy *= 1f - 0.18f * FLAME_STEP
        }
        embers.removeAll { it.life <= 0f }
    }

    /** El spawn de brasas: tres zonas (centro/izquierda/derecha). */
    private fun spawn(dollar: Float) {
        val flame = currentFlame
        val q = flame.q
        val b = flame.b
        val gBase = flame.g
        val h2 = 0.5f + 0.5f * dollar
        val i = prngEmber.next()
        val (e, a, s) = when {
            i < 0.6f -> Triple(0.85f, 1f, 0f)
            i < 0.8f -> Triple(0.55f, 0.72f, -(0.2f * q) * h2)
            else -> Triple(0.55f, 0.68f, 0.22f * q * h2)
        }
        val o = 0.15f + 0.8f * prngEmber.next()
        val side = if (prngEmber.next() < 0.5f) -1f else 1f
        val d = flame.v + s * o * o
        val m2 = 1f + 0.15f * sin(o * Math.PI.toFloat())
        val taper = if (o > 0.92f) (1f - o) / 0.08f else 1f
        val u = q * e * 0.5f * ((1f - o).pow(1.4f) * m2 * taper)
        val p0 = gBase - o * b * a
        val n = d + side * u
        val palette = currentPalette
        val color = when {
            o < 0.25f -> lerpColor(palette.core, palette.innerHot, o / 0.25f)
            o < 0.6f -> lerpColor(palette.innerHot, palette.mid, (o - 0.25f) / 0.35f)
            else -> lerpColor(palette.mid, palette.outer, (o - 0.6f) / 0.4f)
        }
        val brasa = Brasa(
            x = n,
            y = p0,
            vx = (if (n == 0f) side else n.sign) * q * (0.015f + 0.04f * prngSeed.next()),
            vy = -(b * (0.12f + 0.14f * prngSeed.next())),
            flickerPhase = prngSeed.next() * 2f * Math.PI.toFloat(),
            r = q * (0.008f + 0.014f * prngSeed.next()),
            maxLife = 1.6f + 1.4f * prngSeed.next(),
            life = 1f,
            color = color,
        )
        if (embers.size >= EMBER_MAX) {
            embers.sortBy { it.life }
            embers.removeAt(0)
        }
        embers.add(brasa)
    }

    // Estado derivado de la evolucion (cacheado por frame de dibujo).
    var currentEvolution = 0.45f
        private set

    val currentFlame: FlameDims
        get() = FlameDims.of(currentEvolution)

    val currentPalette: Escala
        get() = paletteFor(currentEvolution)

    fun setEvolution(evolution: Float) {
        currentEvolution = evolution.coerceIn(0f, 1f)
    }

    val brasas: List<Brasa> get() = embers
}

private class FlameDims(val b: Float, val q: Float, val v: Float, val g: Float) {
    companion object {
        fun of(evolution: Float): FlameDims {
            val dollar = smoothDollar(evolution)
            val b = FLAME_H * (0.28f + 0.44f * dollar)
            return FlameDims(
                b = b,
                q = b / 1.6f,
                v = FLAME_W / 2f,
                g = 0.82f * FLAME_H,
            )
        }
    }
}

/** $ = smoothstep((D - .05) / .9) del original. */
private fun smoothDollar(d: Float): Float {
    val m = ((d - 0.05f) / 0.9f).coerceIn(0f, 1f)
    return m * m * (3f - 2f * m)
}

/** Ley zip: la posicion de paleta es la propia evolucion. */
private fun paletteFor(evolution: Float): Escala {
    val scale = escalaC()
    val z = evolution.coerceIn(0f, 0.9999f) * (scale.size - 1)
    val f = min(scale.size - 2f, floor(z))
    return lerpEscala(scale[f.toInt()], scale[f.toInt() + 1], z - f)
}

/**
 * El dibujo completo del cuerpo: halos, tres lenguas, nucleo, brasa base y
 * brasas. Todas las constantes son literales de flama.js escaladas al lienzo
 * 110 x 95 (k = dp de diseno a px fisicos).
 */
private fun DrawScope.drawFlame(
    engine: FlamaEngine,
    elapsedMs: Float,
    evolution: Float,
) {
    engine.setEvolution(evolution)
    val dollar = smoothDollar(evolution)
    val flame = engine.currentFlame
    val palette = engine.currentPalette

    // Ajuste HSL de la paleta: sat * N, luz * g; velos con alpha * (.5+.5$)
    val satN = 0.35f + 0.8f * dollar
    val lightG = 0.65f + 0.43f * dollar
    val veilMul = 0.5f + 0.5f * dollar

    fun adjust(c: Color, alphaMul: Float = 1f): Color {
        val hsl = rgbToHsl(c)
        return hslToColor(hsl[0], min(1f, hsl[1] * satN), min(1f, hsl[2] * lightG), c.alpha * alphaMul)
    }

    // LA LEY DEL ALFA AL CUADRADO (medida sobre el original renderizado):
    // el motor dibuja las auras como sprites W(color, [a, .5a, .2a, .07a,
    // .02a, 0]) y S(color, mult) multiplica SU alfa por el multiplicador —
    // el centro de cada aura vive en a·a (glow 0,0625, NO 0,25). Sin esta
    // ley el aura era 4x más fuerte y su corte en el 0,5 del radio se veía
    // como un ARO circular (la denuncia del Director). El original clava
    // auras tenues que mueren en la nada: aquí vive la misma verdad.
    fun aura(c: Color): Color = c.copy(alpha = c.alpha * c.alpha)

    val u = Escala(
        core = adjust(palette.core),
        innerHot = adjust(palette.innerHot),
        mid = adjust(palette.mid),
        outer = adjust(palette.outer),
        haze = aura(adjust(palette.haze, veilMul)),
        halo = aura(adjust(palette.halo, veilMul)),
        glow = aura(adjust(palette.glow, veilMul)),
        spark = adjust(palette.spark),
    )

    val timeScale = 0.6f + 0.7f * dollar        // H del original
    val wobble = 0.7f + 0.5f * dollar           // _ del original
    val tongueAlpha = 0.1f + 0.9f * dollar      // m del original
    val h2 = 0.5f + 0.5f * dollar
    val emberBright = 0.45f + 0.55f * dollar    // N final
    val emberSize = 0.7f + 0.5f * dollar        // g final

    val e = elapsedMs / FLAME_CYCLE_MS
    val a = e * timeScale

    val k = size.width / FLAME_W
    val b = flame.b
    val q = flame.q
    val v = flame.v
    val g = flame.g

    scale(k, k, pivot = Offset.Zero) {

        // La escala del Director (el transform del canon): la llama viste
        // 0.78 + 0.30 · intensidad/100, con pivote en el CENTRO de la caja
        // (transform-origin 50% 50% del div interior del fuente).
        val directorScale = 0.78f + 0.30f * evolution.coerceIn(0f, 1f)
        scale(directorScale, directorScale, pivot = Offset(FLAME_W / 2f, FLAME_H / 2f)) {

            // La VENTANA JUSTA: el lienzo 500 x (500 + 181) del modo 'full',
            // centrado y anclado a -181 del borde inferior, en coords de caja.
            // El halo respira DENTRO y muere en Transparent puro: sin borde.
            clipRect(
                left = -(CANVAS_W - FLAME_W) / 2f,
                top = FLAME_H - CANVAS_W,
                right = CANVAS_W - (CANVAS_W - FLAME_W) / 2f,
                bottom = FLAME_H + CANVAS_BOTTOM_OVERHANG,
            ) {

        // ── 1 · El aura: glow (440px) y haze (330px, centro bajado) ────────
        // LA LEY DEL DESVANECIDO: el original dibuja cada aura como sprite
        // DIFUMINADO (filter: blur(12 · br) del motor) — su degradado no
        // muere en el 0,5 exacto sino que respira una cola gaussiana
        // más allá, hasta el Transparent PURO. Sin esa cola el corte se
        // viste de aro: aquí la cola vive (cero borde circular).
        val glowRadius = 2f * max(FLAME_W, FLAME_H)
        drawCircle(
            brush = Brush.radialGradient(
                colorStops = arrayOf(
                    0f to u.glow,
                    0.12f to u.glow.copy(alpha = 0.5f * u.glow.alpha),
                    0.24f to u.glow.copy(alpha = 0.2f * u.glow.alpha),
                    0.36f to u.glow.copy(alpha = 0.07f * u.glow.alpha),
                    0.45f to u.glow.copy(alpha = 0.02f * u.glow.alpha),
                    0.50f to u.glow.copy(alpha = 0.008f * u.glow.alpha),
                    0.56f to u.glow.copy(alpha = 0.003f * u.glow.alpha),
                    0.63f to Color.Transparent,
                ),
                center = Offset(v, g - 0.4f * b),
                radius = glowRadius,
            ),
            center = Offset(v, g - 0.4f * b),
            radius = glowRadius,
        )
        val hazeRadius = 1.5f * max(FLAME_W, FLAME_H)
        drawCircle(
            brush = Brush.radialGradient(
                colorStops = arrayOf(
                    0f to u.haze,
                    0.15f to u.haze.copy(alpha = 0.5f * u.haze.alpha),
                    0.30f to u.haze.copy(alpha = 0.2f * u.haze.alpha),
                    0.42f to u.haze.copy(alpha = 0.07f * u.haze.alpha),
                    0.48f to u.haze.copy(alpha = 0.02f * u.haze.alpha),
                    0.53f to u.haze.copy(alpha = 0.008f * u.haze.alpha),
                    0.59f to u.haze.copy(alpha = 0.003f * u.haze.alpha),
                    0.66f to Color.Transparent,
                ),
                center = Offset(v, g - 0.35f * b + 0.2f * hazeRadius),
                radius = hazeRadius,
            ),
            center = Offset(v, g - 0.35f * b + 0.2f * hazeRadius),
            radius = hazeRadius,
        )

        // ── 2 · Las lenguas: main (p), izquierda (x), derecha (f) ──────────
        val mainTongue = tonguePath(v, 0.85f, 1f, 0f, 0f, 0.1f * q, a, wobble, b, q, g)
        val leftTongue = tonguePath(
            v - 0.2f * q * h2, 0.55f, 0.72f, 1.1f, -(0.2f * q) * h2, 0.08f * q, a, wobble, b, q, g,
        )
        val rightTongue = tonguePath(
            v + 0.2f * q * h2, 0.55f, 0.68f, 2.3f, 0.22f * q * h2, 0.08f * q, a, wobble, b, q, g,
        )

        // halos por lengua (sprite o del original: 320px escalado a 1.5 * tam)
        listOf(leftTongue to tongueAlpha, rightTongue to tongueAlpha, mainTongue to 1f).forEach { (t, alpha) ->
            val bounds = t.bounds
            val cx = (bounds.left + bounds.right) / 2f
            val cy = (bounds.top + bounds.bottom) / 2f
            val r = 1.5f * max(bounds.right - bounds.left, bounds.bottom - bounds.top)
            drawCircle(
                brush = Brush.radialGradient(
                    colorStops = arrayOf(
                        0f to u.halo,
                        0.15f to u.halo.copy(alpha = 0.5f * u.halo.alpha),
                        0.3f to u.halo.copy(alpha = 0.2f * u.halo.alpha),
                        0.42f to u.halo.copy(alpha = 0.07f * u.halo.alpha),
                        0.48f to u.halo.copy(alpha = 0.02f * u.halo.alpha),
                        0.53f to u.halo.copy(alpha = 0.008f * u.halo.alpha),
                        0.59f to u.halo.copy(alpha = 0.003f * u.halo.alpha),
                        0.66f to Color.Transparent,
                    ),
                    center = Offset(cx, cy),
                    radius = r,
                ),
                center = Offset(cx, cy),
                radius = r,
                alpha = alpha,
            )
        }

        // bandas de color (degradado vertical de maxY a minY).
        // LA LEY DEL FILTRO (FASE 4 · la cura del «cono difuso»): el original
        // dibuja cada banda con T.filter = blur(e · w · br) — un desenfoque
        // de ~e · br CSS px (br = r/165 = 0,89 en la llama de la home).
        // La Fase 3 multiplicaba el radio de taps por k (la densidad) DENTRO
        // del scale(k): el desenfoque se escalaba DOS veces (±10,6px físicos
        // por banda) y las lenguas morían en papilla — el «cono difuso» del
        // Redmi real. LA CURA: el spread vive en px DE DISEÑO (el scale lo
        // lleva a físicos él solo): e·br ≈ 2,2–2,7px de diseño, la silueta
        // orgánica de la flama respira NÍTIDA con su degradado ámbar.
        fun band(t: TongueResult, colors: List<Color>, stops: List<Float>, alpha: Float, blurE: Float) {
            val bounds = t.bounds
            val brush = Brush.verticalGradient(
                // colorStops es vararg: se entrega como Array (mismo patron
                // que los colorStops = arrayOf(...) de arriba).
                colorStops = stops.zip(colors) { s, c -> s to c }.toTypedArray(),
                startY = bounds.bottom,
                endY = bounds.top,
            )
            val spread = blurE * FLAME_BLUR_BR
            for (tap in BLUR_TAPS) {
                translate(tap[0] * spread, tap[1] * spread) {
                    drawPath(t.path, brush, alpha = alpha / BLUR_TAPS.size)
                }
            }
        }

        band(
            leftTongue,
            listOf(u.mid, u.innerHot, u.outer.copy(alpha = 0f)),
            listOf(0f, 0.55f, 1f),
            tongueAlpha,
            blurE = 3f,
        )
        band(
            rightTongue,
            listOf(u.mid, u.innerHot, u.outer.copy(alpha = 0f)),
            listOf(0f, 0.55f, 1f),
            tongueAlpha,
            blurE = 3f,
        )
        band(
            mainTongue,
            listOf(u.outer, u.mid, u.innerHot, u.innerHot.copy(alpha = 0f)),
            listOf(0f, 0.4f, 0.8f, 1f),
            1f,
            blurE = 2.5f,
        )

        // ── 3 · El nucleo: radial (core -> innerHot .85 -> 0) en su lengua ──
        val coreTongue = tonguePath(v, 0.32f, 0.62f, 0.4f, 0f, 0.04f * q, a, wobble, b, q, g)
        val cb = coreTongue.bounds
        val coreCx = (cb.left + cb.right) / 2f
        val coreCy = cb.top + 0.85f * (cb.bottom - cb.top)
        val coreR = min(cb.right - cb.left, cb.bottom - cb.top)
        clipPath(coreTongue.path) {
            drawCircle(
                brush = Brush.radialGradient(
                    colorStops = arrayOf(
                        0f to u.core,
                        0.55f to u.innerHot.copy(alpha = 0.85f),
                        1f to u.innerHot.copy(alpha = 0f),
                    ),
                    center = Offset(coreCx, coreCy),
                    radius = coreR,
                ),
                center = Offset(coreCx, coreCy),
                radius = coreR,
            )
        }

        // ── 4 · La brasa de la base: elipse 0.25q x 0.04B ──────────────────
        val emberRx = 0.25f * q
        val emberRy = 0.04f * b
        val baseCy = g - 0.02f * b
        val basePath = Path().apply {
            addOval(
                androidx.compose.ui.geometry.Rect(
                    left = v - emberRx,
                    top = baseCy - emberRy,
                    right = v + emberRx,
                    bottom = baseCy + emberRy,
                ),
            )
        }
        val baseR = 0.5f * min(emberRx * 2f, emberRy * 2f)
        clipPath(basePath) {
            drawCircle(
                brush = Brush.radialGradient(
                    colorStops = arrayOf(
                        0f to u.core,
                        0.55f to u.innerHot.copy(alpha = 0.6f),
                        1f to u.innerHot.copy(alpha = 0f),
                    ),
                    center = Offset(v, baseCy),
                    radius = baseR,
                ),
                center = Offset(v, baseCy),
                radius = baseR,
            )
        }

        // ── 5 · Las brasas: gradientes radiales con flicker de 14pi ────────
        val flickerTime = e
        for (brasa in engine.brasas) {
            if (brasa.life <= 0f) continue
            val fade = when {
                brasa.life < 0.1f -> brasa.life / 0.1f
                brasa.life > 0.75f -> (1f - brasa.life) / 0.25f
                else -> 1f
            }
            val s = (0.55f + 0.45f * sin(flickerTime * EMBER_FLICKER + brasa.flickerPhase)) *
                fade * 0.9f * emberBright
            if (s <= 0.004f) continue
            val radius = 2f * brasa.r * emberSize
            drawCircle(
                brush = Brush.radialGradient(
                    colorStops = arrayOf(
                        0f to brasa.color.copy(alpha = s.coerceIn(0f, 1f)),
                        0.4f to brasa.color.copy(alpha = 0.4f * s.coerceIn(0f, 1f)),
                        1f to brasa.color.copy(alpha = 0f),
                    ),
                    center = Offset(brasa.x, brasa.y),
                    radius = radius,
                ),
                center = Offset(brasa.x, brasa.y),
                radius = radius,
            )
        }
            } // clipRect de la VENTANA JUSTA
        } // escala del Director
    } // scale(k) del lienzo de diseno
}

/** Resultado de una lengua: su Path y los bounds para halos y bandas. */
private class TongueResult(val path: Path, val bounds: androidx.compose.ui.geometry.Rect)

/**
 * La lengua verbatim: 12 segmentos, perfil de anchura 1+.15sin(pi*l),
 * caida (1-l)^1.4 con afilado de punta (l > .92), wobble de 4 octavas
 * (.5/.28/.14/.07 a 1/2.1/4.3/8.7 con desfases 6l/13l/27l/53l y +1.7 en
 * el borde derecho), deriva cuadratica de la base y jitter vertical
 * sin(2pi*a + 3.1l + fase) * altura * .015.
 */
private fun tonguePath(
    cx: Float,
    scaleW: Float,
    heightScale: Float,
    phase: Float,
    offset: Float,
    wob: Float,
    a: Float,
    wobble: Float,
    b: Float,
    q: Float,
    g: Float,
): TongueResult {
    val halfW = q * scaleW
    val height = b * heightScale
    val baseCx = cx + offset
    val tipY = g - height

    val left = ArrayList<Offset>(12)
    val right = ArrayList<Offset>(12)
    var minX = Float.MAX_VALUE
    var minY = Float.MAX_VALUE
    var maxX = -Float.MAX_VALUE
    var maxY = -Float.MAX_VALUE

    val twoPi = 2f * Math.PI.toFloat()
    for (s in 0..11) {
        val l = s / 11f
        val profile = 1f + 0.15f * sin(l * Math.PI.toFloat())
        var fall = (1f - l).pow(1.4f) * profile
        if (l > 0.92f) fall *= (1f - l) / 0.08f
        val hw = 0.5f * halfW * fall
        val p2 = wob * wobble * (0.3f + 0.7f * l)
        val xPh = a * twoPi + phase
        fun sway(extra: Float): Float {
            val x2 = xPh + extra
            return (
                0.5f * sin(x2 + 6f * l) +
                    0.28f * sin(2.1f * x2 + 13f * l) +
                    0.14f * sin(4.3f * x2 + 27f * l) +
                    0.07f * sin(8.7f * x2 + 53f * l)
                ) * p2
        }
        val f = sway(0f)
        val rv = sway(1.7f)
        val drift = (baseCx - cx) * l * l
        val nx = cx + drift
        val jitter = sin(a * twoPi + 3.1f * l + phase) * height * 0.015f
        val y = g - l * height + jitter
        val lp = Offset(nx - hw + f, y)
        val rp = Offset(nx + hw + rv, y)
        left.add(lp)
        right.add(rp)
        if (lp.x < minX) minX = lp.x
        if (rp.x > maxX) maxX = rp.x
        if (y < minY) minY = y
        if (y > maxY) maxY = y
    }

    val path = Path()
    path.moveTo(left[0].x, left[0].y)
    for (i in 0 until 11) {
        val m = Offset((left[i].x + left[i + 1].x) / 2f, (left[i].y + left[i + 1].y) / 2f)
        path.quadraticTo(left[i].x, left[i].y, m.x, m.y)
    }
    val tipWobble = sin(a * twoPi + phase + 1.4f) * wob * 0.5f * wobble
    path.quadraticTo(left[11].x, left[11].y, baseCx + tipWobble, tipY)
    if (baseCx + tipWobble < minX) minX = baseCx + tipWobble
    if (baseCx + tipWobble > maxX) maxX = baseCx + tipWobble
    if (tipY < minY) minY = tipY
    for (i in 11 downTo 1) {
        val m = Offset((right[i].x + right[i - 1].x) / 2f, (right[i].y + right[i - 1].y) / 2f)
        path.quadraticTo(right[i].x, right[i].y, m.x, m.y)
    }
    val baseRound = 0.7f * (abs(right[0].x - left[0].x) / 2f)
    path.cubicTo(
        right[0].x, right[0].y + baseRound,
        left[0].x, left[0].y + baseRound,
        left[0].x, left[0].y,
    )
    path.close()

    return TongueResult(path, androidx.compose.ui.geometry.Rect(minX, minY, maxX, max(maxY, g)))
}

// ── LA LEY DEL COLOR DEL NUMERO (b() de flama.js, ley zip) ────────────────

/** Ley del numero: color + glow (12px) + soft (24px). */
internal class FireNumberLaw(val color: Color, val glow: Float, val soft: Float)

private val RAMP_ZIP = listOf(
    Color(0xFFE0421B),
    Color(0xFFFF6A1A),
    Color(0xFFFF8A1F),
    Color(0xFFFFB53D),
    Color(0xFF7AC8FF),
)

/**
 * colorNumero verbatim (ley zip): rampa de 5 tonos por nivel 0..100 y alpha
 * de glow por tramos (>=76: .7, >=51: .5, >=26: .35, >=6: .2, resto .15).
 */
internal fun fireNumberColor(nivel: Int): FireNumberLaw {
    val n = nivel.coerceIn(0, 100)
    val t = (n / 100f) * (RAMP_ZIP.size - 1)
    val low = if (n <= 5) 0 else min(RAMP_ZIP.size - 2f, floor(t)).toInt()
    val frac = if (n <= 5) 0f else t - low
    val color = lerpColor(RAMP_ZIP[low], RAMP_ZIP[low + 1], frac)
    val glow = when {
        n >= 76 -> 0.7f
        n >= 51 -> 0.5f
        n >= 26 -> 0.35f
        n >= 6 -> 0.2f
        else -> 0.15f
    }
    return FireNumberLaw(color = color, glow = glow, soft = glow * 0.5f)
}

/** Resuelve la Y de una curva cubica de bezier para x en [0,1]. */
internal fun cubicBezierY(x1: Float, y1: Float, x2: Float, y2: Float, x: Float): Float {
    if (x <= 0f) return 0f
    if (x >= 1f) return 1f
    var lo = 0f
    var hi = 1f
    var t = x
    repeat(14) {
        val cx = 3f * x1 * t * (1f - t) * (1f - t) + 3f * x2 * t * t * (1f - t) + t * t * t
        if (abs(cx - x) < 1e-4f) {
            return bezierY(t, y1, y2)
        }
        if (cx < x) lo = t else hi = t
        t = (lo + hi) / 2f
    }
    return bezierY(t, y1, y2)
}

private fun bezierY(t: Float, y1: Float, y2: Float): Float =
    3f * y1 * t * (1f - t) * (1f - t) + 3f * y2 * t * t * (1f - t) + t * t * t
