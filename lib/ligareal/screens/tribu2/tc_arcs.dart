// ═══ TC_ARCS · EL CAUDAL VIVO + LA RONDA — port 1:1 del canon v37.19 ═══
// Fuente: upload/FUEGO-v37.19.html 11414-11797 (const TC_ARCS) +
//         tcIgnite/tcFirePulse/tcRoundSeal/tcFlare 11346-11575.
//
// El contrato ES el del canon: hilos tenues que se dibujan al entrar,
// brasas que nacen PEQUEÑAS en la boca de su llama (45% de su talla,
// más estrechas que ella), crecen al separarse y se ENTREGAN a la pira
// con una floración tenue; chispas ambiente; el regalo con ESTELA que
// al llegar dispara tcFlare + ONDA + BURST; y LA RONDA (EN ORDEN):
// procesión por turnos desde el asiento de las 3, el asiento que
// alimenta BRILLA (feeding), su convoy es ∝ su HOY (1-6 brasas),
// cada brasa absorbida ENGRE la pira (swell) y al cerrar la vuelta
// LA VUELTA SELLADA: la pira inhala-retiene-exhala con doble anillo.
//
// Determinismo: el canon usa Math.random(); aquí un Mulberry32 con
// semilla fija — la ESTRUCTURA es idéntica y la animación es
// reproducible (goldens/tests estables entre corridas).

import 'dart:async' as async;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/canon_state.dart';
import '../../engine/flame.dart';
import '../../engine/rng.dart' hide clampN;
import '../../../theme/fuego_tokens.dart';

/// El mando del teatro (canon): el caudal AVISA y la pira OBEDECE.
/// pulse = tcFirePulse · flare = tcFlare · swell* = swellTick del canon.
class PyreTheater {
  PyreStageHost? stage;
  TcArcsState? effects; // las ondas/burst viven en el caudal (canon TC_ARCS)
  void pulse() => stage?.pulse();
  void flare() => stage?.flare();
  /// canon tcIgnite (fin del prendido): onda r12·a.42 + burst.
  void igniteEnd() => effects?.igniteBurst();
  /// El reposo de la pira (tcTribeEv) — null si está prendiendo (TC_IGNITING).
  double? swellBase() => stage?.swellBase();
  void swellSet(double ev) => stage?.swellSet(ev);
  /// EL SELLO manda sobre flare y re-base (canon: el rAF del sello gana).
  void swellSeal(double ev) => stage?.swellSeal(ev);
  void swellSnap() => stage?.swellSnap();
}

/// Lo que _PyreStage (tribu_view2) implementa para el teatro.
abstract class PyreStageHost {
  void pulse();
  void flare();
  double? swellBase();
  void swellSet(double ev);
  void swellSeal(double ev);
  void swellSnap();
}

const _kFire = Offset(165, 146); // TC_GEO.fire

class TcArcs extends StatefulWidget {
  final List<TMember> seats;
  final String mode; // 'caudal' | 'orden'
  final double r;
  final int n;
  final PyreTheater theater;
  /// canon ceremony(): ticket que cambia con cada leña.
  final int giftTicket;
  /// canon tcScorePop — la cifra de la hoguera LATE al sellar la vuelta.
  final VoidCallback? onScorePop;
  /// canon .tc-seat.feeding — el asiento cuyo turno ES (brilla).
  final void Function(String? id)? onFeeding;

  const TcArcs({
    super.key,
    required this.seats,
    required this.mode,
    required this.r,
    required this.n,
    required this.theater,
    this.giftTicket = 0,
    this.onScorePop,
    this.onFeeding,
  });

  @override
  State<TcArcs> createState() => TcArcsState();
}

class TcArcsState extends State<TcArcs> {
  final List<_River> _rivers = [];
  final List<_Ember> _embers = [];
  final List<_Bloom> _blooms = [];
  final List<_Spark> _parts = []; // partículas físicas (ambiente + burst)
  final List<_Wave> _waves = [];
  final List<_Trail> _trail = []; // estelas del regalo
  final Mulberry32 _rng = Mulberry32(7331); // determinista (goldens)

