// ═══ LA SENDA · LA PISTA de 2 pasos (ob-track 1:1) ═══
// PASO 1 · LA TRIBU — la hoguera cinematográfica y el CTA del leño.
// PASO 2 · TU CAMINO — las tres puertas (v37.8) y la nota NINGUNA CIERRA.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import 'senda_scene.dart';
import 'senda_view.dart';
import '../../../theme/fuego_tokens.dart';

const Color _kCream = Color(0xFFFFF3D9);

/// cubic-bezier(.22,.9,.32,1) del canon.
const Curve _kEaseCanon = Cubic(.22, .9, .32, 1);

class SendaTrack extends StatelessWidget {
  final int step;
  final bool fed;
  final int flight;
  final VoidCallback onCta1;
  const SendaTrack(
      {super.key, required this.step, required this.fed, required this.flight, required this.onCta1});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      // la pista es del DOBLE de ancho (200%) y se desliza: OverflowBox
      // le da su ancho verdadero sin desbordar el fotograma
      return OverflowBox(
        alignment: Alignment.centerLeft,
        minWidth: w * 2,
        maxWidth: w * 2,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: _kEaseCanon,
          transform: Matrix4.translationValues(-w * step.toDouble(), 0, 0),
          width: w * 2,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: w, child: _Paso1(step: step, fed: fed, flight: flight, onCta1: onCta1)),
              SizedBox(width: w, child: _Paso2(step: step)),
            ],
          ),
        ),
      );
    });
  }
}

// ── la entrada escalonada (ob-anim) ──
class _ObAnim extends StatefulWidget {
  final Duration delay;
  final Widget child;
  const _ObAnim({required this.delay, required this.child});
  @override
  State<_ObAnim> createState() => _ObAnimState();
}

class _ObAnimState extends State<_ObAnim>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _started = false;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));
    Future.delayed(widget.delay, () {
      if (mounted) {
        setState(() => _started = true);
        _c.forward();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: _c.value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - _c.value)),
          child: widget.child,
        ),
      ),
    );
  }
}

/// el typewriter del bautismo — 52ms/letra, cursor que late.
class ObTw extends StatefulWidget {
  final String text;
  final bool armed;
  final VoidCallback? onDone;
  const ObTw(this.text, {super.key, required this.armed, this.onDone});
  @override
  State<ObTw> createState() => _ObTwState();
}

class _ObTwState extends State<ObTw> with TickerProviderStateMixin {
  late final AnimationController _type;
  late final AnimationController _blink;
  int _chars = 0;
  bool _done = false;
  bool _cursorOn = true;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _type = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 52 * widget.text.length));
    _type.addListener(() {
      final n = (_type.value * widget.text.length).round();
      if (n != _chars) {
        setState(() => _chars = n);
      }
    });
    _type.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _blink = AnimationController(
            vsync: this, duration: const Duration(milliseconds: 1050))
        ..repeat();
    _maybeStart();
  }

  void _maybeStart() {
    if (widget.armed && !_started) {
      _started = true;
      if (_done) {
        widget.onDone?.call();
        return;
      }
      _arranqueT = Timer(const Duration(milliseconds: 60), () {
        if (mounted && !_done) _type.forward(from: 0);
      });
    }
  }

  @override
  void didUpdateWidget(ObTw old) {
    super.didUpdateWidget(old);
    _maybeStart();
  }

  /// v14.50 · la despedida del cursor y el arranque del teletipo,
  /// EN CASA — Future.delayed huérfanos no: Timers propios,
  /// cancelados al morir (leak real de la app).
  Timer? _cursorT;
  Timer? _arranqueT;

  void _finish() {
    if (_done) return;
    _done = true;
    setState(() => _chars = widget.text.length);
    widget.onDone?.call();
    // el cursor se despide a los 1300ms
    _cursorT = Timer(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => _cursorOn = false);
    });
  }

  @override
  void dispose() {
    _cursorT?.cancel();
    _arranqueT?.cancel();
    _type.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // v14.47 · NUNCA SE DESBORDA — la frase larga se encoge
          // (scaleDown) en vez de romper la caja: Flexible+FittedBox.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(widget.text.substring(0, _chars),
                  style: const TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 25,
                      fontWeight: FontWeight.w300,
                      letterSpacing: -.6,
                      height: 1.18,
                      color: _kCream,
                      shadows: [
                        Shadow(color: Color(0x24FF9628), blurRadius: 26),
                      ])),
            ),
          ),
          if (_cursorOn)
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: AnimatedBuilder(
                animation: _blink,
                builder: (_, __) => Opacity(
                  opacity: _blink.value < .5 ? 1 : 0,
                  child: Container(
                    width: 2,
                    height: 21,
                    decoration: BoxDecoration(
                      color: FColors.flame,
                      borderRadius: BorderRadius.circular(1),
                      boxShadow: [
                        BoxShadow(
                            color: FColors.flameAt(0.9), blurRadius: 9),
                        BoxShadow(
                            color: FColors.flameAt(0.35), blurRadius: 22),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// el revelado suave (tw-wait → tw-in).
class _TwWait extends StatefulWidget {
  final Widget child;
  final bool show;
  const _TwWait({required this.child, required this.show});
  @override
  State<_TwWait> createState() => _TwWaitState();
}

class _TwWaitState extends State<_TwWait>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));
  }

  late final AnimationController _c;
  @override
  void didUpdateWidget(_TwWait old) {
    super.didUpdateWidget(old);
    if (widget.show && !old.show) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // tw-wait: ocupa SU sitio desde el principio (como el canon):
    // la frase no baila mientras se escribe.
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: _c.value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - _c.value)),
          child: widget.child,
        ),
      ),
    );
  }
}

