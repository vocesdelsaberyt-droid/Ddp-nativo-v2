// ═══ EL FUEGO VIVO — puerto 1:1 de ChampionFlame + FlameEngine ═══
// Fuente: FUEGO-v37.19.html líneas 8507-8977. La matemática es LETRA
// POR LETRA la del canon: 4 lenguas × 12 estaciones, ruido de 4
// armónicos, envolvente (1-u)^1.4·belly, paleta 5 estadios con
// vitalidad HSL, glow/haze/halos en capa quieta, chispas mulberry32(7331).
// En Flutter el lienzo se borra en cada paint: el último fotograma se
// conserva como ui.Picture y se re-vuelca cuando la cadencia dice «no toca».
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'quieta.dart';
import 'rng.dart';

// ── Paleta canónica 5 estadios (brasa→tibia→estándar→caliente→plasma) ──
class Pal {
  final C core, innerHot, mid, outer, haze, halo, glow, spark;
  Pal(this.core, this.innerHot, this.mid, this.outer, this.haze, this.halo, this.glow, this.spark);
}

const _kPal = [
  [255, 233, 176, 1, 255, 154, 61, 1, 224, 66, 27, 1, 122, 22, 4, 1, 224, 66, 27, .251, 224, 66, 27, .4, 224, 66, 27, .173, 255, 176, 80, 1],
  [255, 244, 214, 1, 255, 194, 74, 1, 255, 106, 26, 1, 140, 26, 6, 1, 255, 106, 26, .333, 255, 106, 26, .533, 255, 106, 26, .251, 255, 200, 96, 1],
  [255, 255, 255, 1, 255, 226, 122, 1, 255, 138, 31, 1, 178, 30, 10, 1, 255, 138, 31, .4, 255, 138, 31, .6, 255, 138, 31, .333, 255, 224, 128, 1],
  [255, 255, 255, 1, 255, 241, 176, 1, 255, 181, 61, 1, 224, 66, 27, 1, 255, 181, 61, .467, 255, 181, 61, .667, 255, 181, 61, .4, 255, 240, 160, 1],
  [255, 255, 255, 1, 214, 240, 255, 1, 122, 200, 255, 1, 46, 107, 255, 1, 122, 200, 255, .467, 122, 200, 255, .667, 122, 200, 255, .4, 220, 238, 255, 1],
];

Pal palAt(double ev) {
  final e = clampN(ev, 0, 1);
  final s = e * (_kPal.length - 1);
  final i = math.min(s.floor(), _kPal.length - 2);
  final t = s - i;
  final a = _kPal[i], b = _kPal[i + 1];
  C lc(int o) => C(
        lerpN(a[o].toDouble(), b[o].toDouble(), t),
        lerpN(a[o + 1].toDouble(), b[o + 1].toDouble(), t),
        lerpN(a[o + 2].toDouble(), b[o + 2].toDouble(), t),
        lerpN(a[o + 3].toDouble(), b[o + 3].toDouble(), t),
      );
  return Pal(lc(0), lc(4), lc(8), lc(12), lc(16), lc(20), lc(24), lc(28));
}

/// withVitality(p, v) — sat .35+.8v · li .65+.43v · alfa fog ×(.5+.5v).
Pal withVitality(Pal p, double v) {
  final sat = .35 + .8 * v, li = .65 + .43 * v, fm = .5 + .5 * v;
  return Pal(
    p.core.mod(sat, li), p.innerHot.mod(sat, li), p.mid.mod(sat, li), p.outer.mod(sat, li),
    p.haze.mod(sat, li, p.haze.a * fm), p.halo.mod(sat, li, p.halo.a * fm),
    p.glow.mod(sat, li, p.glow.a * fm), p.spark.mod(sat, li),
  );
}

/// flameRampColor(pal, u) — color de chispa por altura de nacimiento.
C flameRampColor(Pal pal, double u) {
  final c = clampN(u, 0, 1);
  if (c < .25) return C.lerp(pal.core, pal.innerHot, c / .25);
  if (c < .6) return C.lerp(pal.innerHot, pal.mid, (c - .25) / .35);
  return C.lerp(pal.mid, pal.outer, (c - .6) / .4);
}

