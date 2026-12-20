// ═══════════════════════════════════════════════════════════════════
// LEAGUE SYNC — el corazón de la liga real (v2.0)
// Un solo orquestador: alta → foto del tablero → hidratación del canon
// (piscina, semana real, rival del duelo) → sondeo suave + pull para
// refrescar + suma optimista que reconcilia con el servidor.
//
// LAS REGLAS DE LA CASA:
// 1 · MODO LOCAL: LeagueSync NO TOCA NADA. La piscina del canon vive en
//    LigaState y la app es la de siempre, para siempre.
// 2 · La COHORTE es la semana de alta: compites contra quien empezó
//    contigo («tu primera semana, tu segunda semana» — el tablero narra
//    TU historia, no la de los veteranos).
// 3 · Los BOTS son la manada de arranque: misma liga, mismos bots para
//    todos; los reales los van desplazando. El rival del duelo es
//    siempre un REAL si existe.
// 4 · El sondeo es EDUCADO: cada pollSeconds sólo con la app viva; el
//    pull-to-refresh fuerza la foto; sumar fuego reconcilia al momento.
// 5 · SIN RED (o proyecto sin levantar): la app cae al canon local y
//    JAMÁS se rompe.
// ═══════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import '../app_state.dart';
import '../data/model.dart';
import 'bot_merge.dart';
import 'league_backend.dart';
import '../../services/entitlement_service.dart';
import 'league_config.dart';
import 'local_league.dart';
import 'supabase_league.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show debugPrint; // v16.2.1 · F4.1 §4 · diagnóstico de la cola
import 'package:shared_preferences/shared_preferences.dart';

int fresas_len(List l) => l.length > 50 ? l.length - 50 : 0;

class LeagueSync {
  /// v16.2.0 [L1]: ¿este dispositivo PARTICIPA en la Liga remota? Sin
  /// escudos reales NO hay alta (fn_join), ni estilo, ni reporte de
  /// fuego — la Liga vive local hasta la activación.
  bool _participa = false;

  /// Los escudos reales (leídos del sistema) deciden la participación.
  void marcarParticipacion(bool on) { _participa = on; }

  final AppState app;
  LeagueConfig cfg;
  LeagueBackend backend;

  String? _playerId;
  DateTime? _joinedAt;
  int _league = 0;
  /// los jugadores de carne y hueso de la última foto (para que el
  /// duelo SIEMPRE sea contra un real si existe en la cohorte)
  Set<String> _realNames = {};
  bool _booted = false;
  bool _refreshing = false;
  DateTime _lastRefresh = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _timer;
  bool _online = true; // ¿la última llamada al backend remoto funcionó?

  LeagueSync(this.app, {LeagueConfig? config})
      : cfg = config ?? LeagueConfig.fallback,
        backend = LocalLeague() {
    _applyConfig();
  }

  bool get isRemoteLive => cfg.wantsRemote && _online;
  bool get remoteActive => cfg.wantsRemote;

  /// v15.14.0 · EL ID PÚBLICO — la fundación de tribus y el código
  /// de invitación real necesitan el playerId del dispositivo.
  String? get playerId => _playerId;

  /// v15.15.0 · EL ESTILO AL SERVIDOR (SQL v6): cómo te ven los demás.
  /// Fire-and-forget — sin v6 desplegada, el estilo queda local.
  Future<void> setStyle(Map<String, dynamic> style) async {
    if (!_participa) return; // v16.2.0 [L1]: sin escudos, sin estilo
    final id = _playerId;
    if (id == null || !cfg.wantsRemote) return;
    try {
      await backend.setStyle(playerId: id, style: style);
    } catch (_) {}
  }

  void _applyConfig() {
    if (cfg.wantsRemote) {
      backend = SupabaseLeague(baseUrl: cfg.supabaseUrl, anonKey: cfg.anonKey);
    } else {
      backend = LocalLeague(youName: app.youName);
    }
  }

  /// Config en caliente (tests / inyección de backend falso).
  void setConfig(LeagueConfig c, {LeagueBackend? override}) {
    cfg = c;
    backend = override ?? (cfg.wantsRemote ? backend : LocalLeague(youName: app.youName));
    if (override != null && cfg.wantsRemote) backend = override;
    _startTimer();
  }

