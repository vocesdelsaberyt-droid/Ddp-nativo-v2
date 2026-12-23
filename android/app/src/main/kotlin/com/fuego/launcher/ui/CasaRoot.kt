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
 * FUEGO · LA CASA DE DOS PÁGINAS (FASE 3 · C).
 *
 * HorizontalPager de DOS páginas, 100% nativo:
 *   · Página 0 (izquierda) — LA HOME completa (FASE B: tres zonas,
 *     insets reales, escala de diseño --fp-s).
 *   · Página 1 (derecha, swipe hacia la izquierda) — EL CAJÓN de apps
 *     completo (FASE C: buscador, secciones, riel A-Z, hoja del
 *     long-press con FIJAR/INFO/DESINSTALAR/NOMBRE).
 *
 * El botón ATRÁS del sistema vive en la página 1: vuelve SUAVEMENTE a la
 * página 0 (la animación de la casa — r89 «la casa veloz»), jamás cierra
 * el launcher. El ghost «— elegir —» de la home abre el cajón en modo
 * elegir para su ranura; abrir una app (o fijarla) desde el cajón
 * devuelve la casa a su página 0 con el buscador limpio.
 */
@Composable
fun CasaRoot(
    state: HomeUiState,
    onEvent: (HomeUiEvent) -> Unit,
    modifier: Modifier = Modifier,
) {
    val pager = rememberPagerState(initialPage = 0, pageCount = { 2 })
    val scope = rememberCoroutineScope()

    fun openDrawer() {
        scope.launch { pager.animateScrollToPage(1) }
    }

    fun goHome(clearDrawer: Boolean) {
        if (clearDrawer) onEvent(HomeUiEvent.GoHome)
        scope.launch { pager.animateScrollToPage(0) }
    }

    // ATRÁS: en el cajón, la casa vuelve suavemente (jamás cierra).
    BackHandler(enabled = pager.currentPage == 1) {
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
            if (page == 0) {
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
                            // del original: buscador limpio, página 0).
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
                onEvent = onEvent,
                modifier = Modifier.align(Alignment.Center),
            )
        }
    }
}
