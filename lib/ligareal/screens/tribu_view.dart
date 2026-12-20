// ═══ VISTA 04 · TU TRIBU — «EL CÍRCULO DE FUEGO» (v19-v34) ═══
// A2 identidad épica · banda de gemas · A1 el círculo (pira + asientos) ·
// A3 LA GUERRA (frontera que arde) · A4 EL MUNDO (24 tribus) · código · LA PUERTA.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../engine/flame.dart';
import '../engine/rng.dart' show clampN;
import '../../theme/fuego_tokens.dart';

// ── datos del canon ──
class _M {
  final String id, name;
  final int today, yday, streak, seed;
  final bool you;
  const _M(this.id, this.name, this.today, this.yday, this.streak, this.seed, {this.you = false});
}

const _kMembers = [
  _M('you', 'TÚ', 62, 55, 34, 5, you: true),
  _M('marta', 'Marta', 74, 66, 41, 11),
  _M('ainhoa', 'Ainhoa', 69, 69, 19, 31),
  _M('diego', 'Diego', 58, 63, 8, 23),
  _M('vera', 'Vera', 47, 39, 12, 17),
];

class _Tribe {
  final String nm;
  final int fire, prev;
  final bool you, war;
  final String ld;
  const _Tribe(this.nm, this.fire, this.prev, this.ld, {this.you = false, this.war = false});
}

const _kWorld = [
  _Tribe('VOLCANES DEL NORTE', 588, 577, 'ELÍAS'),
  _Tribe('HIJAS DEL SOL', 571, 574, 'ALBA'),
  _Tribe('LOS FAROS', 559, 551, 'MARINA'),
  _Tribe('GUARDIA BRASA', 543, 548, 'BRUNO'),
  _Tribe('COMETAS', 522, 514, 'SERGIO'),
  _Tribe('TRIBU MAREA', 509, 509, 'NOA'),
  _Tribe('LOS ECO', 496, 493, 'IVÁN'),
  _Tribe('LOS RESPLANDORES', 487, 485, 'TÚ', you: true),
  _Tribe('TRIBA CENIZA', 451, 458, 'DARIA', war: true),
  _Tribe('LLAMA VIVA', 443, 436, 'VERA'),
  _Tribe('MADRUGADORES', 430, 428, 'HÉCTOR'),
  _Tribe('LOS BÚHOS', 418, 424, 'LUNA'),
  _Tribe('NÓRDICOS DEL FUEGO', 401, 399, 'RAGNAR'),
  _Tribe('EL OÁSIS', 389, 390, 'YASMINA'),
  _Tribe('LOS QUIJOTES', 377, 373, 'ALONSO'),
  _Tribe('LUNA ROJA', 366, 366, 'CARMEN'),
  _Tribe('FUEGO FRÍO', 354, 349, 'IVO'),
  _Tribe('LOS MINEROS', 341, 345, 'GASPAR'),
  _Tribe('TRIBO VÉRTIGO', 330, 326, 'ÍKER'),
  _Tribe('COSTA BRAVA', 318, 321, 'NÚRIA'),
  _Tribe('SIEMPRE VIVOS', 297, 295, 'ELENA'),
  _Tribe('LOS ASTROS', 268, 274, 'DARIO'),
  _Tribe('EL SINDICATO', 246, 246, 'MARIO'),
  _Tribe('LA DUNA', 221, 230, 'ZAHARA'),
];

const _kGeo = (cx: 165.0, cy: 153.0, fireX: 165.0, fireY: 146.0);
double _seatRingOf(int today) => (10 + clampN(today.toDouble(), 0, 100) * .085).roundToDouble();

double _tribeEv() {
  final sum = _kMembers.map((m) => clampN(m.today.toDouble(), 0, 100)).reduce((a, b) => a + b);
  return .2 + clampN(sum / 620, 0, 1) * .72;
}

