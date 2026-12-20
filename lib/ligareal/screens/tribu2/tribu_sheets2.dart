// ═══ LOS OVERLAYS DE TU TRIBU — LA PUERTA (tp), EL CONSEJO DE GUERRA
//     (gw), LA HOJA DE MANDO (mm), LA FICHA DEL FUEGO (tcSheet), EL
//     CLAN AJENO (openClan), EL MURO (rwWall) y LOS ATAJOS (kh).
//     Puerto 1:1 del canon FUEGO-v37.19 (tpRender/gwRender/mmRender/
//     openSheet/openClan/rwOpen/khBuild, líneas 12507-16412).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart' hide svg;

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import '../../engine/flame.dart';
import 'crest.dart';
import 'tribu_kit.dart';
import '../../../theme/fuego_tokens.dart';

const _kClanNames = [
  'UGO', 'PETRA', 'IBÓN', 'SALMA', 'OREN', 'VILA', 'DARÍO', 'NURIA', 'ELSA', 'BRAULIO',
  'TOÑO', 'PERLA', 'MIREN', 'GAEL', 'RUFINA', 'CHUS', 'ALBA', 'FERRÁN', 'LIDIA', 'PRIETO',
  'XANA', 'BALTA', 'INÉS', 'CIPRI', 'ELENA', 'MORU', 'JUANCA', 'TEBA', 'ORIOL', 'QUIMA',
  'SEVE', 'LOLA', 'GORI', 'AITOR', 'NOA', 'REM'
];

const _kToasts = [
  '+1 PARA LA LLAMA DE {name}',
  'EL FUEGO DE LA TRIBU ARDE MÁS',
  'LA VENTANA TE ESCUCHA',
  '{name} LO VERÁ EN SU MURO',
];

// ═══ EL ANDAMIAJE — velo + losa que sube (tp-sheet et al.) ═══
class SheetUp extends StatefulWidget {
  final Widget child;
  final Color veil;
  final double blur;
  final Duration dur;
  final VoidCallback onClose;
  final double maxH;
  final EdgeInsets padding;
  final BoxDecoration? deco;
  final double grabW;
  /// v4.4 · canon .tc-sheet{left:8;right:8} — la ficha respira con 8 de
  /// margen; las demás hojas (mm, tp…) van a 0 como su canon.
  final double inset;
  /// v5 · EL SANGRADO DEL TELÉFONO: .tc-sheet cuelga de .phone (NO de
  /// .screen) → su bottom:0 es el borde del TELÉFONO, 11px por DEBAJO
  /// de la pantalla. La ficha sangra; las hojas de dentro no.
  final double bleed;
  /// v1.5 · EL × del overlay: stone (.tp-x) · glass (.tc-sh-x) · faint
  /// (.tc-fg-x) · null → sin ×. Coordenadas desde la LOSA (canon por
  /// hoja) y acción propia (la hoja de mando vuelve al menú).
  final SheetXKind? x;
  final double xTop, xRight;
  final VoidCallback? onX;
  const SheetUp({
    super.key,
    required this.child,
    required this.onClose,
    this.veil = const Color(0xAD040302),
    this.blur = 3,
    this.dur = const Duration(milliseconds: 420),
    this.maxH = .84,
    this.padding = const EdgeInsets.fromLTRB(0, 6, 0, 18),
    this.deco,
    this.grabW = 34,
    this.inset = 0,
    this.bleed = 0,
    this.x = SheetXKind.stone,
    this.xTop = 10,
    this.xRight = 12,
    this.onX,
  });

  @override
  State<SheetUp> createState() => _SheetUpState();
}

class _SheetUpState extends State<SheetUp>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: widget.dur)..forward();
    _snap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 200));
  }

  late final AnimationController _c;
  /// v1.5 · el muelle de vuelta (200ms) — antes el reajuste era un SALTO.
  late final AnimationController _snap;
  double _drag = 0; // px hacia abajo, VIVOS bajo el dedo
  double _drag0 = 0; // lo recorrido al soltar (para el muelle)
  bool _closing = false;

  @override
  void dispose() {
    _snap.dispose();
    _c.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    setState(() {});
    _c.reverse().whenComplete(widget.onClose);
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (_closing) return;
    setState(() => _drag = math.max(0, _drag + d.delta.dy));
  }

  void _dragEnd(DragEndDetails d) {
    if (_closing) return;
    final v = d.primaryVelocity ?? 0;
    if (_drag > 90 || v > 700) {
      _close(); // se despide con lo recorrido — sin salto
      return;
    }
    _drag0 = _drag;
    _snap.forward(from: 0); // vuelve a su sitio (200ms)
    setState(() => _drag = 0);
  }

  void _dragCancel() {
    if (_closing) return;
    _drag0 = _drag;
    _snap.forward(from: 0);
    setState(() => _drag = 0);
  }

  @override
  Widget build(BuildContext context) {
    final anim = CurvedAnimation(parent: _c, curve: const Cubic(.22, .9, .32, 1));
    return Stack(children: [
      // EL VELO — canon .tc-veil rgba(5,4,3,.6).
      // v1.4 · SIN backdrop-filter: el blur(3) con tileMode MIRROR a
      // pantalla entera — sobre las llamas vivas del círculo — era EL
      // cuello de botella al abrir las hojas («va muy lento»). v37.20
      // mata todos los backdrop-filter en su pase de rendimiento.
      Positioned.fill(
        child: GestureDetector(
          onTap: _close,
          // v1.5 · el velo también despide con un arrastre hacia abajo
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) > 300) _close();
          },
          child: AnimatedBuilder(
            animation: anim,
            builder: (context, _) => Container(
              color: widget.veil.withValues(alpha: widget.veil.alpha / 255 * anim.value),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
      // LA LOSA
      Positioned(
        left: widget.inset,
        right: widget.inset,
        bottom: -widget.bleed,
        child: AnimatedBuilder(
          animation: Listenable.merge([_c, _snap]),
          builder: (context, _) {
            final t = anim.value;
            // v1.5 · el arrastre VIVE aparte del viaje de apertura:
            // (1−t)·travel + drag. Antes se multiplicaba por (1−t) y con
            // la hoja ABIERTA el dedo no movía NADA (t=1 lo mataba).
            // Ahora: vivo bajo el dedo; muelle al volver; fundido en la
            // despedida — jamás salta.
            final drag = _snap.isAnimating
                ? _drag0 * (1 - _snap.value)
                : (_closing ? _drag * t : _drag);
            return Transform.translate(
              offset: Offset(0, (1 - t) * (widget.maxH * 851) + drag),
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  constraints: BoxConstraints(maxHeight: 851 * widget.maxH),
                  padding: widget.padding,
                  decoration: widget.deco ??
                      BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        gradient: LinearGradient(
                          begin: Alignment(0, -1),
                          end: Alignment(0, 1),
                          stops: [0, .34, 1],
                          colors: [Color(0xFF191510), Color(0xFF12100C), Color(0xFF0C0A08)],
                        ),
                        border: Border(top: BorderSide(color: FColors.goldAt(0.15)), left: BorderSide(color: FColors.goldAt(0.15)), right: BorderSide(color: FColors.goldAt(0.15))),
                        boxShadow: [BoxShadow(color: FColors.scrim(0.68), blurRadius: 60, offset: Offset(0, -22))],
                      ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: widget.child,
                  ),
                ),
                // EL × — overlay de la LOSA (borda a borda): SIEMPRE dentro
                // de los límites del hit-test y no se va con el scroll.
                // Antes vivía dentro de un Stack de 22-34px y su mitad
                // inferior era FANTASMA para el dedo.
                if (widget.x != null)
                  Positioned(
                    top: widget.xTop,
                    right: widget.xRight,
                    child: SheetX(kind: widget.x!, onTap: widget.onX ?? _close),
                  ),
                // EL BORDE — el tirador de 46px POR ENCIMA de todo
                // (canon .tp-grab cursor:grab). translúcido: los TAP del
                // × y del contenido pasan (gana su arena el que toque),
                // pero su arrastre vertical entra PRIMERO en el hit-test
                // y se lleva la hoja entera — el scroll jamás se lo come.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: GestureDetector(
                    key: const ValueKey('sheet-edge'),
                    behavior: HitTestBehavior.translucent,
                    onVerticalDragUpdate: _dragUpdate,
                    onVerticalDragEnd: _dragEnd,
                    onVerticalDragCancel: _dragCancel,
                    child: const SizedBox(height: 46),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    ]);
  }
}

/// v1.5 · EL × CANÓNIGO Y TOCABLE — los tres metales del canon:
/// stone (.tp-x 30×30 r9, la piedra) · glass (.tc-sh-x 26×26 círculo
/// cristal) · faint (.tc-fg-x 26×26 círculo tenue).
enum SheetXKind { stone, glass, faint }

class SheetX extends StatefulWidget {
  final SheetXKind kind;
  final VoidCallback onTap;
  const SheetX({super.key, required this.kind, required this.onTap});

  @override
  State<SheetX> createState() => _SheetXState();
}

/// v1.5 · UN solo GestureDetector con TODO (tap + press): el patrón
/// detector(onTap) → detector(press) anidado hacía que el reconocedor
/// INTERNO se llevara la arena y el onTap del padre jamás disparaba —
/// el × era mudo. Aquí el :active scale .9 y el tap viven juntos.
class _SheetXState extends State<SheetX> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final onTap = widget.onTap;
    final stone = kind == SheetXKind.stone;
    final glass = kind == SheetXKind.glass;
    return GestureDetector(
      key: const ValueKey('sheet-x'),
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedScale(
        scale: _down ? .9 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: stone ? 30.0 : 26.0,
          height: stone ? 30.0 : 26.0,
          decoration: BoxDecoration(
            shape: stone ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: stone ? BorderRadius.circular(9) : null,
            gradient: stone
                ? const LinearGradient(colors: [Color(0xE61E1912), Color(0xE613100C)])
                : null,
            color: stone ? null : (glass ? F.glass : const Color(0x12FFF4D9)),
            border: stone
                ? Border.all(color: FColors.emberAt(0.2))
                : (glass ? Border.all(color: FColors.emberAt(0.3)) : null),
            boxShadow: stone
                ? [
                    BoxShadow(color: Color(0x14FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                    BoxShadow(color: FColors.scrim(0.5), blurRadius: 0, offset: Offset(0, -1)),
                  ]
                : null,
          ),
          child: Center(
            child: Tx('×',
                size: stone ? 14 : (glass ? 13 : 14),
                weight: FontWeight.w400,
                ls: 0,
                color: F.textMid,
                family: F.fontUi),
          ),
        ),
      ),
    );
  }
}

/// EL DINTEL — la viga de piedra con su diamante.
/// v1.5 · el × SE VA A LA LOSA (SheetUp.x): aquí nacía en un Stack de
/// 22-34px y su mitad inferior era FANTASMA para el dedo (el hitTest
/// muere fuera del Stack). El dintel queda: barrita + diamante.
class SheetChrome extends StatelessWidget {
  final double grabW;
  /// v5 · el DIAMANTE del dintel es del panel del JEFE (tp); la hoja de
  /// mando (mm) usa el tp-grab LISO (span 34x3, sin diamante).
  final bool diamond;
  const SheetChrome({super.key, this.grabW = 34, this.diamond = true});

  @override
  Widget build(BuildContext context) {
    // v1.4 · LA BARrita EN EL MEDIO (bug: el Stack alineaba la columna
    // del grabber a topStart — pegada a la IZQUIERDA). Canon .tp-grab:
    // display:flex; align-items:center — centrada sobre el ancho.
    return Column(children: [
      const SizedBox(height: 10),
      Container(
        width: grabW,
        height: 3,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          color: const Color(0x29FFF4D9),
          boxShadow: [BoxShadow(color: FColors.scrim(0.5), offset: Offset(0, 1))],
        ),
      ),
      if (diamond) ...[
        const SizedBox(height: 7),
        Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [FColors.gold, FColors.flame]),
              boxShadow: [BoxShadow(color: FColors.emberAt(0.65), blurRadius: 8)],
            ),
          ),
        ),
      ],
      const SizedBox(height: 9),
    ]);
  }
}

// ═══ LA PUERTA — EL PERFIL COMPLETO DE LA TRIBU (tpRender) ═══
class TpSheet extends StatelessWidget {
  final AppState app;
  final TribuLocal local;
  final List<TMember> seats;
  const TpSheet({super.key, required this.app, required this.local, required this.seats});

