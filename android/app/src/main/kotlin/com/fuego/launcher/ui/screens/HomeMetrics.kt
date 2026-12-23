package com.fuego.launcher.ui.screens

/**
 * FUEGO · LA VERDAD DEL DOM web85 A 360×800 (FASE 1 · v17.9.11).
 *
 * Cada valor es un `getBoundingClientRect()` visual (CSS px ya multiplicados
 * por --fp-s = 360/393 = 0,916) medido con Playwright/Chromium headless a
 * viewport 360×800 · DPR 3 sobre `assets/web85/index.html`, en los cinco
 * estados de la casa (reposo, revelado, frase corta, menú contextual y cajón
 * con PASE). La fuente es `tool-results/dom/dom_reposo.json`,
 * `dom_revelado.json`, `menu2.json` y `cajon.json`.
 *
 * LA LEY: el lienzo de diseño es 360×800; en cualquier otro cristal la casa
 * se escala UNIFORMEMENTE por s = min(ancho/360, alto/800) — jamás un dp
 * suelto — y las CUATRO filas siguen visibles sobre el dock.
 */
internal object HomeMetrics {
    const val DESIGN_W = 360f
    const val DESIGN_H = 800f

    /** El lienzo CSS del WebView original (index.html --fp-s = ancho/393). */
    const val WEB85_W = 393f

    /**
     * La escala de los estilos de FuegoType (que nacen en px CSS del lienzo
     * 393): a 360×800 la casa mide 0,916 del CSS. Los valores de este objeto
     * ya son visuales (CSS × 0,916); los estilos compartidos se visten con
     * `homeTextScale(s)`.
     */
    fun homeTextScale(s: Float): Float = s * (DESIGN_W / WEB85_W)

    // ── La pantalla y el aire del f-screen ─────────────────────────────
    const val SCREEN_TOP = 10f          // max(safe-area, 10) visual
    const val SCREEN_BOTTOM = 8f        // max(nav, 8) visual
    const val WRAP_TOP = 29.31f         // .home-wrap padding-top 32·s
    const val WRAP_SIDE = 22f           // .home-wrap padding-side 24·s

    // ── La cabecera: reloj + fecha + llama + número ────────────────────
    const val HEADER_TOP = 39.31f       // 10 + 29,31
    const val HEADER_H = 109.77f
    const val HEADER_BOTTOM_PAD = 7.33f
    const val CLOCK_X = -7.33f          // .home-clock-col margin-left -8·s
    const val CLOCK_FONT = 80.6f        // 88·s (W200)
    const val CLOCK_LH = 78.2f          // 85,36·s (0,97em)
    const val CLOCK_LS = -2.29f         // -2,5·s
    // v18.0.0 · EL DÍA CRECE UN PUNTO (orden del Director tras el Redmi):
    // 14 → 15px CSS (visual 12,83 → 13,75). La caja crece 1,22 (16,92 →
    // 18,14) y el padding-top cede EXACTAMENTE ese crecimiento (7,33 →
    // 6,11) para que el BOTTOM — la línea base compartida con el 45/100 —
    // quede anclado en 141,75 y el aire sobre la divisoria siga siendo
    // 7,34: la nivelación exacta y el aire limpio sobreviven al cambio.
    const val DATE_PAD_TOP = 6.11f      // 8·s − el crecimiento de la caja
    const val DATE_FONT = 13.75f        // 15·s (W300) — un punto más
    const val DATE_LH = 18.14f          // 19,8·s (1,32em)
    const val DATE_LS = 0.34f           // 0,37·s

    // ── v17.9.12 · EL ANCLAJE ABSOLUTO DEL DOM (defecto ① del Redmi) ────
    // Las cajas de texto viven en SUS coordenadas DOM exactas, inmunes a
    // las métricas de fuente del cristal (el defecto: la caja del reloj
    // crecía sobre 78,19 y empujaba la fecha y el número contra la
    // divisoria — captura 01_home_reposo.png: la fecha rozando la línea).
    // Verdad medida con Playwright/Chromium @360×800 DPR3 sobre
    // assets/web85 (dom-web85-v17.9.11.json, estado `reposo`):
    //   .home-date      y = 124,83 · h = 16,92  → bottom 141,75
    //   .home-fire-num  y = 111,53 · h = 31,14  → bottom 142,67
    //   .home-divider.up y = 149,09            → aire 7,34 / 6,42 dp
    // v18.0.0 · con el día a 15px, la caja nace en 123,61 (bottom anclado
    // en 141,75 — la línea base del 45/100 no se mueve).
    const val DATE_TOP_DOM = 123.61f    // .home-date rect.y (con sat 10)
    const val NUM_TOP_DOM = 111.53f     // .home-fire-num rect.y

