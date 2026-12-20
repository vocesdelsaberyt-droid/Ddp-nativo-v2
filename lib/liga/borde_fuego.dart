// lib/liga/borde_fuego.dart
// ═══════════════════════════════════════════════════════════════════
// v13.18 «PÍXEL POR PÍXEL» — EL PUERTO COMPLETO del drawFlameBorder
// del canon (fuego-v37.20.html · BORDER_STYLE='flame').
//
// El Director: «quiero una réplica exacta, exacta, exacta». La
// v13.16 dibujaba SOLO el esqueleto (aura + 5 filos + segmentos):
// faltaban las LLAMAS DEL CONTORNO. El canon pinta:
//
//   · EL AURA HORNEADA — radial (cx, cy-h*.08, w*.85) glow .30 +
//     4 franjas de borde (reach 30, α .19), aditivo (lighter).
//   · EL FILO DE 5 CAPAS — glow 17 α.05 · outer 6.5 α.06 · mid
//     3.6 α.14 · brasa 2.3 α.4 · blanco 1.55 α.9 (sobre los PUNTOS
//     del rectángulo redondeado, no un stroke matemático).
//   · 18 SEGMENTOS que respiran (umbral .34).
//   · 4 ESQUINAS con sprite mid (α .13·qk).
//   · 6 CHISPAS VIAJERAS (hotWhite 11px, dirección alternante).
//   · LOS CLÚSTERES — las lenguas del contorno: brasa base (mid
//     sprite h·1.56 α .14) + corazón (hotWhite 9px α .4) + sus
//     FILAMENTOS (4 capas strokeSmooth + puntas), todo con su
//     fase áurea y su «lick».
//   · EL SURGE — un cometa que recorre el filo (puntos ±9 con 3
//     capas + sprite 20px α .55) y aviva los clústeres cercanos
//     (exp(-(dC²)/200)).
//   · LAS BRASAS VOLADORAS (fbe) — física real (gravedad 20,
//     arrastre, vaivén sinusoidal), pintadas como el drawEmberP
//     del canon (sprite + cola de velocidad + shard).
//
// Todo vive del reloj compartido LlamaReloj (cero tickers propios)
// y se re-determina solo cuando la tarjeta cambia de talla.
// ═══════════════════════════════════════════════════════════════════

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'llama_nativa.dart' show LlamaReloj;

// ── LA PALETA DEL CAMPEÓN (FLAME_PAL del canon, 5 familias) ─────────
class _Pal {
  const _Pal(this.core, this.innerHot, this.mid, this.outer, this.glow,
      this.spark);
  final List<int> core, innerHot, mid, outer, glow, spark;
}

const List<_Pal> _flamePal = [
  // 0 · YESCA (ev 0)
  _Pal([255, 233, 176], [255, 154, 61], [224, 66, 27], [122, 22, 4],
      [224, 66, 27], [255, 176, 80]),
  // 1 · BRASA
  _Pal([255, 244, 214], [255, 194, 74], [255, 106, 26], [140, 26, 6],
      [255, 106, 26], [255, 200, 96]),
  // 2 · HOGUERA
  _Pal([255, 255, 255], [255, 226, 122], [255, 138, 31], [178, 30, 10],
      [255, 138, 31], [255, 224, 128]),
  // 3 · DORADA
  _Pal([255, 255, 255], [255, 241, 176], [255, 181, 61], [224, 66, 27],
      [255, 181, 61], [255, 240, 160]),
  // 4 · PLASMA (ev 1 — el campeón que quema a 100)
  _Pal([255, 255, 255], [214, 240, 255], [122, 200, 255], [46, 107, 255],
      [122, 200, 255], [220, 238, 255]),
];

List<int> _lerpC(List<int> a, List<int> b, double t) => [
      (a[0] + (b[0] - a[0]) * t).round(),
      (a[1] + (b[1] - a[1]) * t).round(),
      (a[2] + (b[2] - a[2]) * t).round(),
    ];

class _PalViva {
  _PalViva(this.p) {
    hotWhite = _lerpC(p.core, [255, 255, 255], .35);
    brasa = _lerpC(p.innerHot, p.core, .45);
    segCol = _lerpC(p.innerHot, _lerpC(p.core, [255, 255, 255], .35), .35);
    // la rampa del canon (rampStops): core→innerHot→mid→outer en 7
    stops = [
      for (var i = 0; i < 7; i++)
        _ramp(p.core, p.innerHot, p.mid, p.outer, i / 6)
    ];
  }
  final _Pal p;
  late final List<int> hotWhite; // lerp(core, blanco, .35)
  late final List<int> brasa; // lerp(innerHot, core, .45)
  late final List<int> segCol; // lerp(innerHot, hotWhite, .35)
  late final List<List<int>> stops; // rampStops(core..outer, 7)
}

List<int> _ramp(List<int> a, List<int> b, List<int> c, List<int> d, double u) {
  if (u < 1 / 3) return _lerpC(a, b, u * 3);
  if (u < 2 / 3) return _lerpC(b, c, (u - 1 / 3) * 3);
  return _lerpC(c, d, (u - 2 / 3) * 3);
}

