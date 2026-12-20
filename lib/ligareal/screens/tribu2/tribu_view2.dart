// ═══ TU TRIBU — EL CÍRCULO DE FUEGO · vista v2 (puerto 1:1 del canon
//     FUEGO-v37.19: viewTribu markup ~7301-7486 + renderTribu/renderId/
//     renderSeats/renderWar/renderGemas/renderNav/tcScore/tcToast).
//     Se pinta cuando app.view == AppView.tribu && app.ntJoined.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart' hide svg;

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import '../../engine/flame.dart';
import 'crest.dart';
import 'tribu_forge2.dart';
import 'tribu_kit.dart';
import 'tc_arcs.dart';
import 'tribu_sheets2.dart';
import 'tribu_world2.dart';
import '../../../theme/fuego_tokens.dart';

/// Los acogidos por EL MANDO — tpAccept del canon (entran al círculo).
const kJoinedData = <String, (String, int)>{
  'ugo': ('Ugo', 100),
  'petra': ('Petra', 44),
};

/// LA MESA + EL CÍRCULO: TÚ + vivos + acogidos (tcSeatList del canon).
List<TMember> fullSeats(AppState app) {
  final list = app.seatList().toList();
  for (final id in app.tpJoined) {
    final d = kJoinedData[id];
    if (d == null) continue;
    final t = d.$2;
    list.add(TMember(id, d.$1, t, t, 1, 1, t, 13, [t], 'NUEVO · ACABA DE ENTRAR'));
  }
  return list;
}

class TribuView2 extends StatefulWidget {
  const TribuView2({super.key});
  @override
  State<TribuView2> createState() => _TribuView2State();
}

class _TribuView2State extends State<TribuView2> {
  final TribuLocal local = TribuLocal();
  final ScrollController scroll = ScrollController();
  final GlobalKey youRowKey = GlobalKey();
  int? _revealedSeat;
  String? _feedingId; // v4.5 · canon .tc-seat.feeding (LA RONDA)
  final GlobalKey<ScoreNState> _scoreKey = GlobalKey(); // tcScorePop

  /// v4.3 · EL TEATRO DE LA PIRA (canon tcIgnite/tcFirePulse/tcFlare):
  /// la pira PRENDE al entrar, LATE al recibir brasas y ARDE con la leña.
  final PyreTheater pyre = PyreTheater();

