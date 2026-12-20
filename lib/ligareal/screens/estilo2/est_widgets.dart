// ═══ TU ESTILO · widgets compartidos (puerto del bloque 018 + v28/v37) ═══
// Fuente: FUEGO-v37.19.html — CSS .es-* (líneas 5207-5430), coinSVG (9078-9135),
// ES_CHECK/VE_BIG (15666-15667), cuerda (018 líneas 56-132), CTA unificado v37 (6661-6683).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../../theme/fuego_tokens.dart';

// ── LA MEDALLA · nivel GRANDE (coin-big: la joyería grabada, 37px+) ──
// Canon 9111-9135: coin-big (el coin-sm de core/svgs.dart sirve para ≤26px).
const _ribL = 'M4.5 .5 L8.1 .5 L10 8.7 L7 8.7 Z';
const _ribR = 'M15.5 .5 L11.9 .5 L10 8.7 L13 8.7 Z';
const _mFlame = 'M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z';
const _mCore = 'M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z';
const _mVena = 'M13.1 4.4C14.7 7.5 16 10.2 16 13.2C16 15.6 14.9 17.3 13.1 18.2';
const _mTrf = 'translate(10 14.9) scale(.52) translate(-12 -13.5)';
const svgCoinBig = '''<svg viewBox="0 0 20 23"><g class="coin-big">
<path d="$_ribL" fill="url(#gRibbon)" stroke="#5E1708" stroke-width=".4" stroke-linejoin="round"/>
<path d="$_ribR" fill="url(#gRibbon)" stroke="#5E1708" stroke-width=".4" stroke-linejoin="round"/>
<path d="M6.2 .9 L8.4 8.2" fill="none" stroke="#FFD166" stroke-width=".34" stroke-linecap="round" opacity=".8"/>
<path d="M13.8 .9 L11.6 8.2" fill="none" stroke="#FFD166" stroke-width=".34" stroke-linecap="round" opacity=".8"/>
<circle cx="10" cy="14.9" r="8.2" fill="#5C2F05"/>
<circle cx="10" cy="14.9" r="7.7" fill="url(#gOro)"/>
<circle cx="10" cy="14.9" r="7.7" fill="none" stroke="rgba(255,250,235,.55)" stroke-width=".38"/>
<circle cx="10" cy="14.9" r="6.5" fill="none" stroke="rgba(122,71,14,.5)" stroke-width=".5"/>
<path d="M3.4 17.6 A7 7 0 0 0 16.6 17.6" fill="none" stroke="rgba(74,38,6,.4)" stroke-width="1.6" stroke-linecap="round"/>
<path d="$_mFlame" fill="#52330B" transform="$_mTrf"/>
<path d="$_mFlame" fill="none" stroke="rgba(255,233,184,.5)" stroke-width=".42" transform="$_mTrf"/>
<circle cx="12" cy="17" r="4.6" fill="url(#gMolten)" opacity=".35" transform="$_mTrf"/>
<path d="$_mVena" fill="none" stroke="#FFE9B8" stroke-width="1.3" stroke-linecap="round" opacity=".95" transform="$_mTrf"/>
<path d="$_mCore" fill="url(#gMolten)" transform="$_mTrf"/>
<circle cx="12" cy="17.5" r=".7" fill="#FFF9E8" transform="$_mTrf"/>
<ellipse cx="6.2" cy="9.4" rx="2.1" ry=".75" fill="#FFFFFF" opacity=".7" transform="rotate(-28 6.2 9.4)"/>
<circle cx="11.2" cy="9.8" r=".5" fill="#FFFFFF"/>
</g></svg>''';

// ── iconos del canon ──
const svgCuFlame =
    '<svg viewBox="0 0 14 18"><path d="M7 1.1C9.6 3.2 12.7 7.2 12.7 11.2C12.7 14.5 10.1 17.1 7 17.1C3.9 17.1 1.3 14.5 1.3 11.2C1.3 7.2 4.4 3.2 7 1.1Z" fill="#FF9A26"/><path d="M7 6.9C8.6 8.7 10 10.6 10 12C10 13.7 8.7 15 7 15C5.3 15 4 13.7 4 12C4 10.6 5.4 8.7 7 6.9Z" fill="#FFDFA6"/></svg>';
