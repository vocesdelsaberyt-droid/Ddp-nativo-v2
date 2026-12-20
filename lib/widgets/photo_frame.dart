// lib/widgets/photo_frame.dart
// ═══════════════════════════════════════════════════════════════════
// v8.0.0 «LA CASA ENTERA» — LOS MARCOS DE LA .88 (CSS .fx-*).
//
// El Director forjó once moldes + la Polaroid para la foto del
// ancla. Cada marco es TRES capas en el canon:
//   1. EL RECUADRO — transformaciones del lienzo (rotaciones leves).
//   2. LA TINTA    — filtros de imagen (grayscale · contrast ·
//                    brightness · sepia) traducidos a ColorFilter.
//   3. EL TIEMPO   — las capas ::before/::after (granos, rayos,
//                    perforaciones, etiquetas) dibujadas a mano en
//                    CustomPainter con semillas fijas: mismas
//                    texturas en cada apertura, como el SVG original.
//
// Fidelidad declarada: los filtros son EXACTOS (mismos coeficientes
// CSS→matriz); las texturas procedurales replican el CARÁCTER del
// feTurbulence original (grano cálido, rayos diagonales, perforado
// limpio). Donde el SVG era irrepetible, se pinta su espíritu con
// la misma paleta y densidad.
// ═══════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/visual_prefs_service.dart';
import '../theme/fuego_tokens.dart';

/// Los filtros de imagen del canon (CSS filter → matriz).
/// out = contrast*(in−128)+128 · brightness multiplica · sepia mezcla.
List<ColorFilter> frameFilters(FFrame f) {
  switch (f) {
    case FFrame.vieja:
      return [
        _grayscale,
        _filter(contrast: .78, brightness: 1.04),
      ];
    case FFrame.agrietado:
      return [
        _grayscale,
        _filter(contrast: .95, brightness: .87, sepia: .10),
      ];
    case FFrame.ceniza:
      return [
        _grayscale,
        _filter(brightness: .70, contrast: .92),
      ];
    case FFrame.expediente:
      return [
        _grayscale,
        _filter(contrast: 1.12, brightness: .92),
      ];
    case FFrame.redondeadas:
    case FFrame.sello:
      return [
        _grayscale,
        _filter(contrast: .90, brightness: .94, sepia: .14),
      ];
    case FFrame.pelicula:
      return [
        _grayscale,
        _filter(contrast: 1.06, brightness: .86, sepia: .05),
      ];
    case FFrame.craquelado:
      return [
        _grayscale,
        _filter(contrast: .95, brightness: .88, sepia: .28),
      ];
    case FFrame.halftone:
      return [
        _grayscale,
        _filter(contrast: 1.32, brightness: 1.0),
      ];
    case FFrame.vineta:
      return [
        _grayscale,
        _filter(contrast: 1.05, brightness: .96),
      ];
    case FFrame.polaroid:
    case FFrame.ninguna:
      return [_grayscale];
  }
}

/// Grayscale canónico (luminancia ITU-R BT.601).
const ColorFilter _grayscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0,      0,      0,      1, 0,
]);

ColorFilter _filter({double contrast = 1, double brightness = 1, double sepia = 0}) {
  // Composición por canal: sepia → contraste → brillo.
  // Sepia CSS (W3C): [.393,.769,.189 · .349,.686,.168 · .272,.534,.131]
  final s = sepia;
  final i = 1 - s;
  final rows = <List<double>>[
    [i + .393 * s, .769 * s, .189 * s],
    [.349 * s, i + .686 * s, .168 * s],
    [.272 * s, .534 * s, i + .131 * s],
  ];
  final m = List<double>.filled(20, 0);
  for (var r = 0; r < 3; r++) {
    for (var c = 0; c < 3; c++) {
      m[r * 5 + c] = rows[r][c] * contrast;
    }
    m[r * 5 + 3] = 0;
    m[r * 5 + 4] = 128 * (1 - contrast); // contraste alrededor del medio
  }
  for (var r = 0; r < 3; r++) {
    for (var c = 0; c < 5; c++) {
      m[r * 5 + c] *= brightness;
    }
  }
  return ColorFilter.matrix(m);
}

/// El marco completo: envuelve la foto [child] en su molde.
class PhotoFrame extends StatelessWidget {
  final FFrame frame;
  final Widget child;
  final double? width;
  final double? height;

