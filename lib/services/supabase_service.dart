// lib/services/supabase_service.dart
// ──────────────────────────────────────
// FUEGO v5.0.0 — Cliente Supabase del ALTAR DEL FUEGO.
//
// Habla el contrato del SQL MAESTRO v1 (dopamine_detox_supabase_maestro_v1.sql)
// que el Director ejecutó el 2026-08-29. Las funciones de las eras
// anteriores (upsert_self, my_league_pool, tribe_percentile, tribes,
// create_tribe…) fueron DEMOLIDAS: este servicio es la única voz nueva.
//
// ARQUITECTURA (diseñada para 50.000 usuarios ACTIVOS en el free tier):
//   1. AUTH ANÓNIMA (signInAnonymously) — cero fricción: sin email, sin
//      contraseña, sin formulario. El trigger handle_new_user crea el
//      perfil y las stats SOLO. Requiere activar «Anonymous sign-ins»
//      en Supabase → Authentication → Providers → Anonymous (1 toggle).
//      Si está apagado o no hay red, la app degrada a modo local limpio.
//   2. sync_progress(...) — 1 llamada idempotente con los TOTALES de
//      HOY del dispositivo: el servidor calcula el delta desde el
//      último sync del día (anti-trampas con techos diarios). Puede
//      llamarse 50 veces al día sin inflar nada. Devuelve TODO el zumo
//      social en la misma respuesta: rank, beaten_percent, tier,
//      rivals (near-miss), top3 y streak_rarity (rareza).
//   3. get_leaderboard(scope) — week | streak | alltime, con «me»,
//      «top» y «around_me» (±3: 2 a los que puedes alcanzar + 2 que
//      te persiguen — el motor del near-miss).
//   4. POLLING en vez de websockets: el free tier limita realtime a
//      200 conexiones simultáneas; con miles de usuarios el stream
//      moriría. streamLeague() mantiene la MISMA interfaz pero con
//      refresco por temporizador (30 s) + pull-to-refresh. Y eso es
//      MEJOR para el engagement: anticipación variable > ruido
//      constante (Schultz 1997 — la dopamina vive en la espera).
//
// MODO MOCK: si no hay configuración/red/auth, todo devuelve datos
// locales coherentes — el launcher nunca depende del servidor para
// funcionar (local-first SIEMPRE).

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// v5.8.0 «LA FORJA»: el día del contrato (p_day_key) se serializa con
// el MISMO módulo puro que calcula el día de vigilia del juego.
import 'fire_calendar.dart';

/// ───────────────────────────────────────────────────────────────────
/// Percentil del usuario (canon v4.8.0: enmarcado ASCENDENTE,
/// «superas al NN%»). Empates neutros; solo testigos.
/// ───────────────────────────────────────────────────────────────────
class TribePercentile {
  final int total;    // tamaño de la tribu competidora
  final int better;   // cuántos tienen más (techo a perseguir)
  final double beats; // % de la tribu que el usuario supera (0-100)

  const TribePercentile({
    required this.total,
    required this.better,
    required this.beats,
  });

  /// Banda del percentil para el copy del chip. JAMÁS humillante:
  /// la última banda es identidad de futuro, no castigo.
  String get band {
    if (total < 5) return 'pionero';
    if (beats >= 97) return 'leyenda';
    if (beats >= 90) return 'elite';
    if (beats >= 75) return 'fuego';
    if (beats >= 50) return 'brasa';
    if (beats >= 25) return 'ascua';
    return 'chispa';
  }
}

/// ───────────────────────────────────────────────────────────────────
/// v5.0.0 — RESPUESTA DE sync_progress: el «zumo social» completo.
/// Todo lo que la app necesita para pintar ranking, percentil,
/// rivales y rareza de racha — en UNA sola ida y vuelta al servidor.
/// ───────────────────────────────────────────────────────────────────
class SyncResult {
  final int totalPlayers;   // cuánta gente compite esta semana
  final int myRank;         // puesto semanal (1 = leyenda)
  final double beatenPercent; // % que superas esta semana (0-100)
  final int myWeeklyScore;  // score semanal (min×10 + bloques×25)
  final int myWeeklyFocus;  // minutos de foco esta semana
  final int myStreak;       // racha actual
  final int myStreakRarity; // solo N personas igualan o superan tu racha
  final int myTotalFocus;   // minutos de foco de toda la vida
  final String myTier;      // legend | elite | gold | silver | bronze
  final List<LeaderRow> rivals; // 2 encima + tú + 2 debajo (near-miss)
  final List<LeaderRow> top3;   // el podio