class TribuView extends StatelessWidget {
  const TribuView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 64, bottom: 130),
            child: Column(
              children: [
                // A2 · LA IDENTIDAD ÉPICA
                const _Identity(),
                // LA BANDA DE LAS TRES GEMAS
                const _GemasBand(),
                // A1 · EL CÍRCULO
                const _Stage(),
                // A3 · LA GUERRA
                const _War(),
                // A4 · EL MUNDO
                const _World(),
                // A5 · EL CÓDIGO
                const _CodeRow(),
                const SizedBox(height: 10),
                // A6 · LA PUERTA (banco)
                _Bench(onTap: () {}),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity();
  @override
  Widget build(BuildContext context) {
    // 4/5 ardiendo (TÚ 62 + 3 de 4: marta 74, ainhoa 69, diego 58 — vera 47 también arde; ARDIENDO = today>0 → 5... el canon: 4/5 con hueco)
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // el escudo (cresta forjada — rayo)
            _CrestBadge(size: 34),
            const SizedBox(width: 9),
            Text('LOS RESPLANDORES',
                style: TextStyle(
                    fontFamily: F.fontDisplay,
                    fontSize: 27,
                    letterSpacing: 2.2,
                    height: 1,
                    color: F.cream,
                    shadows: [Shadow(color: const Color(0x4DFFAA3C).withAlpha(77), blurRadius: 24)])),
          ],
        ),
        const SizedBox(height: 8),
        // la regla
        Container(
          width: 180,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.transparent, FColors.goldAt(0.25), Colors.transparent]),
          ),
        ),
        const SizedBox(height: 5),
        // LOS ROMBOS (2 victorias)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < 2; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Transform.rotate(
                angle: .785398,
                child: Container(
                  width: 6.5,
                  height: 6.5,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFFFFD9A8), FColors.flame]),
                    boxShadow: [BoxShadow(color: Color(0x80FF9632), blurRadius: 5)],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 5),
        // el estado
        Text.rich(TextSpan(children: [
          const TextSpan(text: '4/5 ', style: TextStyle(color: F.gold, fontWeight: FontWeight.w900)),
          const TextSpan(text: 'ARDIENDO', style: TextStyle(color: F.textLow)),
        ])),
      ],
    );
  }
}

/// la cresta del escudo (rayo — la de LOS RESPLANDORES).
class _CrestBadge extends StatelessWidget {
  final double size;
  const _CrestBadge({required this.size});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 1.15,
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8A1E0A), Color(0xFF3D0D04)]),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size * .16),
          topRight: Radius.circular(size * .16),
          bottomLeft: Radius.circular(size * .16),
          bottomRight: Radius.circular(size * .5),
        ),
        border: Border.all(color: FColors.goldAt(0.8), width: 1.2),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.4), blurRadius: 10, offset: Offset(0, 4)),
          BoxShadow(color: FColors.emberAt(0.2), blurRadius: 8),
        ],
      ),
      child: Center(
        child: svg(
          '<svg viewBox="0 0 24 24"><path d="M13 2 5 13h5l-2 9 9-12h-5l1-8z" fill="#FFD166" stroke="#8A5426" stroke-width="1"/></svg>',
          w: size * .52,
          h: size * .52,
        ),
      ),
    );
  }
}

class _GemasBand extends StatelessWidget {
  const _GemasBand();
  @override
  Widget build(BuildContext context) {
    Widget gem(String k, String v, {bool amber = false}) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x0DFFF4D9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: FColors.goldAt(0.14)),
            ),
            child: Column(
              children: [
                Text(k, style: const TextStyle(fontFamily: F.fontData, fontSize: 6, fontWeight: FontWeight.w900, letterSpacing: 1.6, color: F.textDim)),
                const SizedBox(height: 3),
                Text(v,
                    style: TextStyle(
                        fontFamily: F.fontNum,
                        fontSize: 12.5,
                        height: 1,
                        color: amber ? F.amber : F.gold,
                        shadows: [Shadow(color: (amber ? F.amber : F.gold).withAlpha(90), blurRadius: 10)])),
              ],
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          gem('ARDIENDO', '4/5'),
          gem('VICTORIAS', '2'),
          gem('LEGADO', '28.650'),
        ],
      ),
    );
  }
}

