// lib/services/rank_service.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — LA ESCALERA DE RANGOS.
//
// NEUROCIENCIA (por qué existe este archivo):
//
// 1. GOAL GRADIENT (Kivetz, Urminsky & Zheng 2006, J. Marketing
//    Research): el esfuerzo ACELERA con la cercanía percibida a la
//    meta. Hasta v4.8.0 el usuario no sabía que le faltaban 3 días
//    para un umbral — gasolina sin quemar. La CUENTA ATRÁS (widget
//    RankProgress) hace visible la distancia.
//
// 2. ENDOWED PROGRESS (Nunes & Drèze 2006): el progreso inicial
//    «regalado» dispara la finalización. El canon «NUNCA 0» ya regala
//    la chispa: la escalera arranca en DÍA 1 = INICIADO, no en cero.
//
// 3. STATUS E IDENTIDAD (Cialdini; Clear — identity-based habits):
//    el rango NO es decoración: es la frase «soy el que llegó a
//    COMANDANTE». El sello «DESDE 12/03» fecha el ascenso PARA
//    SIEMPRE — el logro no se puede perder (los sellos nunca se
//    sobreescriben, aunque la racha muera). La identidad construida
//    no se confiscable: es LA VIDA de la psicología del producto.
//
// 4. RPE PROGRAMADO (Schultz 2016 + motor v4.7.0): el ascenso es
//    100 % esperado (umbral conocido) pero la CEREMONÍA es el teatro
//    que lo convierte en evento. Pico programado + presentación
//    teatral = la fórmula Duolingo, aplicada a la disciplina.
//
// ALINEACIÓN CON EL CANON EXISTENTE (decisión de diseño):
//    • GUERRERO (día 7)  == Fuego Azul de Leyenda (umbral azul 7).
//    • COMANDANTE (día 15) == Fuego Divino (umbral divino 15).
//    El rango es la IDENTIDAD (nombre); el tier es el COLOR de la
//    llama. Dos ejes ortogonales que se refuerzan: cruzas a GUERRERO
//    y tu llama se vuelve azul EL MISMO DÍA.
//
// Los nombres NO colisionan con las ligas semanales (BRASA→SOL):
// las ligas son la COMPETICIÓN semanal; el rango es la TRAYECTORIA
// de vida. Duolingo separa «liga» y «nivel» exactamente igual.
//
// Lugar: lib/services/rank_service.dart
// ─────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:shared_preferences/shared_preferences.dart';

/// Un peldaño de LA ASCENSIÓN.
@immutable
class FireRank {
  const FireRank({
    required this.minDay,
    required this.name,
    required this.line,
    required this.colorValue,
  });

  /// Día de racha que lo desbloquea.
  final int minDay;

  /// Nombre del rango (el que se grita en la ceremonia).
  final String name;

  /// La línea ceremonial — se muestra UNA vez, al ascender.
  /// Copio corto: en el pico emocional el cerebro guarda imágenes,
  /// no párrafos (regla de escasez estética §1.6).
  final String line;

  /// Acento del rango (evolución GANADA, no decoración: la paleta
  /// de un launcher premium es negro + ámbar; el color es PREMIO).
  final int colorValue;

  Color get color => Color(colorValue);
}

/// LA ESCALERA — canon v4.9.0.
///
/// Curva deliberada: peldaños CORTOS al principio (la ventana de
/// abandono nº 1 es el día 1-3), medios donde vive la mayoría
/// (7-15), largos al final (la LEYENDA tiene que ser LEGENDARIA —
/// si fuera fácil, no sería identidad).
const List<FireRank> kFireRanks = [
  FireRank(
    minDay: 1,
    name: 'INICIADO',
    line: 'La chispa existe. Ahora, que respire.',
    colorValue: 0xFFE8E4D8,
  ),
  FireRank(
    minDay: 3,
    name: 'GUARDIÁN',
    line: 'Tres días. El fuego ya es tuyo.',
    colorValue: 0xFFFFB74D,
  ),
  FireRank(
    minDay: 7,
    name: 'GUERRERO',
    line: 'Siete días. La llama se vuelve azul.',
    colorValue: 0xFF00E5FF,
  ),
  FireRank(
    minDay: 15,
    name: 'COMANDANTE',
    line: 'Quince días. El fuego obedece a tu disciplina.',
    colorValue: 0xFFF8F9FA,
  ),
  FireRank(
    minDay: 30,
    name: 'VETERANO',
    line: 'Un mes. Ya no dependes del impulso.',
    colorValue: 0xFFFFB53D,
  ),
  FireRank(
    minDay: 60,
    name: 'MAESTRO',
    line: 'Sesenta días. La llama es tu reflejo.',
    colorValue: 0xFFFF8A3D,
  ),
  FireRank(
    minDay: 100,
    name: 'LEYENDA',
    line: 'Cien días. Eres la historia que contarán.',
    colorValue: 0xFFFFD700,
  ),
];

/// Estado persistido de LA ASCENSIÓN.
///
/// INMUTABILIDAD DE LOS SELLOS: `seals` guarda la PRIMERA fecha en
/// que se alcanzó cada rango y NUNCA se sobreescribe. La racha puede
/// morir; «GUERRERO DESDE 12/03» es historia. Esto convierte cada
/// ascenso en una inversión permanente (loss aversion invertida:
/// nada de lo que ganaste en identidad se pierde).
class RankService extends ChangeNotifier {
  RankService._();
  static final RankService instance = RankService._();

  static const _kSealsKey = 'fuego_rank_seals_v1'; // {name: isoDate}
  static const _kPendingKey = 'fuego_rank_pending_v1'; // int|null

  /// name → fecha ISO del primer ascenso.
  final Map<String, String> _seals = {};