  @override
  Widget build(BuildContext context) {
    final i = tcYouIdx(WORLD);
    final legacy = 28650 + (app.tbLena == 'dada' ? 1 : 0);
    final burning = seats.where((m) => m.today > 0).length;
    final warM = app.warYou - app.warRiv;
    final empty = app.tbSeats == 'hueco' && seats.length < TC_CAP;
    final renaming = local.renamedAt > 0 || app.tpRenaming;
    return SheetUp(
      onClose: app.closeTribuSheet,
      x: SheetXKind.stone, // canon .tp-x: top 10 · right 12
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetChrome(),
        // B1 · EL ESCUDO FIRMA
        Padding(
          padding: const EdgeInsets.fromLTRB(34, 2, 34, 0),
          child: Column(children: [
            // v4.2 · GLOW CON FORMA (canon .tp-crest: drop-shadow que
            // sigue la silueta del escudo — nunca un rectángulo)
            CrestGlow(
              child: Crest(local.motif, 46, shape: local.shape, verified: app.tbWins >= 3, tint: local.tint, img: local.img, div: local.div, filo: local.filo, timbre: local.timbre),
            ),
            const SizedBox(height: 7),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: GoldCarved(app.tribeName, size: 27, ls: 2.6))),
              if (app.tbWins >= 3) ...[const SizedBox(width: 7), const Seal()],
            ]),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Tx('${i + 1}º',
                    family: F.fontNum,
                    size: 36,
                    weight: FontWeight.w400,
                    ls: .5,
                    color: TC.e8b04f,
                    shadows: [Shadow(color: FColors.scrim(0.75), offset: Offset(0, -2), blurRadius: 2), Shadow(color: Color(0x33FFE9B8), offset: Offset(0, 2))]),
              ),
              const SizedBox(width: 14),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Tx('DE ${WORLD.length} TRIBUS', size: 8.8, weight: FontWeight.w900, ls: 2, color: F.gold),
              ),
            ]),
            const SizedBox(height: 11),
            TcDots(wins: app.tbWins, onTapPts: () => app.openTribuSheet(TribuSheet.rw)),
          ]),
        ),
        // B2 · LA VERDAD DE HOY — tres cifras GRABADAS
        Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(colors: [Color(0xD914100B), Color(0xCC0C0A07)]),
            border: Border.all(color: FColors.emberAt(0.24)),
            boxShadow: [
              BoxShadow(color: FColors.scrim(0.55), blurRadius: 14, offset: Offset(0, 4)),
              BoxShadow(color: Color(0x0FFFE9B8), blurRadius: 0, offset: Offset(0, -1)), // v4.8 · 8 dígitos
            ],
          ),
          child: Row(children: [
            _truth('$burning', '/$TC_CAP', 'ARDIENDO HOY', const Color(0xFFF6C466)),
            Container(width: 1, color: FColors.emberAt(0.1)),
            _truth(fmtNum(legacy), null, 'ARDIDOS JUNTOS', const Color(0xFFF6C466)),
            Container(width: 1, color: FColors.emberAt(0.1)),
            _truth(warM >= 0 ? '+$warM' : '\u2212${-warM}', null, 'GUERRA VIVA',
                warM > 0 ? const Color(0xFF7DDF8A) : (warM < 0 ? const Color(0xFFFF8A72) : const Color(0xFFF6C466))),
          ]),
        ),
        // B3 · LA MESA
        TpH('LA MESA', badge: '${seats.length}/$TC_CAP', zero: seats.length >= TC_CAP),
        for (int k = 0; k < seats.length; k++) _row(seats[k], k),
        if (empty) _emptyRow(),
        // B4 · EL MANDO
        TpH('EL MANDO', badge: app.tpReqs.isNotEmpty ? '${app.tpReqs.length}' : null, mando: true),
        if (app.tpReqs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
            child: Tx('QUIEN LLAMA', size: 7, weight: FontWeight.w900, ls: 2, color: F.textLow),
          ),
          for (final r in app.tpReqs) _xpCard(r),
        ] else
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 7),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: const Color(0x4D181410),
              border: Border.all(color: const Color(0x0FFFF4D9)),
            ),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx('SIN SOLICITUDES', size: 9.5, weight: FontWeight.w800, ls: 1.1, color: F.textDim),
                const SizedBox(height: 2),
                Tx('EL CÓDIGO LAS TRAE', size: 7, weight: FontWeight.w700, ls: 1.1, color: F.textLow),
              ])),
            ]),
          ),
        // la junta que separa la gente viva de la piedra fría
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 13, 18, 9),
          child: Row(children: [
            Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.22), Colors.transparent])),            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: Tx('LOS AJUSTES DEL JEFE', size: 6.5, weight: FontWeight.w900, ls: 2, color: F.textDim),
            ),
            Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.22), Colors.transparent])),          ]),
        ),
        // renombrar (EL METAL SE TEMPLA)
        if (renaming) _renameForm() else _opt('Renombrar la tribu', 'UN CAMBIO POR SEMANA', TpChg('Cambiar', onTap: app.tpStartRename)),
        // privacidad de la puerta
        _optRich(
          'La puerta de la tribu',
          app.tpPrivacy == 'publica' ? [const TextSpan(text: 'PÚBLICA — '), TextSpan(text: 'ENTRA QUIEN CUMPLE', style: const TextStyle(color: F.textLow))] : [const TextSpan(text: 'PRIVADA — '), TextSpan(text: 'EL CÓDIGO ES LA LLAVE', style: const TextStyle(color: F.textLow))],
          SwFg(on: app.tpPrivacy == 'privada', onTap: () {
            app.tpSetPrivacy(app.tpPrivacy == 'publica' ? 'privada' : 'publica');
            app.tcToast(app.tpPrivacy == 'publica' ? 'PÚBLICA — LA PUERTA ABIERTA' : 'PRIVADA — EL CÓDIGO ES LA LLAVE');
          }),
        ),
        // el requisito (solo en la pública)
        if (app.tpPrivacy == 'publica') _ReqPanel(app: app, local: local),
        // el traspaso del mando
        _optRich(
          'El traspaso del mando',
          local.roles['you'] == 'jefe'
              ? [const TextSpan(text: 'CORONA A MARTA'), const TextSpan(text: ' ANTES DE IRSE', style: TextStyle(color: F.textDim))]
              : [const TextSpan(text: 'RECOGE EL MANDO', style: TextStyle(color: F.textLow)), const TextSpan(text: ' · MARTA TE LO ENTREGA', style: TextStyle(color: F.textDim))],
          TpChg(local.roles['you'] == 'jefe' ? 'Traspasar' : 'Recoger', onTap: () {
            final eresJefe = local.roles['you'] == 'jefe';
            local.set(() {
              local.roles['you'] = eresJefe ? 'co' : 'jefe';
              local.roles['marta'] = eresJefe ? 'jefe' : 'miembro';
            });
            app.tcToast(eresJefe ? 'EL MANDO ES DE MARTA · TÚ SIGUES EN LA MESA' : 'EL MANDO VUELVE A TI · MARTA SUELTA EL TRONO');
          }),
        ),
        // tipografía del nombre
        _optRich(
          'Tipografía del nombre',
          local.tipo == 'casa'
              ? [const TextSpan(text: 'CASA — '), const TextSpan(text: 'SORA LIGERA, ÁMBAR', style: TextStyle(color: F.textLow))]
              : [const TextSpan(text: 'FORJA — '), const TextSpan(text: 'BEBAS TALLADA EN ORO', style: TextStyle(color: F.textLow))],
          TmSeg(options: const [('forja', 'FORJA'), ('casa', 'CASA')], value: local.tipo, onPick: (v) => local.set(() => local.tipo = v)),
        ),
        // EL CÓDIGO (solo en la privada)
        if (app.tpPrivacy == 'privada')
          Container(
            margin: const EdgeInsets.fromLTRB(16, 6, 16, 22),
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(begin: Alignment(-1, -.6), end: Alignment(1, .6), colors: [Color(0x802E2416), Color(0x7618130D)]),
              border: Border.all(color: FColors.goldAt(0.24)),
              boxShadow: [
                BoxShadow(color: Color(0x1AFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                BoxShadow(color: FColors.scrim(0.45), blurRadius: 0, offset: Offset(0, -1)),
              ],
            ),
            child: Column(children: [
              Tx('EL CÓDIGO DE LA TRIBU', size: 6.8, weight: FontWeight.w900, ls: 2, color: F.textLow),
              const SizedBox(height: 7),
              Tx(INVITE_CODE, family: F.fontNum, size: 25, weight: FontWeight.w400, ls: 3.4, color: TC.e8b04f, shadows: [
                Shadow(color: FColors.scrim(0.72), offset: Offset(0, -1)),
                Shadow(color: Color(0x33FFE9B8), offset: Offset(0, 1)),
                Shadow(color: Color(0x47FF9628), blurRadius: 16),
              ]),
              const SizedBox(height: 6),
              Tx(empty ? 'EL ÚLTIMO ASIENTO TE ESPERA' : 'EL FUEGO SE HACE EN COMPAÑÍA', size: 7, weight: FontWeight.w700, ls: 1.3, color: F.textDim),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: _codeBtn('Copiar código', gold: true, onTap: () => app.tcToast('CÓDIGO COPIADO · $INVITE_CODE')),
                ),
                const SizedBox(width: 9),
                Expanded(child: _codeBtn('Enviar', onTap: () => app.tcToast('CÓDIGO COPIADO · $INVITE_CODE'))),
              ]),
            ]),
          ),
        // LA SALIDA
        const TpH('LA SALIDA'),
        if (local.roles['you'] == 'jefe')
          _opt('Salir de la tribu', 'EL MANDO SE ENTREGA ANTES DE SALIR', TpChg('Traspasa antes', disabled: true))
        else
          _SalidaOpt(app: app),
        const SizedBox(height: 4),
      ]),
    );
  }

  Widget _codeBtn(String label, {bool gold = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          gradient: gold
              ? const LinearGradient(colors: [FColors.gold, Color(0xFFF2A93C), Color(0xFFD98A24)], stops: [0, .55, 1])
              : const LinearGradient(colors: [Color(0xCC261E13), Color(0xCC17130D)]),
          border: Border.all(color: gold ? const Color(0x8C7A4A0A) : FColors.goldAt(0.4)),
          boxShadow: gold
              ? [
                  BoxShadow(color: Color(0x42FF9628), blurRadius: 15, offset: Offset(0, 5)),
                  BoxShadow(color: FColors.mist(0.5), blurRadius: 0, offset: Offset(0, 1)),
                ]
              : [
                  BoxShadow(color: Color(0x1AFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                  BoxShadow(color: FColors.scrim(0.45), blurRadius: 0, offset: Offset(0, -1)),
                ],
        ),
        child: Center(
          child: Tx(label, size: 8.6, weight: FontWeight.w800, ls: 1.5, color: gold ? TC.ink : F.gold),
        ),
      ),
    );
  }

  Widget _truth(String n, String? em, String l, Color color) {
    return Expanded(
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Tx(n, family: F.fontNum, size: 25, weight: FontWeight.w400, ls: .5, color: color, shadows: [
            Shadow(color: color.withValues(alpha: .45), blurRadius: 13),
            Shadow(color: FColors.scrim(0.7), offset: Offset(0, -1)),          ]),
          if (em != null)
            Padding(
              padding: const EdgeInsets.only(left: 1),
              child: Tx(em, family: F.fontNum, size: 10, weight: FontWeight.w400, ls: 0, color: F.textLow),
            ),
        ]),
        const SizedBox(height: 5),
        Tx(l, size: 7.6, weight: FontWeight.w900, ls: 1.7, color: F.textLow),
      ]),
    );
  }

  // — LA MESA: filas talladas en la piedra —
  Widget _row(TMember m, int k) {
    final you = m.you;
    final rank = local.roles[m.id] ?? 'miembro';
    final rango = app.tbRanks[m.id] ?? '';
    final isNew = m.id == 'tomas' || app.tpJoined.contains(m.id);
    final cold = m.today == 0;
    final ring = (10 + clampN(m.today, 0, 100) * .085).roundToDouble();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.fromLTRB(6, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: you
            ? const LinearGradient(colors: [Color(0x12FF781E), Color(0x05FF781E), Colors.transparent], stops: [0, .42, .68])
            : (cold ? const LinearGradient(colors: [Color(0x0D7A8598), Colors.transparent], stops: [0, .46]) : const LinearGradient(colors: [Color(0x12FF781E), Color(0x05FF781E), Colors.transparent], stops: [0, .42, .68])),
        border: Border(bottom: BorderSide(color: FColors.emberAt(0.09).withValues(alpha: cold ? .5 : 1))),
      ),
      child: Row(children: [
        SizedBox(width: 15, child: Tx('${k + 1}', family: F.fontNum, size: 9.5, weight: FontWeight.w400, ls: .3, color: F.textDim)),
        const SizedBox(width: 9),
        SizedBox(
          width: 30,
          height: 34,
          child: Stack(clipBehavior: Clip.none, children: [
            if (cold) Positioned(left: (30 - 18) / 2, bottom: 4, child: const Blob(18, 6, Color(0xFFFF6E1E), opacity: .55, fade: .7)),
            LineFlame(ring: ring, seed: m.seed, ev: evoToday(m.today.toDouble()), boxW: 30, baseY: 27),
          ]),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Tx(you ? 'TÚ' : m.name.toUpperCase(), size: 10.5, weight: FontWeight.w900, ls: 1.2, color: you ? F.gold : F.cream)),
              if (you) _rol('JEFE', lead: true)
                else if (rank == 'co') _rol('CO-JEFE', lead: true),
              if (!you && rango.isNotEmpty) _rol(rango),
              if (!you && isNew) _rol('NUEVO', isNew: true),
            ]),
            const SizedBox(height: 3),
            Tx.rich('RACHA ', [
              TextSpan(text: '${m.streak}D', style: const TextStyle(color: F.textLow)),
              if (cold) const TextSpan(text: ' · HOY FRÍO'),
              if (you) const TextSpan(text: ' · EL QUE DECIDE'),
            ], size: 6.8, weight: FontWeight.w800, ls: 1.5, color: F.textDim),
          ]),
        ),
        const SizedBox(width: 9),
        Tx('${m.today}', family: F.fontNum, size: 15.5, weight: FontWeight.w400, ls: .4, color: cold ? F.textDim : TC.e8b04f,
            shadows: cold ? null : [Shadow(color: FColors.scrim(0.65), offset: Offset(0, -1)), Shadow(color: Color(0x29FFE9B8), offset: Offset(0, 1))]),
        if (!you)
          Padding(
            padding: const EdgeInsets.only(left: 11),
            child: _gear(m, k),
          ),
      ]),
    );
  }

  Widget _rol(String label, {bool lead = false, bool isNew = false}) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        gradient: lead ? const LinearGradient(colors: [FColors.gold, FColors.ember]) : null,
        color: lead ? null : (isNew ? FColors.emberAt(0.1) : const Color(0x0DFFF4D9)),
        border: Border.all(color: lead ? Colors.transparent : (isNew ? FColors.emberAt(0.3) : const Color(0x14FFF4D9))),
        boxShadow: lead ? [BoxShadow(color: FColors.emberAt(0.35).withValues(alpha: .35), blurRadius: 9)] : null,
      ),
      child: Tx(label, size: 6, weight: FontWeight.w900, ls: 1.3, color: lead ? TC.ink : (isNew ? F.amber : F.textLow)),
    );
  }

  Widget _gear(TMember m, int k) {
    return GestureDetector(
      onTap: () => app.openTribuSheet(TribuSheet.mm, id: k),
      child: Container(
        width: 31,
        height: 31,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          gradient: const LinearGradient(colors: [Color(0xEB1E1912), Color(0xEB13100C)]),
          border: Border.all(color: FColors.emberAt(0.26)),
          boxShadow: [
            BoxShadow(color: Color(0x17FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
            BoxShadow(color: FColors.scrim(0.5), blurRadius: 0, offset: Offset(0, -1)),
          ],
        ),
        child: Center(child: svg(kIcGear, color: F.amber)),
      ),
    );
  }

  Widget _emptyRow() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      padding: const EdgeInsets.fromLTRB(6, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: FColors.emberAt(0.02),
        border: Border(bottom: BorderSide(color: FColors.emberAt(0.24).withValues(alpha: .6), width: 1, style: BorderStyle.solid)),
      ),
      child: Row(children: [
        SizedBox(
          width: 30,
          height: 34,
          child: Center(
            // v4.3 · 13×15 del canon (la caja es 30×34 — antes 24×28)
            child: SvgPicture.string(
              '<svg viewBox="0 0 24 28" width="13" height="15"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="none" stroke="currentColor" stroke-width="1.6" stroke-dasharray="2.5 2.5"/></svg>',
              width: 13,
              height: 15,
              colorFilter: ColorFilter.mode(FColors.emberAt(0.45), BlendMode.srcIn),
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Row(children: [
            Flexible(child: Tx('EL $TC_CAPº ASIENTO', size: 10.5, weight: FontWeight.w900, ls: 1.2, color: F.textDim)),
            const SizedBox(width: 6),
            _rol('Espera'),
          ]),
        ),
        TpChg('Invitar', onTap: () => app.tcToast('CÓDIGO COPIADO · $INVITE_CODE')),
      ]),
    );
  }

  // — EL EXPEDIENTE DE QUIEN LLAMA (xp-card) —
  Widget _xpCard(TReq r) {
    final tdy = r.today;
    final ok = _reqOk(r);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xEB100D0A),
        border: Border.all(color: FColors.emberAt(0.14)),
        boxShadow: [
          BoxShadow(color: Color(0x0DFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
          BoxShadow(color: FColors.scrim(0.42), blurRadius: 22, offset: Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          // LA CARA DE FUEGO — quien llama ES su llama
          Container(
            width: 64,
            height: 72,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 1], colors: [Color(0xFF241C13), Color(0xFF16100A)]),
              border: Border.all(color: FColors.emberAt(0.16)),
              boxShadow: [
                BoxShadow(color: Color(0x12FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                BoxShadow(color: FColors.scrim(0.42), blurRadius: 14, offset: Offset(0, -7)),
              ],
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              // el lecho que se funde
              Positioned(left: (64 - 42) / 2, bottom: 5, child: const Blob(42, 12, Color(0xFFFF781E), opacity: .38, fade: .85)),
              Positioned.fill(
                child: CustomPaint(
                  painter: _CaraBedPainter(),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: SizedBox(
                  width: 64,
                  height: 72,
                  child: LineFlame(
                    ring: (12 + 36 * math.pow(clampN(tdy, 0, 100) / 100, 1.35)).roundToDouble(),
                    seed: r.seed,
                    ev: evoToday(tdy.toDouble()),
                    boxW: 64,
                    baseY: 61,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx(r.n.toUpperCase(), size: 13, weight: FontWeight.w600, ls: 1.5, color: const Color(0xFFF2F2F0)),
              // v4.1 · canon .xp-id: SOLO el nombre — sin línea de tribu (el
              // «DE TRIBU CENIZA» era un añadido propio; el canon no la pinta).
            ]),
          ),
          Transform.rotate(
            angle: -1.6 * math.pi / 180,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                color: ok ? const Color(0x145EC87C) : FColors.emberAt(0.07),
                border: Border.all(color: ok ? const Color(0x525EC87C) : FColors.emberAt(0.3)),
              ),
              child: Tx(ok ? 'CUMPLE' : 'AÚN SIN CUMPLIR',
                  size: 6.6, weight: FontWeight.w900, ls: 1.3, color: ok ? const Color(0xFF7DDF8A) : F.amber,
                  shadows: ok ? const [Shadow(color: Color(0x4D5EC87C), blurRadius: 8)] : null),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(flex: 27, child: _dato(kSvgFlameLine, '$tdy', 'SU FUEGO DE HOY', hero: true)),
          const SizedBox(width: 6),
          Expanded(flex: 20, child: _dato(_kIcCal, '${r.streak}', 'DÍAS ARDIENDO')),
          const SizedBox(width: 6),
          Expanded(flex: 20, child: _dato(_kIcStar, '${r.vict}', 'VICTORIAS')),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _rbn('Aceptar', ok: true, onTap: () {
            app.tpAccept(r.id);
            app.tcToast('${r.n.toUpperCase()} ENTRA AL CÍRCULO');
          }),
          const SizedBox(width: 7),
          _rbn('Rechazar', onTap: () {
            app.tpReject(r.id);
            app.tcToast('PETICIÓN DE ${r.n.toUpperCase()} RECHAZADA');
          }),
        ]),
      ]),
    );
  }

  bool _reqOk(TReq r) {
    final req = local.reqSel;
    if (req == '0') return true;
    if (req == 'hoy50') return r.today >= 50;
    return r.vict >= int.parse(req);
  }

  static const _kIcCal =
      '<svg viewBox="0 0 24 24" width="11" height="11" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/><path d="M8 2.8v4M16 2.8v4M3.5 10.5h17"/></svg>';
  static const _kIcStar =
      '<svg viewBox="0 0 24 24" width="12" height="12" aria-hidden="true"><path d="M12 1.9l3.1 6.3 6.9 1-5 4.9 1.2 6.9L12 17.7l-6.2 3.3 1.2-6.9-5-4.9 6.9-1z" fill="url(#gStar)"/></svg>';

  Widget _dato(String ico, String v, String k, {bool hero = false}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(3, 6, 3, 5.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        color: hero ? FColors.emberAt(0.04) : const Color(0xD90D0B08),
        border: Border.all(color: hero ? FColors.emberAt(0.3) : FColors.emberAt(0.1)),
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(width: hero ? 14 : 11, height: hero ? 15 : 12, child: Center(child: svg(ico))),
          const SizedBox(width: 4),
          Tx(v, family: F.fontNum, size: hero ? 20 : 13.5, weight: FontWeight.w400, ls: .3,
              color: hero ? const Color(0xFFFFDF9E) : const Color(0xFFEDEDED),
              shadows: hero
                  ? [Shadow(color: FColors.scrim(0.6), offset: Offset(0, -1)), Shadow(color: FColors.goldAt(0.45), blurRadius: 12)]
                  : null),
        ]),
        const SizedBox(height: 3),
        Tx(k, size: 5.6, weight: FontWeight.w800, ls: 1.4, color: F.textDim),
      ]),
    );
  }

  Widget _rbn(String label, {bool ok = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: ok
              ? const LinearGradient(colors: [FColors.gold, Color(0xFFF2A93C), Color(0xFFD98A24)], stops: [0, .55, 1])
              : const LinearGradient(colors: [Color(0xD9262018), Color(0xD918100F)]),
          border: Border.all(color: ok ? const Color(0x8C7A4A0A) : const Color(0x1AFFF4D9)),
          boxShadow: ok
              ? [
                  BoxShadow(color: FColors.mist(0.5), blurRadius: 0, offset: Offset(0, 1)),
                  BoxShadow(color: Color(0x73FF9628), blurRadius: 9, offset: Offset(0, 3)),
                ]
              : [
                  BoxShadow(color: Color(0x12FFF4D9), blurRadius: 0, offset: Offset(0, 1)),
                  BoxShadow(color: FColors.scrim(0.45), blurRadius: 0, offset: Offset(0, -1)),
                ],
        ),
        child: Center(child: Tx(label.toUpperCase(), size: 7.2, weight: FontWeight.w800, ls: 1.2, color: ok ? TC.ink : F.textMid)),
      ),
    );
  }

  // — el renombre: EL METAL SE TEMPLA —
  Widget _renameForm() {
    final rem = math.max(0, nextRollover04(DateTime.now().millisecondsSinceEpoch) - DateTime.now().millisecondsSinceEpoch); // v4.1 · canon: rueda al 04:00 diario
    final forging = local.renamedAt == 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 7),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(colors: [Color(0x852C2214), Color(0x701A150E)]),
        border: Border.all(color: FColors.goldAt(0.24)),
        boxShadow: [
          BoxShadow(color: Color(0x14FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
          BoxShadow(color: FColors.scrim(0.42), blurRadius: 0, offset: Offset(0, -1)),
        ],
      ),
      child: forging
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('EL NUEVO NOMBRE — SALE EN TODAS PARTES', size: 6.8, weight: FontWeight.w900, ls: 1.6, color: F.amber),
              const SizedBox(height: 8),
              _RenameField(app: app, local: local),
              const SizedBox(height: 8),
              Tx.rich('UN CAMBIO POR SEMANA — ', const [TextSpan(text: 'PIÉNSALO BIEN ANTES DE FORJARLO', style: TextStyle(color: F.textLow))],
                  size: 6.8, weight: FontWeight.w700, ls: 1.1, color: F.textDim),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('EL METAL SE TEMPLA', size: 6.8, weight: FontWeight.w900, ls: 1.6, color: F.amber),
              const SizedBox(height: 8),
              Tx.rich('EL NUEVO NOMBRE ESPERA — ', const [TextSpan(text: 'EL LUNES VUELVE A ABRIRSE', style: TextStyle(color: F.textLow))],
                  size: 6.8, weight: FontWeight.w700, ls: 1.1, color: F.textDim),
              const SizedBox(height: 7),
              _CoolBar(pct: (rem / (7 * 24 * 3600 * 1000)).clamp(.04, 1)),
            ]),
    );
  }

  Widget _opt(String label, String span, Widget trailing) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: FColors.emberAt(0.08)))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // v4.1 · canon .tp-opt .ot b{ text-transform:uppercase }
            Tx(label.toUpperCase(), size: 8.6, weight: FontWeight.w900, ls: 1.6, color: F.cream),
            const SizedBox(height: 3),
            Tx(span.toUpperCase(), size: 7.4, weight: FontWeight.w700, ls: .9, color: F.textDim),
          ]),
        ),
        const SizedBox(width: 12),
        trailing,
      ]),
    );
  }

  Widget _optRich(String label, List<TextSpan> span, Widget trailing) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: FColors.emberAt(0.08)))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx(label.toUpperCase(), // v4.1 · canon uppercase
             size: 8.6, weight: FontWeight.w900, ls: 1.6, color: F.cream),
            const SizedBox(height: 3),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontFamily: F.fontData, fontSize: 7.4, fontWeight: FontWeight.w700, letterSpacing: .9, color: F.textDim, height: 1.55),
                children: span,
              ),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        trailing,
      ]),
    );
  }
}