class _Stage extends StatelessWidget {
  const _Stage();
  @override
  Widget build(BuildContext context) {
    final ev = _tribeEv();
    final fireRing = 82.0;
    final fireS = (fireRing * 2.9).roundToDouble();
    final seats = _kMembers;
    final emptySeat = true; // TB.seats = hueco
    final n = seats.length + (emptySeat ? 1 : 0);
    final R = n >= 8 ? 112.0 : 114.0;
    return SizedBox(
      width: 330,
      height: 330,
      child: Stack(
        children: [
          // el halo
          Positioned(
            left: _kGeo.cx - 132,
            top: _kGeo.cy * (330 / 320) - 132,
            child: _Halo(),
          ),
          // el lecho de la pira
          Positioned(
            left: _kGeo.cx - 75,
            top: 330 * .565 - 13,
            child: _Ground(),
          ),
          // la órbita
          Positioned(
            left: _kGeo.cx - 119,
            top: _kGeo.cy - 119,
            child: Container(
              width: 238,
              height: 238,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: FColors.emberAt(0.11)),
              ),
            ),
          ),
          // EL FUEGO central + el número de la hoguera
          Positioned(
            left: _kGeo.fireX - fireS / 2,
            top: _kGeo.fireY - fireS * .52,
            child: SizedBox(
              width: fireS,
              height: fireS,
              child: FlameView(
                spec: FlameSpec(ring: fireRing, seed: 7, ev: ev, cap: .749),
              ),
            ),
          ),
          Positioned(
            left: _kGeo.cx - 40,
            top: 330 * .565 + 2,
            width: 80,
            child: Column(
              children: [
                Text('310',
                    style: TextStyle(
                        fontFamily: F.fontNum,
                        fontSize: 25,
                        height: 1,
                        letterSpacing: .5,
                        color: F.cream,
                        shadows: [Shadow(color: FColors.goldAt(0.7).withAlpha(140), blurRadius: 16)])),
                const Text('HOY', style: TextStyle(fontFamily: F.fontData, fontSize: 6.5, fontWeight: FontWeight.w900, letterSpacing: 2, color: F.amber)),
              ],
            ),
          ),
          // LOS ASIENTOS
          for (int i = 0; i < n; i++)
            if (i < seats.length)
              _Seat(
                m: seats[i],
                x: _kGeo.cx + R * math.cos((90 + i * (360 / n)) * math.pi / 180),
                y: _kGeo.cy + R * math.sin((90 + i * (360 / n)) * math.pi / 180),
                delay: .5 + i * .07,
              )
            else
              _EmptySeat(
                x: _kGeo.cx + R * math.cos((90 + i * (360 / n)) * math.pi / 180),
                y: _kGeo.cy + R * math.sin((90 + i * (360 / n)) * math.pi / 180),
                delay: .5 + i * .07,
              ),
          // el ojo del mando
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x14FFF4D9),
                border: Border.all(color: FColors.goldAt(0.14)),
              ),
              child: Center(child: svg(svgEye, w: 15, h: 15, color: F.textMid)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Halo extends StatefulWidget {
  @override
  State<_Halo> createState() => _HaloState();
}

class _HaloState extends State<_Halo> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 5600))..repeat(reverse: true);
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
        scale: 1 + .055 * _c.value,
        child: Opacity(
          opacity: .7 + .3 * _c.value,
          child: Container(
            width: 264,
            height: 264,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                Color(0x2BFF9628),
                Color(0x0DFF6E1E),
                Colors.transparent
              ], stops: [0, .46, .68]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ground extends StatefulWidget {
  @override
  State<_Ground> createState() => _GroundState();
}

class _GroundState extends State<_Ground> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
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
        opacity: .8 + .2 * _c.value,
        child: Container(
          width: 150,
          height: 26,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              Color(0x4DFF781E),
              Color(0x1AC84614),
              Colors.transparent
            ], stops: [0, .55, .72]),
          ),
        ),
      ),
    );
  }
}

class _Seat extends StatelessWidget {
  final _M m;
  final double x, y, delay;
  const _Seat({required this.m, required this.x, required this.y, required this.delay});
  @override
  Widget build(BuildContext context) {
    final ring = _seatRingOf(m.today);
    final S = (ring * 3.15).roundToDouble();
    return Positioned(
      left: x - 37,
      top: y - 44,
      width: 74,
      child: _SeatIn(
        delay: delay,
        child: Column(
          children: [
            SizedBox(
              width: 74,
              height: 60,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  if (m.today == 0)
                    Positioned(
                      bottom: 5,
                      child: Container(
                        width: 24,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [Color(0x99FF6E1E), Color(0x33FF3C14), Colors.transparent], stops: [0, .55, .72]),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: S,
                    height: S,
                    child: FlameView(
                      spec: FlameSpec(ring: ring, seed: m.seed, ev: evoToday(m.today.toDouble()), mini: true),
                    ),
                  ),
                ],
              ),
            ),
            Text(m.name.toUpperCase(),
                style: TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: m.you ? F.gold : const Color(0xFFC9C2B2),
                    shadows: [
                      Shadow(color: FColors.scrim(0.9), offset: Offset(0, 1), blurRadius: 2),
                      Shadow(color: FColors.scrim(0.75), offset: Offset(0, 2), blurRadius: 8),
                    ])),
          ],
        ),
      ),
    );
  }
}