// ── evoOf / evoToday / tallas ──
double _anchor(double x, List<List<double>> a) {
  if (x <= a[0][0]) return a[0][1];
  for (int i = 1; i < a.length; i++) {
    if (x <= a[i][0]) {
      final x0 = a[i - 1][0], y0 = a[i - 1][1], x1 = a[i][0], y1 = a[i][1];
      return y0 + (y1 - y0) * ((x - x0) / (x1 - x0));
    }
  }
  return a.last[1];
}

double evoOf(double fire) => _anchor(fire, const [
      [0, .04], [60, .14], [100, .28], [130, .44], [158, .55], [172, .75], [185, 1],
    ]);

double evoToday(double today) => _anchor(clampN(today, 0, 100), const [
      [0, .05], [10, .09], [25, .16], [40, .25], [55, .34], [70, .46], [85, .60], [90, .97], [100, 1],
    ]);

const TALLA_R = [14.0, 18.5, 23.0, 28.0, 33.0];
int tallaOf(double t) => math.min(4, (clampN(t, 0, 100) / 20).floor());
double rowRing(double t) {
  final c = clampN(t, 0, 100);
  final r = TALLA_R[tallaOf(c)];
  return c >= 90 ? r + 4 : r;
}

Color flameRingColor(double today) {
  final p = palAt(evoToday(clampN(today, 0, 100)));
  final c = C.lerp(p.mid, p.innerHot, .45);
  return Color.fromRGBO(c.r.round(), c.g.round(), c.b.round(), 1);
}

// ══════════════════ ChampionFlame ══════════════════
class FlameSpec {
  final double ring;
  final int seed;
  double ev; // crece en vivo (setToday)
  final double cap;
  final bool mini, duel, pod1;
  final double scale; // transform:scale del canon (fila ×1.14)
  FlameSpec({required this.ring, required this.seed, required this.ev, this.cap = 1, this.mini = false, this.duel = false, this.pod1 = false, this.scale = 1});

  /// v4.1 · igualdad POR VALOR: la llama vive mientras su RECETA no
  /// cambie. Sin esto, un rerank dejaba la instancia VIEJA pintando al
  /// usuario equivocado (el bug del «#1 plasma / #2 tibia» tras conquistar).
  /// v4.4 · ev FUERA de la igualdad: ev es ESTADO VIVO (setEv/setToday lo
  /// mutan en sitio, como f.ev del canon — el canvas JAMÁS se re-crea por
  /// evolucionar). Con ev dentro, el PRENDE de la ficha se comía su propia
  /// cola: setEv subía ev .04→.18, el rebuild creaba el spec con ev .04,
  /// la desigualdad REMONTABA la llama y volvía a nacer a .04 — bucle
  /// infinito, la llama JAMÁS prendía («la ficha sin fuego»).
  @override
  bool operator ==(Object o) =>
      o is FlameSpec &&
      o.ring == ring &&
      o.seed == seed &&
      o.cap == cap &&
      o.mini == mini &&
      o.duel == duel &&
      o.pod1 == pod1 &&
      o.scale == scale;

  @override
  int get hashCode => Object.hash(ring, seed, cap, mini, duel, pod1, scale);

  // v4.8 · EL CANON LETRA POR LETRA (8573): S = duel?3.7·ring :
  // mini?3.15·ring : 2.9·ring — «v18.0 · el duelo respira: lienzo 3.6×».
  // v4.4 había aplanado el duelo a 3.15: la «llama enorme» de entonces
  // venía de la baseY .77 heredada (el canon mide .90), no del lienzo.
  // MEDIDO en vivo sobre el canon: ficha de Marta natural 200×200
  // (ring 54), perfil LA LIGA 192×192 (ring 52) — display tope 118 CSS.
  double get S => (duel
          ? (ring * 3.7)
          : (mini ? (ring * 3.15) : (ring * 2.9)))
      .roundToDouble() * scale;
}

class _Spark {
  double x, y, vy, vx, flickerPhase, r, life, maxLife;
  final int kb;
  _Spark(this.x, this.y, this.vy, this.vx, this.flickerPhase, this.r, this.maxLife, this.kb)
      : life = 1;
}

