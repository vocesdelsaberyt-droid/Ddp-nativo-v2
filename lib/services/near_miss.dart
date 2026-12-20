// lib/services/near_miss.dart
// ─────────────────────────────
// v5.15.0 «EL BUCLE» — LA LÍNEA DEL CASI (módulo puro).
//
// Arsenal Oscuro §6.2 · «El near-miss de liga»: «En el cierre de
// semana, junto a la fotografía congelada de LA SEMANA EN EL FUEGO,
// la liga informa de la distancia exacta: te faltaron N puntos para
// el ascenso. [...] Ese número convierte una semana terminada en una
// semana casi ganada, y el casi alimenta la siguiente con más fuerza
// que la victoria misma. Es, además, información verídica: no
// fabricamos escasez, revelamos una distancia real que ya existía.»
//
// REGLAS DE PRESENTACIÓN (estrictas — son la línea roja, testeadas):
//   1. SOLO clave de ascenso: la distancia al DESCENSO jamás se
//      informa. Nunca. (La investigación de ligas documentó el lado
//      oscuro: vergüenza del descenso, auto-descensos para huir.)
//   2. NUNCA por push: el dato espera en LA SEMANA EN EL FUEGO a que
//      el usuario llegue a él (INVESTIGACION-NOTIFICACIONES.md —
//      ratificado 3 veces).
//   3. SOLO cuando el casi es REAL: fuera de la banda del casi no
//      hay línea — «te faltaron 200 puntos» a quien hizo 40 no es
//      un casi, es una paliza. Inventar cercanía = presión falsa.
//
// PRE-LANZAMIENTO (contrato honesto): las piscinas las compone el
// SERVIDOR los lunes (FireLeague: piscina 30, 7 plazas — contrato de
// diseño, no dato consultable hasta la fase post-50k). Mientras no
// hay dato de liga, la línea vive del CASI LOCAL más honesto: la
// distancia a la SEMANA PERFECTA (la brasa de reserva) — días
// limpios reales que ya existen en el snapshot congelado. Cuando el
// servidor llegue, el casi de liga tiene prioridad (puntos > días:
// contra PERSONAS se compite mejor que contra uno mismo).
//
// CAPA: pura sobre FireLeague.perfectWeekDays (7). Sin estado, sin
// SharedPreferences, sin Flutter.

import 'fire_league.dart';

/// La línea que LA SEMANA EN EL FUEGO muestra bajo la tarjeta (en
/// privado: JAMÁS dentro de la tarjeta compartible — el casi es
/// combustible íntimo, no trofeo público).
class NearMissLine {
  const NearMissLine({required this.headline, required this.body});

  /// El titular: la distancia, en clave de ascenso. «A 2 DÍAS…»,
  /// «TE FALTARON 23 PUNTOS…», «SEMANA PERFECTA».
  final String headline;

  /// El cuerpo: una sola frase que apunta a la semana que empieza.
  final String body;
}

/// LA LÍNEA DEL CASI. Todo estático y puro.
class WeekNearMiss {
  WeekNearMiss._(); // nunca instanciable

  /// Banda del casi local: 5-6 días limpios de 7. Con menos, la
  /// distancia ya no es «casi» — es otra semana (y llamarla casi
  /// sería mentirle a quien no llegó ni a la mitad).
  static const int casiCleanDaysMin = FireLeague.perfectWeekDays - 2;

  /// Banda del casi de liga: al menos el 85 % del corte de ascenso.
  /// El corte lo entrega el servidor (post-50k: el score de la 7ª
  /// plaza); la REGLA de la banda vive aquí — auditable y testeada
  /// aunque el dato aún no exista.
  static const double leagueCasiRatio = 0.85;

  /// La línea del casi de la semana que cerró (null = no hay casi
  /// honesto: la semana se muestra sin línea — escasez de verdad).
  ///
  /// [cleanDays] días limpios del snapshot congelado. [brasaEarned]
  /// si la semana perfecta ganó la brasa de reserva (viene del
  /// snapshot: 'brasa'). [leagueMyScore] y [leaguePromotionCutoff]
  /// son el contrato post-50k (null hasta que el servidor componga
  /// piscinas): mi score semanal y el score de la 7ª plaza.
  static NearMissLine? forWeek({
    required int cleanDays,
    required bool brasaEarned,
    int? leagueMyScore,
    int? leaguePromotionCutoff,
  }) {
    // ── 1 · EL CASI DE LIGA (prioridad cuando el dato exista) ──
    // Solo si QUEDÓ fuera del ascenso pero pegado al corte: ahí
    // vive el casi (Clark & et al.: el near-miss moviliza como una
    // victoria). Debajo de la banda: la distancia sería un muro.
    if (leagueMyScore != null &&
        leaguePromotionCutoff != null &&
        leagueMyScore < leaguePromotionCutoff &&
        leagueMyScore >=
            (leaguePromotionCutoff * leagueCasiRatio).floor()) {
      final gap = leaguePromotionCutoff - leagueMyScore;
      return NearMissLine(
        headline: gap == 1 ? 'TE FALTÓ 1 PUNTO' : 'TE FALTARON $gap PUNTOS',
        body: 'para el ascenso. El casi vuelve con más fuerza que '
            'la victoria: la semana que empieza ya sabe el precio '
            'exacto de la puerta.',
      );
    }

    // ── 2 · LA SEMANA PERFECTA (la victoria también se nombra) ──
    // La brasa se concede en silencio al rodar la semana; LA SEMANA
    // EN EL FUEGO es donde el usuario se entera. Bóveda llena: la
    // semana perfecta no caduca — es historia (jamás «te lo
    // perdiste»: cero vergüenza, canon §13).
    if (cleanDays >= FireLeague.perfectWeekDays) {
      if (brasaEarned) {
        return const NearMissLine(
          headline: 'SEMANA PERFECTA',
          body: 'Siete días firmados. La brasa de reserva ya es tuya: '
              'las semanas perfectas no se celebran, se guardan.',
        );
      }
      return const NearMissLine(
        headline: 'SEMANA PERFECTA',
        body: 'Siete días firmados. La bóveda de brasas ya estaba '
            'llena — pero esto no caduca: acaba de entrar en tu '
            'historia.',
      );
    }

    // ── 3 · EL CASI LOCAL: a N días de la semana perfecta ──
    if (cleanDays >= casiCleanDaysMin) {
      final gap = FireLeague.perfectWeekDays - cleanDays;
      return NearMissLine(
        headline: gap == 1
            ? 'A 1 DÍA DE LA SEMANA PERFECTA'
            : 'A $gap DÍAS DE LA SEMANA PERFECTA',
        body: 'La brasa de reserva quedó a la distancia de un gesto. '
            'El casi de esta semana es el combustible de la que '
            'empieza.',
      );
    }

    // ── 4 · Sin casi honesto: sin línea. ──
    return null;
  }
}
