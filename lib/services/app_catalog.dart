// lib/services/app_catalog.dart
// ─────────────────────────────
// v5.11.0 «EL CATÁLOGO» — LA GUÍA DE APPS (módulo puro).
//
// QUÉ ES: el conocimiento puro sobre las apps del teléfono: cuáles
// requieren pase por defecto (RRSS + streaming), cuáles forman el
// fallback mínimo garantizado, cómo se funden las fuentes (defaults
// + blacklist del usuario + juegos detectados), qué cuenta como app
// válida del drawer y cómo se ordena. Constantes + funciones puras.
// Sin estado, sin SharedPreferences, sin MethodChannel, sin Flutter.
//
// POR QUÉ EXISTE: este conocimiento estaba disperso por FireService
// — una lista de 32 paquetes DENTRO de _load(), un fallback de 20 en
// otro bloque con otro nombre, las reglas de filtro/orden metidas en
// loadInstalledApps() y una lista mock aparte. Centralizarlo permite:
// (1) ver TODA la política de apps de un vistazo (sin cazar 4 bloques
// de distintas eras), (2) testear invariantes (el fallback es subset
// del catálogo, no hay duplicados, el launcher jamás se auto-restringe,
// los IDs son paquetes Android reales), y (3) que una futura política
// por país/idioma, un catálogo remoto o la ficha de «¿por qué está
// restringida esta app?» toquen UN archivo.
//
// FireService conserva su API intacta: isRestricted() delega aquí,
// _load() pide la fusión aquí, loadInstalledApps() filtra y ordena
// con las reglas de aquí, y el notario audita con el fallback de
// aquí. El estrangulamiento, no la reescritura.

/// El catálogo de apps: la política pura de qué se restringe.
class AppCatalog {
  AppCatalog._(); // nunca instanciable

  /// El paquete del propio launcher. Nunca aparece en el drawer y
  /// jamás puede estar en una lista de restricción (abrirse a sí
  /// mismo con pase sería un absurdo).
  static const String ownPackage = 'com.fuego.launcher';

  // ─── v2.7.0 · Apps restringidas POR DEFECTO ──────────────────────
  /// Redes sociales + streaming + feeds infinitos. El usuario NO las
  /// elige — vienen preconfiguradas y requieren pase mindful para
  /// abrirse. v2.7.4: Spotify y Deezer FUERA (música útil); Reddit
  /// VUELVE en v4.4.0 (feed infinito = RRSS, decisión del Director
  /// r12). v4.4.0 refuerzo (r12: «la lista negra la ponemos nosotros
  /// — todas las rrss y videojuegos»). Solo IDs REALES de paquetes
  /// (nada de reservados inventados).
  static const List<String> defaultRestrictedApps = [
    'com.google.android.youtube',
    'com.zhiliaoapp.musically',         // TikTok
    'com.instagram.android',
    'com.instagram.lite',
    'com.facebook.katana',
    'com.facebook.lite',
    'com.facebook.orca',                // Messenger
    'com.whatsapp',
    'com.whatsapp.w4b',
    'com.twitter.android',
    'com.twitter.android.lite',
    'com.snapchat.android',
    'com.pinterest',
    'com.tencent.mm',                   // WeChat
    'com.linkedin.android',
    // v15.9.1: Telegram FUERA por orden del Director — vive en
    // protectedApps, que gana a TODAS las fuentes de restricción.
    'com.discord',
    'com.netflix.mediaclient',
    'com.disney.disneyplus',
    'com.hbo.hbonow',
    'com.hbo.hbomax',                   // HBO Max (nuevo id 2024+)
    // v17.1.0: Prime Video (Amazon) FUERA por orden del Director —
    // «Amazon no debe estar en las restringidas por defecto». Las
    // apps de compras y comercio jamás han estado en esta lista; el
    // usuario puede restringir manualmente lo que quiera (la
    // blacklist del usuario no se toca aquí).
    'com.twitch.android.app',
    // v4.4.0: refuerzo de la lista (r12 del Director: «la lista negra
    // la ponemos nosotros — todas las rrss y videojuegos»).
    'com.google.android.apps.youtube.music',
    'com.google.android.apps.youtube.kids',
    'com.reddit.frontpage',             // feed infinito: es RRSS
    'com.instagram.baron',              // Threads
    'com.ss.android.ugc.trill',         // TikTok (variante global)
    'com.vkontakte.android',            // VK
    'tv.danmaku.bili',                  // Bilibili
    'com.crunchyroll.crunchyroid',      // Crunchyroll
  ];

