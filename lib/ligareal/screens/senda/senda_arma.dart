// ═══ LA SENDA · LA ARMERÍA (scrArma 1:1) ═══
// El escudo de tu tribu en 6 dimensiones (v37.5: la armería que no
// corta): EL ALTAR con el escudo en vivo · el nombre · 6 carriles ·
// TU FONDO · LA PUERTA DE ENTRADA · FORJAR (con candado EL DORADO).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/shape_glow.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import 'senda_crest.dart';
import 'senda_view.dart';
import '../../../theme/fuego_tokens.dart';

const Color _kCream = Color(0xFFFFF3D9);
const Color _kAmber = FColors.ember;
const Color _kGold = FColors.gold;
const Color _kTextMid = Color(0xFFC9C2B4);
const Color _kTextLow = Color(0xFF8A8579);
const Color _kTextDim = Color(0xFF6E695C);

typedef SendaDraft = ({
  String shape,
  String sym,
  String? tint,
  String? div,
  String? filo,
  String? timbre,
});

class SendaArma extends StatefulWidget {
  final String shape, sym;
  final String? tint, div, filo, timbre;
  final TextEditingController nameCtrl;
  final void Function(String) onToast;
  final void Function(String, String, String?, String?, String?, String?)
      onDraft;
  const SendaArma(
      {super.key,
      required this.shape,
      required this.sym,
      required this.tint,
      required this.div,
      required this.filo,
      required this.timbre,
      required this.nameCtrl,
      required this.onToast,
      required this.onDraft});
  @override
  State<SendaArma> createState() => _SendaArmaState();
}

class _CellItem {
  final String k, nm;
  const _CellItem(this.k, this.nm);
}