  void _openSheet(AppState app, TribuSheet s, {int? idx, int? id}) {
    setState(() => _revealedSeat = null);
    app.openTribuSheet(s, idx: idx, id: id);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    app.view; // dependencia de navegación
    return ListenableBuilder(
      listenable: Listenable.merge([app, local]),
      builder: (context, _) {
        // v4.4 · canon tcCloseSheet: al cerrar la ficha, el chip «FUEGO DE
        // HOY» del asiento se apaga (antes quedaba colgado PARA SIEMPRE).
        if (app.tribuSheet == TribuSheet.none && _revealedSeat != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _revealedSeat = null);
          });
        }
        final seats = fullSeats(app);
        final showEmpty = app.tbSeats == 'hueco' && seats.length < TC_CAP;
        return Stack(children: [
          // ── EL PASEO (scroll) ──
          Positioned.fill(
            child: SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 64, 16, 242),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _tcId(app, seats),
                if (app.tcGemasOn) StaggerIn(delay: .1, child: _tcGemas(app, seats)),
                _stageAndWar(app, seats, showEmpty),
                WorldSection(app: app, local: local, youRowKey: youRowKey, onClan: (i) => _openSheet(app, TribuSheet.clan, idx: i)),
                // v31.7-r2 · LA PUERTA MANDA: el código vive SOLO en la privada
                if (app.tpPrivacy == 'privada') _tcCode(app),
                _tcBench(app),
              ]),
            ),
          ),
          // ── LA TARJETA DEL MUNDO (renderNav) ──
          Positioned(left: 10, right: 10, bottom: 78, child: _tcNav(app)),
          // ── EL TOAST ──
          if (app.tcToastOn)
            Positioned(
              left: 0,
              right: 0,
              bottom: 178,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: const Color(0xF5181510),
                    border: Border.all(color: FColors.emberAt(0.45)),
                    boxShadow: [
                      BoxShadow(color: FColors.scrim(0.55), blurRadius: 44, offset: Offset(0, 18)),                      BoxShadow(color: FColors.emberAt(0.14).withValues(alpha: .14), blurRadius: 30),
                    ],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0xFFFFF3D9), FColors.ember, FColors.flame]),
                        boxShadow: [BoxShadow(color: FColors.emberAt(0.9), blurRadius: 10)],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tx(app.tcToastMsg, size: 9, weight: FontWeight.w900, ls: 1.6, color: F.gold),
                  ]),
                ),
              ),
            ),
          // ── OVERLAYS ──
          _sheet(app),
        ]);
      },
    );
  }

  // ═══ A2 · LA IDENTIDAD ÉPICA (renderId) ═══
  Widget _tcId(AppState app, List<TMember> seats) {
    final pending = app.tbLena == 'pendiente';
    // v4.3 · .stagger (canon 879): la identidad ENTRA — opacity 0→1,
    // translateY 14→0, .5s cubic(.22,.9,.32,1), delay .05s
    return StaggerIn(
      delay: .05,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openSheet(app, TribuSheet.tp),
      child: Padding(
        // canon .tc-id: margin-top 6 · padding 2px 8px 4px
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
        child: Column(children: [
          // tc-tit: escudo + nombre + sello (gap 10)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            // EL ESCUDO (botón tc-crest 42×42: abre LA HERRERÍA)
            GestureDetector(
              onTap: () => _openSheet(app, TribuSheet.forge),
              child: SizedBox(
                width: 42,
                height: 42,
                child: Stack(clipBehavior: Clip.none, children: [
                  Center(
                    child: Crest(local.motif, 34,
                        shape: local.shape,
                        verified: app.tbWins >= 3,
                        tint: local.tint,
                        img: local.img,
                        div: local.div,
                        filo: local.filo,
                        timbre: local.timbre),
                  ),
                  if (app.tpReqs.isNotEmpty)
                    Positioned(
                      top: -3,
                      right: -1,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 14),
                        height: 14,
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(7)),
                          gradient: RadialGradient(center: Alignment(-.24, -.4), colors: [Color(0xFFFFE9B8), FColors.ember, Color(0xFFE0811F)]),
                          boxShadow: [BoxShadow(color: FColors.emberAt(0.7), blurRadius: 9)],
                        ),
                        child: Tx('${app.tpReqs.length}', family: F.fontNum, size: 8, weight: FontWeight.w700, ls: 0, color: TC.ink),
                      ),
                    ),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            // el nombre (Bebas tallada en oro · fitTcName: la palabra jamás se parte)
            Flexible(
                              child: FittedBox(
                fit: BoxFit.scaleDown,
                // v4.4 · canon .tc-id h2: 27px Bebas CREAM ls2.2 con glow
                // 0 0 24px rgba(255,170,60,.30) — el ORO tallado es la
                // variante «nombre que resplandece» (opción, OFF por defecto).
                child: Tx(
                  app.tribeName,
                  family: F.fontDisplay,
                  size: local.tipo == 'casa' ? 24 : 27,
                  ls: local.tipo == 'casa' ? .8 : 2.2,
                  color: F.cream,
                  shadows: const [Shadow(color: Color(0x4DFFAA3C), blurRadius: 24)],
                ),
              ),
            ),
            if (app.tbWins >= 3) ...[const SizedBox(width: 7), const Seal()],
          ]),
          // la regla ceremonial (hairline + diamante llama)
          // la regla ceremonial: margin-top 8
          SizedBox(
            width: 158,
            child: Stack(clipBehavior: Clip.none, children: [
              Container(
                height: 1,
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.transparent, FColors.emberAt(0.42), FColors.emberAt(0.42), Colors.transparent], stops: [.0, .22, .78, 1]),
                ),
              ),
              // v4.3 · LA LLAMA DE LA REGLA A SU TALLA (canon .tc-rule::after):
              // 7×8.5 EXACTAS centradas en la línea (left:50% top:50%
              // translate(-50%,-50%)) — sin tamaño de widget, flutter_svg la
              // pintaba a 24×28 (viewBox) y TAPABA la estrella central del
              // palmarés (la «llama delante de las estrellas» del dueño).
              // Con su drop-shadow(0 0 5px rgba(255,181,61,.8)).
              Positioned(
                left: 79 - 8.5,
                top: 8.5 - 8.5,
                child: Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [FColors.emberAt(0.7), FColors.emberAt(0.35), FColors.emberAt(0.0)], stops: [0, .5, 1]),
                  ),
                ),
              ),
              Positioned(
                left: 79 - 3.5,
                top: 8.5 - 4.25,
                child: SvgPicture.string(
                  '<svg viewBox="0 0 24 28" width="7" height="8.5"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="#FFD166"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="#FFF3D9"/></svg>',
                  width: 7,
                  height: 8.5,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          TcDots(wins: app.tbWins, onTapPts: () => app.openTribuSheet(TribuSheet.rw)),
          if (pending) ...[
            const SizedBox(height: 5), // canon .tc-state margin-top 5
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final i = seats.indexWhere((m) => m.id == 'ainhoa');
                if (i >= 0) _openSheet(app, TribuSheet.member, idx: i);
              },
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(center: Alignment(-.3, -.3), colors: [Color(0xFFFFF3D9), FColors.ember, FColors.flameAt(0.0)], stops: [0, .55, .78]),
                    boxShadow: [BoxShadow(color: FColors.emberAt(0.85), blurRadius: 8)],
                  ),
                ),
                Tx.rich('DEMO · AINHOA TE LA ECHÓ HOY · ', const [TextSpan(text: 'DEVUÉLVELA', style: TextStyle(color: F.gold))],
                    size: 9.5, weight: FontWeight.w900, ls: 2.1, color: F.textLow),
              ]),
            ),
          ],
        ]),
      ),
      ),
    );
  }

  // ═══ LA BANDA DE LAS TRES GEMAS (renderGemas) ═══
  Widget _tcGemas(AppState app, List<TMember> seats) {
    final burning = seats.where((m) => m.today > 0).length;
    final legacy = 28650 + (app.tbLena == 'dada' ? 1 : 0);
    final pct = tcPct();
    Widget cell(String ico, String k, String v, String? em, {bool hero = false}) {
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          padding: const EdgeInsets.fromLTRB(3, 7, 3, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: hero ? null : const Color(0x8C0D0B08),
            gradient: hero
                ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x1AFF9628), Color(0x05FF9628)])
                : null,
            border: Border.all(color: hero ? FColors.emberAt(0.28) : FColors.emberAt(0.1)),
          ),
          child: Column(children: [
            SizedBox(
              height: 14,
              child: Center(child: svg(ico, w: hero ? 14 : 13, h: hero ? 15 : 14)),
            ),
            const SizedBox(height: 2),
            Tx(k, size: 6.6, weight: FontWeight.w900, ls: 1.7, color: hero ? const Color(0xBFFFDF9E) : F.textDim),
            const SizedBox(height: 2),
            Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Tx(v,
                  family: F.fontNum,
                  size: hero ? 21 : 19,
                  weight: FontWeight.w400,
                  ls: .5,
                  color: hero ? F.gold : TC.e8b04f,
                  shadows: hero
                      ? const [Shadow(color: Color(0x66FF9628), blurRadius: 14)]
                      : [Shadow(color: FColors.scrim(0.7), offset: Offset(0, -1)), Shadow(color: Color(0x29FFE9B8), offset: Offset(0, 1))]),
              if (em != null)
                Padding(
                  padding: const EdgeInsets.only(left: 1),
                  child: Tx(em, family: F.fontNum, size: 10, weight: FontWeight.w400, ls: 0, color: hero ? FColors.goldAt(0.8) : F.textLow),
                ),
            ]),
          ]),
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: FColors.emberAt(0.17)),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, .55, 1],
          colors: [Color(0xFF292019), Color(0xFF1B150D), Color(0xFF151009)],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x24FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
          BoxShadow(color: FColors.scrim(0.55), blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: Row(children: [
        cell(kSvgFlameLine.replaceAll('width="10" height="11.5"', 'width="12" height="14"'), 'ARDIENDO', '$burning', '/$TC_CAP'),
        cell(kGPodium, 'SUPERAS AL', '$pct', '%', hero: true),
        cell(kGHoguera, 'JUNTOS', fmtNum(legacy), null),
      ]),
    );
  }

  // ═══ A1 · EL CÍRCULO + A3 · LA GUERRA (el margen -28 del escenario) ═══
  Widget _stageAndWar(AppState app, List<TMember> seats, bool showEmpty) {
    final war = _tcWar(app);
    // v4.2 · canon .tc-stage{margin:10px auto -28px} — el escenario se
    // centra con AUTO al ANCHO REAL del contenido (16 de padding). Antes
    // el left asumía un content de 365 (solo válido a 393dp): en cualquier
    // otro ancho el círculo entero quedaba ~13px descentrado a la derecha
    // («los fuegos mal puestos» del dueño). LayoutBuilder = auto de verdad.
    return LayoutBuilder(builder: (context, c) {
      return Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: (c.maxWidth - 330) / 2,
          top: 10,
          child: _tcStage(app, seats, showEmpty),
        ),
        Padding(padding: const EdgeInsets.only(top: 10 + 330 - 28 + 16), child: war),
      ]);
    });
  }

  Widget _tcStage(AppState app, List<TMember> seats, bool showEmpty) {
    final n = math.min(TC_CAP, seats.length + (showEmpty ? 1 : 0));
    final r = n >= 8 ? 112.0 : 114.0;
    final seatsPaint = <Widget>[
      for (int i = 0; i < seats.length && i < n; i++) _seat(app, seats[i], i, n, r, feeding: _feedingId == seats[i].id),
      if (showEmpty) _emptySeat(n, r),
    ];
    // v4.5 · tcStageIn (canon 2796): el círculo NACE — opacity 0→1,
    // scale .94→1, .7s cubic(.22,.9,.32,1).
    return StageIn(
      child: SizedBox(
      width: 330,
      height: 330,
      child: Stack(clipBehavior: Clip.none, children: [
        // v4.4 · LAS TRES LUCES AL CANON EXACTO: el Blob genérico moría al
        // 100% de su radio y «quemaba» los asientos vecinos (NAL e IKER
        // difuminados por el resplandor). El canon muere en .63/.68/.74.
        // (1) la luz CAE (tc-seats::before): radial(circle at 50% 47%,
        //     .085 → .03@44% → 0@63%), caja inset -16 (362) r≈192
        Positioned(
            left: -16,
            top: -16,
            child: CanonRadial(
              362, 362, Offset(181, 170.1), 191.9,
              [Color(0x1AFF9628), Color(0x0DFF781E), Colors.transparent],
              [0, .44, .63],
            )),
        // (2) tc-halo — 256×256 al 52% (regla 3480 GANA a la 2799):
        //     radial(circle, .17 → .05@46% → 0@68%) + tcHalo 5.6s
        //     (op .7↔1, scale 1↔1.055)
        Positioned(
          left: (330 - 256) / 2,
          top: 330 * .52 - 128,
          child: _Breath(
            period: 5600,
            minOp: .7,
            scaleAmp: .055,
            child: CanonRadial(
              256, 256, Offset(128, 128), 128,
              [Color(0x2BFF960F), Color(0x0DFF6E1E), Colors.transparent],
              [0, .46, .68],
            ),
          ),
        ),
        // (3) tc-ground (regla 3489 GANA): 168×30 @51.6%, elipse .36→.12@55%→0@74%
        //     + tcGround 2.6s (op .8↔1)
        Positioned(
          left: (330 - 168) / 2,
          top: 330 * .516,
          child: _Breath(
            period: 2600,
            minOp: .8,
            child: CanonRadial(
              168, 30, Offset(84, 15), 84,
              [Color(0x59FF781E), Color(0x1FC84614), Colors.transparent],
              [0, .55, .74],
              ellipse: true,
            ),
          ),
        ),
        // tc-orbit — la línea fina del camino: 230×230 centrado al 47%
        Positioned(
          left: (330 - 230) / 2,
          top: 330 * .47 - 115,
          child: Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.fromBorderSide(BorderSide(color: FColors.emberAt(0.11)))),
          ),
        ),
        // tcArcs — EL CAUDAL VIVO · y LA RONDA cuando el dueño la elige
        // (canon TC_ARCS 11414-11797: hilos + brasas + floración + regalo
        // con estela + ondas + chispas + LA RONDA + LA VUELTA SELLADA).
        Positioned.fill(
          child: TcArcs(
            seats: seats,
            mode: app.tcAnimMode,
            r: r,
            n: n,
            theater: pyre,
            giftTicket: app.giftSeq,
            onScorePop: () => _scoreKey.currentState?.pop(),
            onFeeding: (id) => setState(() => _feedingId = id),
          ),
        ),
        // tcScore — el número de la hoguera, BAJO la llama.
        // v4.5 · CUENTA al prender (tcScoreRender: 1000ms cúbica-out) y
        // LATE al sellar la vuelta (tcScorePop: 1.22 @35% + #FFD166).
        Positioned(
          left: (330 - 150) / 2,
          top: 198,
          child: SizedBox(
            width: 150,
            child: Column(children: [
              ScoreN(key: _scoreKey, target: seats.fold<int>(0, (a, m) => a + clampN(m.today, 0, 100).toInt())),
              const SizedBox(height: 2.5),
              Tx('HOY', size: 5.5, weight: FontWeight.w900, ls: 2.1, color: F.amber, shadows: [Shadow(color: FColors.scrim(0.8), blurRadius: 4)]),
            ]),
          ),
        ),
        // LA PIRA (tcFire: ring 82 · seed 7 · cap .749)
        // v4.3 · LA PIRA VIVA: antes era un FlameView estático que NACÍA
        // a su altura final — el canon PRENDE (ev .04→tribeEv en 1200ms),
        // LATA al comer brasas y ARDE con la leña (tcFlare).
        Positioned(
          left: (330 - 238) / 2,
          top: 330 * .47 - .52 * 238,
          child: _PyreStage(app: app, theater: pyre),
        ),
        ...seatsPaint,
        // EL OJO DEL MANDO
        Positioned(
          top: 5,
          right: 7,
          child: _tcEye(app),
        ),
        // EL MENÚ DEL HERRERO
        if (!app.tcMandoHid) Positioned(top: 5, left: 10, right: 48, child: _tcMando(app)),
      ]),
      ),
    );
  }

  Widget _tcEye(AppState app) {
    final on = !app.tcMandoHid;
    return GestureDetector(
      onTap: app.toggleMando,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xE61C1711), Color(0xE6110E0A)]),
          border: Border.all(color: on ? FColors.emberAt(0.5) : FColors.emberAt(0.16)),
          boxShadow: on
              ? [const BoxShadow(color: Color(0x38FF9628), blurRadius: 16)]
              : [BoxShadow(color: FColors.scrim(0.42), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: Center(child: svg(svgEye, color: on ? F.amber : F.textLow)),
      ),
    );
  }

  Widget _tcMando(AppState app) {
    int rowN = 0;
    Widget row(String label, Widget trailing) {
      final n = rowN++;
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        constraints: const BoxConstraints(minHeight: 36),
        decoration: BoxDecoration(
          border: n == 0 ? null : Border(top: BorderSide(color: FColors.emberAt(0.1))),
        ),
        child: Row(children: [
          Expanded(child: Tx(label, size: 7.4, weight: FontWeight.w900, ls: 1.8, color: F.textLow)),
          trailing,
        ]),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 7, 11, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 1], colors: [Color(0xF71A1510), Color(0xF70F0C09)]),
        border: Border.all(color: FColors.emberAt(0.24)),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.62), blurRadius: 38, offset: Offset(0, 16)),          BoxShadow(color: const Color(0x14FFE9B8).withValues(alpha: .08), blurRadius: 0, offset: const Offset(0, 1)),
        ],
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.35), Colors.transparent])),            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Tx('CÓMO VES EL FUEGO', size: 7.6, weight: FontWeight.w900, ls: 2.2, color: F.amber),
            ),
            Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.35), Colors.transparent])),          ]),
          const SizedBox(height: 6),
          row('INFO DE TRIBU RÁPIDA', SwFg(on: app.tcGemasOn, onTap: () {
            app.setGemas(!app.tcGemasOn);
            app.tcToast(app.tcGemasOn ? 'INFO DE TRIBU RÁPIDA · LA BANDA VIVE' : 'LA BANDA DUERME — LA PORTADA LIMPIA');
          })),
          row('LLAMAS GRANDES', SwFg(on: app.tbFlames == 'grandes', onTap: () {
            app.setFlames(app.tbFlames == 'grandes' ? 'finas' : 'grandes');
          })),
          // v4.5 · canon wireVista swC: CAUDAL VIVO ↔ EN ORDEN (LA RONDA)
          row('CAUDAL VIVO', SwFg(on: app.tcAnimMode == 'caudal', onTap: () => app.setAnimMode(app.tcAnimMode == 'caudal' ? 'orden' : 'caudal'))),
          row('EL MUNDO', TmSeg(options: const [('lista', 'LISTA'), ('aros', 'AROS')], value: app.tcWorldMode, onPick: app.setWorldMode)),
        ]),
        // .tc-mando::after — la cola de globo que APUNTA al ojo (8×8 girada 45°,
        // centro PISANDO el borde: canon right:-4 sobre el padding de 11)
        Positioned(
          top: 8,
          right: -7,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: const Color(0xFF14100C),
                  border: Border(
                    top: BorderSide(color: FColors.emberAt(0.24)),
                    right: BorderSide(color: FColors.emberAt(0.24)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // — el asiento: llama viva + nombre (+ chip HOY al tocar) —
  Widget _seat(AppState app, TMember m, int i, int n, double r, {bool feeding = false}) {
    final ang = (90 + i * (360 / n)) * math.pi / 180;
    final x = 165 + r * math.cos(ang);
    final y = 153 + r * math.sin(ang);
    final grandes = app.tbFlames == 'grandes';
    final ring = (grandes ? 9 + clampN(m.today, 0, 100) * .26 : 10 + clampN(m.today, 0, 100) * .085).roundToDouble();
    final cold = m.today == 0;
    final revealed = _revealedSeat == i;
    return Positioned(
      left: x - 37,
      top: y - 44,
      // v4.3 · tcSeatIn (canon 2842): .55s cubic-bezier(.34,1.4,.5,1)
      // both, delay var(--d)=.5+i·.07 — el círculo NACE asiento a asiento.
      child: _SeatIn(
        delay: .5 + i * .07,
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          // su cifra aparece AL tocar su fuego → su ficha
          setState(() => _revealedSeat = i);
          if (AppState.testMode) {
            app.openTribuSheet(TribuSheet.member, idx: i);
          } else {
            Future.delayed(const Duration(milliseconds: 230), () {
              if (mounted) app.openTribuSheet(TribuSheet.member, idx: i);
            });
          }
        },
        child: _coldWrap(cold, SizedBox(
          width: 74,
          height: 88,
          child: Stack(clipBehavior: Clip.none, children: [
            if (revealed)
              Positioned(
                top: -7,
                left: 37 - 30,
                child: Container(
                  width: 60,
                  padding: const EdgeInsets.fromLTRB(8, 3, 8, 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    color: const Color(0xEB14120C),
                    border: Border.all(color: FColors.emberAt(0.4)),
                    boxShadow: [
                      BoxShadow(color: FColors.scrim(0.55), blurRadius: 14, offset: Offset(0, 4)),                      BoxShadow(color: const Color(0x40FF9628).withValues(alpha: .25), blurRadius: 16),
                    ],
                  ),
                  child: Column(children: [
                    Tx('HOY', size: 6.5, weight: FontWeight.w900, ls: 1.4, color: F.amber),
                    Tx('${m.today}', family: F.fontNum, size: 13, weight: FontWeight.w400, ls: .5, color: F.cream),
                  ]),
                ),
              ),
            // tc-fl: el lecho + la llama a SU talla (ringOf del canon).
            // v4.5 · LOS LECHOS RESPIRAN (canon tcBed 3s op .62↔1 · el
            // frío 4.8s + su REScoldO tcCold 3.2s .5↔1) y el asiento que
            // ALIMENTA (LA RONDA) se hincha y brilla (.tc-seat.feeding).
            AnimatedScale(
              scale: feeding ? 1.16 : 1,
              duration: const Duration(milliseconds: 300),
              curve: const Cubic(.34, 1.56, .64, 1),
              child: SizedBox(
                width: 74,
                height: 60,
                child: Stack(clipBehavior: Clip.none, children: [
                  if (feeding)
                    Positioned.fill(child: IgnorePointer(child: CanonRadial(74, 60, Offset(37, 42), 34, [FColors.emberAt(0.4), Colors.transparent], [0, 1]))),                  Positioned(
                    left: (74 - 31) / 2,
                    bottom: 5,
                    child: cold
                        ? const _Breath(period: 4800, minOp: .62, child: Blob(31, 9, Color(0xFFAA5020), opacity: .2, fade: .64))
                        : const _Breath(period: 3000, minOp: .62, child: Blob(31, 9, Color(0xFFFF781E), opacity: .36, fade: .7)),
                  ),
                  if (cold)
                    const Positioned(
                      left: (74 - 24) / 2,
                      bottom: 5,
                      child: _Breath(period: 3200, minOp: .5, child: Blob(24, 8, Color(0xFFFF6E1E), opacity: .6, fade: .72)),
                    ),
                  Positioned(
                    left: 0,
                    top: 0,
                    child: LineFlame(ring: ring, seed: m.seed, ev: evoToday(m.today.toDouble()), boxW: 74, baseY: 49),
                  ),
                ]),
              ),
            ),
            // v5 · CANON: .tc-nm va DESPUÉS del lecho en el flujo
            // (chip abs top:-7 · fl 74x60 · nm margin-top 3 => y=63) —
            // antes era hijo directo del Stack y quedaba ARRIBA (y=3)
            // solapando la llama: el asiento entero leía 24px más alto.
            Positioned(
              top: 63,
              left: 0,
              width: 74,
              child: Center(
                child: Tx((m.you ? app.youName : m.name.toUpperCase()),
                    family: F.fontData,
                    size: 10,
                    weight: FontWeight.w900,
                    ls: 1.2,
                    color: (feeding || m.you) ? F.gold : const Color(0xFFC9C2B2),
                    shadows: feeding
                        ? [Shadow(color: FColors.emberAt(0.5), blurRadius: 10), Shadow(color: FColors.scrim(0.9), offset: Offset(0, 1), blurRadius: 2), Shadow(color: FColors.scrim(0.75), offset: Offset(0, 2), blurRadius: 8)]
                        : [Shadow(color: FColors.scrim(0.9), offset: Offset(0, 1), blurRadius: 2), Shadow(color: FColors.scrim(0.75), offset: Offset(0, 2), blurRadius: 8)]),
              ),
            ),
          ]),
        )),
        ),
      ),
    );
  }

  /// el frío SUSURRA (tc-seat.cold: saturate .62 · brightness .78) —
  /// matriz CSS exacta: saturate escala hacia el luma, brightness
  /// multiplica canales (jamás el alpha)
  Widget _coldWrap(bool cold, Widget child) {
    if (!cold) return child;
    const s = .62, b = .78;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        b * (.213 + .787 * s), b * .715 * (1 - s), b * .072 * (1 - s), 0, 0, //
        b * .213 * (1 - s), b * (.715 + .285 * s), b * .072 * (1 - s), 0, 0, //
        b * .213 * (1 - s), b * .715 * (1 - s), b * (.072 + .928 * s), 0, 0, //
        0, 0, 0, 1, 0,
      ]),
      child: child,
    );
  }

  // — el 5º vacío: hueco punteado que el código enciende —
  Widget _emptySeat(int n, double r) {
    final ang = (90 + (n - 1) * (360 / n)) * math.pi / 180;
    final x = 165 + r * math.cos(ang);
    final y = 153 + r * math.sin(ang);
    return Positioned(
      left: x - 37,
      top: y - 44,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final app = AppScope.of(context);
          app.tcToast('EL $TC_CAPº SE ENCIENDE CON EL CÓDIGO');
        },
        child: SizedBox(
          width: 74,
          height: 88,
          child: Column(children: [
            SizedBox(
              width: 74,
              height: 60,
              child: Stack(children: [
                Positioned(left: (74 - 31) / 2, bottom: 5, child: const Blob(31, 9, FColors.ember, opacity: .13, fade: .62)),
                Center(
                  // v4.3 · 30×35 del canon (antes se pintaba a 24×28)
                  child: SvgPicture.string(
                    '<svg viewBox="0 0 24 28" width="30" height="35" fill="none"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" stroke="currentColor" stroke-width="1.5" stroke-dasharray="3 2.6" stroke-linejoin="round"/><path d="M12 11.5v5M9.5 14h5" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/></svg>',
                    width: 30,
                    height: 35,
                    colorFilter: ColorFilter.mode(FColors.emberAt(0.5), BlendMode.srcIn),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Tx('EL $TC_CAPº', family: F.fontData, size: 10, weight: FontWeight.w900, ls: .9, color: F.textDim,
                  shadows: [Shadow(color: FColors.scrim(0.9), offset: Offset(0, 1), blurRadius: 2)]),
            ),
          ]),
        ),
      ),
    );
  }

  // ═══ A3 · LA GUERRA (renderWar) ═══
  Widget _tcWar(AppState app) {
    final you = app.warYou, riv = app.warRiv;
    final d = you - riv;
    final pct = math.max(8, math.min(92, (you / (you + riv) * 100).round())).toDouble();
    final word = d < 0 ? 'PERDIENDO' : (d > 0 ? 'GANANDO' : 'EMPATE');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openSheet(app, TribuSheet.gw),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
              begin: Alignment(-1, -.5), end: Alignment(1, .5), colors: [Color(0x9E282014), Color(0x9417130D)]),
          border: Border.all(color: d < 0 ? const Color(0x66FF5A3C) : FColors.emberAt(0.2)),
          boxShadow: [
            BoxShadow(color: Color(0x0AFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
            BoxShadow(color: FColors.scrim(0.44), blurRadius: 16, offset: Offset(0, 7)),
          ],
        ),
        child: Stack(children: [
          // los remaches del jefe de guerra
          Positioned(
            top: 2,
            left: 0,
            child: Row(children: [
              for (final e in const [0, 1])
                Container(
                  width: 3,
                  height: 3,
                  margin: EdgeInsets.only(right: e == 0 ? 0 : 341 - 6),
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(center: Alignment(-.35, -.3), colors: [Color(0xFFFFE9B8), Color(0xFFC98F33)])),
                ),
            ]),
          ),
          Column(children: [
            // w2-head — 22px de alto (medido)
            SizedBox(
              height: 22,
              child: Row(children: [
              svg(svgCtaFlame, w: 11, h: 13),
              const SizedBox(width: 5),
              Tx('LA GUERRA', size: 9, weight: FontWeight.w900, ls: 2.6, color: F.gold, shadows: [
                Shadow(color: FColors.emberAt(0.4), blurRadius: 12),
                Shadow(color: FColors.scrim(0.7), offset: Offset(0, 1), blurRadius: 2),
              ]),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: d < 0 ? const Color(0x17FF5A3C) : (d > 0 ? const Color(0x175EC87C) : const Color(0x8C14120C)),
                  border: Border.all(color: d < 0 ? const Color(0x5CFF5A3C) : (d > 0 ? const Color(0x5C5EC87C) : const Color(0x24FFF4D9))),
                ),
                child: Tx(word,
                    size: 7,
                    weight: FontWeight.w900,
                    ls: 1.4,
                    color: d < 0 ? const Color(0xFFFF8A72) : (d > 0 ? const Color(0xFF7DDF8A) : F.textLow),
                    shadows: d != 0 ? [Shadow(color: d > 0 ? const Color(0x665EC87C) : const Color(0x66FF5A3C), blurRadius: 8)] : const []),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: const Color(0x8014120C),
                  border: Border.all(color: FColors.emberAt(0.18)),
                ),
                child: const WarClock(size: 9),
              ),
            ]),
            ),
            const SizedBox(height: 10),
            // w2-field
            Row(children: [
              Expanded(
                child: Column(children: [
                  Crest(local.motif, 36, shape: local.shape, verified: app.tbWins >= 3, tint: local.tint, img: local.img, div: local.div, filo: local.filo, timbre: local.timbre),
                  const SizedBox(height: 2),
                  Tx('$you', family: F.fontNum, size: 21, weight: FontWeight.w400, ls: .5, color: F.gold, shadows: [
                    Shadow(color: FColors.scrim(0.6), offset: Offset(0, -1)),
                    Shadow(color: FColors.emberAt(0.42), blurRadius: 14),
                  ]),
                  const SizedBox(height: 2),
                  Tx(WAR_NAMES['you']!, size: 7, weight: FontWeight.w900, ls: 1, color: F.textLow),
                ]),
              ),
              Column(children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xB80C0A07),
                    border: Border.all(color: FColors.emberAt(0.32)),
                    boxShadow: [BoxShadow(color: FColors.flameAt(0.14), blurRadius: 10)],
                  ),
                  child: Tx('VS', family: F.fontNum, size: 9, weight: FontWeight.w400, ls: 1, color: F.gold, shadows: [Shadow(color: FColors.emberAt(0.55), blurRadius: 8)]),
                ),
                const SizedBox(height: 3),
                Tx(d >= 0 ? '+$d' : '\u2212${-d}',
                    family: F.fontNum,
                    size: 24,
                    weight: FontWeight.w400,
                    ls: .5,
                    color: d > 0 ? const Color(0xFF7DDF8A) : (d < 0 ? const Color(0xFFFF6A55) : F.gold),
                    shadows: [
                      Shadow(color: FColors.scrim(0.6), offset: Offset(0, -1)),                      Shadow(color: d > 0 ? const Color(0x805EC87C) : (d < 0 ? const Color(0x73FF5A3C) : FColors.goldAt(0.5)), blurRadius: 16),
                    ]),
              ]),
              Expanded(
                child: Column(children: [
                  const Crest('ceniza', 36, shape: 'espanol'),
                  const SizedBox(height: 2),
                  Tx('$riv', family: F.fontNum, size: 21, weight: FontWeight.w400, ls: .5, color: F.textMid),
                  const SizedBox(height: 2),
                  Tx(WAR_NAMES['riv']!, size: 7, weight: FontWeight.w900, ls: 1, color: F.textLow),
                ]),
              ),
            ]),
            const SizedBox(height: 17), // medido: field→front 16.6
            // LA FRONTERA
            _w2Front(pct, d),
            const SizedBox(height: 10),
            Tx.rich('TU FUEGO DE HOY ES LA MUNICIÓN', const [TextSpan(text: ' · EL LUNES 04:00 SE CUENTA')],
                size: 6.6, weight: FontWeight.w800, ls: 1.5, color: F.textLow, height: 1.8, maxLines: 2, overflow: TextOverflow.visible),
          ]),
        ]),
      ),
    );
  }

  Widget _w2Front(double pct, int d) {
    return SizedBox(
      height: 15,
      child: CustomPaint(
        painter: _FrontPainter(pct, d),
        size: Size.infinite,
        child: Stack(children: [
          // EL CHOQUE — el punto blanco-caliente
          Positioned(
            left: pct / 100 * 341 - 4,
            top: 3.5,
            child: Blob(8, 8, F.cream, opacity: .95, fade: .72),
          ),
          // el filo: la llama que marca el frente
          Positioned(
            left: pct / 100 * 341 - 6.5,
            top: 0,
            child: Transform.rotate(angle: d < 0 ? math.pi : 0, child: svg(svgCtaFlame, w: 13, h: 15)),
          ),
        ]),
      ),
    );
  }

  // ═══ A5 · EL CÓDIGO ═══
  Widget _tcCode(AppState app) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => app.tcToast('CÓDIGO COPIADO · $INVITE_CODE'),
      child: Container(
        // canon .tc-code: margin 14/14 · padding 9 12 · radius 10 · punteado
        margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: const Color(0x73F0F0F),
          border: Border.all(color: FColors.emberAt(0.32)),
        ),
        child: Stack(children: [
          Row(children: [
            Tx('Código', size: 7.5, weight: FontWeight.w900, ls: 1.6, color: F.textDim),
            const SizedBox(width: 10),
            Tx(INVITE_CODE,
                family: F.fontNum,
                size: 14,
                weight: FontWeight.w400,
                ls: 2.4,
                color: TC.e8b04f,
                shadows: [Shadow(color: FColors.scrim(0.7), offset: Offset(0, -1)), Shadow(color: Color(0x33FFE9B8), offset: Offset(0, 1))]),
            const Spacer(),
            _svgButton(svgShare, onTap: () => app.tcToast('CÓDIGO COPIADO · $INVITE_CODE')),
          ]),
        ]),
      ),
    );
  }

  Widget _svgButton(String ico, {required VoidCallback onTap, Color color = F.gold}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          color: F.glass,
          border: Border.all(color: FColors.emberAt(0.4)),
        ),
        child: Center(child: svg(ico, color: color)),
      ),
    );
  }

  // ═══ A6 · LA PUERTA DE LA TRIBU (tcBench) ═══
  Widget _tcBench(AppState app) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openSheet(app, TribuSheet.tp),
      child: Container(
        // canon .tc-bench: margin 24px -16px 0 — a sangre completa
        margin: const EdgeInsets.only(top: 24),
        padding: const EdgeInsets.fromLTRB(20, 13, 20, 15),
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xC718130E), Color(0x990F0C09)]),
          border: Border(top: BorderSide(color: FColors.emberAt(0.15))),
          boxShadow: [BoxShadow(color: FColors.scrim(0.5), blurRadius: 14, offset: Offset(0, 6))],
        ),
        child: Column(children: [
          // la junta de forja
          Padding(
            padding: const EdgeInsets.only(top: 3, bottom: 2),
            child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.32), Colors.transparent]),
          ),
          const SizedBox(height: 2),
          Container(
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xB8261E13), Color(0xB817130D)]),
              border: Border.all(color: FColors.goldAt(0.3)),
              boxShadow: [
                BoxShadow(color: Color(0x1EFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                BoxShadow(color: FColors.scrim(0.48), blurRadius: 0, offset: Offset(0, -1)),
              ],
            ),
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Tx('LA PUERTA DE LA TRIBU', size: 8, weight: FontWeight.w800, ls: 2.2, color: F.gold),
                const SizedBox(width: 8),
                svg(kSvgChevRightSm, color: F.amber),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  // ═══ A8 · LA TARJETA DEL MUNDO (renderNav) ═══
  Widget _tcNav(AppState app) {
    final i = tcYouIdx(WORLD);
    if (i < 0) return const SizedBox.shrink();
    final t = WORLD[i];
    final fire = app.warYou;
    final d = fire - (t.prev != 0 ? t.prev : fire);
    final pct = tcPct();
    final rankColor = i == 0 ? F.gold : (i == 1 ? const Color(0xFFD9DEE7) : (i == 2 ? const Color(0xFFD08A4E) : TC.e8b04f));
    final sup = WORLD.length - 1 - i; // EL BANDERÍN: a cuántos superas
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // EL TELETRANSPORTE — te PLANTA en tu fila de EL MUNDO
      onTap: () {
        final ctx = youRowKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 450), alignment: .5, curve: Curves.easeOutCubic);
        }
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: FColors.emberAt(0.2)),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, .55, 1], colors: [Color(0xFF292019), Color(0xFF1B150D), Color(0xFF151009)]),
          boxShadow: [
            BoxShadow(color: FColors.scrim(0.62), blurRadius: 30, offset: Offset(0, 14)),
            BoxShadow(color: FColors.scrim(0.45), blurRadius: 8, offset: Offset(0, 3)),
            BoxShadow(color: Color(0x24FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
            BoxShadow(color: FColors.scrim(0.55), blurRadius: 0, offset: Offset(0, -1)),
          ],
        ),
        child: Stack(clipBehavior: Clip.none, children: [
          // EL BANDERÍN — la ventanita de la frontera (a cuántos superas)
          Positioned(
            left: (pct / 100).clamp(0.0, 1.0) * 349,
            bottom: 5,
            child: SizedBox(
              width: 0,
              height: 0,
              child: OverflowBox(
                maxWidth: 220,
                alignment: Alignment.topLeft,
                child: Transform.translate(
                  offset: Offset(pct >= 34 ? -4 : 4, 0),
                  child: AlignmentSwitch(alignment: pct >= 34 ? Alignment.topRight : Alignment.topLeft, child: _nvFlag(pct >= 34, sup)),
                ),
              ),
            ),
          ),
          Row(children: [
            // EL SITIO — la ÚNICA ancla
            Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Tx('${i + 1}º', family: F.fontNum, size: 32, weight: FontWeight.w400, ls: .5, color: rankColor, shadows: [
                Shadow(color: FColors.scrim(0.72), offset: Offset(0, -1)),                Shadow(color: Color(i == 0 ? 0x8CFFB53D : 0x38FF9628), blurRadius: i == 0 ? 20 : 16),
              ]),
              const SizedBox(height: 3),
              Tx('DE ${WORLD.length}', size: 7, weight: FontWeight.w900, ls: 1.7, color: F.textMid, shadows: [Shadow(color: FColors.scrim(0.65), offset: Offset(0, 1), blurRadius: 2)]),
            ]),
            const SizedBox(width: 12),
            // LA MISIÓN — la caza
            Expanded(
              child: i <= 0
                  ? Tx('LÍDER DEL MUNDO', size: 10, weight: FontWeight.w900, ls: 1.2, color: F.gold, shadows: [Shadow(color: FColors.scrim(0.65), offset: Offset(0, 1), blurRadius: 2)])
                  : Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                      Tx('A ', size: 10, weight: FontWeight.w900, ls: 1.2, color: F.cream, shadows: [Shadow(color: FColors.scrim(0.65), offset: Offset(0, 1), blurRadius: 2)]),
                      Tx('${WORLD[i - 1].fire - fire}', family: F.fontNum, size: 18, weight: FontWeight.w400, ls: .4, color: F.gold, shadows: [
                        Shadow(color: FColors.scrim(0.7), offset: Offset(0, -1)),
                        Shadow(color: Color(0x47FF9628), blurRadius: 10),
                      ]),
                      const SizedBox(width: 2),
                      Flexible(child: Tx(' DE ${WORLD[i - 1].nm}', size: 10, weight: FontWeight.w900, ls: 1.2, color: F.cream, overflow: TextOverflow.ellipsis, shadows: [Shadow(color: FColors.scrim(0.65), offset: Offset(0, 1), blurRadius: 2)])),
                    ]),
            ),
            const SizedBox(width: 8),
            // EL FUEGO + su glifo
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                svg(svgTabLiga, w: 11, h: 12.5, color: F.gold),
                const SizedBox(width: 4),
                Tx('$fire', family: F.fontNum, size: 20, weight: FontWeight.w400, ls: .5, color: F.cream, shadows: [
                  Shadow(color: FColors.scrim(0.72), offset: Offset(0, -1)),
                  Shadow(color: Color(0x3DFF9628), blurRadius: 13),
                ]),
              ]),
              const SizedBox(height: 2),
              if (d != 0)
                Tx(d > 0 ? '▲$d' : '▼${-d}',
                    size: 7.5,
                    weight: FontWeight.w900,
                    ls: .5,
                    color: d > 0 ? const Color(0xFF7DDF8A) : const Color(0xFFFF8A75),
                    shadows: [Shadow(color: d > 0 ? const Color(0x595EC87C) : const Color(0x52FF5A3C), blurRadius: 8)]),
            ]),
            const SizedBox(width: 8),
            svg('<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M9 6l6 6-6 6"/></svg>', color: F.amber),
          ]),
          // EL CIMIENTO — la frontera de luz (bajo el padding, al borde)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SizedBox(
              height: 4,
              child: Stack(clipBehavior: Clip.none, children: [
                Container(decoration: BoxDecoration(color: const Color(0x12FFF4D9), borderRadius: BorderRadius.circular(2), boxShadow: [BoxShadow(color: FColors.scrim(0.55), blurRadius: 2, offset: Offset(0, 1))])),
                FractionallySizedBox(
                  widthFactor: (pct / 100).clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [FColors.flameAt(0.3), FColors.ember], stops: [0, .88]),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [BoxShadow(color: FColors.emberAt(0.5).withValues(alpha: .5), blurRadius: 7)],
                    ),
                  ),
                ),
                // LA CABEZA — el pico de brillo al que apunta el banderín
                Positioned(
                  left: (pct / 100).clamp(0.0, 1.0) * 349 - 4.5,
                  top: -1.5,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [Color(0xFFFFF3D9), FColors.emberAt(0.85), FColors.emberAt(0.0)], stops: [0, .45, .74]),
                      boxShadow: [BoxShadow(color: Color(0xC7FF960F), blurRadius: 9)],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  /// EL BANDERÍN (.nv-flag): la ventanita de la frontera + su mástil.
  Widget _nvFlag(bool flip, int sup) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5.5, 2, 5.5, 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        color: const Color(0xE6140F09),
        border: Border.all(color: FColors.emberAt(0.34)),
        boxShadow: [
          BoxShadow(color: Color(0x1FFFE9B8), blurRadius: 0, offset: Offset(0, 1)),
          BoxShadow(color: FColors.scrim(0.5), blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        Tx(sup > 0 ? 'SUPERAS A $sup' : 'A NADIE AÚN',
            size: 6.5, weight: FontWeight.w900, ls: 1.2, color: const Color(0xFFFFDF9E),
            shadows: [Shadow(color: FColors.scrim(0.7), offset: Offset(0, 1), blurRadius: 2)]),
        // el mástil pisa la frontera
        Positioned(
          bottom: -5,
          left: flip ? null : 3.5,
          right: flip ? 3.5 : null,
          child: Container(
            width: 2,
            height: 5,
            color: const Color(0xEBFFC760),
          ),
        ),
      ]),
    );
  }

  // ═══ LOS OVERLAYS ═══
  Widget _sheet(AppState app) {
    switch (app.tribuSheet) {
      case TribuSheet.tp:
        return TpSheet(app: app, local: local, seats: fullSeats(app));
      case TribuSheet.gw:
        return GwSheet(app: app, local: local, seats: fullSeats(app));
      case TribuSheet.mm:
        return MmSheet(app: app, local: local, seats: fullSeats(app));
      case TribuSheet.member:
        return MemberSheet(app: app, local: local, seats: fullSeats(app));
      case TribuSheet.clan:
        return ClanSheet(app: app, local: local);
      case TribuSheet.forge:
        return ForgeSheet(app: app, local: local);
      case TribuSheet.rw:
        return RwWall(app: app);
      case TribuSheet.kh:
        return const KhOverlay();
      case TribuSheet.none:
        return const SizedBox.shrink();
    }
  }
}

