// lib/casa/cosecha.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.59 «LA NOTIFICACIÓN CINEMATOGRÁFICA» — la experiencia
// de la notificación del fuego (El Amanecer), orden del Director:
//
//   «Una lista de recompensas: a la izquierda el motivo, a la
//    derecha la cantidad. Cada fila se procesa individualmente:
//    la cantidad sale desde la posición exacta de esa fila, viaja
//    hasta el contador, el motivo desaparece progresivamente
//    DURANTE el recorrido, la fila termina de desaparecer cuando
//    la recompensa llega, el contador incorpora esa cantidad, y
//    sigue la siguiente fila. Se ve el fuego anterior y el total
//    final. El contador se actualiza de manera progresiva.»
//
// DOS ANIMACIONES SELECCIONABLES (Ajustes · Visual) — v14.62:
//   · trayecto 'sitio' (OPCIÓN A · DESDE SU LUGAR) — orden del
//     Director: «puedes elegir en la notificación de fútbol que el
//     fuego vaya como desde su lugar, desde donde está puesto el
//     número hasta el número de fuego de la esquina, pero SIN el
//     icono de la llama ese que has dibujado». Cada cantidad sale
//     de SU fila y vuela DIRECTO al contador por la Bézier del
//     motor (tourBezier, origen = la fila): el «+X» del bautismo,
//     su estela, su luz — sin llama, sin desvíos, sin decoración.
//   · trayecto 'tour' (OPCIÓN B · TOUR SPOTLIGHT) — cada cantidad
//     sale de su fila, BAJA a la cuna del tour (centro-inferior) y
//     SUBE por SU MISMA Bézier al contador: «como el tour
//     spotlight, que va desde abajo... va desde donde está escrito
//     hacia abajo y luego vuelve hacia arriba» — el mismo motor,
//     no una imitación.
//   (La opción 'arriba' clásica — la brasa que subía y descendía
//    con SU llama — MURIÓ por orden del Director: «no quiero que
//    sea así»; los valores viejos migran a 'sitio', su pariente
//    directo: de la fila al contador.)
//
// v14.60 · LA MÁQUINA DE ESCRIBIR (dictado del Director): cada
//   frase del motivo se ESCRIBE sola — letra a letra, con cursor
//   ámbar que respira — y su «+N» nace con un fade-in sólo cuando
//   la frase terminó de escribirse. Luego, fila a fila, cada «+X»
//   vuela al contador con la tragaperras del tour.
//
// v14.61 · LA SECUENCIA ESTRICTA (orden maestra §4.1): «quiero que
//   se presenten UNA A UNA... aparece la primera frase, se escribe
//   progresivamente, permanece visible el tiempo suficiente para
//   leerla, se presenta la siguiente». Las filas ya NO nacen todas
//   juntas mecanografiando en paralelo (imposible leerlas): la
//   fila i+1 espera a que la i TERMINÓ de escribirse y dejó su
//   PAUSA DE LECTURA — proporcional a su longitud (una frase larga
//   respira más que una corta, como manda el encargo).
//
// v14.61 · §3.4 LA CONTINUIDAD CROMÁTICA — el número que viaja
//   (y el «+N» de cada fila) nace YA del color que el contador
//   TENDRÁ al integrar la recompensa (el estado final, calculado
//   con la ley real de colores de la casa): nunca vuelve naranja
//   para fundirse con un contador azul — una sola operación
//   visual coherente. Y §3.1: JUNTO AL NÚMERO NO NACE NINGUNA
//   LLAMA — exclusivamente el número (la _LlamaMini de la fila
//   murió por orden expresa del Director).
//
// v14.61 · LA SECUENCIA ESTRICTA (orden maestra §4.1): «quiero que
//   se presenten UNA A UNA... aparece la primera frase, se escribe
//   progresivamente, permanece visible el tiempo suficiente para
//   leerla, se presenta la siguiente». Las filas ya NO nacen todas
//   juntas mecanografiando en paralelo (imposible leerlas): la
//   fila i+1 espera a que la i TERMINÓ de escribirse y dejó su
//   PAUSA DE LECTURA — proporcional a su longitud (una frase larga
//   respira más que una corta, como manda el encargo).
//
// v14.61 · §3.4 LA CONTINUIDAD CROMÁTICA — el número que viaja
//   (y el «+N» de cada fila) nace YA del color que el contador
//   TENDRÁ al integrar la recompensa (el estado final, calculado
//   con la ley real de colores de la casa): nunca vuelve naranja
//   para fundirse con un contador azul — una sola operación
//   visual coherente. Y §3.1: JUNTO AL NÚMERO NO NACE NINGUNA
//   LLAMA — exclusivamente el número (la _LlamaMini de la fila
//   murió por orden expresa del Director).
//
// CALIDAD:
//   · El velo oscurece la casa PERO ABRE UN POZO DE LUZ sobre el
//     contador real: el rodillo (kBonusOdometer) rueda a la vista
//     — antes vivía BAJO el velo y no se veía cobrar.
//   · Cabecera: «TU FUEGO · 100 +13 = 113» visible desde el
//     principio (el fuego anterior y el total final, orden 5.2).
//   · La fila se desvanece DURANTE el vuelo (no después): su
//     opacidad viaja con la llama, completándose al aterrizar.
//   · TAP = acelerar (todo aterriza ya, nada se pierde). El relevo
//     invisible (esperarNumeroCasa) garantiza el número final.
//   · Sin recompensas que volar: mensaje sereno y cierre — jamás
//     una lista vacía (orden 10.3).
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../screens/onboarding/ddp_odometer.dart';
import '../services/haptic_service.dart';
import '../casa/casa_tour.dart' show esperarNumeroCasa;
import '../theme/fuego_tokens.dart';
import '../widgets/vuelo_tour.dart';
import 'brasa.dart' show BrasaChipData;