// ═════════ PASO 1 · LA TRIBU ═════════
class _Paso1 extends StatefulWidget {
  final int step;
  final bool fed;
  final int flight;
  final VoidCallback onCta1;
  const _Paso1(
      {required this.step, required this.fed, required this.flight, required this.onCta1});
  @override
  State<_Paso1> createState() => _Paso1State();
}

class _Paso1State extends State<_Paso1> {
  bool _footIn = false;
  /// v14.50 · la espera del pie, EN CASA (Timer cancelable al morir).
  Timer? _footT;

  @override
  void initState() {
    super.initState();
    if (widget.fed) _footIn = true; // re-entrada: el pie ya vive
  }

  @override
  void dispose() {
    _footT?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 114),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ObAnim(
                    delay: const Duration(milliseconds: 20),
                    child: const ObKick('PASO 1 · LA TRIBU'),
                  ),
                  const SizedBox(height: 5),
                  _ObAnim(
                    delay: const Duration(milliseconds: 70),
                    child: ObTw('Nuestro fuego.',
                        armed: widget.step == 0,
                        onDone: () {
                          if (!_footIn) {
                            Future.delayed(const Duration(milliseconds: 680), () {
                              if (mounted) setState(() => _footIn = true);
                            });
                          }
                        }),
                  ),
                  _ObAnim(
                    delay: const Duration(milliseconds: 170),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: SendaScene(
                          key: const ValueKey('scene'),
                          fed: widget.fed,
                          flight: widget.flight),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ob-stepfoot — CTA (margin-top 12 del canon)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 550),
              curve: _kEaseCanon,
              opacity: _footIn ? 1 : 0,
              child: Transform.translate(
                offset: Offset(0, _footIn ? 0 : 8),
                child: ObCta(
                  label: widget.fed ? 'SEGUIR EL CAMINO' : 'ECHAR MI LEÑA AL FUEGO',
                  onTap: widget.onCta1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════ PASO 2 · TU CAMINO ═════════
class _Paso2 extends StatefulWidget {
  final int step;
  const _Paso2({required this.step});
  @override
  State<_Paso2> createState() => _Paso2State();
}

class _Paso2State extends State<_Paso2> {
  bool _typed = false;
  /// v14.50 · la espera de las puertas, EN CASA (Timer cancelable).
  Timer? _doorT;

  @override
  void dispose() {
    _doorT?.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 114),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ObAnim(
                delay: const Duration(milliseconds: 20),
                child: const ObKick('PASO 2 · TU CAMINO')),
            const SizedBox(height: 5),
            _ObAnim(
              delay: const Duration(milliseconds: 70),
              child: ObTw('Elige tu puerta.',
                  armed: widget.step == 1,
                  onDone: () {
                    // cfg.x del canon: las puertas esperan 420ms a la frase
                    _doorT ??= Timer(const Duration(milliseconds: 420), () {
                      if (mounted) setState(() => _typed = true);
                    });
                  }),
            ),
            // las tres puertas — reveladas al terminar la frase (420ms)
            _TwWait(
              show: _typed,
              child: const _Doors(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Doors extends StatelessWidget {
  const _Doors();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // el aura que envuelve las puertas (ob-doors::before)
          Positioned.fill(
            child: _DoorsGlow(),
          ),
          Column(
            children: [
              ObDoor(
                label: 'BUSCAR TRIBU',
                icon: _svgDoorSearch,
                onTap: () => _door(context, 'buscar'),
              ),
              const SizedBox(height: 13),
              ObDoor(
                label: 'TENGO UN CÓDIGO',
                icon: _svgDoorKey,
                onTap: () => _door(context, 'codigo'),
              ),
              const SizedBox(height: 13),
              ObDoor(
                label: 'FORJAR LA MÍA',
                icon: _svgDoorAnvil,
                onTap: () => _door(context, 'forjar'),
              ),
              const SizedBox(height: 11),
              Text('NINGUNA CIERRA',
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 7,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.7,
                      color: Color(0xFFDACFB5),
                      shadows: [
                        Shadow(color: FColors.scrim(0.6), blurRadius: 6),
                      ])),
            ],
          ),
        ],
      ),
    );
  }

  void _door(BuildContext context, String d) {
    final app = AppScope.of(context);
    // la armería limpia el error del código anterior
    if (d == 'buscar') {
      app.obGoScr(ObScr.search);
    } else if (d == 'codigo') {
      app.obGoScr(ObScr.code);
    } else {
      app.obGoScr(ObScr.arma);
    }
  }
}

class _DoorsGlow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // pinta FUERA de sus límites (el Stack no recorta): la caja del
    // ::before es MÁS GRANDE que las puertas (inset -36px -30px -28px)
    return CustomPaint(painter: _DoorsGlowPainter(), size: Size.infinite);
  }
}

