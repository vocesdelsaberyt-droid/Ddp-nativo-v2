package com.fuego.launcher.ui.screens

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
// v17.9.6 · EL OÍDO DEL IME: WindowInsets.ime para la banda del riel y
// la lista que respira sobre el teclado (ley r89 de la casa).
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
// v17.9.6 · LA ILUMINACIÓN VIVA + EL RIEL CON EL TECLADO: drawBehind
// (los destellos de la cápsula) y onFocusChanged (el foco que despierta).
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.view.HapticFeedbackConstants
import com.fuego.launcher.ui.components.FuegoChrome
import com.fuego.launcher.ui.components.FuegoGlyphLaw
import com.fuego.launcher.ui.state.AppRowState
import com.fuego.launcher.ui.state.DrawerApp
import com.fuego.launcher.ui.state.DrawerAppState
import com.fuego.launcher.ui.state.HomeUiEvent
import com.fuego.launcher.ui.state.HomeUiState
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoInsets
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.designScale
import com.fuego.launcher.ui.theme.design
import com.fuego.launcher.ui.theme.fuegoInsets
import kotlinx.coroutines.launch
import kotlinx.collections.immutable.ImmutableList
import kotlinx.collections.immutable.toPersistentList
import java.text.Normalizer
import kotlin.math.roundToInt

/**
 * FUEGO · EL CAJÓN DE APPS (FASE 4 · PARIDAD 1:1) — nativo 100% Jetpack Compose.
 *
 * VEREDICTO DE LAS CAPTURAS REALES DEL REDMI (21:17, 16/12/26) Y SUS CURAS:
 *
 *   DEFECTO 1 — «Riel A-Z flotando en mitad de la pantalla»: el riel vivía
 *   en un Column a SANGRE (matchParentSize) con letras centradas
 *   horizontalmente → las 27 letras caían en el CENTRO X del cristal
 *   (medido a x=536/1080, 49,6% del ancho). LA CURA: la ley CSS VERBATIM
 *   de la casa (.dr-rail: position:absolute; right:3px) — el riel viste
 *   align(Alignment.CenterEnd) + end 3·s, área táctil de 26·s a la
 *   izquierda (padding-left del CSS), letra activa .on (ember + glow +
 *   fondo #FFB53D29), letras crecidas a 8,5px durante el drag (.dragging)
 *   y LA BURBUJA (dr-bubble: 118×118, fondo #0B0B0DF2, borde #FFB53D85)
 *   con letra grande + número de apps, al dedo.
 *
 *   DEFECTO 2 — «Catálogo de 2 apps bajo la letra A»: buildSections ordenaba
 *   el TreeMap con compareBy { '#'→1, resto→0 }: TODAS las letras pesaban
 *   IGUAL → cada sección PISABA a la anterior y solo sobrevivía la última
 *   (YouTube + YT Music bajo la llave "A", contador 2). LA CURA: orden
 *   natural A→Z con '#' al final (thenBy), cada letra respira su sección.
 *   La altura de fila (53·s) YA era la correcta (pitch medido 48,7dp en el
 *   Redmi = 53 × 0,916): el «hueco gigante» era la lista MUERTA.
 *
 *   DEFECTO 4 — «Cabecera descuadrada»: el aire superior contaba la barra
 *   de estado DOS veces (fPadTop + statusTopDp + 8·s = 55dp cuando la ley
 *   del CSS es calc(sat + 8px) = 31dp). LA CURA: insets.top + 8·s, una
 *   sola verdad (la ventana ya vive edge-to-edge de verdad — FuegoInsets).
 *
 * El resto de la verdad medida (spec_p0_cajon.json del original con el BOOT
 * real, 54 apps) sigue VERBATIM: buscador cápsula 54px, filas 53px con
 * glifo r80 22×22 (svg 19), sellos PASE/BLOQUEADA, secciones pegajosas y la
 * hoja del long-press (FIJAR · INFO · DESINSTALAR · NOMBRE).
 */
