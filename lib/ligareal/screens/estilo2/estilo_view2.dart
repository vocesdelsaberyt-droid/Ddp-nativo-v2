// ═══ TU ESTILO · v2 — puerto 1:1 de viewEstilo (FUEGO-v37.19 líneas 7171-756) ═══
// Jerarquía del deck de un director (v28): EL PREVIEW (te ves cambiar ahí mismo)
// → TU TRONO (lo que ELIGES) → EL DUELO (el nudo) → EL SELLO (lo que GANASTE)
// → LA MEDALLA (la llave). Render: renderEstilo (15674-15793).
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../core/firma_data.dart';
import '../../data/canon_state.dart';
import '../../engine/flame.dart';
import '../../engine/rng.dart';
import '../../../services/entitlement_service.dart';
import 'est_widgets.dart';
import 'firma.dart';
import '../../../theme/fuego_tokens.dart';

// CROWN_TAG (canon 9634): el toast de la corona elegida.
const kCrownTag = {
  'real': 'LA CORONA REAL · 3 puntas y rubí — la de siempre',
  'clasica': 'LA CORONA DE ANTES · la simple que enamoró',
  'brasa': 'LA CORONA DE LA BRASA · la cresta ES la llama',
  'imperial': 'LA CORONA IMPERIAL · arcos y orbe — la de Estado',
};

// ── LA CABECERA (es-head) ──
class _EsHead extends StatelessWidget {
  const _EsHead();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 24, 2, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TU FIRMA EN LA LIGA',
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.2,
                  color: F.amber)),
          const SizedBox(height: 5),
          const Text('TU ESTILO',
              style: TextStyle(
                  fontFamily: F.fontDisplay,
                  fontSize: 29,
                  letterSpacing: 1.5,
                  height: 1,
                  color: F.textHi)),
        ],
      ),
    );
  }
}

// ── EL PREVIEW: tu fila, viva — cada elección se ve AHÍ MISMO ──
class _EsPreview extends StatelessWidget {
  final AppState app;
  const _EsPreview(this.app);

