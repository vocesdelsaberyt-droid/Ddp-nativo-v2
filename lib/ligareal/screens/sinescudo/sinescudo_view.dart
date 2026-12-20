// ═══ SIN ESCUDO — puerto 1:1 de viewNoShield (FUEGO-v37.19 líneas 7258-7299) ═══
// El estado honesto: la liga PAUSADA — tu fila apagada, el banner que la
// despierta, EL MAPA DE RANGOS (tierMap2) y las filas fantasma de un mundo
// que juega sin ti. CSS bloque 017-sin-escudo (2156-2587) + fila (1124-1347).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/model.dart';
import '../../engine/flame.dart';
import '../../engine/rng.dart';
import '../estilo2/est_widgets.dart';
import '../../../theme/fuego_tokens.dart';

/// grayscale(k) + brightness(b) — el filtro de CSS como matriz de color.
/// CSS: r' = b·((1-k)·r + k·luma) con luma=.2126r+.7152g+.0722b.
/// (el brightness multiplica los CANALES, jamás el alpha — y cada fila
/// escala TODOS sus coeficientes: sin fugas de canal = sin tinte)
ColorFilter greyMatrix({double gray = .92, double bright = .55}) {
  final k = gray, b = bright;
  final lr = .2126 * k, lg = .7152 * k, lb = .0722 * k, nk = 1 - k;
  return ColorFilter.matrix([
    b * (nk + lr), b * lg, b * lb, 0, 0, //
    b * lr, b * (nk + lg), b * lb, 0, 0, //
    b * lr, b * lg, b * (nk + lb), 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}

// ── LA CABECERA apagada (.noshield .lg-header) ──
class _NsHeader extends StatefulWidget {
  const _NsHeader();

  @override
  State<_NsHeader> createState() => _NsHeaderState();
}

class _NsHeaderState extends State<_NsHeader> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: .6,
      child: ColorFiltered(
        colorFilter: greyMatrix(),
        child: Container(
          margin: const EdgeInsets.only(bottom: 15), // .lg-header margin-bottom:15px
          padding: const EdgeInsets.fromLTRB(15, 16, 15, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: const Alignment(-.84, -2.1),
              end: const Alignment(0, 1),
              colors: [FColors.emberAt(0.16), Colors.transparent],
              stops: const [0, .6],
            ),
          ),
          child: Row(
            children: [
              // .sigil — el sigilo gris (llama estática respirando)
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(
                    begin: Alignment(0, -1), end: Alignment(0, 1),
                    colors: [Color(0xFF1E1E1E), Color(0xFF101010)],
                  ),
                  border: Border.all(color: FColors.goldAt(0.35)),
                  boxShadow: [BoxShadow(color: FColors.emberAt(0.14), blurRadius: 11)],
                ),
                child: ColorFiltered(
                  colorFilter: greyMatrix(gray: .9, bright: .6),
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(_c.value);
                      return Transform.scale(
                        scale: 1 + .045 * t,
                        child: Container(
                          decoration: BoxDecoration(
                            // .sigil .flame-wrap svg: drop-shadow(0 0 8px rgba(255,181,61,.55)) — σ=4
                            boxShadow: [BoxShadow(color: FColors.emberAt(0.55), blurRadius: 4)],
                            borderRadius: BorderRadius.all(Radius.circular(6)),
                          ),
                          child: svg(svgFlame24x28, w: 30, h: 34),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LA LIGA',
                        style: TextStyle(
                            fontFamily: F.fontDisplay,
                            fontSize: 29,
                            letterSpacing: 3.2,
                            height: 1,
                            color: Color(0xFF8A8579),
                            shadows: [Shadow(color: FColors.goldAt(0.3), blurRadius: 9)])),
                    const SizedBox(height: 4),
                    const Text('HOGUERA · SIN ESCUDO',
                        style: TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .6,
                            color: Color(0xFFA59C87))),
                  ],
                ),
              ),
              // .chip-live — PAUSADA
              Opacity(
                opacity: .5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: F.glass,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: F.glassBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: const BoxDecoration(color: Color(0xFF5A564D), shape: BoxShape.circle),
                      ),
                      const Text('PAUSADA',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                              color: F.textMid)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── EL BANNER que despierta tu fuego (.ns-banner) ──
class _NsBanner extends StatefulWidget {
  final VoidCallback onActivate;
  const _NsBanner({required this.onActivate});
  @override
  State<_NsBanner> createState() => _NsBannerState();
}

class _NsBannerState extends State<_NsBanner> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: FColors.flameAt(0.1),
        border: Border.all(color: FColors.emberAt(0.45)),
      ),
      child: Stack(
        children: [
          // box-shadow:0 0 28px rgba(255,181,61,.12) — FUERA, σ=14
          Positioned.fill(
              child: GlowOutside(radius: 12, color: FColors.emberAt(0.12), sigma: 14)),
          // ::after — el barrido de la seda (nsSweep 3.4s)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => LayoutBuilder(
                    builder: (context, box) {
                      final w = box.maxWidth;
                      final x = -w + _c.value * 2 * w;
                      return Stack(children: [
                        Positioned(
                          left: x,
                          top: 0,
                          bottom: 0,
                          width: w * .7,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.transparent, FColors.goldAt(0.12), Colors.transparent],
                                stops: [.3, .5, .7],
                              ),
                            ),
                          ),
                        ),
                      ]);
                    },
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // .ico — la llama hueca en su caja
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: FColors.emberAt(0.14),
                  border: Border.all(color: FColors.emberAt(0.4)),
                ),
                child: svg(svgHollowFlame, w: 20, h: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MODO HOGUERA — TU FUEGO DESCANSA',
                        style: TextStyle(
                            fontFamily: F.fontDisplay,
                            fontSize: 18,
                            letterSpacing: 1.6,
                            height: 1.2,
                            color: F.gold)),
                    const SizedBox(height: 4),
                    const Text.rich(
                      TextSpan(
                        style: TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 10.6,
                            height: 1.55,
                            fontWeight: FontWeight.w500,
                            color: F.textMid),
                        children: [
                          TextSpan(text: 'El '),
                          TextSpan(text: 'Escudo', style: TextStyle(color: F.cream, fontWeight: FontWeight.w700)),
                          TextSpan(text: ' enciende tu fuego en la liga. Esta semana espera tu señal.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // .ns-cta — el canon REAL (regla tardía pisa el ghost):
                    // naranja sólido #FF9A2F→#E6741A, 217×52, texto tinta
                    // (verificado con getComputedStyle en el DOM del canon)
                    FireCta(
                      label: 'ACTIVAR EL ESCUDO',
                      hug: true,
                      onTap: widget.onActivate,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── EL MAPA DE RANGOS (tierMap2 · renderTierMap) ──
class TierMap2 extends StatefulWidget {
  final bool dim; // .noshield .tier-map → gris, al 60%
  const TierMap2({super.key, this.dim = false});
  @override
  State<TierMap2> createState() => _TierMap2State();
}

class _TierMap2State extends State<TierMap2> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget map = Container(
      padding: const EdgeInsets.fromLTRB(14, 17, 14, 12),
      decoration: BoxDecoration(
        color: F.glass,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0x1AFFD566)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < TIERS.length; i++) ...[
            if (i > 0) _TmLink(lit: TIERS[i].$2),
            _TmNode(
              name: TIERS[i].$1,
              grad: 'gT${i + 1}',
              done: TIERS[i].$2,
              current: i == 2, // HOGUERA · AQUÍ (canon: done+cur)
              breath: _c,
            ),
          ],
        ],
      ),
    );
    if (!widget.dim) return map;
    return Opacity(opacity: .6, child: ColorFiltered(colorFilter: greyMatrix(), child: map));
  }
}