@Composable
fun DrawerScreen(
    state: HomeUiState,
    onEvent: (HomeUiEvent) -> Unit,
    onGoHome: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val s = designScale()
    val insets = fuegoInsets()
    val navBottomDp = insets.bottom
    // v17.9.6 · EL OÍDO DEL TECLADO (r89): el cajón entero respira sobre
    // el IME — la lista y el riel recalculan su banda útil al abrirse.
    val density = LocalDensity.current
    val imeBottom = with(density) { WindowInsets.ime.getBottom(this).toDp() }

    val listState = rememberLazyListState()
    // El filtro instantáneo (la casa del original: contains, minúsculas).
    val drawer = state.drawer
    val sections by remember(drawer.apps, drawer.query) {
        derivedStateOf { buildSections(drawer.apps, drawer.query).toPersistentList() }
    }
    val visibleCount = sections.sumOf { it.apps.size }

    Box(modifier = modifier.fillMaxSize().background(FuegoColor.Bg)) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                // r91: el cajón nace a sangre; su cabecera respira el cielo
                // como aire INTERNO (sat + 8, la ley del original) y abajo
                // respeta la barra del sistema — y el TECLADO (r89: la
                // lista respira sobre él, ni una app escondida).
                .padding(bottom = navBottomDp + imeBottom),
        ) {
            // ── LA CABECERA ────────────────────────────────────────────
            DrawerHeader(
                count = visibleCount,
                onBack = onGoHome,
                // LA LEY DEL CSS (r86/r91): calc(--fuego-sat + 8px) — el aire
                // de la cabecera es la barra de estado MÁS 8, contada UNA
                // sola vez (el doble conteo de la Fase 3 murió).
                padTop = insets.top + (18f * s).dp,
                s = s,
            )

            // ── EL BUSCADOR ────────────────────────────────────────────
            DrawerSearch(
                query = drawer.query,
                onQuery = { onEvent(HomeUiEvent.DrawerQuery(it)) },
                s = s,
            )

            // ── LA LISTA ───────────────────────────────────────────────
            DrawerList(
                listState = listState,
                sections = sections,
                pickerSlot = drawer.pickerSlot,
                onOpenApp = { onEvent(HomeUiEvent.OpenDrawerApp(it)) },
                onLongPress = { onEvent(HomeUiEvent.OpenDrawerSheet(it)) },
                onPick = { app, slot -> onEvent(HomeUiEvent.AssignFavorite(app, slot)) },
                s = s,
            )
        }

        // ── EL RIEL A-Z (defecto 1: anclado al BORDE DERECHO) ────────────
        DrawerRail(
            sections = sections,
            listState = listState,
            topPad = insets.top,
            bottomPad = navBottomDp,
            imeBottom = imeBottom,
            s = s,
            modifier = Modifier
                .align(Alignment.CenterEnd)
                .fillMaxHeight()
                .testTag(FuegoTestTags.DRAWER_RAIL),
        )

        // ── LA HOJA DEL LONG-PRESS (dr-sheet) ──────────────────────────
        val sheetApp = drawer.sheetApp
        if (sheetApp != null) {
            DrawerSheet(
                app = sheetApp,
                pinned = state.apps.any { it.packageName == sheetApp.packageName },
                renamed = sheetApp.label != sheetApp.realLabel,
                onDismiss = { onEvent(HomeUiEvent.DismissDrawerSheet) },
                onPin = { onEvent(HomeUiEvent.PinApp(sheetApp)) },
                onUnpin = { onEvent(HomeUiEvent.UnpinApp(sheetApp)) },
                onInfo = { onEvent(HomeUiEvent.DrawerAppInfo(sheetApp)) },
                onUninstall = { onEvent(HomeUiEvent.DrawerAppUninstall(sheetApp)) },
                onRename = { label -> onEvent(HomeUiEvent.RenameApp(sheetApp, label)) },
                navBottom = navBottomDp,
                s = s,
            )
        }
    }
}

/** Etiquetas del banco de paridad (VisualParityTest): cero coste en layout. */
internal object FuegoTestTags {
    const val DRAWER_RAIL = "dr-rail"
    const val DRAWER_ROW = "dr-row"
    const val DRAWER_ICON = "dr-ico"
    const val DRAWER_SEARCH_INPUT = "dr-search-input"
    const val DRAWER_COUNT = "dr-count"
    const val HOME_ANCHOR_PHOTO = "anchor-photo"
    const val HOME_ANCHOR_PHRASE = "anchor-phrase"
    const val HOME_FIRE_NUMBER = "home-fire-number"
    // v17.9.12-r9 · LAS CAJAS DEL DOM (el banco mide el NODO con la caja
    // exacta — el párrafo interior de Robolectric mide 35px y miente).
    const val HOME_CLOCK_TIME = "home-clock-time"
    const val HOME_DATE = "home-date"
    const val HOME_DOCK = "home-dock"
    const val HOME_APP_ZONE = "home-apps"
    const val HOME_APP_ROW_PREFIX = "home-app-row-"
    // v17.9.13 · el glifo r80 de cada fila (el banco lo compara con el cajón)
    const val HOME_APP_ICON_PREFIX = "home-app-icon-"
    // v17.9.13 · la frase ancla (su TextLayoutResult: 2 líneas, sin «…»)
    const val HOME_PHRASE_TEXT = "home-anchor-phrase-text"
    const val HOME_ACTION_BAR = "home-action-bar"
    const val HOME_ACTION_PROGRESS = "home-action-progress"
    const val HOME_DIVIDER_UP = "home-divider-up"
    const val HOME_DIVIDER_DOWN = "home-divider-down"

    // ── v17.9.12 · LA HOJA DE PASES NUEVA (el defecto ⑤ del Redmi) ────
    const val HOJA_PASES = "pa-sheet"
    const val HOJA_PASES_DOSIS = "pa-dosis"
    const val HOJA_PASES_TOKEN_VIVO = "pa-token-vivo"
    const val HOJA_PASES_TOKEN_GASTADO = "pa-token-gastado"

    // ── v18.0.0 · EL RITUAL DEL PASE (trigger → breath → entrega) ──
    const val PA_TRIGGER = "pa-trigger"
    const val PA_BREATH = "pa-breath"
    const val PA_ENTREGA = "pa-entrega"
    // v17.9.14 · EL FUEGO REAL DEL RECIBO (la llama auténtica + el número
    // 45→25): el banco JVM los lee por su resource-id.
    const val PA_ENTREGA_FUEGO = "pa-entrega-fuego"
    const val PA_ENTREGA_NUM = "pa-entrega-num"
    const val HOJA_PASES_APP = "pa-app"
    const val HOJA_PASES_ORO = "pa-oro"
    // v17.9.13-r12 · la píldora «PRÓXIMAMENTE» en su caja exacta del DOM
    // (74,91 × 17,33) — el banco la mide por su resource-id.
    const val HOJA_PASES_PILL = "pa-oro-pill"
    const val HOJA_PASES_MIRROR = "pa-mirror"
    const val HOJA_PASES_CANCELAR = "pa-cancelar"

    /** La fila i de la casa (la CI y el banco leen su resource-id). */
    fun homeAppRow(index: Int) = "$HOME_APP_ROW_PREFIX$index"

