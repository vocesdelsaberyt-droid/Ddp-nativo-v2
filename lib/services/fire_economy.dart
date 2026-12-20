// lib/services/fire_economy.dart
// ─────────────────────────────
// v5.8.0 «LA FORJA» — LA ECONOMÍA DEL FUEGO (módulo puro).
//
// QUÉ ES: los precios y las recompensas del juego (qué cuesta un
// pase, qué paga el monje, cuánto castiga ceder) viven aquí como
// constantes puras + dos funciones puras de consulta. Sin estado,
// sin SharedPreferences, sin Flutter.
//
// POR QUÉ EXISTE: estos números estaban dispersos por FireService
// entre bloques de constantes con comentarios de distintas eras.
// Centralizarlos permite: (1) ver TODA la economía de un vistazo
// (balance de golpe, sin cazar 5 bloques), (2) testear invariantes
// (los costes escalan más que lineal, las recompensas del monje
// premian la duración), y (3) que un futuro panel de dificultad
// (Modo Difícil, ligas X2) toque UN archivo.
//
// FireService conserva cada constante como ALIAS público suyo
// (static const = FireEconomy.x) para no romper ni una sola
// pantalla ni un solo test: el estrangulamiento, no la reescritura.

/// Precios y recompensas del juego. Todo estático y puro.
class FireEconomy {
  FireEconomy._(); // nunca instanciable

  // ─── Fuego base (esfuerzo real) ──────────────────────────────────
  /// Multiplicador del Modo Difícil.
  static const double hardModeMultiplier = 1.5;

  /// Batalla de fricción ganada.
  /// v14.52 · LA ECONOMÍA BAJA (orden del Director: «baja el fuego
  /// ganable — más justo, y que el MONJE sea el mejor pago»):
  /// +4 → +3 por batalla, y TOPE de +12/día (4 batallas pagadas;
  /// la quinta resiste por honor). La fricción es el hábito, no
  /// la mina.
  static const int frictionBaseReward = 3;

  /// v14.52 · Tope diario de fuego ganado por batallas de fricción.
  static const int frictionDailyCap = 12;

  /// Bloque de enfoque profundo: +2 por cada 10 min.
  static const int focusBaseRewardPer10Min = 2;

  /// Racha diaria mantenida.
  static const int streakBaseBonus = 5;

  /// Penalización al romper la racha (antes de brasas).
  static const int streakBreakPenalty = 10;

  /// Ceder a la tentación dentro del peaje.
  static const int cedePenalty = 25;

  // ─── Abstinencia pasiva (pantalla apagada) ───────────────────────
  /// v14.52 · LA LEY DE LA HORA (orden del Director): +1 fuego
  /// por CADA hora sin desbloquear el móvil — antes eran +2 por
  /// ciclo completo de 2 h (misma tasa, cobro tardío y mudo).
  /// Ahora la hora SE PAGA al abrir la casa, con el vuelo de la
  /// brasa y su «+N» (la dopamina de la vuelta a casa).
  static const int passiveRewardPerHour = 1;
  static const Duration passiveRewardCycle = Duration(hours: 1);

  /// Alias legado (v<=14.51) — el nombre histórico del ciclo de 2 h.
  static const int passiveRewardPer2Hours = passiveRewardPerHour * 2;

  // ─── Pases Mindful (3 al día, impuesto de exposición) ────────────
  static const int maxDailyPasses = 3;
  static const Map<int, int> passCosts = {
    2: 2,
    5: 5,
    10: 12,
    15: 20,
  };

  // ─── Peaje del Cuarto Intento ────────────────────────────────────
  /// A partir del 4º intento del día en apps restringidas.
  static const int peajeTriggerAttempt = 4;

  /// Fricción obligatoria de respiración asistida.
  static const int peajeFrictionSeconds = 45;

  /// 1 minuto estricto de uso.
  static const int peajeUsageSeconds = 60;

  /// Auto-coste al entrar al peaje.
  static const int peajeInitialFireCost = 10;

  /// Prórroga: +30 s y −5 fuego.
  static const int bloodExtensionBonusSeconds = 30;
  static const int bloodExtensionFireCost = 5;

  /// Tipos de salida del peaje (telemetría y reglas).
  static const String peajeExitSalirYa = 'salirYa';
  static const String peajeExitProrroga = 'prorroga';
  static const String peajeExitTimeout = 'timeout';
  // v14.64 · EL PROGRAMA DE SANGRE — la prórroga con la racha en juego.
  static const String peajeExitProrrogaSalvado = 'prorroga_salvado';
  static const String peajeExitProrrogaPerdida = 'prorroga_perdida';
  /// v16.2.1 · F4.1 §1 — el sistema no pudo demostrar el resultado de
  /// la prórroga (sin permiso de uso / eventos purgados / apagón del
  /// sistema dentro del latido): ni castigo ni celebración. La racha
  /// vive, el fuego intacto; la app queda bloqueada hoy como en toda
  /// salida del peaje (la puerta manda — igual que la salvada).
  static const String peajeExitProrrogaIndeterminada = 'prorroga_indeterminada';

  /// Pase legacy (hacha): −50 % del fuego.
  static const int axeFirePenaltyPercent = 50;

  /// Y congelamiento del leaderboard.
  static const int axeLeaderboardFreezeHours = 3;

  // ─── Brasas y redención ──────────────────────────────────────────
  /// Al romper la racha se guardan brasas: 25 % del fuego.
  static const double brasaKeepRatio = 0.25;

  /// Ventana para reencender desde brasas: 48 h.
  static const Duration brasaWindow = Duration(hours: 48);

  /// El reencendido exige un bloque de monje de 10 min.
  static const int reencendidoFocusMinutes = 10;