/// la veta que se enfría (tp-cool)
class _CoolBar extends StatelessWidget {
  final double pct;
  const _CoolBar({required this.pct});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 3,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), color: const Color(0x0FFFF4D9)),
      child: FractionallySizedBox(
        widthFactor: pct.clamp(.04, 1),
        alignment: Alignment.centerLeft,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: const LinearGradient(colors: [FColors.flame, FColors.gold]),
            boxShadow: [BoxShadow(color: FColors.emberAt(0.55).withValues(alpha: .55), blurRadius: 6)],
          ),
        ),
      ),
    );
  }
}

class _CaraBedPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(0, size.height * .45) & Size(size.width, size.height * .55);
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(.0, .3),
        radius: 1.2,
        colors: const [Color(0x2BFF7828), Colors.transparent],
      ).createShader(rect);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _RenameField extends StatefulWidget {
  final AppState app;
  final TribuLocal local;
  const _RenameField({required this.app, required this.local});
  @override
  State<_RenameField> createState() => _RenameFieldState();
}

class _RenameFieldState extends State<_RenameField> {
  late final TextEditingController _c = TextEditingController(text: widget.app.tribeName);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: TextField(
        controller: _c,
        maxLength: 24,
        style: const TextStyle(fontFamily: F.fontDisplay, fontSize: 14, letterSpacing: 1.8, color: F.cream),
        decoration: InputDecoration(
          counterText: '',
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
          filled: true,
          fillColor: const Color(0xB80A0806),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: FColors.emberAt(0.3))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: FColors.goldAt(0.6))),
        ),
        onSubmitted: (v) {
          widget.app.tpApplyRename(v);
          widget.local.set(() => widget.local.renamedAt = DateTime.now().millisecondsSinceEpoch);
          widget.app.tcToast('LA TRIBU SE LLAMA ${widget.app.tribeName}');
        },
      ),
    );
  }
}

