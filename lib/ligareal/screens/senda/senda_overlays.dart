// ═══ LA SENDA · LOS OVERLAYS DEL RECLUTA (obKeyOv + obCerOv 1:1) ═══
// LA LLAVE (v37.14 · «haz una pantalla minimalista pero con detalles»):
// el altar abre la hoja, el cerrojo la sella y SEIS palabras venden.
// LA BIENVENIDA — la ceremonia que arde al unirte (obCeremony).
// CSS canon: 019-responsive 1529-1689 (ob-key-*) y 1663-1689 (ob-cer-*).
import '../../../widgets/premium_umbral_panel.dart';
import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/shape_glow.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import '../../../services/entitlement_service.dart';
import 'senda_arma.dart';
import 'senda_crest.dart';
import 'senda_view.dart';

const Color _kCream = Color(0xFFFFF3D9);
const Color _kAmber = Color(0xFFFFB53D);
const Color _kGold = Color(0xFFFFD166);
const Color _kTextMid = Color(0xFFC9C2B4);

/// cubic-bezier(.34,1.56,.64,1) — el muelle de la bienvenida.
const Curve _kSpring = Cubic(.34, 1.56, .64, 1);

// ── los SVG del canon (obKeyOv, sin tocar una coma) ──
const _kSvgPadlock =
    '<svg width="16" height="16" viewBox="0 0 24 24" fill="none"><rect x="5.4" y="10.3" width="13.2" height="9.8" rx="2.5" fill="url(#obKGold)" stroke="#8A5A12" stroke-width="1.1"/><path d="M8.7 10.1V8a3.3 3.3 0 0 1 6.6 0v2.1" stroke="#FFD166" stroke-width="1.9" stroke-linecap="round"/><circle cx="12" cy="14.5" r="1.5" fill="#2B1400"/><path d="M12 15.6v2.4" stroke="#2B1400" stroke-width="1.7" stroke-linecap="round"/><defs><linearGradient id="obKGold" x1="5" y1="10" x2="19" y2="20" gradientUnits="userSpaceOnUse"><stop stop-color="#FFE9B0"/><stop offset=".55" stop-color="#FFC55E"/><stop offset="1" stop-color="#E2921F"/></linearGradient></defs></svg>';
const _kSvgPerkDiamond =
    '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#FFD166" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2.5l7 5.8-7 13.2-7-13.2 7-5.8z"/></svg>';
const _kSvgPerkShield =
    '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#FFD166" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l7 2.6v5.5c0 4.7-3 8.1-7 9.9-4-1.8-7-5.2-7-9.9V5.6z"/><path d="M12 6.1l4.4 1.6v4.1c0 3.1-1.9 5.4-4.4 6.7-2.5-1.3-4.4-3.6-4.4-6.7V7.7z"/></svg>';
const _kSvgPerkMedal =
    '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#FFD166" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="9" r="5.5"/><path d="M12 12.2l1.3 2.3h-2.6z" fill="#FFD166" stroke="none"/><path d="M8.5 21L12 17.5 15.5 21"/></svg>';

// ═══════════════════ LA LLAVE ═══════════════════
class KeyOverlay extends StatefulWidget {
  final SendaDraft draft; // el escudo EN VIVO del recluta
  final String name; // el nombre tecleado (vacío → TU TRIBU)
  final void Function(String) onToast;
  const KeyOverlay(
      {super.key, required this.draft, required this.name, required this.onToast});
  @override
  State<KeyOverlay> createState() => _KeyOverlayState();
}

