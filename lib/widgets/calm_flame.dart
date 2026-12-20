// lib/widgets/calm_flame.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — LA LLAMA RITUAL.
//
// La llama de las CEREMONIAS (cierre de guardia, ascenso de rango,
// semana en el fuego). No es la llama de batalla del Home
// (FireIndicator): es su hermana contemplativa.
//
// DISEÑO (motion canon §4 de INVESTIGACION-ESTETICA-NEURO-V2):
//   • RESPIRA: oscilación de amplitud ±4 % con periodo de 3,2 s —
//     el ritmo de respiración lenta guiada (la que usa el peaje).
//     La ceremonia se VIVE calmada: el pico emocional no necesita
//     prisa, necesita presencia.
//   • CRECE Y SE ASENTA: al nacer escala 0.85→1.0 con easeOutCubic
//     (400 ms) — la llama «llega» y encuentra su sitio.
//   • SEMILLA GENERATIVA: la forma ondula con una firma única por
//     usuario (misma semilla que el FireIndicator del Home → ES su
//     llama, en versión ritual).
//   • BRASAS PEREZOSAS: 5-9 chispas que ascienden despacio y se
//     apagan arriba. Nada de tormentas: escasez estética §3.6.
//
// Rendimiento: 1 AnimationController + 1 CustomPainter. Sin shaders,
// sin librerías, 60 fps garantizados en gama baja.
//
// Lugar: lib/widgets/calm_flame.dart
// ─────────────────────────────────────────────────────────────────────

import 'dart:math' as math;
import 'package:flutter/material.dart';

class CalmFlame extends StatefulWidget {
  const CalmFlame({
    super.key,
    required this.size,
    required this.crownColor,
    required this.midColor,
    required this.coreColor,
    required this.emberColor,
    this.seed = 1337,
    this.growIn = true,
    this.intensity = 1.0, // 0..1 — escala visual de la llama
  });

  /// Tamaño lógico del lienzo (cuadrado).
  final double size;

  /// Paleta de la llama (tier del usuario — la misma del Home).
  final Color crownColor;
  final Color midColor;
  final Color coreColor;
  final Color emberColor;

  /// Semilla generativa (fire.effectiveFlameSeed).
  final int seed;

  /// ¿Animación de nacimiento (crece y se asienta)?
  final bool growIn;

  /// Escala de la llama (0.6 = tímida, 1.0 = plena).
  final double intensity;

  @override
  State<CalmFlame> createState() => _CalmFlameState();
}

class _CalmFlameState extends State<CalmFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath;
  final math.Random _rng = math.Random(11);

  // Parámetros generativos por semilla (firma única de la llama).
  late final double _wobbleFreq;
  late final double _wobbleAmp;
  late final double _heightJitter;
  late final double _lean;

  // Brasas perezosas.
  final List<_LazyEmber> _embers = [];

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    // Firma de la llama a partir de la semilla: determinista y única.
    final s = widget.seed.abs();
    _wobbleFreq = 0.7 + ((s % 100) / 100.0) * 0.6; // 0.7–1.3
    _wobbleAmp = 0.03 + ((s ~/ 100) % 60) / 1000.0; // 0.03–0.09
    _heightJitter = 0.94 + ((s ~/ 7) % 12) / 100.0; // 0.94–1.06
    _lean = (((s ~/ 13) % 100) / 100.0 - 0.5) * 0.12; // ±6 %

    final emberCount = 5 + (s % 5);
    for (var i = 0; i < emberCount; i++) {
      _embers.add(_LazyEmber(_rng));
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _breath,
      builder: (context, _) {
        final t = _breath.value;
        // Respiración: 0→1→0 con easing suave (seno).
        final breathe = 0.5 - 0.5 * math.cos(t * 2 * math.pi);

        // Nacimiento: easeOutCubic de 400 ms desde el primer frame.
        final grow = widget.growIn
            ? Curves.easeOutCubic
                .transform((t * 3.2).clamp(0.0, 1.0)) // ~0.4 ciclos
            : 1.0;

        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _CalmFlamePainter(
            phase: t * 2 * math.pi,
            breathe: breathe,
            grow: 0.85 + 0.15 * grow,
            wobbleFreq: _wobbleFreq,
            wobbleAmp: _wobbleAmp,
            heightJitter: _heightJitter,
            lean: _lean,
            intensity: widget.intensity,
            crown: widget.crownColor,
            mid: widget.midColor,
            core: widget.coreColor,
            embers: _embers
                .map((e) => e.offset(t))
                .toList(growable: false),
            emberColor: widget.emberColor,
          ),
        );
      },
    );
  }
}

/// Brasas que ascienden perezosamente y mueren arriba.
class _LazyEmber {
  _LazyEmber(math.Random rng)
      : _x = 0.30 + rng.nextDouble() * 0.40, // franja central
        _speed = 0.05 + rng.nextDouble() * 0.04, // lento
        _phase = rng.nextDouble(),
        _size = 1.2 + rng.nextDouble() * 1.8;

  final double _x;
  final double _speed;
  final double _phase;
  final double _size;

  /// Posición (x, y) normalizada y opacidad en el instante t (0..1).
  _EmberPoint offset(double t) {
    final life = (t * _speed + _phase) % 1.0;
    final y = 0.62 - life * 0.55; // asciende desde la base
    final sway = math.sin((t + _phase) * 2 * math.pi) * 0.02;
    return _EmberPoint(_x + sway, y, (1 - life) * 0.5, _size);
  }
}