const svgArrowRightDark =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"><path d="M4.5 12h15"/><path d="M13.5 5.5l6.5 6.5-6.5 6.5"/></svg>';
const svgBorderFlame =
    '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2c1.2 4-3 5.4-3 9a3 3 0 0 0 6 0c0-2-1-3-1-5 3.2 2 5 5 5 8a7 7 0 0 1-14 0c0-6 5-7.2 7-12z"/></svg>';
const svgBorderElectric =
    '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M13 2L4 14h6l-1 8 9-12h-6l1-8z"/></svg>';
const svgBorderClassic =
    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4"><rect x="4" y="4" width="16" height="16" rx="4"/></svg>';
const svgCtaFlameDark =
    '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="#241300"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="#FFD166"/></svg>';
const svgArrowUpDark =
    '<svg viewBox="0 0 24 24" fill="#241300"><path d="M12 3l8 9h-5v9h-6v-9H4l8-9z"/></svg>';
const svgHollowFlame =
    '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Zm0 21a6.5 6.5 0 0 1-6.5-6.5c0-3.2 2.6-7.3 6.5-11.4 3.9 4.1 6.5 8.2 6.5 11.4A6.5 6.5 0 0 1 12 22.5Z" fill="url(#gAmber)"/></svg>';
const svgVeBig =
    '<svg viewBox="0 0 12 12" fill="none"><path d="M2.1 6.3 4.5 8.7 9.9 3.3" stroke="#FFFFFF" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const svgCheckInk =
    '<svg viewBox="0 0 12 12" fill="none"><path d="M2.1 6.3 4.5 8.7 9.9 3.3" stroke="#241300" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>';

// ── LA MEDALLA: la joya RESPIRA (medGlow 3.4s — v22.2) ──
class MedCoin extends StatefulWidget {
  final double w, h;
  final bool off; // .es-med-coin.off → opacity .3 grayscale(.7) quieta
  const MedCoin({super.key, this.w = 37, this.h = 42.6, this.off = false});
  @override
  State<MedCoin> createState() => _MedCoinState();
}

class _MedCoinState extends State<MedCoin> with SingleTickerProviderStateMixin {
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
    Widget coin = svg(svgCoinBig, w: widget.w, h: widget.h);
    if (widget.off) {
      coin = Opacity(
        opacity: .3,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .3, 0, 0, 0, 0, //
            0, .3, 0, 0, 0, //
            0, 0, .3, 0, 0, //
            0, 0, 0, 1, 0,
          ]),
          child: coin,
        ),
      );
      return SizedBox(width: widget.w, height: widget.h, child: coin);
    }
    // la joya viva: glow 2px → 9px latiendo (σ = blur/2)
    return SizedBox(
      width: widget.w,
      height: widget.h,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          final blur = 1 + 3.5 * t;
          final alpha = .28 + .34 * t;
          return Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: .5), blurRadius: 3, offset: const Offset(0, 2)),
                BoxShadow(color: FColors.gold.withValues(alpha: alpha), blurRadius: blur),
              ],
              borderRadius: BorderRadius.circular(8),
            ),
            child: coin,
          );
        },
      ),
    );
  }
}

// ── LA INSIGNIA junto al nombre (doradoHTML · coin-sm 17×19.6) ──
// doradoBreath 3.4s: scale 1→1.1 rotate 0→-3° y la brasa del glow latiendo.
class MedCoinSmall extends StatefulWidget {
  const MedCoinSmall({super.key});
  @override
  State<MedCoinSmall> createState() => _MedCoinSmallState();
}

