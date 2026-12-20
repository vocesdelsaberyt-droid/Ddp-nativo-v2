// lib/screens/onboarding/ddp_widgets.dart
// ─────────────────────────────────────────────────────────────
// DDP v6.8.5 — Sistema de diseño compartido del onboarding.
// Réplica 1:1 del prototipo (ddp-pro-16.html) CON LA FUENTE APLICADA:
// el editor del prototipo votó fuentes y SORA ganó (13 votos vs 8
// Bricolage / 9 Jakarta — ED.fontPrefs). initFontOnInit() aplica
// Sora como --f-brand Y --f-body → en la preview real TODO es Sora
// salvo los números de fuego (Bebas Neue) y el mono (JetBrains Mono).
// v6.8.5 lleva esa verdad al móvil: Sora en TODO el bautismo.
//   · Iconos artesanales (stroke 1.2-1.6): La Bruma, El Escudo, check…
//   · Iconos del ENEMIGO: 12 SVG dibujados a mano (TikTok…WhatsApp).
//   · Botones premium con gradiente + glow + micro-escala al pulsar.
//   · Typewriter con cursor naranja parpadeante.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show ValueListenable, Listenable;

import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';

// ═════════════════════════════════════════════════════════════════════
// TIPOGRAFÍA — fábricas de estilos (idénticas al CSS del prototipo)
// ═════════════════════════════════════════════════════════════════════

class DdpType {
  /// Kicker superior (LA CORONACIÓN · EL PACTO…) — Sora 9.5 w500.
  /// (v6.8.5: Sora — la fuente ganadora del voto del prototipo.)
  /// v6.7.0 (EL RETORNO): tamaño y tracking originales del prototipo.
  static final kicker = TextStyle(
    fontFamily: 'Sora',
    fontSize: 9.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 3.5,
    color: DdpColors.fireBright,
    height: 1.3,
  );

  /// Kicker con glow naranja (sombra suave como el text-shadow CSS).
  static final kickerGlow = TextStyle(
    fontFamily: 'Sora',
    fontSize: 9.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 3.5,
    color: DdpColors.fireBright,
    height: 1.3,
    shadows: [Shadow(color: FColors.flameAt(0.18), blurRadius: 12)],
  );

  /// H2 de pantalla — Sora Light.
  static final h2 = TextStyle(
    fontFamily: 'Sora',
    fontSize: 24,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.5,
    height: 1.18,
    color: DdpColors.fg,
  );

  /// Subtítulo — Sora 13 w300.
  static final sub = TextStyle(
    fontFamily: 'Sora',
    fontSize: 13,
    fontWeight: FontWeight.w300,
    height: 1.65,
    letterSpacing: 0.1,
    color: DdpColors.muted,
  );

  /// Título display de bienvenida — Sora 48 (la fuente aplicada del
  /// prototipo: --f-brand resuelta a Sora tras la votación).
  static final display = TextStyle(
    fontFamily: 'Sora',
    fontSize: 48,
    fontWeight: FontWeight.w300,
    letterSpacing: -1.4,
    height: 1.05,
    color: DdpColors.fg,
  );

  /// Etiqueta de botón — Sora 11 w600.
  static const button = TextStyle(
    fontFamily: 'Sora',
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 3.5,
    height: 1,
  );

  /// Título de ceremonia — Bebas Neue con tracking.
  static final ceremonyTitle = TextStyle(
    fontFamily: 'BebasNeue',
    fontSize: 45,
    fontWeight: FontWeight.w400,
    letterSpacing: 5,
    height: 1.05,
    color: DdpColors.fg,
  );

  /// Cifras y tiempos — JetBrains Mono.
  static final mono = TextStyle(
    fontFamily: 'JetBrainsMono',
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.5,
    color: DdpColors.fireBright,
  );
}

// ═════════════════════════════════════════════════════════════════════
// REVEAL ESTABLE — el corazón del typewriter v6.8.8.
//
// Lo que pidió el Director: «si una palabra empieza a escribirse en una
// frase pero luego queda abajo por falta de espacio, que empiece
// directamente abajo» — es decir, NUNCA se ve un renglón que se recompone
// a mitad de palabra.
//
// CÓMO funciona (reescritura v6.8.8 anti-flicker — el fix definitivo):
//   · La maqueta (TextPainter del texto COMPLETO) es la definitiva: las
//     palabras nacen ya en su renglón final — cero saltos, cero reflows.
//   · El TextPainter se CACHEA en el State del DdpRevealText. Solo se
//     vuelve a layoutar cuando cambia el ancho disponible o el texto.
//     ANTES (v6.8.7) el Stateless recreaba el TextPainter en cada
//     setState (cada carácter) → pequeñas variaciones de layout
//     floating-point entre layouts sucesivos → flicker de letras.
//   · El reveal se pasa como ValueListenable<int> (no como int). Así
//     el padre (DdpTypewriter) NO hace setState por cada carácter —
//     solo notifica el ValueNotifier. El árbol de widgets no se
//     reconstruye carácter a carácter. Solo el ValueListenableBuilder
//     interior se reconstruye (CustomPaint con painter cacheado).
//   · El _RevealPainter solo PINTA el texto recortado al caret — NUNCA
//     escucha el blink. Solo se repinta cuando `reveal` cambia (pocas
//     veces por segundo) → cero repaint a 60 Hz.
//   · El _CursorPainter vive en un AnimatedBuilder SEPARADO que escucha
//     solo el blink — su repaint mueve solo el cursor (1.5 px + glow),
//     NO el texto.
//   · RepaintBoundary aísla TODO el bloque reveal+cursor del resto de
//     la pantalla — el blink del cursor no contamina a otros widgets.
// ═════════════════════════════════════════════════════════════════════

