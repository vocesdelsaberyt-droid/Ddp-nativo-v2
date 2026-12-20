// lib/services/fire_vault.dart
// ─────────────────────────────────────────────────────────────────────
// LA BÓVEDA — todo lo que FUEGO guarda en disco, en un solo sitio.
//
// v5.9.0 «LA BÓVEDA» — módulo 2 del estrangulamiento de FireService
// (plan LA FORJA). FireService deja de hablar crudo con
// SharedPreferences: pide un FireSnapshot (leer) o entrega uno
// (escribir). Las REGLAS de negocio (rollover del día a las 04:00,
// defaults de apps restringidas, qué SIGNIFICA cada valor) siguen
// en FireService — la bóveda solo guarda y devuelve verdad.
//
// Contrato de la extracción (comportamiento PRESERVADO al 100 %):
//   · Mismas 60 claves (55 de FireService + 5 externas que limpia
//     en modo DEV), mismos nombres exactos ('fuego_*').
//   · Mismos defaults al leer (45, 'estoic', 'top_right'…).
//   · Mismos QUIRKS históricos al escribir, documentados uno a uno:
//       – kStreakLastDayKey escribe «ahora» si falta el día (v1.2.0).
//       – kDailyAttemptsDayKey/kPassesDayKey/kFugaStateDayKey usan
//         «ahora» si el campo es null (Bug #3: eventos nativos que
//         llegan antes de que _load() asigne los campos).
//       – kBlockedAppsDayKey se sella con el MISMO valor que
//         kDailyAttemptsDayKey (linaje v1.9.0 BUG 1).
//       – kFlameSeedKey solo se escribe si la semilla ≠ 0.
//       – kBrasaWindowEndsKey y kStreakCelebratedDayKey se BORRAN
//         cuando son null (ventana vencida / celebración gastada).
//       – El resto de fechas null simplemente NO se escriben (se
//         conserva el valor viejo del disco, como siempre).
//   · Cero dependencias de Flutter/UI: solo shared_preferences y
//     dart:convert — testeable en frío sin emulador.
// ─────────────────────────────────────────────────────────────────────
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Fotografía completa del estado persistido de FUEGO.
///
/// Inmutable por diseño: FireService la CONSTRUYE desde sus campos
/// para escribir, y la DESTRUYE en asignaciones para leer. Nadie
/// muta una foto del pasado. Los campos de día (`*Day`) viajan con
/// su valor para que FIRE SERVICE —no la bóveda— decida si el
/// contador sigue vivo (mismo día de vigilia 04:00) o caducó.
class FireSnapshot {
  // ── Núcleo del fuego ────────────────────────────────────────────
  /// Intensidad 1-100. Nace en 45 (punto medio).
  final int intensity;

  /// Modo Difícil (escala de gris activa por fricción).
  final bool hardModeActive;

  /// Racha de días limpios consecutivos.
  final int streakDays;

  /// Último día que contó para la racha.
  final DateTime? lastStreakDay;

  /// Última escritura a disco (latido del motor).
  final DateTime? lastUpdate;

  /// v2.9.26-DDP: el +5 del Bautismo ya se otorgó (una vez en la vida).
  final bool welcomeBonusDone;

  // ── Contadores del día (sellados con su día) ────────────────────
  /// Intentos de abrir app de la lista negra hoy.
  final int dailyAttempts;
  final DateTime? dailyAttemptsDay;

  /// Pases mindful consumidos hoy.
  final int passesUsedToday;
  final int treguaBancoMs;
  final int treguaCicloMs;
  final bool treguaOn;
  final DateTime? passesDay;

  /// Apps hacheadas hoy (no se reabren hasta las 04:00).
  final Set<String> blockedAppsToday;
  final DateTime? blockedAppsDay;

  /// Segundos de pase consumidos hoy (impostero del peaje).
  final int passSecondsToday;

  // ── Energía pasiva / pantalla ───────────────────────────────────
  final DateTime? screenOffSince;
  final Duration screenOffAccumulated;

  /// Primer desbloqueo matutino (ACTION_USER_PRESENT) — semilla del
  /// destello diario aleatorio.
  final DateTime? firstUnlockToday;

  // ── UI persistida ───────────────────────────────────────────────
  final String viewMode;
  final String firePosition;
  final String phraseStyle;
  final int preHachazoIntensity;
  final bool redemptionActive;

  // ── Apps y cuenta ───────────────────────────────────────────────
  /// Lista negra del usuario (bloqueo permanente).
  final Set<String> blacklist;

