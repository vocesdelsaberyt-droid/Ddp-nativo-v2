package com.fuego.launcher.ui.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.ui.input.pointer.changedToUp
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.isFinite
import androidx.compose.ui.unit.sp
import android.view.HapticFeedbackConstants
import com.fuego.launcher.ui.components.AnchorPhoto
import com.fuego.launcher.ui.components.AppRow
import com.fuego.launcher.ui.components.FuegoChrome
import com.fuego.launcher.ui.components.FuegoSheet
import com.fuego.launcher.ui.components.FlameCounter
import com.fuego.launcher.ui.components.HomeClock
import com.fuego.launcher.ui.components.HomeDock
import com.fuego.launcher.ui.state.AppRowState
import com.fuego.launcher.ui.state.HomeSheet
import com.fuego.launcher.ui.state.HomeUiEvent
import com.fuego.launcher.ui.state.HomeUiState
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoMotion
import com.fuego.launcher.ui.theme.FuegoShape
import com.fuego.launcher.ui.theme.FuegoSheetTitle
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.LocalFuegoMotion
import com.fuego.launcher.ui.theme.motionDuration
import com.fuego.launcher.ui.theme.design
import kotlinx.collections.immutable.ImmutableList
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * FUEGO · La casa nativa v17.9.11 — LA VERTICAL DEL DOM web85.
 *
 * FASE 1 · LA VERDAD MEDIDA: Playwright/Chromium headless a 360×800 · DPR 3
 * cargó `assets/web85/` y extrajo el `getBoundingClientRect()` de CADA
 * elemento en cinco estados (reposo, revelado, frase corta, menú contextual y
 * cajón con PASE). Esos números viven en [HomeMetrics] y aquí se visten con
 * un solo factor: s = min(ancho/360, alto/800) — la casa escala ENTERA, como
 * el --fp-s del WebView, y las CUATRO siguen sobre el dock.
 *
 * LA VERTICAL EXACTA (dp visuales a 360×800):
 *   f-screen 10 arriba · 8 abajo
 *   .home-wrap  29,31 arriba · 22 a cada lado
 *   .home-top   39,31 → 149,08  (reloj 80,6sp W200 + fecha 12,83sp W300)
 *   divisoria up 149,09 + 0,5 + 14,66
 *   .home-anchor 164,19 → 524,08 (foto 330,7 × 291,47 + frase 68,41)
 *   divisoria down 538,74 + 0,5
 *   .home-apps  539,19 → 726,05 (4 filas de 46,47)
 *   under-empty 726,05 → 748,05
 *   DOCK        748,03 → 792,00 (43,97)
 *
 * LA LLAMA: la columna derecha vive ABSOLUTA sobre la cabecera; su parte
 * inferior se clava a la línea base de la FECHA (la orden 1:1 del Director:
 * 45/100 y SÁBADO, 19 DE DICIEMBRE en el mismo nivel).
 *
 * LA FRASE: DEBAJO de la foto, en su hueco reservado de 68,41dp — jamás un
 * velo encima de la fotografía (el comportamiento del WebView original).
 *
 * EL ARRASTRE REAL: un solo `pointerInput` sobre la lista decide — toque
 * corto abre la app; pulsación larga quieta abre el menú temporizado (6 s);
 * pulsación larga + desplazamiento entra en Drag & Drop con
 * `graphicsLayer { translationY; shadowElevation }`, háptica y persistencia.
 */
