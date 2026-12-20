// lib/screens/onboarding/tour_targets.dart
// ─────────────────────────────────────────
// DDP v6.8.4 — Definiciones compartidas del tour del onboarding.
//
// SISTEMA DE POSICIONADO «ANCLAJE ADAPTATIVO HÍBRIDO» (explicación
// sencilla): el Director ajustó a mano cada spotlight, tarjeta, flecha,
// dedo y etiqueta DESLICE dentro del marco 393×852 del prototipo
// (valores guardados en el ED del HTML). Esos valores se portan aquí:
//
//   · SPOTLIGHT → se ANCLA al elemento real del móvil (GlobalKey) +
//     el pequeño ajuste fino (delta) que dejó el Director. Así, en un
//     móvil 393×852 es 1:1 con la preview y en cualquier otro móvil el
//     spotlight SIGUE al elemento real: nunca «miente».
//   · TARJETA y FLECHA → la posición EXACTA que puso el Director, como
//     fracción de pantalla (tal cual el editor del prototipo).
//   · DEDO y DESLICE → posición exacta del editor (fracción de pantalla).
//
// Medidas del prototipo (getBoundingClientRect @393×852):
//   clockZone  centro (127.5,  76.0)
//   fireZone   centro (314.0,  86.0)
//   photoArea  centro (196.5, 342.4)
//   appsZone   centro (196.5, 698.0)

import 'package:flutter/material.dart';
import '../../theme/fuego_tokens.dart';

/// Tamaño del marco de referencia del prototipo (px lógicos).
const kTourRefW = 393.0;
const kTourRefH = 852.0;

/// Claves globales que el HomeScreen asigna a sus zonas para que el
/// TourOverlay pueda medirlas y dibujar el spotlight encima.
class TourTargets {
  /// Columna del reloj (zona superior izquierda).
  static final GlobalKey clock = GlobalKey();

  /// Fuego — columna superior derecha (FireIndicator + número).
  static final GlobalKey fire = GlobalKey();

  /// v6.8.6 — El NÚMERO del fuego (X/100), por separado: es el destino
  /// exacto del +5 («quiero que el +5 vaya justo al número real del
  /// fuego») y el lugar donde rueda el 45→50 del tragaperras.
  static final GlobalKey fireNumber = GlobalKey();

  /// v14.39 — EL DÍGITO del número (el «.n» de la casa web): el bloque
  /// fireNumber abraza TODO el «45/100» y su centro cae a la DERECHA
  /// del número — el vuelo del +N caía «un poco a la derecha» (denuncia
  /// del Director). El dígito es el blanco EXACTO: mismo Bebas, mismo
  /// sitio, como el zip del tour original.
  static final GlobalKey fireDigit = GlobalKey();

  /// Zona central — VisualAnchor (foto motivadora).
  /// (Su estado expone pickPhoto() para reenviar el long-press del tour.)
  static final GlobalKey photo = GlobalKey();

  /// v6.8.7 — La FRASE motivadora debajo de la imagen y encima de las
  /// 4 apps. Tuvo su propia tarjeta en el prototipo y se nos olvidó
  /// portarla — el Director la pidió explícitamente entre la imagen y
  /// las apps, con su spotlight en la misma posición que la tarjeta de
  /// apps.
  static final GlobalKey phrase = GlobalKey();

  /// Zona inferior de apps (velo de intencionalidad).
  static final GlobalKey apps = GlobalKey();

  /// GlobalKey del estado del HomeScreen (para revelar apps durante el tour).
  static final GlobalKey<State> homeScreen = GlobalKey<State>();
}

/// Zona real a la que se ancla cada paso.
enum TargetZone { clock, fire, fireNumber, photo, phrase, apps, center }

/// Forma del spotlight (como el editor del prototipo).
enum SpotShape { circle, rect, flat }

/// Lado hacia el que se comba la flecha (como el prototipo).
enum ArcSide { auto, left }

/// Cómo se coloca la tarjeta del paso.
enum CardPlacement {
  /// Fracción (fx, fy) de la pantalla — posición del editor
  /// (ED.tourCardPos: centros de tarjeta en % de 393×852).
  screen,

  /// Default del prototipo: left:24 right:24 bottom:96.
  bottomDefault,
}

/// Especificación visual de un paso del tour — los valores exactos que el
/// Director ajustó en el editor del prototipo (ED.spot / ED.tourCardPos /
/// ED.swipeSteps / ED.swipeLabelPos).
class TourStep {
  final String kicker;
  final String title;
  final String body;