/// La lista cinematográfica: frases a la izquierda, su llama y su
/// fuego a la derecha — y cada llama viaja de SU fila al contador.
class CosechaCinematica extends StatefulWidget {
  final List<BrasaChipData> chips;
  final int fromValue;

  /// Centro REAL del número de la home (zonas.fireDigit.center).
  final Offset target;

  /// El commit: pagar el fuego real (clavado el rodillo final).
  final Future<void> Function() onCommit;

  /// Fin del ritual — la casa retira la overlay.
  final VoidCallback onDone;

  /// El relevo invisible: esperar al «.n» nuevo de la casa.
  final WebViewController? casa;

  final String? titulo;
  final String? pie;

  /// v14.59 · EL TRAYECTO DEL VUELO — 'tour' (se integra en el
  /// recorrido del Tour Spotlight: baja a la cuna y sube) o 'sitio'
  /// (v14.62 · DESDE SU LUGAR: vuela directo de su fila al
  /// contador, sin llama). La elige el Director en AJUSTES · VISUAL
  /// · «La notificación del fuego».
  final String trayecto;

  /// v14.61 · §3.4 EL COLOR DEL ESTADO FINAL — el color que el
  /// contador de la casa TENDRÁ al cobrar esta cosecha (calculado
  /// con la ley real de colores, FireLeyColor.delValor). El «+N»
  /// de cada fila y el chip que viaja nacen YA de ÉL: la fusión
  /// con el contador es una única operación visual coherente.
  final Color? colorFinal;

  const CosechaCinematica({
    super.key,
    required this.chips,
    required this.fromValue,
    required this.target,
    required this.onCommit,
    required this.onDone,
    this.casa,
    this.titulo,
    this.pie,
    this.trayecto = 'sitio',
    this.colorFinal,
  });

  @override
  State<CosechaCinematica> createState() => _CosechaCinematicaState();
}