@Composable
fun HomeScreen(
    state: HomeUiState,
    onEvent: (HomeUiEvent) -> Unit,
    onOpenDrawer: (slot: Int) -> Unit,
    modifier: Modifier = Modifier,
) {
    // ── EL VELO: oculto en reposo; la pulsación larga lo abre 5 s ───────
    var revealed by remember { mutableStateOf(false) }
    var revealHeld by remember { mutableStateOf(false) }
    // ── Los diálogos de la casa (frase, renombre, bloqueo) ─────────────
    var editingPhrase by remember { mutableStateOf(false) }
    var renaming by remember { mutableStateOf<AppRowState?>(null) }
    var blocking by remember { mutableStateOf<AppRowState?>(null) }

    LaunchedEffect(revealed, revealHeld, state.actionRow) {
        if (revealed && !revealHeld && state.actionRow == null) {
            delay(REVEAL_WINDOW_MS)
            if (!revealHeld && state.actionRow == null) revealed = false
        }
    }

    BoxWithConstraints(
        modifier = modifier
            .fillMaxSize()
            .background(FuegoColor.Bg),
    ) {
        // LA ESCALA DE LA CASA: el DOM se midió a 360×800; en otro cristal
        // la casa entera se multiplica por s (jamás un dp suelto). El ancho y
        // el alto mandan a la vez: las CUATRO filas siguen completas.
        val s = if (maxWidth.isFinite && maxHeight.isFinite) {
            minOf(maxWidth.value / HomeMetrics.DESIGN_W, maxHeight.value / HomeMetrics.DESIGN_H)
        } else {
            1f
        }.coerceAtLeast(0.5f)
        val contentW = (HomeMetrics.DESIGN_W * s).dp
        val contentH = (HomeMetrics.DESIGN_H * s).dp

        // LA FUENTE DEL DOM: el WebView original viste px, no sp — la casa
        // no se rompe con la escala de fuente del sistema (los diálogos y
        // las hojas de las otras pantallas sí respiran la fuente del usuario).
        val base = LocalDensity.current
        CompositionLocalProvider(
            LocalDensity provides Density(density = base.density, fontScale = 1f),
        ) {
            Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.TopCenter,
            ) {
            HomeLayout(
                s = s,
                appsOpen = state.actionRow != null,
                modifier = Modifier
                    .width(contentW)
                    .height(contentH),
                header = {
                    HomeHeader(
                        state = state,
                        s = s,
                        onOpenClock = { onEvent(HomeUiEvent.OpenClockApp) },
                        onOpenFire = { onEvent(HomeUiEvent.OpenFireSheet) },
                    )
                },
                dividerUp = { HomeDivider(s = s, testTag = FuegoTestTags.HOME_DIVIDER_UP) },
                anchor = {
                    AnchorPhoto(
                        anchor = state.anchor,
                        revealed = revealed,
                        s = s,
                        // FASE 4 · el selector de foto/frase del ancla: mantener
                        // pulsada la foto abre los AJUSTES reales de la app.
                        onLongPress = { onEvent(HomeUiEvent.OpenRoute("ajustes")) },
                        // v17.9.8 · tocar la frase la edita (el original r85).
                        onEditPhrase = { editingPhrase = true },
                    )
                },
                dividerDown = { HomeDivider(s = s, shown = revealed, testTag = FuegoTestTags.HOME_DIVIDER_DOWN) },
                apps = {
                    AppZone(
                        apps = state.apps,
                        actionRow = state.actionRow,
                        menuSession = state.menuSession,
                        revealed = revealed,
                        s = s,
                        onReveal = { if (!revealed) revealed = true },
                        onHoldReveal = { revealHeld = it },
                        onOpenApp = { onEvent(HomeUiEvent.OpenApp(it)) },
                        onOpenMenu = { onEvent(HomeUiEvent.OpenActionBar(it)) },
                        onInfo = { onEvent(HomeUiEvent.AppInfo(it)) },
                        onRename = { renaming = it },
                        onBlock = { blocking = it },
                        onUninstall = { onEvent(HomeUiEvent.UninstallApp(it)) },
                        onMove = { from, to -> onEvent(HomeUiEvent.MoveApp(from, to)) },
                        onCloseActions = { onEvent(HomeUiEvent.CloseActionBar) },
                        onPickSlot = { slot -> onOpenDrawer(slot) },
                    )
                },
                dock = {
                    Box(Modifier.testTag(FuegoTestTags.HOME_DOCK)) {
                        HomeDock(
                            dock = state.dock,
                            onAction = { onEvent(HomeUiEvent.DockActivated(it)) },
                            s = s,
                        )
                    }
                },
            )
            }
        }

        // ── La hoja del fuego: por encima de todo (ley sheet-on) ──────────
        FuegoSheet(
            visible = state.sheet is HomeSheet.FireDetails,
            onDismiss = { onEvent(HomeUiEvent.DismissSheet) },
        ) {
            FireDetailsContent(state = state)
        }

        // ── EL EDITOR DE LA FRASE (el original: AlertDialog «Tu frase») ──
        if (editingPhrase) {
            PhraseEditorDialog(
                initial = state.anchor.phrase.ifBlank { DEFAULT_PHRASE },
                onSave = { text ->
                    editingPhrase = false
                    onEvent(HomeUiEvent.SavePhrase(text))
                },
                onDismiss = { editingPhrase = false },
            )
        }

        // ── EL RENOMBRE DE LA HOME («NOMBRE EN TU HOME») ─────────────────
        renaming?.let { app ->
            RenameHomeDialog(
                initial = app.label,
                onSave = { label ->
                    renaming = null
                    onEvent(HomeUiEvent.RenameHomeApp(app, label))
                },
                onDismiss = { renaming = null },
            )
        }

        // ── EL BLOQUEO DE LA CASA («BLOQUEAR PARA SIEMPRE») ─────────────
        blocking?.let { app ->
            BlockAppDialog(
                app = app,
                onConfirm = {
                    blocking = null
                    onEvent(HomeUiEvent.BlockApp(app))
                },
                onDismiss = { blocking = null },
            )
        }
    }
}

/** La ventana de revelación de la casa (ley eN: 5 s). */
private const val REVEAL_WINDOW_MS = 5_000L

/**
 * v17.9.12 · LA LEY DEL ARRASRE SUJETO (el defecto ③ del Redmi) — INTERNAL
 * para que el banco de paridad pruebe la matemática sin gestos:
 * `dragOffsetY` (en px) vive SIEMPRE en el intervalo que mantiene la caja
 * de la fila flotante dentro del contenedor físico de las CUATRO filas:
 *
 *   top = topPad + dragIndex·rowHpx + dragOffsetY
 *     ∈ [topPad, topPad + (lastIndex)·rowHpx]
 *
 * Es decir: −dragIndex·rowHpx ≤ dragOffsetY ≤ (lastIndex − dragIndex)·rowHpx.
 * El dedo puede seguir su viaje hasta el infinito; la fila NO: se pega al
 * borde como un imán y el intercambio de posiciones ya vive en [0..3]
 * (el coerceIn del target se vuelve redundante por construcción, pero se
 * queda como cinturón de seguridad).
 */
internal fun dragOffsetLimitado(
    rawPx: Float,
    dragIndex: Int,
    rowHpx: Float,
    lastIndex: Int,
): Float {
    val min = -dragIndex * rowHpx
    val max = (lastIndex - dragIndex) * rowHpx
    if (max < min) return 0f
    return rawPx.coerceIn(min, max)
}

/** La frase canon de la casa (cuando la bóveda aún no tiene la suya). */
private const val DEFAULT_PHRASE = "NO APAGARÉ MI FUEGO INTERIOR POR UNA DISTRACCIÓN"

// ═════════════════════════════════════════════════════════════════════════
// LA VERTICAL DE LA CASA — un Layout propio, medida por medida.
// ═════════════════════════════════════════════════════════════════════════

/**
 * La casa entera en un `Layout`: la cabecera, las divisorias, el ancla, las
 * CUATRO y el dock se colocan en las coordenadas EXACTAS del DOM. El dock
 * se coloca ANTES que las apps: con el menú abierto las filas crecen por
 * debajo de su hueco y deben verse SOBRE el dock (la ley open-zone del
 * original), como en la captura del WebView.
 */
