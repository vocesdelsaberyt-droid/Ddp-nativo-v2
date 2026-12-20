// lib/liga/arte_canon.dart
// ═══════════════════════════════════════════════════════════════════
// v13.19 «EL ESTILO NATIVO» — EL ARTE DEL CANON, HORNEADO.
//
// Las coronas, la moneda, los sigilos y los checks viven como PNGs
// renderizados desde los SVG EXACTOS del canon (con su drop-shadow
// horneado dentro, a 4×). Cada PNG trae 12px de margen alrededor
// para que la sombra respire: este widget pinta la caja completa
// (arte + margen) centrada donde el arte debe vivir.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/widgets.dart';

class ArteCanon extends StatelessWidget {
  const ArteCanon({
    super.key,
    required this.nombre,
    required this.w,
    required this.h,
    this.opacidad = 1,
    this.escala = 1,
  });

  /// El nombre del asset (assets/arte/<nombre>.png).
  final String nombre;

  /// La talla NOMINAL del arte (sin el margen de sombra).
  final double w;
  final double h;

  final double opacidad;
  final double escala;

  /// El margen horneado en cada PNG (12px de mapa, a 1×).
  static const double margen = 12;

  @override
  Widget build(BuildContext context) {
    final cw = (w + 2 * margen) * escala;
    final ch = (h + 2 * margen) * escala;
    return SizedBox(
      width: cw,
      height: ch,
      child: Opacity(
        opacity: opacidad,
        child: Image.asset(
          'assets/arte/$nombre.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
