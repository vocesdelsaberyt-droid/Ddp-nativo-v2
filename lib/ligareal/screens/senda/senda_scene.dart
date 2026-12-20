// ═══ LA SENDA · LA HOGUERA CINEMÁTICA (ob-scene 1:1) ═══
// El teatro por capas del canon v37.1: cielo → suelo en perspectiva →
// neblina → pira con bloom → humo → fuegos con su banco → las rocas del
// frente. v37.3: EL ANILLO DE PIEDRAS + TU LEÑA (el leño vuela).
// Tamaños y posiciones EXACTOS del CSS (ob-* 5809-6067 del canon).
import 'dart:math' as math;
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../engine/flame.dart';

const double kSceneW = 340;
const double kSceneH = 238;

double _piraS(double ring) => (ring * 2.9).roundToDouble();
double _miniS(double ring) => (ring * 3.15).roundToDouble();

// ── utilidades ──
/// matriz de color: brillo × saturación (el filter CSS de los asientos).
ColorFilter _bsFilter(double brightness, double saturation) {
  const lumR = .213, lumG = .715, lumB = .072;
  final s = saturation, i = 1 - s;
  final sr = lumR * i, sg = lumG * i, sb = lumB * i;
  return ColorFilter.matrix(<double>[
    (sr + s) * brightness, sg * brightness, sb * brightness, 0, 0,
    sr * brightness, (sg + s) * brightness, sb * brightness, 0, 0,
    sr * brightness, sg * brightness, (sb + s) * brightness, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

/// gradiente radial ELÍPTICO: escala el lienzo (1, ry/rx) alrededor del
/// centro y pinta EXACTAMENTE el rect device [rect] — el mapa inverso
/// (y_local = cy + (y - cy)/k) cubre SIEMPRE todo el rect, hiciera lo
/// que hiciera la escala (la versión anterior dejaba franjas sin pintar:
/// el aura superior de la senda y las neblinas perdían la mitad).
void ellipticalRadial(Canvas canvas, Rect rect, Offset c, double rx,
    double ry, List<Color> colors, List<double> stops) {
  final k = ry / rx;
  final p = Paint()
    ..shader = ui.Gradient.radial(c, rx, colors, stops, TileMode.clamp);
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(1, k);
  canvas.translate(-c.dx, -c.dy);
  canvas.drawRect(
      Rect.fromLTRB(
          rect.left,
          rect.top == c.dy ? c.dy : c.dy + (rect.top - c.dy) / k,
          rect.right,
          rect.bottom == c.dy ? c.dy : c.dy + (rect.bottom - c.dy) / k),
      p);
  canvas.restore();
}

class _EmberSpec {
  final double xPct, dx, delay, h;
  const _EmberSpec(this.xPct, this.dx, this.delay, this.h);
}

// las 11 brasas del markup (x%, dx, delay s, altura px)
const _kEmbers = <_EmberSpec>[
  _EmberSpec(38, -6, 0, 140), _EmberSpec(46, 5, 1.4, 140),
  _EmberSpec(54, -4, 2.7, 140), _EmberSpec(62, 7, .8, 140),
  _EmberSpec(26, 5, 2, 74), _EmberSpec(74, -6, 1, 70),
  _EmberSpec(44, -8, 3.1, 88), _EmberSpec(57, 6, .5, 84),
  _EmberSpec(34, 9, 3.6, 96), _EmberSpec(68, -7, 2.3, 92),
  _EmberSpec(50, -3, 4.2, 104),
];

// los 7 destellos del ráfaga (bx, by, delay)
const _kBurst = <(double, double, double)>[
  (-88, -126, .02), (-52, -156, .06), (-14, -176, 0), (20, -164, .08),
  (54, -148, .03), (88, -118, .1), (2, -190, .05),
];

class _SeatSpec {
  final String key, name;
  final double fx, cy, sc; // fx = left% del canon · cy = top% × 238
  final int seed;
  final double ring, ev;
  final bool back;
  final double shadowDx; // desplazamiento del .cs (fracción de 54px)
  final double shadowScale;
  const _SeatSpec(this.key, this.name, this.fx, this.cy, this.sc, this.seed,
      this.ring, this.ev,
      {this.back = false, this.shadowDx = -.5, this.shadowScale = 1});
}

const _kSeats = <_SeatSpec>[
  _SeatSpec('marta', 'MARTA', .17, 52.4, .72, 11, 16, .18,
      back: true, shadowDx: -.5, shadowScale: 1.12),
  _SeatSpec('diego', 'DIEGO', .83, 52.4, .72, 23, 15, .12,
      back: true, shadowDx: -.5, shadowScale: 1.12),
  _SeatSpec('ainhoa', 'AINHOA', .27, 123.8, .9, 31, 16, .15,
      shadowDx: -.72, shadowScale: 1),
  _SeatSpec('vera', 'VERA', .73, 123.8, .9, 17, 14, .10,
      shadowDx: -.28, shadowScale: 1),
];

// ═══════════════════ LA ESCENA ═══════════════════
class SendaScene extends StatefulWidget {
  final bool fed; // el leño ya voló
  final int flight; // incrementa para lanzar un vuelo
  const SendaScene({super.key, required this.fed, this.flight = 0});

  @override
  State<SendaScene> createState() => _SendaSceneState();
}

class _SendaSceneState extends State<SendaScene>
    with TickerProviderStateMixin {
  late final AnimationController _breath; // 3.4s
  late final AnimationController _smoke; // 7s
  late final AnimationController _embers; // 4.6s
  late final AnimationController _woodGlow; // 2.8s
  late final AnimationController _ringPulse; // 1.9s

  late final AnimationController _fly; // .64s
  late final AnimationController _flash; // .8s
  late final AnimationController _veil; // .62s
  late final AnimationController _burst; // 1.05s
  late final AnimationController _rugir; // 1s
  final Map<String, AnimationController> _flare = {};

  bool _fedVisual = false;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3400))
      ..repeat(reverse: true);
    _smoke =
        AnimationController(vsync: this, duration: const Duration(seconds: 7))
          ..repeat();
    _embers = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 4600))
      ..repeat();
    _woodGlow = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2800))
      ..repeat(reverse: true);
    _ringPulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1900))
      ..repeat(reverse: true);
    _fly = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 640));
    _flash = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _veil = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 620));
    _burst = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1050));
    _rugir =
        AnimationController(vsync: this, duration: const Duration(seconds: 1));
    for (final s in _kSeats) {
      _flare[s.key] = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 950));
    }
    if (widget.fed) _fedVisual = true;
  }

  @override
  void didUpdateWidget(SendaScene old) {
    super.didUpdateWidget(old);
    if (widget.flight > old.flight && widget.fed && _fly.value == 0) {
      _launchFlight();
    } else if (widget.fed && !old.fed) {
      _fedVisual = true; // alimentado sin vuelo (persistido)
    }
  }

  /// v14.50 · el vuelo del leño, EN CASA — Timers propios cancelados
  /// al morir (los Future.delayed huérfanos filtraban el reloj).
  final List<Timer> _vueloT = [];

  void _launchFlight() {
    _fly.forward(from: 0);
    _vueloT.add(Timer(const Duration(milliseconds: 620), () {
      if (!mounted) return;
      setState(() => _fedVisual = true);
      _flash.forward(from: 0);
      _veil.forward(from: 0);
      _burst.forward(from: 0);
      _rugir.forward(from: 0);
      for (int i = 0; i < _kSeats.length; i++) {
        final c = _flare[_kSeats[i].key]!;
        _vueloT.add(Timer(Duration(milliseconds: 120 + i * 90), () {
          if (mounted) c.forward(from: 0);
        }));
      }
    }));
  }

  @override
  void dispose() {
    for (final t in _vueloT) {
      t.cancel();
    }
    _vueloT.clear();

    for (final c in _flare.values) {
      c.dispose();
    }
    _breath.dispose();
    _smoke.dispose();
    _embers.dispose();
    _woodGlow.dispose();
    _ringPulse.dispose();
    _fly.dispose();
    _flash.dispose();
    _veil.dispose();
    _burst.dispose();
    _rugir.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final piraRing = _fedVisual ? 76.0 : 70.0;
    final piraSide = _piraS(piraRing);
    return LayoutBuilder(builder: (context, constraints) {
      // .ob-scene: width:100% (max 340) — en el teléfono de la casa
      // (393) el paso mide 353 y la escena los LLENA (canon: 331/371)
      final w = constraints.maxWidth.clamp(0.0, 400.0);
      return SizedBox(
        width: w,
        height: kSceneH,
        child: ClipRect(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
            // z0 · cielo + suelo
            const Positioned.fill(child: CustomPaint(painter: _Backdrop())),
            // z2 · asientos del fondo
            _seat(w, _kSeats[0]),
            _seat(w, _kSeats[1]),
            // z2 · el anillo de piedras
            Positioned(
              left: (w - 190) / 2,
              top: kSceneH - 56 - 30,
              child: const SizedBox(
                  width: 190, height: 30, child: CustomPaint(painter: _Stones())),
            ),
            // z3 · las dos nieblas
            Positioned(
                top: 36, left: 0, right: 0, height: 30,
                child: const CustomPaint(painter: _HazeBand(true))),
            Positioned(
                bottom: 44, left: 0, right: 0, height: 26,
                child: const CustomPaint(painter: _HazeBand(false))),
            // z3 · el resplandor
            Positioned(
              left: w / 2 - 84,
              bottom: 26,
              child: AnimatedBuilder(
                animation: _breath,
                builder: (_, __) => CustomPaint(
                    size: const Size(168, 168),
                    painter: _Glow(breath: _breath.value, boost: _fedVisual)),
              ),
            ),
            // z3 · los leños tumbados + el lecho
            Positioned(
                left: 0, bottom: 56, width: w, height: 30,
                child: const CustomPaint(painter: _Logs())),
            Positioned(
              left: w / 2 - 63,
              bottom: 64,
              child: AnimatedBuilder(
                animation: _breath,
                builder: (_, __) => CustomPaint(
                    size: const Size(126, 32),
                    painter: _Bed(breath: _breath.value, fed: _fedVisual)),
              ),
            ),
            // z4 · LA PIRA — la llama grande
            Positioned(
              left: w / 2 - piraSide / 2,
              bottom: -4,
              child: AnimatedBuilder(
                animation: _rugir,
                builder: (_, __) {
                  final t = _rugir.value;
                  final scale = _fedVisual && t > 0 ? _rugirScale(t) : 1.0;
                  // drop-shadow del canon: 12px↔20px de blur (σ = R/2)
                  final shadow = _fedVisual
                      ? const Color(0xB8FFA03C)
                      : const Color(0x6BFF9632);
                  final sigma = _fedVisual ? 10.0 : 6.0;
                  FlameView make() => FlameView(
                        key: ValueKey('pira$_fedVisual'),
                        spec: FlameSpec(
                            ring: piraRing, seed: 7, ev: _fedVisual ? .5907 : .6),
                      );
                  return Transform.scale(
                    scale: scale,
                    child: Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.passthrough,
                      children: [
                        Positioned.fill(
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                                sigmaX: sigma, sigmaY: sigma),
                            child: ColorFiltered(
                              colorFilter:
                                  ColorFilter.mode(shadow, BlendMode.srcIn),
                              child: make(),
                            ),
                          ),
                        ),
                        make(),
                      ],
                    ),
                  );
                },
              ),
            ),
            // z4 · el humo
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _smoke,
                builder: (_, __) => CustomPaint(
                    size: Size(w, kSceneH),
                    painter: _Smoke(phase: _smoke.value, w: w)),
              ),
            ),
            // z5 · asientos del medio
            _seat(w, _kSeats[2]),
            _seat(w, _kSeats[3]),
            // z5 · TU LEÑA — espera su vuelo
            Positioned(
              left: w * .61,
              bottom: 8,
              child: Transform.scale(
                scale: 1.18,
                alignment: Alignment.bottomLeft,
                child: AnimatedBuilder(
                  animation: _woodGlow,
                  builder: (_, __) => CustomPaint(
                      size: const Size(58, 30),
                      painter:
                          _Wood(glow: _woodGlow.value, fed: _fedVisual)),
                ),
              ),
            ),
            // z6 · TÚ
            _youSeat(w),
            // z7 · el leño que vuela
            Positioned(
              left: w * .61,
              bottom: 22,
              child: AnimatedBuilder(
                animation: _fly,
                builder: (_, __) => CustomPaint(
                    size: const Size(48, 14),
                    painter: _FlyLog(t: _fly.value)),
              ),
            ),
            // z6 · el flash
            Positioned(
              left: w / 2 - 85,
              bottom: 25,
              child: AnimatedBuilder(
                animation: _flash,
                builder: (_, __) => CustomPaint(
                    size: const Size(170, 170),
                    painter: _Flash(t: _flash.value)),
              ),
            ),
            // z6 · el velo
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _veil,
                builder: (_, __) => CustomPaint(
                    painter: _Veil(
                        a: _veil.isAnimating ? _veilCurve(_veil.value) : 0)),
              ),
            ),
            // z7 · la ráfaga
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _burst,
                builder: (_, __) => CustomPaint(
                    painter: _Burst(t: _burst.value, w: w)),
              ),
            ),
            // z7 · las brasas que suben
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _embers,
                builder: (_, __) => CustomPaint(
                    painter: _Embers(phase: _embers.value, w: w)),
              ),
            ),
            // z8 · la viñeta
            const Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _Vignette()))),
          ],
        ),
      ),
      );
    });
  }

  double _rugirScale(double t) {
    if (t < .3) return 1 + .28 * (t / .3);
    if (t < .52) return 1.28 - .22 * ((t - .3) / .22);
    if (t < .7) return 1.06 + .08 * ((t - .52) / .18);
    return 1.14 - .04 * ((t - .7) / .3);
  }

  double _veilCurve(double t) => t < .24 ? t / .24 : (1 - t) / .76;

  Widget _seat(double w, _SeatSpec s) {
    final flareC = _flare[s.key]!;
    final fed = _fedVisual;
    final ring = fed ? s.ring + 2 : s.ring;
    final ev = fed ? .516 : s.ev;
    return Positioned.fromRect(
      rect: Rect.fromCenter(
          center: Offset(w * s.fx, s.cy), width: 96, height: 128),
      child: AnimatedBuilder(
        animation: flareC,
        builder: (context, _) {
          final flaring = flareC.isAnimating;
          Widget flame = SizedBox(
            width: _miniS(ring),
            height: _miniS(ring),
            child: FlameView(
                key: ValueKey('${s.key}$fed'),
                spec: FlameSpec(
                    ring: ring, seed: s.seed, ev: ev, mini: true)),
          );
          if (flaring) {
            flame = Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                flame,
                Positioned(
                    bottom: 2,
                    child: CustomPaint(
                        size: const Size(56, 56),
                        painter: _Halo(t: flareC.value))),
              ],
            );
          }
          Widget body = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              flame,
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(s.name,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 9.6,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: const Color(0xFFFFEFD2),
                      shadows: const [
                        Shadow(color: Color(0xF2000000), blurRadius: 5),
                        Shadow(color: Color(0x6BFF9628), blurRadius: 16),
                      ],
                    )),
              ),
              const SizedBox(height: 2),
              SizedBox(
                  width: 54,
                  height: 24,
                  child: CustomPaint(
                      painter:
                          _Bench(dx: s.shadowDx, scale: s.shadowScale))),
            ],
          );
          // profundidad (filter CSS): back blur .85 brillo .72 · mid blur .5 brillo .88
          if (s.back) {
            body = ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                  sigmaX: flaring ? 0 : .85, sigmaY: flaring ? 0 : .85),
              child: ColorFiltered(
                colorFilter: flaring ? _bsFilter(1.06, 1.06) : _bsFilter(.72, .9),
                child: body,
              ),
            );
          } else {
            body = ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                  sigmaX: flaring ? 0 : .5, sigmaY: flaring ? 0 : .5),
              child: ColorFiltered(
                colorFilter: flaring ? _bsFilter(1.04, 1) : _bsFilter(.88, 1),
                child: body,
              ),
            );
          }
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (!flareC.isAnimating) flareC.forward(from: 0);
            },
            child: Center(
              child: Transform.scale(scale: s.sc, child: body),
            ),
          );
        },
      ),
    );
  }

  Widget _youSeat(double w) {
    final fed = _fedVisual;
    final ring = fed ? 14.0 : 10.0;
    final ev = fed ? .214 : .09;
    return Positioned.fromRect(
      rect: Rect.fromCenter(
          center: Offset(w * .5, kSceneH * .84), width: 96, height: 128),
      child: Center(
        child: Transform.scale(
          scale: 1.08,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  SizedBox(
                    width: _miniS(ring),
                    height: _miniS(ring),
                    child: FlameView(
                        key: ValueKey('you$fed'),
                        spec: FlameSpec(
                            ring: ring, seed: 5, ev: ev, cap: .5, mini: true)),
                  ),
                  Positioned(
                    bottom: -8,
                    child: AnimatedBuilder(
                      animation: _ringPulse,
                      builder: (_, __) => CustomPaint(
                          size: const Size(44, 16),
                          painter: _YouRing(pulse: _ringPulse.value)),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text('TÚ',
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 9.6,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      color: const Color(0xFFFFD166),
                      shadows: const [
                        Shadow(color: Color(0x8CFFB53D), blurRadius: 10),
                      ],
                    )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════ pintores ═══════════════════

class _Backdrop extends CustomPainter {
  const _Backdrop();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // ── el cielo primero (.ob-sky, bajo .ob-floor en el DOM) — capas en
    //    orden CSS: la PRIMERA es la de arriba → linear · aurora oscura ·
    //    aurora cálida (la cálida, la última pintada, es la que manda) ──
    final sky = Paint()
      ..shader = ui.Gradient.linear(Offset(w / 2, 0), Offset(w / 2, h), [
        const Color(0xEB0F0C0A),
        const Color(0x660B0807),
        Colors.transparent,
        Colors.transparent
      ], const [0, .26, .58, 1]);
    canvas.drawRect(Offset.zero & size, sky);
    // radial(150% 120% at 50% -34%, rgba(58,52,46,.42), transparent 62%)
    ellipticalRadial(
        canvas,
        Offset.zero & size,
        Offset(w / 2, -h * .34),
        w * 1.5,
        h * 1.2,
        [const Color(0x6B3A342E), Colors.transparent],
        const [0, .62]);
    // radial(120% 92% at 50% 112%, rgba(255,120,30,.15), transparent 56%)
    ellipticalRadial(
        canvas,
        Offset.zero & size,
        Offset(w / 2, h * 1.12),
        w * 1.2,
        h * .92,
        [const Color(0x26FF781E), Colors.transparent],
        const [0, .56]);

    // ── el suelo (ob-floor 312×88, bottom 2) — SOBRE el cielo ──
    final floor = Rect.fromLTWH((w - 312) / 2, h - 2 - 88, 312, 88);
    // radial(ellipse 64% 58% at 50% 64%, …) — % del suelo: rx 200 · ry 51
    ellipticalRadial(
        canvas,
        floor,
        Offset(floor.width / 2, floor.top + 88 * .64),
        312 * .64,
        88 * .58,
        [const Color(0x38FF8A1F), const Color(0x177A2A0E), Colors.transparent],
        const [0, .52, .76]);
    // radial(ellipse 100% 100% at 50% 100%, …) — rx 312 · ry 88
    ellipticalRadial(canvas, floor, Offset(floor.width / 2, floor.bottom), 312,
        88, [const Color(0x992C1A11), Colors.transparent], const [0, .72]);
    // los aros del suelo (perspectiva): bandas 67.4-71.5% del radio del
    // gradiente CSS (ellipse Wpx Hpx) — pico .11 en el 69%: aros FINOS y
    // CERCANOS (el radio es el 69% del declarado, no el 100%: medido, el
    // canon dibuja aros ~104×29, no 154×42)
    void ring(double rx, double ry, double cy, Color col) {
      final k = .6945; // pico de la banda (69%)
      final band = .041 * rx; // 71.5% − 67.4%
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = band
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1)
        ..color = col;
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(floor.width / 2, cy),
              width: rx * k * 2,
              height: ry * k * 2),
          p);
    }

    ring(154, 42, floor.top + 88 * .66, const Color(0x1CFFA858));
    ring(124, 31, floor.top + 88 * .76, const Color(0x17FFA858));
    ring(96, 22, floor.top + 88 * .86, const Color(0x14FFA858));
  }

  @override
  bool shouldRepaint(covariant _Backdrop old) => false;
}

class _HazeBand extends CustomPainter {
  final bool isA;
  const _HazeBand(this.isA);
  @override
  void paint(Canvas canvas, Size size) {
    // CSS: hz-a = radial(58% 100% at 50% 62%) sobre una banda de 30px;
    //      hz-b = radial(70% 100% at 50% 58%) sobre 26px. Elipse rx=% del
    // ANCHO de la banda · ry=100% del ALTO (no un círculo gigante: el
    // canon es un velo BAJO y pegado a su franja)
    if (isA) {
      ellipticalRadial(canvas, Offset.zero & size,
          Offset(size.width / 2, size.height * .62),
          size.width * .58, size.height,
          [const Color(0x4DD48A4C), Colors.transparent], const [0, .72]);
    } else {
      ellipticalRadial(canvas, Offset.zero & size,
          Offset(size.width / 2, size.height * .58),
          size.width * .70, size.height,
          [const Color(0x2BFF9642), Colors.transparent], const [0, .74]);
    }
  }

  @override
  bool shouldRepaint(covariant _HazeBand old) => isA != old.isA;
}

class _Bed extends CustomPainter {
  final double breath;
  final bool fed;
  const _Bed({required this.breath, required this.fed});
  @override
  void paint(Canvas canvas, Size size) {
    // .ob-bed 126×32, border-radius 50% → ELIPSE 126×32 recortando el
    // gradiente radial (ellipse at 50% 58%: rx≈63 · ry≈18.6, farthest-corner).
    // Respira (scale 1→1.05; fed 1→1.07) y sus DOS box-shadows viven
    // DETRÁS: 0 0 34px rgba(255,138,31,.55) · 0 0 90px rgba(255,110,30,.3)
    // (fed: 0 0 46px .85 · 0 0 130px .5, saturate 1.35 · brightness 1.18)
    final scale = fed ? 1 + .07 * breath : 1 + .05 * breath;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale, scale);
    canvas.translate(-size.width / 2, -size.height / 2);

    // los box-shadows: BLUR de la SILUETA (CSS 0 0 34px = σ17 sobre la
    // elipse 126×32 tal cual — no un óvalo hinchado). fed: 46px/130px
    final bedRect = Rect.fromLTWH(0, 0, size.width, size.height);
    final shA = Paint()
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, fed ? 23.0 : 17.0)
      ..color = fed ? const Color(0xD9FF8A1F) : const Color(0x8CFF8A1F);
    canvas.drawOval(bedRect, shA);
    final shB = Paint()
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, fed ? 65.0 : 45.0)
      ..color = fed ? const Color(0x80FF5A14) : const Color(0x4DFF6E1E);
    canvas.drawOval(bedRect, shB);

    // el lecho: elipse 126×32 con el gradiente radial del canon
    // (fed = filter:saturate(1.35) brightness(1.18) — la MISMA lista de
    // colores pasada por la matriz, no colores inventados)
    final cy = size.height * .58;
    final colors = const [
      Color(0xFFFFE9B8),
      Color(0xFFFFD166),
      Color(0xFFFF8A1F),
      Color(0x99C83C12),
      Colors.transparent
    ];
    final bed = bedRect;
    final p = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2) // filter:blur(1.2px)
      ..colorFilter = fed ? _bsFilter(1.18, 1.35) : null
      ..shader = ui.Gradient.radial(
          Offset(size.width / 2, cy), size.width * .52, colors,
          const [0, .22, .48, .68, .94], TileMode.clamp);
    canvas.save();
    canvas.translate(size.width / 2, cy);
    canvas.scale(1, cy / (size.width * .52));
    canvas.translate(-size.width / 2, -cy);
    canvas.drawOval(bed, p);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Bed old) =>
      old.breath != breath || old.fed != fed;
}

