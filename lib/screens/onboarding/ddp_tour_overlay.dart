// lib/screens/onboarding/ddp_tour_overlay.dart
// ──────────────────────────────────────────────────
// DDP v6.8.5 — Tour overlay del onboarding sobre el HomeScreen REAL.
//
// FIJES DE ESTA VERSIÓN (feedback del Director):
//  · PANTALLA COMPLETA: el overlay se monta FUERA del SafeArea del Home
//    → el scrim oscurece TODO (barra de estado incluida) y los atajos
//    TELÉFONO/AJUSTES/CÁMARA se ocultan durante el tour.
//  · SPOTLIGHTS SÓLIDOS como los de la primera versión (los que
//    «enseñaban perfecto las secciones"): rectángulos con borde limpio.
//    Solo el círculo del FUEGO conserva el borde suave.
//  · TRANSICIONES SUAVES entre pasos: el agujero del spotlight MORFA
//    (posición + tamaño + suavidad + scrim) con easing — nunca hay un
//    frame sin oscurecido → cero flicker.
//  · POSICIONES DEL DIRECTOR exactas del editor del prototipo:
//    tarjeta (ED.tourCardPos) y PUNTA DE FLECHA (ED.spot.arrowX/Y) como
//    posiciones ABSOLUTAS — no re-ancladas al spotlight.
//  · v6.8.5 — SIN «navegación x/7» arriba-izquierda (redundante: ya
//    sale en la tarjeta). SALTAR más visible y más arriba. DESLICE
//    CENTRADO horizontalmente (antes salía a la izquierda). El TÍTULO
//    de la tarjeta también se teclea, y SOLO al terminar arranca el
//    cuerpo. Botones SIGUIENTE/ATRÁS/CTA con reacción premium
//    (escala + glow al pulsar). Tocar el RELOJ abre la app de reloj
//    REAL: al volver de ella, el onboarding continúa.
//
// Tipografía .tour-card del prototipo (fuente aplicada: SORA — la
// ganadora de la votación del editor): tc-num JetBrains Mono 10 muted
// con n/7 naranja, título Sora 26 w300 BLANCO uppercase, cuerpo
// Sora 13.5 w300 MUTED, ATRÁS chip con borde, SIGUIENTE sólido naranja.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tour_targets.dart';
import 'ddp_widgets.dart' show ddpHaptic;
import '../../theme/fuego_tokens.dart';
import '../../theme/f_route.dart';

/// Widget de overlay del tour. Se coloca como hijo DIRECTO de un Stack
/// a PANTALLA COMPLETA (fuera del SafeArea) para que el scrim cubra
/// también la barra de estado. Absorbe TODOS los gestos mientras el
/// tour está activo (los reenvía selectivamente: tap sobre el reloj,
/// long-press sobre la foto).
class DdpTourOverlay extends StatefulWidget {
  /// Callback para revelar la zona de apps (paso 3).
  final VoidCallback onRevealApps;

  /// Callback al completar el tour (7/7).
  final VoidCallback onFinished;

  /// Long-press sobre la foto (paso 2) — abre el selector real.
  final VoidCallback? onPhotoLongPress;

  /// CTA «ELEGIR MIS 4 APPS» (paso 3) — abre el editor real.
  final VoidCallback? onPickApps;

  /// v14.65 · CTA «ENCENDER LAS NOTIFICACIONES» (tarjeta 9) — pide el
  /// permiso REAL de notificaciones (Android 13+). Devuelve true si el
  /// permiso ya vive (o llegó): el botón cambia a su estado encendido.
  final Future<bool> Function()? onNotificaciones;

  /// v14.65 · ¿Se ofrece el CTA de notificaciones? false en Android
  /// < 13 o con el permiso ya concedido — la tarjeta enseña el
  /// concepto sin un botón que no haría nada.
  final bool mostrarCtaNotificaciones;

  /// v6.8.5 — abre la APP DE RELOJ real al tocar el reloj (paso 7).
  /// Devuelve true si la abrió: el tour espera el retorno (lifecycle
  /// resumed) y entonces avanza. «Toque el reloj: que le abra la app
  /// del reloj, y nada más eso, vuelva al onboarding.»
  final Future<bool> Function()? onClockTap;

  /// v14.56 · EL SELECTOR DEL SISTEMA — el toque en el paso de la
  /// FOTO abre la galería de Android (orden del Director); al volver,
  /// el usuario sigue EN EL MISMO PASO (nada avanza, nada se pierde).
  final Future<void> Function()? onPhotoTap;

  /// v6.7.0 (EL RETORNO · PÁGINAS REALES): builders de las páginas
  /// REALES que abren los swipes del tour. El Director: «quiero que
  /// en el onboarding los swipes muestren las páginas reales, no
  /// simulaciones». La Home inyecta cajón / liga / búsqueda; al
  /// VOLVER de la página real, el tour avanza al siguiente paso.
  /// Claves: 'drawer' | 'leaderboard' | 'search'.
  final Map<String, WidgetBuilder>? realPages;

  /// v14.31 · LA CASA WEB .85: cuando el tour vive sobre la casa
  /// (WebView), las páginas reales NO son rutas Flutter — son
  /// pantallas de la MISMA casa. El host de la casa recibe la orden
  /// ('drawer' | 'leaderboard' | 'search'), la ejecuta (el gesto
  /// real sobre la casa) y su futuro se completa cuando el Director
  /// VUELVA a la home — exactamente la misma coreografía del
  /// VOLVER de las páginas reales del fuente, sin tocar NADA de la
  /// coreografía visual del tour.
  final Future<void> Function(String key)? openRealPage;

  /// v14.38 · EL ATRÁS DE QUIEN LO MERECE — mientras el Director
  /// vive una página REAL de la casa (cajón, Liga, LAS CUATRO…),
  /// el ATRÁS del sistema pertenece a ESA página (la casa lo usa
  /// para volver a su home). El tour NO lo intercepta: antes, su
  /// PopScope comía el atrás y el tour retrocedía un paso EN
  /// SECRETO mientras la casa no recibía su orden — el «va raro»
  /// del VOLVER. Con absorbBack en false, el tour ni bloquea ni
  /// reacciona: el atrás es de la casa.
  final bool absorbBack;

  /// v14.43 · EL GESTO VIVO — la cura de los swipes que pidió el
  /// Director: «los swipes van lentos, tiene mucho delay». Antes el
  /// overlay COMÍA el drag y la casa ejecutaba después un swipe
  /// sintético ciego: el dedo se arrastraba muerto y la página
  /// llegaba tarde. Hoy el drag del Director viaja EN VIVO a la
  /// casa ('start' | 'move' | 'end' con su delta acumulado y la
  /// velocidad de la fling): la página SIGUE EL DEDO, cero delay,
  /// con la tarjeta del tour viva encima.
  final void Function(String fase, double dx, double dy, double vx,
      double vy)? onLiveDrag;

  /// v14.43 · EL PASO CAMBIÓ — la casa dueña reacciona al paso del
  /// tour (el velo de la frase se quita en SU paso y vuelve al
  /// salir: «haz lo mismo que en la de elegir mis cuatro apps»).
  final ValueChanged<int>? onStepChanged;

  const DdpTourOverlay({
    super.key,
    required this.onRevealApps,
    required this.onFinished,
    this.onPhotoLongPress,
    this.onPickApps,
    this.onNotificaciones,
    this.mostrarCtaNotificaciones = false,
    this.onClockTap,
    this.onPhotoTap,
    this.realPages,
    this.openRealPage,
    this.absorbBack = true,
    this.onLiveDrag,
    this.onStepChanged,
  });

  @override
  State<DdpTourOverlay> createState() => DdpTourOverlayState();
}

/// Geometría resuelta de un paso (coordenadas del overlay = pantalla).
@immutable
class _TourGeometry {
  /// Agujero del spotlight — BORDE EXTERIOR (en el círculo del fuego
  /// INCLUYE la pluma: rWin + feather). Degenerado (0×0) = sin agujero
  /// (flat). En los rects (sólidos) es el propio rect.
  final RRect hole;

  /// v2.9.33 — Ancho de la PLUMILLA (px): rampa LINEAL de transparente a
  /// scrim DENTRO del hueco (banda [rWin, rOut] del círculo del fuego —
  /// spec HTML: edgeSoft·0.8). 0 = sólido (rects «de antes»).
  /// ⚠️ HALLAZGO CLAVE: Skia IGNORA el shader cuando el paint usa
  /// BlendMode.clear (solo pinta la cobertura de la forma) → TODAS las
  /// versiones con clear+blur/clear+shader pintaron un BORDE DURO.
  /// La plumilla correcta se pinta como ANILLO con gradiente radial
  /// ENCIMA del hueco par-impar (el anillo es el ÚNICO scrim de la
  /// banda) — sin clear, sin blur, 2 draws baratos.
  final double feather;

  /// Opacidad del scrim.
  final double scrimOpacity;

  /// Rect final de la tarjeta (ya con clamps y anti-solape).
  final Rect cardRect;

  /// Límites del agujero inflados — para tests de tap/long-press y
  /// anti-solape de la tarjeta.
  final Rect holeBounds;

  /// Punta de la flecha (coords overlay). Null si el paso no lleva.
  final Offset? arrowTip;