class _CosechaCinematicaState extends State<CosechaCinematica>
    with SingleTickerProviderStateMixin {
  late final AnimationController _m;

  // ── La línea de tiempo (ms) ──
  static const _kVelo = 260; // el velo y el título nacen
  // (v14.61 · _kFila murió con la secuencia estricta: las filas ya
  //  no nacen en escalón fijo — cada una espera la lectura de la
  //  anterior, ver initState y _kLeeBase/_kLeeLetra.)
  static const _kVuelo = 780; // el viaje de la llama (dos tramos)
  static const _kRodillo = 340; // el dígito rueda por impacto
  static const _kFadeCola = 120; // remate de la fila tras aterrizar
  static const _kRespiro = 120; // antes de la siguiente llama
  static const _kCierre = 980; // el aura final
  static const _kVacio = 2200; // sin recompensas: el mensaje respira
  // v14.60 · LA MÁQUINA DE ESCRIBIR — 24 ms por letra (la cadencia
  // ámbar de una máquina de escribir serena) y el fade-in del «+N».
  static const _kLetra = 24;
  static const _kNace = 260; // el «+N» respira tras la frase
  // v14.61 · §4.1 LA PAUSA DE LECTURA — la frase escrita permanece
  // visible el tiempo suficiente para leerla ANTES de que nazca la
  // siguiente: un aire base + un aporte POR LETRA (la frase larga
  // respira más que la corta — duración calculada de su longitud,
  // como ordena el encargo).
  static const _kLeeBase = 320; // el aire de cortesía al terminar
  static const _kLeeLetra = 13; // ms de lectura por letra
  // v14.60 · LA LUZ DEL IMPACTO por fila (la onda del tour: aura
  // 0.85 · anillos 0.55 de la ventana completa — el mismo aire).
  static const _kLuz = 1050;

  late final List<double> _nace; // entrada de la fila i
  late final List<double> _despega; // -1 = epílogo (no vuela)
  late final List<double> _aterriza; // -1 = epílogo
  late final double _tCommit;
  late final double _tFin;

  final List<GlobalKey> _llaves = []; // una por fila (su «+N»)
  bool _committed = false;
  int _impactos = 0;
  // v14.60 · EL MOTOR EN VUELO — la estela de brasas del tour y el
  // último spawn por fila (la cadencia 0.028 del motor).
  final List<BrasaTour> _estela = [];
  final List<double> _spawn = [];

  /// v14.62 · el trayecto vivo — 'sitio' (directo, de su fila) o
  /// 'tour' (por la cuna del bautismo). Los valores legados
  /// ('arriba') se tratan como 'sitio': su pariente directo.
  bool get _esTour => widget.trayecto == 'tour';

  @override
  void initState() {
    super.initState();
    var t = _kVelo.toDouble();
    _nace = [];
    _despega = [];
    _aterriza = [];
    // v14.61 · §4.1 LA SECUENCIA ESTRICTA — una frase cada vez: la
    // fila i+1 NO nace hasta que la i terminó su máquina de
    // escribir y dejó su pausa de lectura. La v14.60 las nacía
    // todas a la vez (96 ms de escalón) mecanografiando EN
    // PARALELO: «las frases aparecen todas a la vez y no da tiempo
    // a leerlas» — la denuncia exacta del Director. Hoy cada frase
    // tiene SU escenario: nace, se escribe, se lee — y sólo
    // entonces nace la siguiente.
    var finEscritura = 0.0;
    for (final c in widget.chips) {
      _nace.add(t);
      final dur = c.label.length * _kLetra + _kLeeBase + c.label.length * _kLeeLetra;
      finEscritura = t + dur;
      t += dur;
    }
    // v14.60→61 · la primera cantidad espera a que la ÚLTIMA frase
    // haya terminado de escribirse (y su «+N» haya nacido con su
    // fade-in) — y un aire más, como siempre.
    var tVuelo = finEscritura + _kNace + 160;
    var lastAterrizaje = tVuelo + _kVuelo;
    for (var i = 0; i < widget.chips.length; i++) {
      if (widget.chips[i].amount > 0) {
        _despega.add(tVuelo);
        _aterriza.add(tVuelo + _kVuelo);
        lastAterrizaje = tVuelo + _kVuelo;
        tVuelo += _kVuelo + _kRodillo + _kRespiro;
      } else {
        _despega.add(-1);
        _aterriza.add(-1);
      }
    }
    _tCommit = lastAterrizaje + _kRodillo;
    // sin recompensas que volar: el mensaje respira y cierra solo
    final vuelaAlgo = widget.chips.any((c) => c.amount > 0);
    _tFin = vuelaAlgo ? _tCommit + _kCierre : _kVacio.toDouble();
    _m = AnimationController(
        vsync: this, duration: Duration(milliseconds: _tFin.ceil()));
    for (final _ in widget.chips) {
      _llaves.add(GlobalKey(debugLabel: 'cosecha-fila'));
      _spawn.add(-1.0);
    }
    _m.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) widget.onDone();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _m.forward();
    });
  }

  @override
  void dispose() {
    kBonusOdometer.value = const DdpOdometerState.off();
    _m.dispose();
    super.dispose();
  }

  // ══ LA GEOMETRÍA ══

  /// El centro del «+N» de la fila i, EN VIVO (el sitio exacto
  /// donde el usuario lo ve — el vuelo nace de ahí, jamás de abajo:
  /// orden §5.2.4 «la cantidad sale de la posición exacta de su fila»).
  Offset? _posLlama(int i) {
    final ctx = _llaves[i].currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return null;
    return box.localToGlobal(Offset(box.size.width / 2, box.size.height / 2));
  }

  /// OPCIÓN A · 'sitio' — v14.62 · DESDE SU LUGAR (orden del
  /// Director): la cantidad sale de SU fila y vuela DIRECTO al
  /// contador por la Bézier del motor — sin llama, sin desvío. El
  /// origen ES la fila («desde donde está puesto el número»), el
  /// destino ES el número de la esquina: la línea más corta que la
  /// curva del tour sabe dibujar.
  Offset _vueloSitio(double e, Offset from) =>
      tourBezier(from, widget.target, e);

  /// OPCIÓN B · 'tour' — la cantidad sale de su fila y SE INTEGRA
  /// en el recorrido del Tour Spotlight: baja al punto donde nace
  /// el +5 del bautismo (centro-inferior) y sube por SU MISMA
  /// Bézier hasta el contador. La curva del segundo tramo es LA
  /// del tour (misma fórmula que WallResistFlightOverlay._flightPos),
  /// reutilizada — no imitada.
  Offset _vueloTour(double e, Offset from, Size lienzo) {
    final to = widget.target;
    final cuna = Offset(lienzo.width / 2, lienzo.height - 118);
    if (e < 0.34) {
      // tramo 1 · la fila entrega su llama a la cuna del tour
      final s = (e / 0.34).clamp(0.0, 1.0);
      final es = Curves.easeInOutCubic.transform(s);
      final ctrl = Offset(
        (from.dx + cuna.dx) / 2 + 34,
        (from.dy + cuna.dy) / 2,
      );
      final mt = 1 - es;
      return Offset(
        mt * mt * from.dx + 2 * mt * es * ctrl.dx + es * es * cuna.dx,
        mt * mt * from.dy + 2 * mt * es * ctrl.dy + es * es * cuna.dy,
      );
    }
    // tramo 2 · LA Bézier del MOTOR (tourBezier — la fórmula
    // literal del tour, cuna → contador, control −46/+26).
    final s = ((e - 0.34) / 0.66).clamp(0.0, 1.0);
    return tourBezier(cuna, to, s);
  }

  /// El tramo activo según el trayecto elegido.
  Offset _vueloPos(double e, Offset from, Size lienzo) => _esTour
      ? _vueloTour(e, from, lienzo)
      : _vueloSitio(e, from);

  /// v14.59 · sonda de banco/test: la posición del vuelo a un
  /// progreso dado, para verificar que los dos trayectos son
  /// DE VERDAD distintos (el tour se hunde hacia la cuna; el de
  /// su lugar va directo). Visible sólo para las pruebas.
  @visibleForTesting
  Offset vueloPosTest(String modo, double e, Offset from, Size lienzo) =>
      modo == 'tour' ? _vueloTour(e, from, lienzo) : _vueloSitio(e, from);

  // ══ EL RITMO ══

  void _tocar() {
    // TAP = ACELERAR: las llamas restantes aterrizan YA y el rodillo
    // corre al total (nada se pierde, todo se cobra).
    // v14.59 · LA CURA DEL SALTO QUE SE EVAPORABA — escribir
    // «_m.value» con la animación en marcha NO sirve: el ticker es
    // un reloj de ELAPSED y el próximo tick RECALCULA el valor desde
    // su hora de arranque (el salto vivía un frame y moría: el TAP
    // nunca aceleró nada — cazado por el widget-test). La forma
    // correcta: PARAR, plantar el valor y RE-ANIMAR el resto con
    // animateTo — así el estado queda clavado y el cierre respira.
    final objetivo = (_tCommit - 60) / _tFin;
    if (_m.value < objetivo) {
      _m.stop();
      _m.value = objetivo;
      _m.animateTo(1.0,
          duration: Duration(
              milliseconds: (_tFin - _tCommit + 60 + 140).ceil()),
          curve: Curves.linear);
    }
  }

  void _rodarImpacto(int i) {
    final c = widget.chips[i];
    final desde = widget.fromValue +
        widget.chips.sublist(0, i).fold<int>(0, (s, x) => s + x.amount);
    final hasta = math.min(100, desde + c.amount);
    kBonusOdometer.value = DdpOdometerState(desde, hasta, 0.0);
    Future<void>(() async {
      const paso = 34;
      for (var t = paso; t <= _kRodillo; t += paso) {
        if (!mounted) return;
        final raw = (t / _kRodillo).clamp(0.0, 1.0);
        // v14.60 · LA CURVA DEL MOTOR — easeOutQuint (tourRodillo),
        // la tragaperras del tour, no una fórmula propia.
        final p = tourRodillo(raw);
        kBonusOdometer.value = DdpOdometerState(desde, hasta, p);
        await Future<void>.delayed(const Duration(milliseconds: paso));
      }
      if (mounted) {
        kBonusOdometer.value = DdpOdometerState(desde, hasta, 1.0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: LayoutBuilder(builder: (context, cns) {
        final lienzo = cns.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _tocar,
          child: AnimatedBuilder(
            animation: _m,
            builder: (context, _) => _escena(_m.value * _tFin, lienzo),
          ),
        );
      }),
    );
  }

  Widget _escena(double ms, Size lienzo) {
    final total = widget.chips.fold<int>(0, (s, c) => s + c.amount);
    final nVuelan = widget.chips.where((c) => c.amount > 0).length;
    final finalCapado = math.min(100, widget.fromValue + total);
    final children = <Widget>[];

    // ── SIN RECOMPENSAS QUE VOLAR: mensaje sereno y cierre (10.3) ──
    if (nVuelan == 0) {
      // el compromiso también aquí: el pendiente se limpia (si no,
      // la gota volvería a nacer para siempre)
      if (ms >= _kVacio - 400 && !_committed) {
        _committed = true;
        Future<void>(() async {
          await widget.onCommit();
        });
      }
      final veloOp =
          Curves.easeOut.transform((ms / 400).clamp(0.0, 1.0)) * 0.92;
      children.add(Positioned.fill(
        child: Opacity(
          opacity: veloOp,
          child: const ColoredBox(color: Color(0xFF050505)),
        ),
      ));
      final op = ms < 500
          ? 0.0
          : Curves.easeOut.transform(((ms - 500) / 420).clamp(0.0, 1.0));
      children.add(Positioned(
        top: 0,
        bottom: 0,
        left: 34,
        right: 34,
        child: IgnorePointer(
          child: Opacity(
            opacity: op.clamp(0.0, 1.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('NADA NUEVO QUE COBRAR',
                    style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 17,
                        letterSpacing: 4,
                        color: FColors.pearl,
                        shadows: const [
                          Shadow(color: Color(0xB3E0421B), blurRadius: 12)
                        ])),
                const SizedBox(height: 12),
                Text(
                    'Tu fuego sigue en ${widget.fromValue}. '
                    'Las horas sin móvil y los bloques del monje '
                    'lo reavivarán.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w300,
                        letterSpacing: .8,
                        height: 1.8,
                        color: Color(0xFF8A8A8A))),
              ],
            ),
          ),
        ),
      ));
      return Stack(children: children);
    }

    // ── LOS IMPACTOS: rodillo + háptica (idempotentes) ──
    for (var i = 0; i < widget.chips.length; i++) {
      if (_aterriza[i] < 0) continue;
      if (ms >= _aterriza[i] && _impactos <= i) {
        _impactos = i + 1;
        HapticFeedback.lightImpact();
        if (_impactos == nVuelan) {
          HapticFeedback.mediumImpact();
          HapticService.pattern(const [0, 22, 46, 30]).catchError((_) {});
        }
        _rodarImpacto(i);
      }
    }

    // ── EL COMMIT ──
    if (ms >= _tCommit && !_committed) {
      _committed = true;
      // v17.2.0 · mismo blindaje que BrasaFlight (techo 8 s + finally).
      Future<void>(() async {
        try {
          await widget.onCommit()
              .timeout(const Duration(seconds: 8));
          await esperarNumeroCasa(widget.casa, finalCapado);
        } catch (_) {
        } finally {
          kBonusOdometer.value = const DdpOdometerState.off();
        }
      });
    }

    // ── EL VELO CON POZO DE LUZ — la casa descansa, pero el
    //    contador REAL queda a la vista: el rodillo se ve cobrar
    //    (antes vivía bajo el velo y la suma no se percibía) ──
    final veloOp = ms < _kVelo
        ? Curves.easeOut.transform(ms / _kVelo) * 0.92
        : (ms > _tCommit + 200
            ? 0.92 *
                (1 -
                    Curves.easeIn.transform(
                        ((ms - _tCommit - 200) / 500).clamp(0.0, 1.0)))
            : 0.92);
    children.add(Positioned.fill(
      child: IgnorePointer(
        child: Opacity(
          opacity: veloOp.clamp(0.0, 1.0),
          child: CustomPaint(
            painter: _VeloPozo(centro: widget.target),
          ),
        ),
      ),
    ));

    // ── EL TÍTULO ──
    if (widget.titulo != null) {
      final op = ms < 320
          ? Curves.easeOut.transform(ms / 320)
          : (ms > _tCommit
              ? 1 -
                  Curves.easeIn.transform(
                      ((ms - _tCommit) / 420).clamp(0.0, 1.0))
              : 1.0);
      children.add(Positioned(
        top: widget.target.dy - 216,
        left: 0,
        right: 0,
        child: Center(
          child: IgnorePointer(
            child: Opacity(
              opacity: op.clamp(0.0, 1.0),
              child: Text(widget.titulo!,
                  style: TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: 15,
                      letterSpacing: 3.5,
                      color: FColors.pearl,
                      shadows: [
                        const Shadow(color: Color(0xB3E0421B), blurRadius: 12),
                      ])),
            ),
          ),
        ),
      ));
    }

    // ── LA CABECERA DE LA SUMA (orden 5.2/5.4): el fuego ANTERIOR,
    //    lo que se va a incorporar y el TOTAL FINAL — visible desde
    //    el principio, antes de que nada vuele ──
    {
      final op = ms < 420
          ? Curves.easeOut.transform(ms / 420)
          : (ms > _tCommit
              ? 1 -
                  Curves.easeIn.transform(
                      ((ms - _tCommit) / 420).clamp(0.0, 1.0))
              : 1.0);
      final suma = '+$total';
      children.add(Positioned(
        top: widget.target.dy - 186,
        left: 0,
        right: 0,
        child: Center(
          child: IgnorePointer(
            child: Opacity(
              opacity: op.clamp(0.0, 1.0),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(children: [
                  TextSpan(
                      text: 'TU FUEGO · ',
                      style: const TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 9,
                          letterSpacing: 2.6,
                          fontWeight: FontWeight.w300,
                          color: Color(0xFF6A6A6A))),
                  TextSpan(
                      text: '${widget.fromValue}',
                      style: const TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: 15,
                          letterSpacing: 1.4,
                          color: Color(0xFFD4D4D4))),
                  TextSpan(
                      text: '  $suma  =  ',
                      style: const TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 9,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w300,
                          color: Color(0xFF6A6A6A))),
                  TextSpan(
                      text: '$finalCapado',
                      style: const TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: 15,
                          letterSpacing: 1.4,
                          color: FColors.ember)),
                ]),
              ),
            ),
          ),
        ),
      ));
    }

    // ── LA LISTA DE MOTIVOS: frase a la izquierda · llama+N a la
    //    derecha. v14.59 · LA FILA SE VA DURANTE EL VUELO: su
    //    opacidad viaja con la llama (empieza a desaparecer al
    //    despegar, termina justo tras aterrizar — orden literal:
    //    «durante el recorrido, el motivo empieza a desaparecer
    //    progresivamente; la fila termina desapareciendo cuando la
    //    recompensa llega al contador») ──
    final filas = <Widget>[];
    for (var i = 0; i < widget.chips.length; i++) {
      final c = widget.chips[i];
      final nace = _nace[i];
      final ent = ((ms - nace) / 300).clamp(0.0, 1.0);
      if (ent <= 0) continue;
      final entraY = (1 - Curves.easeOutCubic.transform(ent)) * 16;
      final despega = _despega[i];
      final double saleDesde;
      final double saleHasta;
      if (despega > 0) {
        // vuela: se desvanece DURANTE el vuelo y remata al aterrizar
        saleDesde = despega;
        saleHasta = _aterriza[i] + _kFadeCola;
      } else {
        // epílogo: cuenta su historia y se va con el cierre
        saleDesde = _tCommit - 200;
        saleHasta = _tCommit + 100;
      }
      final sal = saleDesde < 0
          ? 0.0
          : ((ms - saleDesde) / (saleHasta - saleDesde)).clamp(0.0, 1.0);
      if (sal >= 1) continue; // ya cobrada y desvanecida
      final op = Curves.easeOutCubic.transform(ent) *
          (1 - Curves.easeIn.transform(sal));
      final dx = -18 * Curves.easeIn.transform(sal);
      filas.add(Opacity(
        // v14.60 · LA CLAVE ESTABLE VIVE EN EL ENVOLTORIO — es el
        // nivel que la Columna empareja: sin ella, al marcharse una
        // fila cobrada el subtree de la siguiente RENACÍA (su state
        // — y la máquina de escribir a media frase — moría con él).
        // Con la clave en la Opacity, cada fila es SU elemento de
        // la primera letra al último cobro.
        key: ValueKey('cosecha-fila-$i'),
        opacity: op.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(dx, entraY),
          child: _FilaMotivo(
            llave: _llaves[i],
            frase: c.label,
            valor: c.sub,
            fuego: c.amount,
            naceMs: 0,
            colorRow: widget.colorFinal,
          ),
        ),
      ));
    }
    children.add(Positioned(
      top: widget.target.dy + 64,
      left: 24,
      right: 24,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 344),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: filas,
          ),
        ),
      ),
    ));

    // ── LA CANTIDAD EN VUELO (una cada vez — la de la fila actual).
    //    v14.62 · EL MOTOR, SIEMPRE EL MISMO — 'sitio' vuela DIRECTO
    //    de su fila al contador; 'tour' baja a la cuna y sube por
    //    SU Bézier. En ambos: el «+X» del bautismo (ChipPlusX), su
    //    estela, su luz de impacto — y NINGUNA llama (orden del
    //    Director: «sin el icono de la llama ese que has dibujado»). ──
    for (var i = 0; i < widget.chips.length; i++) {
      if (_despega[i] < 0) continue;
      final d = _despega[i];
      if (ms < d || ms > d + _kVuelo + 40) continue;
      final pos = _posLlama(i);
      if (pos == null) continue;
      final raw = ((ms - d) / _kVuelo).clamp(0.0, 1.0);

      // ══ EL MOTOR DEL TOUR, letra por letra ══
      final e = tourCurva(raw);
      final p = _vueloPos(e, pos, lienzo);
      // la estela del motor: una brasa cada 0.028 de progreso
      if (_spawn[i] < 0 || e - _spawn[i] > 0.028) {
        _spawn[i] = e;
        _estela.add(BrasaTour(p, ms / _tFin));
        if (_estela.length > 26) _estela.removeAt(0);
      }
      // el «+X» del motor: escala, resplandor y transmutación
      children.add(Positioned(
        left: p.dx,
        top: p.dy,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: Opacity(
            opacity: tourFadeChip(e),
            child: Transform.scale(
              scale: tourEscala(e),
              child: ChipPlusX(
                  glow: tourGlow(e),
                  amount: widget.chips[i].amount,
                  color: widget.colorFinal),
            ),
          ),
        ),
      ));
    }

    // ── v14.60 · LA LUZ DEL MOTOR — estela viva + onda de impacto
    //    por fila (la del tour: aura + anillos alrededor del número
    //    real, sobre el pozo de luz del velo). v14.62: en AMBOS
    //    trayectos — el motor es uno solo. ──
    if (_estela.isNotEmpty || _impactos > 0) {
      var luzActiva = -1.0;
      for (var i = 0; i < widget.chips.length; i++) {
        if (_aterriza[i] < 0) continue;
        final t = ((ms - _aterriza[i]) / _kLuz).clamp(-1.0, 1.0);
        if (t >= 0.0 && t < 1.0 && t > luzActiva) luzActiva = t;
      }
      if (_estela.isNotEmpty || luzActiva >= 0) {
        children.add(Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: LuzImpactoPainter(
                lightCenter: widget.target,
                embers: _estela,
                t: ms / _tFin,
                lightT: luzActiva < 0 ? -1.0 : luzActiva,
                vidaBrasa: 750 / _tFin, // 750 ms — la vida del tour
              ),
            ),
          ),
        ));
      }
    }

    // ── EL AURA FINAL (todo cobrado: la llama del contador respira) ──
    if (ms > _tCommit && ms < _tCommit + 700) {
      final a = ((ms - _tCommit) / 700).clamp(0.0, 1.0);
      final ring = 1 - (2 * a - 1).abs();
      children.add(Positioned(
        left: widget.target.dx - 34,
        top: widget.target.dy - 34,
        child: IgnorePointer(
          child: Opacity(
            opacity: (0.55 * ring).clamp(0.0, 1.0),
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: FColors.emberAt(0.67), width: 1),
                boxShadow: [
                  BoxShadow(color: FColors.flameAt(0.4), blurRadius: 16)
                ],
              ),
            ),
          ),
        ),
      ));
    }

    // ── EL PIE ──
    if (widget.pie != null && ms > 600 && ms < _tCommit + 400) {
      final op = ms < 900
          ? Curves.easeOut.transform((ms - 600) / 300)
          : (ms > _tCommit
              ? 1 -
                  Curves.easeIn.transform(
                      ((ms - _tCommit) / 400).clamp(0.0, 1.0))
              : 1.0);
      children.add(Positioned(
        bottom: 128,
        left: 24,
        right: 24,
        child: Center(
          child: IgnorePointer(
            child: Opacity(
              opacity: op.clamp(0.0, 1.0),
              child: Text(widget.pie!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 9.5,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w300,
                      color: Color(0xFF8A8A8A))),
            ),
          ),
        ),
      ));
    }

    return Stack(children: children);
  }
}

