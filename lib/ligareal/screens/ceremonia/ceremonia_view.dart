// ═══ LA CEREMONIA — puerto 1:1 de viewCierre (FUEGO-v37.19 líneas 7190-7256) ═══
// DOS estados (renderCerState 14589): LA EXPECTATIVA (la semana viva, el
// countdown al lunes 04:00 y la proyección) y EL RITUAL (la ceremonia que se
// gana al cerrar la semana: count-up, sello estampado y lluvia de brasas).
// CSS: bloque 016-ceremonia-de-cierre + .cerp-* (5613-5636) + CTA v37.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../app_state.dart';
import '../../core/shape_glow.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import '../../engine/rng.dart';
import '../estilo2/est_widgets.dart';
import '../../../theme/fuego_tokens.dart';

/// El reloj de la ceremonia (CERSTATE del canon) — v14.51: el estado
/// vive en AppState (cerPendiente/cerPerdida/cerAckSemana, persistido
/// en kv): sobrevive a reinicios. Esta clase queda como fachada fina
/// para los arneses antiguos (los tests inyectan su reloj).
class CeremonyClock {
  static bool acknowledged = false;

  /// ¿La semana que arrancó en el último lunes 04:00 aún no ha sido vista?
  static bool closedFor(DateTime now) {
    if (acknowledged) return false;
    final nowMs = now.millisecondsSinceEpoch;
    final next = nextMonday04(nowMs);
    final prev = next - 7 * 86400000; // el lunes 04:00 que abrió ESTA semana
    return nowMs - prev < 24 * 3600000;
  }
}

/// cerProjected (canon 14560): si la semana cerrara hoy, ¿qué pasaría?
({String v, String s, String cls}) cerProjected(int rank) {
  if (rank == 1) return (v: 'REINAS', s: 'EL TRONO ES TUYO — EL LUNES LO SELLAS', cls: '');
  if (rank <= 7) return (v: 'ASCIENDES', s: 'ENTRE LOS 7 QUE SUBEN — ARDE PARA MÁS', cls: '');
  if (rank <= 23) return (v: 'EN LA PELEA', s: 'A ${rank - 7} DEL ASCENSO — ARDE', cls: 'mid');
  return (v: 'DESCIENDES', s: 'TUS QUEMADOS NUNCA BAJAN — ARDE', cls: 'risk');
}

String _fmtNum(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    b.write(s[i]);
    final rem = s.length - 1 - i;
    if (rem > 0 && rem % 3 == 0) b.write('.');
  }
  return b.toString();
}

/// syncCierre (canon 8321): el veredicto honesto del ritual — cuatro bandas.
class _RitualVerdict {
  final String vt, sub, cta, cls;
  final bool crown;
  const _RitualVerdict(this.vt, this.sub, this.cta, this.cls, {this.crown = false});
}

_RitualVerdict _syncCierre({required int rank, required int weeksWon, required int legacy}) {
  if (rank == 1) {
    final w = math.max(weeksWon, 1);
    return _RitualVerdict(
      'REINAS',
      w >= 3
          ? 'EL SELLO ES TUYO · GRABADO PARA SIEMPRE'
          : '${math.min(w, 3)}/3 SEMANAS COMO #1 · EL SELLO SE GRABA',
      'DEFENDER EL TRONO',
      '',
      crown: true,
    );
  }
  if (rank <= 7) {
    return const _RitualVerdict('ASCIENDES', 'ENTRE LOS 7 QUE SUBEN · LUNES 04:00', 'ENTRAR EN INCENDIO', '');
  }
  if (rank <= 23) {
    final d = rank - 7;
    return _RitualVerdict(
        'EN LA PELEA', 'A ${d == 1 ? 'UNO' : d} DEL ASCENSO · EL #7 SE DECIDE EL LUNES', 'SEGUIR LA PELEA', 'mid');
  }
  return _RitualVerdict('DESCIENDES', 'TU $_fmtNum(legacy) QUEMADOS NUNCA BAJAN', 'VOLVER A ARDER', 'risk');
}