class _KeyOverlayState extends State<KeyOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _in;
  late final AnimationController _aura = // obKeyAura 3.4s
      AnimationController(
          vsync: this, duration: const Duration(milliseconds: 3400))
        ..repeat(reverse: true);
  late final AnimationController _seal = // obKeySeal 3.4s
      AnimationController(
          vsync: this, duration: const Duration(milliseconds: 3400))
        ..repeat(reverse: true);
  late final AnimationController _ignite = // obKeyIgnite .6s
      AnimationController(
          vsync: this, duration: const Duration(milliseconds: 600))
        ..forward();
  final List<AnimationController> _embers = [];

  String _plan = 'anio'; // EL AÑO nace elegido

  // las 6 brasas del altar (x%, dx, delay s) — el markup del canon
  static const _kEmbers = <(double, double, double)>[
    (16, 16, 0), (30, -12, 1.1), (44, 10, .6),
    (56, -16, 1.9), (69, 13, .3), (83, -9, 1.4),
  ];

  /// v14.50 · LOS RETRASOS DE LAS BRASAS, EN CASA — antes eran
  /// Future.delayed huérfanos: si la senda moría antes de que la
  /// brasa despertara, el Timer seguía VIVO (leak real — y el
  /// «A Timer is still pending» del banco). Hoy cada retraso es un
  /// Timer propio, cancelado al morir.
  final List<Timer> _emberT = [];

  @override
  void initState() {
    super.initState();
    _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))
        ..forward();
    for (final (_, _, d) in _kEmbers) {
      final c = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 1300));
      _embers.add(c);
      if (d == 0) {
        c.repeat();
      } else {
        _emberT.add(Timer(Duration(milliseconds: (d * 1000).round()), () {
          if (mounted) c.repeat();
        }));
      }
    }
  }

  @override
  void dispose() {
    for (final t in _emberT) {
      t.cancel();
    }
    _emberT.clear();
    _in.dispose();
    _aura.dispose();
    _seal.dispose();
    _ignite.dispose();
    for (final c in _embers) {
      c.dispose();
    }
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nm = widget.name.trim().isEmpty ? TRIBE_NAME : widget.name.trim();
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _in,
        builder: (context, _) {
          // la hoja sube · el velo respira
          final t = Curves.easeOut.transform(_in.value);
          return Stack(
            children: [
              // el velo: radial + blur del mundo que queda debajo
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    // v1.4 · sin blur: el velo radial pinta la penumbra
                    opacity: t,
                    child: const CustomPaint(
                        painter: _KeyVeilPainter(), size: Size.infinite),
                  ),
                ),
              ),
              // la hoja premium, anclada al pie
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionalTranslation(
                  translation: Offset(0, 1.03 * (1 - _in.value)),
                  child: _sheet(nm),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sheet(String nm) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 0),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        gradient: LinearGradient(
            begin: Alignment(.0, -1), end: Alignment(.03, 1),
            colors: [Color(0xFC1A150F), Color(0xFC0C0A08)]),
        border: Border(
            top: BorderSide(color: Color(0x80FFD166))),
        boxShadow: [
          BoxShadow(
              color: Color(0xA8000000), blurRadius: 50, offset: Offset(0, -18)),
        ],
      ),
      child: Stack(
        children: [
          // ::before — el filo de luz del canto
          const Positioned(
            top: 0,
            left: 56, right: 56,
            child: _TopLightLine(),
          ),
          // ::after — la forja respira arriba
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 170,
              child: CustomPaint(painter: _TopGlowPainter(), size: Size.infinite),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // el agarre
              const Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: _Grab(),
                ),
              ),
              // EL ALTAR — aura + escudo + base + brasas
              _altar(),
              // EL CERROJO — el sello que calla
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 1, 2, 0),
                child: _Seal(seal: _seal),
              ),
              // el nombre de la tribu
              Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Text(nm,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: F.fontDisplay,
                        fontSize: 16,
                        letterSpacing: 2.6,
                        color: _kCream,
                        shadows: [
                          Shadow(color: Color(0x38FFD166), blurRadius: 18),
                        ])),
              ),
              // el kicker flanqueado
              const Padding(
                padding: EdgeInsets.only(top: 14),
                child: _KeyKicker('CREAR TU TRIBU ES PREMIUM'),
              ),
              // EL DORADO
              const Padding(
                padding: EdgeInsets.only(top: 9),
                child: _DoradoTitle(),
              ),
              // los tres dones (sin una palabra)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _PerkIcon(_kSvgPerkDiamond),
                    SizedBox(width: 13),
                    _PerkIcon(_kSvgPerkShield),
                    SizedBox(width: 13),
                    _PerkIcon(_kSvgPerkMedal),
                  ],
                ),
              ),
              // ── v15.0.0 · LA CAPA PRÓXIMAMENTE ──────────────────
              // Mientras el umbral duerme (orden del Director): sin
              // planes, sin FORJAR, sin demo — la cinta elegante y
              // la salida honrada. El día del lanzamiento esta rama
              // desaparece sola (premiumProximamente = false).
              if (EntitlementService.premiumProximamente &&
                  !EntitlementService.instance.canUsePremiumFeatures) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: _ProximamenteRibbon(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 9, 18, 0),
                  child: Text(
                    EntitlementService.proximamenteLine,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: F.fontUi,
                        fontSize: 8.6,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.1,
                        height: 1.8,
                        color: Color(0xFFB4A88D)),
                  ),
                ),
                const SizedBox(height: 13),
                SizedBox(
                  height: 29,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      AppScope.of(context).closeKey();
                      widget.onToast('TU ESCUDO ESPERA · LA LLAVE, CUANDO LA CASA LA ABRA');
                    },
                    child: const Center(
                      child: Text('SEGUIR GRATIS',
                          style: TextStyle(
                              fontFamily: F.fontUi,
                              fontSize: 7.2,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.8,
                              color: Color(0xFFB4A88D))),
                    ),
                  ),
                ),
                const SizedBox(height: 13),
              ] else ...[
              // los planes
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: Row(
                  children: [
                    Expanded(
                        child: _Plan(
                            on: _plan == 'anio',
                            label: 'EL AÑO',
                            price: '29,99 €',
                            onTap: () => setState(() => _plan = 'anio'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _Plan(
                            on: _plan == 'mes',
                            label: 'EL MES',
                            price: '4,99 €',
                            onTap: () => setState(() => _plan = 'mes'))),
                  ],
                ),
              ),
              // FORJAR AHORA — el DdpButton del launcher
              Padding(
                padding: const EdgeInsets.only(top: 13),
                child: ObCta(
                  label: 'FORJAR AHORA',
                  icon: diamondIcon(),
                  onTap: _forgeNow,
                ),
              ),
              // SEGUIR GRATIS — altura fija 29 (canon: manda el texto,
              // no el tap-target de Material que inflaba el pie ~40px)
              const SizedBox(height: 5),
              SizedBox(
                height: 29,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    AppScope.of(context).closeKey();
                    widget.onToast('TU ESCUDO ESPERA · LA LLAVE, CUANDO QUIERAS');
                  },
                  child: const Center(
                    child: Text('SEGUIR GRATIS',
                        style: TextStyle(
                            fontFamily: F.fontUi,
                            fontSize: 7.2,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                            color: Color(0xFFB4A88D))),
                  ),
                ),
              ),
              // ── v15.17.0 · EL CANJE DEL FUNDADOR ────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 27,
                        child: TextField(
                          controller: _codeCtrl,
                          enabled: !_redeeming,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(
                              fontFamily: F.fontUi,
                              fontSize: 9,
                              letterSpacing: 1.4,
                              color: Color(0xFFF5E9C8)),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding:
                                EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            hintText: 'CÓDIGO DEL DIRECTOR',
                            hintStyle: TextStyle(
                                fontFamily: F.fontUi,
                                fontSize: 7.4,
                                letterSpacing: 1.2,
                                color: Color(0xFF7A7160)),
                            enabledBorder: OutlineInputBorder(
                                borderSide:
                                    BorderSide(color: Color(0x2EFFF4D9))),
                            focusedBorder: OutlineInputBorder(
                                borderSide:
                                    BorderSide(color: Color(0x66FFF4D9)))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _redeemNow,
                      child: Container(
                        height: 27,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            border: Border.all(color: const Color(0x42D9A64A)),
                            borderRadius: BorderRadius.circular(7)),
                        child: Text(
                            _redeeming ? 'CANJEANDO…' : 'CANJEAR',
                            style: const TextStyle(
                                fontFamily: F.fontUi,
                                fontSize: 7.6,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                                color: Color(0xFFE7C97E))),
                      ),
                    ),
                  ],
                ),
              ),
              // PROBARLO EN LA DEMO — 27 con su filo superior
              Padding(
                padding: const EdgeInsets.only(top: 11),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(
                        top: BorderSide(color: Color(0x14FFF4D9))),
                  ),
                  child: SizedBox(
                    height: 27,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _forgeNow,
                      child: const Center(
                        child: Text('PROBARLO EN LA DEMO',
                            style: TextStyle(
                                fontFamily: F.fontUi,
                                fontSize: 7.2,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2,
                                color: Color(0xFFBFB299))),
                      ),
                    ),
                  ),
                ),
              ),
              // el canto del canon baja BAJO el borde (b840): el padding
              // visible que queda es 24−11 = 13
              const SizedBox(height: 13),
              ],
            ],
          ),
          // la × — cierra la hoja
          Positioned(
            top: 12,
            right: 12,
            child: _CloseX(onTap: () => AppScope.of(context).closeKey()),
          ),
        ],
      ),
    );
  }

  // v15.17.0 · EL CANJE DEL FUNDADOR — campo + botón: pro_codes en
  // la BD (fn_pro_redeem). Los amigos del Director entran gratis.
  final TextEditingController _codeCtrl = TextEditingController();
  bool _redeeming = false;

  Future<void> _redeemNow() async {
    if (_redeeming) return;
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      widget.onToast('ESCRIBE EL CÓDIGO · TE LO DIO EL DIRECTOR');
      return;
    }
    setState(() => _redeeming = true);
    final app = AppScope.of(context);
    try {
      final r = await app.sync?.redeemPro(code);
      if (r == null) {
        widget.onToast('SIN RED · LA CASA NO PUEDE CANJER');
      } else if (r.ok) {
        widget.onToast('EL ORO ES TUYO · BIENVENIDO AL CLUB');
        app.closeKey();
      } else if (r.why == 'exhausted') {
        widget.onToast('EL CÓDIGO YA NO TIENE USOS · PIDE OTRO');
      } else if (r.why == 'already') {
        widget.onToast('YA ERES DEL CLUB · EL ORO BRILLA');
        app.closeKey();
      } else if (r.why == 'bad-code') {
        widget.onToast('ESE CÓDIGO NO EXISTE · REVÍSALO');
      } else {
        widget.onToast('EL SERVIDOR DIJO NO · ${r.why.toUpperCase()}');
      }
    } finally {
      if (mounted) setState(() => _redeeming = false);
    }
  }

  void _forgeNow() {
    // #obKeyGo y #obKeyDemo comparten corazón (obKeyDemoGo del canon)
    // v15.0.0 · LA CAPA PRÓXIMAMENTE: mientras el umbral duerme,
    // NINGÚN camino enciende el premium (ni la demo). El botón no
    // existe en la hoja gated — esto es defensa en profundidad.
    if (!EntitlementService.instance.canUsePremiumFeatures) {
      // v16 · r27 (§11): PRÓXIMAMENTE ahora ABRE el panel Premium de
      // los 50 — acción real, no solo tostada.
      mostrarPanelPremium50(context);
      return;
    }
    final app = AppScope.of(context);
    widget.onToast('LA LLAVE ES TUYA · EL DORADO ERES TÚ');
    app.obKeyDemoGo();
  }

  // EL ALTAR del canon: aura que respira + escudo + base de luz + brasas
  Widget _altar() {
    final d = widget.draft;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      child: SizedBox(
        height: 145,
        child: ClipRect(
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // el aura — enciende (ignite) y respira (obKeyAura)
              Positioned.fill(
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_aura, _ignite]),
                    builder: (_, __) {
                      final ig = Curves.easeOutBack.transform(_ignite.value);
                      final breath = _aura.value; // 0↔1
                      final scale =
                          (.55 + .45 * ig) * (.97 + .075 * breath);
                      final op = _ignite.value * (.78 + .22 * breath);
                      return Transform.scale(
                        scale: scale,
                        child: Opacity(
                          opacity: op,
                          child: CustomPaint(
                            size: const Size(196, 196),
                            painter: _AuraPainter(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // las brasas que suben (obRiseC)
              ...[
                for (int i = 0; i < _kEmbers.length; i++)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: _RiseEmber(
                      xPct: _kEmbers[i].$1,
                      dx: _kEmbers[i].$2,
                      ctrl: _embers[i],
                    ),
                  ),
              ],
              // la base de luz fundida
              Positioned(
                bottom: 0,
                child: CustomPaint(
                  size: const Size(158, 24),
                  painter: _BaseGlowPainter(),
                ),
              ),
              // el escudo EN VIVO (112px, como el canon)
              Padding(
                padding: const EdgeInsets.only(bottom: 10, top: 6),
                child: Container(
                  decoration: const BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x80FF8A1F),
                          blurRadius: 34,
                          offset: Offset(0, 14)),
                      BoxShadow(
                          color: Color(0x61000000),
                          blurRadius: 9,
                          offset: Offset(0, 3)),
                    ],
                  ),
                  child: crestSvg(d.sym,
                      s: 112,
                      shape: d.shape,
                      tint: d.tint,
                      div: d.div,
                      filo: d.filo,
                      timbre: d.timbre),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// el velo de la llave: radial 140% 90% at 50% 30%.
class _KeyVeilPainter extends CustomPainter {
  const _KeyVeilPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * .5, size.height * .3);
    final p = Paint()
      ..shader = ui.Gradient.radial(c, size.width * 1.4,
          const [Color(0xB8090704), Color(0xF0040302)], const [0, 1]);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(1, size.height * .9 / (size.width * 1.4));
    canvas.translate(-c.dx, -c.dy);
    canvas.drawRect(Offset.zero & size, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KeyVeilPainter old) => false;
}

class _TopLightLine extends StatelessWidget {
  const _TopLightLine();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.transparent,
            Color(0xD9FFD166),
            Colors.transparent
          ],
        ),
      ),
    );
  }
}

