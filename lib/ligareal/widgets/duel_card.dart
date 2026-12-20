// EL DUELO — LA CUERDA (v17.4 clásico): marcador Anton, nudo-brasa que
// viaja hacia el líder, tope honesto 6-94%, TAUT blanca-caliente, CTA AVIVAR.
// v4.0: LA GEMA DEL ROMBO (D14), la cuerda VIAJA (D16), el tick del marcador
// (D17), el empate respira (D18), el taut del fill (D19), los DOS CTA (D20)
// y LA TIRA con sus gradientes vivos (D23/D24).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../screens/monk_mode_screen.dart';
import '../../theme/f_route.dart';
import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../data/model.dart';
import '../engine/flame.dart';
import '../engine/rng.dart';
import '../../theme/fuego_tokens.dart';

/// La curva de la casa del canon: cubic-bezier(.22,.9,.32,1).
const Curve kDuelCasa = Cubic(0.22, 0.9, 0.32, 1);

class DuelCard extends StatelessWidget {
  final LigaState liga;
  const DuelCard({super.key, required this.liga});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final you = liga.you;
    final riv = liga.rival ?? you;
    final mine = you.today, theirs = riv.today;
    final lead = mine - theirs;
    final rombo = liga.duelKnot == 'rombo';

    // el reloj del duelo (cierra 23:59)
    final closed = liga.duelClosed;
    final rem = math.max(0.0, 1439 - fakeMin());
    final clock = closed ? 'CERRADO' : (rem > 0 ? 'CIERRA EN ${fmtHM(rem)}' : 'VEREDICTO');

