// lib/liga/liga_model.dart
// ═══════════════════════════════════════════════════════════════════
// v13.13.0 «LA LIGA NATIVA» — EL MODELO PURO.
//
// El mandato del Director: la Liga en Flutter NATIVO, replicada
// uno a uno, fluida como la casa. Este archivo es el puerto
// EXACTO del modelo del canon (fuego-v37.20.html): mismas
// cifras, mismas curvas, misma semilla — para que la Liga nativa
// muestre LA MISMA VERDAD que el canon mostraba.
//
// Aquí vive lo puro: el usuario de la piscina, los tiers del
// legado (YESCA→LEYENDA), la semana de cada usuario (generada
// con la MISMA semilla determinista del canon), la evolución de
// la llama por el fuego de hoy, y el duelo diario. Sin Flutter,
// sin estado, sin red: solo matemática.
// ═══════════════════════════════════════════════════════════════════

import 'dart:math' as math;

/// Un alma de la piscina — el mismo contrato del canon.
class LigaUser {
  const LigaUser({
    required this.name,
    required this.fire,
    this.today = 0,
    this.yday = 0,
    this.streak = 0,
    this.legacy = 0,
    this.legend = false,
    this.premium = false,
    this.weeksWon = 0,
    this.you = false,
    this.rank = 999,
  });

  final String name;
  final int fire; // fuegos de LA SEMANA
  final int today; // fuego de hoy (0..100)
  final int yday; // fuego de ayer
  final int streak; // días ardiendo
  final int legacy; // quemados totales
  final bool legend;
  final bool premium; // EL DORADO
  final int weeksWon; // sellos (3+ = check)
  final bool you;
  final int rank;

  LigaUser copyWith({int? rank, int? fire, int? today}) => LigaUser(
        name: name,
        fire: fire ?? this.fire,
        today: today ?? this.today,
        yday: yday,
        streak: streak,
        legacy: legacy,
        legend: legend,
        premium: premium,
        weeksWon: weeksWon,
        you: you,
        rank: rank ?? this.rank,
      );

  /// v13.19 · LA FORJA — el nombre nuevo viaja con todo lo demás.
  LigaUser copyWithName(String nuevo) => LigaUser(
        name: nuevo,
        fire: fire,
        today: today,
        yday: yday,
        streak: streak,
        legacy: legacy,
        legend: legend,
        premium: premium,
        weeksWon: weeksWon,
        you: you,
        rank: rank,
      );

  factory LigaUser.fromRow(Map<String, dynamic> r, {String? me, int? rank}) {
    var nm = ((r['name'] as String?) ?? '').trim();
    if (nm.length > 24) nm = nm.substring(0, 24);
    return LigaUser(
      name: nm,
      fire: (r['fire'] as num?)?.toInt() ?? 0,
      today: (((r['today'] as num?)?.toInt() ?? 0)).clamp(0, 100),
      yday: (r['yday'] as num?)?.toInt() ?? 0,
      streak: (r['streak'] as num?)?.toInt() ?? 0,
      legacy: (r['legacy'] as num?)?.toInt() ?? 0,
      legend: (r['legend'] as bool?) ?? false,
      premium: (r['premium'] as bool?) ?? false,
      weeksWon: ((r['weeks_won'] ?? r['weeksWon']) as num?)?.toInt() ?? 0,
      you: me != null && me.isNotEmpty && nm == me,
      rank: rank ?? 999,
    );
  }
}

/// Los tiers del LEGADO — quemados de toda la vida.
/// Los MISMOS umbrales y colores del canon.
class LegadoTier {
  const LegadoTier(this.min, this.name, this.hex, this.ring, this.unlock);
  final int min;
  final String name;
  final String hex;
  final double ring;
  final String unlock;
}

/// LA VERDAD del canon: los 7 tiers del legado.
const List<LegadoTier> legado = [
  LegadoTier(0, 'YESCA', '#8A8579', 0.28, 'la llama existe · 1 lengua'),
  LegadoTier(400, 'BRASA', '#C77B24', 0.32, 'el núcleo arde · 2ª capa'),
  LegadoTier(1500, 'ANTORCHA', '#FF8A1F', 0.36, 'las chispas se desprenden'),
  LegadoTier(5000, 'FARO', '#FFB53D', 0.42, 'el aura · halo permanente'),
  LegadoTier(15000, 'VOLCÁN', '#FFD166', 0.50, 'la estatura · +15% altura'),
  LegadoTier(40000, 'FÉNIX', '#FFE9B8', 0.55, 'llama azul de plasma'),
  LegadoTier(100000, 'LEYENDA', '#FFF3D9', 0.62, 'llama blanco-oro · corona'),
];