class _Glow extends CustomPainter {
  final double breath;
  final bool boost;
  const _Glow({required this.breath, required this.boost});
  @override
  void paint(Canvas canvas, Size size) {
    final opacity = boost ? 1.0 : .78 + .22 * breath;
    final scale = boost ? 1.28 : 1.0;
    canvas.save();
    canvas.translate(size.width / 2, size.height * .66);
    canvas.scale(scale, scale);
    // CSS radial-gradient(circle at 50% 66%): radio = farthest-corner
    // de una caja 168×168 → sqrt(84² + 110.88²) ≈ 139
    final r = 139.0;
    final p = Paint()
      ..shader = ui.Gradient.radial(Offset.zero, r, [
        Color(0xFFFFC468).withValues(alpha: .4 * opacity),
        Color(0xFFFF781E).withValues(alpha: .17 * opacity),
        Colors.transparent
      ], const [0, .42, .68], TileMode.clamp);
    canvas.drawCircle(Offset.zero, r, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Glow old) =>
      old.breath != breath || old.boost != boost;
}

/// los tres leños tumbados (ob-log l1/l2/l3). l3 nace con el fuego.
class _Logs extends CustomPainter {
  const _Logs();
  @override
  void paint(Canvas canvas, Size size) {
    void log(double cx, double bottom, double wLog, double hLog, double rot) {
      canvas.save();
      canvas.translate(cx, size.height - bottom);
      canvas.rotate(rot * math.pi / 180);
      final r = Rect.fromCenter(
          center: Offset(0, -hLog / 2), width: wLog, height: hLog);
      final p = Paint()
        ..shader = const LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xFF33190B), Color(0xFF0C0603)])
            .createShader(r);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(4)), p);
      final top = Paint()
        ..color = const Color(0x80FF7828)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
          Offset(-wLog / 2 + 3, -hLog + 1.5), Offset(wLog / 2 - 3, -hLog + 1.5), top);
      canvas.restore();
    }
    log(size.width / 2 - 55, 30, 46, 10, 9);
    log(size.width / 2 + 55, 30, 46, 10, -9);
    log(size.width / 2 - 20, 22, 40, 9, -3);
  }

  @override
  bool shouldRepaint(covariant _Logs old) => false;
}

