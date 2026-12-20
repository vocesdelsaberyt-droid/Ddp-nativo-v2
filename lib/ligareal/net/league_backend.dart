// ═══════════════════════════════════════════════════════════════════
// LA LIGA REAL — contrato del backend (v2.0)
// Dos implementaciones: LocalLeague (la simulación del canon, la app
// funciona sola para siempre) y SupabaseLeague (la liga real de verdad:
// cohortes semanales, tablero en vivo, botín del duelo).
// La app NUNCA depende de la red para pintarse: todo backend devuelve
// snapshots y la hidratación es aditiva — sin red, el canon manda.
// ═══════════════════════════════════════════════════════════════════

/// Un jugador del tablero, tal como llega del backend (o del canon).
class RemotePlayer {
  final String id; // device-uuid en real; nombre-canónico en local/bots
  final String name;
  final int weekFire; // fuego de la semana (el que ordena el tablón)
  final int today; // fuego de HOY (0-100)
  final int yday; // fuego de AYER (congelado al rollover)
  final int streak;
  final int legacy; // fuego acumulado de vida
  final bool isBot;
  final bool isYou;
  /// v15.15.0 · EL ESTILO EN LA BD — cómo te ven los demás: viaja
  /// en league_players.style (SQL v6). Vacío = defaults de la casa.
  final Map<String, dynamic> style;

  /// v15.17.0 · EL DORADO DEL SERVIDOR — league_players.premium (SQL
  /// v7): el nombre dorado, la medalla y el borde los decide LA BASE
  /// DE DATOS, no las prefs del cliente. Un jugador con premium=true
  /// en la BD lo es en cualquier dispositivo donde inicie.
  final bool premium;

  /// v17.6.0 · EL SELLO DE VERDAD — semanas ganadas en la BD
  /// (league_players.weeks_won, la cierra el rollover semanal del
  /// servidor). Sin columna desplegada: 0 (el sello calla, no miente).
  final int weeksWon;
  const RemotePlayer({
    required this.id,
    required this.name,
    required this.weekFire,
    this.today = 0,
    this.yday = 0,
    this.streak = 0,
    this.legacy = 0,
    this.isBot = false,
    this.isYou = false,
    this.style = const {},
    this.premium = false,
    this.weeksWon = 0,
  });

  factory RemotePlayer.fromJson(Map<String, dynamic> j, {String? myId}) {
    final id = '${j['id'] ?? ''}';
    return RemotePlayer(
      id: id,
      name: '${j['name'] ?? ''}',
      weekFire: (j['week_fire'] as num?)?.toInt() ?? 0,
      today: (j['today'] as num?)?.toInt() ?? 0,
      yday: (j['yday'] as num?)?.toInt() ?? 0,
      streak: (j['streak'] as num?)?.toInt() ?? 0,
      legacy: (j['legacy'] as num?)?.toInt() ?? 0,
      isBot: j['is_bot'] == true,
      // v15.15.0 · el estilo del servidor (SQL v6) — puede no venir
      // (v4/v5 sin desplegar): defaults de la casa.
      style: (j['style'] is Map) ? Map<String, dynamic>.from(j['style'] as Map) : const {},
      premium: j['premium'] == true,
      weeksWon: (j['weeks_won'] as num?)?.toInt() ?? 0,
      // v15.13.0 · EL TÚ JAMÁS SE PIERDE — además del id exacto, si el
      // servidor normalizó el UUID (ids viejos no canónicos), la fila
      // propia se reconoce porque Postgres recoloca los guiones pero
      // MANTIENE los 32 hex en su orden: sin guiones, ambos son el
      // mismo hex. Red de seguridad dura.
      isYou: myId != null &&
          (id == myId ||
              id.replaceAll('-', '') == myId!.replaceAll('-', '')),
    );
  }
}

/// La foto del tablero en un instante.
class BoardSnapshot {
  final List<RemotePlayer> players; // reales (yo incluido), sin bots
  final int league; // índice de la cohorte (semana de alta)
  final DateTime? joinedAt; // cuándo entré YO (para «TU Nª SEMANA · D/7»)
  final DateTime? serverNow;
  const BoardSnapshot({
    required this.players,
    required this.league,
    this.joinedAt,
    this.serverNow,
  });
}

/// Resultado de sumar fuego en el servidor.
class AddFireResult {
  final bool ok;
  final int today; // mi HOY tras la suma (tope 100 del servidor)
  final int weekFire;
  const AddFireResult({required this.ok, required this.today, required this.weekFire});
}

/// v15.14.0 · LA TRIBU DE VERDAD — la respuesta de las RPC de tribu.
class TribeResult {
  final bool ok;
  final String why; // 'no-creator' | 'bad-code' | 'is-founder' | …
  final String? tribeId;
  final String tribeName; // '' si no hay tribu
  final String tribeCode; // el código de invitación
  final List<Map<String, dynamic>> members; // filas crudas de fn_tribe_mine
  const TribeResult({
    required this.ok,
    this.why = '',
    this.tribeId,
    this.tribeName = '',
    this.tribeCode = '',
    this.members = const [],
  });