class _TopGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = ui.Gradient.radial(
          Offset(size.width / 2, 0), 150,
          [const Color(0x26FF8A1F), Colors.transparent],
          const [0, .74]);
    canvas.drawOval(Rect.fromCenter(
        center: Offset(size.width / 2, 0), width: 300, height: 170 * 1.24), p);
  }

  @override
  bool shouldRepaint(covariant _TopGlowPainter old) => false;
}

class _Grab extends StatelessWidget {
  const _Grab();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 4,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0x1AFFF4D9),
            Color(0x52FFF4D9),
            Color(0x1AFFF4D9),
          ],
        ),
      ),
    );
  }
}

class _CloseX extends StatefulWidget {
  final VoidCallback onTap;
  const _CloseX({required this.onTap});
  @override
  State<_CloseX> createState() => _CloseXState();
}

class _CloseXState extends State<_CloseX> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          // pre-mezcla opaca (90% sobre el canto de la hoja) — el blur:0
          // del inset ya no sangra por debajo del fondo translúcido
          gradient: const LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF1E1913), Color(0xFF14100C)]),
          border: Border.all(
              color: _down
                  ? const Color(0x8CFFD166)
                  : const Color(0x38FFB53D)),
        ),
        child: Center(
          child: Text('×',
              style: TextStyle(
                  fontFamily: F.fontUi,
                  fontSize: 14,
                  height: 1,
                  color: _down ? _kAmber : _kTextMid)),
        ),
      ),
    );
  }
}