/// LA SALIDA — confirmación a dos toques.
class _SalidaOpt extends StatefulWidget {
  final AppState app;
  const _SalidaOpt({required this.app});
  @override
  State<_SalidaOpt> createState() => _SalidaOptState();
}

class _SalidaOptState extends State<_SalidaOpt> {
  bool _armed = false;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: FColors.emberAt(0.08)))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Tx('Salir de la tribu', size: 8.6, weight: FontWeight.w900, ls: 1.6, color: F.cream),
            const SizedBox(height: 3),
            Tx.rich('TU HISTORIAL NUNCA BAJA', const [], size: 7.4, weight: FontWeight.w700, ls: .9, color: F.textLow),
          ]),
        ),
        const SizedBox(width: 12),
        TpChg(_armed ? '¿Seguro? Toca otra vez' : 'Salir', onTap: () {
          if (_armed) {
            widget.app.closeTribuSheet();
            widget.app.leaveTribe();
            widget.app.tcToast('SÓLO OTRA VEZ · TU TRIBU TE ESPERA');
          } else {
            setState(() => _armed = true);
            Future.delayed(const Duration(milliseconds: 2600), () {
              if (mounted) setState(() => _armed = false);
            });
          }
        }),
      ]),
    );
  }
}

/// EL PANEL DEL REQUISITO — desplegable de cuatro puertas.
class _ReqPanel extends StatefulWidget {
  final AppState app;
  final TribuLocal local;
  const _ReqPanel({required this.app, required this.local});
  @override
  State<_ReqPanel> createState() => _ReqPanelState();
}

class _ReqPanelState extends State<_ReqPanel> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  }

  bool _open = false;

  /// v4.3 · tpReqIn (canon 4373-4375): cada opción entra con .26s
  /// cubic-bezier(.22,.9,.32,1) both, delay calc(var(--i)·.03s) —
  /// opacity 0→1 · translateY(-5)→0. El desplegable RESPIRA al abrir.
  late final AnimationController _in;
  static final Cubic _kCurve = Cubic(.22, .9, .32, 1);

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Widget _reqIn(int i, Widget child) {
    final delay = i * 30.0;
    final p = ((_in.value * 420 - delay) / 260).clamp(0.0, 1.0);
    final t = _kCurve.transform(p);
    return Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, -5 * (1 - t)), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final local = widget.local;
    final cur = kTpReqs.firstWhere((o) => o.v == local.reqSel, orElse: () => kTpReqs[1]);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: FColors.emberAt(0.08)))),
      child: Column(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            setState(() => _open = !_open);
            if (_open) _in.forward(from: 0);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 7, 6, 6),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Tx('EL REQUISITO DE LA PUERTA', size: 8.6, weight: FontWeight.w900, ls: 1.6, color: F.cream),
                  const SizedBox(height: 3),
                  Tx(cur.k, size: 7.4, weight: FontWeight.w700, ls: .9, color: F.amber),
                ]),
              ),
              // v4.3 · el chevron GIRO con transición .2s (canon .tp-reqp-h > svg)
              AnimatedRotation(
                turns: _open ? .25 : 0,
                duration: const Duration(milliseconds: 200),
                child: svg(kSvgChevRightSm, color: F.amber),
              ),
            ]),
          ),
        ),
        if (_open)
          AnimatedBuilder(
            animation: _in,
            builder: (context, _) => GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 3.1,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              for (final (qi, o) in kTpReqs.indexed)
                _reqIn(qi, GestureDetector(
                  onTap: () {
                    local.set(() => local.reqSel = o.v);
                    app.tcToast('EL REQUISITO VIVE PEGADO A LA PUERTA');
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: o.v == local.reqSel
                          ? const LinearGradient(colors: [Color(0xE6292014), Color(0xE61A140D)])
                          : const LinearGradient(colors: [Color(0xCC181410), Color(0xCC100D0A)]),
                      border: Border.all(color: o.v == local.reqSel ? FColors.goldAt(0.55) : FColors.emberAt(0.16)),
                      boxShadow: o.v == local.reqSel
                          ? [BoxShadow(color: FColors.emberAt(0.14), blurRadius: 14), BoxShadow(color: Color(0x1FFFE9B8), blurRadius: 0, offset: Offset(0, 1))]
                          : null,
                    ),
                    child: Row(children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: o.v == local.reqSel ? FColors.emberAt(0.14) : FColors.emberAt(0.08),
                          border: Border.all(color: o.v == local.reqSel ? FColors.goldAt(0.45) : FColors.emberAt(0.2)),
                        ),
                        child: Center(
                          // v4.3 · tamaño 15×15 del canon (.tp-reqo .ic svg)
                          child: SvgPicture.string(
                            '<svg viewBox="0 0 24 24" width="15" height="15">${o.ic}</svg>',
                            width: 15,
                            height: 15,
                            colorFilter: ColorFilter.mode(o.v == local.reqSel ? F.gold : F.amber, BlendMode.srcIn),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                          Tx(o.k, size: 7.8, weight: FontWeight.w900, ls: 1.2, color: F.cream),
                          const SizedBox(height: 2.5),
                          Tx(o.s, size: 6.5, weight: FontWeight.w700, ls: .8, color: F.textLow),
                        ]),
                      ),
                    ]),
                  ),
                ),
                ),
            ],
          ),
          ),
      ]),
    );
  }
}

// ═══ EL CONSEJO DE GUERRA (gwRender) ═══
class GwSheet extends StatelessWidget {
  final AppState app;
  final TribuLocal local;
  final List<TMember> seats;
  const GwSheet({super.key, required this.app, required this.local, required this.seats});

