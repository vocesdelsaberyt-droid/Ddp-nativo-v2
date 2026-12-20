// lib/widgets/mini_flame.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — MINI FLAME: el avatar de la liga.
//
// El avatar de LA LIGA ya no es texto: es la LLAMA del usuario.
// La fila de la liga (30 por piscina) recibe una llama de 18×22 px
// con la firma generativa del username (inclinación, esbeltez,
// altura) y la EVOLUCIÓN del fuego de su semana (brasa tenue →
// llama plena): se VE quién arde a lo grande.
//
// IDENTIDAD (Clear; Cialdini — status visual): Strava vende el
// sufrimiento con el perfil; GitHub con el contribution graph.
// FUEGO vende la disciplina con la llama. Y a diferencia de un
// emoji/monstruo coleccionable (§3.6 — «app para niños», veto),
// la llama es adulta, minimal y única.
//
// RENDIMIENTO: STATIC painter (sin AnimationController). Una lista
// de 30 filas × 1 CustomPaint estático es gratis frente a 30
// animadores en bucle — la liga hace scroll a 60 fps en gama baja.
//
// Lugar: lib/widgets/mini_flame.dart
// ─────────────────────────────────────────────────────────────────────

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/fuego_tokens.dart';

class MiniFlame extends StatelessWidget {
  const MiniFlame({
    super.key,
    required this.username,
    required this.weekFire,
    this.highlight = false,
    this.size = const Size(18, 22),
  });

  /// Username cuya semilla firma la forma (dos usuarios jamás
  /// comparten llama — mismo canon que el Home).
  final String username;

  /// Fuego de la semana (0..∞): mapea la EVOLUCIÓN de la paleta
  /// (brasa tenue → llama plena). Se clampa internamente.
  final int weekFire;

  /// ¿Es el propio usuario? → acento ámbar del producto.
  final bool highlight;

  final Size size;

  /// Semilla estable del username.
  static int seedOf(String username) =>
      username.isEmpty ? 1337 : (username.hashCode.abs() % 9973) + 1;

  @override
  Widget build(BuildContext context) {
    final seed = seedOf(username);
    return CustomPaint(
      size: size,
      painter: _MiniFlamePainter(
        seed: seed,
        evolution: (weekFire / 150.0).clamp(0.15, 1.0),
        highlight: highlight,
      ),
    );
  }
}

class _MiniFlamePainter extends CustomPainter {
  _MiniFlamePainter({
    required this.seed,
    required this.evolution,
    required this.highlight,
  });

  final int seed;
  final double evolution; // 0..1
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Firma de la semilla (corset estrecho — identidad sin caos).
    final lean = (((seed % 23) / 23.0) - 0.5) * 0.30; // ±15 %
    final slim = 0.85 + ((seed ~/ 23) % 15) / 15.0 * 0.30; // 0,85–1,15
    final tall = 0.88 + ((seed ~/ 41) % 11) / 11.0 * 0.24; // 0,88–1,12

    // Paleta por evolución (la misma ESCALA del fuego grande):
    // brasa → ámbar → plena. La liga se lee de un vistazo.
    final Color core;
    final Color body;
    if (highlight) {
      core = const Color(0xFFFFF4D6);
      body = FColors.ember;
    } else if (evolution < 0.33) {
      core = FColors.ink2;
      body = const Color(0xFF5A3820); // brasa tenue
    } else if (evolution < 0.66) {
      core = const Color(0xFFFFE9B0);
      body = const Color(0xFFB2611B); // ámbar
    } else {
      core = const Color(0xFFFFFFFF);
      body = FColors.flame; // llama plena
    }

    final flameH = h * 0.92 * tall;
    final baseW = (w * 0.42) / slim;
    final cx = w / 2;
    final baseY = h * 0.94;

    final tip = Offset(cx + lean * h, baseY - flameH);
    final leftBase = Offset(cx - baseW, baseY);
    final rightBase = Offset(cx + baseW, baseY);

    final path = Path()
      ..moveTo(leftBase.dx, leftBase.dy)
      ..cubicTo(
        cx - baseW * 1.25, baseY - flameH * 0.35,
        cx - baseW * 0.40, baseY - flameH * 0.60,
        tip.dx, tip.dy,
      )
      ..cubicTo(
        cx + baseW * 0.40, baseY - flameH * 0.64,
        cx + baseW * 1.25, baseY - flameH * 0.32,
        rightBase.dx, rightBase.dy,
      )
      ..quadraticBezierTo(cx, baseY + baseW * 0.5, leftBase.dx, leftBase.dy)
      ..close();

    // Cuerpo.
    canvas.drawPath(path, Paint()..color = body);

    // Núcleo interior (70 % del tamaño).
    canvas.save();
    canvas.translate(cx, baseY);
    canvas.scale(0.62, 0.66);
    canvas.translate(-cx, -baseY);
    canvas.drawPath(path, Paint()..color = core);
    canvas.restore();

    // Chispa superior (una sola — escasez estética en 18 px).
    final sparkAlpha = 0.25 + 0.45 * evolution;
    final sparkY = tip.dy - h * 0.10;
    canvas.drawCircle(
      Offset(tip.dx + math.sin(seed) * 1.2, sparkY),
      0.9 + evolution * 0.6,
      Paint()..color = core.withValues(alpha: sparkAlpha),
    );
  }

  @override
  bool shouldRepaint(_MiniFlamePainter old) =>
      old.seed != seed ||
      old.evolution != evolution ||
      old.highlight != highlight;
}