  /// v15.17.0 · CANJEAR UN CÓDIGO DE FUNDADOR — premium real en la
  /// BD (fn_pro_redeem). Tras un canje con éxito, el refresh trae
  /// you.premium=true y el dorado enciende solo.
  Future<RedeemResult> redeemPro(String code) async {
    final pid = _playerId ?? await _ensurePlayerId();
    final r = await backend.redeemPro(playerId: pid, code: code);
    if (r.ok) {
      try { await refresh(); } catch (_) {}
    }
    return r;
  }

  // ── identidad del dispositivo ──
  Future<String> _ensurePlayerId() async {
    final existing = app.kv.get('fuego.playerId');
    if (existing != null && existing.isNotEmpty) {
      // v15.13.0 · MIGRACIÓN — los ids viejos (4×8 hex con guiones
      // propios) NO son UUID: PostgreSQL los re-escribe al castear y
      // el TÚ dejaba de existir → la Liga en blanco. Un id viejo se
      // RENUEVA aquí una sola vez (el alta fn_join es idempotente).
      if (_esUuidCanonico(existing)) {
        _playerId = existing;
        return existing;
      }
    }
    // v15.13.0 · EL UUID DE VERDAD — nacer con UUID v4 canónico
    // (8-4-4-4-12, versión 4, variante 8-B): el servidor lo guarda
    // TAL CUAL y el TÚ siempre es el TÚ.
    // v15.17.0 · LA SEMILLA DEL DIRECTOR — el dispositivo donde vive
    // esta build es SUYO: la identidad nace del UUID del Director
    // (el que la BD ya tiene en league_players + tribe_creators:
    // PENEGORDODETOR). Antes el id nacía ALEATORIO y nada casaba —
    // ni esDirector(), ni la tribu, ni la medalla. Un dispositivo
    // que YA tiene id propio (el de un amigo) nunca se toca.
    final claimed = app.kv.get('fuego.director.claimed');
    // v16.1.1 · EL INTERRUPTOR DEL BUILD (auditoría H1-Liga): la
    // siembra del UUID del Director sólo ocurre en SU build privada
    // (EntitlementService.esBuildDelDirector). En un build de
    // distribución cada instalación nace con UUID propio — sembrar el
    // mismo UUID en todos los dispositivos colisiona en la BD real.
    if (EntitlementService.esBuildDelDirector &&
        (claimed == null || claimed.isEmpty) &&
        (existing == null || existing.isEmpty)) {
      app.kv.set('fuego.director.claimed', '1');
      app.kv.set('fuego.playerId', EntitlementService.directorUuid);
      _playerId = EntitlementService.directorUuid;
      // v15.17.0 · SELLAR EN CALIENTE — EntitlementService pudo
      // cargar ANTES de esta siembra (orden de arranque): con el
      // playerId ya en su sitio, fundador+PRO se encienden YA,
      // sin esperar al segundo arranque.
      try { await EntitlementService.instance.load(); } catch (_) {}
      return EntitlementService.directorUuid;
    }
    final r = math.Random();
    String hex(int n) =>
        List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    final id =
        '${hex(8)}-${hex(4)}-4${hex(3)}-${'89ab'[r.nextInt(4)]}${hex(3)}-${hex(12)}';
    app.kv.set('fuego.playerId', id);
    _playerId = id;
    return id;
  }

  /// ¿El id YA es un UUID canónico 8-4-4-4-12? (los viejos no lo eran)
  static bool _esUuidCanonico(String s) =>
      RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$')
          .hasMatch(s.toLowerCase());