class _EmptySeat extends StatelessWidget {
  final double x, y, delay;
  const _EmptySeat({required this.x, required this.y, required this.delay});
  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x - 37,
      top: y - 44,
      width: 74,
      child: _SeatIn(
        delay: delay,
        child: Column(
          children: [
            SizedBox(
              width: 74,
              height: 60,
              child: Center(
                child: svg(
                  '<svg viewBox="0 0 24 28" width="30" height="35" fill="none"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" stroke="#80FFB53D" stroke-width="1.5" stroke-dasharray="3 2.6" stroke-linejoin="round"/></svg>',
                ),
              ),
            ),
            const Text('EL 5º',
                style: TextStyle(
                    fontFamily: F.fontData, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .9, color: F.textDim)),
          ],
        ),
      ),
    );
  }
}

class _SeatIn extends StatefulWidget {
  final double delay;
  final Widget child;
  const _SeatIn({required this.delay, required this.child});
  @override
  State<_SeatIn> createState() => _SeatInState();
}

class _SeatInState extends State<_SeatIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 550), value: 0);
    Future.delayed(Duration(milliseconds: (widget.delay * 1000).round()), () {
      if (mounted) _c.forward();
    });
  }
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Transform.translate(
          offset: Offset(0, 12 * (1 - _c.value)),
          child: Transform.scale(scale: .72 + .28 * _c.value, child: widget.child),
        ),
      ),
    );
  }
}

