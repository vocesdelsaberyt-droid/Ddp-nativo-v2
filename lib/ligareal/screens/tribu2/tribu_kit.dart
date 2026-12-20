// ═══ TU TRIBU 2 · kit compartido — colores, textos, interruptores y
//     el estado visualmente local de la vista (TribuLocal).
//     Puerto 1:1 del CSS/JS del canon FUEGO-v37.19 (bloques tc-*/tp-*
//     de 018-v17-7-el-selector-del-trono.css).
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart' hide svg;

import '../../app_state.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import '../../engine/flame.dart';
import '../../../theme/fuego_tokens.dart';

// ── colores puntuales del bloque TU TRIBU (extraídos del CSS) ──
class TC {
  static const gold = F.gold; // #FFD166
  static const amber = F.amber; // #FFB53D
  static const amberDeep = F.amberDeep; // #FF8A1F
  static const cream = F.cream; // #FFF3D9
  static const textMid = F.textMid; // #C9C2B4
  static const textLow = F.textLow; // #8A8579
  static const textDim = F.textDim; // #6E695C
  static const ink = Color(0xFF2B1400); // tinta oscura sobre oro
  static const e8b04f = Color(0xFFE8B04F); // oro cincelado (Anton)
  static const winGreen = Color(0xFF7DDF8A);
  static const hotRed = Color(0xFFFF6A55);
  static const ff8a75 = Color(0xFFFF8A75);
  static const ffe9b8 = Color(0xFFFFE9B8);
}

/// El texto con tracking del canon — letter-spacing en px lógicos.
class Tx extends StatelessWidget {
  final String data;
  final String family;
  final double size;
  final FontWeight weight;
  final double ls;
  final Color color;
  final double? height;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign textAlign;
  final List<Shadow>? shadows;
  final List<TextSpan>? _spans;
  const Tx(this.data,
      {super.key,
      this.family = F.fontData,
      this.size = 10,
      this.weight = FontWeight.w700,
      this.ls = 1,
      this.color = F.cream,
      this.height,
      this.maxLines = 1,
      this.overflow = TextOverflow.ellipsis,
      this.textAlign = TextAlign.start,
      this.shadows = const []})
      : _spans = null;

  /// Texto con UN tramo dorado (los <b> del canon).
  const Tx.rich(this.data, List<TextSpan>? spans,
      {super.key,
      this.family = F.fontData,
      this.size = 10,
      this.weight = FontWeight.w700,
      this.ls = 1,
      this.color = F.cream,
      this.height,
      this.maxLines = 1,
      this.overflow = TextOverflow.ellipsis,
      this.textAlign = TextAlign.start,
      this.shadows = const []})
      : _spans = spans;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      letterSpacing: ls,
      color: color,
      height: height,
      shadows: shadows,
    );
    final spans = _spans;
    if (spans != null) {
      return Text.rich(
        TextSpan(style: style, children: [TextSpan(text: data), ...spans]),
        maxLines: maxLines,
        overflow: overflow,
        softWrap: maxLines != 1,
        textAlign: textAlign,
      );
    }
    return Text(
      data,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: maxLines != 1,
      textAlign: textAlign,
      style: style,
    );
  }
}

/// Nombre tallado en oro (gradiente + filo de luz, como tc-id h2).
class GoldCarved extends StatelessWidget {
  final String data;
  final double size;
  final double ls;
  const GoldCarved(this.data, {super.key, this.size = 30, this.ls = 2.8});

  @override
  Widget build(BuildContext context) {
    final child = Tx(
      data,
      family: F.fontDisplay,
      size: size,
      weight: FontWeight.w400,
      ls: ls,
      color: Colors.white,
      shadows: [
        Shadow(color: Color(0xB3FFE7B2), offset: Offset(0, 1)), // filo de luz
        Shadow(color: FColors.scrim(0.58), offset: Offset(0, -1), blurRadius: 1),
        Shadow(color: Color(0x2BFFAA3C), blurRadius: 13),
      ],
    );
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (b) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF3D9), Color(0xFFFFF3D9), FColors.gold],
        stops: [0, .26, .88],
      ).createShader(b),
      child: child,
    );
  }
}