class DdpRevealText extends StatefulWidget {
  /// Contenido COMPLETO (la maqueta estable). Puede llevar spans con
  /// estilos (fire-word): el recorte respeta el árbol de spans.
  final TextSpan text;

  /// Nº de caracteres visibles (índices del texto plano).
  /// v6.8.8: ValueListenable para NO reconstruir el árbol por carácter.
  final ValueListenable<int> reveal;

  final TextAlign textAlign;

  /// Mostrar cursor al final del reveal. El blink lo controla el padre
  /// con [blinkController] (desacoplado del reveal).
  final bool showCursor;

  /// Controller del parpadeo — lo escucha SOLO el cursor (un widget
  /// AnimatedBuilder diminuto), no el pintado del texto.
  final Animation<double>? blinkController;

  const DdpRevealText({
    super.key,
    required this.text,
    required this.reveal,
    this.textAlign = TextAlign.left,
    this.showCursor = false,
    this.blinkController,
  });

  @override
  State<DdpRevealText> createState() => _DdpRevealTextState();
}

class _DdpRevealTextState extends State<DdpRevealText> {
  TextPainter? _painter;
  double _lastWidth = -1;
  TextSpan? _lastText;
  TextAlign _lastAlign = TextAlign.left;

  /// Devuelve el painter cacheado. Solo lo recrea/layouta si cambió el
  /// ancho, el texto o la alineación. ANTES se recreaba en cada build.
  TextPainter _getPainter(double maxWidth) {
    if (_painter == null ||
        maxWidth != _lastWidth ||
        !identical(_lastText, widget.text) ||
        _lastAlign != widget.textAlign) {
      _painter?.dispose();
      _painter = TextPainter(
        text: widget.text,
        textAlign: widget.textAlign,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: maxWidth);
      _lastWidth = maxWidth;
      _lastText = widget.text;
      _lastAlign = widget.textAlign;
    }
    return _painter!;
  }

  @override
  void dispose() {
    _painter?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : double.infinity;
        // v6.8.8: painter cacheado — cero recreación por carácter.
        final tp = _getPainter(maxWidth);
        final plain = tp.plainText;
        final lineH = tp.preferredLineHeight;
        final fontSize = _effectiveFontSize(widget.text.style);

        return SizedBox(
          width: tp.width,
          height: tp.height,
          // v6.8.10 FIX — StackFit.expand: OBLIGA a los CustomPaint sin
          // child ni size a ocupar TODO el SizedBox (tp.width × tp.height).
          // ANTES (v6.8.8): Stack por defecto = StackFit.loose → los
          // CustomPaint colapsaban a Size.zero → solo se veía la primera
          // letra (la del espejo Opacity 0 que sí se medía). El texto
          // completo «desaparecía» carácter a carácter. Con expand, el
          // CustomPaint se dimensiona al tamaño del texto completo →
          // el clipPath del _RevealPainter pinta TODO lo revelado.
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Espejo invisible del texto COMPLETO: find.text y los
              // lectores de pantalla ven el contenido aunque el
              // CustomPaint sea lo único visible.
              Opacity(
                opacity: 0,
                child: Text(tp.plainText, style: widget.text.style),
              ),
              // REVEAL — ValueListenableBuilder: solo este subárbol
              // se reconstruye cuando cambia `reveal` (cada carácter).
              // El LayoutBuilder exterior NO se reconstruye.
              ValueListenableBuilder<int>(
                valueListenable: widget.reveal,
                builder: (context, reveal, _) {
                  final clampedReveal = reveal.clamp(0, plain.length);
                  return CustomPaint(
                    painter: _RevealPainter(
                      painter: tp,
                      reveal: clampedReveal,
                    ),
                  );
                },
              ),
              // CURSOR — widget separado que escucha el blink + reveal.
              // Repinta solo el cursor (1.5 px + glow). El texto queda
              // intacto. Escucha AMBOS: blink (cada frame) + reveal
              // (cada carácter) para que el cursor siga al caret.
              if (widget.showCursor && widget.blinkController != null)
                AnimatedBuilder(
                  animation: Listenable.merge([
                    widget.blinkController!,
                    widget.reveal,
                  ]),
                  builder: (context, _) {
                    final t = widget.blinkController!.value;
                    final blink =
                        t < 0.5 ? 0.9 - 1.5 * t : 0.15 + 1.5 * (t - 0.5);
                    final reveal = widget.reveal.value;
                    final clampedReveal = reveal.clamp(0, plain.length);
                    Offset caret;
                    if (clampedReveal >= plain.length) {
                      caret = tp.getOffsetForCaret(
                        TextPosition(
                            offset: plain.length,
                            affinity: TextAffinity.upstream),
                        Rect.zero,
                      );
                    } else if (clampedReveal > 0) {
                      caret = tp.getOffsetForCaret(
                        TextPosition(offset: clampedReveal),
                        Rect.zero,
                      );
                    } else {
                      caret = Offset.zero;
                    }
                    return CustomPaint(
                      painter: _CursorPainter(
                        caret: caret,
                        lineH: lineH,
                        blink: blink,
                        fontSize: fontSize,
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      }),
    );
  }

  static double _effectiveFontSize(TextStyle? style) =>
      style?.fontSize ?? 14;
}

/// Pintor SOLO del texto recortado al caret. Sin cursor aquí —
/// vive aparte para no arrastrar el blink en el repaint del texto.
class _RevealPainter extends CustomPainter {
  final TextPainter painter;
  final int reveal;

  _RevealPainter({
    required this.painter,
    required this.reveal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (reveal <= 0) return;
    final plain = painter.plainText;
    Offset caret;
    if (reveal >= plain.length) {
      caret = painter.getOffsetForCaret(
        TextPosition(
            offset: plain.length, affinity: TextAffinity.upstream),
        Rect.zero,
      );
    } else {
      caret = painter.getOffsetForCaret(
        TextPosition(offset: reveal),
        Rect.zero,
      );
    }
    final lineH = painter.preferredLineHeight;
    // Path de recorte:
    //   · Todos los renglones por encima del caret (todo su ancho).
    //   · El renglón del caret hasta la x del caret (corte limpio).
    // Lo que está a la derecha del caret en su renglón queda fuera del
    // clip → el siguiente glifo no asoma ni un píxel.
    final path = Path()
      ..addRect(Rect.fromLTRB(-10, -10, size.width + 12, caret.dy))
      ..addRect(
          Rect.fromLTRB(-10, caret.dy, caret.dx, caret.dy + lineH));
    canvas.save();
    canvas.clipPath(path);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RevealPainter old) =>
      old.reveal != reveal ||
      old.painter.plainText != painter.plainText;
}

/// Pintor del cursor — 1.5 px naranja con glow doble, pegado al caret.
/// Independiente del texto: solo se repinta cuando cambia el blink o
/// el caret se mueve a un nuevo carácter.
class _CursorPainter extends CustomPainter {
  final Offset caret;
  final double lineH;
  final double blink;
  final double fontSize;

  _CursorPainter({
    required this.caret,
    required this.lineH,
    required this.blink,
    required this.fontSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final o = blink.clamp(0.0, 1.0);
    if (o < 0.01) return;
    final h = (fontSize * 1.2).clamp(10.0, 40.0) * 0.78;
    final rect = Rect.fromLTWH(
        caret.dx + 1.5, caret.dy + (lineH - h) / 2, 1.5, h);
    final glow = Paint()
      ..color = FColors.flameAt(0.35).withValues(alpha: o)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)), glow);
    final body = Paint()
      ..color = DdpColors.fire.withValues(alpha: o);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)), body);
  }

  @override
  bool shouldRepaint(covariant _CursorPainter old) =>
      old.blink != blink || old.caret != caret || old.lineH != lineH;
}

