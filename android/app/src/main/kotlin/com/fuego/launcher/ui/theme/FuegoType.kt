package com.fuego.launcher.ui.theme

import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import com.fuego.launcher.R

/**
 * v17.9.13 · LA FUENTE DEL DOM, VERBATIM: la casa web85 viste
 * `Roboto, system-ui, ...` — Roboto PRIMERO. En un Redmi, `SansSerif`
 * resuelve a Mi Sans (caja 1,32em) y el reloj desbordaba su caja hasta
 * pisar la fecha (el defecto ① del Redmi). Hoy la casa carga el Roboto
 * clásico de Android (hhea 1900/−500, la MISMA caja del Chromium web85)
 * en sus cuatro pesos: la tinta del reloj, la fecha y las etiquetas caen
 * EXACTAS en cualquier teléfono, sin depender de la fuente del fabricante.
 * Sora y Rajdhani siguen para las pieles alternativas del Director.
 */
val Roboto = FontFamily(
    Font(R.font.roboto_thin, FontWeight.W200),
    Font(R.font.roboto_light, FontWeight.W300),
    Font(R.font.roboto_regular, FontWeight.W400),
    Font(R.font.roboto_medium, FontWeight.W500),
    // v17.9.13 · LA CURSIVA REAL: la frase espejo de la hoja de pases viste
    // italic; sin la cursiva clásica, Compose resolvía a la Regular y la frase
    // (324,56px a 12px) NO cabía en los 305,1 del DOM → se partía en 2 líneas.
    // La Italic clásica mide 304,28px: UNA línea, como el web85.
    Font(R.font.roboto_italic, FontWeight.W400, FontStyle.Italic),
)

private val Sistema = Roboto

/** font-variant-numeric: tabular-nums de .home-clock y .home-date. */
private const val TABULAR = "tnum"

/**
 * FUEGO · Tipografía nativa (Tablas 7 y 8 de la auditoría).
 *
 * Las familias se cargan de forma NATIVA desde res/font (copiadas de
 * assets/fonts y renombradas a minúsculas con guion bajo), de modo que
 * Font(R.font) resuelve sin latencia: nada de descargas ni de assets
 * gestionados por el motor de Flutter.
 *
 * La escala tipográfica del home es la medida en 51d0331947ee28d9.r85.css
 * (lienzo de diseño 393x851): los px del CSS se trasladan a sp 1:1 y el
 * letter-spacing en px se expresa en em, tal como exige Compose
 * (Tabla 11: letter-spacing: -2,5px se escribe (-2.5f / 88f).em).
 *
 * Nota de pesos: solo se portan los pesos 200/300/400 de Sora (los que
 * usa la casa para la etiqueta del tab y las pieles alternativas); la
 * etiqueta del tab pide 800 y resuelve al Sora Regular más cercano. Si la
 * captura exige el peso exacto, bastará copiar Sora-ExtraBold.ttf como
 * novena fuente.
 */
object FuegoType {

    // ── Familias (Tabla 7) ────────────────────────────────────────────────
    /** Sora 200-600: pieles alternativas, etiqueta del tab y el cajón (FASE 3). */
    val Sora = FontFamily(
        Font(R.font.sora_extralight, FontWeight.W200),
        Font(R.font.sora_light, FontWeight.W300),
        Font(R.font.sora_regular, FontWeight.W400),
        Font(R.font.sora_medium, FontWeight.W500),
        Font(R.font.sora_semibold, FontWeight.W600),
    )

    /** Rajdhani 400/500: piel alternativa del reloj y la fecha. */
    val Rajdhani = FontFamily(
        Font(R.font.rajdhani_regular, FontWeight.W400),
        Font(R.font.rajdhani_medium, FontWeight.W500),
    )

    /** Bebas Neue 400: números grandes, frases y tab. */
    val BebasNeue = FontFamily(Font(R.font.bebas_neue_regular, FontWeight.W400))

    /** Anton 400: cifras de podio (futuras pantallas de liga). */
    val Anton = FontFamily(Font(R.font.anton_regular, FontWeight.W400))