LegadoTier legadoFor(int v) {
  var best = legado[0];
  for (final r in legado) {
    if (v >= r.min) best = r;
  }
  return best;
}

LegadoTier? legadoNext(int v) {
  for (final r in legado) {
    if (v < r.min) return r;
  }
  return null;
}

double legadoProgress(int v) {
  final next = legadoNext(v);
  if (next == null) return 1;
  final cur = legadoFor(v);
  return ((v - cur.min) / (next.min - cur.min)).clamp(0.0, 1.0);
}

// ═══════════════════════════════════════════════════════════════════
// LA SEMILLA — la misma firma del canon (djb2 % 9973).
// Dos usuarios jamás comparten llama.
// ═══════════════════════════════════════════════════════════════════
int seedHash(String str) {
  var h = 5381;
  for (var i = 0; i < str.length; i++) {
    h = (h << 5) + h + str.codeUnitAt(i); // envuelve a 64 bits;
    // el canon (JS) corta a 32 con signo: los bits bajos coinciden
  }
  final h32 = h.toSigned(32); // el |0 del canon
  return (h32.abs() % 9973) + 1; // Math.abs → módulo → +1
}

// ═══════════════════════════════════════════════════════════════════
// LA EVOLUCIÓN — el fuego de hoy (0..100) manda el tamaño y la
// paleta de la llama. La MISMA curva del canon (evoToday).
// ═══════════════════════════════════════════════════════════════════
const List<List<double>> _evoHoy = [
  [0, .05], [10, .09], [25, .16], [40, .25], [55, .34],
  [70, .46], [85, .60], [90, .97], [100, 1],
];

double evoDeHoy(int today) {
  final t = today.clamp(0, 100).toDouble();
  if (t <= _evoHoy[0][0]) return _evoHoy[0][1];
  for (var i = 1; i < _evoHoy.length; i++) {
    if (t <= _evoHoy[i][0]) {
      final x0 = _evoHoy[i - 1][0], y0 = _evoHoy[i - 1][1];
      final x1 = _evoHoy[i][0], y1 = _evoHoy[i][1];
      return y0 + (y1 - y0) * ((t - x0) / (x1 - x0));
    }
  }
  return 1;
}

/// La talla de la llama de fila (el radio del asiento) — canon.
const List<double> tallaR = [14, 18.5, 23, 28, 33];
int tallaDe(int today) => (today.clamp(0, 100) / 20).floor().clamp(0, 4);

// ═══════════════════════════════════════════════════════════════════
// LA SEMANA — los 7 días de cada usuario, generados con la MISMA
// semilla determinista del canon (userWeek): el pasado queda
// congelado, hoy late vivo, el futuro calla.
// ═══════════════════════════════════════════════════════════════════
class SemanaCfg {
  const SemanaCfg(
      {required this.semana,
      required this.hoyIdx,
      this.congeladas = const []});
  final int semana; // nº de semana de la temporada
  final int hoyIdx; // 0=lunes … 6=domingo
  final List<int> congeladas; // los días pasados del TÚ (WEEKCFG.frozen)
}

/// La semana del CANON, tal cual (WEEKCFG = {week:9, todayIdx:3,
/// frozen:[12,9,12]}): la Liga muestra siempre Jueves con 4/7 —
/// la réplica 1 a 1 del prototipo HTML manda.
const SemanaCfg semanaCanon =
    SemanaCfg(semana: 9, hoyIdx: 3, congeladas: [12, 9, 12]);

/// El texto de la cabecera (lgMetaText del canon):
/// ownerWeek = 1 + (9 - 9) = 1 → «TU 1ª SEMANA».
const String metaSemana = 'TU 1ª SEMANA';

/// El índice de HOY (lunes=0) — la semana del canon empieza lunes.
int hoyIdxDe(DateTime ahora) => ahora.weekday - 1;

const List<String> diasLetra = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

/// Los 7 días de [u] — el mismo generador del canon.
List<int?> semanaDe(LigaUser u, SemanaCfg cfg, {List<int>? congeladas}) {
  final days = List<int?>.filled(7, null);
  final ti = cfg.hoyIdx.clamp(0, 6);
  final remaining = math.max(0, u.fire - u.today);
  if (u.you && congeladas != null && congeladas.length >= ti) {
    for (var i = 0; i < ti; i++) {
      days[i] = congeladas[i];
    }
  } else if (ti > 0) {
    var s = (seedHash(u.name) * 2654435761 + cfg.semana * 40503) %
        4294967296; // >>> 0 del canon
    final rnd = () {
      s = (s * 1664525 + 1013904223) % 4294967296;
      return s / 4294967296;
    };
    final w = <double>[];
    var sum = 0.0;
    for (var i = 0; i < ti; i++) {
      final v = .45 + rnd() * 1.1;
      w.add(v);
      sum += v;
    }
    var acc = 0;
    for (var i = 0; i < ti - 1; i++) {
      final v = (remaining * w[i] / sum).round();
      days[i] = v;
      acc += v;
    }
    days[ti - 1] = math.max(0, remaining - acc);
  }
  days[ti] = u.today;
  return days;
}

