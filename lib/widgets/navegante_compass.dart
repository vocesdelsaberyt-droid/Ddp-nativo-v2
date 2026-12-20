// lib/widgets/navegante_compass.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v6.9.24 «EL REGRESO DEL NAVEGANTE» — LA BRÚJULA (portada de
// v6.9.23 EL RUMBO, donde vivía como NaveganteCompass).
//
// La rosa de los vientos de la casa: el botón que abre EL NAVEGANTE,
// el navegador blindado. Su lenguaje es el del barco de FUEGO (v6.9.23
// se llamaba EL RUMBO — el navegante y su brújula): una rosa pintada
// a mano (norte ámbar, ticks cardinales), sin iconografía ajena.
//
// Dos vidas:
//   · EL BOTÓN compacto — vive en la fila inferior del home
//     (TELÉFONO · AJUSTES · CÁMARA · NAVEGANTE), mismo canon que sus
//     vecinos (label + háptico sutil + 48 dp de target).
//   · EL SELLO — la rosa sola, para donde la casa la quiera.
// ─────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/navegante_service.dart';
import '../theme/fuego_tokens.dart';

/// La rosa de los vientos, pintada (CustomPainter — el ADN visual de
/// la casa: trazos finos, ámbar sobre tinta).
class NaveganteCompassRose extends StatelessWidget {
  final double size;
  final Color color;

        NaveganteCompassRose({
    super.key,
    this.size = 22,
    Color? color,
  }) : color = color ?? FColors.ink;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CompassRosePainter(color: color),
    );
  }
}

class _CompassRosePainter extends CustomPainter {
  final Color color;
  _CompassRosePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round
      ..color = color;

    // El aro.
    canvas.drawCircle(c, s * 0.42, paint);

    // Los ticks cardinales (N E S O) — el norte, más largo.
    for (var i = 0; i < 4; i++) {
      final angle = i * 3.141592653589793 / 2;
      final isNorth = i == 0;
      final rOut = s * (isNorth ? 0.40 : 0.34);
      final rIn = s * 0.22;
      final dx = (angle * 0) + 1.0; // cos(0) — norte arriba.
      canvas.drawLine(
        Offset(c.dx + (i == 0 ? 0 : (i == 2 ? 0 : (i == 1 ? rOut : -rOut))),
            c.dy + (i == 0 ? -rOut : (i == 2 ? rOut : 0))),
        Offset(c.dx + (i == 0 ? 0 : (i == 2 ? 0 : (i == 1 ? rIn : -rIn))),
            c.dy + (i == 0 ? -rIn : (i == 2 ? rIn : 0))),
        paint,
      );
      // (dx se mantiene para futuras diagonales — el canon de la casa.)
      // ignore: unnecessary_statements
      dx;
    }

    // LA AGUJA — el rumbo: rombo ámbar apuntando al norte.
    final needle = Path()
      ..moveTo(c.dx, c.dy - s * 0.30)
      ..lineTo(c.dx + s * 0.085, c.dy)
      ..lineTo(c.dx, c.dy + s * 0.16)
      ..lineTo(c.dx - s * 0.085, c.dy)
      ..close();
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: 0.85);
    canvas.drawPath(needle, fill);
  }

  @override
  bool shouldRepaint(covariant _CompassRosePainter old) =>
      old.color != color;
}

/// El botón de la brújula — abre el Navegante.
class NaveganteCompass extends StatelessWidget {
  final String label;
  const NaveganteCompass({super.key, this.label = 'Navegante'});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        NaveganteService.openNavegante();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 48,
            height: 26,
            child: Center(
              child: NaveganteCompassRose(size: 22, color: FColors.ink),
            ),
          ),
          Text(
            label.toUpperCase(),
            style:       TextStyle(
              fontSize: 9,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w400,
              color: FColors.ink2,
            ),
          ),
        ],
      ),
    );
  }
}