    /** El icono r80 de la fila de la casa (el mismo glifo que el cajón). */
    fun homeAppIcon(packageName: String) = "$HOME_APP_ICON_PREFIX$packageName"
}

// ═════════════════════════════════════════════════════════════════════════
// LA CABECERA
// ═════════════════════════════════════════════════════════════════════════

@Composable
private fun DrawerHeader(
    count: Int,
    onBack: () -> Unit,
    padTop: androidx.compose.ui.unit.Dp,
    s: Float,
) {
    val view = LocalView.current
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .padding(
                top = padTop,
                start = (24f * s).dp,
                end = (24f * s).dp,
                bottom = 8.dp,
            ),
    ) {
        // .dr-back: 38×38, círculo hairline, margen -8 (nace a 16 del cristal).
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier
                .offset(x = (-8f * s).dp)
                .size((38f * s).dp)
                .clip(CircleShape)
                .border(0.5.dp, FuegoColor.Hairline, CircleShape)
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                ) {
                    view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                    onBack()
                },
        ) {
            Image(
                imageVector = FuegoChrome.glyph("ArrowBackIosNew"),
                contentDescription = "Volver a la home",
                colorFilter = ColorFilter.tint(FuegoColor.Ink2),
                modifier = Modifier.size((14f * s).dp),
            )
        }
        Spacer(Modifier.width(12.dp))
        // v17.9.9 · LA CABECERA LITERAL DEL ORIGINAL (web85 .dr-head):
        // «APPS» Bebas 22 + el contador a la derecha. SIN subtítulos
        // inventados («LA BRUMA CON ORDEN» no existe en la casa).
        Text(
            text = "APPS",
            style = FuegoType.DrKicker,
            color = FuegoColor.Ink,
            maxLines = 1,
            modifier = Modifier.weight(1f),
        )
        Text(
            text = count.toString(),
            style = FuegoType.DrCount,
            color = FuegoColor.Ink3,
            maxLines = 1,
            modifier = Modifier.testTag(FuegoTestTags.DRAWER_COUNT),
        )
    }
}

// ═════════════════════════════════════════════════════════════════════════
// EL BUSCADOR (r89 «cápsula»)
// ═════════════════════════════════════════════════════════════════════════

@Composable
private fun DrawerSearch(
    query: String,
    onQuery: (String) -> Unit,
    s: Float,
) {
    var focused by remember { mutableStateOf(false) }
    val shape = RoundedCornerShape((13f * s).dp)
    // v17.9.8 · ILUMINACIÓN POR GPU: animateColorAsState + tween(150) —
    // ni BlurMaskFilter ni sombras: la cápsula respira a 120 FPS.
    val bgTop by animateColorAsState(
        targetValue = if (focused) FuegoColor.SearchFocusTop else FuegoColor.SearchTop,
        animationSpec = tween(150),
        label = "search-bg-top",
    )
    val bgBottom by animateColorAsState(
        targetValue = if (focused) FuegoColor.SearchFocusBottom else FuegoColor.SearchBottom,
        animationSpec = tween(150),
        label = "search-bg-bottom",
    )
    val bg = Brush.verticalGradient(listOf(bgTop, bgBottom))
    val borderColor by animateColorAsState(
        targetValue = if (focused) FuegoColor.SearchFocusBorder else FuegoColor.SearchRestBorder,
        animationSpec = tween(150),
        label = "search-border",
    )
    val glowProgress by animateFloatAsState(
        targetValue = if (focused) 1f else 0f,
        animationSpec = tween(150),
        label = "search-glow",
    )
    // El destello vivo: pintado ANTES del clip (respira fuera de la
    // cápsula) con gradientes acelerados por GPU — sin BlurMaskFilter.
    val glow = Modifier.drawBehind {
        if (glowProgress > 0.01f) {
            val radius = (13f * s).dp.toPx()
            val halo = (26f * s).dp.toPx() * glowProgress
            val ring = 1.dp.toPx()
            drawRoundRect(
                brush = Brush.radialGradient(
                    colors = listOf(
                        FuegoColor.SearchFocusBorder.copy(alpha = 0.30f * glowProgress),
                        Color.Transparent,
                    ),
                    center = center,
                    radius = (26f * s).dp.toPx(),
                ),
                topLeft = Offset(-halo, -halo),
                size = Size(size.width + halo * 2f, size.height + halo * 2f),
                cornerRadius = CornerRadius(radius + halo, radius + halo),
            )
            drawRoundRect(
                color = FuegoColor.SearchFocusBorder.copy(alpha = 0.24f * glowProgress),
                topLeft = Offset(-ring, -ring),
                size = Size(size.width + ring * 2f, size.height + ring * 2f),
                cornerRadius = CornerRadius(radius + ring, radius + ring),
            )
        }
    }

    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .padding(
                start = (18f * s).dp, end = (18f * s).dp,
                top = (10f * s).dp, bottom = (8f * s).dp,
            )
            .height((54f * s).dp)
            .then(glow)
            .clip(shape)
            .background(bg)
            .border(0.5.dp, borderColor, shape)
            .padding(start = (18f * s).dp, end = (8f * s).dp),
    ) {
        Image(
            imageVector = FuegoChrome.glyph("Search"),
            contentDescription = null,
            colorFilter = ColorFilter.tint(if (focused) FuegoColor.Ember else FuegoColor.Ink3),
            modifier = Modifier.size((17f * s).dp),
        )
        BasicTextField(
            value = query,
            onValueChange = onQuery,
            singleLine = true,
            textStyle = FuegoType.DrSearchInput.design(s).copy(color = FuegoColor.Ink),
            cursorBrush = SolidColor(FuegoColor.Ember),
            modifier = Modifier
                .weight(1f)
                .padding(start = (10f * s).dp, end = (10f * s).dp)
                // v17.9.6 · LA ILUMINACIÓN VIVA (el defecto del Redmi): el
                // estado focused NUNCA se asignaba — la cápsula dormía en
                // gris aunque el cursor ardia. onFocusChanged la despierta.
                .onFocusChanged { focused = it.isFocused }
                .testTag(FuegoTestTags.DRAWER_SEARCH_INPUT),
        )
        if (query.isNotEmpty()) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .size((34f * s).dp)
                    .clip(CircleShape)
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                    ) { onQuery("") },
            ) {
                Image(
                    imageVector = FuegoChrome.glyph("Close"),
                    contentDescription = "Limpiar búsqueda",
                    colorFilter = ColorFilter.tint(FuegoColor.Ink3),
                    modifier = Modifier.size((15f * s).dp),
                )
            }
        }
    }
}

