// VISTA 01 · LA LIGA — header con sigilo, podio, duelo, tablón, tira,
// barra TÚ (LA FRONTERA), toast, teatro del ascenso.
// v4.0: week-pop z38 (sobre el podio, bajo el sticky) · wdPulse · stickyIn
// · stFHot · toast canon (top:64) · _RankupTheater 2400ms (D26).
import '../../widgets/premium_umbral_panel.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../data/model.dart';
import '../widgets/duel_card.dart';
import '../widgets/podium.dart';
import '../overlays/botin_sheet.dart';
import '../overlays/profile_sheet.dart';
import '../widgets/rows.dart';
import '../../theme/fuego_tokens.dart';

/// La curva de la casa del canon: cubic-bezier(.22,.9,.32,1) — cuerdas,
/// oleadas, entradas de hojas y sticky.
const Curve kCuCasa = Cubic(0.22, 0.9, 0.32, 1);
/// El rebote del canon: cubic-bezier(.34,1.56,.64,1) (= easeOutBack).
const Curve kCuRebote = Cubic(0.34, 1.56, 0.64, 1);

class LigaView extends StatefulWidget {
  const LigaView({super.key});
  @override
  State<LigaView> createState() => _LigaViewState();
}

class _LigaViewState extends State<LigaView> {
  /// El ancla del 4/7 — el week-pop la sigue por encima del podio (z38).
  final LayerLink _chipLink = LayerLink();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // EL CONTENIDO — scroll con el estirón
        Positioned.fill(
          child: _Content(liga: liga, chipLink: _chipLink),
        ),
        // v4.0 · D04 · EL POPOVER DE TU SEMANA en z38 (canon 1470-1486):
        // Panel de cristal anclado bajo el 4/7 que pinta SOBRE el podio
        // (la corona se ve DIFUSA detrás del cristal) y bajo la barra (z40).
        // v4.6 · VENTANA PEQUEÑA (encargo: «que ocupe poco, lo necesario,
        // no toda la pantalla»): la tarjeta mide 238×~90 — el bug era la
        // Column sin min dentro del follower a pantalla completa. Y se
        // cierra tocando fuera, como el canon (9280: «Esc o tocar fuera»).
        if (liga.weekPopOpen) ...[
          // v4.6 · el cazador: pantalla entera opaca — tocar fuera
          // cierra (canon 9280). Va ANTES del follower: la tarjeta
          // absorbe sus propios toques encima.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => app.toggleWeekPop(),
              child: const SizedBox.expand(),
            ),
          ),
          Positioned.fill(
            child: CompositedTransformFollower(
              link: _chipLink,
              targetAnchor: Alignment.bottomRight,
              followerAnchor: Alignment.topRight,
              // v14.40 · LA TARJETA BAJA — «bajar un poco la tarjeta
              // superpuesta: está muy alta» (Director). El popover de
              // TU SEMANA cuelga 16 px bajo el chip (antes 9).
              offset: const Offset(0, 16),
              showWhenUnlinked: false,
              child: Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {}, // la tarjeta absorbe: no cierra
                  child: _WeekPop(
                    child: _WeekPopCard(you: liga.you, liga: liga),
                  ),
                ),
              ),
            ),
          ),
        ],
        // LA BARRA TÚ (canon .sticky: left/right 12 · bottom:96 · z40)
        // v14.40 · LA BARRA BAJA — orden del Director: «bajar un poco
        // la tarjeta superpuesta (p. ej. “te queda 8 amarilla”) —
        // está muy alta». La frontera (FALTAN n en oro) desciende de
        // 96 a 78: abraza el dock, cero aire muerto debajo.
        Positioned(left: 12, right: 12, bottom: 78, child: StickyBar(liga: liga)),
        // EL TOAST (canon: top:64 · toastIn .45s easeOutBack)
        _ToastHost(app: app),
        // v4.0 · D26 · EL TEATRO DEL ASCENSO: 2400ms coreografiados.
        if (app.rankupVeil) _RankupTheater(app: app),
        // LA HOJA DE FUEGO (perfil)
        if (app.profileRank != null)
          Positioned.fill(child: ProfileSheet(rank: app.profileRank!)),
        // EL BOTÍN del duelo
        if (app.botinOpen) const Positioned.fill(child: BotinSheet()),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  final LigaState liga;
  final LayerLink chipLink;
  const _Content({required this.liga, required this.chipLink});

  @override
  Widget build(BuildContext context) {
    // v4.6 · EL BANNER LO MÁS ARRIBA QUE SE PUEDA (encargo): en el móvil
    // real la statusbar del sistema VIVE transparente sobre el canvas
    // (NativeShell expone su inset en unidades canvas) — la cabecera
    // arranca a 12px bajo ella, como el canon bajo la statusbar pintada
    // (52+12=64). Sin statusbar real (arneses/mockup): el 64 del canon.
    final st = MediaQuery.paddingOf(context).top;
    final topPad = st > 0 ? st + 12 : 64.0;
    final app = AppScope.of(context);
    // v2.0 · EL PULL DE LA LIGA: tirar del tablón hacia abajo trae la
    // foto fresca del servidor (canon: el gesto del mockup — aquí es la
    // liga de verdad). Estilo de la casa: brasa fría, no el aro azul de
    // Material — y en modo local avisa sin fingir una red que no hay.
    return RefreshIndicator(
      key: const ValueKey('liga-pull'),
      onRefresh: () async {
        final t0 = DateTime.now();
        await app.leaguePull();
        // el gesto respira ≥600ms aunque la foto llegue antes
        final left = 600 - DateTime.now().difference(t0).inMilliseconds;
        if (left > 0) await Future.delayed(Duration(milliseconds: left));
      },
      color: FColors.ember,
      backgroundColor: const Color(0xFF1A1610),
      displacement: 18,
      strokeWidth: 2,
      edgeOffset: topPad - 12,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: topPad, bottom: 258),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // v14.51 · EL BANNER DE LA CEREMONIA (canon cerBanner
              // 6796/7238): «si te la pierdes, el banner de LA LIGA
              // la devuelve» — TU SEMANA QUEMÓ · la ceremonia te espera.
              if (app.cerPerdida()) const _CerBanner(),
              // LA CABECERA
              _Header(liga: liga, chipLink: chipLink),
              // EL PODIO
              Podium(liga: liga),
              // EL DUELO
              DuelCard(liga: liga),
              // EL TABLÓN
              RowsZone(liga: liga),
              // LA TIRA DE ASALTO (v2.0 · la HOGUERA es la TUYA: el aro
              // mide el fuego real de tu semana, no un 2 fijo del canon)
              TierMap.forLiga(liga),
            ],
          ),
        ),
      ),
    );
  }
}