// ═══ LA FRONTERA — el territorio arde (w2-front) ═══
class _FrontPainter extends CustomPainter {
  final double pct;
  final int d;
  _FrontPainter(this.pct, this.d);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = Rect.fromLTWH(0, 0, w, h);
    // EL TERRENO con divisiones de territorio
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)), Paint()..color = FColors.scrim(0.34));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(8)));
    final tick = Paint()..color = const Color(0x12FFF4D9)..strokeWidth = 1;
    for (double x = 0; x <= w; x += 12) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), tick);
    }
    // TU territorio
    final youW = w * pct / 100;
    canvas.drawRRect(
      RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, youW, h), topLeft: const Radius.circular(6), bottomLeft: const Radius.circular(6)),
      Paint()
        ..shader = LinearGradient(colors: [FColors.flameAt(0.35), FColors.emberAt(0.9)])
            .createShader(Rect.fromLTWH(0, 0, youW, h)),
    );
    // el brillo interior del territorio
    canvas.drawRect(Rect.fromLTWH(0, 0, youW, h),
        Paint()..color = const Color(0x29FFF4D9)..blendMode = BlendMode.plus);
    // SU territorio
    final riv = Rect.fromLTWH(youW, 0, w - youW, h);
    canvas.drawRRect(
      RRect.fromRectAndCorners(riv, topRight: const Radius.circular(8), bottomRight: const Radius.circular(8)),
      Paint()
        ..shader = const LinearGradient(colors: [Color(0x3D989284), Color(0x3D4A4842)], begin: Alignment.centerRight, end: Alignment.centerLeft)
            .createShader(riv),
    );
    canvas.restore();
    // la línea del medio
    canvas.drawLine(Offset(w / 2, -2), Offset(w / 2, h + 2), Paint()..color = const Color(0x29FFF4D9)..strokeWidth = 1);
    // chevrones: la dirección del empuje
    final chs = Offset(pct / 100 * w + 11, h / 2);
    final p = Path();
    for (int i = 0; i < 3; i++) {
      final dx = i * 6.5;
      if (d < 0) {
        p.moveTo(chs.dx - dx - 4.5, chs.dy - 3.5);
        p.lineTo(chs.dx - dx, chs.dy);
        p.lineTo(chs.dx - dx - 4.5, chs.dy + 3.5);
      } else {
        p.moveTo(chs.dx + dx + 4.5, chs.dy - 3.5);
        p.lineTo(chs.dx + dx, chs.dy);
        p.lineTo(chs.dx + dx + 4.5, chs.dy + 3.5);
      }
    }
    canvas.drawPath(p, Paint()..color = FColors.flameAt(0.4)..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_FrontPainter old) => old.pct != pct || old.d != d;
}