class _Smoke extends CustomPainter {
  final double phase;
  final double w;
  const _Smoke({required this.phase, required this.w});
  @override
  void paint(Canvas canvas, Size size) {
    const durs = [0.0, 2.3, 4.6];
    const sxs = [-20.0, 2.0, 20.0];
    for (int i = 0; i < 3; i++) {
      final t = (phase - durs[i] / 7) % 1.0;
      final dx = -8 + 22 * t + sxs[i];
      final dy = 8 - 126 * t;
      final sc = .55 + 1.1 * t;
      final rot = -5 + 13 * t;
      canvas.save();
      canvas.translate(w / 2 + dx, kSceneH - 80 + dy);
      canvas.rotate(rot * math.pi / 180);
      canvas.scale(sc, sc);
      final p = Paint()
        ..shader = const LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [
                  Color(0x007C6454),
                  Color(0x267C6454),
                  Color(0x0D5E4A3E),
                  Colors.transparent
                ])
            .createShader(const Rect.fromLTWH(-13, -46, 26, 46));
      canvas.drawOval(const Rect.fromLTWH(-13, -46, 26, 46), p);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _Smoke old) => old.phase != phase;
}

class _Stones extends CustomPainter {
  const _Stones();
  @override
  void paint(Canvas canvas, Size size) {
    final sh = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
      ..color = const Color(0x42968474);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width / 2, size.height - 8),
            width: size.width * .72,
            height: 16),
        sh);
    void stone(double left, double bottom, double w, double h, double rot,
        double bright) {
      canvas.save();
      canvas.translate(left, size.height - bottom);
      canvas.rotate(rot * math.pi / 180);
      final r = Rect.fromLTWH(0, -h, w, h);
      final p = Paint()
        ..shader = LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF3A2C20).withValues(alpha: bright),
                  Color(0xFF1E150D).withValues(alpha: bright),
                  Color(0xFF0C0805).withValues(alpha: bright),
                ])
            .createShader(r);
      final path = _blob(r);
      canvas.drawShadow(path, Colors.black, 2, false);
      canvas.drawPath(path, p);
      final rim = Paint()
        ..color = Color(0x52FF963C).withValues(alpha: bright)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawPath(_topArc(r), rim);
      canvas.restore();
    }
    stone(0, 9, 26, 15, -15, 1);
    stone(28, 0, 15, 9, 12, .86);
    stone(48, -3, 20, 11, -5, .74);
    stone(size.width - 60, -2, 14, 8, 9, .86);
    stone(size.width - 45, 2, 21, 12, -8, 1);
    stone(size.width - 24, 10, 24, 14, 14, .86);
  }

  ui.Path _blob(Rect r) {
    final p = ui.Path()..moveTo(r.left + r.width * .10, r.top);
    p.lineTo(r.right - r.width * .08, r.top + r.height * .05);
    p.quadraticBezierTo(
        r.right + r.width * .06, r.top + r.height * .45, r.right - r.width * .06, r.bottom - r.height * .08);
    p.quadraticBezierTo(
        r.right - r.width * .3, r.bottom + r.height * .1, r.left + r.width * .2, r.bottom - r.height * .04);
    p.quadraticBezierTo(
        r.left - r.width * .06, r.bottom - r.height * .5, r.left + r.width * .10, r.top);
    p.close();
    return p;
  }

  ui.Path _topArc(Rect r) => ui.Path()
    ..moveTo(r.left + r.width * .12, r.top + 1.4)
    ..quadraticBezierTo(r.left + r.width * .5, r.top - 1, r.right - r.width * .12, r.top + 1.4);

  @override
  bool shouldRepaint(covariant _Stones old) => false;
}

