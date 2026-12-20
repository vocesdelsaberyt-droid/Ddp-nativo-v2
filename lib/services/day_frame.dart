// lib/services/day_frame.dart
// ─────────────────────────────
// v5.15.0 «EL BUCLE» — EL MARCO DEL DÍA (módulo puro).
//
// Arsenal Oscuro §6.3 · «El Encendido y el Cierre: los dos rituales
// que enmarcan el día»: «por la mañana el fuego necesita al usuario,
// por la noche el usuario ve lo que el fuego hizo por él».
//
// Este módulo es el conocimiento puro de ese marco: la ventana
// matutina del ENCENDIDO, la duración canónica de su animación, el
// nivel del RESCOLDO y la duración de LA VIGILIA EXPRESS. Constantes
// + funciones puras. Sin estado, sin SharedPreferences, sin Flutter
// — testeable hasta el borde (03:59/04:00/11:59/12:00).
//
// CAPA: hermana de FireCalendar (el día de vigilia rueda a las 04:00
// allí; la ventana del ENCENDIDO amanece a la MISMA hora — un solo
// concepto de día en toda la casa). El estrangulamiento respeta el
// orden de las capas: nunca al revés.

/// El marco del día: EL ENCENDIDO (mañana) y LA VIGILIA (noche).
/// Todo estático y puro.
class DayFrame {
  DayFrame._(); // nunca instanciable

  /// La ventana matutina del ENCENDIDO: 04:00–12:00.
  ///
  /// El día de vigilia amanece a las 04:00 (FireCalendar.vigilHour):
  /// antes de esa hora la noche de AYER sigue abierta (el CIERRE DE
  /// GUARDIA manda) y el fuego de hoy aún no existe. Después de las
  /// 12:00 el amanecer ya pasó — el fuego simplemente ESTÁ, y fingir
  /// un rescoldo a media tarde sería teatro, no ritual (honestidad
  /// del canon §13: la mentira mata la confianza a largo plazo).
  static bool isMorningWindow(DateTime now) {
    final h = now.hour;
    return h >= 4 && h < 12;
  }

  /// Duración canónica de la animación de reencendido (rescoldo →
  /// llama). Arsenal §6.3: «la animación de reenciendido de tres
  /// segundos con respuesta háptica».
  static const Duration encendidoAnimation = Duration(seconds: 3);

  /// Nivel de evolución de la llama mientras duerme (EL RESCOLDO).
  ///
  /// FireIndicator modula su vitalidad por la evolución (bajo = tenue
  /// + desaturada + baja): 0.08 es una brasa viva pero dormida — se
  /// VE que el fuego espera, no que esté apagado (un fuego invisible
  /// pediría un arreglo, no un gesto; un rescoldo invita a soplar).
  static const double rescoldoEvolution = 0.08;

  /// Duración de LA VIGILIA EXPRESS: el cierre de 5 s del bucle del
  /// día. Arsenal §6.3: «cinco segundos de resumen — días de racha,
  /// batallas ganadas, la frase — que cierran el bucle del día con
  /// una sensación de completitud que el feed jamás concede».
  ///
  /// Es la CONCLUSIÓN del cierre de guardia cuando el usuario toca
  /// (concluir, no cancelar: el pico se paga siempre). Un segundo
  /// toque sale al instante — la puerta siempre abierta (Brehm).
  static const Duration expressVigil = Duration(seconds: 5);
}
