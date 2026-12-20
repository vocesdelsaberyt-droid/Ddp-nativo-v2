// Modelo de datos — valores EXACTOS del canon (líneas 8046-8116).
import 'dart:math' as math;

import '../engine/rng.dart' as rng;

class User {
  int rank;
  final String name;
  int fire; // fuego de la semana
  int today; // fuego de HOY 0-100
  final int yday; // fuego de AYER (congelado al rollover 04:00)
  final int streak;
  final int legacy; // fuego acumulado de vida
  final bool you;
  bool premium;
  final bool legend;
  final int weeksWon;
  int mv; // ▲▼ de hoy
  int? delta; // neto de hoy (peaje −10%)

  /// v15.15.0 · EL ESTILO DESDE LA BD (SQL v6): cómo este jugador
  /// QUIERE que lo vean los demás. null = usa los defaults de la
  /// casa (o el estilo local si es el propio). El propio (you)
  /// NUNCA se hidrata: TU ESTILO manda en tu dispositivo.
  Map<String, dynamic>? remoteStyle;

  User({
    required this.rank,
    required this.name,
    required this.fire,
    required this.today,
    required this.yday,
    required this.streak,
    required this.legacy,
    this.you = false,
    this.premium = false,
    this.legend = false,
    this.weeksWon = 0,
    this.mv = 0,
    this.delta,
    this.remoteStyle,
  });

  User clone() => User(
        rank: rank, name: name, fire: fire, today: today, yday: yday,
        streak: streak, legacy: legacy, you: you, premium: premium,
        legend: legend, weeksWon: weeksWon, mv: mv, delta: delta,
        remoteStyle: remoteStyle,
      );
}

// ── LA PISCINA (canon INITIAL · 30 usuarios) ──
List<User> _initialPool() => [
  User(rank:1,  name:'Víctor', fire:187, today:100, yday:92, streak:61, legacy:16400, legend:true, premium:true, weeksWon:7),
  User(rank:2,  name:'Nayeli', fire:172, today:76, yday:70, streak:28, legacy:9300, weeksWon:3),
  User(rank:3,  name:'Iker',   fire:158, today:58, yday:64, streak:12, legacy:6800),
  User(rank:4,  name:'Sofía',  fire:141, today:69, yday:60, streak:44, legacy:12400, premium:true, weeksWon:5),
  User(rank:5,  name:'Marco',  fire:128, today:52, yday:48, streak:9,  legacy:4100),
  User(rank:6,  name:'Lucía',  fire:118, today:47, yday:47, streak:17, legacy:5600),
  User(rank:7,  name:'María',  fire:98,  today:71, yday:63, streak:33, legacy:3400),
  User(rank:8,  name:'TÚ',     fire:95,  today:62, yday:56, streak:34, legacy:2850, you:true, weeksWon:2),
  User(rank:9,  name:'Bruno',  fire:91,  today:62, yday:58, streak:6,  legacy:720),
  User(rank:10, name:'Elena',  fire:84,  today:38, yday:31, streak:21, legacy:3900),
  User(rank:11, name:'Quique', fire:81,  today:49, yday:44, streak:14, legacy:2600),
  User(rank:12, name:'Rosa',   fire:79,  today:26, yday:30, streak:5,  legacy:1900),
  User(rank:13, name:'Tomás',  fire:76,  today:41, yday:36, streak:11, legacy:1600),
  User(rank:14, name:'Vera',   fire:74,  today:18, yday:14, streak:3,  legacy:350),
  User(rank:15, name:'Unai',   fire:71,  today:33, yday:28, streak:9,  legacy:1100),
  User(rank:16, name:'Petra',  fire:69,  today:0,  yday:6,  streak:2,  legacy:6100, delta:-6),
  User(rank:17, name:'Chano',  fire:66,  today:29, yday:24, streak:8,  legacy:2400),
  User(rank:18, name:'Olga',   fire:64,  today:36, yday:30, streak:13, legacy:4200),
  User(rank:19, name:'Dani',   fire:61,  today:14, yday:10, streak:4,  legacy:800),
  User(rank:20, name:'Nerea',  fire:59,  today:31, yday:26, streak:7,  legacy:1750),
  User(rank:21, name:'Iván',   fire:56,  today:7,  yday:3,  streak:2,  legacy:480),
  User(rank:22, name:'Salma',  fire:54,  today:23, yday:19, streak:10, legacy:2900),
  User(rank:23, name:'Leo',    fire:51,  today:27, yday:22, streak:6,  legacy:950),
  User(rank:24, name:'Alma',   fire:49,  today:2,  yday:1,  streak:1,  legacy:120),
  User(rank:25, name:'Gael',   fire:47,  today:19, yday:15, streak:5,  legacy:2100),
  User(rank:26, name:'Nora',   fire:45,  today:11, yday:7,  streak:3,  legacy:640),
  User(rank:27, name:'Teo',    fire:43,  today:24, yday:18, streak:8,  legacy:3300),
  User(rank:28, name:'Iris',   fire:41,  today:6,  yday:2,  streak:2,  legacy:410),
  User(rank:29, name:'Marcos', fire:39,  today:16, yday:11, streak:4,  legacy:1600),
  User(rank:30, name:'Luz',    fire:37,  today:3,  yday:0,  streak:6,  legacy:90),
];