class _Wood extends CustomPainter {
  final double glow;
  final bool fed;
  const _Wood({required this.glow, required this.fed});
  @override
  void paint(Canvas canvas, Size size) {
    final sh = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5)
      ..color = const Color(0x9E000000);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width * .55, size.height - 3),
            width: size.width * .84,
            height: 13),
        sh);
    if (!fed) {
      final g = Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
        ..color = Color.lerp(
            const Color(0x29FF963C), const Color(0x66FFAA50), glow)!;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(4, 4, 48, 22), const Radius.circular(9)),
          g);
    }
    void log(double left, double bottom, double w, double h, double rot,
        {bool visible = true, double capW = 12}) {
      if (!visible) return;
      canvas.save();
      canvas.translate(left, size.height - bottom);
      canvas.rotate(rot * math.pi / 180);
      final r = Rect.fromLTWH(0, -h, w, h);
      final p = Paint()
        ..shader = const LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xFF7E4C24), Color(0xFF57300F), Color(0xFF2C1606)])
            .createShader(r);
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.elliptical(9, h * .45)), p);
      final vein = Paint()
        ..color = const Color(0x57140802)
        ..strokeWidth = 1.4;
      for (double x = 5; x < w - 6; x += 6) {
        canvas.drawLine(Offset(x, -h + 1), Offset(x + 1.2, -1), vein);
      }
      final top = Paint()
        ..color = const Color(0x85FF963C)
        ..strokeWidth = 1.6;
      canvas.drawLine(Offset(2, -h + 1), Offset(w - 2, -h + 1), top);
      final capR = Rect.fromLTWH(
          w - 1, -h * .93, capW, h * .86);
      final cap = Paint()
        ..shader = ui.Gradient.radial(
            Offset(capR.left + capR.width * .42, capR.top + capR.height * .46),
            capW,
            const [
              Color(0xFFF5C995), Color(0xFFD69A55), Color(0xFFB4762F),
              Color(0xFF8A5320), Color(0xFF5C3212)
            ],
            const [0, .24, .42, .62, .82],
            TileMode.clamp);
      canvas.drawOval(capR, cap);
      canvas.restore();
    }
    log(0, 0, 42, 13, -10, visible: !fed); // w1 se va con el fuego
    log(16, 13, 34, 11, 6);
    log(size.width - 26, 4, 26, 10, -4, capW: 9);
  }

  @override
  bool shouldRepaint(covariant _Wood old) =>
      old.glow != glow || old.fed != fed;
}