/// v15.0.0 · LA CINTA PRÓXIMAMENTE — el distintivo elegante que
/// viste TODA superficie premium mientras el umbral duerme (orden
/// del Director): filo dorado tenue, fondo casi negro, letra
/// espaciada en oro. Respira con la casa (el mismo aliento del
/// altar, 3.4 s) — discreta, premium, jamás ruidosa.
class _ProximamenteRibbon extends StatefulWidget {
  const _ProximamenteRibbon();
  @override
  State<_ProximamenteRibbon> createState() => _ProximamenteRibbonState();
}

class _ProximamenteRibbonState extends State<_ProximamenteRibbon>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _breathe = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 3400))
    ..repeat(reverse: true);
  }

  late final AnimationController _breathe;

  @override
  void dispose() {
    _breathe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _breathe,
        builder: (_, __) {
          final t = Curves.easeInOut.transform(_breathe.value);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: Color.lerp(
                      const Color(0x2EFFD166), const Color(0x66FFD166), t)!),
              color: Color.lerp(const Color(0x0DFFD166),
                  const Color(0x1AFFD166), t),
            ),
            child: Text(
              EntitlementService.proximamenteRibbon,
              style: TextStyle(
                fontFamily: F.fontUi,
                fontSize: 8.4,
                fontWeight: FontWeight.w900,
                letterSpacing: 3.2,
                color: Color.lerp(
                    const Color(0xFFD9C08A), const Color(0xFFFFD166), t),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _KeyKicker extends StatelessWidget {
  final String text;
  const _KeyKicker(this.text);
  @override
  Widget build(BuildContext context) {
    Widget line(bool left) => Container(
          width: 26,
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: left
                  ? const [Colors.transparent, Color(0x99FFB53D)]
                  : const [Color(0x99FFB53D), Colors.transparent],
            ),
          ),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        line(true),
        const SizedBox(width: 10),
        Text(text,
            style: const TextStyle(
                fontFamily: F.fontUi,
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 3.2,
                color: _kAmber)),
        const SizedBox(width: 10),
        line(false),
      ],
    );
  }
}