/// v14.59 · EL VELO CON POZO DE LUZ — oscurece la casa (la lista
/// flota sobre la penumbra) PERO el contador real queda al
/// descubierto: un pozo radial de luz alrededor del número, con su
/// borde difuminado. El rodillo (kBonusOdometer) rueda a la vista.
class _VeloPozo extends CustomPainter {
  final Offset centro;
  _VeloPozo({required this.centro});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radio = _radio(size);
    final shader = ui.Gradient.radial(
      centro,
      radio,
      [
        const Color(0x00050505),
        const Color(0x00050505),
        const Color(0xEB050505),
        const Color(0xEB050505)
      ],
      [0.0, 0.62, 1.0, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  double _radio(Size size) {
    // el pozo abraza el clúster del fuego (llama + número)
    final r = size.longestSide * 0.30;
    return math.max(92, r * 0.62);
  }

  @override
  bool shouldRepaint(_VeloPozo old) => old.centro != centro;
}

/// v14.60 · UNA FILA QUE SE ESCRIBE — la frase nace letra a letra
/// (la máquina de escribir del dictado: 24 ms por letra, cursor ámbar
/// que respira) y su «+N» aparece con un fade-in SOLO cuando la
/// frase terminó. El «+N» lleva la llave de su posición: el vuelo
/// nace de él (§5.2.4).
class _FilaMotivo extends StatefulWidget {
  final String frase;
  final String valor;
  final int fuego;

  /// la llave del «+N»: el vuelo nace de SU posición exacta.
  final Key? llave;

  /// ms desde el montaje de la lista en que ESTA fila empieza a
  /// escribirse (la secuencia estricta de la línea de tiempo).
  final int naceMs;

  /// v14.61 · §3.4 el color del «+N» de la fila — el del estado
  /// final del contador (el mismo que el chip que vuela: una sola
  /// operación visual coherente de la fila al contador).
  final Color? colorRow;
  const _FilaMotivo(
      {super.key, required this.frase,
      this.valor = '', this.fuego = 0, this.naceMs = 0, this.llave,
      this.colorRow});

  @override
  State<_FilaMotivo> createState() => _FilaMotivoState();
}

class _FilaMotivoState extends State<_FilaMotivo>
    with SingleTickerProviderStateMixin {
  String _escrito = '';
  bool _completa = false;
  late final AnimationController _nace = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));
  Timer? _t;