/// v14.51 · EL BANNER DE LA CEREMONIA (canon .cer-banner 6796 + HTML
/// 7238, 1:1) — «TU SEMANA QUEMÓ · la ceremonia te espera · VERLA ›».
/// La semana cerró y su ritual no se vio: la liga lo devuelve.
/// Toca = EL RITUAL con la verdad de tu semana; el × calla el aviso
/// (la ceremonia sigue esperando en la pestaña de la casa).
class _CerBanner extends StatefulWidget {
  const _CerBanner();

  @override
  State<_CerBanner> createState() => _CerBannerState();
}

class _CerBannerState extends State<_CerBanner>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 550))
    ..forward();
  }

  late final AnimationController _in;
  bool _cerrado = false;

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cerrado) return const SizedBox.shrink();
    final app = AppScope.of(context);
    return FadeTransition(
      // cerBanIn: translateY(-8)→0 + fade, cubic-bezier(.22,.9,.32,1)
      opacity: CurvedAnimation(
          parent: _in, curve: const Cubic(.22, .9, .32, 1)),
      child: SlideTransition(
        position: Tween<Offset>(
                begin: const Offset(0, -.11), end: Offset.zero)
            .animate(
                CurvedAnimation(parent: _in, curve: const Cubic(.22, .9, .32, 1))),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => app.abrirCeremonia(forzar: true),
            child: Container(
              key: const ValueKey('cer-banner'),
              // canon: linear-gradient(120deg, rgba(255,209,102,.16),
              // rgba(255,138,31,.08)) + borde .45 + glow 22 + inset hilo
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment(-1, 0),
                  end: Alignment(1, .4),
                  colors: [FColors.goldAt(0.16), FColors.flameAt(0.08)],
                ),
                border: Border.all(color: FColors.goldAt(0.45)),
                boxShadow: [
                  BoxShadow(color: FColors.emberAt(0.14), blurRadius: 22),
                ],
              ),
              child: Row(
                children: [
                  // cb-ic — la llama en su caja de oro
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [FColors.gold, FColors.ember]),
                      boxShadow: [
                        BoxShadow(color: FColors.emberAt(0.4), blurRadius: 8, offset: Offset(0, 2)),
                      ],
                    ),
                    child: Center(
                        child: svg(svgFlame24x28, w: 13, h: 15,
                            color: const Color(0xFF241300))),
                  ),
                  const SizedBox(width: 9),
                  // cb-t — TU SEMANA QUEMÓ · la ceremonia te espera
                  const Expanded(
                    child: Text.rich(TextSpan(children: [
                      TextSpan(
                          text: 'TU SEMANA QUEMÓ',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: F.gold)),
                      TextSpan(
                          text: ' · LA CEREMONIA TE ESPERA',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: F.cream)),
                    ])),
                  ),
                  // cb-go — VERLA ›
                  const Text('VERLA ›',
                      style: TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 7.4,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                          color: F.amber)),
                  const SizedBox(width: 8),
                  // cb-x — ahora no
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _cerrado = true),
                    child: Container(
                      width: 20,
                      height: 20,
                      margin: const EdgeInsets.only(left: 2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x0FFFF4D9),
                      ),
                      child: const Center(
                          child: Text('×',
                              style: TextStyle(
                                  fontSize: 12,
                                  height: 1,
                                  color: F.textDim))),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final LigaState liga;
  final LayerLink chipLink;
  const _Header({required this.liga, required this.chipLink});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final you = liga.you;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 16, 15, 14),
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: const Alignment(-.84, -2.1),
          end: const Alignment(.7, .9),
          colors: [FColors.emberAt(0.16), Colors.transparent],
          stops: [0, .6],
        ),
      ),
      child: Row(
        children: [
          // EL SIGILO
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              gradient: const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1E1E1E), Color(0xFF101010)]),
              border: Border.all(color: FColors.goldAt(0.35)),
              boxShadow: [
                BoxShadow(color: FColors.emberAt(0.14), blurRadius: 22),
              ],
            ),
            child: Center(
              child: _Breath(
                child: svg(svgFlame24x28, w: 33, h: 38),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('LA LIGA',
                    style: TextStyle(
                        fontFamily: F.fontDisplay,
                        fontSize: 29,
                        letterSpacing: 3.2,
                        height: 1,
                        color: F.gold,
                        shadows: [Shadow(color: FColors.goldAt(0.3), blurRadius: 18)])),
                const SizedBox(height: 4),
                Text(liga.lgMetaText(),
                    style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .6,
                        color: CX.metaBg)),
              ],
            ),
          ),
          // EL 4/7 — con su LayerLink: el week-pop cuelga de él (z38)
          CompositedTransformTarget(
            link: chipLink,
            child: GestureDetector(
              onTap: () => app.toggleWeekPop(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: F.glass,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: F.glassBorder),
                ),
                child: Row(
                  children: [
                    for (int i = 0; i < 7; i++) ...[
                      if (i > 0) const SizedBox(width: 3),
                      if (i == liga.todayIdx)
                        // v4.0 · D06 · wdPulse: el punto de HOY late 2s 1↔1.45
                        _WdPulse(
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: F.gold,
                              boxShadow: [BoxShadow(color: FColors.goldAt(0.95), blurRadius: 8)],
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < liga.todayIdx ? F.amber : FColors.goldAt(0.16),
                            boxShadow: i < liga.todayIdx
                                ? [BoxShadow(color: FColors.emberAt(0.75), blurRadius: 5)]
                                : null,
                          ),
                        ),
                    ],
                    const SizedBox(width: 4),
                    // v17.6.0 · el día REAL (1-7 · lunes a domingo).
                    Text('${liga.todayIdx + 1}/7',
                        style: const TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: F.gold)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// v4.0 · D06 · EL PUNTO DE HOY (canon .wd.today: wdPulse 2s scale 1↔1.45).
class _WdPulse extends StatefulWidget {
  final Widget child;
  const _WdPulse({required this.child});
  @override
  State<_WdPulse> createState() => _WdPulseState();
}

class _WdPulseState extends State<_WdPulse> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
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
        scale: 1 + .45 * math.sin(math.pi * _c.value),
        child: widget.child,
      ),
    );
  }
}