    // LA CUERDA — posición del nudo
    double pos = 50;
    bool taut = false;
    if (lead > 0) {
      final trav = lead * 2.8;
      pos = (50 - math.min(trav, 44)).clamp(6.0, 50.0).toDouble();
      taut = trav > 44;
    } else if (lead < 0) {
      final trav = -lead * 2.8;
      pos = (50 + math.min(trav, 44)).clamp(50.0, 94.0).toDouble();
      taut = trav > 44;
    }
    final knotLeft = pos / 100;
    final fillLeft = lead > 0 ? pos / 100 : 0.5;
    final fillW = ((lead > 0 ? (50 - pos) : (pos - 50)) / 100).abs().toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
      decoration: BoxDecoration(
        color: CX.duCardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: closed && liga.duelWon == 'win'
                ? const Color(0x473FD97E)
                : FColors.flameAt(0.15)),
        boxShadow: [BoxShadow(color: FColors.scrim(0.55), blurRadius: 32, offset: Offset(0, 8))],
      ),
      child: Column(
        children: [
          // dd-head
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    svg(svgFlame24x28, w: 11, h: 13),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(liga.duelRevancha ? 'EL DUELO · REVANCHA' : 'EL DUELO · HOY',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontFamily: F.fontDisplay,
                              fontSize: 12.5,
                              letterSpacing: 2.6,
                              color: F.amber,
                              shadows: [Shadow(color: FColors.flameAt(0.4), blurRadius: 12)])),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: FColors.flameAt(0.1),
                  border: Border.all(color: FColors.flameAt(0.22)),
                ),
                child: Row(
                  children: [
                    svg(svgClock, w: 9, h: 9, color: F.gold),
                    const SizedBox(width: 4),
                    Text(clock,
                        style: const TextStyle(
                            fontFamily: F.fontData,
                            fontWeight: FontWeight.w800,
                            fontSize: 9,
                            letterSpacing: 1.1,
                            color: F.gold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // dd-avs
          Row(
            children: [
              Expanded(child: _side(you, true)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('VS',
                    style: TextStyle(
                        fontFamily: F.fontDisplay, fontSize: 11, letterSpacing: 2, color: const Color(0xFF837D72))),
              ),
              Expanded(child: _side(riv, false)),
            ],
          ),
          const SizedBox(height: 10),
          // dd-cuerda — v4.0 · D17: el marcador hace TICK al cambiar
          Row(
            children: [
              SizedBox(
                width: 52,
                child: _ScoreTick(
                  value: mine,
                  align: TextAlign.left,
                  style: TextStyle(
                      fontFamily: F.fontNum,
                      fontSize: 31,
                      letterSpacing: .4,
                      height: .9,
                      color: Color(0xFFFFE9B8),
                      shadows: [Shadow(color: FColors.emberAt(0.35), blurRadius: 16)]),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 12,
                  child: LayoutBuilder(builder: (context, c) {
                    final w = c.maxWidth;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFF191A1F),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: FColors.mist(0.04)),
                          ),
                        ),
                        // cu-fill — v4.0 · D16: VIAJA (550ms) por encima del riel
                        Positioned(
                          left: fillLeft * w,
                          width: fillW * w,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              gradient: lead < 0
                                  ? const LinearGradient(colors: [Color(0xFF3A3F49), Color(0xFF596069)])
                                  : const LinearGradient(colors: [F.amberDeep, F.gold]),
                              boxShadow: lead < 0
                                  ? const [BoxShadow(color: Color(0x59C7CCD4), blurRadius: 10)]
                                  : [BoxShadow(color: FColors.emberAt(0.5), blurRadius: 12)],
                            ),
                          ),
                        ),
                        // v4.0 · D19 · taut: el tramo conquistado se AVIVA
                        // (brightness 1.22 + sombra lateral orientada ±14px)
                        if (taut)
                          Positioned(
                            left: fillLeft * w,
                            width: fillW * w,
                            top: 0,
                            bottom: 0,
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Color(0x47FFF4D9), FColors.emberAt(0.14)]),
                                  boxShadow: [
                                    BoxShadow(color: FColors.emberAt(0.5), blurRadius: 12),
                                    BoxShadow(
                                        color: lead < 0 ? const Color(0x8CC7CCD4) : FColors.goldAt(0.55),
                                        blurRadius: 20,
                                        offset: lead < 0 ? const Offset(14, 0) : const Offset(-14, 0)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        // cu-mid — rayas verticales 4px on / 4px off
                        Positioned(
                          left: w / 2 - .5,
                          top: -4,
                          bottom: -4,
                          width: 1,
                          child: CustomPaint(painter: _DashMidPainter()),
                        ),
                        // cu-knot — v4.0 · D14/D16: brasa o GEMA, VIAJA (550ms)
                        Positioned(
                          left: knotLeft * w - (rombo ? 6.5 : 7),
                          top: rombo ? 6 - 6.5 : 6 - 9,
                          child: _DuelKnot(
                            lead: lead,
                            taut: taut,
                            rombo: rombo,
                            angleDeg: ((rombo ? 45 : 0) + ((pos - 50) * (taut ? .7 : .5)).clamp(-24, 24)),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
              SizedBox(
                width: 52,
                child: _ScoreTick(
                  value: theirs,
                  align: TextAlign.right,
                  dim: true,
                  style: const TextStyle(
                      fontFamily: F.fontNum, fontSize: 31, letterSpacing: .4, height: .9, color: F.textMid),
                ),
              ),
            ],
          ),
          if (closed) ...[
            const SizedBox(height: 8),
            Text(liga.duelWon == 'win' ? 'GANADO' : (liga.duelWon == 'lose' ? 'CAÍDO' : 'EMPATE'),
                style: TextStyle(
                    fontFamily: F.fontDisplay,
                    fontSize: 26,
                    letterSpacing: 2.6,
                    color: liga.duelWon == 'win'
                        ? F.win
                        : liga.duelWon == 'lose'
                            ? F.gold
                            : F.textMid)),
            const SizedBox(height: 2),
            Text.rich(TextSpan(
                text: 'MAÑANA · ',
                style: const TextStyle(
                    fontFamily: F.fontData, fontWeight: FontWeight.w800, fontSize: 10.5, letterSpacing: 1.6, color: CX.paFacts),
                children: [
                  TextSpan(
                      text: liga.duelWon == 'lose' ? 'REVANCHA' : 'NUEVO RIVAL',
                      style: const TextStyle(color: F.gold, fontWeight: FontWeight.w800)),
                ])),
            const SizedBox(height: 10),
            CtaForjado(
              label: liga.duelWon == 'lose' ? 'REVANCHA · 04:00' : 'NUEVO DUELO · 04:00',
              onTap: () {},
              rombo: rombo,
            ),
          ] else ...[
            const SizedBox(height: 10),
            // v15.14.0 · AVIVAR ABRE EL MONJE (orden del Director): el
            // botón YA NO suma fuego directo — era el comportamiento de
            // la versión de pruebas. El camino REAL de avivar el duelo
            // es un bloque de foco: la llama del Monje. Sin sumas
            // accidentales, sin doble acción — solo el Monje.
            CtaForjado.avivar(
              onTap: () => Navigator.of(context).push(
                FadeRoute(builder: (_) => const MonkModeScreen(minutes: 15)),
              ),
              dark: true,
              rombo: rombo,
            ),
          ],
        ],
      ),
    );
  }

  Widget _side(User u, bool youSide) {
    final S = (20 * 3.7).roundToDouble(); // v4.8 · canon 8573: duel respira a 3.7×
    Widget av = Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(center: Alignment(-.3, -.2), colors: [Color(0xFF242424), Color(0xFF111111)]),
        boxShadow: youSide
            ? [
                BoxShadow(color: FColors.goldAt(0.6), blurRadius: 0, spreadRadius: 1.5),
                BoxShadow(color: FColors.emberAt(0.22), blurRadius: 18),
              ]
            : const [BoxShadow(color: Color(0x739AA0AA), blurRadius: 0, spreadRadius: 1.5)],
      ),
      // v1.8 · EL LIENZO A SU TALLA (canon .dd-av: flex center + canvas
      // 74px que DESBORDA el círculo de 58 — el navegador NUNCA lo aprieta).
      // Aquí `Center` pasaba constraints flojos de 58×58 y la cadena
      // SizedBox(74)→FlameView(74) quedaba APLASTADA a 58×58 mientras la
      // geometría interna seguía pintando con coordenadas de 74 → la llama
      // nacía desplazada a la derecha y pegada al borde bajo del aro
      // (sonda: centroide x=0.639 vs canon 0.500). OverflowBox deja al
      // hijo ser MÁS grande que su caja y desborda centrado — el mismo
      // remedio que ya usan el podio y la ficha de TU ESTILO.
      child: OverflowBox(
        alignment: Alignment.center,
        maxWidth: S,
        maxHeight: S,
        child: SizedBox(
          width: S,
          height: S,
          child: FlameView(
            spec: FlameSpec(
              ring: 20,
              seed: seedHash(u.name),
              ev: evoToday(u.today.toDouble()),
              duel: true,
              mini: true,
            ),
          ),
        ),
      ),
    );
    Widget id = Column(
      crossAxisAlignment: youSide ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(u.you ? 'TÚ' : u.name.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontFamily: F.fontData,
                fontWeight: FontWeight.w800,
                fontSize: 12,
                letterSpacing: .4,
                color: youSide ? const Color(0xFFFFE9B8) : F.textHi)),
        const SizedBox(height: 2),
        Text('#${u.rank}',
            style: const TextStyle(
                fontFamily: F.fontData, fontWeight: FontWeight.w700, fontSize: 8, letterSpacing: 1.6, color: Color(0xFFA8A294))),
      ],
    );
    return Row(
      mainAxisAlignment: youSide ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: youSide ? [av, const SizedBox(width: 8), Flexible(child: id)] : [Flexible(child: id), const SizedBox(width: 8), av],
    );
  }
}