/// LA PIRA VIVA: PRENDE al entrar (tcIgnite: ev .04→tribeEv en 1200ms
/// ease-out cúbico · canon 11533-11552), LATA al comer una brasa
/// (tcFirePulse: scale 1→1.035→1 en .5s · canon 11553-11560) y ARDE con
/// la leña (tcFlare: ev +sin(min(u·2.4,1)·π)·.28 en 1500ms · 11564-11575).
/// Todo por el canal FlameInstance.setEv — la llama NUNCA se remonta
/// (conserva sus chispas y su fase, como el f.ev del canon).

/// v4.4 · EL RADIAL EXACTO DEL CANON — stops propios, radio propio.
/// El Blob genérico (muerte al 100% del radio .72·lado) era 2× más ancho
/// que el canon y lavaba los asientos con el resplandor de la pira.
class CanonRadial extends StatelessWidget {
  final double w, h, r;
  final Offset c; // centro del gradiente (px de la caja)
  final List<Color> colors;
  final List<double> stops;
  final bool ellipse; // radial-gradient(ellipse…) del canon
  const CanonRadial(this.w, this.h, this.c, this.r, this.colors, this.stops, {super.key, this.ellipse = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      height: h,
      child: CustomPaint(painter: _CanonRadialPainter(this), size: Size(w, h)),
    );
  }
}