@Composable
private fun HomeLayout(
    s: Float,
    appsOpen: Boolean,
    modifier: Modifier,
    header: @Composable () -> Unit,
    dividerUp: @Composable () -> Unit,
    anchor: @Composable () -> Unit,
    dividerDown: @Composable () -> Unit,
    apps: @Composable () -> Unit,
    dock: @Composable () -> Unit,
) {
    Layout(
        modifier = modifier,
        content = {
            header()
            dividerUp()
            anchor()
            dividerDown()
            apps()
            dock()
        },
    ) { measurables, constraints ->
        val contentW = constraints.maxWidth
        val wrapSide = (HomeMetrics.WRAP_SIDE * s).dp.roundToPx()
        val innerW = contentW - 2 * wrapSide
        val headerH = (HomeMetrics.HEADER_H * s).dp.roundToPx()
        val dividerH = (HomeMetrics.DIVIDER_H * s).dp.roundToPx().coerceAtLeast(1)
        val anchorH = (HomeMetrics.ANCHOR_H * s).dp.roundToPx()
        val appsH = (HomeMetrics.APPS_H * s).dp.roundToPx()
        val appsContentH = if (appsOpen) {
            ((HomeMetrics.APPS_H + HomeMetrics.ACTION_H + HomeMetrics.ACTION_MARGIN) * s).dp.roundToPx()
        } else {
            appsH
        }
        val dockH = (HomeMetrics.DOCK_H * s).dp.roundToPx()

        val headerP = measurables[0].measure(
            Constraints(maxWidth = innerW, maxHeight = headerH),
        )
        val dividerUpP = measurables[1].measure(
            Constraints(maxWidth = innerW, maxHeight = dividerH),
        )
        val anchorP = measurables[2].measure(
            Constraints(maxWidth = innerW, maxHeight = anchorH),
        )
        val dividerDownP = measurables[3].measure(
            Constraints(maxWidth = innerW, maxHeight = dividerH),
        )
        val appsP = measurables[4].measure(
            Constraints(maxWidth = innerW, maxHeight = appsContentH),
        )
        val dockP = measurables[5].measure(
            Constraints(maxWidth = contentW, maxHeight = dockH),
        )

        layout(contentW, constraints.maxHeight) {
            val left = wrapSide
            val headerTop = (HomeMetrics.HEADER_TOP * s).dp.roundToPx()
            val dividerUpTop = (HomeMetrics.DIVIDER_UP_Y * s).dp.roundToPx()
            val anchorTop = (HomeMetrics.ANCHOR_TOP * s).dp.roundToPx()
            val anchorBottom = anchorTop + anchorH
            val dividerDownTop = anchorBottom + (HomeMetrics.DIVIDER_DOWN_MARGIN * s).dp.roundToPx()
            val appsTop = (HomeMetrics.APPS_TOP * s).dp.roundToPx()
            val dockTop = (HomeMetrics.DOCK_TOP * s).dp.roundToPx()

            // El dock primero; las apps después — así la cuarta fila del menú
            // abierto pasa POR ENCIMA del dock (open-zone del original).
            dockP.placeRelative(0, dockTop)
            headerP.placeRelative(left, headerTop)
            dividerUpP.placeRelative(left, dividerUpTop)
            anchorP.placeRelative(left, anchorTop)
            dividerDownP.placeRelative(left, dividerDownTop)
            appsP.placeRelative(left, appsTop)
        }
    }
}

/**
 * La cabecera: reloj + fecha a la izquierda, llama + número a la derecha.
 *
 * v17.9.12 · EL ANCLAJE ABSOLUTO DEL DOM (el defecto ① del Redmi): la
 * columna de la llama se coloca por la CAJA DEL NÚMERO, no por la altura
 * viva del reloj — la métrica de fuente del cristal ya no decide:
 *
 *   fireP.y = (NUM_TOP_DOM − HEADER_TOP)·s − (FLAME_H + NUM_OFFSET)·s
 *
 * La caja del número (cajaExactaPx, 31,14·s) aterriza en 111,53·s y su
 * bottom en 142,67·s: aire de 6,42dp sobre la divisoria (149,09·s), con
 * la fecha a 141,75·s — número y fecha en la MISMA línea base horizontal
 * (Δ 0,92dp, la verdad medida del web85).
 */
@Composable
private fun HomeHeader(
    state: HomeUiState,
    s: Float,
    onOpenClock: () -> Unit,
    onOpenFire: () -> Unit,
) {
    Layout(
        content = {
            HomeClock(
                clock = state.clock,
                onOpenClock = onOpenClock,
                s = s,
            )
            FlameCounter(
                fire = state.fire,
                onOpen = onOpenFire,
                s = s,
            )
        },
    ) { measurables, constraints ->
        val clockP = measurables[0].measure(Constraints(maxWidth = constraints.maxWidth))
        val fireP = measurables[1].measure(
            Constraints(maxWidth = (HomeMetrics.FIRE_W * s).dp.roundToPx().coerceAtLeast(1)),
        )
        val padBottom = (HomeMetrics.HEADER_BOTTOM_PAD * s).dp.roundToPx()
        val height = clockP.height + padBottom
        // La caja del número DENTRO de la columna de la llama: la llama
        // (135,56·s) respira arriba y el número nace con su offset −0,59·s.
        val numTopInFire = ((HomeMetrics.FLAME_H + HomeMetrics.NUM_OFFSET) * s).dp.roundToPx()
        // La caja del número en coords de la cabecera: 111,53 − 39,31 = 72,22·s.
        val numTopHeader = ((HomeMetrics.NUM_TOP_DOM - HomeMetrics.HEADER_TOP) * s).dp.roundToPx()
        layout(constraints.maxWidth, height) {
            clockP.placeRelative(
                (HomeMetrics.CLOCK_X * s).dp.roundToPx(),
                0,
            )
            // La llama: la caja del número clavada al DOM (v17.9.12).
            fireP.placeRelative(
                x = constraints.maxWidth - fireP.width +
                    (HomeMetrics.PHOTO_BLEED * s).dp.roundToPx(),
                y = numTopHeader - numTopInFire,
            )
        }
    }
}

/** .home-divider: 0,5·s sobre --hairline; la inferior respira a 0,6 s. */
@Composable
private fun HomeDivider(
    s: Float,
    modifier: Modifier = Modifier,
    shown: Boolean = true,
    testTag: String? = null,
) {
    val alpha by animateFloatAsState(
        targetValue = if (shown) 1f else 0f,
        animationSpec = tween(
            durationMillis = motionDuration(FuegoMotion.DUR_REVEAL, LocalFuegoMotion.current),
            easing = FuegoMotion.Standard,
        ),
        label = "divider-reveal",
    )
    Box(
        modifier = modifier
            .fillMaxWidth()
            .height((HomeMetrics.DIVIDER_H * s).dp)
            .then(if (testTag != null) Modifier.testTag(testTag) else Modifier)
            .alpha(alpha)
            .background(FuegoColor.Hairline),
    )
}