  @override
  void initState() {
    super.initState();
    // la máquina arranca con la fila YA en pantalla: cada fila MONTA
    // en su escalón de la línea de tiempo (quien la construye sólo
    // la añade cuando le toca) — la escritura nace con un aire de
    // 80 ms para que su fade-in respire antes de la primera letra.
    _t = Timer(Duration(milliseconds: widget.naceMs + 80), _escribir);
  }

  void _escribir() {
    if (!mounted) return;
    var i = 0;
    _t = Timer.periodic(const Duration(milliseconds: 24), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      i++;
      _escrito = widget.frase.substring(0, i.clamp(0, widget.frase.length));
      if (mounted) setState(() {});
      if (i >= widget.frase.length) {
        t.cancel();
        _completa = true;
        _nace.forward(); // el «+N» respira al terminar la frase
        if (mounted) setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _nace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // la frase escribiéndose — con su cursor ámbar
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: _escrito),
                    if (!_completa)
                      const WidgetSpan(
                          child: _CursorMaquina(),
                          alignment: PlaceholderAlignment.middle),
                  ]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 10.5,
                      letterSpacing: 2.6,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFFD4D4D4)),
                ),
                if (widget.valor.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(widget.valor,
                        style: const TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 9,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w300,
                            color: Color(0xFF6A6A6A))),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // v14.61 · §3.1 «Quiero que aparezca exclusivamente el
          // número de fuego» — la _LlamaMini que vivía aquí, junto
          // al «+N», murió por orden expresa del Director: NINGUNA
          // llama junto al número (ni en la fila ni en el vuelo).
          // EL «+N» — su llave viaja con él: el vuelo nace de aquí.
          FadeTransition(
            opacity: _nace,
            child: SizedBox(
              key: widget.llave,
              width: 46,
              child: Text('+${widget.fuego}',
                  textAlign: TextAlign.right,
                  // v14.61 · §3.4 el «+N» nace del color del estado
                  // FINAL — continuidad cromática con el contador.
                  style: TextStyle(
                      fontFamily: 'BebasNeue',
                      fontSize: 19,
                      letterSpacing: 1.6,
                      color: widget.colorRow ?? FColors.ember,
                      shadows: [
                        Shadow(
                            color: (widget.colorRow ?? FColors.ember)
                                .withValues(alpha: 0x59 / 255),
                            blurRadius: 10)
                      ])),
            ),
          ),
        ],
      ),
    );
  }
}

/// el cursor de la máquina de escribir: una barra ámbar que respira.
class _CursorMaquina extends StatefulWidget {
  const _CursorMaquina();
  @override
  State<_CursorMaquina> createState() => _CursorMaquinaState();
}

class _CursorMaquinaState extends State<_CursorMaquina>
    with SingleTickerProviderStateMixin {
  late final AnimationController _b = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 560))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _b.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _b,
      builder: (context, _) => Container(
        width: 2,
        height: 12,
        margin: const EdgeInsets.only(left: 2),
        color: FColors.emberAt(0.9)
            .withValues(alpha: 0.35 + 0.65 * _b.value),
      ),
    );
  }
}

// v14.62 · LA LLAMA MINI, SEPULTADA — la opción clásica que la
// llevaba («sube y desciende con SU llama») murió por orden del
// Director: «sin el icono de la llama ese que has dibujado». Nada
// en esta experiencia vuela ya como llama: sólo el «+X» del motor.