class _CanonRadialPainter extends CustomPainter {
  final CanonRadial v;
  _CanonRadialPainter(this.v);
  @override
  void paint(Canvas canvas, Size size) {
    if (v.ellipse) {
      // elipse: se pinta en el espacio 168×168 y se aplasta al alto real
      canvas.save();
      canvas.scale(1, size.height / size.width);
      _paintCircle(canvas, Size(size.width, size.width));
      canvas.restore();
    } else {
      _paintCircle(canvas, size);
    }
  }

  void _paintCircle(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = ui.Gradient.radial(
        v.c,
        v.r,
        v.colors,
        v.stops,
        TileMode.clamp,
      );
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(_CanonRadialPainter old) => false;
}

/// v4.4 · LA RESPIRACIÓN DEL CANON: opacity a↔1 y scale 1↔1+amp.
/// tcHalo 5.6s (op .7↔1, scale 1.055) · tcGround 2.6s (op .8↔1).
class _Breath extends StatefulWidget {
  final Widget child;
  final int period; // ms
  final double minOp; // 0..1
  final double scaleAmp; // 0..1 (0 = solo opacidad)
  const _Breath({super.key, required this.child, required this.period, required this.minOp, this.scaleAmp = 0});

  @override
  State<_Breath> createState() => _BreathState();
}

class _BreathState extends State<_Breath> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.period))..repeat();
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
      builder: (context, _) {
        // 0/100%: minOp · 50%: 1 — como el canon (ease-in-out)
        final t = Curves.easeInOut.transform(_c.value);
        final op = widget.minOp + (1 - widget.minOp) * math.sin(math.pi * t);
        final sc = 1 + (widget.scaleAmp) * math.sin(math.pi * t);
        return Opacity(
          opacity: op.clamp(0.0, 1.0),
          child: Transform.scale(scale: sc, child: widget.child),
        );
      },
    );
  }
}

