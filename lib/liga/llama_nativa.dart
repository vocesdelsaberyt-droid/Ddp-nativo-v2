// lib/liga/llama_nativa.dart
// ═══════════════════════════════════════════════════════════════════
// v13.14.0 «LA LIGA ESPEJO» — EL MOTOR DEL FUEGO, PUERTO EXACTO.
//
// El Director: «el HTML es el prototipo y quiero que sea una réplica
// 1 a 1». Este archivo es el puerto FIEL de ChampionFlame del canon
// (fuego-v37.20.html): misma geometría (4 lenguas Bézier de 12
// estaciones con el mismo ruido de senos), mismas paletas
// (FLAME_PAL con vitalidad HSL), mismo halo/bruma/resplandor, mismas
// chispas (física y hoja de sprites), misma semilla (djb2 % 9973).
// Las llamas de la Liga nativa son LAS MISMAS llamas del HTML.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/material.dart';

// ── utilidades del canon ────────────────────────────────────────────
double _clampN(double x, double a, double b) =>
    math.min(b, math.max(a, x));
double _lerpN(double a, double b, double t) => a + (b - a) * t;
double _smoothstep(double e0, double e1, double x) {
  final t = _clampN((x - e0) / (e1 - e0), 0, 1);
  return t * t * (3 - 2 * t);
}

/// mulberry32 — el RNG compartido del canon (semilla 7331).
class _Mulberry {
  int _a;
  _Mulberry(this._a);
  static int _imul(int a, int b) {
    final ah = (a >> 16) & 0xFFFF, al = a & 0xFFFF;
    final bh = (b >> 16) & 0xFFFF, bl = b & 0xFFFF;
    return (((al * bl) + (((ah * bl + al * bh) & 0xFFFF) << 16)) &
        0xFFFFFFFF);
  }

  double next() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _imul(_a ^ (_a >>> 15), (1 | _a) & 0xFFFFFFFF);
    t = (t +
            (_imul(t ^ (t >>> 7), (61 | t) & 0xFFFFFFFF) ^ t)) &
        0xFFFFFFFF;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
  }
}

// ── RGB ↔ HSL (el modC del canon) ──────────────────────────────────
List<double> _rgb2hsl(double r, double g, double b) {
  r /= 255;
  g /= 255;
  b /= 255;
  final mx = math.max(r, math.max(g, b));
  final mn = math.min(r, math.min(g, b));
  var h = 0.0, s = 0.0;
  final l = (mx + mn) / 2;
  if (mx != mn) {
    final d = mx - mn;
    s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn);
    if (mx == r) {
      h = ((g - b) / d + (g < b ? 6 : 0));
    } else if (mx == g) {
      h = ((b - r) / d + 2);
    } else {
      h = ((r - g) / d + 4);
    }
    h /= 6;
  }
  return [h, s, l];
}

double _hue2rgb(double p, double q, double t) {
  var tt = t;
  if (tt < 0) tt += 1;
  if (tt > 1) tt -= 1;
  if (tt < 1 / 6) return p + (q - p) * 6 * tt;
  if (tt < 1 / 2) return q;
  if (tt < 2 / 3) return p + (q - p) * (2 / 3 - tt) * 6;
  return p;
}

List<int> _hsl2rgb(double h, double s, double l) {
  double r, g, b;
  if (s == 0) {
    r = g = b = l;
  } else {
    final q = l < .5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    r = _hue2rgb(p, q, h + 1 / 3);
    g = _hue2rgb(p, q, h);
    b = _hue2rgb(p, q, h - 1 / 3);
  }
  return [(r * 255).round(), (g * 255).round(), (b * 255).round()];
}

// ── EL COLOR: [r,g,b,a] del canon ───────────────────────────────────
class _C {
  final double r, g, b, a;
  const _C(this.r, this.g, this.b, [this.a = 1]);
  _C sc(double m) => _C(r, g, b, a * m);
  _C lerp(_C o, double t) =>
      _C(_lerpN(r, o.r, t), _lerpN(g, o.g, t), _lerpN(b, o.b, t),
          _lerpN(a, o.a, t));

  /// modC — saturación y luz de la vitalidad.
  _C mod(double sat, double li, double alpha) {
    final hsl = _rgb2hsl(r, g, b);
    final rgb = _hsl2rgb(hsl[0], _clampN(hsl[1] * sat, 0, 1),
        _clampN(hsl[2] * li, 0, 1));
    return _C(rgb[0].toDouble(), rgb[1].toDouble(), rgb[2].toDouble(),
        alpha);
  }

  Color get color => Color.fromARGB(
      (a.clamp(0, 1) * 255).round(), r.round(), g.round(), b.round());
}

/// FLAME_PAL — las 5 familias del canon (ev 0 → 1; la 5ª es PLASMA).
class _Pal {
  final _C core, innerHot, mid, outer, haze, halo, glow, spark;
  const _Pal(this.core, this.innerHot, this.mid, this.outer, this.haze,
      this.halo, this.glow, this.spark);
}

const List<_Pal> _flamePal = [
  _Pal(
      _C(255, 233, 176), _C(255, 154, 61), _C(224, 66, 27), _C(122, 22, 4),
      _C(224, 66, 27, .251), _C(224, 66, 27, .4), _C(224, 66, 27, .173),
      _C(255, 176, 80)),
  _Pal(
      _C(255, 244, 214), _C(255, 194, 74), _C(255, 106, 26), _C(140, 26, 6),
      _C(255, 106, 26, .333), _C(255, 106, 26, .533), _C(255, 106, 26, .251),
      _C(255, 200, 96)),
  _Pal(
      _C(255, 255, 255), _C(255, 226, 122), _C(255, 138, 31), _C(178, 30, 10),
      _C(255, 138, 31, .4), _C(255, 138, 31, .6), _C(255, 138, 31, .333),
      _C(255, 224, 128)),
  _Pal(
      _C(255, 255, 255), _C(255, 241, 176), _C(255, 181, 61), _C(224, 66, 27),
      _C(255, 181, 61, .467), _C(255, 181, 61, .667), _C(255, 181, 61, .4),
      _C(255, 240, 160)),
  _Pal(
      _C(255, 255, 255), _C(214, 240, 255), _C(122, 200, 255), _C(46, 107, 255),
      _C(122, 200, 255, .467), _C(122, 200, 255, .667), _C(122, 200, 255, .4),
      _C(220, 238, 255)),
];