/// Resplandor radial (elipses de brasa del canon: lechos, halos, suelos).
class Blob extends StatelessWidget {
  final double w, h;
  final Color color;
  final double opacity;
  final Alignment center;
  final double fade; // 0..1 — dónde muere
  const Blob(this.w, this.h, this.color, {super.key, this.opacity = 1, this.center = Alignment.center, this.fade = .7});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      height: h,
      child: CustomPaint(
        painter: _BlobPainter(color, opacity, center, fade),
        size: Size(w, h),
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  final Color color;
  final double opacity;
  final Alignment center;
  final double fade;
  _BlobPainter(this.color, this.opacity, this.center, this.fade);
  @override
  void paint(Canvas canvas, Size size) {
    // v4.5 · LA ELIPSE DEL CANON: los lechos son radial-gradient(ellipse)
    // — el gradiente circular sobre el rect se salía de la elipse real y
    // las brasas leían como BASE RECTANGULAR (VLM r3). Se pinta en el
    // espacio cuadrado w×w y se aplasta al alto real (como CanonRadial).
    final rect = Offset.zero & size;
    canvas.save();
    canvas.scale(1, size.height / size.width);
    final side = size.width;
    final c = Offset(side * (center.x + 1) / 2, side * (center.y + 1) / 2);
    final paint = Paint()
      ..shader = ui.Gradient.radial(
          c,
          side * .72,
          [color.withValues(alpha: opacity), color.withValues(alpha: opacity * .45), color.withValues(alpha: 0)],
          [0, fade * .66, 1],
          TileMode.clamp);
    canvas.drawRect(Offset.zero & Size(side, side), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BlobPainter old) =>
      old.color != color || old.opacity != opacity || old.center != center || old.fade != fade;
}

/// hairline con degradado — las juntas de forja del canon.
class Hairline extends StatelessWidget {
  final double h;
  final List<Color>? colors;
  final List<double> stops;
  // v17: el degradado por defecto usa el ámbar con aire (no puede
  // ser const) — llega como fallback en build, no como default.
  const Hairline({super.key, this.h = 1, this.colors, this.stops = const [0, .5, 1]});
  @override
  Widget build(BuildContext context) {
    final degradado = colors ??
        [Colors.transparent, FColors.emberAt(0.4), Colors.transparent];
    return Container(
      height: h,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: degradado, stops: stops),
      ),
    );
  }
}