/// A3 · LA GUERRA — RESPLANDORES 487 vs CENIZA 451.
class _War extends StatelessWidget {
  const _War();
  @override
  Widget build(BuildContext context) {
    const you = 487.0, riv = 451.0;
    final delta = you - riv;
    final p = (you / (you + riv)).clamp(.08, .92);
    final up = delta > 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 16, 14, 0),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
            begin: Alignment(-0.87, -0.5), end: Alignment(0.87, 0.5), colors: [Color(0x9E282014), Color(0x9417130D)]),
        border: Border.all(color: FColors.emberAt(0.2)),
        boxShadow: [
          BoxShadow(color: Color(0x0AFFE9B8), offset: Offset(0, 1)),
          BoxShadow(color: FColors.scrim(0.44), offset: Offset(0, -1)),
          BoxShadow(color: FColors.scrim(0.2), blurRadius: 16, offset: Offset(0, 7)),
        ],
      ),
      child: Column(
        children: [
          // w2-head
          Row(
            children: [
              svg(svgWarFlag, w: 10, h: 12, color: F.gold),
              const SizedBox(width: 5),
              Text('LA GUERRA',
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.6,
                      color: F.gold,
                      shadows: [Shadow(color: FColors.emberAt(0.55), blurRadius: 12)])),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: up ? const Color(0x175EC87C) : const Color(0x17FF5A3C),
                  border: Border.all(color: up ? const Color(0x5CEC8C7C) : const Color(0x61FF5A3C)),
                ),
                child: Text(up ? 'GANANDO' : 'PERDIENDO',
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                        color: up ? const Color(0xFF7DDF8A) : const Color(0xFFFF8A72))),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: const Color(0x8014100C),
                  border: Border.all(color: FColors.emberAt(0.18)),
                ),
                child: const Text('1D 06H',
                    style: TextStyle(fontFamily: F.fontNum, fontSize: 9, letterSpacing: .8, color: F.textLow)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // w2-field: escudos + números + delta
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _CrestBadge(size: 30),
                    const SizedBox(height: 4),
                    Text('487',
                        style: TextStyle(
                            fontFamily: F.fontNum,
                            fontSize: 21,
                            height: 1,
                            color: F.gold,
                            shadows: [Shadow(color: FColors.emberAt(0.42), blurRadius: 14)])),
                    const SizedBox(height: 2),
                    const Text('RESPLANDORES',
                        style: TextStyle(
                            fontFamily: F.fontData, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1, color: F.textLow)),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xB80C0A07),
                      border: Border.all(color: FColors.emberAt(0.32)),
                    ),
                    child: Center(
                        child: Text('VS',
                            style: TextStyle(
                                fontFamily: F.fontNum, fontSize: 9, letterSpacing: 1, color: F.gold, shadows: [
                                  Shadow(color: FColors.emberAt(0.55).withAlpha(140), blurRadius: 8)
                                ]))),
                  ),
                  const SizedBox(height: 3),
                  Text(up ? '+$delta' : '$delta',
                      style: TextStyle(
                          fontFamily: F.fontNum,
                          fontSize: 24,
                          height: 1,
                          color: up ? const Color(0xFF7DDF8A) : const Color(0xFFFF6A55),
                          shadows: [Shadow(color: up ? const Color(0x805EC87C) : const Color(0x73FF5A3C), blurRadius: 16)])),
                  const SizedBox(height: 2),
                  Text('DE VENTAJA', style: TextStyle(fontFamily: F.fontData, fontSize: 6.5, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: F.textLow)),
                ],
              ),
              Expanded(
                child: Column(
                  children: [
                    _CrestBadge(size: 30),
                    const SizedBox(height: 4),
                    const Text('451',
                        style: TextStyle(fontFamily: F.fontNum, fontSize: 21, height: 1, color: F.textMid)),
                    const SizedBox(height: 2),
                    const Text('TRIBA CENIZA',
                        style: TextStyle(
                            fontFamily: F.fontData, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 1, color: F.textLow)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // LA FRONTERA
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            return SizedBox(
              height: 15,
              width: w,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // terreno
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: FColors.scrim(0.34),
                      border: Border.all(color: FColors.mist(0.05)),
                    ),
                  ),
                  // territorio riv
                  Positioned(
                    left: p * w,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                        gradient: const LinearGradient(colors: [Color(0x57989284), Color(0x3D4A4842)]),
                      ),
                    ),
                  ),
                  // territorio you
                  Positioned(
                    left: 0,
                    width: p * w,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.horizontal(left: Radius.circular(6)),
                        gradient: LinearGradient(colors: [FColors.flameAt(0.35), FColors.emberAt(0.9)]),
                      ),
                    ),
                  ),
                  // la marca central
                  Positioned(left: w / 2, top: -2, bottom: -2, child: Container(width: 1, color: const Color(0x29FFF4D9))),
                  // EL CHOQUE
                  Positioned(
                    left: p * w - 4,
                    top: 3.5,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0xFFFFF3D9), Color(0xD9FF9628), Colors.transparent], stops: [0, .45, .72]),
                        boxShadow: [BoxShadow(color: Color(0xD9FF9628), blurRadius: 12), BoxShadow(color: Color(0x66FF6E14), blurRadius: 26)],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
          // LA MISIÓN
          const Text.rich(TextSpan(children: [
            TextSpan(text: 'LA VENTANA RUEDA CADA LUNES 04:00 · ', style: TextStyle(color: F.textLow)),
            TextSpan(text: 'EL TOTAL MANDA', style: TextStyle(color: F.amber, fontWeight: FontWeight.w900)),
          ])),
        ],
      ),
    );
  }
}