/// v4.0 · D05 · weekPopIn .3s kCuCasa: opacity 0→1, translateY -7→0, scale .97→1.
class _WeekPop extends StatefulWidget {
  final Widget child;
  const _WeekPop({required this.child});
  @override
  State<_WeekPop> createState() => _WeekPopState();
}

class _WeekPopState extends State<_WeekPop> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 300))..forward();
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
      builder: (_, __) {
        final t = kCuCasa.transform(_c.value);
        return Transform.translate(
          offset: Offset(0, -7 * (1 - t)),
          child: Transform.scale(
            scale: .97 + .03 * t,
            child: Opacity(opacity: t, child: widget.child),
          ),
        );
      },
    );
    // (v14.31 · el nacimiento vive en capa propia: quien monta este
    // vuelo ya lo envuelve — ver el RepaintBoundary del padre.)
    // (v14.31 · el nacimiento vive en capa propia: quien monta este
    // vuelo ya lo envuelve — ver el RepaintBoundary del padre.)
  }
}

/// El cuerpo del popover (cristal blur 18 + saturate 1.4, borde ámbar .35).
class _WeekPopCard extends StatelessWidget {
  final User you;
  final LigaState liga;
  const _WeekPopCard({required this.you, required this.liga});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      key: const ValueKey('week-pop-card'),
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ui.ImageFilter.compose(
          outer: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18, tileMode: TileMode.mirror),
          inner: const ui.ColorFilter.matrix(<double>[
            1.06, -0.06, -0.02, 0, 0, // saturate(1.4) aprox. suave
            -0.02, 1.04, -0.02, 0, 0,
            -0.02, -0.06, 1.10, 0, 0,
            0, 0, 0, 1, 0,
          ]),
        ),
        child: Container(
          width: 238,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xF018140E), Color(0xF20F0D09)]),
            border: Border.all(color: FColors.emberAt(0.35)),
            boxShadow: [
              BoxShadow(color: FColors.scrim(0.6), blurRadius: 46, offset: Offset(0, 18)),
              BoxShadow(color: FColors.emberAt(0.1), blurRadius: 24),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min, // v4.6 · LO NECESARIO, no 829px
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  const Text('TU SEMANA',
                      style: TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.8,
                          color: F.amber)),
                  const SizedBox(width: 7),
                  Text('${you.fire}',
                      style: const TextStyle(
                          fontFamily: F.fontNum, fontSize: 15, height: 1, color: Color(0xFFFFE9B8))),
                  const SizedBox(width: 3),
                  const Text('FUEGOS',
                      style: TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 6.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                          color: F.textLow)),
                ],
              ),
              const SizedBox(height: 8),
              WeekCells(u: you, liga: liga),
            ],
          ),
        ),
      ),
    );
  }
}