class _SendaArmaState extends State<SendaArma> {
  final _scroll = ScrollController();
  bool _hintOn = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_hintOn && _scroll.position.pixels > 26) {
        setState(() => _hintOn = false);
      } else if (!_hintOn && _scroll.position.pixels <= 26) {
        setState(() => _hintOn = true);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _crestFor(String? shapeOverride, String? symOverride,
      String? tintOverride, String? divOverride, String? filoOverride,
      String? timbreOverride, double s) {
    return crestSvg(
      symOverride ?? widget.sym,
      s: s,
      shape: shapeOverride ?? widget.shape,
      tint: tintOverride ?? widget.tint,
      div: divOverride ?? widget.div,
      filo: filoOverride ?? widget.filo,
      timbre: timbreOverride ?? widget.timbre,
    );
  }

  void _pick(
      {String? shape, String? sym, String? tint, String? div, String? filo, String? timbre}) {
    widget.onDraft(
      shape ?? widget.shape,
      sym ?? widget.sym,
      tint != null ? (tint == 'casa' ? null : tint) : widget.tint,
      div != null ? (div == 'liso' ? null : div) : widget.div,
      filo != null ? (filo == 'casa' ? null : filo) : widget.filo,
      timbre != null ? (timbre == 'nada' ? null : timbre) : widget.timbre,
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Stack(
      children: [
        // arm-scr — el pergamino
        Positioned.fill(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // arm-head
                const ObKick('LA ARMERÍA · 6 DIMENSIONES'),
                const SizedBox(height: 5),
                const Text('VISTE A TU TRIBU',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: F.fontDisplay,
                        fontSize: 27,
                        letterSpacing: 2.4,
                        height: 1.02,
                        color: _kCream)),
                const SizedBox(height: 6),
                const Text('2.177.280 ESCUDOS POSIBLES',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: F.fontMono,
                        fontSize: 7,
                        fontWeight: FontWeight.w500,
                        letterSpacing: .5,
                        height: 1.8,
                        color: _kGold)),
                // arm-hint — se apaga al deslizar (v37.4)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: _hintOn ? .9 : 0,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 7, bottom: 2),
                    child: Transform.translate(
                      offset: Offset(0, _hintOn ? 0 : -4),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _HintLine(),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Text('DESLIZA — SEIS DIMENSIONES TE VISTEN',
                                style: TextStyle(
                                    fontFamily: F.fontData,
                                    fontSize: 6.6,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2,
                                    color: _kAmber)),
                          ),
                          _HintLine(mirror: true),
                        ],
                      ),
                    ),
                  ),
                ),
                // EL ALTAR
                const SizedBox(height: 8),
                _altar(),
                // el nombre
                const SizedBox(height: 6),
                _nameInput(),
                // los 6 carriles
                _section(
                  'LA FORMA',
                  [
                    for (final e in SHIELD_SHAPES.entries)
                      _CellItem(e.key, e.value.nm),
                  ],
                  widget.shape,
                  (k) => _pick(shape: k),
                  (k) => _crestFor(k, null, null, null, null, null, 30),
                ),
                _section(
                  'EL SÍMBOLO',
                  [
                    for (final k in CREST_LIB.keys)
                      _CellItem(k, CREST_NAMES[k] ?? k),
                  ],
                  widget.sym,
                  (k) => _pick(sym: k),
                  (k) => _crestFor(null, k, null, null, null, null, 30),
                ),
                _section(
                  'EL ESMALTE DEL CAMPO',
                  [
                    const _CellItem('casa', 'LA CASA'),
                    for (final e in SHIELD_TINTS.entries)
                      _CellItem(e.key, e.value.nm),
                  ],
                  widget.tint ?? 'casa',
                  (k) => _pick(tint: k),
                  (k) => _crestFor(
                      null, null, k == 'casa' ? 'casa' : k, null, null, null, 26),
                ),
                _section(
                  'EL CAMPO — LA PARTICIÓN',
                  [for (final e in SHIELD_FIELDS.entries) _CellItem(e.key, e.value.nm)],
                  widget.div ?? 'liso',
                  (k) => _pick(div: k),
                  (k) => _crestFor(
                      null, null, null, k == 'liso' ? 'liso' : k, null, null, 26),
                ),
                _section(
                  'EL FILO — EL METAL DEL BORDE',
                  [for (final e in SHIELD_EDGES.entries) _CellItem(e.key, e.value.nm)],
                  widget.filo ?? 'casa',
                  (k) => _pick(filo: k),
                  (k) => _crestFor(
                      null, null, null, null, k == 'casa' ? 'casa' : k, null, 26),
                ),
                _section(
                  'EL TIMBRE — LO QUE LO CORONA',
                  [for (final e in SHIELD_CRESTS.entries) _CellItem(e.key, e.value.nm)],
                  widget.timbre ?? 'nada',
                  (k) => _pick(timbre: k),
                  (k) => _crestFor(
                      null, null, null, null, null, k == 'nada' ? 'nada' : k, 26),
                ),
                // TU FONDO
                const SizedBox(height: 15),
                _secHeader('TU FONDO — UNA IMAGEN PROPIA', null),
                const SizedBox(height: 7),
                Pressable(
                  onTap: () => widget.onToast('EN LA APP REAL, TU GALERÍA'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: const Color(0x0AFFF4D9).withValues(alpha: .04),
                      border: Border.all(
                          color: FColors.emberAt(0.2).withValues(alpha: .2)),
                    ),
                    child: const Center(
                      child: Text('ELEGIR IMAGEN',
                          style: TextStyle(
                              fontFamily: F.fontUi,
                              fontSize: 7.2,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.3,
                              color: _kTextMid)),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                const _ArmNote('SE RECORTA A LA FORMA · VIVE EN TU DISPOSITIVO', withIcon: false),
                // LA PUERTA DE ENTRADA
                const SizedBox(height: 15),
                _secHeader('LA PUERTA DE ENTRADA', null),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                        child: _doorOpt(
                            app, 'publica', 'LA PUERTA ABIERTA', 'PÚBLICA',
                            'ENTRA QUIEN ARDA COMO TÚ · SIN LLAVE')),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _doorOpt(
                            app, 'privada', 'LA PUERTA CON LLAVE', 'PRIVADA',
                            'SÓLO ENTRA QUIEN TÚ INVITES · CON CÓDIGO')),
                  ],
                ),
                const SizedBox(height: 9),
                const _ArmNote(
                    'REFORJABLE SIEMPRE EN LA HERRERÍA · UN CAMBIO POR SEMANA — TODO LO QUE VES, SIEMPRE',
                    withIcon: true),
              ],
            ),
          ),
        ),
        // #scrArma::after — el fundido del fondo (76px del canon)
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 76,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [
                    Color(0x000B0B0B),
                    Color(0x9E0B0B0B),
                    Color(0xF70B0B0B),
                  ],
                  stops: [0, .38, 1],
                ),
              ),
            ),
          ),
        ),
        // arm-forgebar — sticky bottom:6 + padding-bottom:120 del canon
        Positioned(
          left: 20,
          right: 20,
          bottom: 126,
          child: _forgeBar(app),
        ),
      ],
    );
  }

  // ── EL ALTAR ──
  Widget _altar() {
    final draftKey = '${widget.shape}|${widget.sym}|${widget.tint}|${widget.div}|${widget.filo}|${widget.timbre}';
    return SizedBox(
      height: 172,
      child: Center(
        child: SizedBox(
          width: 324,
          height: 172,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // el resplandor que respira
              Positioned(
                top: 172 * .54 - 75,
                child: const _AltarGlow(),
              ),
              // el pedestal
              Positioned(
                bottom: 6,
                child: Container(
                  width: 158,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [FColors.scrim(0.6), Colors.transparent],
                      stops: [0, .7],
                    ),
                  ),
                ),
              ),
              // el escudo — se re-forja al instante
              TweenAnimationBuilder<double>(
                key: ValueKey(draftKey),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 340),
                curve: const Cubic(.34, 1.56, .64, 1),
                builder: (_, v, child) => Transform.scale(
                  scale: v < .6 ? .94 + .105 * (v / .6) : 1.045 - .045 * ((v - .6) / .4),
                  child: child,
                ),
                child: ShapeGlow(
                  color: FColors.flameAt(0.3),
                  sigma: 14,
                  dy: 10,
                  child: ShapeGlow(
                    color: FColors.scrim(0.7),
                    sigma: 4.5,
                    dy: 3,
                    child: _crestFor(null, null, null, null, null, null, 96),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameInput() {
    final text = widget.nameCtrl.text;
    return Stack(
      alignment: Alignment.centerRight,
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: const Color(0xA618140F).withValues(alpha: .65),
            border:
                Border.all(color: FColors.emberAt(0.3).withValues(alpha: .3)),
          ),
          child: Center(
            child: TextField(
              controller: widget.nameCtrl,
              maxLength: 24,
              textCapitalization: TextCapitalization.characters,
              textAlign: TextAlign.center,
              onChanged: (v) {
                final up = v.toUpperCase();
                if (up != v) {
                  widget.nameCtrl.value = TextEditingValue(
                      text: up,
                      selection: TextSelection.collapsed(offset: up.length));
                }
                setState(() {});
              },
              style: const TextStyle(
                  fontFamily: F.fontDisplay,
                  fontSize: 16.5,
                  letterSpacing: 2.2,
                  color: _kCream),
              decoration: InputDecoration(
                counterText: '',
                border: InputBorder.none,
                isDense: true,
                hintText: 'EL NOMBRE DE TU TRIBU',
                hintStyle: TextStyle(
                    fontFamily: F.fontDisplay,
                    fontSize: 12.5,
                    letterSpacing: 2.4,
                    color: FColors.emberAt(0.32)),
              ),
            ),
          ),
        ),
        if (text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 11),
            child: Text('${24 - text.length}',
                style: const TextStyle(
                    fontFamily: F.fontNum,
                    fontSize: 9,
                    color: _kTextDim)),
          ),
      ],
    );
  }

  // ── los carriles ──
  Widget _section(String title, List<_CellItem> items, String cur,
      ValueChanged<String> onPick, Widget Function(String k) paint) {
    final pos = items.indexWhere((it) => it.k == cur) + 1;
    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _secHeader(title, '$pos/${items.length}'),
          const SizedBox(height: 7),
          ArmRail(items: items, cur: cur, onPick: onPick, paint: paint),
        ],
      ),
    );
  }

  Widget _secHeader(String title, String? cnt) {
    return Row(
      children: [
        Text(title,
            style: const TextStyle(
                fontFamily: F.fontData,
                fontSize: 6.9,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: _kCream)),
        if (cnt != null) ...[
          const SizedBox(width: 8),
          Text(cnt,
              style: const TextStyle(
                  fontFamily: F.fontNum,
                  fontSize: 8.5,
                  letterSpacing: 1,
                  color: _kTextDim)),
        ],
        const SizedBox(width: 8),
        const Expanded(child: _SecLine()),
      ],
    );
  }

  Widget _doorOpt(AppState app, String key, String title, String tag,
      String desc) {
    final on = (app.tpPrivacy == 'privada' ? 'privada' : 'publica') == key;
    return Pressable(
      onTap: () {
        app.tpSetPrivacy(key);
        widget.onToast(key == 'privada'
            ? 'LA PUERTA SE CIERRA CON LLAVE'
            : 'LA PUERTA SE ABRE A QUIEN ARDA');
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: const Cubic(.34, 1.56, .64, 1),
        padding: const EdgeInsets.fromLTRB(6, 11, 6, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          // pre-mezcla opaca (off 3.5% crema · on 10% ámbar sobre #0C0B09):
          // el anillo spread 1.5 ya no sanga por dentro del fondo translúcido
          gradient: on
              ? const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF241C10), Color(0xFF181208)])
              : const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF151310), Color(0xFF100E0B)]),
          border: Border.all(
              color: on
                  ? FColors.goldAt(0.8).withValues(alpha: .8)
                  : FColors.emberAt(0.2).withValues(alpha: .2)),
          boxShadow: on
              ? [
                  BoxShadow(
                      color: FColors.goldAt(0.25).withValues(alpha: .25),
                      blurRadius: 0,
                      spreadRadius: 1.5),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(title,
                style: TextStyle(
                    fontFamily: F.fontDisplay,
                    fontSize: 12,
                    letterSpacing: 1.4,
                    height: 1,
                    color: on ? _kGold : _kTextMid)),
            const SizedBox(height: 3),
            Text(tag,
                style: TextStyle(
                    fontFamily: F.fontUi,
                    fontSize: 5.6,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                    color: on ? _kAmber : _kTextDim)),
            const SizedBox(height: 3),
            Text(desc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: F.fontUi,
                    fontSize: 6.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                    height: 1.5,
                    color: _kTextLow)),
          ],
        ),
      ),
    );
  }

  Widget _forgeBar(AppState app) {
    return Container(
      padding: const EdgeInsets.fromLTRB(2, 22, 2, 4),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [
            Color(0x000B0B0B),
            Color(0xE00B0B0B),
            Color(0xF70B0B0B),
          ],
          stops: [0, .36, 1],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ObCta(
            label: 'FORJAR LA TRIBU',
            icon: diamondIcon(),
            onTap: () => _forgeGo(app),
          ),
          const SizedBox(height: 9),
          const Text.rich(
            TextSpan(
              text: 'FORJAR PIDE ',
              children: [
                TextSpan(
                    text: 'EL DORADO',
                    style: TextStyle(color: _kAmber)),
                TextSpan(text: ' · '),
                TextSpan(
                    // v17.6.0 · LA VOZ DE LOS 50.000 (orden del Director,
                    // sólo esta línea): el premium se activa cuando la
                    // casa llegue a los 50.000 — persuasivo, sin fechas
                    // que romper, sin cambiar nada más de la pantalla.
                    text: 'EL PREMIUM DESPIERTA CON LOS 50.000 · '
                        'TU ESCUDO SE GUARDA GRATIS',
                    style: TextStyle(color: _kAmber)),
              ],
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: F.fontUi,
                fontSize: 6.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                height: 1.8,
                color: _kTextMid),
          ),
        ],
      ),
    );
  }

  /// armForgeGo del canon: el espectro no re-funda · sin premium, LA LLAVE.
  void _forgeGo(AppState app) {
    final nm = widget.nameCtrl.text.trim().toUpperCase();
    if (nm.isNotEmpty) app.tpApplyRename(nm);
    if (app.ntJoined) {
      app.tcToast('TU TRIBU YA ARDE · LO QUE VISTE ERA LA SENDA');
      app.switchView(AppView.tribu);
      return;
    }
    final premium =
        app.liga.pool.any((u) => u.you && u.premium) || app.obDemo;
    if (premium) {
      app.obJoinDo(); // LA TRIBU NACE
    } else {
      app.openKey();
    }
  }
}