/// LA LLAMA DEL SIGILO (flameSVG gT4+core) — respira como el veredicto.
class SigilFlame extends StatefulWidget {
  final double w, h;
  const SigilFlame({super.key, required this.w, required this.h});
  @override
  State<SigilFlame> createState() => _SigilFlameState();
}

class _SigilFlameState extends State<SigilFlame> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flame = svg(
      '<svg viewBox="0 0 24 28"><path d="M12 1.5C12 1.5 4 10 4 16a8 8 0 0 0 16 0C20 10 12 1.5 12 1.5Z" fill="url(#gT4)"/><path d="M12 10.5C12 10.5 8.5 14.5 8.5 17.5a3.5 3.5 0 0 0 7 0C15.5 14.5 12 10.5 12 10.5Z" fill="url(#gCore)"/></svg>',
      w: widget.w,
      h: widget.h,
    );
    return SizedBox(
      width: widget.w,
      height: widget.h,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeInOut.transform(_c.value);
          final scale = 1 + .06 * t;
          // verdictBurn del canon: drop-shadow 20→34px (σ=blur/2) SOBRE LA SILUETA
          // (jamás un recuadro: un boxShadow de Flutter dibujaría un rectángulo)
          return Transform.scale(
            scale: scale,
            child: ShapeGlow(
              color: Color.lerp(FColors.emberAt(0.6), FColors.goldAt(0.95), t)!,
              sigma: 10 + 7 * t,
              child: flame,
            ),
          );
        },
      ),
    );
  }
}

/// LA LLUVIA DE BRASAS (Embers.rain · canon 10333-10378) — 34 brasas cayendo
/// con vaivén. El lienzo del canon mide 300×150 en la esquina del viewCierre
/// (canvas replaced-element con inset:0) — bug del canon replicado 1:1.
class EmberRain extends StatefulWidget {
  const EmberRain({super.key});
  @override
  State<EmberRain> createState() => _EmberRainState();
}

class _EmberRainState extends State<EmberRain> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _EmberSim _sim = _EmberSim();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_sim.advanceTo(elapsed.inMilliseconds.toDouble())) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: 300,
        height: 150,
        child: CustomPaint(painter: _EmberPainter(_sim), size: const Size(300, 150)),
      ),
    );
  }
}

class _Drop {
  double x, y, vx, vy, r, sway;
  double life = 1;
  final double dec;
  final Color col;
  _Drop(this.x, this.y, this.vx, this.vy, this.r, this.dec, this.sway, this.col);
}

class _EmberSim {
  static const _cols = [FColors.ember, FColors.gold, Color(0xFFFFF3D9)];
  final List<_Drop> _ps = [];
  final Mulberry32 _rng = Mulberry32(7331); // determinista (goldens estables)
  double _t = 0;
  bool _seeded = false;

  _Drop _drop(bool seed) {
    return _Drop(
      _rng.next() * 300,
      seed ? _rng.next() * 150 : -12,
      (_rng.next() - .5) * .6,
      1 + _rng.next() * 2.2,
      1 + _rng.next() * 2.2,
      .0038 + _rng.next() * .003,
      _rng.next() * math.pi * 2,
      _cols[(_rng.next() * 3).floor()],
    );
  }

  /// Avanza la simulación a tMs (paso fijo 16.6ms). true si hay fotograma nuevo.
  bool advanceTo(double tMs) {
    if (tMs < 640) return false; // enterCeremony: la lluvia nace a los 640ms
    if (!_seeded) {
      _seeded = true;
      for (int i = 0; i < 34; i++) {
        _ps.add(_drop(true));
      }
    }
    var moved = false;
    while (_t + 16.6 <= tMs) {
      _t += 16.6;
      moved = true;
      _ps.removeWhere((p) => p.life <= 0 || p.y > 170);
      for (final p in _ps) {
        p.life -= p.dec;
        p.sway += .04;
        p.x += p.vx + math.sin(p.sway) * .5;
        p.y += p.vy;
      }
      if (_ps.length < 34 && _rng.next() < .3) _ps.add(_drop(false));
    }
    return moved;
  }