/// EL DORADO — el título con el oro fundido y sus tres sombras.
class _DoradoTitle extends StatelessWidget {
  const _DoradoTitle();
  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
        fontFamily: F.fontDisplay,
        fontSize: 38,
        letterSpacing: 3.6,
        height: 1,
        color: Color(0xFFFFE9B0));
    return Stack(
      alignment: Alignment.center,
      children: [
        // la sombra cálida que flota (0 6px 22px)
        Text('EL DORADO',
            style: style.copyWith(
                shadows: const [Shadow(color: Color(0x38FF9628), blurRadius: 22, offset: Offset(0, 6))])),
        // el canto oscuro arriba (0 -1px 1px)
        Transform.translate(
          offset: const Offset(0, -1),
          child: Text('EL DORADO',
              style: style.copyWith(
                  color: const Color(0xCC000000),
                  shadows: const [Shadow(color: Color(0x8C000000), blurRadius: 1)])),
        ),
        // el filo claro abajo (0 1px 0)
        Transform.translate(
          offset: const Offset(0, 1),
          child: const Text('EL DORADO',
              style: TextStyle(
                  fontFamily: F.fontDisplay,
                  fontSize: 38,
                  letterSpacing: 3.6,
                  height: 1,
                  color: Color(0x4DFFE7B2))),
        ),
        // el oro del título
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF7E4), Color(0xFFFFD97A), Color(0xFFF2A33C)],
              stops: [.14, .52, .96]).createShader(r),
          child: const Text('EL DORADO', style: style),
        ),
      ],
    );
  }
}

