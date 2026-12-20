// lib/services/fire_service.dart
// ─────────────────────────────────
// EL FUEGO — Motor conductual completo.
//
// SISTEMAS IMPLEMENTADOS:
//
// 1. FUEGO BASE (esfuerzo real):
//    • Batalla de fricción ganada        → +4 (×1.5 en Modo Difícil)
//    • Bloque de enfoque profundo        → +2/10min (×1.5 MD)
//    • Racha diaria mantenida            → +5 (×1.5 MD)
//
// 2. RECOMPENSA POR ABSTINENCIA (Fuego Pasivo):
//    • Por cada 2h consecutivas de pantalla apagada (fuera de horario sueño)
//      → +2 fuego automático.
//    • Se acumula por ciclos completos de 2h. Si el usuario desbloquea antes
//      de cumplir el ciclo, ese tiempo parcial se descarta.
//
// 3. PASES MINDFUL (3 al día, con impuesto de exposición):
//    • 2 min  → −2 fuego
//    • 5 min  → −5 fuego
//    • 10 min → −12 fuego
//    • 15 min → −20 fuego
//    • Al expirar el tiempo → app se cierra, regresa al escritorio, MANTIENE racha.
//    • Máximo 3 pases diarios. Agotados → siguiente intento = Peaje del Cuarto Intento.
//
// 4. PEAJE DEL CUARTO INTENTO:
//    • Al 4º intento de abrir app restringida en el día → fricción
//      obligatoria de 45s con animación de respiración asistida.
//    • Auto −10 fuego al entrar. 1 minuto estricto de uso.
//    • v4.3.0 (FASE BLINDAJE) — al expirar, DOS caminos:
//      - SALIR YA (gratis, honorable): sin daño, racha intacta.
//      - 30s MÁS (−5 fuego): mini-puerta de 30s de RESPIRACIÓN antes
//        de reabrir. Al acabar: −10% fuego, racha INTACTA.
//    • LA RACHA NUNCA MUERE EN EL PEAJE (canon v3.1). Solo la FUGA
//      (uso de enemiga fuera de puertas, detectada por el NOTARIO
//      vía UsageStats) la mata — y solo DOS DÍAS SEGUIDOS:
//      día 1 = aviso «racha en riesgo», día 2 = muere al cierre.
//    • CONTADOR DE VIDA (días limpios totales): NUNCA se borra.
//
// 5. MODO MONJE:
//    • Cuando el temporizador de enfoque profundo está activo, bloquea
//      completamente el acceso a pases y al peaje.
//
// 6. TESTIGO + NOTARIO (v4.3.0 FASE BLINDAJE):
//    • TESTIGO = AccessibilityService (el Escudo). Sin él: racha
//      CONGELADA (no muere), 0 fuego pasivo, y FUERA de la liga
//      (witness_ok = false en Supabase — «el que apaga el árbitro,
//      no juega el partido»).
//    • NOTARIO = UsageStats diarios. fuga = enemiga_total − pases > 60s.
//      Auditoría cada 3h + cierre final del día (sobrevive a que nos
//      maten el proceso: los agregados duran semanas).
//
// 7. BRASAS — RACHA 2.0 (v4.5.0 S3 EL JUEGO, decisión D5):
//    • La racha rota NO vuelve a 0: deja BRASAS = 25 % (redondeo
//      hacia arriba) con ventana de 48 h para reencender.
//      40 días → 10 brasas. La misericordia tiene fecha.
//    • Reencendido: bloque de enfoque de 10 min (ritual) O el día
//      limpio siguiente recoge las brasas solo → la racha renace
//      desde las brasas, no desde 0.
//    • BRASA GUARDADA: una semana perfecta (lun-dom limpios y
//      testificados) suma 1 reserva (máx 1) que se consume sola el
//      día que la racha se rompe → la racha SOBREVIVE (freeze).
//    • Ceremonia del +5: el día que la racha amanece viva se celebra
//      en la home («DÍA 12. Tu fuego aguantó la noche. +5»).
//
// 8. LIGAS SEMANALES (D6): la métrica de la liga es el FUEGO GANADO
//    en la semana (delta, no nivel). Piscinas de 30. Ascienden 7,
//    descienden 7. Lunes de folio en blanco. Ligas: BRASA → LLAMA
//    → HOGUERA → INCENDIO → SOL.
//
// 9. TRIBU (D7): 2-6 amigos, fuego compartido y «echar leña»:
//    +1 fuego a un amigo, 1 por amigo y día. Se da, no se compara.
//
// 10. EL PORQUÉ (D3): al pedir un pase, etiqueta opcional de un toque
//     («¿Qué te trajo aquí?»). El patrón semanal enseña el disparador.
//
// Lugar: lib/services/fire_service.dart

import 'dart:math' as math;
import '../casa/amanecer.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, AppLifecycleState;
import 'package:flutter/painting.dart' show Color;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio_fade_service.dart';
import 'anti_time_travel_service.dart';
import 'witness_service.dart';
import 'espejo_service.dart';
import 'notario_service.dart';
import 'supabase_service.dart';
import 'rpe_service.dart';
import 'entitlement_service.dart';
import 'rank_service.dart';
// v5.8.0 «LA FORJA»: módulos puros extraídos de este dios de 3.000
// líneas (estrangulamiento por módulos — veredicto de la auditoría).
// El calendario y la economía ya viven en su sitio; esto es solo
// la fachada que delega.
import 'fire_calendar.dart';
import 'fire_economy.dart';
// v5.11.0 «EL CATÁLOGO»: la política de apps (defaults, fallback,
// fusión de fuentes, validez y orden del drawer) vive en el catálogo.
import 'app_catalog.dart';
// v5.12.0 «LA LIGA»: los tiers, la piscina, la semana perfecta, los
// porqués y el snapshot semanal viven en el módulo de liga.
import 'fire_league.dart';
import 'day_frame.dart';
// v5.9.0 «LA BÓVEDA»: TODO el disco de FireService vive ahora en la
// bóveda — este archivo ya no habla crudo con SharedPreferences.
import 'fire_vault.dart';
import 'fire_forge.dart';
import '../casa/casa_prefs_visuales.dart';

// Solo importar device_apps en plataformas móviles (no web).
// En web, el mock se carga manualmente.
import 'package:device_apps/device_apps.dart' show DeviceApps, Application;
import '../models/app_model.dart';
import '../theme/fuego_tokens.dart';

class FireService extends ChangeNotifier {
  // v2.9.12: dev mode global — se activa con 7 toques en versión de Ajustes.
  static bool devModeEnabled = false;

  // v2.9.21: flag de prórroga de sangre (sincronizado con Kotlin).
  bool bloodExtensionUsed = false;

  // ─── Constantes base ──────────────────────────────────────────────────
  static const double _hardModeMultiplier = FireEconomy.hardModeMultiplier;
  static const int _frictionBaseReward = FireEconomy.frictionBaseReward;
  static const int _focusBaseRewardPer10Min =
      FireEconomy.focusBaseRewardPer10Min;
  static const int _streakBaseBonus = FireEconomy.streakBaseBonus;
  static const int _streakBreakPenalty = FireEconomy.streakBreakPenalty;
  static const int _cedePenalty = FireEconomy.cedePenalty;

  // ─── Constantes premium ──────────────────────────────────────────────
  static const int volcanicOrangeThreshold = 80;  // fuego ≥ 80 → naranja volcánico
  static const Color volcanicOrange = Color(0xFFE65100);  // #E65100
  static const Color ashColor = Color(0xFF4A4A4A);  // ceniza muerta

  // ─── Mutación por Consistencia (Adaptación Hedónica) ────────────────
  /// Umbrales de racha para los tiers de leyenda.
  static const int legendBlueStreakThreshold = 7;   // Fuego Azul de Leyenda
  static const int legendDivineStreakThreshold = 15; // Fuego Divino

  // Paleta Fuego Azul de Leyenda (streak 7-14, fuego ≥ 80).
  static const Color legendBlueCrown = Color(0xFF00E5FF);    // Azul Eléctrico
  static const Color legendBlueMid = Color(0xFF00B8D4);      // Cian
  static const Color legendBlueCore = Color(0xFFFFFFFF);    // Blanco Puro

  // Paleta Fuego Divino (streak ≥ 15, fuego ≥ 80).
  static const Color divineWhite = Color(0xFFF8F9FA);        // Blanco Incandescente
  static const Color divineGold = Color(0xFFFFD700);         // Oro Puro

  // ─── Destello Diario Aleatorio (Refuerzo Intermitente Variable) ──────
  /// 30% de probabilidad cuando streak ≥ 1. Color mutante exclusivo por día.
  /// Semilla dinámica: mezcla streakDays con el timestamp del primer
  /// desbloqueo matutino del usuario (no del reloj del sistema).
  static const double dailySparkleProbability = 0.30;
  static const List<Color> dailySparkleColors = [
    Color(0xFF00A86B),  // Verde Jade
    Color(0xFF9D00FF),  // Violeta de Alta Frecuencia
    Color(0xFFFF6EC7),  // Neón Ahumado
  ];

  /// Timestamp del primer desbloqueo del día (ACTION_USER_PRESENT).
  /// Se establece al primer desbloqueo y se resetea a medianoche.
  DateTime? _firstUnlockToday;

  // ─── Apps instaladas y Lista Negra ──────────────────────────────────
  /// Lista de apps instaladas (modelo AppItem).
  List<AppItem> _installedApps = [];
  /// v5.6.0 (TEXTURA TÁCTIL): ¿ya cargó la lista de apps instaladas?
  /// (evita falsos «hueco vacío» durante la carga del primer frame)
  bool _appsLoaded = false;
  /// Set de packageNames en la lista negra.
  Set<String> _blacklist = {};
  /// Lista de packageNames de las 4 apps favoritas.
  List<String> _favoritePackages = [];

  /// v5.6.0 (TEXTURA TÁCTIL): pkg → nombre personalizado en la home.
  Map<String, String> _customLabels = {};

  // ─── Estado de Login y Premium ──────────────────────────────────────
  /// True si el usuario ha iniciado sesión en la comunidad (gratuito).
  bool _isLoggedIn = false;
  /// True si el usuario es Premium (2€/mes → mutaciones visuales en leaderboard).
  bool _isPremium = false;
  /// Nombre estoico del usuario en la comunidad.
  String _userName = '';

  /// Establecer el timestamp del primer desbloqueo matutino.
  /// Llamar desde el BroadcastReceiver ACTION_USER_PRESENT.
  Future<void> onFirstUnlock() async {
    final today = _today();
    if (_firstUnlockToday == null ||
        !_isSameDay(_firstUnlockToday!, today)) {
      _firstUnlockToday = DateTime.now();
      // v4.3.0 (FASE BLINDAJE): rollover del TESTIGO primero (su
      // yesterdayWitnessed debe estar resuelto antes de evaluar).
      await WitnessService.checkNow();
      // v4.9.0 «LA ASCENSIÓN»: cargar la escalera de rangos y fijar la
      // semilla de la llama generativa (idempotentes).
      try {
        await RankService.instance.load();
      } catch (_) {}
      ensureFlameSeed();
      // v4.3.0: CIERRE del día anterior — una vez por día: auditoría
      // final del notario + regla de la fuga (2 días seguidos) +
      // contador de vida + congelación por día sin testigo.
      await _evaluateClosedDay(today);
      // v4.9.0: si el proceso murió anoche y renace hoy, las stats
      // diarias podrian ser del día viejo → reset honesto AQUÍ antes
      // de que la racha pague su +5.
      _ensureTodayStats();
      // v5.3.0 «EL MOTOR»: el rollover VIVO — pases, intentos y apps
      // hacheadas también ruedan a las 04:00 en un proceso que lleva
      // días vivo (hasta ahora solo reiniciaban con el proceso).
      _ensureDailyCounters();
      // S1-FIX1: nuevo día abierto = día de racha (+1, +5 fuego) — ahora
      // con reglas v3: solo avanza si el día anterior fue limpio y
      // testificado; si no, la racha se CONGELA (no muere).
      await onStreakMaintained();
      // v4.3.0: auditoría matinal del día nuevo (por si madrugó la fuga).
      await _runMidDayAudit();
      await _persist();
      // SYNC momento 3: una vez al día tras el primer desbloqueo
      // (ahora ya lleva la racha actualizada).
      await syncToCloud();
      notifyListeners();
    }
  }

  // ─── Constantes de Pases Mindful ─────────────────────────────────────
  static const int maxDailyPasses = FireEconomy.maxDailyPasses;
  static const Map<int, int> passCosts = FireEconomy.passCosts;

  // ─── Constantes del Peaje del Cuarto Intento ─────────────────────────
  static const int peajeTriggerAttempt =
      FireEconomy.peajeTriggerAttempt; // a partir del 4º intento
  static const int peajeFrictionSeconds =
      FireEconomy.peajeFrictionSeconds; // fricción de respiración
  static const int peajeUsageSeconds =
      FireEconomy.peajeUsageSeconds; // 1 min estricto
  static const int peajeInitialFireCost =
      FireEconomy.peajeInitialFireCost; // −10 al entrar
  static const int bloodExtensionBonusSeconds =
      FireEconomy.bloodExtensionBonusSeconds; // +30s
  // v4.3.0 (FASE BLINDAJE): precio de la prórroga −5 (antes −15).
  // Canon v3.1 r9: precio desproporcionado = castigo = bypass por AVE.
  // La fricción real de la puerta son los 30s de respiración, no el precio.
  static const int bloodExtensionFireCost =
      FireEconomy.bloodExtensionFireCost; // −5 fuego
  // v4.3.0: tipos de salida del peaje (canon: la racha NUNCA muere aquí).
  static const String peajeExitSalirYa = FireEconomy.peajeExitSalirYa;
  static const String peajeExitProrroga = FireEconomy.peajeExitProrroga;
  static const String peajeExitTimeout = FireEconomy.peajeExitTimeout;
  // v14.64 · EL PROGRAMA DE SANGRE.
  static const String peajeExitProrrogaSalvado =
      FireEconomy.peajeExitProrrogaSalvado;
  static const String peajeExitProrrogaPerdida =
      FireEconomy.peajeExitProrrogaPerdida;
  // v16.2.1 · F4.1 §1 — sin veredicto demostrable (sin castigo).
  static const String peajeExitProrrogaIndeterminada =
      FireEconomy.peajeExitProrrogaIndeterminada;
  static const int axeFirePenaltyPercent =
      FireEconomy.axeFirePenaltyPercent; // −50% fuego (pase legacy)
  static const int axeLeaderboardFreezeHours =
      FireEconomy.axeLeaderboardFreezeHours; // congelamiento (pase legacy)

  // ─── v4.5.0 (S3 EL JUEGO): brasas, ligas, tribu, porqué ───────────
  /// D5 — al romperse, la racha conserva el 25 % como brasas.
  static const double brasaKeepRatio = FireEconomy.brasaKeepRatio;
  /// D5 — ventana de reencendido: 48 h desde la rotura.
  static const Duration brasaWindow = FireEconomy.brasaWindow;
  /// D5 — ritual de reencendido: bloque de enfoque (minutos).
  static const int reencendidoFocusMinutes =
      FireEconomy.reencendidoFocusMinutes;
  /// D5 — brasa guardada: 1 semana perfecta = 1 reserva (máx 1).
  static const int maxBrasaGuardada = FireEconomy.maxBrasaGuardada;
  /// D5 — días limpios que hacen una semana perfecta (lun-dom).
  static const int perfectWeekDays = FireLeague.perfectWeekDays;
  /// D6 — nombres de las ligas (BRASA → SOL).
  static const List<String> leagueNames = FireLeague.leagueNames;
  /// D6 — piscina y plazas de ascenso/descenso.
  static const int leaguePoolSize = FireLeague.leaguePoolSize;
  static const int leaguePromotionSlots = FireLeague.leaguePromotionSlots;
  /// D7 — echar leña: +1 fuego al amigo, 1 por amigo y día.
  static const int lenaFireBonus = 1;
  /// D3 — etiquetas del porqué (el disparador del pase).
  static const List<String> passReasons = FireLeague.passReasons;

  // ─── Constantes de Abstinencia Pasiva ───────────────────────────────
  /// v14.52 · LA LEY DE LA HORA: +1 por hora sin desbloquear,
  /// cobrada AL ABRIR LA CASA con el vuelo de la brasa.
  static const int passiveRewardPerHour = FireEconomy.passiveRewardPerHour;
  static const int passiveRewardPer2Hours =
      FireEconomy.passiveRewardPer2Hours; // alias legado
  static const Duration passiveRewardCycle =
      FireEconomy.passiveRewardCycle;
  /// v14.52 · EL TOPE DEL MONJE (anti-farm de la casa).
  static const int monkDailyFireCap = FireEconomy.monkDailyFireCap;
  /// v14.52 · Tope diario de las batallas de fricción.
  static const int frictionDailyCap = FireEconomy.frictionDailyCap;
  // Ventana de sueño (no suma fuego pasivo): 23:00–07:00
  static const int sleepHourStart = FireCalendar.sleepHourStart;
  static const int sleepHourEnd = FireCalendar.sleepHourEnd;

  // ─── Claves de persistencia ──────────────────────────────────────────
  // v5.9.0 «LA BÓVEDA»: las 55 claves propias de FireService viven
  // ahora en FireVault (catálogo único, documentado, con sus quirks).
  // Este archivo ya no conoce NINGUNA clave — pide/escribe FireSnapshot.

  // ─── Estado base ──────────────────────────────────────────────────────
  // v2.9.26-DDP: el fuego NACE en 45 (punto medio — subir o bajar lo
  // decides tú desde el minuto uno). El Bautismo lo aviva hasta 50.
  int _intensity = 45;
  bool _hardModeActive = false;
  int _streakDays = 0;
  DateTime? _lastStreakDay;
  // v6.8.10 — flag en memoria del Bautismo (cargado de prefs en _load).
  // Evita el flicker 45→50: ANTES, landWelcomeBonus() hacía varios
  // await ANTES de tocar _intensity → entre el apagado del rodillo y
  // el notifyListeners() el Text estático enseñaba 45 un frame.
  // Ahora el flag se carga al init, y landWelcomeBonus() sube la
  // intensidad Y notifica SÍNCRONAMENTE (sin await) → relevo
  // invisible del rodillo al Text.
  bool _welcomeBonusDone = false;
  DateTime? _lastUpdate;
  // v1.6.0: sueño personal del usuario + horas recuperadas del móvil.
  String _dream = '';
  double _hoursSaved = 0.0;

  // ─── Estado conductual ────────────────────────────────────────────────
  int _dailyAttempts = 0;          // intentos de abrir app blacklist hoy
  DateTime? _dailyAttemptsDay;     // día del contador (para reset a medianoche)
  int _passesUsedToday = 0;

  // ─── v15.9.2 · LA TREGUA (orden e investigación del Director) ──────
  // v15.9.4 (auditoría de producto): 30 min de apps restringidas por
  // SEMANA, acumulables hasta 1 h. Racionada (encender/
  // apagar consume SOLO lo usado), acumulable hasta 2 h, NO quita
  // fuego ni toca la racha (reducción de daños, no recaída).
  int _treguaMsRestante = 0;      // banco de tregua (ms)
  int _treguaCicloMs = 0;         // inicio del ciclo actual
  bool _treguaActiva = false;     // el interruptor está ON
  int _treguaConsumidoCiclo = 0;  // ms gastados en este ciclo
  int _treguaEncendidaEnMs = 0;   // cuándo se encendió (ms epoch)

  /// Enciende/apaga la tregua. Al APAGAR se cobran los ms usados.
  void setTregua(bool on) {
    final t0 = _treguaEncendidaEnMs;
    if (on && treguaMsDisponible <= 0) return;
    if (on) {
      _treguaActiva = true;
      _treguaEncendidaEnMs = DateTime.now().millisecondsSinceEpoch;
    } else {
      if (_treguaActiva && t0 > 0) {
        final usado = DateTime.now().millisecondsSinceEpoch - t0;
        _treguaMsRestante =
            (_treguaMsRestante - usado).clamp(0, treguaTopeMs).toInt();
        _treguaConsumidoCiclo += usado;
      }
      _treguaActiva = false;
      _treguaEncendidaEnMs = 0;
    }
    _persist();
    notifyListeners();
    // El nativo abre las restringidas vía pase universal (grantPassAndOpen).
    try {
      const m = MethodChannel('com.fuego.launcher/audio');
      m.invokeMethod('setTregua', {'on': _treguaActiva});
    } catch (_) {}
  }

  /// Ms que lleva encendida en esta sesión (para el contador UI).
  int get treguaMsEnCurso => _treguaActiva && _treguaEncendidaEnMs > 0
      ? DateTime.now().millisecondsSinceEpoch - _treguaEncendidaEnMs
      : 0;

  /// v15.9.4 · Ajustes › Desarrollador: devuelve los pases gastados.
  Future<void> devReiniciarPases() async {
    _passesUsedToday = 0;
    _persist();
    notifyListeners();
  }

  // v15.9.4 · TREGUA v2 (auditoría de producto): 30 min por SEMANA,
  // acumulables hasta 1 h. La ventana de 2 h de la v15.9.2 era una
  // invitación al atracón (rompía la autoimagen de progreso y
  // provocaba abandono por culpa); el ciclo semanal da la válvula de
  // seguridad CON feedback loop semanal y mitad de superficie de
  // recaída. Mismo presupuesto anual, mejor hábito.
  static const int treguaCicloMs = 7 * 24 * 3600 * 1000;  // 1 semana
  static const int treguaRecargaMs = 30 * 60 * 1000;      // 30 min por ciclo
  static const int treguaTopeMs = 3600 * 1000;            // máx acumulable: 1 h

  /// Ms de tregua disponibles AHORA (con recarga de ciclo aplicada).
  int get treguaMsDisponible {
    final ahora = DateTime.now().millisecondsSinceEpoch;
    if (_treguaCicloMs <= 0) return 0;
    final ciclos = (ahora - _treguaCicloMs) ~/ treguaCicloMs;
    if (ciclos > 0) {
      // recarga: +1h por ciclo transcurrido, tope 2h de banco
      _treguaMsRestante = (treguaRecargaMs * ciclos + _treguaMsRestante)
          .clamp(0, treguaTopeMs).toInt();
      _treguaConsumidoCiclo = 0;
      _treguaCicloMs += ciclos * treguaCicloMs;
    }
    return _treguaMsRestante;
  }

  bool get treguaActiva => _treguaActiva && treguaMsDisponible > 0;
  DateTime? _passesDay;
  DateTime? _leaderboardFrozenUntil;
  bool _monkModeActive = false;

  // v2.8.2: apps restringidas compartidas con Flutter UI (drawer, home).
  // Antes el drawer tenía su propia lista hardcodeada que se desincronizaba
  // de los juegos detectados por GameDetector → los juegos caían al "App normal"
  // y se abrían sin pase, para que luego el Kotlin los bloqueara con overlay.
  Set<String> _restrictedAppsCache = <String>{};

  /// v2.8.2: getter público — apps restringidas completas (defaults + blacklist
  /// + juegos detectados). Usado por app_drawer y home para mostrar el pase.
  Set<String> get restrictedAppsCache => Set<String>.from(_restrictedAppsCache);

  // ─── Estilo visual ──────────────────────────────────────────────────
  /// 'estoic' (lineal monocromático) o 'alchemical' (partículas orgánicas).
  String _viewMode = 'estoic';

  /// Posición del fuego en la home: 'center' o 'top_right'.
  String _firePosition = 'top_right';

  /// v0.9.6: estilo tipográfico de la frase motivacional.
  /// v0.9.7: default cambiado a 'chinese_rocks' (Chinese Rocks es ahora la
  /// fuente real embebida en assets/fonts/ChineseRocks-Regular.otf).
  String _phraseStyle = 'chinese_rocks';

  // ─── Estado de abstinencia pasiva ─────────────────────────────────────
  DateTime? _screenOffSince;
  Duration _screenOffAccumulated = Duration.zero;

  // ── v14.52 · LA LEY DE LA HORA + EL TOPE DEL MONJE ──
  /// La hora del monje completada en la casa web, esperando su
  /// vuelo de brasa (mins, pago real tras el tope del día).
  RecordMonkHora? _monkHoraPendiente;
  /// Fuego ya pagado HOY por bloques de monje (tope +60).
  int _monkFireHoy = 0;
  DateTime? _monkFireDia;
  /// Fuego ya pagado HOY por batallas de fricción (tope +12).
  int _frictionFireHoy = 0;
  DateTime? _frictionFireDia;

  // ─── Pacto de Redención Estoica ──────────────────────────────────────
  /// Intensidad del fuego justo antes del hachazo. Sirve para restaurar
  /// el 20% si el usuario completa el Bloque de Acero de redención.
  int _preHachazoIntensity = 0;

  /// Getter público (Bug #5 fix) para que RedemptionScreen pueda mostrar
  /// el fuego real previo al hachazo en lugar del actual (que ya es 0).
  int get preHachazoIntensity => _preHachazoIntensity;

  /// True si el usuario está en una sesión de redención (no una sesión normal).
  bool _redemptionActive = false;

  // v1.9.0 BUG 1: apps hacheadas hoy. Una vez que el peaje expira (hachazo),
  // el packageName se añade a este set y no se puede volver a abrir hasta el
  // reseteo diario de las 04:00 AM. Previene "cuartos pases infinitos".
  Set<String> _blockedAppsToday = {};

  // ─── v4.3.0 (FASE BLINDAJE): TESTIGO + NOTARIO + VIDA ─────────────
  /// CONTADOR DE VIDA: días limpios totales desde el día 1. NUNCA se
  /// resetea (ni con fuga, ni con muerte de racha). Es la historia del
  /// usuario, no su racha. Veterano que vuelve = vida intacta,
  /// empezando racha 1.
  int _lifeCleanDays = 0;

  /// ¿El día de hoy ya fue declarado día de FUGA por el notario?
  bool _fugaToday = false;

  /// Días de fuga CONSECUTIVOS (la racha muere al llegar a 2 al cierre).
  int _fugaConsecutiveDays = 0;

  /// Día de vigilia al que pertenece el estado de fuga/pases actual.
  DateTime? _fugaStateDay;

  // ── v4.5.0 (S3 EL JUEGO) ────────────────────────────────────────
  /// D5 — brasas vivas tras una rotura de racha (ventana 48 h).
  int _brasaCount = 0;
  DateTime? _brasaWindowEnds;
  /// v5.14.0 «FORJA-V» — brasas FRÍAS: la ventana venció pero la
  /// memoria queda viva para la PLUMA DE FÉNIX. Comportamiento
  /// heredado PRESERVADO: brasaCount sigue devolviendo 0 cuando la
  /// ventana murió — lo nuevo es que ya no se olvida lo que fue.
  int _brasaFrias = 0;
  /// D5 — brasa de reserva ganada por semana perfecta (máx 1).
  int _brasaGuardada = 0;
  /// D5 — días limpios de la semana en curso (para la brasa guardada).
  int _weekCleanDays = 0;
  /// Lunes de la semana en curso (brasa guardada).
  DateTime? _weekStartDate;
  /// D6 — lunes de la semana de fuego ganado (delta de la liga).
  DateTime? _fireWeek;
  /// D6 — fuego GANADO (solo subidas) en la semana: la métrica de la liga.
  int _fireGainedThisWeek = 0;
  /// D6 — nivel de liga 0-4 (BRASA→SOL). Local; el servidor compone piscinas.
  int _leagueLevel = 0;
  /// D3 — conteo del porqué de los pases de la semana.
  Map<String, int> _passReasonCounts = {};
  DateTime? _passReasonsWeek;
  /// D5 — ceremonia del +5: día en que la racha amaneció viva.
  DateTime? _streakCelebratedDay;

  /// Segundos de uso legítimo en puertas oficiales HOY (pases + cuarto
  /// intento + prórroga). El notario los descuenta de la auditoría.
  int _passSecondsToday = 0;

  /// ¿El día que acaba de cerrar fue limpio y testificado? (decide si la
  /// racha del nuevo día avanza o se congela).
  bool _lastClosedDayClean = true;

  /// Día ya evaluado en el cierre (evita doble evaluación si el proceso
  /// reinicia a mitad de día).
  DateTime? _lastEvaluatedDay;

  // v6.1.0 (PULIDO · matriz Winback ➕A4 + etiquetado): EL MENSAJE
  // DEL RESCOLDO — true si ESTA sesión detectó un retorno tras 3+
  // días de ausencia y hay vida que preservar. En memoria por
  /// diseño: el mensaje se entrega UNA vez por retorno (la sesión
  /// que lo detecta lo muestra; la ausencia no se repite ni se
  /// persigue — sin hard reset, sin recriminaciones).
  bool _winbackPending = false;

  // ─── v4.9.0 «LA ASCENSIÓN» — stats del día (peak-end: EL CIERRE DE
  // GUARDIA necesita LOS NÚMEROS del día que cierra, no promedios). ──
  int _fireGainedToday = 0;
  int _wallsResistedToday = 0;
  int _focusMinutesToday = 0;
  // v5.3.0: sesiones de Modo Monje completadas hoy (bloques de foco).
  int _focusBlocksToday = 0;
  int _wallsResistedWeek = 0;
  DateTime? _todayStatsDay;

  /// v4.9.0 — semilla de LA LLAMA GENERATIVA: número fijado UNA vez
  /// en la primera instalación. Dos usuarios jamás ven la misma llama.
  int _flameSeed = 0;

  // ─── v5.14.0 «FORJA-V» — el martillo, la pluma, el cosmético ────
  /// Sal audituable del generador de la forja (0 = aún sin sortear;
  /// se sortea UNA vez en la primera tirada y vive para siempre).
  int _forgeSalt = 0;

  /// Último día de vigilia en que el martillo golpeó (null = nunca).
  DateTime? _hammerDay;

  /// Plumas de Fénix en inventario (0..1 — «acumulable a una»).
  int _featherCount = 0;

