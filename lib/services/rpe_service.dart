// lib/services/rpe_service.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v4.7.0 — MOTOR RPE (Reward Prediction Error) · v1.0
//
// LA JOYA NEUROCIENTÍFICA DEL PRODUCTO. Wolfram Schultz (1998) demostró
// que las neuronas dopaminérgicas NO disparan por la recompensa: dis-
// paran por el ERROR DE PREDICCIÓN — la diferencia entre lo recibido
// y lo esperado. Una recompensa FIJA se predice a la segunda vez y su
// señal mu (habituación). Una recompensa VARIABLE mantiene el error
// vivo para siempre: es el programa de reforzamiento más resistente a
// la extinción que existe (Skinner, programa de razón variable — el
// motor de las máquinas tragaperras).
//
// LA ÉTICA DE FUEGO (esto NO es una tragaperras):
//   • La ECONOMÍA nunca varía: resistir = +4, SIEMPRE. Lo que varía
//     es solo el ESPECTÁCULO sensorial. Nadie pierde nada por mala
//     suerte — la variable es un regalo extra, nunca un castigo.
//   • El refuerzo se gana RESISTIENDO (comportamiento sano), no
//     consumiendo. El motor empuja HACIA la vida, no hacia la pan-
//     talla. Es la inversión moral de la tragaperras: mismo motor
//     neuroquímico, dirección opuesta.
//
// EL CANON (spec del Director, biblia §13):
//   BASE     49,9%  · 220 ms  · pulso ámbar discreto
//   MEDIO    40,0%  · 320 ms  · brote ámbar + brasas
//   ALTO     10,0%  · 480 ms  · destello BLANCO ×2 pulsos
//   LEYENDA   0,1%  · 700 ms  · lluvia dorada ×3 pulsos háptica 5
//   jitter  80–240 ms (rampa de anticipación) · cooldown 3 s
//
// LOS TRES INGREDIENTES NEUROQUÍMICOS:
//   1. VARIABILIDAD DE MAGNITUD (los 4 tiers) → RPE ≠ 0 siempre.
//      La LEYENDA al 0,1% es el jackpot: con ~5 resistencias/día se
//      ve una cada ~200 días. Escasez extrema = memoria extrema
//      (regla pico-final de Kahneman: ese día se recuerda para siempre).
//   2. JITTER (80–240 ms de espera) → la dopamina SUBE durante la
//      espera incierta (fase «wanting» de Berridge). El premio ins-
//      táneo no tiene rampa; el premio con pausa sí. La pausa hace
//      que el fuego parezca VIVO, no un botón.
//   3. COOLDOWN (3 s) → dos celebraciones solapadas se lee como UNA
//      (y suma habituación). Además blindaba el exploit de abrir y
//      cerrar el muro a martillazos para farmear jackpot.
//
// Uso:
//   final outcome = RpeService.roll(occasion: 'muro');   // null = cooldown
//   if (outcome != null) { await Future.delayed(outcome.delay);
//                          showRpeCelebration(outcome, amount: 4); }
//
// El RNG es inyectable (semilla) para los tests estadísticos.

import 'dart:math';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

/// Los 4 tiers del canon. El ORDEN es el de probabilidad descendente.
enum RpeTier {
  base(0.499, 220, 1),
  medio(0.40, 320, 2),
  alto(0.10, 480, 4),
  leyenda(0.001, 700, 5);

  const RpeTier(this.probability, this.durationMs, this.hapticLevel);

  /// Probabilidad canónica (suman 1.0 exacto).
  final double probability;

  /// Duración del espectáculo en ms (canon §13).
  final int durationMs;

  /// Nivel háptico 1..5 (canon: LEYENDA = 5).
  final int hapticLevel;

  String get label => switch (this) {
        RpeTier.base => 'BASE',
        RpeTier.medio => 'MEDIO',
        RpeTier.alto => 'ALTO',
        RpeTier.leyenda => 'LEYENDA',
      };

  /// Patrones hápticos nativos por tier (ms on/off). BASE/MEDIO usan
  /// el impacto estándar; ALTO/LEYENDA tienen patrón propio (canon).
  List<int>? get hapticPattern => switch (this) {
        RpeTier.base => null, // impacto estándar
        RpeTier.medio => null, // impacto estándar
        RpeTier.alto => const [0, 60, 90, 60], // 2 pulsos
        RpeTier.leyenda => const [0, 80, 120, 80, 120, 140], // 3 pulsos, nivel 5
      };
}

/// El resultado de una tirada: TODO lo que la UI necesita.
class RpeOutcome {
  const RpeOutcome({
    required this.tier,
    required this.delayMs,
    required this.amount,
    required this.occasion,
  });

  final RpeTier tier;

  /// Jitter 80–240 ms: la pausa de anticipación ANTES del espectáculo.
  final int delayMs;

  /// El +N que se está celebrando (economía FIJA, solo viaja para el
  /// vuelo visual del número).
  final int amount;

  /// Dónde se ganó ('muro', 'peaje', 'monje', 'bloque') — para stats.
  final String occasion;
}