// ═════════════════════════════════════════════════════════════════════
// TYPEWRITER — cursor naranja parpadeante + layout ESTABLE (v6.8.8:
// la maqueta es el texto final → las palabras nacen en su renglón).
// v6.8.8 anti-flicker: el `_typed` es un ValueNotifier<int> — el padre
// NO hace setState por carácter (solo notifica). El árbol de widgets
// no se reconstruye carácter a carácter → cero shimmer, cero desaparición
// de letras. El ValueListenableBuilder del DdpRevealText es lo único
// que se reconstruye, y usa el TextPainter cacheado.
// ═════════════════════════════════════════════════════════════════════

class DdpTypewriter extends StatefulWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  /// ms por carácter. v6.8.4: 38 (un poco más lento que los 28 del
  /// prototipo — el Director lo pidió así, sobre todo en los títulos).
  final int speed;

  /// ms extra tras puntuación (. , ; : ! ?).
  final int punctPause;

  /// ms de silencio inicial — DEBE cubrir el fade-in del contenedor
  /// (AnimatedSwitcher 420ms) para que el texto NUNCA esté «ya
  /// dibujado» cuando se ve por primera vez.
  final int startDelay;

  final bool showCursor;
  final VoidCallback? onDone;

  /// v6.8.5 — REANUDAR SIN RE-TECLEAR: si true, el texto aparece YA
  /// ESCRITO (sin animación). Se usa cuando Android recrea la activity
  /// a mitad del onboarding (recientes/launcher predeterminado): el
  /// Director pidió «que la animación no se lance desde cero, que los
  /// textos ya estén escritos».
  final bool instant;

  const DdpTypewriter({
    super.key,
    required this.text,
    required this.style,
    this.textAlign = TextAlign.left,
    this.speed = 38,
    this.punctPause = 130,
    this.startDelay = 520,
    this.showCursor = true,
    this.instant = false,
    this.onDone,
  });

  @override
  State<DdpTypewriter> createState() => _DdpTypewriterState();
}

