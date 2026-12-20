// ═══ LA FIRMA + LA PRESENTACIÓN · v37.20 — widgets (canon FUEGO-FUENTE) ═══
// «pon pantalla, después de unirte a tribu, de poner tu nombre o algo…
// ASÍ le verán los demás» — LA PRESENTACIÓN nace tras la ceremonia:
// tu fila del tablón EN VIVO, TU NOMBRE (tu llama nace de tu nombre) y
// LA FIRMA de temporada. Sin backdrop-filter (v37.20 lo mata: rápido).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_state.dart';
import '../../core/firma_data.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/model.dart';
import '../../engine/flame.dart';
import '../../engine/rng.dart';
import 'est_widgets.dart';
import '../../../theme/fuego_tokens.dart';

Color _hex(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

// ── .firma-sig — el sello junto al nombre (canon 1321-1326 + CSS 46-48) ──
/// 14px en fila · svg 13px · glow 4px al 55% del tono de la firma.
class FirmaSig extends StatelessWidget {
  final double size;
  final String firma;
  const FirmaSig({super.key, this.size = 14, required this.firma});

  @override
  Widget build(BuildContext context) {
    final f = firmaDef(firma);
    final c = _hex(f.hue);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size * .78,
            height: size * .78,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: c.withValues(alpha: .36), blurRadius: 4)]),
          ),
          svg(kFirmaSigils[firma] ?? kFirmaSigils['casa']!,
              w: size * 13 / 14, h: size * 13 / 14, color: c),
        ],
      ),
    );
  }
}

// ── LA CELDA del carril (.op-cell/.es-fcell — la misma receta) ──
class FirmaCell extends StatelessWidget {
  final String k;
  final bool on;
  final bool unlocked;
  final VoidCallback? onTap;
  const FirmaCell(
      {super.key, required this.k, required this.on, required this.unlocked, this.onTap});

  @override
  Widget build(BuildContext context) {
    final f = firmaDef(k);
    final hue = _hex(f.hue);
    return GestureDetector(
      key: ValueKey('firma-cell-$k'),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: on ? FColors.emberAt(0.12) : FColors.emberAt(0.05),
          border: Border.all(color: on ? hue : FColors.goldAt(0.18), width: 1),
          boxShadow: on
              ? [BoxShadow(color: FColors.emberAt(0.14), blurRadius: 7)]
              : null,
        ),
        child: Opacity(
          opacity: unlocked ? 1 : .5,
          child: Column(
            children: [
              SizedBox(
                  width: 20, height: 20,
                  child: svg(kFirmaSigils[k]!, w: 20, h: 20, color: hue)),
              const SizedBox(height: 6),
              if (unlocked)
                Text(f.nm,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 5.8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .7,
                        height: 1.35,
                        color: on ? F.cream : F.textMid))
              else
                Text('SE ABRE\n${firmaCellLock(k).replaceFirst('EL 1 ', '')}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 5.2,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5,
                        height: 1.5,
                        color: F.textMid)),
              if (on) ...[
                const SizedBox(height: 4),
                const EsCheck(size: 12, icon: 7.5),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// El carril de cinco (gap 6 del canon).
class FirmaRail extends StatelessWidget {
  final String cur;
  final void Function(String k) onPick;
  final bool Function(String k) unlocked;
  const FirmaRail(
      {super.key, required this.cur, required this.onPick, required this.unlocked});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < kFirmaLib.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == kFirmaLib.length - 1 ? 0 : 6),
              child: FirmaCell(
                k: kFirmaLib[i].k,
                on: cur == kFirmaLib[i].k,
                unlocked: unlocked(kFirmaLib[i].k),
                onTap: () => onPick(kFirmaLib[i].k),
              ),
            ),
          ),
      ],
    );
  }
}

/// La línea de verdad bajo el carril (.op-lockline / .es-flock).
Widget firmaLockLine(AppState app, {double top = 8}) {
  final now = app.now;
  final open = app.firmaWindowOpen(now);
  return Padding(
    padding: EdgeInsets.only(top: top),
    child: Text.rich(
      TextSpan(
          style: const TextStyle(
              fontFamily: F.fontData,
              fontSize: 6.4,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
              height: 1.7,
              color: F.textDim),
          children: open
              ? const [
                  TextSpan(text: 'LA VENTANA ESTÁ '),
                  TextSpan(
                      text: 'ABIERTA',
                      style: TextStyle(
                          color: F.amber, fontWeight: FontWeight.w900)),
                  TextSpan(
                      text:
                          ' · TU FIRMA SE FORJA UNA VEZ POR TEMPORADA — SE ABRE CON LA NUEVA'),
                ]
              : [
                  const TextSpan(text: 'FORJADA ESTA TEMPORADA · SE ABRE '),
                  TextSpan(
                      text: firmaNextLabel(now),
                      style: const TextStyle(
                          color: F.amber, fontWeight: FontWeight.w900)),
                  TextSpan(text: ' · QUEDAN ${firmaDaysLeft(now)} DÍAS'),
                ]),
      textAlign: TextAlign.center,
    ),
  );
}