// ═════════════════════════════════════════════════════════════════════════
// LA LISTA (secciones pegajosas + filas)
// ═════════════════════════════════════════════════════════════════════════

@androidx.compose.runtime.Immutable
internal data class DrawerSection(val letter: String, val apps: List<DrawerApp>)

/** La letra de una app: NFD, sin diacríticos, mayúscula, '#' si no es A-Z. */
internal fun sectionLetter(label: String): String {
    val norm = Normalizer.normalize(label.trim(), Normalizer.Form.NFD)
        .replace(Regex("\\p{Mn}+"), "")
    if (norm.isEmpty()) return "#"
    val c = norm[0].uppercaseChar()
    return if (c in 'A'..'Z') c.toString() else "#"
}

/** El filtro de la casa: contiene, insensible a caja y acentos. */
internal fun normalizeForSearch(text: String): String =
    Normalizer.normalize(text, Normalizer.Form.NFD)
        .replace(Regex("\\p{Mn}+"), "")
        .lowercase()

/**
 * LAS SECCIONES DE VERDAD (FASE 4 · defecto 2): A→Z en ORDEN NATURAL y '#'
 * respirando al final. La Fase 3 ordenaba el TreeMap con un comparador que
 * hacía IGUALES a todas las letras: cada put() PISABA a la sección previa
 * y solo la última letra sobrevivía (la captura del Redmi: «A» + YouTube +
 * YT Music + contador 2). La casa agrupa TODAS sus letras: 54 apps reales.
 */
internal fun buildSections(apps: List<DrawerApp>, query: String): List<DrawerSection> {
    val q = normalizeForSearch(query.trim())
    val filtered = if (q.isEmpty()) apps else apps.filter {
        normalizeForSearch(it.label).contains(q)
    }
    return filtered
        .groupBy { sectionLetter(it.label) }
        .toSortedMap(
            compareBy<String> { if (it == "#") 1 else 0 }
                .thenBy { it },
        )
        .map { (letter, list) -> DrawerSection(letter, list) }
}

/**
 * v18.0.0 · EL MAPA DE VERDAD DEL RIEL (el defecto ② del Redmi: arrastrar
 * a la Y aterrizaba en la G). La lista del LazyColumn no son 2 ítems por
 * sección: son 1 cabecera (stickyHeader TAMBIÉN es ítem) + N filas. El
 * viejo «sectionIndex × 2» pisaba el error acumulado de TODAS las
 * secciones previas — con A(3 apps) + G(1), la Y fantasma caía en el
 * índice 4, que ES la cabecera de la G. La cura: suma prefijada EXACTA
 * (1 + apps.size) y, para letras sin apps, la letra disponible
 * inmediatamente ANTERIOR (o la primera si aún no hay nada por encima).
 * PURO: el banco JVM lo prueba sin Compose (RailTargetsCanonTest).
 */
internal fun railTargets(
    sections: List<DrawerSection>,
    letters: List<String>,
): Map<String, Int> {
    var acc = 0
    val starts = HashMap<String, Int>(sections.size)
    sections.forEach { sec -> starts[sec.letter] = acc; acc += 1 + sec.apps.size }
    val out = HashMap<String, Int>(letters.size)
    var lastHit = -1
    letters.forEach { letter ->
        val direct = starts[letter]
        if (direct != null) lastHit = direct
        if (lastHit >= 0) out[letter] = lastHit
        else if (sections.isNotEmpty()) out[letter] = 0
    }
    return out
}

@OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)
@Composable
private fun ColumnScope.DrawerList(
    listState: LazyListState,
    sections: ImmutableList<DrawerSection>,
    pickerSlot: Int,
    onOpenApp: (DrawerApp) -> Unit,
    onLongPress: (DrawerApp) -> Unit,
    onPick: (DrawerApp, Int) -> Unit,
    s: Float,
) {
    val view = LocalView.current
    val keyboard = LocalSoftwareKeyboardController.current
    val latestSections by rememberUpdatedState(sections)

    // El teclado se esconde suavemente al hacer scroll (FASE 3 · C).
    LaunchedEffect(listState.isScrollInProgress) {
        if (listState.isScrollInProgress) keyboard?.hide()
    }

    LazyColumn(
        state = listState,
        modifier = Modifier
            .fillMaxWidth()
            .weight(1f),
        contentPadding = androidx.compose.foundation.layout.PaddingValues(
            top = (6f * s).dp,
            bottom = (64f * s).dp,
        ),
    ) {
        latestSections.forEach { section ->
            stickyHeader(key = "sec-${section.letter}") {
                DrawerSectionHeader(letter = section.letter, s = s)
            }
            itemsIndexed(
                section.apps,
                key = { _, app -> app.packageName },
                contentType = { _, _ -> "dr-row" },
            ) { _, app ->
                DrawerRow(
                    app = app,
                    picker = pickerSlot >= 0,
                    onOpen = {
                        if (pickerSlot >= 0) {
                            onPick(app, pickerSlot)
                        } else if (app.state != DrawerAppState.BLOCKED) {
                            onOpenApp(app)
                        } else {
                            view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                        }
                    },
                    onLongPress = { onLongPress(app) },
                    s = s,
                )
            }
        }
        if (latestSections.isEmpty()) {
            item(key = "empty") {
                DrawerEmpty(s = s)
            }
        }
    }
}