  /// Zona real que mide el spotlight (center = sin agujero).
  final TargetZone target;

  /// Gesto que espera el paso (none = avanza con SIGUIENTE).
  final TourGesture gesture;

  /// CTA opcional (paso 3) — abre el editor REAL de apps favoritas.
  final String cta;

  // ── Spotlight ──
  final SpotShape shape;

  /// Delta del centro del spotlight respecto al centro del anchor
  /// (px @393×852). Para pasos flat se ignora.
  final double spotDx, spotDy;

  /// Tamaño: radio (circle) o w×h (rect) — px @393×852.
  final double spotW, spotH;

  /// Radio de esquina del rect (rx del SVG).
  final double spotRadius;

  /// Suavidad del borde: 0 = sólido perfecto (los «de antes»),
  /// >0 = falloff suave (solo el círculo del fuego lo usa).
  final double spotEdgeSoft;

  /// v14.38 · EL SPOTLIGHT QUE ABRAZA — cuando es true, el agujero
  /// NO usa el tamaño fijo del editor: adopta el RECT REAL del
  /// elemento anclado (medido en vivo: la foto visible con SU ratio
  /// propio, el reloj SIN el día) más el colchón de [spotFitPad].
  /// Es el «script de iluminar la imagen en sí» del fuente: el
  /// spotlight ES el elemento, jamás un rectángulo superpuesto que
  /// se queda corto o se pasa.
  final bool spotFit;

  /// Colchón del fit (px @393×852) alrededor del rect real.
  final double spotFitPad;

  /// Opacidad del scrim (0..1) — ajustada por paso en el editor.
  final double scrimOpacity;

  // ── Tarjeta ──
  final CardPlacement cardPlacement;

  /// Centro de la tarjeta como fracción de pantalla (0..1) —
  /// EXACTAMENTE la posición (x%, y%) del editor del Director.
  final double cardFx, cardFy;

  // ── Flecha ──
  /// true si este paso dibuja flecha (los flat no).
  final bool hasArrow;

  /// Punta de la flecha como fracción de pantalla (0..1) — la posición
  /// ABSOLUTA (arrowX%, arrowY%) que el Director colocó en el editor.
  /// < 0 = sin flecha.
  final double arrowFx, arrowFy;

  /// Tamaño de la punta (arrowSize del editor; cabeza = ×1.5).
  final double arrowSize;

  final ArcSide arcSide;

  // ── Dedo viajero + etiqueta DESLICE (px @393×852) ──
  final double fingerStartDx, fingerStartDy;
  final double fingerEndDx, fingerEndDy;

  /// null = sin etiqueta (pasos no-swipe). v6.8.5: SOLO el eje VERTICAL
  /// — la etiqueta DESLICE se CENTRA horizontalmente (lo pidió el
  /// Director: «que esté centrado en el horizontal; actualmente
  /// aparece a la izquierda»).
  final double? labelDx, labelDy;

  const TourStep({
    required this.kicker,
    required this.title,
    required this.body,
    required this.target,
    this.gesture = TourGesture.none,
    this.cta = '',
    this.shape = SpotShape.rect,
    this.spotDx = 0,
    this.spotDy = 0,
    this.spotW = 200,
    this.spotH = 120,
    this.spotRadius = 0,
    this.spotEdgeSoft = 0,
    this.spotFit = false,
    this.spotFitPad = 8,
    this.scrimOpacity = 0.94,
    this.cardPlacement = CardPlacement.bottomDefault,
    this.cardFx = 0.5,
    this.cardFy = 0.75,
    this.hasArrow = true,
    this.arrowFx = -1,
    this.arrowFy = -1,
    this.arrowSize = 10,
    this.arcSide = ArcSide.auto,
    this.fingerStartDx = -1,
    this.fingerStartDy = -1,
    this.fingerEndDx = -1,
    this.fingerEndDy = -1,
    this.labelDx,
    this.labelDy,
  });
}

enum TourGesture { none, swipeRight, swipeLeft, swipeUp, tapClock }