/// Instancia viva: geometría cacheada + chispas + reloj propio + último frame.
class FlameInstance {
  final FlameSpec spec;
  bool visible = true;
  double _lastDrawMs = -1;
  int _alt = 0;

  double? _S, _cx, _baseY, _baseH, _baseW, _motionSpeed, _motionAmp, _leanScale, _latA;
  Pal? _pal;
  double _vitality = 0;
  ui.Picture? _staticPic;
  ui.Picture? _lastFrame;

  final List<_Spark> _sparks = [];
  int get _maxSparks => spec.duel ? 9 : (spec.mini ? 5 : 12);

  static Mulberry32 spawnRng = Mulberry32(7331); // Random(7331) compartido
  static void resetRng() => spawnRng.reset(7331);

  FlameInstance(this.spec);

  double get _seedH => .92 + ((spec.seed.abs() % 17) / 17) * .16;
  double get _seedSlim => .9 + (((spec.seed.abs() ~/ 17) % 13) / 13) * .2;
  double get _seedMotion => .8 + (((spec.seed.abs() ~/ 29) % 11) / 11) * .4;

  void _prep() {
    final S = spec.S, R = spec.ring;
    final cx = S / 2;
    final baseY = (S - R) / 2 + R * ((spec.mini || spec.duel) ? .90 : .77);
    final vitality = smoothstep(.05, .95, spec.ev);
    final pal = withVitality(palAt(math.min(spec.ev, spec.cap)), vitality);
    final heightFactor = ((spec.duel ? 1.62 : (spec.mini ? 1.05 : .60)) + (spec.duel ? .40 : (spec.mini ? .40 : .46)) * vitality) * _seedH;
    final baseHeight = R * heightFactor;
    final baseWidth = baseHeight / (1.6 * _seedSlim);
    _S = S;
    _cx = cx;
    _baseY = baseY;
    _baseH = baseHeight;
    _baseW = baseWidth;
    _vitality = vitality;
    _pal = pal;
    _motionSpeed = (.6 + .7 * vitality) * _seedMotion;
    _motionAmp = (.7 + .5 * vitality) * _seedMotion;
    _leanScale = .5 + .5 * vitality;
    _latA = .10 + .90 * vitality;
  }

  void invalidate() {
    _staticPic?.dispose();
    _staticPic = null;
    _S = null;
  }

  void setToday(double today) {
    final ev = evoToday(today);
    if (ev != spec.ev) {
      spec.ev = ev;
      invalidate();
    }
  }

  /// v4.3 · EL CANAL DE LA PIRA (canon: mutar f.ev en vivo — tcIgnite,
  /// tcFlare, swell): cambia la evolución SIN remontar la llama (la
  /// instancia conserva sus chispas y su fase). El invalid() recalcula
  /// paleta y geometría al siguiente fotograma del motor.
  void setEv(double ev) {
    if (ev != spec.ev) {
      spec.ev = ev;
      invalidate();
    }
  }

  /// ¿Le toca avanzar en este fotograma? (cadencia del canon: 30fps mini
  /// con paridad alternada; EMA>34ms retira el reparto).
  bool due(double now, int frameCount, bool slow) {
    final lapse = now - (_lastDrawMs < 0 ? now - 33 : _lastDrawMs);
    final cad = spec.mini || spec.duel;
    final cadence = cad ? (slow ? 66.0 : 33.0) : (slow ? 33.0 : 16.0);
    if (cad && !slow && (frameCount & 1) != (_alt & 1)) return false;
    return lapse >= cadence;
  }

  void _tickSparks(double dt) {
    int w = 0;
    for (final s in _sparks) {
      s.life -= dt / s.maxLife;
      if (s.life <= 0) continue;
      s.y += s.vy * dt;
      final turb = 1 + clampN(-s.vy / 40, 0, 2.5);
      s.x += s.vx * dt * turb;
      s.vy *= (1 - dt * .18);
      _sparks[w++] = s;
    }
    _sparks.removeRange(w, _sparks.length);
  }