class _TmNode extends StatelessWidget {
  final String name, grad;
  final bool done, current;
  final Animation<double> breath;
  const _TmNode({required this.name, required this.grad, required this.done, required this.current, required this.breath});
  @override
  Widget build(BuildContext context) {
    Widget flame = svg(svgFlameTira(grad), w: 20, h: 24);
    Widget fl = SizedBox(
      width: 26,
      height: 30,
      child: Center(child: flame),
    );
    if (current) {
      // la llama de HOY respira y arde (scale 1.16 + drop-shadow vivo)
      fl = AnimatedBuilder(
        animation: breath,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(breath.value);
          return SizedBox(
            width: 26,
            height: 30,
            child: Center(
              child: Transform.scale(scale: 1.16 * (1 + .045 * t), child: flame),
            ),
          );
        },
      );
    } else if (done) {
      fl = Opacity(
        opacity: .85,
        child: ColorFiltered(colorFilter: greyMatrix(gray: .15, bright: .95), child: fl),
      );
    } else {
      fl = Opacity(
        opacity: .5,
        child: ColorFiltered(colorFilter: greyMatrix(gray: 1, bright: .6), child: fl),
      );
    }
    // ::before — la placa de resplandor bajo el nodo actual
    final glowPlate = current
        ? Positioned(
            left: -20,
            top: 8,
            child: IgnorePointer(
              child: Container(
                width: 66,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [FColors.emberAt(0.28), FColors.flameAt(0.09), Colors.transparent],
                    stops: [0, .62, 1],
                  ),
                ),
              ),
            ),
          )
        : null;
    // ::after — la placa AQUÍ, ABSOLUTA a -14 (come el padding del mapa)
    final aqui = current
        ? Positioned(
            top: -14,
            left: -10,
            right: -10,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: const LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [F.gold, F.amber]),
                  boxShadow: [
                    // box-shadow:0 2px 8px rgba(255,181,61,.5) — σ=4
                    BoxShadow(color: FColors.emberAt(0.5), blurRadius: 4, offset: Offset(0, 2)),
                  ],
                ),
                child: const Text('AQUÍ',
                    style: TextStyle(
                        fontFamily: F.fontUi,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        color: Color(0xFF241300))),
              ),
            ),
          )
        : null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ?glowPlate,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            fl,
            const SizedBox(height: 4),
            Text(name,
                style: TextStyle(
                    fontFamily: F.fontDisplay,
                    fontSize: current ? 12.5 : 9.5,
                    letterSpacing: 1.6,
                    color: current ? F.gold : (done ? F.textMid : F.textLow))),
          ],
        ),
        ?aqui,
      ],
    );
  }
}

