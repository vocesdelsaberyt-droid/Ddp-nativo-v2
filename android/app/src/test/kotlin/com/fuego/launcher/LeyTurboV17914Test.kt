// android/app/src/test/kotlin/com/fuego/launcher/LeyTurboV17914Test.kt
// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v17.9.14 · EL BANCO DE LOS CINCO AJUSTES QUIRÚRGICOS (MODO TURBO).
//
// Robolectric + createComposeRule (JVM, SIN EMULADOR): cada corrección que el
// Director tocó en el Redmi físico vive aquí como LEY — el swipe que miente
// jamás abre, el cajón nace hacia la derecha, la dosis cae DIRECTO al
// aliento, la frase muerta no resucita y el recibo respira el fuego real
// 45 → 25 con la llama auténtica mando la concesión al terminar.
// ─────────────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import androidx.compose.ui.test.junit4.ComposeContentTestRule
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeLeft
import androidx.compose.ui.test.swipeRight
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import org.robolectric.RuntimeEnvironment
import com.fuego.launcher.ui.CasaRoot
import com.fuego.launcher.ui.screens.ENTREGA_MS
import com.fuego.launcher.ui.screens.ESCALA_LLAMA
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HojaPases
import com.fuego.launcher.ui.screens.LeyToqueCorto
import com.fuego.launcher.ui.screens.PaseEntrega
import com.fuego.launcher.ui.state.AnchorState
import com.fuego.launcher.ui.state.AppRowState
import com.fuego.launcher.ui.state.ClockState
import com.fuego.launcher.ui.state.DrawerApp
import com.fuego.launcher.ui.state.DrawerState
import com.fuego.launcher.ui.state.FireCounterState
import com.fuego.launcher.ui.state.FireStateBridge
import com.fuego.launcher.ui.state.HomeUiState
import com.fuego.launcher.ui.state.PassDosis
import com.fuego.launcher.ui.state.PassStep
import com.fuego.launcher.ui.state.pasoTrasDosis
import com.fuego.launcher.ui.theme.FuegoInsets
import com.fuego.launcher.ui.theme.FuegoTheme
import com.fuego.launcher.ui.theme.LocalDesignScale
import com.fuego.launcher.ui.theme.LocalFuegoInsetsOverride
import com.fuego.launcher.ui.theme.DESIGN_WIDTH
import kotlinx.collections.immutable.toPersistentList
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import kotlin.math.hypot

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w360dp-h800dp-hdpi")
class LeyTurboV17914Test {

    @get:Rule
    val rule: ComposeContentTestRule = createComposeRule()

    // ── EL MOBILIARIO DEL BANCO ──────────────────────────────────────────

    private val favoritas = listOf(
        AppRowState("com.whatsapp", "WhatsApp", "chat", 0),
        AppRowState("com.google.android.maps", "Maps", "map", 1),
        AppRowState("com.banco", "Banco", "bank", 2),
        AppRowState("com.camera", "Cámara", "camera", 3),
    )

    private fun casaState(fuego: Int = 45) = HomeUiState(
        clock = ClockState(hourMinute = "21:17", date = "Jueves, 24 de diciembre"),
        fire = FireCounterState(value = fuego, passesAvailable = 3),
        anchor = AnchorState(phrase = "NO APAGARÉ MI FUEGO INTERIOR", showPhrase = false),
        apps = favoritas.toPersistentList(),
        drawer = DrawerState(loading = false),
    )

    /** ¿El nodo con ese tag NO respira? (la casa sin ese aire). */
    private fun ComposeContentTestRule.noExiste(tag: String): Boolean =
        onAllNodesWithTag(tag, useUnmergedTree = true).fetchSemanticsNodes().isEmpty()

    private val gmail = DrawerApp("com.google.android.gm", "Gmail", "Gmail")

