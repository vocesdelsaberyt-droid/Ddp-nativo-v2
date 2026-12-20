// lib/services/voss_interception.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v5.13.0 «LA VOZ» — SPRINT PS · LA CAPA VOSS DEL PUNTO
// DE INTERCEPCIÓN (pantallas de Pases y Peaje).
//
// FUENTE: El Arsenal Oscuro v1.0, §5 (el Peaje como mesa de
// negociación) y §7 (biblioteca de microcopy, Tabla 5). Las tres
// variantes por franja horaria son la capa que faltaba: «un mismo
// texto leído siete veces se vuelve invisible, y el etiquetado
// funciona cuando nombra el contexto real».
//
// TÉCNICAS (Voss, Never Split the Difference):
//   • Etiquetado — nombrar el contexto del impulso («parece que el
//     día fue duro»), NUNCA a la persona (la vergüenza expulsa).
//   • Espejo — SU FRASE del bautismo regresa en la intercepción
//     (pérdida aversiva + identidad en el segundo exacto de la
//     tentación).
//   • Pregunta calibrada — «¿qué querías conseguir abriendo esto?»:
//     abierta, sin acusación, imposible de responder con sí/no.
//
// REGLAS DE LA CASA que este módulo obedece:
//   • Registro TÚ (lo íntimo del error — canon del Arsenal §7).
//   • Cero vergüenza: la etiqueta describe el contexto, no a la
//     persona. Cero culpabilización.
//   • Rotación determinista (dayOfYear + salt): el mismo usuario
//     no lee el mismo string dos intercepciones seguidas; sin
//     estado persistido = cero superficie de bugs.
//   • Economía INTACTA: este módulo solo produce TEXTO. Los costes
//     (−10 peaje, −N pases, −25 ceder) no se tocan (Arsenal §5:
//     «la arquitectura de costes está bien calibrada y no debe
//     tocarse»).
//   • Módulo PURO: sin Flutter, sin SharedPreferences, sin I/O —
//     solo DateTime/String. Testeable de forma aislada.
//
// Lugar: lib/services/voss_interception.dart
// ─────────────────────────────────────────────────────────────────────

/// Las tres franjas del día. El impulso de las once de la mañana
/// no dice lo mismo que el de las once de la noche (Arsenal §7).
enum VossFranja { manana, tarde, noche }

/// Las salidas de la intercepción que Flutter gobierna. La prórroga
/// vive en Kotlin (AtardecerOverlay) y NO se toca en este sprint.
enum VossExit { resist, pase, salirYa }

class VossInterception {
  VossInterception._();

  // ─── Franja horaria ──────────────────────────────────────────────
  // Mañana 05:00–11:59 · Tarde 12:00–18:59 · Noche 19:00–04:59.
  // La noche cruza medianoche (el doomscrolling no respeta el
  // calendario): 00:00–04:59 sigue siendo noche.

  static VossFranja franjaFor(DateTime now) {
    final h = now.hour;
    if (h >= 5 && h < 12) return VossFranja.manana;
    if (h >= 12 && h < 19) return VossFranja.tarde;
    return VossFranja.noche;
  }

  // ─── La línea de la intercepción ─────────────────────────────────
  // 3 variantes por franja, rotación determinista:
  //   index = (díaDelAño + franja·7 + salt) mod 3
  // — el salt es `dailyAttempts` (cada intercepción del día rota
  // la variante dentro de su franja; entre días rota solo).

  static String lineFor({
    required DateTime now,
    required int rotationSalt,
    required bool hasDream,
  }) {
    final franja = franjaFor(now);
    final pool = _poolFor(franja, hasDream: hasDream);
    final index =
        (_dayOfYear(now) + franja.index * 7 + rotationSalt) % pool.length;
    return pool[index];
  }

  // ─── El espejo de SU FRASE ───────────────────────────────────────
  // La frase del bautismo (Gollwitzer d=0,65) regresa en el segundo
  // exacto de la tentación. Null si no hay frase: el espejo sin
  // reflejo no se enseña (nunca un hueco vacío con fanfarria).