  // ─── v6.9.13 · EL NAVEGANTE SE VA DE LA HOME ──────────────────────
  /// Navegadores curados (espejo EXACTO de la lista que ya vive en el
  /// nativo: DistractorDetector.BROWSER_BLOCKLIST — misma fuente, dos
  /// lados del canal, para que la política no diverja). El Director
  /// lo pidió: «quita el icono del navegante de la homescreen» — el
  /// navegador NO vive en el escritorio; se llega por la búsqueda
  /// rápida (desliza hacia arriba) o por el cajón (con su peaje).
  /// Solo IDs REALES de paquetes verificados.
  static const Set<String> browserPackages = {
    // Google
    'com.android.chrome',              // Chrome (estable)
    'com.chrome.beta',                 // Chrome Beta
    'com.chrome.canary',               // Chrome Canary
    // Mozilla
    'org.mozilla.firefox',             // Firefox
    'org.mozilla.firefox_beta',        // Firefox Beta
    'org.mozilla.focus',               // Firefox Focus
    'org.mozilla.klar',                // Firefox Klar (focus DE)
    'org.mozilla.fennec_fdroid',       // Fennec (F-Droid)
    // Microsoft / Opera / Brave
    'com.microsoft.emmx',              // Edge
    'com.opera.browser',               // Opera
    'com.opera.mini.native',           // Opera Mini
    'com.opera.gx',                    // Opera GX
    'com.brave.browser',               // Brave
    // Samsung / fabricantes
    'com.sec.android.app.samsungbrowser', // Samsung Internet
    'com.mi.globalbrowser',            // Mi Browser (Xiaomi global)
    'com.android.browser',             // navegador stock AOSP/MIUI
    'com.heytap.browser',              // OPPO
    'com.vivo.browser',                // vivo
    'com.huawei.browser',              // Huawei
    'com.zte.browser',                 // ZTE
    // Independientes
    'com.duckduckgo.mobile.android',   // DuckDuckGo
    'com.vivaldi.browser',             // Vivaldi
    'com.kiwibrowser.browser',         // Kiwi
    'com.yandex.browser',              // Yandex
    'org.torproject.torbrowser',       // Tor
    'com.UCMobile.intl',               // UC Browser
    'mark.via',                        // Via (liviano)
    'mark.via.gp',                     // Via GP (pagado)
  };

  /// ¿Es un navegador? (curados de la casa). El escritorio no los
  /// aloja: la puerta del navegador es la BÚSQUEDA (swipe arriba) —
  /// y el cajón sigue listándolos con su sello de peaje.
  static bool isBrowserPackage(String packageName) =>
      browserPackages.contains(packageName);

  // ─── v2.8.3 · El FALLBACK GARANTIZADO ────────────────────────────
  /// Lista mínima SIEMPRE disponible como fallback, incluso si
  /// _load() no ha corrido o el canal nativo de juegos falló.
  /// Garantía dura: YouTube/WhatsApp SIEMPRE se detectan como
  /// restringidas, pase lo que pase con la inicialización.
  /// INVARIANTE (blindado en tests): subset estricto de
  /// [defaultRestrictedApps] — el fallback jamás conoce apps que el
  /// catálogo no conozca.
  static const Set<String> fallbackRestrictedApps = {
    'com.google.android.youtube',
    'com.zhiliaoapp.musically',         // TikTok
    'com.instagram.android',
    'com.facebook.katana',
    'com.facebook.lite',
    'com.whatsapp',
    'com.whatsapp.w4b',
    'com.twitter.android',
    'com.snapchat.android',
    'com.pinterest',
    'com.tencent.mm',                   // WeChat
    'com.linkedin.android',
    // v15.9.1: Telegram FUERA por orden del Director — vive en
    // protectedApps, que gana a TODAS las fuentes de restricción.
    'com.discord',
    'com.netflix.mediaclient',
    'com.disney.disneyplus',
    'com.hbo.hbonow',
    // v17.1.0: Prime Video (Amazon) FUERA también del fallback —
    // orden del Director; el fallback es subset de los defaults y
    // la prohibición de Amazon vive en ambos lados.
    'com.twitch.android.app',
  };

  /// ¿Restringida incluso con la cache vacía? (v2.8.3: el fallback
  /// que garantiza que un fallo de inicialización NUNCA deje a
  /// YouTube o WhatsApp sin su pase).
  static bool isFallbackRestricted(String packageName) =>
      fallbackRestrictedApps.contains(packageName);