  // ═══ ARRANQUE ═══
  /// Alta + primera foto. Se llama UNA vez tras el boot de la app.
  /// En modo local no hace NADA (el canon ya vive en LigaState).
  Future<void> boot() async {
    // v16.2.0 [L1]: el warm-join se autoconsulta los ESCUDOS REALES por
    // el canal nativo — sin ellos no hay alta (fn_join), estilo ni
    // tribus; CON ellos el arranque es el de siempre (sin regresión).
    if (!_participa) {
      try {
        final m = await const MethodChannel('com.fuego.launcher/permissions')
            .invokeMapMethod<String, dynamic>('permisosEscudos');
        if (m?['overlay'] != true || m?['usage'] != true) return;
        _participa = true;
      } catch (_) {
        return; // sin canal: la duda no da el alta (fail-closed)
      }
    }
    if (_booted) {
      // v16.2.1 · F4.1 §4: re-boot (activación diferida de escudos) —
      // la cola también viaja en cada alta tardía. El drain de v16.2.0
      // corría ANTES del guard PERO antes de _ensurePlayerId(): con
      // _playerId==null era un return inmediato y la cola NUNCA viajaba
      // con el alta (el comentario lo prometía en falso).
      await _drenarColaFire();
      return;
    }
    if (!cfg.wantsRemote) return;
    // v16.2.2 · F4.2 (P3-1): el flag se arma DESPUÉS del alta — si
    // _ensurePlayerId fallara, el próximo boot reintenta en vez de
    // dejar la cola huérfana para siempre.
    await _ensurePlayerId();
    _booted = true;
    // v16.2.1 · F4.1 §4 (defecto Q-3): el drain va DESPUÉS del
    // playerId — en arranque en frío la cola no se drenaba jamás.
    await _drenarColaFire();
    await _photoFromBackend(join: true);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = null;
    if (!cfg.wantsRemote || AppState.testMode) return; // local: nada que sondear
    _timer = Timer.periodic(Duration(seconds: cfg.pollSeconds.clamp(30, 600)), (_) {
      if (app.skeleton || !app.appResumed) return; // sólo con la app VIVA
      refresh(force: false);
    });
  }

  // ═══ LA FOTO ═══
  Future<void> _photoFromBackend({bool join = false}) async {
    final pid = _playerId;
    if (pid == null) return;
    try {
      final snap = join
          ? await backend.join(playerId: pid, playerName: app.youName)
          : await backend.refresh(playerId: pid);
      if (snap == null) {
        _online = false;
        return;
      }
      _online = true;
      _league = snap.league;
      if (snap.joinedAt != null) _joinedAt = snap.joinedAt;
      _hydrate(snap);
      // v17.6.0 · LA ORDEN REMOTA DEL ORO — con cada foto del tablero:
      // si la fila 'premium_gate' dice 'si', el interruptor se enciende
      // en ESTA instalación. El Director la enciende el día de los
      // 50.000 y la orden viaja sola, sin release.
      await _syncPremiumGate();
    } catch (_) {
      _online = false; // jamás se propaga: el canon sigue vivo
    }
  }

  /// La foto se convierte en la piscina del canon (reales + manada).
  void _hydrate(BoardSnapshot snap) {
    final board = BotMerge.merge(
      realPlayers: snap.players,
      league: _league,
      day: DateTime.now(),
      size: cfg.boardSize,
    );
    final liga = app.liga;
    final oldRanks = {for (final u in liga.pool) u.name: u.rank};
    _realNames = {for (final p in snap.players) p.name.toUpperCase()};

    liga.pool = [
      for (final p in board)
        User(
          rank: 0,
          name: p.isYou ? 'TÚ' : p.name,
          fire: p.weekFire,
          today: p.today,
          yday: p.yday,
          streak: p.streak,
          legacy: p.legacy,
          you: p.isYou,
          // v15.15.0 · EL ESTILO DE LA BD (SQL v6): cómo te ven los
          // demás — cada fila del tablón trae el suyo. El propio
          // (you) NO se hidrata desde aquí: TU ESTILO manda en TU
          // dispositivo (la fuente de verdad del dueño).
          remoteStyle: p.isYou ? null : (p.style.isEmpty ? null : p.style),
          // v15.17.0 · EL DORADO DEL SERVIDOR (SQL v7): premium de
          // league_players — el TÚ también (así el nombre dorado y la
          // medalla encienden en CUALQUIER dispositivo con la BD).
          premium: p.premium,
          // v17.6.0 · EL SELLO DE VERDAD — las semanas ganadas viajan
          // de la BD (weeks_won): el sello cuenta las que SON.
          weeksWon: p.weeksWon,
        ),
    ];
    liga.rerank();
    // el movimiento de hoy (▲▼) nace del cruce REAL contra la foto previa
    for (final u in liga.pool) {
      final before = oldRanks[u.name];
      if (before != null && before != u.rank) u.mv = before - u.rank;
    }

    // LA SEMANA REAL: la cohorte cuenta TU historia desde tu alta.
    if (_joinedAt != null) {
      final days = DateTime.now().difference(_joinedAt!).inDays.clamp(0, 400);
      liga.week = math.max(LigaState.bootWeek + days ~/ 7, LigaState.bootWeek);
      // v17.6.0 · EL DÍA REAL (orden del Director): el D/7 de arriba
      // refleja el día de la SEMANA CALENDARIO (lunes=1 … domingo=7),
      // no los días desde el alta — el usuario lee su semana real.
      liga.todayIdx = DateTime.now().weekday - 1;
      final past = liga.todayIdx;
      final rest = math.max(0, liga.you.fire - liga.you.today);
      final frozen = <int>[];
      var acc = 0;
      for (var i = 0; i < past; i++) {
        final v = past <= 0 ? 0 : (rest * (i + 1) / past).round() - acc;
        acc += v;
        frozen.add(v);
      }
      liga.frozen = frozen;
    }

    // EL RIVAL DEL DUELO: el REAL más cercano en el tablón.
    liga.duelRival = _pickRival(liga);
    app.notify();
  }