  factory TribeResult.fromJson(Map<String, dynamic> j) {
    final t = j['tribe'];
    final Map<String, dynamic>? tribe =
        t is Map<String, dynamic> ? t : null;
    final members = <Map<String, dynamic>>[];
    if (tribe != null) {
      final mm = j['members'];
      if (mm is List) {
        for (final m in mm) {
          if (m is Map<String, dynamic>) members.add(m);
        }
      }
    }
    return TribeResult(
      ok: j['ok'] == true,
      why: '${j['why'] ?? ''}',
      tribeId: tribe == null ? null : '${tribe['id'] ?? ''}',
      tribeName: tribe == null ? '' : '${tribe['name'] ?? ''}',
      tribeCode: tribe == null ? '' : '${tribe['code'] ?? ''}',
      members: members,
    );
  }

  factory TribeResult.empty() => const TribeResult(ok: false, why: 'no-tribe');
}

/// v15.17.0 · EL RESULTADO DEL CANJE — ok/why('bad-code' |
/// 'exhausted' | 'already' | 'no-player' | 'no-net' | 'unsupported')
/// y los usos que quedan del código.
class RedeemResult {
  final bool ok;
  final String why;
  final int usesLeft;
  const RedeemResult({required this.ok, required this.why, this.usesLeft = 0});

  factory RedeemResult.fromJson(Map<String, dynamic> j) {
    return RedeemResult(
      ok: j['ok'] == true,
      why: '${j['why'] ?? ''}',
      usesLeft: (j['uses_left'] as num?)?.toInt() ?? 0,
    );
  }
}


/// El contrato. Todas las llamadas son a prueba de bomba: ante cualquier
/// fallo devuelven null/false — la vista sigue con lo que ya tiene.
abstract class LeagueBackend {
  /// v17.6.0 · EL INTERRUPTOR REMOTO — sólo el backend remoto sabe.
  /// LocalLeague: null (la casa local no decide nada de puertas).
  Future<bool?> fetchPremiumGate() async => null;

  bool get isRemote;

  /// Alta (o re-alta) del jugador. Devuelve el snapshot inicial.
  Future<BoardSnapshot?> join({
    required String playerId,
    required String playerName,
  });

  /// El tablero al día: top jugadores REALES de mi cohorte + yo.
  Future<BoardSnapshot?> refresh({required String playerId});

  /// Suma de fuego atómica (el servidor pone los topes del día).
  /// v16.2.1 · F4.1 §4: [opId] es la CLAVE DE IDEMPOTENCIA de la
  /// operación lógica — at-least-once exige que el reintento de la
  /// MISMA operación no sume dos veces (el SQL v7 la deduplica).
  Future<AddFireResult?> addFire({
    required String playerId,
    required int amount,
    String? opId,
  });

  // ── v15.14.0 · LAS TRIBUS DE VERDAD ─────────────────────────────
  // Opcionales por diseño: LocalLeague (la demo del canon) devuelve
  // TribeResult vacío y la vista sigue con su tribu local de siempre.
  // La AUTORIZACIÓN vive en el servidor (tribe_creators): el premium
  // simulado del cliente NO abre esta puerta — solo la BD decide.

  /// v15.17.0 · CANJEAR UN CÓDIGO DE FUNDADOR — el regalo del
  /// Director: pro_codes en la BD, fn_pro_redeem decide. El premium
  /// resultante vive EN EL SERVIDOR (league_players.premium): el
  /// dorado enciende en cualquier dispositivo.
  Future<RedeemResult> redeemPro({
    required String playerId,
    required String code,
  }) async {
    return const RedeemResult(ok: false, why: 'unsupported');
  }

  /// Crear tribu (solo player_id presentes en tribe_creators).
  Future<TribeResult> tribeCreate({
    required String playerId,
    required String name,
    Map<String, dynamic>? crest,
  }) async {
    return const TribeResult(ok: false, why: 'unsupported');
  }

  /// Entrar en una tribu con su código de invitación.
  Future<TribeResult> tribeJoin({
    required String playerId,
    required String code,
  }) async {
    return const TribeResult(ok: false, why: 'unsupported');
  }

  /// Salir de la tribu (el fundador no puede: su tribu es suya).
  Future<TribeResult> tribeLeave({required String playerId}) async {
    return const TribeResult(ok: false, why: 'unsupported');
  }

  /// Mi tribu + miembros (null = sin tribu o sin desplegar).
  Future<TribeResult> tribeMine({required String playerId}) async {
    return const TribeResult(ok: false, why: 'unsupported');
  }

  /// v15.15.0 · Guardar el estilo EN LA BD (SQL v6). LocalLeague no
  /// puede (la demo no viaja) — devuelve false sin romper nada.
  Future<bool> setStyle({
    required String playerId,
    required Map<String, dynamic> style,
  }) async {
    return false;
  }

  /// v15.15.0 · EL RANGO DE UN MIEMBRO (SQL v6): solo el FUNDADOR
  /// de la tribu puede asignarlo (fn_tribe_set_role lo comprueba).
  Future<TribeResult> tribeSetRole({
    required String leaderId,
    required String memberId,
    required String role,
  }) async {
    return const TribeResult(ok: false, why: 'unsupported');
  }

  /// v15.15.1 · EL MUNDO REAL (SQL v6.1): ranking global de tribus
  /// por el fuego semanal de sus miembros. null = sin v6.1 o sin
  /// tribus — la vista sigue con el canon de siempre.
  Future<List<Map<String, dynamic>>?> tribeWorld({
    required String playerId,
  }) async {
    return null;
  }
}