_Pal _palAt(double ev) {
  final e = _clampN(ev, 0, 1);
  final s = e * (_flamePal.length - 1);
  final i = math.min(s.floor(), _flamePal.length - 2);
  final t = s - i;
  final A = _flamePal[i], B = _flamePal[i + 1];
  return _Pal(
      A.core.lerp(B.core, t),
      A.innerHot.lerp(B.innerHot, t),
      A.mid.lerp(B.mid, t),
      A.outer.lerp(B.outer, t),
      A.haze.lerp(B.haze, t),
      A.halo.lerp(B.halo, t),
      A.glow.lerp(B.glow, t),
      A.spark.lerp(B.spark, t));
}

_Pal _conVitalidad(_Pal p, double v) {
  final sat = .35 + .8 * v, li = .65 + .43 * v;
  return _Pal(
      p.core.mod(sat, li, 1),
      p.innerHot.mod(sat, li, 1),
      p.mid.mod(sat, li, 1),
      p.outer.mod(sat, li, 1),
      p.haze.mod(sat, li, p.haze.a * (.5 + .5 * v)),
      p.halo.mod(sat, li, p.halo.a * (.5 + .5 * v)),
      p.glow.mod(sat, li, p.glow.a * (.5 + .5 * v)),
      p.spark.mod(sat, li, 1));
}

/// La rampa de color de las chispas (flameRampColor).
_C _rampaColor(_Pal p, double u) {
  final c = _clampN(u, 0, 1);
  if (c < .25) return p.core.lerp(p.innerHot, c / .25);
  if (c < .6) return p.innerHot.lerp(p.mid, (c - .25) / .35);
  return p.mid.lerp(p.outer, (c - .6) / .4);
}

// ═══════════════════════════════════════════════════════════════════
// EL RELOJ — un solo latido para todas las llamas.
// ═══════════════════════════════════════════════════════════════════
class LlamaReloj {
  LlamaReloj._();
  static Ticker? _tk;
  static double _t = 0;
  static final ValueNotifier<int> _latido = ValueNotifier(0);

  /// v13.21 · EL PARPADEO MURIÓ AQUÍ. Antes el ticker latía a 60 fps
  /// pero cada pintor se saltaba los latidos que no le tocaban
  /// (`leToca` con ≥26 ms): el frame saltado se pintaba EN BLANCO —
  /// la llama desaparecía un fotograma sí y otro no. Eso era «los
  /// fuegos parpadean en la tribu». Ahora el reloj reparte el mismo
  /// presupuesto del canon pero de otra forma: EL LATIDO SOLO SUENA
  /// cuando ha pasado la cadencia (≥26 ms, ~36 fps — el paso real
  /// del FUEGO_RT del canon). Cuando suena, TODOS pintan — y un
  /// pintor que pinta, jamás deja un hueco negro.
  static double _ultimoLatido = -1e9;

  /// El tiempo vivo (segundos, monótono).
  static double get t => _t;

  /// El latido compartido: cada pintor escucha y repinta.
  static Listenable get lista => _latido;

  /// v13.19 · LA CADENCIA DEL CANON — su motor dibuja el podio y el
  /// duelo cada ≥28 ms (~36 fps): pintar a 60 solo quema GPU. Cada
  /// consumidor lleva SU último latido (como el f._last del canon).
  static bool leToca(double ultimo, [double ms = 26]) {
    final ahora = _t * 1000;
    return ahora - ultimo >= ms;
  }

  static void arranca() {
    if (_tk != null) return;
    _tk = Ticker((elapsed) {
      _t = elapsed.inMicroseconds / 1000000;
      // v13.21 · SOLO EL PULSO DE VERDAD: el notifier despierta a los
      // pintores únicamente cuando el paso del canon se ha cumplido.
      // Los frames que no suenan no despiertan a nadie — cero ciclos
      // robados, cero huecos en blanco.
      if (leToca(_ultimoLatido)) {
        _ultimoLatido = _t * 1000;
        _latido.value = _latido.value + 1;
      }
    });
    _tk!.start();
  }

  static void para() {
    _tk?.stop();
    _tk?.dispose();
    _tk = null;
  }
}

// ═══════════════════════════════════════════════════════════════════
// LA LLAMA — el puerto exacto de ChampionFlame.
// ═══════════════════════════════════════════════════════════════════
class LlamaCanon {
  LlamaCanon({
    required this.ring,
    required this.seed,
    required this.ev,
    this.mini = false,
    this.duel = false,
    this.pod1 = false,
    this.conBlur = true,
    this.cap = 1,
  }) {
    final p = seed.abs();
    seedH = .92 + ((p % 17) / 17) * .16;
    seedSlim = .9 + (((p / 17).floor()) % 13) / 13 * .2;
    seedMotion = .8 + (((p / 29).floor()) % 11) / 11 * .4;
    mph = (seed.abs().floorToDouble() * 0.618033988749895) % 1.0;
    mjs = .95 + ((seed.abs().floorToDouble() % 11) / 11) * .1;
    maxSparks = duel ? 9 : (mini ? 5 : 12);
    _prep();
  }

  final double ring;
  final int seed;
  final double ev;
  final bool mini, duel, pod1;
  final bool conBlur; // el blur de la lengua central (1.8)
  final double cap; // el data-cap del canon (0..1)

  late final double seedH, seedSlim, seedMotion, mph, mjs;
  late final double S;
  late final _G g;
  late final int sprRow;
  final List<_Spark> sparks = [];
  late final int maxSparks;
  ui.Image? _under;