  String _pickRival(LigaState liga) {
    final you = liga.you;
    // los REALES primero (un bot sólo cuando la cohorte está vacía)
    final others = liga.pool.where((u) => !u.you).toList()
      ..sort((a, b) {
        final ar = _realNames.contains(a.name.toUpperCase()) ? 0 : 1;
        final br = _realNames.contains(b.name.toUpperCase()) ? 0 : 1;
        return ar.compareTo(br);
      });
    if (others.isEmpty) return liga.duelRival;
    User? best;
    int bestGap = 1 << 30;
    bool bestIsReal = false;
    for (final u in others) {
      final isReal = _realNames.contains(u.name.toUpperCase());
      if (bestIsReal && !isReal) break; // ya hay un real: la manada no cuenta
      final gap = (u.fire - you.fire).abs();
      // a igualdad de distancia, el de ARRIBA (comparación ascendente)
      final weighted = u.fire > you.fire ? gap * 2 - 1 : gap * 2;
      if (weighted < bestGap) {
        bestGap = weighted;
        best = u;
        bestIsReal = isReal;
      }
    }
    return best?.name ?? liga.duelRival;
  }

  // ═══ EL PULL ═══
  /// El pull-to-refresh de LA LIGA: foto fresca YA (la vista mantiene
  /// el gesto ≥600ms para que se sienta físico).
  Future<void> refresh({bool force = true}) async {
    if (!cfg.wantsRemote) {
      if (force) app.showToast('LA LIGA ARDE · MODO LOCAL');
      return;
    }
    if (_refreshing) return;
    if (!force &&
        DateTime.now().difference(_lastRefresh).inSeconds < cfg.pollSeconds - 5) {
      return;
    }
    _refreshing = true;
    _lastRefresh = DateTime.now();
    try {
      await _photoFromBackend();
      if (force && app.view == AppView.liga) {
        app.showToast(isRemoteLive ? 'TABLÓN AL DÍA' : 'SIN CONEXIÓN · EL CANON MANDA');
      }
    } finally {
      _refreshing = false;
    }
  }

  /// v17.6.0 · la orden remota del premium (tabla config).
  Future<void> _syncPremiumGate() async {
    try {
      final g = await backend.fetchPremiumGate();
      if (g == true) EntitlementService.abrirRemoto();
    } catch (_) {}
  }

  // ═══ SUMAR FUEGO ═══
  /// La vista ya hizo su suma optimista local; esto la reconcilia con
  /// el servidor (tope diario, rollover) y refresca el tablero a los
  /// 3s para absorber el movimiento de los demás.
  Future<void> reportFire(int amount) async {
    if (!_participa || !cfg.wantsRemote || _playerId == null) return;
    final pid = _playerId!;
    if (AppState.testMode) {
      // determinista en tests: reconciliar sin esperas ni timers colgantes
      final r = await backend.addFire(playerId: pid, amount: amount);
      if (r != null) {
        final you = app.liga.you;
        you.today = r.today;
        you.fire = math.max(you.fire, r.weekFire);
        app.liga.rerank();
        app.notify();
      }
      return;
    }
    unawaited(() async {
      // v16.2.0 [L3]: COLA OFFLINE — si el servidor no responde, el
      // fuego NO se pierde: se encola (techo 50 entradas / 7 días) y
      // se drena en el próximo éxito. At-least-once documentado.
      // v16.2.1 · F4.1 §4: cada operación lógica nace con su CLAVE DE
      // IDEMPOTENCIA (op) — el reintento de ESTA suma no puede sumar
      // dos veces en el servidor (contrato v7: fn_add_fire deduplica
      // por p_op_id; ver sql/PENDIENTE-BACKEND-fn_add_fire-v7.sql).
      final op = _nuevaOpId();
      final r = await backend.addFire(playerId: pid, amount: amount, opId: op);
      if (r == null) {
        await _encolarFire(amount, op);
        return;
      }
      await _drenarColaFire();
      if (r != null) {
        _online = true;
        final you = app.liga.you;
        you.today = r.today;
        you.fire = math.max(you.fire, r.weekFire);
        app.liga.rerank();
        app.notify();
      }
      await Future.delayed(const Duration(seconds: 3));
      await _photoFromBackend();
    }());
  }


