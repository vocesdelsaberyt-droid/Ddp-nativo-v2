// lib/services/domain_rules.dart
// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v16.2.1 · F4.1 §2 · EL ESPEJO DART DE LAS REGLAS DE DOMINIO (v3).
// ─────────────────────────────────────────────────────────────────────────────
// La fuente de verdad PRIMARIA vive en Kotlin (DomainRules.kt) — la usan la
// puerta del Navegante, la concesión web:dominio, el Escudo de Red y la
// siembra versionada. Este espejo existe para que Dart (tests, UI, futuras
// superficies) lea la MISMA lista y el test de contrato (fase4_1_test.dart)
// exija que ambas compartan versión y contenido.
//
// v16.2.1 (F4.1 §2): el catálogo v3 llena PORN y JUEGOS con datos reales
// (curado inicial; política y alcance en CATALOGO-DOMINIOS.md) y añade la
// DOBLA DE CONFUSABLES (homógrafos) — la MISMA tabla que Kotlin.
//
// LIMITACIÓN honesta: la canonización IDN/punycode completa (java.net.IDN)
// y el des-pliegue de etiquetas xn-- viven en Kotlin; Dart hace la higiene
// básica (minúsculas, sin path/credenciales/puerto, sin punto final) y la
// dobla de homógrafos para hosts YA en Unicode (no decodifica punycode).
const int kDomainRulesVersion = 3;

enum DomainCategory { social, porn, juegos, otros }

const Map<String, DomainCategory> kDomainRules = {
  // ── SOCIAL (15 del canon v16.2.0 + 4 altas v16.2.1) ──
  'youtube.com': DomainCategory.social,
  'youtu.be': DomainCategory.social,
  'tiktok.com': DomainCategory.social,
  'instagram.com': DomainCategory.social,
  'reddit.com': DomainCategory.social,
  'redd.it': DomainCategory.social,
  'x.com': DomainCategory.social,
  'twitter.com': DomainCategory.social,
  'facebook.com': DomainCategory.social,
  'threads.net': DomainCategory.social,
  'threads.com': DomainCategory.social,
  'twitch.tv': DomainCategory.social,
  'pinterest.com': DomainCategory.social,
  'pinimg.com': DomainCategory.social,
  '9gag.com': DomainCategory.social,
  'whatsapp.com': DomainCategory.social,
  'telegram.org': DomainCategory.social,
  'snapchat.com': DomainCategory.social,
  'linkedin.com': DomainCategory.social,
  // ── PORN (contenido con restricción de edad; 10 raíces) ──
  // v16.2.1 · F4.1 §2: datos reales (antes vacía). El informe público
  // no enumera estas direcciones — sólo entradas y pruebas.
  'pornhub.com': DomainCategory.porn,
  'xvideos.com': DomainCategory.porn,
  'xnxx.com': DomainCategory.porn,
  'xhamster.com': DomainCategory.porn,
  'redtube.com': DomainCategory.porn,
  'youporn.com': DomainCategory.porn,
  'tube8.com': DomainCategory.porn,
  'onlyfans.com': DomainCategory.porn,
  'eporner.com': DomainCategory.porn,
  'spankbang.com': DomainCategory.porn,
  // ── JUEGOS (plataformas y portales de videojuegos; 29 raíces) ──
  'steamcommunity.com': DomainCategory.juegos,
  'steampowered.com': DomainCategory.juegos,
  'epicgames.com': DomainCategory.juegos,
  'roblox.com': DomainCategory.juegos,
  'minecraft.net': DomainCategory.juegos,
  'battle.net': DomainCategory.juegos,
  'blizzard.com': DomainCategory.juegos,
  'riotgames.com': DomainCategory.juegos,
  'leagueoflegends.com': DomainCategory.juegos,
  'poki.com': DomainCategory.juegos,
  'crazygames.com': DomainCategory.juegos,
  'miniclip.com': DomainCategory.juegos,
  'coolmathgames.com': DomainCategory.juegos,
  'coolmath.com': DomainCategory.juegos,
  'y8.com': DomainCategory.juegos,
  'friv.com': DomainCategory.juegos,
  'agame.com': DomainCategory.juegos,
  'addictinggames.com': DomainCategory.juegos,
  'kongregate.com': DomainCategory.juegos,
  'armorgames.com': DomainCategory.juegos,
  'nitrome.com': DomainCategory.juegos,
  'silvergames.com': DomainCategory.juegos,
  'minijuegos.com': DomainCategory.juegos,
  'juegos.com': DomainCategory.juegos,
  '1001juegos.com': DomainCategory.juegos,
  'itch.io': DomainCategory.juegos,
  'gamejolt.com': DomainCategory.juegos,
  'speedrun.com': DomainCategory.juegos,
  'gameforge.com': DomainCategory.juegos,
  // ── OTROS (compras del canon .85) ──
  'aliexpress.com': DomainCategory.otros,
  'amazon.com': DomainCategory.otros,
  'amazon.es': DomainCategory.otros,
};

