// lib/widgets/vuelo_tour.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.60 «EL MOTOR DEL TOUR SPOTLIGHT» — la implementación REAL
// del vuelo del +N del bautismo (ddp_bonus_flight.dart), extraída y
// compartida, orden del Director:
//
//   «Quiero que extraigas y reutilices la implementación real del
//    Tour Spotlight. No quiero que inventes otra animación parecida.
//    El número de fuego, el incremento «+X», la tipografía exacta,
//    el resplandor, la tragaperras, el movimiento desde abajo — el
//    MISMO motor para las dos experiencias.»
//
// Este archivo es EL MOTOR: la fórmula, el chip, la estela y la luz
// viven AQUÍ, letra por letra como en el tour. El tour
// (ddp_bonus_flight), la resistencia (wall_resist_flight), la
// notificación del fuego (cosecha) y El Amanecer lo USAN — ya no hay
// copias ni imitaciones, hay UN solo motor.
//
// EXTRACCIÓN VERBATIM (ddp_bonus_flight.dart v6.8.9):
//   · tourBezier: Bézier cuadrática con control
//     ((from+to)/2 − 46, (from+to)/2 + 26) — la curva literal.
//   · ChipPlusX: «+N» BebasNeue 28, letterSpacing 1, lerp
//     ember→blanco (0.18·glow) y el TRIPLE shadow (E0421B/blur 14 ·
//     FF8A1F/blur 28+10g · blanco/blur 8).
//   · Escala del vuelo: 0.9 + 0.45·e · glow 0.55 + 0.45·e ·
//     transmutación final: fade desde e>0.88 (easeIn, 12 %).
//   · Curva del vuelo: easeInOutCubic · estela: brasas cada 0.028
//     de progreso, vida 0.24 del master, drift ±(17/13)/21.
//   · Luz de impacto: aura radial (78+32·auraT, alpha .55) + anillos
//     (32+142·ft, alpha (1−ft)²·.78 · eco 28+98·ft2, alpha .42).
//   · Rodillo: kBonusOdometer con easeOutQuint — la tragaperras.
//   · Háptica de impacto: medium + patrón [0, 22, 46, 30].
// ════════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/onboarding/ddp_odometer.dart';
import '../theme/fuego_tokens.dart';

/// Las fases del vuelo (fracción del master 0..1) — LITERALES del
/// tour: el chip vuela del 6 % al 44 %, el rodillo rueda del 44 % al
/// 80 %, la luz se disipa hasta el 100 %.
class VueloTourFases {
  static const double vueloIni = 0.06;
  static const double vueloFin = 0.44;
  static const double rodilloIni = 0.44;
  static const double rodilloFin = 0.80;
  static const double duracionMaster = 3000; // ms
}

/// LA BÉZIER DEL TOUR — la fórmula literal de
/// DdpBonusFlightOverlay._flightPos / WallResistFlightOverlay._flightPos,
/// con el origen adaptado (fila de la notificación, frase del
/// Amanecer o cuna del bautismo) y el destino SIEMPRE el número.
Offset tourBezier(Offset from, Offset to, double e) {
  final control = Offset(
    (from.dx + to.dx) / 2 - 46,
    (from.dy + to.dy) / 2 + 26,
  );
  final mt = 1 - e;
  return Offset(
    mt * mt * from.dx + 2 * mt * e * control.dx + e * e * to.dx,
    mt * mt * from.dy + 2 * mt * e * control.dy + e * e * to.dy,
  );
}

/// La cuna del tour: el punto de nacimiento del +5 del bautismo
/// (centro inferior, 118 px sobre el suelo) — donde toda cantidad
/// que «se integra en el recorrido del Tour Spotlight» debe pasar.
Offset tourCuna(Size lienzo) => Offset(lienzo.width / 2, lienzo.height - 118);

/// La curva de progresión del vuelo — easeInOutCubic, la del tour.
double tourCurva(double e) => Curves.easeInOutCubic.transform(e.clamp(0.0, 1.0));

/// La curva del rodillo — easeOutQuint: rápido, frena, SE CLAVA (la
/// tragaperras de alta gama, NO casino: sin rebote).
double tourRodillo(double raw) =>
    1 - math.pow(1 - raw.clamp(0.0, 1.0), 5).toDouble();

/// EL CHIP «+N» — Bebas con glow doble (el gemelo EXACTO del
/// chip del tour; antes era privado de cada overlay, ahora es EL
/// chip: tipografía, tamaño, color y sombras letra por letra).
///
/// v14.61 · §3.4 EL COLOR DEL ESTADO FINAL — cuando la experiencia
/// que lo usa CONOCE el color que el contador tendrá al integrar
/// la recompensa (la cosecha, el desbloqueo, la resistencia), el
/// chip nace YA de ÉL: el mismo lerp hacia el blanco, el mismo
/// triple resplandor — pero derivado del color de llegada. Sin
/// color, el canon del tour (ember) sigue mandando: el bautismo
/// conserva SU identidad, como ordenó el Director.
class ChipPlusX extends StatelessWidget {
  final double glow;
  final int amount;