class _TmLink extends StatelessWidget {
  final bool lit;
  const _TmLink({required this.lit});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.fromLTRB(2, 0, 2, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          color: lit ? null : const Color(0x1AFFD566),
          gradient: lit
              ? LinearGradient(
                  colors: [FColors.flameAt(0.45), FColors.goldAt(0.55)],
                )
              : null,
        ),
      ),
    );
  }
}

// ── LA FILA FANTASMA (renderRows ghost) ──
class GhostRow extends StatelessWidget {
  final User u;
  const GhostRow({super.key, required this.u});

  @override
  Widget build(BuildContext context) {
    final you = u.you;
    final ring = rowRing(u.today.toDouble());
    final S = (ring * 3.15).roundToDouble() * 1.14;
    final fireGold = u.rank <= 7;

    Widget row = Container(
      height: 58,
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.only(left: 11, right: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: you ? null : F.glass,
        gradient: you
            ? null
            : null,
        border: you
            ? Border.all(color: FColors.emberAt(0.5)) // dashed ghosty
            : Border.all(color: Colors.transparent),
      ),
      child: Row(
        children: [
          // .rk — el puesto, con el # en susurro
          SizedBox(
            width: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -3.5),
                  child: Text('#',
                      style: TextStyle(
                          fontFamily: F.fontNum,
                          fontSize: 11,
                          color: you ? F.textLow : F.textLow,
                          height: 1.4)),
                ),
                Text('${u.rank}',
                    style: TextStyle(
                        fontFamily: F.fontNum,
                        fontSize: you ? 20 : 18,
                        letterSpacing: .6,
                        height: 1.1,
                        color: you ? F.textLow : F.textLow)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // .av — la llama en su aro (el halo de brasa detrás, gris para el fantasma)
          SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -21,
                  top: -21,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: .18 + u.today.clamp(0, 100) * .0055,
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [Color(0x4DFF9628), Color(0x1AFF781E), Colors.transparent],
                            stops: [0, .46, .7],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment(-.3, -.4),
                      colors: [Color(0xFF242424), Color(0xFF111111)],
                    ),
                  ),
                ),
                CustomPaint(painter: _AvRingPainter(u: u), size: const Size(46, 46)),
                OverflowBox(
                  maxWidth: S,
                  maxHeight: S,
                  child: SizedBox(
                    width: S,
                    height: S,
                    child: FlameView(
                      spec: FlameSpec(
                        ring: ring,
                        seed: seedHash(u.name),
                        ev: evoToday(u.today.toDouble()),
                        mini: true,
                        scale: 1.14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // .who — el nombre
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(u.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .15,
                          color: you ? const Color(0xFFFFE9B8) : F.textHi)),
                ),
                if (u.premium) ...[
                  const SizedBox(width: 6),
                  const MedCoinSmall(),
                ],
                if (u.weeksWon >= 3) ...[
                  const SizedBox(width: 6),
                  const TickVe(),
                ],
                if (you) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                          begin: Alignment.topLeft, end: Alignment.bottomRight,
                          colors: [F.gold, F.amber]),
                    ),
                    child: const Text('TÚ',
                        style: TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            color: Color(0xFF241300))),
                  ),
                ],
              ],
            ),
          ),
          // .fire — la semana
          Text('${u.fire}',
              style: TextStyle(
                  fontFamily: F.fontNum,
                  fontSize: you ? 22 : (fireGold ? 23 : 21),
                  letterSpacing: .4,
                  color: you ? F.textLow : (fireGold ? const Color(0xFFFFDF9E) : F.textHi))),
        ],
      ),
    );

    // la TÚ fantasma respira sin filtro; las demás se apagan (ghosted)
    if (you) return DashedBorder(border: FColors.emberAt(0.5), child: row);
    return Opacity(
      opacity: .45,
      child: ColorFiltered(
        colorFilter: greyMatrix(gray: .9, bright: .7),
        child: row,
      ),
    );
  }
}