  /// v14.56 · LA FRASE, DESNUDA — orden del Director (letra por
  /// letra): «No apagaré mi fuego interior por una distracción.»
  /// Sin comillas al pintarla (la tipografía ya es SU voz), sin
  /// vacíos, y como predeterminada en TODA la casa (pases normales,
  /// peaje, home, carta flotante y FireState: UNA sola fuente de
  /// verdad — el que no personaliza, la ve igual).
  static const kFraseCasa =
      'No apagaré mi fuego interior por una distracción.';

  static String? mirrorFor(String dream) {
    final d = dream.trim();
    if (d.isEmpty) return kFraseCasa;
    return d;
  }

  // ─── La pregunta calibrada por salida ────────────────────────────
  // RESIST: cancelar en la pantalla de pases — si no sabe responder
  //   qué quería conseguir, volver al escritorio es fácil.
  // PASE: el paso del porqué (pantalla de pases, paso 2).
  // SALIR YA: cerrar el peaje antes de expirar — la racha sigue
  //   viva (honestidad primero) y la pregunta mira hacia delante.

  static String exitQuestion(VossExit exit) {
    switch (exit) {
      case VossExit.resist:
        return '¿Qué querías conseguir abriendo esto?';
      case VossExit.pase:
        return '¿Qué te trajo aquí?';
      case VossExit.salirYa:
        return 'La racha sigue viva si cierras ahora. '
            '¿Qué harás con el resto del día?';
    }
  }

  // ─── Pools de variantes (Arsenal §7, Tabla 5 + equivalentes) ─────

  static const List<String> _manana = [
    // [0] Canon Arsenal §7: etiquetado + nosotros de unidad.
    'Parece que el día apenas empieza y ya pide su ración. '
        'Respiremos juntos: el círculo marca el ritmo.',
    // [1] Etiquetado + coste visible sin cifra (no sermonear).
    'El día todavía está entero. Lo que abras ahora se llevará '
        'su parte: respirar cuesta menos.',
    // [2] Etiquetado + pregunta calibrada.
    'La mañana es del que la toma entera. '
        '¿Qué querías conseguir abriendo esto?',
  ];

  static const List<String> _tarde = [
    // [0] Canon Arsenal §7: pregunta calibrada.
    'La tarde se hace larga y el móvil llama. '
        '¿Qué querías conseguir abriendo esto?',
    // [1] Etiquetado puro (el baje de la tarde es fisiológico).
    'El bache de la tarde: energía baja, tentación alta. '
        'El círculo marca el ritmo.',
    // [2] Etiquetado + contraste descanso/trampa.
    'La tarde ofrece una trampa disfrazada de descanso. '
        'Respirar: eso sí es descanso.',
  ];

  // Noche CON frase del bautismo — el espejo es el arma principal.
  static const List<String> _nocheConFrase = [
    // [0] Canon Arsenal §7: etiquetado + espejo de SU FRASE.
    'Parece que el día fue duro. La pantalla no lo arregla — '
        'pero tu frase sí: la dejamos abajo.',
    // [1] Etiquetado + enemigo nombrado + espejo.
    'El día se apaga y el feed lo sabe: es su hora. '
        'Tu frase sigue despierta abajo.',
    // [2] Etiquetado + contraste prestado/tuyo + espejo.
    'De noche, lo que brilla en la pantalla es prestado. '
        'Lo tuyo arde abajo.',
  ];

  // Noche SIN frase — mismo registro, sin prometer un espejo
  // que no existe (jamás referirse a algo que no se va a mostrar).
  static const List<String> _nocheSinFrase = [
    'Parece que el día fue duro. La pantalla no lo arregla: '
        'respirar, un poco, sí.',
    'El día se apaga y el feed lo sabe: es su hora. No se la des.',
    'De noche, lo que brilla en la pantalla es prestado. '
        'Lo tuyo duerme: mañana arde.',
  ];

  static List<String> _poolFor(VossFranja franja, {required bool hasDream}) {
    switch (franja) {
      case VossFranja.manana:
        return _manana;
      case VossFranja.tarde:
        return _tarde;
      case VossFranja.noche:
        return hasDream ? _nocheConFrase : _nocheSinFrase;
    }
  }

  // ─── Utilidades puras ────────────────────────────────────────────

  static int _dayOfYear(DateTime d) {
    final startOfYear = DateTime(d.year, 1, 1);
    return d.difference(startOfYear).inDays + 1;
  }
}
