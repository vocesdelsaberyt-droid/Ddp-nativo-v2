package com.fuego.launcher.ui.theme

import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.foundation.layout.WindowInsets
// v17.9.5 · CI-FIX: statusBars/navigationBars son EXTENSIONES de
// WindowInsets.Companion — sin estos imports el compilador no resuelve
// la referencia y arrastra cascadas de inferencia (maxOf sobre un tipo
// muerto). La receta de la documentación de Compose (layouts insets).
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.statusBars
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/**
 * FUEGO · LA VERDAD DE LOS INSETS (FASE 4).
 *
 * La casa respira los aires del sistema (f-screen fp-native: arriba
 * max(sat, 10), abajo max(nav, 8)) — PERO la ventana de la Fase 3
 * demostró que confiar solo en WindowInsets es frágil: en el Redmi
 * físico del Director el decor NO vivía edge-to-edge y los insets
 * se CONTABAN DOS VECES (24 arriba y 48 abajo de más), aplastando la
 * foto del ancla y hundiendo el reloj (el «hueco negro muerto»).
 *
 * LA LEY NUEVA:
 *   1. HomeActivity FUERZA el cristal real (WindowCompat.
 *      setDecorFitsSystemWindows(false) + tema shortEdges): el contenido
 *      nace bajo las barras y los insets se cuentan UNA sola vez.
 *   2. Las pantallas leen los insets por ESTA indirección: el
 *      CompositionLocal permite al banco de tests de paridad visual
 *      (VisualParityTest) clavar la verdad física de cada perfil
 *      (24/48 en el Redmi P1, 16 de gestos en P2...) y medir la
 *      geometría SIN depender del simulacro de barras de Robolectric.
 */
class FuegoInsets internal constructor(
    /** Aire superior real (barra de estado; mínimo 10dp del CSS). */
    val top: Dp,
    /** Aire inferior real (navbar de 3 botones o gestos; mínimo 8dp). */
    val bottom: Dp,
)

/** La verdad viva de los insets del cristal, en dp. */
@Composable
fun fuegoInsets(): FuegoInsets {
    // El banco de tests clava su propia verdad (P1: 24/48, P2: 10/16...).
    LocalFuegoInsetsOverride.current?.let { return it }
    val density = LocalDensity.current
    val sat = with(density) { WindowInsets.statusBars.getTop(this).toDp() }
    val nav = with(density) { WindowInsets.navigationBars.getBottom(this).toDp() }
    // v17.9.5 · CI-FIX: comparación explícita en lugar de maxOf(Dp, Dp)
    // — misma ley del CSS (max(sat,10) / max(nav,8)) sin depender de la
    // resolución genérica de Comparable sobre value classes.
    return FuegoInsets(
        top = if (sat > 10.dp) sat else 10.dp,
        bottom = if (nav > 8.dp) nav else 8.dp,
    )
}

/** Override de los insets: SOLO el banco de tests lo viste. */
val LocalFuegoInsetsOverride = staticCompositionLocalOf<FuegoInsets?> { null }