// ═══ LA PRESENTACIÓN — el overlay que nace tras la ceremonia ═══
class PresentaOverlay extends StatefulWidget {
  const PresentaOverlay({super.key});

  @override
  State<PresentaOverlay> createState() => _PresentaOverlayState();
}

class _PresentaOverlayState extends State<PresentaOverlay>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500))
    ..forward();
  }

  late final AnimationController _in;
  final _c = TextEditingController();
  String _draft = '';
  String _firma = 'casa';

  bool _booted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_booted) return;
    _booted = true;
    final app = AppScope.of(context);
    _firma = app.firmaStyle;
    _c.text = app.youName == 'TÚ' ? '' : app.youName;
    _draft = _c.text;
  }

  @override
  void dispose() {
    _c.dispose();
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final you = app.liga.you;
    final fgA = _hex(firmaDef(_firma).hue);
    return AnimatedBuilder(
      animation: _in,
      builder: (context, _) {
        final t = Curves.easeOut.transform(_in.value);
        return Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: Opacity(
              opacity: t,
              child: Container(
                color: const Color(0xE6080604),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 30),
                    child: Container(
                      width: 344,
                      transform: (Matrix4.translationValues(0, 14 * (1 - t), 0)
                            ..scale(.96 + .04 * t)),
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                            begin: Alignment(-.35, -.9),
                            end: Alignment(.3, .95),
                            colors: [Color(0xFF2A2113), Color(0xFF171209)]),
                        border: Border.all(color: fgA.withValues(alpha: .5)),
                        boxShadow: [
                          BoxShadow(
                              color: FColors.scrim(0.7),
                              blurRadius: 35,
                              offset: Offset(0, 24)),
                          BoxShadow(color: FColors.emberAt(0.22), blurRadius: 22),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('LA PRESENTACIÓN',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: F.fontData,
                                  fontSize: 7.6,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.6,
                                  color: fgA)),
                          const SizedBox(height: 5),
                          Text.rich(
                              TextSpan(
                                  text: 'ASÍ TE VERÁN',
                                  style: TextStyle(
                                      fontFamily: F.fontDisplay,
                                      fontSize: 24,
                                      letterSpacing: 2,
                                      height: 1.02,
                                      color: F.cream),
                                  children: [
                                    TextSpan(text: '.', style: TextStyle(color: fgA))
                                  ]),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 13),
                          _Stage(draft: _draft, you: you, firma: _firma),
                          const SizedBox(height: 13),
                          const Text('TU NOMBRE — ASÍ SE LEE EN EL TABLÓN',
                              style: TextStyle(
                                  fontFamily: F.fontData,
                                  fontSize: 7.2,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                  color: F.amber)),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 38,
                                  child: TextField(
                                    key: const ValueKey('presenta-name'),
                                    controller: _c,
                                    maxLength: 24,
                                    textCapitalization: TextCapitalization.characters,
                                    onChanged: (v) {
                                      final up = v.toUpperCase();
                                      if (up != v) {
                                        _c.value = TextEditingValue(
                                            text: up,
                                            selection: TextSelection.collapsed(
                                                offset: up.length));
                                      }
                                      setState(() => _draft = up.trim());
                                    },
                                    style: TextStyle(
                                        fontFamily: F.fontData,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 2,
                                        color: F.cream),
                                    decoration: InputDecoration(
                                      counterText: '',
                                      isDense: true,
                                      hintText: 'TÚ',
                                      hintStyle: TextStyle(
                                          color: F.textDim,
                                          fontSize: 12,
                                          letterSpacing: 2),
                                      filled: true,
                                      fillColor: const Color(0x99140F09),
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                      enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(
                                              color: FColors.goldAt(0.3))),
                                      focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide(
                                              color: FColors.goldAt(0.65))),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              SizedBox(
                                width: 24,
                                child: Text('${24 - _draft.length}',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                        fontFamily: F.fontNum,
                                        fontSize: 10,
                                        color: F.textLow)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text.rich(
                            TextSpan(
                                style: TextStyle(
                                    fontFamily: F.fontData,
                                    fontSize: 6.4,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                    height: 1.7,
                                    color: F.textDim),
                                children: [
                                  TextSpan(text: 'TU LLAMA '),
                                  TextSpan(
                                      text: 'NACE DE TU NOMBRE',
                                      style: TextStyle(
                                          color: F.amber,
                                          fontWeight: FontWeight.w800)),
                                  TextSpan(
                                      text:
                                          ' — CÁMBIALO Y LA VERÁS RENACER · 24 LETRAS · SE CAMBIA CUANDO QUIERAS'),
                                ]),
                          ),
                          const SizedBox(height: 13),
                          const Text('LA FIRMA — TU ESTILO DE TEMPORADA',
                              style: TextStyle(
                                  fontFamily: F.fontData,
                                  fontSize: 7.2,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                  color: F.amber)),
                          const SizedBox(height: 8),
                          FirmaRail(
                            cur: _firma,
                            unlocked: (k) => firmaUnlocked(k, app.now),
                            onPick: (k) {
                              if (!firmaUnlocked(k, app.now)) {
                                HapticFeedback.mediumImpact();
                                app.tcToast(
                                    'SE ABRE ${firmaCellLock(k)} — CADA TEMPORADA, UN SELLO NUEVO');
                                return;
                              }
                              if (!app.firmaWindowOpen(app.now)) {
                                HapticFeedback.mediumImpact();
                                app.tcToast(
                                    'TU FIRMA YA ARDE ESTA TEMPORADA · SE ABRE ${firmaNextLabel(app.now)}');
                                return;
                              }
                              HapticFeedback.selectionClick();
                              setState(() => _firma = k);
                              app.tcToast(
                                  'LA FIRMA ${firmaDef(k).nm} TE VISTE — ASÍ TE VERÁN');
                            },
                          ),
                          firmaLockLine(app),
                          const SizedBox(height: 13),
                          FireCta(
                            key: const ValueKey('presenta-go'),
                            label: 'ASÍ SOY · ENTRAR',
                            onTap: () {
                              HapticFeedback.heavyImpact();
                              app.presentaDone(
                                  _draft.isEmpty ? 'TÚ' : _draft, _firma);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// EL ESCENARIO — .op-stage: tu fila del tablón EN VIVO (la llama nace
/// del nombre; el sub dice tu puesto y tu semana).
class _Stage extends StatelessWidget {
  final String draft;
  final User you;
  final String firma;
  const _Stage({required this.draft, required this.you, required this.firma});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final nm = draft.isEmpty ? 'TÚ' : draft;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 13, 11, 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [FColors.emberAt(0.07), FColors.flameAt(0.02)]),
        border: Border.all(color: FColors.goldAt(0.16)),
      ),
      child: Column(
        children: [
          const Text('TU FILA EN EL TABLÓN — COMO LA VERÁN LOS DEMÁS',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 6.8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                  color: F.textMid)),
          const SizedBox(height: 11),
          Container(
            key: ValueKey('pres-row-$nm'),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                  begin: Alignment(-.6, -.8),
                  end: Alignment(.6, .9),
                  colors: [Color(0xBD362A18), Color(0xC71E180F)]),
              border: Border.all(color: FColors.goldAt(0.22)),
            ),
            child: Row(
              children: [
                Text.rich(TextSpan(
                    text: '# ',
                    style: TextStyle(
                        fontFamily: F.fontNum,
                        fontSize: 9,
                        color: F.textLow,
                        fontWeight: FontWeight.w700),
                    children: [
                      TextSpan(
                          text: '${you.rank}',
                          style: TextStyle(
                              fontFamily: F.fontNum,
                              fontSize: 19,
                              color: F.textLow,
                              letterSpacing: .6))
                    ])),
                const SizedBox(width: 10),
                _PresFlame(name: nm, today: you.today.toDouble()),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(nm,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: F.fontData,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .4,
                                color: F.cream)),
                      ),
                      const SizedBox(width: 5),
                      const _StageChipYou(),
                      const SizedBox(width: 5),
                      FirmaSig(firma: firma),
                    ],
                  ),
                ),
                Text('${you.fire}',
                    style: TextStyle(
                        fontFamily: F.fontNum,
                        fontSize: 21,
                        letterSpacing: .5,
                        color: F.gold)),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Text(
              'EL #${you.rank} DE 30 · TU 1ª SEMANA ARDE CON ${you.fire} FUEGOS',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 7,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: F.textMid)),
        ],
      ),
    );
  }
}

