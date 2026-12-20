// ═══════════════════════════════════════════════════════════════════
// LOS BOTS DE LA LIGA — la manada de arranque (v2.0)
// «Cuando hay poco contrincante, cómo va a ser al principio de la app»:
// una liga recién nacida no puede estar vacía (nadie compite contra
// nadie). Cada cohorte se rellena hasta 30 con una manada DETERMINISTA
// por (liga, día): todos los jugadores de la misma cohorte ven LOS
// MISMOS bots con los mismos fuegos — una población estable que arde,
// sube y baja cada día, y que los jugadores REALES van desplazando a
// medida que llegan (siempre se muestran primero los reales).
// Reglas de honestidad: los bots NUNCA llevan chip premium ni sello,
// no roban el trono sin lucha (el #1 bot respira a ~185, un jugador
// con semana perfecta lo alcanza) y el rival del duelo es siempre un
// REAL si existe.
// ═══════════════════════════════════════════════════════════════════
import 'dart:math' as math;

import 'league_backend.dart';

class BotMerge {
  /// Los nombres de la casa (canon), sin los que ya lleven jugadores reales.
  static const _kNames = [
    'Víctor', 'Nayeli', 'Iker', 'Sofía', 'Marco', 'Lucía', 'María',
    'Bruno', 'Elena', 'Quique', 'Rosa', 'Tomás', 'Vera', 'Unai',
    'Petra', 'Chano', 'Olga', 'Dani', 'Nerea', 'Iván', 'Salma', 'Leo',
    'Alma', 'Gael', 'Nora', 'Teo', 'Iris', 'Marcos', 'Luz', 'Aitor',
    'Amaia', 'Julen', 'Maider', 'Oier', 'Uxue', 'Gorka', 'Leire',
  ];

  /// RNG determinista mulberry32 (misma firma que el canon).
  static double _rnd(math.Random r) => r.nextDouble();

  /// La manada completa de una liga en un día concreto.
  /// [realPlayers] sin bots; devuelve el tablero COMPLETO (reales + bots,
  /// hasta [size]) ordenado por fuego de semana.
  static List<RemotePlayer> merge({
    required List<RemotePlayer> realPlayers,
    required int league,
    required DateTime day,
    int size = 30,
  }) {
    final reals = realPlayers.where((p) => !p.isBot).toList()
      ..sort((a, b) => b.weekFire.compareTo(a.weekFire));
    final taken = reals.map((p) => p.name.toUpperCase()).toSet();
    final need = size - reals.length;
    if (need <= 0) return reals.take(size).toList();

    // semilla de LIGA (nombres estables) y de DÍA (fuegos que evolucionan)
    final nameRng = math.Random(977 * (league + 1));
    final dayKey = day.year * 1000 + day.month * 40 + day.day;
    final dayRng = math.Random(7919 * (league + 1) + dayKey * 31);

    final pool = _kNames.where((n) => !taken.contains(n.toUpperCase())).toList()..shuffle(nameRng);
    final bots = <RemotePlayer>[];
    for (int i = 0; i < math.min(need, pool.length); i++) {
      // la curva de la manada: cabeza ~150-190 · medio ~80-120 · cola ~15-60
      final frac = need <= 1 ? .5 : i / (need - 1);
      double base;
      if (frac < .12) {
        base = 150 + _rnd(dayRng) * 40; // la cabeza
      } else if (frac < .5) {
        base = 90 + _rnd(dayRng) * 45; // el cuerpo
      } else {
        base = 18 + _rnd(dayRng) * 55; // la cola
      }
      // el día a día: la manada ARDE un poco cada día (±10%)
      base *= .9 + _rnd(dayRng) * .2;
      // la cabeza JAMÁS pasa de 199 (el sol de 220+ lo encienden los
      // campeones de verdad) y la cola jamás baja de 10 (nadie nace apagado)
      final weekFire = base.round().clamp(10, 199);
      // HOY: proporcional a su ritmo, nunca más de 96 (el plasma de 90+
      // queda para los campeones de verdad)
      final today = (weekFire * (.28 + _rnd(dayRng) * .30)).round().clamp(0, 96);
      final yday = (today * (.7 + _rnd(dayRng) * .5)).round().clamp(0, 100);
      final streak = (2 + _rnd(dayRng) * 40).round();
      final legacy = (weekFire * (8 + _rnd(dayRng) * 60)).round();
      bots.add(RemotePlayer(
        id: 'bot-$league-$i',
        name: pool[i],
        weekFire: weekFire,
        today: today,
        yday: yday,
        streak: streak,
        legacy: legacy,
        isBot: true,
      ));
    }
    final all = [...reals, ...bots]..sort((a, b) => b.weekFire.compareTo(a.weekFire));
    return all.take(size).toList();
  }
}
