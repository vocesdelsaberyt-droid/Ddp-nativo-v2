package com.fuego.launcher.ui.theme

import android.provider.Settings
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.ui.platform.LocalContext
import kotlin.math.roundToInt

/**
 * FUEGO · Sistema de movimiento (Tablas 10 y 12 #4 de la auditoría).
 *
 * Las seis curvas del CSS se trasladan con CubicBezierEasing con los mismos
 * cuatro valores, sin conversión (Tabla 11). Las duraciones dominantes
 * medidas en 51d0331947ee28d9.r85.css: 500/550 ms para apariciones,
 * 320/480 ms para hojas y 140/170 ms para microinteracción de fila.
 *
 * La casa declara prefers-reduced-motion: la versión nativa lee
 * Settings.Global.ANIMATOR_DURATION_SCALE y TRANSITION_ANIMATION_SCALE y
 * apaga brillos y respiraciones cuando el usuario lo pide, además de
 * escalar las duraciones por el mismo factor que el resto del sistema.
 */
object FuegoMotion {

    /** cubic-bezier(.215,.61,.355,1): estándar de la casa (37 usos). */
    val Standard = CubicBezierEasing(0.215f, 0.61f, 0.355f, 1f)

    /** cubic-bezier(.22,.9,.32,1): entrada rápida con freno largo. */
    val Brake = CubicBezierEasing(0.22f, 0.9f, 0.32f, 1f)

    /** cubic-bezier(.34,1.56,.64,1): rebote de iconos y chips. */
    val Bounce = CubicBezierEasing(0.34f, 1.56f, 0.64f, 1f)

    /** cubic-bezier(.22,1,.36,1): énfasis y aparición de tarjetas. */
    val Emphasis = CubicBezierEasing(0.22f, 1f, 0.36f, 1f)

    /** cubic-bezier(.45,0,.25,1): barrido de brillo del número (destello). */
    val Sweep = CubicBezierEasing(0.45f, 0f, 0.25f, 1f)

    /** cubic-bezier(.2,.6,.4,1): transición de opacidad residual. */
    val Residual = CubicBezierEasing(0.2f, 0.6f, 0.4f, 1f)

    // ── Duraciones dominantes (ms) ────────────────────────────────────────
    /** .home-apps-inner / .anchor-phrase / .home-divider.down: 0,6 s. */
    const val DUR_REVEAL = 600

    /** Apariciones generales: 0,5 s. */
    const val DUR_APPEAR = 500

    /** Apariciones largas: 0,55 s. */
    const val DUR_APPEAR_LONG = 550

    /** Entrada de hoja: 0,5 s curva estándar (0,32 s de salida). */
    const val DUR_SHEET_IN = 500

    /** Salida de hoja: 0,32 s. */
    const val DUR_SHEET_OUT = 320

    /** .fav-row transition transform: 0,17 s curva estándar. */
    const val DUR_ROW = 170

    /** Microinteracción de fila: 0,14 s. */
    const val DUR_ROW_PRESS = 140

    /** @keyframes actionbar-in: 0,22 s. */
    const val DUR_ACTIONBAR = 220

    /** @keyframes dock-flash-in: 0,2 s (scale .94 a 1). */
    const val DUR_DOCK_FLASH = 200

    /** @keyframes badgeBreath: 2,2 s infinito. */
    const val DUR_BADGE = 2200

    /** @keyframes destello-sweep: 8,5 s infinito. */
    const val DUR_DESTELLO = 8500

    /** action-progress: 6 s lineal (cierre automático de la barra). */
    const val DUR_ACTION_TIMEOUT = 6000
}

/**
 * Escala de movimiento leída del sistema: el mismo criterio que la casa
 * aplica con prefers-reduced-motion, resuelto de forma nativa.
 */
@Immutable
data class MotionScale(
    val animator: Float,
    val transition: Float,
) {
    /** Movimiento reducido: el usuario apagó las animaciones del sistema. */
    val reduced: Boolean get() = animator <= 0f || transition <= 0f

    companion object {
        val Default = MotionScale(1f, 1f)
    }
}

/** Escala viva del sistema, leída una vez por composición de la app. */
val LocalFuegoMotion = staticCompositionLocalOf { MotionScale.Default }

/**
 * Lee Settings.Global.ANIMATOR_DURATION_SCALE y
 * TRANSITION_ANIMATION_SCALE (la preferencia nativa equivalente a
 * prefers-reduced-motion) para respetar la misma ley de la casa.
 */
@Composable
fun rememberFuegoMotion(): MotionScale {
    val context = LocalContext.current
    return remember {
        val resolver = context.contentResolver
        val animator = Settings.Global.getFloat(
            resolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f,
        )
        val transition = Settings.Global.getFloat(
            resolver, Settings.Global.TRANSITION_ANIMATION_SCALE, 1f,
        )
        MotionScale(animator, transition)
    }
}

/** Duración escalada por la preferencia del sistema (0 = instantáneo). */
fun motionDuration(baseMs: Int, scale: MotionScale): Int =
    (baseMs * minOf(scale.animator, scale.transition)).roundToInt().coerceAtLeast(0)
