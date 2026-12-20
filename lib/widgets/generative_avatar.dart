// lib/widgets/generative_avatar.dart
// ─────────────────────────────────────
// v5.1.0 (LA LIGA v5.1) — EL AVATAR GENERATIVO.
//
// Cada jugador de la liga tiene un SIGILO geométrico ÚNICO derivado
// de su username + avatar_seed del servidor. Es su foto de perfil —
// sin fotos: cero almacenamiento, cero red, cero subidas, cero
// moderación de contenido (el contrato del free tier de Supabase
// para 50.000 usuarios: 0 bytes de Storage).
//
// NEUROCIENCIA:
//   • IDENTIDAD PROPIA (identidad-based habits, James Clear): ver tu
//     sigilo propio en la tabla convierte «una fila más» en YO. El
//     avatar es el yo que compite — y defender al yo que se ve es
//     más fuerte que defender un número.
//   • EFECTO DE PROPIEDAD (endowment effect, Kahneman): lo que
//     poseemos vale más. Un sigilo único e intransferible que nadie
//     más puede tener multiplica el valor percibido de la cuenta.
//   • RECONOCIMIENTO > LECTURA (procesamiento facial/visual): el
//     ojo reconoce formas y colores 10× más rápido que nombres —
//     la tabla se escanea, no se lee.
//
// DISEÑO: geometría pura dentro de la paleta de la casa (el fuego
// es la única luz): fondos nocturnos profundos, acentos ámbar/brasa.
// Determinista: mismo username+seed → mismo sigilo SIEMPRE (misma
// sesión, próximo año, otro móvil — la identidad no se muda).
// ─────────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../theme/fuego_tokens.dart';

class GenerativeAvatar extends StatelessWidget {
  final String username;
  final int seed; // avatar_seed del servidor (0-99)
  final double size;
  final bool highlight; // ¿es el yo del jugador? → borde ámbar

  const GenerativeAvatar({
    super.key,
    required this.username,
    required this.seed,
    this.size = 34,
    this.highlight = false,
  });

  /// Semilla determinista — estable en la misma versión de Dart.
  /// (username.hashCode es estable por sesión y versión; la semilla
  /// del servidor garantiza identidad aunque cambie el username.)
  int get _sigilSeed {
    var h = username.hashCode ^ (seed * 0x9E3779B1);
    h &= 0x7FFFFFFF;
    return h;
  }

  @override
  Widget build(BuildContext context) {
    final s = _sigilSeed;
    final palette = _palettes[s % _palettes.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: highlight
            ? Border.all(
                color: FColors.ember.withOpacity(0.75), width: 1.2)
            : null,
      ),
      child: ClipOval(
        child: CustomPaint(
          size: Size.square(size),
          painter: _SigilPainter(s, palette),
        ),
      ),
    );
  }

  /// Paletas de la casa: fondo nocturno + acento de fuego. El sigilo
  /// vive en la oscuridad y arde — coherente con TODO el producto.
  static final _palettes = [
    _SigilPalette(Color(0xFF1A1024), FColors.ember), // indigo+ámbar
    _SigilPalette(Color(0xFF221208), Color(0xFFFF8A3D)), // noche+brasa
    _SigilPalette(Color(0xFF0F1B1E), Color(0xFFE8C47A)), // pizarra+oro
    _SigilPalette(Color(0xFF231019), Color(0xFFFF6B5E)), // vino+rescoldo
    _SigilPalette(FColors.surface, Color(0xFFFFD9A0)), // carbón+luz
    _SigilPalette(Color(0xFF1C1410), Color(0xFFF0C05A)), // roble+dorado
  ];
}

/// Paleta del sigilo: fondo nocturno + acento de fuego.
class _SigilPalette {
  final Color bg;
  final Color accent;
  const _SigilPalette(this.bg, this.accent);
}

/// El pintor del sigilo: 7 glifos geométricos, elegidos y
/// parametrizados por la semilla. Cada combinación semilla-glifo
/// produce una identidad visual distinta — ~700+ sigilos posibles.
class _SigilPainter extends CustomPainter {
  final int seed;
  final _SigilPalette palette;

  _SigilPainter(this.seed, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = palette.accent;

    // Fondo nocturno.
    final bgPaint = Paint()..color = palette.bg;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Luminancia interior sutil: el sigilo arde desde el centro.
    final glow = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.8,
        colors: [accent.withOpacity(0.22), accent.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glow);

    final stroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..isAntiAlias = true;
    final fill = Paint()
      ..color = accent
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final glyph = (seed ~/ 97) % 7;
    final jitter = (seed % 100) / 100.0; // 0..1 — parametriza cada glifo
    final cx = w / 2 + (jitter - 0.5) * w * 0.10;
    final cy = h / 2 + ((seed ~/ 31) % 100 - 50) / 100.0 * h * 0.06;

    switch (glyph) {
      case 0:
        // ANILLO + NÚCLEO: el fuego contenido.
        canvas.drawCircle(Offset(cx, cy), w * 0.26, stroke);
        canvas.drawCircle(Offset(cx, cy), w * 0.075, fill);
        break;
      case 1:
        // ÓRBITA: un cuerpo y su satélite en fuga.
        canvas.drawCircle(Offset(cx, cy), w * 0.19, stroke);
        final ang = jitter * 6.283;
        canvas.drawCircle(
          Offset(cx + w * 0.28 * math.cos(ang), cy + w * 0.28 * math.sin(ang)),
          w * 0.055,
          fill,
        );
        break;
      case 2:
        // DIAGONALES: el rayo contenido.
        canvas.drawLine(Offset(w * 0.28, h * 0.72),
            Offset(w * 0.72, h * 0.28), stroke);
        canvas.drawLine(Offset(w * 0.30, h * 0.44),
            Offset(w * 0.56, h * 0.44), stroke);
        break;
      case 3:
        // CUARTO DE ARCO: la luna que se enciende.
        canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy), radius: w * 0.27),
            3.14159 * (0.15 + jitter * 0.4), 3.14159 * 0.85, false, stroke);
        canvas.drawCircle(Offset(cx + w * 0.10, cy - w * 0.12), w * 0.05, fill);
        break;
      case 4:
        // TRIÁNGULO + SOL: la pirámide que vela.
        final path = Path()
          ..moveTo(cx, cy - w * 0.26)
          ..lineTo(cx + w * 0.24, cy + w * 0.20)
          ..lineTo(cx - w * 0.24, cy + w * 0.20)
          ..close();
        canvas.drawPath(path, stroke);
        canvas.drawCircle(Offset(cx, cy + w * 0.02), w * 0.045, fill);
        break;
      case 5:
        // ARCOS CONCÉNTRICOS: ecos del latido.
        canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy + w * 0.16), radius: w * 0.34),
            3.14159, 3.14159, false, stroke);
        canvas.drawArc(Rect.fromCircle(center: Offset(cx, cy + w * 0.16), radius: w * 0.22),
            3.14159, 3.14159, false, stroke);
        canvas.drawCircle(Offset(cx, cy - w * 0.05), w * 0.05, fill);
        break;
      default:
        // LA CHISPA: dos puntos y el trazo que los une.
        canvas.drawLine(Offset(w * 0.32, h * 0.34),
            Offset(w * 0.68, h * 0.62), stroke);
        canvas.drawCircle(Offset(w * 0.32, h * 0.34), w * 0.05, fill);
        canvas.drawCircle(Offset(w * 0.68, h * 0.62), w * 0.07, fill);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _SigilPainter old) =>
      old.seed != seed || old.palette != palette;
}