@Composable
private fun DrawerSectionHeader(letter: String, s: Float) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .background(FuegoColor.Bg)
            .padding(
                top = (12f * s).dp, bottom = (6f * s).dp,
                start = (24f * s).dp, end = (24f * s).dp,
            ),
    ) {
        Text(
            text = letter,
            style = FuegoType.DrSectionLetter.design(s),
            color = FuegoColor.Ember,
        )
        Spacer(Modifier.width((10f * s).dp))
        // r89: la regla NACE ámbar y se funde — linear-gradient(90deg,
        // #ff8a1f42 0%, hairline 30%, transparent 96%).
        Box(
            modifier = Modifier
                .weight(1f)
                .height(0.5.dp)
                .background(
                    Brush.horizontalGradient(
                        0f to FuegoColor.RuleEmber,
                        0.3f to FuegoColor.Hairline,
                        0.96f to Color.Transparent,
                    ),
                ),
        )
    }
}

@Composable
private fun DrawerRow(
    app: DrawerApp,
    picker: Boolean,
    onOpen: () -> Unit,
    onLongPress: () -> Unit,
    s: Float,
) {
    val view = LocalView.current
    val glyph = remember(app.packageName, app.label) {
        FuegoGlyphLaw.glyph(FuegoGlyphLaw.catFor(app.label, app.packageName))
    }
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .height((53f * s).dp)
            .padding(start = (24f * s).dp, end = (24f * s).dp)
            .testTag(FuegoTestTags.DRAWER_ROW)
            .pointerInput(app.packageName, picker) {
                detectTapGestures(
                    onTap = { onOpen() },
                    onLongPress = {
                        view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                        onLongPress()
                    },
                )
            },
    ) {
        // .dr-ico: caja 22×22, svg 19×19, trazo 1,7 (la ley r80, VERBATIM).
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier
                .size((22f * s).dp)
                .testTag(FuegoTestTags.DRAWER_ICON),
        ) {
            val tint = when (app.state) {
                DrawerAppState.BLOCKED -> FuegoColor.Fog
                else -> FuegoColor.Ink2
            }
            Image(
                imageVector = glyph,
                contentDescription = null,
                colorFilter = ColorFilter.tint(tint),
                modifier = Modifier
                    .size((19f * s).dp)
                    // v17.9.13 · el mundo r80 del icono (la home viste EL MISMO
                    // glifo; el banco compara ambas semánticas).
                    .semantics {
                        contentDescription =
                            "glifo-r80:" + FuegoGlyphLaw.catFor(app.label, app.packageName)
                    },
            )
        }
        Spacer(Modifier.width((12f * s).dp))
        Text(
            text = app.label,
            style = (if (picker) FuegoType.DrPickerLabel else FuegoType.DrRowLabel).design(s),
            color = when (app.state) {
                DrawerAppState.BLOCKED -> FuegoColor.Ink2
                else -> FuegoColor.Ink
            },
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.weight(1f),
        )
        // El sello: PASE (ink3 — r89: el pase en gris) o BLOQUEADA (fog).
        when (app.state) {
            DrawerAppState.TOLL -> Text(
                text = "PASE",
                style = FuegoType.DrStamp.design(s),
                color = FuegoColor.Ink3,
            )
            DrawerAppState.BLOCKED -> Text(
                text = "BLOQUEADA",
                style = FuegoType.DrStamp.design(s),
                color = FuegoColor.Fog,
            )
            DrawerAppState.NORMAL -> Unit
        }
    }
}

@Composable
private fun DrawerEmpty(s: Float) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = (90f * s).dp, bottom = (90f * s).dp),
    ) {
        Image(
            imageVector = FuegoChrome.glyph("Search"),
            contentDescription = null,
            colorFilter = ColorFilter.tint(FuegoColor.Ink3),
            modifier = Modifier.size((44f * s).dp),
        )
        Spacer(Modifier.height((14f * s).dp))
        Text(
            text = "SIN RESULTADOS",
            style = FuegoType.DrEmpty.design(s),
            color = FuegoColor.Ink3,
        )
    }
}

// ═════════════════════════════════════════════════════════════════════════
// EL RIEL A-Z (defecto 1: la ley CSS VERBATIM — right: 3px)
// ═════════════════════════════════════════════════════════════════════════

/**
 * .dr-rail de la casa, VERBATIM del CSS compilado (51d033…r85.css):
 *
 *   .dr-rail { position:absolute; top:112px (r89: primera fila −4px);
 *              bottom:64px; right:3px; padding-left:26px;
 *              flex-direction:column; justify-content:space-between }
 *   .dr-rail span { JBM 8px/500; ink3; padding:1px 4px; radius 3px }
 *   .dr-rail span.on { ember; text-shadow 0 0 9px #FFB53D73;
 *                       background #FFB53D29 }
 *   .dr-rail.dragging span { 8,5px; padding 1,5px 5px }
 *   .dr-bubble { 118×118; bg #0B0B0DF2; borde .5px #FFB53D85;
 *                radius 50%; columna centrada; gap 2px }
 *
 * El drag recorre el alfabeto con el dedo, vibra en cada letra nueva
 * (navigator.vibrate(6) del original → CONTEXT_CLICK), la lista viaja a
 * su sección y la burbuja nace con la LETRA y el NÚMERO de apps.
 */
