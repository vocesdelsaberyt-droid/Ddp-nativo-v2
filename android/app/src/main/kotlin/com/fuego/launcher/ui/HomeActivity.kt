package com.fuego.launcher.ui

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
// v17.9.5 · EL CALOR DE LA BÓVEDA (glifos pre-forjados en segundo plano)
import androidx.lifecycle.lifecycleScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.fuego.launcher.FireState
import com.fuego.launcher.MuroService
import com.fuego.launcher.ui.state.HomeViewModel
import com.fuego.launcher.ui.theme.DESIGN_WIDTH
import com.fuego.launcher.ui.theme.FuegoTheme
import com.fuego.launcher.ui.theme.LocalDesignScale

/**
 * FUEGO · HomeActivity (FASE 4 — LA CASA DE VERDAD).
 *
 * LA LEY DEL CRISTAL (la cura del «hueco negro muerto», defecto 6 de las
 * capturas reales): la Fase 3 llamaba enableEdgeToEdge() pero el decor del
 * Redmi físico SEGUIA ajustándose a las barras — la ventana nacía DEBAJO
 * de la barra de estado y el padding manual de insets contaba el aire DOS
 * VECES (24 arriba y 48 abajo de más): el reloj caía 24dp, la foto del
 * ancla perdía 72dp y su hueco moría en negro puro (324dp medidos en la
 * captura). LA CURA ES DOBLE:
 *   1. WindowCompat.setDecorFitsSystemWindows(window, false) EXPLÍCITO,
 *      llamado ANTES de setContent (la receta que no depende del tema ni
 *      del fabricante — MIUI/HyperOS incluido).
 *   2. El tema shortEdges (values-v27): el notch respira dentro de la casa.
 * Los insets se leen UNA sola vez (FuegoInsets) y la foto del ancla
 * recupera TODO su aire elástico (weight 1f): cero hueco muerto.
 *
 * FASE 4 · INTEGRACIÓN TOTAL:
 *   · LAUNCHER PRINCIPAL REAL: CATEGORY_HOME en el manifest — Android la
 *     ofrece como casa al pulsar HOME, con su ciclo de vida completo
 *     (clearTaskOnLaunch para renacer limpia tras cada vuelta).
 *   · ANFITRIÓN DEL MOTOR: al empezar (onStart) arranca el Muro si el
 *     núcleo lo tiene armado y drena las colas de contabilidad diferida
 *     (drainVolverFuegos · drainCardPassGrants · drainPeajeExits): el
 *     contrato de FireStateBridge dice que las drena «el HOST que las
 *     procesa» — con Compose como casa, la casa las cuenta.
 */
class HomeActivity : ComponentActivity() {

    private val viewModel: HomeViewModel by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // LA PUERTA DEL CRISTAL: primero se abre la ventana de par en par,
        // después nace el contenido — el orden ES la ley (el decor decide
        // su ajuste en el primer pase de layout).
        WindowCompat.setDecorFitsSystemWindows(window, false)
        enableEdgeToEdge()
        // v17.9.8 · LA CASA A SANGRA (el original v17.9.2 no tiene barras):
        // el reloj nace a 10dp del cristal, no 48 — la causa raíz del bloque
        // hundido y de la foto apaisada era el aire de la barra de estado
        // contado dos veces. Inmersivo con retorno transitorio al swipe.
        hideSystemBars()
        // v17.9.5 · EL CALOR DE LA BÓVEDA: los 49 glifos r80 + los glifos
        // de cristal se forjan en segundo plano AL NACER LA CASA. Cuando
        // el cajón abra (o el monkey del CI lo flingee), cada fila viste
        // su mundo desde la bóveda caliente: cero PathParser ni construcción
        // de vectores en el hilo de la UI bajo presión (el ANR del
        // FocusEvent en un runner cargado lo delató: el forje en frío
        // robaba segundos al cristal justo cuando más se le pedía).
        lifecycleScope.launch(Dispatchers.Default) {
            runCatching {
                com.fuego.launcher.ui.components.FuegoGlyphLaw.Worlds.keys.forEach {
                    com.fuego.launcher.ui.components.FuegoGlyphLaw.glyph(it)
                }
                com.fuego.launcher.ui.components.FuegoChrome.Paths.keys.forEach {
                    com.fuego.launcher.ui.components.FuegoChrome.glyph(it)
                }
            }
        }
        setContent {
            // LA ESCALA DE DISEÑO (ley --fp-s): el ancho real ÷ 393.
            val screenWidthDp = LocalConfiguration.current.screenWidthDp
            val scale = (screenWidthDp / DESIGN_WIDTH).coerceIn(0.5f, 1.6f)
            // LA FUENTE ACOTADA: densidad real, fuente jamás gigante.
            val base = LocalDensity.current
            CompositionLocalProvider(
                LocalDesignScale provides scale,
                LocalDensity provides Density(
                    density = base.density,
                    fontScale = base.fontScale.coerceIn(0.85f, 1.15f),
                ),
            ) {
                FuegoTheme {
                    val state by viewModel.uiState.collectAsStateWithLifecycle()
                    CasaRoot(
                        state = state,
                        onEvent = viewModel::onEvent,
                    )
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        // Las barras pueden volver tras un swipe/diálogo del sistema: la
        // casa las vuelve a vestir en cada retorno (inmersivo estable).
        hideSystemBars()
    }

    /** Oculta estado + navegación con retorno transitorio al swipe. */
    private fun hideSystemBars() {
        runCatching {
            WindowCompat.getInsetsController(window, window.decorView).apply {
                hide(WindowInsetsCompat.Type.statusBars() or WindowInsetsCompat.Type.navigationBars())
                systemBarsBehavior =
                    WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        }
    }

    override fun onStart() {
        super.onStart()
        viewModel.onActive()
        // ── FASE 4 · EL ANFITRIÓN DEL MOTOR ───────────────────────────────
        // El muro vive aunque la casa Flutter duerma: si el núcleo tiene
        // paredes armadas, el guardián renace con la casa nativa (la
        // llamada es idempotente: el servicio re-evalúa y para solo).
        runCatching { MuroService.start(applicationContext) }
            .onFailure { android.util.Log.w("Fuego/Home", "muro no arrancó: ${it.message}") }
        // Las colas diferidas del núcleo (vuelta-al-fuego, pases de carta,
        // salidas del peaje) se drenan al volver a la casa: quien abre la
        // puerta, cuenta a los que entraron.
        runCatching { FireState.drainVolverFuegos() }
        runCatching { FireState.drainCardPassGrants() }
        runCatching { FireState.drainPeajeExits() }
    }

    override fun onStop() {
        viewModel.onIdle()
        super.onStop()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // La casa ya vive: una ruta (fuego://ajustes · liga · peaje...) solo
        // despierta al motor Flutter — el que manda ahí es MainActivity.
    }
}