_PalViva _palDe(double ev) {
  final e = ev.clamp(0.0, 1.0);
  final s = e * (_flamePal.length - 1);
  final i = math.min(s.floor(), _flamePal.length - 2);
  final t = s - i;
  final A = _flamePal[i], B = _flamePal[i + 1];
  return _PalViva(_Pal(
    _lerpC(A.core, B.core, t),
    _lerpC(A.innerHot, B.innerHot, t),
    _lerpC(A.mid, B.mid, t),
    _lerpC(A.outer, B.outer, t),
    _lerpC(A.glow, B.glow, t),
    _lerpC(A.spark, B.spark, t),
  ));
}

Color _c(List<int> rgb, [double a = 1]) =>
    Color.fromARGB((255 * a).round(), rgb[0], rgb[1], rgb[2]);

// ── EL SPRITE (radial 64 del canon, cacheado como imagen) ─────────
final Map<String, ui.Image> _sprites = {};

ui.Image _sprite(List<int> col) {
  final k = '${col[0]},${col[1]},${col[2]}';
  return _sprites.putIfAbsent(k, () {
    final r = ui.PictureRecorder();
    final c = Canvas(r, const Rect.fromLTRB(-32, -32, 32, 32));
    c.drawRect(
      const Rect.fromLTRB(-32, -32, 32, 32),
      Paint()
        ..shader = RadialGradient(colors: [
          _c(col, 1),
          _c(col, .60),
          _c(col, .20),
          _c(col, 0),
        ], stops: const [0, .22, .55, 1]).createShader(
            Rect.fromCircle(center: Offset.zero, radius: 32)),
    );
    return r.endRecording().toImageSync(64, 64);
  });
}

void _drawSprite(Canvas canvas, List<int> col, Offset p, double diam,
    double alpha) {
  if (alpha <= .012) return;
  final img = _sprite(col);
  final r = diam / 2;
  canvas.drawImageRect(
    img,
    const Rect.fromLTRB(0, 0, 64, 64),
    Rect.fromCircle(center: p, radius: r),
    Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0)),
  );
}

/// El coláseo de una brasa voladora (el fbe del canon).
class _Fbe {
  _Fbe(this.x, this.y, this.vx, this.vy, this.r, this.max, this.warm)
      : ph = _rng() * 6.28,
        tf = _rng();
  double x, y, vx, vy, r, age = 0;
  final double max, ph, tf;
  final bool warm;
}

/// rng determinista para la construcción (el canon usa Math.random:
/// la DISTRIBUCIÓN es lo que se porta, no el valor exacto).
final math.Random _random = math.Random(913);
double _rng() => _random.nextDouble();

// ── UNA LENGUA DEL CONTORNO (cluster + filamentos) ─────────────────
class _Fil {
  _Fil(this.bx, this.by, this.ang, this.lean, this.h, this.w, this.curve,
      this.ph, this.sp, this.dim);
  final double bx, by, ang, lean, h, w, curve, ph, sp, dim;
}

class _Cluster {
  _Cluster(this.x, this.y, this.nx, this.ny, this.e, this.h, this.ci,
      this.ph, this.sp, this.fils);
  final double x, y, nx, ny, h, ph, sp;
  final String e;
  final int ci;
  final List<_Fil> fils;
  double lick = 0;
  bool k2 = false;
}

// ── EL BORDE DE FUEGO — widget vivo ────────────────────────────────
class BordeFuego extends StatelessWidget {
  const BordeFuego({super.key, required this.ev, this.margen = 44});

  /// v13.18 · diagnóstico del banco: cuántas lenguas viven.
  static int get debugLenguas =>
      _BordeFuegoPintor._clusters?.length ?? -1;
  static int get debugFils =>
      _BordeFuegoPintor._clusters?.fold<int>(0, (s, c) => s + c.fils.length) ?? -1;
  static int get debugFbe => _BordeFuegoPintor._fbe.length;

  /// La evolución de HOY del campeón (elige la familia de la paleta).
  final double ev;

  /// Cuánto se derrama alrededor de la tarjeta (reach 30 + chispas).
  final double margen;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        // v13.19 · capa propia: el borde late sin re-rasterizar el podio
        child: AnimatedBuilder(
          animation: LlamaReloj.lista,
          builder: (context, _) {
            final t = LlamaReloj.t * 1000; // ms, como tAbs
            return CustomPaint(
              isComplex: true,
              willChange: true,
              painter: _BordeFuegoPintor(ev: ev, margen: margen, t: t),
            );
          },
        ),
      ),
    );
  }
}

class _BordeFuegoPintor extends CustomPainter {
  const _BordeFuegoPintor({
    required this.ev,
    required this.margen,
    required this.t,
  });

  final double ev, margen, t;

  // ── geometría cacheada (el telescopio del canon) ─────────────────
  static Rect? _b;
  static List<Offset>? _rr;
  static List<Offset>? _rrLoop;
  static List<_Cluster>? _clusters;
  static double _dt = .016;