class _DdpTypewriterState extends State<DdpTypewriter>
    with SingleTickerProviderStateMixin {
  /// v6.8.8 — ValueNotifier en vez de int + setState. El padre NO se
  /// reconstruye por carácter; solo notifica y el ValueListenableBuilder
  /// del DdpRevealText repinta el CustomPaint con painter cacheado.
  /// Esto elimina el flicker de letras que desaparecían.
  final ValueNotifier<int> _typed = ValueNotifier<int>(0);
  bool _done = false;

  /// Blink del cursor (1050ms, como el HTML). El parpadeo NO se
  /// reinicia al teclear: el controller vive en el State.
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  )..repeat();

  @override
  void initState() {
    super.initState();
    if (widget.instant) {
      // Reanudación: texto completo al instante, cursor fuera.
      _typed.value = widget.text.length;
      _done = true;
      _blink.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDone?.call();
      });
      return;
    }
    _run();
  }

  @override
  void dispose() {
    _typed.dispose();
    _blink.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    await Future.delayed(Duration(milliseconds: widget.startDelay));
    if (!mounted) return;
    for (var i = 1; i <= widget.text.length; i++) {
      final ch = widget.text[i - 1];
      var wait = widget.speed;
      if ('.,;:!?¿¡'.contains(ch)) wait += widget.punctPause;
      if (ch == ' ') wait += (widget.speed * 0.35).round();
      if ('\n'.contains(ch)) wait += widget.punctPause;
      await Future.delayed(Duration(milliseconds: wait));
      if (!mounted) return;
      // v6.8.8: NO setState — solo notifica. El árbol NO se reconstruye.
      _typed.value = i;
    }
    if (!mounted) return;
    setState(() => _done = true);
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    // v6.8.8 — desacoplado: el DdpRevealText NO se reconstruye por el
    // blink. Solo cambia cuando `_typed` avanza (vía ValueNotifier) y
    // cuando el ancho disponible cambia (LayoutBuilder). El cursor
    // (un AnimatedBuilder mínimo dentro de DdpRevealText) escucha
    // `_blink` por separado → cero repaint del texto a 60 Hz → cero
    // flicker. El TextPainter se cachea en el State del DdpRevealText.
    return DdpRevealText(
      text: TextSpan(text: widget.text, style: widget.style),
      reveal: _typed,
      textAlign: widget.textAlign,
      showCursor: !_done && widget.showCursor,
      blinkController: _blink,
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// HÁPTICA SEGURA — en widget tests el canal de HapticFeedback no
// está registrado y un error asíncrono no capturado tumbaría la
// suite. Envolver SIEMPRE las hápticas del onboarding con esto.
// ═════════════════════════════════════════════════════════════════════

void ddpHaptic(Future<void> haptic) {
  haptic.catchError((Object _) {});
}

// ═════════════════════════════════════════════════════════════════════
// BOTONES — gradiente + glow + micro-escala (0.985) al pulsar
// v6.8.5 — REACCIÓN PREMIUM AL TOQUE (lo pidió el Director para el
// botón del que nace el +5 y para todos los CTA): al PULSAR el glow
// se aviva (blur +40% / alpha +30%), la escala baja a 0.97 con easing
// spring-like y una háptica ligera confirma el contacto. Al SOLTAR,
// el botón «respira» de vuelta con un overshoot sutil.
// ═════════════════════════════════════════════════════════════════════

class DdpButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  /// true = naranja fuego (CORONAR). false = claro (EMPEZAR/CONTINUAR).
  final bool fire;
  final double letterSpacing;

  const DdpButton({
    super.key,
    required this.label,
    required this.onTap,
    this.fire = false,
    this.letterSpacing = 3.5,
  });

  @override
  State<DdpButton> createState() => _DdpButtonState();
}

class _DdpButtonState extends State<DdpButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
    if (v) ddpHaptic(HapticFeedback.selectionClick());
  }

  @override
  Widget build(BuildContext context) {
    final glowBoost = _pressed ? 1.4 : 1.0;
    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: double.infinity,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: widget.fire
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFF9A2F), Color(0xFFE6741A)],
                  )
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFAFAFA), Color(0xFFD8D8D8)],
                  ),
            borderRadius: BorderRadius.circular(2),
            boxShadow: widget.fire
                ? [
                    BoxShadow(
                        color: FColors.flameSoft.withValues(
                            alpha: (0.50 * glowBoost).clamp(0.0, 1.0)),
                        blurRadius: 36 * glowBoost,
                        offset: const Offset(0, 16),
                        spreadRadius: -12),
                    BoxShadow(
                        color: const Color(0x52E0421B).withValues(
                            alpha: (0.46 * glowBoost).clamp(0.0, 1.0)),
                        blurRadius: 16 * glowBoost,
                        offset: const Offset(0, 6),
                        spreadRadius: -6),
                    BoxShadow(
                        color: FColors.flameAt(0.3).withValues(
                            alpha: (0.5 * glowBoost).clamp(0.0, 1.0)),
                        blurRadius: 60 * glowBoost,
                        offset: const Offset(0, 0),
                        spreadRadius: -20),
                  ]
                : [
                    BoxShadow(
                        color: FColors.scrim(0.55).withValues(
                            alpha: (0.66 * glowBoost).clamp(0.0, 1.0)),
                        blurRadius: 28 * glowBoost,
                        offset: const Offset(0, 10),
                        spreadRadius: -8),
                    BoxShadow(
                        color: FColors.scrim(0.55).withValues(
                            alpha: (0.66 * glowBoost).clamp(0.0, 1.0)),
                        blurRadius: 50 * glowBoost,
                        offset: const Offset(0, 24),
                        spreadRadius: -16),
                    BoxShadow(
                        color: FColors.flameAt(0.25).withValues(
                            alpha: (0.4 * glowBoost).clamp(0.0, 1.0)),
                        blurRadius: 60 * glowBoost,
                        offset: const Offset(0, 0),
                        spreadRadius: -20),
                  ],
          ),
          // v2.9.33 — FittedBox scaleDown: el CTA «CORONAR DOPAMINE DETOX
          // PHONE» (nombre nuevo del launcher) cabe en CUALQUIER ancho sin
          // desbordar: a 393 se ve 1:1 y en pantallas estrechas se escala.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.label,
                style: DdpType.button.copyWith(
                  letterSpacing: widget.letterSpacing,
                  color: DdpColors.bg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// ICONOS ARTESANALES — paths SVG exactos del prototipo
// ═════════════════════════════════════════════════════════════════════

/// La Bruma — app-tile con tres líneas que se desvanecen (bruma interior).
class DdpBrumaIcon extends StatelessWidget {
  final double size;
  final Color color;
        DdpBrumaIcon({super.key, this.size = 26, Color? color})
      : color = color ?? DdpColors.deep;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BrumaPainter(color),
    );
  }
}

class _BrumaPainter extends CustomPainter {
  final Color color;
  _BrumaPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * s
      ..color = color
      ..strokeCap = StrokeCap.round;