    private fun ComposeContentTestRule.montarCasa(content: @androidx.compose.runtime.Composable () -> Unit) {
        mainClock.autoAdvance = false
        setContent {
            CompositionLocalProvider(
                LocalDesignScale provides (360f / DESIGN_WIDTH),
                LocalDensity provides Density(density = density.density, fontScale = 1f),
                LocalFuegoInsetsOverride provides FuegoInsets(24.dp, 48.dp),
            ) {
                FuegoTheme { content() }
            }
        }
        mainClock.advanceTimeBy(16)
        waitForIdle()
    }

    // ═════════════════════════════════════════════════════════════════════
    // ① EL TOQUE QUE MIENTE — hypot(dx, dy) < touchSlop, estrictamente
    // ═════════════════════════════════════════════════════════════════════

    @Test
    fun `el swipe largo sobre las cuatro jamas abre - hypot supera el slop`() {
        val slop = 24f
        // Un swipe vertical y uno horizontal de verdad (los del Redmi):
        assertTrue(LeyToqueCorto.pasoElBorde(dx = 0f, dy = 60f, touchSlop = slop))
        assertTrue(LeyToqueCorto.pasoElBorde(dx = 60f, dy = 0f, touchSlop = slop))
        // Con el borde cruzado, el up JAMÁS abre (ni el ghost pide ranura):
        assertFalse(
            LeyToqueCorto.abreAlSoltar(
                swiped = true, longPressed = false, longAtUp = false, dragStarted = false,
            ),
        )
    }

    @Test
    fun `el toque puro abre - hypot de 3 y 4 queda bajo el slop`() {
        val slop = 24f
        assertFalse(LeyToqueCorto.pasoElBorde(dx = 3f, dy = 4f, touchSlop = slop))
        assertTrue(
            LeyToqueCorto.abreAlSoltar(
                swiped = false, longPressed = false, longAtUp = false, dragStarted = false,
            ),
        )
    }

    @Test
    fun `el borde es estricto - hypot igual al slop ya es swipe`() {
        // 6-8-10: hypot(6, 8) == 10 == slop → NO es toque corto (el Director
        // manda «estrictamente menor»).
        val slop = 10f
        assertTrue(LeyToqueCorto.pasoElBorde(dx = 6f, dy = 8f, touchSlop = slop))
        assertFalse(LeyToqueCorto.pasoElBorde(dx = 5.9f, dy = 7.9f, touchSlop = slop))
    }

    @Test
    fun `el menu el drag y la retencion mandan sobre el toque`() {
        // Un menú temporizado (500 ms quieto) o un arrastre vivo jamás
        // dejan que el mismo up abra la app:
        assertFalse(
            LeyToqueCorto.abreAlSoltar(
                swiped = false, longPressed = true, longAtUp = false, dragStarted = false,
            ),
        )
        assertFalse(
            LeyToqueCorto.abreAlSoltar(
                swiped = false, longPressed = false, longAtUp = true, dragStarted = false,
            ),
        )
        assertFalse(
            LeyToqueCorto.abreAlSoltar(
                swiped = false, longPressed = false, longAtUp = false, dragStarted = true,
            ),
        )
    }

    @Test
    fun `la ley de hypot es la del Director - dos ejes a la vez`() {
        // dx=20, dy=20 → hypot≈28,3 > slop 24: el movimiento diagonal manda.
        assertTrue(LeyToqueCorto.pasoElBorde(dx = 20f, dy = 20f, touchSlop = 24f))
        assertEquals(28.284271f, hypot(20f, 20f), 0.001f)
    }

    // ═════════════════════════════════════════════════════════════════════
    // ② LA DIRECCIÓN DEL CAJÓN — swipe derecha (ley r85: dx>0 → drawer)
    // ═════════════════════════════════════════════════════════════════════

    @Test
    fun `la casa nace en la home - el cajon duerme a la izquierda`() {
        rule.montarCasa { CasaRoot(state = casaState(), onEvent = {}) }
        rule.waitForIdle()
        rule.onNodeWithTag(FuegoTestTags.HOME_APP_ZONE).assertExists()
        assertTrue(rule.noExiste(FuegoTestTags.DRAWER_SEARCH_INPUT))
    }