  static final _Mulberry _rng = _Mulberry(7331);
  static ui.Image? _hoja;
  static const double _hojaT = 12.0;

  void _prep() {
    S = duel
        ? (ring * 3.7).roundToDouble()
        : (mini ? (ring * 3.15).roundToDouble() : (ring * 2.9).roundToDouble());
    final R = ring;
    final cx = S / 2;
    // v13.20 · EL MINI DEL DUELO — en el canon «duel-flame» lleva
    // AMBAS clases (mini + duel): la base del duelo vive al 90% del
    // anillo (como toda mini), no al 77%. La llama del duelo era
    // otra cosa (más alta, flotando) — ahora es LA del HTML.
    final baseY = (S - R) / 2 + R * (mini ? .90 : .77);
    final evCap = math.min(ev, cap);
    final vitality = _smoothstep(.05, .95, evCap);
    final pal = _conVitalidad(_palAt(evCap.clamp(0, 1)), vitality);
    final heightFactor = ((duel ? 1.62 : (mini ? 1.05 : .60)) +
            ((duel ? .40 : (mini ? .40 : .46))) * vitality) *
        seedH;
    final baseHeight = R * heightFactor;
    final baseWidth = baseHeight / (1.6 * seedSlim);
    g = _G(
        S: S,
        R: R,
        cx: cx,
        baseY: baseY,
        pal: pal,
        baseHeight: baseHeight,
        baseWidth: baseWidth,
        motionSpeed: (.6 + .7 * vitality) * seedMotion,
        motionAmp: (.7 + .5 * vitality) * seedMotion,
        leanScale: .5 + .5 * vitality,
        lateralAlpha: .10 + .90 * vitality,
        vitality: vitality);
    sprRow = math.min(23, (evCap.clamp(0, 1) * 24).floor());
  }

  // ── las 4 lenguas ────────────────────────────────────────────────
  _T _lenguas(double tMotion) {
    _Tb buildFlame(int slot, double centerX, double widthFactor,
        double heightFactor, double phaseOffset, double leanX,
        double amplitudeBase) {
      final w = g.baseWidth * widthFactor;
      final h = g.baseHeight * heightFactor;
      final tipX = centerX + leanX;
      final tipY = g.baseY - h;
      const stations = 12;
      final L = <Offset>[];
      final R0 = <Offset>[];
      var minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
      void acc(double x, double y) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }

      for (var i = 0; i < stations; i++) {
        final u = i / (stations - 1);
        final belly = 1 + .15 * math.sin(u * math.pi);
        var env = math.pow(1 - u, 1.4).toDouble() * belly;
        if (u > .92) env *= (1 - u) / .08;
        final halfW = w * .5 * env;
        final amp = amplitudeBase * g.motionAmp;
        final noiseAmp = amp * (.3 + .7 * u);
        final phase = tMotion * math.pi * 2 + phaseOffset;
        final noiseL = (math.sin(phase + u * 6) * .5 +
                math.sin(phase * 2.1 + u * 13) * .28 +
                math.sin(phase * 4.3 + u * 27) * .14 +
                math.sin(phase * 8.7 + u * 53) * .07) *
            noiseAmp;
        final noiseR = (math.sin(phase + 1.7 + u * 6) * .5 +
                math.sin(phase * 2.1 + 1.7 + u * 13) * .28 +
                math.sin(phase * 4.3 + 1.7 + u * 27) * .14 +
                math.sin(phase * 8.7 + 1.7 + u * 53) * .07) *
            noiseAmp;
        final leanAtU = (tipX - centerX) * u * u;
        final xC = centerX + leanAtU;
        final yWob = math.sin(tMotion * math.pi * 2 + u * 3.1 + phaseOffset) *
            h *
            .015;
        final y = g.baseY - u * h + yWob;
        L.add(Offset(xC - halfW + noiseL, y));
        R0.add(Offset(xC + halfW + noiseR, y));
        acc(L.last.dx, y);
        acc(R0.last.dx, y);
      }
      final path = Path();
      path.moveTo(L[0].dx, L[0].dy);
      for (var i = 0; i < stations - 1; i++) {
        final p0 = L[i], p1 = L[i + 1];
        path.quadraticBezierTo(p0.dx, p0.dy, (p0.dx + p1.dx) / 2,
            (p0.dy + p1.dy) / 2);
      }
      final tipFlickerX = math.sin(
              tMotion * math.pi * 2 + phaseOffset + 1.4) *
          amplitudeBase *
          .5 *
          g.motionAmp;
      path.quadraticBezierTo(
          L[stations - 1].dx, L[stations - 1].dy, tipX + tipFlickerX, tipY);
      acc(tipX + tipFlickerX, tipY);
      for (var i = stations - 1; i >= 1; i--) {
        final p0 = R0[i], p1 = R0[i - 1];
        path.quadraticBezierTo(p0.dx, p0.dy, (p0.dx + p1.dx) / 2,
            (p0.dy + p1.dy) / 2);
      }
      final halfWidth0 = (R0[0].dx - L[0].dx).abs() / 2;
      final bottomDepth = halfWidth0 * (pod1 ? .27 : .60);
      path.cubicTo(R0[0].dx, R0[0].dy + bottomDepth, L[0].dx,
          L[0].dy + bottomDepth, L[0].dx, L[0].dy);
      path.close();
      acc(L[0].dx, L[0].dy + bottomDepth);
      return _Tb(path,
          Rect.fromLTRB(minX, minY, maxX, math.max(maxY, g.baseY + bottomDepth)));
    }