  @override
  void paint(Canvas canvas, Size size) {
    // v13.20 · EL RELOJ DE VERDAD — el dt era un .016 fijo aunque
    // el borde late a ~36 fps: las brasas volaban al 57% de su
    // velocidad real y los acumuladores corrían lentos. Ahora el
    // dt es el tiempo REAL entre pinturas (como el rAF del canon).
    if (_tPrev > 0) {
      _dt = ((t - _tPrev) / 1000).clamp(0.004, 0.05);
    }
    _tPrev = t;
    final pal = _palDe(ev);
    final b = Rect.fromLTWH(
        margen, margen, size.width - 2 * margen, size.height - 2 * margen);
    if (b.width < 8 || b.height < 8) return;
    _relojMs = t;

    if (_b != b) {
      _b = b;
      _rr = _rrPts(b, 12, 7.5);
      _rrLoop = [..._rr!, _rr![0]];
      _clusters = _buildClusters(b, _rr!);
      _fbe.clear();
    }

    final fl = .8 + .2 * math.sin(t * .009) * math.sin(t * .0031 + 1.7);
    final cx = b.center.dx, cy = b.center.dy;

    // TODO el motor vive en una capa ADITIVA (el lighter del canon).
    canvas.saveLayer(Offset.zero & size, Paint()..blendMode = BlendMode.plus);

    // ── 1 · EL AURA HORNEADA ───────────────────────────────────────
    final auraR = Rect.fromCircle(
        center: Offset(cx, cy - b.height * .08), radius: b.width * .85);
    canvas.drawRect(
      auraR,
      Paint()
        ..shader = RadialGradient(colors: [
          _c(pal.p.glow, .30),
          _c(pal.p.glow, 0),
        ]).createShader(auraR),
    );
    const reach = 30.0, al = .19;
    void franja(Gradient g, Rect r) =>
        canvas.drawRect(r, Paint()..shader = g.createShader(r));

    franja(
      LinearGradient(
        begin: const Alignment(0, 1),
        end: const Alignment(0, -1),
        colors: [_c(pal.p.glow, al), _c(pal.p.glow, 0)],
      ),
      Rect.fromLTWH(b.left - 6, b.top - reach, b.width + 12, reach),
    );
    franja(
      LinearGradient(
        begin: const Alignment(0, -1),
        end: const Alignment(0, 1),
        colors: [_c(pal.p.glow, al * .75), _c(pal.p.glow, 0)],
      ),
      Rect.fromLTWH(b.left - 6, b.bottom, b.width + 12, reach * .75),
    );
    franja(
      LinearGradient(
        begin: const Alignment(1, 0),
        end: const Alignment(-1, 0),
        colors: [_c(pal.p.glow, al), _c(pal.p.glow, 0)],
      ),
      Rect.fromLTWH(b.left - reach, b.top - 6, reach, b.height + 12),
    );
    franja(
      LinearGradient(
        begin: const Alignment(-1, 0),
        end: const Alignment(1, 0),
        colors: [_c(pal.p.glow, al), _c(pal.p.glow, 0)],
      ),
      Rect.fromLTWH(b.right, b.top - 6, reach, b.height + 12),
    );

    final rr = _rr!;
    final nP = rr.length;
    final rrLoop = _rrLoop!;

    // ── 2 · EL FILO DE 5 CAPAS (strokePts sobre los puntos) ─────────
    void strokePts(List<Offset> pts, Color color, double w, double a) {
      if (a <= .012 || pts.length < 2) return;
      final p = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (var i = 1; i < pts.length; i++) {
        p.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w
            ..strokeJoin = StrokeJoin.miter
            ..strokeCap = StrokeCap.round
            ..color = color.withValues(alpha: a));
    }

    strokePts(rrLoop, _c(pal.p.glow), 17, .05 * fl);
    strokePts(rrLoop, _c(pal.p.outer), 6.5, .06 * fl);
    strokePts(rrLoop, _c(pal.p.mid), 3.6, .14 * fl);
    strokePts(rrLoop, _c(pal.brasa), 2.3, .4 * fl);
    strokePts(rrLoop, _c(pal.hotWhite), 1.55, .9 * fl);

    // ── 3 · LOS 18 SEGMENTOS QUE RESPIRAN ──────────────────────────
    const seg18 = 18;
    final per = nP / seg18;
    for (var sg = 0; sg < seg18; sg++) {
      final breathe = .5 +
          .5 * math.sin(t * .0011 * (1 + sg * .17) + sg * 2.399).abs();
      if (breathe < .34) continue;
      final a = (sg * per).floor();
      final z = math.min(nP - 1, ((sg + 1) * per).floor());
      final p = Path()..moveTo(rr[a].dx, rr[a].dy);
      for (var q = a + 1; q <= z; q++) {
        p.lineTo(rr[q].dx, rr[q].dy);
      }
      canvas.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..color = _c(pal.segCol, .26 * breathe * fl));
    }

    // ── 4 · LAS 4 ESQUINAS (sprite mid 32) ─────────────────────────
    final corners = [
      [b.left + 12, b.top + 12, 1.0, 1.0],
      [b.right - 12, b.top + 12, -1.0, 1.0],
      [b.left + 12, b.bottom - 12, 1.0, -1.0],
      [b.right - 12, b.bottom - 12, -1.0, -1.0],
    ];
    for (final qc in corners) {
      final qk =
          .7 + .3 * math.sin(t * .0021 + qc[0] * .13 + qc[1] * .07);
      _drawSprite(canvas, pal.p.mid,
          Offset(qc[0] + qc[2] * 9, qc[1] + qc[3] * 9), 32, .13 * qk * fl);
    }

