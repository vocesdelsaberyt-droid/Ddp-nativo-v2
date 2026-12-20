// lib/casa/fire_ley_color.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.61 · LA LEY DE COLORES DEL FUEGO — la réplica EXACTA
// en Dart de la ley que la casa web (.85, chunk r85) usa para
// pintar el «.n» del contador, orden del Director (§3.4):
//
//   «El número que viaja debe tener el color que le corresponde
//    según el estado visual que tendrá al integrarse en el
//    contador... Calcula el total anterior, calcula la recompensa,
//    calcula el total posterior, determina el color que
//    corresponde al estado posterior, utiliza ese color durante el
//    recorrido del número.»
//
// LA LEY REAL (extraída del bundle, función b(intensidad, ley,
// aura) con la paleta por defecto del estado):
//
//   · ley 'mixto' (la que trae la casa de fábrica): el color vive
//     en los TRAMOS de la llama, interpolados por el valor:
//       0 → #4A2A12 · 20 → #94401A · 50 → #FF8A1F · 72 → #FF4E14
//       86 → #E0421B · 90 → #FFF1B0 · 100 → #7AC8FF
//     (el fuego frío del final: a 100 el número es AZUL).
//   · otras leyes: la paleta p (frío→caliente) o h (caliente→frío)
//     interpolada por t = valor/100.
//   · el glow por tramos: ≥76 → .7 · ≥51 → .5 · ≥26 → .35 ·
//     ≥6 → .2 · resto → .15.
//
// La casa mide SU color computado en vivo (CasaZonas.nColor) — esta
// ley calcula el del ESTADO FUTURO (el que AÚN no existe en el
// DOM), y el banco la verifica contra la web real.
// ════════════════════════════════════════════════════════════════════

import 'dart:ui';

import 'package:flutter/material.dart';

class FireLeyColor {
  /// Los tramos de la ley 'mixto' — literales del bundle.
  static const _stopsMixto = <int, int>{
    0: 0xFF4A2A12,
    20: 0xFF94401A,
    50: 0xFFFF8A1F,
    72: 0xFFFF4E14,
    86: 0xFFE0421B,
    90: 0xFFFFF1B0,
    100: 0xFF7AC8FF,
  };

  /// La paleta 'p' (frío → caliente) del bundle.
  static const _paletaP = <int>[
    0xFF7AC8FF,
    0xFFFFB53D,
    0xFFFF8A1F,
    0xFFFF6A1A,
    0xFFE0421B,
  ];

  /// La paleta 'h' (caliente → frío) del bundle.
  static const _paletaH = <int>[
    0xFFE0421B,
    0xFFFF6A1A,
    0xFFFF8A1F,
    0xFFFFB53D,
    0xFF7AC8FF,
  ];

  /// El color del «.n» para un valor y una ley dados.
  ///
  /// [valor] 0..100 (se recorta). [ley] 'mixto' (defecto) | 'p' |
  /// 'h' | 'director' (invertida, tratada como 'h' de fábrica —
  /// el aura custom viaja aparte y la casa manda).
  static Color delValor(int valor, {String ley = 'mixto'}) {
    final v = valor.clamp(0, 100);
    if (ley != 'mixto') {
      final pal = ley == 'p' ? _paletaP : _paletaH;
      final t = v / 100.0;
      final i = (t * (pal.length - 1)).clamp(0.0, (pal.length - 1).toDouble());
      final lo = i.floor();
      final hi = (lo + 1).clamp(0, pal.length - 1);
      return Color.lerp(Color(pal[lo]), Color(pal[hi]), i - lo)!;
    }
    // 'mixto': interpolación por tramos (el bucle del bundle).
    final claves = _stopsMixto.keys.toList()..sort();
    for (var i = 0; i < claves.length - 1; i++) {
      final a = claves[i], b = claves[i + 1];
      if (v <= b || i == claves.length - 2) {
        final f = ((v - a) / (b - a)).clamp(0.0, 1.0);
        return Color.lerp(Color(_stopsMixto[a]!), Color(_stopsMixto[b]!), f)!;
      }
    }
    return Color(_stopsMixto[100]!);
  }

  /// El glow del número para un valor dado (el textShadow vivo de
  /// la casa: los tramos literales del bundle).
  static double glowDe(int valor) {
    final v = valor.clamp(0, 100);
    if (v >= 76) return .7;
    if (v >= 51) return .5;
    if (v >= 26) return .35;
    if (v >= 6) return .2;
    return .15;
  }

  /// El color del estado FINAL de una suma: «calcula el total
  /// posterior y determina el color que corresponde» — el color
  /// con el que el número debe VIAJAR (§3.4). El total se recorta
  /// a 100 como hace el motor (el fuego no pasa de 100).
  static Color delTotal(int desde, int premio, {String ley = 'mixto'}) =>
      delValor((desde + premio).clamp(0, 100), ley: ley);

  /// El color del estado final ya clavado por el motor (el commit
  /// conoce el número definitivo que la casa pintará).
  static Color delValorFinal(int total, {String ley = 'mixto'}) =>
      delValor(total.clamp(0, 100), ley: ley);
}