/// Los pasos del tour — contenido y GEOMETRÍA exacta del prototipo
/// final (ddp-pro-16.html v6.8.0, config del Director).
///
/// Deltas de spotlight calculados sobre las medidas reales del prototipo:
///   fire (314, 86) · photo (196.5, 342.4) · apps (196.5, 698) · clock (127.5, 76)
///
/// v6.8.7 — paso 3 NUEVO: la FRASE debajo de la imagen y encima de las
/// 4 apps. La pidió el Director explícitamente: «la tarjeta de la frase
/// debajo de la imagen y arriba de las 4 apps, la que sale por
/// predeterminado 'no apagaré mi fuego interior por una distracción'».
/// Su spotlight cubre el área del VisualAnchor justo debajo de la foto
/// y su tarjeta va en la MISMA posición que la de LAS 4 APPS (50%, 27.1%)
/// — al avanzar, el usuario solo ve moverse el spotlight, la tarjeta
/// permanece quieta: sensación de continuidad.
const List<TourStep> kTourSteps = [
  // 1 · TU FUEGO — círculo SUAVE sobre el fuego real. v2.9.33: valores
  //    AUTÉNTICOS del spec FINAL del Director (config-usuario-final.json:
  //    ED.spot[0] = circle r68 edgeSoft32 scrim.94): ventana clara hasta
  //    r−2 = 66px y plumilla LINEAL hasta 68+32·0.8 = 93.6px — pintada
  //    con shader radial idéntico al mask-image del HTML (el Director:
  //    «mira el html, su borde está difuminado — quiero que se funda con
  //    lo oscuro que lo rodea, sin borde marcado»). La v2.9.32 usó
  //    r78/edgeSoft55 con blur gaussiano: borde percibido como marcado.
  //    Tarjeta (50.5%, 70.1%) · Flecha (75.5%, 20.5%).
  TourStep(
    kicker: 'FUEGO',
    title: 'TU FUEGO',
    body:
        'Este es\u2002{{TU FUEGO}}, el cual puedes agrandar o dejar que se '
        'queme. Esta sí es su decisión.',
    target: TargetZone.fire,
    shape: SpotShape.circle,
    spotDx: 4.3,
    spotDy: 6.0,
    spotW: 68, // radio (spec FINAL auténtico)
    spotEdgeSoft: 32, // pluma HTML FINAL (66 → 93.6px lineal)
    scrimOpacity: 0.94,
    cardPlacement: CardPlacement.screen,
    cardFx: 0.505,
    cardFy: 0.701,
    arrowFx: 0.755,
    arrowFy: 0.205,
    arrowSize: 10,
    arcSide: ArcSide.auto,
  ),
  // 2 · SU IMAGEN MOTIVADORA — v14.38 · EL SPOTLIGHT QUE ABRAZA: el
  //    agujero adopta el RECT REAL de la foto visible (su ratio
  //    propio, en FOTO ENTERA o en ENCUADRE) + 6px de aire — el
  //    «script de iluminar la imagen en sí» del fuente. Los tamaños
  //    fijos de abajo quedan como RESPALDO si el ancla no se mide.
  //    Tarjeta (49.7%, 75.6%) · Flecha (29%, 45.8%) arcSide left.
  TourStep(
    kicker: 'IMAGEN',
    title: 'SU IMAGEN MOTIVADORA',
    body:
        'Toca la imagen y elige de la galería una foto que le motive '
        'en su viaje. Queda guardada y vuelve aquí, en este mismo '
        'paso. Puede hacerlo más tarde sin problema.',
    target: TargetZone.photo,
    shape: SpotShape.rect,
    spotFit: true,
    spotFitPad: 6,
    spotDx: 0,
    spotDy: 0,
    spotW: 318,
    spotH: 279,
    spotRadius: 20,
    spotEdgeSoft: 0,
    scrimOpacity: 0.95,
    cardPlacement: CardPlacement.screen,
    cardFx: 0.497,
    cardFy: 0.756,
    arrowFx: 0.29,
    arrowFy: 0.458,
    arrowSize: 10,
    arcSide: ArcSide.left,
  ),
  // 3 · SU FRASE — rect SÓLIDO 318×80 sobre la frase debajo de la foto.
  //    v6.8.7 NUEVO: el Director pidió esta tarjeta entre la imagen y
  //    las 4 apps «para que vaya en orden». Su tarjeta va en la MISMA
  //    posición que la de LAS 4 APPS (50%, 27.1%) — al avanzar, la
  //    tarjeta permanece quieta y solo se mueve el spotlight.
  //    v6.8.10 — spotlight MÁS ANCHO (350 vs 318) y MÁS ALTO (92 vs 80):
  //    el Director vio que el anterior cortaba un poco el texto de la
  //    frase («no apagaré mi fuego interior por una distracción»).
  //    Body REESCRITO (lo pidió el Director): «La que le recuerda su
  //    misión. Puede cambiarla más tarde dándole un toque, y la verá
  //    cada vez que abra el móvil conscientemente.»
  //    Tarjeta (50%, 27.1%) · Flecha (50%, 55.5%) arcSide auto.
  TourStep(
    kicker: 'FRASE',
    title: 'SU FRASE',
    body:
        'La que le recuerda su misión. Puede cambiarla más tarde '
        'dándole un toque, y la verá cada vez que abra el móvil '
        'conscientemente.',
    target: TargetZone.phrase,
    shape: SpotShape.rect,
    spotDx: 0,
    spotDy: 0,
    spotW: 350,
    spotH: 92,
    spotRadius: 4,
    spotEdgeSoft: 0,
    scrimOpacity: 0.94,
    cardPlacement: CardPlacement.screen,
    cardFx: 0.50,
    cardFy: 0.271,
    arrowFx: 0.50,
    arrowFy: 0.555,
    arrowSize: 10,
    arcSide: ArcSide.auto,
  ),
  // 4 · LAS 4 APPS — rect SÓLIDO 373×208 sobre la zona inferior; la
  //    tarjeta sube ARRIBA (27.1%) para no solapar el spotlight.
  //    Tarjeta (50%, 27.1%) · Flecha (19.5%, 67.2%).
  //    v6.8.7: ahora 4/8 (antes 3/7) — el paso 3 NUEVO de la frase
  //    empujó todo. Su tarjeta sigue en la MISMA posición que la frase
  //    (lo pidió el Director: «que su tarjeta se encuentre en la misma
  //    posición que la 3/7, la de la app»).
  TourStep(
    kicker: 'ESENCIALES',
    title: 'LAS 4 APPS',
    body:
        'Se revelan manteniendo pulsada esta zona. Elígalas ahora — las 4 '
        'que de verdad necesita:',
    target: TargetZone.apps,
    shape: SpotShape.rect,
    spotDx: 0.8,
    spotDy: -1.9,
    spotW: 373,
    spotH: 208,
    spotRadius: 0,
    spotEdgeSoft: 0,
    scrimOpacity: 0.93,
    cardPlacement: CardPlacement.screen,
    cardFx: 0.50,
    cardFy: 0.271,
    arrowFx: 0.195,
    arrowFy: 0.672,
    arrowSize: 11,
    arcSide: ArcSide.auto,
    cta: 'ELEGIR MIS 4 APPS',
  ),
  // 5 · LA LISTA DE APPS — flat (sin agujero) + dedo (88,385)→(307,384)
  //    + DESLICE (432 de alto, CENTRADO en X — v6.8.5: el Director quiere
  //    la etiqueta centrada horizontalmente, no a la izquierda).
  //    v6.8.5: tarjeta a la MISMA ALTURA que 5/7 (bottomDefault — el
  //    Director pidió «que la ventana 4/7 y 6/7 estén a la misma altura
  //    de 5/7»; las tres navegan con el mismo anclado inferior).
  TourStep(
    kicker: 'NAVEGACIÓN',
    title: 'LA LISTA DE APPS',
    body: 'Para navegar hacia la lista de apps, desliza hacia la derecha',
    target: TargetZone.center,
    gesture: TourGesture.swipeRight,
    shape: SpotShape.flat,
    scrimOpacity: 0.96,
    cardPlacement: CardPlacement.bottomDefault,
    hasArrow: false,
    fingerStartDx: 88,
    fingerStartDy: 385,
    fingerEndDx: 307,
    fingerEndDy: 384,
    labelDy: 432,
  ),
  // 6 · LEADERBOARD — flat + dedo (313,385)→(78,385) + DESLICE (432).
  //    Tarjeta default (bottom 96) — el Director no la movió (-1, -1).
  TourStep(
    kicker: 'NAVEGACIÓN',
    title: 'LA LIGA',
    body: 'Ahora a la izquierda: ahí vive su ranking.',
    target: TargetZone.center,
    gesture: TourGesture.swipeLeft,
    shape: SpotShape.flat,
    scrimOpacity: 0.96,
    cardPlacement: CardPlacement.bottomDefault,
    hasArrow: false,
    fingerStartDx: 313,
    fingerStartDy: 385,
    fingerEndDx: 78,
    fingerEndDy: 385,
    labelDy: 432,
  ),
  // 7 · BÚSQUEDA — flat + dedo (192,464)→(191,155) + DESLICE (451).
  //    v6.8.5: tarjeta a la MISMA ALTURA que 5/7 (bottomDefault).
  TourStep(
    kicker: 'NAVEGACIÓN',
    title: 'BÚSQUEDA',
    body: 'Y hacia arriba: búsqueda rápida en su Navegante',
    target: TargetZone.center,
    gesture: TourGesture.swipeUp,
    shape: SpotShape.flat,
    scrimOpacity: 0.96,
    cardPlacement: CardPlacement.bottomDefault,
    hasArrow: false,
    fingerStartDx: 192,
    fingerStartDy: 464,
    fingerEndDx: 191,
    fingerEndDy: 155,
    labelDy: 451,
  ),
  // 8 · EL RELOJ — v14.38 · SOLO EL RELOJ (orden del Director: «que
  //    no coja el día»): el agujero abraza el rect REAL de la hora
  //    (.home-clock, sin la fecha) + 12px de aire. El tamaño fijo
  //    de abajo es el respaldo.
  //    Tarjeta (49.7%, 65%) · Flecha (45.4%, 23.5%).
  TourStep(
    kicker: 'NAVEGACIÓN',
    title: 'EL RELOJ',
    body: 'Toque el reloj para poner alarmas cuando las necesite.',
    target: TargetZone.clock,
    gesture: TourGesture.tapClock,
    shape: SpotShape.rect,
    spotFit: true,
    spotFitPad: 12,
    spotDx: 0,
    spotDy: 0,
    spotW: 262,
    spotH: 120,
    spotRadius: 18,
    spotEdgeSoft: 0,
    scrimOpacity: 0.93,
    cardPlacement: CardPlacement.screen,
    cardFx: 0.497,
    cardFy: 0.65,
    arrowFx: 0.454,
    arrowFy: 0.235,
    arrowSize: 7,
    arcSide: ArcSide.auto,
  ),
  // 9 · LA NOTIFICACIÓN — v14.65 · LA ÚLTIMA PANTALLA DEL TOUR (orden
  //    del Director, letra por letra: «aparece la última pantalla del
  //    tour, dedicada a las notificaciones»). El spotlight vuelve a la
  //    llama — donde vivirá la gota roja del despertar — y su CTA
  //    enciende el permiso REAL de notificaciones (Android 13+; en 12-
  //    la tarjeta enseña el concepto sin pedir nada: la app vive sin
  //    él). Al completarla nace, automáticamente, EL DESCUBRIMIENTO
  //    DEL FUEGO en la casa (§3 del encargo).
  TourStep(
    kicker: 'EL DESPERTAR',
    title: 'LA NOTIFICACIÓN',
    body:
        'Mientras el móvil descansa, tu fuego {{crece solo}}. Una gota '
        'roja sobre la llama te avisará al despertar: tócala para '
        'recoger lo ganado.',
    target: TargetZone.fire,
    shape: SpotShape.circle,
    spotDx: 4.3,
    spotDy: 6.0,
    spotW: 68,
    spotEdgeSoft: 32,
    scrimOpacity: 0.94,
    cardPlacement: CardPlacement.bottomDefault,
    cardFx: 0.505,
    cardFy: 0.701,
    arrowFx: 0.755,
    arrowFy: 0.205,
    arrowSize: 10,
    cta: kCtaNotificaciones,
  ),
];