  /// Las 4 apps favoritas de la home.
  final List<String> favoritePackages;

  /// v5.6.0: pkg → nombre personalizado (su home, sus nombres).
  final Map<String, String> customLabels;

  final bool isLoggedIn;
  final bool isPremium;
  final String userName;

  // ── Vida, fuga y notario (v4.3.0 BLINDAJE) ──────────────────────
  final int lifeCleanDays;
  final bool fugaToday;
  final int fugaConsecutiveDays;
  final DateTime? fugaStateDay;
  final DateTime? lastEvaluatedDay;

  // ── Brasas (segunda vida de la racha) ───────────────────────────
  final int brasaCount;
  final DateTime? brasaWindowEnds;
  final int brasaGuardada;

  // ── Semana, liga y porqués (v4.5.0 EL JUEGO) ────────────────────
  final int weekCleanDays;
  final DateTime? weekStartDate;
  final DateTime? fireWeek;
  final int fireGainedThisWeek;
  final int leagueLevel;
  final Map<String, int> passReasonCounts;
  final DateTime? passReasonsWeek;
  final DateTime? streakCelebratedDay;
  final DateTime? leaderboardFrozenUntil;

  // ── Stats del día y ceremonias (v4.9.0 ASCENSIÓN) ───────────────
  final int fireGainedToday;
  final int wallsResistedToday;
  final int focusMinutesToday;
  final int focusBlocksToday;
  final int wallsResistedWeek;
  final DateTime? todayStatsDay;
  final int? guardCloseSeenMs;
  final int? weekReviewSeenMs;

  /// v5.15.0 «EL BUCLE»: último día de vigilia cuyo ENCENDIDO ya
  /// se vivió (el fuego amaneció y el usuario lo despertó).
  final int? encendidoSeenMs;

  /// Semana congelada para LA SEMANA EN EL FUEGO (null = aún ninguna).
  final Map<String, dynamic>? weekSnapshot;

  /// Semilla bruta de la llama (0 hasta el primer arranque).
  final int flameSeed;

  // ── La forja (v5.14.0 FORJA-V: martillo + pluma + brasas frías) ──
  /// Sal audituable del generador (0 = aún sin sortear; se sortea
  /// UNA vez en la primera tirada y vive para siempre).
  final int forgeSalt;

  /// Último día de vigilia en que el martillo golpeó (null = nunca).
  final DateTime? hammerDay;

  /// Plumas de Fénix en inventario (0..1 — «acumulable a una»).
  final int featherCount;

  /// Id del cosmético activo ('' = ninguno).
  final String forgeCosmetic;

  /// Caducidad del cosmético (null = ninguno).
  final DateTime? forgeCosmeticUntil;

  /// Brasas FRÍAS: la ventana venció pero la memoria queda para la
  /// PLUMA DE FÉNIX (revive la brasa caducada — Arsenal §6.1).
  final int brasaFrias;

  const FireSnapshot({
    this.intensity = 45,
    this.hardModeActive = false,
    this.streakDays = 0,
    this.lastStreakDay,
    this.lastUpdate,
    this.welcomeBonusDone = false,
    this.dailyAttempts = 0,
    this.dailyAttemptsDay,
    this.passesUsedToday = 0,
    this.treguaBancoMs = 30 * 60 * 1000, // v15.9.4: primera semana = 30 min
    this.treguaCicloMs = 0,
    this.treguaOn = false,
    this.passesDay,
    this.blockedAppsToday = const {},
    this.blockedAppsDay,
    this.passSecondsToday = 0,
    this.screenOffSince,
    this.screenOffAccumulated = Duration.zero,
    this.firstUnlockToday,
    this.viewMode = 'estoic',
    this.firePosition = 'top_right',
    this.phraseStyle = 'chinese_rocks',
    this.preHachazoIntensity = 0,
    this.redemptionActive = false,
    this.blacklist = const {},
    this.favoritePackages = const [],
    this.customLabels = const {},
    this.isLoggedIn = false,
    this.isPremium = false,
    this.userName = '',
    this.lifeCleanDays = 0,
    this.fugaToday = false,
    this.fugaConsecutiveDays = 0,
    this.fugaStateDay,
    this.lastEvaluatedDay,
    this.brasaCount = 0,
    this.brasaWindowEnds,
    this.brasaGuardada = 0,
    this.weekCleanDays = 0,
    this.weekStartDate,
    this.fireWeek,
    this.fireGainedThisWeek = 0,
    this.leagueLevel = 0,
    this.passReasonCounts = const {},
    this.passReasonsWeek,
    this.streakCelebratedDay,
    this.leaderboardFrozenUntil,
    this.fireGainedToday = 0,
    this.wallsResistedToday = 0,
    this.focusMinutesToday = 0,
    this.focusBlocksToday = 0,
    this.wallsResistedWeek = 0,
    this.todayStatsDay,
    this.guardCloseSeenMs,
    this.weekReviewSeenMs,
    this.encendidoSeenMs,
    this.weekSnapshot,
    this.flameSeed = 0,
    this.forgeSalt = 0,
    this.hammerDay,
    this.featherCount = 0,
    this.forgeCosmetic = '',
    this.forgeCosmeticUntil,
    this.brasaFrias = 0,
  });
}

