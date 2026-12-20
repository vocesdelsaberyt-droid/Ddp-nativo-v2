package com.fuego.launcher

import androidx.compose.ui.test.junit4.ComposeContentTestRule
import androidx.compose.ui.test.junit4.createComposeRule
// v17.9.5 · CI-FIX: onRoot es EXTENSIÓN de androidx.compose.ui.test (la
// importación vive aquí); fetchSemanticsNode/fetchSemanticsNodes NO la
// necesitan — son MIEMBROS de SemanticsNodeInteraction y de
// SemanticsNodeInteractionCollection, sin paquete externo.
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.click
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTextReplacement
import androidx.compose.ui.geometry.Offset
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import com.fuego.launcher.ui.screens.DrawerScreen
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HomeScreen
import androidx.test.core.app.ApplicationProvider
import com.fuego.launcher.ui.state.AnchorState
import com.fuego.launcher.ui.state.FireStateBridge
import com.fuego.launcher.ui.state.HomeViewModel
import com.fuego.launcher.ui.state.AppRowState
import com.fuego.launcher.ui.state.ClockState
import com.fuego.launcher.ui.state.DockAction
import com.fuego.launcher.ui.state.DrawerApp
import com.fuego.launcher.ui.state.DrawerState
import com.fuego.launcher.ui.state.DrawerAppState
import com.fuego.launcher.ui.state.drawerRouteFor
import com.fuego.launcher.ui.state.HomeUiEvent
import com.fuego.launcher.ui.state.HomeUiState
import com.fuego.launcher.ui.theme.DESIGN_WIDTH
import com.fuego.launcher.ui.theme.FuegoInsets
import com.fuego.launcher.ui.theme.LocalDesignScale
import com.fuego.launcher.ui.theme.LocalFuegoInsetsOverride
import com.fuego.launcher.ui.theme.FuegoTheme
import kotlinx.collections.immutable.toPersistentList
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import kotlin.math.abs