class _FlyLog extends CustomPainter {
  final double t;
  const _FlyLog({required this.t});
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    double opacity;
    if (t < .16) {
      opacity = t / .16;
    } else if (t > .74) {
      opacity = (1 - t) / .26;
    } else {
      opacity = 1;
    }
    final e = _bezier(t);
    final dx = -68 * e, dy = -88 * e;
    final rot = -10 - 195 * e;
    final sc = .9 + .18 * e;
    canvas.save();
    canvas.translate(dx + size.width / 2, dy + size.height / 2);
    canvas.rotate(rot * math.pi / 180);
    canvas.scale(sc, sc);
    final r = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height);
    final gl = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5)
      ..color = Color(0x8CFF7828).withValues(alpha: opacity);
    canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.elliptical(9, 6)), gl);
    final p = Paint()
      ..shader = const LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF7A4A22), Color(0xFF57300F), Color(0xFF2C1606)])
          .createShader(r);
    canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.elliptical(9, size.height * .45)), p);
    final top = Paint()
      ..color = const Color(0x99FFAA46)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(-size.width / 2 + 2, -size.height / 2 + 1.5),
        Offset(size.width / 2 - 2, -size.height / 2 + 1.5), top);
    final capR = Rect.fromCenter(
        center: Offset(size.width / 2 - 5, 0), width: 13, height: size.height * .86);
    final cap = Paint()
      ..shader = ui.Gradient.radial(
          Offset(capR.left + capR.width * .42, capR.top + capR.height * .46),
          10,
          const [
            Color(0xFFF5C995), Color(0xFFD69A55), Color(0xFFB4762F),
            Color(0xFF8A5320), Color(0xFF5C3212)
          ],
          const [0, .24, .42, .62, .82],
          TileMode.clamp);
    canvas.drawOval(capR, cap);
    canvas.restore();
  }

  double _bezier(double t) {
    final u = 1 - t;
    return 3 * t * u * u * .32 + 3 * t * t * u * .68 + t * t * t;
  }

  @override
  bool shouldRepaint(covariant _FlyLog old) => old.t != t;
}