class _Breath extends StatefulWidget {
  final Widget child;
  const _Breath({required this.child});
  @override
  State<_Breath> createState() => _BreathState();
}

class _BreathState extends State<_Breath> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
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
      builder: (_, __) => Transform.translate(
        offset: Offset(0, -0.5 * _c.value),
        child: Transform.scale(
          scale: 1 + .045 * _c.value,
          child: Opacity(opacity: 1 - .08 * _c.value, child: widget.child),
        ),
      ),
    );
  }
}

/// LA FICHA DEL MARCADOR — TÚ #8/30 ▲1 | LA FRONTERA.
class StickyBar extends StatelessWidget {
  final LigaState liga;
  const StickyBar({super.key, required this.liga});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final g = liga.gateState();
    final you = g.you;

    // LA FRONTERA (v31): fuera de zona → FALTAN n · el de arriba;
    // en zona → rival más cercano (LLEVAS/FALTAN)
    const zona = 7;
    final above = you.rank > 1 ? liga.byRank(you.rank - 1) : null;
    final below = liga.byRank(you.rank + 1);
    String mode = 'chase';
    User? rival = above;
    int n = 0;
    if (you.rank > zona) {
      rival = above;
      n = rival != null ? math.max(rival.fire - you.fire, 1) : 0;
    } else if (above == null && below != null) {
      mode = 'lead';
      rival = below;
      n = math.max(you.fire - below.fire, 0);
    } else if (above != null && below != null) {
      final dA = (above.fire - you.fire).abs();
      final dB = (you.fire - below.fire).abs();
      if (dB < dA) {
        mode = 'lead';
        rival = below;
        n = math.max(you.fire - below.fire, 0);
      } else {
        n = math.max(above.fire - you.fire, 1);
      }
    } else if (above != null) {
      n = math.max(above.fire - you.fire, 1);
    }