/// Estadísticas de por vida (curiosidad + debug, nunca presión).
class RpeStats {
  const RpeStats({
    required this.totalRolls,
    required this.baseCount,
    required this.medioCount,
    required this.altoCount,
    required this.leyendaCount,
  });

  final int totalRolls;
  final int baseCount;
  final int medioCount;
  final int altoCount;
  final int leyendaCount;

  bool get hasSeenLeyenda => leyendaCount > 0;

  factory RpeStats.empty() => const RpeStats(
        totalRolls: 0,
        baseCount: 0,
        medioCount: 0,
        altoCount: 0,
        leyendaCount: 0,
      );
}

/// ─────────────────────────────────────────────────────────────────
/// MOTOR RPE — estático como el resto de servicios de FUEGO.
/// ─────────────────────────────────────────────────────────────────
class RpeService {
  RpeService._();

  /// Canon §13: cooldown entre celebraciones.
  static const cooldownMs = 3000;

  /// Canon §13: jitter de anticipación.
  static const jitterMinMs = 80;
  static const jitterMaxMs = 240;

  static DateTime? _lastRollAt;

  // Estadísticas persistidas ( SharedPreferences — graceful en tests).
  static int _base = 0, _medio = 0, _alto = 0, _leyenda = 0;
  static bool _loaded = false;

  /// RNG inyectable con semilla para los tests estadísticos.
  static Random _rng = Random();

  /// ¿Hay una tirada en cooldown? (Expedido público para tests.)
  static bool get inCooldown {
    if (_lastRollAt == null) return false;
    return DateTime.now().difference(_lastRollAt!).inMilliseconds <
        cooldownMs;
  }

  /// ms restantes de cooldown (0 = libre). Diagnóstico/UI.
  static int get cooldownRemainingMs {
    if (_lastRollAt == null) return 0;
    final elapsed =
        DateTime.now().difference(_lastRollAt!).inMilliseconds;
    return elapsed >= cooldownMs ? 0 : cooldownMs - elapsed;
  }

  static RpeStats get stats => RpeStats(
        totalRolls: _base + _medio + _alto + _leyenda,
        baseCount: _base,
        medioCount: _medio,
        altoCount: _alto,
        leyendaCount: _leyenda,
      );

  static bool get hasSeenLeyenda => _leyenda > 0;

  /// Carga las estadísticas de por vida. Llamar al arranque (main.dart).
  /// En tests: sin llamar, todo vive en memoria y arranca a 0.
  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _base = prefs.getInt('rpe_base') ?? 0;
      _medio = prefs.getInt('rpe_medio') ?? 0;
      _alto = prefs.getInt('rpe_alto') ?? 0;
      _leyenda = prefs.getInt('rpe_leyenda') ?? 0;
    } catch (_) {
      // Sin prefs (tests): estadísticas en memoria.
    }
  }

  /// ─── LA TIRADA ───────────────────────────────────────────────────
  /// Resuelve el tier según el canon, aplica jitter y cooldown.
  /// Devuelve null si está en cooldown (la economía del +4 ya se pagó
  /// igualmente — el cooldown solo acalla el ESPECTÁCULO, jamás el
  /// premio: perder recompensa real por timing sería un castigo).
  static RpeOutcome? roll({
    int amount = 4,
    String occasion = 'muro',
    Random? rng,
  }) {
    if (inCooldown) return null;
    _lastRollAt = DateTime.now();

    final random = rng ?? _rng;
    final r = random.nextDouble();

    // Umbrales acumulados: 0.499 / 0.899 / 0.999 / 1.0.
    RpeTier tier;
    if (r < RpeTier.base.probability) {
      tier = RpeTier.base;
      _base++;
    } else if (r < RpeTier.base.probability + RpeTier.medio.probability) {
      tier = RpeTier.medio;
      _medio++;
    } else if (r <
        RpeTier.base.probability +
            RpeTier.medio.probability +
            RpeTier.alto.probability) {
      tier = RpeTier.alto;
      _alto++;
    } else {
      tier = RpeTier.leyenda;
      _leyenda++;
    }

    final jitterMs = jitterMinMs +
        random.nextInt(jitterMaxMs - jitterMinMs + 1);

    _persistStats();

    return RpeOutcome(
      tier: tier,
      delayMs: jitterMs,
      amount: amount,
      occasion: occasion,
    );
  }

  static Future<void> _persistStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('rpe_base', _base);
      await prefs.setInt('rpe_medio', _medio);
      await prefs.setInt('rpe_alto', _alto);
      await prefs.setInt('rpe_leyenda', _leyenda);
    } catch (_) {
      // Sin prefs: solo memoria.
    }
  }

  // ─── Hooks de test ─────────────────────────────────────────────────

  @visibleForTesting
  static void debugResetForTest() {
    _lastRollAt = null;
    _base = _medio = _alto = _leyenda = 0;
    _loaded = true; // no leer prefs en tests
  }

  @visibleForTesting
  static void debugForceCooldownExpire() {
    _lastRollAt = DateTime.now().subtract(const Duration(seconds: 30));
  }
}