class _Flash extends CustomPainter {
  final double t;
  const _Flash({required this.t});
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    double opacity = t < .22 ? t / .22 : (1 - t) / .78;
    final sc = .3 + 1.2 * t;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(sc, sc);
    final p = Paint()
      ..shader = ui.Gradient.radial(Offset.zero, size.width / 2, [
        Color(0xF2FFFCF0).withValues(alpha: opacity),
        Color(0x6BFFA03C).withValues(alpha: opacity),
        Colors.transparent
      ], const [0, .38, .72], TileMode.clamp);
    canvas.drawCircle(Offset.zero, size.width / 2, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Flash old) => old.t != t;
}

class _Veil extends CustomPainter {
  final double a;
  const _Veil({required this.a});
  @override
  void paint(Canvas canvas, Size size) {
    if (a <= 0) return;
    final p = Paint()
      ..blendMode = BlendMode.screen
      ..shader = ui.Gradient.radial(
          Offset(size.width / 2, size.height * .54), size.width * .78, [
        Color(0x80FF8A1F).withValues(alpha: a),
        Color(0x29FF5A14).withValues(alpha: a),
        Colors.transparent
      ], const [0, .55, .82], TileMode.clamp);
    canvas.drawRect(Offset.zero & size, p);
  }

  @override
  bool shouldRepaint(covariant _Veil old) => old.a != a;
}