/// v14.65 · La etiqueta del CTA de la tarjeta 9 — la llave con la que
/// el overlay distingue «abrir el editor de apps» (onPickApps) de
/// «encender las notificaciones» (onNotificaciones).
const String kCtaNotificaciones = 'ENCENDER LAS NOTIFICACIONES';

/// Paleta DDP (idéntica al prototipo: --card:#0F0F0F, --card2:#131313).
class DdpColors {
  static final bg = FColors.bg;
  static final fg = FColors.ink;
  static final muted = FColors.ink2;
  static final deep = FColors.ink3;
  static final fire = FColors.flame;
  static final fireBright = FColors.ember;
  // v6.6.0 (LA BRASA · COLISIÓN MUERTA): este campo se llamaba
  // «ember» con E0421B — el mismo nombre que FColors.ember (ámbar
  // FFB53D) con OTRO valor: trampa de deriva de paleta. Es el rojo
  // intermedio del pintor de la llama (fire_indicator) — ahora
  // con su nombre propio: rescalo.
  static const rescalo = Color(0xFFE0421B);
  static final fireAccent = FColors.pearl;
  static final border = FColors.hairline;
  static final borderHair = FColors.mist(0.05);
  static final card = FColors.surfaceAlt;
  static final card2 = FColors.surfaceAlt;
}