  @override
  Widget build(BuildContext context) {
    final you = app.liga.you;
    final is1 = you.rank == 1;
    final won = you.weeksWon;
    final earned = won >= 3;
    final premium = you.premium;

    // la llama VIVA de TU fila (row-flame ×1.05, TU semilla y TU hoy)
    final ring = rowRing(you.today.toDouble());
    final S = (ring * 3.15).roundToDouble() * 1.05;

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 13),
      // inset 0 1px 0 rgba(255,244,217,.06) — el filo de luz del cristal
      foregroundDecoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(15)),
        border: Border(top: BorderSide(color: Color(0x0FFFF4D9))),
      ),
      decoration: BoxDecoration(
        color: const Color(0xEB0D0D10), // rgba(13,13,16,.92)
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0x38FFD566)),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.42), blurRadius: 17, offset: Offset(0, 14)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // .cap — ASÍ TE VERÁN / ASÍ REINAS
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 4,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: F.gold,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: FColors.goldAt(0.9), blurRadius: 4)],
                  ),
                ),
                Text(is1 ? 'ASÍ REINAS' : 'ASÍ TE VERÁN',
                    style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.4,
                        color: F.textLow)),
              ],
            ),
          ),
          // .es-row — tu fila tal como la ven los demás en el tablón
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              // linear-gradient(160deg, …)
              gradient: LinearGradient(
                begin: Alignment(-.34, -.94), end: Alignment(.34, .94),
                colors: [FColors.emberAt(0.09), FColors.goldAt(0.03)],
              ),
              border: Border.all(color: const Color(0x33FFD566)),
            ),
            child: Row(
              children: [
                // .es-av — tu llama viva, centrada y desbordando el hueco de 38
                SizedBox(
                  width: 38,
                  height: 38,
                  child: OverflowBox(
                    maxWidth: S,
                    maxHeight: S,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: S,
                      height: S,
                      child: FlameView(
                        spec: FlameSpec(
                          ring: ring,
                          // v37.20 · TU LLAMA NACE DE TU NOMBRE
                          seed: seedHash(app.youName),
                          ev: evoToday(you.today.toDouble()),
                          mini: true,
                          scale: 1.05,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                // .es-nm — tu nombre bañado + medalla + sello + chip TÚ
                Expanded(
                  child: Row(
                    children: [
                      if (premium && app.styleMedal) ...[
                        const MedCoinSmall(),
                        const SizedBox(width: 5),
                      ],
                      Flexible(
                        child: Text(app.youName,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: F.fontData,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .15,
                                color: premium ? F.gold : F.textHi)),
                      ),
                      if (earned && app.styleTick) ...[
                        const SizedBox(width: 5),
                        const TickVe(),
                      ],
                      const SizedBox(width: 5),
                      is1
                          ? Container(
                              height: 15,
                              padding: const EdgeInsets.symmetric(horizontal: 7),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4.5),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                  colors: [Color(0xFFFFE9B8), FColors.gold, Color(0xFFE8941F)],
                                ),
                                border: Border.all(color: const Color(0xCC7A3A0C)),
                                boxShadow: [
                                  BoxShadow(color: Color(0xFFFFF6DE), blurRadius: 1, offset: Offset(0, 1)),
                                  BoxShadow(color: FColors.scrim(0.45), blurRadius: 2.5, offset: Offset(0, 2)),
                                ],
                              ),
                              child: const Text('TÚ',
                                  style: TextStyle(
                                      fontFamily: F.fontDisplay,
                                      fontSize: 8,
                                      letterSpacing: 2,
                                      color: Color(0xFF2B1604))),
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: const LinearGradient(
                                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                                    colors: [F.gold, F.amber]),
                                boxShadow: [
                                  BoxShadow(color: FColors.emberAt(0.35), blurRadius: 4, offset: Offset(0, 2)),
                                ],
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
                  ),
                ),
                const SizedBox(width: 5),
                // .es-fire — tu fuego de la semana
                Text('${you.fire}',
                    style: TextStyle(
                        fontFamily: F.fontNum,
                        fontSize: 17,
                        letterSpacing: .5,
                        color: Color(0xFFFFDF9E),
                        shadows: [Shadow(color: FColors.emberAt(0.3), blurRadius: 6)])),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // .es-trono — reinando: TUS elecciones; sin trono: dotación anticipada
          is1
              ? Row(
                  children: [
                    SizedBox(width: 23, height: 15.5, child: Center(child: _crownSvg(app.styleCrown))),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .6,
                              color: F.textMid),
                          children: [
                            const TextSpan(text: 'CORONA '),
                            TextSpan(text: CROWN_LABEL[app.styleCrown], style: const TextStyle(color: F.gold)),
                            const TextSpan(text: ' · BORDE '),
                            TextSpan(text: BORDER_LABEL[app.styleBorder], style: const TextStyle(color: F.gold)),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : const Text.rich(
                  TextSpan(
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .6,
                        color: F.textLow),
                    children: [
                      TextSpan(text: 'EN EL '),
                      TextSpan(text: '#1', style: TextStyle(color: F.gold)),
                      TextSpan(text: ' · TODO ESTO ES TUYO'),
                    ],
                  ),
                ),
          ],
        ),
      );
  }
}

Widget _crownSvg(String k) {
  switch (k) {
    case 'clasica':
      return svg(svgCrownClassic, w: 17, h: 17);
    case 'brasa':
      return svg(svgCrownBrasa, w: 23, h: 15.5);
    case 'imperial':
      return svg(svgCrownImperial, w: 23, h: 15.5);
    default:
      return svg(svgCrownNew, w: 23, h: 15.5);
  }
}

// ── TU TRONO (esTrono): la corona ×4 en parrilla 2×2 + el borde ×3 ──
class _EsTrono extends StatelessWidget {
  final AppState app;
  const _EsTrono(this.app);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          begin: Alignment(0, -1), end: Alignment(0, 1),
          colors: [Color(0x0EFFF4D9), Color(0x04FFF4D9)],
        ),
        border: Border.all(color: const Color(0x29FFD566)),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.28), blurRadius: 26, offset: Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TU TRONO',
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                  color: F.gold)),
          const EsRowLab('CORONA'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _CrownBtn(app: app, k: 'real')),
            const SizedBox(width: 8),
            Expanded(child: _CrownBtn(app: app, k: 'clasica')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _CrownBtn(app: app, k: 'brasa')),
            const SizedBox(width: 8),
            Expanded(child: _CrownBtn(app: app, k: 'imperial')),
          ]),
          const EsRowLab('BORDE'),
          const SizedBox(height: 8),
          // v14.41 · EL CLÁSICO, PRIMERO — orden del Director: «la
          // liga tenga la opción de clásico, el borde del podio,
          // PRIMERO en opción clásico para que no haya lag». El filete
          // de oro abre la fila; la llama, al final ( quien la quiera,
          // la elige a sabiendas ).
          Row(children: [
            Expanded(child: _BorderBtn(app: app, b: 'classic')),
            const SizedBox(width: 8),
            Expanded(child: _BorderBtn(app: app, b: 'electric')),
            const SizedBox(width: 8),
            Expanded(child: _BorderBtn(app: app, b: 'flame')),
          ]),
          // v14.49 · LA CASA LIMPIA DEL ZIP — la preview del trono
          // bajo las opciones NO estaba en el archivo original de la
          // liga: muere (orden del Director). El borde se ve ENTERO
          // en la LIGA, como siempre — y aquí sólo se elige.
        ],
      ),
    );
  }
}