@Composable
private fun DrawerRail(
    sections: ImmutableList<DrawerSection>,
    listState: androidx.compose.foundation.lazy.LazyListState,
    topPad: androidx.compose.ui.unit.Dp,
    bottomPad: androidx.compose.ui.unit.Dp,
    imeBottom: androidx.compose.ui.unit.Dp,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val haptic = LocalHapticFeedback.current
    val scope = rememberCoroutineScope()
    val density = LocalDensity.current

    // El alfabeto completo A-Z + '#' (la casa siempre viste los 27).
    val letters = remember(sections) { ('A'..'Z').map { it.toString() } + listOf("#") }
    val countOf = remember(sections) {
        letters.associate { letter -> letter to sections.count { it.letter == letter } }
    }

    // La letra activa + el drag vivo (la burbuja respira solo con el dedo).
    var activeLetter by remember { mutableStateOf<String?>(null) }
    var dragging by remember { mutableStateOf(false) }
    var bubbleY by remember { mutableFloatStateOf(0f) }

    // v17.9.6 · EL RIEL VIVE CON EL TECLADO (r89: «bottom: calc(64px +
    // var(--fuego-teclado))»): la banda útil de las letras se recalcula
    // con el IME y las 26 siguen operativas con el teclado abierto.
    val bandTop = topPad + (147f * s).dp
    val bandBottomPad = bottomPad + (64f * s).dp + imeBottom
    // La ley de las letras (r89): 8px − clamp(teclado×.008, 0, 2.2px) —
    // el teclado las compacta (el px del CSS vive en espacio de diseño).
    val imeDesignPx = if (s > 0f) imeBottom.value / s else 0f
    val letterRestPx = 8f - (imeDesignPx * 0.008f).coerceIn(0f, 2.2f)

    fun scrollToLetter(letter: String) {
        // v18.0.0 · el índice REAL del LazyColumn (cabecera + todas las
        // filas acumuladas), con caída a la letra anterior disponible.
        val target = railTargets(sections, letters)[letter]
        if (target != null) {
            scope.launch {
                // AL INSTANTE (el original asigna scrollTop sin animación).
                listState.scrollToItem(target)
            }
        }
    }

    fun letterAt(yPx: Float, heightPx: Float): String? {
        if (heightPx <= 0f || letters.isEmpty()) return null
        // LA BANDA (v17.9.6): el mapa dedo→letra vive en la franja REAL de
        // las letras (top 147 + bottom 64 + IME), no en la caja a sangre.
        val topPx = with(density) { bandTop.toPx() }
        val bottomPadPx = with(density) { bandBottomPad.toPx() }
        val usable = heightPx - topPx - bottomPadPx
        if (usable <= 0f) return null
        val rel = ((yPx - topPx) / usable).coerceIn(0f, 1f)
        val idx = (rel * (letters.size - 1)).toInt().coerceIn(0, letters.size - 1)
        return letters[idx]
    }

    fun onLetter(letter: String?) {
        if (letter == null || letter == activeLetter) return
        activeLetter = letter
        // v17.9.8 · EL HÁPTICO DEL ORIGINAL (TextHandleMove): una vibración
        // por cada letra nueva que el dedo pisa — la orden del Director.
        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        scrollToLetter(letter)
    }

    /**
     * v17.9.8 · LOS LÍMITES FÍSICOS DEL RIEL (coerceIn): la burbuja nace y
     * vive estrictamente entre la A y la # — su borde superior jamás cruza
     * la primera letra ni su borde inferior la última (el defecto del Redmi:
     * el indicador se perdía infinito fuera del riel).
     */
    fun clampBubbleY(rawY: Float, heightPx: Float): Float {
        val topPx = with(density) { bandTop.toPx() }
        val bottomPx = with(density) { bandBottomPad.toPx() }
        val half = with(density) { (118f * s).dp.toPx() } / 2f
        val min = topPx + half
        val max = heightPx - bottomPx - half
        if (max < min) return min
        return rawY.coerceIn(min, max)
    }

    // La raíz: la franja del riel (26px de aire + 13 de letra), a sangre
    // vertical, con su drag sobre TODO el ancho (padding-left del CSS).
    Box(
        modifier = modifier
            .width((39f * s).dp)
            // v17.9.8 · TAP DEL RIEL (el original onTapUp): tocar una letra
            // también viaja a su sección.
            .pointerInput(sections, bandTop, bandBottomPad) {
                detectTapGestures(
                    onTap = { pos ->
                        onLetter(letterAt(pos.y, size.height.toFloat()))
                    },
                )
            }
            .pointerInput(sections, bandTop, bandBottomPad) {
                detectVerticalDragGestures(
                    onDragStart = { offset ->
                        dragging = true
                        bubbleY = clampBubbleY(offset.y, size.height.toFloat())
                        onLetter(letterAt(offset.y, size.height.toFloat()))
                    },
                    onVerticalDrag = { change, _ ->
                        change.consume()
                        bubbleY = clampBubbleY(change.position.y, size.height.toFloat())
                        onLetter(letterAt(change.position.y, size.height.toFloat()))
                    },
                    onDragEnd = { dragging = false },
                    onDragCancel = { dragging = false },
                )
            },
    ) {
        // Las letras: A→Z de arriba abajo, separadas por SpaceBetween
        // (justify-content: space-between), pegadas al borde derecho
        // (right: 3px, horizontalAlignment End). Nunca más en el centro.
        Column(
            verticalArrangement = Arrangement.SpaceBetween,
            horizontalAlignment = Alignment.End,
            modifier = Modifier
                .matchParentSize()
                // top: la primera fila − 4px (r89); bottom: 64px + barra +
                // EL TECLADO (r89: calc(64px + --fuego-teclado)).
                .padding(top = bandTop, bottom = bandBottomPad)
                .padding(end = (3f * s).dp),
        ) {
            letters.forEach { letter ->
                val present = (countOf[letter] ?: 0) > 0
                val on = letter == activeLetter
                // .dr-rail span: JBM 8px/500 ink3, padding 1px 4px, radius 3px.
                // .dragging: la talla afina a 8,5px; CON TECLADO, la ley r89
                // compacta (8px − teclado×.008) para que las 27 vivan.
                // Las letras ausentes respiran al 40% (veladas, como la casa).
                Text(
                    text = letter,
                    style = FuegoType.DrRailLetter.design(s).copy(
                        // v17.9.6 · CI-FIX: fontSize espera TextUnit — el
                        // afino del dragging (8 → 8,5px) y la compacidad
                        // del teclado viajan en .sp con la escala de diseño.
                        fontSize = ((if (dragging) 8.5f else letterRestPx) * s).sp,
                    ),
                    color = if (on) FuegoColor.Ember else FuegoColor.Ink3,
                    modifier = Modifier
                        .alpha(if (present) 1f else 0.4f)
                        .clip(RoundedCornerShape((3f * s).dp))
                        .background(if (on) RailOnBg else Color.Transparent)
                        .padding(
                            vertical = ((if (dragging) 1.5f else 1f) * s).dp,
                            horizontal = ((if (dragging) 5f else 4f) * s).dp,
                        ),
                )
            }
        }

        // ── LA BURBUJA (dr-bubble): 118×118, letra grande + cuenta ──────
        if (dragging && activeLetter != null) {
            val bubblePx = with(density) { (118f * s).dp.roundToPx() }
            val railPx = with(density) { (39f * s).dp.roundToPx() }
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .offset {
                        IntOffset(
                            -(bubblePx - railPx / 2),
                            (bubbleY - bubblePx / 2).roundToInt(),
                        )
                    }
                    .size((118f * s).dp)
                    .clip(CircleShape)
                    .background(BubbleBg)
                    .border(0.5.dp, BubbleBorder, CircleShape),
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = activeLetter!!,
                        style = FuegoType.DrBubbleLetter.design(s),
                        color = FuegoColor.Pearl,
                    )
                    Text(
                        text = (countOf[activeLetter] ?: 0).toString(),
                        style = FuegoType.DrBubbleCount.design(s),
                        color = FuegoColor.Ember,
                    )
                }
            }
        }
    }
}