/// v4.0 · D14+D16+D18 · EL NUDO: brasa o GEMA — el ladeo VIAJA (.5s).
class _DuelKnot extends StatelessWidget {
  final int lead;
  final bool taut;
  final bool rombo;
  final double angleDeg;
  const _DuelKnot({required this.lead, required this.taut, required this.rombo, required this.angleDeg});

  @override
  Widget build(BuildContext context) {
    final tie = lead == 0;
    Widget body;
    if (rombo) {
      body = _KnotGem(lead: lead, taut: taut);
    } else {
      body = _KnotFlame(lead: lead, taut: taut);
    }
    if (tie && !rombo) {
      body = _TieBreath(child: body);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: angleDeg, end: angleDeg),
      duration: const Duration(milliseconds: 500),
      curve: kDuelCasa,
      builder: (_, a, child) => Transform.rotate(angle: a * math.pi / 180, child: child!),
      child: body,
    );
  }
}

/// v4.0 · D18 · cuTie 2.4s: opacity .6↔1 cuando la cuerda está igualada (brasa).
class _TieBreath extends StatefulWidget {
  final Widget child;
  const _TieBreath({required this.child});
  @override
  State<_TieBreath> createState() => _TieBreathState();
}

class _TieBreathState extends State<_TieBreath> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  }

  late final AnimationController _c;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: .6 + .4 * _c.value,
        child: widget.child,
      ),
    );
  }
}