    /** JetBrains Mono 500: datos, contadores y monospace. */
    // v17.9.13-r12 · EL JBM REGULAR NACE (la cura de la tinta gorda de la
    // hoja): la casa sólo tenía el Medium (W500) — todo lo que pedía W400
    // (el sub de TU MEDIDA, los costes −2/−5/−12/−20, la píldora, «· 5 AL
    // DÍA») se vestía Medium y la tinta engordaba frente al Chromium del
    // web85 (trazos 9-10px contra 5-8px medidos a 3×). El archivo es EL del
    // original (assets/web85/fonts/JetBrainsMono-Regular.ttf, hash 769bcd…).
    val JetBrainsMono = FontFamily(
        Font(R.font.jetbrains_mono_regular, FontWeight.W400),
        Font(R.font.jetbrains_mono_medium, FontWeight.W500),
    )

    // ── Escala del home (Tabla 8) ─────────────────────────────────────────
    /**
     * .home-clock: 88px / 200 · ls -2,5px · font-sistema (Roboto Thin).
     *
     * LINE-HEIGHT MEDIDO (85,36dp a 88sp = 0,97em, el CSS vivo de la
     * casa): el Roboto del navegador mide otra caja que el Roboto de
     * Android (1,1719em natural); sin esta caja explícita la fecha
     * caería a 103dp en vez de 85,4 y TODA la vertical se desplazaría
     * 18dp. La casa se clava a su caja real (v15.19.3: sin saltos).
     */
    val Clock = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W200,
        fontSize = 88.sp,
        lineHeight = 0.97f.em,
        letterSpacing = (-2.5f / 88f).em,
        fontFeatureSettings = TABULAR,
        // v17.9.13 · LA CAJA DE LÍNEA DEL CSS (el defecto ① del Redmi): el
        // Chromium web85 centra la caja de la fuente (1,17em) DENTRO del
        // line-height de 0,97em — la tinta nace 9dp más arriba. Compose, con
        // el recorte por defecto (Trim.Both), pegaba el baseline al ascent y
        // el reloj caía 9dp: pisaba la fecha. Center + Trim.None es la
        // mitad de leading del navegador, exacta.
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /**
     * .home-date + LA LEY r81 («la jerarquía probada de pantalla de
     * bloqueo»): W300, ls 0,37px FIJO (el inline del preset PERFECTA
     * manda sobre el .18em de la ley), MAYÚSCULAS (text-transform:
     * uppercase de r81 — el DOM vive en minúsculas, la PIEL las sube;
     * medido y confirmado en el original renderizado) y la caja 1,32em
     * (19,8dp a 15sp): el auto-encogido eJ escala la caja y respira.
     */
    val Date = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W300,
        fontSize = 22.sp,
        lineHeight = 1.32f.em,
        // El ls del original es un valor FIJO del inline del preset (no
        // escala con el auto-encogido): 0,37px medidos a 15sp.
        letterSpacing = 0.37.sp,
        fontFeatureSettings = TABULAR,
        // v17.9.13 · la misma mitad de leading del CSS (la fecha respira en
        // su caja 1,32em centrada, como el Chromium del web85).
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /**
     * .home-fire-num .n: 34px Bebas / 400 · ls 1px · line-height 1.
     * La casa real viste el preset «LA PERFECTA · SISTEMA» (r62), cuyo
     * snap clava numSize 34: la captura del original a 393 x 851 mide la
     * cifra a 34px (el 30px base del CSS nunca vive en la home).
     */
    val FireNumber = TextStyle(
        fontFamily = BebasNeue,
        fontWeight = FontWeight.W400,
        fontSize = 34.sp,
        lineHeight = 34.sp,
        letterSpacing = (1f / 34f).em,
    )

    /** .home-fire-num .d (/100): 11,5px Bebas / 400 · ls 0,8px (medido). */
    val FireUnit = TextStyle(
        fontFamily = BebasNeue,
        fontWeight = FontWeight.W400,
        fontSize = 11.5.sp,
        letterSpacing = (0.8f / 11.5f).em,
    )