    // ── 5 · LAS 6 CHISPAS VIAJERAS (hotWhite 11) ────────────────────
    for (var k = 0; k < 6; k++) {
      var uu = (k / 6 + t * .0000105 * (1 + k * .3) * (k % 2 == 1 ? 1 : -1)) % 1;
      if (uu < 0) uu += 1;
      final p = rr[(uu * nP).floor()];
      final fk = .6 + .4 * math.sin(t * .013 + k * 1.9);
      _drawSprite(canvas, pal.hotWhite, p, 11, .34 * fk);
    }

    // ── 6 · EL SURGE (el cometa del filo) ─────────────────────────
    final su = (t * .0003846) % 1;
    final siF = su * nP;
    final siI = siF.floor();
    final surgePt = rr[siI];

    // ── 7 · LOS CLÚSTERES (las lenguas del contorno) ───────────────
    final gust = 1 + .3 * math.sin(t * .00047) * math.sin(t * .00013 + 1.3);
    final clusters = _clusters!;
    for (final cl in clusters) {
      final clBreath = .84 + .16 * math.sin(t * .0014 * cl.sp + cl.ph);
      if (cl.lick > 0) cl.lick = math.max(0, cl.lick - _dt * 2.4);
      final dS = (cl.ci - siF).abs();
      final dC = math.min(dS, nP - dS);
      final sboost = math.exp(-(dC * dC) / 200);
      if (sboost > .62 && !cl.k2) {
        cl.k2 = true;
        cl.lick = 1;
        if (_fbe.length < 14 && cl.e != 'B') {
          _fbe.add(_Fbe(
              cl.x,
              cl.y,
              -cl.ny * (46 + _rng() * 44) + cl.nx * 16 * (_rng() - .5),
              cl.nx * (46 + _rng() * 44) - 14,
              .9 + _rng() * .8,
              .7 + _rng() * .7,
              _rng() < .55));
        }
      }
      if (sboost < .25) cl.k2 = false;
      final sbA = 1 + .55 * sboost;
      final hx = cl.x + cl.nx * cl.h * .55, hy = cl.y + cl.ny * cl.h * .55;
      _drawSprite(canvas, pal.p.mid, Offset(hx, hy), cl.h * 1.56,
          .14 * clBreath * fl * sbA);
      _drawSprite(canvas, pal.hotWhite, Offset(cl.x, cl.y), 9,
          .4 * clBreath * (1 + .5 * sboost));

      // los filamentos de cada lengua
      for (final f in cl.fils) {
        final breath = .8 + .2 * math.sin(t * .0019 * f.sp + f.ph);
        final flick =
            .6 + .4 * math.sin(t * .031 * f.sp + f.ph * 2.1) * math.sin(t * .011 + f.ph);
        final h = f.h * breath * (1 + cl.lick * .5) * (1 + .5 * sboost);
        if (h < 4) continue;
        final ph = t * .0017 * f.sp + f.ph;
        final pts = <Offset>[];
        for (var s = 0; s <= 7; s++) {
          final u = s / 7;
          final ang = f.ang + f.lean * u * u;
          final d = u * h;
          final sway = math.sin(ph + u * 4.6) * f.curve *
                  math.pow(u, 1.2).toDouble() * gust +
              math.sin(ph * 2.3 + u * 9.7) * f.curve * .38 * u * gust;
          pts.add(Offset(
            f.bx + math.cos(ang) * d - math.sin(ang) * sway,
            f.by + math.sin(ang) * d + math.cos(ang) * sway,
          ));
        }
        // strokeSmooth de 4 capas (outer ancho tenue, medio, fino, caliente)
        void smooth(int i0, int i1, Color col, double w, double a) {
          if (a <= .012 || i1 <= i0 || pts.length < 2) return;
          final p = Path()..moveTo(pts[i0].dx, pts[i0].dy);
          for (var i = i0 + 1; i < i1; i++) {
            final mx = (pts[i].dx + pts[i + 1].dx) / 2;
            final my = (pts[i].dy + pts[i + 1].dy) / 2;
            p.quadraticBezierTo(pts[i].dx, pts[i].dy, mx, my);
          }
          p.lineTo(pts[i1].dx, pts[i1].dy);
          canvas.drawPath(
              p,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = math.max(.5, w)
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round
                ..color = col.withValues(alpha: a.clamp(0.0, 1.0)));
        }

        if (h > 9) {
          smooth(0, 7, _c(pal.p.outer), f.w * 1.8, .085 * f.dim * flick * sbA);
        }
        final bA = .34 * f.dim * (.8 + .2 * flick) * sbA;
        smooth(0, 4, _c(pal.p.mid), f.w * 1.3, bA);
        smooth(3, 7, _c(pal.p.mid), f.w * .7, bA * .68);
        smooth(0, 4, _c(pal.hotWhite), f.w * .6,
            .85 * f.dim * (.75 + .25 * flick) * sbA);
        // la PUNTA con su aleteo
        if (h > 12) {
          final tp = pts[pts.length - 1], pp = pts[pts.length - 2];
          final tx = tp.dx + (tp.dx - pp.dx) * .38;
          final ty = tp.dy + (tp.dy - pp.dy) * .38;
          final p2 = Path()
            ..moveTo(tp.dx, tp.dy)
            ..quadraticBezierTo(
                tp.dx + (tx - tp.dx) * .4 + ((f.ph % 1) - .5) * 3,
                tp.dy + (ty - tp.dy) * .4,
                tx + math.sin(ph * 3.1) * 2.4,
                ty + math.cos(ph * 2.7) * 2.4);
          canvas.drawPath(
              p2,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = .8
                ..strokeCap = StrokeCap.round
                ..color = _c(pal.p.mid, .32 * flick * f.dim));
        }
      }
    }