/// Interruptor forjado (.sw-fg: 46×26 — carbón frío / brasa encendida).
class SwFg extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  final double w, h;
  const SwFg({super.key, required this.on, required this.onTap, this.w = 46, this.h = 26});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 240),
        curve: Curves.ease,
        width: w,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: on
              ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF241505), Color(0xFF3A2308)])
              : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF171310), Color(0xFF241E15)]),
          border: Border.all(color: on ? FColors.flameAt(0.4) : const Color(0x1AFFF4D9)),
          boxShadow: on
              ? [BoxShadow(color: FColors.flameAt(0.16), blurRadius: 12, spreadRadius: 0)]
              : [BoxShadow(color: FColors.scrim(0.55), blurRadius: 5, offset: Offset(0, 2))],
        ),
        child: Stack(children: [
          AnimatedPositioned(
            duration: Duration(milliseconds: 240),
            curve: Curves.ease,
            left: on ? 3 + 20 : 3,
            top: 4,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: on
                    ? RadialGradient(
                        center: Alignment(-0.28, -0.36),
                        colors: [Color(0xFFFFE9B8), FColors.ember, Color(0xFFE0811F)],
                        stops: [0, .55, .85])
                    : RadialGradient(
                        center: Alignment(-0.28, -0.36),
                        colors: [Color(0xFF6B6156), Color(0xFF3A342B), Color(0xFF2A251E)],
                        stops: [0, .62, 1]),
                boxShadow: on
                    ? [BoxShadow(color: FColors.emberAt(0.75), blurRadius: 10), BoxShadow(color: FColors.flameAt(0.35), blurRadius: 20)]
                    : [BoxShadow(color: FColors.scrim(0.6), blurRadius: 4, offset: Offset(0, 2))],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Segmento LISTA/AROS y FORJA/CASA (.tm-seg).
class TmSeg extends StatelessWidget {
  final List<(String, String)> options; // (valor, label)
  final String value;
  final void Function(String) onPick;
  const TmSeg({super.key, required this.options, required this.value, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: FColors.emberAt(0.22)),
        color: const Color(0xB80A0806),
        boxShadow: [BoxShadow(color: FColors.scrim(0.5), blurRadius: 3, offset: Offset(0, 1))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final (v, l) in options)
          GestureDetector(
            onTap: () => onPick(v),
            child: Container(
              padding: const EdgeInsets.fromLTRB(11, 5, 11, 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                gradient: v == value
                    ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FColors.gold, FColors.ember])
                    : null,
                boxShadow: v == value
                    ? [BoxShadow(color: FColors.emberAt(0.35), blurRadius: 9)]
                    : null,
              ),
              child: Tx(l,
                  family: F.fontUi,
                  size: 7.4,
                  weight: FontWeight.w900,
                  ls: 1.5,
                  color: v == value ? TC.ink : F.textDim),
            ),
          ),
      ]),
    );
  }
}

/// Placa tp-chg (Cambiar/Forjar/Invitar…) — el botón utilitario forjado.
class TpChg extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool disabled;
  const TpChg(this.label, {super.key, this.onTap, this.disabled = false});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? .38 : 1,
      child: GestureDetector(
        onTap: disabled ? null : onTap,
        child: Container(
          height: 27,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xCC261E13), Color(0xCC171910)]),
            border: Border.all(color: FColors.goldAt(0.32)),
            boxShadow: [
              BoxShadow(color: Color(0x1AFFE9B8), blurRadius: 1, offset: Offset(0, 1)),
              BoxShadow(color: FColors.scrim(0.45), blurRadius: 1, offset: Offset(0, -1)),
            ],
          ),
          child: Tx(label,
              family: F.fontData,
              size: 7.2,
              weight: FontWeight.w800,
              ls: 1.2,
              color: F.gold),
        ),
      ),
    );
  }
}

/// Cabecera de sección de LA PUERTA (.tp-h) con hairline a la derecha.
class TpH extends StatelessWidget {
  final String label;
  final String? badge;
  final bool zero;
  final bool mando;
  const TpH(this.label, {super.key, this.badge, this.zero = false, this.mando = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 9),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        if (mando)
          Container(
            width: 5,
            height: 5,
            margin: const EdgeInsets.only(right: 8),
            transform: Matrix4.rotationZ(math.pi / 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [FColors.gold, FColors.flame]),
              boxShadow: [BoxShadow(color: FColors.emberAt(0.6).withValues(alpha: .6), blurRadius: 7)],
            ),
          ),
        Tx(label, size: 8, weight: FontWeight.w900, ls: 2.3, color: F.textLow),
        if (badge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              gradient: zero ? null : const LinearGradient(colors: [FColors.gold, FColors.ember]),
              color: zero ? FColors.emberAt(0.12) : null, // v4.8 · 8 dígitos
              boxShadow: zero ? null : [BoxShadow(color: FColors.emberAt(0.4).withValues(alpha: .4), blurRadius: 10)],
            ),
            child: Tx(badge!,
                family: F.fontNum,
                size: 8.5,
                weight: FontWeight.w400,
                ls: .5,
                color: zero ? F.amber : TC.ink),
          ),
        ],
        const SizedBox(width: 8),
        Expanded(
          child: Hairline(colors: [FColors.emberAt(0.24), Colors.transparent], stops: [0, 1]),
        ),
      ]),
    );
  }
}