// ── el resplandor del altar (obBedBreath 3.8s) ──
class _AltarGlow extends StatefulWidget {
  const _AltarGlow();
  @override
  State<_AltarGlow> createState() => _AltarGlowState();
}

class _AltarGlowState extends State<_AltarGlow>
    with SingleTickerProviderStateMixin {
  // v17.0.0 · F5/P1 (fuga REAL): late final perezoso — si el glow
  // nunca se construyó (fuera de escena), dispose() lo inicializaba
  // DENTRO del desmontaje (TickerMode sobre elemento desactivado) y
  // el ticker quedaba vivo tras la muerte del árbol. Creación bajo
  // demanda + dispose sólo si existe.
  AnimationController? _c;
  AnimationController _ensureC() =>
      _c ??= AnimationController(
          vsync: this, duration: const Duration(milliseconds: 3800))
        ..repeat(reverse: true);
  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _ensureC();
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) => CustomPaint(
        size: const Size(230, 150),
        painter: _AltarGlowPainter(breath: c.value),
      ),
    );
  }
}

class _AltarGlowPainter extends CustomPainter {
  final double breath;
  _AltarGlowPainter({required this.breath});
  @override
  void paint(Canvas canvas, Size size) {
    final op = .78 + .22 * breath;
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
      ..shader = ui.Gradient.radial(
          Offset(size.width / 2, size.height * .62),
          size.width / 2,
          [
            FColors.flameAt(0.16).withValues(alpha: .16 * op),
            const Color(0x0DFF6E1E).withValues(alpha: .05 * op),
            Colors.transparent
          ],
          const [0, .55, .78]);
    canvas.drawOval(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _AltarGlowPainter old) =>
      old.breath != breath;
}

/// el carril que no corta: celdas + velo lateral + flecha ›.
class ArmRail extends StatefulWidget {
  final List<_CellItem> items;
  final String cur;
  final ValueChanged<String> onPick;
  final Widget Function(String k) paint;
  const ArmRail(
      {super.key,
      required this.items,
      required this.cur,
      required this.onPick,
      required this.paint});
  @override
  State<ArmRail> createState() => _ArmRailState();
}

class _ArmRailState extends State<ArmRail> {
  final _ctrl = ScrollController();
  bool _moreR = true, _moreL = false;
  bool _init = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerSelection());
  }

  void _centerSelection() {
    if (!mounted || _init) return;
    _init = true;
    // el escudo elegido se centra solo (armRailCells)
    final idx = widget.items.indexWhere((it) => it.k == widget.cur);
    if (idx > 0 && _ctrl.hasClients) {
      final cellW = 52.0 + 7;
      final target = (idx * cellW - (_ctrl.position.viewportDimension - 52) / 2)
          .clamp(0.0, _ctrl.position.maxScrollExtent);
      _ctrl.jumpTo(target);
    }
    _updateVeil();
  }

  void _updateVeil() {
    if (!_ctrl.hasClients) return;
    final more =
        _ctrl.offset + _ctrl.position.viewportDimension < _ctrl.position.maxScrollExtent - 3;
    final back = _ctrl.offset > 3;
    if (more != _moreR || back != _moreL) {
      setState(() {
        _moreR = more;
        _moreL = back;
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,  /* celda 62 (borde 2 + padding 11 + crest 37 + 4 + nm 8) + margen */
      child: Stack(
        children: [
          ShaderMask(
            shaderCallback: (bounds) {
              final w = bounds.width;
              return ui.Gradient.linear(
                Offset.zero,
                Offset(w, 0),
                [
                  Colors.black.withValues(alpha: _moreL ? 0 : 1),
                  Colors.black,
                  Colors.black,
                  Colors.black.withValues(alpha: _moreR ? 0 : 1),
                ],
                [0, 22 / w, (w - 34) / w, 1],
              );
            },
            blendMode: BlendMode.dstIn,
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                _updateVeil();
                return false;
              },
              child: ListView(
                controller: _ctrl,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
                children: [
                  for (final it in widget.items)
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: _cell(it),
                    ),
                ],
              ),
            ),
          ),
          // la flecha › de la sección (hay más a la derecha)
          if (_moreR)
            const Positioned(
              right: 2,
              top: 24,
              child: _RailArrow(),
            ),
        ],
      ),
    );
  }

  Widget _cell(_CellItem it) {
    final on = it.k == widget.cur;
    return Pressable(
      onTap: () {
        if (it.k != widget.cur) widget.onPick(it.k);
      },
      pressed: .93,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 52,
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          // VERDAD CSS→FLUTTER: fondo translúcido + sombras blur:0 = oro
          // macizo POR DENTRO (CSS tapa la sombra con el bg). Pre-mezcla
          // opaca sobre el fondo de la senda: off 3% crema · on 11% ámbar.
          gradient: on
              ? const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF261D10), Color(0xFF1A140C)])
              : LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Color(0xFF14120F), Color(0xFF100E0B)]),
          border: Border.all(
              color: on
                  ? FColors.goldAt(0.85).withValues(alpha: .85)
                  : FColors.emberAt(0.14).withValues(alpha: .14)),
          boxShadow: on
              ? [
                  BoxShadow(
                      color: FColors.goldAt(0.45),
                      blurRadius: 0,
                      spreadRadius: 1.5),
                  BoxShadow(
                      color: FColors.emberAt(0.15),
                      blurRadius: 12,
                      offset: Offset(0, 3)),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
                height: 37,
                child: Center(child: widget.paint(it.k))),
            const SizedBox(height: 4),
            SizedBox(
              height: 8,
              child: Center(
                child: Text(it.nm,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: F.fontUi,
                        fontSize: 5.6,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .9,
                        height: 1.25,
                        color: on ? _kGold : _kTextLow)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailArrow extends StatelessWidget {
  const _RailArrow();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(7, 7), painter: _RailArrowPainter());
  }
}

class _RailArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = FColors.goldAt(0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = ui.Path()
      ..moveTo(size.width * .2, 0)
      ..lineTo(size.width * .8, size.height / 2)
      ..lineTo(size.width * .2, size.height);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _RailArrowPainter old) => false;
}

class _HintLine extends StatelessWidget {
  final bool mirror;
  const _HintLine({this.mirror = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: mirror
              ? [FColors.emberAt(0.5), Colors.transparent]
              : [Colors.transparent, FColors.emberAt(0.5)],
        ),
      ),
    );
  }
}

class _SecLine extends StatelessWidget {
  const _SecLine();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0x59C9A05C), Colors.transparent],
        ),
      ),
    );
  }
}

class _ArmNote extends StatelessWidget {
  final String text;
  final bool withIcon;
  const _ArmNote(this.text, {required this.withIcon});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (withIcon) ...[
              svg(
                  '<svg width="9" height="9" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-3-6.7"/><path d="M21 3v6h-6"/></svg>',
                  w: 9,
                  h: 9,
                  color: _kTextDim),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: F.fontUi,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                      height: 1.8,
                      color: _kTextDim)),
            ),
          ],
        ),
      ),
    );
  }
}

