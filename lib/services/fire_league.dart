// lib/services/fire_league.dart
// ─────────────────────────────
// v5.12.0 «LA LIGA» — LAS LIGAS Y LA SEMANA (módulo puro).
//
// QUÉ ES: el conocimiento puro de las ligas semanales y de la vida
// en semanas: los 5 tiers (BRASA→SOL) y sus reglas de clamping, el
// contrato de diseño de las piscinas (30 usuarios, 7 plazas de
// ascenso — el estándar de Duolingo, validado con investigación en
// INVESTIGACION-LIGAS-V5120.md), la semana perfecta que gana una
// brasa, los porqués de los pases y su patrón semanal, y la
// construcción del SNAPSHOT congelado de la semana que cierra
// (LA SEMANA EN EL FUEGO). Constantes + funciones puras. Sin
// estado, sin SharedPreferences, sin Flutter.
//
// POR QUÉ EXISTE: esta lógica vivía metida en FireService entre
// getters, setters y tres métodos de rollover que se contaban
// historias de distintas eras (D3, D5, D6 y v4.9.0). Centralizarla
// permite: (1) ver TODA la temporada de un vistazo (tiers, piscina,
// semana, porqués, ceremonia), (2) blindar con tests las reglas que
// la investigación validó (piscina 30, 7 ascensos, capturar ANTES
// de resetear — best practice externa: una tabla que se resetea sin
// reconocer lo logrado desmantela el valor percibido), y (3) que la
// futura composición de piscinas en servidor (post-50k) toque UN
// archivo. FireService conserva su API intacta: cada constante como
// alias suyo y cada método delegando en estas funciones puras.
//
// CAPA: depende de FireCalendar (la semana empieza el lunes) y de
// FireEconomy (la brasa guardada tiene su techo allí). El
// estrangulamiento respeta el orden de las capas: nunca al revés.

import 'fire_calendar.dart';
import 'fire_economy.dart';

/// Las ligas y la vida en semanas. Todo estático y puro.
class FireLeague {
  FireLeague._(); // nunca instanciable

  // ─── D6 · Los tiers ───────────────────────────────────────────────
  /// Nombres de las 5 ligas, de la brasa al sol. 5 tiers (no los 10
  /// de Duolingo): el techo llega en 5 semanas perfectas — alcanzable,
  /// coherente con un KPI de hábito (no de tiempo de uso).
  static const List<String> leagueNames = [
    'BRASA', 'LLAMA', 'HOGUERA', 'INCENDIO', 'SOL',
  ];

  /// Nivel de liga saneado: nunca negativo, nunca más allá del SOL.
  static int clampLevel(int level) =>
      level.clamp(0, leagueNames.length - 1);

  /// El nombre del tier [level] (con clamping: −1 y 99 son válidos).
  static String nameFor(int level) => leagueNames[clampLevel(level)];

  /// ¿Es el tier supremo (SOL)? Para el endgame ceremonial.
  static bool isTopLeague(int level) =>
      clampLevel(level) == leagueNames.length - 1;

  // ─── D6 · El contrato de las piscinas ─────────────────────────────
  /// Tamaño de la piscina semanal. 30 es el estándar validado del
  /// rey de la categoría (Duolingo: +25 % de uso atribuido a sus
  /// ligas de 30). El SERVIDOR compondrá las piscinas los lunes
  /// (composición real: fase post-50k); localmente es contrato de
  /// diseño, no dato consultable.
  static const int leaguePoolSize = 30;

  /// Plazas de ascenso por semana: 7 de 30 = el 23 % del pool sube.
  /// (Duolingo promueve 7-10; más suben de los que la mitad — la
  /// tabla empuja hacia arriba.)
  static const int leaguePromotionSlots = 7;

  // ─── D5 · La semana perfecta ──────────────────────────────────────
  /// Días limpios (lun-dom) que hacen una semana perfecta.
  static const int perfectWeekDays = 7;

  /// ¿Esta semana cerrada gana la brasa de reserva? Requisitos: fue
  /// perfecta (≥7 días limpios contados) y aún hay hueco (el techo
  /// vive en FireEconomy.maxBrasaGuardada).
  static bool earnsPerfectWeekBrasa({
    required int weekCleanDays,
    required int brasaGuardada,
  }) =>
      weekCleanDays >= perfectWeekDays &&
      brasaGuardada < FireEconomy.maxBrasaGuardada;

