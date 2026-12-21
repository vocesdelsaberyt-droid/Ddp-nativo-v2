// android/app/src/main/kotlin/com/fuego/launcher/DistractorDetector.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.12 «EL CATÁLOGO COMPLETO» — DISTRACTOR DETECTOR.
//
// EL PEDIDO DEL DIRECTOR: «quiero que detecte todas las apps
//   restringidas y posibles distracciones, como videojuegos, etc…
//   ¿Los navegadores también, seguro?» — SÍ, seguro: el navegador es
//   la PUERTA TRASERA universal (YouTube/reels/porno dentro de Chrome
//   sin tocar una sola app restringida). Todos los blockers serios
//   2026 (Stay Focused, AppBlock, Freedom — ver research_v6912/)
//   tratan el navegador como distracción de primera clase.
//
// TRES capas (hermanas de GameDetector):
//   1. LISTA CURADA de navegadores (IDs reales, España/Latam/global).
//   2. EL NAVEGADOR POR DEFECTO del usuario — el que abre al tocar un
//      enlace (resolveActivity de un intent VIEW/https+BROWSABLE con
//      MATCH_DEFAULT_ONLY): esa app ES la ruta de fuga, venga del
//      canal que venga (docs Android «limited package visibility»:
//      con el <queries> VIEW/https declarado, la visibilidad está
//      garantizada sin QUERY_ALL_PACKAGES).
//   3. CATEGORÍAS oficiales ApplicationInfo: CATEGORY_SOCIAL y
//      CATEGORY_VIDEO — la app que se DECLARA red social o vídeo es
//      distracción por su propia boca (misma lógica que
//      CATEGORY_GAME en GameDetector).
//
// El resto (cámara, teléfono, mapas, banca, reloj, música útil) NO
// se toca: la fricción va contra el scroll infinito, no contra la
// vida. El usuario siempre puede quitar una app de la lista o pagar
// su pase de 2 min.
//
// NOTA DE GÉNERO EPICENO: «DistractorDetector» = detector de
// distracciones (spanglish de la casa, como «GameDetector»).
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri

object DistractorDetector {

    // ─── Capa 1: navegadores curados (IDs reales verificados) ──────
    private val BROWSER_BLOCKLIST: Set<String> = setOf(
        // Google
        "com.android.chrome",              // Chrome (estable)
        "com.chrome.beta",                 // Chrome Beta
        "com.chrome.canary",               // Chrome Canary
        // Mozilla
        "org.mozilla.firefox",             // Firefox
        "org.mozilla.firefox_beta",        // Firefox Beta
        "org.mozilla.focus",               // Firefox Focus
        "org.mozilla.klar",                // Firefox Klar (focus DE)
        "org.mozilla.fennec_fdroid",       // Fennec (F-Droid)
        // Microsoft / Opera / Brave
        "com.microsoft.emmx",              // Edge
        "com.opera.browser",               // Opera
        "com.opera.mini.native",           // Opera Mini
        "com.opera.gx",                    // Opera GX
        "com.brave.browser",               // Brave
        // Samsung / fabricantes
        "com.sec.android.app.samsungbrowser", // Samsung Internet
        "com.mi.globalbrowser",            // Mi Browser (Xiaomi global)
        "com.android.browser",             // navegador stock AOSP/MIUI
        "com.heytap.browser",              // OPPO
        "com.vivo.browser",                // vivo
        "com.huawei.browser",              // Huawei
        "com.zte.browser",                 // ZTE
        // Independientes
        "com.duckduckgo.mobile.android",   // DuckDuckGo
        "com.vivaldi.browser",             // Vivaldi
        "com.kiwibrowser.browser",         // Kiwi
        "com.yandex.browser",              // Yandex
        "org.torproject.torbrowser",       // Tor
        "com.UCMobile.intl",               // UC Browser
        "mark.via",                        // Via (liviano)
        "mark.via.gp"                      // Via GP (pagado)
    )