/// Sello verificado (tc-seal: 16×16 oro + check).
class Seal extends StatelessWidget {
  final double s;
  const Seal({super.key, this.s = 16});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [FColors.gold, FColors.flame]),
        boxShadow: [BoxShadow(color: FColors.emberAt(0.55).withValues(alpha: .55), blurRadius: 12)],
      ),
      child: Center(
        child: SvgPicture.string(
          '<svg viewBox="0 0 24 24" width="${s * .5625}" height="${s * .5625}" fill="none" stroke="#2B1400" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12.5l5 5L20 6.5"/></svg>',
          width: s * .5625,
          height: s * .5625,
        ),
      ),
    );
  }
}

/// Estrella del palmarés (stv — llena/next/silueta).
class StarV extends StatelessWidget {
  final String mode; // '' | on | next
  final double s;
  const StarV(this.mode, {super.key, this.s = 9.5});
  @override
  Widget build(BuildContext context) {
    final path =
        'M12 1.9l3.1 6.3 6.9 1-5 4.9 1.2 6.9L12 17.7l-6.2 3.3 1.2-6.9-5-4.9 6.9-1z';
    if (mode == 'on') {
      return SvgPicture.string(
        '<svg viewBox="0 0 24 24" width="$s" height="$s"><defs><linearGradient id="gStar" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#FFD166"/><stop offset="55%" stop-color="#FFB53D"/><stop offset="100%" stop-color="#FF8A1F"/></linearGradient></defs><path d="$path" fill="url(#gStar)"/></svg>',
        width: s,
        height: s,
      );
    }
    final color = mode == 'next' ? 'rgba(255,181,61,.5)' : 'rgba(255,181,61,.38)';
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" width="$s" height="$s"><path d="$path" fill="none" stroke="$color" stroke-width="2" stroke-linejoin="round"/></svg>',
      width: s,
      height: s,
    );
  }
}

/// Racimo del palmarés (tcDots) — 2 encendidas + 1 next (o placa con (N)).
class TcDots extends StatelessWidget {
  final int wins;
  final VoidCallback? onTapPts;
  const TcDots({super.key, required this.wins, this.onTapPts});
  @override
  Widget build(BuildContext context) {
    if (wins >= 3) {
      final show = math.min(wins, 8);
      return GestureDetector(
        onTap: onTapPts,
        child: Container(
          // canon .tc-dots .pts: padding 5px 9px 4px · gap 4.5 · b 11.5
          padding: const EdgeInsets.fromLTRB(9, 5, 9, 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: FColors.emberAt(0.18)),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB81C1711), Color(0xB8110E0A)]),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (int i = 0; i < show; i++) ...[
              if (i > 0) const SizedBox(width: 4.5),
              const StarV('on'),
            ],
            if (wins > 8)
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Tx('($wins)', family: F.fontNum, size: 11.5, weight: FontWeight.w400, ls: .5, color: TC.e8b04f),
              ),
          ]),
        ),
      );
    }
    // canon .tc-dots: gap 8 entre estrellas
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (int k = 0; k < 3; k++) ...[
        if (k > 0) const SizedBox(width: 8),
        StarV(k < wins ? 'on' : (k == wins ? 'next' : '')),
      ],
    ]);
  }
}

/// La llama del canon anclada a SU línea (mini por defecto).
/// [top] sigue la receta JS: `top = base - .627*S`.
class LineFlame extends StatelessWidget {
  final double ring;
  final int seed;
  final double ev;
  final double boxW;
  final double baseY;
  final bool mini;
  final bool duel;
  final double cap;
  const LineFlame({
    super.key,
    required this.ring,
    required this.seed,
    required this.ev,
    this.boxW = 74,
    this.baseY = 49,
    this.mini = true,
    this.duel = false,
    this.cap = 1,
  });