    return _T(
      centerF: buildFlame(0, g.cx, .85, 1.0, 0, 0, g.baseWidth * .10),
      leftF: buildFlame(1, g.cx - g.baseWidth * .20 * g.leanScale, .55, .72,
          1.1, -g.baseWidth * .20 * g.leanScale, g.baseWidth * .08),
      rightF: buildFlame(2, g.cx + g.baseWidth * .20 * g.leanScale, .55, .68,
          2.3, g.baseWidth * .22 * g.leanScale, g.baseWidth * .08),
      coreF: buildFlame(3, g.cx, .32, .62, .4, 0, g.baseWidth * .04),
    );
  }

  // ── el fondo estático: glow + bruma + halos ──────────────────────
  void _pintaUnder(Canvas x) {
    final R = g.R;
    final glowC = Offset(g.cx, g.baseY - g.baseHeight * .40);
    final glowFadeDist = .18 * R + .40 * g.baseHeight;
    // v13.16 · CALIBRACIÓN DEL HALO — el canon del podio rueda
    // PELÍCULAS con el glow horneado: el resplandor exterior llega
    // más lejos que el pintado en vivo. Medido contra la verdad
    // (perfil radial). PERO jamás debe tocar el borde del lienzo:
    // un recorte ahí es una BANDA DURA sobre la tarjeta — se recorta
    // al 96% del medio lienzo, como el fadeDist del canon manda.
    final glowR = math.min(
      math.min(math.max(R, R) * 2.2, glowFadeDist * 2.15) * 1.15,
      g.S * .48,
    );
    final ga = math.min(1.0, g.pal.glow.a * 1.6);
    _radial(x, glowC, glowR, g.pal.glow, ga);

    final hazeCY = g.baseY - g.baseHeight * .35;
    final hazeFadeDist = .18 * R + .35 * g.baseHeight;
    final hazeR = math.min(
      math.min(math.max(R, R) * 1.5, hazeFadeDist * 1.9),
      g.S * .44,
    );
    final hcy = hazeCY + .4 * hazeR;
    final ha = math.min(.85, g.pal.haze.a * 1.3);
    _radial(x, Offset(g.cx, hcy), hazeR, g.pal.haze, ha);

    final T = _lenguas(0);
    void halo(_Tb fb, double alphaMul) {
      if (alphaMul < .02) return;
      final b = fb.b;
      final c = b.center;
      final hr = math.max(b.width, b.height) * 1.5;
      final A = g.pal.halo.a * alphaMul;
      _radial(x, c, hr, g.pal.halo, A);
    }

    halo(T.centerF, 1);
    halo(T.leftF, g.lateralAlpha);
    halo(T.rightF, g.lateralAlpha);
  }

  static void _radial(Canvas x, Offset c, double r, _C col, double a) {
    final p = Paint()
      ..shader = RadialGradient(
        colors: [
          col.sc(a).color,
          col.sc(a * .5).color,
          col.sc(a * .2).color,
          col.sc(a * .07).color,
          col.sc(a * .02).color,
          col.sc(0).color,
        ],
        stops: const [0, .10, .20, .30, .38, .5],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    x.drawRect(Rect.fromCircle(center: c, radius: r), p);
  }

  /// Hornea el fondo estático UNA vez (como _buildStatic del canon).
  ui.Image? horneaUnder() {
    if (_under != null) return _under;
    final dpr = 2.0;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, S * dpr, S * dpr));
    c.scale(dpr, dpr);
    _pintaUnder(c);
    _under = rec.endRecording().toImageSync(
        (S * dpr).round(), (S * dpr).round());
  }

  // ── LAS CHISPAS ──────────────────────────────────────────────────
  void _tickSparks(double dt) {
    sparks.removeWhere((s) {
      s.life -= dt / s.maxLife;
      if (s.life <= 0) return true;
      s.y += s.vy * dt;
      final turb = 1 + _clampN(-s.vy / 40, 0, 2.5);
      s.x += s.vx * dt * turb;
      s.vy *= (1 - dt * .18);
      return false;
    });
  }

  static ui.Image? _hojaDeSparks() {
    if (_hoja != null) return _hoja;
    final dpr = 2.0;
    final T = _hojaT;
    final w = (16 * T * dpr).round(), h = (24 * T * dpr).round();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
    c.scale(dpr, dpr);
    for (var row = 0; row < 24; row++) {
      final ev = (row + .5) / 24;
      final vitality = _smoothstep(.05, .95, ev);
      final pal = _conVitalidad(_palAt(ev), vitality);
      for (var col = 0; col < 16; col++) {
        final u = (col + .5) / 16;
        final colc = _rampaColor(pal, u);
        final cx = col * T + T / 2, cy = row * T + T / 2;
        final p = Paint()
          ..shader = RadialGradient(colors: [
            colc.color,
            colc.sc(.4).color,
            colc.sc(0).color,
          ], stops: const [0, .4, 1]).createShader(
              Rect.fromCircle(center: Offset(cx, cy), radius: T / 2 - .5));
        c.drawCircle(Offset(cx, cy), T / 2 - .5, p);
      }
    }
    _hoja = rec.endRecording().toImageSync(w, h);
    return _hoja;
  }

  // ── EL DIBUJO VIVO ───────────────────────────────────────────────
  void draw(Canvas x, double t, double dt, {double? fase}) {
    final under = horneaUnder();
    if (under != null) {
      x.drawImageRect(
          under,
          Rect.fromLTWH(0, 0, under.width.toDouble(),
              under.height.toDouble()),
          Rect.fromLTWH(0, 0, S, S),
          Paint()
            ..isAntiAlias = true
            ..filterQuality = FilterQuality.medium);
    } else {
      _pintaUnder(x);
    }
    final tMotion = (fase ?? t) * g.motionSpeed;
    _tickSparks(dt);
    final T = _lenguas(tMotion);

    void lengua(_Tb fb, List<double> stops, List<_C> colores, double blur,
        double alphaMul) {
      if (alphaMul < .02) return;
      final b = fb.b;
      final p = Paint()
        ..shader = LinearGradient(
          begin: Alignment(0, 1),
          end: Alignment(0, -1),
          colors: colores
              .map((c) =>
                  (alphaMul < .99 ? c.sc(alphaMul) : c).color)
              .toList(),
          stops: stops,
        ).createShader(Rect.fromLTRB(b.left, b.top, b.right, b.bottom));
      if (blur > 0) p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
      x.drawPath(fb.path, p);
    }

    // LAT: mid → innerHot → outer*0
    lengua(T.leftF, const [0, .55, 1],
        [g.pal.mid, g.pal.innerHot, g.pal.outer.sc(0)], 0, g.lateralAlpha);
    lengua(T.rightF, const [0, .55, 1],
        [g.pal.mid, g.pal.innerHot, g.pal.outer.sc(0)], 0, g.lateralAlpha);
    // CTR: outer → mid → innerHot → innerHot*0
    lengua(T.centerF, const [0, .42, .85, 1],
        [g.pal.outer, g.pal.mid, g.pal.innerHot, g.pal.innerHot.sc(0)],
        (mini && !conBlur) ? 0 : 1.8, 1);

    // el núcleo
    final cb = T.coreF.b;
    final cc = Offset(cb.center.dx, cb.center.dy + cb.height * .35);
    final cr = math.max(cb.width, cb.height);
    x.drawPath(
        T.coreF.path,
        Paint()
          ..shader = RadialGradient(colors: [
            g.pal.core.color,
            g.pal.innerHot.sc(.85).color,
            g.pal.innerHot.sc(0).color,
          ], stops: const [0, .55, 1]).createShader(
              Rect.fromCircle(center: cc, radius: cr)));

    // el asiento
    final sw = g.baseWidth * .5, sh = g.baseHeight * .08;
    final sx = g.cx, sy = g.baseY - g.baseHeight * .02;
    x.save();
    x.translate(sx, sy);
    x.scale(1, sh / sw);
    x.drawCircle(
        Offset.zero,
        sw / 2,
        Paint()
          ..shader = RadialGradient(colors: [
            g.pal.core.color,
            g.pal.innerHot.sc(.6).color,
            g.pal.innerHot.sc(0).color,
          ], stops: const [0, .55, 1]).createShader(
              Rect.fromCircle(center: Offset.zero, radius: sw)));
    x.restore();

    // las chispas
    final spawnRate = 3 + 21 * g.vitality;
    final spawnProb = spawnRate * dt;
    if (sparks.length < maxSparks && _rng.next() < spawnProb) {
      final roll = _rng.next();
      var wf = .85, hf = 1.0, lx = 0.0;
      if (roll < .6) {
        wf = .85;
        hf = 1.0;
        lx = 0;
      } else if (roll < .8) {
        wf = .55;
        hf = .72;
        lx = -g.baseWidth * .20 * g.leanScale;
      } else {
        wf = .55;
        hf = .68;
        lx = g.baseWidth * .22 * g.leanScale;
      }
      final u = .15 + _rng.next() * .80;
      final side = _rng.next() < .5 ? -1.0 : 1.0;
      final cxA = g.cx + lx * u * u;
      final belly = 1 + .15 * math.sin(u * math.pi);
      var env = math.pow(1 - u, 1.4).toDouble() * belly;
      if (u > .92) env *= (1 - u) / .08;
      final halfW = g.baseWidth * wf * .5 * env;
      sparks.add(_Spark(
        x: cxA + side * halfW,
        y: g.baseY - u * g.baseHeight * hf,
        vy: -(g.baseHeight * (.12 + _rng.next() * .14)),
        vx: side * g.baseWidth * (.015 + _rng.next() * .04),
        flickerPhase: _rng.next() * math.pi * 2,
        r: g.baseWidth *
            (mini ? (.045 + _rng.next() * .05) : (.008 + _rng.next() * .014)),
        life: 1,
        maxLife: 1.6 + _rng.next() * 1.4,
        kb: math.min(15, (u * 16).floor()),
      ));
    }
    final hoja = _hojaDeSparks();
    if (hoja != null) {
      final sparkAlphaMul = .45 + .55 * g.vitality;
      final sparkSizeMul = .7 + .5 * g.vitality;
      final Td = _hojaT * 2;
      for (final s in sparks) {
        if (s.life <= 0) continue;
        final flicker = .55 +
            .45 * math.sin(t * math.pi * 2 * 7 + s.flickerPhase);
        final lifeFade = s.life < .1
            ? s.life / .1
            : (s.life > .75 ? (1 - s.life) / .25 : 1.0);
        final alpha =
            (flicker * lifeFade * .9 * sparkAlphaMul).clamp(0.0, 1.0);
        final r4 = s.r * sparkSizeMul * 4;
        x.drawImageRect(
            hoja,
            Rect.fromLTWH(s.kb * Td, sprRow * Td, Td, Td),
            Rect.fromCenter(center: Offset(s.x, s.y), width: r4, height: r4),
            Paint()
              ..isAntiAlias = true
              ..filterQuality = FilterQuality.medium
              ..color = Color.fromARGB((alpha * 255).round(), 255, 255, 255));
      }
    }
  }
}

