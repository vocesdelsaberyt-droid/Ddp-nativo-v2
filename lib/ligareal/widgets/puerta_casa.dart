// lib/ligareal/widgets/puerta_casa.dart
// ════════════════════════════════════════════════════════════════════
// v14.63.0 «LA AUTORIDAD» · §1 LA PUERTA A CASA — LA SALIDA
// DETERMINISTA QUE GANA SU ARENA.
//
// LA CAUSA RAÍZ QUE ESTE ARCHIVO CURA (probada en el framework):
//   El reconocedor vertical del SingleChildScrollView de la vista LIGA
//   acepta cuando |dy neto| > slop (18 px) SIN mirar dx, y en el
//   dispatch de eventos (orden del hit-test: la capa de arriba de un
//   Stack entra ANTES que los subárboles de sus hermanos) cualquier
//   empate lo resolvía el scroll: los swipes DIAGONALES reales — el
//   dedo humano no viaja en línea perfecta — los ganaba la lista y la
//   puerta jamás nacía. A eso se sumaban los umbrales por VELOCIDAD
//   al soltar (un swipe lento y corto moría) y un disparo que sólo
//   existía al LEVANTAR el dedo (nada de «inmediato»).
//
// LA CURA (estructural, no parche):
//   · PuertaRecognizer — un reconocedor PROPIO que vive en la capa
//     MÁS ALTA de la Liga (primera de la arena): acepta en cuanto la
//     intención derecha es dominante y temprana (dx > 10 con
//     dx ≥ 0.9·|dy| — ANTES de que el scroll pueda reclamar sus
//     18 px), y RECHAZA al instante cuando lo vertical manda (el
//     scroll arranca sin esperarnos: cero interferencia).
//   · DISPARO A MITAD DE GESTO — dx ≥ max(56, 15 % del lienzo) =
//     A CASA ya, con el dedo todavía en pantalla: la transición
//     nace mientras el gesto vive (instantánea por construcción).
//   · AL SOLTAR CON dx > 28 — A CASA a CUALQUIER velocidad: la
//     distancia manda, no el cronómetro. Si no, la puerta se cierra
//     con seda (150 ms easeOutCubic).
//   · La vista viaja bajo el dedo (traslado elástico, la misma
//     curva 64·(1−1/(1+dx/110)) de la puerta v14.46) con su rendija
//     de luz a la izquierda — y el pop lo continúa PuertaRoute
//     (170 ms slide-derecha + fade): ni un salto.
//   · Activa SÓLO en la pestaña LIGA sin hojas modales
//     (app.view == liga && !chromeCede), ESCUCHANDO el estado en
//     vivo: si un modal nace a mitad de gesto, la puerta se apaga.
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../../theme/fuego_tokens.dart';

/// v14.63 · LA LEY PURA DE LA PUERTA — sin Estado y sin árbol, para
/// que su banco la pruebe directamente (la doctrina del proyecto:
/// la misma ley que corre en el móvil corre en el test).
class PuertaGesto {
  /// Aceptación temprana: la puerta reclama el gesto cuando la
  /// intención derecha supera 10 px (el scroll necesita 18: la puerta
  /// siempre llega antes si el gesto es horizontal-dominante).
  static const double slopPuerta = 10.0;

  /// Rechazo temprano: cuando lo vertical domina (12 px con dy > dx),
  /// la puerta se retira YA y libera la arena — el scroll no espera.
  static const double slopHuida = 12.0;

  /// Al soltar: distancia, no velocidad — «independientemente de la
  /// velocidad del gesto».
  static const double abreAlSoltar = 28.0;

  /// Disparo a mitad de gesto: 15 % del lienzo (mínimo 56 px).
  static double umbralDisparo(double ancho) => math.max(56.0, ancho * 0.15);

  /// La curva elástica de la puerta v14.46 — la misma de siempre.
  static double elastico(double dx) =>
      dx <= 0 ? 0.0 : 64.0 * (1.0 - 1.0 / (1.0 + dx / 110.0));