  @override
  Widget build(BuildContext context) {
    final i = tcYouIdx(WORLD);
    final riv = WORLD.firstWhere((t) => t.war, orElse: () => WORLD[8]);
    final above = i > 0 ? WORLD[i - 1] : null;
    final below = (i >= 0 && i < WORLD.length - 1) ? WORLD[i + 1] : null;
    final yF = app.warYou, aF = above?.fire ?? 0, bF = below?.fire ?? 0;
    final gapUp = above != null ? math.max(0, aF - yF) : 0;
    final gapDn = below != null ? math.max(0, yF - bF) : 0;
    final pctUp = above != null ? (yF / math.max(1, yF + aF) * 100).round() : 100;
    final pctDn = below != null ? (yF / math.max(1, yF + bF) * 100).round() : 100;
    final today = TC_YOU.today;
    final van = (seats.isEmpty ? TC_YOU : seats.reduce((a, b) => b.today > a.today ? b : a));
    final mur = (seats.isEmpty ? TC_YOU : seats.reduce((a, b) => b.streak > a.streak ? b : a));
    final d = app.warYou - app.warRiv;
    final word = d < 0 ? 'PERDIENDO' : (d > 0 ? 'GANANDO' : 'EMPATE');
    final vanRing = (7 + clampN(van.today, 0, 100) * .06).roundToDouble();
    final rivIdx = WORLD.indexOf(riv);
    const wsh = ['torre', 'redondo', 'estela', 'espanol', 'punta', 'suizo', 'hexagono', 'clasico', 'cuspula', 'cuspula', 'banderin', 'iberico', 'redondo', 'hexagono', 'torre', 'estela', 'suizo', 'cuspula', 'clasico', 'punta', 'espanol', 'banderin', 'iberico', 'espanol'];
    final rivShape = wsh[rivIdx % wsh.length];
    final rivWins = (rivIdx == 0 ? 7 : (rivIdx == 1 ? 4 : (rivIdx == 2 ? 2 : 0))) >= 3;
    return SheetUp(
      onClose: app.closeTribuSheet,
      x: SheetXKind.stone, // canon .tp-x (el gw reusa el dintel de la puerta)
      veil: const Color(0xAD050403),
      maxH: .80,
      dur: const Duration(milliseconds: 380),
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 18),
      deco: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFA1F1912), Color(0xFA0E0B08)]),
        border: Border(top: BorderSide(color: FColors.emberAt(0.3)), left: BorderSide(color: FColors.emberAt(0.3)), right: BorderSide(color: FColors.emberAt(0.3))),
        boxShadow: [BoxShadow(color: FColors.scrim(0.6), blurRadius: 60, offset: Offset(0, -22)), BoxShadow(color: Color(0x1FFFE9B8), blurRadius: 0, offset: Offset(0, 1))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetChrome(),
        // gw-head
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 2),
          child: Row(children: [
            svg(svgCtaFlame, w: 11, h: 13, color: F.amber),
            const SizedBox(width: 7),
            Tx('EL CONSEJO DE GUERRA', family: F.fontDisplay, size: 17, weight: FontWeight.w400, ls: 2.2, color: F.cream),
            const Spacer(),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 3, 8, 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(7),
                color: FColors.emberAt(0.07),
                border: Border.all(color: FColors.emberAt(0.25)),
              ),
              child: const WarClock(size: 10.5, color: F.amber),
            ),
          ]),
        ),
        // gw-duel
        Container(
          margin: const EdgeInsets.fromLTRB(18, 12, 18, 4),
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: const Color(0xB30D0B08),
            border: Border.all(color: FColors.emberAt(0.14)),
          ),
          child: Row(children: [
            Expanded(
              child: Column(children: [
                Crest(local.motif, 30, shape: local.shape, verified: app.tbWins >= 3, tint: local.tint, img: local.img, div: local.div, filo: local.filo, timbre: local.timbre),
                const SizedBox(height: 3),
                Tx('$yF', family: F.fontNum, size: 26, weight: FontWeight.w400, ls: .5, color: F.cream, shadows: [
                  Shadow(color: FColors.scrim(0.7), offset: Offset(0, -1)),
                  Shadow(color: Color(0x40FF9628), blurRadius: 14),
                ]),
                Tx(WAR_NAMES['you']!, size: 6.6, weight: FontWeight.w900, ls: 1.4, color: F.textMid),
              ]),
            ),
            Column(children: [
              Tx(d >= 0 ? '+$d' : '\u2212${-d}',
                  family: F.fontNum,
                  size: 19,
                  weight: FontWeight.w400,
                  ls: .5,
                  color: d < 0 ? const Color(0xFFFF8A75) : const Color(0xFF7DDF8A),
                  shadows: [Shadow(color: d < 0 ? const Color(0x4DFF5A3C) : const Color(0x595EC87C), blurRadius: 10)]),
              const SizedBox(height: 2),
              Tx(word, size: 6.6, weight: FontWeight.w900, ls: 1.6, color: d < 0 ? const Color(0xFFFF8A75) : F.textMid),
            ]),
            Expanded(
              child: Column(children: [
                Crest('ceniza', 30, shape: rivShape, verified: rivWins),
                const SizedBox(height: 3),
                Tx('${app.warRiv}', family: F.fontNum, size: 26, weight: FontWeight.w400, ls: .5, color: F.cream),
                Tx(WAR_NAMES['riv']!, size: 6.6, weight: FontWeight.w900, ls: 1.4, color: F.textMid),
              ]),
            ),
          ]),
        ),
        _h('LOS OBJETIVOS'),
        _mis(kIcCruz, 'LA CAZA', above != null ? 'A $gapUp DE ${above.nm}' : 'REINAS · NADIE POR ENCIMA', pctUp.toDouble()),
        _mis(kIcEscudo, 'LA DEFENSA', below != null ? '$gapDn SOBRE ${below.nm}' : 'EL SÓTANO ES TUYO', pctDn.toDouble()),
        _mis(kIcLlamaChica, 'TU PARTE', '$today/100 HOY · TU PALANCA', today.toDouble()),
        _h('LOS ROLES DE HOY'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 11, 4, 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(colors: [Color(0xCC181410), Color(0xCC100D0A)]),
                  border: Border.all(color: FColors.emberAt(0.14)),
                ),
                child: Column(children: [
                  SizedBox(
                    width: 30,
                    height: 34,
                    child: LineFlame(ring: vanRing, seed: van.seed, ev: evoToday(van.today.toDouble()), boxW: 30, baseY: 30),
                  ),
                  const SizedBox(height: 4),
                  Tx('VANGUARDIA', size: 7.4, weight: FontWeight.w900, ls: 1.5, color: F.gold),
                  const SizedBox(height: 4),
                  Tx('${van.name.toUpperCase()} · ${van.today}', size: 6.6, weight: FontWeight.w700, ls: .8, color: F.textLow),
                ]),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 11, 4, 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(colors: [Color(0xCC181410), Color(0xCC100D0A)]),
                  border: Border.all(color: FColors.emberAt(0.14)),
                ),
                child: Column(children: [
                  SizedBox(height: 34, child: Center(child: svg(kIcEscudoOk, color: F.amber))),
                  const SizedBox(height: 4),
                  Tx('MURALLA', size: 7.4, weight: FontWeight.w900, ls: 1.5, color: F.gold),
                  const SizedBox(height: 4),
                  Tx('${mur.name.toUpperCase()} · ${mur.streak}D', size: 6.6, weight: FontWeight.w700, ls: .8, color: F.textLow),
                ]),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 11, 4, 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  gradient: const LinearGradient(colors: [Color(0xCC181410), Color(0xCC100D0A)]),
                  border: Border.all(color: FColors.emberAt(0.14)),
                ),
                child: Column(children: [
                  SizedBox(height: 34, child: Center(child: svg(svgCrownNew, w: 34, h: 23.3))),
                  const SizedBox(height: 4),
                  Tx('LA VOZ', size: 7.4, weight: FontWeight.w900, ls: 1.5, color: F.gold),
                  const SizedBox(height: 4),
                  Tx('${local.roles['you'] == 'jefe' ? 'TÚ' : 'MARTA'} · JEFE', size: 6.6, weight: FontWeight.w700, ls: .8, color: F.textLow),
                ]),
              ),
            ),
          ]),
        ),
        // el rival a un toque
        GestureDetector(
          onTap: () {
            app.closeTribuSheet();
            Future.delayed(const Duration(milliseconds: 280), () {
              app.openTribuSheet(TribuSheet.clan, idx: WORLD.indexWhere((t) => t.war));
            });
          },
          child: Container(
            margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              gradient: const LinearGradient(colors: [Color(0xCC261E13), Color(0xCC17130D)]),
              border: Border.all(color: FColors.goldAt(0.32)),
              boxShadow: const [BoxShadow(color: Color(0x1AFFE9B8), blurRadius: 0, offset: Offset(0, 1))],
            ),
            child: Center(child: Tx('CONOCE AL RIVAL · ${WAR_NAMES['riv']}', size: 7.6, weight: FontWeight.w800, ls: 1.8, color: F.gold)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Center(child: Tx('EL LUNES 04:00 LA VENTANA RUEDA · GANA LA GUERRA', size: 6.5, weight: FontWeight.w800, ls: 1.6, color: F.textLow)),
        ),
      ]),
    );
  }

  Widget _h(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Row(children: [
        Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.22), Colors.transparent])),        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Tx(label, size: 7, weight: FontWeight.w900, ls: 2, color: F.textLow),
        ),
        Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.22), Colors.transparent])),      ]),
    );
  }

  Widget _mis(String ico, String b, String small, double pct) {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        gradient: const LinearGradient(colors: [Color(0xCC181410), Color(0xCC100D0A)]),
        border: Border.all(color: FColors.emberAt(0.14)),
      ),
      child: Row(children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: FColors.emberAt(0.08),
            border: Border.all(color: FColors.emberAt(0.2)),
          ),
          child: Center(child: svg(ico, color: F.amber)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx(b, size: 8.4, weight: FontWeight.w900, ls: 1.4, color: F.cream),
            const SizedBox(height: 2),
            Tx(small, size: 6.8, weight: FontWeight.w700, ls: .9, color: F.textLow),
          ]),
        ),
        SizedBox(
          width: 64,
          height: 3.5,
          child: Stack(children: [
            Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), color: const Color(0x14FFF4D9))),
            FractionallySizedBox(
              widthFactor: (pct / 100).clamp(0.02, 1),
              alignment: Alignment.centerLeft,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(colors: [FColors.flameAt(0.45), FColors.ember], stops: [0, .86]),
                  boxShadow: [BoxShadow(color: FColors.emberAt(0.5).withValues(alpha: .5), blurRadius: 6)],
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ═══ LA HOJA DE MANDO (mmRender) ═══
class MmSheet extends StatelessWidget {
  final AppState app;
  final TribuLocal local;
  final List<TMember> seats;
  const MmSheet({super.key, required this.app, required this.local, required this.seats});

  @override
  Widget build(BuildContext context) {
    final k = app.mmCur ?? 1;
    final m = (k >= 0 && k < seats.length) ? seats[k] : (seats.isNotEmpty ? seats[seats.length - 1] : TC_YOU);
    final rank = local.roles[m.id] ?? 'miembro';
    final rango = app.tbRanks[m.id] ?? '';
    final ring = (10 + clampN(m.today, 0, 100) * .085).roundToDouble();
    // v1.5 · el × y el velo hacen lo mismo: desde rango/expulsar vuelven
    // al MENÚ; desde el menú, cierran (canon mmClose).
    void mmBack() {
      if (app.mmMode != 'menu') {
        app.mmSetMode('menu');
      } else {
        app.closeTribuSheet();
      }
    }

    return SheetUp(
      onClose: mmBack,
      onX: mmBack,
      x: SheetXKind.stone, // canon .tp-x
      veil: const Color(0x73050403),
      blur: 0, // v5 · canon .mm-veil: rgba(5,4,3,.45) SIN blur
      maxH: .78,
      dur: const Duration(milliseconds: 380),
      child: app.mmMode == 'rango' || app.mmMode == 'confirmKick'
          ? _rangoOrKick(m, rango)
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SheetChrome(diamond: false),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                child: Row(children: [
                  SizedBox(
                    width: 34,
                    height: 38,
                    child: Stack(clipBehavior: Clip.none, children: [
                      LineFlame(ring: ring, seed: m.seed, ev: evoToday(m.today.toDouble()), boxW: 34, baseY: 19 + .127 * 3.15 * ring),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Tx(m.name.toUpperCase(), family: F.fontDisplay, size: 15, weight: FontWeight.w400, ls: 1.8, color: F.cream),
                      const SizedBox(height: 3),
                      Tx('${rank == 'co' ? 'CO-JEFE · ' : ''}RACHA ${m.streak}D · ${m.today} DE HOY', size: 7, weight: FontWeight.w800, ls: 1.5, color: F.textLow),
                    ]),
                  ),
                ]),
              ),
              _row(kMmIcFicha, 'Ver su ficha', 'SU HISTORIA · SU HOGUERA · SU RACHA', () {
                app.closeTribuSheet();
                Future.delayed(const Duration(milliseconds: 240), () {
                  final i = seats.indexOf(m);
                  app.openTribuSheet(TribuSheet.member, idx: i >= 0 ? i : 0);
                });
              }),
              _row(kMmIcLena, 'Echar leña', '+1 PARA SU LLAMA DE HOY · LO VERÁ EN SU MURO', () {
                app.closeTribuSheet();
                Future.delayed(const Duration(milliseconds: 200), () {
                  app.giveLena(m);
                  app.tcToast(_kToasts[DateTime.now().second % _kToasts.length].replaceAll('{name}', m.name.toUpperCase()));
                });
              }),
              _row(kMmIcRango, 'Nombrar su rango',
                  rango.isNotEmpty ? 'HOY ES «$rango» — PUEDES CAMBIARLO' : 'UN TÍTULO SUYO · GRABADO EN LA MESA',
                  () => app.mmSetMode('rango')),
              _row(kMmIcRol, rank == 'co' ? 'Degradar a miembro' : 'Promover a co-jefe',
                  rank == 'co' ? 'SUELTA EL SEGUNDO MANDO' : 'EL SEGUNDO MANDO ES SUYO', () {
                local.set(() => local.roles[m.id] = rank == 'co' ? 'miembro' : 'co');
                app.tcToast(rank == 'co' ? '${m.name.toUpperCase()} SUELTA EL SEGUNDO MANDO' : '${m.name.toUpperCase()} TOMA EL SEGUNDO MANDO');
              }),
              _row(kMmIcKick, 'Expulsar de la tribu', 'SU FUEGO SE VA CON ÉL — NO SE DESHACE', () {
                app.mmSetMode('confirmKick');
              }, danger: true),
            ]),
    );
  }

  Widget _rangoOrKick(TMember m, String rango) {
    if (app.mmMode == 'confirmKick') {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SheetChrome(),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: const Color(0x990E0C09),
            border: Border.all(color: const Color(0x52FF5A3C)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx('EXPULSAR A ${m.name.toUpperCase()}', size: 7.4, weight: FontWeight.w900, ls: 1.8, color: const Color(0xFFE8A79B)),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontFamily: F.fontData, fontSize: 8.8, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: F.textMid, height: 1.9),
                children: const [
                  TextSpan(text: 'SU FUEGO SE VA CON ÉL — '),
                  TextSpan(text: 'RACHA, HOY Y TODO LO ARDIDO', style: TextStyle(color: Color(0xFFE8A79B))),
                  TextSpan(text: '.\nESTA DECISIÓN NO SE DESHACE.'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    app.closeTribuSheet();
                    app.tpKick(m.id);
                    app.tcToast('${m.name.toUpperCase()} SE VA · SU ASIENTO SE ENFRÍA');
                  },
                  child: Container(
                    height: 26,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: const LinearGradient(colors: [Color(0x57FF6C48), Color(0x57B2341C)]),
                      border: Border.all(color: const Color(0x99FF5A3C)),
                      boxShadow: const [BoxShadow(color: Color(0x40FF966F), blurRadius: 0, offset: Offset(0, 1))],
                    ),
                    child: Center(child: Tx('Expulsar', size: 7, weight: FontWeight.w800, ls: 1.1, color: const Color(0xFFFFE3DC))),
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: GestureDetector(
                  onTap: () => app.mmSetMode('menu'),
                  child: Container(
                    height: 26,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: const LinearGradient(colors: [Color(0xD9262018), Color(0xD918100F)]),
                      border: Border.all(color: const Color(0x1FFFF4D9)),
                      boxShadow: const [BoxShadow(color: Color(0x12FFF4D9), blurRadius: 0, offset: Offset(0, 1))],
                    ),
                    child: Center(child: Tx('No', size: 7, weight: FontWeight.w800, ls: 1.1, color: F.textMid)),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ]);
    }
    // EL RANGO — grabado en la mesa
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SheetChrome(),
      _RangoForm(app: app, m: m, rango: rango),
    ]);
  }

  Widget _row(String ico, String b, String span, VoidCallback onTap, {bool danger = false}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 5),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(begin: Alignment(-1, -.3), end: Alignment(1, .3), colors: [Color(0xB81C1711), Color(0xA812100C)]),
          border: Border.all(color: danger ? const Color(0x42FF5A3C) : FColors.emberAt(0.14)),
          boxShadow: [
            BoxShadow(color: Color(0x12FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
            BoxShadow(color: FColors.scrim(0.45), blurRadius: 0, offset: Offset(0, -1)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: danger ? const Color(0x12FF5A3C) : FColors.emberAt(0.06), // v4.8 · hex de 8 dígitos (el de 9 era OPACO y tapaba el icono)
              border: Border.all(color: danger ? const Color(0x4DFF5A3C) : FColors.emberAt(0.2)),
            ),
            child: Center(child: svg(ico, color: danger ? const Color(0xFFE07A6A) : F.amber)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx(b, size: 9.5, weight: FontWeight.w900, ls: 1.6, height: 1.15, color: danger ? const Color(0xFFE8A79B) : F.cream),
              const SizedBox(height: 2.5),
              Tx(span, size: 7, weight: FontWeight.w700, ls: 1.1, color: F.textLow, height: 1.5),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _RangoForm extends StatefulWidget {
  final AppState app;
  final TMember m;
  final String rango;
  const _RangoForm({required this.app, required this.m, required this.rango});
  @override
  State<_RangoForm> createState() => _RangoFormState();
}

class _RangoFormState extends State<_RangoForm> {
  late final TextEditingController _c = TextEditingController(text: widget.rango);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0x990E0C09),
        border: Border.all(color: FColors.emberAt(0.24)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx('EL RANGO DE ${widget.m.name.toUpperCase()} — GRABADO EN LA MESA', size: 7.4, weight: FontWeight.w900, ls: 1.8, color: F.amber),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 34,
              child: TextField(
                controller: _c,
                maxLength: 14,
                style: const TextStyle(fontFamily: F.fontUi, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: F.cream),
                decoration: InputDecoration(
                  counterText: '',
                  isDense: true,
                  hintText: 'P. EJ. EL GUARDIÁN',
                  hintStyle: const TextStyle(color: F.textDim, fontSize: 10, letterSpacing: 1.2),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 11),
                  filled: true,
                  fillColor: const Color(0xCC0A0806),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: FColors.emberAt(0.3))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: FColors.goldAt(0.6))),
                ),
                onSubmitted: (v) {
                  final val = v.trim().toUpperCase();
                  app.mmRangoApply(widget.m.id, val);
                  if (val.isEmpty) app.tcToast('SU RANGO SE BORRA · VUELVE A SER DE LA MESA');
                  app.closeTribuSheet();
                },
              ),
            ),
          ),
          const SizedBox(width: 7),
          TpChg('Grabar', onTap: () {
            final val = _c.text.trim().toUpperCase();
            app.mmRangoApply(widget.m.id, val);
            if (val.isEmpty) app.tcToast('SU RANGO SE BORRA · VUELVE A SER DE LA MESA');
            app.closeTribuSheet();
          }),
        ]),
        const SizedBox(height: 7),
        Tx.rich('SU TÍTULO, SU SITIO — ', const [TextSpan(text: 'LO VERÁ TODA LA MESA', style: TextStyle(color: F.amber))],
            size: 6.8, weight: FontWeight.w700, ls: 1.2, color: F.textLow),
      ]),
    );
  }
}

