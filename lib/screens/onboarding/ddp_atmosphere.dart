// lib/screens/onboarding/ddp_atmosphere.dart
// ─────────────────────────────────────────────────────────────────
// DDP v6.8.2 — LA ATMÓSFERA del prototipo (ddp-pro-16.html).
//
// El fondo del prototipo NO es un #0B0B0B plano: el elemento .phone
// pinta 4 gradientes radiales apilados y .phone::after añade sheen +
// GRANO DE PELÍCULA. Esa es la «esencia premium» que faltaba en el
// port — la iluminación ambiental ligeramente naranja de «Usted ya
// lo sabe.» y de todas las pantallas del bautismo:
//
//   1. GLOW NARANJA SUPERIOR — ellipse 160%×100% at 50% -20%:
//      rgba(255,138,31,.16) → (.06) @25% → transparente @55%.
//      La «luz práctica» de un fuego fuera de encuadro: da calor y
//      profundidad, ancla toda la interfaz a la identidad FUEGO.
//   2. GLOW CÁLIDO SECUNDARIO — ellipse 80%×40% at 50% 6%:
//      rgba(255,181,61,.08) → transparente @60%.
//   3. BASE RADIAL OSCURA — ellipse 100%×70% al centro:
//      #101010 → #0a0a0a @70% → #070707 al borde (lift central).
//   4. SHEEN BLANCO SUPERIOR — rgba(255,255,255,.04) → 0 @65%
//      (de .phone::after, blend screen).
//   5. GRANO DE PELÍCULA — ruido blanco fractal al 2.2% en tile
//      200×200 repetido, blend screen, opacidad .85. Mata el banding
//      de los degradados oscuros en OLED y da textura física.
//
// Nota de diseño: en el CSS original, .phone::after usa
// mix-blend-mode:screen — con screen, los píxeles negros (las
// viñetas laterales) son matemáticamente invisibles (screen(x,0)=x).
// Las capas efectivas son sheen + grano; se replica exactamente eso.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';