  /// Id del cosmético raro activo ('' = ninguno) y su caducidad.
  String _forgeCosmetic = '';
  DateTime? _forgeCosmeticUntil;

  /// v4.9.0 — día (de la vigilia) cuyo cierre de guardia ya se vivió.
  int? _guardCloseSeenMs;

  /// v5.15.0 «EL BUCLE» — día (de la vigilia) cuyo ENCENDIDO ya se
  /// vivió: el fuego amaneció como rescoldo y el usuario lo tocó.
  int? _encendidoSeenMs;

  /// v4.9.0 — snapshot congelado de la última semana cerrada (JSON):
  /// lo lee LA SEMANA EN EL FUEGO (pantalla compartible) los lunes.
  Map<String, dynamic>? _weekSnapshot;

  /// weekStart (ms) de la review ya vista.
  int? _weekReviewSeenMs;

  /// Timer de auditorías del notario durante el día (cada 3h).
  Timer? _notarioTimer;

  // ─── Getters ──────────────────────────────────────────────────────────
  int get intensity => _intensity;

  /// v5.3.0 «EL MOTOR» — bloques que viajan al servidor (muros + foco):
  /// p_blocks_today del contrato SQL (cada bloque ×25 en el score).
  int get syncBlocksToday => _wallsResistedToday + _focusBlocksToday;

  /// v1.1.4: ajuste dev para probar la llama (±5 fuego).
  /// v1.6.5 FIX 4: sincroniza con Supabase tras cada cambio dev.
  void devAdjustIntensity(int delta) {
    _intensity = (_intensity + delta).clamp(1, 100);
    _persist();
    // v1.6.5: forzar upsert a Supabase para que el usuario sea visible
    // en el leaderboard inmediatamente tras pulsar ±5.
    _syncToCloud();
    notifyListeners();
  }

  /// v13.1.0 «LA CASA NATIVA» · EL TALLER DEL DIRECTOR: ajuste dev
  /// EXACTO del fuego (0-100) — las opciones de desarrollador de
  /// FUNCIONES escriben el número que el Director dicta, no pasos de
  /// ±5. Misma ley que devAdjustIntensity: persiste, sube a la nube
  /// (la liga lo ve) y notifica — la home respira el número nuevo en
  /// el siguiente latido del telar.
  void devSetIntensity(int value) {
    _intensity = value.clamp(1, 100);
    _persist();
    _syncToCloud();
    notifyListeners();
  }

  /// v14.62 · §F EL FUEGO DE LA ESQUINA, A MANO (TALLER) — orden del
  /// Director: «quiero que haya un botón de subir o bajar el fuego de
  /// la esquina para poder testearlo». Sube o baja el contador ±5
  /// para probar las animaciones en CUALQUIER valor (el color del
  /// 100, el rodillo de tres cifras, la fusión). TEATRO aislado como
  /// todas las sims del taller: nada llega a la nube, y a los 90 s
  /// (o al pausar la app, o al renacer el proceso) la verdad vuelve.
  /// Repetible: cada pulsación ajusta la escena; la FOTO de la
  /// verdad es siempre la primera (presionar rápido no corrompe
  /// nada: el marcador en disco restaura el saldo si el proceso
  /// muere a mitad del teatro).
  static const _kDevTest = 'fuego.dev_test';
  Map<String, Object?>? _devTest;
  Timer? _devTestT;

  void devAjustarTest(int delta) {
    if (_devTest == null) {
      _devTest = {
        'intensity': _intensity,
        'today': _fireGainedToday,
        'week': _fireGainedThisWeek,
      };
      try {
        SharedPreferences.getInstance()
            .then((p) async => await p.setString(_kDevTest, jsonEncode(_devTest)));
      } catch (_) {}
    }
    _intensity = (_intensity + delta).clamp(1, 100);
    _devTestT?.cancel();
    _devTestT = Timer(const Duration(seconds: 90), _devTestVolver);
    notifyListeners();
  }

  void _devTestVolver() {
    final s = _devTest;
    _devTest = null;
    _devTestT?.cancel();
    _devTestT = null;
    if (s != null) _aplicarSimAmanecer(s); // el mismo aplicador de la sim
    try {
      SharedPreferences.getInstance()
          .then((p) async => await p.remove(_kDevTest));
    } catch (_) {}
    notifyListeners();
  }

  /// El ciclo de vida manda: si el Director se va con el teatro
  /// vivo, la verdad vuelve YA (y el marcador muere con él).
  void cerrarTeatroDevTest() {
    if (_devTest != null) _devTestVolver();
  }

  /// v1.5.6: botón DEV para descongelar el leaderboard y restaurar todo.
  /// Cancela: leaderboard freeze, fraude temporal, modo monje, modo difícil.
  /// Útil para testing sin esperar 48h o 24h.
  void devUnfreezeLeaderboard() {
    _leaderboardFrozenUntil = null;
    _monkModeActive = false;
    _hardModeActive = false;
    _redemptionActive = false;
    // Cancelar pase en curso si lo hay.
    if (_passTimer != null) {
      cancelPassTimer();
    }
    // Limpiar fraude temporal si lo hay (Anti-Time Travel).
    // Lo hacemos async sin await para no bloquear.
    () async {
      try {
        await FireVault.clearFraudFlags();
      } catch (_) {}
    }();
    // v1.6.0: el fuego NUNCA baja de 1 (brasa parpadeante).
    // Simboliza que tu parte ambiciosa siempre está viva, por pequeña que sea.
    if (_intensity < 1) {
      _intensity = 1;
    }
    _persist();
    notifyListeners();
  }

  /// v1.7.0 FIX 4: botón DEV para resetear los pases diarios.
  /// v2.4.0: RESET TOTAL SIN RESTRICCIONES — limpia TODO:
  ///   - Pases usados hoy → 0
  ///   - Intentos diarios → 0
  ///   - Apps hacheadas hoy → vacío
  ///   - Paquetes bloqueados del servicio nativo → vacío
  ///   - SharedPreferences de pase/peaje → limpio
  ///   - Historial de URLs castigadas → limpio
  /// Deja todos los pases libres al instante sin restricción de tiempo.
  void devResetPasses() {
    _passesUsedToday = 0;
    _dailyAttempts = 0;
    _blockedAppsToday = {};
    // v4.3.0: reset de la maquinaria del notario (para probar la regla
    // de la fuga de 2 días sin esperar el rollover del día).
    _fugaToday = false;
    _fugaConsecutiveDays = 0;
    _passSecondsToday = 0;
    _persist();
    // v2.4.0: limpiar paquetes bloqueados del servicio nativo.
    AudioFadeService.setBlockedPackages({});
    // v2.4.0: limpiar SharedPreferences de pase/peaje asíncrono.
    () async {
      try {
        await FireVault.clearNativePassState();
      } catch (_) {}
    }();
    notifyListeners();
  }

  bool get hardModeActive => _hardModeActive;
  int get streakDays => _streakDays;

  /// v14.46 · EL DÍA DEL CAMINO — días desde que empezaste (la
  /// primera vida de esta instalación; ≥ 1). El amanecer lo cuenta:
  /// «que se vea el progreso que has hecho desde el día de que
  /// comenzaste».
  int get diaDelCamino {
    final ms = _nacioMs ?? 0;
    if (ms <= 0) return 1;
    final dias = DateTime.now()
            .difference(DateTime.fromMillisecondsSinceEpoch(ms))
            .inDays +
        1;
    return dias < 1 ? 1 : dias;
  }

  int? _nacioMs;

  /// La firma del arranque primera (idempotente): el día UNO queda
  /// sellado en disco — el camino no se reinicia jamás.
  /// v15.9.2: sembrar la tregua al nacer (1ª vez) y recargar en vivo.
  Future<void> _sembrarTregua() async {
    try {
      final p = await SharedPreferences.getInstance();
      final nacio = p.getInt('fuego.nacio') ?? 0;
      _treguaCicloMs = p.getInt('fuego.tregua.ciclo') ??
          (nacio > 0 ? nacio : DateTime.now().millisecondsSinceEpoch);
      _treguaMsRestante = p.getInt('fuego.tregua.banco') ?? treguaRecargaMs;
      _treguaActiva = p.getBool('fuego.tregua.on') ?? false;
      _treguaEncendidaEnMs = p.getInt('fuego.tregua.encendida') ?? 0;
      // Si se quedó encendida al morir la app: cobrar hasta AHORA con
      // tope de banco (honestidad: nunca deudas negativas).
      if (_treguaActiva && _treguaEncendidaEnMs > 0) {
        final ahora = DateTime.now().millisecondsSinceEpoch;
        final usado = (ahora - _treguaEncendidaEnMs).clamp(0, treguaTopeMs).toInt();
        _treguaMsRestante = (_treguaMsRestante - usado).clamp(0, treguaTopeMs).toInt();
      }
      await p.setInt('fuego.tregua.ciclo', _treguaCicloMs);
      await p.setInt('fuego.tregua.banco', _treguaMsRestante);
      treguaMsDisponible; // aplica recargas de ciclo pendientes
      // v16.2.0 [D2]: la tregua VIVA vuelve a declararse al nativo tras
      // revivir de disco (antes: Dart creía ON y el Muro OFF → carta
      // injusta por Recientes). El cobro del periodo muerto ya se hizo
      // arriba: el ciclo se re-arma desde AHORA, sin doble cobro.
      if (_treguaActiva && treguaMsDisponible > 0) {
        _treguaEncendidaEnMs = DateTime.now().millisecondsSinceEpoch;
        setTregua(true);
      }
    } catch (_) {}
  }

  Future<void> _sellarNacimiento() async {
    try {
      final p = await SharedPreferences.getInstance();
      final ms = p.getInt('fuego.nacio') ?? 0;
      if (ms <= 0) {
        await p.setInt(
            'fuego.nacio', DateTime.now().millisecondsSinceEpoch);
        _nacioMs = DateTime.now().millisecondsSinceEpoch;
      } else {
        _nacioMs = ms;
      }
    } catch (_) {}
  }

  // ─── v4.9.0 «LA ASCENSIÓN» — getters de ceremonias ──────────────
  int get fireGainedToday => _fireGainedToday;
  int get wallsResistedToday => _wallsResistedToday;
  int get focusMinutesToday => _focusMinutesToday;

  /// v5.3.0: sesiones de enfoque completadas hoy (MODO MONJE).
  int get focusBlocksToday => _focusBlocksToday;
  int get wallsResistedWeek => _wallsResistedWeek;

  /// Semilla bruta persistida (0 hasta el primer arranque).
  int get flameSeed => _flameSeed;

  /// Semilla EFECTIVA de la llama: instalación × identidad. Mezcla
  /// la semilla del dispositivo con el nombre de usuario → la llama
  /// cambia de personalidad si el usuario cambia de nombre (renacer
  /// visual) pero es estable dentro de la sesión.
  int get effectiveFlameSeed =>
      (_flameSeed == 0 ? 1337 : _flameSeed) +
      (_userName.isEmpty ? 0 : _userName.hashCode.abs() % 9973);
  DateTime? get lastStreakDay => _lastStreakDay;
  DateTime? get lastUpdate => _lastUpdate;
  // v1.6.0: getters del sueño y horas recuperadas.
  String get dream => _dream;
  double get hoursSaved => _hoursSaved;