class _G {
  final double S, R, cx, baseY, baseHeight, baseWidth, motionSpeed,
      motionAmp, leanScale, lateralAlpha, vitality;
  final _Pal pal;
  const _G({
    required this.S,
    required this.R,
    required this.cx,
    required this.baseY,
    required this.baseHeight,
    required this.baseWidth,
    required this.motionSpeed,
    required this.motionAmp,
    required this.leanScale,
    required this.lateralAlpha,
    required this.vitality,
    required this.pal,
  });
}

class _Tb {
  final Path path;
  final Rect b;
  const _Tb(this.path, this.b);
}

class _T {
  final _Tb centerF, leftF, rightF, coreF;
  const _T({
    required this.centerF,
    required this.leftF,
    required this.rightF,
    required this.coreF,
  });
}

class _Spark {
  double x, y, vy, vx, flickerPhase, r, life, maxLife;
  final int kb;
  _Spark({
    required this.x,
    required this.y,
    required this.vy,
    required this.vx,
    required this.flickerPhase,
    required this.r,
    required this.life,
    required this.maxLife,
    required this.kb,
  });
}

// ═══════════════════════════════════════════════════════════════════
// EL PINTOR VIVO — el CustomPainter de UNA llama.
// ═══════════════════════════════════════════════════════════════════
class LlamaPintor extends CustomPainter {
  LlamaPintor({
    required this.ring,
    required this.seed,
    required this.ev,
    this.mini = false,
    this.duel = false,
    this.pod1 = false,
    this.cap = 1,
    this.fase,
  }) : super(repaint: LlamaReloj.lista);