  @override
  Widget build(BuildContext context) {
    final spec = FlameSpec(ring: ring, seed: seed, ev: ev, mini: mini, duel: duel, cap: cap);
    final S = spec.S;
    return SizedBox(
      width: boxW,
      height: baseY + 10, // cotas propias: el Stack interno necesita altura
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: (boxW - S) / 2,
          top: baseY - .627 * S,
          child: FlameView(spec: spec),
        ),
      ]),
    );
  }
}

/// Reloj de LA GUERRA — cuenta atrás REAL al lunes 04:00.
/// Formato del canon (fmtCd2): «2D 06H» / «06H 02M». Jamás hardcode.
class WarClock extends StatefulWidget {
  final double size;
  final Color color;
  const WarClock({super.key, this.size = 9, this.color = F.textLow});
  @override
  State<WarClock> createState() => _WarClockState();
}

class _WarClockState extends State<WarClock> {
  Timer? _t;
  int _ms = 0;

  @override
  void initState() {
    super.initState();
    // v4.1 · canon 10985/13632: LA GUERRA rueda al ROLLOVER DIARIO 04:00
    // (WAR_DEADLINE = nextRollover04, refrescado al pasar) — NO al lunes.
    _ms = nextRollover04(DateTime.now().millisecondsSinceEpoch) - DateTime.now().millisecondsSinceEpoch;
    if (!AppState.testMode) {
      _t = Timer.periodic(const Duration(seconds: 1), (_) {
        final v = nextRollover04(DateTime.now().millisecondsSinceEpoch) - DateTime.now().millisecondsSinceEpoch;
        if (mounted) setState(() => _ms = v);
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  static String _fmt(int ms) {
    final s = math.max(0, ms) ~/ 1000;
    final d = s ~/ 86400, h = (s % 86400) ~/ 3600, m = (s % 3600) ~/ 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return d > 0 ? '${d}D ${two(h)}H' : '${two(h)}H ${two(m)}M';
  }

  @override
  Widget build(BuildContext context) {
    return Tx(_fmt(_ms), family: F.fontNum, size: widget.size, weight: FontWeight.w400, ls: .8, color: widget.color);
  }
}

/// fmtNum es-ES del canon (28.650).
String fmtNum(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    b.write(s[i]);
    final rest = s.length - 1 - i;
    if (rest > 0 && rest % 3 == 0) b.write('.');
  }
  return b.toString();
}

/// Iconos de LA HOJA DE MANDO (los cinco sellos del canon, 16.5px).
const kMmIcFicha =
    '<svg width="14" height="16.3" viewBox="0 0 24 28" aria-hidden="true"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gAmber)"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gCore)"/></svg>';
const kMmIcLena =
    '<svg width="16.5" height="18.15" viewBox="0 0 20 22" aria-hidden="true"><g transform="translate(4.1,.4) scale(.49)"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gAmber)"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gCore)"/></g><path d="M4.4 20.9 15.6 14.2" stroke="#C9A05C" stroke-width="2.5" stroke-linecap="round"/><path d="M4.4 14.2 15.6 20.9" stroke="#A87B43" stroke-width="2.5" stroke-linecap="round"/><circle cx="15.6" cy="14.2" r="1.55" fill="#E9D3A8"/><circle cx="4.4" cy="14.2" r="1.55" fill="#E9D3A8"/><circle cx="15.6" cy="20.9" r="1.55" fill="#E9D3A8"/><circle cx="4.4" cy="20.9" r="1.55" fill="#E9D3A8"/></svg>';
const kMmIcRango =
    '<svg width="16.5" height="16.5" viewBox="0 0 20 20" aria-hidden="true"><path d="M10 1.7l2.55 5.17 5.7.83-4.12 4.02.97 5.68L10 14.73l-5.1 2.67.97-5.68L1.75 7.7l5.7-.83z" fill="currentColor"/></svg>';
const kMmIcRol =
    '<svg width="16.5" height="16.5" viewBox="0 0 20 20" aria-hidden="true"><path d="M2.9 16.3 2.6 7.8 6.7 11.2 10 4.5 13.3 11.2 17.4 7.8 17.1 16.3Z" fill="currentColor"/></svg>';
const kMmIcKick =
    '<svg width="16.5" height="16.5" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M11.5 17.3H5.3A1.3 1.3 0 0 1 4 16V4a1.3 1.3 0 0 1 1.3-1.3h6.2"/><circle cx="8.9" cy="10" r=".85" fill="currentColor" stroke="none"/><path d="M13.3 13.2 16.5 10l-3.2-3.2"/><path d="M16.5 10H9.6"/></svg>';
const kIcGear =
    '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33h.01a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51h.01a1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82v.01a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1Z"/></svg>';

const kSvgChevRightSm =
    '<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M9 6l6 6-6 6"/></svg>';
const kSvgFlameLine =
    '<svg viewBox="0 0 24 28" width="10" height="11.5" aria-hidden="true"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gAmber)"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gCore)"/></svg>';
const kGPodium =
    '<svg viewBox="0 0 24 24" width="13" height="13" aria-hidden="true"><path d="M12 1.5l1.05 2.13 2.34.34-1.7 1.65.4 2.33L12 6.9l-2.1 1.1.4-2.33-1.7-1.65 2.35-.34z" fill="#FFD166"/><path d="M9.3 9.2h5.4c.6 0 1.1.5 1.1 1.1v9.7H8.2v-9.7c0-.6.5-1.1 1.1-1.1Z" fill="#FFD166"/><path d="M2.8 13.4h4.4c.6 0 1.1.5 1.1 1.1v5.5H1.7v-5.5c0-.6.5-1.1 1.1-1.1Z" fill="#C98A3E"/><path d="M16.8 11.6h4.4c.6 0 1.1.5 1.1 1.1v7.1h-6.6v-7.1c0-.6.5-1.1 1.1-1.1Z" fill="#E8B04F"/></svg>';
const kGHoguera =
    '<svg viewBox="0 0 24 24" width="13" height="13" aria-hidden="true"><g transform="translate(6.2,2.6) scale(.49)"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gAmber)"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gCore)"/></g><path d="M4.4 19.6 19.6 15.9" stroke="#C9A05C" stroke-width="2.3" stroke-linecap="round"/><path d="M19.6 19.6 4.4 15.9" stroke="#A87B43" stroke-width="2.3" stroke-linecap="round"/></svg>';
const kIcCruz =
    '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19V5M5 12l7-7 7 7"/></svg>';
const kIcEscudo =
    '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"><path d="M12 3l8 3v6c0 4.4-3.4 7.9-8 9-4.6-1.1-8-4.6-8-9V6l8-3Z"/></svg>';
const kIcEscudoOk =
    '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"><path d="M12 3l8 3v6c0 4.4-3.4 7.9-8 9-4.6-1.1-8-4.6-8-9V6l8-3Z"/><path d="M9 12l2 2 4-4" stroke-linecap="round"/></svg>';
const kIcLlamaChica =
    '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linejoin="round"><path d="M12 3.5c2.6 3.6 4.6 6.5 4.6 9.3A4.6 4.6 0 0 1 12 17.4a4.6 4.6 0 0 1-4.6-4.6c0-2.8 2-5.7 4.6-9.3Z"/></svg>';
const kIcFlameTc =
    '<svg viewBox="0 0 14 16" fill="none"><path d="M7 .6C8.5 3 12 4.4 12 8.2 12 11.6 9.8 14.6 7 14.6 4.2 14.6 2 11.6 2 8.2 2 4.4 5.5 3 7 .6Z" fill="currentColor"/><path d="M7 6.4C7.9 8 9.5 8.8 9.5 10.6 9.5 12.2 8.4 13.3 7 13.3 5.6 13.3 4.5 12.2 4.5 10.6 4.5 8.8 6.1 8 7 6.4Z" fill="#0E0B07" opacity=".5"/></svg>';
const kIcCheck =
    '<svg class="ok" viewBox="0 0 24 24" width="12" height="12" fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12.5l5 5L20 6.5"/></svg>';

/// El requisito de la puerta (TP_REQS).
class ReqOpt {
  final String v, k, s, ic;
  const ReqOpt(this.v, this.k, this.s, this.ic);
}

const kTpReqs = <ReqOpt>[
  ReqOpt('0', 'NINGUNO', 'ABRE A TODO FUEGO', '<path d="M4 21V10l8-6 8 6v11h-6v-6h-4v6H4Z" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"/>'),
  // v4.8 · LAS VICTORIAS VISTEN ESTRELLAS (mandato del dueño + canon v33
  // starMode: «el rombo muere del todo — un símbolo, un significado, UNA
  // marca»). STAR_PATH 10753: la MISMA gramática de la placa y EL MURO.
  ReqOpt('1', '1 VICTORIA', 'UN LUNES REINANDO', '<path d="M12 1.9l3.1 6.3 6.9 1-5 4.9 1.2 6.9L12 17.7l-6.2 3.3 1.2-6.9-5-4.9 6.9-1z" fill="currentColor"/>'),
  ReqOpt('2', '2 VICTORIAS', 'DOS LUNES REINANDO', '<path d="M12 1.9l3.1 6.3 6.9 1-5 4.9 1.2 6.9L12 17.7l-6.2 3.3 1.2-6.9-5-4.9 6.9-1z" fill="currentColor" transform="translate(-0.1,6.2) scale(.55)"/><path d="M12 1.9l3.1 6.3 6.9 1-5 4.9 1.2 6.9L12 17.7l-6.2 3.3 1.2-6.9-5-4.9 6.9-1z" fill="currentColor" transform="translate(10.9,6.2) scale(.55)"/>'),
  ReqOpt('hoy50', 'HOY \u2265 50', 'LA PRUEBA PRESENTE', '<path d="M12 3.6c2.5 3.5 4.4 6.3 4.4 9A4.4 4.4 0 0 1 12 17a4.4 4.4 0 0 1-4.4-4.4c0-2.7 1.9-5.5 4.4-9Z" fill="currentColor"/><path d="M12 10.8c.9 1.3 1.5 2.3 1.5 3.2a1.5 1.5 0 1 1-3 0c0-.9.6-1.9 1.5-3.2Z" fill="#1B140D"/>'),
];

// ═══ TRIBU LOCAL — el estado visual que no vive en AppState ═══
/// Regla de la misión: AppState no se toca; lo puramente visual
/// (caudal, tipografía, roles demo, requisito, renombre y la forja
/// completa del escudo) vive AQUÍ, reportado como hueco de AppState.
class TribuLocal extends ChangeNotifier {
  bool caudalOn = true; // «Caudal vivo» (tmCaudal)
  String tipo = 'forja'; // tipografía del nombre (forja|casa)
  String reqSel = '1'; // el requisito de la puerta (tb2.req)
  int renamedAt = 0; // tpRenameApply (un cambio por semana)
  Map<String, String> roles = {'you': 'jefe', 'marta': 'co'}; // TC_ROLES

  // LA HERRERÍA — lo que el creador forjó (TB.shield/motif/tint/div/
  // filo/timbre/img/crestAt del canon).
  String motif = 'rayo';
  String shape = 'clasico';
  String? tint, div, filo, timbre, img;
  int crestAt = 0;
  bool fdirty = false;

  void set(VoidCallback f) {
    f();
    notifyListeners();
  }

  /// cemento del escudo: 1 cambio por semana (credo al cerrar la forja).
  bool crestLocked(int nowMs) => crestAt > 0 && nowMs - crestAt < 7 * 24 * 3600 * 1000;
  int crestCdLeft(int nowMs) => math.max(0, crestAt + 7 * 24 * 3600 * 1000 - nowMs);
}