// ═════════════════════════════════════════════════════════════════════════
// LA ZONA DE LAS CUATRO — UN SOLO pointerInput, gestos unificados.
// v17.9.14 · LA LEY DEL TOQUE PURO (ajuste ① del Redmi): el toque corto
// SOLO abre si el desplazamiento total down→up — hypot(dx, dy) — es
// estrictamente menor que viewConfiguration.touchSlop y no hubo ningún
// gesto activo (swipe, menú o arrastre). Los movimientos sin reclamar
// DEJAN DE CONSUMIRSE: el pager de la casa ve el swipe horizontal y el
// cajón nace fluido también desde las CUATRO (ley r85: dx>0 → drawer).
// ═════════════════════════════════════════════════════════════════════════

/**
 * LA LEY DEL TOQUE PURO (pura, probada en el banco JVM): la decisión de
 * si un up abre una app o es solo el final de un gesto que manda.
 */
internal object LeyToqueCorto {
    /** ¿El dedo pasó el borde del toque? (hypot(dx, dy) ≥ touchSlop). */
    fun pasoElBorde(dx: Float, dy: Float, touchSlop: Float): Boolean =
        kotlin.math.hypot(dx, dy) >= touchSlop

    /** ¿Este up abre la app? Toque corto puro: sin swipe, sin menú, sin drag. */
    fun abreAlSoltar(
        swiped: Boolean,
        longPressed: Boolean,
        longAtUp: Boolean,
        dragStarted: Boolean,
    ): Boolean = !swiped && !longPressed && !longAtUp && !dragStarted
}

/**
 * Las CUATRO: 186,86dp (204·s), cuatro filas de 46,47. La pulsación larga
 * quieta abre el menú contextual temporizado; la pulsación larga + arrastre
 * entra en Drag & Drop real. El menú se abre AL SOLTAR (como el WebView
 * original): así la barra que nace jamás falsea la geometría del gesto.
 *
 * La lista no es scrollable: las cuatro filas viven enteras. El arrastre
 * viaja en `graphicsLayer { translationY }` con `shadowElevation = 12dp` y
 * la fila original deja un hueco de su misma altura.
 */
@OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)
@Composable
private fun AppZone(
    apps: ImmutableList<AppRowState>,
    actionRow: AppRowState?,
    menuSession: Long,
    revealed: Boolean,
    s: Float,
    onReveal: () -> Unit,
    onHoldReveal: (Boolean) -> Unit,
    onOpenApp: (AppRowState) -> Unit,
    onOpenMenu: (AppRowState) -> Unit,
    onInfo: (AppRowState) -> Unit,
    onRename: (AppRowState) -> Unit,
    onBlock: (AppRowState) -> Unit,
    onUninstall: (AppRowState) -> Unit,
    onMove: (Int, Int) -> Unit,
    onCloseActions: () -> Unit,
    onPickSlot: (Int) -> Unit,
) {
    val view = LocalView.current
    val motion = LocalFuegoMotion.current
    val density = LocalDensity.current
    val listState = rememberLazyListState()
    val latestApps by rememberUpdatedState(apps)
    val latestActionRow by rememberUpdatedState(actionRow)

    var dragIndex by remember { mutableStateOf(-1) }
    var dragOffsetY by remember { mutableStateOf(0f) }
    var pressedIndex by remember { mutableStateOf(-1) }

    val rowH = (HomeMetrics.ROW_H * s).dp
    val rowHpx = with(density) { rowH.toPx() }
    val zoneH = (HomeMetrics.APPS_H * s).dp
    val open = actionRow != null
    val topPadPx = if (open) {
        with(density) { ((HomeMetrics.ACTION_H + HomeMetrics.ACTION_MARGIN) * s).dp.toPx() }
    } else {
        0f
    }
    val listH = if (open) {
        ((HomeMetrics.APPS_H + HomeMetrics.ACTION_H + HomeMetrics.ACTION_MARGIN) * s).dp
    } else {
        zoneH
    }
    // La barra contextual cambia el aire de la lista: el gesto en curso lee
    // el valor VIVO (rememberUpdatedState), nunca el de una composición vieja.
    val currentTopPad by rememberUpdatedState(topPadPx)

    val revealAlpha by animateFloatAsState(
        targetValue = if (revealed) 1f else 0f,
        animationSpec = tween(
            durationMillis = motionDuration(FuegoMotion.DUR_REVEAL, motion),
            easing = FuegoMotion.Standard,
        ),
        label = "apps-reveal",
    )

    // La verdad del arrastre sube al velo: mientras se arrastra, la casa no
    // se vuelve a velar.
    LaunchedEffect(dragIndex) { onHoldReveal(dragIndex >= 0) }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            // v17.9.13-r12 · LA CUARTA FILA SOBRE EL DOCK (la ley open-zone
            // del original): con el menú abierto el contenedor respira
            // listH (menú + las CUATRO) — el web85 mide .home-apps 186,86
            // con las filas SANGRANDO por debajo (fav-row 4 en y 744,7,
            // su pie en 791,2 sobre el dock 748): la fila cuarta se pinta
            // ENCIMA del dock. Con height(zoneH) el LazyColumn se medía a
            // 186,86 y el viewport MATABA la fila 4 (el CI sólo veía tres
            // filas con el menú abierto — el web85 ve cuatro).
            .height(if (open) listH else zoneH)
            .testTag(FuegoTestTags.HOME_APP_ZONE)
            // El velo se abre con una pulsación larga en la zona (la ley
            // eE de .home-apps): SOLO vive cuando las filas duermen.
            .then(
                if (!revealed) {
                    Modifier.pointerInput(Unit) {
                        detectTapGestures(
                            onLongPress = {
                                view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                                onReveal()
                            },
                        )
                    }
                } else {
                    Modifier
                },
            ),
    ) {
        LazyColumn(
            state = listState,
            userScrollEnabled = false,
            modifier = Modifier
                .fillMaxWidth()
                .height(listH)
                .alpha(revealAlpha)
                .then(
                    if (revealed) {
                        Modifier.pointerInput(Unit) {
                            awaitEachGesture {
                                val down = awaitFirstDown(requireUnconsumed = false)
                                val topPad = currentTopPad
                                val yInList = down.position.y - topPad
                                val index = (yInList / rowHpx).toInt()
                                    .coerceIn(0, latestApps.lastIndex.coerceAtLeast(0))
                                val app = latestApps.getOrNull(index)
                                    ?: return@awaitEachGesture
                                down.consume()
                                pressedIndex = index
                                dragIndex = -1
                                dragOffsetY = 0f
                                var dragStarted = false
                                var longPressed = false
                                // v17.9.13 · EL MENÚ NACE CON EL DEDO AÚN APOYADO:
                                // la casa abre la barra a los 500 ms (el long-press
                                // del WebView original) y NO espera a que el dedo
                                // suelte para mostrarla. Un dedo quieto NO genera
                                // motion events: el primer await vive bajo
                                // withTimeoutOrNull(500) — si el tiempo pasa sin
                                // eventos, la barra nace igual. Si el dedo
                                // arranca, la barra se oculta y la fila viaja sola.
                                var menuAbierto = false
                                var esperando = true
                                var lastY = down.position.y
                                val downTime = down.uptimeMillis
                                val originIndex = index
                                // v17.9.14 · EL TOQUE QUE MIENTE (ajuste ①): la
                                // bandera del gesto que manda — con movimiento
                                // total ≥ touchSlop este dedo JAMÁS abre una app
                                // (ni al soltar, ni con menú temporizado).
                                var swiped = false

                                while (true) {
                                    // EL RELOJ DEL LONG-PRESS: el primer await
                                    // caduca a los 500 ms; después, el gesto
                                    // respira sin reloj hasta que el dedo suelte.
                                    val event = if (esperando) {
                                        // El await vive bajo el withTimeoutOrNull
                                        // DEL SCOPE DE PUNTEROS (miembro de
                                        // AwaitPointerEventScope): su lambda respira
                                        // en el scope restringido, así awaitPointerEvent
                                        // es legal y el timeout se caza dentro. Un
                                        // dedo quieto no genera motion events y la barra
                                        // nace igual a los 500 ms.
                                        withTimeoutOrNull(500L) {
                                            awaitPointerEvent()
                                        }
                                    } else {
                                        awaitPointerEvent()
                                    }
                                    if (event == null) {
                                        // 500 ms sin un solo evento: la barra nace.
                                        if (!app.ghost && !longPressed) {
                                            longPressed = true
                                            menuAbierto = true
                                            view.performHapticFeedback(
                                                HapticFeedbackConstants.LONG_PRESS,
                                            )
                                            onOpenMenu(app)
                                        }
                                        esperando = false
                                        continue
                                    }
                                    esperando = false
                                    val change = event.changes.firstOrNull { it.id == down.id }
                                        ?: break
                                    // v17.9.14 · EL PAGER TOMÓ EL GESTO: un swipe
                                    // horizontal de la casa cruzó SU slop y consumió
                                    // los eventos — la zona suelta el dedo aquí
                                    // mismo, sin abrir nada (el cajón manda).
                                    if (change.isConsumed && !dragStarted && !longPressed) {
                                        pressedIndex = -1
                                        break
                                    }
                                    if (change.changedToUp()) {
                                        // v17.9.14 (ajuste ①): la retención al soltar
                                        // exige un dedo QUE NO SE MOVIÓ — el original
                                        // mata el temporizador del long-press con el
                                        // primer movimiento (eY: |dx|>8 || |dy|>8).
                                        val longAtUp = !swiped &&
                                            change.uptimeMillis - downTime >= 500
                                        if (dragStarted) {
                                            view.performHapticFeedback(
                                                HapticFeedbackConstants.GESTURE_END,
                                            )
                                            dragIndex = -1
                                            dragOffsetY = 0f
                                        } else if (longPressed || longAtUp) {
                                            // El menú ya nació a los 500 ms; si el
                                            // reloj no llegó a ver la retención
                                            // (un hipo de eventos), nace al soltar.
                                            if (!menuAbierto && !app.ghost) {
                                                view.performHapticFeedback(
                                                    HapticFeedbackConstants.LONG_PRESS,
                                                )
                                                onOpenMenu(app)
                                            }
                                        } else if (LeyToqueCorto.abreAlSoltar(
                                                swiped, longPressed, longAtUp, dragStarted,
                                            )
                                        ) {
                                            if (app.ghost) {
                                                onPickSlot(app.slot)
                                            } else {
                                                onOpenApp(app)
                                            }
                                        }
                                        // si el dedo se movió (swiped): el gesto que
                                        // manda no abre — la app jamás nace por error.
                                        pressedIndex = -1
                                        break
                                    }
                                    // v17.9.14 · EL DESPLAZAMIENTO TOTAL (ambos ejes,
                                    // hypot): al pasar el borde del toque el gesto se
                                    // convierte en swipe — mata el menú temporizado
                                    // (la ley del original) y cancela el toque corto.
                                    val dx = change.position.x - down.position.x
                                    val dyTotal = change.position.y - down.position.y
                                    if (!swiped &&
                                        LeyToqueCorto.pasoElBorde(
                                            dx, dyTotal, viewConfiguration.touchSlop,
                                        )
                                    ) {
                                        swiped = true
                                        pressedIndex = -1
                                        // El menú que respiraba con el dedo quieto
                                        // muere cuando el dedo manda un swipe.
                                        if (menuAbierto && !longPressed) {
                                            menuAbierto = false
                                            onCloseActions()
                                        }
                                    }
                                    // El menú temporizado exige un dedo que NO cruzó
                                    // el borde (el original mata el reloj con el
                                    // primer movimiento).
                                    if (!longPressed && !swiped &&
                                        change.uptimeMillis - downTime >= 500
                                    ) {
                                        longPressed = true
                                        view.performHapticFeedback(
                                            HapticFeedbackConstants.LONG_PRESS,
                                        )
                                        // v17.9.13 · EL MENÚ VIVE MIENTRAS EL DEDO
                                        // RESPIRA: la barra nace YA (con su
                                        // temporizador de 6 s) y las filas bajan a
                                        // su aire — el gesto sigue vivo.
                                        if (!app.ghost && !menuAbierto) {
                                            menuAbierto = true
                                            onOpenMenu(app)
                                        }
                                    }
                                    val dy = change.position.y - down.position.y
                                    if (!dragStarted && longPressed && !app.ghost &&
                                        abs(dy) > viewConfiguration.touchSlop
                                    ) {
                                        dragStarted = true
                                        dragIndex = originIndex
                                        // v17.9.13 · AL ARRASTRAR, EL MENÚ SE OCULTA
                                        // (la ley del original: la fila viaja sola,
                                        // la barra contextual muere). La fila vuelve
                                        // a su sitio: el offset crudo del dedo la
                                        // clava bajo el dedo en el mismo frame.
                                        if (menuAbierto) {
                                            menuAbierto = false
                                            onCloseActions()
                                        }
                                        // v17.9.12 · EL PRIMER PASO YA NACE SUJETO
                                        // a los límites del contenedor (defecto ③).
                                        dragOffsetY = dragOffsetLimitado(
                                            dy, originIndex, rowHpx,
                                            latestApps.lastIndex.coerceAtLeast(0),
                                        )
                                        // La primera coordenada del arrastre ya está
                                        // contada en dragOffsetY: si no se actualiza
                                        // lastY aquí, el bloque de abajo la vuelve a
                                        // sumar y la fila salta una posición de más.
                                        lastY = change.position.y
                                        // La barra contextual, si vive, se queda
                                        // quieta: el contenido no salta bajo el
                                        // dedo y el arrastre respira estable.
                                        view.performHapticFeedback(
                                            HapticFeedbackConstants.GESTURE_START,
                                        )
                                    }
                                    if (dragStarted) {
                                        dragOffsetY += change.position.y - lastY
                                        // v17.9.12 · LOS LÍMITES FÍSICOS DEL
                                        // CONTENEDOR (el defecto ③ del Redmi: la
                                        // fila salía de la casa hacia el infinito).
                                        // La caja de la fila flotante — topPad +
                                        // dragIndex·rowH + dragOffsetY — vive ENTRE
                                        // el techo de la primera fila y el pie de
                                        // la cuarta: jamás un píxel fuera del aire
                                        // de las CUATRO, venga lo que venga el dedo.
                                        dragOffsetY = dragOffsetLimitado(
                                            dragOffsetY, dragIndex, rowHpx,
                                            latestApps.lastIndex.coerceAtLeast(0),
                                        )
                                        val target = (
                                            dragIndex +
                                                (dragOffsetY / rowHpx).roundToInt()
                                            ).coerceIn(0, latestApps.lastIndex.coerceAtLeast(0))
                                        if (target != dragIndex) {
                                            onMove(dragIndex, target)
                                            dragOffsetY -= (target - dragIndex) * rowHpx
                                            dragIndex = target
                                            view.performHapticFeedback(
                                                HapticFeedbackConstants.TEXT_HANDLE_MOVE,
                                            )
                                        }
                                    }
                                    lastY = change.position.y
                                    // v17.9.14 · EL CONSUMO QUE MANDA: sólo se
                                    // reclaman los movimientos con gesto propio
                                    // (menú o arrastre de fila). Un swipe sin
                                    // reclamar deja respirar los eventos: el pager
                                    // de la casa ve el swipe horizontal y el cajón
                                    // nace fluido también desde las CUATRO.
                                    if (dragStarted || longPressed || menuAbierto) {
                                        change.consume()
                                    }
                                }
                            }
                        }
                    } else {
                        Modifier
                    },
                ),
            contentPadding = PaddingValues(
                top = (if (open) {
                    (HomeMetrics.ACTION_H + HomeMetrics.ACTION_MARGIN) * s
                } else {
                    0f
                }).dp,
            ),
        ) {
            itemsIndexed(
                apps,
                key = { _, app -> "${app.packageName}:${app.slot}" },
                contentType = { _, _ -> "fav-row" },
            ) { index, app ->
                val isDragged = index == dragIndex
                if (isDragged) {
                    // El hueco: la fila agarre viaja en la capa flotante.
                    Box(modifier = Modifier.fillMaxWidth().height(rowH))
                } else {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(rowH)
                            .animateItem(
                                fadeInSpec = null,
                                fadeOutSpec = null,
                                placementSpec = tween(
                                    durationMillis = motionDuration(
                                        FuegoMotion.DUR_ROW,
                                        motion,
                                    ),
                                    easing = FuegoMotion.Standard,
                                ),
                            )
                            .testTag(FuegoTestTags.homeAppRow(index)),
                    ) {
                        AppRow(
                            app = app,
                            grabbed = false,
                            menuOpen = latestActionRow == app,
                            s = s,
                            modifier = Modifier.fillMaxWidth(),
                        )
                    }
                }
            }
        }

        // La capa flotante de la fila agarre (z 50, sombra y aro de la casa).
        if (dragIndex in apps.indices) {
            val top = topPadPx + dragIndex * rowHpx + dragOffsetY
            Box(
                modifier = Modifier
                    .offset { IntOffset(x = 0, y = top.roundToInt()) }
                    .fillMaxWidth()
                    .height(rowH),
            ) {
                AppRow(
                    app = apps[dragIndex],
                    grabbed = true,
                    menuOpen = false,
                    s = s,
                    modifier = Modifier.fillMaxWidth(),
                )
            }
        }

        // La barra contextual: laika del original (open-zone) — la barra
        // nace ARRIBA de las filas y las empuja hacia abajo.
        if (actionRow != null) {
            AppActionBar(
                app = actionRow,
                // v18.0.0 · la sesión del menú: la línea ámbar nace con CADA
                // apertura (reabrir para la misma app ya no encuentra el
                // Animatable muerto en 0f).
                session = menuSession,
                s = s,
                onInfo = onInfo,
                onUninstall = onUninstall,
                onRename = onRename,
                onBlock = onBlock,
                onClose = { pressedIndex = -1; onCloseActions() },
                modifier = Modifier.align(Alignment.TopCenter),
            )
        }
    }
}

