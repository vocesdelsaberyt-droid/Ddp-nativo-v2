package com.fuego.launcher.ui.components

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.runtime.Immutable
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HomeMetrics
import com.fuego.launcher.ui.state.AppRowState
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoShape
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.design

/**
 * FUEGO · La fila de favorita (verdad del DOM web85 a 360×800).
 *
 * `.fav-row` EXACTO: padding 13/4 (×s), icono A LA IZQUIERDA (22·s de caja,
 * svg 20·s, trazo 1,6, terminales redondos, color --ink2 #8A8A8A — la
 * fundición de glifos r89) y la etiqueta a 16,5·s/300 ls 0,3·s con elipsis
 * de una línea, 12·s de aire entre glifo y nombre. El ghost «— elegir —»
 * viste su sello diamante y --ink3.
 *
 * LA CASA NO DIBUJA RAYAS ENTRE FILAS: el original no las tiene (la línea
 * gris que se ve en la home es la divisoria `.home-divider.down`).
 *
 * Estado agarre (.grab): fondo --surface, radio 12, sombra 0 14px 34px
 * #0009 y aro 0,5px #FFB53D73; la etiqueta pasa a --pearl peso 400. El
 * arrastre (translate + z) lo orquesta AppZone con graphicsLayer.
 */
@Composable
fun AppRow(
    app: AppRowState,
    grabbed: Boolean,
    menuOpen: Boolean,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val shape = FuegoShape.MD
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = modifier
            .then(
                if (grabbed) {
                    Modifier
                        // La elevación vive en la capa gráfica (la sombra del
                        // agarre del original: 0 14px 34px #0009 + aro ámbar).
                        .graphicsLayer { shadowElevation = (12f * s).dp.toPx() }
                        .background(color = FuegoColor.Surface, shape = shape)
                        .border(
                            width = 0.5.dp,
                            color = FuegoColor.RowGrabRing,
                            shape = shape,
                        )
                        .padding(
                            top = (HomeMetrics.ROW_PAD_V * s).dp,
                            bottom = (HomeMetrics.ROW_PAD_V * s).dp,
                            start = (HomeMetrics.ROW_PAD_H * s).dp,
                            end = (HomeMetrics.ROW_PAD_H * s).dp,
                        )
                } else {
                    Modifier.padding(
                        top = (HomeMetrics.ROW_PAD_V * s).dp,
                        bottom = (HomeMetrics.ROW_PAD_V * s).dp,
                        start = (HomeMetrics.ROW_PAD_H * s).dp,
                        end = (HomeMetrics.ROW_PAD_H * s).dp,
                    )
                },
            ),
    ) {
        // El glifo de la izquierda: la caja .r80-fav-ico mide 24·s y el svg
        // de 20·s vive centrado dentro.
        // v17.9.13 · EL MISMO GLIFO QUE EL CAJÓN (el defecto ② del Redmi):
        // la casa viste la ley r80 VERBATIM — catFor(etiqueta, paquete) y el
        // ImageVector de FuegoGlyphLaw, el mismo que pinta DrawerRow. Antes la
        // home usaba una fundición propia por etiqueta y el Redmi veía cuatro
        // iconos distintos a los del cajón.
        val mundo = if (app.ghost) "ghost" else FuegoGlyphLaw.catFor(app.label, app.packageName)
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier.size((HomeMetrics.ROW_ICON_BOX * s).dp),
        ) {
            Image(
                imageVector = rememberFavGlyph(app),
                contentDescription = null,
                colorFilter = ColorFilter.tint(if (grabbed) FuegoColor.Pearl else FuegoColor.Ink2),
                modifier = Modifier
                    .size((HomeMetrics.ROW_ICON * s).dp)
                    .testTag(FuegoTestTags.homeAppIcon(app.packageName))
                    .semantics { contentDescription = "glifo-r80:$mundo" },
            )
        }
        Text(
            text = app.label,
            style = (if (grabbed) {
                FuegoType.AppLabel.design(HomeMetrics.homeTextScale(s)).copy(fontWeight = FontWeight.W400)
            } else {
                FuegoType.AppLabel.design(HomeMetrics.homeTextScale(s))
            }),
            color = when {
                grabbed || menuOpen -> FuegoColor.Pearl
                // .fav-row.ghost .label: la ranura vacía viste --ink3.
                app.ghost -> FuegoColor.Ink3
                else -> FuegoColor.Ink
            },
            // text-overflow: ellipsis de .fav-row .label: la elipsis es ley
            // del Text, no del TextStyle.
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier
                .padding(start = (HomeMetrics.ROW_GAP * s).dp)
                .weight(1f),
        )
    }
}

