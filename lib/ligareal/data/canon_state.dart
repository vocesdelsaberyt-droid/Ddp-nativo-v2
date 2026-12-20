// CANON STATE v2 — espejo 1:1 de los globales del canon FUEGO-v37.19.
// Fuente de verdad única para TU TRIBU, LA SENDA, TU ESTILO y EL MUNDO.
// (S.pool de LA LIGA vive en model.dart; aquí vive el resto de la casa.)
//
// Referencias del canon (upload/FUEGO-v37.19.html):
//   TC_YOU/TC_MEMBERS ~10666 · TB/TP/WAR ~10696 · WORLD ~11102
//   TC_GEO ~11135 · OB ~12855 · STYLE_DEF ~8012 · CROWNS ~8006

import 'dart:math' as math;

// ═══════════════════ LA TRIBU · los asientos ═══════════════════

class TMember {
  final String id, name;
  final int today, yday, streak, sRec, best, seed;
  final List<int> last7;
  final String line;
  final bool you;
  const TMember(this.id, this.name, this.today, this.yday, this.streak,
      this.sRec, this.best, this.seed, this.last7, this.line, {this.you = false});
}

const TC_YOU = TMember('you', 'TÚ', 62, 55, 34, 41, 71, 5,
    [44, 58, 51, 66, 60, 55, 62], 'FALTAN 7 DÍAS PARA TU RÉCORD DE 41D', you: true);

const TC_MEMBERS = <TMember>[
  TMember('marta', 'Marta', 74, 66, 41, 52, 82, 11,
      [52, 63, 58, 70, 77, 66, 74], 'TE LA ECHÓ AYER · 21:40'),
  TMember('ainhoa', 'Ainhoa', 69, 69, 19, 23, 71, 31,
      [61, 64, 58, 71, 66, 69, 69], 'TE LA ECHÓ HOY'),
  TMember('diego', 'Diego', 58, 63, 8, 12, 77, 23,
      [49, 55, 60, 52, 63, 63, 58], 'VOLVIÓ DEL INTERVALO · 07:12'),
  TMember('vera', 'Vera', 47, 39, 12, 15, 61, 17,
      [31, 38, 44, 41, 39, 39, 47], 'ARDE EN SILENCIO · 22:10'),
  TMember('nal', 'Nal', 36, 44, 5, 9, 58, 29,
      [40, 36, 52, 44, 48, 44, 36], 'SU FUEGO BAJA · 2.º DÍA'),
  TMember('iker', 'Iker', 28, 21, 3, 6, 49, 37,
      [18, 25, 22, 31, 21, 21, 28], 'SUBIENDO · SIN FALLO'),
  TMember('luz', 'Luz', 15, 26, 2, 4, 33, 43,
      [22, 29, 26, 31, 26, 26, 15], 'APAGÁNDOSE · 3.º DÍA BAJANDO'),
  TMember('rulo', 'Rulo', 0, 41, 3, 9, 41, 41,
      [35, 28, 41, 33, 41, 41, 0], 'AYER ARDIÓ 41 · SU ASIENTO ESTÁ FRÍO'),
  TMember('tomas', 'Tomás', 44, 0, 1, 2, 52, 53,
      [0, 0, 0, 0, 0, 0, 44], 'NUEVO · SE UNIÓ AYER'),
];

const TC_CAP = 10;

/// TC_GEO del canon: centro del círculo, radio y posición de la pira.
class TCGeo {
  static const cx = 165.0, cy = 153.0, r = 110.0;
  static const fireX = 165.0, fireY = 146.0;
}

// ═══════════════════ LA GUERRA · escenarios ═══════════════════

class WarScen {
  final int you, riv;
  const WarScen(this.you, this.riv);
}

const WAR_SCEN = {
  'ajustada': WarScen(487, 451),
  'holgada': WarScen(523, 411),
  'perdida': WarScen(372, 451),
};
const WAR_WEEK = 3;
const WAR_NAMES = {'you': 'RESPLANDORES', 'riv': 'CENIZA'};
const TRIBE_NAME = 'LOS RESPLANDORES';
const RIVAL_NAME = 'TRIBA CENIZA';
const INVITE_CODE = 'FUEGO-7K2M';

// ═══════════════════ EL MUNDO · 24 tribus ═══════════════════

class WorldTribe {
  final String nm, crest, ld;
  final int fire, prev;
  final bool you, war;
  const WorldTribe(this.nm, this.fire, this.prev, this.crest, this.ld,
      {this.you = false, this.war = false});
}

const WORLD = <WorldTribe>[
  WorldTribe('VOLCANES DEL NORTE', 588, 577, 'volcan', 'ELÍAS'),
  WorldTribe('HIJAS DEL SOL', 571, 574, 'sol', 'ALBA'),
  WorldTribe('LOS FAROS', 559, 551, 'faro', 'MARINA'),
  WorldTribe('GUARDIA BRASA', 543, 548, 'brasa', 'BRUNO'),
  WorldTribe('COMETAS', 522, 514, 'cometa', 'SERGIO'),
  WorldTribe('TRIBU MAREA', 509, 509, 'marea', 'NOA'),
  WorldTribe('LOS ECO', 496, 493, 'eco', 'IVÁN'),
  WorldTribe('LOS RESPLANDORES', 487, 485, 'rayo', 'TÚ', you: true),
  WorldTribe('TRIBA CENIZA', 451, 458, 'ceniza', 'DARIA', war: true),
  WorldTribe('LLAMA VIVA', 443, 436, 'sol', 'VERA'),
  WorldTribe('MADRUGADORES', 430, 428, 'faro', 'HÉCTOR'),
  WorldTribe('LOS BÚHOS', 418, 424, 'luna', 'LUNA'),
  WorldTribe('NÓRDICOS DEL FUEGO', 401, 399, 'volcan', 'RAGNAR'),
  WorldTribe('EL OÁSIS', 389, 390, 'brasa', 'YASMINA'),
  WorldTribe('LOS QUIJOTES', 377, 373, 'eco', 'ALONSO'),
  WorldTribe('LUNA ROJA', 366, 366, 'luna', 'CARMEN'),
  WorldTribe('FUEGO FRÍO', 354, 349, 'cometa', 'IVO'),
  WorldTribe('LOS MINEROS', 341, 345, 'brasa', 'GASPAR'),
  WorldTribe('TRIBO VÉRTIGO', 330, 326, 'marea', 'ÍKER'),
  WorldTribe('COSTA BRAVA', 318, 321, 'faro', 'NÚRIA'),
  WorldTribe('SIEMPRE VIVOS', 297, 295, 'eco', 'ELENA'),
  WorldTribe('LOS ASTROS', 268, 274, 'cometa', 'DARIO'),
  WorldTribe('EL SINDICATO', 246, 246, 'luna', 'MARIO'),
  WorldTribe('LA DUNA', 221, 230, 'marea', 'ZAHARA'),
];