  /// Solo se puede guardar UNA brasa a la vez.
  static const int maxBrasaGuardada = 1;

  // ─── Modo Monje (recompensas fijas por bloque) ───────────────────
  /// v14.52 · LA ECONOMÍA BAJA (orden del Director): la tabla
  /// 15→+4 · 30→+10 · 45→+18 · 60→+30 moría hoy. La nueva mantiene
  /// la progresión de Kivetz (el bloque largo paga MEJOR por
  /// minuto: 12 → 14 → 16 → 20 fuego/hora) pero rebaja el techo
  /// ganable: el monje sigue siendo EL mejor pago de la casa —
  /// ahora sin regalar el leaderboard.
  static const Map<int, int> monkBlockRewards = {
    15: 3,   // 15 min → +3
    30: 7,   // 30 min → +7   (delta +4)
    45: 12,  // 45 min → +12  (delta +5)
    60: 20,  // 60 min → +20  (delta +8)
  };

  /// v14.52 · EL TOPE DEL MONJE: los bloques de foco pagan como
  /// máximo +60 de fuego POR DÍA (tres horas de enfoque profundo
  /// — una jornada excelente). El cuarto bloque y siguientes se
  /// COMPLETAN (cuentan para la racha, la forja y los minutos del
  /// servidor) pero pagan 0: quien ya dio todo, ya está pagado.
  /// La ley anti-farm de la casa: cultivar el día ENTERO no
  /// compra el leaderboard.
  static const int monkDailyFireCap = 60;

  /// Coste en fuego de un pase de [minutes].
  ///
  /// v17.7.2 · LA DOSIS A TU MEDIDA, AL PRECIO DE VERDAD (auditoría
  /// economía #1): el dial premium de la casa permite 1–30 min y la
  /// web le COBRA al usuario la interpolación lineal de la tabla
  /// (ek() del bundle r85) — pero Dart devolvía −1 para toda duración
  /// fuera de {2,5,10,15} y onPassUsed ABORTABA EL COBRO: pases
  /// custom GRATIS, repetibles, sin contadores (la app abría igual
  /// con el pase nativo vivo). MISMA ley que la web, misma moneda:
  /// la tabla exacta para las duraciones de la tabla, la MISMA
  /// interpolación (y extrapolación por la última pendiente) para el
  /// dial. Fuera de 1–30 min: −1 (no existe).
  static int passCost(int minutes) {
    final direct = passCosts[minutes];
    if (direct != null) return direct;
    if (minutes < 1 || minutes > 30) return -1;
    const ks = [2, 5, 10, 15];
    const cs = [2, 5, 12, 20];
    if (minutes <= ks.first) {
      // proporcional al primer tramo (1 min → 1 fuego), nunca < 1
      return (minutes * cs.first / ks.first).round();
    }
    for (var i = 1; i < ks.length; i++) {
      if (minutes <= ks[i]) {
        final f = (minutes - ks[i - 1]) / (ks[i] - ks[i - 1]);
        return (cs[i - 1] + f * (cs[i] - cs[i - 1])).round();
      }
    }
    // 16–30: la pendiente del ÚLTIMO tramo (15→20 = 1,6/min), como ek()
    final slope = (cs.last - cs[cs.length - 2]) / (ks.last - ks[ks.length - 2]);
    return (cs.last + (minutes - ks.last) * slope).round();
  }

  /// Recompensa fija de un bloque de monje de [minutes] (0 si no
  /// es una duración válida).
  static int monkRewardFor(int minutes) => monkBlockRewards[minutes] ?? 0;

  /// v6.0.3 (Sprint T4) — EL RELOJ DE BRASA COMPARTIDO: la ventana
  /// con grano de MINUTOS, la misma etiqueta en la home y en la
  /// redención (una sola verdad tipográfica del deadline — si la
  /// home dice «23 H 40 MIN», la redención no puede decir «23 H»).
  ///   >1 h → «23 H 40 MIN» · ≤1 h → «40 MIN» · último → «AHORA».
  /// Escasez honesta (Arsenal §A2): el deadline que corre se ve
  /// correr; una ventana muerta no amenaza (el llamador decide).
  static String brasaClockLabel(Duration left) {
    if (left.inMinutes <= 0) return 'AHORA';
    final h = left.inHours;
    final m = left.inMinutes % 60;
    if (h <= 0) return '$m MIN';
    return m > 0 ? '$h H $m MIN' : '$h H';
  }

  /// v6.0.3 (Sprint T4) — EL GRADIENTE DEL MONJE (Arsenal ➕A9 ·
  /// goal gradient de Kivetz): el ESCALÓN SIGUIENTE visible en el
  /// cierre del bloque. Devuelve (minutos, recompensa, delta) del
  /// peldaño inmediatamente superior, o null si el bloque es el
  /// máximo (60 min): ahí no hay escalón — hay identidad, y la
  /// pantalla lo celebra como tal (la disciplina ya es la
  /// recompensa).
  ///
  /// El delta es la palabra que el gradiente enseña: no «+10» a
  /// secas, sino «+6 MÁS que lo que ya ganaste» — el esfuerzo
  /// ya pagado se convierte en la base del siguiente (dotado).
  static ({int minutes, int reward, int delta})? monkNextRungFor(
      int minutes) {
    final current = monkBlockRewards[minutes] ?? 0;
    final rungs = monkBlockRewards.keys.toList()..sort();
    for (final m in rungs) {
      if (m > minutes) {
        final reward = monkBlockRewards[m]!;
        return (minutes: m, reward: reward, delta: reward - current);
      }
    }
    return null; // el bloque máximo: la cima del gradiente.
  }
}
