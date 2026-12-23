package com.fuego.launcher.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import com.fuego.launcher.ui.screens.DrawerScreen
import com.fuego.launcher.ui.screens.HojaPases
import com.fuego.launcher.ui.screens.HomeScreen
import com.fuego.launcher.ui.state.HomeUiEvent
import com.fuego.launcher.ui.state.HomeUiState
import com.fuego.launcher.ui.theme.FuegoColor
import kotlinx.coroutines.launch

/**
 * FUEGO · LA CASA DE DOS PÁGINAS (FASE 3 · C) — v17.9.14 · LA DIRECCIÓN
 * DE VERDAD (ajuste quirúrgico ② del Redmi).
 *
 * HorizontalPager de DOS páginas, 100 % nativo, remapeado a la ley del
 * original: el bundle r85 (f-safe · onPointerUp, offset ~85841) dicta
 *   |dx|>60 && |dx|>1.5|dy|  →  dx>0 ? r("drawer") : r("league")
 * — el CAJÓN nace con swipe hacia la DERECHA (el dedo viaja de izquierda
 * a derecha). El pager viste esa ley:
 *   · Página 0 (IZQUIERDA) — EL CAJÓN de apps completo (FASE C: buscador,
 *     secciones, riel A-Z, hoja del long-press).
 *   · Página 1 (DERECHA, página inicial) — LA HOME completa (FASE B:
 *     tres zonas, insets reales, escala de diseño --fp-s).
 * Así el dedo de izquierda a derecha arrastra la casa y el cajón entra
 * con la transición fluida del pager (finger-follow 1:1), y el swipe
 * hacia la izquierda sobre la home ya NO abre nada (el original abre la
 * LIGA ahí — la liga nativa aún no nace; su página llegará con su ronda).
 *
 * El botón ATRÁS del sistema vive en la página 0 (el cajón): vuelve
 * SUAVEMENTE a la página 1 (la home — r89 «la casa veloz»), jamás cierra
 * el launcher. El ghost «— elegir —» de la home abre el cajón en modo
 * elegir para su ranura; abrir una app (o fijarla) desde el cajón
 * devuelve la casa a su página 1 con el buscador limpio.
 */
@Composable
fun CasaRoot(
    state: HomeUiState,
    onEvent: (HomeUiEvent) -> Unit,
    modifier: Modifier = Modifier,
) {
    // v17.9.14 · LA DIRECCIÓN: el cajón vive en la 0 y la casa nace en la 1.
    val pager = rememberPagerState(initialPage = 1, pageCount = { 2 })
    val scope = rememberCoroutineScope()

    fun openDrawer() {
        scope.launch { pager.animateScrollToPage(0) }
    }

    fun goHome(clearDrawer: Boolean) {
        if (clearDrawer) onEvent(HomeUiEvent.GoHome)
        scope.launch { pager.animateScrollToPage(1) }
    }

    // ATRÁS: en el cajón (página 0), la casa vuelve suavemente (jamás cierra).
    BackHandler(enabled = pager.currentPage == 0) {
        goHome(clearDrawer = true)
    }

    Box(
        modifier = modifier
            .fillMaxSize()
            .background(FuegoColor.Bg)
            // v17.9.12 · LA SEMÁNTICA DE RECURSOS VIVE EN LA RAÍZ DE LA CASA:
            // la HOJA DE PASES respira FUERA del pager y sus testTags
            // (pa-sheet, pa-dosis, pa-token-*) deben leerse en uiautomator
            // como resource-id (la captura 07 los exige).
            .semantics { testTagsAsResourceId = true },
    ) {
        HorizontalPager(
            state = pager,
            modifier = Modifier
                .fillMaxSize(),
        ) { page ->
            if (page == 1) {
                HomeScreen(
                    state = state,
                    onEvent = onEvent,
                    onOpenDrawer = { slot ->
                        if (slot >= 0) onEvent(HomeUiEvent.PickForSlot(slot))
                        openDrawer()
                    },
                )
            } else {
                DrawerScreen(
                    state = state,
                    onEvent = { event ->
                        when (event) {
                            // La app nace y la casa vuelve a su home (la ley
                            // del original: buscador limpio, página de la casa).
                            // v17.9.12: el sello PASE NO pasa por aquí — el
                            // ViewModel abre la HOJA NUEVA y el cajón queda
                            // debajo de ella (goHome se reserva para nacer).
                            is HomeUiEvent.OpenDrawerApp -> {
                                if (event.app.state != com.fuego.launcher.ui.state.DrawerAppState.TOLL) {
                                    onEvent(event)
                                    goHome(clearDrawer = false)
                                } else {
                                    onEvent(event)
                                }
                            }
                            // La ranura pidió su app y la vistió: a casa.
                            is HomeUiEvent.AssignFavorite -> {
                                onEvent(event)
                                goHome(clearDrawer = false)
                            }
                            else -> onEvent(event)
                        }
                    },
                    onGoHome = { goHome(clearDrawer = true) },
                )
            }
        }

        // ── v17.9.12 · LA HOJA DE PASES NUEVA (el defecto ⑤ del Redmi) ─
        // Toca una fila con sello PASE y LA HOJA respira sobre el cajón:
        // los tokens circulares, las cuatro dosis, TU MEDIDA con su
        // «Próximamente», la frase y el CANCELAR. ATRÁS la cierra — jamás
        // cierra la casa ni nace la hoja vieja del motor.
        val passesApp = state.drawer.passesApp
        if (passesApp != null) {
            BackHandler(enabled = true) {
                onEvent(HomeUiEvent.ClosePassesSheet)
            }
            HojaPases(
                app = passesApp,
                fire = state.fire,
                phrase = state.anchor.phrase,
                // v18.0.0 · el aliento respira la FOTO ANCLA de la casa y el
                // ritual vive en el estado del cajón.
                photoPath = state.anchor.photoPath,
                passStep = state.drawer.passStep,
                passDosis = state.drawer.passDosis,
                // v17.9.14 · el recibo muestra el FUEGO REAL (antes → después
                // de la dosis, congelado en el estado) y su animación manda
                // la concesión al terminar.
                fuegoAntes = state.drawer.passFuegoAntes,
                fuegoDespues = state.drawer.passFuegoDespues,
                onEvent = onEvent,
                modifier = Modifier.align(Alignment.Center),
            )
        }
    }
}