// ── MV · el movimiento de HOY (▲▼) ──
const _kMV = {
  'Víctor':0,'Nayeli':0,'Iker':-1,'Sofía':1,'Marco':0,'Lucía':1,'María':-1,
  'TÚ':2,'Bruno':1,'Elena':-1,'Quique':0,'Rosa':1,'Tomás':-1,'Vera':0,'Unai':1,
  'Petra':-2,'Chano':0,'Olga':1,'Dani':-1,'Nerea':0,'Iván':0,'Salma':0,'Leo':0,
  'Alma':0,'Gael':0,'Nora':0,'Teo':1,'Iris':-1,'Marcos':0,'Luz':0,
};

// ── EL LEGADO — rangos de vida por fuego acumulado ──
class Legado {
  final int min;
  final String name, hex;
  final double ring;
  const Legado(this.min, this.name, this.hex, this.ring);
}

const LEGADO = [
  Legado(0,      'YESCA',    '#8A8579', .28),
  Legado(400,    'BRASA',    '#C77B24', .32),
  Legado(1500,   'ANTORCHA', '#FF8A1F', .36),
  Legado(5000,   'FARO',     '#FFB53D', .42),
  Legado(15000,  'VOLCÁN',   '#FFD166', .50),
  Legado(40000,  'FÉNIX',    '#FFE9B8', .55),
  Legado(100000, 'LEYENDA',  '#FFF3D9', .62),
];

Legado legacyRankFor(int v) {
  Legado best = LEGADO[0];
  for (final r in LEGADO) {
    if (v >= r.min) best = r;
  }
  return best;
}

Legado? legacyNextFor(int v) {
  for (final r in LEGADO) {
    if (v < r.min) return r;
  }
  return null;
}

double legacyProgress(int v) {
  final next = legacyNextFor(v);
  if (next == null) return 1;
  final cur = legacyRankFor(v);
  return ((v - cur.min) / (next.min - cur.min)).clamp(0.0, 1.0);
}

// ── TIERS de la tira de asalto ──
const TIERS = [
  ('BRASA', true), ('LLAMA', true), ('HOGUERA', true), ('INCENDIO', false), ('SOL', false),
];

/// La semana de CUALQUIERA — simulación estable por nombre (canon userWeek).
List<int?> userWeek(User u, int week, int todayIdx, List<int> frozen) {
  final days = List<int?>.filled(7, null);
  final remaining = math.max(0, u.fire - u.today);
  if (u.you) {
    for (int i = 0; i < todayIdx; i++) {
      days[i] = i < frozen.length ? frozen[i] : 0;
    }
  } else if (todayIdx > 0) {
    int s = (rng.seedHash(u.name) * 2654435761 + week * 40503) & 0xFFFFFFFF;
    double rnd() {
      s = (s * 1664525 + 1013904223) & 0xFFFFFFFF;
      return s / 4294967296;
    }
    final w = <double>[];
    double sum = 0;
    for (int i = 0; i < todayIdx; i++) {
      final v = .45 + rnd() * 1.1;
      w.add(v);
      sum += v;
    }
    int acc = 0;
    for (int i = 0; i < todayIdx - 1; i++) {
      final v = (remaining * w[i] / sum).round();
      days[i] = v;
      acc += v;
    }
    days[todayIdx - 1] = math.max(0, remaining - acc);
  }
  days[todayIdx] = u.today;
  return days;
}

/// Reloj simulado del canon: arranca 21:47 y avanza real.
double sbStart = 21 * 60 + 47.0;
/// Reloj congelado: si no es null, fakeMin() devuelve 21:47 exacto.
bool kFrozenClock = false;
late final DateTime _t0 = DateTime.now();
double fakeMin() {
  if (kFrozenClock) return sbStart;
  return sbStart + DateTime.now().difference(_t0).inMilliseconds / 60000;
}
String fmtHM(double m) => '${(m / 60).floor()}H ${((m % 60).floor()).toString().padLeft(2, '0')}M';

