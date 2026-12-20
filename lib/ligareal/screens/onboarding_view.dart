// ═══ VISTA 04b · SIN TRIBU — la senda del recluta (v37) ═══
// PASO 1 LA HOGUERA (teatro) · PASO 2 TU CAMINO (3 puertas) ·
// BUSCAR TRIBU · TENGO UN CÓDIGO · LA ARMERÍA (resumen).
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../engine/flame.dart';
import '../../theme/fuego_tokens.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});
  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

enum _ObScr { track, search, code, arma }

class _OnboardingViewState extends State<OnboardingView> {
  _ObScr scr = _ObScr.track;
  int step = 0; // 0 = LA HOGUERA · 1 = TU CAMINO
  bool logThrown = false;
  String query = '';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: F.bg,
      child: Column(
        children: [
            // LA CORONA de la vista
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                child: Row(
                  children: [
                    if (scr != _ObScr.track)
                      GestureDetector(
                        onTap: () => setState(() => scr = _ObScr.track),
                        child: svg(svgBack, w: 15, h: 15, color: F.textMid),
                      )
                    else
                      const SizedBox(width: 15),
                    const Expanded(
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Seg(on: true),
                            SizedBox(width: 5),
                            _Seg(on: false),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => step = 1),
                      child: Text('SALTAR ›',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: step == 1 ? Colors.transparent : F.amber)),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    switch (scr) {
      case _ObScr.track:
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: step == 0 ? _paso1() : _paso2(),
        );
      case _ObScr.search:
        return _search();
      case _ObScr.code:
        return _code();
      case _ObScr.arma:
        return _arma();
    }
  }

  // ═══ PASO 1 · LA HOGUERA ═══
  Widget _paso1() {
    return Column(
      children: [
        const SizedBox(height: 18),
        const Text('PASO 1 · LA TRIBU',
            style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: F.amber)),
        const SizedBox(height: 7),
        Text(logThrown ? 'NUESTRO FUEGO.' : 'UN FUEGO COMPARTIDO.',
            style: const TextStyle(fontFamily: F.fontData, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: .5, color: F.cream)),
        const SizedBox(height: 10),
        // LA HOGUERA — el teatro por capas (simplificado: cielo, suelo, pira, asientos)
        SizedBox(
          width: 330,
          height: 300,
          child: Stack(
            children: [
              // el suelo en perspectiva
              Positioned(
                left: 15,
                right: 15,
                top: 150,
                height: 140,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(50),
                    gradient: const LinearGradient(colors: [Color(0x33151109), Color(0x11151109)]),
                  ),
                ),
              ),
              // la pira
              Positioned(
                left: 330 / 2 - 55,
                top: 66,
                child: SizedBox(
                  width: (70 * 3.7).roundToDouble(),
                  height: (70 * 3.7).roundToDouble(),
                  child: FlameView(spec: FlameSpec(ring: 70, seed: 7, ev: .6, duel: true, mini: true)),
                ),
              ),
              // EL LEÑO — vuela al tocar ECHAR MI LEÑA
              AnimatedPositioned(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeIn,
                left: logThrown ? 330 / 2 - 12 : 60,
                top: logThrown ? 120 : 216,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: logThrown ? 0 : 1,
                  child: Transform.rotate(
                    angle: logThrown ? 1.2 : -0.3,
                    child: Container(
                      width: 46,
                      height: 11,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: const LinearGradient(colors: [Color(0xFF7A4A21), Color(0xFF4A2C12)]),
                        border: Border.all(color: const Color(0x66241509)),
                      ),
                    ),
                  ),
                ),
              ),
              // los asientos
              _obSeat('MARTA', 74, .17, .16),
              _obSeat('DIEGO', 58, .83, .16),
              _obSeat('AINHOA', 69, .26, .44),
              _obSeat('VERA', 47, .74, .44),
              // TÚ
              Positioned(
                left: 330 * .5 - 37,
                top: 300 * .78,
                child: Column(
                  children: [
                    SizedBox(
                      width: (10 * 3.15).roundToDouble(),
                      height: (10 * 3.15).roundToDouble(),
                      child: FlameView(spec: FlameSpec(ring: 10, seed: 5, ev: .09, cap: .5, mini: true)),
                    ),
                    const SizedBox(height: 2),
                    const Text('TÚ', style: TextStyle(fontFamily: F.fontData, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: F.gold)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: GestureDetector(
            onTap: () {
              if (!logThrown) {
                setState(() => logThrown = true);
                Future.delayed(const Duration(milliseconds: 650), () => setState(() => step = 1));
              }
            },
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(colors: [F.gold, F.amber, F.amberDeep], stops: [0, .55, 1]),
              ),
              child: Center(
                child: Text(logThrown ? 'EL FUEGO ES TUYO' : 'ECHAR MI LEÑA AL FUEGO',
                    style: const TextStyle(
                        fontFamily: F.fontData, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 2.2, color: CX.chipYouInk)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _obSeat(String name, int today, double xPct, double yPct) {
    final ring = (14 + today / 100 * 4).roundToDouble();
    final S = (ring * 3.15).roundToDouble();
    return Positioned(
      left: 330 * xPct - 37,
      top: 300 * yPct,
      child: Column(
        children: [
          SizedBox(
            width: S,
            height: S,
            child: FlameView(spec: FlameSpec(ring: ring, seed: today, ev: evoToday(today.toDouble()), mini: true)),
          ),
          Text(name, style: const TextStyle(fontFamily: F.fontData, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 1, color: Color(0xFFC9C2B2))),
        ],
      ),
    );
  }

  // ═══ PASO 2 · TU CAMINO — las tres puertas ═══
  Widget _paso2() {
    return Column(
      children: [
        const SizedBox(height: 18),
        const Text('PASO 2 · TU CAMINO',
            style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: F.amber)),
        const SizedBox(height: 7),
        const Text('ELIGE TU PUERTA.',
            style: TextStyle(fontFamily: F.fontData, fontSize: 24, fontWeight: FontWeight.w800, color: F.cream)),
        const SizedBox(height: 22),
        _door('BUSCAR TRIBU', svgSearch, () => setState(() => scr = _ObScr.search)),
        const SizedBox(height: 12),
        _door('TENGO UN CÓDIGO', svgShare, () => setState(() => scr = _ObScr.code)),
        const SizedBox(height: 12),
        _door('FORJAR LA MÍA', null, () => setState(() => scr = _ObScr.arma)),
        const SizedBox(height: 18),
        const Text('NINGUNA CIERRA',
            style: TextStyle(fontFamily: F.fontData, fontSize: 7.5, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: F.textDim)),
      ],
    );
  }

  Widget _door(String label, String? icon, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0x0DFFF4D9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: FColors.goldAt(0.14)),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              if (icon != null) svg(icon, w: 20, h: 20, color: const Color(0xFFC9A05C)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontFamily: F.fontData, fontSize: 12.5, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: F.cream)),
              ),
              svg(svgChevRight, w: 13, h: 13, color: F.textMid),
              const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );
  }

  // ═══ BUSCAR TRIBU ═══
  Widget _search() {
    const tribes = [
      ('VOLCANES DEL NORTE', 588, 'ELÍAS', true),
      ('HIJAS DEL SOL', 571, 'ALBA', true),
      ('LOS FAROS', 559, 'MARINA', true),
      ('GUARDIA BRASA', 543, 'BRUNO', false),
      ('COMETAS', 522, 'SERGIO', false),
      ('TRIBU MAREA', 509, 'NOA', false),
      ('LLAMA VIVA', 443, 'VERA', true),
      ('MADRUGADORES', 430, 'HÉCTOR', false),
    ];
    final q = query.toLowerCase();
    final list = tribes.where((t) => t.$1.toLowerCase().contains(q) || (t.$3.toLowerCase().contains(q) && q.isNotEmpty)).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0x14FFF4D9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: FColors.goldAt(0.14)),
            ),
            child: Row(
              children: [
                svg(svgSearch, w: 13, h: 13, color: F.textLow),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    style: const TextStyle(fontFamily: F.fontData, fontSize: 12, color: F.textHi),
                    decoration: const InputDecoration(
                        border: InputBorder.none, isDense: true, hintText: 'Busca una tribu', hintStyle: TextStyle(color: F.textDim, fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              _chip('PÚBLICAS', true),
              const SizedBox(width: 6),
              _chip('TODAS', false),
              const SizedBox(width: 6),
              _chip('DE TUS AMIGOS', false),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final t = list[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: const Color(0x0DFFF4D9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: FColors.goldAt(0.08)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF8A1E0A), Color(0xFF3D0D04)]),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: FColors.goldAt(0.4)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.$1, style: const TextStyle(fontFamily: F.fontData, fontSize: 11, fontWeight: FontWeight.w900, color: F.textHi)),
                          Text('${t.$2} FUEGOS · JEFE ${t.$3}${t.$4 ? ' · PÚBLICA' : ' · CERRADA'}',
                              style: const TextStyle(fontFamily: F.fontData, fontSize: 7.5, color: F.textDim, letterSpacing: .8)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(colors: t.$4 ? const [F.gold, F.amber] : const [Color(0xFF3A3A3A), Color(0xFF262626)]),
                      ),
                      child: Text(t.$4 ? 'ENTRAR' : 'PEDIR',
                          style: TextStyle(
                              fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: t.$4 ? CX.chipYouInk : F.textMid)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, bool on) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: on ? FColors.emberAt(0.14) : null,
        border: Border.all(color: on ? FColors.emberAt(0.45) : FColors.goldAt(0.08)),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: on ? F.gold : F.textLow)),
    );
  }