class _Burst extends CustomPainter {
  final double t;
  final double w;
  const _Burst({required this.t, required this.w});
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    for (int i = 0; i < _kBurst.length; i++) {
      final (bx, by, delay) = _kBurst[i];
      final local = t * 1.05 - delay;
      if (local <= 0) continue;
      final lt = (local / .95).clamp(0.0, 1.0);
      final opacity = lt < .16 ? lt / .16 : (1 - lt) / .84;
      final e = 1 - math.pow(1 - lt, 2.2).toDouble();
      final x = w / 2 + bx * e;
      final y = kSceneH - 96 + by * e;
      final sc = .4 + .75 * lt;
      final p = Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 4 * sc, [
          Color(0xFFFFF8E8).withValues(alpha: opacity),
          Color(0xFFFFB53D).withValues(alpha: opacity * .8),
          Color(0x66FF781E).withValues(alpha: opacity * .3),
          Colors.transparent
        ], const [0, .42, .66, 1], TileMode.clamp);
      canvas.drawCircle(Offset(x, y), 4 * sc, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Burst old) => old.t != t;
}

class _Embers extends CustomPainter {
  final double phase;
  final double w;
  const _Embers({required this.phase, required this.w});
  @override
  void paint(Canvas canvas, Size size) {
    for (final e in _kEmbers) {
      final t = (phase - e.delay / 4.6) % 1.0;
      double opacity;
      if (t < .12) {
        opacity = .95 * (t / .12);
      } else if (t < .7) {
        opacity = .95 - .25 * ((t - .12) / .58);
      } else {
        opacity = .7 * (1 - (t - .7) / .3);
      }
      final x = w * e.xPct / 100 + e.dx * t;
      final y = kSceneH - 78 - e.h * t;
      final sc = .7 + .4 * t;
      final p = Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 2.4 * sc, [
          Color(0xFFFFE9B8).withValues(alpha: opacity),
          Color(0xFFFFB53D).withValues(alpha: opacity * .85),
          Color(0x00FF8A1F).withValues(alpha: opacity * .2),
        ], const [0, .55, 1], TileMode.clamp);
      canvas.drawCircle(Offset(x, y), 2.4 * sc, p);
    }
  }

  @override
  bool shouldRepaint(covariant _Embers old) => old.phase != phase;
}