    // Rect del tile (rx 3.5).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4.5 * s, 3.5 * s, 15 * s, 17 * s),
        Radius.circular(3.5 * s),
      ),
      paint,
    );
    // Tres líneas con opacidad decreciente = bruma.
    canvas.drawLine(Offset(8 * s, 8.5 * s), Offset(16 * s, 8.5 * s), paint);
    canvas.drawLine(Offset(8 * s, 12 * s), Offset(14.5 * s, 12 * s),
        paint..color = color.withValues(alpha: 0.55));
    canvas.drawLine(Offset(8 * s, 15.5 * s), Offset(11.5 * s, 15.5 * s),
        paint..color = color.withValues(alpha: 0.28));
  }

  @override
  bool shouldRepaint(covariant _BrumaPainter old) => old.color != color;
}

/// El Escudo — contorno clásico con uniones redondeadas.
class DdpEscudoIcon extends StatelessWidget {
  final double size;
  final Color color;
        DdpEscudoIcon({super.key, this.size = 26, Color? color})
      : color = color ?? DdpColors.deep;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _EscudoPainter(color),
    );
  }
}

class _EscudoPainter extends CustomPainter {
  final Color color;
  _EscudoPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final path = Path()
      ..moveTo(12 * s, 3 * s)
      ..lineTo(20 * s, 6 * s)
      ..lineTo(20 * s, 12 * s)
      ..cubicTo(20 * s, 17 * s, 16 * s, 20 * s, 12 * s, 21 * s)
      ..cubicTo(8 * s, 20 * s, 4 * s, 17 * s, 4 * s, 12 * s)
      ..lineTo(4 * s, 6 * s)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _EscudoPainter old) => old.color != color;
}

/// Check — 14×14, usado en cards concedidas y promesas.
class DdpCheckIcon extends StatelessWidget {
  final double size;
  final Color color;
  final double strokeWidth;
        DdpCheckIcon({
    super.key,
    this.size = 14,
    Color? color,
    this.strokeWidth = 1.4,
  }) : color = color ?? DdpColors.fireBright;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CheckPainter(color, strokeWidth),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final Color color;
  final double sw;
  _CheckPainter(this.color, this.sw);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 14;
    final path = Path()
      ..moveTo(3 * s, 7 * s)
      ..lineTo(6 * s, 10 * s)
      ..lineTo(11 * s, 4 * s);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) =>
      old.color != color || old.sw != sw;
}

/// Chevron — 12×12 (rota 90° cuando el acordeón está abierto).
class DdpChevronIcon extends StatelessWidget {
  final double size;
  final Color color;
  final bool rotated;
        DdpChevronIcon({
    super.key,
    this.size = 10,
    Color? color,
    this.rotated = false,
  }) : color = color ?? DdpColors.fireBright;

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: rotated ? 0.25 : 0,
      duration: const Duration(milliseconds: 300),
      child: CustomPaint(
        size: Size.square(size),
        painter: _ChevronPainter(color),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  final Color color;
  _ChevronPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 12;
    final path = Path()
      ..moveTo(4 * s, 2 * s)
      ..lineTo(8 * s, 6 * s)
      ..lineTo(4 * s, 10 * s);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _ChevronPainter old) => old.color != color;
}

/// Flecha corta → (14×14) del flujo de 3 chips.
class DdpFlowArrow extends StatelessWidget {
  final double size;
  final Color color;
        DdpFlowArrow({super.key, this.size = 12, Color? color})
      : color = color ?? DdpColors.deep;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FlowArrowPainter(color),
    );
  }
}

class _FlowArrowPainter extends CustomPainter {
  final Color color;
  _FlowArrowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 14;
    final path = Path()
      ..moveTo(3 * s, 7 * s)
      ..lineTo(10 * s, 7 * s)
      ..moveTo(7 * s, 3 * s)
      ..lineTo(11 * s, 7 * s)
      ..lineTo(7 * s, 11 * s);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _FlowArrowPainter old) => old.color != color;
}

// ═════════════════════════════════════════════════════════════════════
// ICONOS DEL ENEMIGO — 12 SVG dibujados a mano (viewBox 24×24)
// ═════════════════════════════════════════════════════════════════════

class DdpEnemyIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color color;

        DdpEnemyIcon({
    super.key,
    required this.name,
    this.size = 22,
    Color? color,
  }) : color = color ?? DdpColors.deep;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _EnemyPainter(name, color),
    );
  }
}