    @Test
    fun `el swipe a la derecha abre el cajon - la ley del original`() {
        rule.montarCasa { CasaRoot(state = casaState(), onEvent = {}) }
        rule.waitForIdle()
        // EL DEDO DE IZQUIERDA A DERECHA (el ajuste ② del Redmi):
        rule.onRoot().performTouchInput { swipeRight() }
        rule.mainClock.advanceTimeBy(1_200)
        rule.waitForIdle()
        rule.onNodeWithTag(FuegoTestTags.DRAWER_SEARCH_INPUT).assertExists()
        assertTrue(rule.noExiste(FuegoTestTags.HOME_APP_ZONE))
    }

    @Test
    fun `el swipe a la izquierda sobre la home ya no abre nada`() {
        rule.montarCasa { CasaRoot(state = casaState(), onEvent = {}) }
        rule.waitForIdle()
        rule.onRoot().performTouchInput { swipeLeft() }
        rule.mainClock.advanceTimeBy(1_200)
        rule.waitForIdle()
        // La home sigue siendo la casa (el cajón vive a la IZQUIERDA):
        rule.onNodeWithTag(FuegoTestTags.HOME_APP_ZONE).assertExists()
        assertTrue(rule.noExiste(FuegoTestTags.DRAWER_SEARCH_INPUT))
    }

    // ═════════════════════════════════════════════════════════════════════
    // ③ EL DIRECTO AL ALIENTO — la ley askTrigger:!1 del canon (offset 32425)
    // ═════════════════════════════════════════════════════════════════════

    @Test
    fun `la dosis cae directo al aliento por defecto`() {
        assertEquals(PassStep.Breath, pasoTrasDosis(pedirMotivo = false))
        // Con el ajuste activable (futuro), el trigger respira:
        assertEquals(PassStep.Trigger, pasoTrasDosis(pedirMotivo = true))
    }

    @Test
    fun `el ajuste pedirMotivoEnPase nace apagado en el estado`() {
        assertFalse(DrawerState().pedirMotivoEnPase)
    }

    @Test
    fun `el ajuste del ritual persiste en sus preferencias`() {
        val ctx = RuntimeEnvironment.getApplication()
        assertFalse(FireStateBridge.pedirMotivoEnPase(ctx))
        FireStateBridge.guardarPedirMotivoEnPase(ctx, true)
        assertTrue(FireStateBridge.pedirMotivoEnPase(ctx))
        FireStateBridge.guardarPedirMotivoEnPase(ctx, false)
        assertFalse(FireStateBridge.pedirMotivoEnPase(ctx))
    }

    // ═════════════════════════════════════════════════════════════════════
    // ④ LA FRASE MUERTA — «TOCA OTRA DOSIS…» jamás resucita en la hoja
    // ═════════════════════════════════════════════════════════════════════

    private fun ComposeContentTestRule.montarHoja(paso: PassStep) {
        mainClock.autoAdvance = false
        setContent {
            CompositionLocalProvider(
                LocalDesignScale provides (360f / DESIGN_WIDTH),
                LocalDensity provides Density(density = density.density, fontScale = 1f),
                LocalFuegoInsetsOverride provides FuegoInsets(24.dp, 48.dp),
            ) {
                FuegoTheme {
                    HojaPases(
                        app = gmail,
                        fire = FireCounterState(value = 45, passesAvailable = 3),
                        phrase = "NO APAGARÉ MI FUEGO INTERIOR",
                        photoPath = "",
                        passStep = paso,
                        passDosis = PassDosis(15, 20),
                        fuegoAntes = 45,
                        fuegoDespues = 25,
                        onEvent = {},
                        modifier = Modifier.fillMaxSize(),
                    )
                }
            }
        }
        mainClock.advanceTimeBy(16)
        waitForIdle()
    }