/// A4 · EL MUNDO — el tablón de TODAS contra TODAS.
class _World extends StatelessWidget {
  const _World();
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 26, 14, 0),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text('EL MUNDO',
                  style: TextStyle(fontFamily: F.fontDisplay, fontSize: 19, letterSpacing: 2.2, height: 1, color: F.cream)),
              const SizedBox(width: 8),
              const Text('· 24 TRIBUS',
                  style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.6, color: F.textDim)),
              const Spacer(),
              const Text('TÚ · 67%',
                  style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.6, color: F.gold)),
            ],
          ),
          const SizedBox(height: 10),
          // el podio del mundo (top 3)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: _worldPd(1, 74)),
              const SizedBox(width: 7),
              Expanded(flex: 116, child: _worldPd(0, 92)),
              const SizedBox(width: 7),
              Expanded(child: _worldPd(2, 64)),
            ],
          ),
          const SizedBox(height: 6),
          // la franja del oro
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: LinearGradient(colors: [FColors.goldAt(0.14), FColors.emberAt(0.08)]),
              border: Border.all(color: FColors.goldAt(0.33)),
            ),
            child: const Text('EL ORO PAGA +10 · +7 · +5 A CADA MIEMBRO',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: F.fontData, fontSize: 6.6, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: F.gold)),
          ),
          // las filas del mundo (4 en adelante, TU TRIBU anclada)
          for (int i = 3; i < _kWorld.length; i++)
            if (_kWorld[i].you || i < 9 || _kWorld[i].war)
              _worldRow(_kWorld[i], i + 1),
        ],
      ),
    );
  }

  Widget _worldPd(int idx, double h) {
    final t = _kWorld[idx];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CrestBadge(size: 26),
        const SizedBox(height: 3),
        Text('${t.fire}',
            style: TextStyle(
                fontFamily: F.fontNum, fontSize: 14, height: 1, color: F.gold, shadows: [Shadow(color: FColors.goldAt(0.35), blurRadius: 8)])),
        const SizedBox(height: 2),
        Text(t.nm, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontFamily: F.fontData, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .6, height: 1.25, color: F.textMid)),
        const SizedBox(height: 4),
        Container(
          height: h * .18,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(7), bottom: Radius.circular(2)),
            gradient: LinearGradient(colors: [FColors.emberAt(0.15), FColors.emberAt(0.03)]),
          ),
        ),
      ],
    );
  }

  Widget _worldRow(_Tribe t, int pos) {
    final mv = t.fire - t.prev;
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: t.you ? null : const Color(0x0DFFF4D9),
        gradient: t.you
            ? LinearGradient(colors: [FColors.emberAt(0.14), Color(0x0DFFF4D9)])
            : null,
        border: t.you ? Border.all(color: FColors.emberAt(0.45)) : Border.all(color: FColors.goldAt(0.08)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text('$pos',
                style: const TextStyle(fontFamily: F.fontNum, fontSize: 13, height: 1, color: F.textLow)),
          ),
          _CrestBadge(size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.nm,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .4,
                        color: t.you ? const Color(0xFFFFE9B8) : (t.war ? const Color(0xFFFF8A66) : F.textHi))),
                Text('EL JEFE · ${t.ld}',
                    style: const TextStyle(fontFamily: F.fontData, fontSize: 6, fontWeight: FontWeight.w800, letterSpacing: 1, color: F.textDim)),
              ],
            ),
          ),
          if (t.war) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: const Color(0x17FF5A3C),
                border: Border.all(color: const Color(0x61FF5A3C)),
              ),
              child: const Text('RIVAL',
                  style: TextStyle(fontFamily: F.fontData, fontSize: 6, fontWeight: FontWeight.w900, letterSpacing: 1, color: F.risk)),
            ),
            const SizedBox(width: 6),
          ],
          Text('${t.fire}',
              style: TextStyle(
                  fontFamily: F.fontNum,
                  fontSize: 15,
                  height: 1,
                  color: t.you ? const Color(0xFFFFE9B8) : F.textHi)),
          const SizedBox(width: 5),
          Text(mv > 0 ? '▲' : (mv < 0 ? '▼' : '·'),
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  color: mv > 0 ? const Color(0xFF7DDF8A) : (mv < 0 ? const Color(0xFFFF8A72) : F.textDim))),
        ],
      ),
    );
  }
}

/// A5 · EL CÓDIGO.
class _CodeRow extends StatelessWidget {
  const _CodeRow();
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 18, 14, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FColors.goldAt(0.2), style: BorderStyle.solid),
        gradient: const LinearGradient(colors: [Color(0x12100A08), Color(0x0D0B0806)]),
      ),
      child: Row(
        children: [
          const Text('Código',
              style: TextStyle(fontFamily: F.fontData, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1, color: F.textMid)),
          const SizedBox(width: 10),
          Expanded(
            child: Text('FUEGO-7K2M',
                style: TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: F.gold,
                    shadows: [Shadow(color: FColors.goldAt(0.4), blurRadius: 10)])),
          ),
          svg(svgShare, w: 15, h: 15, color: F.amber),
        ],
      ),
    );
  }
}

/// A6 · LA PUERTA de la tribu (banco).
class _Bench extends StatelessWidget {
  final VoidCallback onTap;
  const _Bench({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0x0DFFF4D9),
          border: Border.all(color: FColors.goldAt(0.1)),
        ),
        child: Row(
          children: [
            _CrestBadge(size: 30),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('LA PUERTA DE LA TRIBU',
                      style: TextStyle(
                          fontFamily: F.fontData, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.6, color: F.cream)),
                  const SizedBox(height: 3),
                  Text('Los tres puntos · la mesa · el mando',
                      style: const TextStyle(fontFamily: F.fontData, fontSize: 7.5, fontWeight: FontWeight.w600, color: F.textDim)),
                ],
              ),
            ),
            svg(svgChevRight, w: 13, h: 13, color: F.amber),
          ],
        ),
      ),
    );
  }
}