  final double ring;
  final int seed;
  final double ev;
  final bool mini, duel, pod1;
  final double cap; // el data-cap del canon
  final double? fase; // fase propia (el _mph del canon)

  LlamaCanon? _c;
  double _ultimo = -1e9; // el f._last del canon
  double _tAnim = 0; // v13.21 · el tiempo de animACIÓN (congela, no borra)

  // v13.20 · LA MEMORIA DEL FUEGO, CON LEY — el caché de llamas
  // vivas tenia un tope de NADIE: cada (ring,seed,ev) nuevo horneaba
  // su _under (una textura de hasta 1 MB) y se quedaba PARA
  // SIEMPRE. Después de un rato, decenas de texturas muertas
  // asfixiaban la GPU («la liga se queda sin cargar»). Ahora: LRU
  // de 16 — las viejas se van y DEVUELVEN su memoria.
  static final Map<String, LlamaCanon> _vivos = {};
  static const int _vivosMax = 16;

  static void _vivosTope(String k, LlamaCanon v) {
    _vivos[k] = v;
    while (_vivos.length > _vivosMax) {
      final viejo = _vivos.values.first;
      viejo._under?.dispose();
      viejo._under = null;
      _vivos.remove(_vivos.keys.first);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // v13.21 · NUNCA UN FRAME EN BLANCO — el parpadeo murió aquí:
    // si el latido no me toca, la llama CONGELA su último fotograma
    // (como el canvas del canon, que conserva lo pintado); cuando
    // toca, avanza el tiempo y pinta el nuevo. Antes se hacía
    // `return` — y el hueco se veía como un fogonazo negro.
    if (LlamaReloj.leToca(_ultimo)) {
      _ultimo = LlamaReloj.t * 1000;
      _tAnim = _ultimo;
    }
    final k = '$ring|$seed|$ev|$mini|$duel|$pod1|$cap';
    if (_c == null || !_vivos.containsKey(k)) {
      final v = _vivos.remove(k) ??
          LlamaCanon(
              ring: ring,
              seed: seed,
              ev: ev,
              mini: mini,
              duel: duel,
              pod1: pod1,
              cap: cap);
      _vivosTope(k, v);
      _c = v;
    }
    // v13.17 · EL RELOJ DEL CANON: su motor vive en FASE de ciclo
    // (t = (now % 2500) / 2500) — el reloj de la casa son segundos.
    // La llama nativa ardía 2,5× más rápido que la del canon: ahora
    // respira al mismo pulso (un ciclo cada 2,5 s, como el HTML).
    final t = _tAnim / 1000 / 2.5;
    // dt aproximado del latido (36 fps): suficiente para las chispas.
    _c!.draw(canvas, t, 1 / 36, fase: fase == null ? null : t + fase!);
  }

  @override
  bool shouldRepaint(covariant LlamaPintor old) =>
      ring != old.ring ||
      seed != old.seed ||
      ev != old.ev ||
      mini != old.mini ||
      duel != old.duel ||
      pod1 != old.pod1 ||
      cap != old.cap;
}

// ═══════════════════════════════════════════════════════════════════
// v13.17 · EL CINE DE LAS FILAS — el puerto exacto del canon v13.12:
// «solo las llamas de FILA viven de película; el podio, el duelo y
// los avatares grandes ARDEN EN VIVO». Seis películas (una por TALLA
// de evolución), 75 fotogramas de un ciclo de 2,5 s, semilla 913,
// blur horneado — y cada fila con su FASE ÁUREA y su respiración de
// talla (±5%): ninguna pareja arde al unísono y todas son la llama
// de la película, pequeña, suave y compacta, como el Director la ve
// en el HTML (la v13.16 las dibujaba EN VIVO: más grandes, nítidas
// y desplazadas — «los fuegos están descolocados»).
// ═══════════════════════════════════════════════════════════════════
class CineLlama {
  CineLlama._();

  /// MOVIE_MS del canon: la talla de pantalla de cada película.
  static const List<double> _tallas = [58, 72, 88, 104, 117, 117];

  /// MOVIE_N: 75 fotogramas del ciclo de 2,5 s (30 fps exactos).
  static const int n = 75;

  /// v13.20 · EL DPR DEL CANON — sus películas se ruedan a
  /// min(devicePixelRatio, 1.5): en el móvil real 1,5×. Antes se
  /// horneaban a 1× (más borrosas que el HTML en pantallas densas)
  /// y TODO de golpe (75 fotogramas síncronos = el congelón de
  /// entrada de la Liga). Ahora: 1,5× como el canon.
  static const double _dpr = 1.5;

  static final Map<int, ui.Image?> _pelis = {};

  // ── v13.20 · EL RODAJE SIN CONGELAR (el _mpump del canon) ────────
  // Antes: cada película se horneaba ENTERA en el hilo de pintura
  // (75 fotogramas de golpe — cientos de ms de tela congelada por
  // talla, y las 6 a la vez al entrar: «la liga tarda y no va
  // fluida»). Ahora, como manda el canon v13.12: cada latido rueda
  // lo que dé de sí en ~4 ms y guarda el resto para el siguiente.
  // Mientras tanto, la fila ARDE EN VIVO (el respaldo ya existía).
  static final List<int> _cola = [];
  static bool _bomb = false;
  static ui.PictureRecorder? _rec;
  static Canvas? _lienzo;
  static LlamaCanon? _f;
  static int _t = -1, _k = 0;
  static double _M = 0;
  static final Stopwatch _reloj = Stopwatch();