    /**
     * El navegador por defecto del usuario (el que responde a un
     * enlace https). Vacío si no se puede resolver. Es LA ruta de
     * fuga: aunque no esté en la lista curada, aquí cae.
     */
    fun defaultBrowser(context: Context): String? {
        return try {
            val pm = context.packageManager
            val web = Intent(Intent.ACTION_VIEW, Uri.parse("https://example.com/"))
                .addCategory(Intent.CATEGORY_BROWSABLE)
            val resolved = pm.resolveActivity(web, PackageManager.MATCH_DEFAULT_ONLY)
            val pkg = resolved?.activityInfo?.packageName
            if (pkg != null && pkg != context.packageName) pkg else null
        } catch (_: Exception) {
            null
        }
    }

    /**
     * ¿Es [packageName] un navegador? Curada + navegador por defecto.
     */
    fun isBrowser(context: Context, packageName: String): Boolean {
        if (packageName == context.packageName) return false
        if (packageName in BROWSER_BLOCKLIST) return true
        return defaultBrowser(context) == packageName
    }

    /**
     * v17.9.12 · LA LEY PURA DEL SELLO (PaseLaw): ¿el paquete vive en la
     * lista curada de navegadores? Sin Context — el espejo exacto de la
     * AppCatalog.browserPackages del motor Dart (misma fuente, dos lados).
     */
    fun esNavegadorCurado(packageName: String): Boolean =
        packageName in BROWSER_BLOCKLIST

    /**
     * Navegadores INSTALADOS y lanzables: lista curada ∩ instalados,
     * más el navegador por defecto si no estaba. Corre fuera del hilo
     * principal (mismo contrato que GameDetector.listInstalledGames).
     */
    fun listInstalledBrowsers(context: Context): List<String> {
        val pm = context.packageManager
        val launcherIntent = Intent(Intent.ACTION_MAIN, null)
            .addCategory(Intent.CATEGORY_LAUNCHER)
        val resolveInfos = if (android.os.Build.VERSION.SDK_INT >=
            android.os.Build.VERSION_CODES.TIRAMISU
        ) {
            pm.queryIntentActivities(
                launcherIntent, PackageManager.ResolveInfoFlags.of(0)
            )
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(launcherIntent, 0)
        }
        val launchable = resolveInfos.map { it.activityInfo.packageName }.toHashSet()
        val out = LinkedHashSet<String>()
        for (p in BROWSER_BLOCKLIST) {
            if (p in launchable) out.add(p)
        }
        // La ruta de fuga real: el navegador por defecto, curado o no.
        val def = defaultBrowser(context)
        if (def != null && def in launchable) out.add(def)
        return out.toList()
    }

    // ─── Capa 3: categorías oficiales (la app se declara a sí misma) ──

    /**
     * ¿La app se DECLARA red social o vídeo? (ApplicationInfo.category
     * — la misma API oficial que CATEGORY_GAME en GameDetector).
     * Música/audio NO (Spotify/Deezer quedaron fuera por decisión del
     * Director: la música útil no paga peaje).
     */
    fun isCategoryDistraction(context: Context, packageName: String): Boolean {
        return try {
            val pm = context.packageManager
            val ai = if (android.os.Build.VERSION.SDK_INT >=
                android.os.Build.VERSION_CODES.TIRAMISU
            ) {
                pm.getApplicationInfo(
                    packageName, PackageManager.ApplicationInfoFlags.of(0L)
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(packageName, 0)
            }
            ai.category == ApplicationInfo.CATEGORY_SOCIAL ||
                    ai.category == ApplicationInfo.CATEGORY_VIDEO
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Apps instaladas y lanzables que se declaran SOCIAL o VIDEO (los
     * juegos ya los cubre GameDetector.listInstalledGames — no
     * duplicar aquí).
     */
    fun listInstalledCategoryDistractions(context: Context): List<String> {
        val pm = context.packageManager
        val launcherIntent = Intent(Intent.ACTION_MAIN, null)
            .addCategory(Intent.CATEGORY_LAUNCHER)
        val resolveInfos = if (android.os.Build.VERSION.SDK_INT >=
            android.os.Build.VERSION_CODES.TIRAMISU
        ) {
            pm.queryIntentActivities(
                launcherIntent, PackageManager.ResolveInfoFlags.of(0)
            )
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(launcherIntent, 0)
        }
        return resolveInfos
            .map { it.activityInfo.packageName }
            .filter { it != context.packageName }
            .filter { isCategoryDistraction(context, it) }
    }
}