  double _lastNow = 0, _drawStart = 0, _lastAmb = 0;
  _Gift? _gift;
  int _giftSeen = 0;

  // boostSeat — el eco del regalo: TU río se desboca 2,6s
  String? _boostId;
  double _boostUntil = 0;

  // LA RONDA (canon this.orden / ordenThreading / feedingSeat)
  _Orden? _orden;
  String? _threadId; // ordenThreading.id
  double _threadStart = 0, _threadEnd = 0;
  String? _feedingId;
  double _roundSealT0 = -1; // tcRoundSeal en marcha (>=0)
  bool _roundSealHit = false;

  // swell — LA INHALACIÓN CONTINUA (canon this.swell)
  double _swV = 0, _swTgt = 0, _swBase = 0, _swLast = 0;
  bool _swHold = true;

  void _onEngineTick() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    final (_, now) = FlameEngine.I.clock();
    _lastNow = now;
    widget.theater.effects = this;
    _buildRivers(now, armOrden: widget.mode == 'orden');
    FlameEngine.I.addListener(_onEngineTick);
  }

  @override
  void dispose() {
    FlameEngine.I.removeListener(_onEngineTick);
    if (widget.theater.effects == this) widget.theater.effects = null;
    super.dispose();
  }

  Offset _seatCenter(int i) {
    final ang = (90 + i * (360 / widget.n)) * math.pi / 180;
    return Offset(165 + widget.r * math.cos(ang), 153 + widget.r * math.sin(ang));
  }

  /// canon buildRivers (11445): cada fuego vivo enciende su río.
  void _buildRivers(double now, {bool armOrden = true}) {
    _rivers.clear();
    _embers.clear();
    _blooms.clear();
    int idx = 0;
    for (int i = 0; i < widget.seats.length && i < widget.n; i++) {
      final m = widget.seats[i];
      if (m.today <= 0) continue;
      final w = clampN(m.today, 0, 100) / 100.0;
      final col = flameRingColor(m.today.toDouble());
      final c = _seatCenter(i);
      final p0 = Offset(c.dx, c.dy - 14); // la boca de su llama
      const p1 = Offset(165, 142); // canon: {fire.x, fire.y-4}
      final cp = Offset(
        (p0.dx + p1.dx) / 2 + (p1.dx - p0.dx) * .07,
        math.min((p0.dy + p1.dy) / 2 - 54, p0.dy - 26),
      );
      _rivers.add(_River(
        id: m.id,
        idx: idx,
        p0: p0,
        cp: cp,
        p1: p1,
        col: Color.fromRGBO(
          math.min(255, (col.red * 1.12).round()),
          math.min(255, (col.green * 1.12).round()),
          math.min(255, (col.blue * 1.12).round()),
          1,
        ),
        w01: w,
        gap: 4700 - w * 3900,
        sz: 1.5 + w * 3,
        dur: 2.05 - w * .55,
        next: now + 1600 + idx * 260 + _rng.next() * 500,
      ));
      idx++;
    }
    _drawStart = now + 300;
    // canon: EN ORDEN no hay río continuo — se arma LA RONDA
    if (armOrden && widget.mode == 'orden' && _rivers.isNotEmpty) {
      _buildOrden(now + 900);
    }
  }

  /// canon buildOrden (11699): la procesión abre en EL ASIENTO DE LA
  /// DERECHA (el más pegado a las 3; empate, el de arriba) y rodea el
  /// círculo en sentido del reloj (por abajo).
  void _buildOrden(double at) {
    if (_rivers.isEmpty) {
      _orden = null;
      return;
    }
    double angOf(int i) => ((90 + i * (360 / widget.n)) % 360 + 360) % 360;
    double anchor = 0;
    double best = 1e9;
    for (int i = 0; i < widget.seats.length && i < widget.n; i++) {
      final a = angOf(i);
      final d = a <= 180 ? a : 360 - a; // distancia a las 3
      if (d < best || (d == best && a > 180)) {
        best = d;
        anchor = a;
      }
    }
    final idxs = <int>[
      for (int i = 0; i < widget.seats.length && i < widget.n; i++) i
    ]..sort((a, b) =>
        (((angOf(a) - anchor) % 360 + 360) % 360).compareTo(((angOf(b) - anchor) % 360 + 360) % 360));
    _orden = _Orden(
      seq: [for (final i in idxs) widget.seats[i].id],
      turn: -1,
      phase: 'wait',
      next: at,
      round: 0,
    );
    _swHold = true; // canon: re-sincroniza el reposo al re-armar
    for (final r in _rivers) {
      r.next = double.infinity; // el caudal calla
    }
  }

  /// canon setMode (11705): CAUDAL ↔ ORDEN.
  void setMode(String m, double now) {
    _threadId = null;
    _setFeeding(null);
    if (m == 'orden') {
      _swHold = true; // captura el reposo al entrar
      if (_rivers.isNotEmpty) _buildOrden(now + 500);
    } else {
      _swellSnap(now);
      _orden = null;
      int i = 0;
      for (final r in _rivers) {
        r.turnGap = 0;
        r.next = now + 900 + i * 180 + _rng.next() * 400;
        i++;
      }
    }
  }

  void _setFeeding(String? id) {
    if (_feedingId == id) return;
    _feedingId = id;
    final cb = widget.onFeeding;
    if (cb != null) {
      // _tick corre durante el build propio: el padre se entera tras el
      // frame (setState en pleno build es ilegal) — microtask, como el
      // classList.add del canon que el navegador pinta al frame siguiente.
      async.scheduleMicrotask(() {
        if (mounted) cb(id);
      });
    }
  }

  /// canon boostSeat: el caudal de UN asiento se aviva unos segundos.
  void boostSeat(String id, double now) {
    _boostId = id;
    _boostUntil = now + 2600;
  }

  /// canon swellFeed: cada brasa alimenta el HAMBRE (EN ORDEN).
  void _swellFeed(double w) {
    _swTgt = math.min(_swTgt + .04 + .045 * (w > 0 ? w : .5), .17);
    _swLast = _lastNow;
  }

  /// canon swellSnap: la pira exhala y vuelve a su casa.
  void _swellSnap(double now) {
    _swTgt = 0;
    _swV = 0;
    _swHold = true;
    final b = widget.theater.swellBase();
    if (b != null) widget.theater.swellSet(b);
  }

  /// canon swellTick (11504): la pira crece SIN parpadeo mientras come.
  void _swellTick(double dt, double now) {
    final base = widget.theater.swellBase();
    if (base == null) return; // TC_IGNITING — el prendido manda
    if (_swHold) _swHold = false; // v24.8: el reposo SE CALCULA
    _swBase = base;
    final O = _orden;
    if (widget.mode == 'orden' && O != null && O.phase == 'roundend' && O.sealed) {
      _swTgt = 0;
      _swV = math.max(0, _swV - dt * .3); // el SELLO es el dueño
      return;
    }
    if (widget.mode != 'orden') {
      if (_swV > 0) {
        _swV = math.max(0, _swV - dt * .35);
        widget.theater.swellSet(_swBase + _swV);
        if (_swV == 0) widget.theater.swellSet(_swBase);
      }
      return;
    }
    if (now - (_swLast > 0 ? _swLast : 0) > 640) {
      _swTgt = math.max(0, _swTgt - dt * .13);
    }
    _swV += (_swTgt - _swV) * math.min(1, dt * 9);
    widget.theater.swellSet(_swBase + _swV);
  }

  /// canon tcRoundSeal (11374): LA VUELTA SELLADA — inhala (0-.3),
  /// retiene (.3-.52, doble anillo + chispas + la cifra late) y
  /// exhala (.52-1) a su casa.
  void _roundSealTick(double dt, double now) {
    final u = ((now - _roundSealT0) / 1650).clamp(0.0, 1.0);
    final base = widget.theater.swellBase() ?? _swBase;
    double ss(double a, double b) {
      final t = ((u - a) / (b - a)).clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }
    final env = math.min(ss(0, .3), 1 - ss(.52, 1));
    widget.theater.swellSeal(base + .36 * env);
    if (!_roundSealHit && u >= .3) {
      _roundSealHit = true;
      _waves.addAll([_Wave(15, .55), _Wave(7, .4)]); // EL DOBLE SELLO
      _burst();
      final cb = widget.onScorePop;
      if (cb != null) {
        async.scheduleMicrotask(() {
          if (mounted) cb();
        });
      }
    }
    if (u >= 1) {
      _roundSealT0 = -1;
      widget.theater.swellSeal(base);
    }
  }

  /// canon ordenTick (11723): la procesión por turnos.
  void _ordenTick(double now) {
    final O = _orden;
    if (O == null || now < O.next) return;
    if (O.phase == 'wait') {
      _setFeeding(null);
      O.turn++;
      if (O.turn >= O.seq.length) {
        O.phase = 'roundend';
        O.next = now + 380;
        return;
      }
      final id = O.seq[O.turn];
      final mi = widget.seats.indexWhere((m) => m.id == id);
      final m = mi >= 0 && mi < widget.n ? widget.seats[mi] : null;
      _River? r;
      for (final x in _rivers) {
        if (x.id == id) {
          r = x;
          break;
        }
      }
      if (m == null || r == null || m.today <= 0) {
        O.next = now + 140; // el frío no alimenta
        return;
      }
      _setFeeding(id);
      final w = clampN(m.today, 0, 100) / 100.0;
      final T = 520 + w * 1500; // SU turno es una ventana ∝ su HOY
      final nE = 1 + (w * 5.5).floor(); // 1-6 brasas: SU HOY manda
      r.turnGap = T / (nE + 1.6);
      r.next = now + 110 + _rng.next() * 70;
      _threadId = id;
      _threadStart = now + 60;
      _threadEnd = now + T;
      O.phase = 'feeding';
      O.next = now + T + 160;
    } else if (O.phase == 'feeding') {
      _River? rT;
      for (final x in _rivers) {
        if (x.id == _threadId) {
          rT = x;
          break;
        }
      }
      if (rT != null) {
        rT.turnGap = 0;
        rT.next = double.infinity;
      }
      _setFeeding(null);
      O.phase = 'wait';
      O.next = now + 160;
    } else if (O.phase == 'roundend') {
      if (!O.sealEat) {
        O.sealEat = true; // 1 · acabar de comer
        for (final r in _rivers) {
          r.turnGap = 0;
          r.next = double.infinity;
        }
        O.next = now + 420;
      } else if (!O.sealed) {
        O.sealed = true; // 2 · EL SELLO
        _swellSnap(now);
        _roundSealT0 = now;
        _roundSealHit = false;
        O.next = now + 1750;
      } else {
        // 3 · quietud → nueva vuelta
        O.sealEat = O.sealed = false;
        O.round++;
        O.turn = -1;
        O.phase = 'wait';
        O.next = now + 1000;
      }
    }
  }

  /// canon burst(): el acontecimiento salta chispas.
  void _burst() {
    for (int i = 0; i < 9; i++) {
      final a = _rng.next() * 6.28;
      final v = 30 + _rng.next() * 46;
      _parts.add(_Spark(
        _kFire.dx,
        _kFire.dy - 6,
        math.cos(a) * v * .55,
        math.sin(a) * v - 34,
        1,
        1.1,
        1 + _rng.next() * 1.6,
        '255,209,102',
        .75,
      ));
    }
  }

  /// canon tcIgnite (fin): la pira asienta con su chispa.
  void igniteBurst() {
    _waves.add(_Wave(12, .42));
    _burst();
  }

  @override
  void didUpdateWidget(covariant TcArcs old) {
    super.didUpdateWidget(old);
    final (_, now) = FlameEngine.I.clock();
    // EL REGALO (canon ceremony + boostSeat): nace en TU boca, vuela a
    // la pira y TU río se desboca — el eco del regalo.
    if (widget.giftTicket != _giftSeen && widget.giftTicket > 0) {
      _giftSeen = widget.giftTicket;
      final i = math.max(0, widget.seats.indexWhere((m) => m.you));
      final c = _seatCenter(i);
      final p0 = Offset(c.dx, c.dy - 14 - 2);
      const p1 = Offset(165, 140); // canon: {fire.x, fire.y-6}
      _gift = _Gift(
        p0,
        Offset((p0.dx + p1.dx) / 2 + (p1.dx - p0.dx) * .07, math.min((p0.dy + p1.dy) / 2 - 54, p0.dy - 26)),
        p1,
        now,
        _emberColor(widget.seats[i].today),
      );
      boostSeat('you', now);
    }
    // canon: el switch de vista llama setMode; renderSeats/simFire/
    // GRANDES llaman buildRivers — los ríos JAMÁS quedan obsoletos.
    if (old.mode != widget.mode) {
      setMode(widget.mode, now);
    } else {
      bool seatsChanged = old.r != widget.r || old.n != widget.n;
      if (!seatsChanged) {
        for (int i = 0; i < widget.seats.length && i < widget.n; i++) {
          final a = i < old.seats.length ? old.seats[i] : null;
          final b = widget.seats[i];
          if (a?.id != b.id || a?.today != b.today) {
            seatsChanged = true;
            break;
          }
        }
      }
      if (seatsChanged) _buildRivers(now);
    }
  }

  /// canon tcFlameCol → 'r,g,b' del regalo (sin el ×1.12 de los ríos).
  String _emberColor(int today) {
    final col = flameRingColor(today.toDouble());
    return '${col.red},${col.green},${col.blue}';
  }

  void _tick(double now) {
    final dt = math.min(.05, (now - _lastNow) / 1000.0);
    _lastNow = now;

    // canon draw(): el threading muere solo al pasar su ventana +520ms
    if (_threadId != null && now > _threadEnd + 520) _threadId = null;
    if (widget.mode == 'orden' && _orden != null) _ordenTick(now);
    if (_roundSealT0 >= 0) _roundSealTick(dt, now);
    _swellTick(dt, now);

    // — ambiente: pocas chispas, tenues — la pira ya vive sola —
    if (now - _lastAmb > 950) {
      _lastAmb = now;
      _parts.add(_Spark(
        _kFire.dx + (_rng.next() * 26 - 13),
        _kFire.dy + 4,
        _rng.next() * 6 - 3,
        -(14 + _rng.next() * 16),
        1,
        .35 + _rng.next() * .25,
        .7 + _rng.next() * .9,
        '255,190,90',
        .3,
      ));
    }

    // — LAS BRASAS nacen: cadencia orgánica ∝ su aporte —
    for (final r in _rivers) {
      if (now < r.next) continue;
      final hot = _boostId == r.id && now < _boostUntil;
      final cad = r.turnGap > 0 ? r.turnGap : r.gap;
      r.next = now + (hot ? math.max(300, cad * .3) : cad * (.8 + _rng.next() * .5));
      _embers.add(_Ember(r, now));
    }

    // — LAS BRASAS vuelan: al llegar, UNA floración tenue (+ LATE) —
    _embers.removeWhere((e) {
      final done = (now - e.born) / 1000 >= e.r.dur;
      if (done) {
        _blooms.add(_Bloom(.3 + .28 * e.r.w01));
        if (widget.mode == 'orden') {
          _swellFeed(e.r.w01); // la pira COME y crece
        } else if (_rng.next() < .3) {
          widget.theater.pulse(); // en caudal el rumor se queda al 30%
        }
      }
      return done;
    });

    // — la pira recibe: la floración se apaga sola —
    _blooms.removeWhere((b) {
      b.a -= dt * 1.1;
      return b.a <= 0;
    });

    // — el regalo: 950ms de vuelo con ESTELA —
    final g = _gift;
    if (g != null) {
      g.t = math.min(1, g.t + dt / .95);
      final u = g.t, iu = 1 - u;
      g.x = iu * iu * g.p0.dx + 2 * iu * u * g.cp.dx + u * u * g.p1.dx;
      g.y = iu * iu * g.p0.dy + 2 * iu * u * g.cp.dy + u * u * g.p1.dy;
      _trail.add(_Trail(g.x, g.y));
      if (g.t >= 1) {
        _gift = null;
        widget.theater.flare(); // tcFlare
        _waves.add(_Wave(14, .5));
        _burst();
      }
    }

    // — física de partículas —
    _parts.removeWhere((p) {
      p.life -= dt * p.dec;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      return p.life <= 0;
    });

    // — estelas del regalo (el arco SE LEE) —
    _trail.removeWhere((t) {
      t.life -= dt * 1.15;
      return t.life <= 0;
    });

    // — ondas de choque: momentos, no ruido —
    _waves.removeWhere((w) {
      w.r += 120 * dt;
      w.a -= dt * .9;
      return w.a <= 0;
    });
  }

  // ── @visibleForTesting · la auditoría del caudal (canon 1:1) ──
  @visibleForTesting
  int get riversCount => _rivers.length;
  @visibleForTesting
  int get embersCount => _embers.length;
  @visibleForTesting
  int get partsCount => _parts.length;
  @visibleForTesting
  int get wavesCount => _waves.length;
  @visibleForTesting
  int get trailCount => _trail.length;
  @visibleForTesting
  String? get feedingId => _feedingId;
  @visibleForTesting
  String? get threadId => _threadId;
  @visibleForTesting
  String get ordenPhase => _orden?.phase ?? '';
  @visibleForTesting
  int get ordenRound => _orden?.round ?? -1;
  @visibleForTesting
  double get swellV => _swV;
  @visibleForTesting
  double get swellTgt => _swTgt;
  @visibleForTesting
  bool get roundSealing => _roundSealT0 >= 0;
  @visibleForTesting
  List<String> get ordenSeq => _orden?.seq ?? const [];
  @visibleForTesting
  List<double> get bloomAlphas => [for (final b in _blooms) b.a];
  @visibleForTesting
  double riverNext(int i) => _rivers[i].next;
  @visibleForTesting
  double riverGap(int i) => _rivers[i].gap;
  @visibleForTesting
  String riverId(int i) => _rivers[i].id;
  @visibleForTesting
  double riverTurnGap(int i) => _rivers[i].turnGap;
  @visibleForTesting
  Offset riverP0(int i) => _rivers[i].p0;
  @visibleForTesting
  Offset riverP1(int i) => _rivers[i].p1;
  @visibleForTesting
  Offset riverCp(int i) => _rivers[i].cp;
  /// (t, u, px, py, fade, grow, szNow) de la brasa i — la ley del canon.
  @visibleForTesting
  (double, double, double, double, double, double, double) emberAt(int i, double now) {
    final e = _embers[i];
    final t = (((now - e.born) / 1000) / e.r.dur).clamp(0.0, 1.0);
    final u = math.pow(t, 1.55).toDouble();
    final iu = 1 - u;
    final px = iu * iu * e.r.p0.dx + 2 * iu * u * e.r.cp.dx + u * u * e.r.p1.dx;
    final py = iu * iu * e.r.p0.dy + 2 * iu * u * e.r.cp.dy + u * u * e.r.p1.dy;
    final dOut = math.sqrt((px - e.r.p0.dx) * (px - e.r.p0.dx) + (py - e.r.p0.dy) * (py - e.r.p0.dy));
    final fade = math.min(1, t * 5) * (1 - u * u * .35);
    final grow = .45 + .55 * (dOut / 46).clamp(0.0, 1.0);
    return (t, u, px, py, fade, grow, e.r.sz * 2.6 * grow);
  }

  @override
  Widget build(BuildContext context) {
    final (_, now) = FlameEngine.I.clock();
    _tick(now.toDouble());
    return IgnorePointer(
      child: CustomPaint(
        painter: _TcArcsPainter(this, now),
        size: const Size(330, 330),
      ),
    );
  }
}