/// La bóveda: catálogo de claves + códec de lectura/escritura.
///
/// NINGUNA clave de FireService se lee o escribe fuera de aquí
/// (verificado: grep de 'fuego_' tras v5.9.0 — FireService queda a
/// cero llamadas directas a SharedPreferences). Las claves de otros
/// servicios (testigo, tribu, rangos, anti-time-travel) siguen
/// viviendo en sus dueños — la bóveda solo custodia lo de FireService
/// más los tres destinos de limpieza que FireService necesitaba
/// tocar en modo DEV.
class FireVault {
  // ══ CATÁLOGO DE CLAVES ══════════════════════════════════════════
  // Núcleo del fuego.
  static const String kFireKey = 'fuego_intensidad';
  static const String kLastUpdateKey = 'fuego_ultima_actualizacion';
  static const String kHardModeKey = 'fuego_modo_dificil';
  static const String kStreakKey = 'fuego_racha_dias';
  static const String kStreakLastDayKey = 'fuego_racha_ultimo_dia';

  // Contadores del día (sellados con su día).
  static const String kDailyAttemptsKey = 'fuego_intentos_hoy';
  static const String kDailyAttemptsDayKey = 'fuego_intentos_dia';
  static const String kPassesUsedKey = 'fuego_pases_usados';
  static const String kPassesDayKey = 'fuego_pases_dia';

  // Energía pasiva / pantalla apagada.
  static const String kLeaderboardFrozenUntilKey =
      'fuego_leaderboard_congelado';
  static const String kScreenOffSinceKey = 'fuego_pantalla_apagada_desde';
  static const String kScreenOffAccumKey = 'fuego_pantalla_apagada_acum';

  // UI persistida.
  static const String kViewModeKey = 'fuego_view_mode';
  static const String kFirePositionKey = 'fuego_posicion';
  // v0.9.6: 'spartan' = ultra-gorda w900 | 'chinese_rocks' = real.
  static const String kPhraseStyleKey = 'fuego_phrase_style';
  static const String kPreHachazoKey = 'fuego_pre_hachazo';
  static const String kRedemptionActiveKey = 'fuego_redencion_activa';
  static const String kFirstUnlockKey = 'fuego_primer_desbloqueo';

  // Apps y cuenta.
  static const String kBlacklistKey = 'fuego_lista_negra';
  static const String kFavoritesKey = 'fuego_favoritas';
  static const String kCustomLabelsKey = 'fuego_nombres_personalizados';
  static const String kIsLoggedInKey = 'fuego_is_logged_in';
  static const String kIsPremiumKey = 'fuego_is_premium';
  static const String kUserNameKey = 'fuego_user_name';

  // v2.9.26-DDP: bandera del Bautismo (+5 una vez en la vida).
  static const String kWelcomeBonusDoneKey = 'fuego_bienvenida_hecha';

  // v1.9.0: apps hacheadas hoy (hasta las 04:00).
  static const String kBlockedAppsTodayKey = 'fuego_blocked_apps_today';
  static const String kBlockedAppsDayKey = 'fuego_blocked_apps_day';

  // v4.3.0 (FASE BLINDAJE): vida, fuga, notario.
  static const String kLifeCleanDaysKey = 'fuego_vida_dias_limpios';
  static const String kFugaTodayKey = 'fuego_fuga_hoy';
  static const String kFugaConsecutiveKey = 'fuego_fuga_consecutivos';
  static const String kFugaStateDayKey = 'fuego_fuga_dia_estado';
  static const String kPassSecondsTodayKey = 'fuego_pase_segundos_hoy';
  static const String kLastEvaluatedDayKey = 'fuego_ultimo_dia_evaluado';