  const SyncResult({
    required this.totalPlayers,
    required this.myRank,
    required this.beatenPercent,
    required this.myWeeklyScore,
    required this.myWeeklyFocus,
    required this.myStreak,
    required this.myStreakRarity,
    required this.myTotalFocus,
    required this.myTier,
    required this.rivals,
    required this.top3,
  });

  static SyncResult? fromResponse(dynamic response) {
    Map<String, dynamic>? row;
    if (response is List && response.isNotEmpty) {
      row = Map<String, dynamic>.from(response.first as Map);
    } else if (response is Map<String, dynamic>) {
      row = response;
    }
    if (row == null) return null;
    return SyncResult(
      totalPlayers: (row['total_players'] as num?)?.toInt() ?? 0,
      myRank: (row['my_rank'] as num?)?.toInt() ?? 0,
      beatenPercent:
          double.tryParse('${row['beaten_percent'] ?? 0}')?.toDouble() ?? 0,
      myWeeklyScore: (row['my_weekly_score'] as num?)?.toInt() ?? 0,
      myWeeklyFocus: (row['my_weekly_focus'] as num?)?.toInt() ?? 0,
      myStreak: (row['my_streak'] as num?)?.toInt() ?? 0,
      myStreakRarity: (row['my_streak_rarity'] as num?)?.toInt() ?? 0,
      myTotalFocus: (row['my_total_focus'] as num?)?.toInt() ?? 0,
      myTier: (row['my_tier'] as String?) ?? 'bronze',
      rivals: _rows(row['rivals']),
      top3: _rows(row['top3']),
    );
  }