/// v4.0 · D14 · LA GEMA DEL ROMBO (canon .knot-rombo 2690-2718): caja 13×13
/// #FFF3D9 + borde 2px #FFB53D + glow 14px; .riv #C7CCD4/#596069 glow 10px;
/// .tie marfil con cuTieR (glow 8↔22, α .45↔.95); .taut radial quemada.
class _KnotGem extends StatefulWidget {
  final int lead;
  final bool taut;
  const _KnotGem({required this.lead, required this.taut});
  @override
  State<_KnotGem> createState() => _KnotGemState();
}

class _KnotGemState extends State<_KnotGem> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _tie = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  }

  late final AnimationController _tie;
  @override
  void dispose() {
    _tie.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final riv = widget.lead < 0;
    final tie = widget.lead == 0;
    final taut = widget.taut;
    return AnimatedBuilder(
      animation: _tie,
      builder: (_, __) {
        final glowAlpha = tie ? .45 + .5 * _tie.value : .8;
        final glowBlur = tie ? 8 + 14 * _tie.value : 14.0;
        Color bg = const Color(0xFFFFF3D9);
        Color border = FColors.ember;
        List<BoxShadow> shadows = [
          BoxShadow(
              color: FColors.goldAt(0.8).withAlpha((glowAlpha * 255).round()),
              blurRadius: glowBlur),
        ];
        if (riv && !taut) {
          bg = const Color(0xFFC7CCD4);
          border = const Color(0xFF596069);
          shadows = const [BoxShadow(color: Color(0x66C7CCD4), blurRadius: 10)];
        } else if (taut) {
          border = riv ? const Color(0xFFF2F4F7) : const Color(0xFFFFF3D9);
          shadows = [
            const BoxShadow(color: Color(0xE6FFF4D9), blurRadius: 16),
            BoxShadow(color: FColors.emberAt(0.49), blurRadius: 32),          ];
        }
        return Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            gradient: taut
                ? (riv
                    ? const RadialGradient(
                        center: Alignment(-.35, -.3),
                        radius: .9,
                        colors: [Color(0xFFF2F4F7), Color(0xFFAEB6C2), Color(0xFF596069)],
                        stops: [0, .58, 1])
                    : const RadialGradient(
                        center: Alignment(-.35, -.3),
                        radius: .9,
                        colors: [Color(0xFFFFF7E2), FColors.gold, Color(0xFFC27423)],
                        stops: [0, .58, 1]))
                : null,
            color: taut ? null : bg,
            border: Border.all(color: border, width: 2),
            borderRadius: BorderRadius.circular(2.5),
            boxShadow: shadows,
          ),
        );
      },
    );
  }
}

class _KnotFlame extends StatelessWidget {
  final int lead;
  final bool taut;
  const _KnotFlame({required this.lead, required this.taut});

  @override
  Widget build(BuildContext context) {
    final riv = lead < 0;
    final fOut = taut ? (riv ? const Color(0xFF8E97A6) : const Color(0xFFFFC95E)) : (riv ? const Color(0xFF596069) : const Color(0xFFFF9A26));
    final fIn = taut ? (riv ? const Color(0xFFF2F4F7) : const Color(0xFFFFF7E2)) : (riv ? const Color(0xFFC7CCD4) : const Color(0xFFFFDFA6));
    return _Beat(
      child: CustomPaint(
        size: const Size(14, 18),
        painter: _KnotPainter(fOut: fOut, fIn: fIn, glow: taut ? (riv ? const Color(0x8CC7CCD4) : const Color(0xF2FFF4D9)) : (riv ? const Color(0x8CC7CCD4) : const Color(0xCCFF9632))),
      ),
    );
  }
}