  void paint(Canvas canvas) {
    final p = Paint();
    for (final d in _ps) {
      if (d.life <= 0) continue;
      p.color = d.col.withValues(alpha: d.life.clamp(0, 1));
      p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 4); // shadowBlur 8 ≈ σ4
      canvas.drawCircle(Offset(d.x, d.y), d.r, p);
    }
  }
}

class _EmberPainter extends CustomPainter {
  final _EmberSim sim;
  _EmberPainter(this.sim);
  @override
  void paint(Canvas canvas, Size size) => sim.paint(canvas);
  @override
  bool shouldRepaint(_EmberPainter old) => true;
}

/// ═══ LA VISTA ═══
class CeremoniaView extends StatefulWidget {
  /// Reloj inyectable (goldens deterministas; producción: DateTime.now).
  final DateTime Function()? clock;

  /// Override global de reloj para goldens a través del shell (se limpia solo
  /// en producción — siempre null fuera de tests).
  static DateTime Function()? testClock;

  /// Fuerza EL RITUAL (goldens / el banner de LA LIGA cuando te la perdiste).
  final bool forceRitual;

  const CeremoniaView({super.key, this.clock, this.forceRitual = false});

  @override
  State<CeremoniaView> createState() => _CeremoniaViewState();
}

class _CeremoniaViewState extends State<CeremoniaView> with TickerProviderStateMixin {
  late bool _closed;
  bool _cerradoListo = false; // v14.51 · el estado vive en AppState: se lee al primer build
  late final AnimationController _cer; // la línea de tiempo de enterCeremony
  Ticker? _cd; // el reloj de LA EXPECTATIVA (late mientras se ve)

  DateTime get _now =>
      widget.clock?.call() ?? CeremoniaView.testClock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    // v14.51 · LA CEREMONIA VIVA — el veredicto de «¿la semana cerró?»
    // lo firma el ESTADO (persistido: cerPendiente) + el forceRitual
    // (el banner de la liga y el botón del taller del Director).
    _closed = widget.forceRitual;
    _cer = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_cerradoListo) {
      _cerradoListo = true;
      final app = AppScope.of(context);
      final pendiente = app.cerPendiente() || app.cerForce;
      if (pendiente && !_closed) {
        _closed = true;
      }
      if (_closed) {
        _cer.forward(from: 0);
      } else {
        _cd = createTicker((_) => setState(() {}));
        _cd!.start();
      }
    }
  }

  @override
  void dispose() {
    _cer.dispose();
    _cd?.dispose();
    super.dispose();
  }

  /// EL CTA del ritual: el folio en blanco devuelve el tab a LA EXPECTATIVA.
  void _newWeek(AppState app) {
    // v14.51 · el ack PERSISTE (kv): la ceremonia no vuelve a nacer
    // para la misma semana tras reiniciar.
    app.cerAckSemana();
    setState(() {
      _closed = false;
      CeremonyClock.acknowledged = true; // fachada para arneses viejos
      _cd = createTicker((_) => setState(() {}));
      _cd!.start();
    });
    app.showToast('FOLIO EN BLANCO · TU ${app.liga.ownerWeek() + 1}ª SEMANA');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Stack(children: [
      if (_closed)
        _Ritual(cer: _cer, onNewWeek: () => _newWeek(app))
      else
        _Expectativa(now: _now, app: app),
    ]);
  }
}

// ── LA EXPECTATIVA (cer-prep) ──
class _Expectativa extends StatelessWidget {
  final DateTime now;
  final AppState app;
  const _Expectativa({required this.now, required this.app});