// v16.2.2 · F4.2 (defecto P0 confirmado por inspección): v16.2.1 traía
// `const Set kWebEnemiga = DomainRulesKeys.keys` — un Map
// asignado a un Set (ERROR DE TIPOS: no compilaba) y además código
// MUERTO (cero usos). Eliminado de raíz: el canon vive en kDomainRules
// y quien necesite las raíces usa kDomainRules.keys (final, no const:
// .keys es un getter y no puede vivir en un inicializador const).
/// Las raíces restringidas (la web enemiga del canon): kDomainRules.keys.
final Set<String> kWebEnemiga = kDomainRules.keys.toSet();

/// ¿Cuántas raíces por categoría? (diagnóstico/QA + test de contrato).
Map<DomainCategory, int> conteoPorCategoriaDart() {
  final out = <DomainCategory, int>{
    for (final c in DomainCategory.values) c: 0,
  };
  for (final v in kDomainRules.values) {
    out[v] = (out[v] ?? 0) + 1;
  }
  return out;
}

/// Clasifica un host YA canonizado (higiene de [hostCanonicoDart]).
/// Límites REALES: igualdad o sufijo con punto — nunca texto dentro
/// de la URL. v16.2.1: si el host trae caracteres no-ASCII, se DOBLA
/// contra homógrafos antes de rendirse (misma tabla que Kotlin).
DomainCategory? categoriaDeDart(String hostCanonico) {
  for (final e in kDomainRules.entries) {
    if (hostCanonico == e.key || hostCanonico.endsWith('.${e.key}')) {
      return e.value;
    }
  }
  if (hostCanonico.codeUnits.any((c) => c > 127)) {
    final doblado = doblarConfusablesDart(hostCanonico);
    for (final e in kDomainRules.entries) {
      if (doblado == e.key || doblado.endsWith('.${e.key}')) {
        return e.value;
      }
    }
  }
  return null;
}

/// Higiene básica del host (ver nota de limitación arriba).
String? hostCanonicoDart(String? h) {
  if (h == null) return null;
  var s = h.trim().toLowerCase();
  // v17.0.0 · F5/P1: el esquema va ANTES de la primera barra — sin
  // esto, 'https://youtube.com/watch' canonizaba como 'https' y la
  // puerta de pases por dominio comparaba el host equivocado.
  final i = s.indexOf('://');
  if (i >= 0) s = s.substring(i + 3);
  s = s.split('/').first.split('?').first.split('#').first;
  s = s.split('@').last.split(':').first;
  while (s.endsWith('.')) {
    s = s.substring(0, s.length - 1);
  }
  return s.isEmpty ? null : s;
}

/// v16.2.1 · F4.1 §2 — LA DOBLA DE CONFUSABLES (espejo de la tabla
/// CONFUSABLES de DomainRules.kt): homóglifos cirílicos/griegos y el
/// bloque latino de ancho completo (U+FF01–U+FF5E) → ASCII básico.
/// LIMITACIÓN: no decodifica punycode (xn--) — eso vive en Kotlin.
const Map<String, String> kConfusables = {
  // cirílico
  'а': 'a', 'е': 'e', 'о': 'o', 'р': 'p', 'с': 'c', 'у': 'y', 'х': 'x',
  'і': 'i', 'ѕ': 's', 'ԁ': 'd', 'һ': 'h', 'ј': 'j', 'қ': 'k', 'ӏ': 'l',
  'м': 'm', 'т': 't', 'в': 'b', 'н': 'h', 'к': 'k',
  // griego
  'α': 'a', 'ο': 'o', 'ι': 'i', 'κ': 'k', 'ρ': 'p', 'τ': 't', 'υ': 'u',
  'ν': 'v', 'ω': 'w',
};

String doblarConfusablesDart(String host) {
  final sb = StringBuffer();
  for (final ch in host.runes) {
    int c = ch;
    if (c >= 0xFF01 && c <= 0xFF5E) c -= 0xFEE0; // ancho completo → ASCII
    final s = String.fromCharCode(c);
    sb.write(c < 128 ? s : (kConfusables[s] ?? ''));
  }
  return sb.toString().toLowerCase();
}