// ═══ LA FICHA DEL FUEGO — el miembro (openSheet + tcStoryHTML) ═══
// v4.4 · RECONSTRUIDA AL CANON letra a letra:
//  · EL HERO ES UN FLEX ROW (canon .tc-sh-hero: display:flex;
//    align-items:center; gap:15px) — antes era un Stack de 128px: la
//    historia (~190px) se derramaba por debajo y se MONTABA sobre el
//    nombre y el botón (la captura del dueño: spark «al nivel de
//    MARTA», texto solapado, botón cortado por el borde).
//  · LA LLAMA a su talla canónica: duel-flame ES mini (S=3.15·ring,
//    baseY .90, 33ms) con el TOPE de 118px del CSS (max-width/height)
//    — antes medía 3.7·ring sin tope: la «llama enorme» de la queja.
//  · TODAS las animaciones del canon, que faltaban por completo:
//    PRENDE 700ms (ev .04→tgt, jamás aparece ya encendida), sh2hi .58s
//    (el altar prende con flash), sh2ember 2.4s∞ (el lecho respira),
//    tcNumIn .5s rebote delay .12s, tcBarW .8s delay .34s, tcStatIn
//    .5s delay .26s, tcSparkIn .5s/barra delay .22+.05·i,
//    tcTodayBreath 2.6s∞ y tcCtaEmber 2.8s∞ (rey).
//  · La losa: inset 8px (canon .tc-sheet left/right:8), padding
//    6·20·16, borde rgba(255,181,61,.30), subida .42s cúbica.
class MemberSheet extends StatefulWidget {
  final AppState app;
  final TribuLocal local;
  final List<TMember> seats;
  const MemberSheet({super.key, required this.app, required this.local, required this.seats});

  @override
  State<MemberSheet> createState() => _MemberSheetState();
}