/** .dr-rail span.on background: #FFB53D29. */
private val RailOnBg = Color(0x29FFB53D)

/** .dr-bubble: fondo #0B0B0DF2 y borde #FFB53D85. */
private val BubbleBg = Color(0xF20B0B0D)
private val BubbleBorder = Color(0x85FFB53D)

// ═════════════════════════════════════════════════════════════════════════
// LA HOJA DEL LONG-PRESS (dr-sheet)
// ═════════════════════════════════════════════════════════════════════════

@Composable
private fun DrawerSheet(
    app: DrawerApp,
    pinned: Boolean,
    renamed: Boolean,
    onDismiss: () -> Unit,
    onPin: () -> Unit,
    onUnpin: () -> Unit,
    onInfo: () -> Unit,
    onUninstall: () -> Unit,
    onRename: (String) -> Unit,
    navBottom: androidx.compose.ui.unit.Dp,
    s: Float,
) {
    var renaming by remember { mutableStateOf(false) }
    var sheetOffset by remember { mutableFloatStateOf(0f) }
    val sheetAlpha by animateFloatAsState(
        targetValue = 1f,
        animationSpec = tween(0),
        label = "sheet-in",
    )

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(FuegoColor.DrawerScrim)
            .pointerInput(Unit) { detectTapGestures { onDismiss() } },
    ) {
        Column(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .padding(bottom = navBottom)
                .offset { IntOffset(0, sheetOffset.toInt()) }
                .alpha(sheetAlpha)
                .clip(RoundedCornerShape(topStart = (18f * s).dp, topEnd = (18f * s).dp))
                .background(FuegoColor.DrawerSheet)
                .border(
                    0.5.dp, FuegoColor.Hairline,
                    RoundedCornerShape(topStart = (18f * s).dp, topEnd = (18f * s).dp),
                )
                .padding(
                    top = (7f * s).dp, bottom = (16f * s).dp,
                    start = (14f * s).dp, end = (14f * s).dp,
                ),
        ) {
            // ── El agarre: 36×4 ink3 al 55%, arrastra para cerrar ──────
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .pointerInput(Unit) {
                        detectVerticalDragGestures(
                            // El dragAmount YA es un Float (px verticales):
                            // se usa directo, sin .y.
                            onVerticalDrag = { change, drag ->
                                change.consume()
                                if (sheetOffset + drag > 0f) sheetOffset += drag
                            },
                            onDragEnd = {
                                // La ley del original: >64px de arrastre cierra.
                                if (sheetOffset > (64f * s).dp.toPx()) onDismiss()
                                else sheetOffset = 0f
                            },
                        )
                    },
            ) {
                Box(
                    modifier = Modifier
                        .size(width = (36f * s).dp, height = (4f * s).dp)
                        .background(FuegoColor.GrabBar, RoundedCornerShape((2f * s).dp)),
                )
            }

            // ── La cabeza: nombre + cerrar ─────────────────────────────
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(
                        top = (2f * s).dp, bottom = (10f * s).dp,
                        start = (6f * s).dp, end = (6f * s).dp,
                    ),
            ) {
                Text(
                    text = app.label,
                    style = FuegoType.DrSheetName.design(s),
                    color = FuegoColor.Ink,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f),
                )
                Box(
                    contentAlignment = Alignment.Center,
                    modifier = Modifier
                        .size((34f * s).dp)
                        .clip(CircleShape)
                        .border(0.5.dp, FuegoColor.Hairline, CircleShape)
                        .clickable(
                            interactionSource = remember { MutableInteractionSource() },
                            indication = null,
                        ) { onDismiss() },
                ) {
                    Image(
                        imageVector = FuegoChrome.glyph("Close"),
                        contentDescription = "Quitar las opciones",
                        colorFilter = ColorFilter.tint(FuegoColor.Ink2),
                        modifier = Modifier.size((18f * s).dp),
                    )
                }
            }

            // ── El renombre (NOMBRE): el diálogo mínimo de la casa ──────
            if (renaming) {
                RenameField(
                    initial = if (renamed) app.label else app.realLabel,
                    onSave = { label -> onRename(label); renaming = false },
                    onCancel = { renaming = false },
                    s = s,
                )
            } else {
                // ── Los chips: FIJAR/QUITAR · INFO · DESINSTALAR · NOMBRE ─
                Row(
                    horizontalArrangement = Arrangement.SpaceAround,
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = (6f * s).dp, start = (4f * s).dp, end = (4f * s).dp)
                        .height((54f * s).dp + (2f * s).dp),
                ) {
                    SheetChip(
                        icon = FuegoChrome.glyph("PushPin"),
                        label = if (pinned) "QUITAR" else "FIJAR",
                        accent = true,
                        s = s,
                    ) { if (pinned) onUnpin() else onPin() }
                    SheetChip(
                        icon = FuegoChrome.glyph("Info"),
                        label = "INFO",
                        s = s,
                    ) { onInfo() }
                    SheetChip(
                        icon = FuegoChrome.glyph("Delete"),
                        label = "DESINSTALAR",
                        s = s,
                    ) { onUninstall() }
                    SheetChip(
                        icon = FuegoChrome.glyph("Edit"),
                        label = "NOMBRE",
                        s = s,
                    ) { renaming = true }
                }
            }
        }
    }
}