// ═══════════════════════════════════════════════════════════════════
// EL DUELO — cada madrugada el sistema empareja al rival más
// parecido. Cierra a las 23:59; gana quien más arda HOY.
// El botín: +5 fuegos a la semana.
// ═══════════════════════════════════════════════════════════════════
class Duelo {
  const Duelo({required this.rival, this.revancha = false});
  final String rival;
  final bool revancha;
}

/// El rival de hoy: el que está justo DETRÁS en la tabla (la
/// pareja más natural del canon — TÚ #8 vs Bruno #9).
String rivalDe(List<LigaUser> pool) {
  final you = pool.where((u) => u.you).firstOrNull;
  if (you == null) return pool.isNotEmpty ? pool.last.name : '';
  final idx = pool.indexWhere((u) => u.rank == you.rank);
  if (idx >= 0 && idx + 1 < pool.length) return pool[idx + 1].name;
  if (idx > 0) return pool[idx - 1].name;
  return '';
}

// ═══════════════════════════════════════════════════════════════════
// LA PISCINA — el estado vivo de LA LIGA.
// ═══════════════════════════════════════════════════════════════════
class LigaEstado {
  LigaEstado({
    required this.pool,
    required this.cfg,
    this.duelo,
    this.expandida = false,
  });

  final List<LigaUser> pool;
  final SemanaCfg cfg;
  final Duelo? duelo;
  final bool expandida;

  LigaUser? get yo => pool.where((u) => u.you).firstOrNull;

  /// El portero: el nº7, custodia el último asiento que asciende.
  LigaUser? get portero =>
      pool.where((u) => u.rank == 7).firstOrNull ??
      (pool.length >= 7 ? pool[6] : null);

  /// El cazador: el nº8, quiere tu silla si estás dentro.
  LigaUser? get cazador =>
      pool.where((u) => u.rank == 8).firstOrNull ??
      (pool.length >= 8 ? pool[7] : null);