class _MedCoinSmallState extends State<MedCoinSmall> with SingleTickerProviderStateMixin {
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
    return SizedBox(
      width: 17,
      height: 19.6,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          return Transform.rotate(
            angle: -.052 * t,
            child: Transform.scale(
              scale: 1 + .1 * t,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    // doradoBreath: 0 0 3px rgba(255,181,61,.5) → 0 0 7px rgba(255,209,102,.85)
                    BoxShadow(
                        color: t < .5
                            ? FColors.emberAt(0.5).withValues(alpha: .5 + .35 * (t * 2))
                            : FColors.goldAt(0.85).withValues(alpha: .85 - .35 * ((t - .5) * 2)),
                        blurRadius: 1.5 + 2 * t),
                  ],
                ),
                child: svg(svgCoin, w: 17, h: 19.6),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── EL SELLO AZUL (tick-ve): la pastilla azul junto al nombre ──
class TickVe extends StatelessWidget {
  final double size;
  const TickVe({super.key, this.size = 13});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-.32, -.44),
          colors: [Color(0xFF7BC8F8), Color(0xFF2196F3), Color(0xFF0C6BCB)],
          stops: [0, .48, 1],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x8C051A38), blurRadius: 1.5, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x6B2196F3), blurRadius: 3.5),
        ],
      ),
      child: Center(child: svg(svgTickVe, w: size * 7.5 / 13, h: size * 7.5 / 13)),
    );
  }
}

// ── EL INTERRUPTOR premium iOS (es-toggle + es-sw) ──
class EsSwitch extends StatelessWidget {
  final String label;
  final bool on; // acento azul (EL SELLO)
  final bool blue; // .locked → opacity .45, sin gesto
  final bool locked;
  final Key? swKey; // key del botón .es-sw (para los tests de flujo)
  final VoidCallback? onTap;
  const EsSwitch({super.key, required this.label, required this.on, this.blue = false, this.locked = false, this.swKey, this.onTap});

  @override
  Widget build(BuildContext context) {
    // v1.4 · «el switch va mal»: el riel de 41×24 se le escapaba al dedo
    // real — ahora TODA la fila decide (canon de ergonomía móvil: 48dp).
    return Opacity(
      opacity: locked ? .45 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: locked
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0x1FFFD566), width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                        color: F.textMid)),
              ),
              _Sw(on: on, blue: blue, onTap: locked ? null : onTap, swKey: swKey),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sw extends StatefulWidget {
  final bool on;
  final bool blue;
  final VoidCallback? onTap;
  final Key? swKey;
  const _Sw({required this.on, required this.blue, this.onTap, this.swKey});

  @override
  State<_Sw> createState() => _SwState();
}

// Canon (.es-sw): riel 41×24 radius 13 · knob 17×17 ABSOLUTO top:3.5
// left:3.5 (CSS top/left:2.5 desde el padding-box, +1 del borde) ·
// ON = translateX(17px) → left 20.5 · :active scale(.96) · off #8A8579 /
// on #FFF6DE.
//
// v1.5 · «está o en un extremo (bien) o está en el medio» — CAUSA RAÍZ
// medida en el árbol de render: el knob viajaba por el FLUJO
// (AnimatedPadding) y la cadena de constraints TIGHT del riel (41×24 +
// borde 1 + padding) le PISABA el width:17 — apagado medía 34×17 y el
// BoxDecoration(shape: circle) pintaba una ELIPSE que llenaba el riel
// («el medio»); encendido era 17×17 (el extremo). El canon lo resuelve
// con position:absolute — aquí igual: Stack + knob Positioned, JAMÁS
// estirado. Y de paso, switch NORMAL de verdad: el knob se ARRASTRA
// con el dedo (pegado en vivo, muelle del canon al soltar).
class _SwState extends State<_Sw> {
  bool _pressed = false;

  /// px extra del arrastre (0..17), vivos bajo el dedo
  double _dx = 0;
  bool _dragging = false;

  static const double _kOff = 3.5; // 2.5 del canon + 1 del borde
  static const double _kOn = 20.5; // 19.5 del canon + 1 del borde
  static const double _kTravel = _kOn - _kOff; // 17px = translateX canon

  bool get _act => widget.onTap != null;

  void _dragStart(DragStartDetails d) {
    if (!_act) return;
    setState(() {
      _dragging = true;
      _pressed = true;
    });
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (!_act) return;
    setState(() => _dx = (_dx + d.delta.dx).clamp(0.0, _kTravel));
  }