  @override
  Widget build(BuildContext context) {
    final you = app.liga.you;
    final pj = cerProjected(you.rank);
    final ms = nextMonday04(now.millisecondsSinceEpoch) - now.millisecondsSinceEpoch;
    final win = app.warYou >= app.warRiv;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 42, 16, 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // .cer-head
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 2),
            child: Column(
              children: [
                Text('TU SEMANA ${app.liga.ownerWeek()} · VIVA',
                    style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.4,
                        color: F.amber)),
                const SizedBox(height: 6),
                const Text('EL LUNES SE CONGELA',
                    style: TextStyle(
                        fontFamily: F.fontDisplay,
                        fontSize: 42,
                        letterSpacing: 2.5,
                        height: 1,
                        color: F.cream)),
              ],
            ),
          ),
          // .cerp-cd-wrap — la losa del countdown
          Container(
            margin: const EdgeInsets.fromLTRB(2, 10, 2, 0),
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      begin: Alignment(0, -1),
                      end: Alignment(0, 1),
                      colors: [Color(0xFF292019), Color(0xFF1B150D), Color(0xFF151009)],
                      stops: [0, .55, 1],
                    ),
                    border: Border.all(color: FColors.emberAt(0.2)),
                    boxShadow: [
                      BoxShadow(color: FColors.scrim(0.38), blurRadius: 12, offset: Offset(0, 10)),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text('LA CEREMONIA SE PREPARA',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.4,
                              color: F.textLow)),
                      const SizedBox(height: 8),
                      Text(fmtCd(ms < 0 ? 0 : ms),
                          style: TextStyle(
                              fontFamily: F.fontNum,
                              fontSize: 33,
                              height: 1,
                              letterSpacing: 1.5,
                              color: F.gold,
                              shadows: [
                                Shadow(color: FColors.scrim(0.72), offset: Offset(0, -1)),
                                Shadow(color: Color(0x4DFFF4D9), offset: Offset(0, 1)),
                                Shadow(color: Color(0x73FF9628), blurRadius: 9),
                              ])),
                      const SizedBox(height: 8),
                      const Text('LUNES 04:00 · EL FOLIO SE BLANQUEA',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 6.8,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.8,
                              color: F.textLow)),
                    ],
                  ),
                ),
                // radial-gradient(120% 105% at 50% -55%, rgba(255,150,40,.13)…)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: RadialGradient(
                          center: const Alignment(0, -1.1),
                          radius: 1.05,
                          colors: [Color(0x21FF9628), Colors.transparent],
                          stops: [0, .46],
                        ),
                      ),
                    ),
                  ),
                ),
                // inset 0 1px 0 rgba(255,233,184,.14)
                Positioned(
                  top: 1,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    child: Container(
                      height: 1,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Color(0x24FFE9B8), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                ),
                // inset 0 -1px 0 rgba(0,0,0,.55)
                Positioned(
                  bottom: 1,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    child: Container(
                      height: 1,
                      color: FColors.scrim(0.55),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // #cerpSeal — la proyección NACE visible (sigil-big 82×94)
          _Verdict(
            cls: pj.cls,
            margin: const EdgeInsets.fromLTRB(2, 10, 2, 2),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              children: [
                Text('SI LA SEMANA CERRARA HOY',
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 7,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.6,
                        color: F.gold,
                        shadows: [Shadow(color: FColors.emberAt(0.4), blurRadius: 5)])),
                const SizedBox(height: 18),
                const SigilFlame(w: 82, h: 94),
                const SizedBox(height: 10),
                _VtText(text: pj.v, cls: pj.cls),
                const SizedBox(height: 2),
                Text(pj.s,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                        color: F.textMid)),
              ],
            ),
          ),
          // .snap-row — las tres verdades de la semana viva
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
            child: Row(
              children: [
                Expanded(child: _SnapMini('${you.fire}', 'TU FUEGO DE LA SEMANA')),
                const SizedBox(width: 7),
                Expanded(child: _SnapMini('#${you.rank}', 'PUESTO HOY')),
                const SizedBox(width: 7),
                Expanded(child: _SnapMini(win ? 'GANANDO' : 'PERDIENDO', 'LA GUERRA', gold: win)),
              ],
            ),
          ),
          // .cer-note
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 0),
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4,
                    height: 1.6,
                    color: F.textLow),
                children: const [
                  TextSpan(text: 'EL PODIO PAGA '),
                  TextSpan(text: '+10 · +7 · +5', style: TextStyle(color: F.gold, fontWeight: FontWeight.w800)),
                  TextSpan(text: ' A CADA MIEMBRO'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
          // .cer-cta — SEGUIR ARDIENDO
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
            child: FireCta(
              label: 'SEGUIR ARDIENDO',
              icon: svg(svgCtaFlameDark, w: 14, h: 16),
              onTap: () => app.switchView(AppView.liga),
            ),
          ),
        ],
      ),
    );
  }
}