  // ─── La semana rueda los lunes ───────────────────────────────────
  /// ¿El día [day] pertenece a una semana POSTERIOR a la semana
  /// [registered]? (El folio en blanco del lunes: el detector de
  /// cambio de semana que usan el tracker de la perfecta, el delta
  /// de la liga y los porqués.)
  static bool isNewerWeek(DateTime registered, DateTime day) =>
      FireCalendar.mondayOf(day).isAfter(registered);

  // ─── D3 · Los porqués de los pases ────────────────────────────────
  /// Etiquetas canónicas del disparador del pase (una por toque,
  /// opcionales). El patrón semanal es autoconocimiento — data de
  /// comportamiento, nunca castigo.
  static const List<String> passReasons = [
    'Urgencia real', 'Aburrimiento', 'Ansiedad', 'Hábito', 'Alguien más',
  ];

  /// Cuenta un porqué y devuelve el mapa NUEVO (el original queda
  /// intacto: pureza funcional, cero aliasing).
  static Map<String, int> recordPassReason(
      Map<String, int> counts, String reason) =>
      {...counts, reason: (counts[reason] ?? 0) + 1};

  /// El patrón de la semana: (motivo dominante, % de los pases).
  /// null si no hay datos. En empate gana el PRIMERO registrado
  /// (orden de inserción del mapa): el primer hábito detectado es
  /// el que se nombra — comportamiento heredado, documentado aquí.
  static (String, int)? topPassReason(Map<String, int> counts) {
    if (counts.isEmpty) return null;
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return null;
    final top = counts.entries
        .reduce((a, b) => a.value >= b.value ? a : b);
    return (top.key, ((top.value / total) * 100).round());
  }

  // ─── v4.9.0 · EL SNAPSHOT DE LA SEMANA QUE CIERRA ────────────────
  /// ¿Hay que congelar el resumen de la semana? Solo si la semana de
  /// HOY ya es posterior a la semana registrada y la cerrada tuvo
  /// fuego (semana vacía = sin ceremonia: escasez estética).
  /// Best practice externa (INVESTIGACION-LIGAS-V5120.md §3): una
  /// tabla que se resetea SIN reconocer lo logrado desmantela el
  /// valor percibido — capturar ANTES de resetear no es opcional.
  static bool shouldCaptureSnapshot({
    required DateTime? fireWeek,
    required DateTime todayWeek,
    required int fireGainedThisWeek,
  }) =>
      fireWeek != null &&
      todayWeek.isAfter(fireWeek) &&
      fireGainedThisWeek > 0;

  /// Días limpios que entra al snapshot: los contados MÁS el día que
  /// cierra si pertenece a la semana capturada y fue limpio (el
  /// tracker aún no lo ha sumado — el lunes 00:04 es el último
  /// instante en que esos números viven).
  static int snapshotCleanDays({
    required int weekCleanDays,
    required bool closedInCapturedWeek,
    required bool lastClosedDayClean,
  }) =>
      weekCleanDays +
      ((closedInCapturedWeek && lastClosedDayClean) ? 1 : 0);

  /// El snapshot congelado (LA SEMANA EN EL FUEGO): las 7 llaves del
  /// contrato que lee la review de los lunes más la 8ª de v5.15.0
  /// ('brasa': si la semana ganó la brasa de reserva — alimenta LA
  /// LÍNEA DEL CASI, near_miss.dart). savedAt se fija UNA vez
  /// aquí (una sola verdad: en la era anterior se llamaba a now() dos
  /// veces y los dos sellos podían diferir en microsegundos).
  static Map<String, dynamic> buildWeekSnapshot({
    required DateTime fireWeek,
    required int fire,
    required int walls,
    required int cleanDays,
    required int streak,
    required int lifeDays,
    required DateTime savedAt,
    bool brasaEarned = false,
  }) =>
      {
        'weekStart': fireWeek.millisecondsSinceEpoch,
        'fire': fire,
        'walls': walls,
        'cleanDays': cleanDays,
        'streak': streak,
        'lifeDays': lifeDays,
        'savedAt': savedAt.millisecondsSinceEpoch,
        'brasa': brasaEarned,
      };
}