  void _dragEnd(DragEndDetails d) {
    if (!_act) return;
    final v = d.primaryVelocity ?? 0;
    // cruzó la mitad del riel, o flick a favor — como un switch de iOS
    final crossed = (!widget.on && (_dx > _kTravel / 2 || v > 220)) ||
        (widget.on && (_dx < _kTravel / 2 || v < -220));
    setState(() {
      _dragging = false;
      _pressed = false;
      _dx = 0;
    });
    if (crossed) {
      HapticFeedback.selectionClick();
      widget.onTap!();
    }
  }

  void _dragCancel() {
    if (!_act) return;
    setState(() {
      _dragging = false;
      _pressed = false;
      _dx = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    const dur = Duration(milliseconds: 280);
    const curve = Cubic(.34, 1.56, .64, 1);
    // bajo el dedo: instantáneo; suelto: el muelle anima DESDE donde quedó
    final left = _dragging
        ? (widget.on ? _kOn - _dx : _kOff + _dx)
        : (widget.on ? _kOn : _kOff);
    return GestureDetector(
      key: widget.swKey,
      onTapDown: _act ? (_) => setState(() => _pressed = true) : null,
      onTapUp: _act ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: _act ? () => setState(() => _pressed = false) : null,
      onTap: !_act
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onHorizontalDragStart: _dragStart,
      onHorizontalDragUpdate: _dragUpdate,
      onHorizontalDragEnd: _dragEnd,
      onHorizontalDragCancel: _dragCancel,
      child: AnimatedScale(
        scale: _pressed ? .96 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: SizedBox(
          width: 41,
          height: 24,
          child: Stack(children: [
            // EL RIEL — sólo la caja 41×24 con su decoración animada.
            // Canon: el riel transiciona con EASE (background/box-shadow/
            // border .28s ease) — el rebote cubic-bezier(.34,1.56,.64,1)
            // es SOLO del knob (transform). Y con curva con overshoot el
            // DecorationTween extrapolaba la sombra a alpha NEGATIVO al
            // invertir a mitad de vuelo (assert de Shadow) — hallado por
            // el test del doble tap.
            AnimatedContainer(
              duration: dur,
              curve: Curves.ease,
              width: 41,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: widget.on
                    ? (widget.blue
                        ? const LinearGradient(
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [Color(0xFF55B9F4), Color(0xFF0C6BCB)])
                        : const LinearGradient(
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [F.gold, F.amberDeep]))
                    : null,
                color: widget.on ? null : const Color(0x1AFFD566),
                border: Border.all(
                    color: widget.on
                        ? (widget.blue ? const Color(0xCC55B9F4) : FColors.goldAt(0.8))
                        : const Color(0x38FFD566)),
                boxShadow: widget.on
                    ? [BoxShadow(color: widget.blue ? const Color(0x802196F3) : FColors.emberAt(0.5), blurRadius: 6.5)]
                    : null,
              ),
            ),
            // EL KNOB — absoluto como el canon (position:absolute):
            // JAMÁS recibe constraints tight → siempre 17×17 círculo,
            // siempre en un extremo. Arrastre: Duration.zero pegado al
            // dedo; al soltar anima desde donde quedó el muelle.
            AnimatedPositioned(
              key: const ValueKey('es-knob-pos'),
              duration: _dragging ? Duration.zero : dur,
              curve: curve,
              left: left,
              top: 3.5,
              child: Container(
                key: const ValueKey('es-knob'),
                width: 17,
                height: 17,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.on ? const Color(0xFFFFF6DE) : const Color(0xFF8A8579),
                  boxShadow: [BoxShadow(color: FColors.scrim(0.5), blurRadius: 1.5, offset: Offset(0, 1))],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── EL CHECK de la elección (es-check) ──
class EsCheck extends StatelessWidget {
  final double size, icon;
  const EsCheck({super.key, this.size = 15, this.icon = 9});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFFFFE9B8), F.amber],
        ),
        boxShadow: [BoxShadow(color: FColors.emberAt(0.7), blurRadius: 4.5)],
      ),
      child: Center(child: svg(svgCheckInk, w: icon, h: icon)),
    );
  }
}

// ── EL ROW-LABEL de TU TRONO (es-rowlab + hairline) ──
class EsRowLab extends StatelessWidget {
  final String text;
  const EsRowLab(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Row(
        children: [
          Text(text,
              style: const TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.6,
                  height: 1.2, // caja de línea como en Chrome (h9)
                  color: F.textLow)),
          const SizedBox(width: 9),
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.only(left: 2, bottom: 2),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x40FFD566), Colors.transparent],
                  stops: [0, .72],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── EL CTA UNIFICADO v37 (6661-6683): vertical #FF9A2F→#E6741A, radio 2 ──
// los de cuerpo entero: 52 de mínimo · Sora 600 11px 3.5ls · tinta #0B0B0B.
// compactos (tc-sh/es-med): 10px 2.6ls.
class FireCta extends StatelessWidget {
  final String label;
  final Widget? icon;
  final VoidCallback onTap;
  final bool compact;
  final bool hug; // width:auto (ACTIVAR EL ESCUDO)
  final bool iconAfter; // v4.1 · canon: SER EL DORADO lleva la flecha DESPUÉS del texto
  const FireCta({super.key, required this.label, required this.onTap, this.icon, this.compact = false, this.hug = false, this.iconAfter = false});

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      constraints: BoxConstraints(minHeight: compact ? 0 : 52),
      padding: compact
          ? const EdgeInsets.symmetric(vertical: 9.5, horizontal: 14)
          : hug
              ? const EdgeInsets.symmetric(vertical: 10, horizontal: 18)
              : const EdgeInsets.all(15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(2)),
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFFFF9A2F), Color(0xFFE6741A)],
        ),
        boxShadow: [
          // el triple glow del canon (16/36/-12 · 6/16/-6 · 0/60/-20) — σ = blur/2
          BoxShadow(color: FColors.flameAt(0.5), blurRadius: 18, offset: Offset(0, 16), spreadRadius: -12),
          BoxShadow(color: Color(0x76E0421B), blurRadius: 8, offset: Offset(0, 6), spreadRadius: -6),
          BoxShadow(color: FColors.flameAt(0.5), blurRadius: 30, offset: Offset(0, 0), spreadRadius: -20),
        ],
      ),
      child: Row(
        mainAxisSize: hug ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null && !iconAfter) ...[icon!, const SizedBox(width: 9)],
          Text(label,
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontWeight: FontWeight.w600,
                  fontSize: compact ? 10 : 11,
                  letterSpacing: compact ? 2.6 : 3.5,
                  color: const Color(0xFF0B0B0B))),
          if (icon != null && iconAfter) ...[const SizedBox(width: 9), icon!],
        ],
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: hug ? content : SizedBox(width: double.infinity, child: content),
    );
  }
}