// ── el estado de LA RONDA (canon this.orden) ──
class _Orden {
  final List<String> seq;
  int turn;
  String phase; // wait | feeding | roundend
  double next;
  int round;
  bool sealEat = false, sealed = false;
  _Orden({required this.seq, required this.turn, required this.phase, required this.next, required this.round});
}

class _River {
  final String id;
  final int idx;
  final Offset p0, cp, p1;
  final Color col;
  final double w01, gap, sz, dur;
  late final double aTh, wTh, L;
  double turnGap = 0;
  double next;
  _River({
    required this.id,
    required this.idx,
    required this.p0,
    required this.cp,
    required this.p1,
    required this.col,
    required this.w01,
    required this.gap,
    required this.sz,
    required this.dur,
    required this.next,
  }) {
    aTh = .05 + w01 * .26;
    wTh = .75 + w01 * 1.5;
    L = (p0 - cp).distance + (cp - p1).distance;
  }
}

class _Ember {
  final _River r;
  final double born;
  _Ember(this.r, this.born);
}

class _Gift {
  final Offset p0, cp, p1;
  final double born;
  final String c; // rgb del regalo (TU llama)
  double t = 0, x = 0, y = 0;
  _Gift(this.p0, this.cp, this.p1, this.born, this.c);
}

class _Bloom {
  double a; // .3+.28·w01 → 0 (decae dt·1.1)
  _Bloom(this.a);
}