  /// v1.6.0: establecer el sueño personal del usuario.
  /// v2.9.8: también lo envía al nativo para el overlay tipográfico.
  /// v6.6.0 (TESTEO · LA VOZ RESUCITA): la frase vive en 'fuego_phrase'
  /// (la clave del ANCLA VISUAL) — antes este setter no tenía NI UN
  /// caller y el espejo del peaje + el Cierre de Guardia mostraban
  /// siempre las variantes genéricas. Ahora hay UNA sola fuente de
  /// verdad y _dream es su espejo vivo.
  void setDream(String dream) {
    _dream = dream;
    _persist();
    // v6.6.0: persistir en la clave CANÓNICA para que el ancla y el
    // espejo nunca diverjan (idempotente con el guardado del ancla).
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('fuego_phrase', dream);
      } catch (_) {}
    }());
    // v2.9.8: enviar al nativo para el overlay tipográfico durante Force Stop.
    AudioFadeService.setMotivationalPhrase(dream);
    notifyListeners();
  }

  /// v6.6.0 (TESTEO · LA VOZ): refresca el espejo de la frase sin
  /// esperar al reinicio — lo llama el ANCLA VISUAL al guardar.
  void refreshDreamFromPrefs() {
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final phrase = prefs.getString('fuego_phrase') ?? '';
        if (phrase != _dream) {
          _dream = phrase;
          AudioFadeService.setMotivationalPhrase(phrase);
          notifyListeners();
        }
      } catch (_) {}
    }());
  }

  /// v1.6.0: añadir horas recuperadas del móvil (para el Diario del Fuego).
  void addHoursSaved(double hours) {
    _hoursSaved += hours;
    _persist();
    notifyListeners();
  }

  int get dailyAttempts => _dailyAttempts;
  int get passesUsedToday => _passesUsedToday;
  int get passesRemaining => maxDailyPasses - _passesUsedToday;
  bool get leaderboardFrozen =>
      _leaderboardFrozenUntil != null &&
      _leaderboardFrozenUntil!.isAfter(DateTime.now());
  DateTime? get leaderboardFrozenUntil => _leaderboardFrozenUntil;
  Duration get leaderboardFrozenRemaining =>
      (_leaderboardFrozenUntil?.isAfter(DateTime.now()) ?? false)
          ? _leaderboardFrozenUntil!.difference(DateTime.now())
          : Duration.zero;
  bool get monkModeActive => _monkModeActive;

  double get currentMultiplier => _hardModeActive ? _hardModeMultiplier : 1.0;

  /// Estilo visual actual del fuego.
  String get viewMode => _viewMode;
  bool get isAlchemical => _viewMode == 'alchemical';

  /// Posición del fuego en la home ('center' o 'top_right').
  String get firePosition => _firePosition;
  bool get firePositionIsCorner => _firePosition == 'top_right';

  /// v0.9.6: estilo tipográfico de la frase motivacional.
  /// 'spartan' (w900 ultra-gorda) o 'chinese_rocks'.
  String get phraseStyle => _phraseStyle;
  bool get isChineseRocks => _phraseStyle == 'chinese_rocks';

  /// ¿El fuego cruzó la barrera premium (≥80)?
  bool get isVolcanic => _intensity >= volcanicOrangeThreshold;

  /// ¿El fuego está en cenizas (≤5)?
  bool get isAsh => _intensity <= 5;

  // ─── v4.3.0 (FASE BLINDAJE): getters del blindaje ───────────────
  /// CONTADOR DE VIDA (días limpios totales — jamás se borra).
  int get lifeCleanDays => _lifeCleanDays;

  /// ¿Hoy ya fue declarado día de fuga por el notario?
  bool get fugaToday => _fugaToday;

  /// Aviso de riesgo: fuga hoy con racha viva y sin fuga ayer
  /// (día 1 de la regla de los 2 días — la racha está EN RIESGO).
  bool get fugaRisk =>
      _fugaToday && _streakDays > 0 && _fugaConsecutiveDays == 0;

  /// ¿El escudo (testigo de accesibilidad) está activo AHORA?
  /// v4.3.0: lectura EN VIVO del WitnessService (no del espejo) — la
  /// puerta de la liga debe reaccionar al segundo, no al siguiente sync.
  bool get witnessOn => WitnessService.on;

  /// REGLA DEL TESTIGO — puerta de la liga: sin escudo no se compite
  /// («el que apaga el árbitro, no juega el partido»).
  bool get leagueEligible => WitnessService.on;

  /// Segundos de uso legítimo hoy (para la auditoría del notario).
  int get passSecondsToday => _passSecondsToday;

  // ─── v4.5.0 (S3 EL JUEGO): getters de brasas, liga, porqué ──────
  // v6.1.0 (PULIDO · matriz Winback): EL MENSAJE DEL RESCOLDO —
  /// visible UNA vez por retorno (etiqueta Voss + progreso dotado,
  /// sin recriminaciones). Se consume al verlo.
  bool get winbackPending => _winbackPending;

  /// v6.1.0 — el usuario vio el mensaje del rescoldo: se consume.
  void markWinbackSeen() {
    if (!_winbackPending) return;
    _winbackPending = false;
    notifyListeners();
  }

  /// D5 — ¿Hay brasas vivas (dentro de la ventana de 48 h)?
  bool get brasasVivas =>
      _brasaCount > 0 &&
      _brasaWindowEnds != null &&
      DateTime.now().isBefore(_brasaWindowEnds!);

  /// D5 — brasas vivas (0 si la ventana venció).
  int get brasaCount => brasasVivas ? _brasaCount : 0;

  /// D5 — brasa de reserva (semana perfecta).
  int get brasaGuardada => _brasaGuardada;

  /// D5 — horas que le quedan a la ventana («brasas vivas: 39 h»).
  int get brasaHoursLeft => _brasaWindowEnds == null
      ? 0
      : _brasaWindowEnds!
          .difference(DateTime.now())
          .inHours
          .clamp(0, brasaWindow.inHours);

  /// v6.0.1 (Sprint T2) — EL RELOJ DE BRASA FINO: la ventana con
  /// precisión de MINUTOS. La escasez honesta se afina con el grano
  /// real del deadline (Arsenal §A2 + B-escasez): «23 H 40 MIN»
  /// duele más que «23 H» porque el reloj SE VE correr. Solo si hay
  /// brasas vivas; Duration.zero en cualquier otro caso (una ventana
  /// muerta no amenaza: no hay reloj que mostrar).
  Duration get brasaTimeLeft {
    if (_brasaWindowEnds == null) return Duration.zero;
    final left = _brasaWindowEnds!.difference(DateTime.now());
    if (left.isNegative) return Duration.zero;
    return left > brasaWindow ? brasaWindow : left;
  }

  /// v6.0.3 (Sprint T4) — la ETIQUETA del reloj de brasa (fachada de
  /// FireEconomy.brasaClockLabel): una sola verdad tipográfica del
  /// deadline — la home y la redención dicen exactamente lo mismo.
  String get brasaClockLabel =>
      FireEconomy.brasaClockLabel(brasaTimeLeft);

  // ─── v5.14.0 «FORJA-V» — fachada del martillo y la pluma ───────
  /// Brasas FRÍAS (la ventana venció): la memoria que la PLUMA DE
  /// FÉNIX puede revivir. 0 si no hay nada que resucitar.
  int get brasaFrias => _brasaFrias;

  /// Plumas de Fénix en inventario (0..1).
  int get featherCount => _featherCount;

  /// ¿El martillo YA golpeó hoy? (una tirada por día — Arsenal §6.1).
  bool get hammerStruckToday =>
      _hammerDay != null && _isSameDay(_hammerDay!, _today());

  /// ¿El martillo ESPERA golpe? El disparo canónico es cerrar el
  /// primer bloque de foco del día (la pantalla del monje decide
  /// si navega a la forja al completarse).
  bool get hammerPendingToday =>
      !hammerStruckToday && _focusBlocksToday >= 1;

  /// v14.57 · P10 · el aura que la casa dice usar (backup de la
  /// apariencia propia del usuario). Se llena con la verdad de la
  /// web (applyWebState) y sirve para restaurar SU llama cuando el
  /// regalo de 24 h de la Forja caduca.
  String? _webAura;

  /// El aura propia del usuario (null = la default del Fénix).
  String? get auraBackup => _webAura;

  /// La casa web informa de su aura (su elección, no el regalo).
  /// Sólo cuenta si NO es el cosmético vivo de la Forja.
  void setWebAura(String? v) {
    final propio = (v == 'aura' || v == 'rescoldo' || v == 'custom')
        ? v
        : null;
    // Si el regalo vive y la web reporta OTRO aura, el usuario
    // eligió a mano: su elección manda (el regalo se da por usado).
    // (mapa: auraFenix→'aura' · rescoldoFenix→'rescoldo' — el
    // regalo se compara con SU traducción web, no con su id.)
    final regaloWeb = _forgeCosmetic == 'rescoldoFenix'
        ? 'rescoldo'
        : (_forgeCosmetic == 'auraFenix' ? 'aura' : null);
    if (forgeCosmeticActive && propio != null && propio != regaloWeb) {
      _forgeCosmetic = '';
      _forgeCosmeticUntil = null;
    }
    if (_webAura != propio) {
      _webAura = propio;
      _persistAura();
    }
  }

  Future<void> _persistAura() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fuego.aura.web', _webAura ?? '');
    } catch (_) {}
  }

  Future<void> _restoreAura() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString('fuego.aura.web') ?? '';
      _webAura = v.isEmpty ? null : v;
    } catch (_) {}
  }

  /// ¿Hay cosmético raro VIVO (las 24 h no han caducado)?
  bool get forgeCosmeticActive =>
      _forgeCosmetic.isNotEmpty &&
      _forgeCosmeticUntil != null &&
      DateTime.now().isBefore(_forgeCosmeticUntil!);

  /// Id del cosmético vivo ('' si ninguno) — para la home y la forja.
  String get forgeCosmeticId => forgeCosmeticActive ? _forgeCosmetic : '';

  /// Horas que le quedan al cosmético (0 si caducó).
  int get forgeCosmeticHoursLeft => !forgeCosmeticActive
      ? 0
      : _forgeCosmeticUntil!
          .difference(DateTime.now())
          .inHours
          .clamp(0, FireForge.cosmeticDuration.inHours);

  /// LA TIRADA DEL DÍA. Devuelve null si el martillo ya golpeó hoy
  /// (una sola tirada — el notario puede reproducirla con sal+día).
  /// La sal se sortea UNA vez (primera tirada) y queda sellada.
  Future<ForgeResult?> strikeHammer() async {
    if (hammerStruckToday) return null;
    // La sal del usuario: 0 = primera tirada de su vida → sortear y
    // sellar. Microsegundos del reloj: suficiente azar para que dos
    // instalaciones no compartan generador.
    if (_forgeSalt == 0) {
      _forgeSalt = DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF;
      if (_forgeSalt == 0) _forgeSalt = 1; // el 0 está reservado.
    }
    final result = FireForge.draw(
      salt: _forgeSalt,
      day: _today(),
      featherAtCapacity: _featherCount >= FireForge.maxFeathers,
    );
    _hammerDay = _today();
    await _applyForgeResult(result);
    return result;
  }

  /// Aplica los efectos de un resultado del martillo a los tres
  /// libros (intensidad, hoy, semana) y persiste. Compartida por la
  /// tirada real y el gancho sintético de tests.
  Future<void> _applyForgeResult(ForgeResult result) async {
    switch (result.prize) {
      case ForgePrize.comun:
        _intensity = (_intensity + result.fireGain).clamp(1, 100);
        _addTodayFire(result.fireGain);
        _addWeekFire(result.fireGain);
        break;
      case ForgePrize.raro:
        _forgeCosmetic = result.cosmeticId;
        _forgeCosmeticUntil =
            DateTime.now().add(FireForge.cosmeticDuration);
        break;
      case ForgePrize.pluma:
        _featherCount = (_featherCount + 1)
            .clamp(0, FireForge.maxFeathers);
        break;
    }
    await _persist();
    notifyListeners();
  }

  /// LA PLUMA DE FÉNIX: revive las brasas caducadas (reabre la
  /// ventana de 48 h con las brasas que quedaron frías). Se consume
  /// al usarse. Devuelve false si no hay pluma o no hay nada frío
  /// que revivir, o si ya hay brasas vivas (la pluma espera).
  Future<bool> usePhoenixFeather() async {
    if (_featherCount < 1) return false;
    if (brasasVivas) return false; // la pluma espera su momento.
    if (_brasaFrias <= 0) return false;
    debugPrint('Fuego/Forja: PLUMA DE FÉNIX consumida — $_brasaFrias '
        'brasas frías vuelven a la ventana de 48 h.');
    _brasaCount = _brasaFrias;
    _brasaFrias = 0;
    _brasaWindowEnds = DateTime.now().add(brasaWindow);
    _featherCount -= 1;
    await _persist();
    notifyListeners();
    return true;
  }

  /// D5 — ceremonia del +5: ¿hoy la racha amaneció viva sin celebrar?
  bool get streakCelebrationPending =>
      _streakDays >= 1 &&
      _streakCelebratedDay != null &&
      _isSameDay(_streakCelebratedDay!, _today());

  /// D5 — la home ya mostró la ceremonia de hoy.
  void markStreakCelebrationSeen() {
    if (_streakCelebratedDay == null) return;
    _streakCelebratedDay = null;
    _persist();
  }

  /// D6 — fuego ganado esta semana (métrica de la liga).
  int get fireGainedThisWeek => _fireGainedThisWeek;

  /// D6 — nivel (0-4) y nombre de la liga actual (BRASA→SOL).
  int get leagueLevel => _leagueLevel;
  String get leagueName => FireLeague.nameFor(_leagueLevel);

  /// D3 — patrón del porqué de la semana: (motivo top, % de los pases).
  /// v5.12.0 «LA LIGA»: el cálculo vive en FireLeague.topPassReason.
  (String, int)? get passReasonPattern =>
      FireLeague.topPassReason(_passReasonCounts);

  /// v1.2.3: ¿Hay foto en el Anclaje Visual?
  bool _hasPhoto = false;
  bool get hasPhoto => _hasPhoto;

  /// v1.2.3: actualizar estado de foto desde VisualAnchor.
  void setHasPhoto(bool value) {
    if (_hasPhoto != value) {
      _hasPhoto = value;
      notifyListeners();
    }
  }

  // ─── Mutación por Consistencia (tiers de leyenda) ────────────────────
  /// Tier de leyenda según racha + intensidad.
  /// - 'none': condiciones normales
  /// - 'volcanic': fuego ≥ 80 (racha < 7)
  /// - 'legendBlue': fuego ≥ 80 Y racha 7-14 (Fuego Azul de Leyenda)
  /// - 'divine': fuego ≥ 80 Y racha ≥ 15 (Fuego Divino)
  String get legendTier {
    if (_intensity < volcanicOrangeThreshold) return 'none';
    if (_streakDays >= legendDivineStreakThreshold) return 'divine';
    if (_streakDays >= legendBlueStreakThreshold) return 'legendBlue';
    return 'volcanic';
  }

  // ─── v5.14.0 «FORJA-V»: el cosmético raro pinta la llama ───────
  // Las 24 h de Aura del Fénix (oro) o Rescoldo del Fénix (brasa)
  // tienen PRIORIDAD sobre el tier de leyenda: es un premio EFÍMERO
  // — el estatus permanente (leyenda) manda siempre que expire.
  static const Color _fenixCrown = FColors.gold;
  static const Color _fenixMid = FColors.ember;
  static const Color _fenixCore = Color(0xFFFFF3D6);
  static const Color _fenixParticle = FColors.ember;
  static const Color _rescoldoCrown = Color(0xFFB54545);
  static const Color _rescoldoMid = Color(0xFFFF6B4A);
  static const Color _rescoldoCore = Color(0xFFFFB74D);
  static const Color _rescoldoParticle = Color(0xFFB54545);

  /// Paleta de corona exterior según el tier de leyenda.
  Color get flameCrownColor {
    if (forgeCosmeticActive) {
      return _forgeCosmetic == 'rescoldoFenix'
          ? _rescoldoCrown
          : _fenixCrown;
    }
    switch (legendTier) {
      case 'divine':
        return divineWhite;
      case 'legendBlue':
        return legendBlueCrown;
      case 'volcanic':
        return volcanicOrange;
      default:
        return const Color(0xFFEDEDED); // blanco normal
    }
  }

  /// Color de la capa media.
  Color get flameMidColor {
    if (forgeCosmeticActive) {
      return _forgeCosmetic == 'rescoldoFenix' ? _rescoldoMid : _fenixMid;
    }
    switch (legendTier) {
      case 'divine':
        return divineGold;
      case 'legendBlue':
        return legendBlueMid;
      case 'volcanic':
        return const Color(0xFFFF8A3D);
      default:
        return const Color(0xFF8A8A8A);
    }
  }

  /// Color del núcleo interior.
  Color get flameCoreColor {
    if (forgeCosmeticActive) {
      return _forgeCosmetic == 'rescoldoFenix' ? _rescoldoCore : _fenixCore;
    }
    switch (legendTier) {
      case 'divine':
        return divineWhite;
      case 'legendBlue':
        return legendBlueCore;
      case 'volcanic':
        return const Color(0xFFFFB74D);
      default:
        return const Color(0xFFE8E4D8);
    }
  }

  /// Color de las partículas/chispas (alternancia).
  Color get flameParticleColor {
    if (forgeCosmeticActive) {
      return _forgeCosmetic == 'rescoldoFenix'
          ? _rescoldoParticle
          : _fenixParticle;
    }
    switch (legendTier) {
      case 'divine':
        return divineGold;
      case 'legendBlue':
        return legendBlueCrown;
      case 'volcanic':
        return const Color(0xFFFFB74D);
      default:
        return const Color(0xFFE8E4D8);
    }
  }

  // ─── Destello Diario Aleatorio ──────────────────────────────────────
  /// Devuelve el color mutante del día si el destello está activo, o null.
  /// Solo aplica cuando streak ≥ 1 Y fuego ≥ 80 (vista alquímica con partículas).
  /// Usa un seed dinámico que mezcla streakDays con el timestamp del primer
  /// desbloqueo matutino del usuario — no del reloj del sistema.
  Color? get dailySparkleColor {
    if (_streakDays < 1 || _intensity < volcanicOrangeThreshold) return null;
    // Si no hay desbloqueo registrado, no hay destello.
    final unlockTs = _firstUnlockToday?.millisecondsSinceEpoch ?? 0;
    if (unlockTs == 0) return null;
    // Hash: combinar streakDays con el timestamp del primer desbloqueo.
    final seed = (streakDays * 9301 + unlockTs * 49297) % 233280;
    final hash = seed / 233280.0;
    if (hash > dailySparkleProbability) return null;
    // Seleccionar color basado en el hash dinámico.
    final colorIndex = (hash * dailySparkleColors.length * 3).floor() %
        dailySparkleColors.length;
    return dailySparkleColors[colorIndex];
  }

  /// True si el destello diario está activo hoy.
  bool get dailySparkleActive => dailySparkleColor != null;

  /// ¿Puede activar el Pacto de Redención? Solo si fuego == 0 y LB congelado.
  /// S1-FIX2 (hallazgo 2): el motor clampa el fuego a [1,100] — el suelo es 1,
  /// nunca 0. Exigir == 0 hacía la redención IMPOSIBLE (nadie podía entrar).
  bool get canRedeem =>
      _intensity <= 1 &&
      leaderboardFrozen &&
      !_redemptionActive;

  /// ¿Está en sesión de redención?
  bool get redemptionActive => _redemptionActive;

  // ─── Getters de Login y Premium ──────────────────────────────────────
  bool get isLoggedIn => _isLoggedIn;
  bool get isPremium => _isPremium;
  String get userName => _userName;

  /// Inicia sesión en la comunidad (gratuito).
  /// En producción: Firebase/Supabase auth anónimo o email.
  Future<void> login(String name) async {
    _isLoggedIn = true;
    _userName = name;
    await _persist();
    // Primer sync al iniciar sesión.
    await syncToCloud();
    notifyListeners();
  }

  /// Cierra sesión.
  Future<void> logout() async {
    _isLoggedIn = false;
    _isPremium = false;
    _userName = '';
    await _persist();
    notifyListeners();
  }

  /// v15.12.0 · MUERTO — el premium no se activa: se desbloquea a
  /// los 50.000 usuarios de la casa (orden del Director). No-op.
  Future<void> activatePremium() async {}

  /// Sincroniza datos con la nube (Firebase/Supabase).
  /// Solo se llama en 3 momentos: batalla ganada, bloque completado, primer desbloqueo.
  /// En producción: FirebaseFirestore o SupabaseClient.upsert().
  ///
  /// v5.3.0 «EL MOTOR» — FIN DEL MOCK: hasta ahora este método era un
  /// fósil de la era del login de comunidad (v1.x): comprobaba
  /// `_isLoggedIn` (que ya nadie activa desde la auth anónima de
  /// v5.0.0) y se iba en silencio — los «SYNC momento 1/2/3» de los
  /// comentarios eran mentira piadosa. Ahora todos enrutan al sync
  /// REAL (`_syncToCloud` → sync_progress). El throttle (60 s) vive
  /// dentro de SupabaseService: llamarlo mil veces es gratis.
  Future<void> syncToCloud() async {
    await _syncToCloud();
  }

  // ─── Getters de Apps y Blacklist ─────────────────────────────────────
  List<AppItem> get installedApps => _installedApps;
  Set<String> get blacklist => _blacklist;
  List<String> get favoritePackages => _favoritePackages;
  bool isBlacklisted(String packageName) => _blacklist.contains(packageName);

  /// v2.8.2: ¿esta app requiere un pase mindful para abrirse?
  /// Incluye defaults (redes sociales, streaming) + blacklist del usuario
  /// + juegos detectados automáticamente por GameDetector.
  /// v2.8.3: fallback robusto — si la cache está vacía (p.ej. _load() aun
  /// no corrió o falló el canal de juegos), usa la lista hardcodeada.
  /// Esto garantiza que YouTube/WhatsApp SIEMPRE sean detectadas como
  /// restringidas, incluso si la inicialización nativa falló.
  /// v5.11.0 «EL CATÁLOGO»: la lista hardcodeada vive ahora en
  /// AppCatalog.fallbackRestrictedApps (mismo comportamiento).
  bool isRestricted(String packageName) {
    if (_restrictedAppsCache.contains(packageName)) return true;
    // v2.8.3 fallback: lista mínima hardcodeada.
    return AppCatalog.isFallbackRestricted(packageName);
  }

  /// v2.8.3: (v5.11.0) la lista mínima de fallback se mudó a
  /// AppCatalog.fallbackRestrictedApps — ver su documentación e
  /// invariantes en test/app_catalog_test.dart.

  /// Carga las apps instaladas del dispositivo usando device_apps.
  /// Filtra y ordena alfabéticamente. Mapea a AppItem con flags de blacklist.
  Future<void> loadInstalledApps() async {
    try {
      // v5.11.0 «EL CATÁLOGO»: filtro y orden son REGLAS del catálogo.
      // Bug apps no salen: includeSystemApps=true para que aparezcan apps del
      // sistema como Ajustes, Teléfono, Cámara. onlyAppsWithLaunchIntent=true
      // filtra solo las que el usuario puede abrir (con icono en el drawer).
      final apps = await DeviceApps.getInstalledApplications(
        // v8.0.0 «LA CASA ENTERA»: los iconos VIAJAN — el cajón .88
        // muestra la máscara real de cada app (dr-ico-real).
        includeAppIcons: true,
        includeSystemApps: true,
        onlyAppsWithLaunchIntent: true,
      );
      // Filtrar (nombre válido + excluirnos a nosotros) y ordenar — todo
      // según el catálogo.
      final filtered = apps.whereType<Application>()
          .where((a) => AppCatalog.isValidDrawerApp(
              packageName: a.packageName, label: a.appName))
          .toList();
      filtered.sort((a, b) => AppCatalog.compareByLabel(a.appName, b.appName));
      // Mapear a AppItem con flags de blacklist persistidas.
      _installedApps = filtered.map((a) => AppItem(
        packageName: a.packageName,
        label: a.appName,
        isBlacklisted: _blacklist.contains(a.packageName),
        iconBytes: a.icon,
      )).toList();
      _appsLoaded = true; // v5.6.0: marca de carga completa
      notifyListeners();
    } catch (e) {
      // v2.9.14 FIX: NO cargar mock apps en errores transitorios.
      // Antes, un error temporal de PackageManager cargaba apps falsas
      // (Chrome, YouTube, etc.) que podían no estar instaladas.
      // Ahora solo cargamos mock si NO hay apps cargadas previamente.
      if (_installedApps.isEmpty) {
        debugPrint('Fuego: loadInstalledApps error — cargando mock: $e');
        _loadMockApps();
      } else {
        debugPrint('Fuego: loadInstalledApps error — manteniendo apps existentes: $e');
      }
    }
  }

  /// Lista mock para preview web / cuando device_apps no está disponible.
  /// v5.11.0 «EL CATÁLOGO»: la lista vive en AppCatalog.mockApps (mismo
  /// contenido y mismo orden de siempre; el orden real lo da el sort).
  void _loadMockApps() {
    _installedApps = AppCatalog.mockApps.map((m) => AppItem(
      packageName: m.$1,
      label: m.$2,
      isBlacklisted: _blacklist.contains(m.$1),
    )).toList()
      ..sort((a, b) => AppCatalog.compareByLabel(a.label, b.label));
    notifyListeners();
  }

  /// v14.26 · EL CAJÓN FRESCO — ¿cambió el jardín de apps? Consulta
  /// BARATA (sin iconos, sin orden, sin mapear AppItem): sólo los
  /// paquetes con launch intent. Si el conjunto es idéntico al vivo,
  /// NADA ocurre (el resume sigue gratis en el móvil modesto — cero
  /// iconos decodificados). Si hay novedad (instalada/desinstalada),
  /// se paga UNA sola vez el catálogo completo (con iconos y orden).
  /// Devuelve true sólo si el catálogo se renovó.
  Future<bool> refreshCatalogIfChanged() async {
    try {
      final apps = await DeviceApps.getInstalledApplications(
        includeAppIcons: false,
        includeSystemApps: true,
        onlyAppsWithLaunchIntent: true,
      );
      final vivos = _installedApps.map((a) => a.packageName).toSet();
      final ahora = apps
          .whereType<Application>()
          .map((a) => a.packageName)
          .where((p) => p != AppCatalog.ownPackage)
          .toSet();
      final cambio =
          vivos.length != ahora.length || !ahora.every(vivos.contains);
      if (!cambio) return false;
      await loadInstalledApps();
      return true;
    } catch (_) {
      return false; // el resume JAMÁS rompe por el jardín
    }
  }

  /// v2.7.4: detectar juegos instalados automáticamente vía el nativo
  /// (GameDetector en Kotlin). v5.11.0 «EL CATÁLOGO»: aislado en helper
  /// para que _load() quede legible; el canal puede fallar en silencio
  /// (emulador sin GameDetector, web) — en ese caso el catálogo sigue
  /// con sus defaults y el fallback garantizado hace el resto.
  /// Devuelve SIEMPRE un iterable (vacío si el canal falla o calla).
  Future<Iterable<String>> _detectInstalledGames() async {
    try {
      const gamesChannel = MethodChannel('com.fuego.launcher/games');
      final games = await gamesChannel.invokeMethod<List>('listGames');
      if (games != null) {
        debugPrint('Fuego: Juegos detectados: ${games.length}');
        return games.cast<String>();
      }
    } catch (_) {}
    return const <String>[];
  }

  /// v6.9.12 «EL CATÁLOGO COMPLETO» — pedido expreso del Director:
  /// «quiero que detecte todas las apps restringidas y posibles
  /// distracciones, como videojuegos, etc… ¿Los navegadores también,
  /// seguro?» → SÍ, seguro: el navegador es la PUERTA TRASERA
  /// universal (YouTube/reels/porno dentro de Chrome sin tocar una
  /// sola app restringida). Mismo patrón que los juegos: canal nativo
  /// (DistractorDetector — navegadores curados + el navegador POR
  /// DEFECTO + apps que se declaran SOCIAL/VIDEO), worker aparte,
  /// fallback vacío en silencio (emulador/web). Música y cámara
  /// siguen FUERA (la fricción va contra el scroll infinito, no
  /// contra la vida).
  Future<Iterable<String>> _detectInstalledDistractors() async {
    try {
      const distractorsChannel =
          MethodChannel('com.fuego.launcher/distractors');
      final distractors =
          await distractorsChannel.invokeMethod<List>('listDistractors');
      if (distractors != null) {
        debugPrint('Fuego: Distracciones detectadas: ${distractors.length}');
        return distractors.cast<String>();
      }
    } catch (_) {}
    return const <String>[];
  }

  /// Añade una app a la lista negra (instantáneo).
  /// v2.8.6: la blacklist ahora se envía a fullyBlockedApps del nativo
  /// (apps que NO se pueden abrir NUNCA, ni con pase). Antes se enviaban
  /// a restrictedApps, lo que significaba que un pase universal las
  /// permitía — el bloqueo "permanente" no existía realmente.
  Future<void> addToBlacklist(String packageName) async {
    // v15.9.1 · LAS PROTEGIDAS NO ENTREN — orden del Director:
    // Gmail/Telegram jamás pagan peaje ni bloqueo.
    if (AppCatalog.isProtected(packageName)) return;
    _blacklist.add(packageName);
    // v2.8.6: NO añadir a _restrictedAppsCache — la blacklist es SEPARADA.
    // Las apps restringidas (requieren pase) son las defaults + juegos.
    // Las apps bloqueadas (NUNCA se abren) son la blacklist del usuario.
    // v2.9.14 FIX: persistir ANTES de notifyListeners.
    // Antes, si la app se cerraba entre notifyListeners y _persist,
    // la UI mostraba el cambio pero no se guardaba.
    for (int i = 0; i < _installedApps.length; i++) {
      if (_installedApps[i].packageName == packageName) {
        _installedApps[i] = AppItem(
          packageName: _installedApps[i].packageName,
          label: _installedApps[i].label,
          isBlacklisted: true,
        );
      }
    }
    await _persist();
    notifyListeners();
    // v2.8.6: enviar a fullyBlockedApps del nativo → bloqueo permanente.
    AudioFadeService.setFullyBlockedApps(_blacklist);
  }

  /// v2.8.6: desbloquear — instantáneo, sin fricción de 30s.
  /// El usuario decide libremente qué apps bloquear/desbloquear.
  /// La fricción se movió al diálogo de confirmación en la UI
  /// (confirma que sí quiere desbloquear).
  /// v2.9.14 FIX: persistir antes de notifyListeners.
  Future<bool> requestUnblock(String packageName) async {
    _blacklist.remove(packageName);
    // v2.8.6: NO tocar _restrictedAppsCache — las apps restringidas
    // (defaults + juegos) son independientes de la blacklist del usuario.
    for (int i = 0; i < _installedApps.length; i++) {
      if (_installedApps[i].packageName == packageName) {
        _installedApps[i] = AppItem(
          packageName: _installedApps[i].packageName,
          label: _installedApps[i].label,
          isBlacklisted: false,
        );
      }
    }
    await _persist();
    notifyListeners();
    // v2.8.6: actualizar fullyBlockedApps del nativo.
    AudioFadeService.setFullyBlockedApps(_blacklist);
    return true;
  }

  /// Método legacy compat: añade instantáneo, quitar requiere fricción externa.
  /// El flag isRemoving debe ser false para añadir, true para quitar (con fricción previa).
  Future<void> toggleBlacklist(String packageName, {bool isRemoving = false}) async {
    if (isRemoving) {
      await requestUnblock(packageName);
    } else {
      await addToBlacklist(packageName);
    }
  }

  /// Establece las 4 apps favoritas por packageName.
  Future<void> setFavoritePackages(List<String> packages) async {
    _favoritePackages = packages.take(4).toList();
    await _persist();
    notifyListeners();
  }

  /// Reemplaza la app favorita en la posición `index` (0–3).
  /// Restricción: no se puede fijar una app que esté en la lista negra.
  /// Devuelve true si tuvo éxito, false si la app está bloqueada.
  Future<bool> setFavoriteApp(int index, String packageName) async {
    if (index < 0 || index > 3) return false;
    // No permitir fijar una app que esté en la lista negra.
    if (_blacklist.contains(packageName)) return false;
    // v6.9.13 (EL NAVEGANTE SE VA DE LA HOME): el navegador tampoco
    // se fija — su puerta es la búsqueda (swipe arriba), no el
    // escritorio. Guard defensivo (la lista del editor ya no los
    // enseña, pero el futuro es largo y los candados son baratos).
    if (AppCatalog.isBrowserPackage(packageName)) return false;
    while (_favoritePackages.length <= index) {
      _favoritePackages.add('');
    }
    _favoritePackages[index] = packageName;
    await _persist();
    notifyListeners();
    return true;
  }

  /// v6.9.13 (EL NAVEGANTE SE VA DE LA HOME) · Migración idempotente.
  /// Retira cualquier navegador de las 4 ranuras del escritorio y
  /// entierra su alias (mismo patrón que el BLOQUEAR del menú
  /// contextual). Devuelve true si retiró algo (para el log). El
  /// navegador NO desaparece del teléfono: vive en el cajón con su
  /// peaje y llega en un toque desde la búsqueda rápida (swipe
  /// arriba) — lo pidió el Director y es la arquitectura de siempre:
  /// la home respira minimalista, la fricción va en el cajón.
  Future<bool> _evictBrowserFavorites() async {
    var evicted = false;
    for (var i = 0; i < _favoritePackages.length; i++) {
      final pkg = _favoritePackages[i];
      if (pkg.isNotEmpty && AppCatalog.isBrowserPackage(pkg)) {
        _favoritePackages[i] = '';
        _customLabels.remove(pkg);
        evicted = true;
        debugPrint('Fuego: navegante retirado de la home (ranura ${i + 1}): $pkg');
      }
    }
    if (evicted) {
      await _persist();
      notifyListeners();
    }
    return evicted;
  }

  /// Devuelve las labels de las 4 apps favoritas (o placeholders si no asignadas).
  List<String> get favoriteLabels {
    final labels = <String>[];
    for (int i = 0; i < 4; i++) {
      final pkg = i < _favoritePackages.length ? _favoritePackages[i] : '';
      if (pkg.isEmpty) {
        labels.add('— elegir —');
      } else {
        // v5.6.0: el nombre personalizado del usuario manda sobre el
        // nombre real de la app (su home, sus nombres)… pero SOLO si
        // la app existe: un nombre custom sobre una app desinstalada
        // sería un fantasma que no abre nada.
        final app =
            _installedApps.where((a) => a.packageName == pkg).firstOrNull;
        final custom = _customLabels[pkg];
        if (app == null) {
          labels.add('— elegir —');
        } else if (custom != null && custom.isNotEmpty) {
          labels.add(custom);
        } else {
          labels.add(app.label);
        }
      }
    }
    return labels;
  }

  /// v5.6.0 (TEXTURA TÁCTIL) · Renombra una app de la home.
  /// [label] vacío → restaura el nombre real de la app (borra el alias).
  /// Techo de 18 caracteres (la home es tipográfica: nombres largos
  /// romperían la composición) y recorte de espacios.
  Future<void> setCustomLabel(String packageName, String label) async {
    final clean = label.trim();
    if (clean.isEmpty) {
      _customLabels.remove(packageName);
    } else {
      _customLabels[packageName] =
          clean.length > 18 ? clean.substring(0, 18) : clean;
    }
    await _persist();
    notifyListeners();
  }

  /// v5.6.0 (TEXTURA TÁCTIL) · ¿Este paquete está instalado de verdad?
  /// Optimista mientras la lista carga (nunca dice «no» sin datos):
  /// el fix del pase fantasma lo usa para mandar a EDITAR el hueco
  /// cuando la app ya no existe (desinstalada), en vez de abrir el
  /// flujo de pases para un fantasma.
  bool isPackageInstalled(String packageName) {
    if (!_appsLoaded) return true;
    return _installedApps.any((a) => a.packageName == packageName);
  }

  /// v5.6.0: el nombre personalizado de una app (null si no tiene).
  String? customLabelFor(String packageName) =>
      _customLabels[packageName];

  /// ¿Puede acceder a pases/peaje? False si Modo Monje activo.
  bool get canAccessApps => !_monkModeActive;

  /// ¿El siguiente intento es Peaje del Cuarto Intento?
  bool get nextAttemptIsPeaje =>
      _dailyAttempts + 1 >= peajeTriggerAttempt;

  /// ¿Tiene pases disponibles y no ha llegado al peaje?
  /// v15.9.2 · LA TREGUA manda: activa = las apps restringidas abren
  /// sin gastar pase ni fuego (el banco de la tregua paga).
  /// v16.1.2 (adversarial H10): se usa el GETTER (que valida que el
  /// banco tenga saldo) en vez del flag crudo — antes, una tregua
  /// agotada EN VIVO seguía dando canUsePass=true y el flujo caía al
  /// selection de pases con la tregua muerta.
  bool get canUsePass => treguaActiva ||
      !_monkModeActive &&
      _dailyAttempts < peajeTriggerAttempt - 1 &&
      _passesUsedToday < maxDailyPasses;

  /// v2.8.8: ¿Hay un pase UNIVERSAL activo ahora mismo?
  /// Si true, TODAS las apps restringidas se permiten sin pedir otro pase.
  /// Usar esto ANTES de mostrar PassSelectionScreen.
  bool get isPassActive => _passTimer != null && _passEndTime != null;

  /// v2.9.1: DEV — fuerza el estado a 3/3 pases usados para que la próxima
  /// vez que el usuario abra una app restringida, salte el Peaje del 4º intento.
  /// Solo para testing. NO usar en producción.
  Future<void> devForcePeaje() async {
    _passesUsedToday = maxDailyPasses;
    _dailyAttempts = peajeTriggerAttempt - 1; // 3, así el siguiente intento es el 4º
    await _persist();
    notifyListeners();
    debugPrint('Fuego DEV: pases forzados a 3/3, próximo intento = Peaje');
  }

  FireService();

  /// Inicialización explícita (Bug #2 fix).
  /// Llamar con await desde main() antes de startScreenEventListening().
  Future<void> init() async {
    // v16.2.0 [H3]: restaurar el modo monje persistido (si el proceso
    // murió con el bloqueo vivo, la casa vuelve a nacer encerrada).
    try {
      final p = await SharedPreferences.getInstance();
      _monkModeActive = p.getBool('fuego_monk_activo') ?? false;
    } catch (_) {}
    // v4.3.0 (FASE BLINDAJE): el TESTIGO se inicia ANTES que nada — su
    // rollover de día debe estar resuelto antes de que FireService
    // evalúe el cierre del día anterior.
    await WitnessService.init();
    // v4.3.0: cuando el escudo cambia (el usuario lo enciende/apaga en
    // Ajustes), re-sincronizar YA — la fila de Supabase lleva witness_ok
    // y la puerta de la liga debe reaccionar al segundo.
    WitnessService.onWitnessChanged = (on) {
      _persist(); // _persist → _syncToCloud: la liga se entera YA.
      notifyListeners();
    };
    await _load();
    // v1.2.0: restaurar temporizador de pase si estaba activo.
    await _restorePassTimer();
    // v2.8.1: arrancar DopamineFadeService como foreground service.
    // Sin esto, HyperOS desvincula el servicio antes de que onServiceConnected se ejecute.
    try {
      const dopamineChannel = MethodChannel('com.fuego.launcher/dopamine');
      await dopamineChannel.invokeMethod<bool>('startService');
    } catch (_) {}
    // v2.9.9: registrar handler para recibir notificaciones de hachazo
    // desde Kotlin (cuando el peaje acaba tras la prórroga).
    AudioFadeService.setupPeajeAxeHandler();
    AudioFadeService.onPeajeAxeCallback = (pkg, exitType) async {
      debugPrint('Fuego: onPeajeAxe recibido para $pkg (exit=$exitType)');
      if (exitType == 'prorroga_paid') {
        // v4.3.0: la mini-puerta de respiración se completó y la app
        // enemiga reabrió → cobrar el precio de la puerta (−5).
        await onProrrogaDoorPaid();
        return;
      }
      bloodExtensionUsed = exitType == peajeExitProrroga;
      await onAxePeaje(pkg, exitType: exitType);
    };
    // v4.3.0 (FASE BLINDAJE): auditorías del notario cada 3h — cazan
    // fugas a mitad de día para que el aviso de «racha en riesgo»
    // llegue el MISMO día, no al cierre.
    _notarioTimer?.cancel();
    _notarioTimer = Timer.periodic(
      const Duration(hours: 3),
      (_) => _runMidDayAudit(),
    );
    // v14.33 · EL ALBA: la cosecha del día nuevo se congela ya (o se
    // restaura la que esperaba en disco) — el punto de sangre nace
    // con la casa, no después.
    // v14.46 · EL NACIMIENTO — el día UNO del camino queda sellado
    // antes de congelar la cosecha (el progreso se cuenta de verdad).
    await _sellarNacimiento();
    await _sembrarTregua();
    await revisarAmanecer();
    // v14.34 · LA RULETA DEL VOLVER: restaurar las tiradas de hoy
    // (antifarmeo persistido — matar el proceso NO reabre la ruleta).
    try {
      final vprefs = await SharedPreferences.getInstance();
      final vdiaMs = vprefs.getInt('fuego.volver.dia') ?? 0;
      if (vdiaMs > 0) {
        final vdia = DateTime.fromMillisecondsSinceEpoch(vdiaMs);
        if (_isSameDay(vdia, _today())) {
          _volverPremiosDia = vdia;
          _volverPremiosHoy =
              (vprefs.getInt('fuego.volver.hoy') ?? 0)
                  .clamp(0, amanecerMaxVolverDia);
          _plenaVolverHoy = vprefs.getBool('fuego.volver.plena') ?? false;
        }
      }
    } catch (_) {}
  }

  // ─── Carga / persistencia ────────────────────────────────────────────
  Future<void> _load() async {
    // v5.9.0 «LA BÓVEDA»: TODO el disco se lee DE UNA VEZ — la foto
    // llega completa desde FireVault. Las REGLAS (rollover del día
    // de vigilia 04:00, defaults de apps restringidas, sincronía con
    // el nativo) siguen SIENDO de este servicio: la bóveda guarda,
    // el motor interpreta.
    final s = await FireVault.load();
    // v14.52 · LOS TOPES DEL DÍA (monje +60, fricción +12) — leerlos
    // del disco: matar el proceso NO reabre el antifarmeo.
    try {
      final tp = await SharedPreferences.getInstance();
      final hoy = _today();
      final dm = tp.getInt('fuego.monje.dia');
      if (dm != null && dm > 0 &&
          _isSameDay(DateTime.fromMillisecondsSinceEpoch(dm), hoy)) {
        // v17.8.0 · RESTAURACIÓN CON RANGO (auditoría adversarial):
        // un valor fuera de rango (prefs corruptas, tope rebajado por
        // una versión futura) alimentaba el `clamp(0, cap−hoy)`
        // invertido de onMonkSessionCompleted — el ArgumentError que
        // mataba el pago en silencio. Aquí se re-clava al tope vivo.
        final restMonje = tp.getInt('fuego.monje.fuegoHoy') ?? 0;
        _monkFireHoy = restMonje.clamp(0, monkDailyFireCap);
        _monkFireDia = hoy;
      }
      final df = tp.getInt('fuego.friccion.dia');
      if (df != null && df > 0 &&
          _isSameDay(DateTime.fromMillisecondsSinceEpoch(df), hoy)) {
        // v17.8.0 · mismo re-clave para la fricción (simetría).
        final restFric = tp.getInt('fuego.friccion.fuegoHoy') ?? 0;
        _frictionFireHoy = restFric.clamp(0, frictionDailyCap);
        _frictionFireDia = hoy;
      }
    } catch (_) {}
    // v17.8.0 · LA INTENSIDAD SE RESTAURA CON RANGO (auditoría
    // adversarial P3): una prefs corrupta (>100 / <1) pintaba un
    // número imposible hasta la próxima mutación — se re-clava al
    // tablero vivo (1–100).
    _intensity = s.intensity.clamp(1, 100);
    _hardModeActive = s.hardModeActive;
    _streakDays = s.streakDays;
    // v14.57 · P10 · el aura propia del usuario (backup del regalo).
    await _restoreAura();
    // v6.8.10 — cargar flag del Bautismo a memoria (evita flicker).
    _welcomeBonusDone = s.welcomeBonusDone;
    _lastStreakDay = s.lastStreakDay;
    _lastUpdate = s.lastUpdate;

    // v6.6.0 (TESTEO · LA VOZ RESUCITA): la frase del sueño del
    // usuario vive en 'fuego_phrase' (la escribe el ANCLA VISUAL en
    // el bautismo y en Ajustes). _dream era un campo MUERTO — nadie
    // llamaba a setDream — así que el espejo del peaje (Gollwitzer)
    // y la frase final del Cierre de Guardia mostraban SIEMPRE las
    // variantes genéricas «sin frase». Se lee de SU fuente real.
    try {
      final phrasePrefs = await SharedPreferences.getInstance();
      _dream = phrasePrefs.getString('fuego_phrase') ?? '';
    } catch (_) {}

    // Reset diario de intentos si cambió el día.
    final today = _today();
    if (s.dailyAttemptsDay != null &&
        _isSameDay(s.dailyAttemptsDay!, today)) {
      _dailyAttempts = s.dailyAttempts;
    }
    _dailyAttemptsDay = today;

    if (s.passesDay != null && _isSameDay(s.passesDay!, today)) {
      _passesUsedToday = s.passesUsedToday;
    }
    _passesDay = today;

    _leaderboardFrozenUntil = s.leaderboardFrozenUntil;
    _screenOffSince = s.screenOffSince;
    _screenOffAccumulated = s.screenOffAccumulated;
    // v14.65 · §6 · LA RESURRECCIÓN HONESTA: si Android mató el
    // proceso con un ciclo abierto (pantalla apagada de madrugada),
    // el marcador persistido revive AQUÍ — y como el motor sólo
    // respira con la casa abierta (el usuario ya desbloqueó para
    // llegar aquí), el tramo se cierra YA con el reloj de pared:
    // ni se pierde la noche (la marca sobrevivió en la bóveda) ni
    // se cuenta el tiempo desbloqueado que vino después (los
    // eventos del sistema re-enganchan desde este instante).
    if (_screenOffSince != null) {
      final tramo = DateTime.now().difference(_screenOffSince!);
      if (tramo.inSeconds > 0) _screenOffAccumulated += tramo;
      _screenOffSince = null;
      _screenOffElapsed = null;
    }
    // v14.56 · LA SIM PASIVA ABANDONADA NO SOBREVIVE — si el taller
    // armó horas de prueba y el proceso murió, la verdad vuelve
    // aquí (antes de que nadie cobre nada falso).
    await _restaurarSimPasivaAlNacer();
    await _restaurarSimAmanecerAlNacer(); // v14.58 · el teatro del amanecer
    await _restaurarDevTestAlNacer(); // v14.62 · el teatro del test ±5
    // v14.58 · P9 · ¿la Forja ya se descubrió? (primer bloque
    // pagado de cualquier día anterior — el flag es para siempre)
    try {
      final prefs = await SharedPreferences.getInstance();
      _forjaVista = prefs.getBool('fuego.forja.vista') ?? false;
      if (_forjaVista) {
        CasaPrefsVisuales.forjaVista = true;
        CasaPrefsVisuales.refrescar();
      }
    } catch (_) {}
    _viewMode = s.viewMode;
    _firePosition = s.firePosition;
    _phraseStyle = s.phraseStyle;
    _preHachazoIntensity = s.preHachazoIntensity;
    _redemptionActive = s.redemptionActive;
    _firstUnlockToday = s.firstUnlockToday;

    // Cargar lista negra y favoritas.
    // v15.9.1 · LA LEY DEL DIRECTOR GANA A LA BLACKLIST VIEJA —
    // Gmail/Telegram (AppCatalog.protectedApps) pueden haber caído
    // ahí por toques del pasado: al cargar, salen. Nunca más pagan
    // peaje ni bloqueo permanente.
    _blacklist = Set<String>.from(s.blacklist)
      ..removeWhere(AppCatalog.isProtected);

    // v2.7.0: apps restringidas por defecto (redes sociales + streaming).
    // El usuario NO las elige — vienen preconfiguradas.
    // Requieren pase para abrirse.
    // v5.11.0 «EL CATÁLOGO»: la LISTA (32 paquetes y su historia) vive
    // ahora en AppCatalog.defaultRestrictedApps; aquí queda solo la
    // fusión de fuentes + el envío al nativo (la regla y el efecto,
    // no el dato). v2.7.4: Spotify y Deezer fuera (música útil);
    // Reddit VUELVE en v4.4.0 (feed infinito = RRSS, decisión r12).
    final games = await _detectInstalledGames();
    final distractors = await _detectInstalledDistractors();
    final allRestricted = AppCatalog.buildRestrictedSet(
      blacklist: _blacklist,
      games: games,
      distractors: distractors,
    );

    // v2.8.2: cache local para que el drawer y la home puedan consultarla
    // sin tener que duplicar la lista (que se desincronizaba con los juegos).
    _restrictedAppsCache = Set<String>.from(allRestricted);

    // v2.7.0: enviar al nativo.
    AudioFadeService.setRestrictedApps(allRestricted);
    // v2.8.6: enviar la blacklist del usuario a fullyBlockedApps (bloqueo permanente).
    // Antes se mezclaba con restrictedApps → un pase universal las permitía.
    // Ahora son SEPARADAS: restricted = requiere pase, fullyBlocked = nunca se abre.
    AudioFadeService.setFullyBlockedApps(_blacklist);
    // v2.8.4: NO resetear passActive aquí — _restorePassTimer() lo reactivará
    // si había un pase en curso. Si no lo había, lo dejamos en false (default).
    // AudioFadeService.setActivePass(null);  // ← eliminado: legacy per-app
    AudioFadeService.setPassesAvailable(passesRemaining);
    // v2.7.2: resetear modo peaje al arrancar (por si se quedó stuck).
    // v16.1.3 (H-04): PERO sólo si el nativo NO revivió un peaje FRESCO
    // de disco — el minuto pagado, su alarma y su contabilidad siguen
    // vivos aunque el proceso Dart haya muerto; apagarlo aquí regalaba
    // la protección del minuto y perdía la respiración en curso.
    final peajeVivoNativo = await AudioFadeService.isPeajeModeNative();
    if (!peajeVivoNativo) {
      AudioFadeService.setPeajeMode(false);
    }
    final favJson = s.favoritePackages;
    _favoritePackages = List<String>.from(favJson);

    // v5.6.0 (TEXTURA TÁCTIL): cargar nombres personalizados.
    _customLabels = Map<String, String>.from(s.customLabels);

    // v6.9.13 (EL NAVEGANTE SE VA DE LA HOME · pedido del Director):
    // «quita el icono del navegante de la homescreen» — el navegador
    // no vive en el escritorio (la puerta es la búsqueda del swipe
    // arriba y el cajón con su peaje). Migración idempotente: si una
    // favorita de una versión anterior es navegador, su ranura queda
    // LIBRE («— elegir —») y su alias muere con ella (el patrón del
    // BLOQUEAR del menú contextual: no dejar fantasmas que no abren).
    // Corre con las etiquetas ya cargadas para poder limpiar los alias.
    await _evictBrowserFavorites();

    // Cargar estado de login y premium.
    _isLoggedIn = s.isLoggedIn;
    // v15.12.0 · LA NADIE-ES-PREMIUM — orden del Director: el premium
    // no se compra ni se simula; se desbloquea a los 50.000. Cualquier
    // premium persistido de la era de la simulación (o pisado a mano
    // en las prefs) NO se restaura: mientras el umbral duerme, nadie
    // es premium en el motor Dart.
    _isPremium = false;
    _userName = s.userName;

    // v1.9.0 BUG 1: cargar apps hacheadas hoy. Resetear si cambió el día
    // (el día de vigilia cambia a las 04:00 AM según _today()).
    if (s.blockedAppsDay != null && _isSameDay(s.blockedAppsDay!, today)) {
      _blockedAppsToday = Set<String>.from(s.blockedAppsToday);
    } else {
      // Día distinto: limpiar bloqueos del día anterior.
      _blockedAppsToday = {};
    }

    // Cargar apps instaladas (mock si device_apps no está disponible).
    await loadInstalledApps();

    // ── v4.3.0 (FASE BLINDAJE): cargar vida, fuga y pases ──
    // NOTA: el estado de fuga NO se resetea aquí al cambiar el día —
    // el cierre del día lo maneja _evaluateClosedDay (una sola vez, con
    // guard de _lastEvaluatedDay) para poder auditar el día que cierra
    // aunque el proceso hubiera estado muerto.
    _lifeCleanDays = s.lifeCleanDays;
    _fugaStateDay = s.fugaStateDay ?? today;
    _fugaToday = s.fugaToday;
    _fugaConsecutiveDays = s.fugaConsecutiveDays;
    _passSecondsToday = s.passSecondsToday;
    _lastEvaluatedDay = s.lastEvaluatedDay;

    // v4.5.0 (S3 EL JUEGO): brasas, semana, porqué, liga.
    _brasaCount = s.brasaCount;
    _brasaWindowEnds = s.brasaWindowEnds;
    _brasaGuardada = s.brasaGuardada;
    // v5.14.0 «FORJA-V».
    _brasaFrias = s.brasaFrias;
    _forgeSalt = s.forgeSalt;
    _hammerDay = s.hammerDay;
    _featherCount = s.featherCount;
    _forgeCosmetic = s.forgeCosmetic;
    _forgeCosmeticUntil = s.forgeCosmeticUntil;
    _weekCleanDays = s.weekCleanDays;
    _weekStartDate = s.weekStartDate;
    _fireWeek = s.fireWeek;
    _fireGainedThisWeek = s.fireGainedThisWeek;
    _leagueLevel = s.leagueLevel;
    _passReasonsWeek = s.passReasonsWeek;
    _passReasonCounts = Map<String, int>.from(s.passReasonCounts);
    _streakCelebratedDay = s.streakCelebratedDay;

    // ── v4.9.0 «LA ASCENSIÓN»: stats del día, llama y ceremonias ──
    _fireGainedToday = s.fireGainedToday;
    _wallsResistedToday = s.wallsResistedToday;
    _focusMinutesToday = s.focusMinutesToday;
    _focusBlocksToday = s.focusBlocksToday;
    _wallsResistedWeek = s.wallsResistedWeek;
    _flameSeed = s.flameSeed;
    _todayStatsDay = s.todayStatsDay;
    _guardCloseSeenMs = s.guardCloseSeenMs;
    _encendidoSeenMs = s.encendidoSeenMs;
    _weekReviewSeenMs = s.weekReviewSeenMs;
    _weekSnapshot = s.weekSnapshot == null
        ? null
        : Map<String, dynamic>.from(s.weekSnapshot!);

    notifyListeners();
  }

  Future<void> _persist() async {
    // v5.9.0 «LA BÓVEDA»: la escritura va COMPLETA a la bóveda. Los
    // quirks históricos (sellos «ahora» si falta el día, borrados de
    // ventana de brasas/celebración, semilla 0 no persistida) viven
    // documentados en FireVault.save — aquí solo se decide QUÉ y
    // CUÁNDO guardar, no CÓMO.
    _lastUpdate = DateTime.now();
    await FireVault.save(_snapshot());
    // v14.54 · LA NOTIFICACIÓN QUE DICE LA VERDAD: el fuego de hoy
    // viaja al disco — el nativo (RitualReceiver) lo lee a las
    // 22:00 para LA VIGILIA sin despertar al motor.
    unawaited(_escribirFuegoNotificable());
    // v1.2.0: sincronizar con Supabase (si hay conexión).
    _syncToCloud();
  }

  /// v14.54 · el fuego vivo del día, para el aviso nocturno.
  Future<void> _escribirFuegoNotificable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('fuego_hoy', _fireGainedToday);
    } catch (_) {}
  }

  /// La foto completa del estado del motor, lista para la bóveda.
  FireSnapshot _snapshot() => FireSnapshot(
        intensity: _intensity,
        hardModeActive: _hardModeActive,
        streakDays: _streakDays,
        lastStreakDay: _lastStreakDay,
        lastUpdate: _lastUpdate,
        welcomeBonusDone: _welcomeBonusDone,
        dailyAttempts: _dailyAttempts,
        dailyAttemptsDay: _dailyAttemptsDay,
        passesUsedToday: _passesUsedToday,
        treguaBancoMs: _treguaMsRestante,
        treguaCicloMs: _treguaCicloMs,
        treguaOn: _treguaActiva,
        passesDay: _passesDay,
        blockedAppsToday: _blockedAppsToday,
        blockedAppsDay: _dailyAttemptsDay, // QUIRK v1.9.0 (ver FireVault)
        passSecondsToday: _passSecondsToday,
        screenOffSince: _screenOffSince,
        screenOffAccumulated: _screenOffAccumulated,
        firstUnlockToday: _firstUnlockToday,
        viewMode: _viewMode,
        firePosition: _firePosition,
        phraseStyle: _phraseStyle,
        preHachazoIntensity: _preHachazoIntensity,
        redemptionActive: _redemptionActive,
        blacklist: _blacklist,
        favoritePackages: _favoritePackages,
        customLabels: _customLabels,
        isLoggedIn: _isLoggedIn,
        isPremium: _isPremium,
        userName: _userName,
        lifeCleanDays: _lifeCleanDays,
        fugaToday: _fugaToday,
        fugaConsecutiveDays: _fugaConsecutiveDays,
        fugaStateDay: _fugaStateDay,
        lastEvaluatedDay: _lastEvaluatedDay,
        brasaCount: _brasaCount,
        brasaWindowEnds: _brasaWindowEnds,
        brasaGuardada: _brasaGuardada,
        weekCleanDays: _weekCleanDays,
        weekStartDate: _weekStartDate,
        fireWeek: _fireWeek,
        fireGainedThisWeek: _fireGainedThisWeek,
        leagueLevel: _leagueLevel,
        passReasonCounts: _passReasonCounts,
        passReasonsWeek: _passReasonsWeek,
        streakCelebratedDay: _streakCelebratedDay,
        leaderboardFrozenUntil: _leaderboardFrozenUntil,
        fireGainedToday: _fireGainedToday,
        wallsResistedToday: _wallsResistedToday,
        focusMinutesToday: _focusMinutesToday,
        focusBlocksToday: _focusBlocksToday,
        wallsResistedWeek: _wallsResistedWeek,
        todayStatsDay: _todayStatsDay,
        guardCloseSeenMs: _guardCloseSeenMs,
        encendidoSeenMs: _encendidoSeenMs,
        weekReviewSeenMs: _weekReviewSeenMs,
        weekSnapshot: _weekSnapshot,
        flameSeed: _flameSeed,
        forgeSalt: _forgeSalt,
        hammerDay: _hammerDay,
        featherCount: _featherCount,
        forgeCosmetic: _forgeCosmetic,
        forgeCosmeticUntil: _forgeCosmeticUntil,
        brasaFrias: _brasaFrias,
      );

  // ─── MODO DIFÍCIL ────────────────────────────────────────────────────
  Future<void> notifyGrayscaleStateChanged(bool active) async {
    _hardModeActive = active;
    await _persist();
    notifyListeners();
  }

  // ─── DEV: Auditoría visual ───────────────────────────────────────────
  /// Otorga fuego gratis para auditar cómo crece la llama.
  /// SOLO para uso en desarrollo / preview. No usar en producción.
  Future<void> devGrantFire(int amount) async {
    _intensity = (_intensity + amount).clamp(1, 100);
    await _persist();
    notifyListeners();
  }

  // ─── ACCIONES REALES QUE AVIVAN EL FUEGO ─────────────────────────────

  /// v2.9.26-DDP: sella la base 45 al entrar en la Ceremonia (FUEGO
  /// ENCENDIDO, evolución 0→100 en pantalla). Solo sube si el usuario aún
  /// no recibió el bautismo y su fuego está por debajo de 45 — JAMÁS pisa
  /// el fuego de un usuario avanzado.
  Future<void> ensureWelcomeBase() async {
    if (await FireVault.hasWelcomeBonus()) return;
    if (_intensity < 45) {
      _intensity = 45;
      await _persist();
      notifyListeners();
    }
  }

  /// v2.9.26-DDP: el +5 del Bautismo — 45→50, UNA vez en la vida.
  /// Lo llama el aterrizaje del chip «+5» en la ceremonia.
  ///
  /// v6.8.10 — FLICKER FIX: actualiza _intensity y notifica
  /// SÍNCRONAMENTE (antes del await), sin esperar a prefs. Así
  /// cuando el bonus_flight apaga kBonusOdometer JUSTO DESPUÉS, el
  /// Text estático ya tiene intensity=50 → relevo invisible del
  /// rodillo. La persistencia a disco es async (no bloquea).
  Future<void> landWelcomeBonus() async {
    if (_welcomeBonusDone) return;
    _welcomeBonusDone = true;
    // SÍNCRONO: actualizar y notificar ANTES de cualquier await.
    _intensity = (_intensity + 5).clamp(1, 100);
    notifyListeners();
    // ASÍNCRONO: persistir a disco (no bloquea el relevo visual).
    try {
      await FireVault.saveWelcomeBonusDone();
      await _persist();
    } catch (_) {}
  }

  // ─── v4.3.0 (FASE BLINDAJE): CIERRE DEL DÍA + NOTARIO ──────────

  /// Conjunto de apps enemigas para la auditoría del notario
  /// (defaults + blacklist + juegos detectados, con fallback mínimo).
  /// v5.11.0 «EL CATÁLOGO»: el fallback vive en AppCatalog.
  Set<String> get _auditRestrictedApps =>
      _restrictedAppsCache.isNotEmpty
          ? _restrictedAppsCache
          : AppCatalog.fallbackRestrictedApps;

  /// Cierre del día anterior — se ejecuta UNA vez por día (en el primer
  /// desbloqueo). Guard con _lastEvaluatedDay para sobrevivir a reinicios
  /// del proceso a mitad de día (sin el guard, un restart a las 14:00
  /// evaluaría «ayer» usando el estado de HOY).
  ///
  /// Orden interno:
  ///   1. Auditoría FINAL del notario (caza fugas con proceso muerto).
  ///   2. Regla de la fuga: 2 días SEGUIDOS → la racha muere al cierre.
  ///   3. Contador de vida: día limpio + testificado → vida +1.
  ///   4. Reset de contadores del día nuevo.
  Future<void> _evaluateClosedDay(DateTime today) async {
    if (_lastEvaluatedDay != null &&
        _isSameDay(_lastEvaluatedDay!, today)) {
      return; // ya evaluado (proceso reiniciado a mitad de día).
    }
    // v6.1.0 (PULIDO): EL MENSAJE DEL RESCOLDO — la ausencia se
    // detecta ANTES de sellar el día, sin juzgarla: hueco de 3+ días
    // (un fin de semana largo NO es una ausencia — umbral medido)
    // y SOLO con vida detrás que preservar (el recién llegado no
    // tiene nada que recuperar: su mensaje es el BAUTISMO, no el
    // rescoldo). Lo preservado es VERDAD: los sellos de rango son
    // inmutables y el contador de vida jamás muere — la racha y las
    // brasas NO se mencionan porque NO sobrevivieron (cero promesas
    // falsas en el re-enganche).
    final prevEvaluated = _lastEvaluatedDay;
    if (prevEvaluated != null && _lifeCleanDays >= 1) {
      final gapDays = today.difference(prevEvaluated).inDays;
      if (gapDays >= 3) {
        _winbackPending = true;
        debugPrint('Fuego/Rescoldo: retorno tras $gapDays días — el '
            'mensaje espera en la home (etiqueta + progreso preservado).');
      }
    }
    _lastEvaluatedDay = today;

    // v4.5.0 (S3): brasas frías — si la ventana de 48 h venció, se
    // pierden de verdad. La misericordia tiene fecha.
    _expireBrasaWindow();

    // 1. Auditoría final del día que cierra.
    await _runNotarioFinalAudit();

    // 2. REGLA DE LA FUGA (fácil de explicar, fácil de entender):
    //    un tropiezo es humano (día 1 = aviso, la racha sigue viva);
    //    dos días SEGUIDOS es una decisión (la racha muere al cierre).
    //    El CONTADOR DE VIDA nunca muere — es historia, no racha.
    //    v4.5.0 (D5): la muerte pasa por BRASAS — o la salva la brasa
    //    guardada de la semana perfecta.
    if (_fugaToday) {
      _fugaConsecutiveDays += 1;
      if (_fugaConsecutiveDays >= 2) {
        _breakStreakIntoBrasas();
        _fugaConsecutiveDays = 0; // la muerte (o el salvamento) consumen la serie
      } else {
        debugPrint('Fuego/Notario: día de fuga 1/2 — racha EN RIESGO '
            '(viva, aviso al usuario).');
      }
    } else {
      _fugaConsecutiveDays = 0;
    }

    // 3. CONTADOR DE VIDA: el día que cerró fue limpio y testificado.
    _lastClosedDayClean = !_fugaToday && WitnessService.yesterdayWitnessed;
    if (_lastClosedDayClean) {
      _lifeCleanDays += 1;
    }

    // v4.7.0 (R6 · CAMINO DEL MÉRITO): 7 días limpios = 30 días PRO.
    // Para el mérito, «limpio» = SIN FUGA (sin testigo: el mérito es
    // logro PERSONAL, no competición — la regla del testigo protege
    // la liga, no castiga el autocuidamiento).
    // v5.10.0 EL UMBRAL: mientras el premium duerme (hasta los 50.000
    // usuarios), las ventanas de mérito se conceden IGUAL y duermen
    // en el disco — despiertan el día de la apertura. El mérito de
    // los pioneros se acumula, no se congela.
    if (!_fugaToday) {
      try {
        final granted = await EntitlementService.instance
            .onCleanDayClosed(today.subtract(const Duration(days: 1)));
        if (granted) {
          debugPrint('Fuego/Mérito: 7 días limpios — 30 días PRO '
              'concedidos por disciplina.');
        }
      } catch (_) {}
    }

    // v4.5.0 (S3):
    //   • D5 — semana perfecta (lun-dom limpios) → brasa guardada.
    //   • D6 — la semana de la liga rueda: lunes de folio en blanco.
    final closedDay = today.subtract(const Duration(days: 1));
    // v4.9.0: congelar el SNAPSHOT de la semana que cierra ANTES de
    // que el tracker la resetee. El día que cierra (domingo) aún no
    // está contado → se suma A MANO si fue limpio y pertenece a la
    // semana capturada. El lunes 00:04 es el ÚLTIMO instante en que
    // los números viven: `_ensureLeagueWeek` los borra al primer
    // fuego del día nuevo (reset perezoso).
    _captureWeekSnapshotIfClosing(today, closedDay);
    _trackPerfectWeek(closedDay, clean: _lastClosedDayClean);
    _rolloverLeagueWeek(closedDay);
    // v14.54 · EL ESPEJO: el día cerró — su semana cambia de verdad.
    unawaited(refrescarEspejo());

    // v5.3.0 «EL MOTOR» — LA ÚLTIMA PALABRA DEL DÍA: capturamos los
    // totales FINALES del día que cierra ANTES del reset. Si el último
    // sync de anoche murió en el throttle o sin red, estos números no
    // existen en el servidor — y tras el reset ya nadie los recuerda
    // (el score semanal perdería ese tramo PARA SIEMPRE). Con el
    // day_key del día que cierra, el servidor los reserva en SU día
    // aunque el reloj ya haya rodado (clamped a [hoy−2, hoy]).
    final closingFocus = _focusMinutesToday;
    final closingBlocks = _wallsResistedToday + _focusBlocksToday;
    final closingDistractions = _dailyAttempts;
    final closingStreak = _streakDays;
    final closingLifeDays = _lifeCleanDays;

    // v14.54 · LA ÚLTIMA PALABRA DEL DÍA (para EL ENCENDIDO de
    // mañana): el fuego ganado HOY se congela como el de AYER
    // antes de que el reset lo borre. El aviso de las 07:30 lee
    // este número sin despertar al motor de Dart.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('fuego_ayer', _fireGainedToday);
      await prefs.setInt('fuego_hoy', 0);
    } catch (_) {}

    // 4. Reset de los contadores del día nuevo.
    _fugaToday = false;
    _passSecondsToday = 0;
    _fugaStateDay = today;
    // v4.9.0 «LA ASCENSIÓN»: reset de las stats del día. Los números
    // del día que cierra ya viajaron al snapshot semanal (si rodó) y
    // al CIERRE DE GUARDIA que el usuario vivió (o no) — no se
    // reutilizan jamás: cada día estrena sus números.
    _fireGainedToday = 0;
    _wallsResistedToday = 0;
    _focusMinutesToday = 0;
    _focusBlocksToday = 0;
    _todayStatsDay = today;

    // v5.3.0 «EL MOTOR» — el sync FINAL del día que cierra (forzado:
    // salta el throttle de 60 s). Lanza y olvida: sin red se pierde
    // GRACIOSAMENTE (la idempotencia por totales del servidor hace que
    // el siguiente sync del MISMO día repare huecos; entre días, este
    // es el único momento de cierre).
    if (closingFocus > 0 || closingBlocks > 0 || closingDistractions > 0) {
      unawaited(SupabaseService.syncProgress(
        focusMinutesToday: closingFocus,
        blocksToday: closingBlocks,
        distractionsToday: closingDistractions,
        currentStreak: closingStreak,
        detoxDays: closingLifeDays,
        dayKey: closedDay,
        force: true,
      ));
    }
  }

  /// Auditoría FINAL del día que cierra: rango completo del día de
  /// vigilia al que pertenece el estado de fuga actual. Los agregados
  /// de UsageStats sobreviven semanas: aunque nos maten a medianoche,
  /// la fuga queda registrada y se cobra al día siguiente.
  Future<void> _runNotarioFinalAudit() async {
    try {
      final day = _fugaStateDay;
      if (day == null) return;
      if (!await NotarioService.hasPermission()) {
        debugPrint('Fuego/Notario: sin permiso de uso — día cerrado sin '
            'auditoría (degradación honesta: testigo sigue protegiendo '
            'la liga en tiempo real).');
        return;
      }
      final start = DateTime(day.year, day.month, day.day, 4);
      var end = start.add(const Duration(days: 1));
      final now = DateTime.now();
      if (end.isAfter(now)) end = now;
      final audit = await NotarioService.auditRange(
        startMs: start.millisecondsSinceEpoch,
        endMs: end.millisecondsSinceEpoch,
        restrictedPackages: _auditRestrictedApps,
        passSeconds: _passSecondsToday,
      );
      if (NotarioService.isFuga(audit)) {
        _fugaToday = true;
        final fugaS =
            (((audit?['fugaMs'] as num?) ?? 0) / 1000).round();
        debugPrint('Fuego/Notario: FUGA confirmada al cierre del día '
            '($fugaS s de enemiga fuera de puertas).');
      }
    } catch (_) {}
  }

  /// Auditoría de MITAD de día (cada 3h + al abrir el día): caza fugas
  /// temprano para que el aviso de «racha en riesgo» llegue el mismo día.
  Future<void> _runMidDayAudit() async {
    try {
      final today = _today();
      // Solo auditar si el estado ya corresponde a hoy (el cierre del
      // día anterior pendiente se resuelve en onFirstUnlock primero).
      if (_fugaStateDay == null || !_isSameDay(_fugaStateDay!, today)) {
        return;
      }
      if (!await NotarioService.hasPermission()) return;
      final start = DateTime(today.year, today.month, today.day, 4);
      final audit = await NotarioService.auditRange(
        startMs: start.millisecondsSinceEpoch,
        endMs: DateTime.now().millisecondsSinceEpoch,
        restrictedPackages: _auditRestrictedApps,
        passSeconds: _passSecondsToday,
      );
      if (NotarioService.isFuga(audit)) {
        await onFugaDetected();
      }
    } catch (_) {}
  }

  /// v4.3.0: el notario detectó fuga HOY (>60s de enemiga fuera de las
  /// puertas oficiales). Día 1 = AVISO: la racha está EN RIESGO (viva).
  /// Si mañana también hay fuga, muere al cierre (regla de los 2 días).
  Future<void> onFugaDetected() async {
    if (_fugaToday) return; // ya avisado
    _fugaToday = true;
    debugPrint('Fuego/Notario: FUGA detectada — racha EN RIESGO '
        '(consecutivos: ${_fugaConsecutiveDays + 1}).');
    await _persist();
    notifyListeners();
  }

  /// v4.3.0: gancho de test para el cierre del día (privado en producción).
  @visibleForTesting
  Future<void> evaluateClosedDayForTest(DateTime today) =>
      _evaluateClosedDay(today);

  Future<void> onFrictionBattleWon() async {
    final reward = (_frictionBaseReward * currentMultiplier).round();
    _intensity = (_intensity + reward).clamp(1, 100);
    _addWeekFire(reward); // D6: cuenta para la liga.
    _addTodayFire(reward); // v4.9.0: cuenta para el cierre de guardia.
    _wallsResistedToday += 1; // v4.9.0: batalla de fricción = muro resistido.
    _wallsResistedWeek += 1;
    await _persist();
    // SYNC momento 1: al ganar una batalla de fricción.
    await syncToCloud();
    notifyListeners();
  }

  /// v4.7.0 — MOTOR RPE: el usuario RESISTIÓ en la puerta del muro
  /// («VOLVER AL FUEGO · GRATIS»). Es LA batalla de fricción del
  /// producto: el momento de máxima dopamina sana. Hasta v4.6.0 este
  /// gesto era INVISIBLE (onFrictionBattleWon era código muerto —
  /// nadie lo llamaba; bug hallado en la auditoría de v4.7.0).
  ///
  /// La economía NO varía jamás: +4 (×multiplicador) SIEMPRE.
  /// Lo que varía es el espectáculo (tier RPE — canon §13).
  /// La celebración queda RESERVADA en [pendingCelebration] para que
  /// el Home la pinte (patrón reactivo del provider).
  /// v6.9.24 (LA LEY ANTIFARMO + EL VUELO DEL TOUR): la batalla de
  /// fricción del muro. La LEY (nativa) decidió EN EL GESTO si esta
  /// batalla paga: [paysFire] llega true solo cuando el slot fue
  /// consumido (cooldown de 10 min por enemigo + 12 pagos/día — ver
  /// FireState.kt). La batalla SIEMPRE se cuenta (el cierre de guardia
  /// tiene que ser honesto); el fuego se RESERVA aquí y se paga al
  /// ATERRIZAR el vuelo ([landWallResist]) — la misma coreografía del
  /// +5 del bautismo: el número RUELA cuando el chip llega, no antes.
  Future<void> onWallResisted({bool paysFire = false, String appPackage = ''}) async {
    // 1) LA BATALLA SIEMPRE CUENTA (resistir fue real, pague o no).
    _wallsResistedToday += 1;
    _wallsResistedWeek += 1;
    if (!paysFire) {
      debugPrint('Fuego/Ley: resistencia contra ${appPackage.isEmpty ? "el muro" : appPackage} '
          '— SIN pago (cooldown o techo de la LEY ANTIFARMO). '
          'La salida honrosa sigue siendo gratis e inmediata.');
      await _persist();
      notifyListeners();
      return;
    }
    // 2) EL FUEGO SE RESERVA — el vuelo del tour lo trae.
    //    v14.52 · EL TOPE DE LA FRICCIÓN: +12/día (4 batallas × +3).
    //    La quinta resistencia del día CUENTA (muro, racha, servidor)
    //    pero no paga: la fricción es el hábito, no la mina.
    _ensureFrictionTope();
    if (_frictionFireHoy >= frictionDailyCap) {
      debugPrint('Fuego/Ley: batalla de ${appPackage.isEmpty ? "el muro" : appPackage} '
          '— SIN pago (tope diario de fricción +$frictionDailyCap ya cobrado).');
      pendingWallResist = null;
      await _persist();
      notifyListeners();
      return;
    }
    final reward = (_frictionBaseReward * currentMultiplier).round();
    // v17.7 · EL TOPE ES UNA VERDAD, NO UNA INTENCIÓN (auditoría I3):
    // el guard viejo comparaba ANTES de sumar — con el multiplicador
    // del Modo Difícil (1,5×) el último pago podía cruzar el tope
    // (5+5+5 = 15 > 12). El pago se CLAVA al hueco que queda: la
    // fricción es el hábito, jamás la mina.
    // v17.8.0 · LA MISMA LEY DEL CLAMP SEGURO (auditoría adversarial):
    // la cota superior jamás cruza el 0 — un `_frictionFireHoy`
    // restaurado fuera de rango ya no puede lanzar ArgumentError.
    final huecoFric = (frictionDailyCap - _frictionFireHoy).clamp(0, frictionDailyCap);
    final rewardFinal = reward.clamp(0, huecoFric);
    _frictionFireHoy += rewardFinal;
    _persistFrictionTope();
    pendingWallResist = rewardFinal;
    debugPrint('Fuego/Ley: batalla de ${appPackage.isEmpty ? "el muro" : appPackage} '
        'paga +$reward — vuelo del tour reservado.');
    notifyListeners();
  }

  /// v6.9.24: el premio pendiente del VUELO (lo lee el Home para
  /// montar la overlay del tour; se limpia al aterrizar).
  int? pendingWallResist;

  // ══════════════════════════════════════════════════════════════
  // v14.33 · EL AMANECER — la cosecha congelada de la noche.
  //
  // El Director lo pidió letra por letra: «el fuego de la mañana no
  // tiene que estar ya subido. Tiene que estar congelado y para
  // activarlo tiene que pulsar el fuego con el punto rojo». La
  // cosecha se calcula UNA vez por día de vigilia (al primer arranque
  // del día nuevo), vive CONGELADA en disco (sobrevive a la muerte
  // del proceso) y SOLO se suma cuando la cinemática la cobra.
  //
  // LA ECONOMÍA v14.34 (orden directa del Director — LEY DEL
  // ESFUERZO HONESTO):
  //   · HORAS SIN MÓVIL: +1 fuego/hora, SIN LÍMITE — toda hora
  //     lejos del móvil paga, la noche entera incluida. El tope de
  //     +4 de la v14.33 moría hoy: castigaba justo al que más
  //     durmió lejos del móvil. La llama conserva su tope de 100
  //     (el bien escaso intacto); lo que se quita es el techo de la
  //     COSECHA, no el de la llama.
  //   · EL MONJE DE AYER: +2 si ayer hubo sesión (plano, 1/día).
  //   · LA RACHA VIVA: +1 si la racha amaneció con vida.
  //
  // EL VOLVER v14.34 · LA RULETA DEL ALMA (RPE — orden directa del
  // Director: «haz la recompensa de volver al fuego variable»): la
  // conexión neuronal se refuerza con un PROGRAMA DE RAZÓN VARIABLE
  // (Skinner) — el refuerzo más resistente a la extinción que existe
  //   · 42 % → +1 BRASA · 24 % → +2 ASCUA · 17 % → +3 LLAMA
  //   · 10 % → +5 FUEGO ·  5 % → +8 HORNO ·  2 % → +12 PLENA
  //   (EV ≈ 2,55: volver paga MENOS que la batalla de fricción +4 —
  //   volver es un hábito, no una hazaña). Antifarmeo: tope de 3
  //   tiradas/día PERSISTIDO en disco (matar el proceso no lo
  //   reinicia) y la PLENA solo cae 1 vez al día (escasez=memoria).
  // ══════════════════════════════════════════════════════════════
  static const amanecerBonoMonje = 2;
  static const amanecerBonoRacha = 1;
  static const amanecerMaxVolverDia = 3;

  /// v14.34 · LA RULETA DEL VOLVER — tabla canónica (premio → %).
  /// El orden de inserción ES el orden de la tirada (acumulativo
  /// descendente): 42/24/17/10/5/2 suma 100 exacto.
  static const Map<int, int> volverTabla = {
    1: 42, // BRASA
    2: 24, // ASCUA
    3: 17, // LLAMA
    5: 10, // FUEGO
    8: 5, // HORNO
    12: 2, // PLENA — el jackpot del día
  };

  /// Umbral de la PLENA (8 y 12): una sola al día, como el jackpot.
  static const int volverPlenaMin = 8;

  /// El RNG de la ruleta (semillable en tests vía la tabla pública).
  static final math.Random _rngVolver = math.Random();

  int _volverPremiosHoy = 0;
  DateTime? _volverPremiosDia;

  /// ¿Cayó ya la PLENA hoy? (v14.34 — escasez del jackpot).
  bool _plenaVolverHoy = false;

  /// v14.41 · La última vida conocida (la pausa que cerró el día) —
  /// la semilla de las horas reales de la simulación.
  int? _prefsVidaAmanecer;

  /// ¿Hay cosecha congelada esperando su deshielo?
  bool get amanecerPendiente => _amanecerCosecha != null;

  /// La cosecha congelada (para la cinemática).
  AmanecerCosecha? get amanecerCosecha => _amanecerCosecha;
  AmanecerCosecha? _amanecerCosecha;

  /// v14.33 · La casa se durmió — la última vida conocida es la
  /// semilla de las «horas sin móvil» del alba.
  void noteAppPausa() {
    try {
      SharedPreferences.getInstance().then((p) async {
        await p.setInt(
            'fuego.amanecer.vida', DateTime.now().millisecondsSinceEpoch);
      });
    } catch (_) {}
  }

  /// EL ALBA: se llama UNA vez por arranque (tras _load). Congela la
  /// cosecha del día nuevo (o restaura la que ya esperaba en disco).
  Future<void> revisarAmanecer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hoy = _today();

      // 1 · ¿Una cosecha congelada esperaba en el disco? (el proceso
      //     murió antes del deshielo) — se restaura TAL CUAL.
      final pendienteJson = prefs.getString('fuego.amanecer.pendiente');
      if (pendienteJson != null && pendienteJson.isNotEmpty) {
        // v15.1.0 (§5 MISIÓN · AISLAMIENTO DE LA SIM): una cosecha
        // DEMO solo revive si el modo prueba sigue encendido; si no,
        // se descarta en silencio (antes: un proceso muerto dejaba
        // la cosecha de PRUEBA como pendiente REAL en el arranque).
        final pendiente = _leerCosecha(pendienteJson);
        final modoPrueba = prefs.getBool('amanecer.test') == true;
        if (pendiente != null && (!pendiente.demo || modoPrueba)) {
          _amanecerCosecha = pendiente;
          notifyListeners();
          return;
        }
        if (pendiente != null && pendiente.demo && !modoPrueba) {
          try {
            await prefs.remove('fuego.amanecer.pendiente');
          } catch (_) {}
        }
      }

      // 2 · ¿Ya amaneció hoy? (una cosecha nueva por día de vigilia).
      final ultimoDiaMs = prefs.getInt('fuego.amanecer.dia') ?? 0;
      final ultimoDia = ultimoDiaMs == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(ultimoDiaMs);
      if (ultimoDia != null && _isSameDay(ultimoDia, hoy)) {
        // Sin cosecha nueva… salvo que el MODO PRUEBA lo pida (el
        // toggle de Ajustes: el Director quiere VERLO cada arranque).
        if (prefs.getBool('amanecer.test') == true) {
          _congelar(_cosechaPrueba(), prefs);
          notifyListeners();
        }
        return;
      }
      await prefs.setInt(
          'fuego.amanecer.dia', hoy.millisecondsSinceEpoch);

      // 3 · LA COSECHA DE VERDAD.
      final cosecha = await _calcularCosecha(prefs, hoy);
      if (cosecha.lineas.isNotEmpty) {
        _congelar(cosecha, prefs);
        notifyListeners();
      }
    } catch (_) {
      // El amanecer JAMÁS rompe el arranque.
    }
  }

  void _congelar(AmanecerCosecha c, SharedPreferences prefs) {
    _amanecerCosecha = c;
    try {
      prefs.setString('fuego.amanecer.pendiente', _escribirCosecha(c));
    } catch (_) {}
  }

  AmanecerCosecha? _leerCosecha(String json) {
    try {
      final d = jsonDecode(json);
      if (d is! Map) return null;
      final lineas = <AmanecerLinea>[];
      for (final l in (d['l'] as List? ?? [])) {
        lineas.add(AmanecerLinea(
          l['e'].toString(),
          l['v'].toString(),
          (l['f'] as num).toInt(),
          epilogo: l['p'] == true, // v14.41 · el epílogo sobrevive al disco
        ));
      }
      return AmanecerCosecha(lineas, (d['t'] as num).toInt(),
          demo: d['d'] == true, progreso: d['g']?.toString());
    } catch (_) {
      return null;
    }
  }

  String _escribirCosecha(AmanecerCosecha c) => jsonEncode({
        'l': c.lineas
            .map((l) => {'e': l.etiqueta, 'v': l.valor, 'f': l.fuego,
              'p': l.epilogo})
            .toList(),
        't': c.total,
        'd': c.demo,
        'g': c.progreso, // v14.46 · el progreso del camino, en disco
      });

  /// v14.34 · LEY DEL ESFUERZO HONESTO: las horas sin móvil pagan
  /// SIN LÍMITE (orden directa del Director) — desde la última vida
  /// conocida (la pausa de anoche) hasta ahora, TODA hora lejos del
  /// móvil vale +1. El tope de +4 de la v14.33 moría hoy: castigaba
  /// justo al que más durmió lejos del móvil. La llama sigue con su
  /// tope de 100 — lo que viaja a la LIGA es el esfuerzo real.
  Future<AmanecerCosecha> _calcularCosecha(
      SharedPreferences prefs, DateTime hoy) async {
    final lineas = <AmanecerLinea>[];

    // · HORAS SIN MÓVIL (la noche: desde la última vida hasta el alba).
    final vidaMs = prefs.getInt('fuego.amanecer.vida') ?? 0;
    _prefsVidaAmanecer = vidaMs;
    if (vidaMs > 0) {
      final vida = DateTime.fromMillisecondsSinceEpoch(vidaMs);
      final horas = DateTime.now().difference(vida).inHours;
      // Solo la noche de verdad: la última vida fue ANTES de hoy.
      if (horas >= 1 && vida.isBefore(hoy)) {
        // v14.47 · DIRECTO — «horas sin abrir el móvil», la frase
        // del Director, sin recortar.
        lineas.add(
            AmanecerLinea('HORAS SIN ABRIR EL MÓVIL', '$horas h', horas));
      }
    }

    // · EL MONJE DE AYER (hubo sesión: +2, plano, 1/día).
    try {
      final mJson = prefs.getString('fuego.amanecer.monje');
      if (mJson != null) {
        final m = jsonDecode(mJson);
        if (m is Map && (m['min'] as num? ?? 0) > 0) {
          // v14.47 · «es lo mismo que el monje» — las horas de foco
          // SON el monje: una sola línea, directa.
          lineas.add(AmanecerLinea(
              'HORAS DE FOCO', '${((m['min'] as num) / 60).round()} h',
              amanecerBonoMonje));
        }
      }
    } catch (_) {}

    // · LA RACHA VIVA (amaneció con vida: +1).
    if (_streakDays > 0) {
      lineas.add(
          AmanecerLinea('LA RACHA SIGUE VIVA', '$_streakDays días',
              amanecerBonoRacha));
    }

    // · v14.41 · EL EPÍLOGO — lo que AYER se ganó EN VIVO (batallas,
    // foco, la ruleta del volver), contado como relato y cobrado en
    // su momento: la historia completa, sin pagar dos veces.
    try {
      final aJson = prefs.getString('fuego.ayer');
      if (aJson != null && aJson.isNotEmpty) {
        final a = jsonDecode(aJson);
        if (a is Map) {
          final activo = (((a['f'] as num? ?? 0) - (a['a'] as num? ?? 0))
                  .clamp(0, 100000))
              .toInt();
          if (activo > 0) {
            final batallas = (a['b'] as num? ?? 0).toInt();
            final focoMin = (a['m'] as num? ?? 0).toInt();
            final tiradas = (a['v'] as num? ?? 0).toInt();
            final piezas = <String>[];
            if (batallas > 0) {
              piezas.add('$batallas batalla${batallas == 1 ? '' : 's'}');
            }
            if (focoMin >= 30) {
              piezas.add(
                  '${(focoMin / 60).toStringAsFixed(focoMin % 60 == 0 ? 0 : 1)} h de foco');
            }
            if (tiradas > 0) {
              piezas.add('$tiradas volver${tiradas == 1 ? '' : 'es'}');
            }
            if (piezas.isNotEmpty) {
              lineas.add(AmanecerLinea('AYER EN VIVO',
                  piezas.join(' · ') + ' · +$activo',
                  0, epilogo: true));
            }
          }
        }
      }
    } catch (_) {}

    final total = lineas.fold<int>(0, (s, l) => s + l.fuego);
    // v14.46 · EL PROGRESO DEL CAMINO — también en el alba real.
    lineas.add(AmanecerLinea(
        'DESDE QUE EMPEZASTE', 'día $diaDelCamino de tu camino', 0,
        epilogo: true));
    return AmanecerCosecha(lineas, total,
        progreso: 'DÍA $diaDelCamino DE TU CAMINO · RACHA '
            '${_streakDays < 1 ? 1 : _streakDays} DÍAS');
  }

  /// El MODO PRUEBA (el toggle de Ajustes — para VERLO, no para
  /// contarlo): una noche perfecta de mentira, marcada · PRUEBA.
  AmanecerCosecha _cosechaPrueba() => const AmanecerCosecha([
        AmanecerLinea('HORAS SIN ABRIR EL MÓVIL', '9 h', 9),
        AmanecerLinea('HORAS DE FOCO', '1 h', 2),
        AmanecerLinea('LA RACHA SIGUE VIVA', '12 días', 1),
      ], 12, demo: true);

  /// v14.39 · LA NOTIFICACIÓN DEL FUEGO (SIMULACIÓN · TEMPORAL) —
  /// congela la cosecha de UN DÍA DE EJEMPLO con la economía real
  /// y enciende el punto de sangre: el ritual completo (cinemática
  /// + vuelo + rodillo) con el rótulo «EL FUEGO DEL DÍA». El cobro
  /// es de verdad (como el PROBAR de siempre: la dopamina también
  /// se prueba). Fácil de quitar: este método + el caso
  /// 'simularFuego' del puente + la fila r106.
  void forzarAmanecerNotificacion({bool sim = false}) {
    // v14.59 · RE-ARME LIMPIO — si un teatro anterior sigue vivo,
    // la verdad vuelve ANTES de armar el nuevo (si no, el segundo
    // snapshot nacería contaminado por los fuegos del primero y la
    // reversión dejaría parte del teatro permanente). Repetir la
    // simulación mil veces = estado siempre limpio.
    if (sim) cerrarTeatroSimAmanecer();
    final c = _cosechaNotificacion();
    _amanecerCosecha = c;
    // v14.58 · P7.1 · SIM = TEATRO AISLADO — el pendiente NO vive
    // en el disco (la muerte del proceso no puede cobrar una
    // demo) y el cobro se revierte a los 90 s (ver landAmanecer).
    _amanecerSimTeatro = sim;
    if (!sim) {
      try {
        SharedPreferences.getInstance().then((p) async {
          await p.setString('fuego.amanecer.pendiente', _escribirCosecha(c));
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  /// v14.58 · P7.1 · EL TEATRO DEL AMANECER SIMULADO — el mismo
  /// patrón de la sim de horas (v14.56): el vuelo y el rodillo se
  /// ven COMPLETOS, pero el cobro vive sólo en memoria y a los
  /// 90 s (o al pausar la app) la verdad vuelve. Nada llega al
  /// disco ni a la nube; el marcador en disco restaura el saldo
  /// si el proceso muere a medias.
  static const _kSimAmanecer = 'fuego.sim_amanecer';
  bool _amanecerSimTeatro = false;
  Map<String, Object?>? _simAmanecer;
  Timer? _simAmanecerT;

  void _aplicarSimAmanecer(Map<String, dynamic> s) {
    _intensity = ((s['intensity'] as num?)?.toInt() ?? _intensity).clamp(1, 100);
    _fireGainedToday = (s['today'] as num?)?.toInt() ?? _fireGainedToday;
    _fireGainedThisWeek =
        (s['week'] as num?)?.toInt() ?? _fireGainedThisWeek;
  }

  void _simAmanecerVolver() {
    final s = _simAmanecer;
    _simAmanecer = null;
    _simAmanecerT?.cancel();
    _simAmanecerT = null;
    _amanecerSimTeatro = false;
    if (s != null) _aplicarSimAmanecer(s);
    try {
      SharedPreferences.getInstance()
          .then((p) async => await p.remove(_kSimAmanecer));
    } catch (_) {}
    notifyListeners();
  }

  /// El ciclo de vida manda: si el usuario se va con el teatro
  /// vivo, la verdad vuelve YA.
  void cerrarTeatroSimAmanecer() {
    if (_simAmanecer != null) _simAmanecerVolver();
  }

  Future<void> _restaurarSimAmanecerAlNacer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSimAmanecer);
      if (raw == null || raw.isEmpty) return;
      final s = jsonDecode(raw);
      if (s is Map<String, dynamic> && s.isNotEmpty) {
        _aplicarSimAmanecer(s);
      }
      await prefs.remove(_kSimAmanecer);
    } catch (_) {}
  }

  /// v14.62 · §F el marcador del test ±5: si el proceso murió con
  /// el teatro vivo, la verdad vuelve al nacer (el patrón del
  /// amanecer simulado, probado).
  Future<void> _restaurarDevTestAlNacer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kDevTest);
      if (raw == null || raw.isEmpty) return;
      final s = jsonDecode(raw);
      if (s is Map<String, dynamic> && s.isNotEmpty) {
        _aplicarSimAmanecer(s);
      }
      await prefs.remove(_kDevTest);
    } catch (_) {}
  }

  /// El día de ejemplo: la economía de verdad, contada como el
  /// Director la pidió («un ejemplo de cómo sumaría los fuegos
  /// ganados en el día»).
  AmanecerCosecha _cosechaNotificacion() {
    const batallas = 3; // un día de fricción honesta
    final batallasFuego = batallas * FireEconomy.frictionBaseReward;
    // v14.41 · LAS HORAS DE VERDAD — «que lo simule de verdad, como
    // si fuera la primera vez que abres el móvil el día siguiente»:
    // la línea de HORAS SIN MÓVIL usa las horas reales desde la
    // última vida conocida (si hay una noche honesta); si no, el
    // ejemplo de las 7 h de siempre.
    var horasNoche = 7;
    final vidaMs = _prefsVidaAmanecer ?? 0;
    if (vidaMs > 0) {
      final h = (DateTime.now().millisecondsSinceEpoch - vidaMs) ~/ 3600000;
      if (h >= 1) horasNoche = h.clamp(1, 12);
    }
    // v14.47 · DIRECTO — «horas sin abrir el móvil más horas de
    // foco, que es lo mismo que el monje»: una línea por concepto,
    // sin duplicar foco/monje y sin adornos. El monje vive DENTRO de
    // las horas de foco (su bono suma ahí).
    final lineas = [
      AmanecerLinea('HORAS SIN ABRIR EL MÓVIL', '$horasNoche h', horasNoche),
      // la economía real: +2 por cada 10 min de foco, + el bono del
      // monje de ayer (1 h de monje = la línea entera).
      const AmanecerLinea('HORAS DE FOCO', '1 h', 12 + amanecerBonoMonje),
      AmanecerLinea('BATALLAS', '$batallas ganadas', batallasFuego),
      const AmanecerLinea('EL VOLVER', '3 resistidas', 8),
    ];
    final total = lineas.fold<int>(0, (s, l) => s + l.fuego);
    // v14.46 · EL PROGRESO — la línea del camino (relato, no suma:
    // el camino ya está pagado en las noches de ayer).
    lineas.add(AmanecerLinea(
        'DESDE QUE EMPEZASTE', 'día $diaDelCamino de tu camino', 0,
        epilogo: true));
    return AmanecerCosecha(lineas, total,
        demo: true,
        titulo: 'EL FUEGO DEL DÍA',
        progreso: 'DÍA $diaDelCamino DE TU CAMINO · RACHA '
            '${_streakDays < 1 ? 1 : _streakDays} DÍAS');
  }

  /// v15.0.1 · §5 · APAGAR LA SIMULACIÓN SIN COBRO: retira la
  /// cosecha armada por el toggle de Ajustes (o por el arranque en
  /// modo prueba) y limpia el pendiente del disco — el apagado del
  /// simulador JAMÁS deja estado residual (ni fuego fantasma, ni
  /// ritual a medias). El amanecer real de mañana no se toca.
  void cancelarAmanecerPrueba() {
    _amanecerCosecha = null;
    try {
      SharedPreferences.getInstance()
          .then((p) async => await p.remove('fuego.amanecer.pendiente'));
    } catch (_) {}
    notifyListeners();
  }

  /// v14.33 · MODO PRUEBA: congelar YA la cosecha de muestra (lo
  /// usan el toggle de Ajustes al siguiente arranque y los tests).
  void forzarAmanecerPrueba() {
    _amanecerCosecha = _cosechaPrueba();
    try {
      SharedPreferences.getInstance().then((p) async {
        await p.setString(
            'fuego.amanecer.pendiente', _escribirCosecha(_cosechaPrueba()));
      });
    } catch (_) {}
    notifyListeners();
  }

  /// EL DESHIELO: la cinemática clavó su rodillo — la cosecha se paga
  /// AHORA (y solo ahora). El relevo del rodillo es invisible.
  Future<void> landAmanecer() async {
    // v14.58 · P7.1 · SIM = TEATRO — el rodillo rueda y el número
    // sube delante del Director, pero es la demo: a los 90 s la
    // verdad vuelve (el patrón probado de la sim de horas).
    if (_amanecerSimTeatro) {
      final c = _amanecerCosecha;
      _amanecerCosecha = null;
      _amanecerSimTeatro = false;
      if (c != null && c.total > 0) {
        _simAmanecer = {
          'intensity': _intensity,
          'today': _fireGainedToday,
          'week': _fireGainedThisWeek,
        };
        _intensity = (_intensity + c.total).clamp(1, 100);
        _addWeekFire(c.total);
        _addTodayFire(c.total);
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
              _kSimAmanecer, jsonEncode(_simAmanecer));
        } catch (_) {}
        _simAmanecerT?.cancel();
        _simAmanecerT = Timer(const Duration(seconds: 90), _simAmanecerVolver);
      }
      notifyListeners();
      return;
    }
    // v14.41 · LA MARCA DEL AMANECER — lo que el alba paga HOY queda
    // marcado (para que el epílogo de mañana no lo cuente como
    // «en vivo»: fue cosecha, no batalla).
    try {
      final _marcarAmanecer = _amanecerCosecha?.total ?? 0;
      SharedPreferences.getInstance().then((p) async {
        await p.setInt('fuego.amanecer.cobrado',
            (p.getInt('fuego.amanecer.cobrado') ?? 0) + _marcarAmanecer);
      });
    } catch (_) {}
    final c = _amanecerCosecha;
    if (c == null) return;
    _amanecerCosecha = null;
    if (c.total > 0) {
      _intensity = (_intensity + c.total).clamp(1, 100);
      _addWeekFire(c.total);
      _addTodayFire(c.total);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('fuego.amanecer.pendiente');
    } catch (_) {}
    await _persist();
    await syncToCloud();
    notifyListeners();
  }

  /// v14.34 · EL VOLVER CON PREMIO — LA RULETA DEL ALMA: no usar el
  /// pase se premia con una TIRADA variable (RPE — orden directa
  /// del Director: «haz la recompensa de volver al fuego variable,
  /// rpe de dopamina»). El programa de razón variable es el
  /// refuerzo más resistente a la extinción que existe (Skinner) y
  /// aquí empuja HACIA no usar el pase — la inversión moral de la
  /// tragaperras. La tirada viaja con EL VUELO del fuente (el chip
  /// que rueda el número como el tragaperras del bautismo — la
  /// animación original del Spelldai que pidió el Director).
  /// Antifarmeo: tope 3 tiradas/día PERSISTIDO y PLENA 1/día.
  Future<void> onPassDeclined(String fuente) async {
    final hoy = _today();
    if (_volverPremiosDia == null || !_isSameDay(_volverPremiosDia!, hoy)) {
      _volverPremiosDia = hoy;
      _volverPremiosHoy = 0;
      _plenaVolverHoy = false;
    }
    if (_volverPremiosHoy >= amanecerMaxVolverDia) {
      debugPrint('Fuego/Volver: ($fuente) sin premio — tope diario '
          'alcanzado (la conexión neuronal no es un casino).');
      return;
    }
    _volverPremiosHoy++;
    final premio = tirarVolver();
    // v14.34: el contador vive en disco — reiniciar el móvil no
    // reabre la ruleta (antifarmeo de verdad).
    try {
      final rprefs = await SharedPreferences.getInstance();
      await rprefs.setInt('fuego.volver.hoy', _volverPremiosHoy);
      await rprefs.setInt(
          'fuego.volver.dia', hoy.millisecondsSinceEpoch);
      await rprefs.setBool('fuego.volver.plena', _plenaVolverHoy);
    } catch (_) {}
    debugPrint('Fuego/Volver: tirada ($fuente) · +$premio — el vuelo nace.');
    // v14.41 · LOS VOLVERES ACUMULAN — si un vuelo ya esperaba (dos
    // VOLVERES seguidos sin pasar por la casa, p. ej. carta + hoja),
    // el premio nuevo SE SUMA al pendiente: un solo vuelo, todo el
    // fuego. Antes el segundo premio sobrescribía al primero y el
    // fuego se perdía en silencio.
    pendingWallResist = (pendingWallResist ?? 0) + premio;
    await _persist();
    notifyListeners();
  }

  /// v14.34 · LA TIRADA — acumulativo sobre la tabla canónica. La
  /// PLENA (+8/+12) solo puede caer UNA vez al día: si ya cayó, se
  /// degrada a la escalera inmediatamente inferior (el día no tiene
  /// dos jackpot: la escasez es la memoria — regla pico-final).
  @visibleForTesting
  int tirarVolver({math.Random? rng}) {
    var r = (rng ?? _rngVolver).nextInt(100);
    var premio = 1;
    for (final e in volverTabla.entries) {
      if (r < e.value) {
        premio = e.key;
        break;
      }
      r -= e.value;
    }
    if (premio >= volverPlenaMin) {
      if (_plenaVolverHoy) {
        premio = premio >= 12 ? 5 : 3; // degradada: hoy ya no hay PLENA
      } else {
        _plenaVolverHoy = true;
      }
    }
    return premio;
  }

  /// v6.9.24: EL ATERRIZAJE — el chip llegó: EL NÚMERO RUELA. La
  /// overlay del tour la llama justo al apagarse el rodillo (el
  /// mismo patrón atómico de landWelcomeBonus: la percepción del
  /// premio y la economía real viajan juntas, sin flicker).
  Future<void> landWallResist() async {
    final reward = pendingWallResist;
    if (reward == null || reward <= 0) return;
    pendingWallResist = null;
    _intensity = (_intensity + reward).clamp(1, 100);
    _addWeekFire(reward); // D6: cuenta para la liga.
    _addTodayFire(reward); // v4.9.0: cuenta para el cierre de guardia.
    await _persist();
    // SYNC momento 1: al ganar una batalla de fricción.
    await syncToCloud();
    notifyListeners();
  }

  Future<void> onFocusBlockCompleted(int durationMinutes) async {
    // v17.7 · este camino hoy es código muerto (nadie lo llama: la
    // sesión de monje vive en onMonkSessionCompleted) pero SI
    // alguien lo revive, la ley del tope (+60/día) ya vive aquí —
    // no existe camino que pague fuera del techo (auditoría L18).
    _ensureMonkTope();
    final base =
        (durationMinutes / 10.0 * _focusBaseRewardPer10Min).round();
    // v17.7.1 · FIX BUILD: .round() devuelve int del producto double
    // (la misma regla de las líneas 2400/3151) y el tope L18 clava.
    // v17.8.0 · EL CLAMP INVERTIDO, CURADO (mandato §8/§11 · auditoría
    // adversarial): si `_monkFireHoy` se restaurara POR ENCIMA del
    // tope (prefs corruptas, tope rebajado), `clamp(0, negativo)`
    // lanza `ArgumentError` — la excepción que mataba el pago en
    // silencio. La cota superior se calcula SIN poder cruzar el 0.
    final huecoMonje = (monkDailyFireCap - _monkFireHoy).clamp(0, monkDailyFireCap);
    final reward = (base * currentMultiplier).round().clamp(0, huecoMonje);
    _monkFireHoy += reward;
    await _persistMonkTope();
    _intensity = (_intensity + reward).clamp(1, 100);
    _addWeekFire(reward); // D6: cuenta para la liga.
    _addTodayFire(reward); // v4.9.0: cuenta para el cierre de guardia.
    _focusMinutesToday += durationMinutes; // v4.9.0: minutos que regresaron.
    await _persist();
    // SYNC momento 2: al completar un bloque de enfoque.
    await syncToCloud();
    notifyListeners();
  }

  // ─── v4.7.0 — MOTOR RPE: la celebración reservada ────────────────

  /// La celebración pendiente que el Home debe pintar (reactivo:
  /// notifyListeners → el build del home monta la overlay). La
  /// overlay la consume al terminar.
  RpeOutcome? pendingCelebration;

  /// Reserva la celebración (si la tirada no está en cooldown) y
  /// avisa al Home para que la pinte.
  void _reserveCelebration(RpeOutcome? outcome) {
    if (outcome == null) {
      debugPrint('Fuego/RPE: cooldown — espectáculo acallado '
          '(el premio YA está pagado).');
      return;
    }
    debugPrint('Fuego/RPE: tier ${outcome.tier.label} '
        '(jitter ${outcome.delayMs} ms, ${outcome.occasion}).');
    pendingCelebration = outcome;
    notifyListeners();
  }

  /// El Home terminó de celebrar: liberar el escenario.
  void consumePendingCelebration() {
    if (pendingCelebration == null) return;
    pendingCelebration = null;
    notifyListeners();
  }

  /// v4.7.0 — RPE para el BLOQUE DE ENFOQUE: la sesión de Modo Monje
  /// completada (el premio ya lo pagó onMonkSessionCompleted con la
  /// economía FIJA monkRewardFor: 15 min→+4 · 30→+10 · 45→+18 · 60→+30).
  /// Esto SOLO reserva el teatro variable — el segundo momento sano
  /// de recompensa del canon (bloque +N).
  void celebrateFocusReward(int rewardAmount) {
    if (rewardAmount <= 0) return;
    _reserveCelebration(
      RpeService.roll(amount: rewardAmount, occasion: 'monje'),
    );
  }

  Future<void> onStreakMaintained() async {
    final today = _today();
    if (_lastStreakDay != null && _isSameDay(_lastStreakDay!, today)) return;
    _lastStreakDay = today;
    // v4.3.0 (FASE BLINDAJE) — REGLA DE CONGELAMIENTO:
    // La racha solo AVANZA si el día que cerró fue limpio y testificado.
    //   • Día sin testigo (escudo apagado) → CONGELADA: no avanza, no muere.
    //   • Día de fuga → el día no cuenta como limpio (tampoco avanza).
    // Excepción: racha 0 (primera vez o tras muerte) → siempre puede
    // empezar: nadie arranca congelado.
    final canGrow = _streakDays == 0 || _lastClosedDayClean;
    if (!canGrow) {
      debugPrint('Fuego: racha CONGELADA en $_streakDays '
          '(día sin testigo o con fuga — no avanza, no muere).');
      await _persist();
      notifyListeners();
      return;
    }
    // v4.5.0 (D5) — REENCENDIDO AUTOMÁTICO: el primer día limpio tras la
    // rotura recoge las brasas (si la ventana de 48 h sigue viva) y la
    // racha RENACE de ellas — nunca desde 0.
    if (brasasVivas) {
      debugPrint('Fuego/Brasas: día limpio — la racha RENACE de '
          '$_brasaCount brasas.');
      _streakDays = _brasaCount;
      _brasaCount = 0;
      _brasaWindowEnds = null;
    }
    _streakDays += 1;
    final bonus = (_streakBaseBonus * currentMultiplier).round();
    _intensity = (_intensity + bonus).clamp(1, 100);
    // D6: la racha pagada suma a la semana de la liga.
    _addWeekFire(bonus);
    _addTodayFire(bonus); // v4.9.0: cuenta para el cierre de guardia.
    // v4.9.0 «LA ASCENSIÓN»: ¿se cruzó un umbral de rango? Sello
    // perpetuo + ceremonia encolada (persistida: si el proceso muere
    // antes del teatro, el pico se paga igual — peak-end inviolable).
    try {
      RankService.instance.onStreakAdvanced(_streakDays, today);
    } catch (_) {}
    // D5 — ceremonia del +5: hoy la racha amaneció viva.
    _streakCelebratedDay = today;
    await _persist();
    notifyListeners();
  }

  Future<void> onStreakBroken() async {
    _streakDays = 0;
    _intensity = (_intensity - _streakBreakPenalty).clamp(1, 100);
    await _persist();
    notifyListeners();
  }

  Future<void> onCedeToTemptation() async {
    _streakDays = 0;
    _intensity = (_intensity - _cedePenalty).clamp(1, 100);
    await _persist();
    notifyListeners();
  }

  // ─── v4.5.0 (S3 EL JUEGO): BRASAS, SEMANA, LIGA, PORQUÉ ──────────

  /// D5 — La regla de los 2 días ejecutó la rotura. La racha NO cae al
  /// precipicio: deja brasas (25 % redondeado ARRIBA) con ventana de
  /// 48 h… salvo que exista BRASA GUARDADA (semana perfecta): esa se
  /// consume sola y la racha SOBREVIVE (streak freeze, como Duolingo).
  void _breakStreakIntoBrasas() {
    if (_brasaGuardada > 0) {
      _brasaGuardada -= 1;
      debugPrint('Fuego/Brasas: BRASA GUARDADA consumida — la racha de '
          '$_streakDays días SOBREVIVE. Quedan $_brasaGuardada en reserva.');
      return; // la racha no se toca
    }
    // v4.7.0 (R6): la racha murió — el contador del CAMINO DEL MÉRITO
    // vuelve a 0 (la ventana PRO ya ganada es del usuario PARA
    // SIEMPRE: lo ganado no se confiscá).
    EntitlementService.instance.onStreakDied();
    final keep = (_streakDays * brasaKeepRatio).ceil();
    if (keep <= 0) {
      debugPrint('Fuego/Brasas: racha de $_streakDays demasiado corta — '
          'no deja brasas.');
      _streakDays = 0;
      return;
    }
    debugPrint('Fuego/Brasas: racha rota ($_streakDays días) → $keep '
        'brasas con ventana de 48 h. Vida intacta: $_lifeCleanDays.');
    _brasaCount = keep;
    _brasaWindowEnds = DateTime.now().add(brasaWindow);
    _streakDays = 0;
  }

  /// D5 — la ventana de 48 h venció: las brasas se enfrían — pero
  /// v5.14.0 «FORJA-V» conserva la MEMORIA (brasaFrias) para la
  /// PLUMA DE FÉNIX. Comportamiento heredado PRESERVADO para todo
  /// consumidor existente: brasaCount → 0, brasasVivas → false,
  /// reencenderDesdeBrasas → false. Solo la pluma sabe la verdad.
  void _expireBrasaWindow() {
    if (_brasaWindowEnds == null) return;
    if (DateTime.now().isBefore(_brasaWindowEnds!)) return;
    debugPrint('Fuego/Brasas: ventana vencida — $_brasaCount brasas frías '
        '(la PLUMA DE FÉNIX aún puede revivirlas, v5.14.0).');
    _brasaFrias = _brasaCount;
    _brasaCount = 0;
    _brasaWindowEnds = null;
  }

  /// v4.5.0 — hook de test: fuerza la expiración de la ventana y la
  /// enfriamiento de las brasas (el reloj real no se puede acelerar).
  @visibleForTesting
  void debugExpireBrasaWindowForTest() {
    if (_brasaWindowEnds == null) return;
    _brasaWindowEnds = DateTime.now().subtract(const Duration(hours: 1));
    _expireBrasaWindow();
  }

  // ─── v5.14.0 «FORJA-V» — hooks de test (el reloj no se acelera) ──

  /// Fija una racha de N días SIN ceremonia (para romperla en brasas).
  @visibleForTesting
  void debugSetStreakForTest(int days) {
    _streakDays = days;
  }

  /// Rompe la racha en brasas (el camino real de la regla de 2 días,
  /// sin esperar la evaluación nocturna). Reserva agotada primero.
  @visibleForTesting
  void debugBreakStreakForTest() {
    _breakStreakIntoBrasas();
  }

  /// Entrega plumas de Fénix sintéticas (respetando el techo).
  @visibleForTesting
  void debugGrantFeatherForTest(int n) {
    _featherCount = n.clamp(0, FireForge.maxFeathers);
  }

  /// Aplica un cosmético de forja sintético (24 h desde ahora).
  @visibleForTesting
  Future<void> debugApplyForgeCosmeticForTest(String id) async {
    if (!FireForge.cosmetics.containsKey(id)) return;
    _forgeCosmetic = id;
    _forgeCosmeticUntil =
        DateTime.now().add(FireForge.cosmeticDuration);
    await _persist();
    notifyListeners();
  }

  /// Caduca el cosmético de forja (hook de test).
  @visibleForTesting
  void debugExpireForgeCosmeticForTest() {
    _forgeCosmeticUntil = DateTime.now().subtract(const Duration(hours: 1));
  }

  /// v5.15.0 «EL BUCLE»: fija el contador de vida (días limpios de
  /// toda la vida). El ENCENDIDO solo existe cuando hay vida detrás
  /// (`_lifeCleanDays >= 1`: el día 1 es del BAUTISMO) — los tests
  /// necesitan fabricar esa herencia sin cerrar días de verdad.
  @visibleForTesting
  void debugSetLifeCleanDaysForTest(int days) {
    _lifeCleanDays = days;
  }

  /// Forja sintética: golpea el martillo con el PREMIO pedido (la
  /// contabilidad es la misma que la tirada real; el generador no
  /// se tira). Para tests de economía y de pantallas.
  @visibleForTesting
  Future<ForgeResult?> debugStrikeHammerWithPrizeForTest(
      ForgePrize prize) async {
    if (hammerStruckToday) return null;
    if (_forgeSalt == 0) _forgeSalt = 1;
    _hammerDay = _today();
    final result = ForgeResult(
      prize: prize,
      fireGain: prize == ForgePrize.comun ? 4 : 0,
      cosmeticId:
          prize == ForgePrize.raro ? FireForge.cosmetics.keys.first : '',
    );
    await _applyForgeResult(result);
    return result;
  }

  /// v4.6.0 — hook de test: vacía la BRASA GUARDADA. Las construcciones
  /// de rachas largas (semanas perfectas) la ganan en el camino y los
  /// tests del PRECIPICIO deben medir el precipice SIN reserva (el
  /// salvamento CON reserva lo cubre su propio grupo de tests).
  @visibleForTesting
  void debugDrainBrasaGuardadaForTest() {
    _brasaGuardada = 0;
  }

  /// D5 — RITUAL DE REENCENDIDO (bloque de enfoque de 10 min completado):
  /// la racha renace DESDE las brasas. Devuelve true si renació.
  Future<bool> reencenderDesdeBrasas() async {
    if (!brasasVivas) return false;
    debugPrint('Fuego/Brasas: RITUAL completado — la racha renace de '
        '$_brasaCount brasas.');
    _streakDays = _brasaCount;
    _brasaCount = 0;
    _brasaWindowEnds = null;
    // La ceremonia del día también aplica: hoy renació.
    _streakCelebratedDay = _today();
    await _persist();
    await syncToCloud();
    notifyListeners();
    return true;
  }

  /// D5 — SEMANA PERFECTA: lunes-domingo limpios y testificados suman
  /// 1 brasa de reserva (máx 1). Se evalúa cuando rueda la semana.
  /// v5.12.0 «LA LIGA»: la detección de semana nueva y la decisión de
  /// premiar viven en FireLeague (puras y testeadas).
  void _trackPerfectWeek(DateTime closedDay, {required bool clean}) {
    final week = _mondayOf(closedDay);
    if (_weekStartDate == null) {
      _weekStartDate = week;
    } else if (FireLeague.isNewerWeek(_weekStartDate!, closedDay)) {
      if (FireLeague.earnsPerfectWeekBrasa(
          weekCleanDays: _weekCleanDays, brasaGuardada: _brasaGuardada)) {
        _brasaGuardada += 1;
        debugPrint('Fuego/Brasas: SEMANA PERFECTA — brasa guardada '
            '($_brasaGuardada/$maxBrasaGuardada).');
      }
      _weekStartDate = week;
      _weekCleanDays = 0;
    }
    if (clean) _weekCleanDays += 1;
    // v14.54 · EL ESPEJO DE VERDAD: la noche limpia que el motor
    // ya contó, cuenta también para el espejo.
    if (clean) unawaited(EspejoService.registrarNocheLimpia(closedDay));
  }

  /// D6 — la semana de la LIGA rueda: cada lunes, folio en blanco.
  /// v5.12.0 «LA LIGA»: la detección de la semana nueva vive en
  /// FireLeague.isNewerWeek.
  void _rolloverLeagueWeek(DateTime closedDay) {
    final week = _mondayOf(closedDay);
    if (_fireWeek == null || FireLeague.isNewerWeek(_fireWeek!, closedDay)) {
      if (_fireWeek != null && _fireGainedThisWeek > 0) {
        debugPrint('Fuego/Liga: la semana cerró con $_fireGainedThisWeek '
            'fuego ganado. Lunes de folio en blanco.');
      }
      _fireWeek = week;
      _fireGainedThisWeek = 0;
      _wallsResistedWeek = 0; // v4.9.0: la semana nueva estrena muros.
    }
  }

  /// D6 — asegura que el delta semanal pertenece a la semana en curso.
  void _ensureLeagueWeek() {
    final week = _mondayOf(_today());
    if (_fireWeek == null || FireLeague.isNewerWeek(_fireWeek!, _today())) {
      _fireWeek = week;
      _fireGainedThisWeek = 0;
    }
  }

  /// D6 — suma fuego GANADO al delta semanal (métrica de la liga).
  void _addWeekFire(int amount) {
    if (amount <= 0) return;
    _ensureLeagueWeek();
    _fireGainedThisWeek += amount;
  }

  /// Lunes de la semana de [d].
  static DateTime _mondayOf(DateTime d) => FireCalendar.mondayOf(d);

  // ─── v4.9.0 «LA ASCENSIÓN» — helpers de ceremonias ────────────────

  /// Garantiza que las stats diarias pertenecen a HOY (proceso que
  /// murió anoche y renace hoy: reset honesto, nunca números viejos).
  void _ensureTodayStats() {
    final today = _today();
    if (_todayStatsDay == null || !_isSameDay(_todayStatsDay!, today)) {
      // v14.41 · EL LEDGER DE AYER — antes de estrenar el día, lo
      // que ayer se ganó EN VIVO (batallas, foco, ruleta, el amanecer
      // de ayer) se congela en disco: el amanecer de HOY lo cuenta
      // como epílogo («AYER EN VIVO · ya cobrado») — la historia
      // completa del día, sin pagar dos veces.
      _snapshotAyer();
      _fireGainedToday = 0;
      _wallsResistedToday = 0;
      _focusMinutesToday = 0;
      _focusBlocksToday = 0;
      _todayStatsDay = today;
    }
  }

  /// v14.41 · LA FOTO DE AYER — el día que cierra, tal cual vivió.
  void _snapshotAyer() {
    try {
      SharedPreferences.getInstance().then((p) async {
        await p.setString('fuego.ayer', jsonEncode({
          'f': _fireGainedToday,
          'b': _wallsResistedToday,
          'm': _focusMinutesToday,
          'v': _volverPremiosHoy,
          'a': p.getInt('fuego.amanecer.cobrado') ?? 0,
        }));
        await p.setInt('fuego.amanecer.cobrado', 0);
      });
    } catch (_) {}
  }

  /// v5.3.0 «EL MOTOR» — EL ROLLOVER VIVO DEL DÍA (04:00 de vigilia).
  /// BUG CAZADO: pases, intentos y apps hacheadas SOLO se reseteaban en
  /// `_load()` (arranque del proceso). Un launcher vive SEMANAS sin
  /// morir → a partir del 2º día de uptime, TODA apertura de app
  /// restringida era 4º intento (Peaje −10) y los 3 pases jamás
  /// volvían. La app se volvía injusta sola, sin que nadie hiciera
  /// nada mal. Este ensure es idempotente y barato (comparación de
  /// fechas); se llama en el desbloqueo, en cada ganancia de fuego y
  /// en cada gasto de pase/peaje — el día SIEMPRE rueda en caliente.
  void _ensureDailyCounters() {
    final today = _today();
    _ensureTodayStats();
    if (_dailyAttemptsDay == null || !_isSameDay(_dailyAttemptsDay!, today)) {
      _dailyAttempts = 0;
      _dailyAttemptsDay = today;
      _blockedAppsToday = {};
    }
    if (_passesDay == null || !_isSameDay(_passesDay!, today)) {
      _passesDay = today;
      // v17.7 · EL ROLLOVER LLEGA AL NATIVO (auditoría L11): antes
      // solo se reseteaba el contador de DART y la carta seguía
      // leyendo el bolsillo de AYER en FireState (0 pases ofrecidos
      // con 3 frescos en la casa, o 3 ofrecidos ya gastados). El
      // día que rueda, el bolsillo del guardián rueda con él.
      // (setPassesAvailable es idempotente y persiste — la carta y
      // el gate del Navegante leen la verdad del día nuevo al vuelo.)
      if (_passesUsedToday != 0) {
        _passesUsedToday = 0;
        try { AudioFadeService.setPassesAvailable(passesRemaining); } catch (_) {}
      }
    }
  }

  /// Suma fuego GANADO hoy (solo positivo: las pérdidas no existen
  /// en el cierre — el día se recuerda por lo que construiste).
  void _addTodayFire(int amount) {
    if (amount <= 0) return;
    _ensureDailyCounters();
    _fireGainedToday += amount;
  }

  /// v4.9.0 — LA LLAMA GENERATIVA: fija la semilla única de la
  /// instalación (idempotente). Se llama en el primer arranque.
  int ensureFlameSeed() {
    if (_flameSeed == 0) {
      final now = DateTime.now().microsecondsSinceEpoch;
      _flameSeed = (now % 2147483647) + 1;
      _persist();
    }
    return _flameSeed;
  }

  /// v4.9.0 — congela el resumen de la semana que CIERRA (JSON) para
  /// LA SEMANA EN EL FUEGO. Se dispara en la evaluación del LUNES
  /// (00:04) — el último instante en que los números de la semana
  /// viven: `_ensureLeagueWeek` los borra al primer fuego del día
  /// nuevo (reset perezoso). Condición: la semana de HOY ya es
  /// posterior a la semana de la liga registrada.
  /// Solo si la semana tuvo fuego (semana vacía = sin ceremonia:
  /// escasez estética). [closedDay] es el día que la evaluación está
  /// cerrando (normalmente domingo): si fue limpio, se cuenta en la
  /// semana capturada (el tracker aún no lo ha sumado).
  void _captureWeekSnapshotIfClosing(DateTime today, DateTime closedDay) {
    final thisWeek = _mondayOf(today);
    // v5.12.0 «LA LIGA»: la DECISIÓN de capturar vive en el módulo
    // (semana posterior + hubo fuego — escasez estética).
    if (!FireLeague.shouldCaptureSnapshot(
        fireWeek: _fireWeek,
        todayWeek: thisWeek,
        fireGainedThisWeek: _fireGainedThisWeek)) {
      return;
    }
    // ¿El día que cierra pertenece a la semana capturada y fue limpio?
    final closedInCapturedWeek = _mondayOf(closedDay) == _fireWeek;
    final snapCleanDays = FireLeague.snapshotCleanDays(
      weekCleanDays: _weekCleanDays,
      closedInCapturedWeek: closedInCapturedWeek,
      lastClosedDayClean: _lastClosedDayClean,
    );
    // v5.12.0: el snapshot se construye UNA vez (savedAt con UN solo
    // ahora — antes los dos literales llamaban a now() por separado y
    // podían diferir en microsegundos) y el JSON sale de esa misma
    // verdad.
    // v5.15.0 «EL BUCLE»: se congela TAMBIÉN si la semana ganó la
    // brasa de reserva (misma aritmética que _trackPerfectWeek verá
    // al rodar el tracker: snapCleanDays es EXACTAMENTE el conteo
    // que él evaluará). LA LÍNEA DEL CASI la lee los lunes.
    final snapBrasa = FireLeague.earnsPerfectWeekBrasa(
        weekCleanDays: snapCleanDays, brasaGuardada: _brasaGuardada);
    _weekSnapshot = FireLeague.buildWeekSnapshot(
      fireWeek: _fireWeek!,
      fire: _fireGainedThisWeek,
      walls: _wallsResistedWeek,
      cleanDays: snapCleanDays,
      streak: _streakDays,
      lifeDays: _lifeCleanDays,
      savedAt: DateTime.now(),
      brasaEarned: snapBrasa,
    );
    final snap = jsonEncode(_weekSnapshot);
    debugPrint('Fuego/Ascensión: semana congelada — '
        '$_fireGainedThisWeek fuego, $_wallsResistedWeek muros, '
        '$snapCleanDays días limpios.');
    () async {
      try {
        await FireVault.saveWeekSnapshot(snap);
      } catch (_) {}
    }();
  }

  /// Snapshot congelado de la última semana cerrada (para LA SEMANA
  /// EN EL FUEGO). null si aún no cierra ninguna semana con fuego.
  Map<String, dynamic>? get weekSnapshot => _weekSnapshot;

  // ─── v4.9.0 — EL CIERRE DE GUARDIA (peak-end) ─────────────────────

  /// ¿Estamos en la ventana de LA VIGILIA (22:00 → 04:00)?
  static bool get inGuardWindow {
    final h = DateTime.now().hour;
    return h >= 22 || h < 4;
  }

  /// El día que la ventana de guardia está CERRANDO (22:00-23:59 →
  /// hoy; 00:00-03:59 → ayer: el día de vigilia corre hasta las 04:00,
  /// exactamente como el notario).
  static DateTime get guardClosingDay {
    final now = DateTime.now();
    return now.hour < 4
        ? DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 1))
        : DateTime(now.year, now.month, now.day);
  }

  /// ¿Ya se vivió el cierre de guardia de ESTA noche?
  bool get guardCloseSeen => _guardCloseSeenMs != null &&
      _isSameDay(DateTime.fromMillisecondsSinceEpoch(_guardCloseSeenMs!),
          guardClosingDay);

  /// El cierre de guardia se vivió: marcar la noche como cerrada.
  Future<void> markGuardCloseSeen() async {
    _guardCloseSeenMs = guardClosingDay.millisecondsSinceEpoch;
    notifyListeners();
    try {
      await FireVault.markGuardCloseSeen(_guardCloseSeenMs!);
    } catch (_) {}
  }

  // ─── v5.15.0 «EL BUCLE» — EL ENCENDIDO (la mañana del fuego) ────

  /// El AHORA crudo (con hora). La ventana del ENCENDIDO necesita
  /// la HORA, no solo el día de vigilia — `_today()` normaliza a
  /// medianoche y destruiría la información. Mismo override
  /// inyectable que `_today()` (tests: la hora del override manda).
  static DateTime get _nowRaw => debugTodayOverride ?? DateTime.now();

  /// ¿Ya despertó el usuario su fuego HOY (día de vigilia)?
  bool get encendidoSeen => _encendidoSeenMs != null &&
      _isSameDay(
          DateTime.fromMillisecondsSinceEpoch(_encendidoSeenMs!), _today());

  /// ¿El ritual del ENCENDIDO espera? (Arsenal §6.3: «el fuego
  /// amanece como rescoldo y el primer gesto útil del día —
  /// tocarlo — lo devuelve a la vida».)
  ///
  /// Condiciones de honestidad:
  ///   • Ventana matutina (04:00–12:00): fuera de ella el amanecer
  ///     ya pasó y el fuego simplemente está (teatro = mentira).
  ///   • Aún no visto hoy (una ceremonia por mañana — escasez §3.6).
  ///   • Hay vida detrás (`_lifeCleanDays >= 1`): el día 1 pertenece
  ///     al BAUTISMO y su fuego nace encendido; el ritual es de las
  ///     mañanas que HEREDAN una llama viva.
  /// PULL puro: lo dispara la primera apertura del día, jamás push.
  bool get encendidoRitualPending =>
      !encendidoSeen &&
      DayFrame.isMorningWindow(_nowRaw) &&
      _lifeCleanDays >= 1;

  /// El fuego despertó: marcar la mañana como encendida.
  Future<void> markEncendidoSeen() async {
    _encendidoSeenMs = _today().millisecondsSinceEpoch;
    notifyListeners();
    try {
      await FireVault.markEncendidoSeen(_encendidoSeenMs!);
    } catch (_) {}
  }

  // ─── v4.9.0 — LA SEMANA EN EL FUEGO (loop social) ─────────────────

  /// ¿Ya se vio la review de la semana del snapshot actual?
  bool get weekReviewSeen =>
      _weekSnapshot != null && _weekReviewSeenMs == _weekSnapshot!['weekStart'];

  /// La review se vio: marcar la semana como celebrada.
  Future<void> markWeekReviewSeen() async {
    if (_weekSnapshot == null) return;
    _weekReviewSeenMs = (_weekSnapshot!['weekStart'] as num).toInt();
    notifyListeners();
    try {
      await FireVault.markWeekReviewSeen(_weekReviewSeenMs!);
    } catch (_) {}
  }

  /// D6 — setters de liga (el servidor compone las piscinas los lunes;
  /// localmente guardamos el nivel resultante). v5.12.0 «LA LIGA»:
  /// el saneamiento del nivel vive en FireLeague.clampLevel.
  Future<void> setLeagueLevel(int level) async {
    _leagueLevel = FireLeague.clampLevel(level);
    await _persist();
    notifyListeners();
  }

  /// D3 — registra el porqué de un pase (etiqueta de un toque, opcional).
  /// v5.12.0 «LA LIGA»: el conteo puro y la detección de semana nueva
  /// viven en FireLeague.
  Future<void> recordPassReason(String reason) async {
    final week = _mondayOf(_today());
    if (_passReasonsWeek == null ||
        FireLeague.isNewerWeek(_passReasonsWeek!, _today())) {
      _passReasonsWeek = week;
      _passReasonCounts = {};
    }
    _passReasonCounts = FireLeague.recordPassReason(
        _passReasonCounts, reason);
    await _persist();
    notifyListeners();
  }

  /// D7 — un amigo le echó leña: +1 fuego que también cuenta para la
  /// liga. Se da, no se compara (el gesto celebra al otro).
  Future<void> onLenaReceived(String fromFriend) async {
    // v16.2.0 [L5]: dedupe (amigo, día) — la misma leña no enciende dos
    // veces el mismo día (la ley que el emesor ya cumplía en el server).
    try {
      final p = await SharedPreferences.getInstance();
      final hoy = DateTime.now();
      final llave =
          'fuego.lena.vistos.${hoy.year}-${hoy.month}-${hoy.day}';
      final vistos = p.getStringList(llave) ?? <String>[];
      if (vistos.contains(fromFriend)) return;
      await p.setStringList(llave, [...vistos, fromFriend]);
    } catch (_) {}
    _intensity = (_intensity + lenaFireBonus).clamp(1, 100);
    _addWeekFire(lenaFireBonus);
    _addTodayFire(lenaFireBonus); // v4.9.0: la leña del amigo cuenta hoy.
    await _persist();
    await syncToCloud();
    notifyListeners();
  }

  // ─── PASES MINDFUL ────────────────────────────────────────────────────
  /// Devuelve el coste de fuego de un pase, o −1 si el pase no es válido.
  int passCost(int minutes) => FireEconomy.passCost(minutes);

  /// Aplica el coste del pase y registra el uso. NO altera la racha.
  /// v1.4.0: arranca el temporizador real + apaga el audio en último minuto.
  /// v2.7.0: onPassUpdated con appPackage para Nativo Primero.
  /// v2.8.4: PASE UNIVERSAL — el pase cubre TODAS las apps restringidas.
  /// No se ata a un appPackage específico. Un pase = todas las apps.
  Future<void> onPassUsed(int minutes, {String? appPackage}) async {
    if (!canUsePass) return;
    // v5.3.0 «EL MOTOR»: el día puede rodar (04:00) mientras el proceso
    // sigue vivo y el usuario usa el móvil sin desbloquear de nuevo —
    // el rollover se comprueba ANTES de contar (pases frescos si toca).
    _ensureDailyCounters();
    if (!canUsePass) return; // el rollover pudo devolver los pases
    final cost = passCost(minutes);
    if (cost < 0) return;
    _intensity = (_intensity - cost).clamp(1, 100);
    _passesUsedToday += 1;
    _dailyAttempts += 1;
    // v4.3.0: el tiempo del pase es uso LEGÍTIMO — el notario lo descuenta
    // de la auditoría diaria (no es fuga).
    _passSecondsToday += minutes * 60;
    await _persist();
    // v2.8.4: activar pase UNIVERSAL en el nativo.
    // Esto permite TODAS las apps restringidas mientras el pase esté activo.
    // v6.9.1 «EL REESCANEO»: la expiración viaja CON el pase — misma
    // verdad que el timer de abajo y que la alarma nativa. Nada de
    // pases «sin tope» (el pase zombi que cegaba al muro).
    final passEnd = DateTime.now().add(Duration(minutes: minutes));
    // v14.64 · EL PASE, UNIVERSAL OTRA VEZ (la orden del Director:
    // «ese pase te vale para TODAS las apps restringidas») — el book
    // de Dart y la concesión nativa comparten la MISMA ley.
    await AudioFadeService.setPassActive(
      true,
      expiryMs: passEnd.millisecondsSinceEpoch,
    );
    AudioFadeService.setPassesAvailable(passesRemaining);
    // Arrancar el temporizador real: cuando queden 60s, Dopamine Fade.
    startPassTimer(Duration(minutes: minutes));
    notifyListeners();
  }

  /// v17.7.2 · EL REEMBOLSO HONESTO (auditoría economía #9 — «cobro
  /// sin entrega»): si la app NO llegó a abrirse (grantPassAndOpen
  /// devolvió false — app desinstalada a mitad de hoja, launcher
  /// muerto, OEM mudo), el fuego ya se había cobrado y nadie lo
  /// devolvía: pase muerto, fuego id. El reembolso devuelve el
  /// coste, el uso del día y los segundos contabilizados — la
  /// inversa EXACTA del cargo de onPassUsed para esa duración.
  /// v17.7.2-b (revisión adversarial #1): el reembolso TAMBIÉN
  /// desmonta el pase que onPassUsed armó (timer Dart + alarma +
  /// pase nativo) — sin esto, el fuego volvía pero un pase
  /// universal zombi seguía vivo (y su expulsión fantasma caía
  /// sobre una app legítima a mitad de uso).
  /// (Nota honesta: si el usuario compró con menos fuego que el
  /// coste — camino web ya roto de por sí — el clamp de vuelta
  /// puede regalar hasta el coste del pase; el bound es ≤ 20.)
  void refundPass(int minutes) {
    final cost = passCost(minutes);
    if (cost < 0) return;
    _ensureDailyCounters();
    // el pase armado muere primero (timer + alarma + nativo).
    if (_passTimer != null || _passEndTime != null) {
      cancelPassTimer();
    } else {
      // el timer pudo no nacer (grant falló antes de startPassTimer
      // en algún interleaving) — el nativo igual se asegura abajo.
      try { AudioFadeService.setPassActive(false); } catch (_) {}
    }
    if (_passesUsedToday > 0) _passesUsedToday -= 1;
    if (_dailyAttempts > 0) _dailyAttempts -= 1;
    if (_passSecondsToday >= minutes * 60) {
      _passSecondsToday -= minutes * 60;
    } else {
      _passSecondsToday = 0;
    }
    _intensity = (_intensity + cost).clamp(1, 100);
    _persist();
    notifyListeners();
  }

  // v2.9.0: eliminado onPassExpiryDialog y grantEmergencyExtension.
  // La prórroga de 30s NO va en el pase mindful — va solo en el Peaje
  // del 4º intento (Prórroga de Sangre). El pase expira con forceExpulsion
  // directo, como antes. El Peaje ahora muestra un overlay nativo con
  // 2 botones (Prórroga de Sangre / Salir ya) que SÍ se ve sobre la app externa.

  /// v6.9.13 «LA CONCESIÓN TRANQUILA» · La contabilidad diferida de la
  /// carta. La carta de pases concedió el pase EN SILENCIO en el
  /// nativo (pedido expreso del Director: la ventana se quita y la
  /// app NO se relanza — «me lleva al inicio y pierdo mi progreso»).
  /// Aquí llega SOLO lo que le toca a la economía canónica: el coste
  /// de fuego, los contadores del día y el notario — con el pase ya
  /// corriendo y su expiry REAL (no recalculado: bookar tarde NO
  /// alarga el pase). El timer y las alarmas se arman solo si al pase
  /// le queda vida; si ya expiró (la expulsión nativa ya ocurrió),
  /// solo queda el asiento contable.
  /// NO abre nada: el usuario está donde estaba. Jamás.
  Future<void> bookCardPassGrant({
    required int minutes,
    required int expiresAtMs,
    String? appPackage,
  }) async {
    _ensureDailyCounters();
    if (canUsePass) {
      final cost = passCost(minutes);
      if (cost >= 0) {
        _intensity = (_intensity - cost).clamp(1, 100);
        _passesUsedToday += 1;
        _dailyAttempts += 1;
        // v4.3.0: el tiempo del pase es uso LEGÍTIMO — el notario lo
        // descuenta de la auditoría diaria (no es fuga).
        _passSecondsToday += minutes * 60;
        await _persist();
      }
    } else {
      // Edge honrado: la carta solo ofrece pases cuando el bolsillo
      // nativo decía que quedaban (la fuente es la economía de aquí);
      // un desync de rollover/muerte de proceso podría desalinearlos
      // UNA vez. El pase YA se concedió — echando al usuario ahora por
      // contabilidad sería castigar dos veces. Se booka la vida, no el
      // coste, y se deja dicho (canon: la contabilidad jamás saca a
      // nadie de la app que ya le concedimos).
      debugPrint(
          'Fuego: concesión tranquila sin coste (bolsillo vacío en el '
          'momento del book — desync de rollover): $minutes min');
    }
    // El pase sigue vivo → armar SU reloj con el TIEMPO REAL que
    // queda (el expiry nativo manda; el del book NO recalcula nada).
    final remainingMs = expiresAtMs - DateTime.now().millisecondsSinceEpoch;
    // v15.9 · UNA SOLA VERDAD, SIEMPRE — aunque el pase ya muriera
    // mientras Dart dormía, el bolsillo nativo se reconcilia con la
    // verdad canónica AQUÍ (antes el desync sobrevivía al book).
    AudioFadeService.setPassesAvailable(passesRemaining);
    if (remainingMs > 1000) {
      await AudioFadeService.setPassActive(
        true,
        expiryMs: expiresAtMs,
        // v14.64: el book re-arma el pase UNIVERSAL (la orden nueva:
        // un pase vale para todas las restringidas).
      );
      AudioFadeService.setPassesAvailable(passesRemaining);
      // Relevo del temporizador: mismo mecanismo que la prórroga —
      // startPassTimer re-arma Dart + alarma de expulsión + atardecer
      // T-30 sobre el MISMO vencimiento (idempotente: las llaves del
      // sistema son las mismas que armó la carta).
      startPassTimer(Duration(milliseconds: remainingMs));
      notifyListeners();
    } else {
      // El pase ya murió mientras Dart dormía (la expulsión nativa y
      // su noche corrieron por su cuenta). Sin timer, sin reactivar
      // nada — el asiento contable de arriba ya está hecho.
      notifyListeners();
    }
  }

  /// Cuando el tiempo del pase expira. La app se cierra y regresa al escritorio.
  /// MANTIENE la racha de días limpios (no es un fallo, es una concesión mindful).
  /// v2.8.4: desactivar pase universal en el nativo → todas las apps se bloquean.
  Future<void> onPassExpired() async {
    // v2.8.4: desactivar pase universal.
    await AudioFadeService.setPassActive(false);
    // No alteramos fuego ni racha. El coste ya se aplicó en onPassUsed.
    notifyListeners();
  }

  // ─── PEAJE DEL CUARTO INTENTO ────────────────────────────────────────
  /// Al arrancar la fricción de 45s del Peaje: auto −10 fuego.
  Future<void> onPeajeTriggered({String? appPackage}) async {
    // v5.3.0 «EL MOTOR»: mismo guard de rollover vivo que onPassUsed.
    _ensureDailyCounters();
    // v17.7 · UNA ENTRADA POR APP Y DÍA (auditoría L13): el peaje de
    // la MISMA app sólo cobra su −10 de entrada una vez — dos
    // instancias vivas de la pantalla (doble navegación) ya no
    // duplican el cargo. El guard es en memoria + disco (la casa
    // puede morir y revivir a mitad de peaje: la verdad persiste).
    if (appPackage != null && appPackage.isNotEmpty) {
      _peajeEntradasHoy ??= {};
      // La verdad persistida se SIEMBRA en memoria (una muerte y un
      // renacer del proceso no regalan un segundo cargo — la casa
      // puede morir a mitad de peaje).
      try {
        final prefs = await SharedPreferences.getInstance();
        final dia = prefs.getString('fuego.peaje.entrada.dia');
        if (dia == _today().toIso8601String()) {
          _peajeEntradasHoy!
              .addAll(prefs.getStringList('fuego.peaje.entrada.apps') ?? []);
        }
      } catch (_) {}
      if (_peajeEntradasHoy!.contains(appPackage)) {
        debugPrint('Fuego/Peaje: entrada de $appPackage ya cobrada hoy — sin doble cargo.');
        notifyListeners();
        return;
      }
      _peajeEntradasHoy!.add(appPackage);
      try {
        final prefs = await SharedPreferences.getInstance();
        final dia = prefs.getString('fuego.peaje.entrada.dia');
        final crudo = prefs.getStringList('fuego.peaje.entrada.apps') ?? [];
        if (dia != _today().toIso8601String()) {
          await prefs.setString(
              'fuego.peaje.entrada.dia', _today().toIso8601String());
          await prefs.setStringList('fuego.peaje.entrada.apps',
              [appPackage]);
        } else if (!crudo.contains(appPackage)) {
          await prefs.setStringList('fuego.peaje.entrada.apps',
              [...crudo, appPackage]);
        }
      } catch (_) {}
    }
    _intensity = (_intensity - peajeInitialFireCost).clamp(1, 100);
    _dailyAttempts += 1;
    // v4.3.0: el minuto del cuarto intento es uso LEGÍTIMO.
    _passSecondsToday += peajeUsageSeconds;
    await _persist();
    notifyListeners();
  }

  /// v17.7 · apps que ya pagaron la ENTRADA del peaje hoy (guard L13).
  Set<String>? _peajeEntradasHoy;

  /// v4.3.0: DEPRECADO — el precio de la prórroga (−5) ya no se cobra
  /// aquí (provocaba doble cobro con la vía nativa). Se cobra en
  /// onProrrogaDoorPaid(), disparado por Kotlin cuando la mini-puerta de
  /// respiración se completa y la app enemiga reabre.
  @Deprecated('Usar onProrrogaDoorPaid (cobrado al abrir la puerta)')
  Future<void> onBloodExtension() async {
    _intensity = (_intensity - bloodExtensionFireCost).clamp(1, 100);
    await _persist();
    notifyListeners();
  }

  /// v4.3.0 (FASE BLINDAJE): precio de la PUERTA de la prórroga.
  /// Lo dispara Kotlin (peaje_callback con exit_type=prorroga_paid)
  /// cuando el usuario completa los 30s de respiración y la app enemiga
  /// reabre. Canon v3.1: prórroga = pase caro oficial, NO rompe racha.
  Future<void> onProrrogaDoorPaid() async {
    _intensity = (_intensity - bloodExtensionFireCost).clamp(1, 100);
    // Los 30s extra son uso legítimo — el notario los descuenta.
    _passSecondsToday += bloodExtensionBonusSeconds;
    await _persist();
    await syncToCloud();
    notifyListeners();
  }

  /// HACHAZO FINAL: el tiempo llegó a 0.
  /// - Racha reiniciada por completo.
  /// - Fuego cae 50%.
  /// - Leaderboard congelado 3h.
  /// Guardamos la intensidad previa por si el usuario activa el Pacto de Redención.
  /// v1.4.0: si había un pase en curso (con Dopamine Fade activo), limpiarlo.
  /// v2.9.21: este es el hachazo de PASE (severe). El del peaje es onAxePeaje.
  Future<void> onAxe() async {
    if (_passTimer != null) {
      cancelPassTimer();
    }
    _preHachazoIntensity = _intensity;
    _streakDays = 0;
    _intensity = (_intensity * (100 - axeFirePenaltyPercent) ~/ 100)
        .clamp(1, 100);
    _leaderboardFrozenUntil =
        DateTime.now().add(const Duration(hours: axeLeaderboardFreezeHours));
    await _persist();
    notifyListeners();
  }

  /// v2.9.21 → v4.3.0 (FASE BLINDAJE): cierre del PEAJE del 4º intento.
  /// Canon v3.1 definitivo:
  ///   • La racha NUNCA se toca en el peaje (solo la FUGA la mata).
  ///   • SALIR YA = honor: cero castigo (reforzar la conducta correcta).
  ///   • timeout = fin normal: −10% fuego.
  ///   • prórroga = fin normal tras puerta oficial: −10% fuego
  ///     (el −5 de la puerta ya se cobró en onProrrogaDoorPaid).
  ///   • Sin congelamiento de leaderboard en NINGÚN camino del peaje.
  /// v14.64 · guarda anti-doble-cobro: el peaje puede contarse por
  /// DOS caminos legítimos (PeajeScreen al despertar + el drenaje del
  /// bridge si la casa arrancó antes) — el drain nativo es atómico,
  /// pero el camino clásico (cola vacía → timeout) cobraría dos veces.
  /// Un mismo paquete no paga su peaje más que una vez cada 10 min.
  final Map<String, DateTime> _peajeCobrado = {};

  Future<void> onAxePeaje(String? pkg, {required String exitType}) async {
    if (pkg != null && pkg.isNotEmpty) {
      // v16.2.2 · F4.2 (D-3): el dedupe de 10 min vivía SOLO en memoria —
      // la muerte del proceso entre dos drains duplicaba el −10 %. El
      // bloqueada-hoy es PERSISTIDO y cubre el día entero (tras un exit
      // de peaje no hay segundo peaje legítimo del mismo paquete: las
      // escaleras lo cierran hasta las 04:00).
      if (_blockedAppsToday.contains(pkg)) {
        debugPrint('Fuego: peaje de $pkg ya contado (bloqueada hoy) '
            '— sin doble cobro');
        return;
      }
      final ultimo = _peajeCobrado[pkg];
      final ahora = DateTime.now();
      if (ultimo != null && ahora.difference(ultimo).inMinutes < 10) {
        debugPrint('Fuego: peaje de $pkg ya contado hace '
            '${ahora.difference(ultimo).inSeconds}s — sin doble cobro');
        return;
      }
      _peajeCobrado[pkg] = ahora;
      _blockedAppsToday.add(pkg);
    }
    _preHachazoIntensity = _intensity;
    switch (exitType) {
      case peajeExitSalirYa:
        // Honor intacto: cero castigo. El −10 de entrada ya se pagó.
        break;
      case peajeExitProrrogaSalvado:
        // v14.64 · EL PROGRAMA DE SANGRE — salió antes de que el
        // latido muriera: SE SALVA. La racha vive, cero castigo.
        // (La conducta heroza se refuerza: dejar la app a tiempo.)
        break;
      case peajeExitProrrogaIndeterminada:
        // v16.2.1 · F4.1 §1 — el sistema NO pudo demostrar el
        // resultado (sin permiso de uso / eventos purgados / apagón
        // dentro del latido): ni castigo ni celebración. La racha
        // vive, el fuego intacto; la app queda bloqueada hoy como en
        // toda salida de peaje (la puerta manda, igual que salvada).
        break;
      case peajeExitProrrogaPerdida:
        // v14.64 · se quedó los 30 s completos: LA RACHA SE BORRA
        // (la orden del Director) + el −10 % del fin del peaje.
        _streakDays = 0;
        _intensity = (_intensity * 90 ~/ 100).clamp(1, 100);
        break;
      case peajeExitProrroga:
      case peajeExitTimeout:
      default:
        _intensity = (_intensity * 90 ~/ 100).clamp(1, 100); // −10%
    }
    await _persist();
    notifyListeners();
  }

  /// v1.9.0 BUG 1: Hachazo con packageName. Llama a onAxe() y luego añade
  /// el packageName a _blockedAppsToday para que no se pueda volver a abrir
  /// la misma app hasta el reseteo diario (04:00 AM).
  /// Persistencia delegada al _persist() interno de onAxe() — por eso
  /// añadimos el paquete ANTES de invocarlo.
  /// v2.9.12 FIX CRÍTICO: deduplicar — si se llama dos veces (Flutter + Kotlin),
  /// la segunda llamada se ignora. Esto evita el doble hachazo donde el fuego
  /// se reducía 50% dos veces y el LB se congelaba 6h en vez de 3h.
  DateTime? _lastAxeTime;
  Future<void> onAxeWithPackage(String? pkg) async {
    // v2.9.12: deduplicar — si el último hachazo fue hace <10s, ignorar.
    final now = DateTime.now();
    if (_lastAxeTime != null && now.difference(_lastAxeTime!).inSeconds < 10) {
      debugPrint('Fuego: onAxeWithPackage ignorado (deduplicado — último hace ${now.difference(_lastAxeTime!).inSeconds}s)');
      return;
    }
    _lastAxeTime = now;
    if (pkg != null && pkg.isNotEmpty) {
      _blockedAppsToday.add(pkg);
    }
    await onAxe();
  }

  /// v1.9.0 BUG 1: ¿esta app fue hacheada hoy y sigue bloqueada?
  bool isAppBlockedToday(String pkg) => _blockedAppsToday.contains(pkg);

  // ─── PACTO DE REDENCIÓN ESTOICA ──────────────────────────────────────
  /// Activa el Pacto de Redención. Solo posible si fuego == 0 y LB congelado.
  /// Inicia un Bloque de Acero (60 min) forzado en Modo Monje.
  /// Si lo completa impecable, se perdona el LB freeze y se restaura 20% del
  /// fuego previo al hachazo.
  Future<void> onRedemptionPact() async {
    if (!canRedeem) return;
    _redemptionActive = true;
    _monkModeActive = true; // bloquear pases/peaje como en Modo Monje normal
    await _persist();
    notifyListeners();
  }

  /// Completar el Bloque de Acero de redención.
  /// - Perdona el congelamiento del Leaderboard (lo elimina).
  /// - Restaura el 20% del fuego previo al hachazo.
  /// - No otorga la recompensa normal (+30) — el "perdón" es la recompensa.
  Future<void> onRedemptionCompleted() async {
    if (!_redemptionActive) return;
    _leaderboardFrozenUntil = null; // perdonar congelamiento
    _intensity = (_preHachazoIntensity * 0.20).round().clamp(1, 100);
    _redemptionActive = false;
    _monkModeActive = false;
    // También restaurar racha a 1 (consistencia diaria reconstruida).
    final today = _today();
    if (_lastStreakDay == null || !_isSameDay(_lastStreakDay!, today)) {
      _streakDays = 1;
      _lastStreakDay = today;
    }
    await _persist();
    notifyListeners();
  }

  /// Cancelar el Pacto de Redención (rendirse antes de completar).
  /// El castigo del hachazo se mantiene: no hay perdón, no hay restauración.
  Future<void> onRedemptionCancelled() async {
    if (!_redemptionActive) return;
    _redemptionActive = false;
    _monkModeActive = false;
    // El LB sigue congelado 24h como en el castigo original.
    await _persist();
    notifyListeners();
  }

  // ─── MODO MONJE ──────────────────────────────────────────────────────
  Future<void> setMonkMode(bool active) async {
    _monkModeActive = active;
    // v16.2.0 [H3]: el bloqueo monje SOBREVIVE al proceso — antes el
    // flag era volátil y al matar la app volvían pases y peaje.
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('fuego_monk_activo', active);
    } catch (_) {}
    await _persist();
    notifyListeners();
  }

  // ─── ESTILO VISUAL ───────────────────────────────────────────────────
  /// Cambia entre vista 'estoic', 'alchemical' o 'lumina'.
  /// v0.9.2: 'lumina' es la tercera vista, fotorrealista orgánica.
  Future<void> setViewMode(String mode) async {
    if (mode != 'estoic' && mode != 'alchemical' && mode != 'lumina') return;
    _viewMode = mode;
    await _persist();
    notifyListeners();
  }

  /// Cambia la posición del fuego en la home ('center' o 'top_right').
  Future<void> setFirePosition(String pos) async {
    if (pos != 'center' && pos != 'top_right') return;
    _firePosition = pos;
    await _persist();
    notifyListeners();
  }

  /// v0.9.6: cambia el estilo tipográfico de la frase motivacional.
  /// 'spartan' (default, w900 ultra-gorda) o 'chinese_rocks'.
  /// Reservado para premium en el futuro.
  Future<void> setPhraseStyle(String style) async {
    if (style != 'spartan' && style != 'chinese_rocks') return;
    _phraseStyle = style;
    await _persist();
    notifyListeners();
  }

  // ─── MODO MONJE (Temporizador de Enfoque Profundo) ──────────────────
  /// Tabla de recompensas fijas por bloque completado.
  /// Curva no lineal: premia el esfuerzo sostenido con progresión creciente.
  static const Map<int, int> monkBlockRewards = FireEconomy.monkBlockRewards;

  /// Devuelve la recompensa fija para un bloque de minutos, o 0 si no es válido.
  int monkRewardFor(int minutes) => FireEconomy.monkRewardFor(minutes);

  // ══════════════════════════════════════════════════════════════
  // v14.52 · EL TOPE DEL MONJE + LA HORA DE LA CASA
  // ══════════════════════════════════════════════════════════════

  /// El registro de la hora del monje que la casa web completó y
  /// espera su vuelo de brasa sobre el número.
  RecordMonkHora? get monkHoraPendiente => _monkHoraPendiente;

  /// Cuánto fuego queda hoy por ganar con el monje (tope +60).
  int get monkFireRestanteHoy {
    _ensureMonkTope();
    return (monkDailyFireCap - _monkFireHoy).clamp(0, monkDailyFireCap);
  }

  /// El pago REAL de un bloque de [mins] hoy: la tabla nueva
  /// (15→+3 · 30→+7 · 45→+12 · 60→+20) recortado por el tope del
  /// día. Puro y sin efectos — la casa web lo pide para decir la
  /// verdad ANTES de celebrar.
  int monkPagoDe({required int mins}) {
    _ensureMonkTope();
    final tabla = monkRewardFor(mins);
    if (tabla <= 0) return 0;
    return tabla.clamp(0, monkFireRestanteHoy);
  }

  void _ensureFrictionTope() {
    final today = _today();
    if (_frictionFireDia != null && _isSameDay(_frictionFireDia!, today)) {
      return;
    }
    _frictionFireDia = today;
    _frictionFireHoy = 0;
  }

  Future<void> _persistFrictionTope() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('fuego.friccion.fuegoHoy', _frictionFireHoy);
      await prefs.setInt(
          'fuego.friccion.dia', _frictionFireDia?.millisecondsSinceEpoch ?? 0);
    } catch (_) {}
  }

  void _ensureMonkTope() {
    final today = _today();
    if (_monkFireDia != null && _isSameDay(_monkFireDia!, today)) return;
    _monkFireDia = today;
    _monkFireHoy = 0;
  }

  Future<void> _persistMonkTope() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('fuego.monje.fuegoHoy', _monkFireHoy);
      await prefs.setInt(
          'fuego.monje.dia', _monkFireDia?.millisecondsSinceEpoch ?? 0);
    } catch (_) {}
  }

  /// v14.52 · LA VERDAD ANTES DE LA FIESTA — la casa web pregunta
  /// cuánto pagará el bloque que ACABA de terminar (la ley r116 la
  /// muestra en su cierre; si el tope comió el pago, la casa lo
  /// dice con honestidad en vez de mentir un «+N» que no llega).
  Future<RecordMonkHora> monkConsultaPago(int minutes) async {
    _ensureMonkTope();
    final pago = monkPagoDe(mins: minutes);
    final tabla = monkRewardFor(minutes);
    // v14.57 · P9B · LA FORJA MARTILLA EN EL PRIMER BLOQUE — Arsenal
    // §6.1: «al alcanzar el objetivo de foco, la forja martillea y
    // el resultado es impredecible». Antes sólo golpeaba si el
    // usuario visitaba la pantalla de la forja (camino muerto en
    // la práctica). Hoy el cierre del primer bloque del día ES el
    // momento canónico: el común suma +2..+6 (ya aplicados por
    // _applyForgeResult), el raro viste la llama 24 h (P10), la
    // pluma revive brasas. Con tope agotado (pago 0) el martillo
    // espera un día mejor (quien ya dio todo, ya está pagado).
    ForgeResult? forja;
    if (pago > 0 && !hammerStruckToday) {
      try { forja = await strikeHammer(); } catch (_) {}
      // v14.58 · P9 · EL MOMENTO CANÓNICO DEL DESCUBRIMIENTO —
      // el cierre del primer bloque pagado narra el martillo:
      // desde aquí la Forja EXISTE para el usuario (las menciones
      // veladas por r123 respiran).
      if (forja != null) unawaited(_marcarForjaVista());
    }
    return RecordMonkHora(
        minutes: minutes, reward: pago, tablaCompleta: tabla, forja: forja);
  }

  /// v17.6.0 · RETIRO EJECUTADO (v14.58 · P8 · TEMPORAL): los métodos
  /// monkConsultaPagoSim / reservarMonkHoraSim mueren junto al botón
  /// flotante de r116 — la casa no enseña rastros de desarrollo. La
  /// verdad del pago se pregunta con monkConsultaPago y se cobra con
  /// reservarMonkHora, como manda la ley.

  /// v14.58 · P9 · LA FORJA SE DESCUBRIÓ — el flag que vela sus
  /// menciones (r123) hasta el momento canónico: el primer bloque
  /// pagado del día (el martillo del cierre). Viaja con la
  /// semilla y cada push (CasaPrefsVisuales.forjaVista).
  Future<void> _marcarForjaVista() async {
    if (_forjaVista) return;
    _forjaVista = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('fuego.forja.vista', true);
    } catch (_) {}
    // el caché de la casa respira: el próximo push la lleva a la
    // casa y r123 desvela las menciones veladas.
    CasaPrefsVisuales.forjaVista = true;
    CasaPrefsVisuales.refrescar();
  }

  bool _forjaVista = false;
  bool get forjaVista => _forjaVista;

  /// v14.52 · LA HORA SE COMPLETÓ (la casa web, al pulsar VOLVER AL
  /// FUEGO): el pago se RESERVA aquí — el vuelo de la brasa lo trae
  /// (la misma coreografía del +5 y de la resistencia del muro: el
  /// número RUEDA cuando el chip llega, no antes).
  Future<void> reservarMonkHora(int minutes) async {
    if (_monkHoraPendiente != null) return; // ya está en el aire
    _ensureMonkTope();
    final pago = monkPagoDe(mins: minutes);
    _monkHoraPendiente = RecordMonkHora(
        minutes: minutes, reward: pago, tablaCompleta: monkRewardFor(minutes));
    notifyListeners();
  }

  /// v14.52 · EL VUELO ATERRIZÓ — la hora se cobra DE VERDAD ahora
  /// (fuego con tope, minutos, bloque, racha canónica, amanecer de
  /// mañana, forja) y el pendiente queda limpio.
  Future<void> landMonkHora() async {
    final p = _monkHoraPendiente;
    if (p == null) return;
    _monkHoraPendiente = null;
    // v14.58 · P8 · TEMPORAL · SIM = TEATRO — el vuelo se ve
    // completo (chip, Bézier, rodillo, relevo) pero el pago vive
    // en memoria y a los 90 s la verdad vuelve: sin minutos, sin
    // bloques, sin racha, sin espejo, sin amanecer, sin nube.
    if (p.sim) {
      if (p.reward > 0) {
        _simAmanecer = {
          'intensity': _intensity,
          'today': _fireGainedToday,
          'week': _fireGainedThisWeek,
        };
        _intensity = (_intensity + p.reward).clamp(1, 100);
        _addWeekFire(p.reward);
        _addTodayFire(p.reward);
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
              _kSimAmanecer, jsonEncode(_simAmanecer));
        } catch (_) {}
        _simAmanecerT?.cancel();
        _simAmanecerT = Timer(const Duration(seconds: 90), _simAmanecerVolver);
      }
      notifyListeners();
      return;
    }
    await onMonkSessionCompleted(p.minutes, rewardOverride: p.reward);
    celebrateFocusReward(p.reward);
    notifyListeners();
  }

  /// Completar con éxito una sesión de Modo Monje.
  /// NO se aplica multiplicador por Modo Difícil: durante el aislamiento
  /// el usuario no consume la pantalla, haciendo el grayscale irrelevante.
  ///
  /// v5.3.0 «EL MOTOR» — LA SESIÓN DE MONJE ES CIUDADANA DE PRIMERA:
  /// hasta ahora pagaba la llama (+N) y punto. LOS MINUTOS y EL BLOQUE
  /// nunca llegaban a los contadores del día → el servidor (score =
  /// minutos×10 + bloques×25) los veía llegar a CERO para siempre
  /// (onFocusBlockCompleted era código muerto en producción: nadie lo
  /// llamaba). Y la racha avanzaba en crudo, saltándose las reglas de
  /// fuga/testigo, la resurrección de brasas, la ceremonia del +5 y
  /// los sellos de rango. Ahora: contadores completos + camino canónico.
  Future<void> onMonkSessionCompleted(int minutes,
      {int? rewardOverride}) async {
    _ensureMonkTope();
    // v14.52 · EL TOPE DEL MONJE: el bloque SIEMPRE cuenta (minutos,
    // bloque, racha, forja, servidor) pero el fuego paga sólo hasta
    // el tope del día (+60). rewardOverride = el pago ya decidido
    // por la casa web (la misma matemática, una sola verdad).
    final rewardBruto = rewardOverride ?? monkPagoDe(mins: minutes);
    // v17.7 · EL TOPE TAMBIÉN EN EL ATERRIZAJE (auditoría L18): la
    // reserva (reservarMonkHora) clavó el pago con el tope vigente
    // en su instante, pero otro pago pudo cruzarse en el vuelo de la
    // brasa — aquí el pago se CLAVA al hueco que queda. El bloque
    // SIEMPRE cuenta (minutos, racha, forja, servidor): sólo el
    // fuego respeta el techo del día.
    // v17.8.0 · EL CLAMP INVERTIDO, CURADO (mandato §8/§11 · auditoría
    // adversarial): con `_monkFireHoy > tope` (prefs corruptas o un
    // tope rebajado por una versión futura), `clamp(0, negativo)`
    // lanza `ArgumentError` y el pago del bloque muere en silencio
    // (el punto nº1 de la lista de pantallazos). La cota superior
    // no puede cruzar el 0: el peor caso es pagar 0, NUNCA romper.
    final huecoMonje = (monkDailyFireCap - _monkFireHoy).clamp(0, monkDailyFireCap);
    final reward = rewardBruto.clamp(0, huecoMonje);
    _monkFireHoy += reward;
    await _persistMonkTope();
    _ensureDailyCounters();
    if (reward > 0) {
      _intensity = (_intensity + reward).clamp(1, 100);
      // La liga local (D6) y el cierre de guardia (v4.9.0) también cobran.
      _addWeekFire(reward);
      _addTodayFire(reward);
    }
    // El MOTOR DEL SERVIDOR: minutos de foco + bloque completado
    // (p_focus_minutes_today ×10 + p_blocks_today ×25).
    _focusMinutesToday += minutes;
    _focusBlocksToday += 1;
    // v14.54 · EL ESPEJO DE VERDAD: la misma sesión que paga el
    // fuego llena el espejo (una sola fuente de verdad).
    unawaited(EspejoService.registrarMonje(minutes: minutes, day: _today()));
    unawaited(refrescarEspejo());
    // v14.33 · EL AMANECER: las sesiones de monje del día viajan al
    // disco — el alba las lee como «HORAS DE MONJE» de ayer.
    try {
      final prefs = await SharedPreferences.getInstance();
      final hoy = _today();
      final raw = prefs.getString('fuego.amanecer.monje');
      var min = 0;
      if (raw != null) {
        final m = jsonDecode(raw);
        if (m is Map && _isSameDay(
            DateTime.fromMillisecondsSinceEpoch((m['d'] as num).toInt()),
            hoy)) {
          min = (m['min'] as num).toInt();
        }
      }
      await prefs.setString('fuego.amanecer.monje',
          jsonEncode({'d': hoy.millisecondsSinceEpoch, 'min': min + minutes}));
    } catch (_) {}
    // El Modo Monje se desactiva al completar.
    _monkModeActive = false;
    await _persist();
    // v5.3.0: la racha avanza por el CAMINO CANÓNICO — mismas reglas
    // (congelamiento por fuga/testigo, brasas, +5, rango, ceremonia),
    // idempotente por día (si ya amaneció viva hoy, no duplica).
    await onStreakMaintained();
    notifyListeners();
  }

  /// El usuario se rinde y aborta la sesión antes de tiempo.
  /// Castigo de Estatus Absoluto: fuego a 1 (brasa parpadeante), racha a 0, LB congelado 24h.
  /// v2.9.26: fuego a 1 (no 0) — la regla es "fuego NUNCA baja de 1".
  Future<void> onMonkSurrender() async {
    _intensity = 1; // v2.9.26: era 0, pero fuego nunca debe ser 0.
    _streakDays = 0;
    _leaderboardFrozenUntil =
        DateTime.now().add(const Duration(hours: 24));
    _monkModeActive = false;
    await _persist();
    notifyListeners();
  }

  // ─── v14.54 · EL ESPEJO DE VERDAD (caché para la casa) ─────────────
  /// El dato del espejo, en memoria (la casa lo siembra en cada
  /// push). Se refresca al arrancar, al cerrar un día y tras cada
  /// sesión de monje — el espejo nunca muestra una semana vieja.
  Map<String, Object?>? _espejoCache;

  /// El dato vivo del espejo (o null si aún no se ha calculado).
  Map<String, Object?>? get espejoDato => _espejoCache;

  /// Recalcula el dato del espejo (async, lanza y olvida).
  Future<void> refrescarEspejo() async {
    try {
      _espejoCache = await EspejoService.dato();
      notifyListeners();
    } catch (_) {}
  }

  // ─── RECOMPENSA POR ABSTINENCIA (Fuego Pasivo) ───────────────────────
  /// EventChannel para recibir eventos nativos de pantalla.
  static const _screenEventsChannel =
      EventChannel('com.fuego.launcher/screen_events');
  StreamSubscription? _screenEventsSubscription;

  /// El reloj inmune del último evento (elapsedRealtime, ms).
  int? _screenOffElapsed;

  /// Inicia la escucha de eventos nativos ACTION_SCREEN_OFF /
  /// ACTION_USER_PRESENT (y, v14.54, ACTION_SCREEN_ON: el vistazo
  /// sin desbloquear). Llamar una sola vez al arrancar la app.
  void startScreenEventListening() {
    _screenEventsSubscription?.cancel();
    try {
      _screenEventsSubscription = _screenEventsChannel.receiveBroadcastStream()
          .listen((data) {
        if (data is Map) {
          final event = data['event'] as String?;
          final timestamp = data['timestamp'] as int?;
          final elapsed = (data['elapsed'] as num?)?.toInt();
          if (event == 'screen_off') {
            // v14.65 · LA LEY ÚNICA DE LA HORA (§6): el ciclo de «sin
            // desbloquear» NACE aquí. Si había un ciclo abierto (doble
            // apagado sin encendido — un OEM raro), se cierra honesto
            // antes de abrir el nuevo: nada se pierde, nada se cuenta
            // dos veces.
            _acumularTramoSinDesbloqueo();
            _screenOffSince = timestamp != null
                ? DateTime.fromMillisecondsSinceEpoch(timestamp)
                : DateTime.now();
            _screenOffElapsed = elapsed;
            _persist();
          } else if (event == 'screen_on') {
            // v14.65 · EL VISTAZO QUE NO ROMPE NADA (§6): encender la
            // pantalla SIN desbloquear (mirar la hora, leer las
            // notificaciones del lockscreen, el botón de encendido sin
            // autenticarse) NO cierra el ciclo NI lo reinicia — el
            // tiempo sigue acumulándose hasta el desbloqueo REAL. La
            // v14.54 cerraba el tramo aquí: una consulta larga a la
            // pantalla de bloqueo dejaba de contar. Hoy la ley es
            // literal: «cada hora completa que el teléfono permanece
            // SIN DESBLOQUEARSE». NADA que hacer: el marcador vive.
          } else if (event == 'user_present') {
            // v6.3.0 (AUDITORÍA VITAL · FIX MOTOR DIARIO): el primer
            // desbloqueo del día arranca EL MOTOR COMPLETO — cierre
            // del día anterior (notario + regla de los 2 días +
            // contador de vida + mérito PRO + snapshot semanal),
            // rollover de contadores a las 04:00, racha +1 con su +5
            // y sync diario. Hasta v6.2.1 onFirstUnlock() NO tenía
            // NINGÚN caller: la racha solo avanzaba completando
            // sesiones de Modo Monje y el notario moría tras el día
            // 1 de vida de la instalación. Es idempotente por día.
            //
            // v6.6.0 (TESTEO · MOTOR EN CADENA): en el PRIMER
            // desbloqueo, el fuego pasivo esperaba en paralelo y
            // leía el estado del testigo AÚN SIN RESOLVER (el
            // checkNow de onFirstUnlock sigue en vuelo). Ahora se
            // encadena: motor diario primero → pasivo con el
            // testigo ya fresco.
            final firstToday = _firstUnlockToday == null ||
                !_isSameDay(_firstUnlockToday!, _today());
            // v14.65 · EL DESBLOQUEO REAL es el ÚNICO que cierra el
            // ciclo (§6). El motor diario sigue encadenado como
            // siempre (v6.6.0); el cierre espera su turno.
            if (firstToday) {
              unawaited(onFirstUnlock()
                  .then((_) => _cerrarCicloSinDesbloqueo(elapsed)));
            } else {
              unawaited(_cerrarCicloSinDesbloqueo(elapsed));
            }
          }
        }
      }, onError: (e) {
        // Silencioso: en web no hay EventChannel nativo.
      });
    } catch (e) {
      // MissingPluginException en web: ignorar.
    }
  }

  /// Detiene la escucha de eventos nativos (llamar en dispose si es necesario).
  void stopScreenEventListening() {
    _screenEventsSubscription?.cancel();
    _screenEventsSubscription = null;
  }

  /// v14.54 · acumula el tramo cerrado [screenOffSince → ahora]
  /// con el RELOJ INMUNE cuando existe (elapsedRealtime: ni los
  /// cambios de hora del usuario ni las zonas horarias lo mueven)
  /// y con el de pared al resucitar de una muerte del proceso
  /// (persistido en la bóveda — la única memoria que sobrevive).
  void _acumularTramoSinDesbloqueo({int? elapsed}) {
    final offStart = _screenOffSince;
    if (offStart == null) return;
    Duration tramo;
    if (elapsed != null && _screenOffElapsed != null) {
      tramo = Duration(milliseconds: elapsed - _screenOffElapsed!);
    } else {
      tramo = DateTime.now().difference(offStart);
    }
    if (tramo.inSeconds > 0) _screenOffAccumulated += tramo;
  }

  /// Llamar cuando la pantalla del dispositivo se apaga
  /// (ACTION_SCREEN_OFF) — abre el ciclo de «sin desbloquear».
  Future<void> onScreenOff() async {
    _screenOffSince = DateTime.now();
    await _persist();
    notifyListeners();
  }

  /// v14.65 · LA LEY ÚNICA DE LA HORA — cierra el ciclo abierto por
  /// el DESBLOQUEO REAL (ACTION_USER_PRESENT, §6). Acumula el tramo
  /// completo [apagado → ahora] con el RELOJ INMUNE cuando vive (ni
  /// los cambios de hora del usuario ni las zonas horarias lo mueven;
  /// con la marca de pared si el proceso resucitó). El remanente
  /// sub-hora sigue acumulándose — nunca se redondea hacia arriba y
  /// ninguna hora se cuenta dos veces (el marcador muere al cerrar).
  ///
  /// (La vieja ruta v4.3–v14.54 — exclusión de horas de sueño y gate
  /// del testigo en ESTE punto — murió por incoherente: desde v14.54
  /// el peek cerraba el tramo antes de llegar aquí y las dos reglas
  /// estaban muertas en la práctica. La ley hoy es UNA y literal.)
  Future<void> _cerrarCicloSinDesbloqueo(int? elapsed) async {
    if (_screenOffSince == null) return;
    _acumularTramoSinDesbloqueo(elapsed: elapsed);
    _screenOffSince = null;
    _screenOffElapsed = null;
    // v14.52 · LAS HORAS ESPERAN: nada se cobra en el desbloqueo —
    // el ciclo completo de 1 h se cobra AL ABRIR LA CASA, con el
    // vuelo de la brasa y su «+N» (cobrarPasivoPendiente).
    await _persist();
    notifyListeners();
    unawaited(_avisarFuegoSiEspera());
  }

  /// v14.65 · §7 · EL FUEGO QUE ESPERA: si al desbloquear hay horas
  /// completas listas y el usuario NO está en la casa (quedó en otra
  /// app), una notificación IMPORTANCE_LOW — silenciosa, sin heads-up,
  /// sin overlays: Google Play limpio — le dice que su recompensa
  /// vive. Al volver a la casa, el vuelo la cobra delante de él y la
  /// notificación se cancela (MainActivity la retira al respirar).
  /// Con la casa en primer plano NO se publica: el vuelo ya nace.
  Future<void> _avisarFuegoSiEspera() async {
    try {
      final horas = passiveHorasPendientes;
      if (horas < 1) return;
      final vida = WidgetsBinding.instance.lifecycleState;
      if (vida == AppLifecycleState.resumed) return;
      await const MethodChannel('com.fuego.launcher/permissions')
          .invokeMethod('avisarFuegoPendiente', {
        'horas': horas,
        'fuego': horas * passiveRewardPerHour,
      });
    } catch (_) {}
  }

  /// v14.52 · LAS HORAS QUE ESPERAN — ciclos completos de 1 h sin
  /// desbloquear el móvil, listos para cobrarse al abrir la casa.
  int get passiveHorasPendientes {
    if (_simPasivaVencida()) {
      // v14.56 · sim caducada: la verdad vuelve ANTES de volar.
      _revertirSimPasivaMemoria();
      unawaited(_borrarSimPasivaDisco());
    }
    return _screenOffAccumulated.inHours ~/ passiveRewardCycle.inHours;
  }

  /// El fuego pendiente de la ley de la hora (+1 por hora).
  int get passivePendiente =>
      passiveHorasPendientes * passiveRewardPerHour;

  /// v14.56 · LA SIMULACIÓN DE LA HORA, CON EL FLUJO REAL (orden
  /// del Director): el botón ARMA la recompensa y NADA vuela
  /// todavía; el usuario apaga el móvil, vuelve y desbloquea — y
  /// el ciclo de vida real (didChangeAppLifecycleState → vuelo →
  /// cobro) cobra las horas como en la ley de verdad. Aislamiento:
  /// el cobro se VE (vuelo, rodillo, contador) pero es teatro
  /// acotado — la verdad vuelve a los 90 s o al pausar, y el
  /// marcador persistido restaura el saldo si el proceso muere a
  /// medias. Nada viaja a la nube; el disco real jamás se toca.
  static const _kSimPasivaKey = 'fuego.sim_pasiva';
  static const _simPasivaVence = Duration(minutes: 30);
  Map<String, Object?>? _simPasiva; // {intensity,today,week,accumMs,fase,armaEn}
  Timer? _simPasivaT;

  bool get simPasivaArmada =>
      _simPasiva != null && _simPasiva!['fase'] == 'armada';

  /// ARMA [horas] de prueba (taller). Repetible: re-armar sustituye.
  void simularPasivo(int horas) {
    if (horas < 1 || horas > 24) return;
    _revertirSimPasivaMemoria(); // un re-arme limpia el anterior
    _simPasiva = {
      'intensity': _intensity,
      'today': _fireGainedToday,
      'week': _fireGainedThisWeek,
      'accumMs': _screenOffAccumulated.inMilliseconds,
      'fase': 'armada',
      'armaEn': DateTime.now().millisecondsSinceEpoch,
    };
    _screenOffAccumulated += Duration(hours: horas);
    unawaited(_persistirSimPasiva());
    notifyListeners();
  }

  /// Cancela la simulación armada desde el taller (botón cancelar).
  void desarmarSimPasivo() {
    if (_simPasiva == null) return;
    _revertirSimPasivaMemoria();
    unawaited(_borrarSimPasivaDisco());
    notifyListeners();
  }

  /// El ciclo de vida manda: si el teatro estaba vivo y el usuario
  /// se va (pausa), la verdad vuelve YA (aislamiento estricto).
  void cerrarTeatroSimPasiva() {
    if (_simPasiva != null && _simPasiva!['fase'] == 'teatro') {
      _simPasivaVolver();
    }
  }

  Future<void> _persistirSimPasiva() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _kSimPasivaKey, jsonEncode(_simPasiva ?? {}));
    } catch (_) {}
  }

  Future<void> _borrarSimPasivaDisco() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kSimPasivaKey);
    } catch (_) {}
  }

  /// v14.56 · EL NACIMIENTO LIMPIO — si el taller armó horas y el
  /// proceso murió antes del cobro (o con el teatro a medias), la
  /// verdad vuelve AQUÍ: nada de la simulación sobrevive a un
  /// reinicio. Se llama en la carga del motor.
  Future<void> _restaurarSimPasivaAlNacer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSimPasivaKey);
      if (raw == null || raw.isEmpty) return;
      final sim = jsonDecode(raw);
      if (sim is Map<String, dynamic> && sim.isNotEmpty) {
        _aplicarSimPasiva(sim);
      }
      await prefs.remove(_kSimPasivaKey);
    } catch (_) {}
  }

  void _aplicarSimPasiva(Map<String, dynamic> sim) {
    _intensity = ((sim['intensity'] as num?)?.toInt() ?? _intensity)
        .clamp(1, 100);
    _fireGainedToday = (sim['today'] as num?)?.toInt() ?? _fireGainedToday;
    _fireGainedThisWeek =
        (sim['week'] as num?)?.toInt() ?? _fireGainedThisWeek;
    _screenOffAccumulated = Duration(
        milliseconds: (sim['accumMs'] as num?)?.toInt() ??
            _screenOffAccumulated.inMilliseconds);
  }

  /// La reversión silenciosa en memoria (disco se limpia aparte).
  void _revertirSimPasivaMemoria() {
    final sim = _simPasiva;
    _simPasiva = null;
    _simPasivaT?.cancel();
    _simPasivaT = null;
    if (sim == null) return;
    _aplicarSimPasiva(
        sim.map((k, v) => MapEntry(k, v is num ? v.toInt() : v)));
  }

  /// El regreso de la verdad (tras el teatro de la simulación).
  void _simPasivaVolver() {
    _revertirSimPasivaMemoria();
    unawaited(_borrarSimPasivaDisco());
    notifyListeners();
  }

  /// La sim armada VENCIDA no cobra: la verdad vuelve en silencio
  /// (protege al que armó y se fue sin apagar el móvil).
  bool _simPasivaVencida() {
    final sim = _simPasiva;
    if (sim == null || sim['fase'] != 'armada') return false;
    final armaEn = (sim['armaEn'] as num?)?.toInt() ?? 0;
    return DateTime.now().millisecondsSinceEpoch - armaEn >
        _simPasivaVence.inMilliseconds;
  }

  /// v14.52 · EL COBRO DE LA HORA — lo llama la casa al volver al
  /// primer plano con horas acumuladas: paga +1 por hora completa
  /// (llama, liga y cierre de guardia incluidos) y devuelve el
  /// total para el vuelo de la brasa.
  Future<int> cobrarPasivoPendiente() async {
    final horas = passiveHorasPendientes;
    if (horas <= 0) return 0;
    final totalReward = horas * passiveRewardPerHour;
    _screenOffAccumulated = Duration(
        milliseconds: _screenOffAccumulated.inMilliseconds %
            passiveRewardCycle.inMilliseconds);
    _intensity = (_intensity + totalReward).clamp(1, 100);
    _addWeekFire(totalReward); // D6: la cosecha pasiva cuenta para la liga.
    _addTodayFire(totalReward); // v4.9.0: y para el cierre de guardia.
    if (_simPasiva != null) {
      // v14.56 · EL TEATRO DEL COBRO — se VE completo (vuelo,
      // rodillo, +N, contador) porque el Director quiere comprobar
      // el comportamiento REAL: 90 s para mirarlo con calma; al
      // pausar la app o al vencer, la verdad vuelve y NADA quedó
      // escrito en el disco ni en la nube.
      _simPasiva!['fase'] = 'teatro';
      _persistirSimPasiva(); // el marcador sobrevive a un kill
      notifyListeners();
      _simPasivaT?.cancel();
      _simPasivaT = Timer(const Duration(seconds: 90), _simPasivaVolver);
      return totalReward;
    }
    await _persist();
    notifyListeners();
    return totalReward;
  }


  // ─── Utilidades de fecha ──────────────────────────────────────────────
  /// v4.3.0: El día cambia a las 04:00 AM (ciclo de vigilia).
  /// Si son las 03:59 AM, sigue siendo "ayer". A las 04:00 AM, es "hoy".
  /// v4.3.0: override inyectable para tests del ciclo de días.
  @visibleForTesting
  static DateTime? debugTodayOverride;

  DateTime _today() =>
      FireCalendar.vigilDayOf(DateTime.now(), override: debugTodayOverride);

  bool _isSameDay(DateTime a, DateTime b) => FireCalendar.isSameDay(a, b);

  /// v1.2.0: Sincronización con Supabase (si está configurado).
  /// v1.5.0: si Supabase falla o no hay red, retener el payload en la cola
  /// offline persistente. WorkManager lo enviará cuando recupere conexión.
  /// v1.5.5: doble vía — SyncQueue (cola offline) + upsertSelf directo.
  Future<void> _syncToCloud() async {
    // v5.0.0 (SQL MAESTRO del 2026-08-29): la puerta de escritura es
    // sync_progress — TOTALES de HOY idempotentes; el servidor calcula
    // los deltas y aplica los techos anti-trampas. La cola offline de
    // la era anterior (upserts a la tabla `leaderboard`, demolida) se
    // retira: la idempotencia por día hace que el siguiente sync con
    // red repare cualquier hueco automáticamente.
    //
    // v5.3.0 «EL MOTOR»: viaja TAMBIÉN el día de vigilia (p_day_key) —
    // sin él, el servidor abría su día a medianoche UTC y el cliente
    // a las 04:00 local: cualquier sync de la ventana intermedia
    // contaba el día entero DOS VECES. Y los bloques ahora son
    // muros resistidos + sesiones de monje (antes las segundas no
    // existían para el servidor: el 80 % del score nunca viajaba).
    SupabaseService.stageDailyTotals(
      focusMinutes: _focusMinutesToday,
      blocks: _wallsResistedToday + _focusBlocksToday,
      distractions: _dailyAttempts,
      dayKey: _today(),
    );

    // v5.0.0: stageDailyTotals + upsertSelf (compat) = sync_progress
    // real con racha y contador de vida. Los parámetros legacy se
    // ignoran en el servidor — solo viajan los totales diarios.
    await SupabaseService.upsertSelf(
      streak: _streakDays,
      status: _leaderboardFrozenUntil != null ? 'congelado' : 'activo',
      frozenUntil: _leaderboardFrozenUntil,
      intensity: _intensity,
      dream: _dream,
      hoursSaved: _hoursSaved,
      // v4.3.0 (FASE BLINDAJE): el testigo viaja como siempre.
      witnessOk: WitnessService.on,
      lifeDays: _lifeCleanDays,
      weekFire: _fireGainedThisWeek,
      leagueName: leagueName,
    );
  }

  /// v1.2.0: Temporizador real de pases (cuenta atrás en background).
  Timer? _passTimer;
  DateTime? _passEndTime;

  // v1.4.0: Dopamine Fade — Apagón Progresivo de 1 minuto.
  bool _dopamineFadeActive = false;
  double _dopamineFadeIntensity = 0.0; // 0.0..1.0
  bool get dopamineFadeActive => _dopamineFadeActive;
  double get dopamineFadeIntensity => _dopamineFadeIntensity;

  /// S1-FIX5 (hallazgo 5): canal de la alarma NATIVA del pase.
  /// El Timer de Dart se congela cuando el launcher pasa a segundo plano;
  /// AlarmManager sobrevive (mismo patrón que el peaje desde v1.7.0).
  /// El handler Kotlin "schedulePassAlarm" EXISTÍA (MainActivity) pero jamás
  /// fue invocado desde Dart → pase infinito si el proceso se congelaba.
  static const _passAlarmChannel =
      MethodChannel('com.fuego.launcher/peaje_alarm');

  /// Inicia un temporizador real para un pase mindful.
  /// v1.4.0: en el último minuto (60s), activa el Dopamine Fade:
  /// - Overlay negro translúcido que sube de 0.0 a 1.0 en 60s.
  /// - Atenuación de volumen del sistema de 1.0 a 0.0 en 60s (vía AudioFadeService).
  /// S1-FIX5: además programa la alarma nativa (ver abajo).
  /// v5.1.0 (ATARDECER DIGITAL): si este temporizador se REINICIA
  /// (prórroga del pase) mientras un atardecer ya anochece, se retira
  /// el cielo viejo ANTES de programar el nuevo: el sol VUELVE A
  /// SALIR para los minutos extra (Zeigarnik amable — la prórroga se
  /// siente como un nuevo día, no como un cielo que miente). El motor
  /// nativo (AtardecerOverlay.begin) es idempotente: sin este restore
  /// ignoraría la nueva llamada y el cielo moriría hacia el deadline
  /// ANTIGUO. Este guard lo hace imposible.
  void startPassTimer(Duration duration) {
    if (_dopamineFadeActive) {
      // El sol vuelve a salir para los minutos extra.
      AudioFadeService.restore();
    }
    _passEndTime = DateTime.now().add(duration);
    _dopamineFadeActive = false;
    _dopamineFadeIntensity = 0.0;
    _passTimer?.cancel();
    // v17.7 · el latido es ASÍNCRONO: consulta la verdad monotónica del
    // nativo antes de expulsar (ver abajo).
    _passTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_passEndTime == null) {
        timer.cancel();
        return;
      }
      final remaining = _passEndTime!.difference(DateTime.now());
      final remainingSeconds = remaining.inSeconds;

      // v2.3.0: Dopamine Fade en los últimos 30 segundos.
      // Solo llamamos startFade() UNA vez — el ValueAnimator nativo
      // maneja el progreso suavemente a 60fps. NO llamamos setFadeProgress
      // cada segundo porque eso causaría saltos visibles en el overlay.
      // El _dopamineFadeIntensity local se mantiene solo para UI de Flutter.
      if (remainingSeconds <= 30 && remainingSeconds > 0) {
        if (!_dopamineFadeActive) {
          _dopamineFadeActive = true;
          AudioFadeService.startFade();
        }
        _dopamineFadeIntensity = (30 - remainingSeconds) / 30.0;
        notifyListeners();
      }

      if (remaining.isNegative || remainingSeconds <= 0) {
        // v17.7 · LA CUENTA MONOTÓNICA (fin de la expulsión anticipada):
        // el reloj de PARED de Dart puede «vencer» antes de tiempo por un
        // salto de NTP/hora del sistema. Antes de expulsar, se consulta la
        // VERDAD monotónica del nativo (elapsedRealtime — el mismo reloj de
        // la alarma 7779): si aún queda tiempo, el vencimiento era falso y
        // el timer se RE-ARMA con la verdad. La cuenta atrás visible y la
        // expulsión real vuelven a ser la MISMA cifra.
        final restanteNativo = await AudioFadeService.passRemainingMsNative();
        if (restanteNativo > 1_500) {
          _passEndTime = DateTime.now()
              .add(Duration(milliseconds: restanteNativo));
          _dopamineFadeActive = false; // el sol vuelve a su sitio
          _dopamineFadeIntensity = 0.0;
          notifyListeners();
          return; // el latido siguiente sigue contando la verdad
        }
        timer.cancel();
        _passEndTime = null;
        _dopamineFadeActive = false;
        _dopamineFadeIntensity = 0.0;
        // S1-FIX5: el timer de Dart llegó primero — cancelar la alarma nativa
        // para que no despierte el móvil dos veces.
        _passAlarmChannel
            .invokeMethod('cancelPassAlarm')
            .catchError((_) {});
        // v2.9.14 FIX CRÍTICO: NO llamar restore() inmediatamente.
        // Antes, forceExpulsion() arranca un Thread que tarda 350ms+ en
        // completar (Recents+Home+PiP kill). Si llamamos restore()
        // inmediatamente, stopSelf() mata el servicio mid-expulsión →
        // NPEs, orphaned overlays, broken state.
        // Ahora: forceExpulsion() sin await, y onPassExpired() se llama
        // pero restore() se hace tras 5s (dar tiempo a que termine).
        AudioFadeService.forceExpulsion();
        _clearPersistedPassEnd();
        notifyListeners();
        onPassExpired();
        // v2.9.14: restaurar overlay/volumen/brillo tras 5s (no inmediato).
        Future.delayed(const Duration(seconds: 5), () {
          AudioFadeService.restore();
        });
      }
    });
    _persistPassEnd();
    // S1-FIX5 (hallazgo 5): programar la alarma NATIVA del pase. El handler
    // Kotlin existía desde v4.1.0 pero nadie lo llamaba → si Android congelaba
    // el proceso, el Timer.periodic moría y el pase no expiraba nunca.
    // La alarma dispara la expulsión vía PassAlarmReceiver (candado atómico
    // consumePassExpiry: no expulsa dos veces). Si el timer de Dart gana la
    // carrera, la cancela (ver arriba).
    _passAlarmChannel.invokeMethod('schedulePassAlarm', {
      'durationSeconds': duration.inSeconds,
      'appPackage': '', // v2.8.4: pase universal, sin paquete concreto
    }).catchError((_) {});
    // v4.4.0 — EL REGRESO DEL FADE ANTIGUO (lo echaba de menos el Director:
    // «antes el pase se oscurecía y silenciaba poco a poco, ya no»). El
    // timer de arriba solo tickea si Flutter está vivo — pero el usuario
    // está DENTRO de la app enemiga, así que el motor está congelado y el
    // fade jamás empezaba. Ahora la ALARMA NATIVA lo dispara a 30s del
    // final aunque el proceso esté dormido (DopamineFadeReceiver).
    final fadeStartIn = duration.inSeconds - 30;
    if (fadeStartIn > 5) {
      _passAlarmChannel.invokeMethod('scheduleDopamineFade', {
        'durationSeconds': fadeStartIn,
        // v6.3.0 (AUDITORÍA · MODO DEL ATARDECER): los PASES mindful
        // usan MODE_FULL (0) — el 92 % de noche del Peak-End diseñado.
        // Antes el receiver hardcodeaba HALF (50 %) y el «cielo» de los
        // pases llegaba solo a media luz.
        'mode': 0,
      }).catchError((_) {});
    }
  }

  /// v1.4.0: Cancelar manualmente un pase (cerrar antes de tiempo).
  /// Limpia el timer, el overlay y restaura el volumen.
  /// v2.8.4: también desactiva el pase universal en el nativo.
  void cancelPassTimer() {
    _passTimer?.cancel();
    _passTimer = null;
    _passEndTime = null;
    // S1-FIX5: también la alarma nativa muere con el timer manual.
    _passAlarmChannel.invokeMethod('cancelPassAlarm').catchError((_) {});
    // v4.4.0: y el fade nativo programado también (si quedaba pendiente).
    _passAlarmChannel.invokeMethod('cancelDopamineFade').catchError((_) {});
    final wasFadeActive = _dopamineFadeActive;
    _dopamineFadeActive = false;
    _dopamineFadeIntensity = 0.0;
    if (wasFadeActive) {
      // Solo restaurar si el fade estaba activo (evita pisar volumen del usuario).
      AudioFadeService.restore();
    }
    // v2.8.4: desactivar pase universal.
    AudioFadeService.setPassActive(false);
    _clearPersistedPassEnd();
    notifyListeners();
  }

  /// Persiste el tiempo de fin del pase en SharedPreferences.
  /// v5.1.0 FIX (bug cazado por test/liga_v51_test.dart): capturar el
  /// valor ANTES del await. El guard viejo leía `_passEndTime == null`
  /// antes del await y dereferenciaba `_passEndTime!` DESPUÉS — si el
  /// pase se cancelaba a mitad de la escritura (race TOCTOU: el Timer
  /// vence o cancelPassTimer() nullifica el campo durante el await de
  /// SharedPreferences), el `!` crasheaba con null check. Capturar una
  /// copia local elimina la carrera de raíz.
  Future<void> _persistPassEnd() async {
    final end = _passEndTime;
    if (end == null) return;
    await FireVault.savePassEnd(end);
  }

  /// v1.4.0: limpia la preferencia persistida del fin del pase.
  Future<void> _clearPersistedPassEnd() async {
    await FireVault.clearPassEnd();
  }

  /// Al iniciar la app, verifica si un pase estaba activo y reanuda el timer.
  /// v1.4.0: si el pase ya caducó mientras la app estaba cerrada, restaurar el
  /// volumen por si el Dopamine Fade lo dejó bajado (defensa contra crash).
  /// v1.5.0: ejecutar check Anti-Time Travel. Si detecta fraude, Modo Hielo 48h.
  Future<void> _restorePassTimer() async {
    // v1.5.0: Anti-Time Travel check. Si detecta fraude, NO restaurar pase.
    final legitTime = await AntiTimeTravelService.runCheck(this);
    if (!legitTime) {
      // Fraude detectado: Modo Hielo activo 48h.
      // El FireService ya tiene el hachazo -20 aplicado desde _triggerFraud.
      notifyListeners();
      return;
    }

    final endMs = (await FireVault.loadPassEnd())?.millisecondsSinceEpoch;
    if (endMs == null) return;
    _passEndTime = DateTime.fromMillisecondsSinceEpoch(endMs);
    final remaining = _passEndTime!.difference(DateTime.now());
    if (remaining.isNegative || remaining.inSeconds <= 0) {
      // El pase ya caducó mientras la app estaba cerrada.
      _passEndTime = null;
      await FireVault.clearPassEnd();
      // v1.4.0: defense — si el fade dejó el volumen bajado y la app cerró,
      // restaurar al reiniciar (no podemos saber si estaba activo, pero
      // restore() es idempotente si no se capturó volumen).
      await AudioFadeService.restore();
      onPassExpired();
    } else {
      // v2.8.4: reactivar pase universal en el nativo tras restart.
      // Si la app se cerró y se reabrió mientras el pase seguía activo,
      // el nativo perdió el estado passActive. Hay que restaurarlo.
      // v6.9.1 «EL REESCANEO»: restaurarlo CON su expiración real (la
      // persisted en FireVault) — sin tope era sinónimo de zombi.
      await AudioFadeService.setPassActive(
        true,
        expiryMs: endMs,
      );
      // Reanudar el timer.
      startPassTimer(remaining);
    }
  }
}


/// v14.52 · LA HORA DEL MONJE — el registro de un bloque completado
/// en la casa web: su duración, el pago REAL (tras el tope del día)
/// y lo que diría la tabla sin tope (para el copy honesto).
class RecordMonkHora {
  final int minutes;
  final int reward;
  final int tablaCompleta;

  /// v14.57 · P9B · LA FORJA EN EL CIERRE — la tirada del martillo
  /// que acompañó al primer bloque del día (null si ya había
  /// golpeado hoy o el bloque paga 0 por tope). La pantalla del
  /// cierre la narra: el mínimo garantizado SIEMPRE visible antes,
  /// la variable revelada SOLO al completar (error de predicción
  /// positivo — Schultz 2016: la sorpresa es la señal).
  final ForgeResult? forja;

  /// v14.58 · P8 · TEMPORAL · true = simulación de desarrollo
  /// (el botón flotante del monje): el pago será TEATRO aislado.
  final bool sim;
  const RecordMonkHora(
      {required this.minutes,
      required this.reward,
      required this.tablaCompleta,
      this.forja,
      this.sim = false});

  /// ¿El tope del día se comió parte del pago?
  bool get topeActivo => reward < tablaCompleta;
}