    // v4.0 · stickyIn (canon 1522-1524: .6s kCuCasa delay .35s) + :active .965
    return _StickyIn(
      child: _StickyPress(
        onTap: () {
          // EL TELETRANSPORTE: la ficha te planta en tu sitio
          app.switchView(AppView.liga);
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          // v1.4 · MÁXIMOS FOTOGRAMAS: la barra vive FIJA sobre filas que
          // arden — su blur(15)+saturate era GPU por fotograma. El vidrio
          // se pinta (gradiente translúcido del canon).
          child: Container(
              height: 70,
              padding: const EdgeInsets.only(left: 14, right: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment(-0.87, -0.5),
                  end: Alignment(0.87, 0.5),
                  colors: [CX.stickyGlass1, CX.stickyGlass2],
                ),
                border: Border.all(color: FColors.goldAt(0.55)),
                boxShadow: [
                  BoxShadow(color: FColors.scrim(0.62), blurRadius: 50, offset: Offset(0, 22)),
                  BoxShadow(color: FColors.emberAt(0.18), blurRadius: 30),
                ],
              ),
              child: Row(
                children: [
                  // ① TU PUESTO
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [F.gold, F.amber]),
                        ),
                        child: const Text('TÚ',
                            style: TextStyle(
                                fontFamily: F.fontData,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                                color: CX.chipYouInk)),
                      ),
                      const SizedBox(width: 7),
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: '#${you.rank}',
                            style: TextStyle(
                                fontFamily: F.fontNum,
                                fontSize: 24,
                                letterSpacing: .5,
                                height: 1,
                                color: F.gold,
                                shadows: [Shadow(color: FColors.goldAt(0.45), blurRadius: 18)])),
                        TextSpan(
                            text: '/30',
                            style: const TextStyle(fontFamily: F.fontData, fontSize: 9, color: F.textLow)),
                      ])),
                      if (liga.risen) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: FColors.emberAt(0.16),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: FColors.emberAt(0.45)),
                          ),
                          child: Text('▲${math.max(8 - you.rank, 1)}',
                              style: const TextStyle(
                                  fontFamily: F.fontData,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .8,
                                  color: F.amber)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(width: 12),
                  // st-sep
                  Container(
                    width: 1,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, FColors.goldAt(0.25).withAlpha(38), Colors.transparent]),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // ② LA FRONTERA — con EL SUELO DE BRASAS bajo el número
                  Expanded(
                    child: Center(
                      child: _Frontier(mode: mode, n: n, rival: rival?.name.toUpperCase() ?? ''),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }
}

/// v4.0 · stickyIn (canon): translateY 88→0 + fade, .6s kCuCasa con delay
/// .35s (los primeros 350ms quietos — sin Timers: el intervalo vive dentro).
class _StickyIn extends StatefulWidget {
  final Widget child;
  const _StickyIn({required this.child});
  @override
  State<_StickyIn> createState() => _StickyInState();
}

class _StickyInState extends State<_StickyIn> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600))..forward();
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
      builder: (_, __) {
        // delay .35s: quieto (88px abajo, opacidad 0) hasta 350/600
        final raw = _c.value * 600;
        final p = (raw < 350) ? 0.0 : kCuCasa.transform((raw - 350) / 250);
        return Opacity(
          opacity: p,
          child: Transform.translate(
            offset: Offset(0, 88 * (1 - p)),
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// v4.0 · .sticky:active scale .965 (transición .16s kCuRebote).
class _StickyPress extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  const _StickyPress({required this.onTap, required this.child});
  @override
  State<_StickyPress> createState() => _StickyPressState();
}

class _StickyPressState extends State<_StickyPress> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .965 : 1,
        duration: const Duration(milliseconds: 160),
        curve: kCuRebote,
        child: widget.child,
      ),
    );
  }
}

/// LA FRONTERA (v27·v31) — FALTAN/LLEVAS {n} · {rival} con EL SUELO DE
/// BRASAS (v27.1) y v4.0 · D25 · stFHot: a una batalla (≤4) el número
/// respira en brillo (1↔1.38, 2s) — capa propia, sin pisar el gap-tick.
class _Frontier extends StatefulWidget {
  final String mode; // 'chase' | 'lead'
  final int n;
  final String rival;
  const _Frontier({required this.mode, required this.n, required this.rival});

  @override
  State<_Frontier> createState() => _FrontierState();
}