class _PyreStage extends StatefulWidget {
  final AppState app;
  final PyreTheater theater;
  const _PyreStage({required this.app, required this.theater});
  @override
  State<_PyreStage> createState() => _PyreStageState();
}

class _PyreStageState extends State<_PyreStage> with SingleTickerProviderStateMixin implements PyreStageHost {
  static final Cubic _kPulseCubic = Cubic(.22, .9, .32, 1);
  late final FlameSpec _spec = FlameSpec(ring: 82, seed: 7, ev: .04, cap: .749);
  FlameInstance? _inst;
  // 0 reposo · 1 prendido (tcIgnite — el swell ESPERA) · 2 flare (tcFlare)
  // · 3 re-base de la leña (canon giveLena: 1100ms cuadrática, NO bloquea)
  int _phase = 0;
  double _t = 0, _from = .04, _base = 0, _dur = 1200;
  double _lastNow = 0;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _base = widget.app.tribeEv();
    final (_, now) = FlameEngine.I.clock();
    _lastNow = now;
    widget.theater.stage = this;
    FlameEngine.I.addListener(_onEngineTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _inst = FlameEngine.I.flames.where((f) => f.spec.ring == 82 && f.spec.seed == 7).isEmpty ? null : FlameEngine.I.flames.firstWhere((f) => f.spec.ring == 82 && f.spec.seed == 7);
      _phase = 1;
      _t = 0;
      _from = .04;
      _dur = 1200;
    });
  }

  @override
  void dispose() {
    FlameEngine.I.removeListener(_onEngineTick);
    _pulse.dispose();
    if (widget.theater.stage == this) widget.theater.stage = null;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _PyreStage old) {
    super.didUpdateWidget(old);
    // la tribu creció (leña a un miembro): la pira SIGUE su casa nueva
    // (canon v24.8: el reposo SE CALCULA, jamás se captura de un instante)
    final nb = widget.app.tribeEv();
    if (nb != _base) {
      _base = nb;
      if (_phase == 0) {
        _phase = 3;
        _t = 0;
        _from = _inst?.spec.ev ?? nb;
        _dur = 1100; // canon giveLena 12809: 1100ms, (1-u)²
      }
    }
  }

  void _onEngineTick() {
    if (!mounted) return;
    final (_, now) = FlameEngine.I.clock();
    final dt = (now - _lastNow).clamp(0.0, 120.0);
    _lastNow = now;
    _t += dt;
    switch (_phase) {
      case 1: // tcIgnite: 1200ms cúbica-out · y al asentar, SU CHISPA
        final u = (_t / _dur).clamp(0.0, 1.0);
        _inst?.setEv(_from + (_base - _from) * (1 - math.pow(1 - u, 3)));
        if (u >= 1) {
          _phase = 0;
          widget.theater.igniteEnd(); // canon: onda r12·a.42 + burst
        }
        break;
      case 3: // re-base de la leña: 1100ms cuadrática
        final u3 = (_t / _dur).clamp(0.0, 1.0);
        _inst?.setEv(_from + (_base - _from) * math.pow(1 - u3, 2));
        if (u3 >= 1) _phase = 0;
        break;
      case 2:
        final u = (_t / 1500).clamp(0.0, 1.0);
        _inst?.setEv(_base + math.sin(math.min(u * 2.4, 1) * math.pi) * .28);
        if (u >= 1) {
          _phase = 0;
          _inst?.setEv(_base);
        }
        break;
    }
    if (_pulse.isAnimating || _phase != 0) setState(() {});
  }

  /// tcFirePulse: la pira LATA (scale 1→1.035→1, .5s, cubic(.22,.9,.32,1))
  void pulse() => _pulse.forward(from: 0);

  /// tcFlare: el AVIVAR de la pira cuando la leña llega (regalo = flare)
  void flare() {
    if (_phase != 1) {
      _phase = 2;
      _t = 0;
    }
  }

  // ── PyreStageHost · el swell del canon (TC_ARCS.swellTick manda) ──
  @override
  double? swellBase() => _phase == 1 ? null : _base; // TC_IGNITING → null
  @override
  void swellSet(double ev) {
    if (_phase != 0) return; // prendido/flare/re-base mandan
    _inst?.setEv(ev);
  }
  @override
  void swellSeal(double ev) {
    // EL SELLO calla flare y re-base — el sello es el dueño (canon rAF)
    if (_phase == 1) return;
    _phase = 0;
    _inst?.setEv(ev);
  }
  @override
  void swellSnap() {
    if (_phase == 1) return;
    if (_phase == 3) _phase = 0; // la leña cede ante el sello
    _inst?.setEv(_base);
  }

  @override
  Widget build(BuildContext context) {
    // la curva del pulso entre keyframes (38% sube, 62% baja)
    final t = _pulse.value;
    double k;
    if (t < .38) {
      k = _kPulseCubic.transform(t / .38);
    } else {
      k = 1 - _kPulseCubic.transform((t - .38) / .62);
    }
    final scale = 1 + .035 * k;
    return Transform.scale(
      scale: _pulse.isAnimating ? scale : 1,
      child: FlameView(spec: _spec),
    );
  }
}