  // ═══ TENGO UN CÓDIGO ═══
  Widget _code() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('PÍDELO AL JEFE DE TU TRIBU',
                style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2.2, color: F.textLow)),
            const SizedBox(height: 14),
            Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x14FFF4D9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FColors.emberAt(0.22)),
              ),
              child: Text('FUEGO-7K2M',
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                      color: F.gold,
                      shadows: [Shadow(color: FColors.goldAt(0.4), blurRadius: 12)])),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () {},
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(colors: [F.gold, F.amber, F.amberDeep], stops: [0, .55, 1]),
                ),
                child: const Center(
                  child: Text('ENTRAR EN LA TRIBU',
                      style: TextStyle(
                          fontFamily: F.fontData, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 2.2, color: CX.chipYouInk)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══ LA ARMERÍA (resumen de forja) ═══
  Widget _arma() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('LA ARMERÍA · 6 DIMENSIONES',
                style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2.2, color: F.amber)),
            const SizedBox(height: 8),
            const Text('VISTE A TU TRIBU',
                style: TextStyle(fontFamily: F.fontDisplay, fontSize: 30, letterSpacing: 2.6, color: F.cream)),
            const SizedBox(height: 8),
            const Text('2.177.280 ESCUDOS POSIBLES',
                style: TextStyle(fontFamily: F.fontData, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4, color: F.gold)),
            const SizedBox(height: 24),
            // el altar del escudo
            Container(
              width: 120,
              height: 138,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [FColors.emberAt(0.2), Colors.transparent], stops: [0, .7]),
              ),
              child: Center(
                child: Container(
                  width: 66,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF8A1E0A), Color(0xFF3D0D04)]),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11), topRight: Radius.circular(11),
                      bottomLeft: Radius.circular(11), bottomRight: Radius.circular(33)),
                    border: Border.all(color: FColors.goldAt(0.8), width: 1.6),
                    boxShadow: [BoxShadow(color: FColors.scrim(0.4), blurRadius: 18, offset: Offset(0, 8))],
                  ),
                  child: Center(
                    child: svg(
                        '<svg viewBox="0 0 24 24"><path d="M13 2 5 13h5l-2 9 9-12h-5l1-8z" fill="#FFD166" stroke="#8A5426" stroke-width="1"/></svg>',
                        w: 30,
                        h: 30),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('FORJAR PIDE EL DORADO · TU ESCUDO SE GUARDA GRATIS',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: F.fontData, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: F.textDim)),
          ],
        ),
      ),
    );
  }
}

class _Seg extends StatelessWidget {
  final bool on;
  const _Seg({required this.on});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 3.5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: on ? const Color(0xFF7A4A21) : const Color(0xFF2A241A),
        border: Border.all(color: on ? FColors.flameAt(0.5) : FColors.goldAt(0.2)),
      ),
    );
  }
}