/**
 * La barra de acciones contextuales del original (favorite_apps.dart):
 * fondo --surface, radio 12, borde hairline 0,5, sombra 0 6 18 #00000080,
 * padding 6 y CINCO chips de 55×44: INFO · DESINSTALAR · NOMBRE · BLOQUEAR
 * (ámbar) · CERRAR. El temporizador de 6 s vive en la línea de progreso.
 */
@Composable
private fun AppActionBar(
    app: AppRowState,
    session: Long,
    s: Float,
    onInfo: (AppRowState) -> Unit,
    onUninstall: (AppRowState) -> Unit,
    onRename: (AppRowState) -> Unit,
    onBlock: (AppRowState) -> Unit,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    LaunchedEffect(session) {
        delay(FuegoMotion.DUR_ACTION_TIMEOUT.toLong())
        onClose()
    }
    // v18.0.0 · LA LÍNEA QUE SIEMPRE SE CONSUME (el defecto ③ del Redmi):
    // el Animatable se aferra a la SESIÓN del menú (un pulso nuevo en cada
    // apertura) — jamás a la identidad de la app, que repetida dejaba la
    // línea estática en su valor muerto.
    val progress = remember(session) { Animatable(1f) }
    LaunchedEffect(session) {
        progress.animateTo(
            targetValue = 0f,
            animationSpec = tween(
                durationMillis = FuegoMotion.DUR_ACTION_TIMEOUT,
                easing = LinearEasing,
            ),
        )
    }
    Box(
        modifier = modifier
            .fillMaxWidth()
            .height((HomeMetrics.ACTION_H * s).dp)
            .testTag(FuegoTestTags.HOME_ACTION_BAR)
            .shadow(
                elevation = 18.dp,
                shape = FuegoShape.MD,
                clip = false,
                ambientColor = FuegoColor.ActionBarShadow,
                spotColor = FuegoColor.ActionBarShadow,
            )
            .background(FuegoColor.Surface, FuegoShape.MD)
            .border(0.5.dp, FuegoColor.Hairline, FuegoShape.MD),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding((HomeMetrics.ACTION_PAD * s).dp),
            horizontalArrangement = Arrangement.SpaceAround,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            ActionChip(
                icon = FuegoChrome.glyph("Info"),
                label = "INFO",
                s = s,
                onClick = { onInfo(app) },
            )
            ActionChip(
                icon = FuegoChrome.glyph("Delete"),
                label = "DESINSTALAR",
                s = s,
                onClick = { onUninstall(app) },
            )
            ActionChip(
                icon = FuegoChrome.glyph("Edit"),
                label = "NOMBRE",
                s = s,
                onClick = { onRename(app) },
            )
            ActionChip(
                icon = FuegoChrome.glyph("Block"),
                label = "BLOQUEAR",
                s = s,
                accent = true,
                onClick = { onBlock(app) },
            )
            ActionChip(
                icon = FuegoChrome.glyph("Close"),
                label = "CERRAR",
                s = s,
                close = true,
                onClick = onClose,
            )
        }
        // action-progress: la línea ámbar que se consume en 6 s (8·s de
        // aire a cada lado del bar, pegada a su pie).
        Box(
            modifier = Modifier
                .align(Alignment.BottomStart)
                .fillMaxWidth()
                .padding(
                    start = (8f * s).dp,
                    end = (8f * s).dp,
                    bottom = (2f * s).dp,
                )
                .height((HomeMetrics.ACTION_PROGRESS_H * s).dp)
                .background(FuegoColor.Ember.copy(alpha = 0.38f))
                .testTag(FuegoTestTags.HOME_ACTION_PROGRESS)
                .graphicsLayer {
                    scaleX = if (progress.value <= 0f) 0f else progress.value
                    transformOrigin = TransformOrigin(0f, 0.5f)
                },
        )
    }
}