/// El borde punteado de TU fila fantasma (row.you.ghosty).
class DashedBorder extends StatelessWidget {
  final Color border;
  final Widget child;
  const DashedBorder({super.key, required this.border, required this.child});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashPainter(color: border),
      child: child,
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  _DashPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = 10.0;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)));
    for (double t = 0; t < 1; t += .045) {
      final a = _pointAt(path, t), b = _pointAt(path, t + .02);
      canvas.drawLine(a, b, p);
    }
  }

  Offset _pointAt(Path path, double t) {
    final m = path.computeMetrics().first;
    final pos = m.getTangentForOffset(m.length * t);
    return pos?.position ?? Offset.zero;
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// El aro de progreso de la fila (avRingSVG · r=22 en viewBox 48 a escala 46).
class _AvRingPainter extends CustomPainter {
  final User u;
  _AvRingPainter({required this.u});
  @override
  void paint(Canvas canvas, Size size) {
    const vb = 48.0, r = 22.0;
    final scale = size.width / vb;
    final pct = (u.fire.clamp(0, 700)) / 700.0;
    final col = flameRingColor(u.today.toDouble());
    final c = Offset(24 * scale, 24 * scale);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * scale
      ..color = col.withValues(alpha: .17);
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * scale
      ..strokeCap = StrokeCap.round
      ..color = col;
    canvas.drawCircle(c, r * scale, track);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * scale), -math.pi / 2, math.pi * 2 * pct, false, fill);
  }

  @override
  bool shouldRepaint(_AvRingPainter old) => old.u.fire != u.fire || old.u.today != u.today;
}

// ── LA FRONTERA bajo el #7 (promo-line) ──
class _PromoLine extends StatelessWidget {
  const _PromoLine();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
      child: Row(
        children: [
          Expanded(child: Container(
            height: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.transparent, FColors.goldAt(0.35), Colors.transparent]),
            ),
          )),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [FColors.goldAt(0.16), FColors.emberAt(0.08)]),
              border: Border.all(color: FColors.goldAt(0.42)),
              boxShadow: [BoxShadow(color: FColors.emberAt(0.16), blurRadius: 8)],
            ),
            child: Row(
              children: [
                svg(svgChevUp, w: 10, h: 10, color: F.gold),
                const SizedBox(width: 6),
                const Text('ASCIENDEN 7',
                    style: TextStyle(
                        fontFamily: F.fontDisplay,
                        fontSize: 11.5,
                        letterSpacing: 2.6,
                        color: F.gold)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Container(
            height: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.transparent, FColors.goldAt(0.35), Colors.transparent]),
            ),
          )),
        ],
      ),
    );
  }
}