    // ── 8 · EL HALO DEL SURGE (±9 puntos, 3 capas + núcleo) ───────
    {
      final sk = .68 + .32 * math.sin(t * .021);
      final seg = <Offset>[];
      for (var q = -9; q <= 9; q++) {
        seg.add(rr[(((siI + q) % nP) + nP) % nP]);
      }
      strokePts(seg, _c(pal.p.glow), 11, .16 * sk);
      strokePts(seg, _c(pal.p.mid), 4.6, .45 * sk);
      strokePts(seg, _c(pal.hotWhite), 2, .95 * sk);
      _drawSprite(canvas, pal.hotWhite, surgePt, 20, .55 * sk);
      // el segundo surge (solo en pantallas anchas — aquí 393: no)
    }

    // ── 9 · LAS BRASAS DEL SURGE + LAS DE LOS LICKS ────────────────
    _accSg += _dt;
    if (_accSg > .1 && _fbe.length < 14 && surgePt.dy < b.top + b.height * .55) {
      _accSg = 0;
      final fx2 = -(surgePt.dy - cy), fy2 = (surgePt.dx - cx);
      final m2 = math.max(.001, math.sqrt(fx2 * fx2 + fy2 * fy2));
      _fbe.add(_Fbe(
          surgePt.dx,
          surgePt.dy,
          fx2 / m2 * (60 + _rng() * 55),
          fy2 / m2 * (60 + _rng() * 55) - 12,
          .7 + _rng() * .7,
          .55 + _rng() * .6,
          _rng() < .6));
    }
    _accFl += _dt;
    if (_accFl >= _nextFl && clusters.isNotEmpty && _fbe.length < 14) {
      _accFl = 0;
      _nextFl = .5 + _rng() * .6;
      final cand =
          clusters.where((c) => c.e == 'T').toList(growable: false);
      if (cand.isNotEmpty) {
        final cl = cand[_rng().floor() % cand.length];
        if (cl.fils.isNotEmpty) {
          final f = cl.fils[_rng().floor() % cl.fils.length];
          cl.lick = 1;
          _fbe.add(_Fbe(
              f.bx + math.cos(f.ang) * f.h * .85,
              f.by + math.sin(f.ang) * f.h * .85,
              (_rng() - .5) * 14,
              -(18 + _rng() * 26),
              .8 + _rng() * .7,
              .9 + _rng() * .9,
              _rng() < .5));
        }
      }
    }

    // ── 10 · FÍSICA Y PINTURA DE LAS BRASAS VOLADORAS ──────────────
    for (var i = _fbe.length - 1; i >= 0; i--) {
      final p = _fbe[i];
      p.age += _dt;
      final k = p.age / p.max;
      if (k >= 1 ||
          p.x < b.left - 4 ||
          p.x > b.right + 4 ||
          p.y < b.top - 34 ||
          p.y > b.bottom + 10) {
        _fbe.removeAt(i);
        continue;
      }
      p.vy += 20 * _dt;
      p.vy *= (1 - .12 * _dt);
      p.vx *= (1 - .06 * _dt);
      p.vx += math.sin(p.ph + p.age * 2.2) * 9 * _dt;
      p.x += p.vx * _dt;
      p.y += p.vy * _dt;
      _drawEmberP(canvas, p, pal);
    }

