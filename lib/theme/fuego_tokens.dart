// lib/theme/fuego_tokens.dart
// ═════════════════════════════════════════════════════════════════════
// v6.4.0 «LA PIEL» — EL SISTEMA DE DISEÑO DE FUEGO.
//
// Antes de esta versión la app tenía 37 tamaños de fuente, 23
// letterSpacings, 160 hexadecimales y 41 duraciones de animación
// repartidos a mano por 22.000 líneas: cada pantalla era su propio
// diseñador. El resultado —lo dijo el Director— se sentía «tosco».
//
// Este archivo es la ÚNICA fuente de verdad visual. Cuatro lenguajes:
//   FColors — la paleta semántica (la casa monócroma + el fuego).
//   FS      — el ritmo del espacio (rejilla de 4).
//   FR      — el idioma de la forma (radios canónicos).
//   FM      — el tempo del movimiento (duraciones y curvas).
//   FT      — la voz tipográfica (Sora, jerarquía real de 10 roles).
//
// REGLA DE ORO: si un valor visual no vive aquí, no existe. Ninguna
// pantalla vuelve a inventar su propio negro.
// ═════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════
/// v8.0.0 «LA CASA ENTERA» — LOS TEMAS DE LA .88 (r88).
///
/// La .88 no tiene UN fondo: tiene CASAS. Diez, cada una con su
/// temperatura — todas viven en Ajustes › Visual › EL TEMA como
/// swatches con su nombre y su punto de color. La casa por defecto
/// es el negro casi puro (#0B0B0B) que ya mandaba aquí; el resto
/// son las que el Director afinó en el telar:
///   carbón · medianoche · bosque · brasa · papel · cenote ·
///   bruma · eclipse · amanecer
/// (Valores EXACTOS del CSS canónico 51d0331947ee28d9.r88.css —
/// .home-wrap.theme-* · cero invención.)
///
/// MECÁNICA: FColors pasa de const a GETTERS que leen FTheme.c —
/// así las 661 referencias existentes siguen la paleta VIVA sin
/// tocar una sola pantalla (un codemod retira los `const` que dejan
/// de serlo). El cambio de tema notifica a la raíz
/// (ValueListenableBuilder en main.dart) y la casa entera respira
/// el nuevo aire en el mismo frame.
/// ═════════════════════════════════════════════════════════════
class FPalette {
  final Color bg, surface, surfaceAlt, hairline, border;
  final Color ink, ink2, ink3, pearl, fog;
  const FPalette({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.hairline,
    required this.border,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.pearl,
    required this.fog,
  });
}

class FTheme {
  FTheme._();

  /// El tema vivo. La casa por defecto: el negro de la .88.
  static FPalette c = kCasas[0].$2;

  /// El notificador de la raíz — cambiar tema = la casa entera
  /// se reconstruye (main.dart escucha).
  static final ValueNotifier<String> notifier = ValueNotifier<String>('casa');

  static String get id => notifier.value;