class _SnapMini extends StatelessWidget {
  final String v, l;
  final bool gold;
  const _SnapMini(this.v, this.l, {this.gold = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(3, 11, 3, 9),
      decoration: BoxDecoration(
        color: F.glass,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: F.glassBorder),
      ),
      child: Column(
        children: [
          Text(v,
              style: TextStyle(
                  fontFamily: F.fontNum,
                  fontSize: 19,
                  height: 1,
                  letterSpacing: .3,
                  color: gold ? F.gold : F.cream)),
          const SizedBox(height: 5),
          Text(l,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 6.6,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  height: 1.5,
                  color: F.textLow)),
        ],
      ),
    );
  }
}

// ── EL RITUAL (cer-ritual + enterCeremony) ──
class _Ritual extends StatelessWidget {
  final AnimationController cer;
  final VoidCallback onNewWeek;
  const _Ritual({required this.cer, required this.onNewWeek});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final you = app.liga.you;
    final v = _syncCierre(rank: you.rank, weeksWon: you.weeksWon, legacy: you.legacy);
    return Stack(children: [
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 42, 16, 112),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 2),
              child: Column(
                children: [
                  Text('TU SEMANA ${app.liga.ownerWeek()} · CERRADA',
                      style: const TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.4,
                          color: F.amber)),
                  const SizedBox(height: 6),
                  const Text('TU SEMANA QUEMÓ',
                      style: TextStyle(
                          fontFamily: F.fontDisplay,
                          fontSize: 42,
                          letterSpacing: 2.5,
                          height: 1,
                          color: F.cream)),
                ],
              ),
            ),
            // .snap-card — el héroe + satélites (count-up de enterCeremony)
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
                decoration: BoxDecoration(
                  color: F.glass,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: FColors.goldAt(0.35)), // rgba(255,209,102,.34)
                ),
                child: Column(
                  children: [
                    _CountUp(
                      cer: cer,
                      from: 640,
                      target: you.fire.toDouble(),
                      fmt: (x) => '+${x.round()}',
                      style: TextStyle(
                          fontFamily: F.fontNum,
                          fontSize: 46,
                          height: 1,
                          letterSpacing: .6,
                          color: F.gold,
                          shadows: [Shadow(color: FColors.goldAt(0.42), blurRadius: 13)]),
                    ),
                    const SizedBox(height: 7),
                    const Text('FUEGO GANADO',
                        style: TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 8.6,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.6,
                            color: F.textLow)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Expanded(child: _SnapMini('6', 'DÍAS LIMPIOS')),
                        const SizedBox(width: 7),
                        const Expanded(child: _SnapMini('34', 'RACHA · RÉCORD 41')),
                        const SizedBox(width: 7),
                        Expanded(
                          child: _RitualRank(cer: cer, target: you.rank.toDouble()),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // #cerSeal — el sello se ESTAMPA al final (peak-end)
            AnimatedBuilder(
              animation: cer,
              builder: (context, _) {
                final tMs = cer.value * 3000;
                final pre = tMs < 1980;
                Widget seal = _Verdict(
                  cls: v.cls,
                  margin: const EdgeInsets.fromLTRB(2, 10, 2, 4),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                  flash: !pre && tMs >= 2160 && tMs <= 3060,
                  child: Column(
                    children: [
                      // .sigil-big: margin 18/2 — la corona FLOTA sobre la llama
                      const SizedBox(height: 18),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const SigilFlame(w: 82, h: 94),
                          if (v.crown)
                            // .seal-crn — top:7 de la carta → 11px sobre la llama
                            Positioned(
                              top: -11,
                              left: 19,
                              child: SizedBox(
                                width: 44,
                                height: 31,
                                child: svg(svgCrownNew, w: 44, h: 31),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _VtText(text: v.vt, cls: v.cls),
                      const SizedBox(height: 2),
                      Text(v.sub,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.8,
                              height: 1.3,
                              color: F.textMid)),
                    ],
                  ),
                );
                if (pre) return Opacity(opacity: 0, child: seal);
                // cerStamp .52s: cae con peso, golpea y asienta
                final p = ((tMs - 1980) / 520).clamp(0.0, 1.0);
                final double scale, rot;
                if (p < .55) {
                  final q = p / .55;
                  scale = 1.45 + (.965 - 1.45) * q;
                  rot = -2.2 + (.6 + 2.2) * q;
                } else {
                  final q = (p - .55) / .45;
                  scale = .965 + (1 - .965) * q;
                  rot = .6 - .6 * q;
                }
                return Transform.rotate(
                  angle: rot * math.pi / 180,
                  child: Transform.scale(scale: scale, child: seal),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 0),
              child: Text.rich(
                TextSpan(
                  style: const TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      height: 1.6,
                      color: F.textLow),
                  children: const [
                    TextSpan(text: 'Lunes 04:00 · '),
                    TextSpan(text: 'folio en blanco', style: TextStyle(color: F.gold)),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 0),
              child: FireCta(
                label: v.cta,
                icon: svg(svgArrowUpDark, w: 14, h: 14),
                onTap: onNewWeek,
              ),
            ),
          ],
        ),
      ),
      // la lluvia de brasas (canvas 300×150 del canon)
      const Positioned(left: 0, top: 0, child: EmberRain()),
    ]);
  }
}