    /** .fav-row .label: 16,5px / 300 · ls 0,3px · una línea con elipsis
     *  (la elipsis vive en el Text de AppRow: maxLines 1 + overflow, porque
     *  TextStyle no tiene parámetro overflow en Compose). */
    val AppLabel = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W300,
        fontSize = 16.5.sp,
        lineHeight = 1.5f.em,
        letterSpacing = (0.3f / 16.5f).em,
    )

    /** .anchor-phrase: 24px Bebas / 400 · ls 1px · uppercase · lh 27,36px (medido). */
    val AnchorPhrase = TextStyle(
        fontFamily = BebasNeue,
        fontWeight = FontWeight.W400,
        fontSize = 24.sp,
        lineHeight = 27.36.sp,
        letterSpacing = (1f / 24f).em,
        textAlign = TextAlign.Center,
    )

    /** .anchor-streak: 11px / 300 · ls 1,2px · centrado. */
    val AnchorStreak = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W300,
        fontSize = 11.sp,
        letterSpacing = (1.2f / 11f).em,
        textAlign = TextAlign.Center,
    )

    /** .lc .tab-btn .tl: 8px / 800 · ls 1,5px. */
    val TabLabel = TextStyle(
        fontFamily = Sora,
        fontWeight = FontWeight.W800,
        fontSize = 8.sp,
        letterSpacing = (1.5f / 8f).em,
        textAlign = TextAlign.Center,
    )

    /** .home-dock26 span: 9,5px / 400 · ls 2,47px (medido en el original). */
    val DockLabel = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W400,
        fontSize = 9.5.sp,
        lineHeight = 1.5f.em,
        letterSpacing = (2.47f / 9.5f).em,
        textAlign = TextAlign.Center,
    )

    /** .action-chip span: 8px / 500 · ls 1px. */
    val ActionChip = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W500,
        fontSize = 8.sp,
        letterSpacing = (1f / 8f).em,
        textAlign = TextAlign.Center,
    )

    /** Cuerpo base: 13px / 400 · ls 0,2px · lh 1,5 (Tabla 8). */
    val Body = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W400,
        fontSize = 13.sp,
        lineHeight = 19.5.sp,
        letterSpacing = (0.2f / 13f).em,
    )

    // ════════════════════════════════════════════════════════════════════
    // EL CAJÓN DE APPS (FASE 3 · verdad medida en spec_p0_cajon.json del
    // original con datos reales — renderizado a 393×851 con el telar y el
    // BOOT de la casa). El modelo de caja es el CSS: cada estilo de línea
    // viste LineHeightStyle(Alignment.Center, Trim.None) — el half-leading
    // del navegador, exacto.
    // ════════════════════════════════════════════════════════════════════

    /**
     * v17.9.8 · LA CABECERA DEL CAJÓN DEL ORIGINAL (app_drawer_screen.dart
     * y .dr-title .kicker): Bebas 22 · ls 4px · lh 1 — «APPS» grita.
     */
    val DrKicker = TextStyle(
        fontFamily = BebasNeue,
        fontWeight = FontWeight.W400,
        fontSize = 22.sp,
        lineHeight = 22.sp,
        letterSpacing = 4.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-title .sub «LA BRUMA CON ORDEN · N»: Sora 400 · 8,5px · ls 1,2. */
    val DrSub = TextStyle(
        fontFamily = Sora,
        fontWeight = FontWeight.W400,
        fontSize = 8.5.sp,
        lineHeight = 12.sp,
        letterSpacing = 1.2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-apps-title «APPS»: Sora 600 · 11px · ls 2px · lh 16,5 (medido). */
    val DrAppsTitle = TextStyle(
        fontFamily = Sora,
        fontWeight = FontWeight.W600,
        fontSize = 11.sp,
        lineHeight = 16.5.sp,
        letterSpacing = 2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-count (número de apps): Sora 400 · 11px · ls 1px · ink3. */
    val DrCount = TextStyle(
        fontFamily = Sora,
        fontWeight = FontWeight.W400,
        fontSize = 11.sp,
        lineHeight = 16.5.sp,
        letterSpacing = 1.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-search input: Sora 400 · 14px · ls 0,2px · lh 21. */
    val DrSearchInput = TextStyle(
        fontFamily = Sora,
        fontWeight = FontWeight.W400,
        fontSize = 14.sp,
        lineHeight = 21.sp,
        letterSpacing = 0.2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-row .label: Roboto 400 · 14px · ls 0,2px · lh 21 (medido: la
     *  etiqueta del cajón viste la fuente del CUERPO, no Sora). */
    val DrRowLabel = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W400,
        fontSize = 14.sp,
        lineHeight = 21.sp,
        letterSpacing = 0.2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-row.picker .label: 15px / 300 (las CUATRO en modo elegir). */
    val DrPickerLabel = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W300,
        fontSize = 15.sp,
        lineHeight = 21.75.sp,
        letterSpacing = 0.2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-sec .letter: JetBrains Mono 500 · 10px · ls 3px (medido) · ember. */
    val DrSectionLetter = TextStyle(
        fontFamily = JetBrainsMono,
        fontWeight = FontWeight.W500,
        fontSize = 10.sp,
        lineHeight = 15.sp,
        letterSpacing = 3.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-row .stamp (PASE / BLOQUEADA): 8,5px / 500 · ls 1,5px (medido). */
    val DrStamp = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W500,
        fontSize = 8.5.sp,
        lineHeight = 12.75.sp,
        letterSpacing = 1.5.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-rail span: JetBrains Mono 500 · 8px · ls 0 (medido en el DOM). */
    val DrRailLetter = TextStyle(
        fontFamily = JetBrainsMono,
        fontWeight = FontWeight.W500,
        fontSize = 8.sp,
        lineHeight = 10.sp,
    )

    /**
     * FASE 4 · LA BURBUJA DEL RIEL (dr-bubble): la letra grande vive a
     * 34px JBM 500 con la cuenta de apps de su sección a 13px (medido
     * en el original arrastrando el riel: letra + número, gap 2px).
     */
    val DrBubbleLetter = TextStyle(
        fontFamily = JetBrainsMono,
        fontWeight = FontWeight.W500,
        fontSize = 34.sp,
        lineHeight = 38.sp,
        textAlign = TextAlign.Center,
    )

    /** La cuenta de la burbuja: JBM 500 · 13px · ember. */
    val DrBubbleCount = TextStyle(
        fontFamily = JetBrainsMono,
        fontWeight = FontWeight.W500,
        fontSize = 13.sp,
        lineHeight = 16.sp,
        textAlign = TextAlign.Center,
    )

    /** .dr-sheet-name: 15px / 300 · ls 0,2px (la hoja del long-press). */
    val DrSheetName = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W300,
        fontSize = 15.sp,
        lineHeight = 22.5.sp,
        letterSpacing = 0.2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-chip span (INFO · DESINSTALAR · NOMBRE · FIJAR): 8px / 500 · ls 1px. */
    val DrChip = TextStyle(
        fontFamily = Sistema,
        fontWeight = FontWeight.W500,
        fontSize = 8.sp,
        letterSpacing = 1.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** .dr-empty span «SIN RESULTADOS»: Sora 400 · 11px · ls 2px. */
    val DrEmpty = TextStyle(
        fontFamily = Sora,
        fontWeight = FontWeight.W400,
        fontSize = 11.sp,
        letterSpacing = 2.sp,
        lineHeightStyle = LineHeightStyle(
            alignment = LineHeightStyle.Alignment.Center,
            trim = LineHeightStyle.Trim.None,
        ),
    )

    /** Datos monospace de hojas (JetBrains Mono 500, 12px · ls 0,5px). */
    val Mono = TextStyle(
        fontFamily = JetBrainsMono,
        fontWeight = FontWeight.W500,
        fontSize = 12.sp,
        letterSpacing = (0.5f / 12f).em,
    )

    /**
     * La cifra del destello (destello-sweep): la MISMA ley tipografica de
     * FireNumber (34px del preset PERFECTA) vestida con el degradado que
     * barre el numero cada 8,5s. Se construye con el constructor de brush
     * de TextStyle porque copy() no acepta pinceles (Compose 1.9): misma
     * familia, peso, cuerpo, caja y tracking que FireNumber, sin color ni
     * sombra (el brillo es el pincel).
     */
    fun FireNumberBrush(brush: Brush, s: Float = 1f): TextStyle = TextStyle(
        brush = brush,
        fontFamily = BebasNeue,
        fontWeight = FontWeight.W400,
        fontSize = (34f * s).sp,
        lineHeight = (34f * s).sp,
        letterSpacing = (1f / 34f).em,
    )
}