class _Beat extends StatefulWidget {
  final Widget child;
  const _Beat({required this.child});
  @override
  State<_Beat> createState() => _BeatState();
}

class _BeatState extends State<_Beat> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  }

  late final AnimationController _c;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Transform.scale(
        scale: 1 + .07 * _c.value,
        alignment: const Alignment(.5, .86),
        child: widget.child,
      ),
    );
  }
}

class _KnotPainter extends CustomPainter {
  final Color fOut, fIn, glow;
  _KnotPainter({required this.fOut, required this.fIn, required this.glow});
  @override
  void paint(Canvas canvas, Size size) {
    final out = Path()
      ..moveTo(7, 1.1)
      ..cubicTo(9.6, 3.2, 12.7, 7.2, 12.7, 11.2)
      ..cubicTo(12.7, 14.5, 10.1, 17.1, 7, 17.1)
      ..cubicTo(3.9, 17.1, 1.3, 14.5, 1.3, 11.2)
      ..cubicTo(1.3, 7.2, 4.4, 3.2, 7, 1.1)
      ..close();
    final inn = Path()
      ..moveTo(7, 6.9)
      ..cubicTo(8.6, 8.7, 10, 10.6, 10, 12)
      ..cubicTo(10, 13.7, 8.7, 15, 7, 15)
      ..cubicTo(5.3, 15, 4, 13.7, 4, 12)
      ..cubicTo(4, 10.6, 5.4, 8.7, 7, 6.9)
      ..close();
    canvas.drawPath(out, Paint()..color = glow..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    canvas.drawPath(out, Paint()..color = fOut);
    canvas.drawPath(inn, Paint()..color = fIn);
  }

  @override
  bool shouldRepaint(_KnotPainter old) => old.fOut != fOut || old.fIn != fIn;
}

/// v4.0 · D17 · duScoreTick .5s ease-out (canon 1062-1064): scale 1.1→1
/// + text-shadow 18→0 cuando el valor cambia.
class _ScoreTick extends StatefulWidget {
  final int value;
  final TextAlign align;
  final TextStyle style;
  final bool dim;
  const _ScoreTick({
    super.key,
    required this.value,
    required this.align,
    required this.style,
    this.dim = false,
  });
  @override
  State<_ScoreTick> createState() => _ScoreTickState();
}

class _ScoreTickState extends State<_ScoreTick> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));
  }

  late final AnimationController _c;
  @override
  void didUpdateWidget(covariant _ScoreTick old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _c.forward(from: 0);
    }
  }
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        return Transform.scale(
          scale: 1 + .1 * (1 - t),
          child: Text('${widget.value}',
              textAlign: widget.align,
              style: widget.dim
                  ? widget.style
                  : widget.style.copyWith(
                      shadows: [
                        Shadow(
                            color: FColors.emberAt(0.7).withAlpha((180 * (1 - t)).round()),
                            blurRadius: 18 * (1 - t)),
                        ...?widget.style.shadows,
                      ])),
        );
      },
    );
  }
}

/// v4.0 · D20 · LA CASA DE LOS BOTONES: por defecto el DdpButton FORJADO
/// del canon (6656-6681: 52px/r2/vertical #FF9A2F→#E6741A/Sora 600 11/3.5/
/// tinta #0B0B0B/triple glow). Con EL ROMBO viste la píldora de siempre
/// (46/r10/#FF8A1F→#FFD166). :active scale .97.
class CtaForjado extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final bool dark;
  final bool rombo;
  const CtaForjado({
    super.key,
    required this.label,
    required this.onTap,
    this.dark = false,
    this.rombo = false,
  });

  const CtaForjado.avivar({
    super.key,
    required this.onTap,
    this.dark = true,
    this.rombo = false,
  }) : label = 'AVIVAR';

  @override
  State<CtaForjado> createState() => _CtaForjadoState();
}

