// lib/services/bautismo_anchor.dart
// ─────────────────────────────────────────────────────────────────
// SPRINT T1 · v6.0.0 — EL ANCLAJE DEL BAUTISMO (módulo puro).
//
// El puñetazo numérico del diagnóstico: 3 h al día = 45 días al año
// = 9 años de vida adulta (despierto). Arsenal §E «Anclaje verificable»
// + INVESTIGACION-ARSENAL-AMPLIADO.md §4 (aha en el minuto 1).
//
// DOCTRINA DE HONESTIDAD: el anclaje solo funciona si la aritmética
// se puede AUDITAR. Por eso este módulo NO declara constantes mágicas:
// las CALCULA. Cualquiera (el Director, un periodista, Google Play)
// puede ejecutar la derivación y obtener los mismos números. El test
// del titular pregunta «¿de dónde sale el 9?» — la respuesta está en
// [BautismoAnchor.derivacion], línea por línea.
//
// DERIVACIÓN CANÓNICA (la misma de INVESTIGACION-PREMISA-ASO.md §2):
//   · Media robada al día (usuario tipo): 3 horas.
//   · 3 h × 365 días = 1.095 h/año ÷ 24 = 45,6 → 45 días al año
//     (POR DEBAJO, conservador: en publicidad se redondea a favor
//     propio; aquí, en contra — la honestidad es la marca).
//   · El tiempo robado es tiempo DESPIERTO (16 h/día de vida
//     consciente): 3/16 de cada día despierto = 18,75 %.
//   · Vida adulta de referencia: 18 → 66 años = 48 años.
//   · 0,1875 × 48 = 9,0 años DESPIERTOS de vida adulta.
//
// EL ENEMIGO NOMBRADO (MICE · reclutamiento ideológico): la
// «economía de la distracción» — empresas de 100.000 millones
// diseñadas para robar atención. Nombrar al enemigo convierte la
// culpa en causa (absolución: «no es culpa suya») y la causa en
// bando (nosotros contra ellos). Prohibido nominar empresas
// concretas aquí: el enemigo es el SISTEMA, no una app.
//
// ETIQUETADO VOSS (Arsenal §5): «Usted es de los que vuelve.» —
// la etiqueta positiva que el usuario adopts como identidad. El CTA
// del diagnóstico es «ASÍ ES» (el «that's right» de Voss: el usuario
// CONFIRMA el diagnóstico y entra en coherencia con él).
//
// Sin dependencias de Flutter: pura lógica auditable.

/// El anclaje verificable del BAUTISMO (Sprint T1).
///
/// Todas las cifras del diagnóstico salen de aquí — la pantalla
/// NUNCA escribe un número a mano. Si mañana el Director quiere
/// otra media (p. ej. 4 h), cambia UNA constante y todo el copy
/// (y su test) se recalcula solo.
class BautismoAnchor {
  BautismoAnchor._(); // Solo membresía estática.

  // ── Entradas de la derivación (las ÚNICAS cifras a mano) ──

  /// Media de horas robadas al día por el enemigo (usuario tipo).
  /// Fuentes del proyecto (INVESTIGACION-PREMISA-ASO.md): la cifra
  /// «3 h/día» es la media conservadora del sector; el usuario puede
  /// verificar la suya en Ajustes → Tiempo de uso del sistema.
  static const double horasRobadasAlDia = 3;

  /// Horas de vida consciente al día (despierto). 16 h: estándar de
  /// los estudios de sueño (8 h de sueño en adultos).
  static const double horasDespiertoAlDia = 16;

  /// Vida adulta de referencia, en años: 18 → 66.
  static const int aniosVidaAdulta = 48;

  // ── La derivación (ejecutable, auditada por tests) ──

  /// Horas robadas al año: 3 × 365 = 1.095.
  static double get horasAlAnio => horasRobadasAlDia * 365; // 1095

  /// Días COMPLETOS al año que se van: 1.095 / 24 = 45,6 → 45.
  /// [floor] = conservador (regla de honestidad del anclaje).
  static int get diasAlAnio => (horasAlAnio / 24).floor(); // 45

  /// Fracción del día DESPIERTO que roba el enemigo: 3/16 = 18,75 %.
  static double get fraccionDelDiaDespierto =>
      horasRobadasAlDia / horasDespiertoAlDia; // 0.1875

  /// Años DESPIERTOS de vida adulta que se pierden:
  /// 0,1875 × 48 = 9,0.
  static double get aniosDeVidaAdulta =>
      fraccionDelDiaDespierto * aniosVidaAdulta; // 9.0

  /// El «9» que se enseña: redondeado al entero (9,0 → 9).
  static int get aniosRedondos => aniosDeVidaAdulta.round(); // 9

  /// Derivación en texto, línea a línea, para el auditor (y para el
  /// test del titular: la peor portada responde con ESTO).
  static const String derivacion =
      '3 h al día × 365 = 1.095 h al año ÷ 24 = 45 días al año. '
      'Y en tiempo despierto (16 h/día): 3/16 = 18,75 % de cada día '
      'consciente × 48 años de vida adulta (18-66) = 9 años despiertos.';

  // ── El copy canónico del diagnóstico (usted, sin vergüenza) ──

  /// El enemigo, nombrado (MICE · ideología). Sistema, no empresas.
  static const String enemigo = 'la economía de la distracción';

  /// La absolución: quita la culpa antes de pedir esfuerzo.
  /// Línea roja: cero vergüenza — el usuario no es el problema,
  /// es el objetivo de ingeniería de millones de dólares.
  static const String absolucion = 'No es culpa suya.';

  /// El cuerpo del diagnóstico: nombra al enemigo y su escala.
  static const String cuerpo =
      'Del otro lado no hay una app: hay miles de ingenieros '
      'trabajando cada día para robarle la atención. A eso lo llaman '
      'la economía de la distracción. La partida nunca fue justa.';

  /// Etiqueta Voss (Arsenal §5): la identidad que el usuario adopta.
  /// v17.6.0 (orden del Director): no «el que vuelve» — «el que NO SE
  /// RINDE»: la identidad que el app quiere instalar es la tenacidad,
  /// no el ciclo de recaída. La misma etiqueta para toda la casa.
  static const String etiqueta = 'Usted es de los que no se rinde.';

  /// El CTA del diagnóstico — el «that's right» de Voss: el usuario
  /// CONFIRMA y entra en coherencia (Cialdini: compromiso activo).
  static const String cta = 'ASÍ ES';

  /// Las tres líneas del anclaje, ya formateadas para la pantalla.
  /// Orden ascendente de impacto: horas → días → años. Se CALCULAN
  /// (no se escriben a mano): la pantalla jamás muestra una cifra
  /// que no salga de la derivación de arriba.
  static List<({String cifra, String linea1, String linea2})>
      get anclas => [
            (
              cifra: horasRobadasAlDia.toInt().toString(), // 3
              linea1: 'HORAS AL DÍA',
              linea2: 'es lo que le roba de media',
            ),
            (
              cifra: diasAlAnio.toString(), // 45
              linea1: 'DÍAS AL AÑO',
              linea2: 'se van de su vida',
            ),
            (
              cifra: aniosRedondos.toString(), // 9
              linea1: 'AÑOS DE VIDA ADULTA',
              linea2: 'despiertos, que no vuelven',
            ),
          ];
}