class _MemberSheetState extends State<MemberSheet>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
    _ember = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
    _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();
  }

  // — entrada: un solo reloj de 1.2s que lleva TODAS las ventanas —
  late final AnimationController _in;
  // — infinitos del canon —
  late final AnimationController _ember; // sh2ember
  late final AnimationController _breath; // tcTodayBreath
  AnimationController? _ctaE; // tcCtaEmber — solo el REY
  AnimationController? _prendeC; // PRENDE 700ms (canon openSheet)

  static double _win(double t, double a, double b) => clampN((t - a) / (b - a), 0, 1).toDouble();
  static const Cubic _bounce = Cubic(.34, 1.4, .5, 1);
  static const Cubic _ease = Cubic(.22, .9, .32, 1);

  @override
  void dispose() {
    _in.dispose();
    _ember.dispose();
    _breath.dispose();
    _ctaE?.dispose();
    _prendeC?.dispose();
    super.dispose();
  }

  /// PRENDE (canon openSheet, 700ms ease-out cuadrático): la llama NACE a
  /// ev .04 y sube — jamás aparece ya encendida.
  void _startPrende(FlameInstance inst) {
    _prendeC?.dispose();
    _prendeC = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _prendeC!.addListener(() {
      final tgt = evoToday(_m.today.toDouble());
      final u = _prendeC!.value.clamp(0.0, 1.0);
      inst.setEv(.04 + (tgt - .04) * (1 - math.pow(1 - u, 2)));
    });
    _prendeC!.forward();
  }

  TMember get _m {
    final idx = widget.app.memberIdx ?? 1;
    final seats = widget.seats;
    return (idx >= 0 && idx < seats.length) ? seats[idx] : seats.first;
  }

  void _give(TMember m) {
    widget.app.closeTribuSheet();
    widget.app.giveLena(m);
    widget.app.tcToast(
        _kToasts[DateTime.now().second % _kToasts.length].replaceAll('{name}', m.name.toUpperCase()));
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final m = _m;
    final col = flameRingColor(m.today.toDouble());
    final canCTA = !m.you && app.tbLena == 'pendiente';
    final given = app.tbLena == 'dada' && !m.you;
    final rey = m.id == 'ainhoa';
    final ring = (46 + tallaOf(m.today.toDouble()) * 2 + (m.today >= 90 ? 2 : 0)).roundToDouble();
    if (rey && _ctaE == null) {
      _ctaE = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();
    }

    return SheetUp(
      onClose: app.closeTribuSheet,
      x: SheetXKind.glass, // canon .tc-sh-x: top 20 · right 10
      xTop: 20,
      xRight: 10,
      // v4.8 · SE SUBE ENTERA: el contenido (altar+historia+acto) pedía
      // más que .47·851=400 y la ficha quedaba a medias con scroll raro.
      // Techo .58 (494px): la ficha muestra TODO de un vistazo — el canon
      // no tiene scroll interno en hojas (QA: cero scroll).
      maxH: .58,
      // v5 · CANON EXACTO: .tc-sheet{left:8;right:8} cuelga de .PHONE
      // (padding 11) → en coords de pantalla: x de -3 a 374 y bottom
      // 11px POR DEBAJO (el mismo sangrado que la tabbar). Antes inset
      // 8 en pantalla: toda la hoja leía 11px a la derecha.
      inset: -3,
      bleed: 11,
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      deco: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        gradient: const LinearGradient(colors: [Color(0xFD181410), Color(0xFD0F0D0A)]),
        border: Border(
          top: BorderSide(color: FColors.emberAt(0.3)),
          left: BorderSide(color: FColors.emberAt(0.3)),
          right: BorderSide(color: FColors.emberAt(0.3)),
        ),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.55), blurRadius: 50, offset: Offset(0, -18)),
          BoxShadow(color: FColors.emberAt(0.1), blurRadius: 24, offset: Offset(0, -2)),
          BoxShadow(color: Color(0x24FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
        ],
      ),
      // v4.4 · TODOS los K se calculan DENTRO del builder del AnimatedBuilder:
      // fuera, quedaban congelados al primer build y la cascada entera se
      // quedaba a opacity 0 (la lección del _SeatIn, aplicada a la ficha).
      child: AnimatedBuilder(
        animation: Listenable.merge([_in, _ember, _breath, if (_ctaE != null) _ctaE!]),
        builder: (context, _) {
          final inT = _in.value;
          // ventanas del canon
          final numK = _bounce.transform(_win(inT, .12, .62)); // tcNumIn .5s d.12
          // v5 · el rebote del canon VIVE en la escala; la opacidad se
          // acota (el cubic 1.4 SOBREPASA 1 y Opacity lo exige ≤1)
          final numOp = numK.clamp(0.0, 1.0);
          final statK = _ease.transform(_win(inT, .26, .76)); // tcStatIn .5s d.26
          final barK = _ease.transform(_win(inT, .34, 1.14)); // tcBarW .8s d.34
          final igK = _win(inT, 0, .58); // sh2hi .58s
          final igEase = Curves.easeOut.transform(igK);
          final flash = math.sin(math.pi * igK); // brillo 1.85 en el 55%
          final bedT = _ember.value; // sh2ember: .75↔1
          final bedOp = .75 + .25 * (math.sin(math.pi * bedT) * math.sin(math.pi * bedT));
          final disp = math.min(ring * 3.7, 118.0); // el tope 118 del CSS (lienzo duel 3.7·ring)

          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // grab dorado (canon .tc-sh-grab 18px · span 38×4 ·255,213,102/.35).
            // v1.5 · el × vive en la LOSA (SheetUp.x): aquí su caja caía
            // 22px FUERA del Stack de 18px — el hitTest moría y el botón
            // era FANTASMA para el dedo.
            SizedBox(
              height: 18,
              child: Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: const Color(0x59FFD566)),
                ),
              ),
            ),
            // EL ALTAR + LA HISTORIA — canon .tc-sh-hero: flex, center, gap 15
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 104,
                    child: Column(children: [
                      // .tc-sh-av 104×116 + sh2hi (.58s): TODO el altar nace
                      SizedBox(
                        width: 104,
                        height: 116,
                        child: Opacity(
                          opacity: math.min(1, igK / .55),
                          child: Transform.translate(
                            offset: Offset(0, 18 * (1 - igEase)),
                            child: Transform.scale(
                              scale: .55 + .45 * igEase,
                              child: Stack(clipBehavior: Clip.none, children: [
                                // ::before — el halo que respira con su HOY (172@46%)
                                Positioned(left: (104 - 172) / 2, top: 116 * .46 - 86, child: Blob(172, 172, col.withValues(alpha: .55), opacity: .18 + clampN(m.today, 0, 100) * .0055, fade: .66)),
                                // ::after — el lecho de brasas (88×18, bottom 3, sh2ember 2.4s∞)
                                Positioned(left: (104 - 88) / 2, bottom: 3, child: Blob(88, 18, col.withValues(alpha: .38), opacity: bedOp, fade: .7)),
                                // la llama viva — duel: lienzo 3.7·ring (canon 8573), tope
                                // 118 del CSS. v4.8 · DOS bug muertos:
                                // (1) el lienzo del canon es 3.7·ring, no 3.15 (medido: Marta
                                //     natural 200×200 con ring 54);
                                // (2) Transform.scale sin alignment escalaba desde el CENTRO
                                //     pero el Positioned clavaba la esquina SUP-IZQ como si ya
                                //     estuviera escalado → la llama se iba hasta 29px a la
                                //     derecha y abajo de su sitio («descentrada del todo»).
                                //     alignment topLeft: la esquina escalada ES la posicionada.
                                Positioned(
                                  left: 52 - disp / 2,
                                  top: 58 - .54 * disp,
                                  child: Transform.scale(
                                    scale: disp / (ring * 3.7),
                                    alignment: Alignment.topLeft,
                                    child: SizedBox(
                                      width: ring * 3.7,
                                      height: ring * 3.7,
                                      child: FlameView(
                                        spec: FlameSpec(ring: ring, seed: m.seed, ev: .04, duel: true, mini: true),
                                        onMounted: _startPrende,
                                      ),
                                    ),
                                  ),
                                ),
                                // el flash del 55% (brightness 1.85 + drop-shadow)
                                Positioned.fill(child: IgnorePointer(child: Blob(172, 172, FColors.gold, opacity: .9 * flash, fade: .6))),
                              ]),
                            ),
                          ),
                        ),
                      ),
                      // tc-sh-num 24px + tcNumIn (rebote, delay .12)
                      Transform.translate(
                        offset: Offset(0, 8 * (1 - numK)),
                        child: Transform.scale(
                          scale: .8 + .2 * numK,
                          child: Opacity(
                            opacity: numOp,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Tx('${m.today}', family: F.fontNum, size: 24, weight: FontWeight.w400, ls: .5, height: 1, color: const Color(0xFFFFF6E3),
                                  shadows: [Shadow(color: col.withValues(alpha: .6), blurRadius: 20), Shadow(color: FColors.scrim(0.6), offset: Offset(0, 2), blurRadius: 8)]),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Tx('FUEGO DE HOY', size: 6.5, weight: FontWeight.w900, ls: 2.2, color: F.amber),
                    ]),
                  ),
                  const SizedBox(width: 15),
                  // v5 · CANON: la columna derecha mide 190.7 (137→327.7 en
                  // pantalla) — con padding-right 27 el RÉCORD, el rango y el
                  // TOPE besan su borde derecho como en el HTML.
                  Expanded(child: Padding(padding: const EdgeInsets.only(right: 27), child: _story(m, statK, barK))),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Center(child: Tx(m.name, family: F.fontDisplay, size: 23, weight: FontWeight.w400, ls: 2, height: 1, color: F.cream)),
            const SizedBox(height: 5),
            Center(child: Tx(m.line, size: 9, weight: FontWeight.w700, ls: 1, height: 1.2, color: F.textLow)),
            // EL ACTO — un solo botón, o su eco
            if (canCTA)
              rey
                  ? Column(children: [
                      const SizedBox(height: 9),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        SizedBox(width: 8, height: 8, child: svg(kIcCheck, color: F.gold)),
                        const SizedBox(width: 5),
                        Tx('TE LA ECHÓ HOY — LA LEÑA SE DEVUELVE', size: 7.2, weight: FontWeight.w900, ls: 1.8, color: FColors.goldAt(0.92)),
                      ]),
                      const SizedBox(height: 9),
                      _cta('DEVOLVER LA LEÑA A ${m.name.toUpperCase()}', rey: true, onTap: () => _give(m)),
                      const SizedBox(height: 8),
                      Tx('+1 A SU FUEGO · +1 A LA GUERRA', size: 7, weight: FontWeight.w900, ls: 1.6, height: 1.2, color: FColors.emberAt(0.52)),
                    ])
                  : Column(children: [
                      const SizedBox(height: 14),
                      _cta('ECHAR LEÑA A ${m.name.toUpperCase()}', onTap: () => _give(m)),
                      const SizedBox(height: 8),
                      Tx('+1 A SU FUEGO · +1 A LA GUERRA', size: 7, weight: FontWeight.w900, ls: 1.6, color: FColors.emberAt(0.52)),
                    ])
            else if (given)
              Container(
                height: 44,
                margin: const EdgeInsets.only(top: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: FColors.emberAt(0.09),
                  border: Border.all(color: FColors.emberAt(0.34)),
                  boxShadow: [BoxShadow(color: FColors.flameAt(0.08), blurRadius: 18, spreadRadius: 0, offset: Offset(0, 0))],
                ),
                child: Center(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(width: 12, height: 12, child: svg(kIcCheck, color: F.gold)),
                    const SizedBox(width: 8),
                    Tx('LEÑA DADA · A ${app.tbGivenTo ?? ''}', size: 9, weight: FontWeight.w800, ls: 1.4, color: F.textMid),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }

  Widget _cta(String label, {bool rey = false, required VoidCallback onTap}) {
    final ctaE = _ctaE;
    final glow = rey && ctaE != null ? .52 + .14 * math.sin(math.pi * 2 * ctaE.value) : .36;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        foregroundDecoration: BoxDecoration(
          // canon: linear-gradient(180deg, rgba(255,255,255,.5) 0%, transparent 44%)
          // ENCIMA del gradiente de oro — dos capas, no una mezclada
          borderRadius: BorderRadius.all(Radius.circular(12)),
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            stops: [0, .44],
            colors: [FColors.mist(0.5), Colors.transparent],
          ),
        ),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          gradient: const LinearGradient(
            begin: Alignment(-0.06, -1), end: Alignment(0.06, 1), // 173deg
            stops: [0, .4, .74, 1],
            colors: [Color(0xFFFFE9B8), FColors.gold, Color(0xFFF0A83A), Color(0xFFC9932A)],
          ),
          border: Border.all(color: const Color(0xFF8A5426)),
          boxShadow: [
            BoxShadow(color: FColors.flameAt(0.36).withValues(alpha: glow), blurRadius: rey ? 30 : 24, offset: const Offset(0, 9)),
            if (rey) ...[
              BoxShadow(color: FColors.goldAt(0.3), blurRadius: 26),            ],
            BoxShadow(color: FColors.scrim(0.42), blurRadius: 6, offset: Offset(0, 2)),            BoxShadow(color: FColors.mist(0.8), blurRadius: 0, offset: Offset(0, 1)),          ],
        ),
        child: Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Transform.translate(
              offset: const Offset(0, -1),
              child: Opacity(opacity: .88, child: svg(svgFlameDark, w: 13, h: 15)),
            ),
            const SizedBox(width: 9),
            Tx(label, size: 10, weight: FontWeight.w800, ls: 2.6, color: TC.ink),
          ]),
        ),
      ),
    );
  }

  // — LA HISTORIA: racha héroe · LA HOGUERA · chispa 7 · momentum —
  Widget _story(TMember m, double statK, double barK) {
    final last7 = m.last7.toList();
    if (last7.isNotEmpty) last7[last7.length - 1] = m.today;
    final best = m.best;
    final yd = m.yday;
    final d = m.today - yd;
    final (momCls, momTxt) = m.today == 0
        ? ('risk', 'HOY SIN ENCENDER')
        : (d > 0 ? ('win', '+$d VS AYER') : (d < 0 ? ('risk', '\u2212${-d} VS AYER') : ('', 'IGUAL QUE AYER')));
    final sRec = m.sRec;
    final w = math.min(100, (m.streak / math.max(sRec, 1) * 100).round());
    final tribe = widget.seats;
    final tot = tribe.fold<int>(0, (a, x) => a + clampN(x.today, 0, 100).toInt());
    final share = tot > 0 ? (clampN(m.today, 0, 100) / tot * 100).round() : 0;
    final rank = tribe.where((x) => x.today > m.today).length + 1;
    final inT = _in.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // la racha héroe
      Row(children: [
        svg(kIcFlameTc, w: 14, h: 16, color: F.gold),
        const SizedBox(width: 8),
        Tx('${m.streak}', family: F.fontNum, size: 25, weight: FontWeight.w400, ls: .5, height: 1, color: F.gold, shadows: [Shadow(color: FColors.emberAt(0.5), blurRadius: 15)]),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx('DÍAS', size: 6.5, weight: FontWeight.w900, ls: 1.4, color: F.textLow, height: 1.6),
          Tx('ARDIENDO', size: 6.5, weight: FontWeight.w900, ls: 1.4, color: F.textLow, height: 1.6),
        ]),
        const Spacer(),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Tx('RÉCORD', size: 5.8, weight: FontWeight.w900, ls: 1.1, color: F.textDim, height: 1.6),
          Tx('${sRec}D', size: 5.8, weight: FontWeight.w900, ls: 1.1, color: F.textDim, height: 1.6),
        ]),
      ]),
      const SizedBox(height: 7),
      // la barra hacia el récord (tcBarW .8s d.34)
      SizedBox(
        height: 3,
        child: Stack(children: [
          Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(2), color: FColors.emberAt(0.1))),
          FractionallySizedBox(
            widthFactor: (w / 100) * barK,
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(colors: [FColors.emberAt(0.4), FColors.gold]),
                boxShadow: [BoxShadow(color: FColors.emberAt(0.4).withValues(alpha: .4), blurRadius: 7)],
              ),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      // LA HOGUERA (tcStatIn .5s d.26: op 0→1, translateX 16→0)
      Opacity(
        opacity: statK,
        child: Transform.translate(
          offset: Offset(16 * (1 - statK), 0),
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              gradient: LinearGradient(colors: [FColors.emberAt(0.09), FColors.emberAt(0.03)]),
              border: Border.all(color: FColors.emberAt(0.32)),
              boxShadow: const [BoxShadow(color: Color(0x12FF8C28), blurRadius: 14), BoxShadow(color: Color(0x14FFE9B8), blurRadius: 0, offset: Offset(0, 1))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                svg(kIcFlameTc, w: 9, h: 10, color: F.amber),
                const SizedBox(width: 5),
                Expanded(child: Tx('${m.you ? 'TU' : 'SU'} PARTE DE LA HOGUERA', size: 6, weight: FontWeight.w900, ls: .9, color: F.textLow)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    color: FColors.goldAt(0.09),
                    border: Border.all(color: FColors.goldAt(0.28)),
                    boxShadow: [BoxShadow(color: FColors.goldAt(0.18).withValues(alpha: .18), blurRadius: 9)],
                  ),
                  child: Tx('$rankº DE ${tribe.length}', family: F.fontNum, size: 8.5, weight: FontWeight.w400, ls: .5, color: F.gold),
                ),
              ]),
              const SizedBox(height: 6),
              // la barra SEGMENTADA de la tribu
              SizedBox(
                height: 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: Row(children: [
                    for (final x in tribe)
                      Flexible(
                        flex: math.max(1, tot > 0 ? (clampN(x.today, 0, 100) / tot * 100).round() : 1),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: .75),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(1.5),
                            gradient: ((x.you && m.you) || (!x.you && x.id == m.id))
                                ? const LinearGradient(colors: [FColors.gold, FColors.flame])
                                : (x.today == 0 ? null : LinearGradient(colors: [FColors.flameAt(0.5), Color(0x42FF781E)])),
                            color: x.today == 0 ? const Color(0x298C8779) : null,
                            boxShadow: ((x.you && m.you) || (!x.you && x.id == m.id)) ? [BoxShadow(color: FColors.emberAt(0.75).withValues(alpha: .75), blurRadius: 8)] : null,
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 5),
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Tx('$share%', family: F.fontNum, size: 15, weight: FontWeight.w400, ls: .5, height: 1, color: const Color(0xFFFFF6E3), shadows: [Shadow(color: FColors.emberAt(0.55), blurRadius: 12)]),
                const SizedBox(width: 5),
                Flexible(
                  child: Tx('DEL FUEGO DE HOY · $tot JUNTOS',
                      size: 6, weight: FontWeight.w900, ls: .9, color: F.textDim,
                      overflow: TextOverflow.ellipsis),
                ),
              ]),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 7),
      // la chispa de 7 días (tcSparkIn .5s/barra d.22+.05·i + today breath)
      SizedBox(
        height: 33, // v5 · canon .tc-st-spark{height:33}
        child: Stack(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (int i = 0; i < last7.length; i++)
              Expanded(
                child: _SparkBar(
                  // v5 · canon: h = 33·v/100 (medido 24.4 para 74)
                  h: math.max(3, 33 * clampN(last7[i], 0, 100) / 100),
                  isToday: i == last7.length - 1,
                  isOff: last7[i] == 0,
                  k: _bounce.transform(_win(inT, .22 + .05 * i, .72 + .05 * i)),
                  breath: _breath.value,
                ),
              ),
          ]),
          Positioned(
            left: 0,
            right: 0,
            top: (100 - clampN(best, 0, 100)) / 100 * 33 - 1,
            child: Container(height: 0, decoration: BoxDecoration(border: Border(top: BorderSide(color: FColors.goldAt(0.58), width: 1, style: BorderStyle.solid)))),
          ),
          Positioned(
            right: 0,
            top: (100 - clampN(best, 0, 100)) / 100 * 33 - 3,
            child: Tx('TOPE $best', family: F.fontNum, size: 7, weight: FontWeight.w400, ls: .3, color: F.gold, shadows: [Shadow(color: FColors.scrim(0.8), blurRadius: 3)]),
          ),
        ]),
      ),
      const SizedBox(height: 7),
      // el momentum VS ayer
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: momCls == 'win' ? const Color(0x146BC87C) : (momCls == 'risk' ? const Color(0x12FF5A3C) : FColors.emberAt(0.06)), // v4.8 · 8 dígitos
          border: Border.all(color: momCls == 'win' ? const Color(0x4D6BC87C) : (momCls == 'risk' ? const Color(0x4DFF5A3C) : FColors.emberAt(0.16))),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          svg(
            momCls == 'win'
                ? '<svg viewBox="0 0 10 10" width="9" height="9" fill="none"><path d="M2 6.5 5 3.5 8 6.5" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>'
                : (momCls == 'risk'
                    ? '<svg viewBox="0 0 10 10" width="9" height="9" fill="none"><path d="M2 3.5 5 6.5 8 3.5" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>'
                    : '<svg viewBox="0 0 10 10" width="9" height="9" fill="none"><path d="M2 5h6" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>'),
            color: momCls == 'win' ? F.win : (momCls == 'risk' ? const Color(0xFFFF8A72) : F.textMid),
          ),
          const SizedBox(width: 5),
          Tx(momTxt, size: 7.2, weight: FontWeight.w900, ls: 1.1, color: momCls == 'win' ? F.win : (momCls == 'risk' ? const Color(0xFFFF8A72) : F.textMid)),
        ]),
      ),
    ]);
  }
}

class _SparkBar extends StatelessWidget {
  final double h;
  final bool isToday, isOff;
  final double k;
  final double breath;
  const _SparkBar({required this.h, required this.isToday, required this.isOff, required this.k, required this.breath});