class _CtaForjadoState extends State<CtaForjado> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final rombo = widget.rombo;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? .97 : 1,
        duration: const Duration(milliseconds: 150),
        child: Container(
          height: rombo ? 46 : 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(rombo ? 10 : 2),
            gradient: rombo
                ? const LinearGradient(colors: [F.amberDeep, F.gold])
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFF9A2F), Color(0xFFE6741A)]),
            border: rombo ? Border(top: BorderSide(color: FColors.mist(0.4))) : null,
            boxShadow: rombo
                ? [
                    BoxShadow(color: FColors.flameAt(0.55), blurRadius: 24, offset: Offset(0, 6)),
                    BoxShadow(color: FColors.flameAt(0.2), blurRadius: 44),
                  ]
                : [
                    BoxShadow(color: FColors.flameAt(0.5), blurRadius: 36, offset: Offset(0, -12)),
                    BoxShadow(color: Color(0x76E0421B), blurRadius: 16, offset: Offset(0, -6)),
                    BoxShadow(color: FColors.flameAt(0.5), blurRadius: 60, spreadRadius: -20),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // v4.2 · EL ICONO DEL CANON: la píldora del rombo viste
              // flameDark (14×16, tinta #2B1400) como el .du-cta de
              // siempre — NO la llama bicolor del launcher.
              svg(svgFlameDark, w: 14, h: 16),
              const SizedBox(width: 7),
              Text(widget.label,
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontWeight: rombo ? FontWeight.w800 : FontWeight.w600,
                      fontSize: rombo ? 12 : 11,
                      letterSpacing: rombo ? 2.2 : 3.5,
                      // v4.2 · la píldora escribe con #2B1400 (canon 2738)
                      color: rombo ? const Color(0xFF2B1400) : const Color(0xFF0B0B0B),
                      shadows: const [Shadow(color: Color(0x47FFE9B8), offset: Offset(0, 1))])),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══ v4.6 · LA TIRA DE ASALTO — DESDE CERO, 1:1 del canon ═══
// .tier-map (955): flex row center · .tm-node (966): columna sin flex
// (ancho intrínseco — el nombre JAMÁS se aprieta ni parte en dos
// renglones) · .tm-link (993): flex:1 con la línea a la altura del
// centro de la llama (caja 16: 2 de línea + 14 de margen bajo).
// La píldora AQUÍ (986 ::after) y la placa (981 ::before) viven
// FUERA de flujo — las cinco llamas comparten la MISMA línea.
class TierMap extends StatelessWidget {
  final LigaState? liga;
  const TierMap({super.key, this.liga});

  /// v2.0 · LA TIRA CON LA LIGA: la HOGUERA encendida es la TUYA — el
  /// índice nace del fuego REAL de tu semana (BRASA < LLAMA < HOGUERA <
  /// INCENDIO < SOL), no del 2 fijo del mockup.
  const TierMap.forLiga(this.liga) : super(key: null);

  /// Los umbrales de la casa: fuego semanal que abre cada liga.
  /// (Calibrados para que el TÚ del canon — 95 fuegos — viva en HOGUERA,
  /// como el mockup; un jugador nuevo nace en BRASA y sube de verdad.)
  static int tierIndexOf(int weekFire) {
    if (weekFire < 40) return 0; // BRASA
    if (weekFire < 90) return 1; // LLAMA
    if (weekFire < 150) return 2; // HOGUERA
    if (weekFire < 220) return 3; // INCENDIO
    return 4; // SOL
  }

  @override
  Widget build(BuildContext context) {
    const grads = ['gT1', 'gT2', 'gT3', 'gT4', 'gT5'];
    // sin liga (vistas ajenas): el canon de siempre (HOGUERA)
    final currentIdx = liga == null ? 2 : tierIndexOf(liga!.you.fire);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 17, 14, 12),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: F.glass,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: FColors.goldAt(0.1)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < TIERS.length; i++) ...[
            // v4.6 · sin Flexible: el nodo mide lo que su nombre mide
            // (canon .tm-node no lleva flex) — el vínculo cede (flex:1).
            // v14.47 · PERO NUNCA SE DESBORDA — en anchos justos el
            // nodo se ENCOGE (scaleDown) en vez de romper la tira:
            // Flexible+FittedBox, lo que mide su nombre o menos.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _Node(t: TIERS[i], grad: grads[i],
                    done: i <= currentIdx, current: i == currentIdx),
              ),
            ),
            if (i < TIERS.length - 1) Expanded(child: _TmLink(lit: i <= currentIdx)),
          ],
        ],
      ),
    );
  }
}