  // buffers reutilizados (v37.19: las estaciones sin nacer)
  final _pC = ui.Path(), _pL = ui.Path(), _pR = ui.Path(), _pCore = ui.Path();
  final List<double> _Lx = List.filled(12, 0.0), _Ly = List.filled(12, 0.0), _Rx = List.filled(12, 0.0), _Ry = List.filled(12, 0.0);
  final List<double> _Lx2 = List.filled(12, 0.0), _Ly2 = List.filled(12, 0.0), _Rx2 = List.filled(12, 0.0), _Ry2 = List.filled(12, 0.0);
  final List<double> _Lx3 = List.filled(12, 0.0), _Ly3 = List.filled(12, 0.0), _Rx3 = List.filled(12, 0.0), _Ry3 = List.filled(12, 0.0);
  final List<double> _Lx4 = List.filled(12, 0.0), _Ly4 = List.filled(12, 0.0), _Rx4 = List.filled(12, 0.0), _Ry4 = List.filled(12, 0.0);
  Rect _bbox = Rect.zero;
  Rect _bboxL = Rect.zero, _bboxR = Rect.zero, _bboxCore = Rect.zero;

  Rect _buildTongue(ui.Path path, List<double> Lx, List<double> Ly, List<double> Rx, List<double> Ry,
      double centerX, double widthFactor, double heightFactor, double phaseOffset, double leanX, double amplitudeBase, double tMotion) {
    final baseY = _baseY!, baseWidth = _baseW!, baseHeight = _baseH!;
    final motionAmp = _motionAmp!;
    final w = baseWidth * widthFactor, h = baseHeight * heightFactor;
    final tipX = centerX + leanX, tipY = baseY - h;
    const stations = 12;
    double minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9;
    void acc(double px, double py) {
      if (px < minX) minX = px;
      if (px > maxX) maxX = px;
      if (py < minY) minY = py;
      if (py > maxY) maxY = py;
    }

    for (int i = 0; i < stations; i++) {
      final u = i / (stations - 1);
      final belly = 1 + .15 * math.sin(u * math.pi);
      double env = math.pow(1 - u, 1.4) * belly;
      if (u > .92) env *= (1 - u) / .08;
      final halfW = w * .5 * env;
      final amp = amplitudeBase * motionAmp;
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
      final yWob = math.sin(tMotion * math.pi * 2 + u * 3.1 + phaseOffset) * h * .015;
      final y = baseY - u * h + yWob;
      Lx[i] = xC - halfW + noiseL;
      Ly[i] = y;
      Rx[i] = xC + halfW + noiseR;
      Ry[i] = y;
      acc(Lx[i], y);
      acc(Rx[i], y);
    }
    path.reset();
    path.moveTo(Lx[0], Ly[0]);
    for (int i = 0; i < stations - 1; i++) {
      path.quadraticBezierTo(Lx[i], Ly[i], (Lx[i] + Lx[i + 1]) / 2, (Ly[i] + Ly[i + 1]) / 2);
    }
    final tipFlickerX = math.sin(tMotion * math.pi * 2 + phaseOffset + 1.4) * amplitudeBase * .5 * motionAmp;
    path.quadraticBezierTo(Lx[stations - 1], Ly[stations - 1], tipX + tipFlickerX, tipY);
    acc(tipX + tipFlickerX, tipY);
    for (int i = stations - 1; i >= 1; i--) {
      path.quadraticBezierTo(Rx[i], Ry[i], (Rx[i] + Rx[i - 1]) / 2, (Ry[i] + Ry[i - 1]) / 2);
    }
    final halfWidth0 = (Rx[0] - Lx[0]).abs() / 2;
    final bottomDepth = halfWidth0 * (spec.pod1 ? .27 : .60);
    path.cubicTo(Rx[0], Ry[0] + bottomDepth, Lx[0], Ly[0] + bottomDepth, Lx[0], Ly[0]);
    path.close();
    acc(Lx[0], Ly[0] + bottomDepth);
    return Rect.fromLTRB(minX, minY, maxX, math.max(maxY, baseY + bottomDepth));
  }