/** .action-chip: 55×44 (×s), icono 20·s y etiqueta 8·s/500 ls 1·s. */
@Composable
private fun ActionChip(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    label: String,
    s: Float,
    onClick: () -> Unit,
    accent: Boolean = false,
    close: Boolean = false,
) {
    val view = LocalView.current
    val color = when {
        accent -> FuegoColor.Ember
        close -> FuegoColor.Ink2
        else -> FuegoColor.Ink
    }
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier
            .size(
                width = (HomeMetrics.CHIP_W * s).dp,
                height = (HomeMetrics.CHIP_H * s).dp,
            )
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
            ) {
                view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                onClick()
            },
    ) {
        androidx.compose.foundation.Image(
            imageVector = icon,
            contentDescription = null,
            colorFilter = ColorFilter.tint(color.copy(alpha = if (close) 0.75f else 0.9f)),
            modifier = Modifier.size((20f * s).dp),
        )
        Spacer(Modifier.height((3f * s).dp))
        Text(
            text = label,
            style = FuegoType.ActionChip.design(HomeMetrics.homeTextScale(s)),
            color = color.copy(alpha = 0.55f),
            // v17.9.12 · LA ETIQUETA COMPLETA (el defecto ③ del Redmi: el
            // chip de 55dp RECORTABA «DESINSTALAR» a «DESINSTALA»). El
            // original web85 deja que la etiqueta sangre su chip (.action-chip
            // sin overflow clip): 11 letras a 8px + ls 1px ≈ 69px sobre los
            // 60 del chip, centradas — el sangrado (~4,6dp por lado) vive
            // en el aire de 5,6dp que separa los chips y JAMÁS toca al
            // vecino. maxLines 1 + softWrap false + overflow Visible: la
            // palabra entera, siempre, como la casa.
            maxLines = 1,
            softWrap = false,
            overflow = TextOverflow.Visible,
        )
    }
}

// ═════════════════════════════════════════════════════════════════════════
// LA HOJA DEL FUEGO
// ═════════════════════════════════════════════════════════════════════════