/** .dr-chip: 72×54, icono 20 arriba + etiqueta 8/500 ls1 (opacidad .55). */
@Composable
private fun SheetChip(
    icon: ImageVector,
    label: String,
    accent: Boolean = false,
    s: Float,
    onClick: () -> Unit,
) {
    val view = LocalView.current
    val color = if (accent) FuegoColor.Ember else FuegoColor.Ink
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()
    val contentAlpha = if (pressed) 1f else 0.55f

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
        modifier = Modifier
            .size(width = (72f * s).dp, height = (54f * s).dp)
            .clickable(
                interactionSource = interaction,
                indication = null,
            ) {
                view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                onClick()
            },
    ) {
        Image(
            imageVector = icon,
            contentDescription = null,
            colorFilter = ColorFilter.tint(color.copy(alpha = 0.9f)),
            modifier = Modifier.size((20f * s).dp),
        )
        Spacer(Modifier.height((4f * s).dp))
        Text(
            text = label,
            style = FuegoType.DrChip.design(s),
            color = color.copy(alpha = contentAlpha),
            maxLines = 1,
        )
    }
}

/** El campo de renombre: 18 caracteres como el motor, guardado en la bóveda. */
@Composable
private fun RenameField(
    initial: String,
    onSave: (String) -> Unit,
    onCancel: () -> Unit,
    s: Float,
) {
    var text by remember { mutableStateOf(initial.take(18)) }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = (10f * s).dp),
    ) {
        BasicTextField(
            value = text,
            onValueChange = { if (it.length <= 18) text = it },
            singleLine = true,
            textStyle = FuegoType.DrRowLabel.design(s).copy(color = FuegoColor.Ink),
            cursorBrush = SolidColor(FuegoColor.Ember),
            modifier = Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape((13f * s).dp))
                .background(FuegoColor.SearchTop)
                .border(0.5.dp, FuegoColor.Hairline, RoundedCornerShape((13f * s).dp))
                .padding(
                    horizontal = (18f * s).dp,
                    vertical = (14f * s).dp,
                ),
        )
        Row(
            horizontalArrangement = Arrangement.End,
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = (12f * s).dp),
        ) {
            Text(
                text = "CANCELAR",
                style = FuegoType.DrChip.design(s),
                color = FuegoColor.Ink2,
                modifier = Modifier
                    .clip(RoundedCornerShape((8f * s).dp))
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                    ) { onCancel() }
                    .padding((12f * s).dp),
            )
            Spacer(Modifier.width((12f * s).dp))
            Text(
                text = "GUARDAR",
                style = FuegoType.DrChip.design(s),
                color = FuegoColor.Ember,
                modifier = Modifier
                    .clip(RoundedCornerShape((8f * s).dp))
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                    ) { onSave(text) }
                    .padding((12f * s).dp),
            )
        }
    }
}