  // ── v16.2.0 [L3] · LA COLA OFFLINE DEL FUEGO ─────────────────────
  // v16.2.1 · F4.1 §4 — cada entrada es UNA operación identificada:
  // {'op': id, 'ts': epochMs, 'amt': n}. El techo (50/7 días) recorta
  // FIFO lo irrelevante y lo PERDIDO se registra (antes: silencio).
  static const _kColaFire = 'liga.colaFire';
  int _secuenciaOp = 0;

  /// Id de operación único y persistente-en-la-práctica: microsegundos
  /// + contador de proceso + azar. La unicidad de sobrevive a reinicios
  /// no necesita servidor: la cola viaja con su id ya nacido.
  String _nuevaOpId() {
    _secuenciaOp += 1;
    final us = DateTime.now().microsecondsSinceEpoch;
    final az = (Object().hashCode & 0x7fffffff);
    return 'f-$us-$_secuenciaOp-$az';
  }

  Future<void> _encolarFire(int amount, String op) async {
    try {
      final p = await SharedPreferences.getInstance();
      final cola = (jsonDecode(p.getString(_kColaFire) ?? '[]') as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      cola.add({
        'op': op,
        'ts': DateTime.now().millisecondsSinceEpoch,
        'amt': amount,
      });
      // Techo: 50 entradas y 7 días (el rollover semanal las vuelve
      // irrelevantes) — recorte FIFO honesto.
      final limite = DateTime.now()
          .subtract(const Duration(days: 7))
          .millisecondsSinceEpoch;
      final frescas = cola.where((e) => (e['ts'] as int) >= limite).toList();
      final final_ = frescas.length > 50
          ? frescas.sublist(fresas_len(frescas)) : frescas;
      final perdidas = cola.length - final_.length;
      if (perdidas > 0) {
        // v16.2.1 · §4: la pérdida del techo ya no es silenciosa — el
        // diagnóstico vive en el registro para poder depurarla.
        debugPrint('[LigaCola] techo 50/7d: $perdidas entrada(s) recortada(s)');
      }
      await p.setString(_kColaFire, jsonEncode(final_));
      debugPrint('[LigaCola] encolada op=$op amt=$amount '
          '(pendientes: ${final_.length})');
    } catch (_) {}
  }

  Future<void> _drenarColaFire() async {
    try {
      if (_playerId == null) return;
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_kColaFire);
      if (raw == null || raw == '[]') return;
      final pid = _playerId!;
      var cola = (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      debugPrint('[LigaCola] drenando ${cola.length} operación(es) pendiente(s)');
      for (final e in List<Map<String, dynamic>>.from(cola)) {
        // v16.2.1 · §4: la entrada viaja CON su id (las legacy sin 'op'
        // conservan el comportamiento at-least-once de v16.2.0).
        final op = e['op'] as String?;
        final r = await backend.addFire(
            playerId: pid, amount: e['amt'] as int, opId: op);
        if (r == null) {
          // Sin red: la cola queda intacta — y el diagnóstico dice
          // dónde se quedó (cuántas siguen pendientes).
          debugPrint('[LigaCola] sin red — ${cola.length} siguen pendientes');
          return;
        }
        cola.remove(e);
        await p.setString(_kColaFire, jsonEncode(cola));
      }
      await p.remove(_kColaFire);
    } catch (_) {}
  }

  /// El nombre cambió (MI NOMBRE): el tablero debe conocerlo.
  Future<void> rename(String newName) async {
    if (!cfg.wantsRemote || _playerId == null) return;
    if (AppState.testMode) {
      await backend.join(playerId: _playerId!, playerName: newName);
      await _photoFromBackend();
      return;
    }
    unawaited(() async {
      await backend.join(playerId: _playerId!, playerName: newName);
      await _photoFromBackend();
    }());
  }

  void dispose() {
    _timer?.cancel();
  }
}