  /// EL VEREDICTO puro de cada movimiento.
  ///   'acepta' — intención derecha dominante: la puerta reclama.
  ///   'rechaza' — lo vertical (o la izquierda) manda: la puerta se
  ///              retira y libera la arena al instante.
  ///   'espera' — aún no se sabe: seguir observando.
  /// El empate cerca de 45° favorece a la PUERTA (dx ≥ 0.9·|dy|):
  /// el coste de un falso positivo es volver a casa (un toque lo
  /// deshace); el de un falso negativo es el bug que curamos.
  static String decidir(double dx, double dy) {
    final v = dy.abs();
    if (dx > slopPuerta && dx >= v * 0.9) return 'acepta';
    if (v > slopHuida && v > dx) return 'rechaza';
    if (dx < -slopPuerta) return 'rechaza'; // izquierda: viaje del pager
    return 'espera';
  }
}

/// v14.63 · EL RECONOCEDOR DE LA PUERTA — la ley pura dentro de la
/// arena de gestos. Acepta temprano cuando la derecha domina,
/// rechaza al instante cuando no, y una vez dueño del puntero
/// narra el viaje (inicio · avance · desenlace).
class PuertaRecognizer extends OneSequenceGestureRecognizer {
  PuertaRecognizer({
    required this.onPuertaInicio,
    required this.onPuertaAvance,
    required this.onPuertaFin,
    required this.onPuertaCancel,
    super.debugOwner,
    super.supportedDevices,
  });

  /// Callbacks mutables: RawGestureDetector los RE-SIEMBRA en cada
  /// rebuild con los cierres frescos del State (su contrato oficial
  /// — el patrón de GestureDetector con el propio framework).
  void Function() onPuertaInicio;
  void Function(double dx) onPuertaAvance;
  void Function(double dx) onPuertaFin;
  void Function() onPuertaCancel;

  /// Estado por puntero: desplazamiento neto desde el nacimiento.
  final Map<int, Offset> _netos = <int, Offset>{};

  /// El puntero dueño (sólo uno: el segundo dedo no abre dos puertas).
  int? _duenio;

  /// ¿Ya narramos el inicio? (acceptGesture puede llegar tras el
  /// primer move ya contado).
  bool _iniciada = false;