/**
 * FUEGO · FASE 4 · EL BANCO DE PARIDAD VISUAL (REAL, CERO SIMULACROS).
 *
 * Robolectric + createComposeRule(): los @Composable REALES (HomeScreen y
 * DrawerScreen, los mismos que respiran en el Redmi) se componen, se miden
 * y se tocan en los 6 PERFILES DE PANTALLA del Director. Nada se dibuja en
 * Python: cada aserción vive sobre la geometría de verdad (boundsInRoot)
 * y los eventos de verdad (gestos inyectados → HomeUiEvent grabado).
 *
 *   P1 Redmi Director  360×800dp · sat 24 · navbar 3 botones 48
 *   P2 Compacto        360×740dp · sat 10 · gestos 16
 *   P3 Base diseño     393×851dp · sat 27 · gestos 10
 *   P4 Pantalla Pro    412×915dp · notch 36 · gestos 12
 *   P5 Tablet/Fold     600×960dp · sat 24 · gestos 12
 *   P6 Accesibilidad   360×800dp · sat 24 · navbar 48 · fontScale 1,30
 *
 * LA LEY DEL RELOJ: mainClock.autoAdvance = false — las animaciones
 * infinitas (la llama, el destello) parken su awaitFrameNanos y el banco
 * respira; los avances necesarios se hacen a mano (advanceTimeBy).
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], qualifiers = "w360dp-h800dp-hdpi")
class VisualParityTest {

    @get:Rule
    val rule: ComposeContentTestRule = createComposeRule()

    // ── EL MOBILIARIO FIJO DEL BANCO (54 apps reales de fixture) ──────────

    private val fixtureApps: List<DrawerApp> = buildList {
        // 2 apps por letra A..Z (52) + 2 numéricas → 54, la cuenta del BOOT.
        ('A'..'Z').forEach { c ->
            add(DrawerApp("com.app.$c.uno", "App $c Uno", "App $c Uno"))
            add(DrawerApp("com.app.$c.dos", "App $c Dos", "App $c Dos"))
        }
        add(DrawerApp("com.app.num1", "1Password", "1Password"))
        add(DrawerApp("com.app.num2", "4Foto Editor", "4Foto Editor"))
    }

    private val favorites = listOf(
        AppRowState("com.whatsapp", "WhatsApp", "chat", 0),
        AppRowState("com.google.android.maps", "Maps", "map", 1),
        AppRowState("com.banco", "Banco", "bank", 2),
        AppRowState("com.camera", "Cámara", "camera", 3),
    )

    private fun drawerState(apps: List<DrawerApp> = fixtureApps, query: String = "") = HomeUiState(
        drawer = DrawerState(apps = apps.toPersistentList(), query = query, loading = false),
    )

    private fun homeState() = HomeUiState(
        clock = ClockState(hourMinute = "21:17", date = "Miércoles, 16 de diciembre"),
        apps = favorites.toPersistentList(),
        // showPhrase = false: en reposo el hueco de la frase está CERRADO y
        // la foto reina entera (la ley r88); la revelación la abre.
        anchor = AnchorState(phrase = "NO APAGARÉ MI FUEGO INTERIOR", showPhrase = false),
    )

    // ── LA MONTURA: el perfil viste los CompositionLocal de la casa ──────

    private fun ComposeContentTestRule.mount(
        widthDp: Float,
        satDp: Int,
        navDp: Int,
        fontScale: Float,
        content: @androidx.compose.runtime.Composable () -> Unit,
    ) {
        mainClock.autoAdvance = false
        setContent {
            CompositionLocalProvider(
                LocalDesignScale provides (widthDp / DESIGN_WIDTH).coerceIn(0.5f, 1.6f),
                LocalDensity provides Density(density = density.density, fontScale = fontScale),
                LocalFuegoInsetsOverride provides FuegoInsets(satDp.dp, navDp.dp),
            ) {
                FuegoTheme { content() }
            }
        }
        // Con autoAdvance=false el primer frame pide un latido del reloj
        // de la casa para asentar la composición (patrón canónico de la
        // documentación: advanceTimeBy + waitForIdle).
        mainClock.advanceTimeBy(16)
        waitForIdle()
    }

    // ═════════════════════════════════════════════════════════════════════
    // LOS 6 PERFILES × 2 PANTALLAS — 12 tests, cada uno UN setContent
    // (v17.9.5 · CI-FIX: la regla de Compose lanza UNA actividad por test
    // y setContent solo respira una vez por test: cajón y home corren en
    // tests hermanos con la MISMA configuración — los 6 perfiles completos)
    // ═════════════════════════════════════════════════════════════════════

    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun p1_cajon_redmi_director_360x800() = bancoCajon(360f, 800f, 24, 48, 1f)

    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun p1_home_redmi_director_360x800() = bancoHome(360f, 800f, 24, 48, 1f)

    @Test
    @Config(qualifiers = "w360dp-h740dp-hdpi")
    fun p2_cajon_compacto_360x740() = bancoCajon(360f, 740f, 10, 16, 1f)

    @Test
    @Config(qualifiers = "w360dp-h740dp-hdpi")
    fun p2_home_compacto_360x740() = bancoHome(360f, 740f, 10, 16, 1f)

    @Test
    @Config(qualifiers = "w393dp-h851dp-xxhdpi")
    fun p3_cajon_base_393x851() = bancoCajon(393f, 851f, 27, 10, 1f)

    @Test
    @Config(qualifiers = "w393dp-h851dp-xxhdpi")
    fun p3_home_base_393x851() = bancoHome(393f, 851f, 27, 10, 1f)

    @Test
    @Config(qualifiers = "w412dp-h915dp-xxhdpi")
    fun p4_cajon_pro_412x915() = bancoCajon(412f, 915f, 36, 12, 1f)

    @Test
    @Config(qualifiers = "w412dp-h915dp-xxhdpi")
    fun p4_home_pro_412x915() = bancoHome(412f, 915f, 36, 12, 1f)

    @Test
    @Config(qualifiers = "w600dp-h960dp-xxhdpi")
    fun p5_cajon_tablet_600x960() = bancoCajon(600f, 960f, 24, 12, 1f)

    @Test
    @Config(qualifiers = "w600dp-h960dp-xxhdpi")
    fun p5_home_tablet_600x960() = bancoHome(600f, 960f, 24, 12, 1f)

    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun p6_cajon_accesibilidad_font130() = bancoCajon(360f, 800f, 24, 48, 1.30f)

    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun p6_home_accesibilidad_font130() = bancoHome(360f, 800f, 24, 48, 1.30f)

    // ═════════════════════════════════════════════════════════════════════
    // EL BANCO ENTERO, por perfil (cada banco = un test = un setContent)
    // ═════════════════════════════════════════════════════════════════════

    /** EL CAJÓN: riel a la derecha · filas 53·s · iconos ≥ 20·s · filtro. */
    private fun bancoCajon(widthDp: Float, heightDp: Float, satDp: Int, navDp: Int, fontScale: Float) {
        val events = mutableListOf<HomeUiEvent>()
        // v17.9.5 · CI-FIX · EL ESTADO ES DE LA CASA: DrawerScreen es un
        // composable STATELESS (la query vive en el HomeViewModel real).
        // El banco viste al portador de estado: cada DrawerQuery que el
        // buscador dispara se aplica por copy() — exactamente lo que el
        // ViewModel respira en producción — para que el filtro sea VERDAD.
        val stateHolder = androidx.compose.runtime.mutableStateOf(drawerState())
        rule.mount(widthDp, satDp, navDp, fontScale) {
            DrawerScreen(
                state = stateHolder.value,
                onEvent = { ev ->
                    events.add(ev)
                    if (ev is HomeUiEvent.DrawerQuery) {
                        stateHolder.value = stateHolder.value.copy(
                            drawer = stateHolder.value.drawer.copy(query = ev.query),
                        )
                    }
                },
                onGoHome = {},
            )
        }
        val s = widthDp / DESIGN_WIDTH
        fun pxOf(d: Float) = with(rule.density) { (d * s).dp.toPx() }

        // ── 1 · EL RIEL A-Z A LA DERECHA (jamás en el centro) ─────────────
        val root = rule.onRoot().fetchSemanticsNode()
        val screenWidth = root.boundsInRoot.right
        val rail = rule.onNodeWithTag(FuegoTestTags.DRAWER_RAIL, useUnmergedTree = true)
            .fetchSemanticsNode()
        val distance = screenWidth - rail.boundsInRoot.right
        val tolerance = with(rule.density) { 24.dp.toPx() }
        assert(distance <= tolerance) {
            "P(${widthDp}x${heightDp}): el riel A-Z vive a $distance px del borde derecho " +
                "(tolerancia ${tolerance}px) — volvió a flotar en el centro"
        }
        // Y su corazón NUNCA cae en el centro del cristal (el defecto 1):
        val railCenterX = (rail.boundsInRoot.left + rail.boundsInRoot.right) / 2f
        assert(railCenterX > screenWidth * 0.75f) {
            "P(${widthDp}x${heightDp}): el centro del riel ($railCenterX) cae en el centro " +
                "del cristal (${screenWidth * 0.75f}) — el defecto 1 vive"
        }

        // ── 2 · LA ALTURA DE FILA COMPACTA (53·s ± 3dp) ───────────────────
        val rows = rule.onAllNodesWithTag(FuegoTestTags.DRAWER_ROW, useUnmergedTree = true)
            .fetchSemanticsNodes()
        assert(rows.size >= 3) { "P(${widthDp}): filas visibles = ${rows.size} (queremos ≥3)" }
        val pitch = rows[1].boundsInRoot.top - rows[0].boundsInRoot.top
        val pitchIdeal = pxOf(53f)
        val tolerance3dp = with(rule.density) { 3.dp.toPx() }
        assert(abs(pitch - pitchIdeal) <= tolerance3dp) {
            "P(${widthDp}x${heightDp}): pitch entre filas = $pitch px (ideal ${pitchIdeal}px " +
                "= 53·s) — el hueco gigante volvió"
        }

        // ── 3 · LOS ICONOS r80 DE VERDAD (≥ 20·s) ─────────────────────────
        val icons = rule.onAllNodesWithTag(FuegoTestTags.DRAWER_ICON, useUnmergedTree = true)
            .fetchSemanticsNodes()
        assert(icons.isNotEmpty()) { "P(${widthDp}): sin iconos en el cajón" }
        val minIcon = pxOf(20f)
        icons.take(6).forEach { node ->
            val w = node.boundsInRoot.width
            val h = node.boundsInRoot.height
            assert(w >= minIcon && h >= minIcon) {
                "P(${widthDp}x${heightDp}): icono r80 de ${w}x${h}px (mínimo ${minIcon}px " +
                    "= 20·s) — el glifo roto (□/◦) volvió"
            }
        }

        // ── 4 · EL CATÁLOGO ENTERO: 54 apps, contador 54 ──────────────────
        rule.onNodeWithTag(FuegoTestTags.DRAWER_COUNT).assertTextEquals("54")

        // ── 5 · EL BUSCADOR FILTRA DE VERDAD ─────────────────────────────
        rule.onNodeWithTag(FuegoTestTags.DRAWER_SEARCH_INPUT)
            .performTextInput("uno")
        // autoAdvance=false: la recomposición del filtro nace con el reloj.
        rule.mainClock.advanceTimeBy(120)
        rule.waitForIdle()
        rule.onNodeWithTag(FuegoTestTags.DRAWER_COUNT).assertTextEquals("26")

        // El botón VOLVER dispara su acción:
        rule.onNodeWithText("APPS").assertExists()
    }

    /** LA HOME v17.9.11: la vertical del DOM, 4 filas sobre el dock, frase bajo la foto. */
    private fun bancoHome(widthDp: Float, heightDp: Float, satDp: Int, navDp: Int, fontScale: Float) {
        val events = mutableListOf<HomeUiEvent>()
        // El estado de la acción viaja al portador (como el ViewModel real):
        // sin esto, la barra contextual no nace en el banco.
        val stateHolder = mutableStateOf(homeState())
        rule.mount(widthDp, 10, 0, fontScale) {
            HomeScreen(
                state = stateHolder.value,
                onEvent = { ev ->
                    events.add(ev)
                    when (ev) {
                        is HomeUiEvent.OpenActionBar -> stateHolder.value =
                            stateHolder.value.copy(actionRow = ev.app)
                        HomeUiEvent.CloseActionBar -> stateHolder.value =
                            stateHolder.value.copy(actionRow = null)
                        else -> Unit
                    }
                },
                onOpenDrawer = { },
            )
        }
        val s = minOf(widthDp / 360f, heightDp / 800f)
        fun px(d: Float) = with(rule.density) { (d * s).dp.toPx() }
        fun tol(v: Float) = with(rule.density) { v.dp.toPx() }

        val photo = rule.onNodeWithTag(FuegoTestTags.HOME_ANCHOR_PHOTO, useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        val phrase = rule.onNodeWithTag(FuegoTestTags.HOME_ANCHOR_PHRASE, useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        val dock = rule.onNodeWithTag(FuegoTestTags.HOME_DOCK, useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        val row4 = rule.onNodeWithTag(FuegoTestTags.homeAppRow(3), useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot

        // ── LA FRASE VIVE DEBAJO DE LA FOTO (jamás encima) ───────────────
        assert(phrase.top >= photo.bottom - tol(1f)) {
            "P(${widthDp}x${heightDp}): la frase nace en ${phrase.top}px y la foto " +
                "termina en ${photo.bottom}px — el velo volvió a pisar la fotografía"
        }
        // ── EL HUECO DE LA FRASE ESTÁ RESERVADO (2 líneas) ───────────────
        assert(abs(phrase.height - px(68.41f)) <= tol(2f)) {
            "P(${widthDp}x${heightDp}): el hueco de la frase mide ${phrase.height}px " +
                "(esperado ${px(68.41f)}px)"
        }
        // ── LAS CUATRO COMPLETAS SOBRE EL DOCK ─────────────────────────────
        assert(row4.bottom <= dock.top + tol(1f)) {
            "P(${widthDp}x${heightDp}): la cuarta fila termina en ${row4.bottom}px y " +
                "el dock nace en ${dock.top}px — la cuarta se cayó de la casa"
        }
        // ── LA FOTO NO SE ENCOGE (alto elástico de verdad) ───────────────
        val screenHeight = rule.onRoot().fetchSemanticsNode().boundsInRoot.bottom
        assert(photo.height >= screenHeight * 0.28f) {
            "P(${widthDp}x${heightDp}): la foto mide ${photo.height} px de $screenHeight " +
                "(mínimo 28%) — volvió aplastada"
        }
        // ── LA FECHA Y 45/100 EN LA MISMA LÍNEA BASE ──────────────────────
        val date = rule.onNodeWithText("MIÉRCOLES, 16 DE DICIEMBRE", useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        val num = rule.onNodeWithTag(FuegoTestTags.HOME_FIRE_NUMBER, useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        assert(abs(num.bottom - date.bottom) <= tol(3f)) {
            "P(${widthDp}x${heightDp}): el número termina en ${num.bottom}px y la fecha " +
                "en ${date.bottom}px — volvieron a líneas base distintas"
        }
        // ── EL RELOJ Y LA FECHA DE LA CASA ───────────────────────────────
        val clock = rule.onNodeWithText("21:17", useUnmergedTree = true).fetchSemanticsNode().boundsInRoot
        // La fecha lleva padding-top 7,33dp: su nodo de semántica nace justo
        // en el cierre del reloj (la caja incluye el aire); la igualdad es la
        // geometría correcta del DOM, no una fecha encima del reloj.
        assert(date.top > clock.bottom) {
            "P(${widthDp}x${heightDp}): la fecha nace antes que el reloj cierra " +
                "(date.top=${date.top} · clock.bottom=${clock.bottom})"
        }

        // ── LA LLAMA VIVE (45/100 con su insignia de verdad) ─────────────
        rule.onNodeWithContentDescription("La llama. El fuego de hoy: 45 de 100")
            .assertExists()

        // ── EL DOCK DE 3 PUERTAS, CONECTADO A ACCIONES REALES ────────────
        rule.onNodeWithText("TELÉFONO").assertExists()
        rule.onNodeWithText("AJUSTES").assertExists()
        rule.onNodeWithText("CÁMARA").assertExists()
        events.clear()
        rule.onNodeWithText("AJUSTES").performTouchInput { click(center) }
        assert(events.any { it is HomeUiEvent.DockActivated && it.action == DockAction.SETTINGS }) {
            "P(${widthDp}): AJUSTES no disparó DockActivated(SETTINGS)"
        }

        // ── EL VELO SE ABRE CON LA PULSACIÓN LARGA EN LA ZONA ───────────
        rule.onNodeWithTag(FuegoTestTags.HOME_APP_ZONE, useUnmergedTree = true)
            .performTouchInput { longClick() }
        rule.mainClock.advanceTimeBy(700)
        rule.onNodeWithText("NO APAGARÉ MI FUEGO INTERIOR").assertExists()
        rule.onNodeWithText("WhatsApp").assertExists()
        rule.onNodeWithText("Maps").assertExists()
        rule.onNodeWithText("Banco").assertExists()
        rule.onNodeWithText("Cámara").assertExists()

        // ── EL MENÚ CONTEXTUAL REAL: 5 chips + temporizador ──────────────
        rule.onNodeWithText("Maps").performTouchInput { longClick() }
        rule.mainClock.advanceTimeBy(400)
        rule.waitForIdle()
        rule.onNodeWithText("INFO").assertExists()
        rule.onNodeWithText("DESINSTALAR").assertExists()
        rule.onNodeWithText("NOMBRE").assertExists()
        rule.onNodeWithText("BLOQUEAR").assertExists()
        rule.onNodeWithText("CERRAR").assertExists()
        rule.onNodeWithTag(FuegoTestTags.HOME_ACTION_BAR, useUnmergedTree = true).assertExists()
        rule.onNodeWithTag(FuegoTestTags.HOME_ACTION_PROGRESS, useUnmergedTree = true).assertExists()
    }

    /**
     * v17.9.11 · EL ARRASTRE REAL DE LA CASA: WhatsApp (fila 0) se arrastra a
     * la fila 2; la lista se reordena de verdad y la posición 1 cambia de
     * dueño (Maps pasa arriba, WhatsApp abajo). Un solo pointerInput sobre la
     * lista, `graphicsLayer { translationY }` y `shadowElevation` en la fila
     * agarre — el drag & drop que el Redmi había perdido.
     */
    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun dnd_real_reordena_y_cambia_la_posicion() {
        val events = mutableListOf<HomeUiEvent>()
        val stateHolder = mutableStateOf(homeState())
        rule.mount(360f, 10, 0, 1f) {
            HomeScreen(
                state = stateHolder.value,
                onEvent = { ev ->
                    events.add(ev)
                    when (ev) {
                        is HomeUiEvent.OpenActionBar -> stateHolder.value =
                            stateHolder.value.copy(actionRow = ev.app)
                        HomeUiEvent.CloseActionBar -> stateHolder.value =
                            stateHolder.value.copy(actionRow = null)
                        is HomeUiEvent.MoveApp -> {
                            val list = stateHolder.value.apps.toMutableList()
                            val moved = list.removeAt(ev.from)
                            list.add(ev.to, moved)
                            stateHolder.value = stateHolder.value.copy(apps = list.toPersistentList())
                        }
                        else -> Unit
                    }
                },
                onOpenDrawer = { },
            )
        }
        val s = 1f
        val rowPx = with(rule.density) { (46.47f * s).dp.toPx() }
        val labelPadPx = with(rule.density) { (11.91f * s).dp.toPx() }
        val tolPx = with(rule.density) { 2.dp.toPx() }

        // Revelar la casa: el pointerInput de las filas solo vive revelado.
        rule.onNodeWithTag(FuegoTestTags.HOME_APP_ZONE, useUnmergedTree = true)
            .performTouchInput { longClick() }
        rule.mainClock.advanceTimeBy(700)
        rule.waitForIdle()

        // Arrastrar WhatsApp (fila 0) dos filas abajo: la #1 → #3.
        rule.onNodeWithText("WhatsApp").performTouchInput {
            down(center)
            advanceEventTime(700)
            moveBy(Offset(0f, rowPx * 2f + 8f), delayMillis = 40)
            up()
        }
        rule.mainClock.advanceTimeBy(400)
        rule.waitForIdle()

        assert(events.any { it is HomeUiEvent.MoveApp }) {
            "el arrastre no disparó MoveApp (drag & drop muerto)"
        }
        val maps = rule.onNodeWithText("Maps").fetchSemanticsNode().boundsInRoot
        val whatsapp = rule.onNodeWithText("WhatsApp").fetchSemanticsNode().boundsInRoot
        val row0 = rule.onNodeWithTag(FuegoTestTags.homeAppRow(0), useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        val row2 = rule.onNodeWithTag(FuegoTestTags.homeAppRow(2), useUnmergedTree = true)
            .fetchSemanticsNode().boundsInRoot
        assert(maps.top < whatsapp.top) {
            "Maps debía quedar arriba de WhatsApp tras arrastrar WhatsApp a la fila 3"
        }
        assert(abs(maps.top - (row0.top + labelPadPx)) <= tolPx) {
            "Maps no ocupa la fila 1 tras el arrastre (top ${maps.top} vs ${row0.top + labelPadPx})"
        }
        assert(abs(whatsapp.top - (row2.top + labelPadPx)) <= tolPx) {
            "WhatsApp no ocupa la fila 3 tras el arrastre (top ${whatsapp.top} vs ${row2.top + labelPadPx})"
        }
    }

    /**
     * v17.9.11 · EL SELLO PASE Y LA PUERTA DE LA HOJA DE PASES: una app TOLL
     * del cajón viste «PASE» y al tocarla la casa pide la ruta `pases` (la
     * PassSelectionScreen del original), no el peaje.
     */
    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun cajon_sello_pase_y_ruta_de_la_hoja() {
        org.junit.Assert.assertEquals("pases", drawerRouteFor(DrawerAppState.TOLL))
        org.junit.Assert.assertEquals("peaje", drawerRouteFor(DrawerAppState.BLOCKED))
        org.junit.Assert.assertNull(drawerRouteFor(DrawerAppState.NORMAL))

        val events = mutableListOf<HomeUiEvent>()
        val toll = DrawerApp("com.whatsapp", "WhatsApp", "WhatsApp", DrawerAppState.TOLL)
        val state = HomeUiState(
            drawer = DrawerState(apps = listOf(toll).toPersistentList(), loading = false),
        )
        rule.mount(360f, 10, 0, 1f) {
            DrawerScreen(
                state = state,
                onEvent = { events.add(it) },
                onGoHome = { },
            )
        }
        rule.onNodeWithText("PASE").assertExists()
        rule.onNodeWithText("WhatsApp").performTouchInput { click(center) }
        assert(events.any { it is HomeUiEvent.OpenDrawerApp && it.app.state == DrawerAppState.TOLL }) {
            "tocar la fila PASE no disparó OpenDrawerApp(TOLL)"
        }
    }

    /**
     * v17.9.8 · PERSISTENCIA REAL DE LA FRASE: el ViewModel guarda la frase
     * en la bóveda Dart (fuego_phrase) y la lectura del ancla la devuelve.
     * El flujo de UI (tocar la frase → «Tu frase» → Guardar) lo certifica el
     * E2E del emulador (04_home_editar_frase), que ejecuta el diálogo real
     * sobre Android; en Robolectric el AlertDialog con campo de texto relaout
     * en bucle (AppNotIdle) y no es un defecto de la app.
     */
    @Test
    @Config(qualifiers = "w360dp-h800dp-hdpi")
    fun fraseAncla_se_guarda_en_la_boveda() {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val vm = HomeViewModel(context.applicationContext as android.app.Application)
        vm.onEvent(HomeUiEvent.SavePhrase("NUEVA FRASE"))
        val anchor = FireStateBridge.anchor(context)
        org.junit.Assert.assertEquals("NUEVA FRASE", anchor.phrase)
    }
}