  /// La talla de película de una evolución (floor(ev·6), 0..5).
  static int tallaDe(double ev) =>
      ((ev.clamp(0.0, 1.0)) * 6).floor().clamp(0, 5);

  /// Las tallas que siguen vivas (para el recolector de memoria).
  static final Map<int, int> _uso = {};
  static int _ultReco = 0;

  static ui.Image? pelicula(int t) {
    final v = _pelis[t];
    if (v != null) {
      final ahora = DateTime.now().millisecondsSinceEpoch;
      _uso[t] = ahora;
      // el recolector del canon: cada 45 s, las tallas muertas
      // entregan su memoria («la Liga solo guarda lo que arde»).
      if (ahora - _ultReco > 45000) {
        _ultReco = ahora;
        _pelis.forEach((k2, img) {
          final u = _uso[k2] ?? 0;
          if (img != null && ahora - u > 45000) {
            img.dispose();
            _pelis[k2] = null;
            _uso.remove(k2);
          }
        });
      }
      return v;
    }
    if (!_cola.contains(t)) _cola.add(t);
    _bombea();
    return _pelis.containsKey(t) ? _pelis[t] : null;
  }

  static void _bombea() {
    if (_bomb) return;
    _bomb = true;
    Timer.run(_paso);
  }

  /// v13.21 · EL PRECALENTAMIENTO DEL CINE — la casa encarga las seis
  /// películas en cuanto arranca (3 s después, en segundo plano): el
  /// rodaje sin congelar va mordiendo ~4 ms por turno y, cuando el
  /// Director entra a la Liga, las filas YA arden de película — sin
  /// la tormenta de llamas vivas de la entrada de la v13.20 (la
  /// causa oculta de «la liga tarda en cargar y no va fluida»).
  /// Idempotente y silencioso: si ya está todo rodado, no hace nada.
  static void calentar() {
    for (var t = 0; t < _tallas.length; t++) {
      if (_pelis.containsKey(t)) continue;
      if (!_cola.contains(t)) _cola.add(t);
    }
    _bombea();
  }

  static void _paso() {
    _bomb = false;
    if (_t < 0) {
      if (_cola.isEmpty) return;
      _t = _cola.first;
      _k = 0;
      try {
        _M = _tallas[_t];
        _f = LlamaCanon(
          ring: (_M / 3.15).roundToDouble().clamp(6, 999),
          seed: 913, // la semilla del canon
          ev: (_t + .5) / 6,
          mini: true,
          conBlur: true, // _bakeBlur: el blur del canon horneado
        );
        _rec = ui.PictureRecorder();
        _lienzo = Canvas(
            _rec!, Rect.fromLTWH(0, 0, _M * _dpr, _M * _dpr * n));
        _lienzo!.scale(_dpr, _dpr);
      } catch (_) {
        _pelis[_t] = null; // se intentó: la llama vive en vivo
        _cola.removeAt(0);
        _t = -1;
        _f = null;
        _rec = null;
        _lienzo = null;
        if (_cola.isNotEmpty) _bombea();
        return;
      }
    }
    try {
      _reloj.reset();
      final M = _M, c = _lienzo!, f = _f!;
      while (_k < n && _reloj.elapsedMilliseconds < 4) {
        c.save();
        c.translate(0, _k * M);
        f.draw(c, _k / n, 2500 / n / 1000);
        c.restore();
        _k++;
      }
      if (_k >= n) {
        final t = _t;
        // toImage (ASÍNCRONO): la rasterización de la tira vive en
        // el hilo de raster — ni un fotograma robado al Director.
        final ancho = (M * _dpr).round(), alto = (M * _dpr * n).round();
        _rec!.endRecording().toImage(ancho, alto).then((img) {
          _pelis[t] = img;
          _uso[t] = DateTime.now().millisecondsSinceEpoch;
        }).catchError((_) {});
        _t = -1;
        _f = null;
        _rec = null;
        _lienzo = null;
        _cola.removeWhere((x) => x == t);
      }
    } catch (_) {
      _pelis[_t] = null;
      _t = -1;
      _f = null;
      _rec = null;
      _lienzo = null;
      _cola.removeAt(0);
    }
    if (_cola.isNotEmpty) {
      _bomb = true;
      Timer.run(_paso);
    }
  }
}

/// EL PINTOR DE PELÍCULA — el _blit del canon: UN drawImage, nada más.
class LlamaCinePintor extends CustomPainter {
  LlamaCinePintor({
    required this.ring,
    required this.seed,
    required this.ev,
  }) : super(repaint: LlamaReloj.lista);

  final double ring;
  final int seed;
  final double ev;

  // la fase áurea y la respiración de talla (±5%) del canon
  late final double _mph =
      (seed.abs().floorToDouble() * 0.618033988749895) % 1.0;
  late final double _mjs =
      .95 + ((seed.abs().floorToDouble() % 11) / 11) * .1;

  LlamaCanon? _vivo; // el respaldo si la película no nace
  double _ultimo = -1e9;
  double _tAnim = 0; // v13.21 · congela, no borra