  bool get _viva => _duenio != null;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_viva) {
      // Un segundo dedo mientras la puerta viaja: no le abrimos otra.
      return;
    }
    startTrackingPointer(event.pointer, event.transform);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (!_netos.containsKey(event.pointer)) {
      if (event is PointerDownEvent) {
        _netos[event.pointer] = Offset.zero;
      } else {
        return;
      }
    }
    if (event is PointerMoveEvent) {
      final prev = _netos[event.pointer] ?? Offset.zero;
      final neto = prev + event.delta;
      _netos[event.pointer] = neto;
      if (event.pointer == _duenio) {
        // Ya somos dueños: narrar el viaje.
        onPuertaAvance(neto.dx);
        return;
      }
      if (_duenio != null) return; // otro dedo perdido: no decide nada
      final veredicto = PuertaGesto.decidir(neto.dx, neto.dy);
      if (veredicto == 'acepta') {
        _duenio = event.pointer;
        resolvePointer(event.pointer, GestureDisposition.accepted);
        // acceptGesture llegará enseguida y narrará el inicio.
      } else if (veredicto == 'rechaza') {
        resolvePointer(event.pointer, GestureDisposition.rejected);
        _olvidar(event.pointer);
      }
      return;
    }
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      final eraDuenio = event.pointer == _duenio;
      final neto = _netos[event.pointer] ?? Offset.zero;
      // v15.9.1 · LA CURA DE LA ARENA — este puntero nunca fue
      // nuestro (tap quieto: sin moves, sin veredicto). Si no
      // salimos de la arena AHORA, el sweep del framework corona
      // al primer miembro (nosotros, la capa de arriba) y el tap
      // de abajo — el dock, los botones — recibe rejectGesture:
      // «la liga no reacciona al dedo». Rechazar ANTES del sweep
      // deja al tap como único miembro y dispara su onTap.
      if (!eraDuenio) {
        resolvePointer(event.pointer, GestureDisposition.rejected);
      }
      _olvidar(event.pointer);
      stopTrackingPointer(event.pointer);
      if (eraDuenio) {
        _duenio = null;
        if (event is PointerUpEvent) {
          onPuertaFin(neto.dx);
        } else {
          onPuertaCancel();
        }
      }
    }
  }

  void _olvidar(int pointer) {
    _netos.remove(pointer);
  }

  @override
  void acceptGesture(int pointer) {
    if (_duenio == pointer && !_iniciada) {
      _iniciada = true;
      onPuertaInicio();
    }
  }

  @override
  void rejectGesture(int pointer) {
    // El sistema u otra voz se quedó con el gesto: si ya viajábamos,
    // la puerta se cierra sin drama; si no, no pasó nada.
    if (pointer == _duenio) {
      _duenio = null;
      if (_iniciada) {
        _iniciada = false;
        onPuertaCancel();
      }
    }
    _olvidar(pointer);
    // v15.9.1 · blindaje del patrón del framework (monodrag): al
    // perder la arena dejamos de espiar moves de un puntero ajeno.
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    // Red de seguridad: ningún puntero vivo, nada abierto.
    if (_duenio != null) {
      _duenio = null;
      if (_iniciada) {
        _iniciada = false;
        onPuertaCancel();
      }
    }
    _netos.clear();
  }

  @override
  void dispose() {
    _netos.clear();
    _duenio = null;
    super.dispose();
  }

  @override
  String get debugDescription => 'puertaCasa';

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('duenio', _duenio?.toString()));
  }
}

/// v14.63 · EL ANFITRIÓN DE LA PUERTA — la capa que sostiene el app
/// del ZIP, la traslada bajo el dedo, pinta su rendija de luz y
/// monta el detector MÁS ARRIBA de todo. LigaScreen sólo tiene que
/// envolver: `PuertaHost(app: app, onSalir: _salirACasa, child:
/// FuegoApp(preMade: app))`.
class PuertaHost extends StatefulWidget {
  final AppState app;

  /// El contenido de la Liga (el app del ZIP entero).
  final Widget child;

  /// A CASA: el disparo de la puerta.
  final VoidCallback onSalir;

  const PuertaHost({
    super.key,
    required this.app,
    required this.child,
    required this.onSalir,
  });

  @override
  State<PuertaHost> createState() => _PuertaHostState();
}

class _PuertaHostState extends State<PuertaHost> {
  /// La apertura viva de la puerta (0..64 px elásticos).
  final ValueNotifier<double> _abre = ValueNotifier<double>(0);

  Timer? _cierreT;

  /// La salida ya disparada: la puerta no dispara dos veces.
  bool _saliendo = false;

  /// ¿La puerta está armada? (pestaña LIGA sin hojas modales).
  bool _activa = false;

  /// Umbral de disparo con el ancho real del lienzo.
  double _umbral = 56.0;

  void _releerEstado() {
    final a = widget.app.view == AppView.liga && !widget.app.chromeCede;
    if (a != _activa) {
      setState(() => _activa = a);
      if (!a) _cerrarConSeda();
    }
  }

  @override
  void initState() {
    super.initState();
    _activa = widget.app.view == AppView.liga && !widget.app.chromeCede;
    widget.app.addListener(_releerEstado);
  }

