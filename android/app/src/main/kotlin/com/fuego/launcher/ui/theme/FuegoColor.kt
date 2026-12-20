package com.fuego.launcher.ui.theme

import androidx.compose.ui.graphics.Color

/**
 * FUEGO · Paleta exacta de la app real.
 *
 * Fuente: Tabla 6 de la auditoría forense (tokens del CSS de web85) junto con
 * los literales RGBA medidos en el CSS compilado del home
 * (51d0331947ee28d9.r85.css, bloque .home-wrap y siguientes). La Homescreen
 * viste la casa: no se usan los metales de la liga canónica ni los tonos de
 * elevación del mockup.
 */
object FuegoColor {

    // ── Fondos y superficies ──────────────────────────────────────────────
    /** --bg: fondo de toda la app. */
    val Bg = Color(0xFF0B0B0B)

    /** --surface: filas agarre, barra de acciones, hojas. */
    val Surface = Color(0xFF161616)

    /** --surface-alt: marco de la foto del anclaje. */
    val SurfaceAlt = Color(0xFF1A1A1A)

    /** --hairline: separadores de 0,5 px. */
    val Hairline = Color(0xFF1F1F1F)

    /** --border: bordes de 1 px. */
    val Border = Color(0xFF2E2E2E)

    // ── Tinta ─────────────────────────────────────────────────────────────
    /** --ink: texto principal (reloj, etiquetas). */
    val Ink = Color(0xFFEDEDED)

    /** --ink2: texto secundario (fecha, racha). */
    val Ink2 = Color(0xFF8A8A8A)

    /** --ink3: texto terciario e iconos apagados (/100, icono de fila). */
    val Ink3 = Color(0xFF4A4A4A)

    // ── Acentos cálidos de la casa ────────────────────────────────────────
    /** --pearl: texto cálido de acento (frase del anclaje, fila agarre). */
    val Pearl = Color(0xFFE8E4D8)

    /** --ember: ámbar de acción y foco. */
    val Ember = Color(0xFFFFB53D)

    /** --flame: número de fuego y llama. */
    val Flame = Color(0xFFFF8A1F)

    /** --gold: oro de podio y tab activo. */
    val Gold = Color(0xFFFFD166)

    // ── Semánticos ────────────────────────────────────────────────────────
    /** --rescalo: error y pérdida. */
    val Rescalo = Color(0xFFE0421B)

    /** --ash: estado de ceniza. */
    val Ash = Color(0xFFB54545)

    /** --leaf: éxito y crecimiento. */
    val Leaf = Color(0xFF6AB06A)

    // ── Alphas literales del CSS (no aproximar) ───────────────────────────
    /** --flame-soft: #FF8A1F66 (halo suave de la llama). */
    val FlameSoft = Color(0x66FF8A1F)

    /** text-shadow del número: 0 0 12px #FF8A1F80 (capa cercana). */
    val NumberGlowNear = Color(0x80FF8A1F)

    /** text-shadow del número: 0 0 24px #FF8A1F40 (capa lejana). */
    val NumberGlowFar = Color(0x40FF8A1F)

    /** .fav-row.grab: box-shadow 0 14px 34px #0009. */
    val RowDragShadow = Color(0x99000000)

    /** .fav-row.grab: aro de agarre 0 0 0 0.5px #FFB53D73. */
    val RowGrabRing = Color(0x73FFB53D)

    /** .app-actionbar: box-shadow 0 6px 18px #00000080. */
    val ActionBarShadow = Color(0x80000000)

    /** .home-dock26 span.flash: text-shadow 0 0 12px #FF8A1F66. */
    val DockFlashGlow = Color(0x66FF8A1F)

    /** .anchor-phrase: degradado 180deg rgba(5,5,5,0) / 0.55 / 0.86. */
    val AnchorVeilMid = Color(0x8C050505)
    val AnchorVeilDeep = Color(0xDB050505)