  @override
  Widget build(BuildContext context) {
    final bedOp = .45 + .4 * (math.sin(math.pi * breath) * math.sin(math.pi * breath));
    return Align(
      alignment: Alignment.bottomCenter,
      child: Transform.scale(
        scaleY: k, // canon tcSparkIn: scaleY(0)→1 desde abajo (scaleX=1)
        alignment: Alignment.bottomCenter,
        child: Opacity(
          opacity: (isToday ? k : .9 * k).clamp(0.0, 1.0), // v5 · el rebote vive en la escala
          child: Container(
            width: 9,
            height: h,
            margin: const EdgeInsets.only(right: 3.5),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(2), bottom: Radius.circular(1)),
              gradient: isToday
                  ? const LinearGradient(colors: [FColors.gold, FColors.flame])
                  : (isOff ? null : LinearGradient(colors: [FColors.flameAt(0.7), FColors.flameAt(0.22)])),
              color: isOff ? const Color(0x388C8779) : null,
              boxShadow: isToday
                  ? [BoxShadow(color: FColors.emberAt(0.55).withValues(alpha: bedOp), blurRadius: 9)]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
// ═══ EL CLAN AJENO (openClan + clanMembers) ═══
class ClanSheet extends StatelessWidget {
  final AppState app;
  final TribuLocal local;
  const ClanSheet({super.key, required this.app, required this.local});

  List<({String n, int t, bool you})> _members(WorldTribe t) {
    if (t.you) {
      return app.seatList().map((m) => (n: m.name, t: m.today, you: m.you)).toList();
    }
    int s = 7;
    for (final c in t.nm.codeUnits) {
      s = (s * 31 + c) % 997;
    }
    final n = 5 + (s % 4);
    final avg = 16 + (t.fire - 221) / (588 - 221) * 76;
    final out = <({String n, int t, bool you})>[];
    for (int i = 0; i < n; i++) {
      s = (s * 137 + 61) % 997;
      out.add((n: _kClanNames[(s * 7 + i * 11) % _kClanNames.length], t: clampN((avg + (s % 41) - 20).round(), 2, 100).toInt(), you: false));
    }
    out.sort((a, b) => b.t.compareTo(a.t));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final widx = app.clanIdx ?? 1;
    final t = WORLD[widx];
    final mem = _members(t);
    final fire = t.you ? app.warYou : (t.war ? app.warRiv : t.fire);
    final d = fire - (t.prev != 0 ? t.prev : fire);
    final wsh = ['torre', 'redondo', 'estela', 'espanol', 'punta', 'suizo', 'hexagono', 'clasico', 'cuspula', 'cuspula', 'banderin', 'iberico', 'redondo', 'hexagono', 'torre', 'estela', 'suizo', 'cuspula', 'clasico', 'punta', 'espanol', 'banderin', 'iberico', 'espanol'];
    final shape = t.you ? local.shape : wsh[widx % wsh.length];
    final wins = t.you ? app.tbWins : (widx == 0 ? 7 : (widx == 1 ? 4 : (widx == 2 ? 2 : 0)));
    final mv = d > 0 ? ('▲$d', 'VS AYER', F.gold) : (d < 0 ? ('▼${-d}', 'VS AYER', TC.hotRed) : ('=', 'VS AYER', F.textLow));
    final (huntV, huntL, huntC) = widx == 0
        ? ('LÍDER', 'DEL MUNDO', F.gold)
        : t.you
            ? ('A ${WORLD[widx - 1].fire - fire}', 'DE ${WORLD[widx - 1].nm}', F.gold)
            : t.war
                ? ('${(fire - app.warYou).abs()}', fire - app.warYou < 0 ? 'BAJO TU TRIBU' : 'SOBRE TU TRIBU', F.textLow)
                : ('A ${WORLD[widx - 1].fire - fire}', 'DE ${WORLD[widx - 1].nm}', F.cream);
    return SheetUp(
      onClose: app.closeTribuSheet,
      x: SheetXKind.glass, // v1.5 · a la LOSA: en el contenido su caja
      xTop: 3, // caía FUERA del Stack de 4px — fantasma para el dedo
      xRight: 10,
      maxH: .60,
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      deco: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        gradient: const LinearGradient(colors: [Color(0xFD181410), Color(0xFD0F0D0A)]),
        border: Border(
          top: BorderSide(color: FColors.emberAt(0.3)),
          left: BorderSide(color: FColors.emberAt(0.3)),
          right: BorderSide(color: FColors.emberAt(0.3)),
        ),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.55), blurRadius: 50, offset: Offset(0, -18)),
          BoxShadow(color: FColors.emberAt(0.1), blurRadius: 24, offset: Offset(0, -2)),
          BoxShadow(color: Color(0x24FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 4,
          child: Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: const Color(0x59FFD566)),
            ),
          ),
        ),
        // cs-head
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 62,
              height: 70,
              child: Center(child: Crest(t.crest, 56, shape: shape, verified: wins >= 3)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx(t.nm, family: F.fontDisplay, size: 18, weight: FontWeight.w400, ls: 1.6, color: F.cream, height: 1.06),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    color: t.you ? FColors.goldAt(0.12) : (t.war ? const Color(0x1AFF5A3C) : FColors.emberAt(0.08)),
                    border: Border.all(color: t.you ? FColors.goldAt(0.55) : (t.war ? const Color(0x73FF5A3C) : FColors.emberAt(0.22))),
                    boxShadow: t.you ? [BoxShadow(color: FColors.emberAt(0.22).withValues(alpha: .22), blurRadius: 12)] : null,
                  ),
                  child: Tx(t.you ? 'TU TRIBU' : (t.war ? 'EN GUERRA CONTIGO' : '#${widx + 1} DEL MUNDO'),
                      size: 6.5, weight: FontWeight.w900, ls: 1.4, color: t.you ? F.gold : (t.war ? const Color(0xFFFF8A72) : F.textLow)),
                ),
                const SizedBox(height: 5),
                Row(children: [
                  if (wins >= 3) ...[
                    SizedBox(width: 12, height: 12, child: svg(kIcCheck, color: F.gold)),
                    const SizedBox(width: 4),
                    // v4.2 · canvas 371: la línea cede antes que desbordar
                    Flexible(
                        child: Tx('SELLO DE VERIFICADO · PARA SIEMPRE',
                            overflow: TextOverflow.ellipsis,
                            size: 6.6,
                            weight: FontWeight.w900,
                            ls: 1.5,
                            color: F.gold)),
                  ] else if (t.you)
                    Tx('${math.min(app.tbWins, 3)}/3 VICTORIAS · EL SELLO SE GRABA', size: 6.6, weight: FontWeight.w900, ls: 1.5, color: F.textLow)
                  else
                    Tx('$wins VICTORIAS', size: 6.6, weight: FontWeight.w900, ls: 1.5, color: F.textLow),
                ]),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Tx('$fire', family: F.fontNum, size: 23, weight: FontWeight.w400, ls: .5, color: F.gold, shadows: [Shadow(color: FColors.emberAt(0.45), blurRadius: 16)]),
              const SizedBox(height: 3),
              Tx('FUEGOS · 7 DÍAS', size: 5.6, weight: FontWeight.w900, ls: 1.2, color: F.textDim),
            ]),
          ]),
        ),
        // cs-ctx — el marcador de temporada
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: const Color(0x73181410),
            border: Border.all(color: FColors.emberAt(0.14)),
          ),
          child: Row(children: [
            Expanded(child: _ctx('${widx + 1}', 'PUESTO EN EL MUNDO', F.cream)),
            Container(width: 1, color: FColors.emberAt(0.12)),
            Expanded(child: _ctx(mv.$1, mv.$2, mv.$3)),
            Container(width: 1, color: FColors.emberAt(0.12)),
            Expanded(child: _ctx(huntV, huntL, huntC)),
          ]),
        ),
        // cs-ms — sus miembros, su fuego de HOY
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Tx('${mem.length} MIEMBROS · SU FUEGO DE HOY', size: 6.5, weight: FontWeight.w900, ls: 1.8, color: F.amber),
        ),
        for (int i = 0; i < mem.length; i++)
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: mem[i].you ? FColors.emberAt(0.12) : null,
              borderRadius: mem[i].you ? BorderRadius.circular(7) : null,
              border: Border(bottom: BorderSide(color: FColors.emberAt(0.07))),
            ),
            child: Row(children: [
              SizedBox(
                width: 30,
                height: 30,
                child: mem[i].t == 0
                    ? const SizedBox.shrink()
                    : Stack(children: [
                        LineFlame(ring: (6 + clampN(mem[i].t, 0, 100) * .07).roundToDouble(), seed: (i * 13 + 7) % 97, ev: evoToday(mem[i].t.toDouble()), boxW: 30, baseY: 28),
                      ]),
              ),
              const SizedBox(width: 9),
              Expanded(child: Tx(mem[i].n, size: 9.5, weight: FontWeight.w700, ls: .4, color: mem[i].you ? F.cream : F.textMid)),
              if (mem[i].t == 0)
                const Tx('FRÍO', size: 6.5, weight: FontWeight.w900, ls: 1.2, color: Color(0xBFFF8A78))
              else
                Tx('${mem[i].t}', family: F.fontNum, size: 11, weight: FontWeight.w400, ls: .3, color: mem[i].you ? F.gold : F.textHi),
            ]),
          ),
      ]),
    );
  }

  Widget _ctx(String v, String l, Color c) {
    return Column(children: [
      Tx(v, family: F.fontNum, size: 14, weight: FontWeight.w400, ls: .5, color: c),
      const SizedBox(height: 3),
      Tx(l, size: 5.4, weight: FontWeight.w900, ls: 1.1, color: F.textDim),
    ]);
  }
}

// ═══ EL MURO — la vitrina del palmarés (rwOpen) ═══
class RwWall extends StatelessWidget {
  final AppState app;
  const RwWall({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    final w = app.tbWins;
    return Stack(children: [
      Positioned.fill(
        child: GestureDetector(
          onTap: app.closeTribuSheet,
          child: Container(color: const Color(0xAD050403)),
        ),
      ),
      Center(
        child: GestureDetector(
          onTap: app.closeTribuSheet,
          child: Container(
            width: 326,
            padding: const EdgeInsets.fromLTRB(18, 21, 18, 17),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(colors: [Color(0xF71F1912), Color(0xF70E0B08)]),
              border: Border.all(color: FColors.emberAt(0.3)),
              boxShadow: [
                BoxShadow(color: Color(0x1FFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                BoxShadow(color: FColors.scrim(0.62), blurRadius: 60, offset: Offset(0, 26)),
              ],
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Tx('$w',
                      family: F.fontNum,
                      size: 46,
                      weight: FontWeight.w400,
                      ls: .5,
                      color: TC.e8b04f,
                      shadows: [Shadow(color: FColors.scrim(0.72), offset: Offset(0, -1)), Shadow(color: Color(0x40FF9628), blurRadius: 22)]),
                  if (w >= 3) ...[const SizedBox(width: 9), const Seal(s: 20)],
                ]),
                const SizedBox(height: 7),
                Tx(w < 3 ? 'LUNES REINANDO · EL TERCERO GRABA EL SELLO' : (w == 3 ? 'TRES LUNES REINANDO · EL SELLO ES VUESTRO' : 'SEMANAS GANADAS · CADA UNA, UN ROMBO'),
                    size: 7.5, weight: FontWeight.w900, ls: 2.3, color: F.textMid),
                const SizedBox(height: 17),
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 15, 6, 4),
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: FColors.emberAt(0.16)))),
                  constraints: const BoxConstraints(maxHeight: 40 / 100 * 851),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 9,
                    children: [for (int i = 0; i < w; i++) const StarV('on', s: 13)],
                  ),
                ),
                const SizedBox(height: 15),
                // v4.2 · canon .rw-foot: SIN nowrap — a 290px de ancho el
                // texto largo parte en DOS líneas centradas. El Tx por
                // defecto trunca con ellipsis («EL RESTO ES L…»).
                Tx(w < 3 ? 'UN ROMBO POR LUNES REINANDO' : (w == 3 ? 'GRABADO PARA SIEMPRE' : 'LOS TRES PRIMEROS GRABARON EL SELLO · EL RESTO ES LA LEYENDA'),
                    size: 6.6, weight: FontWeight.w800, ls: 1.6, color: F.textLow,
                    maxLines: 2, overflow: TextOverflow.visible, textAlign: TextAlign.center),
              ]),
              // v1.5 · canon .rw-x: top 8 · right 10 — ENTERO dentro del
              // muro (antes top:-13: la mitad superior era fantasma).
              Positioned(
                top: 8,
                right: 10,
                child: GestureDetector(
                  key: const ValueKey('sheet-x'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    app.closeTribuSheet();
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: FColors.mist(0.04),
                      border: Border.all(color: FColors.emberAt(0.14)),
                    ),
                    child: Center(child: Tx('×', size: 15, weight: FontWeight.w400, ls: 0, color: F.textLow, family: F.fontUi)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }
}

// ═══ LA AYUDA DE ATAJOS (khBuild) ═══
class KhOverlay extends StatelessWidget {
  const KhOverlay({super.key});
  @override
  Widget build(BuildContext context) {
    const keys = [
      ['?', 'ESTA AYUDA — LOS ATAJOS DEL FUEGO'],
      ['W', 'SEMANA GANADA — puntito, sello o punto de campeón'],
      ['M', 'LA PUERTA — el perfil completo de la tribu'],
      ['S', 'SOLICITUDES — la gente que llama a la puerta'],
      ['G', 'LOS AJUSTES DEL JEFE — puerta, traspaso y templado'],
      ['P', 'LAS FICHAS — recorre a los tuyos, uno a uno'],
      ['O', 'EL OJO — abre o cierra «CÓMO VES EL FUEGO»'],
    ];
    final app = AppScope.of(context);
    return Positioned.fill(
      child: GestureDetector(
        onTap: app.closeTribuSheet,
        child: Container(
          color: const Color(0xDB060504),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Tx('LOS ATAJOS DEL FUEGO', family: F.fontDisplay, size: 19, weight: FontWeight.w400, ls: 2.5, color: F.cream, shadows: [Shadow(color: FColors.flameAt(0.35), blurRadius: 18)]),
              const SizedBox(height: 13),
              for (final k in keys)
                Container(
                  width: 250,
                  margin: const EdgeInsets.only(bottom: 13),
                  child: Row(children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 26),
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        gradient: const LinearGradient(colors: [FColors.gold, FColors.ember]),
                        boxShadow: [BoxShadow(color: FColors.emberAt(0.3), blurRadius: 8), BoxShadow(color: FColors.mist(0.5), blurRadius: 0, offset: Offset(0, 1))],
                      ),
                      child: Tx(k[0], family: F.fontNum, size: 11, weight: FontWeight.w400, ls: 0, color: TC.ink),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Tx(k[1], size: 7.8, weight: FontWeight.w800, ls: 1, color: F.textMid, height: 1.5)),
                  ]),
                ),
              const SizedBox(height: 8),
              Tx('PULSA ? O TOCA PARA CERRAR', size: 6.8, weight: FontWeight.w900, ls: 1.6, color: F.textDim),
            ]),
          ),
        ),
      ),
    );
  }
}