/// chip-you del canon (clon local — evita ciclo con podium.dart).
class _StageChipYou extends StatelessWidget {
  const _StageChipYou();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 14,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4.2),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE9B8), FColors.gold, Color(0xFFE8941F)],
        ),
        border: Border.all(color: const Color(0xCC7A3A0C)),
      ),
      child: const Text('TÚ',
          style: TextStyle(
              fontFamily: F.fontData,
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              color: Color(0xFF241300))),
    );
  }
}

/// La llama del escenario — nace del NOMBRE (seedHash), como el canon
/// (op-av: canvas de fila ×.68).
class _PresFlame extends StatelessWidget {
  final String name;
  final double today;
  const _PresFlame({required this.name, required this.today});

  @override
  Widget build(BuildContext context) {
    final ring = rowRing(today);
    final S = (ring * 3.15).roundToDouble() * 1.14 * .68;
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 46 * .68,
            height: 46 * .68,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                  colors: [Color(0x4DFF9628), Color(0x1AFF781E), Colors.transparent],
                  stops: [0, .46, .70]),
            ),
          ),
          // v4.8 · POSITIONED: el hijo NO posicionado era FORZADO a 40×40
          // (el motor pintaba con coordenadas de S=59 → llama recortada y
          // +14px a la derecha de su sitio). Positioned escapa de las
          // constraints del Stack y el lienzo respira a su talla natural,
          // centrado — como el avatar de fila (rows.dart AvFlame).
          Positioned(
            left: (40 - S) / 2,
            top: (40 - S) / 2,
            width: S,
            height: S,
            child: FlameView(
              spec: FlameSpec(
                ring: ring,
                seed: seedHash(name),
                ev: evoToday(today),
                mini: true,
                scale: 1.14 * .68,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