  @override
  void paint(Canvas canvas, Size size) {
    // v13.21 · NUNCA UN FRAME EN BLANCO — misma ley que LlamaPintor:
    // el latido que no toca congela el fotograma; el que toca, avanza.
    if (LlamaReloj.leToca(_ultimo)) {
      _ultimo = LlamaReloj.t * 1000;
      _tAnim = _ultimo;
    }
    final S = size.width;
    final m = CineLlama.pelicula(CineLlama.tallaDe(ev));
    if (m == null) {
      // la película no nació: la llama ARDE EN VIVO (degradación).
      _vivo ??= LlamaCanon(ring: ring, seed: seed, ev: ev, mini: true);
      _vivo!.draw(canvas, _tAnim / 1000 / 2.5, 1 / 36);
      return;
    }
    // fi = floor((((t + mph) % 1) + 1) % 1 · n) % n — la fase propia
    final t = _tAnim / 1000 / 2.5;
    final fi =
        ((((t + _mph) % 1) + 1) % 1 * CineLlama.n).floor() % CineLlama.n;
    // la respiración de talla: w = S·mjs, centrada (±5%)
    final w = S * _mjs, off = (S - w) / 2;
    canvas.drawImageRect(
      m,
      Rect.fromLTWH(0, fi * m.width.toDouble(),
          m.width.toDouble(), m.width.toDouble()),
      Rect.fromLTWH(off, off, w, w),
      Paint()
        ..isAntiAlias = true
        ..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant LlamaCinePintor old) =>
      ring != old.ring || seed != old.seed || ev != old.ev;
}

/// LA LLAMA DE PELÍCULA — la de las FILAS, a su talla.
class LlamaCine extends StatelessWidget {
  const LlamaCine({
    super.key,
    required this.ring,
    required this.seed,
    required this.ev,
  });

  final double ring;
  final int seed;
  final double ev;

  @override
  Widget build(BuildContext context) {
    final S = (ring * 3.15).roundToDouble();
    // v13.19 · CAPA PROPIA — el blit de la película vive en su
    // raster aislado: el resto de la pantalla no se vuelve a pintar
    // por culpa de una llama de fila.
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(S, S),
        isComplex: true,
        willChange: true,
        painter: LlamaCinePintor(ring: ring, seed: seed, ev: ev),
      ),
    );
  }
}

/// LA LLAMA VIVA — widget de una llama a su talla.
class LlamaNativa extends StatelessWidget {
  const LlamaNativa({
    super.key,
    required this.ring,
    required this.seed,
    required this.ev,
    this.mini = false,
    this.duel = false,
    this.pod1 = false,
    this.cap = 1,
    this.fase,
    this.fit,
  });

  final double ring;
  final int seed;
  final double ev;
  final bool mini, duel, pod1;
  final double cap; // el data-cap del canon (la tribu: 0.749)
  final double? fase;
  final BoxFit? fit;

  /// v13.20 · LA TALLA DEL LIENZO — el número exacto de píxeles del
  /// canvas del canon (S×S). Quien la coloque debe darle su caja
  /// EXACTA (OverflowBox en el que la aloja): si un padre la
  /// constriñe, el raster se recorta y la llama «se descuadra».
  static double tallaDe(double ring, {bool mini = false, bool duel = false}) =>
      duel
          ? (ring * 3.7).roundToDouble()
          : (mini ? (ring * 3.15).roundToDouble() : (ring * 2.9).roundToDouble());

  @override
  Widget build(BuildContext context) {
    final S = tallaDe(ring, mini: mini, duel: duel);
    // v13.19 · CAPA PROPIA — la llama viva respira en su propio
    // raster: ni el podio ni el tablón se vuelven a rasterizar
    // cuando ella late (la causa oculta de la liga "lenta").
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(S, S),
        isComplex: true,
        willChange: true,
        painter: LlamaPintor(
            ring: ring, seed: seed, ev: ev, mini: mini, duel: duel, pod1: pod1,
            cap: cap, fase: fase),
      ),
    );
  }
}

/// v13.20 · LA LLAMA EN SU LIENZO EXACTO — el criterio del canon:
/// el canvas de la llama mide S×S y se ancla donde el CSS manda
/// (left:50%·top:P% → su CENTRO). Los padres constriñen a sus
/// hijos; un Positioned en un Stack corto le roba píxeles al
/// raster (la llama nacía recortada y descuadrada). Este widget
/// le da SU caja de S×S sin recortes, anclada al punto exacto.
class LlamaAncla extends StatelessWidget {
  const LlamaAncla({
    super.key,
    required this.anchoCaja,
    required this.altoCaja,
    required this.ring,
    required this.seed,
    required this.ev,
    this.mini = false,
    this.duel = false,
    this.pod1 = false,
    this.cap = 1,
    this.fase,
    /// fracción vertical del ANCLA dentro de la caja (0.5 = centro;
    /// el podio oro del canon: 0.562, plata 0.41, bronce 0.43).
    this.ancY = 0.5,
    /// v13.20 · LA MÁSCARA DEL CANON — mask-image:linear-gradient(to
    /// bottom,#000 0 X%,transparent Y%): el pie de la llama se
    /// desvanece bajo el número del podio (pd-1 63/68 · pd-2 55/62 ·
    /// pd-3 52/59). Null = sin máscara (duelo, trono).
    this.velo,
  });

  final double anchoCaja, altoCaja, ring;
  final int seed;
  final double ev;
  final bool mini, duel, pod1;
  final double cap, ancY;
  final double? fase;
  final (double, double)? velo;

  @override
  Widget build(BuildContext context) {
    final S = LlamaNativa.tallaDe(ring, mini: mini, duel: duel);
    final dx = (anchoCaja - S) / 2; // left:50% + translate(-50%,-50%)
    final dy = altoCaja * ancY - S / 2; // top:P% + translate(-50%,-50%)
    Widget llama = LlamaNativa(
      ring: ring,
      seed: seed,
      ev: ev,
      mini: mini,
      duel: duel,
      pod1: pod1,
      cap: cap,
      fase: fase,
    );
    if (velo case final v?) {
      // la máscara del canvas: opaca hasta X%, transparente en Y%
      llama = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0, v.$1, v.$2],
        ).createShader(r),
        child: llama,
      );
    }
    return SizedBox(
      width: anchoCaja,
      height: altoCaja,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // width+height EXACTOS del lienzo: el Positioned con su
          // talla da restricciones apretadas S×S (con solo left/top
          // el hijo nacía sin límites y reventaba).
          Positioned(
            left: dx,
            top: dy,
            width: S,
            height: S,
            child: llama,
          ),
        ],
      ),
    );
  }
}