/// Estado global de LA LIGA (espejo del S del canon + módulos).
class LigaState {
  List<User> pool = _initialPool();
  int youRank = 8, youFire = 95;
  bool expanded = false;
  bool risen = false;
  bool playing = false;
  int? weekOpenRank;
  bool weekPopOpen = false;

  // WEEKCFG · ciclo de la semana (semana 9 = jueves)
  int week = 9;
  // v17.6.0 · el día REAL de la semana (lunes=0 … domingo=6): el
  // 4/7 pintado ya no es un número decorativo — es HOY.
  int todayIdx = DateTime.now().weekday - 1;
  List<int> frozen = [12, 9, 12];

  static const userWeek1 = 1; // la semana del dueño al arrancar
  static const bootWeek = 9;

  int ownerWeek() => userWeek1 + (week - bootWeek);
  String ownerWeekOrd() => '${ownerWeek()}ª';
  String lgMetaText() => 'TU ${ownerWeekOrd()} SEMANA';

  // EL DUELO
  String duelRival = 'Bruno';
  bool duelRevancha = false;
  bool duelClosed = false;
  String? duelWon;
  bool duelCollected = false;

  // LA HORA DORADA
  String goldenOwner = 'Víctor';
  int goldenOmins = 14;
  int goldenYou = 6;
  bool goldenCelebrated = false;

  // TU ESTILO
  String crown = 'real';
  String border = 'flame';
  bool tick = true;
  bool medal = true;
  String duelKnot = 'brasa';

  /// v15.13.0 · EL TÚ JAMÁS EXPLOTA — si la foto del tablón llegara sin
  /// la fila propia (id normalizado por el servidor, fila purgada…),
  /// el getter cae a la primera fila en vez de tirar la vista con un
  /// StateError (era el origen de LA LIGA EN BLANCO: la pantalla moría
  /// en gris al primer acceso). El canon siempre tiene TÚ.
  User get you {
    for (final u in pool) {
      if (u.you) return u;
    }
    return pool.isNotEmpty
        ? pool.first
        : User(rank: 99, name: 'TÚ', fire: 0, today: 0, yday: 0, streak: 0, legacy: 0, you: true);
  }
  User? byRank(int r) {
    for (final u in pool) {
      if (u.rank == r) return u;
    }
    return null;
  }

  User? get rival {
    for (final u in pool) {
      if (u.name == duelRival) return u;
    }
    return null;
  }

  LigaState() {
    for (final u in pool) {
      u.mv = _kMV[u.name] ?? 0;
    }
  }

  LigaState clone() {
    final s = LigaState();
    s.pool = pool.map((u) => u.clone()).toList();
    s.youRank = youRank;
    s.youFire = youFire;
    s.expanded = expanded;
    s.risen = risen;
    s.playing = playing;
    s.weekOpenRank = weekOpenRank;
    s.weekPopOpen = weekPopOpen;
    s.week = week;
    s.todayIdx = todayIdx;
    s.frozen = List.of(frozen);
    s.duelRival = duelRival;
    s.duelRevancha = duelRevancha;
    s.duelClosed = duelClosed;
    s.duelWon = duelWon;
    s.duelCollected = duelCollected;
    s.goldenOwner = goldenOwner;
    s.goldenOmins = goldenOmins;
    s.goldenYou = goldenYou;
    s.goldenCelebrated = goldenCelebrated;
    s.crown = crown;
    s.border = border;
    s.tick = tick;
    s.medal = medal;
    s.duelKnot = duelKnot;
    return s;
  }

  /// rerank() del canon: reordena por fuego con desempate estable.
  int rerank() {
    final before = {for (final u in pool) u.name: u.rank};
    final sorted = List.of(pool)..sort((a, b) => b.fire != a.fire ? b.fire.compareTo(a.fire) : a.name.compareTo(b.name));
    for (int i = 0; i < sorted.length; i++) {
      sorted[i].rank = i + 1;
    }
    int moved = 0;
    for (final u in pool) {
      final d = (before[u.name] ?? u.rank) - u.rank;
      if (d != 0) {
        u.mv = d;
        moved++;
      }
    }
    youRank = you.rank;
    return moved;
  }

  /// gateState() — el portero (#7), el cazador (#8) y si estás en zona.
  ({User you, User gk, User hunter, bool inZone}) gateState() {
    final gk = byRank(7) ?? pool[6];
    final hunter = byRank(8) ?? pool[7];
    return (you: you, gk: gk, hunter: hunter, inZone: you.rank <= 7);
  }
}
