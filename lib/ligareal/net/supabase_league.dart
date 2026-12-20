// ═══════════════════════════════════════════════════════════════════
// LA LIGA REAL · SupabaseLeague — cliente REST mínimo (v2.0)
// CERO SDK pesado: cuatro llamadas PostgREST/RPC con la anon key. Sin
// usuario de auth (ahorra el límite de 50k MAU del free tier): el
// dispositivo lleva su UUID y las RPC validan todo en el servidor
// (nombre saneado, tope diario de 100, rollover a las 00:00 del
// servidor, coherencia de la suma).
// Ante CUALQUIER fallo (sin red, proyecto sin levantar, límite): null.
// La app sigue con LocalLeague — nunca se rompe.
// ═══════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'league_backend.dart';

class SupabaseLeague implements LeagueBackend {
  final String baseUrl; // https://xxx.supabase.co
  final String anonKey;
  final http.Client _http;
  final Duration _timeout;

  SupabaseLeague({
    required this.baseUrl,
    required this.anonKey,
    http.Client? client,
    Duration? timeout,
  })  : _http = client ?? http.Client(),
        _timeout = timeout ?? const Duration(seconds: 8);

  @override
  bool get isRemote => true;

  Map<String, String> get _hdr => {
        'apikey': anonKey,
        'Authorization': 'Bearer $anonKey',
        'Content-Type': 'application/json',
      };

  Uri _rpc(String fn) => Uri.parse('$baseUrl/rest/v1/rpc/$fn');

  Future<Map<String, dynamic>?> _post(String fn, Map<String, dynamic> body) async {
    try {
      final res = await _http
          .post(_rpc(fn), headers: _hdr, body: jsonEncode(body))
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final txt = res.body.trim();
      if (txt.isEmpty) return null;
      final decoded = jsonDecode(txt);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map<String, dynamic>) {
        return decoded.first as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null; // sin red / timeout / JSON raro → degradar en silencio
    }
  }