    @Test
    fun `la frase del aliento nuevo no existe en la hoja`() {
        rule.montarHoja(PassStep.Breath)
        val frase = rule.onAllNodesWithText(
            "TOCA OTRA DOSIS PARA CAMBIARLA · EL ALIENTO NACE DE NUEVO",
        ).fetchSemanticsNodes()
        assertTrue(
            "la frase muerta resucitó en la hoja",
            frase.isEmpty(),
        )
    }

    @Test
    fun `en breath no hay selector de motivos - directo al aliento`() {
        rule.montarHoja(PassStep.Breath)
        assertTrue(rule.noExiste(FuegoTestTags.PA_TRIGGER))
        rule.onNodeWithTag(FuegoTestTags.PA_BREATH).assertExists()
    }

    @Test
    fun `el codigo del trigger sobrevive detras del flag`() {
        rule.montarHoja(PassStep.Trigger)
        // El ajuste activable del futuro: la zona de motivos sigue viva.
        rule.onNodeWithTag(FuegoTestTags.PA_TRIGGER).assertExists()
    }

    // ═════════════════════════════════════════════════════════════════════
    // ⑤ EL FUEGO REAL DEL RECIBO — la llama auténtica cuenta 45 → 25
    // ═════════════════════════════════════════════════════════════════════

    @Test
    fun `la ley de escala de la llama es la del bundle`() {
        // home-flame-box: 0.78 + 0.30·fuego/100 (verbatim del bundle r85).
        assertEquals(0.915f, ESCALA_LLAMA(45), 0.0001f)
        assertEquals(0.855f, ESCALA_LLAMA(25), 0.0001f)
        // El fuego real SE ENCOGE: la escala del 45 es mayor que la del 25.
        assertTrue(ESCALA_LLAMA(45) > ESCALA_LLAMA(25))
        // Los límites de la casa: 0 → 0,78 y 100 → 1,08.
        assertEquals(0.78f, ESCALA_LLAMA(0), 0.0001f)
        assertEquals(1.08f, ESCALA_LLAMA(100), 0.0001f)
    }

    @Test
    fun `el recibo respira la identidad del canon - gmail 15 min menos 20`() {
        var completa = 0
        rule.montarEntrega { completa++ }
        rule.onNodeWithText("GMAIL").assertExists()
        rule.onNodeWithText("15 MIN").assertExists()
        rule.onNodeWithText("−20").assertExists()
        // LA LLAMA AUTÉNTICA (el motor de la home) y el número real:
        rule.onNodeWithTag(FuegoTestTags.PA_ENTREGA_FUEGO).assertExists()
        rule.onNodeWithTag(FuegoTestTags.PA_ENTREGA_NUM).assertExists()
    }

    @Test
    fun `la concesion nace SOLO al completar la animacion - sin esperas muertas`() {
        var completa = 0
        rule.montarEntrega { completa++ }
        // A mitad de camino el bolsillo jamás se toca:
        rule.mainClock.advanceTimeBy(ENTREGA_MS.toLong() / 2)
        rule.waitForIdle()
        assertEquals(0, completa)
        // Al completar la animación rápida, la app destino abre AL INSTANTE:
        rule.mainClock.advanceTimeBy(ENTREGA_MS.toLong() + 100)
        rule.waitForIdle()
        assertEquals(1, completa)
    }

    private fun ComposeContentTestRule.montarEntrega(onCompleta: () -> Unit) {
        mainClock.autoAdvance = false
        setContent {
            CompositionLocalProvider(
                LocalDesignScale provides (360f / DESIGN_WIDTH),
                LocalDensity provides Density(density = density.density, fontScale = 1f),
                LocalFuegoInsetsOverride provides FuegoInsets(24.dp, 48.dp),
            ) {
                FuegoTheme {
                    PaseEntrega(
                        appLabel = "Gmail",
                        dosis = PassDosis(15, 20),
                        fuegoAntes = 45,
                        fuegoDespues = 25,
                        s = 1f,
                        onAnimacionCompleta = onCompleta,
                        modifier = Modifier.fillMaxSize(),
                    )
                }
            }
        }
        mainClock.advanceTimeBy(16)
        waitForIdle()
    }
}