class _Vignette extends CustomPainter {
  const _Vignette();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..shader = ui.Gradient.radial(Offset(w / 2, h * .42), w * .72,
          [Colors.transparent, const Color(0x85060302)], const [.56, 1]);
    canvas.drawRect(Offset.zero & size, p);
    final top = Paint()
      ..shader = const LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0x57080504), Colors.transparent])
          .createShader(Rect.fromLTWH(0, 0, w, h * .15 + 1));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * .15 + 1), top);
    final bot = Paint()
      ..shader = const LinearGradient(
              begin: Alignment.bottomCenter, end: Alignment.topCenter,
              colors: [Color(0x99080504), Colors.transparent])
          .createShader(Rect.fromLTWH(0, h * .83, w, h * .17 + 1));
    canvas.drawRect(Rect.fromLTWH(0, h * .83, w, h * .17 + 1), bot);
    _rock(canvas, Rect.fromLTWH(-6, h - 42, 112, 46), -8,
        const Color(0xFF241611), const Color(0xFF0A0605), .58, .42);
    _rock(canvas, Rect.fromLTWH(w - 92, h - 36, 98, 40), 7,
        const Color(0xFF221510), const Color(0xFF0A0605), .45, .55);
  }

  void _rock(Canvas canvas, Rect r, double rot, Color a, Color b,
      double radA, double radB) {
    canvas.save();
    canvas.translate(r.center.dx, r.center.dy);
    canvas.rotate(rot * math.pi / 180);
    final rr = Rect.fromCenter(
        center: Offset.zero, width: r.width, height: r.height);
    final p = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5)
      ..shader = LinearGradient(colors: [a, b]).createShader(rr);
    final path = ui.Path()
      ..moveTo(rr.left + rr.width * radA, rr.top)
      ..lineTo(rr.right - rr.width * radB, rr.top)
      ..quadraticBezierTo(
          rr.right + 4, rr.center.dy, rr.right - rr.width * .1, rr.bottom - 4)
      ..quadraticBezierTo(
          rr.center.dx, rr.bottom + 6, rr.left + rr.width * .12, rr.bottom - 2)
      ..quadraticBezierTo(
          rr.left - 4, rr.center.dy, rr.left + rr.width * radA, rr.top)
      ..close();
    canvas.drawPath(path, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Vignette old) => false;
}

class _Halo extends CustomPainter {
  final double t;
  const _Halo({required this.t});
  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final opacity = t < .3 ? t / .3 : (1 - t) / .7;
    final sc = .4 + 1.1 * t;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(sc, sc);
    final p = Paint()
      ..shader = ui.Gradient.radial(Offset.zero, size.width / 2, [
        Color(0x80FFE9B8).withValues(alpha: opacity),
        Color(0x2EFF8A1F).withValues(alpha: opacity),
        Colors.transparent
      ], const [0, .45, .72], TileMode.clamp);
    canvas.drawCircle(Offset.zero, size.width / 2, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Halo old) => old.t != t;
}

class _Bench extends CustomPainter {
  final double dx, scale;
  const _Bench({required this.dx, required this.scale});
  @override
  void paint(Canvas canvas, Size size) {
    // sombra de contacto (ob-seat .cs) — 54×13, difuminada
    final sh = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.7)
      ..color = const Color(0x9E000000);
    canvas.drawOval(
        Rect.fromCenter(
            center:
                Offset(size.width / 2 + 54 * dx, size.height - 3),
            width: 54 * scale,
            height: 13 * scale),
        sh);
    // el banco (ob-seat .sh) — trapecio 38×10
    final r = Rect.fromLTWH(
        (size.width - 38) / 2, size.height - 10 - 10, 38, 10);
    final path = ui.Path()
      ..moveTo(r.left + r.width * .12, r.top)
      ..lineTo(r.right - r.width * .12, r.top)
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..close();
    final p = Paint()
      ..shader = const LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF31261A), Color(0xFF16110C), Color(0xFF0A0806)])
          .createShader(r);
    canvas.drawShadow(path, Colors.black, 3, false);
    canvas.drawPath(path, p);
    final rim = Paint()
      ..color = const Color(0x66FFAA50)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(r.left + r.width * .14, r.top + 1.4),
        Offset(r.right - r.width * .14, r.top + 1.4), rim);
    final dot = Paint()..color = const Color(0x24FF963C);
    canvas.drawCircle(Offset(r.left + r.width * .24, r.top + 4), 2, dot);
    canvas.drawCircle(Offset(r.left + r.width * .56, r.top + 6), 1.6, dot);
    canvas.drawCircle(Offset(r.left + r.width * .8, r.top + 3.4), 1.4, dot);
    final foot = Paint()
      ..color = const Color(0x66FF9632)
      ..strokeWidth = 2.2;
    canvas.drawLine(Offset(r.left + r.width * .18, r.bottom - .6),
        Offset(r.right - r.width * .18, r.bottom - .6), foot);
  }

  @override
  bool shouldRepaint(covariant _Bench old) => false;
}

class _YouRing extends CustomPainter {
  final double pulse;
  const _YouRing({required this.pulse});
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width - 3.2,
        height: size.height - 3.2);
    // el resplandor que late (obYouRing)
    final g = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 + 1.5 * pulse
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2)
      ..color = Color(0xFFFFD166)
        .withValues(alpha: (.35 + .35 * pulse) * .5);
    canvas.drawOval(rect, g);
    // canon: inset 0 0 8px rgba(255,138,31,.12) — el interior ARDE tibio
    // (la elipse no es hueca: el fuego de TÚ tiene su cama de brasas)
    final fill = Paint()
      ..shader = ui.Gradient.radial(rect.center, rect.width / 2,
          [const Color(0x1FFF8A1F), Colors.transparent], const [0, 1]);
    canvas.drawOval(rect, fill);
    // el aro punteado (1.6px, dash)
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xA6FFD166);
    for (double a = 0; a < 360; a += 14.5) {
      canvas.drawArc(rect, a * math.pi / 180, 6.3 * math.pi / 180, false, dash);
    }
  }

  @override
  bool shouldRepaint(covariant _YouRing old) => old.pulse != pulse;
}