// ── LA CUERDA viva del preview (es-duel-demo · estado empate) ──
// El nudo centrado respira (cuTie 2.4s): LA BRASA (llama 14×18, cuBeat desde
// su base 86%) o EL ROMBO (gema 13×13 girada 45°, cuTieR).
class CuerdaDemo extends StatefulWidget {
  final bool rombo;
  const CuerdaDemo({super.key, required this.rombo});
  @override
  State<CuerdaDemo> createState() => _CuerdaDemoState();
}

class _CuerdaDemoState extends State<CuerdaDemo> with SingleTickerProviderStateMixin {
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
    // v1.4 · LA CUERDA DE VERDAD (bug: sin ancho el riel colapsaba a
    // una píldora de 14px): 20 de caja — el riel de 12 al centro y las
    // rayas asomando 4 arriba y 4 abajo (canon .cu-mid top:-4 bottom:-4).
    return SizedBox(
      height: 20,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // el riel: TODO el ancho de la carta (cuerda 2642)
          Positioned(
            top: 4,
            left: 0,
            right: 0,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFF131318),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: FColors.mist(0.04)),
              ),
            ),
          ),
          // cu-mid: la costilla central rayada (4px tinta / 4px aire, 20px)
          SizedBox(
            width: 1,
            height: 20,
            child: CustomPaint(painter: _MidDashPainter(), size: const Size(1, 20)),
          ),
          // cu-knot.tie: el nudo centrado, respirando (canon 2660-2691)
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final tie = Curves.easeInOut.transform(_c.value);
              if (widget.rombo) {
                // .knot-rombo .cu-knot.tie — cuTieR: la gema respira en
                // marfil: opacity .55→1 y glow 8→22px rgba(255,244,217,.45→.95)
                // v1.8 · LA GEMA CENTRADA (encargo: «el rombo no está en el
                // medio, está desplazado a la izquierda»): sin
                // transformAlignment, Container.transform rota sobre la
                // ESQUINA superior-izquierda (Transform sin alignment usa
                // el origen del lienzo, no el centro) → la gema viajaba
                // -6.5px en x tras el giro de 45°. El canon gira la caja
                // SOBRE SU CENTRO (CSS transform: rotate() origina en el
                // centro por defecto).
                final glow = 8 + 14 * tie;
                return Opacity(
                  opacity: .55 + .45 * tie,
                  child: Container(
                    width: 13,
                    height: 13,
                    transform: Matrix4.rotationZ(.785398), // 45°
                    transformAlignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3D9),
                      // canon knot-rombo: border 2px #FFB53D — el filo
                      border: Border.all(color: FColors.ember, width: 2),
                      boxShadow: [
                        BoxShadow(
                            color: const Color(0xFFFFF4D9).withValues(alpha: .45 + .5 * tie),
                            blurRadius: glow)
                      ],
                    ),
                  ),
                );
              }
              // LA BRASA — canon EXACTO (2660-2691): el nudo .tie RESPIRA
              // en opacidad (.6↔1 · cuTie 2.4s ease-in-out) y la llama
              // LATE desde su base (cuBeat 1.6s: scale 1↔1.07, origin
              // 50% 86%), con su drop-shadow NARANJA constante
              // (0 0 7px rgba(255,150,50,.8)). La v4.1 la dejó «a tope y
              // plana» — el dueño vio la diferencia: ES el html.
              final tieT = .5 - .5 * math.cos(_c.value * 2 * math.pi);
              final beatPhase = (_c.value * 1.5) % 1.0;
              final beat = .5 - .5 * math.cos(beatPhase * 2 * math.pi);
              return Opacity(
                opacity: .6 + .4 * tieT,
                child: Container(
                  width: 14,
                  height: 18,
                  transformAlignment: const Alignment(0, .72), // origin 50% 86%
                  transform: Matrix4.diagonal3Values(1 + .07 * beat, 1 + .07 * beat, 1),
                  decoration: const BoxDecoration(
                    boxShadow: [BoxShadow(color: Color(0xCCFF9632), blurRadius: 7)],
                  ),
                  child: svg(svgCuFlame, w: 14, h: 18),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MidDashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x59EDEDEE);
    for (double y = 0; y < size.height; y += 8) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 4), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ── helpers ──
