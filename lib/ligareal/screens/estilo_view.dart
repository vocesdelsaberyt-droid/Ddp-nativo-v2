// ═══ VISTA 05 · TU ESTILO — tu firma en la liga (v18.7/v28) ═══
// EL PREVIEW (tu fila viva) · TU TRONO (corona + borde + nudo) ·
// EL SELLO (pista de 3 semanas) · LA MEDALLA (premium).
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../engine/flame.dart';
import '../engine/rng.dart';
import '../../theme/fuego_tokens.dart';

class EstiloView extends StatelessWidget {
  const EstiloView({super.key});

  static const _crowns = {
    'real': ('LA REAL', svgCrownNew),
    'brasa': ('LA BRASA', svgCrownBrasa),
    'imperial': ('LA IMPERIAL', svgCrownImperial),
    'clasica': ('LA CLÁSICA', svgCrownClassic),
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    final you = liga.you;
    final is1 = you.rank == 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 64, bottom: 258),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // LA CABECERA
              const Text('TU FIRMA EN LA LIGA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: F.fontData, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 3.2, color: F.amber)),
              const SizedBox(height: 5),
              const Text('TU ESTILO',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: F.fontDisplay, fontSize: 29, letterSpacing: 1.5, height: 1, color: F.textHi)),
              const SizedBox(height: 16),
              // EL PREVIEW — tu fila, viva
              Container(
                padding: const EdgeInsets.fromLTRB(13, 14, 13, 13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: const Color(0xEB0D0D10),
                  border: Border.all(color: FColors.goldAt(0.22)),
                  boxShadow: [
                    BoxShadow(color: FColors.scrim(0.42), blurRadius: 34, offset: Offset(0, 14)),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: F.gold, boxShadow: [BoxShadow(color: FColors.goldAt(0.9), blurRadius: 8)]),
                        ),
                        const SizedBox(width: 6),
                        Text('ASÍ ${is1 ? 'REINAS' : 'TE VERÁN'}',
                            style: const TextStyle(
                                fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: F.textLow)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // tu fila
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: LinearGradient(colors: [FColors.emberAt(0.09), FColors.goldAt(0.03)]),
                        border: Border.all(color: FColors.goldAt(0.2)),
                      ),
                      child: Row(
                        children: [
                          _PreviewFlame(you: you),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Row(
                              children: [
                                if (liga.medal) ...[svg(svgCoin, w: 17, h: 19.6), const SizedBox(width: 5)],
                                Flexible(
                                  child: Text(you.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontFamily: F.fontData,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: .15,
                                          color: you.premium ? F.gold : F.textHi)),
                                ),
                                if (liga.tick && you.weeksWon >= 3) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    width: 13,
                                    height: 13,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                          center: Alignment(-.32, -.44),
                                          colors: [Color(0xFF7BC8F8), Color(0xFF2196F3), Color(0xFF0C6BCB)],
                                          stops: [0, .48, 1]),
                                    ),
                                    child: Center(child: svg(svgTickVe, w: 7.5, h: 7.5)),
                                  ),
                                ],
                                const SizedBox(width: 5),
                                const _SealMini(),
                              ],
                            ),
                          ),
                          Text('${you.fire}',
                              style: TextStyle(
                                  fontFamily: F.fontNum,
                                  fontSize: 17,
                                  letterSpacing: .5,
                                  color: Color(0xFFFFDF9E),
                                  shadows: [Shadow(color: FColors.emberAt(0.3), blurRadius: 12)])),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // el trono
                    is1
                        ? Row(
                            children: [
                              SizedBox(width: 23, height: 15.5, child: svg(_crowns[liga.crown]?.$2 ?? svgCrownNew)),
                              const SizedBox(width: 7),
                              Text.rich(TextSpan(children: [
                                const TextSpan(text: 'CORONA '),
                                TextSpan(text: _crownLabel(liga.crown), style: const TextStyle(color: F.gold, fontWeight: FontWeight.w800)),
                                const TextSpan(text: ' · BORDE '),
                                TextSpan(text: 'LLAMA', style: const TextStyle(color: F.gold, fontWeight: FontWeight.w800)),
                              ])),
                            ],
                          )
                        : const Text('EN EL #1 · TODO ESTO ES TUYO',
                            style: TextStyle(
                                fontFamily: F.fontData, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: .6, color: F.textLow)),
                  ],
                ),
              ),
              // TU TRONO — la corona
              _card('TU TRONO', 'LA CORONA', [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final e in _crowns.entries)
                      _crownPick(context, app, e.key, e.value.$2, e.value.$1),
                  ],
                ),
              ]),
              // EL DUELO — el nudo de la cuerda
              _card('EL DUELO', 'EL NUDO DE LA CUERDA', [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _knotPick(context, app, 'brasa', 'LA BRASA'),
                    _knotPick(context, app, 'rombo', 'EL ROMBO'),
                  ],
                ),
              ]),
              // EL SELLO
              _card('EL SELLO AZUL', '3 SEMANAS COMO #1 → PARA SIEMPRE', [
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (int i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 5),
                      Expanded(
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: you.weeksWon > i ? null : FColors.goldAt(0.1),
                            gradient: you.weeksWon > i ? const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF55B9F8)]) : null,
                            border: Border.all(color: you.weeksWon > i ? const Color(0x992196F3) : FColors.goldAt(0.14)),
                            boxShadow: you.weeksWon > i ? const [BoxShadow(color: Color(0x732196F3), blurRadius: 8)] : null,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text.rich(TextSpan(children: [
                  const TextSpan(text: 'Llevas '),
                  const TextSpan(text: '2', style: TextStyle(color: F.gold, fontWeight: FontWeight.w800)),
                  const TextSpan(text: ' de '),
                  const TextSpan(text: '3', style: TextStyle(color: F.gold, fontWeight: FontWeight.w800)),
                  const TextSpan(text: ' — la tercera semana lo graba '),
                  const TextSpan(text: 'para siempre', style: TextStyle(color: Color(0xFF55B9F8), fontWeight: FontWeight.w800)),
                  const TextSpan(text: '.'),
                ])),
              ]),
              // LA MEDALLA
              _card('LA MEDALLA DEL DORADO', '', [
                const SizedBox(height: 6),
                Center(child: svg(svgCoin, w: 37, h: 42.5)),
                const SizedBox(height: 10),
                _toggle(context, app, 'LA MEDALLA JUNTO AL NOMBRE', liga.medal, (v) {
                  liga.medal = v;
                  app.notify();
                }),
              ]),
            ],
          ),
        ),
    );
  }

  static String _crownLabel(String id) => _crowns[id]?.$1 ?? 'LA REAL';

  Widget _crownPick(BuildContext context, AppState app, String id, String svgS, String label) {
    final sel = app.liga.crown == id;
    return GestureDetector(
      onTap: () {
        app.liga.crown = id;
        app.notify();
      },
      child: Container(
        width: 66,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: sel ? FColors.emberAt(0.14) : null,
          border: Border.all(color: sel ? FColors.goldAt(0.55) : FColors.goldAt(0.08)),
        ),
        child: Column(
          children: [
            SizedBox(width: 38, height: 26, child: svg(svgS)),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontFamily: F.fontData, fontSize: 6, fontWeight: FontWeight.w900, letterSpacing: 1, color: sel ? F.gold : F.textLow)),
          ],
        ),
      ),
    );
  }

  Widget _knotPick(BuildContext context, AppState app, String id, String label) {
    final sel = app.liga.duelKnot == id;
    return GestureDetector(
      onTap: () {
        app.liga.duelKnot = id;
        app.notify();
      },
      child: Container(
        width: 96,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: sel ? FColors.emberAt(0.14) : null,
          border: Border.all(color: sel ? FColors.goldAt(0.55) : FColors.goldAt(0.08)),
        ),
        child: Column(
          children: [
            Transform.rotate(
              angle: id == 'rombo' ? .785398 : 0,
              child: svg(svgFlame24x28, w: 14, h: 18),
            ),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontFamily: F.fontData, fontSize: 6, fontWeight: FontWeight.w900, letterSpacing: 1, color: sel ? F.gold : F.textLow)),
          ],
        ),
      ),
    );
  }

  Widget _card(String title, String sub, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(colors: [Color(0x0EFFF4D9), Color(0x04FFF4D9)]),
        border: Border.all(color: FColors.goldAt(0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontFamily: F.fontData, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 3, color: F.gold)),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(sub, style: const TextStyle(fontFamily: F.fontData, fontSize: 10, color: F.textMid, height: 1.45)),
          ],
          const SizedBox(height: 11),
          ...children,
        ],
      ),
    );
  }

  Widget _toggle(BuildContext context, AppState app, String label, bool on, ValueChanged<bool> cb) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Container(height: 1, color: FColors.goldAt(0.12)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontFamily: F.fontData, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.8, color: F.textMid))),
              GestureDetector(
                onTap: () => cb(!on),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  width: 41,
                  height: 24,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    gradient: on ? const LinearGradient(colors: [F.gold, F.amberDeep]) : null,
                    color: on ? null : FColors.goldAt(0.1),
                    border: Border.all(color: on ? FColors.goldAt(0.8) : FColors.goldAt(0.22)),
                    boxShadow: on ? [BoxShadow(color: FColors.emberAt(0.5), blurRadius: 13)] : null,
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutBack,
                    alignment: on ? const Alignment(1, 0) : const Alignment(-1, 0),
                    child: Container(
                      width: 17,
                      height: 17,
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? const Color(0xFFFFF6DE) : const Color(0xFF8A8579),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SealMini extends StatelessWidget {
  const _SealMini();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 15,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4.5),
        gradient: const LinearGradient(colors: [Color(0xFFFFE9B8), F.gold, Color(0xFFE8941F)], stops: [0, .45, 1]),
        border: Border.all(color: const Color(0xCC7A3A0C)),
      ),
      child: const Center(
        child: Text('TÚ',
            style: TextStyle(fontFamily: F.fontDisplay, fontSize: 8, letterSpacing: 2, color: Color(0xFF2B1604))),
      ),
    );
  }
}

class _PreviewFlame extends StatelessWidget {
  final dynamic you;
  const _PreviewFlame({required this.you});
  @override
  Widget build(BuildContext context) {
    final ring = rowRing((you.today as num).toDouble());
    final S = (ring * 3.15).roundToDouble();
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(center: Alignment(-.3, -.2), colors: [Color(0xFF242424), Color(0xFF111111)]),
            ),
          ),
          SizedBox(
            width: S * 1.05,
            height: S * 1.05,
            child: FlameView(
              spec: FlameSpec(ring: ring, seed: seedHash(you.name as String), ev: evoToday((you.today as num).toDouble()), mini: true),
            ),
          ),
        ],
      ),
    );
  }
}