    /** .anchor-streak: text-shadow 0 1px 8px rgba(0,0,0,.85). */
    val StreakShadow = Color(0xD9000000)

    /** Borde de hoja modal: 1px de ámbar al 20 por ciento (Tabla 6). */
    val SheetBorder = Color(0x33FFB53D)

    /** Tarjeta de ceremonia: degradado 160deg rgba(24,20,14,.92) a rgba(14,12,8,.94). */
    val SheetTop = Color(0xEB18140E)
    val SheetBottom = Color(0xF00E0C08)

    /** --veil: #0F0F0FF2, velo de hojas modales. */
    val Veil = Color(0xF20F0F0F)

    /** Extremos del scrim degradado que sustituye al blur de 22px del tabbar
     *  (.lc .tabbar: #0B0A0800 a 24 por ciento, #0B0A08E0 a 72, #0B0B0B). */
    val ScrimStart = Color(0x000B0A08)
    val ScrimMid = Color(0x610B0A08)
    val ScrimDeep = Color(0xE00B0A08)

    /** Línea 1px superior del tabbar: 90deg #0000, #FFD5664D, #0000. */
    val TabHairGold = Color(0x4DFFD166)

    /** .lc .tab-btn .tl: etiqueta de tab inactiva. */
    val TabIdle = Color(0xFF6E695C)

    /** Indicador home: rgba(255,244,217,.30). */
    val HomeBar = Color(0x4DFFF4D9)

    /** Brillo del destello del número (destello-sweep, #fffffff2). */
    val DestelloShine = Color(0xF2FFFFFF)

    /** Azul frío del final de la ley de color del número (rampa zip). */
    val ColdBlue = Color(0xFF7AC8FF)

    // ════════════════════════════════════════════════════════════════════
    // EL CAJÓN DE APPS (FASE 3 · tokens medidos en el original con datos
    // reales: spec_p0_cajon.json / spec_p0_sheet.json / r89.css).
    // ════════════════════════════════════════════════════════════════════

    /** --fog: etiquetas y sellos de lo bloqueado (#6E6E6E medido). */
    val Fog = Color(0xFF6E6E6E)

    /** .dr-search (r89 «cápsula»): degradado 180deg #171717 → #101010. */
    val SearchTop = Color(0xFF171717)
    val SearchBottom = Color(0xFF101010)

    /** .dr-search:focus-within (r89): degradado #1A1A1A → #121212. */
    val SearchFocusTop = Color(0xFF1A1A1A)
    val SearchFocusBottom = Color(0xFF121212)

    /** .dr-search:focus-within: borde ámbar (#FFB53DCC) + halo interior. */
    val SearchFocusBorder = Color(0xCCFFB53D)
    // v17.9.6 · LA CÁPSULA (r89): el reposo viste #2a2a2a (no el hairline
    // de la base) y la regla de sección nace ámbar (#ff8a1f42).
    val SearchRestBorder = Color(0xFF2A2A2A)
    val RuleEmber = Color(0x42FF8A1F)

    /** .dr-search:focus-within: inset 0 1px 0 #FFB53D1F. */
    val SearchFocusInset = Color(0x1FFFB53D)

    /** .dr-row:hover: #EDEDED06. */
    val RowHover = Color(0x06EDEDED)

    /** .dr-scrim: #04040494 (el velo de la hoja del cajón). */
    val DrawerScrim = Color(0x94040404)

    /** .dr-sheet-in: #121212 (la hoja del long-press). */
    val DrawerSheet = Color(0xFF121212)

    /** .dr-sheet-in: sombra 0 -18px 50px #000000A6. */
    val DrawerSheetShadow = Color(0xA6000000)

    /** .dr-grabbar: --ink3 al 55 por ciento (medido). */
    val GrabBar = Color(0x8C4A4A4A)

    /** .dr-bubble: fondo #0B0B0DF2 + borde #FFB53D85 (riel A-Z). */
    val RailBubble = Color(0xF20B0B0D)
    val RailBubbleBorder = Color(0x85FFB53D)

}