  // v4.5.0 (S3 EL JUEGO): brasas, semana, porqué, liga.
  static const String kBrasaCountKey = 'fuego_brasas_vivas';
  static const String kBrasaWindowEndsKey = 'fuego_brasas_ventana_fin';
  static const String kBrasaGuardadaKey = 'fuego_brasa_guardada';
  static const String kWeekCleanDaysKey = 'fuego_semana_dias_limpios';
  static const String kWeekStartDateKey = 'fuego_semana_inicio';
  static const String kFireWeekKey = 'fuego_semana_actual';
  static const String kFireGainedWeekKey = 'fuego_ganado_semana';
  static const String kLeagueLevelKey = 'fuego_liga_nivel';
  static const String kPassReasonsKey = 'fuego_porque_pases';
  static const String kPassReasonsWeekKey = 'fuego_porque_semana';
  static const String kStreakCelebratedDayKey = 'fuego_racha_celebrada_dia';

  // v4.9.0 «LA ASCENSIÓN»: ceremonias y stats del día.
  // v5.3.0 «EL MOTOR»: bloques de enfoque separados de los muros
  // (los dos suman al p_blocks_today del servidor, pero las
  // pantallas locales no mienten).
  static const String kFireGainedTodayKey = 'fuego_ganado_hoy';
  static const String kWallsResistedTodayKey = 'fuego_muros_hoy';
  static const String kFocusMinutesTodayKey = 'fuego_minutos_foco_hoy';
  static const String kFocusBlocksTodayKey = 'fuego_bloques_foco_hoy';
  static const String kTodayStatsDayKey = 'fuego_stats_dia';
  static const String kWallsResistedWeekKey = 'fuego_muros_semana';
  static const String kGuardCloseSeenKey = 'fuego_cierre_guardia_visto';
  // v5.15.0 «EL BUCLE»: EL ENCENDIDO matutino (rescoldo → llama).
  static const String kEncendidoSeenKey = 'fuego_encendido_visto';
  static const String kWeekReviewSeenKey = 'fuego_semana_review_vista';
  static const String kWeekSnapshotKey = 'fuego_semana_snapshot';
  static const String kFlameSeedKey = 'fuego_semilla_llama';

  // v5.14.0 «FORJA-V»: el martillo, la pluma y las brasas frías.
  static const String kForgeSaltKey = 'fuego_forja_sal';
  static const String kHammerDayKey = 'fuego_martillo_dia';
  static const String kFeatherCountKey = 'fuego_plumas_fenix';
  static const String kForgeCosmeticKey = 'fuego_forja_cosmetico';
  static const String kForgeCosmeticUntilKey = 'fuego_forja_cosmetico_fin';
  static const String kBrasaFriasKey = 'fuego_brasas_frias';

  // Pase en curso (el timer muere con el proceso; esto no).
  static const String kPassEndKey = 'fuego_pase_fin';

  // Claves AJENAS que FireService limpia en modo DEV:
  // fraude temporal → dueño: AntiTimeTravelService.
  static const String kFraudActiveKey = 'fuego_fraude_temporal_active';
  static const String kFraudUnfreezeKey = 'fuego_fraude_unfreeze_at';
  // Estado nativo del pase/peaje → dueño: Kotlin (AudioFadeService).
  static const String kPeajeActiveKey = 'fuego_peaje_activo';
  static const String kBlockedUrlsKey = 'fuego_blocked_urls';
  static const String kPunishedUrlsKey = 'fuego_url_castigadas';

  // ══ LECTURA ═════════════════════════════════════════════════════

  /// Lee TODO el estado persistido. Devuelve defaults puros si el
  /// disco está virgen (primera instalación). Los valores del día
  /// viajan con su sello: la decisión de «¿sigue vivo hoy?» la toma
  /// FireService contra _today() (04:00), nunca la bóveda.
  static Future<FireSnapshot> load() async {
    final prefs = await SharedPreferences.getInstance();

    Set<String> blocked = const {};
    final blockedJson = prefs.getString(kBlockedAppsTodayKey);
    if (blockedJson != null && blockedJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(blockedJson);
        if (decoded is List) {
          blocked = decoded.whereType<String>().toSet();
        }
      } catch (_) {
        blocked = const {};
      }
    }