    // ── La llama y el número ───────────────────────────────────────────
    const val FIRE_W = 100.8f          // .home-fire-col 110·s
    const val FLAME_W = 98.9f          // 108·s
    const val FLAME_H = 135.56f        // 148·s
    const val FLAME_SHIFT = 7.33f      // r86: 8·s
    const val NUM_FONT = 31.14f        // 34·s Bebas
    const val NUM_LH = 31.14f
    const val NUM_LS = 0.916f          // 1·s
    const val UNIT_FONT = 10.53f       // 11,5·s
    const val NUM_OFFSET = -0.59f      // -0,64·s

    /**
     * v17.9.12 · MUERTO: el ancla «fire bottom = clock bottom + 1,56»
     * dependía de la altura REAL del reloj (métrica de fuente viva). La
     * llama se coloca hoy por la caja del número: NUM_TOP_DOM.
     * Se conserva solo como testimonio del defecto ① del Redmi.
     */
    const val FIRE_EXTRA_Y = 1.56f

    // ── Las divisorias y el ancla ──────────────────────────────────────
    const val DIVIDER_UP_Y = 149.09f
    const val DIVIDER_H = 0.5f
    const val DIVIDER_UP_MARGIN = 14.66f
    const val ANCHOR_TOP = 164.19f
    const val ANCHOR_H = 359.89f
    const val PHOTO_W = 330.7f         // .anchor-outer margin 0 -8·s
    const val PHOTO_H = 291.47f
    const val PHOTO_RADIUS = 10.08f    // 11·s
    const val PHOTO_BLEED = 7.33f      // 8·s a cada lado del wrap
    const val PHRASE_H = 68.41f         // 2 líneas + padding 20·s
    const val PHRASE_PAD_TOP = 18.33f  // 20·s
    const val PHRASE_PAD_SIDE = 9.16f  // 10·s
    const val PHRASE_FONT = 22f        // 24·s Bebas
    const val PHRASE_LH = 25.06f       // 27,36·s
    const val PHRASE_LS = 0.916f       // 1·s
    const val DIVIDER_DOWN_MARGIN = 14.66f

    // ── La zona de las CUATRO ──────────────────────────────────────────
    const val APPS_TOP = 539.19f
    const val APPS_H = 186.86f         // 204·s
    const val ROW_H = 46.47f
    const val ROW_PAD_V = 11.91f       // 13·s
    const val ROW_PAD_H = 3.66f        // 4·s
    const val ROW_GAP = 10.99f          // 12·s
    const val ROW_ICON_BOX = 22f       // 24·s
    const val ROW_ICON = 18.32f        // 20·s
    const val LABEL_FONT = 15.12f      // 16,5·s (W300)
    const val LABEL_LH = 22.68f        // 24,75·s (1,5em)
    const val LABEL_LS = 0.275f        // 0,3·s

    // ── La barra contextual (el menú del original) ────────────────────
    const val ACTION_H = 56.9f
    const val ACTION_MARGIN = 9.16f     // 10·s
    const val ACTION_PAD = 5.5f         // 6·s
    const val CHIP_W = 55f              // 60·s
    const val CHIP_H = 44f              // 48·s
    const val CHIP_FONT = 7.33f         // 8·s
    const val ACTION_PROGRESS_H = 0.92f // 1·s

    // ── El aire bajo las apps y el dock ─────────────────────────────────
    const val UNDER_H = 22f
    const val DOCK_TOP = 748.03f
    const val DOCK_H = 43.97f          // 48·s
    const val DOCK_PAD_H = 16.49f       // 18·s
    const val DOCK_LABEL_FONT = 8.7f    // 9,5·s
    const val DOCK_LABEL_LS = 2.26f     // 2,47·s
    const val DOCK_LABEL_PAD_V = 14.66f // 16·s
    const val DOCK_LABEL_PAD_H = 9.16f  // 10·s
}