// ═══════════════════ LA SENDA · onboarding del recluta ═══════════════════

class TReq { // expediente de solicitud (TP.reqs del canon)
  final String id, n, from;
  final int t, today, streak, vict, seed;
  const TReq(this.id, this.n, this.t, this.from, this.today, this.streak, this.vict, this.seed);
}

// ═══════════════════ TU ESTILO ═══════════════════

const STYLE_DEF = {
  'crown': 'real',
  // v14.41 · el CLÁSICO es el default de verdad (el filete de oro:
  // cero lag) — la llama se ELIGE, no se hereda.
  'border': 'classic',
  'tick': true,
  'medal': true,
  'duelKnot': 'brasa',
};
const CROWN_LABEL = {
  'real': 'LA REAL',
  'clasica': 'LA CLÁSICA',
  'brasa': 'LA BRASA',
  'imperial': 'LA IMPERIAL',
};
const BORDER_LABEL = {'classic': 'CLÁSICO', 'electric': 'ELÉCTRICO', 'flame': 'LLAMA'};

// ═══════════════════ LA ARMERÍA · 6 dimensiones del escudo ═══════════════════
// (buildForgeGrids del canon: los valores exactos por dimensión)

const ARM_SHAPE = ['escudo', 'rombo', 'ojival', 'redondo', 'cuadrado', 'bandera',
  'punta', 'herradura', 'luna', 'estrella', 'pentágono', 'hexágono'];
const ARM_SYMBOL = ['llama', 'sol', 'rayo', 'volcán', 'cometa', 'faro',
  'brasa', 'marea', 'eco', 'ceniza'];
const ARM_TINT = ['#1B2A41', '#3A1F1F', '#23331F', '#2A1F3A', '#3A351F',
  '#1F2E33', '#33201F'];
const ARM_DIV = ['pleno', 'cortado', 'partido', 'tronchado', 'tajado',
  'cuartelado', 'gironado', 'losange'];
const ARM_FILO = ['oro', 'plata', 'bronce'];
const ARM_TIMBRE = ['nada', 'corona', 'yelmo', 'fuego', 'plumas', 'torre'];

// ═══════════════════ utilidades del canon ═══════════════════

/// v5 · LA CORRECCIÓN MÁS IMPORTANTE DE LA RÉPLICA: clampN hacía
/// int.tryParse('1.48') → null → lo. TODO double que pasaba por aquí
/// (el _win de las cascadas de entrada de las hojas) se convertía en 0
/// y la ficha entera quedaba a opacity 0 — «le faltan cosas» (dueño).
/// Ahora clampN respeta los doubles y los ints.
num clampN(dynamic v, num lo, num hi) {
  final n = v is num ? v : (num.tryParse('$v') ?? lo);
  return math.max(lo, math.min(hi, n));
}

/// tcYouIdx: índice de TU tribu en WORLD.
int tcYouIdx(List<WorldTribe> w) {
  for (int i = 0; i < w.length; i++) {
    if (w[i].you) return i;
  }
  return -1;
}

/// tcPct: percentil de tu tribu (0-100).
int tcPct() {
  final i = tcYouIdx(WORLD);
  if (i < 0) return 0;
  return ((WORLD.length - i - 1) / (WORLD.length - 1) * 100).round();
}

/// Lunes 04:00 siguiente (nextMonday04 del canon, ms epoch).
int nextMonday04(int nowMs) {
  final d = DateTime.fromMillisecondsSinceEpoch(nowMs);
  final b = DateTime(d.year, d.month, d.day, 4);
  int add = ((DateTime.monday - d.weekday) % 7 + 7) % 7;
  if (add == 0 && d.isAfter(b)) add = 7;
  return b.add(Duration(days: add)).millisecondsSinceEpoch;
}

/// Rollover diario 04:00 (nextRollover04 del canon).
int nextRollover04(int nowMs) {
  final d = DateTime.fromMillisecondsSinceEpoch(nowMs);
  var b = DateTime(d.year, d.month, d.day, 4);
  if (!d.isBefore(b)) b = b.add(const Duration(days: 1));
  return b.millisecondsSinceEpoch;
}

/// fmtCd: 4D 06:00:58 estilo canon (D mayúscula, sin espacio — fmtCd original).
String fmtCd(int ms) {
  if (ms < 0) ms = 0;
  final s = ms ~/ 1000;
  final d = s ~/ 86400;
  final h = (s % 86400) ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return d > 0 ? '${d}D ${two(h)}:${two(m)}:${two(sec)}' : '${two(h)}:${two(m)}:${two(sec)}';
}