class _FrontierState extends State<_Frontier> with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _tick = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
    _hot = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
  }

  late final AnimationController _breath;
  late final AnimationController _tick;
  late final AnimationController _hot;

  @override
  void didUpdateWidget(covariant _Frontier old) {
    super.didUpdateWidget(old);
    if (old.n != widget.n || old.mode != widget.mode) {
      _tick.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    _tick.dispose();
    _hot.dispose();
    super.dispose();
  }

  double _textW(String s, TextStyle st) {
    final tp = TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr)..layout();
    return tp.width;
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.mode == 'lead';
    final n = widget.n;
    final hot = !lead && n <= 4; // v4.0 · D25: una batalla → respira
    const lStyle = TextStyle(
        fontFamily: F.fontData, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.8, color: Color(0xFFB3A98F));
    final nColor = lead
        ? const Color(0xFF3FD97E)
        : (n <= 4 ? F.amber : (n <= 12 ? F.gold : F.cream));
    final nStyle = TextStyle(
        fontFamily: F.fontNum,
        fontSize: 25,
        letterSpacing: .4,
        height: 1,
        color: nColor,
        shadows: lead
            ? const [Shadow(color: Color(0x613FD97E), blurRadius: 14)]
            : n <= 4
                ? [Shadow(color: FColors.flameAt(0.7), blurRadius: 20), Shadow(color: FColors.emberAt(0.4), blurRadius: 6)]
                : [Shadow(color: FColors.goldAt(0.35), blurRadius: 12)]);
    const rStyle = TextStyle(
        fontFamily: F.fontData, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: F.amber);

    final label = lead ? 'LLEVAS' : 'FALTAN';
    // --gx: el suelo se centra bajo el NÚMERO (v31), no bajo el grupo.
    // v4.8 · EL BUG DEL +12: cx sumaba padL como en el HTML — pero allí
    // offsetLeft y left:calc() comparten el MISMO origen (el padding-edge)
    // y aquí el Padding está FUERA del Stack: el número nace en x=0 de
    // la caja y la línea se iba 12px a su derecha (sonda: dx=12.0 clavado).
    final labelW = _textW(label, lStyle);
    final nW = _textW('$n', nStyle);
    const gap = 10.0; // .st-frontier{gap:10px}
    // (el FittedBox de lo justo puede encoger el grupo: el LayoutBuilder
    //  de abajo re-escala cx con la escala REAL, como el navegador mide
    //  offsetLeft del elemento ya renderizado)
    double cx = labelW + gap + nW / 2;
    // LA LÍNEA ES LA DISTANCIA: gw = 30 + n·5.2 → [34,150]
    double gw = 30 + n * 5.2;
    if (gw < 34) gw = 34;
    if (gw > 150) gw = 150;

    return AnimatedBuilder(
      animation: Listenable.merge([_breath, _tick, _hot]),
      builder: (context, _) {
        // stFloor: opacity .8↔1 · stFloorTick: brightness 1.9→1
        final floorOpacity = .8 + .2 * _breath.value;
        final tickV = _tick.isAnimating ? _tick.value : 1.0;
        final boost = _tick.isAnimating ? (1.9 - .9 * tickV) : 1.0;
        final numFlash = _tick.isAnimating && tickV < .45;
        // v4.0 · D25 · stFHot 2s: brightness 1↔1.38 cuando está a una batalla
        final hotB = 1 + .38 * _hot.value;
        Widget num = Transform.translate(
          // gap-tick: salto -2px que vuelve
          offset: Offset(0, _tick.isAnimating ? -2 * (1 - tickV) : 0),
          child: Text('$n',
              style: numFlash
                  ? nStyle.copyWith(color: const Color(0xFFFFE9B8), shadows: [
                      Shadow(color: FColors.emberAt(0.9), blurRadius: 18),
                    ])
                  : nStyle),
        );
        if (hot) {
          num = ColorFiltered(
            colorFilter: ColorFilter.matrix(<double>[
              hotB, 0, 0, 0, 0,
              0, hotB, 0, 0, 0,
              0, 0, hotB, 0, 0,
              0, 0, 0, 1, 0,
            ]),
            child: num,
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
          child: SizedBox(
            height: 25,
            child: LayoutBuilder(builder: (context, cns) {
              // v4.8 · la escala REAL del FittedBox (scaleDown): si el grupo
              // no cabe, se encoge — y el centro del número se mueve con él.
              // El canon mide el offsetLeft del elemento RENDERIZADO; aquí
              // lo reproducimos: escala = min(1, anchoDisponible/anchoGrupo).
              final rivW = _textW('· ${widget.rival}', rStyle);
              final groupW = labelW + gap + nW + gap + rivW;
              final sc = math.min(1.0, cns.maxWidth / groupW);
              final cxScaled = cx * sc;
              return Stack(
              clipBehavior: Clip.none,
              children: [
                // v4.2 · a 371 la barra TÚ aprieta LA FRONTERA a ~108px:
                // el grupo (label+número+rival) encaja con scaleDown (1:1
                // en anchuras normales, se encoge ≤2% en las justas)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: lStyle),
                      const SizedBox(width: gap),
                      num,
                      const SizedBox(width: gap),
                      Text('· ${widget.rival}', style: rStyle),
                    ],
                  ),
                ),
                // EL SUELO DE BRASAS (::before) — bottom:4px del grupo
                // v4.8 · cxScaled: el suelo SIGUE al número aunque el
                // grupo se encogue (la frontera se mueve, la línea la sigue)
                Positioned(
                  left: cxScaled - gw / 2,
                  bottom: -5,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: floorOpacity,
                      child: Container(
                        width: gw,
                        height: 2,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: lead
                              ? const LinearGradient(colors: [
                                  Color(0x003FD97E), Color(0x6B3FD97E), Color(0xD98CF0B4), Color(0x6B3FD97E), Color(0x003FD97E)
                                ], stops: [0, .28, .5, .72, 1])
                              : LinearGradient(colors: [
                                  Colors.transparent, FColors.emberAt(0.5), FColors.goldAt(0.8), FColors.emberAt(0.5), Colors.transparent
                                ], stops: [0, .28, .5, .72, 1]),
                          boxShadow: [
                            BoxShadow(
                                color: lead ? const Color(0x613FD97E) : FColors.flameAt(0.4),
                                blurRadius: 4,
                                offset: const Offset(0, 1)),
                            BoxShadow(
                                color: lead ? const Color(0x3D3FD97E) : FColors.flameAt(0.28),
                                blurRadius: 9 * boost),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
            }),
          ),
        );
      },
    );
  }
}

/// v4.0 · D27 · EL TOAST DEL CANON (1894-1905): nace ARRIBA bajo la statusbar
/// (top:64, translateY -22→-12), caja radius 10, oro 11px/800/1.4 uppercase,
/// toastIn .45s kCuRebote. Visible 1900ms (lo apara AppState).
class _ToastHost extends StatefulWidget {
  final AppState app;
  const _ToastHost({required this.app});
  @override
  State<_ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<_ToastHost> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _in = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  }

  late final AnimationController _in;

  @override
  void didUpdateWidget(covariant _ToastHost old) {
    super.didUpdateWidget(old);
    if (widget.app.toastOn && !old.app.toastOn) _in.forward(from: 0);
    // v16 · r27b (§11): la bandera premiumPanelOn abre el panel REAL
    // (una vez — la bandera se baja al atenderla).
    if (widget.app.premiumPanelOn && !old.app.premiumPanelOn) {
      widget.app.premiumPanelOn = false;
      // v17.4.0 · EL PANEL YA NO NACE EN PLENA CONSTRUCCIÓN — abrir un
      // diálogo dentro de didUpdateWidget (fase de build) podía disparar
      // «markNeedsBuild called during build» y dejar el panel sin abrir.
      // Nace en el post-frame, con el árbol quieto.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) mostrarPanelPremium50(context);
      });
    }
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Positioned(
      top: 64,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: AnimatedBuilder(
            animation: _in,
            builder: (_, __) {
              final shown = app.toastOn ? 1.0 : 0.0;
              final t = kCuRebote.transform(_in.value);
              return Opacity(
                opacity: shown * t,
                child: Transform.translate(
                  offset: Offset(0, -12 - 10 * (1 - t)),
                  child: _Toast(msg: app.toastMsg),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  final String msg;
  const _Toast({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xF014110C),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: FColors.emberAt(0.45)),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.5), blurRadius: 40, offset: Offset(0, 16)),
          BoxShadow(color: FColors.emberAt(0.18), blurRadius: 24),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          svg(svgFlame24x28, w: 13, h: 15),
          const SizedBox(width: 8),
          Text(msg.toUpperCase(),
              style: const TextStyle(
                  fontFamily: F.fontData, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: F.gold)),
        ],
      ),
    );
  }
}