  const PhotoFrame({
    super.key,
    required this.frame,
    required this.child,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (frame == FFrame.ninguna) {
      return SizedBox(width: width, height: height, child: child);
    }
    // LA POLAROID: el único marco con MAT alrededor de la foto.
    if (frame == FFrame.polaroid) {
      return Transform.rotate(
        angle: -0.35 * math.pi / 180,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFAF7F0), Color(0xFFF3EFE5), Color(0xFFEFEAE0)],
              stops: [0, 0.62, 1],
            ),
            boxShadow: [
              BoxShadow(color: FColors.scrim(0.55), blurRadius: 34, offset: Offset(0, 16)),
              BoxShadow(color: FColors.scrim(0.38), blurRadius: 9, offset: Offset(0, 3)),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final dx = c.maxWidth * 0.075, dy = c.maxHeight * 0.05;
              return Padding(
                // inset: 5% 7.5% 22% — la foto vive arriba, el vacío abajo.
                padding: EdgeInsets.fromLTRB(dx, dy, dx, c.maxHeight * 0.22),
                child: _Filters(frame: frame, child: child),
              );
            },
          ),
        ),
      );
    }
    // EL SELLO: papel troquelado alrededor (inset −7px).
    if (frame == FFrame.sello) {
      return Transform.rotate(
        angle: -0.85 * math.pi / 180,
        child: Stack(children: [
          Padding(
            padding: const EdgeInsets.all(7),
            child: _Filters(frame: frame, child: child),
          ),
        ]),
      );
    }
    // LA PELÍCULA: la tira negra con perforaciones a los lados.
    if (frame == FFrame.pelicula) {
      return Stack(children: [
        _Filters(frame: frame, child: child),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _FilmPainter()),
          ),
        ),
      ]);
    }
    // LA VIEJA: rotación leve del recuerdo.
    if (frame == FFrame.vieja) {
      return Transform.rotate(
        angle: -0.7 * math.pi / 180,
        child: Transform.scale(
          scale: 1.016,
          child: _Overlays(frame: frame, child: _Filters(frame: frame, child: child)),
        ),
      );
    }
    // El resto: filtros + capa(s) pintadas encima.
    return _Overlays(
      frame: frame,
      child: _Filters(frame: frame, child: child),
    );
  }
}

/// La tinta: aplica la cadena de filtros del marco.
class _Filters extends StatelessWidget {
  final FFrame frame;
  final Widget child;
  const _Filters({required this.frame, required this.child});

  @override
  Widget build(BuildContext context) {
    var out = child;
    for (final f in frameFilters(frame).reversed) {
      out = ColorFiltered(colorFilter: f, child: out);
    }
    return out;
  }
}

/// El tiempo: las capas ::before/::after del canon.
class _Overlays extends StatelessWidget {
  final FFrame frame;
  final Widget child;
  const _Overlays({required this.frame, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(child: child),
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(painter: _FrameOverlayPainter(frame)),
        ),
      ),
    ]);
  }
}

/// El pintor del tiempo — un caso por marco.
class _FrameOverlayPainter extends CustomPainter {
  final FFrame frame;
  _FrameOverlayPainter(this.frame);

  @override
  void paint(Canvas canvas, Size size) {
    switch (frame) {
      case FFrame.vieja:
        _vieja(canvas, size);
      case FFrame.agrietado:
        _agrietado(canvas, size);
      case FFrame.ceniza:
        _ceniza(canvas, size);
      case FFrame.expediente:
        _expediente(canvas, size);
      case FFrame.craquelado:
        _craquelado(canvas, size);
      case FFrame.halftone:
        _halftone(canvas, size);
      case FFrame.vineta:
        _vineta(canvas, size);
      case FFrame.redondeadas:
        _redondeadas(canvas, size);
      default:
        break;
    }
  }