    canvas.restore();
  }

  // el drawEmberP del canon (sprite + cola de velocidad + shard)
  static void _drawEmberP(Canvas canvas, _Fbe p, _PalViva pal) {
    final k = (p.age / p.max).clamp(0.0, 1.0);
    final fade = k < .10 ? k / .10 : 1 - (k - .10) / .90;
    final tw =
        .62 + .38 * math.sin(p.ph + _relojMs * .006 * (1 + p.tf));
    final a = (fade * tw).clamp(0.0, 1.0);
    final ramp = p.warm ? pal.stops : pal.stops;
    final col = ramp[((k * (ramp.length - 1)).round()).clamp(0, ramp.length - 1)];
    final r = p.r * (1 - k * .26);
    // el halo (sprite ×2.7)
    _drawSprite(canvas, col, Offset(p.x, p.y), r * 5.4, a * .30);
    // la cola de velocidad
    final sp = math.max(.001, math.sqrt(p.vx * p.vx + p.vy * p.vy));
    final tl = (sp * .085).clamp(1.0, 5.5);
    final p2 = Path()
      ..moveTo(p.x - p.vx / sp * tl, p.y - p.vy / sp * tl)
      ..lineTo(p.x, p.y);
    canvas.drawPath(
        p2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(.8, r * .9)
          ..strokeCap = StrokeCap.round
          ..color = _c(col, a * .5));
    // el shard (corazón)
    canvas.drawCircle(Offset(p.x, p.y), math.max(.35, r * .45),
        Paint()..color = _c(ramp[1], a * .8));
  }

  // ── rrPts del canon: los puntos del rectángulo redondeado ────────
  static List<Offset> _rrPts(Rect b, double rad, double step) {
    final pts = <Offset>[];
    final x1 = b.right, y1 = b.bottom;
    void corner(double cx, double cy, double a0, double a1) {
      final seg = math.max(2, ((a1 - a0).abs() * rad / step).round());
      for (var i = 0; i <= seg; i++) {
        final a = a0 + (a1 - a0) * i / seg;
        pts.add(Offset(cx + math.cos(a) * rad, cy + math.sin(a) * rad));
      }
    }

    void side(double ax, double ay, double bx, double by) {
      final d = (Offset(bx, by) - Offset(ax, ay)).distance;
      final seg = math.max(1, (d / step).round());
      for (var i = 1; i <= seg; i++) {
        pts.add(Offset(
          ax + (bx - ax) * i / seg,
          ay + (by - ay) * i / seg,
        ));
      }
    }

    side(b.left + b.width / 2, b.top, x1 - rad, b.top);
    corner(x1 - rad, b.top + rad, -math.pi / 2, 0);
    side(x1, b.top + rad, x1, y1 - rad);
    corner(x1 - rad, y1 - rad, 0, math.pi / 2);
    side(x1 - rad, y1, b.left + rad, y1);
    corner(b.left + rad, y1 - rad, math.pi / 2, math.pi);
    side(b.left, y1 - rad, b.left, b.top + rad);
    corner(b.left + rad, b.top + rad, math.pi, math.pi * 1.5);
    side(b.left + rad, b.top, b.left + b.width / 2, b.top);
    return pts;
  }

  // ── edgeOf del canon ─────────────────────────────────────────────
  static String _edgeOf(Rect b, double x, double y) {
    const r = 13.0;
    if (y < b.top + 2.5 && x > b.left + r && x < b.right - r) return 'T';
    if (y > b.bottom - 2.5 && x > b.left + r && x < b.right - r) return 'B';
    if (x < b.left + 2.5 && y > b.top + r && y < b.bottom - r) return 'L';
    if (x > b.right - 2.5 && y > b.top + r && y < b.bottom - r) return 'R';
    return 'C';
  }

  // ── buildClusters del canon (con rng determinista) ────────────────
  static List<_Cluster> _buildClusters(Rect b, List<Offset> pts) {
    final out = <_Cluster>[];
    const golden = 2.39996;
    final n = pts.length;
    var i = 2, voids = 0;
    while (i < n - 2) {
      final p = pts[i];
      final e = _edgeOf(b, p.dx, p.dy);
      var nx = p.dx - b.center.dx, ny = p.dy - b.center.dy;
      final m = math.max(.001, math.sqrt(nx * nx + ny * ny));
      nx /= m;
      ny /= m;
      final nb = .5 + .5 * math.sin(i * .052) * math.sin(i * .021 + 1.7);
      if (voids > 0 || (nb < .4 && _rng() < .9)) {
        voids = math.max(voids - 1, nb < .2 ? 2 : 1);
        i += 2;
        continue;
      }
      double hBase;
      double upTilt = 0;
      if (e == 'T' || e == 'B') {
        hBase = 8 + _rng() * 5;
      } else if (e == 'L' || e == 'R') {
        hBase = 8 + _rng() * 5;
        upTilt = .62 + _rng() * .5;
      } else {
        hBase = 9 + _rng() * 4;
      }
      final nF = (e == 'B' || e == 'T')
          ? 2
          : (nb > .6)
              ? 3 + (_rng() * 1.8).floor()
              : 2 + (_rng() * 1.2).floor();
      final fils = <_Fil>[];
      for (var k = 0; k < nF; k++) {
        final h = hBase * (.5 + _rng() * .55);
        final side = e == 'L' || e == 'R';
        final fx = -ny, fy = nx;
        double dx, dy;
        if (e == 'T' || e == 'B') {
          final along = _rng() < .74 ? 1.0 : -1.0;
          final mix = .3 + _rng() * .38;
          dx = fx * along + nx * mix;
          dy = fy * along + ny * mix;
        } else if (side) {
          dx = nx * (.16 + _rng() * .2);
          dy = -1 + (_rng() - .5) * .34;
        } else {
          dx = nx + fx * .5;
          dy = ny + fy * .5;
        }
        final ang = math.atan2(dy, dx);
        fils.add(_Fil(
          p.dx + (_rng() - .5) * 2.8,
          p.dy + (_rng() - .5) * 2.8,
          ang + (_rng() - .5) * .2,
          (_rng() - .5) * .55 + (e == 'T' || e == 'B' ? -.12 : 0),
          h,
          1.7 + _rng() * 1.1,
          (1.1 + _rng() * 2.2) * (side ? 1.75 : 1),
          (i * golden + k * .9) % 6.283,
          .8 + _rng() * .8,
          .7 + _rng() * .4,
        ));
      }
      out.add(_Cluster(p.dx, p.dy, nx, ny, e, hBase, i,
          (i * golden) % 6.283, .8 + _rng() * .5, fils));
      i += 1 + (_rng() * 1.6).floor();
    }
    return out;
  }

  static final List<_Fbe> _fbe = [];
  static double _accSg = 0, _accFl = 0, _nextFl = .6;
  static double _relojMs = 0;
  static double _tPrev = 0;

  @override
  bool shouldRepaint(covariant _BordeFuegoPintor old) =>
      // v13.20 · EL BORDE VIVO — el pintor se RE-CREA cada latido con
      // un t nuevo; si no comparamos t, Flutter consideraba que «nada
      // cambió» y el borde quedaba CONGELADO en su primer fotograma
      // («no va la animación del borde, no sé por qué»). Ahora late.
      true;
}