  LigaEstado conPool(List<LigaUser> nueva, {bool? expandida}) {
    var r = 1;
    final ordenada = [...nueva]..sort((a, b) {
        final c = b.fire.compareTo(a.fire);
        if (c != 0) return c;
        return a.name.compareTo(b.name);
      });
    final pintada = ordenada.map((u) => u.copyWith(rank: r++)).toList();
    return LigaEstado(
      pool: pintada,
      cfg: cfg,
      duelo: duelo,
      expandida: expandida ?? this.expandida,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// ═══════════════════════════════════════════════════════════════════
// LA PISCINA DE FÁBRICA — el elenco EXACTO del canon
// (fuego-v37.20.html · const INITIAL): mismos nombres en su caja
// original (Víctor, Nayeli, Iker…), mismos fuegos, mismos legados.
// ═══════════════════════════════════════════════════════════════════
const List<Map<String, dynamic>> _piscinaFabrica = [
  {'rank': 1, 'name': 'Víctor', 'fire': 187, 'today': 100, 'yday': 92, 'streak': 61, 'legacy': 16400, 'legend': true, 'premium': true, 'weeksWon': 7},
  {'rank': 2, 'name': 'Nayeli', 'fire': 172, 'today': 76, 'yday': 70, 'streak': 28, 'legacy': 9300, 'weeksWon': 3},
  {'rank': 3, 'name': 'Iker', 'fire': 158, 'today': 58, 'yday': 64, 'streak': 12, 'legacy': 6800},
  {'rank': 4, 'name': 'Sofía', 'fire': 141, 'today': 69, 'yday': 60, 'streak': 44, 'legacy': 12400, 'premium': true, 'weeksWon': 5},
  {'rank': 5, 'name': 'Marco', 'fire': 128, 'today': 52, 'yday': 48, 'streak': 9, 'legacy': 4100},
  {'rank': 6, 'name': 'Lucía', 'fire': 118, 'today': 47, 'yday': 47, 'streak': 17, 'legacy': 5600},
  {'rank': 7, 'name': 'María', 'fire': 98, 'today': 71, 'yday': 63, 'streak': 33, 'legacy': 3400},
  {'rank': 8, 'name': 'TÚ', 'fire': 95, 'today': 62, 'yday': 56, 'streak': 34, 'legacy': 2850, 'you': true, 'weeksWon': 2},
  {'rank': 9, 'name': 'Bruno', 'fire': 91, 'today': 62, 'yday': 58, 'streak': 6, 'legacy': 720},
  {'rank': 10, 'name': 'Elena', 'fire': 84, 'today': 38, 'yday': 31, 'streak': 21, 'legacy': 3900},
  {'rank': 11, 'name': 'Quique', 'fire': 81, 'today': 49, 'yday': 44, 'streak': 14, 'legacy': 2600},
  {'rank': 12, 'name': 'Rosa', 'fire': 79, 'today': 26, 'yday': 30, 'streak': 5, 'legacy': 1900},
  {'rank': 13, 'name': 'Tomás', 'fire': 76, 'today': 41, 'yday': 36, 'streak': 11, 'legacy': 1600},
  {'rank': 14, 'name': 'Vera', 'fire': 74, 'today': 18, 'yday': 14, 'streak': 3, 'legacy': 350},
  {'rank': 15, 'name': 'Unai', 'fire': 71, 'today': 33, 'yday': 28, 'streak': 9, 'legacy': 1100},
  {'rank': 16, 'name': 'Petra', 'fire': 69, 'today': 0, 'yday': 6, 'streak': 2, 'legacy': 6100},
  {'rank': 17, 'name': 'Chano', 'fire': 66, 'today': 29, 'yday': 24, 'streak': 8, 'legacy': 2400},
  {'rank': 18, 'name': 'Olga', 'fire': 64, 'today': 36, 'yday': 30, 'streak': 13, 'legacy': 4200},
  {'rank': 19, 'name': 'Dani', 'fire': 61, 'today': 14, 'yday': 10, 'streak': 4, 'legacy': 800},
  {'rank': 20, 'name': 'Nerea', 'fire': 59, 'today': 31, 'yday': 26, 'streak': 7, 'legacy': 1750},
  {'rank': 21, 'name': 'Iván', 'fire': 56, 'today': 7, 'yday': 3, 'streak': 2, 'legacy': 480},
  {'rank': 22, 'name': 'Salma', 'fire': 54, 'today': 23, 'yday': 19, 'streak': 10, 'legacy': 2900},
  {'rank': 23, 'name': 'Leo', 'fire': 51, 'today': 27, 'yday': 22, 'streak': 6, 'legacy': 950},
  {'rank': 24, 'name': 'Alma', 'fire': 49, 'today': 2, 'yday': 1, 'streak': 1, 'legacy': 120},
  {'rank': 25, 'name': 'Gael', 'fire': 47, 'today': 19, 'yday': 15, 'streak': 5, 'legacy': 2100},
  {'rank': 26, 'name': 'Nora', 'fire': 45, 'today': 11, 'yday': 7, 'streak': 3, 'legacy': 640},
  {'rank': 27, 'name': 'Teo', 'fire': 43, 'today': 24, 'yday': 18, 'streak': 8, 'legacy': 3300},
  {'rank': 28, 'name': 'Iris', 'fire': 41, 'today': 6, 'yday': 2, 'streak': 2, 'legacy': 410},
  {'rank': 29, 'name': 'Marcos', 'fire': 39, 'today': 16, 'yday': 11, 'streak': 4, 'legacy': 1600},
  {'rank': 30, 'name': 'Luz', 'fire': 37, 'today': 3, 'yday': 0, 'streak': 6, 'legacy': 90},
];

/// La piscina de fábrica con [me] marcado (si no hay nube, la Liga
/// sigue viva con el elenco de siempre). El asiento TÚ de la
/// fábrica es DEL DIRECTOR: se renombra con su nombre (la misma
/// ley del canon — applyMeName) y sigue siendo suyo, sea cual sea
/// su nombre.
LigaEstado piscinaFabrica({String me = 'TÚ'}) {
  final nombre = me.isEmpty ? 'TÚ' : me;
  final pool = <LigaUser>[];
  for (final r in _piscinaFabrica) {
    final row = Map<String, dynamic>.from(r);
    if (r['name'] == 'TÚ') {
      row['name'] = nombre; // el asiento del Director, con su nombre
      row['you'] = true;
    } else {
      row['you'] = nombre == (r['name'] as String);
    }
    pool.add(LigaUser.fromRow(row, me: nombre, rank: r['rank'] as int));
  }
  return LigaEstado(
    pool: pool,
    cfg: semanaCanon,
    duelo: Duelo(rival: 'Bruno'),
  ).conPool(pool);
}