Widget _crownArt(String k) {
  switch (k) {
    case 'clasica':
      return svg(svgCrownClassic, w: 27, h: 27);
    case 'brasa':
      return svg(svgCrownBrasa, w: 46, h: 31);
    case 'imperial':
      return svg(svgCrownImperial, w: 46, h: 31);
    default:
      return svg(svgCrownNew, w: 46, h: 31);
  }
}

class _CrownBtn extends StatelessWidget {
  final AppState app;
  final String k;
  const _CrownBtn({required this.app, required this.k});

  @override
  Widget build(BuildContext context) {
    final on = app.styleCrown == k;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        hapticLight();
        app.setCrown(k);
        app.showToast(kCrownTag[k]!);
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // box-shadow:0 0 17px rgba(255,181,61,.26) — FUERA de la caja, σ=17/2
          if (on)
            Positioned.fill(
                child: GlowOutside(radius: 11, color: FColors.emberAt(0.26), sigma: 8.5)),
          Container(
            // como .es-crown (CSS): sin alto fijo — padding 15/6/11 + art 36 + label
            padding: const EdgeInsets.fromLTRB(6, 15, 6, 11),
            foregroundDecoration: on
                ? const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(11)),
                    border: Border(top: BorderSide(color: Color(0x29FFF4D9))),
                  )
                : null,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: on ? null : const Color(0x09FFD566),
              gradient: on
                  ? LinearGradient(
                      begin: Alignment(-.34, -.94), end: Alignment(.34, .94),
                      colors: [FColors.emberAt(0.17), FColors.goldAt(0.07)])
                  : null,
              border: Border.all(color: on ? FColors.goldAt(0.8) : const Color(0x29FFD566)),
            ),
            child: Stack(
              children: [
                Column(
                  children: [
                    SizedBox(
                      height: 36,
                      child: Center(
                        child: Container(
                          decoration: BoxDecoration(
                            // filter:drop-shadow(0 2px 5px rgba(0,0,0,.55)) — σ=2.5
                            boxShadow: [
                              BoxShadow(color: FColors.scrim(0.55), blurRadius: 2.5, offset: Offset(0, 2))
                            ],
                            borderRadius: BorderRadius.all(Radius.circular(6)),
                          ),
                          child: _crownArt(k),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(CROWN_LABEL[k]!,
                        style: TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                            height: 1.25, // caja de línea como en Chrome (h82)
                            color: on ? F.gold : F.textMid)),
                  ],
                ),
                if (on) const Positioned(top: 7, right: 7, child: EsCheck()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _borderIcon(String b) {
  switch (b) {
    case 'electric':
      return svg(svgBorderElectric, w: 15, h: 15);
    case 'classic':
      return svg(svgBorderClassic, w: 15, h: 15);
    default:
      return svg(svgBorderFlame, w: 15, h: 15);
  }
}

class _BorderBtn extends StatelessWidget {
  final AppState app;
  final String b;
  const _BorderBtn({required this.app, required this.b});

  @override
  Widget build(BuildContext context) {
    final on = app.styleBorder == b;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        hapticLight();
        app.setBorder(b);
        final champ = app.liga.byRank(1);
        app.showToast(champ != null && champ.you
            ? 'TU TRONO · BORDE ${BORDER_LABEL[b]} — ASÍ LO VERÁN LOS DEMÁS'
            : 'BORDE DEL #1 · ${BORDER_LABEL[b]}');
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // box-shadow:0 0 17px rgba(255,181,61,.26) — FUERA de la caja, σ=17/2
          if (on)
            Positioned.fill(
                child: GlowOutside(radius: 11, color: FColors.emberAt(0.26), sigma: 8.5)),
          Container(
            // como .es-border (CSS): sin alto fijo — padding 12/4/10 + icon 17 + label
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
            foregroundDecoration: on
                ? const BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(11)),
                    border: Border(top: BorderSide(color: Color(0x29FFF4D9))),
                  )
                : null,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: on ? null : const Color(0x09FFD566),
              gradient: on
                  ? LinearGradient(
                      begin: Alignment(-.34, -.94), end: Alignment(.34, .94),
                      colors: [FColors.emberAt(0.17), FColors.goldAt(0.07)])
                  : null,
              border: Border.all(color: on ? FColors.goldAt(0.8) : const Color(0x29FFD566)),
            ),
            child: Stack(
              children: [
                Column(
                  children: [
                    SizedBox(
                      height: 17,
                      child: Center(
                        child: ColorFiltered(
                          colorFilter: ColorFilter.mode(on ? F.gold : F.amber, BlendMode.srcIn),
                          child: _borderIcon(b),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(BORDER_LABEL[b]!,
                        style: TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.6,
                            height: 1.25, // caja de línea como en Chrome (h58)
                            color: on ? F.gold : F.textMid)),
                  ],
                ),
                if (on) const Positioned(top: 6, right: 6, child: EsCheck(size: 13, icon: 8)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── EL DUELO (v37.15): el nudo de la cuerda se ELIGE ──
class _EsDuelo extends StatelessWidget {
  final AppState app;
  const _EsDuelo(this.app, {super.key});

  @override
  Widget build(BuildContext context) {
    final rombo = app.styleKnot == 'rombo';
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      // inset 0 1px 0 rgba(255,244,217,.07) — el filo de luz de la carta
      foregroundDecoration: _cardFg(),
      decoration: _cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('EL DUELO',
              style: _headStyle),
          const SizedBox(height: 5),
          const Text.rich(
            TextSpan(
              style: TextStyle(fontFamily: F.fontData, fontSize: 10, height: 1.45, color: F.textMid),
              children: [
                TextSpan(text: 'La gema de siempre · '),
                TextSpan(
                    text: 'o la llama de la casa',
                    style: TextStyle(color: F.textHi, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          // la cuerda viva: el nudo respira al centro, como al empate
          // .es-duel-demo{ margin-top:12; padding:6px 2px 4px }
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 6, 2, 4),
              child: CuerdaDemo(rombo: rombo),
            ),
          ),
          EsSwitch(
            label: 'EL ROMBO DE SIEMPRE',
            on: rombo,
            swKey: const ValueKey('sw-knot'),
            onTap: () => app.toggleKnot(),
          ),
        ],
      ),
    );
  }
}

// ── EL SELLO AZUL: 3 semanas como #1 → para siempre ──
class _EsSello extends StatelessWidget {
  final AppState app;
  const _EsSello(this.app);

  @override
  Widget build(BuildContext context) {
    final you = app.liga.you;
    final won = you.weeksWon;
    final earned = won >= 3;
    final n = won.clamp(0, 3);
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      // inset 0 1px 0 rgba(255,244,217,.07) — el filo de luz de la carta
      foregroundDecoration: _cardFg(),
      decoration: _cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('EL SELLO', style: _headStyle),
              SizedBox(width: 17, height: 17, child: svg(svgVeBig, w: 17, h: 17)),
            ],
          ),
          const SizedBox(height: 5),
          const Text.rich(
            TextSpan(
              style: TextStyle(fontFamily: F.fontData, fontSize: 10, height: 1.45, color: F.textMid),
              children: [
                TextSpan(text: '3 semanas como '),
                TextSpan(text: '#1', style: TextStyle(color: F.textHi, fontWeight: FontWeight.w700)),
                TextSpan(text: ' · '),
                TextSpan(
                    text: 'para siempre',
                    style: TextStyle(color: F.textHi, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          // la pista de 3 (goal gradient) — la fracción, como pidió el dueño
          Padding(
            padding: const EdgeInsets.only(top: 11),
            child: Row(
              children: [
                for (int i = 0; i < 3; i++)
                  Expanded(child: _VeSeg(lit: i <= n, next: i == n)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 9.5,
                    height: 1.5,
                    letterSpacing: .4,
                    color: F.textMid),
                children: earned
                    ? const [
                        TextSpan(
                            text: 'GRABADO PARA SIEMPRE',
                            style: TextStyle(color: F.gold, fontWeight: FontWeight.w700))
                      ]
                    : [
                        TextSpan(
                            text: '$won/3',
                            style: TextStyle(color: F.gold, fontWeight: FontWeight.w700)),
                        const TextSpan(text: ' SEMANAS COMO #1'),
                      ],
              ),
            ),
          ),
          EsSwitch(
            label: 'MOSTRAR EL SELLO',
            on: earned && app.styleTick,
            blue: true,
            locked: !earned,
            onTap: earned ? () => app.toggleTick() : null,
          ),
        ],
      ),
    );
  }
}

/// Segmento de la pista del sello: lit (azul), lit+next (la próxima, pulsando),
/// apagado (slot de la casa).
class _VeSeg extends StatefulWidget {
  final bool lit, next;
  const _VeSeg({required this.lit, required this.next});
  @override
  State<_VeSeg> createState() => _VeSegState();
}

class _VeSegState extends State<_VeSeg> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.lit && !widget.next) {
      return Container(
        height: 5,
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          color: const Color(0x1AFFD566),
          border: Border.all(color: const Color(0x24FFD566)),
        ),
      );
    }
    final seg = Container(
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        color: widget.next ? const Color(0x332196F3) : null,
        gradient: widget.next
            ? null
            : const LinearGradient(colors: [Color(0xFF2196F3), Color(0xFF55B9F8)]),
        border: Border.all(color: const Color(0x992196F3)),
        boxShadow: const [BoxShadow(color: Color(0x732196F3), blurRadius: 4)],
      ),
    );
    if (!widget.next) return seg;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) =>
          Opacity(opacity: .7 + .3 * Curves.easeInOut.transform(_c.value), child: seg),
    );
  }
}

// ── LA MEDALLA DEL DORADO (la llave) ──
class _EsMedalla extends StatelessWidget {
  final AppState app;
  const _EsMedalla(this.app, {super.key});

  @override
  Widget build(BuildContext context) {
    final you = app.liga.you;
    final premium = you.premium;
    final lit = premium && app.styleMedal;
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      // inset 0 1px 0 rgba(255,244,217,.07) — el filo de luz de la carta
      foregroundDecoration: _cardFg(),
      decoration: _cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('LA MEDALLA', style: _headStyle),
              Opacity(opacity: .55, child: svg(svgCoin, w: 26, h: 29.9)),
            ],
          ),
          // la joya grande (coin-big 37×42.6) — encendida o esperándote
          Container(
            height: 44,
            alignment: Alignment.center,
            margin: const EdgeInsets.only(top: 11, bottom: 3),
            child: MedCoin(off: !lit),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 9.5,
                    height: 1.5,
                    letterSpacing: .4,
                    color: F.textMid),
                children: premium
                    ? const [TextSpan(text: 'TÚ DECIDES QUIÉN LA VE')]
                    : const [
                        TextSpan(text: 'Solo la lucen los '),
                        TextSpan(
                            text: 'miembros EL DORADO',
                            style: TextStyle(color: F.textHi, fontWeight: FontWeight.w700)),
                        TextSpan(text: '. '),
                        TextSpan(
                            text: 'La tuya te espera.',
                            style: TextStyle(color: F.textHi, fontWeight: FontWeight.w700)),
                      ],
              ),
            ),
          ),
          if (premium)
            EsSwitch(
              label: 'MOSTRAR LA MEDALLA',
              on: app.styleMedal,
              onTap: () => app.toggleMedal(),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                children: [
                  FireCta(
                    label: 'SER EL DORADO',
                    compact: true,
                    iconAfter: true, // v4.1 · canon: la flecha DESPUÉS del texto
                    icon: ColorFiltered(
                      colorFilter: const ColorFilter.mode(Color(0xFF0B0B0B), BlendMode.srcIn),
                      child: svg(svgArrowRightDark, w: 11, h: 11),
                    ),
                    onTap: () {
                      hapticMedium();
                      app.becomeDorado();
                    },
                  ),
                  // v15.0.0 · LA CAPA PRÓXIMAMENTE — el distintivo bajo
                  // el CTA mientras el umbral duerme (mismo diseño que
                  // LA LLAVE: filo dorado, respiración de la casa).
                  if (EntitlementService.premiumProximamente &&
                      !EntitlementService.instance.canUsePremiumFeatures)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${EntitlementService.proximamenteRibbon} · el oro despierta con los 50.000',
                        style: const TextStyle(
                          fontFamily: F.fontUi,
                          fontSize: 7.4,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.2,
                          color: Color(0xFFB4A88D),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

const _headStyle = TextStyle(
    fontFamily: F.fontData,
    fontSize: 11,
    fontWeight: FontWeight.w900,
    letterSpacing: 3,
    height: 1.27, // caja de línea como en Chrome (h14)
    color: F.gold);

BoxDecoration _cardDeco() => BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(15)),
      gradient: LinearGradient(
        begin: Alignment(0, -1),
        end: Alignment(0, 1),
        colors: [Color(0x0EFFF4D9), Color(0x04FFF4D9)],
      ),
      border: Border.fromBorderSide(BorderSide(color: Color(0x29FFD566))),
      boxShadow: [BoxShadow(color: FColors.scrim(0.28), blurRadius: 13, offset: Offset(0, 10))],
    );

/// El filo interior de luz (box-shadow inset de .es-card).
BoxDecoration _cardFg() => const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(15)),
      border: Border(top: BorderSide(color: Color(0x12FFF4D9))),
    );