  static List<LeaderRow> _rows(dynamic jsonList) {
    if (jsonList is! List) return const [];
    return jsonList
        .map((e) => LeaderRow.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

/// Fila de ranking (top, around_me, rivals, top3).
class LeaderRow {
  final int rank;
  final String name;
  final int avatar;   // semilla del avatar generativo (0-99)
  final int score;    // score semanal O minutos totales O racha
  final int? minutes; // minutos de foco (scope week)
  final int? streak;  // racha (scopes streak/alltime)

  const LeaderRow({
    required this.rank,
    required this.name,
    required this.avatar,
    required this.score,
    this.minutes,
    this.streak,
  });

  factory LeaderRow.fromJson(Map<String, dynamic> json) => LeaderRow(
        rank: (json['rank'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? 'anon',
        avatar: (json['avatar'] as num?)?.toInt() ?? 0,
        score: (json['score'] as num?)?.toInt() ??
            (json['streak'] as num?)?.toInt() ??
            (json['minutes'] as num?)?.toInt() ?? 0,
        minutes: (json['minutes'] as num?)?.toInt(),
        streak: (json['streak'] as num?)?.toInt(),
      );
}

/// ─── v5.0.0 — RESPUESTA de get_leaderboard (scope week/streak/alltime).
class LeaderboardData {
  final String scope;
  final int total;          // jugadores en el scope
  final LeaderRow? me;      // null si el usuario aún no compite
  final List<LeaderRow> top;
  final List<LeaderRow> aroundMe; // ±3 alrededor de ti (near-miss)
  final List<LeaderRow> champions; // salón de la fama (week)

  /// v6.3.0 (AUDITORÍA · HONESTIDAD): ¿estos datos vienen del
  /// servidor AHORA (true) o son la degradación local/mock (false)?
  /// La UI lo usa para NO pintar «EN VIVO» sobre datos estáticos —
  /// prometer latido donde no lo hay rompe la confianza de marca.
  final bool isLive;

  /// beaten_percent de «me» (0-100), 0 si no compite.
  double get beatenPercent {
    if (total <= 1) return 100;
    if (me == null) return 0;
    return ((total - me!.rank) / (total - 1)) * 100;
  }

  const LeaderboardData({
    required this.scope,
    required this.total,
    required this.me,
    required this.top,
    required this.aroundMe,
    required this.champions,
    this.isLive = false,
  });

  static LeaderboardData? fromJson(dynamic response) {
    if (response is! Map<String, dynamic>) return null;
    final scope = (response['scope'] as String?) ?? 'week';
    List<LeaderRow> mapList(dynamic l) => l is! List
        ? const []
        : l
            .map((e) => LeaderRow.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
    return LeaderboardData(
      scope: scope,
      total: (response['total'] as num?)?.toInt() ?? 0,
      me: response['me'] == null
          ? null
          : LeaderRow.fromJson(
              Map<String, dynamic>.from(response['me'] as Map)),
      top: mapList(response['top']),
      aroundMe: mapList(response['around_me']),
      champions: mapList(response['champions']),
      // fromJson SOLO se invoca sobre respuestas del servidor.
      isLive: true,
    );
  }
}

// ─── v4.5.0: fila de la LIGA (compat con LeaderboardScreen) ──────────
/// Lo que importa es el FUEGO GANADO en la semana — un veterano y un
/// recién llegado compiten de tú a tú.
class LeagueEntry {
  final String username;
  final int weekFire;
  final int streak;
  final String league;

  const LeagueEntry({
    required this.username,
    required this.weekFire,
    required this.streak,
    required this.league,
  });

  factory LeagueEntry.fromJson(Map<String, dynamic> json) => LeagueEntry(
        username: (json['username'] ?? 'anon') as String,
        weekFire: ((json['week_fire'] ?? 0) as num).toInt(),
        streak: ((json['streak'] ?? 0) as num).toInt(),
        league: (json['league'] ?? 'BRASA') as String,
      );
}

/// ───────────────────────────────────────────────────────────────────
/// Servicio Supabase singleton.
/// ───────────────────────────────────────────────────────────────────
class SupabaseService {
  // ─── CONFIGURACIÓN ─────────────────────────────────────────────────
  // v16.1.2 · SIN CREDENCIALES EN EL FUENTE (auditoría adversarial de
  // secretos, H1): la URL y la anon key de Supabase vivían AQUÍ
  // hardcodeadas — la sanitización de league.json (v16.1.1) era
  // cosmética: este archivo las llevaba igual. El paquete de fuentes
  // viaja SIN secretos. Para la build privada: pega TUS valores (los
  // tienes en tu ZIP v16.1.0-EDITABLE original) o mejor aún, rellena
  // assets/league.json y léelos desde ahí. IMPORTANTE: ROTA la anon
  // key en el panel de Supabase si este fuente salió alguna vez de tu
  // entorno privado. Mientras estén vacías, el servicio funciona en
  // modo local/mock (isConfigured=false, por diseño).
  static const _kSupabaseUrl = '';
  static const _kSupabaseAnonKey = '';

  // v8.0.0 «LA CASA ENTERA»: LA LIGA ES EL CANON v37.20 — el WebView
  // necesita la puerta de la nube (mismo proyecto, misma anon key)
  // para sembrar el localStorage 'fuego.nube.v3719' del canon.
  static String get kSupabaseUrl => _kSupabaseUrl;
  static String get kSupabaseAnonKey => _kSupabaseAnonKey;

  static const _kUsernameKey = 'fuego_username';

  static bool get isConfigured =>
      _kSupabaseUrl.isNotEmpty && _kSupabaseAnonKey.isNotEmpty;

  static SupabaseClient? _client;
  static SupabaseClient? get client => _client;

  /// ¿La auth anónima funcionó alguna vez? (si el Director no activó el
  /// provider, o no hay red, la app degrada a modo local sin romperse).
  static bool _authReady = false;
  static bool get authReady => _authReady;

  /// Último score semanal PROPIO devuelto por el servidor (para que el
  /// percentil local de la LIGA compare peras con peras).
  static int? lastMyWeeklyScore;

  // Throttle de sync: la versión servidor es idempotente, pero no hay
  // razón para golpearla más de 1 vez/minuto desde el cliente.
  static DateTime _lastSyncAttempt = DateTime.fromMillisecondsSinceEpoch(0);

  /// v5.5.0 (BLINDAJE ANR) — el Future de inicialización en vuelo,
  /// para que N llamadas a init() compartan UN solo arranque.
  static Future<void>? _initFuture;

  /// Inicializa el cliente Supabase. Idempotente y seguro de llamar
  /// con `unawaited(...)` desde main().
  ///
  /// v5.5.0 (BLINDAJE ANR): hasta v5.4 esto se AWAITABA en main()
  /// ANTES del primer frame, y dentro esperaba `signInAnonymously()`
  /// (una llamada de red). Sin cobertura o con red lenta el launcher
  /// tardaba hasta 60 s en dibujar su primer frame → ANR real de
  /// producción (un launcher que no abre rápido es un launcher que
  /// el usuario desinstala). Ahora:
  ///   · main() la lanza en SEGUNDO PLANO (unawaited);
  ///   · la auth anónima viaja aún más desacoplada (con timeout);
  ///   · syncProgress/fetchLeaderboard esperan al cliente un máximo
  ///     de 3 s SOLO cuando ya quieren red (nunca bloquean la UI).
  static Future<void> init() {
    _initFuture ??= _doInit();
    return _initFuture!;
  }

  static Future<void> _doInit() async {
    if (!isConfigured) {
      debugPrint('[SupabaseService] No configurado — usando MOCK.');
      return;
    }
    try {
      await Supabase.initialize(
        url: _kSupabaseUrl,
        anonKey: _kSupabaseAnonKey,
        debug: kDebugMode,
      );
      _client = Supabase.instance.client;
      debugPrint('[SupabaseService] Cliente inicializado OK.');
      // v5.5.0 (BLINDAJE ANR): la auth viaja en SEGUNDO PLANO. Es una
      // llamada de red: NUNCA más bloquea el arranque de la UI. Es
      // idempotente y con techo de 12 s; los syncs que lleguen antes
      // de que termine la reintentarán por sí mismos (ensureAuth).
      unawaited(ensureAuth());
    } catch (e) {
      debugPrint('[SupabaseService] Error inicializando: $e');
      // v6.3.0 (AUDITORÍA · SIN RETRY): antes, un único fallo de init
      // (p. ej. red caída al arrancar) dejaba _client null TODA la
      // sesión — leaderboard en mock hasta reiniciar la app. Se libera
      // el future para que el siguiente ensureAuth() reintente.
      _initFuture = null;
    }
  }

  /// Retorna el username del usuario actual (guardado localmente).
  /// Si no existe, genera uno aleatorio tipo "anon_abc12".
  static Future<String> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    var name = prefs.getString(_kUsernameKey);
    if (name == null || name.isEmpty) {
      final rng = DateTime.now().millisecondsSinceEpoch;
      name = 'anon_${rng.toRadixString(36).substring(0, 5)}';
      await prefs.setString(_kUsernameKey, name);
    }
    return name;
  }

  /// v13.19 · LA FORJA DEL NOMBRE — TU ESTILO lo cambia (el FORJAR
  /// del canon: applyMeName). Persiste en prefs y, si la nube vive,
  /// en el perfil del jugador (best-effort: la voz local manda).
  static Future<void> setUsername(String nuevo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUsernameKey, nuevo);
    try {
      final client = SupabaseService.client;
      final uid = client?.auth.currentUser?.id;
      if (client != null && uid != null && uid.isNotEmpty) {
        await client!.from('players').update({'name': nuevo}).eq('id', uid);
      }
    } catch (_) {}
  }

  /// ─── v5.0.0: AUTH ANÓNIMA (la puerta del backend nuevo) ───────────
  /// Cero fricción: sin email ni contraseña. El trigger del servidor
  /// crea perfil + stats con el username que viaja en los metadatos.
  /// Idempotente: si ya hay sesión (persistida por supabase_flutter),
  /// no hace nada.
  ///
  /// v5.5.0 (BLINDAJE ANR): MEMOIZACIÓN DEL INTENTO — el arranque en
  /// segundo plano y el primer sync del usuario pueden coincidir;
  /// sin esto salían DOS `signInAnonymously()` paralelos y el segundo
  /// creaba una SEGUNDA cuenta anónima huérfana en el servidor.
  /// Ahora N llamadores comparten el mismo intento en vuelo.
  static Future<bool>? _authInFlight;

  static Future<bool> ensureAuth() async {
    if (!isConfigured) return false;
    // v5.5.0: si el cliente aún se construye en segundo plano (arranque
    // recién hecho), esperarlo un máximo de 3 s — SOLO esta llamada,
    // que de por sí ya quiere red. La UI jamás pasa por aquí.
    if (_client == null) {
      final f = _initFuture;
      if (f != null) {
        try {
          await f.timeout(const Duration(seconds: 3));
        } catch (_) {}
      }
      // v6.3.0 (AUDITORÍA · REINTENTO): el primer init pudo fallar sin
      // red (y _doInit ya liberó el future) → intento fresco aquí.
      // Antes: la sesión entera se quedaba sin servidor por un mal
      // primer segundo de conectividad.
      if (_client == null && _initFuture == null) {
        try {
          await init().timeout(const Duration(seconds: 3));
        } catch (_) {}
      }
      if (_client == null) return false;
    }
    if (_authReady) return true;
    final inFlight = _authInFlight ??= _attemptAuth();
    try {
      return await inFlight;
    } finally {
      _authInFlight = null;
    }
  }

  static Future<bool> _attemptAuth() async {
    try {
      // ¿Sesión viva (anónima) de un arranque anterior?
      if (_client!.auth.currentSession != null) {
        _authReady = true;
        return true;
      }
      final username = await getUsername();
      final avatarSeed = math.Random().nextInt(100);
      // v5.5.0: techo de 12 s — un intento sin cobertura no cuelga el
      // canal para siempre; el siguiente trigger (sync/liga) reintenta.
      await _client!.auth.signInAnonymously(
        data: {
          'username': username,
          'avatar_seed': avatarSeed,
        },
      ).timeout(const Duration(seconds: 12));
      _authReady = true;
      debugPrint('[SupabaseService] Auth anónima OK (username=$username).');
      return true;
    } catch (e) {
      // Provider «Anonymous» sin activar en el dashboard, o sin red.
      // No es fatal: el launcher vive local-first y el leaderboard
      // caerá a datos mock.
      debugPrint('[SupabaseService] Auth anónima no disponible: $e '
          '→ ¿activaste Anonymous sign-ins en Authentication → Providers?');
      return false;
    }
  }

  // ═════════════════════════════════════════════════════════════════
  // LA SINCRONIZACIÓN DIARIA — el corazón del sistema nuevo.
  // ═════════════════════════════════════════════════════════════════

  /// v5.3.0 — testigo de sincronización para tests: se dispara ANTES de
  /// tocar la red con el mapa de parámetros EXACTO que viajará al
  /// servidor. Producción jamás lo toca (null por defecto).
  @visibleForTesting
  static void Function(Map<String, dynamic> params)? debugOnSyncAttempt;

  /// v5.3.0 — serializa un DateTime a 'YYYY-MM-DD' (el día de VIGILIA
  /// local del dispositivo; nunca UTC: el servidor ya clampa).
  /// v5.8.0: delega en FireCalendar — UNA sola fuente de verdad para
  /// el calendario del contrato cliente ↔ servidor.
  static String _isoDay(DateTime d) => FireCalendar.isoDay(d);

  /// sync_progress: envía los TOTALES DE HOY del dispositivo y recibe
  /// el zumo social completo. Idempotente por diseño (el servidor
  /// calcula deltas con techos anti-trampas). [force] salta el throttle.
  ///
  /// v5.3.0 «EL MOTOR» — [dayKey] es el DÍA DE VIGILIA del cliente (el
  /// día que rueda a las 04:00 local, no a medianoche UTC). Viaja como
  /// p_day_key para que el servidor lleve SU MISMA contabilidad diaria
  /// que el dispositivo: sin esto, cualquier sync entre la medianoche
  /// UTC y las 04:00 local (02:00–04:00 en Madrid; 19:00–04:00 en
  /// América) reservaba los totales del día viejo en el day_key NUEVO
  /// → el delta anti-trampas los contaba DOS VECES (score inflado de
  /// por vida). El servidor clampa p_day_key a [hoy−2, hoy] (anti-futuro).
  static Future<SyncResult?> syncProgress({
    required int focusMinutesToday,
    required int blocksToday,
    required int distractionsToday,
    required int currentStreak,
    required int detoxDays,
    DateTime? dayKey,
    bool force = false,
  }) async {
    final params = <String, dynamic>{
      'p_day_key': dayKey == null ? null : _isoDay(dayKey),
      'p_focus_minutes_today': focusMinutesToday,
      'p_blocks_today': blocksToday,
      'p_distractions_today': distractionsToday,
      'p_current_streak': currentStreak,
      'p_detox_days': detoxDays,
    };
    // v5.3.0: el testigo ve el payload exacto aunque no haya red.
    debugPrint('[SupabaseService] sync_attempt: día '
        '${params['p_day_key'] ?? '(servidor)'} · $focusMinutesToday min · '
        '$blocksToday bloques · racha $currentStreak'
        '${force ? ' · FORZADO' : ''}');
    if (debugOnSyncAttempt != null) {
      try {
        debugOnSyncAttempt!(Map<String, dynamic>.from(params));
      } catch (_) {}
    }
    if (!isConfigured || _client == null) return null;
    if (!force &&
        DateTime.now().difference(_lastSyncAttempt).inSeconds < 60) {
      return null; // throttle: ya sincronizamos hace nada
    }
    if (!await ensureAuth()) return null;
    // v6.6.0 (TESTEO · THROTTLE HONESTO): antes se marcaba el intento
    // ANTES de autenticarse — un arranque con red lenta perdía la
    // primera ventana de sync del día en silencio (ensureAuth podía
    // tardar 12 s y fallar) y bloqueaba el siguiente intento 60 s
    // sin haber enviado NADA. El sello solo se pone cuando hay
    // sesión: los fallos de auth no consumen la ventana.
    _lastSyncAttempt = DateTime.now();
    try {
      final response = await _client!.rpc('sync_progress', params: params);
      final result = SyncResult.fromResponse(response);
      if (result != null) {
        lastMyWeeklyScore = result.myWeeklyScore;
        debugPrint('[SupabaseService] sync OK: rank ${result.myRank}/'
            '${result.totalPlayers} · superas al ${result.beatenPercent}%'
            ' · tier ${result.myTier}');
      }
      return result;
    } catch (e) {
      debugPrint('[SupabaseService] sync_progress error: $e');
      return null;
    }
  }

  /// get_leaderboard: week | streak | alltime. La lectura de la LIGA.
  static Future<LeaderboardData?> fetchLeaderboard(
    String scope, {
    int limit = 50,
  }) async {
    if (!isConfigured || _client == null) return null;
    if (!await ensureAuth()) return null;
    try {
      final response = await _client!.rpc(
        'get_leaderboard',
        params: {'p_scope': scope, 'p_limit': limit},
      );
      final data = LeaderboardData.fromJson(response);
      if (data != null && data.me != null) {
        lastMyWeeklyScore = data.me!.score;
      }
      return data;
    } catch (e) {
      debugPrint('[SupabaseService] get_leaderboard($scope) error: $e');
      return null;
    }
  }

  /// v5.5.0 (BLINDAJE) — informe de crash para CrashGuard.
  /// Fire-and-forget con su propio techo de 15 s. NO requiere auth
  /// anónima (el RPC acepta user_id null): un crash en el arranque
  /// no puede depender de que la auth de red haya terminado — sería
  /// un perro que se muerde la cola. El servidor aplica su techo
  /// propio anti-abuso (ver maestro v1.3 §log_crash).
  static Future<bool> logCrash({
    required String signature,
    required String errorText,
    required String stackText,
    required String zone,
    required String appVersion,
    required String osVersion,
  }) async {
    if (!isConfigured) return false;
    // Cliente aún construyéndose en segundo plano → esperarle un
    // poco; si no llega, este informe muere en silencio (queda el
    // buffer local).
    if (_client == null) {
      final f = _initFuture;
      if (f == null) return false;
      try {
        await f.timeout(const Duration(seconds: 2));
      } catch (_) {}
      if (_client == null) return false;
    }
    try {
      await _client!.rpc(
        'log_crash',
        params: {
          'p_signature': signature,
          'p_error': errorText,
          'p_stack': stackText,
          'p_zone': zone,
          'p_app_version': appVersion,
          'p_os_version': osVersion,
        },
      ).timeout(const Duration(seconds: 15));
      return true;
    } catch (e) {
      debugPrint('[SupabaseService] log_crash no enviado: $e');
      return false;
    }
  }

  // ═════════════════════════════════════════════════════════════════
  // CAPA DE COMPATIBILIDAD — los consumidores actuales siguen igual.
  // ═════════════════════════════════════════════════════════════════

  /// COMPAT (FireService._syncToCloud): la puerta de escritura antigua
  /// ahora enruta a sync_progress con los contadores REALES de hoy.
  /// Los parámetros legacy se ignoran — el servidor solo quiere
  /// totales diarios, ya los tiene FireService.
  static Future<bool> upsertSelf({
    required int streak,
    required String status,
    DateTime? frozenUntil,
    required int intensity,
    String? dream,
    double? hoursSaved,
    bool? isPremium,
    bool? witnessOk,
    int? lifeDays,
    int? weekFire,
    String? leagueName,
  }) async {
    // Los totales reales llegan por _pendingDailyTotals (los fija
    // FireService justo antes de llamar). Si no hay, solo racha/vida.
    final totals = _pendingDailyTotals;
    _pendingDailyTotals = null;
    final dayKey = _pendingDayKey;
    _pendingDayKey = null;
    final result = await syncProgress(
      focusMinutesToday: totals?['focus'] ?? 0,
      blocksToday: totals?['blocks'] ?? 0,
      distractionsToday: totals?['distractions'] ?? 0,
      currentStreak: streak,
      detoxDays: lifeDays ?? 0,
      dayKey: dayKey,
    );
    return result != null;
  }

  /// Totales de hoy que FireService deja listos para el sync (se
  /// consumen una vez). Así upsertSelf (compat) viaja con datos reales.
  static Map<String, int>? _pendingDailyTotals;

  /// v5.3.0: el día de vigilia al que pertenecen los totales staged.
  static DateTime? _pendingDayKey;
  static void stageDailyTotals({
    required int focusMinutes,
    required int blocks,
    required int distractions,
    DateTime? dayKey,
  }) {
    _pendingDailyTotals = {
      'focus': focusMinutes,
      'blocks': blocks,
      'distractions': distractions,
    };
    _pendingDayKey = dayKey;
  }

  /// COMPAT (LeaderboardScreen): la «piscina» ahora es el TOP semanal
  /// global + TÚ (aunque estés fuera del top, apareces con tu score
  /// real: el percentil local compara peras con peras).
  static Future<List<LeagueEntry>?> fetchLeaguePool() async {
    if (!isConfigured || _client == null) {
      return Future.value(_mockLeague);
    }
    final data = await fetchLeaderboard('week', limit: 30);
    if (data == null) {
      // Degradación honesta: sin servidor no hay liga remota.
      return _mockLeague;
    }
    final entries = <LeagueEntry>[];
    for (final row in data.top) {
      entries.add(LeagueEntry(
        username: row.name,
        weekFire: row.score,
        streak: row.streak ?? 0,
        league: _tierName(row.rank, data.total),
      ));
    }
    // ¿Estoy fuera del top? Añadirme al final con mi score REAL.
    if (data.me != null && !entries.any((e) => e.username == data.me!.name)) {
      entries.add(LeagueEntry(
        username: data.me!.name,
        weekFire: data.me!.score,
        streak: data.me!.streak ?? 0,
        league: _tierName(data.me!.rank, data.total),
      ));
    }
    return entries;
  }

  static String _tierName(int rank, int total) {
    if (total <= 0) return 'BRASA';
    final pct = rank / total;
    if (rank == 1) return 'SOL';
    if (pct <= 0.05) return 'INCENDIO';
    if (pct <= 0.25) return 'HOGUERA';
    if (pct <= 0.60) return 'LLAMA';
    return 'BRASA';
  }

  // ─── v5.1.0 (LA LIGA v5.1): API RICA PARA LA NUEVA UI ─────────────
  //
  // La pantalla de la liga deja de consumir la capa de compat
  // (LeagueEntry plana) y bebe del contrato REAL del SQL maestro:
  // top + around_me (near-miss ±3) + champions (salón de la fama)
  // + me (con rank/total para tier y percentil). Polling 30 s —
  // la anticipación de «¿habré subido?» es el motor del engagement
  // (anticipación dopaminérgica, Schultz 1997: la ESPERA de la
  // recompensa moviliza más que la recompensa).

  static LeaderboardData? _lastLeagueData;
  static LeaderboardData? get lastLeagueData => _lastLeagueData;

  /// Tier del servidor, espejado en el cliente (mismos umbrales que
  /// sync_progress en el SQL maestro — una sola verdad):
  /// rank<=1 legend · <=5% elite · <=25% gold · <=60% silver · resto bronze.
  static String tierFromRank(int rank, int total) {
    if (total <= 0 || rank <= 0) return 'bronze';
    if (rank <= 1) return 'legend';
    final ratio = rank / total;
    if (ratio <= 0.05) return 'elite';
    if (ratio <= 0.25) return 'gold';
    if (ratio <= 0.60) return 'silver';
    return 'bronze';
  }

  /// LA LIGA en su contrato completo (para la nueva UI v5.1).
  static Future<LeaderboardData?> fetchLeagueData() async {
    if (!isConfigured || _client == null) {
      return Future.value(_mockLeagueData);
    }
    final data = await fetchLeaderboard('week', limit: 10);
    if (data != null) {
      _lastLeagueData = data;
      return data;
    }
    // Degradación honesta: sin servidor, el modo local muestra el
    // tablero de las cuentas de prueba (la liga se explica sola).
    return _mockLeagueData;
  }

  /// Stream rico con polling cada 30 s (free tier: sin websockets —
  /// el límite de 200 conexiones realtime es el techo duro).
  static Stream<LeaderboardData?> streamLeagueData() {
    if (!isConfigured || _client == null) {
      return Stream.value(_mockLeagueData);
    }
    final controller = StreamController<LeaderboardData?>();
    Timer? ticker;

    Future<void> fetch() async {
      final data = await fetchLeagueData();
      if (!controller.isClosed) controller.add(data);
    }

    fetch();
    ticker = Timer.periodic(const Duration(seconds: 30), (_) => fetch());

    controller.onCancel = () {
      ticker?.cancel();
    };
    return controller.stream;
  }

  /// Mock coherente con las 5 cuentas de prueba del SQL maestro:
  /// el modo local (sin red/UUID) muestra la misma liga que verá el
  /// Director en producción tras sembrar las cuentas.
  static LeaderboardData get _mockLeagueData {
    const me = LeaderRow(
        rank: 4, name: 'tú', avatar: 42, score: 1400, streak: 7);
    return const LeaderboardData(
      scope: 'week',
      total: 8,
      me: me,
      top: [
        LeaderRow(rank: 1, name: 'DeepWork_99', avatar: 8, score: 8300, streak: 66),
        LeaderRow(rank: 2, name: 'ZenWolf', avatar: 12, score: 4950, streak: 21),
        LeaderRow(rank: 3, name: 'IronWill', avatar: 23, score: 2800, streak: 12),
        me,
        LeaderRow(rank: 5, name: 'NeoFocus', avatar: 57, score: 525, streak: 3),
        LeaderRow(rank: 6, name: 'aura_quiet', avatar: 61, score: 410, streak: 9),
        LeaderRow(rank: 7, name: 'rio_lento', avatar: 74, score: 320, streak: 5),
        LeaderRow(rank: 8, name: 'eco_claro', avatar: 83, score: 240, streak: 2),
      ],
      aroundMe: [
        LeaderRow(rank: 3, name: 'IronWill', avatar: 23, score: 2800, streak: 12),
        me,
        LeaderRow(rank: 5, name: 'NeoFocus', avatar: 57, score: 525, streak: 3),
      ],
      champions: [
        LeaderRow(rank: 1, name: 'ZenWolf', avatar: 12, score: 9120, streak: 21),
        LeaderRow(rank: 2, name: 'DeepWork_99', avatar: 8, score: 8015, streak: 66),
        LeaderRow(rank: 3, name: 'PixelMonk', avatar: 34, score: 3450, streak: 15),
      ],
    );
  }

  /// COMPAT (LeaderboardScreen): stream de la liga. NUEVO MOTOR:
  /// polling cada 30 s (el free tier solo admite 200 conexiones
  /// realtime simultáneas — los websockets no escalan; y la
  /// anticipación de «¿habré subido?» engancha más que el ruido).
  static Stream<List<LeagueEntry>?> streamLeague() {
    if (!isConfigured || _client == null) {
      return Stream.value(_mockLeague);
    }
    final controller = StreamController<List<LeagueEntry>?>();
    Timer? ticker;

    Future<void> fetch() async {
      final pool = await fetchLeaguePool();
      if (!controller.isClosed) controller.add(pool);
    }

    fetch();
    ticker = Timer.periodic(const Duration(seconds: 30), (_) => fetch());

    controller.onCancel = () {
      ticker?.cancel();
    };
    return controller.stream;
  }

  /// COMPAT (LeaderboardScreen): percentil de la tribu. AHORA viene
  /// del servidor con la métrica REAL (score semanal del propio
  /// usuario — no una comparación de escalas mezcladas). El parámetro
  /// [value] se ignora: el servidor ya sabe tu score.
  static Future<TribePercentile?> fetchTribePercentile(
    int value, {
    String metric = 'week_fire',
  }) async {
    if (!isConfigured || _client == null) return null;
    final data = await fetchLeaderboard('week', limit: 3);
    if (data == null || data.me == null || data.total == 0) return null;
    final rank = data.me!.rank;
    final total = data.total;
    final beats = total <= 1
        ? 100.0
        : double.parse(
            (((total - rank) / (total - 1)) * 100).toStringAsFixed(1));
    return TribePercentile(
      total: total,
      // v6.6.0 (TESTEO · SEMÁNTICA): «better» = cuántos están POR
      // ENCIMA de mí (rank − 1), no los que supero. Antes venía
      // invertido (total − rank) y cualquier consumidor futuro
      // habría mostrado el techo a perseguir al revés.
      better: (rank - 1).clamp(0, total),
      beats: beats,
    );
  }

  /// Percentil calculado LOCALMENTE con los valores ya descargados
  /// (fallback sin servidor / modo mock). Misma semántica: solo cuenta
  /// a los que supero ESTRICTAMENTE; empates neutros.
  static TribePercentile localPercentile(int value, List<int> others) {
    final total = others.length;
    final beatsCount = others.where((v) => v < value).length;
    final beats = total == 0 ? 0.0 : (100.0 * beatsCount / total);
    return TribePercentile(
      total: total,
      better: others.where((v) => v > value).length,
      beats: double.parse(beats.toStringAsFixed(1)),
    );
  }

  // ─── MOCK (modo local: sin config / sin red / sin auth) ───────────
  // Coherente con las 5 cuentas de prueba del SQL maestro + rivales.
  static List<LeagueEntry> get _mockLeague => [
        const LeagueEntry(
            username: 'DeepWork_99', weekFire: 8300, streak: 66, league: 'SOL'),
        const LeagueEntry(
            username: 'ZenWolf', weekFire: 4950, streak: 21, league: 'INCENDIO'),
        const LeagueEntry(
            username: 'IronWill', weekFire: 2800, streak: 12, league: 'HOGUERA'),
        const LeagueEntry(
            username: 'PixelMonk', weekFire: 1400, streak: 7, league: 'LLAMA'),
        const LeagueEntry(
            username: 'NeoFocus', weekFire: 525, streak: 3, league: 'BRASA'),
        const LeagueEntry(
            username: 'aura_quiet', weekFire: 410, streak: 9, league: 'BRASA'),
        const LeagueEntry(
            username: 'rio_lento', weekFire: 320, streak: 5, league: 'BRASA'),
        const LeagueEntry(
            username: 'eco_claro', weekFire: 240, streak: 2, league: 'BRASA'),
      ];
}
