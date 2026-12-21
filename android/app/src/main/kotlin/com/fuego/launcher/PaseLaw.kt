// android/app/src/main/kotlin/com/fuego/launcher/PaseLaw.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v17.9.12 · LA LEY DEL SELLO PASE (el defecto ④ del Redmi).
//
// LA DENUNCIA DEL DIRECTOR: «en el cajón real no todas las apps de
// distracción llevan su sello PASE». La causa: el puente solo sellaba la
// lista ESTÁTICA de defaults — los detectores del nativo (GameDetector y
// DistractorDetector, los mismos canales que el motor Dart consulta vía
// listGames/listDistractors) jamás entraban en la verdad del cajón.
//
// LA LEY (auditada sobre el original: __telar.js + lib/services/
// app_catalog.dart buildRestrictedSet + _r80 FAMS verbatim):
//
//   PASE = (manual del usuario)
//        ∪ defaults del canon
//        ∪ juegos (CATEGORY_GAME + blocklist curada + heurística r80)
//        ∪ redes sociales (CATEGORY_SOCIAL + heurística r80)
//        ∪ tiendas/compras (heurística r80: compra|tienda|shop|store|…)
//        ∪ vídeo/streaming (CATEGORY_VIDEO + heurística r80)
//        ∪ navegadores (curados + el NAVEGADOR POR DEFECTO del usuario)
//        − Gmail y Telegram (protectedApps v15.9.1 — gana a TODO el auto)
//        − MÚSICA/AUDIO (CATEGORY_AUDIO + mundo music r80: Spotify/Deezer/
//          YT Music — la fricción va contra el scroll, no contra la vida)
//        − Reddit (auto) — orden del Director v17.9.12
//
//   EL USUARIO MANDA: lo que vive en FireState.restrictedApps (y la
//   semilla del CI) recibe su sello SIEMPRE — por encima de los vetos de
//   música y Reddit (jamás por encima del bloqueo total del muro).
//
// Todo aquí es PURO (pkg, label, category): el banco de Robolectric lo
// prueba sin PackageManager y el puente solo añade el Context.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.pm.ApplicationInfo
import com.fuego.launcher.ui.components.FuegoGlyphLaw

object PaseLaw {

    // ─── LOS DEFAULTS DEL CANON (AppCatalog.defaultRestrictedApps) ─────
    // v17.9.12: Reddit FUERA (orden del Director) y YT Music FUERA (la
    // música útil no paga peaje — la ley de v2.7.4 aplicada a la casa).
    val DEFAULT_RESTRICTED_APPS = setOf(
        "com.google.android.youtube",
        "com.zhiliaoapp.musically",         // TikTok
        "com.instagram.android",
        "com.instagram.lite",
        "com.facebook.katana",
        "com.facebook.lite",
        "com.facebook.orca",                // Messenger
        "com.whatsapp",
        "com.whatsapp.w4b",
        "com.twitter.android",
        "com.twitter.android.lite",
        "com.snapchat.android",
        "com.pinterest",
        "com.tencent.mm",                   // WeChat
        "com.linkedin.android",
        "com.discord",
        "com.netflix.mediaclient",
        "com.disney.disneyplus",
        "com.hbo.hbonow",
        "com.hbo.hbomax",
        "com.twitch.android.app",
        "com.google.android.apps.youtube.kids",
        "com.instagram.baron",              // Threads
        "com.ss.android.ugc.trill",         // TikTok (variante global)
        "com.vkontakte.android",            // VK
        "tv.danmaku.bili",                  // Bilibili
        "com.crunchyroll.crunchyroid",      // Crunchyroll
    )

    // ─── LAS PROTEGIDAS (app_catalog.protectedApps v15.9.1, verbatim) ──
    // Gana a TODAS las fuentes de restricción automática: lo que vive
    // aquí NUNCA viste el sello por ley de categoría o de nombre.
    val PROTECTED_APPS = setOf(
        "com.google.android.gm",            // Gmail
        "com.google.android.gm.lite",       // Gmail Go
        "com.telegram.messenger",           // Telegram
        "org.telegram.messenger",           // Telegram (FOSS)
        "org.telegram.messenger.web",       // Telegram Web
        "com.telegram.plus",                // Plus Messenger
    )

    // ─── LOS MUNDOS r80 QUE PAGAN PASE POR SU CUENTA ───────────────────
    // La heurística del cajón es LA de la casa (FuegoGlyphLaw.catFor, el
    // puerto byte a byte de _r80/r80.js): los mundos que exigen pase.
    private val MUNDOS_PASE = setOf("game", "social", "shopping", "video", "browser")

    /** ¿La PROTEGIDA de ley del Director? (paquete o nombre: Telegram/Gmail). */
    fun esProtegida(pkg: String, label: String): Boolean {
        if (pkg in PROTECTED_APPS) return true
        val l = label.lowercase()
        return l.contains("telegram") || l.contains("gmail") ||
            pkg.contains("telegram") || pkg.contains(".gm")
    }

    /** ¿Reddit? (v17.9.12: el auto jamás lo sella; el manual puede). */
    fun esReddit(pkg: String, label: String): Boolean =
        pkg.contains("reddit") || label.lowercase().contains("reddit")

    /** ¿Música/audio útil? (CATEGORY_AUDIO + mundo music de r80 + marcas). */
    fun esMusica(pkg: String, label: String, category: Int): Boolean {
        if (category == ApplicationInfo.CATEGORY_AUDIO) return true
        val mundo = FuegoGlyphLaw.catFor(label, pkg)
        if (mundo == "music" || mundo == "podcast") return true
        val p = pkg.lowercase()
        return p.contains("spotify") || p.contains("deezer") ||
            p.contains("soundcloud") || p.contains("tidal") ||
            p.contains("audible") || p.contains("podcast")
    }

    /**
     * LA REGLA AUTOMÁTICA COMPLETA: ¿viste sello PASE sin que el usuario
     * haya dicho nada? (los manuales y los vetos absolutos los decide el
     * llamador — el orden de la ley vive en FireStateBridge.queryDrawerApps).
     */
    fun requierePaseAuto(
        pkg: String,
        label: String,
        category: Int,
        esNavegadorPorDefecto: Boolean = false,
    ): Boolean {
        if (esProtegida(pkg, label)) return false
        if (esMusica(pkg, label, category)) return false
        if (esReddit(pkg, label)) return false
        if (pkg in DEFAULT_RESTRICTED_APPS) return true
        if (esNavegadorPorDefecto) return true
        if (GameDetector.esJuegoCurado(pkg)) return true
        if (DistractorDetector.esNavegadorCurado(pkg)) return true
        // La categoría OFICIAL que la app se declara (misma API que el
        // CATEGORY_GAME del motor: la app delata su mundo por su boca).
        if (category == ApplicationInfo.CATEGORY_GAME ||
            category == ApplicationInfo.CATEGORY_SOCIAL ||
            category == ApplicationInfo.CATEGORY_VIDEO
        ) {
            return true
        }
        // El mundo r80 (heurística VERBATIM de la casa) como respaldo
        // para lo que no se declara: juegos, redes, tiendas, vídeo y
        // navegadores — la familia que exige pase en el original.
        return FuegoGlyphLaw.catFor(label, pkg) in MUNDOS_PASE
    }
}