  // ─── v2.7.0 + v2.7.4 · LA FUSIÓN DE FUENTES ──────────────────────
  /// El conjunto completo de apps que exigen pase: defaults del
  /// catálogo + blacklist del usuario (v2.7.0 los mezclaba así — un
  /// legacy documentado: la blacklist del usuario también exige pase
  /// aquí, aunque además bloquee para siempre vía fullyBlocked) +
  /// juegos detectados por el nativo (v2.7.4). Devuelve un Set NUEVO:
  /// las duplicaciones entre fuentes colapsan solas y el llamador
  /// puede mutarlo sin tocar las constantes.
  /// v6.9.12 «EL CATÁLOGO COMPLETO»: [distractors] son las
  /// distracciones AUTO-DETECTADAS por el nativo (DistractorDetector):
  /// navegadores (curados + el POR DEFECTO del usuario — la puerta
  /// trasera universal: YouTube/reels/porno dentro de Chrome sin
  /// tocar una sola app restringida) y apps que se DECLARAN social o
  /// vídeo (CATEGORY_SOCIAL/CATEGORY_VIDEO — la misma lógica de
  /// CATEGORY_GAME de los juegos). Mismo contrato que [games]: la
  /// fusión de fuentes, el orden no importa (es un Set).
  /// v15.9.1 · LAS APPS PROTEGIDAS — la ley del Director: «quitar
  /// gmail y telegram de las apps restringidas». Esta lista gana a
  /// TODAS las fuentes de restricción (defaults, blacklist
  /// persistida del usuario, juegos del nativo, distracciones por
  /// categoría SOCIAL/VIDEO del nativo): lo que vive aquí NUNCA
  /// paga peaje. Telegram se declara CATEGORY_SOCIAL en Android y
  /// Gmail puede llegar por la blacklist vieja persistida — por eso
  /// el filtro es el ÚLTIMO paso de la fusión, no una lista más.
  static const Set<String> protectedApps = {
    'com.google.android.gm',              // Gmail
    'com.google.android.gm.lite',         // Gmail Go
    'com.telegram.messenger',             // Telegram
    'org.telegram.messenger',             // Telegram (FOSS)
    'org.telegram.messenger.web',         // Telegram Web
    'com.telegram.plus',                  // Plus Messenger
  };

  /// ¿Protegida por ley del Director? Gana a TODO: defaults,
  /// blacklist, juegos, categorías del nativo.
  static bool isProtected(String packageName) =>
      protectedApps.contains(packageName);

  static Set<String> buildRestrictedSet({
    Set<String> blacklist = const {},
    Iterable<String> games = const [],
    Iterable<String> distractors = const [],
  }) =>
      ({...defaultRestrictedApps, ...blacklist, ...games, ...distractors}
          ..removeWhere(isProtected));

  // ─── v5.6.0 · Validez de app del drawer ──────────────────────────
  /// ¿Cuenta como app del drawer? Nombre no vacío + que no seamos
  /// nosotros (el launcher nunca se lista a sí mismo: abrir Fuego
  /// desde Fuego es un espejo frente al espejo).
  static bool isValidDrawerApp({
    required String packageName,
    required String label,
  }) =>
      label.isNotEmpty && packageName != ownPackage;

  /// Orden alfabético case-insensitive del drawer (comportamiento
  /// histórico preservado, acentos incluidos: 'Cámara' ordena por
  /// código, no por collation español — como siempre lo hizo).
  static int compareByLabel(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());

  // ─── Mock para preview web / sin device_apps ─────────────────────
  /// Lista mock (paquete, etiqueta) para preview web o cuando
  /// device_apps no está disponible (v2.9.14: SOLO se carga si no
  /// había apps previas — un error transitorio jamás sustituye las
  /// apps reales por falsas). El ORDEN aquí no importa: el consumidor
  /// ordena con [compareByLabel].
  static const List<(String, String)> mockApps = [
    ('com.android.chrome', 'Chrome'),
    ('com.android.settings', 'Ajustes'),
    ('com.android.camera', 'Cámara'),
    ('com.android.dialer', 'Teléfono'),
    ('com.android.mms', 'Mensajes'),
    ('com.google.android.gmail', 'Gmail'),
    ('com.google.android.apps.maps', 'Maps'),
    ('com.google.android.youtube', 'YouTube'),
    ('com.whatsapp', 'WhatsApp'),
    ('com.instagram.android', 'Instagram'),
    ('com.facebook.katana', 'Facebook'),
    ('com.twitter.android', 'X'),
    ('com.zhiliaoapp.musically', 'TikTok'),
    ('com.spotify.music', 'Spotify'),
    ('com.netflix.mediaclient', 'Netflix'),
  ];
}