class _Spark {
  double x, y, vx, vy, life;
  final double dec, s;
  final String c;
  final double a;
  _Spark(this.x, this.y, this.vx, this.vy, this.life, this.dec, this.s, this.c, this.a);
}

class _Trail {
  double x, y, life = 1;
  _Trail(this.x, this.y);
}

class _Wave {
  double r, a;
  _Wave(this.r, this.a);
}

// ═══ EL PINTER — el draw() del canon, línea a línea ═══
class _TcArcsPainter extends CustomPainter {
  final TcArcsState s;
  final double now;
  _TcArcsPainter(this.s, this.now);

  Offset _bez(Offset p0, Offset cp, Offset p1, double t) {
    final u = t, iu = 1 - u;
    return Offset(
      iu * iu * p0.dx + 2 * iu * u * cp.dx + u * u * p1.dx,
      iu * iu * p0.dy + 2 * iu * u * cp.dy + u * u * p1.dy,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // — LOS HILOS: tenues y elegantes; SE DIBUJAN al entrar (cine) —
    final dp = (((now - s._drawStart) / 1050)).clamp(0.0, 1.0);
    for (final r in s._rivers) {
      double rv = (dp * 1.5 - r.idx * .085).clamp(0.0, 1.0), aK = 1;
      if (s.widget.mode == 'orden') {
        // EN ORDEN solo arde el hilo del asiento cuyo turno es
        if (s._threadId == null || s._threadId != r.id) continue;
        if (now > s._threadEnd + 520) continue;
        aK = ((now - s._threadStart) / 300).clamp(0.0, 1.0) *
            ((s._threadEnd + 520 - now) / 520).clamp(0.0, 1.0);
        if (aK <= 0) continue;
        rv = 1;
      }
      if (rv <= 0) continue;
      final paint = Paint()
        ..shader = ui.Gradient.linear(r.p0, r.p1, [
          r.col.withValues(alpha: (r.aTh * aK).clamp(0.0, 1.0)),
          r.col.withValues(alpha: (r.aTh * .45 * aK).clamp(0.0, 1.0)),
          r.col.withValues(alpha: 0),
        ], [0, .72, 1])
        ..style = PaintingStyle.stroke
        ..strokeWidth = r.wTh
        ..strokeCap = StrokeCap.round;
      final path = Path()
        ..moveTo(r.p0.dx, r.p0.dy)
        ..quadraticBezierTo(r.cp.dx, r.cp.dy, r.p1.dx, r.p1.dy);
      if (rv < 1) {
        final m = path.computeMetrics().first;
        canvas.drawPath(m.extractPath(0, m.length * rv), paint);
      } else {
        canvas.drawPath(path, paint);
      }
    }

    // — LAS BRASAS: nacen pequeñas en la boca de SU llama y crecen —
    for (final e in s._embers) {
      final t = (((now - e.born) / 1000) / e.r.dur).clamp(0.0, 1.0);
      final u = math.pow(t, 1.55).toDouble(); // el canon acelera la entrega
      final p = _bez(e.r.p0, e.r.cp, e.r.p1, u);
      final dOut = (p - e.r.p0).distance;
      final fade = math.min(1, t * 5) * (1 - u * u * .35);
      final grow = .45 + .55 * (dOut / 46).clamp(0.0, 1.0);
      final szNow = e.r.sz * 2.6 * grow;
      canvas.drawCircle(
        p,
        szNow,
        Paint()
          ..shader = ui.Gradient.radial(
            p,
            szNow,
            [
              const Color(0xFFFFD88C).withValues(alpha: (.5 * fade).clamp(0.0, 1.0)),
              e.r.col.withValues(alpha: (.28 * fade).clamp(0.0, 1.0)),
              e.r.col.withValues(alpha: 0),
            ],
            [0, .55, 1],
          ),
      );
    }

    // — la pira recibe: UNA floración tenue en su base (r fijo 26) —
    for (final b in s._blooms) {
      const c = Offset(165, 154); // canon: {fire.x, fire.y+8}
      canvas.drawCircle(
        c,
        26,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            26,
            [
              const Color(0xFFFFAA3C).withValues(alpha: (.15 * b.a).clamp(0.0, 1.0)),
              const Color(0x00FFAA3C),
            ],
            [0, 1],
          ),
      );
    }

    // — la brasa del regalo (núcleo crema + halo ámbar, r=9) —
    final g = s._gift;
    if (g != null) {
      final p = Offset(g.x, g.y);
      final gf = (g.t * 4.5).clamp(0.0, 1.0);
      final rgb = g.c.split(',');
      final col = Color.fromRGBO(int.parse(rgb[0]), int.parse(rgb[1]), int.parse(rgb[2]), 1);
      canvas.drawCircle(
        p,
        9,
        Paint()
          ..shader = ui.Gradient.radial(
            p,
            9,
            [
              const Color(0xFFFFF3D9).withValues(alpha: .95 * gf),
              col.withValues(alpha: .85 * gf),
              col.withValues(alpha: 0),
            ],
            [0, .4, 1],
          ),
      );
    }

    // — física: las chispas (ambiente + burst) —
    for (final p in s._parts) {
      final a = (p.a * math.max(0, p.life)).clamp(0.0, 1.0);
      final rgb = p.c.split(',');
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.s,
        Paint()..color = Color.fromRGBO(int.parse(rgb[0]), int.parse(rgb[1]), int.parse(rgb[2]), a),
      );
    }

    // — estelas del regalo (el arco SE LEE — es un acontecimiento) —
    for (final t in s._trail) {
      final a = (t.life * .8).clamp(0.0, 1.0);
      final r = 3.2 * t.life + .6;
      canvas.drawCircle(
        Offset(t.x, t.y),
        r * 2.6,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(t.x, t.y),
            r * 2.6,
            [
              const Color(0xFFFFD566).withValues(alpha: a),
              FColors.emberAt(0.0),
            ],
            [0, 1],
          ),
      );
    }

    // — ondas de choque (el regalo, el prendido y el sello) —
    for (final w in s._waves) {
      final paint = Paint()
        ..color = Color.fromRGBO(255, 181, 61, w.a.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawCircle(_kFire, w.r, paint);
    }
  }

  @override
  bool shouldRepaint(_TcArcsPainter old) => true;
}