  /// Las diez casas de la .88 — (id, paleta, nombre, punto).
  /// Nombres EXACTOS del st-swatch del canon.
  static const List<(String, FPalette, String, Color)> kCasas = [
    (
      'casa',
      FPalette(
        bg: Color(0xFF0B0B0B),
        surface: Color(0xFF161616),
        surfaceAlt: Color(0xFF1A1A1A),
        hairline: Color(0xFF1F1F1F),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'LA CASA',
      Color(0xFF0B0B0B),
    ),
    (
      'carbon',
      FPalette(
        bg: Color(0xFF151513),
        surface: Color(0xFF1B1B18),
        surfaceAlt: Color(0xFF191916),
        hairline: Color(0xFF242420),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'CARBÓN',
      Color(0xFF151513),
    ),
    (
      'medianoche',
      FPalette(
        bg: Color(0xFF0E1320),
        surface: Color(0xFF131826),
        surfaceAlt: Color(0xFF101522),
        hairline: Color(0xFF1D2431),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'MEDIANOCHE',
      Color(0xFF0E1320),
    ),
    (
      'bosque',
      FPalette(
        bg: Color(0xFF0D1510),
        surface: Color(0xFF122019),
        surfaceAlt: Color(0xFF101B15),
        hairline: Color(0xFF1D2A22),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'BOSQUE',
      Color(0xFF0D1510),
    ),
    (
      'brasa',
      FPalette(
        bg: Color(0xFF1A1108),
        surface: Color(0xFF1E1509),
        surfaceAlt: Color(0xFF1A1207),
        hairline: Color(0xFF2A2114),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'BRASA',
      Color(0xFF1A1108),
    ),
    (
      'papel',
      FPalette(
        bg: Color(0xFFEAE6DA),
        surface: Color(0xFFF1EEE4),
        surfaceAlt: Color(0xFFE4E0D3),
        hairline: Color(0xFFD9D3C3),
        border: Color(0xFFC7C0AE),
        ink: Color(0xFF17140E),
        ink2: Color(0xFF5C574A),
        ink3: Color(0xFF9A9382),
        pearl: Color(0xFF4A4436),
        fog: Color(0xFF6E6E6E),
      ),
      'PAPEL',
      Color(0xFFEAE6DA),
    ),
    (
      'cenote',
      FPalette(
        bg: Color(0xFF0A1A17),
        surface: Color(0xFF12211C),
        surfaceAlt: Color(0xFF0F1C18),
        hairline: Color(0xFF1D302B),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'CENOTE',
      Color(0xFF0A1A17),
    ),
    (
      'bruma',
      FPalette(
        bg: Color(0xFF10151F),
        surface: Color(0xFF151B2A),
        surfaceAlt: Color(0xFF121724),
        hairline: Color(0xFF20283A),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'BRUMA',
      Color(0xFF10151F),
    ),
    (
      'eclipse',
      FPalette(
        bg: Color(0xFF150B10),
        surface: Color(0xFF1B1016),
        surfaceAlt: Color(0xFF170D12),
        hairline: Color(0xFF2B1B22),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'ECLIPSE',
      Color(0xFF150B10),
    ),
    (
      'amanecer',
      FPalette(
        bg: Color(0xFF1A120A),
        surface: Color(0xFF20170C),
        surfaceAlt: Color(0xFF1B1309),
        hairline: Color(0xFF2E2416),
        border: Color(0xFF2E2E2E),
        ink: Color(0xFFEDEDED),
        ink2: Color(0xFF8A8A8A),
        ink3: Color(0xFF4A4A4A),
        pearl: Color(0xFFE8E4D8),
        fog: Color(0xFF6E6E6E),
      ),
      'AMANECER',
      Color(0xFF1A120A),
    ),
  ];

  /// Cambia la casa entera. Id viene del st-swatch; desconocido =
  /// la casa por defecto. Notifica a la raíz para el rebuild global.
  static void set(String id) {
    for (final (cid, pal, _, _) in kCasas) {
      if (cid == id) {
        c = pal;
        notifier.value = cid;
        return;
      }
    }
    c = kCasas[0].$2;
    notifier.value = 'casa';
  }

  /// ¿Es la casa clara (papel)? — quien la pide, la recibe: las
  /// superficies cálidas piden tinta oscura y sombras suaves.
  static bool get isLight => c.ink == const Color(0xFF17140E);
}

/// ═══════════════════════════════════════════════════════════════
/// v8.0.0 — FVoice · «LAS TALLAS, POR VOZ» (capa r88 de la .88).
///
/// Cada tipografía tiene su talla óptima de fábrica (masa visual
/// igualada, no píxeles iguales). Valores EXACTOS del CSS canónico:
///   · SORA      — 91px · w200 · tracking −3 (ExtraLight es luz pura:
///                 un punto más de cuerpo, un aliento menos de aire)
///   · RAJDHANI  — 92px · w300 · tracking +0.6 (condensada y alta:
///                 sube un escalón y respira con tracking positivo)
///   · SISTEMA   — 88px · w200 · tracking −2.5 (Roboto, la base)
/// EL DÍA, SU VOZ EDITORIAL: 14px en las tres voces, peso 300
/// (SISTEMA/SORA) o 500 (RAJDHANI), tracking .14em/.3px–.8px.
/// ═════════════════════════════════════════════════════════════
class FVoice {
  FVoice._();

  static const List<(String, String, double, FontWeight, double, FontWeight, double)> kVoces = [
    // (id, nombre, clockSize, clockWeight, clockTrack, dateWeight, dateTrack)
    ('sora', 'SORA', 91, FontWeight.w200, -3, FontWeight.w300, 2.0),
    ('rajdani', 'RAJDHANI', 92, FontWeight.w300, 0.6, FontWeight.w500, 0.8),
    ('sistema', 'SISTEMA', 88, FontWeight.w200, -2.5, FontWeight.w300, 0.3),
  ];

  /// La voz viva (por defecto: SORA — la del Director).
  static (String, String, double, FontWeight, double, FontWeight, double) c = kVoces[0];

  static final ValueNotifier<String> notifier = ValueNotifier<String>('sora');

  static String get id => notifier.value;
  static String get name => c.$2;
  static String get family => c.$1 == 'sistema' ? 'Roboto' : (c.$1 == 'rajdani' ? 'Rajdhani' : 'Sora');
  static double get clockSize => c.$3;
  static FontWeight get clockWeight => c.$4;
  static double get clockTrack => c.$5;
  static FontWeight get dateWeight => c.$6;
  static double get dateTrack => c.$7;

  static void set(String id) {
    for (final v in kVoces) {
      if (v.$1 == id) {
        c = v;
        notifier.value = id;
        return;
      }
    }
    c = kVoces[0];
    notifier.value = 'sora';
  }
}

/// ─────────────────────────────────────────────────────────────────
/// FColors — la paleta VIVA. Los valores por defecto son los tokens
/// de la .88 (--bg #0b0b0b · --surface #161616 · --ink #ededed…):
/// con el cambio de tema, los getters siguen a FTheme.c y las 661
/// referencias de la app respiran la casa nueva sin tocarlas.
/// ─────────────────────────────────────────────────────────────────
class FColors {
  FColors._();

  // ── Profundidad (la casa) ──
  static Color get bg => FTheme.c.bg;
  static Color get surface => FTheme.c.surface;
  static Color get surfaceAlt => FTheme.c.surfaceAlt;
  static Color get veil => FTheme.c.bg.withValues(alpha: 0.95);

  // ── Líneas (los hairlines de la casa) ──
  static Color get hairline => FTheme.c.hairline;
  static Color get border => FTheme.c.border;

  // ── Tinta (la tipografía) ──
  static Color get ink => FTheme.c.ink;
  static Color get ink2 => FTheme.c.ink2;
  static Color get ink3 => FTheme.c.ink3;
  static Color get pearl => FTheme.c.pearl;
  static Color get fog => FTheme.c.fog;

  // ── El fuego (los únicos acentos que existen) ──
  /// ÁMBAR — el acento de marca. Líneas de vida, CTAs, progreso.
  static const Color ember = Color(0xFFFFB53D);
  /// Naranja profundo — hairlines calientes, resplandor.
  static const Color flame = Color(0xFFFF8A1F);
  /// Naranja al 40% — halos y velos cálidos.
  static const Color flameSoft = Color(0x66FF8A1F);
  /// Oro pálido — recompensas, Fénix, coronación.
  static const Color gold = Color(0xFFFFD166);

  // ── La metalurgia de la liga (v6.6.0 LA BRASA: promocionados a
  //    tokens — vivían hardcodeados en 8 sitios del tablón y pedían
  //    deriva. La paleta del ranking es SEMÁNTICA, no decorativa) ──
  /// Bronce — tier de entrada del ranking.
  static const Color tierBronze = Color(0xFFA97142);
  /// Plata — tier de marcha.
  static const Color tierSilver = Color(0xFFB8B8C0);
  /// Oro de liga — NO el gold de recompensas: este es mineral frío.
  static const Color tierGold = Color(0xFFE8C47A);
  /// Élite — champaña, el tier superior.
  static const Color tierElite = Color(0xFFFFE9C8);
  /// El sello apagado del Salón de la Fama.
  static const Color tierFame = Color(0xFFB8A87A);

  // ── Estados honestos ──
  /// Rojo rescoldo — riesgo y bloqueo, SIN melodrama.
  static const Color ash = Color(0xFFB54545);
  /// Fondo rojo susurrado (snackbars de bloqueo).
  static const Color ashDim = Color(0xFF2A1A1A);
  /// Verde éxito — confirmaciones que no celebran solas.
  static const Color leaf = Color(0xFF6AB06A);

  // ── Superficies de ESTADO (tintes al 10-15%: una sola voz para
  //    activo/pendiente/alerta — antes eran 6 valores casi iguales) ──
  /// Verde legible para textos de estado «Activo».
  static const Color leafSoft = Color(0xFF4A8A4A);
  /// Tinte verde para bordes y superficies de estado.
  static const Color leafDim = Color(0xFF2A4A2A);
  /// Tinte ámbar para lo pendiente (permisos opcionales, avisos dev).
  static const Color warnDim = Color(0xFF3A2E1A);
  /// Tinte rojo para bordes de estado en alerta.
  static const Color ashBorder = Color(0xFF4A2A2A);

  // ── v17.0.0 · F5 «LA CASA PREMIUM» — LOS ACENTOS CON AIRE ──
  // Antes de esta versión las transparencias del fuego eran ~120
  // literales (0x4DFFB53D, 0x24FFB53D, 0x1AFFB53D…) repartidos por
  // ligareal: la MISMA voz con veinte máscaras hexadecimales. Ahora
  // el acento es UNO y su aire se pide aquí — legible, auditable y
  // con la paleta viva de siempre.
  /// ÁMBAR al [a] de opacidad (halos, velos cálidos, filamentos).
  static Color emberAt(double a) => ember.withValues(alpha: a);
  /// Oro al [a] (resplandores de recompensa, bordes encendidos).
  static Color goldAt(double a) => gold.withValues(alpha: a);
  /// Naranja profundo al [a] (hairlines calientes, auras).
  static Color flameAt(double a) => flame.withValues(alpha: a);
  /// El velo negro sobre contenido (hojas, diálogos, scrims).
  static Color scrim(double a) =>
      const Color(0xFF000000).withValues(alpha: a);
  /// La bruma blanca (destellos y vidrios sobre la casa oscura).
  static Color mist(double a) =>
      const Color(0xFFFFFFFF).withValues(alpha: a);
}

/// ─────────────────────────────────────────────────────────────────
/// FS — el ritmo. Rejilla de 4: el espacio de FUEGO respira en
/// múltiplos de 4 y solo en estos pasos. Nada de 13, 15 ni 26.
/// ─────────────────────────────────────────────────────────────────
class FS {
  FS._();

  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s64 = 64;

  /// El margen horizontal canónico de pantalla (el «sangrado»).
  static const EdgeInsets screenH =
      EdgeInsets.symmetric(horizontal: s24);
  /// El margen canónico de tarjeta.
  static const EdgeInsets card =
      EdgeInsets.symmetric(horizontal: s20, vertical: s16);
}

/// ─────────────────────────────────────────────────────────────────
/// FR — la forma. La casa habla de esquinas tranquilas: nada de
/// esquinas rectas (frías), nada de burbujas (juguetonas).
/// ─────────────────────────────────────────────────────────────────
class FR {
  FR._();

  /// Micro-sellos y chips.
  static const double r2 = 2;
  /// Inputs, chips grandes.
  static const double r6 = 6;
  /// Tarjetas pequeñas, botones.
  static const double r8 = 8;
  /// Tarjetas de contenido.
  static const double r12 = 12;
  /// Diálogos y cartas ceremoniales.
  static const double r14 = 14;
  /// Superficies premium (bottom sheets, cartas grandes).
  static const double r16 = 16;
  /// Píldoras completas (buscador).
  static const double r20 = 20;
}

/// ─────────────────────────────────────────────────────────────────
/// FM — el tempo. FUEGO se mueve como respira: nada rápido ni
/// nervioso. Cuatro duraciones canónicas y dos curvas — UNA
/// personalidad de movimiento, no cuarenta y una.
/// ─────────────────────────────────────────────────────────────────
class FM {
  FM._();

  /// 150 ms — respuesta táctil inmediata (opacidad, chips).
  static const Duration tap = Duration(milliseconds: 150);

  /// 240 ms — flujo de widgets que ceden su sitio (alturas, velos).
  static const Duration flow = Duration(milliseconds: 240);

  /// 300 ms — la transición canónica de pantalla (fade + rise).
  /// v15.0.0 · EL TEMPO DE GOOGLE PLAY — 420 ms de entrada / 280 de
  /// salida se sentían pesados en pushes consecutivos (Ajustes →
  /// Escudo → editor: el usuario esperaba a la ANTERIOR). 300/220:
  /// el mismo carácter (fade + rise suave), la mitad de la espera
  /// acumulada. Las ceremonias (scene) no se tocan — son cine.
  static const Duration settle = Duration(milliseconds: 300);
  static const Duration settleBack = Duration(milliseconds: 220);

  /// 640 ms — llegadas ceremoniales (cartas, coronaciones).
  static const Duration scene = Duration(milliseconds: 640);

  /// La curva de llegada: las cosas ASIENTAN (rápido al inicio,
  /// silencio al final).
  static const Curve arrive = Curves.easeOutCubic;

  /// La curva de estado: las cosas DERIVAN (principio y fin suaves).
  static const Curve drift = Curves.easeInOutCubic;
}

/// ═══════════════════════════════════════════════════════════════
/// v17.0.0 · F5 «LA CASA PREMIUM» — FE · LA PROFUNDIDAD.
///
/// El sistema vivía sin escala de elevación: 303 BoxShadow literales
/// con blur/radio/desplazamiento arbitrarios repartidos por la casa.
/// FE declara TRES niveles (la casa casi no eleva — sus hojas y
/// diálogos sí) + el borde de luz que acompaña a lo ceremonial. La
/// casa clara (papel) pide sombras más suaves: los getters la oyen.
/// ═══════════════════════════════════════════════════════════════
class FE {
  FE._();

  /// Nivel 1 — tarjetas y chips que flotan apenas (12 blur · 4 abajo).
  static List<BoxShadow> get card => FTheme.isLight
      ? const [
          BoxShadow(
              color: Color(0x1417140E), blurRadius: 10, offset: Offset(0, 3))
        ]
      : const [
          BoxShadow(
              color: Color(0x29000000), blurRadius: 12, offset: Offset(0, 4))
        ];

  /// Nivel 2 — hojas, botones flotantes y velos con cuerpo
  /// (24 blur · 8 abajo · un susurro de tinte cálido).
  static List<BoxShadow> get sheet => FTheme.isLight
      ? const [
          BoxShadow(
              color: Color(0x1F17140E), blurRadius: 20, offset: Offset(0, 6))
        ]
      : const [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 8)),
          BoxShadow(
              color: Color(0x14FF8A1F), blurRadius: 24, offset: Offset(0, 8)),
        ];

  /// Nivel 3 — lo ceremonial: coronaciones, cartas del peaje, la vela
  /// de SANGRE (40 blur · 16 abajo · el resplandor del fuego).
  static List<BoxShadow> get ceremonial => FTheme.isLight
      ? const [
          BoxShadow(
              color: Color(0x2A17140E), blurRadius: 32, offset: Offset(0, 10))
        ]
      : const [
          BoxShadow(
              color: Color(0x59000000), blurRadius: 40, offset: Offset(0, 16)),
          BoxShadow(
              color: Color(0x24FFB53D), blurRadius: 40, offset: Offset(0, 16)),
        ];
}

/// ─────────────────────────────────────────────────────────────────
/// FT — la voz. Sora en 10 roles con jerarquía REAL: display para
/// el reloj, títulos que afirman, cuerpo legible (w400, jamás w300
/// por debajo de 13), susurros ALL-CAPS con tracking generoso.
/// ─────────────────────────────────────────────────────────────────
class FT {
  FT._();

  /// EL RELOJ — el número monumental de la home.
  // R88 «LAS TALLAS, POR VOZ»: cada voz con su talla de fábrica —
  /// SORA 91/−3 · RAJDHANI 92/+0.6 · SISTEMA 88/−2.5 (la voz viva
  /// en FVoice; ExtraLight es luz pura: un punto más de cuerpo, un
  /// aliento menos de tracking).
  static TextStyle get display => TextStyle(
    fontFamily: FVoice.family,
    fontSize: FVoice.clockSize,
    fontWeight: FVoice.clockWeight,
    letterSpacing: FVoice.clockTrack,
    height: 1.0,
    color: FColors.ink,
  );

  /// La cifra protagonista de una ceremonia.
  static final TextStyle hero = TextStyle(
    fontFamily: 'Sora',
    fontSize: 34,
    fontWeight: FontWeight.w200,
    letterSpacing: -1,
    height: 1.1,
    color: FColors.ink,
  );

  /// Título de pantalla — afirma, no grita.
  static final TextStyle title = TextStyle(
    fontFamily: 'Sora',
    fontSize: 18,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    color: FColors.ink,
  );

  /// Título de tarjeta o sección.
  static final TextStyle titleSm = TextStyle(
    fontFamily: 'Sora',
    fontSize: 15,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.15,
    color: FColors.ink,
  );

  /// Fecha bajo el reloj — fina pero legible.
  // R88 «EL DÍA, SU VOZ EDITORIAL»: el susurro de 14px del canon
  /// con peso 300 y su aire de tracking (.14em ≈ 2px) — jerarquía
  /// intacta: el reloj manda, el día acompaña. La voz vive: cada
  /// casa (SISTEMA/SORA/RAJDHANI) da su peso y su tracking.
  static TextStyle get date => TextStyle(
    fontFamily: FVoice.family,
    fontSize: 14,
    fontWeight: FVoice.dateWeight,
    letterSpacing: FVoice.dateTrack,
    color: FColors.ink2,
  );

  /// Cuerpo de texto principal.
  static final TextStyle body = TextStyle(
    fontFamily: 'Sora',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
    height: 1.5,
    color: FColors.ink,
  );

  /// Cuerpo secundario (explicaciones, contexto).
  static final TextStyle bodyDim = TextStyle(
    fontFamily: 'Sora',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.2,
    height: 1.5,
    color: FColors.ink2,
  );

  /// Pie y metadatos.
  static final TextStyle caption = TextStyle(
    fontFamily: 'Sora',
    fontSize: 11,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.3,
    height: 1.45,
    color: FColors.ink2,
  );

  /// Etiqueta ALL-CAPS con tracking (nav links, encabezados).
  static final TextStyle label = TextStyle(
    fontFamily: 'Sora',
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 2,
    color: FColors.ink,
  );

  /// Sello diminuto ALL-CAPS (PEAJE, BLOQUEADA, chips).
  static final TextStyle micro = TextStyle(
    fontFamily: 'Sora',
    fontSize: 9,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.5,
    color: FColors.ink3,
  );
}