class _EnemyPainter extends CustomPainter {
  final String name;
  final Color color;
  _EnemyPainter(this.name, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = color;

    switch (name) {
      case 'TikTok':
        canvas.drawPath(_tiktok(s), paint);
        break;
      case 'Instagram':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(3 * s, 3 * s, 18 * s, 18 * s),
            Radius.circular(5 * s),
          ),
          paint,
        );
        canvas.drawCircle(Offset(12 * s, 12 * s), 4 * s, paint);
        canvas.drawCircle(Offset(17 * s, 7 * s), 1 * s, fill);
        break;
      case 'YouTube':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(2 * s, 5 * s, 20 * s, 14 * s),
            Radius.circular(4 * s),
          ),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(10 * s, 9 * s)
            ..lineTo(15 * s, 12 * s)
            ..lineTo(10 * s, 15 * s)
            ..close(),
          paint,
        );
        break;
      case 'X':
        canvas.drawLine(Offset(4 * s, 4 * s), Offset(20 * s, 20 * s), paint);
        canvas.drawLine(Offset(20 * s, 4 * s), Offset(4 * s, 20 * s), paint);
        break;
      case 'Snapchat':
        canvas.drawPath(_snapchat(s), paint);
        break;
      case 'Facebook':
        canvas.drawPath(_facebook(s), paint);
        break;
      case 'Reddit':
        canvas.drawCircle(Offset(12 * s, 4 * s), 1.5 * s, paint);
        canvas.drawLine(
            Offset(12 * s, 5.5 * s), Offset(12 * s, 8.6 * s), paint);
        canvas.drawPath(_redditHead(s), paint);
        canvas.drawPath(_redditEar(s, true), paint);
        canvas.drawPath(_redditEar(s, false), paint);
        canvas.drawCircle(Offset(9 * s, 13.8 * s), 1 * s, fill);
        canvas.drawCircle(Offset(15 * s, 13.8 * s), 1 * s, fill);
        canvas.drawPath(
          Path()
            ..moveTo(9.3 * s, 16.6 * s)
            ..cubicTo(10.3 * s, 17.6 * s, 13.7 * s, 17.6 * s, 14.7 * s, 16.6 * s),
          paint,
        );
        break;
      case 'Netflix':
        canvas.drawPath(_netflix(s), paint);
        break;
      case 'Twitch':
        canvas.drawPath(_twitchShell(s), paint);
        canvas.drawLine(Offset(11 * s, 8 * s), Offset(11 * s, 14 * s), paint);
        canvas.drawLine(Offset(15 * s, 8 * s), Offset(15 * s, 14 * s), paint);
        break;
      case 'Discord':
        canvas.drawPath(_discordBody(s), paint);
        canvas.drawPath(_discordEye(s, 9), paint);
        canvas.drawPath(_discordEye(s, 15), paint);
        break;
      case 'Pinterest':
        // v6.8.10 — Pinterest TRAZADO DEL LOGO REAL. Lo pidió el
        // Director: «la parte blanca la dibujes un trazo y lo pongas
        // como logo, porque veo que si te digo que lo hagas no lo
        // puedes hacer bien. Ya está trazado, solo tienes que trazar
        // eso sobre lo blanco».
        //
        // El logo de Pinterest es una «p» minúscula estilizada que
        // también parece un alfiler: cabeza casi circular arriba + un
        // fuste grueso que baja desde DENTRO del agujero de la cabeza,
        // atraviesa el fondo y se curva a la izquierda acabando en
        // punta redondeada.
        //
        // TRAZAMOS EL CONTORNO de la parte blanca (silueta exterior de
        // la p + el agujero interior de la cabeza) con el MISMO stroke
        // de neón que usamos para los demás iconos. La parte blanca
        // del logo original se convierte en el trazo neon.
        //
        // 1) Contorno EXTERIOR — silueta de la p (cabeza + fuste):
        canvas.drawPath(
          Path()
            // Arriba de la cabeza (top-center)
            ..moveTo(11.5 * s, 2 * s)
            // Cuadrante sup-derecha de la cabeza
            ..cubicTo(15.5 * s, 2 * s, 18 * s, 4.5 * s, 18 * s, 8 * s)
            // Lado derecho de la cabeza, baja hasta donde sale el fuste
            ..cubicTo(18 * s, 11 * s, 16 * s, 13 * s, 13.5 * s, 13 * s)
            // Lado DERECHO del fuste: baja y curva a la izquierda
            ..cubicTo(14 * s, 16 * s, 13 * s, 19 * s, 11.5 * s, 21 * s)
            // Punta redondeada del fuste (bottom)
            ..cubicTo(10.5 * s, 22 * s, 9.5 * s, 22 * s, 9 * s, 21 * s)
            // Lado IZQUIERDO del fuste: sube
            ..cubicTo(8.5 * s, 19 * s, 9 * s, 16 * s, 10 * s, 14 * s)
            // Fondo-izquierda de la cabeza
            ..cubicTo(7 * s, 14 * s, 5 * s, 11 * s, 5 * s, 8 * s)
            // Cuadrante sup-izquierda de la cabeza
            ..cubicTo(5 * s, 4.5 * s, 7.5 * s, 2 * s, 11.5 * s, 2 * s)
            ..close(),
          paint,
        );
        // 2) Agujero INTERIOR — lágrima vertical, ligeramente
        //    desplazada arriba-derecha (como en el logo real):
        canvas.drawPath(
          Path()
            // Arriba del agujero
            ..moveTo(12.5 * s, 5.5 * s)
            // Lado derecho del agujero, bajando
            ..cubicTo(14 * s, 5.5 * s, 14.8 * s, 7 * s, 14.8 * s, 8.5 * s)
            // Fondo del agujero (punta de lágrima hacia abajo)
            ..cubicTo(14.8 * s, 10 * s, 13.8 * s, 11 * s, 12.5 * s, 11 * s)
            // Lado izquierdo del agujero, subiendo
            ..cubicTo(11 * s, 11 * s, 10.2 * s, 10 * s, 10.2 * s, 8.5 * s)
            // Arriba del agujero (más estrecho — lágrima)
            ..cubicTo(10.2 * s, 7 * s, 11 * s, 5.5 * s, 12.5 * s, 5.5 * s)
            ..close(),
          paint,
        );
        break;
      case 'WhatsApp':
        canvas.drawPath(_waBubble(s), paint);
        // Glifo de teléfono: transform translate(5.6,4.8) scale(0.53)
        // + strokeWidth 2.64 → efectivo 1.4 (como los demás iconos).
        canvas.save();
        canvas.translate(5.6 * s, 4.8 * s);
        canvas.scale(0.53 * s);
        canvas.drawPath(
          _waPhone(1.0),
          paint..strokeWidth = 2.64,
        );
        canvas.restore();
        break;
      default:
        canvas.drawCircle(Offset(12 * s, 12 * s), 9 * s, paint);
    }
  }

  Path _tiktok(double s) => Path()
    ..moveTo(14 * s, 4 * s)
    ..cubicTo(14 * s, 7 * s, 16 * s, 9 * s, 19 * s, 9 * s)
    ..lineTo(19 * s, 13 * s)
    ..cubicTo(16 * s, 13 * s, 14 * s, 12 * s, 14 * s, 12 * s)
    ..lineTo(14 * s, 18 * s)
    ..cubicTo(14 * s, 21 * s, 11 * s, 23 * s, 8 * s, 22 * s)
    ..cubicTo(5 * s, 21 * s, 4 * s, 17 * s, 7 * s, 15 * s)
    ..cubicTo(9 * s, 14 * s, 11 * s, 14 * s, 12 * s, 15 * s)
    ..lineTo(12 * s, 5 * s)
    ..cubicTo(12 * s, 4 * s, 13 * s, 3 * s, 14 * s, 4 * s)
    ..close();

  Path _snapchat(double s) => Path()
    ..moveTo(12 * s, 3 * s)
    ..cubicTo(8 * s, 3 * s, 6 * s, 6 * s, 6 * s, 10 * s)
    ..cubicTo(6 * s, 14 * s, 4 * s, 14 * s, 5 * s, 17 * s)
    ..cubicTo(5 * s, 18 * s, 7 * s, 18 * s, 8 * s, 18 * s)
    ..cubicTo(8 * s, 19 * s, 9 * s, 20 * s, 10 * s, 20 * s)
    ..lineTo(14 * s, 20 * s)
    ..cubicTo(15 * s, 20 * s, 16 * s, 19 * s, 16 * s, 18 * s)
    ..cubicTo(17 * s, 18 * s, 19 * s, 18 * s, 19 * s, 17 * s)
    ..cubicTo(20 * s, 14 * s, 18 * s, 14 * s, 18 * s, 10 * s)
    ..cubicTo(18 * s, 6 * s, 16 * s, 3 * s, 12 * s, 3 * s)
    ..close();

  Path _facebook(double s) => Path()
    ..moveTo(15 * s, 3.5 * s)
    ..lineTo(13 * s, 3.5 * s)
    ..cubicTo(10.4 * s, 3.5 * s, 9 * s, 5.1 * s, 9 * s, 7.6 * s)
    ..lineTo(9 * s, 10 * s)
    ..lineTo(6.5 * s, 10 * s)
    ..lineTo(6.5 * s, 13.5 * s)
    ..lineTo(9 * s, 13.5 * s)
    ..lineTo(9 * s, 21 * s)
    ..lineTo(12.6 * s, 21 * s)
    ..lineTo(12.6 * s, 13.5 * s)
    ..lineTo(15.2 * s, 13.5 * s)
    ..lineTo(15.8 * s, 10 * s)
    ..lineTo(12.6 * s, 10 * s)
    ..lineTo(12.6 * s, 8 * s)
    ..cubicTo(12.6 * s, 7.1 * s, 13 * s, 6.7 * s, 13.9 * s, 6.7 * s)
    ..lineTo(15.6 * s, 6.7 * s)
    ..close();

  Path _redditHead(double s) => Path()
    ..moveTo(12 * s, 8.6 * s)
    ..cubicTo(7.2 * s, 8.6 * s, 4.4 * s, 11 * s, 4.4 * s, 14.2 * s)
    ..cubicTo(4.4 * s, 17.4 * s, 7.2 * s, 19.8 * s, 12 * s, 19.8 * s)
    ..cubicTo(16.8 * s, 19.8 * s, 19.6 * s, 17.4 * s, 19.6 * s, 14.2 * s)
    ..cubicTo(19.6 * s, 11 * s, 16.8 * s, 8.6 * s, 12 * s, 8.6 * s)
    ..close();

  Path _redditEar(double s, bool left) => left
      ? (Path()
        ..moveTo(5 * s, 13.2 * s)
        ..cubicTo(3.6 * s, 11.4 * s, 1.4 * s, 12.3 * s, 1.8 * s, 14.2 * s)
        ..cubicTo(2 * s, 15.3 * s, 3.1 * s, 16 * s, 4.2 * s, 16.1 * s))
      : (Path()
        ..moveTo(19 * s, 13.2 * s)
        ..cubicTo(20.4 * s, 11.4 * s, 22.6 * s, 12.3 * s, 22.2 * s, 14.2 * s)
        ..cubicTo(22 * s, 15.3 * s, 20.9 * s, 16 * s, 19.8 * s, 16.1 * s));

  Path _netflix(double s) => Path()
    ..moveTo(4 * s, 4 * s)
    ..lineTo(8 * s, 4 * s)
    ..lineTo(14 * s, 16 * s)
    ..lineTo(14 * s, 4 * s)
    ..lineTo(18 * s, 4 * s)
    ..lineTo(18 * s, 20 * s)
    ..lineTo(14 * s, 20 * s)
    ..lineTo(8 * s, 8 * s)
    ..lineTo(8 * s, 20 * s)
    ..lineTo(4 * s, 20 * s)
    ..close();

  Path _twitchShell(double s) => Path()
    ..moveTo(4 * s, 4 * s)
    ..lineTo(20 * s, 4 * s)
    ..lineTo(20 * s, 15 * s)
    ..lineTo(15 * s, 20 * s)
    ..lineTo(11 * s, 20 * s)
    ..lineTo(8 * s, 23 * s)
    ..lineTo(8 * s, 20 * s)
    ..lineTo(4 * s, 20 * s)
    ..close();

  Path _discordBody(double s) => Path()
    ..moveTo(5 * s, 5 * s)
    ..cubicTo(5 * s, 5 * s, 7 * s, 3 * s, 10 * s, 3 * s)
    ..lineTo(10 * s, 3 * s)
    ..cubicTo(10 * s, 3 * s, 11 * s, 4 * s, 12 * s, 4 * s)
    ..cubicTo(13 * s, 4 * s, 14 * s, 3 * s, 14 * s, 3 * s)
    ..cubicTo(17 * s, 3 * s, 19 * s, 5 * s, 19 * s, 5 * s)
    ..cubicTo(19 * s, 5 * s, 21 * s, 9 * s, 21 * s, 15 * s)
    ..cubicTo(21 * s, 18 * s, 18 * s, 21 * s, 18 * s, 21 * s)
    ..lineTo(18 * s, 21 * s)
    ..cubicTo(18 * s, 21 * s, 16 * s, 18 * s, 16 * s, 18 * s)
    ..moveTo(5 * s, 5 * s)
    ..cubicTo(5 * s, 5 * s, 3 * s, 9 * s, 3 * s, 15 * s)
    ..cubicTo(3 * s, 18 * s, 6 * s, 21 * s, 6 * s, 21 * s)
    ..cubicTo(6 * s, 21 * s, 8 * s, 18 * s, 8 * s, 18 * s);

  Path _discordEye(double s, double c) => Path()
    ..moveTo(c * s, 11 * s)
    ..cubicTo((c + 1) * s, 11 * s, (c + 1) * s, 14 * s, c * s, 14 * s)
    ..cubicTo((c - 1) * s, 14 * s, (c - 1) * s, 11 * s, c * s, 11 * s)
    ..close();

  Path _waBubble(double s) => Path()
    ..moveTo(12 * s, 3.6 * s)
    ..cubicTo(16.7 * s, 3.6 * s, 20.4 * s, 6.9 * s, 20.4 * s, 11 * s)
    ..cubicTo(20.4 * s, 15.1 * s, 16.7 * s, 18.4 * s, 12 * s, 18.4 * s)
    ..cubicTo(10.6 * s, 18.4 * s, 9.3 * s, 18.1 * s, 8.2 * s, 17.6 * s)
    ..lineTo(4.8 * s, 18.7 * s)
    ..lineTo(5.9 * s, 15.4 * s)
    ..cubicTo(4.6 * s, 14.2 * s, 3.6 * s, 12.7 * s, 3.6 * s, 11 * s)
    ..cubicTo(3.6 * s, 6.9 * s, 7.3 * s, 3.6 * s, 12 * s, 3.6 * s)
    ..close();

  /// Coordenadas en unidades base 24 (sin s): se dibuja bajo transform.
  Path _waPhone(double s) => Path()
    ..moveTo(6.62 * s, 10.79 * s)
    ..cubicTo(8.06 * s, 13.62 * s, 10.38 * s, 15.94 * s, 13.21 * s, 17.38 * s)
    ..lineTo(15.41 * s, 15.17 * s)
    ..cubicTo(15.68 * s, 14.9 * s, 16.08 * s, 14.81 * s, 16.43 * s, 14.93 * s)
    ..cubicTo(17.55 * s, 15.3 * s, 18.76 * s, 15.5 * s, 20 * s, 15.5 * s)
    ..cubicTo(20.55 * s, 15.5 * s, 21 * s, 15.95 * s, 21 * s, 16.5 * s)
    ..lineTo(21 * s, 20 * s)
    ..cubicTo(21 * s, 20.55 * s, 20.55 * s, 21 * s, 20 * s, 21 * s)
    ..cubicTo(10.61 * s, 21 * s, 3 * s, 13.39 * s, 3 * s, 4 * s)
    ..cubicTo(3 * s, 3.45 * s, 3.45 * s, 3 * s, 4 * s, 3 * s)
    ..lineTo(7.5 * s, 3 * s)
    ..cubicTo(8.05 * s, 3 * s, 8.5 * s, 3.45 * s, 8.5 * s, 4 * s)
    ..cubicTo(8.5 * s, 5.25 * s, 8.7 * s, 6.45 * s, 9.07 * s, 7.57 * s)
    ..cubicTo(9.18 * s, 7.92 * s, 9.1 * s, 8.31 * s, 8.82 * s, 8.59 * s)
    ..lineTo(6.62 * s, 10.79 * s)
    ..close();

  @override
  bool shouldRepaint(covariant _EnemyPainter old) =>
      old.color != color || old.name != name;
}

// ═════════════════════════════════════════════════════════════════════
// RUTA FADE — la transición del bautismo (v6.8.6).
//
// Lo que pidió el Director: «quiero que la transición hacia el enemigo
// sea suave y profesional, no con popups de flechas ni cortes bruscos»
// y «una transición suave, no un corte brusco, entre la pantalla de
// fuego y la homescreen». MaterialPageRoute desliza desde la derecha
// (= corte brusco en nuestro lenguaje visual). Esta ruta DISUELVE la
// pantalla nueva desde negro con un ascenso sutil de 6px — el mismo
// vocabulario de movimiento que los reveals internos (fade + rise).
// ═════════════════════════════════════════════════════════════════════

Route<T> ddpFadeRoute<T>(Widget screen, {int durationMs = 480}) {
  return PageRouteBuilder<T>(
    transitionDuration: Duration(milliseconds: durationMs),
    reverseTransitionDuration: Duration(milliseconds: durationMs),
    pageBuilder: (context, animation, _) => screen,
    transitionsBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.008),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
