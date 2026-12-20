// lib/services/fire_forge.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v5.14.0 «FORJA-V» — EL MARTILLO DE LA FORJA (módulo puro).
//
// FUENTE: El Arsenal Oscuro v1.0, §6.1 (spec FORJA-V) y Tabla 3:
// «Una vez al día, al alcanzar el objetivo de foco, la forja
// martillea y el resultado es impredecible. La tabla de
// probabilidad propuesta es deliberadamente conservadora en lo
// económico — el valor esperado apenas supera el pago fijo actual
// — porque el objetivo no es inflar la economía del fuego sino
// introducir la ANTICIPACIÓN: el usuario no debe jugar para ganar
// más, debe esperar el martillo.»
//
// LA TABLA (publicada en pantalla — la transparencia ES la defensa):
//   70 % — común:    +2 a +6 de fuego (el salario honesto).
//   25 % — raro:     cosmético temporal de 24 h para la llama.
//    5 % — ultra:    PLUMA DE FÉNIX (revive una brasa caducada;
//                    se consume al usarse; acumulable a UNA).
//
// EL GENERADOR AUDITABLE (requisito del notario):
//   La tirada es una función PURA y DETERMINISTA de (salt, día).
//   - `salt` es un entero aleatorio que se sortea UNA vez por
//     instalación y vive en la bóveda: identifica al usuario.
//   - El día es el día de vigilia (04:00) de FireCalendar.
//   - El algoritmo (mix 32 bits estilo finalizador MurmurHash3 +
//     truncado a bucket 0..99) está publicado aquí, en el código
//     abierto de la app. Cualquiera con (salt, día) reproduce la
//     tirada exacta: eso es auditoría.
//   - SIN dinero real en ninguna capa (política de cajas de
//     premios de Google Play: probabilidades publicadas).
//
// REGLAS DE LA CASA:
//   - Módulo PURO: sin Flutter, sin SharedPreferences, sin I/O.
//   - La PLUMA no se desperdicia: si el usuario ya lleva una, el
//     5 % ultra degrada a raro (la forja nunca paga humo).
//   - El valor esperado del común es +4 (media de 2..6): un 0,7×4
//     = +2,8 de fuego esperado por tirada — conservador a propósito.
//
// Lugar: lib/services/fire_forge.dart
// ─────────────────────────────────────────────────────────────────────

/// Los tres premios del martillo (Arsenal §6.1, Tabla 3).
enum ForgePrize { comun, raro, pluma }

/// El resultado inmutable de una tirada del martillo.
class ForgeResult {
  const ForgeResult({
    required this.prize,
    required this.fireGain,
    required this.cosmeticId,
    this.featherDowngraded = false,
  });

  /// El nivel del premio.
  final ForgePrize prize;

  /// Fuego ganado (2..6 si común; 0 en raro/pluma).
  final int fireGain;

  /// Id del cosmético ('auraFenix' | 'rescoldoFenix') si raro;
  /// '' en cualquier otro caso.
  final String cosmeticId;

  /// true si salió pluma pero el usuario ya llevaba una y la forja
  /// pagó raro en su lugar (regla: la pluma no se desperdicia).
  final bool featherDowngraded;
}

/// La forja: tabla de probabilidad + generador auditable.
class FireForge {
  FireForge._(); // nunca instanciable

  // ─── La tabla 70/25/5 (publicada en la pantalla de la forja) ────
  static const int comunPercent = 70;
  static const int raroPercent = 25;
  static const int plumaPercent = 5;

  /// El común paga +2..+6 (valor esperado +4 — conservador).
  static const int minComunFire = 2;
  static const int maxComunFire = 6;

  /// La pluma se acumula a UNA («acumulable a una», Arsenal §6.1).
  static const int maxFeathers = 1;

  /// El cosmético raro dura 24 horas («temporal»: la escasez la
  /// pone el tiempo, no el precio).
  static const Duration cosmeticDuration = Duration(hours: 24);

  /// Catálogo de cosméticos raros (id → nombre/efecto en la llama).
  static const Map<String, String> cosmetics = {
    'auraFenix': 'Aura del Fénix',
    'rescoldoFenix': 'Rescoldo del Fénix',
  };

  // ─── El generador auditable ─────────────────────────────────────
  // Tirada del día para un usuario. [featherAtCapacity] aplica la
  // regla de degradación pluma→raro. Misma entrada → misma salida,
  // SIEMPRE (el notario lo reproduce con lápiz y papel si quiere).

  static ForgeResult draw({
    required int salt,
    required DateTime day,
    bool featherAtCapacity = false,
  }) {
    final h = _mix(_mix(salt & 0x7FFFFFFF, day.millisecondsSinceEpoch), 0x9E3779B9);
    final bucket = h % 100;

    if (bucket < comunPercent) {
      // Común: +2..+6 determinista por el segundo mezclado.
      final h2 = _mix(h, 9973);
      final gain = minComunFire + (h2 % (maxComunFire - minComunFire + 1));
      return ForgeResult(prize: ForgePrize.comun, fireGain: gain, cosmeticId: '');
    }
    if (bucket < comunPercent + raroPercent) {
      // Raro: uno de los dos cosméticos.
      final h2 = _mix(h, 9973);
      final ids = cosmetics.keys.toList(growable: false);
      final id = ids[h2 % ids.length];
      return ForgeResult(prize: ForgePrize.raro, fireGain: 0, cosmeticId: id);
    }
    // Ultra: PLUMA DE FÉNIX — salvo regla de no-desperdicio.
    if (featherAtCapacity) {
      final h2 = _mix(h, 9973);
      final ids = cosmetics.keys.toList(growable: false);
      final id = ids[h2 % ids.length];
      return ForgeResult(
        prize: ForgePrize.raro,
        fireGain: 0,
        cosmeticId: id,
        featherDowngraded: true,
      );
    }
    return const ForgeResult(
        prize: ForgePrize.pluma, fireGain: 0, cosmeticId: '');
  }

  /// Bucket 0..99 → premio. Visible para tests de la tabla exacta.
  static ForgePrize prizeForBucket(int bucket) {
    if (bucket < 0 || bucket > 99) {
      throw ArgumentError('bucket fuera de rango: $bucket');
    }
    if (bucket < comunPercent) return ForgePrize.comun;
    if (bucket < comunPercent + raroPercent) return ForgePrize.raro;
    return ForgePrize.pluma;
  }

  /// Valor esperado del común (para docs y tests: +2,8/tirada).
  static double get expectedFirePerDraw =>
      comunPercent / 100 * (minComunFire + maxComunFire) / 2;

  // ─── Mezclador 32 bits (finalizador MurmurHash3, publicado) ─────
  // Determinista, sin azar, sin reloj: la auditoría lo reproduce.
  static int _mix(int a, int b) {
    var h = (a ^ b) & 0xFFFFFFFF;
    h ^= h >>> 16;
    h = (h * 0x85EBCA6B) & 0xFFFFFFFF;
    h ^= h >>> 13;
    h = (h * 0xC2B2AE35) & 0xFFFFFFFF;
    h ^= h >>> 16;
    // Resultado siempre positivo (evita sorpresas de % con negativos).
    return h & 0x7FFFFFFF;
  }
}