// ── EL DESPLEGAR de los puntitos (expandBtnHTML · primera vez) ──
class _ExpandRow extends StatelessWidget {
  const _ExpandRow();
  @override
  Widget build(BuildContext context) {
    Widget dots(int n) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < n; i++)
              Container(
                width: 7,
                height: 7,
                margin: EdgeInsets.only(right: i == n - 1 ? 6 : 9),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: Alignment(-.24, -.2),
                    colors: [Color(0xFFFFE9B8), F.amber],
                    stops: [0, .62],
                  ),
                  boxShadow: [
                    BoxShadow(color: FColors.emberAt(0.6), blurRadius: 4.5),
                    BoxShadow(color: FColors.goldAt(0.8), blurRadius: 1.5),
                  ],
                ),
              ),
          ],
        );
    return Container(
      height: 34,
      margin: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x29FFD566)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          dots(3),
          const Text('DESPLEGAR',
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.4,
                  color: F.textLow)),
        ],
      ),
    );
  }
}

// ── LA FICHA apagada (.sticky.off) ──
class _StickyOff extends StatelessWidget {
  const _StickyOff();
  @override
  Widget build(BuildContext context) {
    Widget bar = Container(
      height: 70,
      padding: const EdgeInsets.only(left: 14, right: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment(-1, 0), end: Alignment(1, 0),
          colors: [Color(0xCC362A18), Color(0xAD241C10)],
        ),
        border: Border.all(color: const Color(0x2EFFD566)),
      ),
      child: Row(
        children: [
          // .st-you — chip TÚ gris + el puesto vacío
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF8A8579), Color(0xFF5A564D)]),
            ),
            child: const Text('TÚ',
                style: TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.6,
                    color: Color(0xFF0B0B0B))),
          ),
          const SizedBox(width: 7),
          const Text('#—',
              style: TextStyle(fontFamily: F.fontNum, fontSize: 24, letterSpacing: .5, color: Color(0xFF8A8579))),
          const SizedBox(width: 12),
          Container(
            width: 1,
            height: 34,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(0, -1), end: Alignment(0, 1),
                colors: [Colors.transparent, Color(0x40FFD566), Colors.transparent],
              ),
            ),
          ),
          const SizedBox(width: 12),
          // .st-chase — TU FUEGO ESPERA
          const Expanded(
            child: Center(
              child: Text('TU FUEGO ESPERA',
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: Color(0xFF8A8579))),
            ),
          ),
          // .fl-i — la llama estática, apagada
          svg(svgFlame24x28, w: 13, h: 15),
        ],
      ),
    );
    // .sticky.off — el cristal se mantiene, la vida se retira
    return IgnorePointer(
      child: ColorFiltered(
        colorFilter: greyMatrix(gray: .85, bright: .6),
        child: bar,
      ),
    );
  }
}

/// ═══ LA VISTA ═══
class SinEscudoView extends StatelessWidget {
  const SinEscudoView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    // renderRows(ghost): 1-3 viven en el podio; la ventana abre hasta +2 bajo TI
    final last = math.max(liga.you.rank + 2, 8);
    final rows = liga.pool.where((u) => u.rank > 3 && u.rank <= last).toList()
      ..sort((a, b) => a.rank.compareTo(b.rank));
    final hidden = liga.pool.where((u) => u.rank > last).length;

    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 64, 16, 258),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _NsHeader(),
              _NsBanner(onActivate: () => app.switchView(AppView.liga)),
              const TierMap2(dim: true),
              for (final u in rows) ...[
                GhostRow(u: u),
                if (u.rank == 7) const _PromoLine(),
              ],
              if (hidden > 0) const _ExpandRow(),
            ],
          ),
        ),
        // la ficha SIN ESCUDO: la misma una línea, apagada
        const Positioned(left: 12, right: 12, bottom: 96, child: _StickyOff()),
      ],
    );
  }
}