@Composable
private fun rememberFavGlyph(app: AppRowState): ImageVector =
    androidx.compose.runtime.remember(app.ghost, app.label, app.packageName) { favGlyph(app) }

/** El glifo que la casa viste para esta fila: el r80 del CAJÓN (v17.9.13). */
internal fun favGlyph(app: AppRowState): ImageVector = if (app.ghost) {
    buildGlyph("sigil_elegir", SIGILS[2])
} else {
    FuegoGlyphLaw.glyph(FuegoGlyphLaw.catFor(app.label, app.packageName))
}

/** El cuerpo SVG (paths 24x24 a trazo 1,6) del glifo de esta app. */
internal fun glyphBody(app: AppRowState): GlyphBody {
    val key = glyphKey(app.label)
    return GLYPHS[key] ?: sigilFor(app.label)
}

// ═════════════════════════════════════════════════════════════════════════
// LA FUNDICIÓN DE GLIFOS r89 (v15.16) — trazo 1,6, terminales redondos.
// Substancia esencial de las 49 familias: las apps que la casa conoce.
// ═════════════════════════════════════════════════════════════════════════

/** Un glifo: paths SVG + si algún path se pinta relleno (no a trazo). */
@Immutable
internal class GlyphBody(val paths: List<String>)

private fun g(vararg paths: String) = GlyphBody(paths.toList())

