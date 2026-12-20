// lib/screens/onboarding/ddp_odometer.dart
// ─────────────────────────────────────────────────────────────────
// DDP v6.8.6 — EL RODILLO TRAGAPERRAS DEL NÚMERO DEL FUEGO.
//
// Lo que pidió el Director para el aterrizaje del +5:
//   «El número no debe hacer un bounce genérico: que ruede como una
//    tragaperras / cuentakilómetros — rápido al principio, frenando,
//    y CLAVÁNDOSE al llegar al número final. El bounce solo existe
//    en el instante en que el +5 se FUSIONA con el número.»
//
// CÓMO funciona:
//   · kBonusOdometer — un ValueNotifier global que el vuelo del +5
//     (ddp_bonus_flight.dart) actualiza CADA TICK fuera del build.
//     El _FireNumber del Home lo escucha: mientras `active`, pinta el
//     rodillo en LUGAR del número estático → cobertura pixel-perfect
//     (el rodillo vive DENTRO de la misma fila X/100, sin overlays
//     desalineados por encima).
//   · DdpOdometerDigits — columnas verticales de dígitos (una por
//     posición) que se desplazan con ClipRect + translate. La columna
//     de las UNIDADES rueda todo el trayecto; las columnas a su
//     izquierda solo se mueven AL FINAL (el «carry» mecánico de un
//     cuentakilómetros real: el 4→5 de las decenas cae justo antes
//     del clavado final).
//   · Cada celda es un Text con el MISMO estilo y la MISMA altura de
//     línea que el número real → al congelarse (progress = 1) el
//     rodillo muestra EXACTAMENTE lo mismo que el Text estático que
//     lo sustituye: el relevo es invisible.
//   · El rebote de fusión (el único permitido) lo deriva el propio
//     número de los primeros ticks del progress: 1 → 1.065 → 1.
// ─────────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Estado del rodillo en un instante dado.
class DdpOdometerState {
  /// Valor de arranque (p. ej. 45).
  final int from;

  /// Valor de llegada (p. ej. 50).
  final int to;

  /// 0..1 con la curva YA aplicada (rápido → frena → clava).
  /// < 0 significa APAGADO (el número pinta su valor real).
  final double progress;

  const DdpOdometerState(this.from, this.to, this.progress);

  const DdpOdometerState.off()
      : from = 0,
        to = 0,
        progress = -1;

  bool get active => progress >= 0;

  /// v17.4.0 · IGUALDAD DE VERDAD — ValueNotifier compara con == antes
  /// de notificar: sin ella, cada apagado del rodillo (los dispose de
  /// amanecer/cosecha/brasa/resistencia y el techo del congelado)
  /// notificaba a los oyentes AUNQUE el estado ya fuera «off» — una
  /// notificación en plena cascada de desmontaje (la familia de las
  /// pantallas rojas). Con ==, el apagado duplicado es un no-op.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DdpOdometerState &&
          other.from == from &&
          other.to == to &&
          other.progress == progress;

  @override
  int get hashCode => Object.hash(from, to, progress);
}

/// El vuelo del +5 escribe aquí el progreso del rodillo; el
/// _FireNumber del Home lo escucha. Global y único (un solo bautismo
/// por instalación) — a off por defecto.
final ValueNotifier<DdpOdometerState> kBonusOdometer =
    ValueNotifier<DdpOdometerState>(const DdpOdometerState.off());

/// Rebote de FUSIÓN — el único bounce permitido en toda la
/// cinemática: ocurre justo cuando el chip «+5» se funde con el
/// número (primeros ticks del rodillo) y dura ~190ms.
double fusionBounceOf(DdpOdometerState odo) {
  if (!odo.active || odo.progress <= 0 || odo.progress >= 0.20) return 0;
  return math.sin((odo.progress / 0.20) * math.pi) * 0.065;
}

/// Columnas de dígitos que ruedan verticalmente (tragaperras).
///
/// v14.62 · EL CRECIMIENTO DE DÍGITOS (99 → 100) — el número real
/// de la casa crece hacia la IZQUIERDA: al pasar de dos a tres
/// cifras, la columna de las centenas NACE a la izquierda, como en
/// el cuentakilómetros de verdad. Antes `digits = min(from, to)`:
/// el rodillo 99→100 pintaba SOLO dos columnas (ruedaba 9→1 y 9→0
/// y mostraba «10») y al congelarse el «100» real aparecía DE
/// GOLPE, más ancho — el número «se desplazaba» en la fusión, la
/// denuncia del Director. Hoy el rodillo nace con TODAS las
/// columnas del número FINAL; las que aún no existen ruedan desde
/// el BLANCO (la celda vacía del cuentakilómetros mecánico) hasta
/// su dígito — la cifra nueva NACE rodando, no saltando.
class DdpOdometerDigits extends StatelessWidget {
  final int from;
  final int to;

  /// 0..1 con la curva ya aplicada.
  final double progress;