/// el cerrojo de oro entre dos filos de luz.
class _Seal extends StatelessWidget {
  final AnimationController seal;
  const _Seal({required this.seal});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _SealLine(left: true)),
        const SizedBox(width: 11),
        AnimatedBuilder(
          animation: seal,
          builder: (_, __) {
            final glow = 9 + 13 * seal.value; // 9px ↔ 22px
            final alpha = .16 + .30 * seal.value;
            return Container(
              width: 31,
              height: 31,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [Color(0xFF382C19), Color(0xFF211809)]),
                border: Border.all(
                    color: const Color(0x80FFD166)),
                boxShadow: [
                  const BoxShadow(
                      color: Color(0x38FFE9B8),
                      blurRadius: 0,
                      offset: Offset(0, 1)),
                  BoxShadow(color: Color(0x80000000), blurRadius: 9),
                  BoxShadow(
                      color: Color(0xFFFFB53D)
                          .withValues(alpha: alpha),
                      blurRadius: glow),
                ],
              ),
              child: Center(child: svg(_kSvgPadlock, w: 16, h: 16)),
            );
          },
        ),
        const SizedBox(width: 11),
        const Expanded(child: _SealLine(left: false)),
      ],
    );
  }
}

class _SealLine extends StatelessWidget {
  final bool left;
  const _SealLine({required this.left});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: left
              ? const [Colors.transparent, Color(0x99FFB53D)]
              : const [Color(0x99FFB53D), Colors.transparent],
        ),
      ),
    );
  }
}

class _PerkIcon extends StatelessWidget {
  final String icon;
  const _PerkIcon(this.icon);
  @override
  Widget build(BuildContext context) {
    return Container(
      // pre-mezcla opaca (16%→5% ámbar sobre la hoja #1A150F→#0C0A08):
      // el bg translúcido + sombras blur:0 dejaba un bloque de oro macizo
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF332613), Color(0xFF1C150C)]),
        border: Border.all(color: const Color(0x57FFD166)),
        boxShadow: const [
          // inset 0 1px 0 rgba(255,233,184,.2) · 0 2px 6px — FUERA
          BoxShadow(color: Color(0x59000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 1,
            left: 5,
            right: 5,
            child: IgnorePointer(
              child: Container(height: 1, color: const Color(0x33FFE9B8)),
            ),
          ),
          Center(child: svg(icon, w: 14, h: 14)),
        ],
      ),
    );
  }
}