  void _buildTongues(double tMotion) {
    final cx = _cx!, bw = _baseW!, ls = _leanScale!;
    _bbox = _buildTongue(_pC, _Lx, _Ly, _Rx, _Ry, cx, .85, 1.0, 0, 0, bw * .10, tMotion);
    _bboxL = _buildTongue(_pL, _Lx2, _Ly2, _Rx2, _Ry2, cx - bw * .20 * ls, .55, .72, 1.1, -bw * .20 * ls, bw * .08, tMotion);
    _bboxR = _buildTongue(_pR, _Lx3, _Ly3, _Rx3, _Ry3, cx + bw * .20 * ls, .55, .68, 2.3, bw * .22 * ls, bw * .08, tMotion);
    _bboxCore = _buildTongue(_pCore, _Lx4, _Ly4, _Rx4, _Ry4, cx, .32, .62, .4, 0, bw * .04, tMotion);
  }

  /// glow/haze/halos + cuerpos + núcleo + chispas — UN fotograma al lienzo.
  void render(Canvas canvas, double t, double now, int frameCount, bool slow) {
    if (_S == null) _prep();
    // v4.0 · D31 · EL PRIMER FRAME NUNCA SE PIERDE: si aún no hay fotograma,
    // se dibuja SÍ o SÍ (aunque el reloj de cadencia diga que no toca) —
    // en el dispositivo, un frame vacío = llama transparente («no se ve el
    // fuego»). Con la ignición (sh2hi) el arranque queda además tapado.
    if (due(now, frameCount, slow) || _lastFrame == null) {
      _lastDrawMs = now;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      _draw(c, t, now);
      _lastFrame?.dispose();
      _lastFrame = rec.endRecording();
    }
    final f = _lastFrame;
    if (f != null) canvas.drawPicture(f);
  }

  void _draw(Canvas canvas, double t, double now) {
    final cx = _cx!, baseY = _baseY!, baseWidth = _baseW!, baseHeight = _baseH!;
    final pal = _pal!, vitality = _vitality, motionSpeed = _motionSpeed!, lateralAlpha = _latA!;
    final dt = .0166; // paso fijo de simulación (61fps de cadencia base)
    _tickSparks(dt);

    // capa quieta: glow + haze + halos(t=0)
    _staticPic ??= _buildStatic();
    canvas.drawPicture(_staticPic!);

    final tMotion = t * motionSpeed;
    _buildTongues(tMotion);

    Color colOf(C c, [double? mul]) => Color.fromRGBO(
        c.r.round(), c.g.round(), c.b.round(), clampN(c.a * (mul ?? 1), 0, 1));

    void paintTongue(ui.Path path, Rect b, List<(double, C)> stops, double blur, double alphaMul) {
      if (alphaMul < .02) return;
      final colors = stops.map((s) => colOf(s.$2, alphaMul)).toList();
      final offsets = stops.map((s) => s.$1).toList();
      final grad = ui.Gradient.linear(Offset(0, b.bottom), Offset(0, b.top), colors, offsets);
      if (blur > 0) {
        canvas.saveLayer(b.inflate(20), Paint());
        canvas.drawPath(path, Paint()..shader = grad..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blur));
        canvas.restore();
      }
      canvas.drawPath(path, Paint()..shader = grad);
    }

    final lat = <(double, C)>[(0, pal.mid), (.55, pal.innerHot), (1, pal.outer.mul(0))];
    final ctr = <(double, C)>[(0, pal.outer), (.42, pal.mid), (.85, pal.innerHot), (1, pal.innerHot.mul(0))];
    paintTongue(_pL, _bboxL, lat, 0, lateralAlpha);
    paintTongue(_pR, _bboxR, lat, 0, lateralAlpha);
    paintTongue(_pC, _bbox, ctr, spec.mini ? 1 : 2.5, 1);