  @override
  void didUpdateWidget(covariant PuertaHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app != widget.app) {
      oldWidget.app.removeListener(_releerEstado);
      widget.app.addListener(_releerEstado);
      _releerEstado();
    }
  }

  @override
  void dispose() {
    widget.app.removeListener(_releerEstado);
    _cierreT?.cancel();
    _abre.dispose();
    super.dispose();
  }

  // ── El viaje de la puerta ─────────────────────────────────────────

  void _alInicio() {
    _cierreT?.cancel();
  }

  void _alAvance(double dx) {
    if (_saliendo) return;
    _abre.value = PuertaGesto.elastico(dx);
    // DISPARO A MITAD DE GESTO — «inmediatamente»: la casa nace
    // mientras el dedo sigue viajando.
    if (dx >= _umbral) _disparar();
  }

  void _alFin(double dx) {
    if (_saliendo) return;
    if (dx > PuertaGesto.abreAlSoltar) {
      _disparar();
    } else {
      _cerrarConSeda();
    }
  }

  void _alCancel() {
    if (_saliendo) return;
    _cerrarConSeda();
  }

  void _disparar() {
    if (_saliendo) return;
    _saliendo = true;
    _cierreT?.cancel();
    // La translación se CONGELA donde está: el pop (PuertaRoute,
    // 170 ms slide-derecha) continúa el viaje — sin salto.
    widget.onSalir();
  }

  /// El cierre sedoso de la v14.48: 150 ms easeOutCubic, jamás un
  /// latigazo de un frame.
  void _cerrarConSeda() {
    _cierreT?.cancel();
    final desde = _abre.value;
    if (desde <= 0.5) {
      _abre.value = 0;
      return;
    }
    final t0 = DateTime.now();
    _cierreT = Timer.periodic(const Duration(milliseconds: 12), (t) {
      final k = DateTime.now().difference(t0).inMilliseconds / 150;
      if (k >= 1) {
        _abre.value = 0;
        t.cancel();
        return;
      }
      final e = 1 - (1 - k) * (1 - k) * (1 - k); // easeOutCubic
      _abre.value = desde * (1 - e);
    });
  }

  // ── La vista ──────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, cns) {
      final w = cns.maxWidth <= 0 ? 371.0 : cns.maxWidth;
      _umbral = PuertaGesto.umbralDisparo(w);
      return Stack(children: [
        // EL CONTENIDO — viaja bajo el dedo, en SU capa rasterizada
        // (RepaintBoundary: la translación es puro compositor, cero
        // repaint del app del ZIP por frame).
        ValueListenableBuilder<double>(
          valueListenable: _abre,
          builder: (context, v, child) => Transform.translate(
            offset: Offset(v, 0),
            child: child,
          ),
          child: RepaintBoundary(child: widget.child),
        ),
        // LA RENDIJA — la luz de la casa asomando por la puerta.
        Positioned.fill(
          child: IgnorePointer(
            child: ValueListenableBuilder<double>(
              valueListenable: _abre,
              builder: (context, v, _) => v <= 0.5
                  ? const SizedBox.shrink()
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: math.min(20 + v * 0.6, 60),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                FColors.flameAt(0.35),
                                FColors.flameAt(0.08),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: SizedBox.expand(),
                        ),
                      ),
                    ),
            ),
          ),
        ),
        // EL DETECTOR — la voz más alta de la arena: por encima del
        // app del ZIP, primera en ver cada movimiento.
        if (_activa)
          Positioned.fill(
            child: RawGestureDetector(
              behavior: HitTestBehavior.translucent,
              gestures: <Type, GestureRecognizerFactory>{
                PuertaRecognizer:
                    GestureRecognizerFactoryWithHandlers<PuertaRecognizer>(
                  () => PuertaRecognizer(
                    onPuertaInicio: _alInicio,
                    onPuertaAvance: _alAvance,
                    onPuertaFin: _alFin,
                    onPuertaCancel: _alCancel,
                    debugOwner: this,
                  ),
                  (rec) {
                    rec
                      ..onPuertaInicio = _alInicio
                      ..onPuertaAvance = _alAvance
                      ..onPuertaFin = _alFin
                      ..onPuertaCancel = _alCancel;
                  },
                ),
              },
            ),
          ),
      ]);
    });
  }
}