/// v4.5 · tcStageIn (canon 2796): el círculo NACE — opacity 0→1 · scale
/// .94→1, .7s cubic-bezier(.22,.9,.32,1).
class StageIn extends StatefulWidget {
  final Widget child;
  const StageIn({super.key, required this.child});
  @override
  State<StageIn> createState() => _StageInState();
}

class _StageInState extends State<StageIn> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  }

  static final Cubic _k = Cubic(.22, .9, .32, 1);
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
      builder: (context, _) {
        final y = _k.transform(_c.value);
        return Opacity(
          opacity: y.clamp(0.0, 1.0),
          child: Transform.scale(scale: .94 + .06 * y, child: widget.child),
        );
      },
    );
  }
}

/// v4.5 · tcScore — el número de la hoguera: CUENTA al prender
/// (tcScoreRender: 1000ms, 1-(1-u)³, desde lo que se VE) y LATE al
/// sellar la vuelta (tcScorePop: 1→1.22→1, #FFD166, glow, 700ms).
class ScoreN extends StatefulWidget {
  final int target;
  const ScoreN({super.key, required this.target});
  @override
  State<ScoreN> createState() => ScoreNState();
}

class ScoreNState extends State<ScoreN> with SingleTickerProviderStateMixin {
  double _shown = 0, _from = 0, _t0 = -1;
  late final AnimationController _pop;
  static final Cubic _kPop = Cubic(.34, 1.56, .64, 1);