private val GLYPHS: Map<String, GlyphBody> = mapOf(
    "whatsapp" to g(
        "M4 5.5h16v10.5h-9.5L6 19.5v-3.5H4z",
        "M8.8 10.6l1.7 1.7 3.4-3.6",
    ),
    "telegram" to g("M21 4L3.5 10.8l5.7 2 2.1 6.2 3.3-4.7 5.1 3.2z"),
    "signal" to g("M12 12l4.6-4.6M12 12l-4.6 4.6", "M12 3.8a8.2 8.2 0 1 0 0 16.4 8.2 8.2 0 0 0 0-16.4z"),
    "sms" to g(
        "M4 5.5h16v10.5h-9.5L6 19.5v-3.5H4z",
        "M8.2 10.7h.1M12 10.7h.1M15.8 10.7h.1",
    ),
    "instagram" to g(
        "M4 4h16v16H4z",
        "M12 8.4a3.6 3.6 0 1 0 0 7.2 3.6 3.6 0 0 0 0-7.2z",
        "M16.6 7.4h.1",
    ),
    "x" to g("M6.5 6.5l11 11M17.5 6.5l-11 11"),
    "facebook" to g("M4.5 4.5h15v15h-15z", "M13.6 16.6v-3.1a2.4 2.4 0 0 1 2.4-2.4M10.7 13.2h2.9"),
    "youtube" to g("M3.5 6.5h17v11h-17z", "M10.5 9.8l4.5 2.2-4.5 2.2z"),
    "tiktok" to g(
        "M14 4v9.8a3.4 3.4 0 1 1-3.4-3.4c.5 0 1 .1 1.4.3",
        "M14 5.6c.4 2 1.9 3.3 4 3.5",
    ),
    "spotify" to g(
        "M12 3.8a8.2 8.2 0 1 0 0 16.4 8.2 8.2 0 0 0 0-16.4z",
        "M8 9.6c2.7-.8 5.4-.6 7.8.7M8.6 12.4c2.2-.6 4.3-.4 6.2.6M9.2 15c1.7-.4 3.3-.3 4.7.4",
    ),
    "gmail" to g("M4 6.5h16v11H4z", "M4.5 8l7.5 5.5L19.5 8"),
    "mail" to g("M4 6.5h16v11H4z", "M4.5 8.5L12 14l7.5-5.5"),
    "maps" to g(
        "M12 3.8c-2.9 0-5.2 2.3-5.2 5.2C6.8 13.7 12 20.5 12 20.5s5.2-6.8 5.2-11.5c0-2.9-2.3-5.2-5.2-5.2z",
        "M12 7a2 2 0 1 0 0 4 2 2 0 0 0 0-4z",
    ),
    "waze" to g(
        "M12 5a7 7 0 1 0 0 14 7 7 0 0 0 0-14z",
        "M9 14.5c1.7 1.3 4.3 1.3 6 0",
        "M8.6 10.6h.1M15.4 10.6h.1",
    ),
    "banco" to g(
        "M4.5 10L12 4.5l7.5 5.5",
        "M6 10v7M10 10v7M14 10v7M18 10v7",
        "M4.5 19.5h15",
    ),
    "wallet" to g("M4.5 7h15v11h-15z", "M14.5 12.5h5", "M16.5 12.4h.1"),
    "amazon" to g(
        "M5.5 13c3.6 3.2 9.4 3.2 13 0",
        "M6 12.3l-1 3.2 3.3-.6",
        "M8 10.5a2.3 2.3 0 0 1 .2-2.3A2.5 2.5 0 0 1 12.4 8M13.8 8.3a2.4 2.4 0 0 1 3.8 1.1M17.8 11.2c.6.4.7 1.3.2 1.9",
    ),
    "shopping" to g(
        "M4.5 11.2V5.5A1.5 1.5 0 0 1 6 4h5.7a2 2 0 0 1 1.4.6l6.3 6.3a2 2 0 0 1 0 2.8l-4.7 4.7a2 2 0 0 1-2.8 0L5.1 12.6a2 2 0 0 1-.6-1.4z",
        "M8.6 7.4h.1",
    ),
    "cart" to g(
        "M4 5.5h2l2.3 9.5h9.2l2-7H7",
        "M9 17.2h.1M16 17.2h.1",
    ),
    "uber" to g("M5 5h14v14H5z", "M12 11.4h.1"),
    "calendar" to g(
        "M4.5 6h15v13.5h-15z",
        "M4.5 10h15",
        "M8.5 4v3.5M15.5 4v3.5",
    ),
    "clock" to g("M12 3.8a8.2 8.2 0 1 0 0 16.4 8.2 8.2 0 0 0 0-16.4z", "M12 7.5V12l3 2"),
    "calculator" to g(
        "M6 4h12v16H6z",
        "M8.5 7.5h7",
        "M9 12h.1M12 12h.1M15 12h.1M9 15h.1M12 15h.1M15 15h.1",
    ),
    "notes" to g("M6.5 4.5h8l4 4v11h-12z", "M14.5 4.5v4h4", "M9 12.5h6M9 15.5h4"),
    "cloud" to g(
        "M7.5 17.5a3.8 3.8 0 0 1-.4-7.6 5 5 0 0 1 9.8 1.2 3.2 3.2 0 0 1-.5 6.4z",
        "M12 14.5v-4M12 10.5l-1.8 1.8M12 10.5l1.8 1.8",
    ),
    "files" to g("M4.5 7.5a2 2 0 0 1 2-2h4l2 2h5a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-11a2 2 0 0 1-2-2z"),
    "translate" to g(
        "M4.5 6.5h8M8.5 6.5c0 4-1.5 7-4 9M5.5 10.5c1 2 2.5 3.5 4.5 4.5",
        "M13.5 13.5h6M18.5 13.5c0 2.5-1.5 4.5-4 5.5M15 16c.8 1.8 2.2 3 4 3.5",
    ),
    "contacts" to g(
        "M4.5 5.5h15v13h-15z",
        "M10 8.7a1.8 1.8 0 1 0 0 3.6 1.8 1.8 0 0 0 0-3.6z",
        "M7.5 15.5c.5-1.6 1.4-2.3 2.5-2.3s2 .7 2.5 2.3M14.5 10h3M14.5 13h3",
    ),
    "camera" to g(
        "M4.5 8.5a2 2 0 0 1 2-2h1.7l1.3-2h5l1.3 2h1.7a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-11a2 2 0 0 1-2-2z",
        "M12 9.1a3.4 3.4 0 1 0 0 6.8 3.4 3.4 0 0 0 0-6.8z",
    ),
    "gallery" to g(
        "M4 5h16v14H4z",
        "M9 8.6a1.4 1.4 0 1 0 0 2.8 1.4 1.4 0 0 0 0-2.8z",
        "M6 17l4-4 2.5 2.5L16 12l2.5 2.5",
    ),
    "phone" to g(
        "M6.8 4.5l2.7.6 1 3.5-2 1.6a10.5 10.5 0 0 0 5.3 5.3l1.6-2 3.5 1 .6 2.7a1.8 1.8 0 0 1-1.9 2.2A15.5 15.5 0 0 1 4.6 6.4 1.8 1.8 0 0 1 6.8 4.5z",
    ),
    "settings" to g(
        "M12 8.8a3.2 3.2 0 1 0 0 6.4 3.2 3.2 0 0 0 0-6.4z",
        "M12 4.2v2.3M12 17.5v2.3M4.2 12h2.3M17.5 12h2.3M6.5 6.5l1.6 1.6M15.9 15.9l1.6 1.6M17.5 6.5l-1.6 1.6M8.1 15.9l-1.6 1.6",
    ),
    "tools" to g(
        "M14.5 6.5a3.8 3.8 0 0 0-5 5L5 16l3 3 4.5-4.5a3.8 3.8 0 0 0 5-5l-2.5 2.5-2-2z",
    ),
    "game" to g(
        "M7.5 8h9a4.5 4.5 0 0 1 4.4 5.4l-.8 3.2a2.2 2.2 0 0 1-3.9.9L14.5 15h-5l-1.7 2.5a2.2 2.2 0 0 1-3.9-.9l-.8-3.2A4.5 4.5 0 0 1 7.5 8z",
        "M8.6 11v2M7.6 12h2M15.3 11.4h.1M17.3 12.6h.1",
    ),
    "vpn" to g(
        "M12 4l6.5 2.4v5.1c0 4.3-3.2 7-6.5 8.5-3.3-1.5-6.5-4.2-6.5-8.5V6.4z",
        "M9.2 12l2 2 3.6-3.8",
    ),
    "health" to g(
        "M12 18.5S5 14.6 5 9.8A3.8 3.8 0 0 1 12 8a3.8 3.8 0 0 1 7 1.8c0 4.8-7 8.7-7 8.7z",
        "M7.5 12h2l1.5-2.5 2 4.5 1.5-2h2",
    ),
    "fitness" to g("M6 9v6M9 10.5v3M15 10.5v3M18 9v6M9 12h6M4 12h2M18 12h2"),
    "learn" to g(
        "M3.5 10L12 6l8.5 4-8.5 4z",
        "M7 12.5v3.2c1.5 1.2 3 1.8 5 1.8s3.5-.6 5-1.8v-3.2M19.5 11v4.5",
    ),
    "browser" to g(
        "M12 3.8a8.2 8.2 0 1 0 0 16.4 8.2 8.2 0 0 0 0-16.4z",
        "M4.3 12h15.4",
        "M12 3.8c2.4 2.3 3.6 5 3.6 8.2s-1.2 5.9-3.6 8.2c-2.4-2.3-3.6-5-3.6-8.2s1.2-5.9 3.6-8.2z",
    ),
    "weather" to g(
        "M9 6.5a3 3 0 1 0 0 6 3 3 0 0 0 0-6z",
        "M12.2 6.9l.5-1.6M14.8 8.5l1.6-.5M6.6 8l-1.6-.5M8 5.6l-.5-1.6",
        "M10 17.5h6.5a3.2 3.2 0 1 0-.5-6.4 4.4 4.4 0 0 0-8.3 1 2.9 2.9 0 0 0 .8 5.4z",
    ),
    "music" to g(
        "M7 15.3a2 2 0 1 0 0 4 2 2 0 0 0 0-4z",
        "M16 13.3a2 2 0 1 0 0 4 2 2 0 0 0 0-4z",
        "M9 17.3V6.5l9-1.8v10.6",
    ),
    "podcast" to g(
        "M12 4.5a2.5 2.5 0 0 0-2.5 2.5v4a2.5 2.5 0 0 0 5 0V7A2.5 2.5 0 0 0 12 4.5z",
        "M6.5 11.5a5.5 5.5 0 0 0 11 0M12 17v2.5M9 19.5h6",
    ),
    "video" to g("M12 3.8a8.2 8.2 0 1 0 0 16.4 8.2 8.2 0 0 0 0-16.4z", "M10.5 9.4l4.6 2.6-4.6 2.6z"),
    "food" to g(
        "M3 2v7a2 2 0 0 0 2 2h4a2 2 0 0 0 2-2V2M7 2v20",
        "M21 15V2a5 5 0 0 0-5 5v6a2 2 0 0 0 2 2h3zM21 15v7",
    ),
    "casa" to g(
        "M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z",
    ),
)