  Future<List<Map<String, dynamic>>> _postRows(String fn, Map<String, dynamic> body) async {
    try {
      final res = await _http
          .post(_rpc(fn), headers: _hdr, body: jsonEncode(body))
          .timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final txt = res.body.trim();
      if (txt.isEmpty) return const [];
      final decoded = jsonDecode(txt);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<BoardSnapshot?> join({
    required String playerId,
    required String playerName,
  }) async {
    _lastName = playerName;
    final me = await _post('fn_join', {
      'p_id': playerId,
      'p_name': playerName,
    });
    if (me == null) return null;
    return _boardFrom(me, playerId);
  }

  @override
  Future<BoardSnapshot?> refresh({required String playerId}) async {
    final me = await _post('fn_me', {'p_id': playerId});
    // fila desaparecida (BD reiniciada / purga): re-alta al vuelo
    final row = me ?? await _post('fn_join', {
          'p_id': playerId,
          'p_name': _lastName,
        });
    if (row == null) return null;
    return _boardFrom(row, playerId);
  }

  String _lastName = 'TÚ';

  Future<BoardSnapshot?> _boardFrom(Map<String, dynamic> me, String playerId) async {
    final league = (me['league'] as num?)?.toInt() ?? 0;
    final rows = await _postRows('fn_board', {'p_league': league, 'p_limit': 60});
    final players = <RemotePlayer>[
      for (final r in rows) RemotePlayer.fromJson(r, myId: playerId),
    ];
    // si el servidor no me incluyó en el top, me añade fn_me
    if (!players.any((p) => p.isYou)) {
      players.add(RemotePlayer.fromJson(me, myId: playerId));
    }
    DateTime? joined;
    final j = me['joined_at'];
    if (j is String && j.isNotEmpty) {
      joined = DateTime.tryParse(j)?.toUtc();
    }
    return BoardSnapshot(players: players, league: league, joinedAt: joined);
  }

  @override
  Future<AddFireResult?> addFire({
    required String playerId,
    required int amount,
    String? opId,
  }) async {
    // v16.2.1 · F4.1 §4 — EL IDENTIFICADOR DE OPERACIÓN viaja con cada
    // suma: la entrega es at-least-once (timeout tras un éxito real del
    // servidor → reenvío) y SIN clave idempotente el reintento SUMABA
    // DOS VECES. El contrato v7 (sql/PENDIENTE-BACKEND-fn_add_fire-v7.sql)
    // deduplica por p_op_id: mismo id → la operación ya aplicada → el
    // servidor responde con los totales actuales SIN volver a sumar.
    // Retrocompatibilidad honesta: si el servidor aún corre una
    // fn_add_fire sin p_op_id, la llamada falla y la cola RETIENE la
    // entrada (at-least-once: sin pérdida, con reintento) — la
    // incidencia queda ABIERTA hasta desplegar el SQL v7.
    final params = <String, dynamic>{
      'p_id': playerId,
      'p_amount': amount,
      if (opId != null && opId.isNotEmpty) 'p_op_id': opId,
    };
    final r = await _post('fn_add_fire', params);
    if (r == null) return null;
    return AddFireResult(
      ok: true,
      today: (r['today'] as num?)?.toInt() ?? 0,
      weekFire: (r['week_fire'] as num?)?.toInt() ?? 0,
    );
  }

  // ── v15.14.0 · LAS TRIBUS DE VERDAD (SQL v5) ─────────────────────
  // La autorización vive EN EL SERVIDOR (tabla tribe_creators): el
  // premium simulado del cliente NO puede abrir esta puerta. Ante
  // cualquier fallo (v5 sin desplegar incluido): TribeResult vacío
  // y la vista sigue con su tribu local — nunca se rompe.

  // ── v15.17.0 · EL CANJE DEL FUNDADOR (pro_codes / fn_pro_redeem) ──
  @override
  Future<RedeemResult> redeemPro({
    required String playerId,
    required String code,
  }) async {
    final r = await _post('fn_pro_redeem', {
      'p_id': playerId,
      'p_code': code.trim().toUpperCase(),
    });
    if (r == null) return const RedeemResult(ok: false, why: 'no-net');
    try {
      return RedeemResult.fromJson(r);
    } catch (_) {
      return const RedeemResult(ok: false, why: 'bad-response');
    }
  }

  @override
  Future<TribeResult> tribeCreate({
    required String playerId,
    required String name,
    Map<String, dynamic>? crest,
  }) async {
    final r = await _post('fn_tribe_create', {
      'p_id': playerId,
      'p_name': name,
      'p_crest': crest ?? const {},
    });
    if (r == null) return const TribeResult(ok: false, why: 'no-net');
    return TribeResult.fromJson(r);
  }

  @override
  Future<TribeResult> tribeJoin({
    required String playerId,
    required String code,
  }) async {
    final r = await _post('fn_tribe_join', {
      'p_id': playerId,
      'p_code': code,
    });
    if (r == null) return const TribeResult(ok: false, why: 'no-net');
    return TribeResult.fromJson(r);
  }

  @override
  Future<TribeResult> tribeLeave({required String playerId}) async {
    final r = await _post('fn_tribe_leave', {'p_id': playerId});
    if (r == null) return const TribeResult(ok: false, why: 'no-net');
    return TribeResult.fromJson(r);
  }

  @override
  Future<TribeResult> tribeMine({required String playerId}) async {
    final r = await _post('fn_tribe_mine', {'p_id': playerId});
    // Sin tribu: fn_tribe_mine devuelve null/JSON nulo — respuesta válida.
    if (r == null) return const TribeResult(ok: false, why: 'no-tribe');
    return TribeResult.fromJson(r);
  }

  /// v15.15.0 · EL ESTILO VIAJA A LA BD (SQL v6): cómo te ven los
  /// demás se decide AQUÍ, no en el dispositivo. Fire-and-forget:
  /// si no hay v6, se queda local como siempre (degradación honrada).
  @override
  Future<bool> setStyle({
    required String playerId,
    required Map<String, dynamic> style,
  }) async {
    final r = await _post('fn_set_style', {
      'p_id': playerId,
      'p_style': style,
    });
    return r != null && (r['ok'] == true || r.isNotEmpty);
  }

  /// v17.6.0 · EL INTERRUPTOR REMOTO DEL ORO — la tabla config
  /// (clave 'premium_gate', valor 'si') decide en el servidor. Sin
  /// tabla, sin fila o sin red: null — el estado local NO cambia (la
  /// puerta nunca se cierra por un error de red; sólo se ABRE por
  /// orden expresa del Director).
  @override
  Future<bool?> fetchPremiumGate() async {
    try {
      final u = Uri.parse(
          '$baseUrl/rest/v1/config?clave=eq.premium_gate&select=valor');
      final res = await _http.get(u, headers: _hdr).timeout(_timeout);
      if (res.statusCode != 200) return null;
      final rows = jsonDecode(res.body);
      if (rows is List && rows.isNotEmpty && rows.first is Map) {
        final v = (rows.first as Map)['valor'];
        return v == 'si' || v == 'true' || v == '1' || v == true;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// v15.15.0 · EL RANGO (SQL v6): fn_tribe_set_role — el servidor
  /// comprueba que leaderId sea EL FUNDADOR de su tribu.
  @override
  Future<TribeResult> tribeSetRole({
    required String leaderId,
    required String memberId,
    required String role,
  }) async {
    final r = await _post('fn_tribe_set_role', {
      'p_leader': leaderId,
      'p_member': memberId,
      'p_role': role,
    });
    if (r == null) return const TribeResult(ok: false, why: 'no-net');
    return TribeResult.fromJson(r);
  }

  /// v15.15.1 · EL MUNDO REAL (SQL v6.1): fn_tribe_world — las
  /// tribus de verdad ordenadas por fuego semanal de sus miembros.
  @override
  Future<List<Map<String, dynamic>>?> tribeWorld({
    required String playerId,
  }) async {
    final r = await _post('fn_tribe_world', {'p_id': playerId});
    if (r == null) return null;
    final rows = r['rows'];
    if (rows is! List) return null;
    return rows
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList(growable: false);
  }
}