  /// Índice del rango cuya ceremonia está PENDIENTE de mostrarse.
  /// Persistido: si el proceso muere tras el ascenso pero antes de
  /// la ceremonia, el usuario NO pierde su momento (peak-end: el
  /// pico se paga siempre).
  int? _pendingCeremony;

  bool _loaded = false;

  // ─── Consultas puras (testeables sin SharedPreferences) ──────────

  /// Rango actual para una racha dada (null si racha == 0).
  static FireRank? rankFor(int streakDays) {
    if (streakDays < 1) return null;
    FireRank best = kFireRanks.first;
    for (final r in kFireRanks) {
      if (streakDays >= r.minDay) best = r;
    }
    return best;
  }

  /// Siguiente rango (null si ya es LEYENDA).
  static FireRank? nextRankFor(int streakDays) {
    for (final r in kFireRanks) {
      if (streakDays < r.minDay) return r;
    }
    return null;
  }

  /// Progreso 0..1 hacia el siguiente rango.
  static double progressToNext(int streakDays) {
    final next = nextRankFor(streakDays);
    if (next == null) return 1.0;
    final cur = rankFor(streakDays);
    final from = cur?.minDay ?? 0;
    if (next.minDay == from) return 1.0;
    return ((streakDays - from) / (next.minDay - from)).clamp(0.0, 1.0);
  }

  /// ¿Está en EL ASALTO FINAL?
  /// Regla universal y honesta: el ÚLTIMO día antes del umbral
  /// SIEMPRE es asalto final (peldaños cortos incluidos — un 90 %
  /// puro jamás dispararía en un peldaño de 2 días: día 2 de 1→3 es
  /// 50 %). En peldaños largos (≥10 días) el 90 % también late: son
  /// 2-3 días de anticipación donde el goal gradient (Kivetz 2006)
  /// tiene la palanca máxima. La línea LATE para reclamar atención
  /// justo cuando más importa.
  static bool isFinalAssault(int streakDays) {
    final next = nextRankFor(streakDays);
    if (next == null) return false;
    final cur = rankFor(streakDays);
    final span = next.minDay - (cur?.minDay ?? 0);
    if (span <= 0) return false;
    if (next.minDay - streakDays == 1) return true; // última noche
    return span >= 10 && progressToNext(streakDays) >= 0.90;
  }

  /// Días exactos que faltan para el siguiente rango.
  static int daysToNext(int streakDays) {
    final next = nextRankFor(streakDays);
    if (next == null) return 0;
    return next.minDay - streakDays;
  }

  // ─── Instancia (estado persistido) ───────────────────────────────

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSealsKey);
      if (raw != null && raw.isNotEmpty) {
        for (final entry in raw.split(',')) {
          final i = entry.indexOf('=');
          if (i > 0) _seals[entry.substring(0, i)] = entry.substring(i + 1);
        }
      }
      final p = prefs.getInt(_kPendingKey);
      if (p != null && p >= 0 && p < kFireRanks.length) {
        _pendingCeremony = p;
      }
    } catch (_) {
      // Degradación honesta: sin persistencia hay ceremonia pero no
      // sellos — la escalera sigue funcionando.
    }
  }

  /// Sello del rango («DESDE DD/MM») o null si nunca se alcanzó.
  /// La fecha devuelta es la del PRIMER ascenso — inmutable.
  String? sealDateFor(String rankName) => _seals[rankName];

  /// Ceremonia pendiente (índice en kFireRanks) o null.
  int? get pendingCeremony => _pendingCeremony;

  /// La ceremonia se celebró: liberar el escenario.
  Future<void> consumePendingCeremony() async {
    if (_pendingCeremony == null) return;
    _pendingCeremony = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kPendingKey);
    } catch (_) {}
  }

  /// LA RACHA AVANZÓ. Devuelve el rango ascendido si se cruzó un
  /// umbral (para que el llamador lo celebre), sella la fecha y
  /// encola la ceremonia si procede.
  ///
  /// Se llama DESPUÉS de `_streakDays += 1` en onStreakMaintained.
  FireRank? onStreakAdvanced(int newStreakDays, DateTime now) {
    FireRank? ascended;
    for (final r in kFireRanks) {
      final isNew = newStreakDays >= r.minDay && !_seals.containsKey(r.name);
      if (isNew) {
        ascended = r; // el último que cruza es el ascenso real
        _seals[r.name] =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        _pendingCeremony = kFireRanks.indexOf(r);
        debugPrint('Fuego/Ascensión: $newStreakDays días → '
            '${r.name} (ceremonia encolada, sello perpetuo).');
      }
    }
    if (ascended != null) {
      _persist();
      notifyListeners();
    }
    return ascended;
  }

  /// Hook de test: ¿se sellaría este rango con esta racha?
  @visibleForTesting
  bool wouldAscend(int streakDays) =>
      kFireRanks.any((r) => streakDays >= r.minDay && !_seals.containsKey(r.name));

  /// Hook de test: limpiar sellos y pendiente.
  @visibleForTesting
  Future<void> resetForTest() async {
    _seals.clear();
    _pendingCeremony = null;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kSealsKey);
      await prefs.remove(_kPendingKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = _seals.entries
          .map((e) => '${e.key}=${e.value}')
          .join(',');
      await prefs.setString(_kSealsKey, raw);
      if (_pendingCeremony != null) {
        await prefs.setInt(_kPendingKey, _pendingCeremony!);
      } else {
        await prefs.remove(_kPendingKey);
      }
    } catch (_) {}
  }

  /// Formato «DD/MM» para el sello (identidad fechada, para siempre).
  static String sealShortFormat(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    return '${parts[2]}/${parts[1]}';
  }
}