/// v4.6 · .tm-link (993): height 2 + margin 0 2px 14px — la línea vive
/// a la altura del centro de la llama (caja 16px en un Row centrado).
/// .lit: gradiente 90deg FF8A1F.45→FFD166.55 + shimmer 3.2s
/// (0%{-100%} 55%,100%{+100%}, blanco translúcido — canon 996-1001).
class _TmLink extends StatefulWidget {
  final bool lit;
  const _TmLink({required this.lit});
  @override
  State<_TmLink> createState() => _TmLinkState();
}

class _TmLinkState extends State<_TmLink>
    with SingleTickerProviderStateMixin {
  // v17.0.0 · F5/P1 (fuga REAL, hallada por el suite): _c era
  // `late final` perezoso — con lit==false NUNCA se construía…
  // hasta que dispose() lo tocaba por primera vez y el controller
  // nacía DENTRO del desmontaje (TickerMode sobre un elemento ya
  // desactivado: «Looking up a deactivated widget's ancestor»).
  // Ahora se crea bajo demanda y se dispone sólo si existe.
  AnimationController? _c;

  AnimationController _ensureC() =>
      _c ??= AnimationController(
          vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    if (widget.lit) _ensureC().repeat();
  }

  @override
  void didUpdateWidget(covariant _TmLink old) {
    super.didUpdateWidget(old);
    if (widget.lit != old.lit) {
      widget.lit ? _ensureC().repeat() : _c?.stop();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.lit) {
      return SizedBox(
        height: 16,
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(width: double.infinity, height: 2, child: ColoredBox(color: FColors.goldAt(0.1))),
        ),
      );
    }
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return SizedBox(
        height: 16,
        child: Align(
          alignment: Alignment.topCenter,
          // v1.7 · overflow:hidden del canon (.tm-link 993): el shimmer
          // JAMÁS escapa del vínculo — sin el clip barría por ENCIMA de
          // las llamas vecinas (el resplandor «en las líneas» fuera de
          // su lugar).
          child: ClipRect(
            child: Stack(children: [
            Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [FColors.flameAt(0.45), FColors.goldAt(0.55)]),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _c!,
                  builder: (_, __) {
                    final p = _c!.value;
                    final q = p < .55 ? 0.0 : kDuelCasa.transform((p - .55) / .45);
                    return Transform.translate(
                      offset: Offset((-1 + 2 * q) * w, 0),
                      child: Center(
                        child: Container(
                          width: w * .6,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [Colors.transparent, Color(0xE6FFF4D9), Colors.transparent]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ]),
          ),
        ),
      );
    });
  }
}

/// v4.6 · .tm-node: [la placa DETRÁS (z-1) · la llama 26×30 · 4 · el
/// nombre en UN renglón]. La píldora AQUÍ (canon ::after top:-14px) y
/// la placa (::before, 60% del nodo) viven FUERA de flujo — la llama
/// del actual JAMÁS baja de la línea común (el bug denunciado).
class _Node extends StatelessWidget {
  final (String, bool) t;
  final String grad;
  final bool done;
  final bool current;
  const _Node({required this.t, required this.grad, required this.done, required this.current});