class _EmberPoint {
  const _EmberPoint(this.x, this.y, this.opacity, this.size);
  final double x;
  final double y;
  final double opacity;
  final double size;
}

/// El pintor: llama de 3 capas con silueta Bézier ondulante.
class _CalmFlamePainter extends CustomPainter {
  _CalmFlamePainter({
    required this.phase,
    required this.breathe,
    required this.grow,
    required this.wobbleFreq,
    required this.wobbleAmp,
    required this.heightJitter,
    required this.lean,
    required this.intensity,
    required this.crown,
    required this.mid,
    required this.core,
    required this.embers,
    required this.emberColor,
  });

  final double phase;
  final double breathe; // 0..1
  final double grow; // 0.85..1
  final double wobbleFreq;
  final double wobbleAmp;
  final double heightJitter;
  final double lean;
  final double intensity;
  final Color crown;
  final Color mid;
  final Color core;
  final List<_EmberPoint> embers;
  final Color emberColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final scale = grow * (0.90 + 0.10 * intensity);

    // Altura de la llama: respira ±4 %.
    final flameH = h * 0.72 * heightJitter * scale *
        (1 + (breathe - 0.5) * 0.08);
    final baseW = w * 0.46 * scale * (1 + (breathe - 0.5) * 0.05);

    // Ondulación lateral con firma de la semilla.
    final wob = math.sin(phase * wobbleFreq) * wobbleAmp;

    // Halo suave (resplandor de la llama — un solo blur barato).
    final haloPaint = Paint()
      ..color = crown.withValues(alpha: 0.05 + 0.04 * breathe)
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, w * 0.16);
    canvas.drawCircle(Offset(cx, h * 0.52), w * 0.42, haloPaint);

    // Capa 1 — corona (la más externa y tenue).
    _drawFlameLayer(
      canvas,
      cx: cx,
      baseY: h * 0.86,
      flameH: flameH,
      baseW: baseW * 1.0,
      lean: lean * 1.0 + wob * 0.6,
      color: crown.withValues(alpha: 0.34 + 0.10 * breathe),
    );

    // Capa 2 — cuerpo medio.
    _drawFlameLayer(
      canvas,
      cx: cx,
      baseY: h * 0.88,
      flameH: flameH * 0.78,
      baseW: baseW * 0.68,
      lean: lean * 0.7 + wob * 0.4,
      color: mid.withValues(alpha: 0.55 + 0.10 * breathe),
    );

    // Capa 3 — núcleo (lo más vivo).
    _drawFlameLayer(
      canvas,
      cx: cx,
      baseY: h * 0.90,
      flameH: flameH * 0.5,
      baseW: baseW * 0.38,
      lean: lean * 0.4 + wob * 0.25,
      color: core.withValues(alpha: 0.88),
    );

    // Brasas perezosas.
    final emberPaint = Paint() .. style = PaintingStyle.fill;
    for (final e in embers) {
      if (e.opacity <= 0.02) continue;
      emberPaint.color =
          emberColor.withValues(alpha: e.opacity * 0.7);
      canvas.drawCircle(
        Offset(cx + (e.x - 0.5) * w * 0.8, e.y * h),
        e.size * (w / 120),
        emberPaint,
      );
    }
  }

  /// Silueta de llama: 2 Bézier laterales + punta.
  void _drawFlameLayer(
    Canvas canvas, {
    required double cx,
    required double baseY,
    required double flameH,
    required double baseW,
    required double lean,
    required Color color,
  }) {
    final tip = Offset(cx + lean * baseY, baseY - flameH);
    final leftBase = Offset(cx - baseW, baseY);
    final rightBase = Offset(cx + baseW, baseY);

    // Control points: barriga ancha abajo, cuello fino arriba.
    final leftCtrl1 = Offset(cx - baseW * 1.18, baseY - flameH * 0.34);
    final leftCtrl2 = Offset(cx - baseW * 0.34, baseY - flameH * 0.62);
    final rightCtrl1 = Offset(cx + baseW * 0.34, baseY - flameH * 0.66);
    final rightCtrl2 = Offset(cx + baseW * 1.18, baseY - flameH * 0.30);

    final path = Path()
      ..moveTo(leftBase.dx, leftBase.dy)
      ..cubicTo(
        leftCtrl1.dx, leftCtrl1.dy,
        leftCtrl2.dx, leftCtrl2.dy,
        tip.dx, tip.dy,
      )
      ..cubicTo(
        rightCtrl1.dx, rightCtrl1.dy,
        rightCtrl2.dx, rightCtrl2.dy,
        rightBase.dx, rightBase.dy,
      )
      ..quadraticBezierTo(cx, baseY + baseW * 0.35, leftBase.dx, leftBase.dy)
      ..close();

    // Máscara de desenfoque suave: la llama contemplativa no tiene
    // filos duros (a diferencia de la llama de batalla del Home).
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..maskFilter =
            MaskFilter.blur(BlurStyle.normal, baseW * 0.10),
    );
  }

  @override
  bool shouldRepaint(_CalmFlamePainter old) =>
      old.phase != phase ||
      old.breathe != breathe ||
      old.crown != crown ||
      old.mid != mid ||
      old.core != core ||
      old.intensity != intensity;
}