  /// Estilo de cada dígito — el MISMO del número real (fuente,
  /// tamaño, altura de línea 1.0, glow…).
  final TextStyle style;

  const DdpOdometerDigits({
    super.key,
    required this.from,
    required this.to,
    required this.progress,
    required this.style,
  });

  /// Ancho del dígito más ancho al estilo dado (caché estático —
  /// se mide una vez por tamaño de fuente).
  static double? _cachedWidth;
  static double? _cachedFontSize;

  static double _digitWidth(TextStyle style) {
    final fs = style.fontSize ?? 14;
    if (_cachedWidth != null && _cachedFontSize == fs) return _cachedWidth!;
    var w = 0.0;
    for (var d = 0; d <= 9; d++) {
      final tp = TextPainter(
        text: TextSpan(text: '$d', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      w = math.max(w, tp.width);
    }
    _cachedWidth = w;
    _cachedFontSize = fs;
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final fs = style.fontSize ?? 14;
    // Altura de celda = altura de línea del número real (height 1.0
    // → la celda ES la línea del Text → relevo idéntico al congelar).
    final cellH = fs * (style.height ?? 1.0);
    final colW = _digitWidth(style);
    final toStr = '$to';
    // v14.62 · las columnas del FINAL, y el arranque rellenado con
    // blancos a la IZQUIERDA (el hueco de la cifra que nace). Con
    // el mismo nº de dígitos, los blancos no existen: el rodillo es
    // el de siempre, idéntico al canon.
    final digits = toStr.length;
    final fromStr = '$from'.padLeft(digits, ' ');

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < digits; i++)
          _DigitColumn(
            fromDigit: fromStr[i],
            toDigit: toStr[i],
            // Carry mecánico: la columna más a la derecha rueda todo
            // el trayecto; cada columna a su izquierda espera (0.62
            // por posición, tope 0.85) y se resuelve al final.
            delay: math.min(0.62 * (digits - 1 - i), 0.85),
            progress: progress,
            style: style,
            cellH: cellH,
            colW: colW,
          ),
      ],
    );
  }
}

class _DigitColumn extends StatelessWidget {
  final String fromDigit;
  final String toDigit;
  /// Retardo de arranque 0..0.85 (el carry de las decenas).
  final double delay;

  final double progress;
  final TextStyle style;
  final double cellH;
  final double colW;

  const _DigitColumn({
    required this.fromDigit,
    required this.toDigit,
    required this.delay,
    required this.progress,
    required this.style,
    required this.cellH,
    required this.colW,
  });

  @override
  Widget build(BuildContext context) {
    // v14.62 · LA COLUMNA EN BLANCO — el arranque puede ser ' ' (la
    // reserva de una cifra que todavía no existe): su tira es
    // [blanco → dígito], UNA rodada limpia del vacío al número (la
    // mecánica del cuentakilómetros real: el tambor vacío gira una
    // vez y la cifra nace).
    final esBlanco = fromDigit.trim().isEmpty;
    final fromV = esBlanco ? 0 : (int.tryParse(fromDigit) ?? 0);
    final toV = int.tryParse(toDigit) ?? fromV;
    // Pasos con vuelta completa (5→0 son CINCO pasos: 6,7,8,9,0).
    var steps = (toV - fromV) % 10;
    if (steps < 0) steps += 10;

    // Progreso LOCAL de esta columna: 0 hasta `delay`, luego remap
    // lineal hasta 1 (el tick mecánico del carry).
    final local = delay <= 0
        ? progress
        : ((progress - delay) / (1.0 - delay)).clamp(0.0, 1.0);

    // Tira de dígitos: from, from+1, … , to (con wrap 9→0); la
    // columna en blanco: [vacía → dígito] — SIEMPRE rueda una vez,
    // aunque el dígito sea 0 (la cifra del 100 NACE, no se queda
    // en blanco: la decena vacía gira y el cero aparece).
    final strip = esBlanco
        ? <String>['', '$toV']
        : <String>[
            for (var k = 0; k <= steps; k++) '${(fromV + k) % 10}',
          ];

    return SizedBox(
      width: colW,
      height: cellH,
      child: ClipRect(
        child: OverflowBox(
          // Tira completa vertical, alineada arriba; la ventana
          // (SizedBox) solo deja ver UNA celda.
          alignment: Alignment.topCenter,
          minWidth: colW,
          maxWidth: colW,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Transform.translate(
            // v14.62 · el blanco también viaja: la tira del blanco
            // mide DOS celdas (vacía → dígito) y rueda la suya.
            offset: Offset(
                0, -local * (esBlanco ? 1 : steps) * cellH),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final d in strip)
                  SizedBox(
                    width: colW,
                    height: cellH,
                    child: Text(
                      d,
                      // Centrado en la celda: ancho fijo de columna →
                      // espaciado uniforme entre dígitos.
                      style: style,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