  @override
  Widget build(BuildContext context) {
    final nameColor = current ? F.gold : (done ? F.textMid : F.textLow);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // v1.7 · LA PLACA ::before (canon 981): left 50% top 60% del NODO
        // CANÓNICO (49px) = centro y 29.4 — CLAVADO EN LA BASE de la
        // llama. El 60% del nodo-flutter (más alto: el nombre infla la
        // caja) caía SOBRE EL TEXTO — «el resplandor fuera de su lugar».
        // Ancla fija: top 6.4 (29.4 − 46/2), DETRÁS (z -1).
        if (current)
          Positioned(
            top: 6.4,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: ClipOval(
                  child: Container(
                    width: 66,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: .5, // closest-side
                        colors: [FColors.emberAt(0.28), FColors.flameAt(0.09), Colors.transparent],
                        stops: [0, .62, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TmFlame(grad: grad, done: done, current: current),
            const SizedBox(height: 4), // .tm-node gap 4
            Text(t.$1,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                    fontFamily: F.fontDisplay,
                    fontSize: current ? 12.5 : 9.5,
                    height: 1, // v1.7 · caja del canon (el nombre no infla el nodo)
                    letterSpacing: 1.6,
                    color: nameColor)),
          ],
        ),
        // v4.6 · la píldora AQUÍ (canon ::after): top -14, FUERA de
        // flujo — ya no empuja la llama (estaba «fuera de lugar»).
        if (current)
          Positioned(
            top: -14,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [F.gold, F.amber]),
                    border: Border.all(color: FColors.mist(0.4), width: .6),
                    boxShadow: [BoxShadow(color: FColors.emberAt(0.5), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                  child: const Text('AQUÍ',
                      style: TextStyle(
                          fontFamily: F.fontUi,
                          fontSize: 7,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          color: Color(0xFF241300),
                          height: 1)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// v4.6 · La llama del nodo — canon .fl (967): caja 26×30, svg 20×24;
/// current ×1.16 (23.2×27.8) SIN filtro + drop-shadow(0 0 10px .75) +
/// breath 2.4s (scale 1.045 · translateY -.5 · opacity .92 — 909).
/// done → grayscale(.15) brightness(.95) opacity .85 · futuro →
/// grayscale(1) brightness(.6) opacity .5.
class _TmFlame extends StatefulWidget {
  final String grad;
  final bool done;
  final bool current;
  const _TmFlame({required this.grad, required this.done, required this.current});
  @override
  State<_TmFlame> createState() => _TmFlameState();
}

class _TmFlameState extends State<_TmFlame>
    with SingleTickerProviderStateMixin {
  // v15.0.1 · FIX DEL CRASH DE DESCARGA: _breath era `late final`
  // perezoso — una llama que nunca respiró (no-current) la
  // inicializaba dispose() DENTRO del desmontaje, con el vsync ya
  // desactivado (ancestor lookup insegura — 21 fallos de la batería).
  // Ahora nace en initState: siempre vivo, nunca tarde, y dispose()
  // es siempre seguro.
  late final AnimationController _breath;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400));
    if (widget.current) _breath.repeat(reverse: true);
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cur = widget.current;
    // v1.7 · SIN ColorFiltered (un saveLayer por llama, SIEMPRE en
    // pantalla): los estados done/futuro usan gradientes PRE-DESATURADOS
    // — la misma matemática del filtro CSS grayscale(g) brightness(b).
    Widget flame = SizedBox(
      width: 26,
      height: 30,
      child: Center(
        child: svg(
          cur
              ? svgFlameTira(widget.grad)
              : svgFlameTiraFaded(widget.grad, widget.done ? .15 : 1, widget.done ? .95 : .6),
          w: cur ? 23.2 : 20,
          h: cur ? 27.8 : 24,
        ),
      ),
    );
    Widget body;
    if (cur) {
      body = AnimatedBuilder(
        animation: _breath,
        builder: (_, __) {
          final k = math.sin(math.pi * _breath.value); // 0→1→0
          return Transform.translate(
            offset: Offset(0, -.5 * k),
            child: Transform.scale(
              scale: 1 + .045 * k,
              child: Opacity(opacity: 1 - .08 * k, child: flame),
            ),
          );
        },
      );
      body = Container(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(color: FColors.emberAt(0.75), blurRadius:10)],
        ),
        child: body,
      );
    } else if (widget.done) {
      // v1.7 · el desaturado ya vive en el gradiente del SVG
      body = Opacity(opacity: .85, child: flame);
    } else {
      body = Opacity(opacity: .5, child: flame);
    }
    return body;
  }
}

class _DashMidPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x59EDEDEE)
      ..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 8) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + 4), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