/// Fondo atmosférico del onboarding DDP — envuelve el contenido de
/// cada pantalla del bautismo (Bienvenida, Coronación, Ceremonia,
/// Enemigo, Pacto).
class DdpAtmosphere extends StatelessWidget {
  final Widget child;
  const DdpAtmosphere({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration:       BoxDecoration(color: DdpColors.bg),
      child: Stack(
        children: [
          const Positioned.fill(
            child: RepaintBoundary(child: _AtmospherePaint()),
          ),
          child,
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// PINTOR — gradientes elípticos (transform + radial unitario)
// ═════════════════════════════════════════════════════════════════════

class _AtmospherePaint extends StatefulWidget {
  const _AtmospherePaint();

  @override
  State<_AtmospherePaint> createState() => _AtmospherePaintState();
}

class _AtmospherePaintState extends State<_AtmospherePaint> {
  ui.Image? _grain;

  @override
  void initState() {
    super.initState();
    _loadGrain();
  }

  Future<void> _loadGrain() async {
    final img = await DdpGrainTile.load();
    if (mounted) setState(() => _grain = img);
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AtmospherePainter(grain: _grain),
      size: Size.infinite,
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  final ui.Image? grain;
  _AtmospherePainter({required this.grain});

  /// Gradiente radial ELÍPTICO: traslada al centro, escala (rx, ry) y
  /// pinta un radial unitario — los stops mapean al radio elíptico,
  /// como radial-gradient(ellipse …) en CSS.
  void _ellipse(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double rx,
    required double ry,
    required List<Color> colors,
    required List<double> stops,
  }) {
    canvas.save();
    canvas.translate(size.width * center.dx, size.height * center.dy);
    canvas.scale(size.width * rx, size.height * ry);
    final paint = Paint()
      ..shader = ui.Gradient.radial(Offset.zero, 1.0, colors, stops);
    // Rect 3× mayor que el radio: más allá del 100% el último color
    // continua (como en CSS) y cubre todo el lienzo.
    canvas.drawRect(const Rect.fromLTWH(-3, -3, 6, 6), paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // ORDEN = como CSS background (primera capa = la más superior):
    // la base oscura va PRIMERO al fondo; los glows naranjas ENCIMA.
    // (Bug v6.8.1: se pintaba la base al final y sepultaba los glows.)

    // 1. Base radial oscura — lift central (#101010 → #070707).
    _ellipse(
      canvas,
      size,
      center: const Offset(0.5, 0.5),
      rx: 1.0,
      ry: 0.7,
      colors: const [
        Color(0xFF101010),
        Color(0xFF0A0A0A),
        Color(0xFF070707),
      ],
      stops: const [0.0, 0.70, 1.0],
    );

    // 2. Glow naranja superior (la luz del fuego fuera de encuadro).
    _ellipse(
      canvas,
      size,
      center: const Offset(0.5, -0.2),
      rx: 1.6,
      ry: 1.0,
      colors: [
        FColors.flameAt(0.16), // .16
        FColors.flameAt(0.06), // .06
        FColors.flameAt(0.0),
      ],
      stops: const [0.0, 0.25, 0.55],
    );

    // 3. Glow cálido secundario.
    _ellipse(
      canvas,
      size,
      center: const Offset(0.5, 0.06),
      rx: 0.8,
      ry: 0.4,
      colors: [
        FColors.emberAt(0.08), // .08
        FColors.emberAt(0.0),
      ],
      stops: const [0.0, 0.60],
    );

    // 4. Sheen blanco superior (screen — aclara sutilmente).
    _ellipse(
      canvas,
      size,
      center: const Offset(0.5, 0.0),
      rx: 0.8,
      ry: 0.3,
      colors: [
        FColors.mist(0.04), // .04
        Colors.transparent,
      ],
      stops: const [0.0, 0.65],
    );

    // 5. Grano de película — tile de ruido blanco, screen, 85%.
    final g = grain;
    if (g != null) {
      final paint = Paint()
        ..shader = ui.ImageShader(
          g,
          ui.TileMode.repeated,
          ui.TileMode.repeated,
          Matrix4.identity().storage,
        )
        ..blendMode = BlendMode.screen
        ..color = FColors.mist(0.85); // opacidad .85
      canvas.drawRect(Offset.zero & size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter old) =>
      old.grain != grain;
}

// ═════════════════════════════════════════════════════════════════════
// TILE DE GRANO — 200×200 px blancos con alpha fractal ~2.2%
// (equivalente al feTurbulence del SVG del prototipo), cacheado.
// ═════════════════════════════════════════════════════════════════════

class DdpGrainTile {
  static ui.Image? _cached;

  static Future<ui.Image> load() async {
    final cached = _cached;
    if (cached != null) return cached;

    const n = 200;
    final rng = math.Random(1337);
    final bytes = Uint8List(n * n * 4);
    for (var i = 0; i < n * n; i++) {
      // Alpha fractal-ish: media de dos uniformes (0..1) escalada a
      // 0..5.6/255 ≈ 0..2.2% — como feColorMatrix values .022.
      final v = (rng.nextDouble() + rng.nextDouble()) / 2;
      final a = (v * 0.022 * 255).round().clamp(0, 255);
      // IMPORTANTÍSIMO: PixelFormat.rgba8888 espera alpha
      // PREMULTIPLICADO. Blanco recto (255,255,255,a) se interpreta
      // como blanco OPACO → velo blanco sobre toda la pantalla.
      // Blanco premultiplicado por a = (a,a,a,a).
      bytes[i * 4] = a; // R premultiplicado
      bytes[i * 4 + 1] = a; // G premultiplicado
      bytes[i * 4 + 2] = a; // B premultiplicado
      bytes[i * 4 + 3] = a; // A
    }

    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.raw(
      buffer,
      width: n,
      height: n,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final frame = await codec.getNextFrame();
    _cached = frame.image;
    return frame.image;
  }
}