  const _TourGeometry({
    required this.hole,
    required this.feather,
    required this.scrimOpacity,
    required this.cardRect,
    required this.holeBounds,
    this.arrowTip,
  });

  static _TourGeometry lerp(_TourGeometry a, _TourGeometry b, double t) {
    return _TourGeometry(
      hole: RRect.lerp(a.hole, b.hole, t)!,
      feather: lerpDouble(a.feather, b.feather, t)!,
      scrimOpacity: lerpDouble(a.scrimOpacity, b.scrimOpacity, t)!,
      cardRect: Rect.lerp(a.cardRect, b.cardRect, t)!,
      holeBounds: Rect.lerp(a.holeBounds, b.holeBounds, t)!,
      arrowTip:
          a.arrowTip == null && b.arrowTip == null
              ? null
              : Offset.lerp(a.arrowTip ?? b.arrowTip,
                  b.arrowTip ?? a.arrowTip, t),
    );
  }
}

class DdpTourOverlayState extends State<DdpTourOverlay>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  int _step = 0;

  // ── Tecleo acotado (solo reconstruye el Text que teclea) ──
  // v6.8.5: el TÍTULO también se teclea (44ms/char) y SOLO al terminar
  // arranca el cuerpo (34ms/char) — «quiero que los títulos de la
  // tarjeta se escriban también, y tras acabar ellos, se escribe el
  // resto de la tarjeta».
  final ValueNotifier<String> _typedTitle = ValueNotifier('');
  final ValueNotifier<String> _typedBody = ValueNotifier('');
  final ValueNotifier<bool> _typing = ValueNotifier(true);
  Timer? _typeTimer;

  /// v14.65 · EL VELADOR — el fusible que mata de raíz el bug
  /// histórico de la tarjeta 8/8 («el botón de siguiente no va»): si
  /// el tecleo se atasca por lo que sea (timer perdido, pausa rara del
  /// OEM, cambio de paso a mitad), pasado el tiempo máximo posible el
  /// texto se COMPLETA por la fuerza y el botón revive. Jamás un
  /// SIGUIENTE muerto eterno.
  Timer? _veladorTimer;

  /// v14.65 · ¿El CTA de notificaciones ya cumplió su promesa?
  bool _notifYaEncendidas = false;
  String _outTyped = '';
  String _outTypedTitle = '';
  double _reservedH = 48;
  double _outReservedH = 48;

  // v6.8.5 — el usuario tocó el reloj y abrimos la app de reloj REAL:
  // esperar su retorno (lifecycle resumed) para avanzar el paso.
  bool _awaitingClockReturn = false;

  // ── Geometría + morph entre pasos ──
  _TourGeometry? _from;
  _TourGeometry? _to;
  int? _prevStep;
  Size _cardSize = const Size(345, 160);
  final _cardKey = GlobalKey();

  // Morph del paso: agujero + scrim + tarjeta viajan suavemente.
  late final AnimationController _morph;

  // Entrada de la tarjeta (solo primer montaje): opacity + rise + scale.
  late final AnimationController _cardEntrance;

  // Flecha: dibujo progresivo (250ms delay + 900ms draw, como el proto).
  late final AnimationController _arrowCtrl;
  Timer? _arrowDelay;
  bool _arrowShown = false;

  // Dedo viajero: viaje 520ms + pausa 650ms + fade 200ms = 1370ms.
  late final AnimationController _fingerCtrl;
  Offset? _fingerStart;
  Offset? _fingerEnd;
  bool _stepActive = false; // false durante el morph

  // v6.7.0 (EL RETORNO · PÁGINAS REALES): la vista SIMULADA ha muerto —
  // los swipes del tour abren las páginas reales (cajón / liga /
  // búsqueda) y el paso avanza al VOLVER de ellas. Ya no hay
  // _simCtrl ni _SimView: menos 380ms de animación de mentira,
  // cero mockups «VISTA SIMULADA».

  bool _advancing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _morph = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _arrowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    _fingerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1370),
    );
    _cardEntrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _morph.addStatusListener(_onMorphStatus);
    // Diferido al post-frame: medir tarjeta real → resolver geometría →
    // abrir el spotlight con el morph (premium: el agujero SE ABRE).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveInitialGeometry();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _typeTimer?.cancel();
    _veladorTimer?.cancel();
    _arrowDelay?.cancel();
    _morph.dispose();
    _arrowCtrl.dispose();
    _fingerCtrl.dispose();
    _cardEntrance.dispose();
    _typedBody.dispose();
    _typedTitle.dispose();
    _typing.dispose();
    super.dispose();
  }

  /// v6.8.5 — volver de la APP DE RELOJ real: el onboarding continúa
  /// exactamente donde estaba («y nada más eso, vuelva al onboarding»).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingClockReturn) {
      _awaitingClockReturn = false;
      // Pequeña pausa para que el usuario re-lea la escena antes del
      // cambio de paso (la transición del morph ya es suave).
      // v14.40 · la misma ley del retorno: 220 ms sin hueco ciego.
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted) _next();
      });
    }
  }

  TourStep get _current => kTourSteps[_step];

  // ── Hooks de test (proyecciones golden) ──
  @visibleForTesting
  Rect? get debugCardRect => _to?.cardRect;
  @visibleForTesting
  Rect? get debugHoleRect => _to?.hole.outerRect;
  @visibleForTesting
  Offset? get debugArrowTip => _to?.arrowTip;
  @visibleForTesting
  Rect? get debugHoleBounds => _to?.holeBounds;

  bool get _isSwipeStep =>
      _current.gesture == TourGesture.swipeRight ||
      _current.gesture == TourGesture.swipeLeft ||
      _current.gesture == TourGesture.swipeUp;

  // ═════════════════════════════════════════════════════════════════
  // GEOMETRÍA
  // ═════════════════════════════════════════════════════════════════

  /// Centro de una zona real (coords del overlay) vía GlobalKey.
  Offset? _centerOf(GlobalKey key) {
    final rect = _rectOf(key);
    if (rect == null) return null;
    return rect.center;
  }

  /// v14.38 · EL RECT COMPLETO de una zona real (coords del overlay)
  /// vía GlobalKey — el spotlight que ABRAZA lo necesita entero.
  Rect? _rectOf(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    final overlayCtx = context.findRenderObject() as RenderBox?;
    if (overlayCtx == null) return null;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlayCtx);
    return pos & box.size;
  }

  /// La llave de una zona del paso.
  GlobalKey? _keyOf(TargetZone z) {
    switch (z) {
      case TargetZone.clock:
        return TourTargets.clock;
      case TargetZone.fire:
        return TourTargets.fire;
      case TargetZone.fireNumber:
        return TourTargets.fireNumber;
      case TargetZone.photo:
        return TourTargets.photo;
      case TargetZone.phrase:
        return TourTargets.phrase;
      case TargetZone.apps:
        return TourTargets.apps;
      case TargetZone.center:
        return null;
    }
  }

  /// Geometría «sin agujero» — scrim uniforme (pantalla oscura).
  _TourGeometry _degenerate(Size screen) {
    final c = Offset(screen.width / 2, screen.height / 2);
    final deg = Rect.fromCenter(center: c, width: 0, height: 0);
    return _TourGeometry(
      hole: RRect.fromRectAndRadius(deg, Radius.zero),
      feather: 0,
      scrimOpacity: 0.95,
      cardRect: Rect.fromCenter(
          center: Offset(screen.width / 2, screen.height - 160),
          width: screen.width - 48,
          height: _cardSize.height),
      holeBounds: Rect.zero,
    );
  }

  /// Resuelve la geometría de un paso: spotlight anclado al elemento
  /// real, tarjeta y flecha en las posiciones EXACTAS del Director.
  _TourGeometry _solveFor(TourStep step, Size screen, Size cardSize) {
    final sx = screen.width / kTourRefW;
    final sy = screen.height / kTourRefH;

    Offset? anchor;
    switch (step.target) {
      case TargetZone.clock:
        anchor = _centerOf(TourTargets.clock);
      case TargetZone.fire:
        anchor = _centerOf(TourTargets.fire);
      case TargetZone.fireNumber:
        // v6.8.7 — el NÚMERO del fuego (destino del +5). El tour no lo
        // usa como target de paso, pero el switch debe ser exhaustivo.
        anchor = _centerOf(TourTargets.fireNumber);
      case TargetZone.photo:
        anchor = _centerOf(TourTargets.photo);
      case TargetZone.phrase:
        // v6.8.7 — paso NUEVO de la frase debajo de la imagen.
        anchor = _centerOf(TourTargets.phrase);
      case TargetZone.apps:
        anchor = _centerOf(TourTargets.apps);
      case TargetZone.center:
        anchor = null;
    }

    // ── Spotlight ──
    RRect hole;
    double feather;
    Rect holeBounds;

    if (step.shape == SpotShape.circle && anchor != null) {
      // Círculo del FUEGO — PLUMILLA EXACTA del spec HTML (v2.9.33).
      // El prototipo pinta: mask-image: radial-gradient(circle,
      //   transparent 0 (r−2)px, black (r + edgeSoft·0.8)px)
      // → ventana PLENA hasta rWin, rampa LINEAL hasta rOut y plena
      // oscuridad después. Valores AUTÉNTICOS del spec final (r68
      // edgeSoft32): ventana 66px → pluma lineal hasta 93.6px. El hueco
      // par-impar es el círculo EXTERIOR (rOut) y el anillo con
      // gradiente pinta la banda [rWin, rOut] como ÚNICO scrim ahí
      // (BlendMode.clear ignora shaders — ver _ScrimPainter).
      final c = anchor + Offset(step.spotDx * sx, step.spotDy * sy);
      final r = step.spotW * sx;
      final rWin = math.max(1.0, r - 2 * sx); // ventana clara (HTML)
      feather = step.spotEdgeSoft * 0.8 * sx; // ancho de la rampa (HTML)
      hole = RRect.fromRectAndRadius(
        Rect.fromCircle(center: c, radius: rWin + feather),
        Radius.circular(rWin + feather),
      );
      holeBounds = Rect.fromCircle(center: c, radius: rWin + feather);
    } else if (step.shape == SpotShape.rect && anchor != null) {
      // v14.38 · EL SPOTLIGHT QUE ABRAZA — el agujero ES el elemento
      // real (su rect medido en vivo) + colchón: la foto con SU
      // ratio, el reloj SIN el día. Si el ancla no se mediera, cae
      // al tamaño fijo del editor (el respaldo de siempre).
      RRect? fitHole;
      Rect? fitBounds;
      if (step.spotFit) {
        final key = _keyOf(step.target);
        final real = key == null ? null : _rectOf(key);
        if (real != null && real.width > 4 && real.height > 4) {
          final pad = step.spotFitPad * sx;
          final rect = real.inflate(pad);
          fitHole = RRect.fromRectAndRadius(
            rect,
            Radius.circular(step.spotRadius * sx),
          );
          fitBounds = rect.inflate(4 * sx);
        }
      }
      if (fitHole != null && fitBounds != null) {
        hole = fitHole;
        feather = 0;
        holeBounds = fitBounds;
      } else {
        // Rect SÓLIDO — borde limpio como los spotlights «de antes».
        final c = anchor + Offset(step.spotDx * sx, step.spotDy * sy);
        final w = step.spotW * sx;
        final h = step.spotH * sy;
        hole = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: w, height: h),
          Radius.circular(step.spotRadius * sx),
        );
        feather = 0; // sólido: antialias del trazo par-impar
        holeBounds = hole.outerRect.inflate(4 * sx);
      }
    } else {
      // flat: sin agujero — scrim uniforme en toda la pantalla.
      final c = Offset(screen.width / 2, screen.height / 2);
      hole = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 0, height: 0),
        Radius.zero,
      );
      feather = 0;
      holeBounds = Rect.zero;
    }

    // ── Tarjeta: posición EXACTA del editor (ED.tourCardPos) ──
    final cardW = screen.width - 48; // left:24 right:24
    final cardH = cardSize.height;
    Offset cardCenter;
    if (step.cardPlacement == CardPlacement.screen) {
      cardCenter =
          Offset(step.cardFx * screen.width, step.cardFy * screen.height);
    } else {
      cardCenter =
          Offset(screen.width / 2, screen.height - 96 * sy - cardH / 2);
    }
    var cardLeft =
        (cardCenter.dx - cardW / 2).clamp(24.0, screen.width - 24 - cardW);
    var cardTop =
        (cardCenter.dy - cardH / 2).clamp(14.0, screen.height - cardH - 40);
    var cardRect = Rect.fromLTWH(cardLeft, cardTop, cardW, cardH);

    // Anti-solape de seguridad: si la tarjeta pisa el spotlight, se
    // desplaza verticalmente fuera del agujero (margen 12).
    if (holeBounds != Rect.zero && holeBounds.inflate(12).overlaps(cardRect)) {
      final spotCy = holeBounds.center.dy;
      if (cardRect.center.dy > spotCy) {
        cardTop = holeBounds.bottom + 12;
      } else {
        cardTop = holeBounds.top - 12 - cardH;
      }
      cardTop = cardTop.clamp(14.0, screen.height - cardH - 40);
      cardRect = Rect.fromLTWH(cardLeft, cardTop, cardW, cardH);
    }

    // ── Flecha: posición ABSOLUTA del editor (ED.spot.arrowX/arrowY) ──
    Offset? arrowTip;
    if (step.hasArrow && step.arrowFx >= 0) {
      arrowTip = Offset(step.arrowFx * screen.width, step.arrowFy * screen.height);
    }

    return _TourGeometry(
      hole: hole,
      feather: feather,
      scrimOpacity: step.scrimOpacity,
      cardRect: cardRect,
      holeBounds: holeBounds,
      arrowTip: arrowTip,
    );
  }

  /// Geometría interpolada actual (morph en curso o estado final).
  _TourGeometry? get _geometry {
    final from = _from;
    final to = _to ?? _from;
    if (from == null || to == null) return null;
    if (_morph.isCompleted) return to;
    final t = Curves.easeInOutCubic.transform(_morph.value);
    return _TourGeometry.lerp(from, to, t);
  }

  // ═════════════════════════════════════════════════════════════════
  // MECÁNICA DE PASOS
  // ═════════════════════════════════════════════════════════════════

  String _cleanBodyOf(TourStep step) =>
      step.body.replaceAll('{{', '').replaceAll('}}', '');

  void _resolveInitialGeometry() {
    final screen = MediaQuery.sizeOf(context);
    _from = _degenerate(screen);
    _to = _solveFor(_current, screen, _cardSize);
    _reservedH = _measureBodyHeight(_current, screen.width - 88);
    setState(() {});
    // El spotlight SE ABRE (morph desde pantalla oscura) + entrada de
    // la tarjeta + arranque del tecleo cuando la tarjeta ya es visible.
    _morph.forward(from: 0);
    _cardEntrance.forward(from: 0);
    _startTyping(const Duration(milliseconds: 480));
    if (_current.target == TargetZone.apps) widget.onRevealApps();
  }

  /// TextSpan del cuerpo COMPLETO de un paso — la MISMA estructura que
  /// pinta [_typedBodyRich] (la fire-word «{{...}}» en naranja con
  /// letterSpacing 5, MÁS ANCHA que el estilo base). v2.9.32: medir la
  /// altura con estos spans reales evita que la palabra resaltada
  /// desborde la altura reservada — el Director vio «los reglones
  /// finales de algunas tarjetas se cortan horizontalmente por la
  /// mitad, no salen enteras (no hay espacio, por poco)».
  TextSpan _fullBodySpan(TourStep step) {
    final template = step.body;
    final markerStart = template.indexOf('{{');
    if (markerStart < 0) {
      return TextSpan(text: _cleanBodyOf(step), style: _bodyStyle);
    }
    final markerEnd = template.indexOf('}}');
    final marker = template.substring(markerStart + 2, markerEnd);
    final before = template.substring(0, markerStart);
    final after = template.substring(markerEnd + 2);
    return TextSpan(style: _bodyStyle, children: [
      TextSpan(text: before),
      TextSpan(text: marker, style: _fireWordStyle),
      TextSpan(text: after),
    ]);
  }

  /// Altura reservada del cuerpo (anti layout-shift durante el tecleo).
  /// v2.9.32: mide con los spans REALES (fire-word incluida) + el
  /// textScaler del dispositivo (antes: texto plano a escala 1.0 → en
  /// móviles con fuente agrandada o con la fire-word, la última línea
  /// quedaba cortada por la mitad) + 3px de holgura.
  double _measureBodyHeight(TourStep step, double maxWidth) {
    final tp = TextPainter(
      text: _fullBodySpan(step),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    return math.max(48, tp.height + 3);
  }

  /// Teclea el TÍTULO del paso actual y, AL TERMINAR, el cuerpo
  /// (v6.8.5 — «primero los títulos, tras acabar ellos, el resto de
  /// la tarjeta»). Empieza cuando la tarjeta YA es visible.
  void _startTyping(Duration delay) {
    _typeTimer?.cancel();
    _typedTitle.value = '';
    _typedBody.value = '';
    _typing.value = true;
    final title = _current.title.toUpperCase();
    final body = _cleanBodyOf(_current);
    var ti = 0;
    var bi = 0;
    // v14.65 · EL VELADOR (orden del Director: «no debe existir una
    // condición de carrera entre la animación de escritura y el cambio
    // de pantalla»): el tecleo tiene un TECHO temporal — delay + todo
    // el texto a 34 ms + 240 ms de pausa inter-fase + 1,6 s de aire.
    // Si al vencer sigue «escribiendo», el texto se completa YA y el
    /// botón revive. La condición de carrera muere aquí.
    _veladorTimer?.cancel();
    _veladorTimer = Timer(
      delay +
          Duration(
              milliseconds:
                  34 * title.length + 240 + 34 * body.length + 1600),
      () {
        if (!mounted || !_typing.value) return;
        _typeTimer?.cancel();
        _typedTitle.value = title;
        _typedBody.value = body;
        _typing.value = false;
      },
    );
    _typeTimer = Timer(delay, () {
      // Fase 1 — título (34ms/char — v14.40: el tecleo más ágil,
      // «transiciones más fluidas» sin perder el sabor a máquina).
      _typeTimer = Timer.periodic(const Duration(milliseconds: 34), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        if (ti >= title.length) {
          t.cancel();
          // Fase 2 — cuerpo (34ms/char) tras una micro-pausa.
          // v6.8.1.1 (REVISIÓN DE ÉLITE): el timer inter-fase también
          // se rastrea — si el usuario cambia de paso en esta pausa de
          // 240 ms, el cuerpo del paso VIEJO arrancaba a teclear sobre
          // la tarjeta nueva (~80-310 ms de texto fantasma).
          _typeTimer = Timer(const Duration(milliseconds: 240), () {
            if (!mounted) return;
            _typeTimer = Timer.periodic(const Duration(milliseconds: 34),
                (t2) {
              if (bi >= body.length) {
                t2.cancel();
                if (mounted) _typing.value = false;
                return;
              }
              if (!mounted) {
                t2.cancel();
                return;
              }
              _typedBody.value = body.substring(0, ++bi);
            });
          });
          return;
        }
        _typedTitle.value = title.substring(0, ++ti);
      });
    });
  }

  void _onMorphStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() {
      _prevStep = null; // colapsa a una sola tarjeta
      _stepActive = true;
    });
    if (_current.hasArrow && _to?.arrowTip != null) {
      _arrowDelay?.cancel();
      _arrowDelay = Timer(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        setState(() => _arrowShown = true);
        _arrowCtrl
          ..reset()
          ..forward();
      });
    }
    if (_isSwipeStep) {
      _fingerCtrl.repeat();
    }
  }

  void _goTo(int index, {bool alVuelo = false}) {
    if (_advancing) return;
    if (index < 0 || index >= kTourSteps.length) return;
    _advancing = true;
    _typeTimer?.cancel();
    _arrowDelay?.cancel();
    // Snapshot para la tarjeta SALIENTE (muestra el texto tal cual estaba).
    _outTyped = _typedBody.value;
    _outTypedTitle = _typedTitle.value;
    final screen = MediaQuery.sizeOf(context);
    final from = _to ?? _solveFor(_current, screen, _cardSize);
    _outReservedH = _reservedH;
    setState(() {
      _prevStep = _step;
      _step = index;
      _from = from;
      _to = null;
      _arrowShown = false;
      _stepActive = false;
    });
    _morph.stop();
    _morph.value = 0;
    _arrowCtrl.stop();
    _fingerCtrl.stop();
    _computeFingerPath();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Medir la tarjeta NUEVA (montada con opacity 0 en el crossfade).
      final box = _cardKey.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.attached && box.size.width > 0) {
        _cardSize = box.size;
      }
      final scr = MediaQuery.sizeOf(context);
      _reservedH = _measureBodyHeight(kTourSteps[_step], scr.width - 88);
      setState(() {
        _to = _solveFor(kTourSteps[_step], scr, _cardSize);
      });
      // Morph suave: agujero viaja, tarjeta hace crossfade en su sitio.
      // v14.41 · AL VUELO: cuando la tarjeta VUELVE de una página
      // real, NO vuelve a nacer — ya estaba: morfo instantáneo (el
      // agujero ya en su sitio, la tarjeta ya visible) y el tecleo
      // ágil. El pop de «primero la home, luego la tarjeta» muere.
      if (alVuelo) {
        _morph.value = 1;
        _startTyping(const Duration(milliseconds: 110));
      } else {
        _morph.forward(from: 0);
        // El tecleo arranca cuando la tarjeta entrante ya es visible.
        _startTyping(const Duration(milliseconds: 320));
      }
      if (kTourSteps[_step].target == TargetZone.apps) {
        widget.onRevealApps();
      }
      // v14.43 · EL PASO CAMBIÓ — la casa dueña reacciona (el velo
      // de la frase se quita en SU paso y vuelve al salir).
      widget.onStepChanged?.call(_step);
    });
    Timer(const Duration(milliseconds: 380), () {
      if (mounted) _advancing = false;
    });
  }

  void _next({bool alVuelo = false}) {
    if (_step >= kTourSteps.length - 1) {
      widget.onFinished();
      return;
    }
    _goTo(_step + 1, alVuelo: alVuelo);
  }

  /// v14.65 · SIGUIENTE, CON LA LEY VIEJA DE NUEVO (orden del
  /// Director: «recuperar el comportamiento anterior del onboarding —
  /// no se pueda avanzar antes de que termine de escribirse el texto
  /// de una tarjeta»). Mientras la máquina de escribir vive, el botón
  /// está deshabilitado (media luz); al terminar la escritura
  /// COMPLETA, revive y avanza al primer toque.
  ///
  /// EL BUG 8/8 NO PUEDE VOLVER: aquella vez el botón nacía muerto y
  /// el tecleo se atascaba para siempre. Hoy el VELADOR de
  /// _startTyping completa el texto por la fuerza si algo se atasca —
  /// el botón muerto eterno es imposible por construcción.
  void _siguiente() {
    if (_typing.value) return; // el texto aún se escribe: no se salta
    _next();
  }

  void _prev() {
    if (_step > 0) _goTo(_step - 1);
  }

  void _skip() => widget.onFinished();

  /// v14.65 · La promesa del CTA de la tarjeta 9: pedir el permiso de
  /// notificaciones y, si llega (o ya vivía), sellar el botón con su
  /// verdad. Idempotente: repetir el toque no repite el diálogo.
  Future<void> _tocarCtaNotificaciones() async {
    final cb = widget.onNotificaciones;
    if (cb == null) return;
    final ok = await cb();
    if (!mounted || !ok) return;
    setState(() => _notifYaEncendidas = true);
  }

  /// Salta directo a un paso sin animación (tests).
  @visibleForTesting
  void debugGoTo(int index) {
    _typeTimer?.cancel();
    _arrowDelay?.cancel();
    final screen = MediaQuery.sizeOf(context);
    setState(() {
      _step = index.clamp(0, kTourSteps.length - 1);
      _prevStep = null;
      _to = _solveFor(kTourSteps[_step], screen, _cardSize);
      _from = _to;
      _arrowShown = false;
      _stepActive = true;
    });
    _morph.value = 1;
    _typedTitle.value = kTourSteps[_step].title.toUpperCase();
    _typedBody.value = _cleanBodyOf(kTourSteps[_step]);
    _typing.value = false;
    _computeFingerPath();
    _arrowCtrl.value = 1;
  }

  void _computeFingerPath() {
    final size = MediaQuery.sizeOf(context);
    final sx = size.width / kTourRefW;
    final sy = size.height / kTourRefH;
    final step = _current;
    if (step.fingerStartDx < 0) {
      _fingerStart = null;
      _fingerEnd = null;
      return;
    }
    _fingerStart = Offset(step.fingerStartDx * sx, step.fingerStartDy * sy);
    _fingerEnd = Offset(step.fingerEndDx * sx, step.fingerEndDy * sy);
  }

  // ═════════════════════════════════════════════════════════════════
  // GESTOS DEL TOUR
  // ═════════════════════════════════════════════════════════════════

  /// v14.43 · EL GESTO VIVO — el acumulado del drag (px lógicos,
  /// 1:1 con la casa) y su reenvío al host. Sólo vive en los pasos
  /// de swipe: el resto del tour conserva su ley.
  double _liveDx = 0, _liveDy = 0;

  void _liveDragStart() {
    _liveDx = 0;
    _liveDy = 0;
    if (!_isSwipeStep || _advancing) return;
    widget.onLiveDrag?.call('start', 0, 0, 0, 0);
  }

  void _liveDragMove(double dx, double dy) {
    if (!_isSwipeStep || _advancing) return;
    _liveDx += dx;
    _liveDy += dy;
    widget.onLiveDrag?.call('move', _liveDx, _liveDy, 0, 0);
  }

  void _liveDragEnd(double vx, double vy) {
    if (!_isSwipeStep) return;
    widget.onLiveDrag?.call('end', _liveDx, _liveDy, vx, vy);
    _liveDx = 0;
    _liveDy = 0;
  }

  void _onHorizontalSwipe(double vx) {
    if (_advancing) return;
    final g = _current.gesture;
    if (_isSwipeStep) {
      if (g == TourGesture.swipeRight && vx > 40) {
        _openRealPageAndAdvance('drawer');
      } else if (g == TourGesture.swipeLeft && vx < -40) {
        _openRealPageAndAdvance('leaderboard');
      } else if ((g == TourGesture.swipeRight && vx < -40) ||
          (g == TourGesture.swipeLeft && vx > 40)) {
        // v6.8.1 (EL DESCONGELO · pedido del Director): el swipe
        // CONTRARIO vuelve al paso anterior — «haciendo el swipe
        // contrario se pueda volver». El tour ya no es una sola vía.
        _prev();
      }
    } else if (vx < -40) {
      // v6.8.1: en pasos sin gesto propio, el swipe hacia atrás
      // también vuelve — la izquierda es la dirección del regreso.
      _prev();
    }
  }

  void _onVerticalSwipe(double vy) {
    if (_advancing) return;
    if (_current.gesture == TourGesture.swipeUp && vy < -200) {
      _openRealPageAndAdvance('search');
    } else if (_current.gesture == TourGesture.swipeUp && vy > 200) {
      // v6.8.1 (EL DESCONGELO): el swipe de bajada es el contrario del
      // de subida — también devuelve al paso anterior.
      _prev();
    }
  }

  /// Tap: en el paso del reloj abre la APP DE RELOJ REAL (y solo al
  /// VOLVER de ella avanza el tour). Equivalente al tap sobre el
  /// reloj real del prototipo — pero de verdad, como pidió el Director.
  void _onTap(Offset localPosition) {
    if (_advancing) return;
    if (_current.gesture == TourGesture.tapClock) {
      final b = _to?.holeBounds;
      if (b == null || b.inflate(8).contains(localPosition)) {
        _openClockAndAdvance();
      }
      return;
    }
    // v14.56 · LA FOTO AL TOQUE — el selector de imágenes del
    // sistema en el paso de la imagen motivadora (orden del
    // Director). Al volver, EL MISMO PASO: el tour no avanza.
    if (_current.target == TargetZone.photo) {
      final b = _to?.holeBounds;
      if (b == null || b.inflate(8).contains(localPosition)) {
        ddpHaptic(HapticFeedback.selectionClick());
        widget.onPhotoTap?.call();
      }
    }
  }

  /// Abre la app de reloj real y espera el retorno. Si no se puede
  /// abrir (raro) — o el canal no responde (entornos de test) — avanza
  /// directamente tras un timeout corto: el tour NUNCA se atasca.
  Future<void> _openClockAndAdvance() async {
    if (_awaitingClockReturn || _advancing) return;
    final open = widget.onClockTap;
    if (open == null) {
      _next();
      return;
    }
    var opened = false;
    try {
      // En móvil real responde en milisegundos. El timeout desata el
      // avance si el canal muda (p. ej. sin plugin en tests).
      opened = await open().timeout(
        const Duration(milliseconds: 700),
        onTimeout: () => false,
      );
    } catch (_) {}
    if (!mounted) return;
    if (opened) {
      // La app del reloj está en primer plano: al volver (resumed),
      // didChangeAppLifecycleState avanza el paso.
      _awaitingClockReturn = true;
    } else {
      _next();
    }
  }

  /// Long-press: en el paso de la foto, el MISMO selector de
  /// Android que el toque (orden del Director v14.58 · P12: «el
  /// usuario debe poder tocar la imagen o mantenerla pulsada para
  /// seleccionar o cambiar su fotografía… el Tour no avanza a la
  /// siguiente tarjeta»). La tarjeta NO avanza: al volver (con foto
  /// o con cancelación) sigue EXACTAMENTE donde estaba.
  /// v14.57 y antes: el long-press abría el editor web BAJO el
  /// tour (las dos interfaces mezcladas) Y avanzaba la tarjeta a
  /// los 250 ms — el doble fallo denunciado. Hoy: selector del
  /// sistema, cero avance, cero mezcla.
  void _onLongPress(Offset localPosition) {
    if (_advancing) return;
    if (_current.target == TargetZone.photo) {
      final b = _to?.holeBounds;
      if (b == null || b.inflate(8).contains(localPosition)) {
        ddpHaptic(HapticFeedback.selectionClick());
        widget.onPhotoTap?.call();
      }
    } else if (_current.target == TargetZone.apps) {
      widget.onRevealApps();
    }
  }

  /// v6.7.0 (EL RETORNO · PÁGINAS REALES): abre la página REAL que
  /// enseña el paso (cajón / liga / búsqueda) y avanza al siguiente
  /// cuando el usuario VUELVE de ella. «Quiero que en el onboarding
  /// los swipes muestren las páginas reales, no simulaciones.» — el
  /// swipe enseña la app de verdad (aprendizaje por uso, no por
  /// maqueta) y el tour espera su regreso como hace con el reloj.
  void _openRealPageAndAdvance(String key) {
    // v14.31 · LA CASA WEB: el host de la casa abre la página REAL
    // (el swipe real sobre la .85) y su futuro vive hasta el VOLVER
    // a la home — la misma espera del VOLVER de una ruta real.
    final abrirEnCasa = widget.openRealPage;
    if (abrirEnCasa != null) {
      if (_advancing) return;
      _advancing = true;
      ddpHaptic(HapticFeedback.selectionClick());
      abrirEnCasa(key).whenComplete(() {
        if (!mounted) return;
        // v14.44 · EL REGRESO ES UNA PÁGINA MÁS — orden nueva del
        // Director: «al volver, que se pase a la siguiente tarjeta de
        // forma suave y animada, como se pasan las tarjetas entre sí,
        // no que ya esté de antemano». Un aire corto (120 ms: la casa
        // asienta su regreso) y el morfo DE SIEMPRE corre VISIBLE:
        // el spotlight VIAJA al paso nuevo con su crossfade y su
        // rise — la tarjeta nunca «ya está»: llega.
        Future.delayed(const Duration(milliseconds: 120), () {
          if (!mounted) return;
          _advancing = false;
          _next();
        });
      });
      return;
    }
    final builders = widget.realPages;
    final builder = builders?[key];
    if (builder == null) {
      // Sin página inyectada (tests): avanzar sin teatro.
      _next();
      return;
    }
    _advancing = true;
    ddpHaptic(HapticFeedback.selectionClick());
    Navigator.of(context).push(FadeRoute(builder: builder)).then((_) {
      if (!mounted) return;
      // La página volvió: el candado se abre y el tour continúa con
      // SU transición de siempre (v14.44: el regreso es una página
      // más — morfo animado, no «ya estaba»). El candado se abre
      // ANTES de avanzar (la lección del congelado de la v6.8.1).
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        _advancing = false;
        _next();
      });
    });
  }

  // ═════════════════════════════════════════════════════════════════
  // BUILD
  // ═════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // v6.8.1 (EL DESCONGELO · pedido del Director): «con el botón de
      // ir atrás del móvil se pueda volver» — mientras el tour vive, el
      // ATRÁS del sistema NO saca la app del frente: retrocede un paso
      // del tour. En el paso 0 se absorbe (no hay adónde volver y la
      // casa no se abandona a mitad del bautismo).
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          // v14.38 · EL ATRÁS DE QUIEN LO MERECE: con una página real
          // de la casa abierta, el tour ni bloquea ni retrocede — el
          // atrás es de la casa (su página lo usa para volver home).
          if (!widget.absorbBack) return;
          if (!_advancing && _step > 0) _prev();
        },
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => _onTap(d.localPosition),
        onLongPressStart: (d) => _onLongPress(d.localPosition),
        // v14.44 · LA ARENA LIMPIA + EL GESTO VIVO — en los pasos de
        // SWIPE (5·6·7), el drag del Director viaja EN VIVO a la casa
        // (su dedo manda, cero delay) con la tarjeta viva encima. En
        // los pasos SIN swipe (1·2·3·4·8) el overlay NO presenta
        // reconocedores de arrastre: el toque del Director (SIGUIENTE,
        // el reloj, el CTA, la foto) JAMÁS puede ser robado por un
        // drag accidental — el botón de la 8/8 responde SIEMPRE.
        onHorizontalDragStart:
            _isSwipeStep ? (d) => _liveDragStart() : null,
        onHorizontalDragUpdate:
            _isSwipeStep ? (d) => _liveDragMove(d.delta.dx, d.delta.dy) : null,
        onHorizontalDragEnd: _isSwipeStep
            ? (d) {
                _liveDragEnd(d.velocity.pixelsPerSecond.dx,
                    d.velocity.pixelsPerSecond.dy);
                _onHorizontalSwipe(d.primaryVelocity ?? 0);
              }
            : null,
        onVerticalDragStart: _current.gesture == TourGesture.swipeUp
            ? (d) => _liveDragStart()
            : null,
        onVerticalDragUpdate: _current.gesture == TourGesture.swipeUp
            ? (d) => _liveDragMove(d.delta.dx, d.delta.dy)
            : null,
        onVerticalDragEnd: _current.gesture == TourGesture.swipeUp
            ? (d) {
                _liveDragEnd(d.velocity.pixelsPerSecond.dx,
                    d.velocity.pixelsPerSecond.dy);
                _onVerticalSwipe(d.primaryVelocity ?? 0);
              }
            : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ── SCRIM (capa propia: solo se repinta durante el morph) ──
            // El painter interpola from→to en cada tick del morph.
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ScrimPainter(
                    from: _from,
                    to: _to ?? _from,
                    morph: _morph,
                  ),
                ),
              ),
            ),
            // v6.8.5 — SIN «kicker · n/7» arriba-izquierda: ya sale en la
            // tarjeta y el Director pidió quitarlo («puesto que ya sale
            // en la tarjeta»).
            // SALTAR — discreto y SIN borde/fondo (lo pidió el
            // Director: «prefiero que no se lo salten»). v6.8.10:
            // INVESTIGACIÓN NEUROCIENTÍFICA: mantener la opción
            // respeta la AUTONOMÍA (Deci & Ryan SDT) — los onboarding
            // forzados generan resentimiento y abandono. Pero hacerlo
            // POCO INVITADOR (sin fondo, sin borde, color tenue)
            // aprovecha la PÉRDIDA AVERSIVA (Kahneman): el usuario que
            // ya aceptó sus 3 avisos (Pacto) tiene compromiso previo
            // (Cialdini) y la costura visual no le invita a saltarse
            // el bautismo. La BRECHA DE CURIOSIDAD (Loewenstein) hace
            // el resto: saltar deja la transformación sin cerrar.
            // v6.8.10: asegurado que _skip SÍ funciona (onFinished →
            // DdpEnemyScreen). Lo que el Director vio en el APK
            // anterior era el bug del typewriter, no del botón.
            Positioned(
              right: 16,
              bottom: 30,
              child: TextButton(
                onPressed: _skip,
                style: TextButton.styleFrom(
                  // Sin fondo ni borde — solo texto tenue.
                  // v6.7.0 (EL RETORNO): el SALTAR discreto de siempre
                  // (LA BRASA lo agrandó y el tour perdió su aire).
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                ),
                child: Text(
                  'saltar',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 2.5,
                    // Color muy tenue (gris profundo) — no invita.
                    color: FColors.mist(0.4),
                  ),
                ),
              ),
            ),
            // ── Flecha — bajo la tarjeta: nace de su centro y emerge
            //    por detrás (tour-curve z41 < tour-card z42).
            if (_arrowShown && _to?.arrowTip != null)
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ArrowPainter(
                      progress: _arrowCtrl,
                      cardRect: _to!.cardRect,
                      tip: _to!.arrowTip!,
                      arcSide: _current.arcSide,
                      arrowSize: _current.arrowSize,
                      stepIndex: _step,
                    ),
                  ),
                ),
              ),
            // ── Dedo viajero (pasos de swipe) — ciclo premium ──
            // (AnimatedBuilder es un proxy: el Positioned que devuelve
            // el builder cuelga DIRECTO del Stack ✓)
            if (_stepActive && _isSwipeStep && _fingerStart != null)
              AnimatedBuilder(
                animation: _fingerCtrl,
                builder: (context, _) {
                  final v = _fingerCtrl.value; // 0..1 en 1370ms
                  double opacity;
                  double e;
                  if (v < 0.38) {
                    final tv = v / 0.38;
                    e = 1 - math.pow(1 - tv, 3).toDouble();
                    opacity = tv < 0.12 ? tv / 0.12 : 1.0;
                  } else {
                    e = 1.0;
                    if (v > 0.855) {
                      opacity = 1.0 - ((v - 0.855) / 0.145);
                    } else {
                      opacity = 1.0;
                    }
                  }
                  final pos = Offset.lerp(_fingerStart!, _fingerEnd!, e)!;
                  return Positioned(
                    left: pos.dx - 30,
                    top: pos.dy - 30,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: const _TravelingFinger(),
                    ),
                  );
                },
              ),
            // ── Etiqueta DESLICE — v6.8.5: CENTRADA horizontalmente
            //    («quiero que deslice se mantenga en su posición en el
            //    eje vertical, pero que esté centrado en el horizontal»)
            //    con el top EXACTO del editor (ED.swipeLabelPos).
            //    (AnimatedBuilder es un proxy: el Positioned que devuelve
            //    el builder cuelga DIRECTO del Stack ✓)
            if (_stepActive &&
                _isSwipeStep &&
                _current.labelDy != null)
              AnimatedBuilder(
                animation: _fingerCtrl,
                builder: (context, _) {
                  // Fade-in .6s tras .4s de delay (tour-arrow-fade).
                  final ms = _fingerCtrl.value * 1370;
                  final op = ((ms - 400) / 600).clamp(0.0, 1.0);
                  final size = MediaQuery.sizeOf(context);
                  return Positioned(
                    left: (size.width - 100) / 2, // centrado horizontal
                    top: _current.labelDy! / kTourRefH * size.height,
                    child: Opacity(
                      opacity: op,
                      child: _desliceLabel(),
                    ),
                  );
                },
              ),
            // ── v6.7.0: la vista simulada ha muerto — el swipe abre
            //    la página REAL encima (ver _openRealPageAndAdvance) ──
            // ── Tarjeta del paso — crossfade + posición interpolada ──
            _buildCardLayer(),
          ],
        ),
        ), // v6.8.1: cierre del GestureDetector (ahora dentro del PopScope)
      ), // v6.8.1: cierre del PopScope (el ATRÁS del sistema retrocede)
    );
  }

  /// Capa de la tarjeta: durante el morph hay DOS tarjetas (saliente
  /// desvaneciéndose + entrante apareciendo) montadas sobre el rect
  /// interpolado. En reposo, una sola. La tarjeta NUEVA se monta con
  /// opacity 0 desde el primer frame → medible antes del morph.
  Widget _buildCardLayer() {
    if (_to == null && _prevStep == null) {
      // Medición inicial (invis ble en la posición por defecto).
      return Positioned(
        left: 24,
        right: 24,
        bottom: 96,
        child: Opacity(
          opacity: 0,
          child: _tourCard(_step, typedOverride: '', interactive: false),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _morph,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_morph.value);
        final geom = _geometry ?? _from;
        if (geom == null) return const SizedBox.shrink();
        final rect = geom.cardRect;
        final outOp = (1 - (t / 0.42)).clamp(0.0, 1.0);
        final inOp = ((t - 0.42) / 0.58).clamp(0.0, 1.0);
        final rise = (1 - inOp) * 14;
        return IgnorePointer(
          ignoring: _advancing,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Tarjeta SALIENTE (contenido del paso anterior).
              if (_prevStep != null)
                Positioned(
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  child: Opacity(
                    opacity: outOp,
                    child: _tourCard(_prevStep!,
                        typedOverride: _outTyped,
                        titleOverride: _outTypedTitle,
                        interactive: false),
                  ),
                ),
              // Tarjeta ENTRANTE (paso actual) — siempre montada durante
              // el cambio → medible → aparece con crossfade + rise.
              if (_prevStep != null)
                Positioned(
                  left: rect.left,
                  top: rect.top,
                  width: rect.width,
                  child: Opacity(
                    opacity: inOp,
                    child: Transform.translate(
                      offset: Offset(0, rise),
                      child: _tourCard(_step),
                    ),
                  ),
                ),
              // Estado estable (una sola tarjeta) con la entrada premium
              // del primer montaje (opacity + translateY + scale).
              if (_prevStep == null)
                AnimatedBuilder(
                  animation: _cardEntrance,
                  builder: (context, child) {
                    final e = 1 -
                        math.pow(1 - _cardEntrance.value, 3).toDouble();
                    return Positioned(
                      left: rect.left,
                      top: rect.top,
                      width: rect.width,
                      child: Opacity(
                        opacity: _cardEntrance.value,
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - e)),
                          child: Transform.scale(
                            scale: 0.98 + 0.02 * e,
                            child: child,
                          ),
                        ),
                      ),
                    );
                  },
                  child: _tourCard(_step),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _desliceLabel() {
    String label;
    switch (_current.gesture) {
      case TourGesture.swipeRight:
        label = 'DESLICE →';
      case TourGesture.swipeLeft:
        label = 'DESLICE ←';
      case TourGesture.swipeUp:
        label = 'DESLICE ↑';
      default:
        label = 'DESLICE';
    }
    return Container(
      width: 100,
      alignment: Alignment.center,
      child: Text(
        label,
        style:       TextStyle(
          fontFamily: 'Sora',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 3,
          color: DdpColors.fireBright,
          shadows: [Shadow(color: FColors.flameAt(0.35), blurRadius: 12)],
        ),
      ),
    );
  }

  static final _bodyStyle = TextStyle(
    fontFamily: 'Sora',
    fontSize: 13.5,
    fontWeight: FontWeight.w300,
    height: 1.55,
    letterSpacing: 0.1,
    color: DdpColors.muted,
  );

  /// Estilo de la fire-word («{{TU FUEGO}}» → Bricolage naranja con
  /// glow, como el .fire-word del prototipo). v2.9.32: compartido por
  /// el pintado (_typedBodyRich) y la MEDICIÓN de altura reservada
  /// (_fullBodySpan) — letterSpacing 5 la hace ~40px más ancha que el
  /// estilo base; si la medición no la contempla, la última línea de
  /// la tarjeta se corta por la mitad.
  static final _fireWordStyle = TextStyle(
    fontFamily: 'Sora',
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 5,
    color: DdpColors.fireBright,
    shadows: [
      Shadow(color: FColors.flameSoft, blurRadius: 16),
      Shadow(color: FColors.flameAt(0.15), blurRadius: 28),
    ],
  );

  static final _titleStyle = TextStyle(
    fontFamily: 'Sora',
    fontSize: 26,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.5,
    height: 1.05,
    color: DdpColors.fg,
    shadows: [
      Shadow(color: FColors.flameAt(0.18), blurRadius: 16),
    ],
  );

  /// Título TECLEADO (v6.8.5) — altura reservada con el título
  /// completo invisible (anti layout-shift, como DdpTypewriter).
  Widget _typedTitleWidget(TourStep step, String typed) {
    final full = step.title.toUpperCase();
    return Stack(
      children: [
        Opacity(opacity: 0, child: Text(full, style: _titleStyle)),
        Positioned.fill(
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(typed, style: _titleStyle),
          ),
        ),
      ],
    );
  }

  /// Cuerpo tecleado con fire-word («{{TU FUEGO}}» → Bricolage naranja
  /// con glow, como el .fire-word del prototipo).
  ///
  /// Escucha a _typedBody (ValueNotifier) → cada carácter SOLO
  /// reconstruye este Text, no el overlay entero (fluidéz).
  Widget _typedBodyRich(TourStep step, String typed) {
    final template = step.body;
    final markerStart = template.indexOf('{{');
    if (markerStart < 0) {
      return Text(typed, style: _bodyStyle);
    }
    final markerEnd = template.indexOf('}}');
    final marker = template.substring(markerStart + 2, markerEnd);
    final before = template.substring(0, markerStart);
    final after = template.substring(markerEnd + 2);
    final spans = <InlineSpan>[];
    if (typed.length <= before.length) {
      spans.add(TextSpan(text: typed));
    } else {
      spans.add(TextSpan(text: before));
      final rest = typed.substring(before.length);
      if (rest.length <= marker.length) {
        spans.add(TextSpan(text: rest));
      } else {
        spans.add(TextSpan(text: marker, style: _fireWordStyle));
        spans
            .add(TextSpan(text: after.substring(0, rest.length - marker.length)));
      }
    }
    return Text.rich(TextSpan(style: _bodyStyle, children: spans));
  }

  /// Tarjeta del tour — .tour-card del prototipo, EXACTA (fuente
  /// aplicada: SORA): fondo rgba(22,22,22,.96)→rgba(11,11,11,.98),
  /// borde #1F1F1F .5, radius 6, tc-num mono muted + n/7 naranja,
  /// tc-title Sora 26 w300 BLANCO uppercase TECLEADO (v6.8.5: primero
  /// el título, luego el cuerpo), tc-body Sora 13.5 MUTED min-height
  /// 48, ATRÁS chip con borde, dots 5→14, SIGUIENTE naranja sólido
  /// con reacción premium al toque.
  Widget _tourCard(int stepIndex,
      {String? typedOverride, String? titleOverride, bool interactive = true}) {
    final step = kTourSteps[stepIndex];
    final isCurrent = stepIndex == _step;
    final reservedH = isCurrent ? _reservedH : _outReservedH;
    return Container(
      key: isCurrent ? _cardKey : null,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF5161616), Color(0xFA0B0B0B)],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DdpColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: FColors.scrim(0.6),
            blurRadius: 40,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: FColors.flameAt(0.15),
            blurRadius: 60,
            spreadRadius: -20,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // tc-num — JetBrains Mono 10 muted · n/7 en fireBright.
          Text.rich(
            TextSpan(
              style:       TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 10,
                fontWeight: FontWeight.w500,
                letterSpacing: 3,
                color: DdpColors.muted,
              ),
              children: [
                TextSpan(text: '${step.kicker.toUpperCase()} · '),
                TextSpan(
                  text: '${stepIndex + 1}/${kTourSteps.length}',
                  style:       TextStyle(color: DdpColors.fireBright),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // tc-title — Sora 26 w300 blanco uppercase, TECLEADO (v6.8.5:
          // «quiero que los títulos de la tarjeta se escriban también,
          // y tras acabar ellos, se escribe el resto de la tarjeta»).
          SizedBox(
            width: double.infinity,
            child: isCurrent && typedOverride == null
                ? ValueListenableBuilder<String>(
                    valueListenable: _typedTitle,
                    builder: (context, typed, _) =>
                        _typedTitleWidget(step, typed),
                  )
                : _typedTitleWidget(
                    step, titleOverride ?? step.title.toUpperCase()),
          ),
          const SizedBox(height: 10),
          // tc-body — Sora 13.5 muted, altura reservada (min 48).
          SizedBox(
            width: double.infinity,
            height: reservedH,
            child: isCurrent && typedOverride == null
                ? ValueListenableBuilder<String>(
                    valueListenable: _typedBody,
                    builder: (context, typed, _) =>
                        _typedBodyRich(step, typed),
                  )
                : _typedBodyRich(step, typedOverride ?? ''),
          ),
          const SizedBox(height: 18),
          // tc-cta (paso 3 y tarjeta 9): a ancho completo, revelado
          // tras el tecleo. v14.65 · el CTA de notificaciones sólo
          // vive donde hay algo que pedir (Android 13+ sin conceder).
          if (step.cta.isNotEmpty &&
              (step.cta != kCtaNotificaciones ||
                  widget.mostrarCtaNotificaciones))
            ValueListenableBuilder<bool>(
              valueListenable: _typing,
              builder: (context, typing, _) {
                final show = !typing || !isCurrent;
                return AnimatedOpacity(
                  duration: const Duration(milliseconds: 550),
                  opacity: show ? 1 : 0,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 550),
                    offset: show ? Offset.zero : const Offset(0, 0.15),
                    child: _Pressable(
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          // CTA REAL: abre el editor de apps favoritas
                          // (no avanza el paso). v14.65 · la tarjeta 9
                          // tiene SU propio CTA: encender las
                          // notificaciones de verdad (Android 13+).
                          onPressed: interactive
                              ? (step.cta == kCtaNotificaciones
                                  ? _tocarCtaNotificaciones
                                  : (widget.onPickApps != null
                                      ? widget.onPickApps
                                      : _next))
                              : null,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: FColors.emberAt(0.35),
                              width: 0.5,
                            ),
                            backgroundColor: FColors.flameAt(0.07),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(2),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          child: Text(
                            (step.cta == kCtaNotificaciones &&
                                    _notifYaEncendidas)
                                ? 'NOTIFICACIONES ENCENDIDAS'
                                : '${step.cta} →',
                            style:       TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 2,
                              color: DdpColors.fireBright,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          if (step.cta.isNotEmpty) const SizedBox(height: 8),
          // tc-actions — ATRÁS chip · dots · SIGUIENTE sólido.
          ValueListenableBuilder<bool>(
            valueListenable: _typing,
            builder: (context, typing, _) {
              // v14.44 · NADIE NACE MUERTO — el tecleo ya no apaga los
              // botones: ATRÁS y SIGUIENTE viven SIEMPRE (el toque
              // durante el tecreo lo completa y avanza).
              return Row(
                children: [
                  if (stepIndex > 0)
                    _Pressable(
                      child: TextButton(
                        onPressed: interactive ? _prev : null,
                        style: TextButton.styleFrom(
                          // v6.7.0 (EL RETORNO): el ATRÁS chip de
                          // siempre — discreto, pequeño, con su borde.
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(2),
                            side:       BorderSide(
                                color: DdpColors.border, width: 0.5),
                          ),
                        ),
                        child:       Text(
                          '← ATRÁS',
                          style: TextStyle(
                            fontFamily: 'JetBrainsMono',
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 2.5,
                            color: DdpColors.muted,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 64),
                  const SizedBox(width: 4),
                  // Dots naranjas (los completados se estiran = líneas).
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(kTourSteps.length, (i) {
                          final done = i <= stepIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 350),
                            margin:
                                const EdgeInsets.symmetric(horizontal: 1.5),
                            width: done ? 14 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: done
                                  ? DdpColors.fireBright
                                  : DdpColors.border,
                              borderRadius: BorderRadius.circular(2),
                              boxShadow: done
                                  ? [
                                      BoxShadow(
                                        color: FColors.emberAt(0.45),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // SIGUIENTE — sólido naranja, texto oscuro (tc-btn.next)
                  // con REACCIÓN PREMIUM al pulsar (v6.8.5: escala 0.95 +
                  // háptica + glow avivado). v14.65 · LA LEY VIEJA: nace
                  // muerto mientras el texto se escribe y revive al
                  // terminar — jamás se salta una tarjeta a medias.
                  _Pressable(
                    glow: true,
                    child: TextButton(
                      // v14.65 · §2 — el gating de la escritura: el
                      // botón sólo respira con el texto COMPLETO.
                      onPressed:
                          (interactive && !typing) ? _siguiente : null,
                        style: TextButton.styleFrom(
                          backgroundColor: DdpColors.fireBright,
                          foregroundColor: DdpColors.bg,
                          // v14.65 · la media luz del deshabilitado —
                          // la señal visual de «aún no»: mismo tono,
                          // 38 % de alma.
                          disabledForegroundColor:
                              DdpColors.bg.withValues(alpha: 0.38),
                          // v6.7.0 (EL RETORNO · LA VOZ DEL DIRECTOR):
                          // «es el momento en el que pusiste el botón de
                          // siguiente más grande… no me gusta». SIGUIENTE
                          // vuelve a su tamaño y su aire originales.
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 10),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        child: const Text(
                          'SIGUIENTE',
                          style: TextStyle(
                            fontFamily: 'JetBrainsMono',
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// SCRIM — oscurece TODO excepto el agujero del spotlight.
// · NUNCA desaparece: entre pasos morfa (posición/tamaño/suavidad/scrim)
//   → cero flicker.
// · Rect: SÓLIDO con antialias (los «de antes» que enseñaban perfecto
//   las secciones). Círculo del fuego: PLUMILLA LINEAL del spec HTML.
//   v2.9.33 — ARQUITECTURA NUEVA (sin BlendMode.clear NI MaskFilter):
//   Skia IGNORA el shader de un paint con BlendMode.clear (solo pinta
//   la cobertura de la forma) → TODAS las versiones anteriores pintaron
//   el círculo con BORDE DURO (era exactamente el «borde marcado» que
//   veía el Director). Ahora:
//     1) El scrim se pinta como PATH PAR-IMPAR (rectángulo pantalla +
//        hueco RRect): ventana clara perfecta, antialias natural.
//     2) La plumilla se pinta como ANILLO (stroke) con gradiente
//        radial REAL [transparente → scrim]: rampa LINEAL idéntica al
//        mask-image: radial-gradient del prototipo — el borde se FUNDEN
//        con lo oscuro que lo rodea.
//   Además es MÁS RÁPIDO: 2 draws de path (sin convolución gaussiana
//   ni saveLayer) → morphs más fluidos en gama baja.
// ═════════════════════════════════════════════════════════════════════

class _ScrimPainter extends CustomPainter {
  final _TourGeometry? from;
  final _TourGeometry? to;
  final Animation<double> morph;

  _ScrimPainter({required this.from, required this.to, required this.morph})
      : super(repaint: morph);

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;

    // Sin geometría aún (primer frame): pantalla oscura (nunca clara).
    if (from == null || to == null) {
      canvas.drawRect(full, Paint()..color = FColors.scrim(0.94));
      return;
    }

    // Geometría interpolada con el easing del morph.
    final t = Curves.easeInOutCubic.transform(morph.value);
    final g = _TourGeometry.lerp(from!, to!, t);

    final scrim = Color.fromRGBO(0, 0, 0, g.scrimOpacity);

    // Sin agujero (flat) → scrim uniforme.
    if (g.hole.width <= 0.5 && g.hole.height <= 0.5) {
      canvas.drawRect(full, Paint()..color = scrim);
      return;
    }

    // 1) SCRIM CON HUECO — path par-impar: pinta la pantalla entera
    //    MENOS el agujero. En el círculo del fuego el agujero incluye
    //    la pluma (rOut): la banda [rWin, rOut] queda SIN scrim base.
    final mask = Path()
      ..addRect(full)
      ..addRRect(g.hole);
    mask.fillType = PathFillType.evenOdd;
    canvas.drawPath(mask, Paint()..color = scrim);

    // 2) PLUMILLA DEL CÍRCULO DEL FUEGO — anillo con gradiente radial
    //    REAL: rampa LINEAL de transparente (rWin) a scrim (rOut),
    //    idéntica al mask-image: radial-gradient del HTML. El anillo es
    //    el ÚNICO scrim de la banda → el borde se FUNDE con lo oscuro
    //    que lo rodea, sin borde marcado. El stroke sigue el borde del
    //    hueco: en los morphs la pluma viaja con la forma.
    if (g.feather > 0.5) {
      final c = Offset(
        (g.hole.left + g.hole.right) / 2,
        (g.hole.top + g.hole.bottom) / 2,
      );
      final rOut = g.hole.width / 2;
      final rWin = rOut - g.feather;
      final ring = RRect.fromRectAndRadius(
        Rect.fromCircle(center: c, radius: rOut - g.feather / 2),
        Radius.circular(rOut - g.feather / 2),
      );
      final ringPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = g.feather
        ..shader = ui.Gradient.radial(
          c,
          rOut,
          [Colors.transparent, scrim],
          [rWin / rOut, 1.0],
        );
      canvas.drawRRect(ring, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScrimPainter old) =>
      old.from != from || old.to != to;
}

// ═════════════════════════════════════════════════════════════════════
// FLECHA — curva Bézier del CENTRO de la tarjeta a la punta que el
// Director fijó en el editor (ED.spot.arrowX/arrowY — posición
// absoluta, no anclada al spotlight). Control perpendicular con
// offset = (40 + variación·60)·signo — variación = (idx·37)%100/100,
// signo −1 si arcSide=left. Punta: triángulo arrowSize×1.5 que se
// materializa en el último 35% del revelado (hp²).
// ═════════════════════════════════════════════════════════════════════

class _ArrowPainter extends CustomPainter {
  final Animation<double> progress;
  final Rect cardRect;
  final Offset tip;
  final ArcSide arcSide;
  final double arrowSize;
  final int stepIndex;

  _ArrowPainter({
    required this.progress,
    required this.cardRect,
    required this.tip,
    required this.arcSide,
    required this.arrowSize,
    required this.stepIndex,
  }) : super(repaint: progress); // ← repinta en CADA tick del controller

  @override
  void paint(Canvas canvas, Size size) {
    // Base: CENTRO de la tarjeta (por detrás — el trazo emerge de la
    // tarjeta como en el prototipo: blockR center).
    final base = cardRect.center;

    // Variación por paso — determinista, como el prototipo.
    final variation = ((stepIndex * 37) % 100) / 100.0;
    final sideSign = arcSide == ArcSide.left ? -1.0 : 1.0;
    // Escala del offset según la pantalla (referencia 393 de ancho).
    final scale = size.width / kTourRefW;
    final offset = (40 + variation * 60) * sideSign * scale;

    final mid = Offset.lerp(base, tip, 0.5)!;
    final dx = tip.dx - base.dx;
    final dy = tip.dy - base.dy;
    final len = math.max(math.sqrt(dx * dx + dy * dy), 1);
    final nx = -dy / len, ny = dx / len;
    final control = Offset(mid.dx + nx * offset, mid.dy + ny * offset);

    final path = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(control.dx, control.dy, tip.dx, tip.dy);

    // Dibujo progresivo con delay 250ms + 900ms easeOutCubic.
    final t = progress.value; // 0..1 en 1150ms
    final drawT = ((t * 1150 - 250) / 900).clamp(0.0, 1.0);
    final e = 1 - math.pow(1 - drawT, 3).toDouble();
    if (e <= 0) return;

    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      final partial = metric.extractPath(0, metric.length * e);

      // Glow (drop-shadow del SVG) + trazo principal #FFB53D 1.5 op .85.
      canvas.drawPath(
        partial,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..color = FColors.flameAt(0.2)
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        partial,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = FColors.emberAt(0.85)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Punta — triángulo arrowSize×1.5, visible en el último 35% (hp²).
    final hp = ((drawT - 0.65) / 0.35).clamp(0.0, 1.0);
    if (hp > 0) {
      final angle = math.atan2(tip.dy - control.dy, tip.dx - control.dx);
      final headSize = arrowSize * 1.5;
      final p1 = tip;
      final p2 = Offset(
        tip.dx - math.cos(angle - math.pi / 6) * headSize,
        tip.dy - math.sin(angle - math.pi / 6) * headSize,
      );
      final p3 = Offset(
        tip.dx - math.cos(angle + math.pi / 6) * headSize,
        tip.dy - math.sin(angle + math.pi / 6) * headSize,
      );
      final head = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy)
        ..close();
      final a = hp * hp * 0.95;
      canvas.drawPath(
        head,
        Paint()
          ..color = FColors.flameAt(0.35).withValues(
              alpha: (0.35 * hp * hp * 255).round() / 255)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawPath(
        head,
        Paint()..color = FColors.emberAt(0.95).withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) =>
      old.progress.value != progress.value ||
      old.cardRect != cardRect ||
      old.tip != tip ||
      old.stepIndex != stepIndex;
}

// ═════════════════════════════════════════════════════════════════════
// _Pressable — REACCIÓN PREMIUM AL TOQUE (v6.8.5).
// El Director: «quiero que los botones SIGUIENTE de las tarjetas sean
// interactivos de alguna forma premium acorde a la estética general».
// Escala 0.95 con easing rápido + háptica ligera + (glow=true) un halo
// naranja que se aviva mientras el dedo está encima. El hijo conserva
// su propio onPressed — el Listener observa el puntero sin competir
// en la arena de gestos.
// ═════════════════════════════════════════════════════════════════════

class _Pressable extends StatefulWidget {
  final Widget child;

  /// true = añade un halo naranja avivado al pulsar (SIGUIENTE).
  final bool glow;

  const _Pressable({required this.child, this.glow = false});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed == v) return;
    setState(() => _pressed = v);
    if (v) ddpHaptic(HapticFeedback.selectionClick());
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 160),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            boxShadow: (widget.glow && _pressed)
                ? [
                    BoxShadow(
                        color: FColors.emberAt(0.6),
                        blurRadius: 26,
                        spreadRadius: -2),
                    BoxShadow(
                        color: FColors.flameAt(0.25),
                        blurRadius: 44,
                        spreadRadius: -4),
                  ]
                : const [],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// DEDO VIAJERO — círculo naranja con glow (tour-swipe-hint del proto:
// 60px radial + punto interior 12px fireBright con doble glow).
// ═════════════════════════════════════════════════════════════════════

class _TravelingFinger extends StatelessWidget {
  const _TravelingFinger();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            FColors.emberAt(0.35),
            FColors.flameAt(0.15),
            Colors.transparent,
          ],
          stops: [0.0, 0.5, 0.8],
        ),
      ),
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          decoration:       BoxDecoration(
            shape: BoxShape.circle,
            color: DdpColors.fireBright,
            boxShadow: [
              BoxShadow(
                color: FColors.emberAt(0.6),
                blurRadius: 20,
              ),
              BoxShadow(
                color: FColors.flameAt(0.3),
                blurRadius: 40,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