class _RitualRank extends StatelessWidget {
  final AnimationController cer;
  final double target;
  const _RitualRank({required this.cer, required this.target});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: cer,
      builder: (context, _) {
        final tMs = cer.value * 3000;
        final p = ((tMs - 640) / 1100).clamp(0.0, 1.0);
        final e = 1 - math.pow(1 - p, 3).toDouble();
        return _SnapMini('#${(target * e).round()}', 'PUESTO', gold: true);
      },
    );
  }
}

class _CountUp extends StatelessWidget {
  final AnimationController cer;
  final double from, target;
  final String Function(double) fmt;
  final TextStyle style;
  const _CountUp({required this.cer, required this.from, required this.target, required this.fmt, required this.style});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: cer,
      builder: (context, _) {
        final tMs = cer.value * 3000;
        final p = ((tMs - from) / 1100).clamp(0.0, 1.0);
        final e = 1 - math.pow(1 - p, 3).toDouble();
        return Text(fmt(target * e), style: style);
      },
    );
  }
}

// ── EL VELO DEL VEREDICTO (.verdict) ──
class _Verdict extends StatelessWidget {
  final String cls; // '' | mid | risk
  final EdgeInsets margin, padding;
  final Widget child;
  final bool flash; // ::after — el destello de cera del estampado
  const _Verdict({required this.cls, required this.margin, required this.padding, required this.child, this.flash = false});

