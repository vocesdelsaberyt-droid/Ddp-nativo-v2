// lib/services/fire_calendar.dart
// ─────────────────────────────
// v5.8.0 «LA FORJA» — EL CALENDARIO DEL FUEGO (módulo puro).
//
// QUÉ ES: toda la aritmética de días y semanas del juego vive aquí,
// en funciones PURAS (sin estado, sin SharedPreferences, sin Flutter).
// Es el espejo EXACTO del contrato del servidor (sync_progress):
//   · El día cambia a las 04:00 local (ciclo de vigilia).
//   · La semana de la liga arranca en el LUNES del día de vigilia.
//   · p_day_key viaja como 'YYYY-MM-DD' del día de vigilia local
//     (nunca UTC: el servidor ya clampa a [hoy−2, hoy]).
//
// POR QUÉ EXISTE: la lógica de días vivía repartida entre
// FireService._today() y SupabaseService._isoDay(). Cualquier
// desincronía entre las dos producía doble conteo por zona horaria
// (el bug que v5.3.0 «EL MOTOR» mató a base de parches). Ahora hay
// UNA sola fuente de verdad, testeada en solitario: el día que ve
// el servidor es por construcción el mismo que ve el juego.
//
// Este módulo es el primer peldaño del estrangulamiento de
// FireService (veredicto de la auditoría maestra: extraer módulos,
// NUNCA reescribir desde cero). FireService conserva su API pública
// intacta y delega aquí.

/// Matemática del tiempo del juego. Todo estático y puro.
class FireCalendar {
  FireCalendar._(); // nunca instanciable

  /// El día cambia a las 04:00 (ciclo de vigilia): a las 03:59
  /// sigue siendo "ayer"; a las 04:00, "hoy".
  static const int vigilHour = 4;

  /// Horario de sueño (23:00–07:00): NO suma fuego pasivo y se
  /// descuenta del tiempo de pantalla apagada.
  static const int sleepHourStart = 23;
  static const int sleepHourEnd = 7;

  /// Día de VIGILIA de [now].
  ///
  /// [override] reemplaza el reloj por completo (tests): se devuelve
  /// TAL CUAL, igual que hacía FireService.debugTodayOverride.
  static DateTime vigilDayOf(DateTime now, {DateTime? override}) {
    if (override != null) return override;
    // Si son antes de las 04:00, el día "de vigilia" es el anterior.
    if (now.hour < vigilHour) {
      final yesterday = now.subtract(const Duration(days: 1));
      return DateTime(yesterday.year, yesterday.month, yesterday.day);
    }
    return DateTime(now.year, now.month, now.day);
  }

  /// Día de vigilia de AHORA (con override inyectable para tests).
  static DateTime today({DateTime? override}) =>
      vigilDayOf(DateTime.now(), override: override);

  /// Lunes de la semana de [d] (la semana de la liga).
  static DateTime mondayOf(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    return date.subtract(Duration(days: date.weekday - 1));
  }

  /// ¿[a] y [b] son el mismo día de calendario?
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 'YYYY-MM-DD' de [d] — el formato de p_day_key.
  /// JAMÁS UTC: el servidor ya clampa el rango.
  static String isoDay(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Devuelve el tiempo de [start] a [end] SIN los tramos que caen
  /// en horario de sueño (23:00–07:00). Recorre hora a hora para ser
  /// correcto con ventanas que cruzan la medianoche.
  ///
  /// [total] se mantiene por paridad con la firma histórica de
  /// FireService._subtractSleepHours (el cuerpo ignora el total y
  /// recalcula desde las horas efectivas, como siempre hizo).
  static Duration subtractSleepHours(
      DateTime start, DateTime end, Duration total) {
    int effectiveMs = 0;
    DateTime cursor = start;
    while (cursor.isBefore(end)) {
      final nextHour = DateTime(cursor.year, cursor.month, cursor.day,
          cursor.hour + 1);
      final segmentEnd = nextHour.isBefore(end) ? nextHour : end;
      final hour = cursor.hour;
      final isSleep = hour >= sleepHourStart || hour < sleepHourEnd;
      if (!isSleep) {
        effectiveMs += segmentEnd.difference(cursor).inMilliseconds;
      }
      cursor = segmentEnd;
    }
    return Duration(milliseconds: effectiveMs);
  }
}