// ═══════════════════════════════════════════════════════════════════
// v13.19 · EL BORDE ELÉCTRICO — el puerto del drawBorder del canon
// (fborder SIN .b-flame): aura tenue + micro-segmentos que respiran
// + LOS RAYOS VIAJEROS (arcos con horquillas) + sus brasas.
// ═══════════════════════════════════════════════════════════════════

class _Arco {
  List<Offset> pts;
  List<List<Offset>> forks;
  double age = 0, max, seed;
  _Arco(this.pts, this.forks, this.max, this.seed);
}

class _ChispaEl {
  double x, y, vx, vy, r, age = 0, max, ph, tf;
  _ChispaEl(this.x, this.y, this.vx, this.vy, this.r, this.max, this.ph, this.tf);
}

class BordeElectrico extends StatelessWidget {
  const BordeElectrico({super.key, required this.ev, this.margen = 44});

  final double ev;
  final double margen;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: LlamaReloj.lista,
          builder: (context, _) {
            final t = LlamaReloj.t * 1000;
            return CustomPaint(
              isComplex: true,
              willChange: true,
              painter: _BordeElectricoPintor(ev: ev, margen: margen, t: t),
            );
          },
        ),
      ),
    );
  }
}

class _BordeElectricoPintor extends CustomPainter {
  const _BordeElectricoPintor({
    required this.ev,
    required this.margen,
    required this.t,
  });

  final double ev, margen, t;

  static Rect? _b;
  static List<Offset>? _rr;
  static final List<_Arco> _arcos = [];
  static final List<_ChispaEl> _chis = [];
  static double _acc = 0, _next = .3, _cursor = 0, _dt = .016, _tPrev = 0;

  static final math.Random _rng = math.Random(7331);

  @override
  void paint(Canvas canvas, Size size) {
    // v13.20 · dt real (la vida de los rayos al pulso del canon).
    if (_tPrev > 0) {
      _dt = ((t - _tPrev) / 1000).clamp(0.004, 0.05);
    }
    _tPrev = t;
    final pal = _palDe(ev);
    final b = Rect.fromLTWH(
        margen, margen, size.width - 2 * margen, size.height - 2 * margen);
    if (b.width < 8 || b.height < 8) return;
    if (_b != b) {
      _b = b;
      _rr = _rrPtsEl(b, 12, 7.5);
      _arcos.clear();
      _chis.clear();
    }
    final rr = _rr!;
    final n = rr.length;
    final cx = b.center.dx, cy = b.center.dy;

    Offset norm(int i) {
      final p = rr[i];
      final nx = p.dx - cx, ny = p.dy - cy;
      final m = nx == 0 && ny == 0 ? 1.0 : math.sqrt(nx * nx + ny * ny);
      return Offset(nx / m, ny / m);
    }

    final fl = .75 + .25 * math.sin(t * .009) * math.sin(t * .0031 + 1.7);

    // EL AURA — radial (cx, cy-h*.08, w*.85) glow .13·fl.
    canvas.saveLayer(Offset.zero & size, Paint()..blendMode = BlendMode.plus);
    final auraR = Rect.fromCircle(
        center: Offset(cx, cy - b.height * .08), radius: b.width * .85);
    canvas.drawRect(
      auraR,
      Paint()
        ..shader = RadialGradient(colors: [
          _c(pal.p.glow, .13 * fl),
          _c(pal.p.glow, 0),
        ]).createShader(auraR),
    );

    // LOS MICRO-SEGMENTOS — cada 5 puntos, gate .45, alpha .04+.07·br.
    final segP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i += 5) {
      final ph = i * .71;
      final br = math.max(
          0.0, math.sin(t * .0016 + ph) * math.sin(t * .0043 + ph * 2.3));
      if (br < .45) continue;
      final p = rr[i], q = rr[(i + 1) % n];
      canvas.drawLine(p, q, segP..color = _c(pal.p.outer, .04 + .07 * br));
    }