/// los planes con dignidad IGUAL — el elegido lleva EL REMACHE.
class _Plan extends StatelessWidget {
  final bool on;
  final String label, price;
  final VoidCallback onTap;
  const _Plan(
      {required this.on, required this.label, required this.price, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          // VERDAD CSS→FLUTTER: los box-shadow NUNCA se ven DENTRO de la
          // caja (el bg los tapa) — pero aquí el bg es translúcido y las
          // sombras blur:0 de Flutter pintan un sólido DETRÁS. La casa
          // manda: el fondo se PRE-MEZCLA opaco sobre el canto de la hoja
          // (#1A150F→#0C0A08 al 73%) y los filos interiores viven dentro.
          gradient: on
              ? const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF362813), Color(0xFF1C140C)])
              : const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF1E1B15), Color(0xFF15110D)]),
          border: Border.all(
              color: on
                  ? const Color(0xF2FFD166)
                  : const Color(0x4DFFB53D)),
          boxShadow: on
              ? const [
                  // 0 0 0 2px rgba(255,209,102,.3) + 0 6px 18px — FUERA
                  BoxShadow(color: Color(0x4DFFD166), blurRadius: 0, spreadRadius: 2),
                  BoxShadow(color: Color(0x33FFB53D), blurRadius: 18, offset: Offset(0, 6)),
                ]
              : null,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              children: [
                Text(label,
                    style: TextStyle(
                        fontFamily: F.fontDisplay,
                        fontSize: 13,
                        letterSpacing: 1.8,
                        height: 1,
                        color: on ? _kGold : _kCream)),
                const SizedBox(height: 4),
                // #viewNoTribe .ob-plan i — el precio viste el MONO de la casa
                Text(price,
                    style: const TextStyle(
                        fontFamily: F.fontMono,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                        letterSpacing: .5,
                        height: 1,
                        color: _kAmber)),
              ],
            ),
            // inset 0 1px 0 — el filo interior (DENTRO, sobre el fondo)
            Positioned(
              top: 0,
              left: 6,
              right: 6,
              child: IgnorePointer(
                child: Container(
                  height: 1,
                  color: on ? const Color(0x38FFE9B8) : const Color(0x0FFFF4D9),
                ),
              ),
            ),
            // EL REMACHE con el check grabado
            if (on)
              Positioned(
                top: -7,
                right: 11,
                child: Container(
                  width: 17,
                  height: 17,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: Alignment(-.35, -.3),
                      colors: [Color(0xFFFFE9B0), Color(0xFFFFB53D)],
                      stops: [0, .68],
                    ),
                    boxShadow: [
                      BoxShadow(color: Color(0x73000000), blurRadius: 6, offset: Offset(0, 2)),
                      BoxShadow(color: Color(0x8CFFB53D), blurRadius: 12),
                    ],
                  ),
                  child: const Center(
                      child: CustomPaint(size: Size(4, 7), painter: _CheckPainter())),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════ LA BIENVENIDA ═══════════════════
/// la ceremonia que arde: obCerOv 1:1 (8 brasas · escudo · BIENVENIDO A).
class CerOverlay extends StatefulWidget {
  final SendaDraft draft;
  const CerOverlay({super.key, required this.draft});
  @override
  State<CerOverlay> createState() => _CerOverlayState();
}

class _CerOverlayState extends State<CerOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _in;
  late final AnimationController _pop;
  final List<AnimationController> _embers = [];

  // las 8 brasas del markup (x%, dx, delay s)
  static const _kEmbers = <(double, double, double)>[
    (14, 7, 0), (24, -5, .35), (38, 9, .6), (50, -8, .1),
    (62, 5, .5), (74, -6, .8), (84, 8, .25), (92, -4, .7),
  ];

  /// v14.50 · LOS RETRASOS DE LAS BRASAS, EN CASA — antes eran
  /// Future.delayed huérfanos: si la senda moría antes de que la
  /// brasa despertara, el Timer seguía VIVO (leak real — y el
  /// «A Timer is still pending» del banco). Hoy cada retraso es un
  /// Timer propio, cancelado al morir.
  final List<Timer> _emberT = [];

  @override
  void initState() {
    super.initState();
    _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 400))
        ..forward();
_pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 450))
        ..forward();
    for (final (_, _, d) in _kEmbers) {
      final c = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 1300));
      _embers.add(c);
      if (d == 0) {
        c.repeat();
      } else {
        _emberT.add(Timer(Duration(milliseconds: (d * 1000).round()), () {
          if (mounted) c.repeat();
        }));
      }
    }
  }

  @override
  void dispose() {
    for (final t in _emberT) {
      t.cancel();
    }
    _emberT.clear();
    _in.dispose();
    _pop.dispose();
    for (final c in _embers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = widget.draft;
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _in,
        builder: (context, _) => Opacity(
          // v1.4 · sin blur: el velo ya es al 86% — el filtro no se ve
          opacity: _in.value,
          child: Container(
              color: const Color(0xE1080604),
              child: Center(
                child: AnimatedBuilder(
                  animation: _pop,
                  builder: (context, _) => Transform.scale(
                    scale: .92 + .08 * _kSpring.transform(_pop.value),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(26, 32, 26, 28),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(
                            begin: Alignment(-.35, -1), end: Alignment(.35, 1),
                            colors: [Color(0xFF2A2113), Color(0xFF171209)]),
                        border: Border.all(color: const Color(0x80FFD166)),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0xB3000000),
                              blurRadius: 70,
                              offset: Offset(0, 24)),
                          BoxShadow(color: Color(0x38FFB53D), blurRadius: 44),
                        ],
                      ),
                      // la tarjeta se ajusta a su contenido (como el canon)
                      child: ClipRect(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // las 8 brasas que suben
                            for (int i = 0; i < _kEmbers.length; i++)
                              Positioned.fill(
                                child: _RiseEmber(
                                  xPct: _kEmbers[i].$1,
                                  dx: _kEmbers[i].$2,
                                  ctrl: _embers[i],
                                ),
                              ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // el escudo de la tribu (56px) — drop-shadow de SILUETA (canon), no recuadro
                                ShapeGlow(
                                  color: const Color(0x4DFF8A1F),
                                  sigma: 10,
                                  dy: 8,
                                  child: crestSvg(d.sym,
                                      s: 56,
                                      shape: d.shape,
                                      tint: d.tint,
                                      div: d.div,
                                      filo: d.filo,
                                      timbre: d.timbre),
                                ),
                                const SizedBox(height: 6),
                                const Text('BIENVENIDO A',
                                    style: TextStyle(
                                        fontFamily: F.fontUi,
                                        fontSize: 7.6,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2.4,
                                        color: _kAmber)),
                                const SizedBox(height: 6),
                                Text(app.obCerName,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontFamily: F.fontDisplay,
                                        fontSize: 23,
                                        letterSpacing: 1.8,
                                        height: 1.05,
                                        color: _kCream)),
                                const SizedBox(height: 6),
                                Text(app.obCerSub,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontFamily: F.fontUi,
                                        fontSize: 7.6,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.6,
                                        color: _kTextMid)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
  }
}

/// una brasa que sube (obRiseC 1.3s): translateY(-200) translateX(dx).
class _RiseEmber extends StatelessWidget {
  final double xPct, dx;
  final AnimationController ctrl;
  const _RiseEmber(
      {required this.xPct, required this.dx, required this.ctrl});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, __) {
        final t = ctrl.value;
        final op = t < .15 ? t / .15 : 1 - (t - .15) / .85;
        return Align(
          alignment: Alignment(-1 + 2 * xPct / 100, 1),
          child: Transform.translate(
            offset: Offset(dx * t, -200 * t),
            child: Opacity(
              opacity: op.clamp(0.0, 1.0),
              child: CustomPaint(
                size: const Size(4, 4),
                painter: _EmberDotPainter(),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// el check grabado del remache (border-right/bottom rotado 40°, canon).
class _CheckPainter extends CustomPainter {
  const _CheckPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF4A2A05)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = ui.Path()
      ..moveTo(size.width * .08, size.height * .52)
      ..lineTo(size.width * .45, size.height * .95)
      ..lineTo(size.width * 1.0, size.height * .05);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter old) => false;
}

class _EmberDotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = ui.Gradient.radial(
          Offset(size.width * .35, size.height * .35), size.width * .75,
          const [Color(0xFFFFF3D9), Color(0xFFFFB53D), Color(0x00FF8A1F)],
          const [0, .6, .75]);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2, p);
  }

  @override
  bool shouldRepaint(covariant _EmberDotPainter old) => false;
}

/// el aura del altar (196px, radial rgba(255,181,61,.34)→.13@44%→transparente).
class _AuraPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = ui.Gradient.radial(Offset(size.width / 2, size.height / 2),
          size.width / 2,
          const [Color(0x57FFB53D), Color(0x21FF8A1F), Colors.transparent],
          const [0, .44, .68]);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2, p);
  }

  @override
  bool shouldRepaint(covariant _AuraPainter old) => false;
}

/// la base de luz fundida bajo el escudo.
class _BaseGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
      ..shader = ui.Gradient.radial(
          Offset(size.width / 2, size.height / 2), size.width / 2,
          const [Color(0x66FFD166), Colors.transparent],
          const [0, .7]);
    canvas.drawOval(Offset.zero & size, p);
  }

  @override
  bool shouldRepaint(covariant _BaseGlowPainter old) => false;
}