    // núcleo translúcido
    final cb = _bboxCore;
    final ccx = cb.center.dx, ccy = cb.center.dy + cb.height * .35;
    final cr = math.max(cb.width, cb.height);
    {
      final cgb = Paint()
        ..shader = ui.Gradient.radial(Offset(ccx, ccy), cr, [
          colOf(pal.core),
          colOf(pal.innerHot, .85),
          colOf(pal.innerHot, 0),
        ], [0, .55, 1], TileMode.clamp);
      canvas.drawPath(_pCore, cgb);
    }
    // punto de ignición
    final sw = baseWidth * .5, sh = baseHeight * .08, sx = cx, sy = baseY - baseHeight * .02;
    canvas.save();
    canvas.translate(sx, sy);
    canvas.scale(1, sh / sw);
    final sg = ui.Gradient.radial(Offset.zero, math.max(sw, sh), [
      colOf(pal.core),
      colOf(pal.innerHot, .6),
      colOf(pal.innerHot, 0),
    ], [0, .55, 1], TileMode.clamp);
    canvas.drawCircle(Offset.zero, sw / 2, Paint()..shader = sg);
    canvas.restore();

    // chispas — nacimiento con RNG compartido
    final spawnRate = 3 + 21 * vitality;
    final spawnProb = spawnRate * dt;
    if (_sparks.length < _maxSparks && FlameInstance.spawnRng.next() < spawnProb) {
      final roll = FlameInstance.spawnRng.next();
      double wf = .85, hf = 1.0, lx = 0;
      if (roll < .6) {
        wf = .85;
        hf = 1.0;
      } else if (roll < .8) {
        wf = .55;
        hf = .72;
        lx = -baseWidth * .20 * _leanScale!;
      } else {
        wf = .55;
        hf = .68;
        lx = baseWidth * .22 * _leanScale!;
      }
      final u = .15 + FlameInstance.spawnRng.next() * .80;
      final side = FlameInstance.spawnRng.next() < .5 ? -1.0 : 1.0;
      final leanAtU = lx * u * u;
      final cxA = cx + leanAtU;
      final belly = 1 + .15 * math.sin(u * math.pi);
      double env = math.pow(1 - u, 1.4) * belly;
      if (u > .92) env *= (1 - u) / .08;
      final halfW = baseWidth * wf * .5 * env;
      _sparks.add(_Spark(
        cxA + side * halfW,
        baseY - u * baseHeight * hf,
        -(baseHeight * (.12 + FlameInstance.spawnRng.next() * .14)),
        side * baseWidth * (.015 + FlameInstance.spawnRng.next() * .04),
        FlameInstance.spawnRng.next() * math.pi * 2,
        baseWidth * (spec.mini ? (.045 + FlameInstance.spawnRng.next() * .05) : (.008 + FlameInstance.spawnRng.next() * .014)),
        1.6 + FlameInstance.spawnRng.next() * 1.4,
        math.min(15, (u * 16).floor()),
      ));
    }
    final sparkAlphaMul = .45 + .55 * vitality, sparkSizeMul = .7 + .5 * vitality;
    final sprRow = math.min(23, (math.min(spec.ev, spec.cap) * 24).floor());
    final sheetPal = withVitality(palAt((sprRow + .5) / 24), smoothstep(.05, .95, (sprRow + .5) / 24));
    for (final s in _sparks) {
      if (s.life <= 0) continue;
      final flicker = .55 + .45 * math.sin(t * math.pi * 2 * 7 + s.flickerPhase);
      final lifeFade = s.life < .1 ? s.life / .1 : (s.life > .75 ? (1 - s.life) / .25 : 1);
      final alpha = clampN(flicker * lifeFade * .9 * sparkAlphaMul, 0, 1);
      final col = flameRampColor(sheetPal, (s.kb + .5) / 16);
      final r4 = s.r * sparkSizeMul * 4;
      _radialRect(canvas, col, Offset(s.x, s.y), r4 / 2, alpha, const [0, .4, 1], const [1, .4, 0]);
    }
  }

  ui.Picture _buildStatic() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    final R = spec.ring, cx = _cx!, baseY = _baseY!, baseHeight = _baseH!;
    final pal = _pal!, lateralAlpha = _latA!;
    // glow
    final glowC = Offset(cx, baseY - baseHeight * .40);
    final glowFadeDist = .18 * R + .40 * baseHeight;
    final glowR = math.min(R * 2.2, glowFadeDist * 2.15);
    final ga = math.min(.9, pal.glow.a * 1.5);
    _radialRect(c, pal.glow, glowC, glowR, ga, const [0, .10, .20, .30, .38, .5], const [1, .5, .2, .07, .02, 0]);
    // haze
    final hazeCY = baseY - baseHeight * .35;
    final hazeFadeDist = .18 * R + .35 * baseHeight;
    final hazeR = math.min(R * 1.5, hazeFadeDist * 1.9);
    final hcy = hazeCY + .4 * hazeR;
    final ha = math.min(.85, pal.haze.a * 1.3);
    _radialRect(c, pal.haze, Offset(cx, hcy), hazeR, ha, const [0, .13, .26, .36, .42, .5], const [1, .5, .2, .07, .02, 0]);
    // halos (geometría t=0)
    _buildTongues(0);
    void haloOf(Rect b, double alphaMul) {
      if (alphaMul < .02) return;
      final hcx = b.center.dx, hcy2 = b.center.dy;
      final hr = math.max(b.width, b.height) * 1.5;
      final A = pal.halo.a * alphaMul;
      _radialRect(c, pal.halo, Offset(hcx, hcy2), hr, A, const [0, .13, .26, .36, .42, .5], const [1, .5, .2, .07, .02, 0]);
    }

    haloOf(_bbox, 1);
    haloOf(_bboxL, lateralAlpha);
    haloOf(_bboxR, lateralAlpha);
    return recorder.endRecording();
  }

  void _radialRect(Canvas c, C col, Offset center, double r, double alphaMul, List<double> offsets, List<double> mults) {
    if (r <= 0) return;
    final base = Color.fromRGBO(col.r.round(), col.g.round(), col.b.round(), 1);
    final colors = <Color>[];
    final stops = <double>[];
    for (int i = 0; i < offsets.length; i++) {
      final a = clampN(col.a * mults[i] * alphaMul, 0, 1);
      if (a < 0.004 && i > 0) continue;
      colors.add(base.withAlpha((a * 255).round()));
      stops.add(offsets[i]);
    }
    if (colors.length < 2) return;
    c.drawRect(Rect.fromCircle(center: center, radius: r),
        Paint()..shader = ui.Gradient.radial(center, r, colors, stops, TileMode.clamp));
  }

  void dispose() {
    _staticPic?.dispose();
    _staticPic = null;
    _lastFrame?.dispose();
    _lastFrame = null;
  }
}