/// ═══ LA VISTA ═══
class EstiloView2 extends StatelessWidget {
  const EstiloView2({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 64, 16, 258),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _EsHead(),
          _EsPreview(app),
          _EsTrono(app),
          _EsDuelo(app, key: const ValueKey('es-duelo-card')),
          _EsSello(app),
          _EsMedalla(app, key: const ValueKey('es-medalla-card')),
          // v37.20 · LA FIRMA: tu nombre (24 letras, cuando quieras) +
          // el sello de temporada — vive AL FINAL como el canon manda.
          _EsFirma(app),
        ],
      ),
    );
  }
}


// ═══ LA FIRMA — v37.20 · tu nombre + tu sello de temporada ═══
class _EsFirma extends StatefulWidget {
  final AppState app;
  const _EsFirma(this.app);
  @override
  State<_EsFirma> createState() => _EsFirmaState();
}

class _EsFirmaState extends State<_EsFirma> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final t = _c.text.trim();
    if (t.isEmpty || t.length > 24) return;
    widget.app.renameYou(t);
    widget.app.tcToast('TU NOMBRE YA ARDE: ${t.toUpperCase()}');
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    if (_c.text != (app.youName == 'TÚ' ? '' : app.youName)) {
      _c.text = app.youName == 'TÚ' ? '' : app.youName;
    }
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      foregroundDecoration: _cardFg(),
      decoration: _cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('LA FIRMA', style: _headStyle),
              FirmaSig(firma: app.firmaStyle, size: 17),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Tu estilo de temporada · se forja una vez, se abre con la nueva',
            style: TextStyle(fontFamily: F.fontData, fontSize: 10, height: 1.45, color: F.textMid),
          ),
          const SizedBox(height: 12),
          // es-fname: el nombre + FORJAR (24 letras · cuando quieras)
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: TextField(
                    key: const ValueKey('es-firma-name'),
                    controller: _c,
                    maxLength: 24,
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _save(),
                    style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                        color: F.cream),
                    decoration: InputDecoration(
                      counterText: '',
                      isDense: true,
                      hintText: 'TÚ',
                      hintStyle: TextStyle(color: F.textDim, fontSize: 11, letterSpacing: 1.8),
                      filled: true,
                      fillColor: const Color(0x99140F09),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 11),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                          borderSide: BorderSide(color: FColors.goldAt(0.3))),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9),
                          borderSide: BorderSide(color: FColors.goldAt(0.6))),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              GestureDetector(
                onTap: _save,
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFF9A2F), Color(0xFFE6741A)]),
                    boxShadow: [
                      BoxShadow(color: FColors.flameAt(0.35), blurRadius: 7, offset: Offset(0, 2)),
                    ],
                  ),
                  child: const Text('FORJAR',
                      style: TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.6,
                          color: Color(0xFF241300))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // es-frail: los cinco sellos
          FirmaRail(
            cur: app.firmaStyle,
            unlocked: (k) => firmaUnlocked(k, app.now),
            onPick: (k) {
              if (!firmaUnlocked(k, app.now)) {
                hapticMedium();
                app.tcToast('SE ABRE ${firmaCellLock(k)} — CADA TEMPORADA, UN SELLO NUEVO');
                return;
              }
              if (!app.firmaWindowOpen(app.now)) {
                hapticMedium();
                app.tcToast('TU FIRMA YA ARDE ESTA TEMPORADA · SE ABRE ${firmaNextLabel(app.now)}');
                return;
              }
              hapticLight();
              app.setFirma(k, app.now);
              app.tcToast('LA FIRMA ${firmaDef(k).nm} TE VISTE — ASÍ TE VERÁN');
            },
          ),
          firmaLockLine(app, top: 11),
        ],
      ),
    );
  }
}