/// v4.0 · D26 · EL TEATRO DEL ASCENSO (canon playRankup 10573-10634):
/// 650 toast → 900 cruce (FLIP de rows.dart + rising + flare) → 26 brasas
/// → 1320 el velo con rankupIn .55s kCuRebote → 2400 y fuera.
/// ASCIENDES 44px con GRADIENTE 160° y el velo rgba(6,5,3,.55)+blur 6.
class _RankupTheater extends StatefulWidget {
  final AppState app;
  const _RankupTheater({required this.app});
  @override
  State<_RankupTheater> createState() => _RankupTheaterState();
}

class _RankupTheaterState extends State<_RankupTheater> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400));
    _c.forward();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        widget.app.endRankupVeil();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final you = app.liga.you;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 2400; // ms
        // el velo entra a 1320ms con rankupIn 550ms
        final veilOn = t >= 1320;
        final vp = (veilOn ? kCuRebote.transform(((t - 1320) / 550).clamp(0.0, 1.0)) : 0.0).clamp(0.0, 1.0);
        // las brasas: 26 partículas desde tu fila entre 900 y 1900ms
        final emberT = ((t - 900) / 1000).clamp(0.0, 1.0);
        return Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              children: [
                if (veilOn)
                  Opacity(
                    // v1.4 · sin blur: la celebración JAMÁS tiemble
                    opacity: vp,
                    child: Container(color: const Color(0x9A060503)),
                  ),
                if (veilOn)
                  Center(
                    child: Opacity(
                      opacity: vp,
                      child: Transform.scale(
                        scale: .7 + .3 * vp,
                        child: Transform.translate(
                          offset: Offset(0, 30 * (1 - vp)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 30),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              gradient: const LinearGradient(
                                  begin: Alignment(-.42, -.94), // 160deg
                                  end: Alignment(.42, .94),
                                  colors: [Color(0xEB18140E), Color(0xF00E0C08)]),
                              border: Border.all(color: FColors.goldAt(0.55)),
                              boxShadow: [
                                BoxShadow(color: FColors.scrim(0.6), blurRadius: 80, offset: Offset(0, 30)),
                                BoxShadow(color: FColors.emberAt(0.28), blurRadius: 60),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('LA FRONTERA SE MUEVE',
                                    style: TextStyle(
                                        fontFamily: F.fontData,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 3.6,
                                        color: F.amber)),
                                const SizedBox(height: 8),
                                // ASCIENDES 44px con gradiente 160° + drop-shadow
                                ShaderMask(
                                  shaderCallback: (b) => const LinearGradient(
                                    begin: Alignment(-.42, -.94),
                                    end: Alignment(.42, .94),
                                    colors: [Color(0xFFFFF3D9), FColors.gold, FColors.flame],
                                    stops: [0, .55, 1],
                                  ).createShader(b),
                                  blendMode: BlendMode.srcIn,
                                  child: Text('ASCIENDES',
                                      style: TextStyle(
                                          fontFamily: F.fontDisplay,
                                          fontSize: 44,
                                          letterSpacing: 2,
                                          height: 1,
                                          color: F.cream,
                                          shadows: [Shadow(color: FColors.emberAt(0.4), blurRadius: 18, offset: Offset(0, 4))])),
                                ),
                                const SizedBox(height: 4),
                                Text(app.rankupWhy.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontFamily: F.fontData,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.6,
                                        color: F.textMid)),
                                const SizedBox(height: 10),
                                // v4.2 · la píldora encaja con scaleDown a
                                // 371 (el canon deja que la carta crezca; en
                                // Flutter la encojemos 2% antes que desbordar)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(99),
                                    gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [FColors.goldAt(0.2), FColors.emberAt(0.1)]),
                                    border: Border.all(color: FColors.goldAt(0.55)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      svg(svgArrowUpSmall, w: 11, h: 11),
                                      const SizedBox(width: 6),
                                      Text('ASCIENDEN 7 · LUN 04:00',
                                          style: TextStyle(
                                              fontFamily: F.fontData,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 2.2,
                                              color: F.gold)),
                                    ],
                                  ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                // la ráfaga de 26 brasas desde TU fila (ember-canvas z69)
                if (emberT > 0 && emberT < 1)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _EmberBurstPainter(
                        progress: emberT,
                        origin: RowAnchors.originOf(you.rank) ??
                            const Offset(196, 640), // fallback: la barra TÚ
                        count: 26,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// v4.0 · D26 · La ráfaga de brasas del cruce (embers.burst(26) del canon):
/// partículas ámbar que salen en abanico de TU fila y se apagan.
class _EmberBurstPainter extends CustomPainter {
  final double progress;
  final Offset origin;
  final int count;
  _EmberBurstPainter({required this.progress, required this.origin, required this.count});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = List<double>.generate(count * 3, (i) {
      int h = (i + 7) * 374761393;
      h = (h ^ (h >> 13)) * 1274126177;
      return ((h ^ (h >> 16)) & 0xFFFF) / 65535;
    });
    for (int i = 0; i < count; i++) {
      final ang = -math.pi / 2 + (rnd[i] - .5) * 2.2; // abanico hacia arriba
      final speed = 60 + rnd[count + i] * 90;
      final life = progress; // 0..1
      final dist = speed * (1 - math.pow(1 - life, 2)); // ease-out
      final x = origin.dx + math.cos(ang) * dist;
      final y = origin.dy + math.sin(ang) * dist - 18 * life;
      final a = (1 - life) * .9;
      if (a <= 0.02) continue;
      final p = Paint()
        ..color = Color.fromRGBO(255, 150 + (40 * rnd[count * 2 + i]).round(), 40, a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
      canvas.drawCircle(Offset(x, y), 1.6 + 1.4 * (1 - life), p);
    }
  }

  @override
  bool shouldRepaint(_EmberBurstPainter old) => old.progress != progress;
}