    // LOS RAYOS VIAJEROS — nacen cada .16–.42 s (máx 4).
    _acc += _dt;
    if (_acc >= _next && _arcos.length < 4) {
      _acc = 0;
      _next = .16 + _rng.nextDouble() * .26;
      final largo = _rng.nextDouble() < .4;
      final len = math.max(
          4, (n * (largo ? .24 + _rng.nextDouble() * .2 : .08 + _rng.nextDouble() * .12)).floor());
      _cursor = (_cursor + n * (0.18 + _rng.nextDouble() * 0.3)) % n;
      var i0 = ((_cursor + (_rng.nextDouble() - .5) * n * .1 + n) % n).floor();
      final dir = _rng.nextDouble() < .5 ? 1 : -1;
      final pts = <Offset>[];
      var off = 0.0;
      for (var s = 0; s <= len; s++) {
        final idx = ((i0 + dir * s) % n + n) % n;
        off = _rng.nextDouble() < .3
            ? (_rng.nextDouble() - .5) * 8.5
            : off * .55 + (_rng.nextDouble() - .5) * 3.6;
        final nn = norm(idx);
        pts.add(rr[idx] + Offset(nn.dx * off, nn.dy * off));
      }
      final forks = <List<Offset>>[];
      final nf = 2 + _rng.nextInt(2);
      for (var f = 0; f < nf && pts.length > 7; f++) {
        final at = 2 + _rng.nextInt(pts.length - 4);
        final nn = norm(((i0 + dir * at) % n + n) % n);
        final rot = (.5 + _rng.nextDouble() * .75) * (_rng.nextDouble() < .5 ? 1 : -1);
        final fp = <Offset>[pts[at]];
        var ang = math.atan2(nn.dy, nn.dx) + rot;
        final steps = 2 + _rng.nextInt(2);
        for (var s2 = 1; s2 <= steps; s2++) {
          ang += (_rng.nextDouble() - .5) * .7;
          final st = 2.2 + _rng.nextDouble() * 2.4;
          fp.add(fp[s2 - 1] + Offset(math.cos(ang) * st, math.sin(ang) * st));
        }
        forks.add(fp);
      }
      _arcos.add(_Arco(pts, forks, .18 + _rng.nextDouble() * .27, _rng.nextDouble() * 10));
      final nn0 = norm(i0);
      final nCh = 3 + _rng.nextInt(3);
      for (var s = 0; s < nCh && _chis.length < 16; s++) {
        _chis.add(_ChispaEl(
          pts[0].dx,
          pts[0].dy,
          nn0.dx * (14 + _rng.nextDouble() * 22) + (_rng.nextDouble() - .5) * 14,
          nn0.dy * (14 + _rng.nextDouble() * 22) - 10 - _rng.nextDouble() * 22,
          .8 + _rng.nextDouble() * .8,
          .7 + _rng.nextDouble() * .8,
          _rng.nextDouble() * 6.28,
          _rng.nextDouble(),
        ));
      }
    }

    // El rayo vive .18–.45 s: brillo sube y cae (la vida del canon).
    _arcos.removeWhere((a) {
      a.age += _dt;
      return a.age >= a.max;
    });
    for (final a in _arcos) {
      final k = a.age / a.max;
      final brillo = math.sin(math.pi * k.clamp(0.0, 1.0));
      void pinta(List<Offset> ps, double w, double alpha) {
        if (ps.length < 2 || alpha <= .01) return;
        final p = Path()..moveTo(ps[0].dx, ps[0].dy);
        for (var i = 1; i < ps.length; i++) {
          p.lineTo(ps[i].dx, ps[i].dy);
        }
        canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..color = _c(pal.p.core, alpha));
      }

      pinta(a.pts, 2.0, .65 * brillo);
      pinta(a.pts, .8, .95 * brillo);
      for (final f in a.forks) {
        pinta(f, 1.0, .5 * brillo);
      }
    }

    // LAS BRASAS DEL RAYO — chispas frías que se apagan.
    _chis.removeWhere((s) {
      s.age += _dt;
      return s.age >= s.max;
    });
    for (final s in _chis) {
      final k = (s.age / s.max).clamp(0.0, 1.0);
      final flick = .55 + .45 * math.sin(t * .04 + s.ph);
      final a = (1 - k) * flick * .8;
      if (a <= .02) continue;
      final c = s.tf < .7 ? pal.hotWhite : pal.p.mid;
      final sp = _sprite(c);
      final r4 = s.r * 4;
      final dst = Rect.fromCenter(
          center: Offset(s.x + s.vx * s.age * .28, s.y + s.vy * s.age * .28 - s.age * s.age * 18),
          width: r4,
          height: r4);
      canvas.drawImageRect(
          sp,
          Rect.fromLTWH(0, 0, sp.width.toDouble(), sp.height.toDouble()),
          dst,
          Paint()
            ..isAntiAlias = true
            ..filterQuality = FilterQuality.medium
            ..color = Color.fromARGB((a * 255).round(), 255, 255, 255));
    }
    canvas.restore();
  }

  // El sampler del contorno — el MISMO del BordeFuego (el rrPts).
  static List<Offset> _rrPtsEl(Rect b, double rad, double step) =>
      _BordeFuegoPintor._rrPts(b, rad, step);

  @override
  bool shouldRepaint(covariant _BordeElectricoPintor old) =>
      true; // v13.20 · t cambia cada latido: el rayo vive
}