// ══════════════════ FlameEngine — UN ticker compartido ══════════════════
// v14.25 · EL MOTOR ES UN LISTENABLE — ChangeNotifier: cada latido
// notifica a los PINTORES directamente (CustomPaint(repaint: motor))
// sin pasar por setState: CERO rebuilds por fotograma. Antes cada
// llama hacía setState 30-60 veces por segundo (con 30+ llamas
// montadas eran miles de builds por segundo — el tirón que el
// Director vio en su móvil). Hoy las llamas SOLO SE PINTAN: el
// árbol no se toca, la GPU vuela. La matemática y la cadencia del
// canon quedan INTACTAS letra por letra.
class FlameEngine extends ChangeNotifier {
  static final FlameEngine I = FlameEngine._();
  FlameEngine._();

  final List<FlameInstance> flames = [];
  Ticker? _ticker;
  int _fc = 0;
  double _ema = 16;
  double _lastMs = 0;
  int _mountCounter = 0;

  bool manual = false;
  double manualT = 0, manualNow = 0;

  /// Modo manual: avanza UN fotograma y notifica a las llamas (goldens).
  void manualTick() {
    _fc++;
    _ema = 16;
    notifyListeners();
  }

  void mount(FlameInstance f) {
    f._alt = _mountCounter++ & 1;
    flames.add(f);
  }

  void unmount(FlameInstance f) {
    f.dispose();
    flames.remove(f);
  }

  int _shells = 0;

  void start(TickerProvider vsync) {
    _shells++;
    // el ticker se RE-CREA con cada shell (el de una zona/test anterior
    // muere con su FakeAsync — jamás arrastramos un ticker zombi).
    // OJO: al reemplazar el árbol, el initState del shell NUEVO corre
    // ANTES que el dispose del viejo — el contador decide si parar.
    _ticker?.dispose();
    _ticker = Ticker(_frame);
    _ticker!.start();
  }