  // ── LA VIEJA ── grano cálido + virado + rayos + viñeta suave.
  void _vieja(Canvas canvas, Size size) {
    // Virado cálido: tinte marrón-oro en overlay.
    final tint = Paint()
      ..color = const Color(0x8C6B4D29).withValues(alpha: 0.55)
      ..blendMode = BlendMode.overlay;
    canvas.drawRect(Offset.zero & size, tint);
    // Gradiente de edad (178deg, #8c6e3c24 → #e2ba6e80).
    final age = Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-0.98, 0.21),
        end: Alignment(0.98, -0.21),
        colors: [Color(0x248C6E3C), Color(0x80E2BA6E)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, age);
    // Esquina de sombra cálida (radial en 88% 92%).
    final corner = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.76, 0.84),
        radius: 1.4,
        colors: [Colors.black.withValues(alpha: 0.28), Colors.transparent],
        stops: const [0.0, 0.52],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, corner);
    // Grano: puntos blancos al 10% (la matriz α=0.16 del SVG).
    final rng = math.Random(7);
    final grain = Paint()..color = Colors.white.withValues(alpha: 0.10);
    for (var i = 0; i < 340; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        0.5 + rng.nextDouble() * 0.7,
        grain,
      );
    }
    // Rayos: 3 diagonales finas + destellos.
    final scratch = Paint()
      ..color = const Color(0x6BFFF2D8)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    _line(canvas, scratch, size, 0.16, 0.04, 0.19, 0.44);
    _line(canvas, scratch, size, 0.74, 0.10, 0.71, 0.49);
    _line(canvas, scratch, size, 0.43, 0.82, 0.47, 0.97);
    final dot = Paint()..color = const Color(0x47FFF2D8);
    final rng2 = math.Random(3);
    for (var i = 0; i < 9; i++) {
      canvas.drawCircle(
        Offset(rng2.nextDouble() * size.width, rng2.nextDouble() * size.height),
        0.9 + rng2.nextDouble() * 1.6,
        dot,
      );
    }
  }

  // ── LA AGRIETADA ── borde interior + vetas oscuras.
  void _agrietado(Canvas canvas, Size size) {
    const inset = 7.0;
    final r = Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2);
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = const Color(0x42E7E3D8),
    );
    canvas.drawRect(
      r.inflate(2),
      Paint()
        ..color = FColors.scrim(0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.inner, 7),
    );
    // Vetas: la red de fisuras del SVG (trazos largos + ramas).
    final crack = Paint()
      ..color = const Color(0xA8101010)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final hi = Paint()
      ..color = const Color(0x24FFF4DC)
      ..strokeWidth = 0.45
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    _path(canvas, crack, size, [
      (0.00, 0.15), (0.08, 0.19), (0.15, 0.17), (0.22, 0.24),
    ]);
    _path(canvas, crack, size, [(0.15, 0.17), (0.19, 0.10), (0.25, 0.06)]);
    _path(canvas, crack, size, [(0.22, 0.24), (0.21, 0.33), (0.28, 0.41)]);
    _path(canvas, crack, size, [(0.22, 0.24), (0.31, 0.21), (0.39, 0.25)]);
    _path(canvas, crack, size, [
      (0.95, 0.97), (0.84, 0.89), (0.78, 0.91), (0.71, 0.86),
    ]);
    _path(canvas, crack, size, [(0.84, 0.89), (0.86, 0.79), (0.82, 0.72)]);
    _path(canvas, crack, size, [(0.78, 0.91), (0.70, 0.92), (0.65, 0.87)]);
    _path(canvas, hi, size, [(0.00, 0.146), (0.078, 0.188), (0.147, 0.167)]);
    _path(canvas, hi, size, [(0.947, 0.963), (0.838, 0.883)]);
  }

  // ── LA CENIZA ── velo azul-gris + sombra interior profunda.
  void _ceniza(Canvas canvas, Size size) {
    final veil = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.24),
        radius: 1.35,
        colors: [
          const Color(0x2E0E1320),
          const Color(0x800A0E16),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, veil);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = const Color(0x9E06080C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.inner, 24),
    );
  }

  // ── EL EXPEDIENTE ── esquinas de archivo + la etiqueta.
  void _expediente(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xB3EDEDED)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.square;
    const c = 14.0, i = 8.0;
    final w = size.width, h = size.height;
    // 4 esquinas (14px de brazo, 1px de grosor).
    _corner(canvas, p, Offset(i, i), c, 1, -1);
    _corner(canvas, p, Offset(w - i, i), c, -1, -1);
    _corner(canvas, p, Offset(i, h - i), c, 1, 1);
    _corner(canvas, p, Offset(w - i, h - i), c, -1, 1);
    // La etiqueta: EXP-013 · DOPAMINE DETOX (JetBrainsMono 7px).
    final tp = TextPainter(
      text: const TextSpan(
        text: 'EXP-013 · DOPAMINE DETOX',
        style: TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: 7,
          fontWeight: FontWeight.w500,
          color: Color(0x9EEDEDED),
          letterSpacing: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(15, 13));
  }

  // ── LA CRAQUELADA ── barniz cálido + red de cuarteo.
  void _craquelado(Canvas canvas, Size size) {
    final glaze = Paint()
      ..shader = const LinearGradient(
        begin: Alignment(-0.6, -0.8),
        end: Alignment(0.6, 0.9),
        colors: [
          Color(0x17FFECB4),
          Colors.transparent,
        ],
        stops: [0, 0.42],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glaze);
    final rim = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1.3,
        colors: [Colors.transparent, const Color(0x38100A04)],
        stops: const [0.55, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, rim);
    // Cuarteo: celdas poligonales oscuras (la convolución del SVG).
    final rng = math.Random(23);
    final crack = Paint()
      ..color = const Color(0x99131007)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 26; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final len = 14 + rng.nextDouble() * 34;
      var px = x, py = y, ang = rng.nextDouble() * 2 * math.pi;
      final path = Path()..moveTo(px, py);
      for (var s = 0; s < 4; s++) {
        ang += (rng.nextDouble() - 0.5) * 1.1;
        px += math.cos(ang) * len / 4;
        py += math.sin(ang) * len / 4;
        path.lineTo(px, py);
      }
      canvas.drawPath(path, crack);
    }
  }

  // ── EL ROTOGRABADO ── trama de puntos a 45°.
  void _halftone(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(math.pi / 4);
    canvas.scale(1.5);
    canvas.translate(-size.width / 2, -size.height / 2);
    final big = Paint()..color = const Color(0x9E080806);
    final small = Paint()..color = const Color(0x4D080806);
    const stepA = 4.6, stepB = 7.4;
    for (var x = -size.width; x < size.width * 2; x += stepA) {
      for (var y = -size.height; y < size.height * 2; y += stepA) {
        canvas.drawCircle(Offset(x, y), 1.04, big);
      }
    }
    for (var x = -size.width + 2.4; x < size.width * 2; x += stepB) {
      for (var y = -size.height + 3.2; y < size.height * 2; y += stepB) {
        canvas.drawCircle(Offset(x, y), 0.70, small);
      }
    }
    canvas.restore();
    // Papel: velo cálido sutil.
    final paper = Paint()..color = const Color(0x1FE9E2D0);
    canvas.drawRect(Offset.zero & size, paper);
  }

  // ── LA VIÑETA ── el ojo va al centro.
  void _vineta(Canvas canvas, Size size) {
    final v = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.12),
        radius: 1.25,
        colors: [
          Colors.transparent,
          FColors.scrim(0.3),
          FColors.scrim(0.58),
        ],
        stops: const [0.50, 0.76, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, v);
    final band = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [FColors.scrim(0.14), Colors.transparent, FColors.scrim(0.2)],
        stops: [0.0, 0.14, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, band);
  }

  // ── LAS REDONDEADAS ── el óvalo del negativo: sombra al ras.
  void _redondeadas(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x38EDEDED)
      ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 1);
    final rect = Offset.zero & size;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), paint);
  }

  void _line(Canvas c, Paint p, Size s, double x1, double y1, double x2, double y2) {
    c.drawLine(Offset(x1 * s.width, y1 * s.height), Offset(x2 * s.width, y2 * s.height), p);
  }

  void _path(Canvas c, Paint p, Size s, List<(double, double)> pts) {
    if (pts.isEmpty) return;
    final path = Path()..moveTo(pts[0].$1 * s.width, pts[0].$2 * s.height);
    for (final pt in pts.skip(1)) {
      path.lineTo(pt.$1 * s.width, pt.$2 * s.height);
    }
    c.drawPath(path, p);
  }

  void _corner(Canvas c, Paint p, Offset o, double arm, double dx, double dy) {
    c.drawLine(o, Offset(o.dx + arm * dx, o.dy), p);
    c.drawLine(o, Offset(o.dx, o.dy + arm * dy), p);
  }

  @override
  bool shouldRepaint(_FrameOverlayPainter old) => old.frame != frame;
}