/** Familias por marca (la casa las conoce por el nombre). */
private val FAMILIES: List<Pair<String, String>> = listOf(
    "whatsapp" to "whatsapp", "telegram" to "telegram", "signal" to "signal",
    "messenger" to "sms", "discord" to "sms",
    "instagram" to "instagram", "twitter" to "x", "tiktok" to "tiktok",
    "snap" to "casa", "reddit" to "casa", "pinterest" to "gallery",
    "spotify" to "spotify", "youtube" to "youtube", "netflix" to "video",
    "twitch" to "video", "deezer" to "music", "tidal" to "music",
    "soundcloud" to "music", "shazam" to "music",
    "gmail" to "gmail", "outlook" to "mail", "correo" to "mail", "mail" to "mail",
    "maps" to "maps", "mapas" to "maps", "waze" to "waze", "gps" to "maps",
    "clima" to "weather", "weather" to "weather",
    "banco" to "banco", "bank" to "banco", "caixa" to "banco", "santander" to "banco",
    "bbva" to "banco", "sabadell" to "banco", "ing" to "banco", "bankinter" to "banco",
    "openbank" to "banco", "revolut" to "wallet", "paypal" to "wallet",
    "binance" to "banco", "coinbase" to "banco", "crypto" to "banco",
    "amazon" to "amazon", "aliexpress" to "shopping", "temu" to "shopping",
    "wallapop" to "shopping", "ebay" to "cart", "shein" to "shopping",
    "glovo" to "food", "ubereats" to "food", "deliveroo" to "food",
    "just eat" to "food",
    "uber" to "uber", "cabify" to "uber", "bolt" to "uber",
    "calendar" to "calendar", "calendario" to "calendar", "agenda" to "calendar",
    "reloj" to "clock", "clock" to "clock", "alarm" to "clock",
    "calculadora" to "calculator", "calculator" to "calculator",
    "notas" to "notes", "notes" to "notes", "notion" to "notes",
    "keep" to "notes", "todoist" to "notes",
    "drive" to "cloud", "dropbox" to "cloud", "onedrive" to "cloud", "mega" to "cloud",
    "files" to "files", "explorador" to "files", "file manager" to "files",
    "translate" to "translate", "traductor" to "translate",
    "camara" to "camera", "camera" to "camera", "open camera" to "camera",
    "fotos" to "gallery", "photos" to "gallery", "galeria" to "gallery",
    "gallery" to "gallery", "snapseed" to "gallery", "lightroom" to "gallery",
    "telefono" to "phone", "phone" to "phone", "dialer" to "phone",
    "contactos" to "contacts", "contacts" to "contacts",
    "ajustes" to "settings", "settings" to "settings", "configuracion" to "settings",
    "chrome" to "browser", "firefox" to "browser", "brave" to "browser",
    "edge" to "browser", "opera" to "browser", "navegador" to "browser",
    "navegante" to "browser", "browser" to "browser", "duckduckgo" to "browser",
    "vpn" to "vpn", "health" to "health", "fitness" to "fitness",
    "gym" to "fitness", "duolingo" to "learn", "babbel" to "learn",
    "game" to "game", "juegos" to "game", "steam" to "game", "epic" to "game",
)