class _DoorsGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // ob-doors::before — inset -36px -30px -28px, blur(2px):
    // radial(64% 46% at 50% 38%, rgba(255,150,40,.14), transparent 70%)
    // radial(120% 60% at 50% 108%, rgba(255,120,30,.10), transparent 64%)
    // — elipses relativas a la CAJA EXPANDIDA
    final box = Rect.fromLTRB(-30, -36, size.width + 30, size.height + 28);
    ellipticalRadial(
        canvas,
        box,
        Offset(box.width / 2, box.height * .38),
        box.width * .64,
        box.height * .46,
        [const Color(0x24FF9628), Colors.transparent],
        const [0, .7]);
    ellipticalRadial(
        canvas,
        box,
        Offset(box.width / 2, box.height * 1.08),
        box.width * 1.2,
        box.height * .6,
        [const Color(0x1AFF781E), Colors.transparent],
        const [0, .64]);
  }

  @override
  bool shouldRepaint(covariant _DoorsGlowPainter old) => false;
}

const _svgDoorSearch =
    '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#C9A05C" stroke-width="1.9" stroke-linecap="round"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M20 20l-4.2-4.2"/></svg>';
const _svgDoorKey =
    '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#C9A05C" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="8" cy="8" r="4"/><path d="M11 11l9 9"/><path d="M16.5 16.5l2.5-2.5M19.5 19.5L22 17" transform="translate(-1 -1)"/></svg>';
const _svgDoorAnvil =
    '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#C9A05C" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M3 17.5h18"/><path d="M5 17.5v-2.2c0-.8.6-1.4 1.4-1.5l4.1-.5 2.2-3.6 3.9 1.5c1.5.6 2.4 2 2.4 3.6v2.7"/><path d="M12.5 9.7L11 6.9"/><circle cx="12" cy="5.6" r="1.3"/></svg>';

/// una puerta — remaches, icono, título y chevron.
class ObDoor extends StatefulWidget {
  final String label;
  final String icon;
  final VoidCallback onTap;
  const ObDoor(
      {super.key, required this.label, required this.icon, required this.onTap});
  @override
  State<ObDoor> createState() => _ObDoorState();
}

class _ObDoorState extends State<ObDoor> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final border = _down
        ? FColors.goldAt(0.6)
        : FColors.goldAt(0.22).withValues(alpha: .22);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .97 : 1,
        duration: const Duration(milliseconds: 150),
        curve: const Cubic(.34, 1.56, .64, 1),
        child: Container(
          width: 324,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(
                begin: Alignment(-.3, -1), end: Alignment(.35, 1),
                colors: [Color(0x992C2316), Color(0xCC120E0A)]),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                  color: FColors.scrim(0.4), blurRadius: 22, offset: Offset(0, 10)),
              if (_down)
                BoxShadow(
                    color: FColors.emberAt(0.24), blurRadius: 28),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // los remaches del canto (.riv — 4px, radial FFE9B8→8A6B3A)
              for (final (dx, dy) in const [
                (6.0, 6.0),
                (-6.0, 6.0),
                (6.0, -6.0),
                (-6.0, -6.0)
              ])
                Positioned(
                  left: dx < 0 ? null : dx,
                  right: dx < 0 ? -dx : null,
                  top: dy < 0 ? null : dy,
                  bottom: dy < 0 ? -dy : null,
                  child: const _Rivet(),
                ),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: const LinearGradient(
                          begin: Alignment(-.3, -1), end: Alignment(.35, 1),
                          colors: [Color(0xB33C2F1C), Color(0xE616110B)]),
                      border: Border.all(
                          color: const Color(0x4DC9A05C).withValues(alpha: .3)),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x1AFFE9B8),
                            blurRadius: 0,
                            offset: Offset(0, 1)),
                      ],
                    ),
                    child: Center(child: svg(widget.icon, w: 20, h: 20)),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(widget.label,
                        style: const TextStyle(
                            fontFamily: F.fontDisplay,
                            fontSize: 19,
                            letterSpacing: 2,
                            height: 1,
                            color: _kCream)),
                  ),
                  Opacity(
                    opacity: .8,
                    child: svg(svgChevRight, w: 13, h: 13, color: _kCream),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// el remache del canto (ob-door .riv): 4px, radial #FFE9B8→#8A6B3A 70%.
class _Rivet extends StatelessWidget {
  const _Rivet();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-.3, -.2),
          colors: [Color(0xFFFFE9B8), Color(0xFF8A6B3A)],
          stops: [0, .7],
        ),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.8), blurRadius: 2, offset: Offset(0, 1)),
        ],
      ),
    );
  }
}