  void _onTick() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    final (_, now) = FlameEngine.I.clock();
    _t0 = now; // nace en 0 y cuenta hasta Σ (canon go(): tcScoreRender(true))
    FlameEngine.I.addListener(_onTick);
  }

  @override
  void dispose() {
    FlameEngine.I.removeListener(_onTick);
    _pop.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ScoreN old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) {
      final (_, now) = FlameEngine.I.clock();
      _from = _shown; // cuenta desde lo que se VE (tcScoreRender)
      _t0 = now;
    }
  }

  void pop() => _pop.forward(from: 0);

  // ── la auditoría (tcScore) ──
  @visibleForTesting
  double get shown => _shown;
  @visibleForTesting
  bool get popping => _pop.isAnimating;

  @override
  Widget build(BuildContext context) {
    final (_, now) = FlameEngine.I.clock();
    if (_t0 >= 0) {
      final u = (((now - _t0) / 1000)).clamp(0.0, 1.0);
      _shown = _from + (widget.target - _from) * (1 - math.pow(1 - u, 3));
      if (u >= 1) _t0 = -1;
    }
    // tcScorePop keyframes: 0% 1 · 35% 1.22 (+#FFD166+glow) · 100% 1
    final t = _pop.value;
    final double k;
    if (t < .35) {
      k = 1 + .22 * _kPop.transform(t / .35);
    } else {
      k = 1.22 - .22 * _kPop.transform((t - .35) / .65);
    }
    final popping = _pop.isAnimating;
    return Transform.scale(
      scale: popping ? k : 1,
      child: Tx('${_shown.round()}',
          family: F.fontNum,
          size: 19,
          weight: FontWeight.w400,
          ls: .6,
          color: popping ? FColors.gold : const Color(0xFFFFF6E3),
          shadows: popping
              ? [Shadow(color: FColors.goldAt(0.9), blurRadius: 22), Shadow(color: FColors.scrim(0.75), offset: Offset(0, 2), blurRadius: 6)]
              : [Shadow(color: FColors.emberAt(0.5), blurRadius: 14), Shadow(color: FColors.scrim(0.75), offset: Offset(0, 2), blurRadius: 6)]),
    );
  }
}

/// v4.3 · tcSeatIn (canon 2842): opacity 0→1 · translateY 12→0 · scale
/// .72→1, .55s cubic-bezier(.34,1.4,.5,1) both, delay var(--d).
class _SeatIn extends StatefulWidget {
  final double delay; // segundos
  final Widget child;
  const _SeatIn({required this.delay, required this.child});
  @override
  State<_SeatIn> createState() => _SeatInState();
}

class _SeatInState extends State<_SeatIn> with SingleTickerProviderStateMixin {
  static final Cubic _kCurve = Cubic(.34, 1.4, .5, 1);
  late final AnimationController _c;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
    _t = Timer(Duration(milliseconds: (widget.delay * 1000).round()), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // v4.4 · EL BUILD SIGUE AL RELOJ: antes se leía _c.value UNA vez y
    // nadie repintaba (la entrada quedaba congelada a opacidad 0 — los
    // asientos INVISIBLES: «ni siquiera van las animaciones»).
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final y = _kCurve.transform(_c.value);
        return Opacity(
          opacity: y.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - y)),
            child: Transform.scale(scale: .72 + .28 * y, child: widget.child),
          ),
        );
      },
    );
  }
}

/// v4.3 · .stagger (canon 879): opacity 0→1 · translateY 14→0,
/// .5s cubic-bezier(.22,.9,.32,1) forwards, delay .05s (tc-id) / .1 (gemas).
class StaggerIn extends StatefulWidget {
  final double delay; // segundos
  final Widget child;
  const StaggerIn({super.key, required this.delay, required this.child});
  @override
  State<StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<StaggerIn> with SingleTickerProviderStateMixin {
  static final Cubic _kCurve = Cubic(.22, .9, .32, 1);
  late final AnimationController _c;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _t = Timer(Duration(milliseconds: (widget.delay * 1000).round()), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // v4.4 · EL BUILD SIGUE AL RELOJ (ver _SeatIn)
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
    final y = _kCurve.transform(_c.value);
    return Opacity(
      opacity: y.clamp(0.0, 1.0),
      child: Transform.translate(offset: Offset(0, 14 * (1 - y)), child: widget.child),
    );
      },
    );
  }
}

/// Coloca al hijo como si fuera la alineación de un OverflowBox:
/// topRight = su borde derecho toca el origen.
class AlignmentSwitch extends StatelessWidget {
  final Alignment alignment;
  final Widget child;
  const AlignmentSwitch({super.key, required this.alignment, required this.child});
  @override
  Widget build(BuildContext context) {
    return CustomSingleChildLayout(
      delegate: _AlignSwitchDelegate(alignment),
      child: child,
    );
  }
}

class _AlignSwitchDelegate extends SingleChildLayoutDelegate {
  final Alignment alignment;
  _AlignSwitchDelegate(this.alignment);
  @override
  Offset getPositionForChild(Size size, Size childSize) {
    return Offset(
      alignment.x < 0 ? 0 : size.width - childSize.width,
      alignment.y < 0 ? 0 : size.height - childSize.height,
    );
  }
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();
  @override
  bool shouldRelayout(_AlignSwitchDelegate old) => old.alignment != alignment;
}