  void stop() {
    _shells--;
    if (_shells > 0) return; // hay un shell más nuevo vivo
    _ticker?.dispose();
    _ticker = null;
    _shells = 0;
  }

  void _frame(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1000.0;
    final dt = _lastMs == 0 ? 16.0 : now - _lastMs;
    _lastMs = now;
    _ema = _ema * .92 + math.min(dt, 100) * .08;
    _fc++;
    // v14.49 · EL FRENO DE LA CASA — con el pager en marcha, el
    // motor NO late: cada llama guarda su último frame (viven en
    // RepaintBoundary) y el swipe se lleva el fotograma ENTERO.
    // El ticker sigue (el reloj es real): al soltar, la brasa
    // retoma su marcha sin salto alguno.
    if (LigaQuieta.frenada) return;
    notifyListeners();
  }

  /// (t, now) del fotograma — ciclo 2500ms, como el canon.
  (double, double) clock() {
    if (manual) return (manualT, manualNow);
    final now = _ticker != null && _ticker!.isActive
        ? (SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds / 1000.0)
        : DateTime.now().millisecondsSinceEpoch.toDouble();
    return ((now % 2500) / 2500, now);
  }

  bool get slow => _ema > 34;
  bool get running => _ticker != null && _ticker!.isActive;
  int get frameCount => _fc;

  void reset() {
    for (final f in List.of(flames)) {
      unmount(f);
    }
    FlameInstance.resetRng();
    _fc = 0;
    _lastMs = 0;
    _mountCounter = 0;
  }
}

/// Widget: una llama viva montada al motor compartido.
class FlameView extends StatefulWidget {
  final FlameSpec spec;
  /// v4.4 · la ficha PRENDE: quien monta la llama recibe SU instancia
  /// para mutarle la ev en vivo (canon openSheet: ev .04→tgt 700ms).
  final void Function(FlameInstance inst)? onMounted;
  const FlameView({super.key, required this.spec, this.onMounted});

  @override
  State<FlameView> createState() => _FlameViewState();
}

class _FlameViewState extends State<FlameView> {
  late FlameInstance _inst;

  @override
  void initState() {
    super.initState();
    _inst = FlameInstance(widget.spec);
    FlameEngine.I.mount(_inst);
    widget.onMounted?.call(_inst);
  }

  @override
  void didUpdateWidget(covariant FlameView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec != widget.spec) {
      // v4.1 · canon renderRows: cada re-render MONTA la llama de SU
      // receta. Si la receta cambia (rerank, AVIVAR, leña), la instancia
      // vieja se despide y la nueva nace — JAMAS pinta el usuario de antes.
      FlameEngine.I.unmount(_inst);
      _inst = FlameInstance(widget.spec);
      FlameEngine.I.mount(_inst);
      // v4.4 · la nueva instancia también se entrega (el PRENDE de la
      // ficha sigue a su llama cuando cambia de miembro).
      widget.onMounted?.call(_inst);
    }
  }

  @override
  void dispose() {
    FlameEngine.I.unmount(_inst);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec.S;
    // v14.25 · LA LLAMA SIN REBUILDS — el pintor escucha al motor
    // (CustomPaint(repaint:)): cada latido repinta SIN tocar el
    // árbol. El RepaintBoundary explícito (v4.6) sigue: la llama arde
    // en SU capa sin arrastrar a nadie.
    return RepaintBoundary(
      child: SizedBox(
        width: s,
        height: s,
        child: CustomPaint(
          size: Size(s, s),
          painter: _FlamePainter(_inst),
          isComplex: true,
          willChange: true,
        ),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  final FlameInstance inst;
  // v14.25 · el motor manda: cada latido = UN repaint (sin builds).
  // shouldRepaint SOLO importa si el widget renace con OTRA llama
  // (spec cambiado): entonces sí, pinta ya.
  _FlamePainter(this.inst) : super(repaint: FlameEngine.I);
  @override
  void paint(Canvas canvas, Size size) {
    final (t, now) = FlameEngine.I.clock();
    inst.render(canvas, t, now, FlameEngine.I.frameCount, FlameEngine.I.slow);
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.inst != inst;
}