  /// El color del estado final del contador (o null = el canon).
  final Color? color;
  const ChipPlusX(
      {super.key, required this.glow, required this.amount, this.color});

  /// v17.4.0 · EL ESTILO DEL CHIP, CUANTIZADO — el brillo del vuelo es
  /// continuo pero el ojo no distingue diez pasos en 1,1 s: hornear el
  /// TextStyle (con sus tres sombras blur) por escalón evita un
  /// relayout del texto por fotograma y treinta sombras nuevas por
  /// segundo. Mismo resplandor, misma estructura del tour.
  static final Map<String, TextStyle> _chipCache = {};
  TextStyle _estilo() {
    final paso = (glow.clamp(0.0, 1.0) * 10).round() / 10;
    final k = '${color?.hashCode ?? -1}:$paso';
    return _chipCache.putIfAbsent(k, () => _construir(paso));
  }

  TextStyle _construir(double g) {
    final base = color ?? FColors.ember;
    // el triple resplandor, derivado del MISMO color de llegada:
    // sombra honda (el cuerpo), sombra viva (el aura) y el blanco
    // del toque final — la estructura literal del tour.
    final honda = Color.lerp(base, Colors.black, 0.38)!;
    return TextStyle(
      fontFamily: 'BebasNeue',
      fontSize: 28,
      letterSpacing: 1,
      color: Color.lerp(base, Colors.white, 0.18 * g)!,
      shadows: color == null
          ? [
              Shadow(
                  color: const Color(0xE6E0421B)
                      .withValues(alpha: 0.5 + 0.5 * g),
                  blurRadius: 14),
              Shadow(
                  color: FColors.flameAt(0.5)
                      .withValues(alpha: 0.5 + 0.5 * g),
                  blurRadius: 28 + 10 * g),
              Shadow(
                  color: FColors.mist(0.4).withValues(alpha: 0.6 * g),
                  blurRadius: 8),
            ]
          : [
              Shadow(
                  color: honda.withValues(alpha: 0.5 + 0.5 * g),
                  blurRadius: 14),
              Shadow(
                  color: base.withValues(alpha: 0.5 + 0.5 * g),
                  blurRadius: 28 + 10 * g),
              Shadow(
                  color: FColors.mist(0.4).withValues(alpha: 0.6 * g),
                  blurRadius: 8),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Text('+$amount', style: _estilo());
  }
}

/// La escala del chip en vuelo — la literal: 0.9 al despegar, 1.35
/// al fundirse con el número.
double tourEscala(double e) => 0.9 + 0.45 * e.clamp(0.0, 1.0);

/// El glow del chip en vuelo — 0.55 despegando, 1.00 llegando.
double tourGlow(double e) => 0.55 + 0.45 * e.clamp(0.0, 1.0);

/// La transmutación final: el último 12 % del vuelo el chip se
/// desvanece — se FUNDE con el rodillo, no «choca».
double tourFadeChip(double e) => e > 0.88
    ? (1 - Curves.easeIn.transform(((e - 0.88) / 0.12).clamp(0.0, 1.0)))
        .clamp(0.0, 1.0)
    : 1.0;

/// LA BRAZA DE LA ESTELA — nace en la curva, flota hacia arriba y se
/// apaga (750 ms de vida en el master del tour). Literal.
class BrasaTour {
  final Offset pos;
  final double bornT;
  final double driftX;
  final double driftY;
  final double size;
  BrasaTour(this.pos, this.bornT)
      : driftX = (DateTime.now().microsecondsSinceEpoch % 17 - 8) / 8.0,
        driftY = -(0.5 + (DateTime.now().microsecondsSinceEpoch % 13) / 13.0),
        size = 2.2 + (DateTime.now().microsecondsSinceEpoch % 21) / 10.5;
}

/// EL PINTOR DE LUZ — la onda de choque + el aura + las brasas de la
/// estela. SIN scrim: pura luz sobre la casa visible. Literal del
/// tour (antes _LightPainter, privado por overlay).
/// v17.4.0 · EL HORNO DE LAS BRASAS — degradado unitario por escalón
/// de alpha (10 niveles): la estela entera comparte shaders cacheados.
final Map<double, Shader> _hornoBrasas = {};
Shader _brasaShader(double paso) => _hornoBrasas.putIfAbsent(paso, () {
      return RadialGradient(
        center: Alignment.center,
        radius: 0.5,
        colors: [
          const Color(0xFFFFD24A).withValues(alpha: paso),
          FColors.flame.withValues(alpha: paso * 0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.42, 1.0],
      // v17.5.1 · FIX COMPILACIÓN: Rect.fromCircle es factory — no
      // admite const (el shader se crea en runtime, igual da).
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
    });

class LuzImpactoPainter extends CustomPainter {
  /// Centro de la onda de luz (el número del fuego).
  final Offset lightCenter;

  /// Brasas vivas de la estela del chip.
  final List<BrasaTour> embers;

  /// Tiempo maestro 0..1.
  final double t;

  /// Tiempo de la onda: -1 antes del impacto, 0..1 después.
  final double lightT;

  /// Vida de cada brasa de la estela, en fracción del master. El
  /// tour usa 0.24 (su literal: 720 ms de un master de 3000). Las
  /// experiencias con otra línea de tiempo pueden pasar su propia
  /// fracción conservando la MISMA duración real.
  final double vidaBrasa;

  LuzImpactoPainter({
    required this.lightCenter,
    required this.embers,
    required this.t,
    required this.lightT,
    this.vidaBrasa = 0.24,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // ── Brasas de la estela ──
    final vida = vidaBrasa <= 0 ? 0.24 : vidaBrasa;
    for (final e in embers) {
      final age = (t - e.bornT).clamp(0.0, vida);
      final life = age / vida;
      if (life >= 1.0) continue;
      final alpha = (1 - life) * (1 - life) * 0.9;
      final c = Offset(
        e.pos.dx + e.driftX * 10 * life,
        e.pos.dy + e.driftY * 16 * life,
      );
      final r = e.size * (1 - 0.45 * life);
      // v17.4.0 · EL SHADER DE LA BRASA SE CUECE UNA VEZ — crear un
      // RadialGradient+shader POR BRASA POR FOTOGRAMA (~22 vivas al
      // pico) compilaba sombras GPU a 60/s. El degradado vive en un
      // círculo unitario cacheado por escalón de alpha y la geometría
      // viaja con el canvas: mismo resplandor, cero compilación.
      final paso = (alpha * 10).round() / 10;
      final sh = _brasaShader(paso);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      final esc = r * 3.2;
      canvas.scale(esc, esc);
      final p = Paint()..shader = sh;
      canvas.drawOval(
          Rect.fromCircle(center: Offset.zero, radius: 1), p);
      canvas.restore();
    }

    if (lightT < 0) return;

    // ── AURA RADIAL — envoltura suave del clúster fuego+número ──
    if (lightT < 0.85) {
      final auraT = (lightT / 0.85).clamp(0.0, 1.0);
      final intensity = (lightT < 0.15)
          ? Curves.easeOut.transform(lightT / 0.15)
          : (1 -
              Curves.easeIn
                  .transform(((lightT - 0.15) / 0.70).clamp(0.0, 1.0)));
      final auraR = 78 + 32 * auraT;
      final auraAlpha = 0.55 * intensity;
      if (auraAlpha > 0.01) {
        final auraRect = Rect.fromCircle(
          center: lightCenter,
          radius: auraR * 2.4,
        );
        final auraPaint = Paint()
          ..shader = RadialGradient(
            center: Alignment.center,
            radius: 0.5,
            colors: [
              FColors.ember.withValues(alpha: auraAlpha),
              FColors.flame.withValues(alpha: auraAlpha * 0.42),
              FColors.flame.withValues(alpha: auraAlpha * 0.14),
              Colors.transparent,
            ],
            stops: const [0.0, 0.32, 0.62, 1.0],
          ).createShader(auraRect);
        canvas.drawOval(auraRect, auraPaint);
      }
    }

    // ── ONDA DE CHOQUE — anillos expansivos de luz ──
    if (lightT < 0.55) {
      final ft = Curves.easeOutCubic
          .transform((lightT / 0.55).clamp(0.0, 1.0));
      final ringR = 32 + 142 * ft;
      final ringAlpha = (1 - ft) * (1 - ft) * 0.78;
      if (ringAlpha > 0.01) {
        canvas.drawCircle(
          lightCenter,
          ringR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4 * (1 - ft) + 0.7
            ..color = FColors.ember.withValues(alpha: ringAlpha),
        );
        final ft2 = (lightT * 1.6).clamp(0.0, 1.0);
        final ring2 = 28 + 98 * ft2;
        final alpha2 = (1 - ft2) * (1 - ft2) * 0.42;
        if (alpha2 > 0.01) {
          canvas.drawCircle(
            lightCenter,
            ring2,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..color = FColors.flame.withValues(alpha: alpha2),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant LuzImpactoPainter old) =>
      old.t != t || old.lightT != lightT;
}

/// EL RODILLO COMPARTIDO — rueda «desde → hasta» con la curva
/// easeOutQuint del tour (la tragaperras). Lo usan la cosecha (una
/// rodada por impacto) y El Amanecer; el tour lo gobierna su propio
/// master, con la MISMA curva (VueloTourFases + tourRodillo).
class RodilloTour {
  /// Una rodada completa [0..1] con la curva literal.
  static DdpOdometerState estado(int desde, int hasta, double raw) =>
      DdpOdometerState(desde, hasta, tourRodillo(raw));

  static const DdpOdometerState apagado = DdpOdometerState.off();
}