/** La clave de fundición de una etiqueta (normalizada r89: minúscula, sin acentos). */
private fun glyphKey(label: String): String? {
    val low = label.trim().lowercase().fold("") { acc, c ->
        acc + when (c) {
            'á' -> 'a'; 'é' -> 'e'; 'í' -> 'i'; 'ó' -> 'o'; 'ú' -> 'u'; 'ü' -> 'u'; 'ñ' -> 'n'
            else -> c
        }
    }
    if (GLYPHS.containsKey(low)) return low
    for ((brand, key) in FAMILIES) {
        if (low.contains(brand)) return key
    }
    return null
}

// ── Los sigilos r89: sellos geométricos deterministas (12) ───────────────
private val SIGILS: List<GlyphBody> = listOf(
    g("M12 5.5a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13z", "M12 3.9h.1"),
    g("M12 4.5L20 19H4z", "M12 4.5V19"),
    g("M12 4.5L19.5 12 12 19.5 4.5 12z", "M12 10.8h.1"),
    g("M12 4l7 4v8l-7 4-7-4V8z", "M12 10.6h.1"),
    g("M4.5 13.5c2-4 4-4 6 0s4 4 6 0", "M12 6.3h.1"),
    g("M9 7.8h.1M15 7.8h.1M9 14.8h.1M15 14.8h.1"),
    g("M12 20a8 8 0 1 1 8-8M12 20a4.5 4.5 0 1 1 4.5-4.5"),
    g("M7 4.5h10M7 19.5h10", "M8 4.5c0 7.5 8 7.5 8 15M16 4.5c0 7.5-8 7.5-8 15"),
    g("M12 5v14M5.5 8.5l13 7M18.5 8.5l-13 7"),
    g("M18 14.5A7.5 7.5 0 1 1 9.5 6 6 6 0 0 0 18 14.5z"),
    g(
        "M5 5h6v6H5z", "M13 5h6v6h-6z", "M5 13h6v6H5z", "M13 13h6v6h-6z",
    ),
    g("M12 4l1.8 5.2L19 11l-5.2 1.8L12 18l-1.8-5.2L5 11l5.2-1.8z"),
)

/** El sello determinista de una app desconocida (hash del nombre, r89). */
internal fun sigilFor(label: String): GlyphBody {
    var h = 0
    for (c in label) h = (h * 31 + c.code) and 0x7FFFFFFF
    return SIGILS[h % SIGILS.size]
}

/** Construye el ImageVector de un glifo: 24x24, trazo 1,6, terminales redondos. */
private fun buildGlyph(name: String, body: GlyphBody): ImageVector {
    val builder = ImageVector.Builder(
        name = name,
        defaultWidth = 24.dp,
        defaultHeight = 24.dp,
        viewportWidth = 24f,
        viewportHeight = 24f,
    )
    body.paths.forEach { d ->
        builder.addPath(
            pathData = PathParser().parsePathString(d).toNodes(),
            pathFillType = PathFillType.NonZero,
            fill = null,
            stroke = SolidColor(Color.Black),
            strokeLineWidth = 1.6f,
            strokeLineCap = StrokeCap.Round,
            strokeLineJoin = StrokeJoin.Round,
        )
    }
    return builder.build()
}