/// LA PELÍCULA — la tira de 35 mm.
class _FilmPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const hole = Size(7, 8);
    const stripW = 14.0;
    final dark = Paint()..color = const Color(0xF2050504);
    // Tiras laterales.
    canvas.drawRect(Rect.fromLTWH(0, 0, stripW, size.height), dark);
    canvas.drawRect(Rect.fromLTWH(size.width - stripW, 0, stripW, size.height), dark);
    // Perforaciones (rectángulos redondeados, el fondo de la casa).
    final holePaint = Paint()..color = const Color(0xFF0B0B0B);
    for (var y = 6.0; y < size.height - hole.height; y += hole.height + 8) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset(3.5, y) & hole, const Radius.circular(1.2)),
        holePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset(size.width - stripW + 3.5, y) & hole, const Radius.circular(1.2)),
        holePaint,
      );
    }
    // El borde interior de la foto.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = const Color(0x24D8C89A),
    );
    // La etiqueta: K-07 · 35 MM (junto al borde inferior).
    final tp = TextPainter(
      text: const TextSpan(
        text: 'K-07 · 35 MM',
        style: TextStyle(
          fontFamily: 'JetBrainsMono',
          fontSize: 6,
          fontWeight: FontWeight.w500,
          color: Color(0xB3D8C89A),
          letterSpacing: 1.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(size.width - tp.width - 8, size.height - tp.height + 1));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
