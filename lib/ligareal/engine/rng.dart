// Matemáticas del canon — puerto exacto de las utilidades JS
// (clampN, smoothstep, lerp, rgb2hsl/hsl2rgb, mulberry32, seedHash).
import 'dart:math' as math;

double clampN(double x, double a, double b) => math.min(b, math.max(a, x));
double smoothstep(double e0, double e1, double x) {
  final t = clampN((x - e0) / (e1 - e0), 0, 1);
  return t * t * (3 - 2 * t);
}

double lerpN(double a, double b, double t) => a + (b - a) * t;

/// Math.imul de JS — multiplicación entera de 32 bits (patrón de bits mod 2^32).
int imul32(int a, int b) {
  final aHi = (a >> 16) & 0xFFFF, aLo = a & 0xFFFF;
  final bHi = (b >> 16) & 0xFFFF, bLo = b & 0xFFFF;
  final ll = aLo * bLo;
  final mid = aHi * bLo + aLo * bHi + (ll >> 16);
  return ((mid << 16) | (ll & 0xFFFF)) & 0xFFFFFFFF;
}

/// Color RGBA como 4 dobles [r,g,b,a] — espejo de los arrays JS.
class C {
  double r, g, b, a;
  C(this.r, this.g, this.b, [this.a = 1]);

  C.mul0(C o)
      : r = o.r,
        g = o.g,
        b = o.b,
        a = o.a;

  static C lerp(C a, C b, double t) => C(
        lerpN(a.r, b.r, t),
        lerpN(a.g, b.g, t),
        lerpN(a.b, b.b, t),
        lerpN(a.a, b.a, t),
      );

  /// sc(c, m): multiplica alfa.
  C mul(double m) => C(r, g, b, a * m);

  List<double> _rgb2hsl(double r0, double g0, double b0) {
    r0 /= 255;
    g0 /= 255;
    b0 /= 255;
    final mx = math.max(r0, math.max(g0, b0));
    final mn = math.min(r0, math.min(g0, b0));
    double h = 0, s = 0;
    final l = (mx + mn) / 2;
    if (mx != mn) {
      final d = mx - mn;
      s = l > .5 ? d / (2 - mx - mn) : d / (mx + mn);
      if (mx == r0) {
        h = (g0 - b0) / d + (g0 < b0 ? 6 : 0);
      } else if (mx == g0) {
        h = (b0 - r0) / d + 2;
      } else {
        h = (r0 - g0) / d + 4;
      }
      h /= 6;
    }
    return [h, s, l];
  }

  List<int> _hsl2rgb(double h, double s, double l) {
    if (s == 0) {
      final v = (l * 255).round();
      return [v, v, v];
    }
    final q = l < .5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    double f(double t) {
      t = (t + 1) % 1;
      if (t < 1 / 6) return p + (q - p) * 6 * t;
      if (t < .5) return q;
      if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
      return p;
    }

    return [
      (f(h + 1 / 3) * 255).round(),
      (f(h) * 255).round(),
      (f(h - 1 / 3) * 255).round(),
    ];
  }

  /// modC(c, sat, li, a): HSL vitality del canon.
  C mod(double sat, double li, [double? alpha]) {
    final hsl = _rgb2hsl(r, g, b);
    final rgb = _hsl2rgb(hsl[0], clampN(hsl[1] * sat, 0, 1), clampN(hsl[2] * li, 0, 1));
    return C(rgb[0].toDouble(), rgb[1].toDouble(), rgb[2].toDouble(), alpha ?? a);
  }

  @override
  String toString() => 'C($r,$g,$b,$a)';
}

/// mulberry32 — PRNG determinista del canon (chispas compartidas: 7331).
class Mulberry32 {
  int _a;
  Mulberry32([this._a = 0]);

  double next() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = imul32(_a ^ (_a >>> 15), 1 | _a);
    t = (t + imul32(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
  }

  void reset(int a) => _a = a;
}

/// seedHash(str) — firma generativa por username (canon línea 8530).
int seedHash(String str) {
  int h = 5381;
  for (int i = 0; i < str.length; i++) {
    h = ((h << 5) + h + str.codeUnitAt(i)) & 0xFFFFFFFF;
  }
  // JS ((h<<5)+h+c)|0 es signed 32; Math.abs(h)%9973 — el patrón de bits es
  // el mismo, el signo no altera el módulo del valor absoluto.
  final signed = h >= 0x80000000 ? h - 0x100000000 : h;
  return (signed.abs() % 9973) + 1;
}