void hapticLight() => HapticFeedback.selectionClick();
void hapticMedium() => HapticFeedback.mediumImpact();

/// El glow de CSS `box-shadow`: sólo pinta FUERA de la caja (clip evenOdd
/// del hueco), con σ = blur/2 (Canvas2D shadowBlur ≈ 2σ).
class GlowOutside extends StatelessWidget {
  final double radius;
  final Color color;
  final double sigma; // CSS blur / 2
  final double offsetDy;
  const GlowOutside({super.key, required this.radius, required this.color, required this.sigma, this.offsetDy = 0});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GlowOutsidePainter(radius, color, sigma, offsetDy));
  }
}

class _GlowOutsidePainter extends CustomPainter {
  final double r;
  final Color c;
  final double s;
  final double dy;
  _GlowOutsidePainter(this.r, this.c, this.s, this.dy);

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(
        Offset(0, dy) & Size(size.width, size.height), Radius.circular(r));
    // clip: todo MENOS la caja (como CSS, que nunca pinta dentro)
    final outside = Path()
      ..addRect(Offset(-200, -200) & Size(size.width + 400, size.height + 400))
      ..addRRect(box)
      ..fillType = PathFillType.evenOdd;
    canvas.save();
    canvas.clipPath(outside);
    final p = Paint()
      ..color = c
      ..maskFilter = s > 0 ? MaskFilter.blur(BlurStyle.normal, s) : null;
    canvas.drawRRect(box, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlowOutsidePainter old) => old.c != c || old.s != s || old.r != r;
}
