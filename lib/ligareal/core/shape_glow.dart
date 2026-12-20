import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';

/// Drop-shadow que SIGUE LA SILUETA del hijo (como CSS `filter: drop-shadow`).
///
/// Un `BoxShadow` de Flutter siempre dibuja la sombra de un RECTÁNGULO —
/// tras un SVG o una llama deja un "cuadro" visible que el canon no tiene
/// (el canon usa drop-shadow sobre la forma). Esta widget apila:
///   1. una silueta del hijo teñida del color del glow (ShaderMask srcIn)
///   2. esa silueta desenfocada (ImageFilter.blur) y desplazada (dy)
///   3. el hijo original, intacto, encima.
class ShapeGlow extends StatelessWidget {
  final Widget child;
  final Color color; // color del glow (con su alpha)
  final double sigma; // σ ≈ blur/2 del CSS
  final double dy; // desplazamiento vertical de la sombra
  final double opacity; // multiplicador de alpha de la silueta

  const ShapeGlow({
    super.key,
    required this.child,
    required this.color,
    this.sigma = 10,
    this.dy = 0,
    this.opacity = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // la silueta desenfocada (la sombra que abraza la forma)
        Positioned.fill(
          child: IgnorePointer(
            child: Transform.translate(
              offset: Offset(0, dy),
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
                child: Opacity(
                  opacity: opacity,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (r) => LinearGradient(colors: [color, color]).createShader(r),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
        // el hijo, intacto
        child,
      ],
    );
  }
}