    var passReasons = const <String, int>{};
    final rawReasons = prefs.getString(kPassReasonsKey);
    if (rawReasons != null && rawReasons.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawReasons);
        if (decoded is Map<String, dynamic>) {
          passReasons =
              decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
        }
      } catch (_) {}
    }

    Map<String, dynamic>? weekSnapshot;
    final snapRaw = prefs.getString(kWeekSnapshotKey);
    if (snapRaw != null && snapRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(snapRaw);
        if (decoded is Map<String, dynamic>) weekSnapshot = decoded;
      } catch (_) {}
    }

    // v5.6.0: ['pkg|label', ...] → {pkg: label}.
    final customRaw = prefs.getStringList(kCustomLabelsKey) ?? [];
    final customLabels = <String, String>{
      for (final pair in customRaw)
        if (pair.contains('|'))
          pair.substring(0, pair.indexOf('|')):
              pair.substring(pair.indexOf('|') + 1),
    };

    final blacklistJson = prefs.getStringList(kBlacklistKey);

    return FireSnapshot(
      intensity: prefs.getInt(kFireKey) ?? 45,
      hardModeActive: prefs.getBool(kHardModeKey) ?? false,
      streakDays: prefs.getInt(kStreakKey) ?? 0,
      lastStreakDay: _date(prefs.getInt(kStreakLastDayKey)),
      lastUpdate: _date(prefs.getInt(kLastUpdateKey)),
      welcomeBonusDone: prefs.getBool(kWelcomeBonusDoneKey) ?? false,
      dailyAttempts: prefs.getInt(kDailyAttemptsKey) ?? 0,
      dailyAttemptsDay: _date(prefs.getInt(kDailyAttemptsDayKey)),
      passesUsedToday: prefs.getInt(kPassesUsedKey) ?? 0,
      treguaBancoMs: prefs.getInt('fuego.tregua.banco') ?? 3600000,
      treguaCicloMs: prefs.getInt('fuego.tregua.ciclo') ?? 0,
      treguaOn: prefs.getBool('fuego.tregua.on') ?? false,
      passesDay: _date(prefs.getInt(kPassesDayKey)),
      blockedAppsToday: blocked,
      blockedAppsDay: _date(prefs.getInt(kBlockedAppsDayKey)),
      passSecondsToday: prefs.getInt(kPassSecondsTodayKey) ?? 0,
      screenOffSince: _date(prefs.getInt(kScreenOffSinceKey)),
      screenOffAccumulated: Duration(
          milliseconds: prefs.getInt(kScreenOffAccumKey) ?? 0),
      firstUnlockToday: _date(prefs.getInt(kFirstUnlockKey)),
      viewMode: prefs.getString(kViewModeKey) ?? 'estoic',
      firePosition: prefs.getString(kFirePositionKey) ?? 'top_right',
      phraseStyle: prefs.getString(kPhraseStyleKey) ?? 'chinese_rocks',
      preHachazoIntensity: prefs.getInt(kPreHachazoKey) ?? 0,
      redemptionActive: prefs.getBool(kRedemptionActiveKey) ?? false,
      blacklist:
          blacklistJson != null ? Set<String>.from(blacklistJson) : const {},
      favoritePackages:
          prefs.getStringList(kFavoritesKey) ?? const <String>[],
      customLabels: customLabels,
      isLoggedIn: prefs.getBool(kIsLoggedInKey) ?? false,
      isPremium: prefs.getBool(kIsPremiumKey) ?? false,
      userName: prefs.getString(kUserNameKey) ?? '',
      lifeCleanDays: prefs.getInt(kLifeCleanDaysKey) ?? 0,
      fugaToday: prefs.getBool(kFugaTodayKey) ?? false,
      fugaConsecutiveDays: prefs.getInt(kFugaConsecutiveKey) ?? 0,
      fugaStateDay: _date(prefs.getInt(kFugaStateDayKey)),
      lastEvaluatedDay: _date(prefs.getInt(kLastEvaluatedDayKey)),
      brasaCount: prefs.getInt(kBrasaCountKey) ?? 0,
      brasaWindowEnds: _date(prefs.getInt(kBrasaWindowEndsKey)),
      brasaGuardada: prefs.getInt(kBrasaGuardadaKey) ?? 0,
      weekCleanDays: prefs.getInt(kWeekCleanDaysKey) ?? 0,
      weekStartDate: _date(prefs.getInt(kWeekStartDateKey)),
      fireWeek: _date(prefs.getInt(kFireWeekKey)),
      fireGainedThisWeek: prefs.getInt(kFireGainedWeekKey) ?? 0,
      leagueLevel: prefs.getInt(kLeagueLevelKey) ?? 0,
      passReasonCounts: passReasons,
      passReasonsWeek: _date(prefs.getInt(kPassReasonsWeekKey)),
      streakCelebratedDay: _date(prefs.getInt(kStreakCelebratedDayKey)),
      leaderboardFrozenUntil:
          _date(prefs.getInt(kLeaderboardFrozenUntilKey)),
      fireGainedToday: prefs.getInt(kFireGainedTodayKey) ?? 0,
      wallsResistedToday: prefs.getInt(kWallsResistedTodayKey) ?? 0,
      focusMinutesToday: prefs.getInt(kFocusMinutesTodayKey) ?? 0,
      focusBlocksToday: prefs.getInt(kFocusBlocksTodayKey) ?? 0,
      wallsResistedWeek: prefs.getInt(kWallsResistedWeekKey) ?? 0,
      todayStatsDay: _date(prefs.getInt(kTodayStatsDayKey)),
      guardCloseSeenMs: prefs.getInt(kGuardCloseSeenKey),
      weekReviewSeenMs: prefs.getInt(kWeekReviewSeenKey),
      encendidoSeenMs: prefs.getInt(kEncendidoSeenKey),
      weekSnapshot: weekSnapshot,
      flameSeed: prefs.getInt(kFlameSeedKey) ?? 0,
      forgeSalt: prefs.getInt(kForgeSaltKey) ?? 0,
      hammerDay: _date(prefs.getInt(kHammerDayKey)),
      featherCount: prefs.getInt(kFeatherCountKey) ?? 0,
      forgeCosmetic: prefs.getString(kForgeCosmeticKey) ?? '',
      forgeCosmeticUntil: _date(prefs.getInt(kForgeCosmeticUntilKey)),
      brasaFrias: prefs.getInt(kBrasaFriasKey) ?? 0,
    );
  }

  // ══ ESCRITURA ═══════════════════════════════════════════════════

  /// Escribe TODO el estado. [now] es inyectable para tests; en
  /// producción es DateTime.now(). Los quirks históricos están
  /// PRESERVADOS y marcados — ver cabecera de la clase.
  static Future<void> save(FireSnapshot s, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;

    await prefs.setInt(kFireKey, s.intensity);
    await prefs.setBool(kHardModeKey, s.hardModeActive);
    await prefs.setInt(kStreakKey, s.streakDays);
    // QUIRK v1.2.0: si nunca hubo día de racha, se sella «ahora».
    await prefs.setInt(kStreakLastDayKey,
        s.lastStreakDay?.millisecondsSinceEpoch ?? nowMs);
    await prefs.setInt(
        kLastUpdateKey, s.lastUpdate?.millisecondsSinceEpoch ?? nowMs);

    // QUIRK Bug #3: «ahora» si el día es null (evento nativo llegó
    // antes de que _load() asignara los campos).
    await prefs.setInt(kDailyAttemptsKey, s.dailyAttempts);
    await prefs.setInt(kDailyAttemptsDayKey,
        s.dailyAttemptsDay?.millisecondsSinceEpoch ?? nowMs);
    await prefs.setInt(kPassesUsedKey, s.passesUsedToday);
    // v15.9.2 · LA TREGUA: el banco/ciclo/estado viajan con el resto.
    await prefs.setInt('fuego.tregua.banco', s.treguaBancoMs);
    await prefs.setInt('fuego.tregua.ciclo', s.treguaCicloMs);
    await prefs.setBool('fuego.tregua.on', s.treguaOn);
    await prefs.setInt(
        kPassesDayKey, s.passesDay?.millisecondsSinceEpoch ?? nowMs);

    // v6.3.0 (AUDITORÍA VITAL): patrón remove-si-null — igual que
    // brasaWindowEnds. Antes, una clave escrita una vez JAMÁS se
    // borraba: el perdón del Pacto de Redención (que anula el
    // freeze) y el devUnfreeze morían al reiniciar el proceso,
    // porque el valor viejo volvía a leerse del disco → el
    // leaderboard quedaba congelado hasta 24 h por un castigo ya
    // pagado. Lo ganado (el perdón) no se puede perder.
    if (s.leaderboardFrozenUntil != null) {
      await prefs.setInt(kLeaderboardFrozenUntilKey,
          s.leaderboardFrozenUntil!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(kLeaderboardFrozenUntilKey);
    }

    // v6.3.0 (AUDITORÍA VITAL): mismo patrón — si el timestamp de
    // pantalla apagada quedaba estancado en disco y el proceso
    // renacía con la pantalla encendida, el siguiente user_present
    // cobraba ciclos de 2 h FANTASMA (+2 fuego cada 2 h que el
    // usuario no durmió). Inflación silenciosa de economía.
    if (s.screenOffSince != null) {
      await prefs.setInt(
          kScreenOffSinceKey, s.screenOffSince!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(kScreenOffSinceKey);
    }
    await prefs.setInt(
        kScreenOffAccumKey, s.screenOffAccumulated.inMilliseconds);

    await prefs.setString(kViewModeKey, s.viewMode);
    await prefs.setString(kFirePositionKey, s.firePosition);
    await prefs.setString(kPhraseStyleKey, s.phraseStyle);
    await prefs.setInt(kPreHachazoKey, s.preHachazoIntensity);
    await prefs.setBool(kRedemptionActiveKey, s.redemptionActive);
    if (s.firstUnlockToday != null) {
      await prefs.setInt(
          kFirstUnlockKey, s.firstUnlockToday!.millisecondsSinceEpoch);
    } else {
      // v6.3.0: coherencia con el patrón remove-si-null.
      await prefs.remove(kFirstUnlockKey);
    }
    await prefs.setStringList(kBlacklistKey, s.blacklist.toList());
    await prefs.setStringList(kFavoritesKey, s.favoritePackages);
    // v5.6.0: {pkg: label} → ['pkg|label', ...].
    await prefs.setStringList(kCustomLabelsKey,
        [for (final e in s.customLabels.entries) '${e.key}|${e.value}']);
    await prefs.setBool(kIsLoggedInKey, s.isLoggedIn);
    await prefs.setBool(kIsPremiumKey, s.isPremium);
    await prefs.setString(kUserNameKey, s.userName);
    await prefs.setString(
        kBlockedAppsTodayKey, jsonEncode(s.blockedAppsToday.toList()));
    // QUIRK v1.9.0 BUG 1: el sello de las apps hacheadas usa el MISMO
    // valor que el sello de intentos (linaje histórico preservado).
    await prefs.setInt(kBlockedAppsDayKey,
        s.dailyAttemptsDay?.millisecondsSinceEpoch ?? nowMs);
    await prefs.setInt(kLifeCleanDaysKey, s.lifeCleanDays);
    await prefs.setBool(kFugaTodayKey, s.fugaToday);
    await prefs.setInt(kFugaConsecutiveKey, s.fugaConsecutiveDays);
    await prefs.setInt(kFugaStateDayKey,
        s.fugaStateDay?.millisecondsSinceEpoch ?? nowMs);
    await prefs.setInt(kPassSecondsTodayKey, s.passSecondsToday);
    if (s.lastEvaluatedDay != null) {
      await prefs.setInt(
          kLastEvaluatedDayKey, s.lastEvaluatedDay!.millisecondsSinceEpoch);
    }
    await prefs.setInt(kBrasaCountKey, s.brasaCount);
    if (s.brasaWindowEnds != null) {
      await prefs.setInt(
          kBrasaWindowEndsKey, s.brasaWindowEnds!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(kBrasaWindowEndsKey);
    }
    await prefs.setInt(kBrasaGuardadaKey, s.brasaGuardada);
    await prefs.setInt(kWeekCleanDaysKey, s.weekCleanDays);
    if (s.weekStartDate != null) {
      await prefs.setInt(
          kWeekStartDateKey, s.weekStartDate!.millisecondsSinceEpoch);
    }
    if (s.fireWeek != null) {
      await prefs.setInt(kFireWeekKey, s.fireWeek!.millisecondsSinceEpoch);
    }
    await prefs.setInt(kFireGainedWeekKey, s.fireGainedThisWeek);
    await prefs.setInt(kLeagueLevelKey, s.leagueLevel);
    await prefs.setString(kPassReasonsKey, jsonEncode(s.passReasonCounts));
    if (s.passReasonsWeek != null) {
      await prefs.setInt(
          kPassReasonsWeekKey, s.passReasonsWeek!.millisecondsSinceEpoch);
    }
    if (s.streakCelebratedDay != null) {
      await prefs.setInt(kStreakCelebratedDayKey,
          s.streakCelebratedDay!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(kStreakCelebratedDayKey);
    }
    await prefs.setInt(kFireGainedTodayKey, s.fireGainedToday);
    await prefs.setInt(kWallsResistedTodayKey, s.wallsResistedToday);
    await prefs.setInt(kFocusMinutesTodayKey, s.focusMinutesToday);
    await prefs.setInt(kFocusBlocksTodayKey, s.focusBlocksToday);
    await prefs.setInt(kWallsResistedWeekKey, s.wallsResistedWeek);
    if (s.todayStatsDay != null) {
      await prefs.setInt(
          kTodayStatsDayKey, s.todayStatsDay!.millisecondsSinceEpoch);
    }
    // QUIRK: la semilla 0 (pre-primer-arranque) no se persiste.
    if (s.flameSeed != 0) {
      await prefs.setInt(kFlameSeedKey, s.flameSeed);
    }

    // v5.14.0 «FORJA-V»: el martillo, la pluma y las brasas frías.
    // QUIRK (hermano del de la semilla): la sal 0 (aún sin sortear)
    // no se persiste — es la señal de «primera tirada pendiente».
    if (s.forgeSalt != 0) {
      await prefs.setInt(kForgeSaltKey, s.forgeSalt);
    }
    if (s.hammerDay != null) {
      await prefs.setInt(
          kHammerDayKey, s.hammerDay!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(kHammerDayKey);
    }
    await prefs.setInt(kFeatherCountKey, s.featherCount);
    if (s.forgeCosmetic.isNotEmpty) {
      await prefs.setString(kForgeCosmeticKey, s.forgeCosmetic);
    } else {
      await prefs.remove(kForgeCosmeticKey);
    }
    if (s.forgeCosmeticUntil != null) {
      await prefs.setInt(kForgeCosmeticUntilKey,
          s.forgeCosmeticUntil!.millisecondsSinceEpoch);
    } else {
      await prefs.remove(kForgeCosmeticUntilKey);
    }
    await prefs.setInt(kBrasaFriasKey, s.brasaFrias);
  }

  // ══ PASE EN CURSO (superviviente del proceso) ═══════════════════

  /// Fin del pase activo, o null si no hay pase persistido.
  static Future<DateTime?> loadPassEnd() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(kPassEndKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static Future<void> savePassEnd(DateTime end) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kPassEndKey, end.millisecondsSinceEpoch);
  }

  static Future<void> clearPassEnd() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kPassEndKey);
  }

  // ══ CEREMONIAS (escrituras puntuales v4.9.0) ════════════════════

  /// La noche vio su Cierre de Guardia.
  static Future<void> markGuardCloseSeen(int millisecondsSinceEpoch) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kGuardCloseSeenKey, millisecondsSinceEpoch);
  }

  /// v5.15.0 «EL BUCLE»: la mañana vio su ENCENDIDO (el usuario
  /// tocó su rescoldo y el fuego despertó). Mismo patrón de
  /// escritura puntual que el cierre de guardia.
  static Future<void> markEncendidoSeen(int millisecondsSinceEpoch) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kEncendidoSeenKey, millisecondsSinceEpoch);
  }

  /// La review de LA SEMANA EN EL FUEGO ya se vio.
  static Future<void> markWeekReviewSeen(int millisecondsSinceEpoch) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kWeekReviewSeenKey, millisecondsSinceEpoch);
  }

  /// Congela el snapshot de la semana cerrada (JSON ya codificado
  /// por FireService — el formato es negocio suyo).
  static Future<void> saveWeekSnapshot(String encodedJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kWeekSnapshotKey, encodedJson);
  }

  // ══ BAUTISMO (v2.9.26-DDP) ═════════════════════════════════════

  /// ¿Ya se otorgó el +5 de bienvenida?
  static Future<bool> hasWelcomeBonus() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(kWelcomeBonusDoneKey) == true;
  }

  /// El Bautismo se otorgó — UNA vez en la vida, cero farmeo.
  static Future<void> saveWelcomeBonusDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kWelcomeBonusDoneKey, true);
  }

  // ══ LIMPIEZAS DE MODO DEV ═══════════════════════════════════════

  /// devUnfreezeLeaderboard(): apaga el fraude temporal y su
  /// descongelación programada (claves de AntiTimeTravelService).
  static Future<void> clearFraudFlags() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kFraudActiveKey, false);
    await prefs.remove(kFraudUnfreezeKey);
  }

  /// devResetPasses(): limpia el estado de pase/peaje que vive en
  /// SharedPreferences (lo lee el nativo Kotlin).
  static Future<void> clearNativePassState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kPassEndKey);
    await prefs.remove(kPeajeActiveKey);
    await prefs.remove(kBlockedUrlsKey);
    await prefs.remove(kPunishedUrlsKey);
  }

  // ══ PRIVADO ═════════════════════════════════════════════════════

  static DateTime? _date(int? millisecondsSinceEpoch) =>
      millisecondsSinceEpoch == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millisecondsSinceEpoch);
}