/** El contenido de la hoja del fuego (piloto: estado y ley del número). */
@Composable
private fun FireDetailsContent(state: HomeUiState) {
    val law = remember(state.fire.value) { fireLawOf(state.fire.value) }
    Column(modifier = Modifier.fillMaxWidth()) {
        Text(
            text = "EL FUEGO",
            style = FuegoSheetTitle,
            color = FuegoColor.Pearl,
        )
        Spacer(Modifier.height(14.dp))
        Row(verticalAlignment = Alignment.Bottom) {
            Text(
                text = state.fire.value.toString(),
                style = FuegoType.FireNumber.copy(fontSize = 40.sp, lineHeight = 40.sp),
                color = law,
            )
            Spacer(Modifier.width(6.dp))
            Text(
                text = "/ ${state.fire.cap}",
                style = FuegoType.FireUnit,
                color = FuegoColor.Ink3,
                modifier = Modifier.padding(bottom = 4.dp),
            )
        }
        Spacer(Modifier.height(18.dp))
        FireDataRow("LEY", state.fire.law.uppercase())
        FireDataRow("SEMILLA", state.fire.seed.toString())
        FireDataRow("EVOLUCIÓN", "${(state.fire.evolution * 100).roundToInt()} por ciento")
        FireDataRow("PASES HOY", state.fire.passesAvailable.toString())
        FireDataRow("RACHA", "${state.anchor.streakDays} días")
        Spacer(Modifier.height(10.dp))
        Text(
            text = state.anchor.phrase.uppercase(),
            style = FuegoType.AnchorPhrase.copy(fontSize = 18.sp, lineHeight = 20.sp),
            color = FuegoColor.Pearl,
        )
    }
}

@Composable
private fun FireDataRow(key: String, value: String) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 5.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
    ) {
        Text(text = key, style = FuegoType.Mono, color = FuegoColor.Ink3)
        Text(text = value, style = FuegoType.Mono, color = FuegoColor.Ink2)
    }
}

/** El color de la cifra con la MISMA ley de la casa (rampa zip). */
private fun fireLawOf(value: Int): Color {
    val ramp = listOf(
        FuegoColor.Rescalo,
        Color(0xFFFF6A1A),
        FuegoColor.Flame,
        FuegoColor.Ember,
        FuegoColor.ColdBlue,
    )
    val t = (value.coerceIn(0, 100) / 100f) * (ramp.size - 1)
    val low = if (value <= 5) 0 else (t.toInt()).coerceAtMost(ramp.size - 2)
    val frac = if (value <= 5) 0f else t - low
    return androidx.compose.ui.graphics.lerp(ramp[low], ramp[low + 1], frac)
}

// ═════════════════════════════════════════════════════════════════════════
// LOS DIÁLOGOS DE LA CASA (el original: AlertDialog oscuro de Flutter)
// ═════════════════════════════════════════════════════════════════════════

/** «Tu frase» — el editor de la frase ancla (visual_anchor.dart). */
@Composable
private fun PhraseEditorDialog(
    initial: String,
    onSave: (String) -> Unit,
    onDismiss: () -> Unit,
) {
    var text by remember { mutableStateOf(initial) }
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = FuegoColor.Bg,
        titleContentColor = FuegoColor.Ink,
        textContentColor = FuegoColor.Ink,
        title = { Text(text = "Tu frase", style = FuegoType.Body.copy(fontSize = 15.sp)) },
        text = {
            HouseTextField(
                value = text,
                onValueChange = { if (it.length <= 120) text = it },
                hint = "Escribe tu compromiso…",
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("Cancelar", color = FuegoColor.Ink3)
            }
        },
        confirmButton = {
            TextButton(onClick = { onSave(text) }) {
                Text("Guardar", color = FuegoColor.Pearl)
            }
        },
    )
}

/** «NOMBRE EN TU HOME» — el renombre privado de favorite_apps.dart. */
@Composable
private fun RenameHomeDialog(
    initial: String,
    onSave: (String) -> Unit,
    onDismiss: () -> Unit,
) {
    var text by remember { mutableStateOf(initial) }
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = FuegoColor.Bg,
        titleContentColor = FuegoColor.Ink,
        textContentColor = FuegoColor.Ink,
        title = {
            Text(
                text = "NOMBRE EN TU HOME",
                style = FuegoType.Body.copy(fontSize = 12.sp, letterSpacing = 1.sp),
            )
        },
        text = {
            HouseTextField(
                value = text,
                onValueChange = { if (it.length <= 18) text = it },
                hint = "El nombre que verás",
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("CANCELAR", color = FuegoColor.Ink2)
            }
        },
        confirmButton = {
            TextButton(onClick = { onSave(text) }) {
                Text("GUARDAR", color = FuegoColor.Ember)
            }
        },
    )
}

/** «BLOQUEAR PARA SIEMPRE» — la acción fuerte del original. */
@Composable
private fun BlockAppDialog(
    app: AppRowState,
    onConfirm: () -> Unit,
    onDismiss: () -> Unit,
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = FuegoColor.Bg,
        titleContentColor = FuegoColor.Ink,
        textContentColor = FuegoColor.Ink,
        title = {
            Text(
                text = "BLOQUEAR PARA SIEMPRE",
                style = FuegoType.Body.copy(fontSize = 12.sp, letterSpacing = 1.sp),
            )
        },
        text = {
            Text(
                text = "${app.label} sale de tu home al instante y entra en el muro. " +
                    "Se deshace en Ajustes → Lista negra.",
                style = FuegoType.Body.copy(fontSize = 12.sp, color = FuegoColor.Ink2),
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) {
                Text("CANCELAR", color = FuegoColor.Ink2)
            }
        },
        confirmButton = {
            TextButton(onClick = onConfirm) {
                Text("BLOQUEAR", color = FuegoColor.Rescalo)
            }
        },
    )
}

/** El campo de la casa: cápsula oscura, borde hairline y cursor ámbar. */
@Composable
private fun HouseTextField(
    value: String,
    onValueChange: (String) -> Unit,
    hint: String,
) {
    // NOTA: el borde es estático — el estado de foco dentro del diálogo
    // relayout infinito en Robolectric; el campo se enfoca al tocarlo y el
    // teclado nativo despierta (el foco GPU vivo vive en el buscador).
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(10.dp))
            .background(FuegoColor.Surface)
            .border(0.5.dp, FuegoColor.Hairline, RoundedCornerShape(10.dp))
            .padding(horizontal = 14.dp, vertical = 12.dp),
    ) {
        if (value.isEmpty()) {
            Text(text = hint, style = FuegoType.Body, color = FuegoColor.Ink3)
        }
        BasicTextField(
            value = value,
            onValueChange = onValueChange,
            singleLine = true,
            textStyle = FuegoType.Body.copy(color = FuegoColor.Ink),
            cursorBrush = SolidColor(FuegoColor.Ember),
            modifier = Modifier.fillMaxWidth(),
        )
    }
}