  @override
  Widget build(BuildContext context) {
    final mid = cls == 'mid', risk = cls == 'risk';
    final border = mid
        ? const Color(0x42FFE9B8)
        : risk
            ? const Color(0x70FF6A55)
            : FColors.goldAt(0.5);
    final ring = mid
        ? const Color(0x24FFE9B8)
        : risk
            ? const Color(0x33FF6A55)
            : FColors.goldAt(0.22);
    return Container(
      margin: margin,
      child: Stack(
        children: [
          // radial-gradient(130% 110% at 50% 0%, rgba(255,209,102,.16), …60%) — el halo cálido del sello (BAJO el contenido)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: RadialGradient(
                    center: const Alignment(0, -.9),
                    radius: 1.1,
                    colors: risk
                        ? const [Color(0x21FF6A55), Colors.transparent]
                        : [FColors.goldAt(0.16), Colors.transparent],
                    stops: [0, .62],
                  ),
                ),
              ),
            ),
          ),
          Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: const Alignment(0, -1),
                end: const Alignment(0, 1),
                colors: risk
                    ? const [Color(0x0DFFF4D9), Color(0x04FFF4D9)]
                    : const [Color(0x29FFF4D9), Color(0x05FFF4D9)],
              ),
              border: Border.all(color: border),
            ),
            child: child,
          ),
          // box-shadow:0 0 44px rgba(255,181,61,.16) — FUERA de la caja (σ=22)
          if (!mid)
            Positioned.fill(
              child: IgnorePointer(
                child: GlowOutside(
                    radius: 16,
                    color: risk ? const Color(0x29FF6A55) : FColors.emberAt(0.16),
                    sigma: mid ? 15 : 22),
              ),
            ),
          // ::before — el anillo grabado del sello
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(7),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: ring),
                  ),
                ),
              ),
            ),
          ),
          // ::after — el destello que cruza al estamparse (cerFlash .9s)
          if (flash)
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: _FlashSweep(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FlashSweep extends StatefulWidget {
  @override
  State<_FlashSweep> createState() => _FlashSweepState();
}

class _FlashSweepState extends State<_FlashSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final x = -box.maxWidth + _c.value * 2.6 * box.maxWidth;
          return Stack(children: [
            Positioned(
              left: x,
              top: 0,
              bottom: 0,
              width: box.maxWidth * .4,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Color(0x73FFE9B8),
                      Color(0xD9FFF4D9),
                      Color(0x73FFE9B8),
                      Colors.transparent
                    ],
                    stops: [0, .3, .5, .7, 1],
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

/// EL VEREDICTO de una línea (fitVerdict): la más grande que quepa.
class _VtText extends StatelessWidget {
  final String text;
  final String cls;
  const _VtText({required this.text, required this.cls});
  @override
  Widget build(BuildContext context) {
    final mid = cls == 'mid', risk = cls == 'risk';
    return LayoutBuilder(builder: (context, box) {
      var fs = 52.0, ls = 4.0;
      // autofit honesto: el ancho manda (fs -= 2 · ls = max(2, fs*.085))
      while (fs > 30) {
        final w = _textWidth(text, fs, ls);
        if (w <= box.maxWidth) break;
        fs -= 2;
        ls = math.max(2, (fs * .085).roundToDouble());
      }
      final style = TextStyle(
          fontFamily: F.fontDisplay,
          fontSize: fs,
          letterSpacing: ls,
          height: 1,
          color: mid ? const Color(0xFFE4DCC6) : F.cream,
          shadows: mid
              ? [Shadow(color: FColors.scrim(0.55), blurRadius: 8, offset: Offset(0, 5))]
              : risk
                  ? const [Shadow(color: Color(0x66FF6A55), blurRadius: 11, offset: Offset(0, 6))]
                  : [Shadow(color: FColors.emberAt(0.45), blurRadius: 11, offset: Offset(0, 6))]);
      if (mid) return Text(text, style: style);
      final grad = risk
          ? const LinearGradient(
              begin: Alignment(0, -1), end: Alignment(0, 1),
              colors: [Color(0xFFFFD9CF), Color(0xFFFF6A55), Color(0xFFD64A33)],
              stops: [.05, .55, 1])
          : const LinearGradient(
              begin: Alignment(0, -1), end: Alignment(0, 1),
              colors: [F.cream, F.gold, F.amberDeep],
              stops: [.05, .55, 1]);
      return ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (b) => grad.createShader(b),
        child: Text(text, style: style),
      );
    });
  }

  static double _textWidth(String t, double fs, double ls) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(fontFamily: F.fontDisplay, fontSize: fs, letterSpacing: ls, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    return tp.width;
  }
}
