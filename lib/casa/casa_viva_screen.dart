// ════════════════════════════════════════════════════════════════════
// FUEGO v10.0.0 «EL NAVEGANTE» · LA CASA VIVA
// ────────────────────────────────────────────────────────────────────
// La pantalla que ES el launcher: el web .85 entero, VERBATIM,
// sirviéndose desde 127.0.0.1 (sus rutas absolutas respiran), con el
// telar tejiendo el motor debajo.
//
// Aquí no se dibuja NADA de la .85 — la .85 se dibuja a sí misma.
// Esta pantalla solo le da vida, casa y verdad.
//
// v10.0.0: el servidor ya NO es de esta pantalla — es el SINGLETON
// GLOBAL (CasaServer.instance) que nace con la app: LA CARTA .85 y
// EL NAVEGANTE necesitan la casa servida ANTES de que la casa esté
// en pantalla. Aquí solo se instala el boot rico (el estado vivo del
// motor) y se abandona el servidor al partir: la casa no muere con
// la pantalla — la casa ES del proceso.
// ════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert' show jsonEncode;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../screens/escudo_screen.dart';
import '../services/crash_guard_service.dart';
import '../services/audio_fade_service.dart';
import '../services/feature_flags.dart';
import '../services/fire_service.dart';
import '../services/haptic_service.dart';
import '../services/navegante_service.dart';
import '../services/visual_prefs_service.dart';
import '../screens/pass_selection_screen.dart';
import '../theme/f_route.dart';
import '../liga/liga_cache.dart';
import '../screens/liga_screen.dart';
import 'amanecer.dart';
import 'brasa.dart';
import 'cosecha.dart'; // v14.57 · P4 · la cosecha cinemática
import '../screens/week_review_screen.dart';
import '../screens/rank_ceremony_screen.dart'; // v17.5.0 · P1 · el ascenso, reenganchado
import '../services/near_miss.dart';
import '../services/rank_service.dart';
import 'casa_bridge.dart';
import 'casa_estado.dart';
import 'sangre_result_velo.dart'; // v16.2.1 · F4.1 §1 · la vela del veredicto
import '../screens/peaje_screen.dart';
import 'casa_server.dart';
import 'casa_tour.dart';

import 'fire_ley_color.dart';
import '../widgets/wall_resist_flight.dart';
import '../ligareal/widgets/escudos_vela.dart' show Escudos;
import '../theme/fuego_tokens.dart';

/// v14.65 · §3 · EL OBSERVADOR DEL ATERRIZAJE — le dice a la casa
/// cuándo vuelve a ser la dueña de la pantalla (didPopNext): el
/// momento exacto en que EL PACTO termina y EL DESCUBRIMIENTO DEL
/// FUEGO debe nacer solo. Registrado en el MaterialApp (main.dart).
final RouteObserver<PageRoute> casaRouteObserver =
    RouteObserver<PageRoute>();

class CasaVivaScreen extends StatefulWidget {
  final FireService fire;

  /// v14.31 · EL TOUR DEL FUENTE SOBRE LA CASA — bautismo (viene del
  /// onboarding: el +5 vuela y luego las 8 tarjetas, y al acabar
  /// siguen EL ENEMIGO y EL PACTO) o repaso (primera apertura tras
  /// actualizar: las 8 tarjetas sobre la casa ya vivida, una vez).
  final CasaTourModo? tourModo;

  /// v14.38 · LA CASA DEL TIRÓN — la corona JAMÁS se funde sobre un
  /// velo negro: este callback dispara cuando el primer paint de
  /// verdad está confirmado (.home-wrap en el DOM y el velo alzado).
  /// Si la casa ya estaba lista al montarse, dispara en el primer
  /// frame — quien espera, espera CERO.
  final VoidCallback? onPrimeraPintura;

  const CasaVivaScreen(
      {super.key, required this.fire, this.tourModo, this.onPrimeraPintura});

  @override
  State<CasaVivaScreen> createState() => _CasaVivaScreenState();
}

/// v14.54 · EL GANCHO DEL VUELO PASIVO — el taller (vía el
/// puente) dispara el MISMO vuelo que un regreso real a la casa.
void Function()? casaVueloPasivoHook;


class _CasaVivaScreenState extends State<CasaVivaScreen>
    with WidgetsBindingObserver, RouteAware {
  late final CasaServer _server;
  late final CasaEstado _estado;
  late final CasaBridge _bridge;
  WebViewController? _controller;
  bool _ready = false;
  // v14.37 · EL VELO PACIENTE — el velo ya NO se alza con
  // onPageFinished (que solo dice «HTML cargado», no «PINTADO»):
  // la confirmación espera a que .home-wrap exista DE VERDAD en el
  // DOM (20 latidos de 300 ms, techo 6 s). El blanco tras «Su
  // solución» nació de un velo impaciente.
  bool _confirmandoPaint = false;
  int _paintGen = 0;
  Timer? _pushDebounce;
  Timer? _bootRetry;
  Timer? _despertar;
  Timer? _precalentarCanon;
  Timer? _precalentarLiga2;
  int _revividas = 0;
  bool _canonAbierto = false;
  // v13.12.0 «EL CIELO LIMPIO»: la home sin borde (batería, wifi,
  // reloj). Toda otra pantalla lo mantiene — deslizar desde arriba
  // la revela un instante (transitoria, como la de navegación).
  bool _bordePedido = false;

  // v13.5 · EL TECLADO QUE NO ROMPE — la altura real del IME (con
  // su animación) llega del nativo por fuego/teclado y viaja a la
  // casa como --fuego-teclado. La casa JAMÁS se re-organiza: solo
  // la rama de typing se alza con seda (padding, cero relayout).
  //
  // v13.17 · UN SOLO AMO, DOS ESCRITURAS — el Director reportó
  // «recuadro negro entre el teclado y la página» y «a veces baja
  // la pantalla y a veces no». Causa raíz: la v13.5 empujaba la
  // altura FOTOGRAMA A FOTOGRAMA (Android 11+ dispara insets por
  // cada frame de la animación del IME: 20-30 escrituras, cada una
  // re-marcando el objetivo de la transición CSS — la GPU perseguía
  // al teclado y el vuelo aterrizaba distinto cada vez). La nueva
  // ley: SALTO + ASIENTO. Al ABRIR: una sola escritura a la altura
  // APRENDIDA (la GPU vuela sola, .26s de seda). Cuando el IME
  // calla (insets quietos 140ms): UNA escritura exacta + aprendizaje
  // (persistido en el localStorage de la casa). Al CERRAR: cero
  // inmediato. Determinista, idéntico siempre, barato en cualquier
  // móvil — y el hueco del pliegue jamás enseña negro.
  static const _kCanalTeclado = MethodChannel('fuego/teclado');
  // v14.46 · el canal del VOLVER nativo (la carta → la casa).
  static const _kCanalVolver = MethodChannel('fuego/volver');
  // v14.64 · el canal del CAJÓN (la carta-guía de 0 pases → la casa):
  // despierta el cajón de apps con el mismo gesto de siempre.
  static const _kCanalCajon = MethodChannel('fuego/cajon');
  // v14.56 · el jardín de apps: los cambios de paquetes reales.
  static const _kCanalPaquetes = MethodChannel('fuego/paquetes');

  // v15.9 · EL CANAL DEL PEAJE DIRECTO — la carta-guía trae al
  // enemigo del cuarto intento: la casa abre su respiración YA.
  static const _kCanalPeajeDirecto =
      MethodChannel('com.fuego.launcher/peaje_directo');
  Timer? _tecladoT;
  int _tecladoH = -1;
  int _tecladoEscrito = -1; // el último valor que YA viajó a la casa
  int _tecladoAprendido = 0; // la altura aprendida para el salto

  // v14.31 · EL TOUR DEL FUENTE + EL VUELO DEL VOLVER. El Director
  // lo pidió tal cual el fuente («mismo código, mismas tarjetas,
  // mismas flechas, todo»): el DdpTourOverlay del fuente vive ahora
  // sobre la casa web .85, con sus anclas medidas del DOM real. Y el
  // WallResistFlightOverlay del fuente (gemelo del +5 del bautismo)
  // vuela el +N de la resistencia al VOLVER del pase — el patrón
  // neuro (no usar el pase → gano fuego) se ve y se paga al instante.
  static const _kTourVisto = 'tour.v1431.visto';
  CasaTourModo? _tourModo;
  bool _autoTourChequeado = false;
  CasaZonas? _zonas;
  bool _vueloResistActivo = false;

  // v14.52 · LOS VUELOS DE LA LEY DE LA HORA — el +N de las horas
  // sin móvil (al volver a la casa) y el de LA HORA DEL MONJE.
  bool _vueloPasivoActivo = false;
  bool _vueloPasivoNaciendo = false;
  bool _vueloMonjeActivo = false;
  bool _vueloMonjeNaciendo = false;
  // v14.46 · la ESPERA del vuelo (la casa volviendo a su hogar):
  // separada del montaje — un rebuild ajeno jamás pinta el chip
  // sobre una pantalla que aún no es la home.
  bool _vueloNaciendo = false;
  // v14.33 · EL AMANECER: la cosecha congelada y su ritual.
  bool _amanecerAbierto = false;

  /// v14.57 · P4 · LA RECOMPENSA, A TU GUSTO — 'clasica' (la
  /// brasa que vuela) o 'cinematica' (la lista de motivos con su
  /// llama viajando al contador, fila a fila). Elige el Director
  /// en AJUSTES · VISUAL; se lee al nacer y en cada ritual.
  bool _recompensaCinematica = false;
  Future<void> _leerRecompensaModo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString('fuego.recompensa.modo') ?? 'clasica';
      if (_recompensaCinematica != (v == 'cinematica')) {
        _recompensaCinematica = v == 'cinematica';
      }
    } catch (_) {}
  }
  bool _teniaAmanecer = false;
  // v17.5.0 · P1 · LA CEREMONIA DE ASCENSO, REENGANCHADA — su
  // disparo vivía en el HomeScreen nativo que murió con la .85
  // (v14.49 reenganchó así EL RITUAL DE LA SEMANA; el ascenso quedó
  // encolado PARA SIEMPRE sin consumidor: cruzas umbral, se sella,
  // y el teatro jamás se proyecta). Mismo patrón, mismo orden del
  // canon: la identidad PRIMERO; la cosecha, después.
  bool _ceremoniaAscensoEnVuelo = false;
  DateTime _ascensoUltimaMirada = DateTime.fromMillisecondsSinceEpoch(0);

  /// v17.5.0 · P1 — si hay un ascenso encolado (RankService), se
  /// proyecta su ceremonia sobre la casa (CeremonyRoute, como el
  /// original v4.9.0). Cortesías del canon: nada compite con el
  /// bautismo ni con el amanecer; la cosecha tiene su sala; la
  /// celebración variable manda; 30 s de freno entre miradas.
  Future<void> _armarCeremoniaAscenso() async {
    if (!mounted || _ceremoniaAscensoEnVuelo) return;
    if (_ritualSemanaEnVuelo) return; // la cosecha tiene la sala
    if (widget.tourModo != null || _tourModo != null) return; // el bautismo es sagrado
    if (_amanecerAbierto || widget.fire.amanecerPendiente) return;
    final ahora = DateTime.now();
    if (ahora.difference(_ascensoUltimaMirada).inSeconds < 30) return;
    _ascensoUltimaMirada = ahora;
    final fire = widget.fire;
    if (fire.pendingCelebration != null) return; // cortesía RPE
    final pending = RankService.instance.pendingCeremony;
    if (pending == null || pending < 0 || pending >= kFireRanks.length) return;
    final rank = kFireRanks[pending];
    final seal = RankService.instance.sealDateFor(rank.name);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('onboarding_completed') != true) return;
      // la casa asienta su vestido (como el tour): el cine no abre
      // sobre un velo a medio caer.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted || _ritualSemanaEnVuelo ||
          _amanecerAbierto || fire.amanecerPendiente) return;
      _ceremoniaAscensoEnVuelo = true;
      await Navigator.of(context).push(CeremonyRoute(
        builder: (_) => RankCeremonyScreen(
          data: RankCeremonyData(
            rankName: rank.name,
            rankLine: rank.line,
            rankColor: Color(rank.colorValue),
            sealDate: seal != null ? RankService.sealShortFormat(seal) : '',
            isLegend: rank.name == 'LEYENDA',
            flameSeed: fire.effectiveFlameSeed,
            crownColor: fire.flameCrownColor,
            midColor: fire.flameMidColor,
            coreColor: fire.flameCoreColor,
            emberColor: fire.flameParticleColor,
          ),
          onConcluded: () => RankService.instance.consumePendingCeremony(),
        ),
      ));
      _ceremoniaAscensoEnVuelo = false;
    } catch (_) {
      _ceremoniaAscensoEnVuelo = false;
    }
  }

  // v14.49 · EL RITUAL DE LA SEMANA — el cine de los lunes (la
  // cosecha que la semana cerró) vuelve a la casa: su disparo vivía
  // en el HomeScreen nativo que murió con la .85 (código huérfano).
  bool _ritualSemanaChequeado = false;
  bool _ritualSemanaEnVuelo = false;

  /// v14.49 · EL RITUAL DE LA SEMANA — el cine de los lunes
  /// («LA SEMANA EN EL FUEGO», el original v4.9.0) vuelve a la
  /// casa: si la semana cerró con fuego ganado y el ritual no se ha
  /// visto, se proyecta sobre la casa (CeremonyRoute, como el
  /// original). Orden honesto: después del bautismo, después del
  /// amanecer — la cosecha diaria cobra PRIMERO.
  Future<void> _armarRitualSemana() async {
    if (_ritualSemanaChequeado || _ritualSemanaEnVuelo) return;
    if (_ceremoniaAscensoEnVuelo) return; // v17.5.0 · P1: el ascenso tiene la sala
    if (!mounted) return;
    if (widget.tourModo != null || _tourModo != null) return;
    if (_amanecerAbierto || widget.fire.amanecerPendiente) return;
    final snap = widget.fire.weekSnapshot;
    if (snap == null || widget.fire.weekReviewSeen) return;
    if (((snap['fire'] as num?) ?? 0) <= 0) return;
    _ritualSemanaChequeado = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('onboarding_completed') != true) return;
      // la casa asienta su vestido (como el tour): el cine no abre
      // sobre un velo a medio caer.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted || _amanecerAbierto || widget.fire.amanecerPendiente) {
        return;
      }
      _ritualSemanaEnVuelo = true;
      var espejoYaAbierto = false;
      await Navigator.of(context).push(CeremonyRoute(
        builder: (_) => WeekReviewScreen(
          data: _datosSemana(snap),
          onSeen: () => widget.fire.markWeekReviewSeen(),
          // v14.54 · LA PUERTA AL ESPEJO — al cerrar la review, la
          // casa abre la película del foco (deep-link del telar).
          onEspejo: () {
            espejoYaAbierto = true;
            _abrirEspejo();
          },
        ),
      ));
      _ritualSemanaEnVuelo = false;
      // v17.6.0 · EL ESPEJO SE REPRODUCE SOLO (orden del Director): al
      // cerrarse la review del cierre de semana, la película del foco
      // nace sin esperar a que la pidan — si el usuario no la abrió ya
      // con su enlace, la casa camina a ella.
      if (mounted && !espejoYaAbierto) {
        try {
          final b = _bridgeOrNull;
          if (b != null) unawaited(b.abrirEspejo());
        } catch (_) {}
      }
    } catch (_) {
      _ritualSemanaEnVuelo = false;
    }
  }

  /// v14.54 · ABRIR EL ESPEJO — la review se cierra y la casa
  /// camina a la película del foco. El dato ya está sembrado: el
  /// motor empuja mirrorWeek en cada verdad.
  void _abrirEspejo() {
    try {
      Navigator.of(context).maybePop();
    } catch (_) {}
    final b = _bridgeOrNull;
    if (b == null) return;
    try {
      unawaited(b.abrirEspejo());
    } catch (_) {}
  }

  /// Los datos del cine — el mismo contrato del original (tomado
  /// del snapshot congelado por _captureWeekSnapshotIfClosing).
  WeekReviewData _datosSemana(Map<String, dynamic> snap) {
    final fire = widget.fire;
    final rank = RankService.rankFor(fire.streakDays) ?? kFireRanks.first;
    final seal = RankService.instance.sealDateFor(rank.name);
    const meses = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
    ];
    final weekStartMs = (snap['weekStart'] as num?)?.toInt() ?? 0;
    var rango = '';
    if (weekStartMs > 0) {
      final start = DateTime.fromMillisecondsSinceEpoch(weekStartMs);
      final end = start.add(const Duration(days: 6));
      rango = '${start.day}–${end.day} ${meses[start.month - 1]}';
    }
    return WeekReviewData(
      weekFire: (snap['fire'] as num?)?.toInt() ?? 0,
      wallsResisted: (snap['walls'] as num?)?.toInt() ?? 0,
      cleanDays: (snap['cleanDays'] as num?)?.toInt() ?? 0,
      streakDays: (snap['streak'] as num?)?.toInt() ?? 0,
      rankName: rank.name,
      rankColor: Color(rank.colorValue),
      sealDate: seal != null ? RankService.sealShortFormat(seal) : '',
      flameSeed: fire.effectiveFlameSeed,
      crownColor: fire.flameCrownColor,
      midColor: fire.flameMidColor,
      coreColor: fire.flameCoreColor,
      emberColor: fire.flameParticleColor,
      dateRangeLabel: rango,
      nearMiss: WeekNearMiss.forWeek(
        cleanDays: (snap['cleanDays'] as num?)?.toInt() ?? 0,
        brasaEarned: (snap['brasa'] as bool?) ?? false,
      ),
    );
  }

  /// v14.31 · EL AUTO-ARMADO DEL REPASO — una sola vez por
  /// instalación: quien ACTUALIZA ya pasó su bautismo, pero el tour
  /// del fuente también es suyo. Si ya lo vio (flag sellado por el
  /// propio tour al terminar), jamás vuelve a nacer solo.
  Future<void> _armarTourSiPendiente() async {
    if (_autoTourChequeado) return;
    _autoTourChequeado = true;
    if (widget.tourModo != null) return; // el bautismo manda
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool('onboarding_completed') != true) return;
      if (prefs.getBool(_kTourVisto) == true) return;
      // Un aire al velo de r105 (la home asienta su vestido): el
      // host del tour espera por sí solo a que la home viva.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      setState(() => _tourModo = CasaTourModo.repaso);
    } catch (_) {}
  }

  /// v14.31 · EL VUELO DEL VOLVER — la ley del fuente pagó la
  /// resistencia (pendingWallResist) y su vuelo nace AQUÍ: mide el
  /// número real de la casa y el build pinta el overlay del fuente.
  ///
  /// v14.46 · EL VUELO NACE EN CASA, DE VERDAD — la denuncia del
  /// Director: «el fuego que sube no va hacia el número real… va
  /// más abajo o más a la izquierda». LA CAUSA: el vuelo nacía en
  /// el INSTANTE del VOLVER/CANCELAR — con la casa mostrando la
  /// hoja de pases (la home DESMONTADA del DOM): las zonas caían a
  /// las viejas (o al fallback) y el chip volaba sobre una pantalla
  /// donde el número NO ESTÁ, mientras la casa transitaba debajo
  /// (jank a la vez). HOY la coreografía es la del tour: (1) la
  /// casa VUELVE A SU HOGAR (cadena de botones reales si hacía
  /// falta), (2) se ESPERA a que la home viva de verdad, (3) las
  /// zonas se miden FRESCAS sobre la home asentada, y SOLO ENTONCES
  /// el chip nace y vuela — llega EXACTO al número, con la casa
  /// quieta debajo (máxima fluidez) y el móvil vibrando al sumarse.
  Future<void> _nacerVueloResist() async {
    if (_vueloResistActivo || _vueloNaciendo) return;
    final premio = widget.fire.pendingWallResist;
    if (premio == null || premio <= 0) return;
    _vueloNaciendo = true; // antes del await: una sola vez
    final c = _controller;
    if (c != null) {
      // (1)+(2) · LA CASA EN SU HOGAR — el número tiene que ESTAR
      // en pantalla antes de que el chip despegue hacia él.
      await _asegurarHomeViva(c);
      if (!mounted) return;
    }
    // v17.8.0 · SIEMPRE FRESCAS Y ESTABLES — el blanco se mide
    // dos veces hasta asentar (mandato §4): el chip aterriza en
    // el número REAL, no en donde estaba hace un latido.
    var zonas = await _medirZonasEstables(c);
    zonas ??= _zonas;
    if (!mounted) {
      _vueloNaciendo = false;
      return;
    }
    // LA HOME ESTÁ, LAS ZONAS SON FRESCAS: el chip despega.
    setState(() {
      _zonas = zonas;
      _vueloNaciendo = false;
      _vueloResistActivo = true;
    });
  }

  /// v14.54 · EL TALLER PIDE VER EL VUELO — mismas horas de
  /// prueba, misma Bézier, mismo rodillo (la sim del motor pone
  /// las horas; el vuelo es EL MISMO código del regreso real).
  Future<void> _vueloPasivoDesdeTaller() async {
    if (!mounted) return;
    final c = _controller;
    if (c != null) await _asegurarHomeViva(c);
    if (!mounted) return;
    _nacerVueloPasivo();
  }

  /// v14.52 · EL VUELO DE LAS HORAS — la casa vuelve del segundo
  /// plano con horas sin móvil acumuladas: la home se asegura, las
  /// zonas se miden frescas y el «+N · HORAS SIN MÓVIL» vuela la
  /// Bézier del tour hasta EL NÚMERO REAL (orden del Director: la
  /// misma animación del +5, con el número de horas como +N).
  Future<void> _nacerVueloPasivo() async {
    if (_vueloPasivoActivo || _vueloPasivoNaciendo) return;
    final horas = widget.fire.passiveHorasPendientes;
    if (horas < 1) return;
    _vueloPasivoNaciendo = true;
    final c = _controller;
    if (c != null) {
      await _asegurarHomeViva(c);
      if (!mounted) {
        _vueloPasivoNaciendo = false;
        return;
      }
    }
    // v17.8.0 · SIEMPRE FRESCAS Y ESTABLES (mandato §4 · ver
    // _medirZonasEstables): el blanco asentado antes de volar.
    var zonas = await _medirZonasEstables(c);
    if (!mounted) {
      _vueloPasivoNaciendo = false;
      return;
    }
    zonas ??= _zonas;
    if (!mounted) {
      _vueloPasivoNaciendo = false;
      return;
    }
    setState(() {
      _zonas = zonas;
      _vueloPasivoNaciendo = false;
      _vueloPasivoActivo = true;
    });
  }

  /// v14.52 · EL VUELO DE LA HORA DEL MONJE — el bloque completado
  /// en la casa web espera su cobro (fire.monkHoraPendiente): el
  /// chip «LA HORA DEL MONJE · N MIN · +N» vuela al número y el
  /// rodillo rueda la verdad al aterrizar.
  Future<void> _nacerVueloMonje() async {
    if (_vueloMonjeActivo || _vueloMonjeNaciendo) return;
    final hora = widget.fire.monkHoraPendiente;
    if (hora == null) return;
    _vueloMonjeNaciendo = true;
    final c = _controller;
    if (c != null) {
      await _asegurarHomeViva(c);
      if (!mounted) {
        _vueloMonjeNaciendo = false;
        return;
      }
    }
    // v17.8.0 · SIEMPRE FRESCAS Y ESTABLES (mandato §4 · ver
    // _medirZonasEstables): el blanco asentado antes de volar.
    var zonas = await _medirZonasEstables(c);
    if (!mounted) {
      _vueloMonjeNaciendo = false;
      return;
    }
    zonas ??= _zonas;
    if (!mounted) {
      _vueloMonjeNaciendo = false;
      return;
    }
    setState(() {
      _zonas = zonas;
      _vueloMonjeNaciendo = false;
      _vueloMonjeActivo = true;
    });
  }

  /// v14.52 · EL COBRO DE LAS HORAS — el vuelo aterrizó: la ley de
  /// la hora se cobra de verdad (el número ya rodó su verdad).
  Future<void> _commitVueloPasivo() async {
    await widget.fire.cobrarPasivoPendiente();
    final b = _bridgeOrNull;
    if (b != null) {
      try {
        await b.pushEstado();
      } catch (_) {}
    }
  }

  /// v14.52 · EL COBRO DE LA HORA DEL MONJE — aterrizó el chip: el
  /// bloque se paga entero (fuego con tope, minutos, racha, forja).
  Future<void> _commitVueloMonje() async {
    await widget.fire.landMonkHora();
    final b = _bridgeOrNull;
    if (b != null) {
      try {
        await b.pushEstado();
      } catch (_) {}
    }
    await esperarNumeroCasa(_controller, widget.fire.intensity);
  }

  /// v14.46 · LA HOME, VIVA Y EN PANTALLA — devuelve true cuando la
  /// casa muestra su home de verdad (`.home-wrap` con altura real).
  /// Si no la muestra, la lleva: primero el deep-link del mapa,
  /// luego la cadena de vueltas reales de la v14.45 (botones ATRÁS
  /// piso a piso). Techo 3,6 s: la casa manda, pero el vuelo no
  /// espera para siempre.
  static const _kHomeVivaJs =
      "(function(){try{var h=document.querySelector('.home-wrap');"
      "return(h&&h.offsetHeight>100)?'1':'0'}catch(e){return'0'}})()";

  Future<bool> _asegurarHomeViva(WebViewController c) async {
    Future<String> viva() async {
      try {
        final r = await c.runJavaScriptReturningResult(_kHomeVivaJs);
        var s = r.toString();
        if (s.startsWith('"') && s.endsWith('"')) {
          s = s.substring(1, s.length - 1);
        }
        return s.trim();
      } catch (_) {
        return '0';
      }
    }

    // ¿Ya está en casa? El camino feliz: ni un milisegunto perdido.
    if (await viva() == '1') return true;
    // La vuelta: deep-link primero, cadena real de respaldo (la
    // ley v14.45 — la casa vuelve de verdad, piso a piso).
    try {
      await c.runJavaScript(
          "try{var __fv=(window.__FuegoNav?window.__FuegoNav('home'):null);"
          "if(__fv!=='ok'){window.__fuegoGoHome&&window.__fuegoGoHome()}"
          "}catch(e){}");
    } catch (_) {}
    final t0 = DateTime.now();
    while (DateTime.now().difference(t0) <
        const Duration(milliseconds: 3600)) {
      await Future<void>.delayed(const Duration(milliseconds: 130));
      if (await viva() == '1') return true;
    }
    return false;
  }

  /// v17.8.0 · LAS ZONAS, ESTABLES (mandato §4 — «el +X no viaja al
  /// número»): el vuelo medía su blanco UNA vez al nacer — si la
  /// home aún asentaba (el ancho del número sin congelar, la fuente
  /// cargando), el chip aterrizaba donde el número YA NO ESTÁ. Aquí
  /// la medida sólo se acepta cuando DOS lecturas separadas devuelven
  /// la MISMA geometría del dígito y la llama (la ley del
  /// asentamiento de r87 aplicada al blanco del vuelo). Con el
  /// congelado inmediato de r129 la home asienta en milisegundos: el
  /// coste habitual es UNA relectura de 140 ms.
  Future<CasaZonas?> _medirZonasEstables(WebViewController? c) async {
    if (c == null) return null;
    CasaZonas? candidata;
    for (var i = 0; i < 16; i++) {
      final z = await CasaZonas.medir(c);
      if (z != null) {
        if (candidata != null && _mismaGeometriaZonas(candidata, z)) {
          return z;
        }
        candidata = z;
      }
      await Future<void>.delayed(const Duration(milliseconds: 140));
      if (!mounted) return candidata;
    }
    // La casa no asentó a tiempo: mejor una medida tardía que el
    // fallback fijo de esquina (mide dónde está el número AHORA).
    return candidata;
  }

  /// v17.8.0 · tolerancia de 1 px entre dos lecturas del blanco.
  bool _mismaGeometriaZonas(CasaZonas a, CasaZonas b) {
    bool eq(Rect x, Rect y) =>
        (x.left - y.left).abs() <= 1 &&
        (x.top - y.top).abs() <= 1 &&
        (x.width - y.width).abs() <= 1 &&
        (x.height - y.height).abs() <= 1;
    return eq(a.fireDigit, b.fireDigit) && eq(a.flame, b.flame);
  }

  /// v14.32 · EL PEAJE DEL CUARTO INTENTO VUELVE — el fuente (v6.8.2
  /// EL AMANECER) lo cobraba cuando los pases del día se acababan y el
  /// Director intentaba abrir una enemiga: la misma respiración de 45 s
  /// con háptica por fase, el minuto de uso con su atardecer a T-30 s y
  /// la expulsión con contabilidad honrada. La migración a la casa web
  /// lo dejó fuera del camino vivo (no fue decisión de producto: fue un
  /// olvido de la mudanza) — hoy vuelve, tal cual el fuente.
  ///
  /// v16.1.2 · LA PUERTA DEL PEAJE DIRECTO (auditoría adversarial
  /// H3/H4): antes este punto empujaba PeajeScreen SIN mirar NADA —
  /// ni monje, ni pase vivo (¡aunque la carta acabara de conceder!),
  /// ni tregua, ni canUsePass — y el peaje cobraba −10 siempre. Ahora
  /// replica EXACTAMENTE el orden de decisión del cajón
  /// (app_drawer_screen): monje → pase vivo (Dart ∪ nativo,
  /// doppelpass curado) → tregua → canUsePass (PassSelection) → peaje.
  /// Un guard de reentrada evita el doble push simultáneo (web onPeje
  /// + PEAJE_DIRECTO = −10×2).
  bool _peajeEnPantalla = false;

  Future<void> _abrirPeaje(String label, String pkg) async {
    if (!mounted) return;
    if (pkg.isEmpty) return;
    if (_peajeEnPantalla) return; // nadie respira dos veces
    final fire = widget.fire;
    if (fire.monkModeActive) return; // el monje manda (como el cajón)
    // v16.1.2 (revisión E4): el candado antidoble abraza TODO el
    // cuerpo — también la rama PassSelection (un web onPeje durante
    // la selección apilaba una segunda pantalla = doble pase).
    _peajeEnPantalla = true;
    try {
      final paseVivo =
          fire.isPassActive || await AudioFadeService.isPassActiveNative();
      // v16.1.2 (revisión E3): el await cruza un posible desmonte.
      if (!mounted) return;
      if (paseVivo) {
        AudioFadeService.setPeajeMode(true);
        await AudioFadeService.grantPassAndOpen(pkg);
        AudioFadeService.setPeajeMode(false);
        return;
      }
      if (fire.treguaActiva) {
        // v15.9.2 · LA TREGUA: abre directo, sin pase y sin fuego.
        // v17.7.2 · LA UNIDAD DE LA TREGUA (auditoría economía #4):
        // antes 5*60*60 — el nativo lo interpreta en MINUTOS:
        // 18.000 min = 12,5 DÍAS de pase universal (documentado como
        // «decisión pendiente» desde v16.1.2). La tregua abre la app
        // mientras viva SU banco: el pase dura exactamente lo que
        // queda de banco (mín. 1 min, máx. el tope de 1 h).
        final bancoMin =
            (fire.treguaMsDisponible / 60000).ceil().clamp(1, 60);
        await AudioFadeService.grantPassAndOpen(pkg, bancoMin);
        return;
      }
      if (fire.canUsePass) {
        final minutes = await Navigator.of(context).push<int>(
          FadeRoute(builder: (_) => PassSelectionScreen(appName: label)),
        );
        if (minutes == null || minutes < 0 || !mounted) return;
        AudioFadeService.setPeajeMode(true);
        await fire.onPassUsed(minutes, appPackage: pkg);
        final abierta = await AudioFadeService.grantPassAndOpen(pkg, minutes);
        if (!abierta) {
          // v17.8.0 · COBRO SIN ENTREGA, CURADO TAMBIÉN AQUÍ (auditoría
          // adversarial P1): esta puerta cobraba el pase y ABRÍA sin
          // mirar el resultado — si la app no abrió (LAUNCH_ERROR
          // nativo, ya con su rollback), el fuego cobrado vuelve
          // ÍNTEGRO (el mismo contrato de armarPase de la casa web:
          // nunca se cobra un pase que no entregó).
          fire.refundPass(minutes);
        }
        AudioFadeService.setPeajeMode(false);
        return;
      }
      await Navigator.of(context).push(
        FadeRoute(
            builder: (_) => PeajeScreen(appName: label, appPackage: pkg)),
      );
    } finally {
      _peajeEnPantalla = false;
    }
  }

  /// v15.9 · EL PEAJE DIRECTO (pull) — la carta-guía pudo llegar con
  /// el motor aún arrancando (invokeMethod sin listener): al respirar
  /// se pregunta SIEMPRE; el consumo es atómico (nadie abre dos).
  Future<void> _drenarPeajeDirecto() async {
    if (!mounted) return;
    try {
      final duo = await const MethodChannel('com.fuego.launcher/peaje_alarm')
          .invokeMethod<List<dynamic>>('consumirPeajeDirecto');
      if (duo != null && duo.length >= 2) {
        final pkg = duo[0].toString();
        final label = duo[1].toString();
        if (pkg.isNotEmpty) _abrirPeaje(label, pkg);
      }
    } catch (_) {}
  }

  /// v14.32 · el dueño único recibe las zonas del tour: las anclas y el
  /// proxy del número se montan AQUÍ (y SOLO aquí).
  void _recibeZonasTour(CasaZonas z) {
    if (!mounted) return;
    setState(() => _zonas = z);
  }

  /// v14.33 · EL COBRO DEL AMANECER: la cinemática clavó su rodillo
  /// final — la cosecha congelada se paga AHÍ (relevo invisible: el
  /// número de la casa toma el relevo del rodillo) y la verdad viaja.
  Future<void> _cobrarAmanecer() async {
    await widget.fire.landAmanecer();
    final b = _bridgeOrNull;
    if (b != null) {
      try {
        await b.pushEstado();
      } catch (_) {}
    }
  }

  /// v14.39 · EL PAGO DEL +5 CON RELEVO — el vuelo del bautismo
  /// cobra su bonus y NO suelta el rodillo hasta que el número de
  /// la casa ya dice la verdad nueva (pagar → empujar → esperar).
  Future<void> _pagarBienvenidoConRelevo() async {
    await widget.fire.landWelcomeBonus();
    final b = _bridgeOrNull;
    if (b != null) {
      try {
        await b.pushEstado();
      } catch (_) {}
    }
    await esperarNumeroCasa(_controller, widget.fire.intensity);
  }

  /// v14.46 · EL ESCALÓN VISUAL DEL SIMULACRO — la cosecha ya vive
  /// congelada y la casa ya vuelve a su hogar: AQUÍ se espera a la
  /// home de verdad (techo 4 s), se miden zonas FRESCAS (la gota
  /// nace EN la llama) y — si la gota no pudiera nacer — el ritual
  /// se abre DIRECTO. El botón de SIMULAR nunca más sale mudo: el
  /// Director SIEMPRE ve el fuego de ayer sumándose al suyo.
  Future<void> _blindarAmanecerSimulado() async {
    final c = _controller;
    if (c != null) {
      await _asegurarHomeViva(c);
      if (!mounted) return;
    }
    // v17.8.0 · zonas frescas Y ESTABLES (mandato §4 · ver
    // _medirZonasEstables): la gota nace EN la llama real.
    var zonas = await _medirZonasEstables(c);
    if (!mounted) return;
    if (zonas != null) {
      setState(() => _zonas = zonas);
      return; // la gota nace EN la llama (su ley de siempre).
    }
    // LA GOTA NO PUEDE NACER (zonas imposibles): el ritual DIRECTO —
    // que el fuego se vea sumarse, que no quede un botón mudo.
    if (widget.fire.amanecerPendiente) {
      setState(() => _amanecerAbierto = true);
    }
  }

  /// v14.39 · EL CIERRE CON RELEVO — el ritual del amanecer termina:
  /// antes de retirar la cinemática se espera (techo 1,6 s) a que el
  /// número real de la casa muestre el total cobrado. El rodillo no
  /// suelta la verdad hasta que la verdad ya está pintada.
  Future<void> _cerrarAmanecerConRelevo() async {
    final c = _controller;
    if (c != null) {
      await esperarNumeroCasa(c, widget.fire.intensity);
    }
    if (!mounted) return;
    setState(() => _amanecerAbierto = false);
  }

  /// v14.31 · El commit del vuelo: pagar el premio real y refrescar
  /// el número de la casa YA (sin debounce — relevo invisible).
  Future<void> _commitVueloResist() async {
    await widget.fire.landWallResist();
    final b = _bridgeOrNull;
    if (b != null) {
      try {
        await b.pushEstado();
      } catch (_) {}
    }
  }

  /// v14.65 · §3 · LA SUSCRIPCIÓN DEL ATERRIZAJE — la casa escucha
  /// su propia ruta para saber cuándo vuelve a ser la dueña (didPopNext).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ruta = ModalRoute.of(context);
    if (ruta is PageRoute) {
      casaRouteObserver.subscribe(this, ruta);
    }
  }

  /// v14.65 · §3 · EL ATERRIZAJE — la pantalla que vivía encima se
  /// cerró y la casa vuelve al frente. Si EL PACTO acaba de
  /// completarse, la bandera del bautismo cae y EL DESCUBRIMIENTO
  /// DEL FUEGO nace en el mismo aliento (su gancho escanera()).
  @override
  void didPopNext() {
    _aplicarBanderaBautismo();
  }

  /// v14.65 · §3 · LA BANDERA DEL BAUTISMO — mientras el onboarding
  /// vive (tour de 9 tarjetas, EL ENEMIGO, EL PACTO), la casa web
  /// lleva la clase 'fuego-tour-vivo' y el descubrimiento calla
  /// (r117 la respeta en serena()). Al completarse el bautismo, la
  /// bandera cae y el halo nace SOLO: «sin que el usuario tenga que
  /// buscarlo manualmente». Sobrevive a cierres y reaperturas (se
  /// re-aplica en cada carga y en cada resume; el «visto» del
  /// descubrimiento vive en el localStorage de la casa, persistido).
  Future<void> _aplicarBanderaBautismo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completo = prefs.getBool('onboarding_completed') ?? false;
      await _js(
        'document.documentElement.classList.toggle("fuego-tour-vivo",'
        ' ${completo ? 'false' : 'true'});'
        'try{window.__fuegoDescubrimiento&&'
        'window.__fuegoDescubrimiento.escanear();}catch(e){}',
      );
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    casaVueloPasivoHook = _vueloPasivoDesdeTaller;
    casaRefrescaRecompensa = () { _leerRecompensaModo(); };
    // v14.58 · los gustos nuevos de VISUAL y el taller inmediato
    casaRefrescaDesbloqueo = _leerDesbloqueoVuelo;
    casaRefrescaNotifVuelo = _leerNotifVuelo;
    casaSimVueloPasivo = (_) { _vueloPasivoDesdeTaller(); };
    WidgetsBinding.instance.addObserver(this);
    _estado = CasaEstado(fire: widget.fire, onPhotoChanged: (_) {});
    // v10.0.0: el servidor es de la APP (singleton global); la pantalla
    // solo instala su boot rico y lo arranca si nadie lo hizo aún.
    _server = CasaServer.instance;
    _server.installBoot(_buildBoot);
    // v14.31 · el modo del tour (bautismo lo trae el onboarding;
    // repaso lo arma el auto-armado tras la primera carga).
    _tourModo = widget.tourModo;
    _leerRecompensaModo();
    _leerDesbloqueoVuelo();
    _leerNotifVuelo();
    _start();
  }

  // v14.37 · EL TOUR LLEGA, NO RENACE — la casa montada bajo la
  // corona nace con tourModo null (solo carga y pinta); cuando la
  // corona se funde, el tour llega AQUÍ: la MISMA casa (mismo
  // controlador, misma textura) lo recibe encima. Sin esto el tour
  // sería ignorado — el initState solo lee el parámetro una vez.
  @override
  void didUpdateWidget(CasaVivaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tourModo != oldWidget.tourModo) {
      _tourModo = widget.tourModo;
    }
  }


  /// v14.59→14.62 · EL TRAYECTO DE LA NOTIFICACIÓN DEL FUEGO — la
  /// notificación (El Amanecer, «la de fútbol») tiene SU PROPIO
  /// selector en VISUAL: 'sitio' (v14.62 · DESDE SU LUGAR: vuela
  /// directo de su fila al contador, SIN llama — la preferencia
  /// subrayada del Director: «No, quiero que sea así») o 'tour'
  /// (el recorrido del Tour Spotlight desde abajo). El valor legado
  /// 'arriba' migra a 'sitio' (su pariente directo).
  String _notifTrayecto = 'sitio';
  Future<void> _leerNotifVuelo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString('fuego.notif.vuelo');
      if (!mounted) return;
      setState(() => _notifTrayecto = v == 'tour' ? 'tour' : 'sitio');
    } catch (_) {}
  }

  /// v14.58→14.62 · EL VUELO DEL DESBLOQUEO Y DEL VOLVER — 'tour' =
  /// LA MISMA animación del Tour Spotlight (el gemelo del +5 del
  /// bautismo: nace ABAJO en el centro y sube al número);
  /// 'arriba' (por defecto) = RESTAURADA: nace ARRIBA de la
  /// pantalla y desciende al número — la animación que el Director
  /// amaba («salía desde arriba de la pantalla hacia el número»).
  /// El MISMO motor en ambos, sólo cambia el nacimiento. Aplica a
  /// la recompensa por desbloquear el móvil (horas sin móvil) y al
  /// VOLVER de los pases (v14.62, orden del Director: «eso tanto
  /// para cuando le das a volver a pases... como cuando
  /// desbloqueas el móvil»). La elige el Director en AJUSTES ·
  /// VISUAL y se persiste.
  bool _desbloqueoTour = false;
  Future<void> _leerDesbloqueoVuelo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString('fuego.desbloqueo.vuelo');
      if (!mounted) return;
      setState(() => _desbloqueoTour = v == 'tour');
    } catch (_) {}
  }

  /// v14.57 · P4 · EL RITUAL QUE TOCA — la brasa clásica o la
  /// cosecha cinemática, según la elección de AJUSTES · VISUAL.
  /// v14.61 · §3.4 — el ritual conoce el COLOR DEL ESTADO FINAL:
  /// el número que viaja nace ya del color que el contador tendrá
  /// al integrarlo (ley real de colores, sin cambios bruscos).
  Widget _ritualGanancia({
    required List<BrasaChipData> chips,
    required int fromValue,
    required Offset target,
    Rect? flame,
    String? titulo,
    String? pie,
    required Future<void> Function() onCommit,
    required VoidCallback onDone,
  }) {
    final premio = chips.fold<int>(0, (s, c) => s + c.amount);
    final color = FireLeyColor.delTotal(
        fromValue, premio, ley: _zonas?.nLey ?? 'mixto');
    if (_recompensaCinematica) {
      return CosechaCinematica(
        chips: chips,
        fromValue: fromValue,
        target: target,
        casa: _controller,
        titulo: titulo,
        pie: pie,
        colorFinal: color,
        onCommit: onCommit,
        onDone: onDone,
      );
    }
    return BrasaFlight(
      chips: chips,
      fromValue: fromValue,
      target: target,
      flame: flame,
      casa: _controller,
      titulo: titulo,
      pie: pie,
      colorFinal: color,
      onCommit: onCommit,
      onDone: onDone,
    );
  }

  // v13.10 · EL CIELO SE RE-MIDE — si el móvil rota o se pliega, la
  // altura de la barra de estado cambia y la casa debe saberlo.
  @override
  void didChangeMetrics() {
    _empujarSatReal();
  }

  @override
  void dispose() {
    casaVueloPasivoHook = null;
    casaRefrescaRecompensa = null;
    casaRefrescaDesbloqueo = null;
    casaRefrescaNotifVuelo = null;
    casaSimVueloPasivo = null;
    WidgetsBinding.instance.removeObserver(this);
    casaRouteObserver.unsubscribe(this);
    _pushDebounce?.cancel();
    _bootRetry?.cancel();
    _despertar?.cancel();
    _precalentarCanon?.cancel();
    _precalentarLiga2?.cancel();
    _tecladoT?.cancel();
    // v17.4.0 · LOS CINCO CANALES SE DESPIDEN JUNTOS — antes sólo el
    // del teclado se retiraba en dispose: los otros cuatro (VOLVER,
    // PeajeDirecto, Cajón, Paquetes) seguían apuntando a este State
    // muerto y el nativo seguía hablándole («State unmounted» al
    // volver de Recientes; el teclado además podía robársele al
    // sucesor en un recreo del árbol). Nadie hereda handlers zombis.
    for (final canal in [
      _kCanalVolver,
      _kCanalPeajeDirecto,
      _kCanalCajon,
      _kCanalPaquetes,
      _kCanalTeclado,
    ]) {
      try {
        canal.setMethodCallHandler(null);
      } catch (_) {}
    }
    // v10.0.0: el servidor NO se detiene — LA CARTA .85 y EL NAVEGANTE
    // siguen bebiendo de la casa aunque la pantalla muera.
    widget.fire.removeListener(_onFireChanged);
    super.dispose();
  }

  /// v14.48 · EL ESPEJO DEL DUELO — tu fuego de HOY (0-100 del motor)
  /// es la verdad del duelo: cada suma de la casa (notificación del
  /// fuego, pases, resistencias) se refleja en la Liga viva AL
  /// INSTANTE. El contrincante vive de su fuente (nube/sondeo).
  int _fuegoEspejo = -1;
  void _espejoDuelo() {
    final f = widget.fire.intensity.round();
    if (f == _fuegoEspejo) return;
    final st = LigaCache.vivo;
    if (st == null) {
      _fuegoEspejo = f;
      return;
    }
    final delta = _fuegoEspejo < 0 ? 0 : (f - _fuegoEspejo);
    _fuegoEspejo = f;
    try {
      final liga = st.liga;
      final you = liga.you;
      you.today = f.clamp(0, 100);
      if (delta > 0 && Escudos.completos) {
        you.fire += delta;
        // v16.1.3 (Liga H2, auditoría fase 3): el espejo REPORTA el
        // delta al servidor — antes el pool local crecía sin reportar
        // y cada hidratación remota lo PISABA (el fuego ganado en la
        // casa se perdía del tablero).
        st.sync?.reportFire(delta);
      }
      liga.rerank();
      st.notify();
    } catch (_) {}
  }

  // ── El arranque: servidor + controlador + primer empujón ──

  Future<Map<String, Object?>> _buildBoot() async {
    final bridge = _bridgeOrNull;
    var appsJson = '[]';
    if (bridge != null) {
      appsJson = bridge.appsJson();
    }
    final prefs = await SharedPreferences.getInstance();
    final photoPath = prefs.getString('fuego_photo_path') ?? '';
    _server.setPhoto(photoPath.isEmpty ? null : photoPath);
    return _estado.buildBoot(
      appsJson: appsJson,
      photoPath: photoPath,
      perms: await _perms(),
      dnd: await _dnd(),
    );
  }

  Future<void> _start() async {
    await _server.start();
    final c = WebViewController.fromPlatformCreationParams(
      const PlatformWebViewControllerCreationParams(),
    );
    c.setJavaScriptMode(JavaScriptMode.unrestricted);
    c.setBackgroundColor(const Color(0xFF050505));

    _bridge = CasaBridge(
      fire: widget.fire,
      estado: _estado,
      controller: c,
      // v13.1.0 «LA CASA NATIVA»: el stub del canon pide pantalla
      // propia — la Liga/tribu/estilo abre en su WebView dedicada.
      onCanonRequest: _abrirCanon,
      // v14.46 · EL ESCALÓN VISUAL DEL SIMULACRO (ver casa_bridge).
      onAmanecerSimulado: _blindarAmanecerSimulado,
      onBordeChange: _setBorde, // v13.12 · la home pide cielo limpio
      // v13.13 · EL CIELO A TU GUSTO: el interruptor de VISUAL —
      // la barra de estado vive en las demás pantallas o se oculta
      // para siempre (y la pantalla se adapta al instante).
      onBarraChange: _setBarra,
      // v14.32 · EL PEAJE DEL CUARTO INTENTO: la casa pide la
      // respiración del fuente y esta pantalla (la del Navigator)
      // la abre encima de la casa.
      onPeaje: _abrirPeaje,
      // v14.63 · §4 EL ESCUDO DE RED — la casa pide la pantalla
      // nativa del filtro de dominios (Ajustes → El Escudo de Red).
      onEscudoRequest: _abrirEscudo,
    );

    // El canal del telar: cada evento, su verdad en el motor.
    // v13.21 · BLINDADO — una excepción sin cazar aquí mataba al
    // canal entero para siempre (la .85 hablaba y nadie escuchaba:
    // «la liga no abre»). El puente responde o calla, pero NUNCA muere.
    c.addJavaScriptChannel(
      'FuegoFlutter',
      onMessageReceived: (m) {
        _bridge.handleMessage(m.message).catchError((_) {});
      },
    );

    // v14.45 · LA VIBRACIÓN DE VERDAD: el WebView de Android NO
    // ejecuta navigator.vibrate (la API calla en el embedder) —
    // cada toque de la casa viaja por SU canal al Vibrator nativo
    // (5 ms: el toque, no el estruendo). El mensaje llega como
    // «5» o «8» (o un patrón «0,30,50,30»); se toma el primer
    // número y se respeta la preferencia de intensidad del ajuste.
    c.addJavaScriptChannel(
      'FuegoVibra',
      onMessageReceived: (m) {
        try {
          final crudo = m.message.trim().split(',');
          var ms = int.tryParse(crudo.isNotEmpty ? crudo.first : '') ?? 5;
          if (ms < 1) ms = 1;
          if (ms > 400) ms = 400; // nadie necesita un terremoto
          HapticService.pattern([0, ms]).catchError((_) {});
        } catch (_) {}
      },
    );

    // Lo que se va de la casa (búsquedas, enlaces) navega con el
    // NAVEGANTE blindado de la base — nunca dentro de la casa.
    c.setNavigationDelegate(
      NavigationDelegate(
        // v13.1.0: LA CASA DESPERTÓ — el primer paint de verdad.
        // v14.37 · EL VELO PACIENTE — onPageFinished solo dice
        // «HTML cargado», NO «pintado»: alzar el velo aquí mismo
        // enseñaba el body desnudo (el blanco tras «Su solución»).
        // Ahora INICIA la confirmación: la brasa calla solo cuando
        // .home-wrap exista de verdad en el DOM.
        onPageFinished: (_) {
          _confirmarPrimerPaint();
          _empujarSatReal(); // v13.10 · el cielo, tras cada carga
          _vestirFondo(); // v13.14 · el fondo del tema
          _recuperarTeclado(); // v13.17 · la altura aprendida
          // v14.31 · EL TOUR DEL FUENTE: medir las zonas reales
          // de la casa (las anclas del tour y del vuelo) y, si
          // toca, armar el repaso (una vez por instalación).
          _medirZonas();
          _armarTourSiPendiente();
          _armarCeremoniaAscenso(); // v17.5.0 · P1 · la identidad, primero
          _armarRitualSemana();
          _aplicarBanderaBautismo();
        },
        onNavigationRequest: (req) async {
          final url = req.url;
          if (url.startsWith('http://127.0.0.1:${_server.port}')) {
            return NavigationDecision.navigate;
          }
          if (url.startsWith('fuego://')) {
            return NavigationDecision.navigate;
          }
          // El afuera: el Navegante de la base — con la URL entera
          // (v10: ya no solo la query — el navegador nace sabiendo a
          // dónde va y su puerta de dominios decide).
          // v14.25: si el canal nativo calla, el sistema abre (el
          // enlace JAMÁS muere en la puerta).
          try {
            final ok = await NaveganteService.openNavegante(url: url);
            if (ok != true) {
              try {
                await launchUrl(Uri.parse(url),
                    mode: LaunchMode.externalApplication);
              } catch (_) {}
            }
          } catch (_) {
            try {
              await launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
            } catch (_) {}
          }
          return NavigationDecision.prevent;
        },
      ),
    );

    // v13.4 · LA GALERÍA DE VERDAD — el input file («SUBIR FOTO») del
    // WebView delega en el embedder: el canal nativo abre la galería
    // real y devuelve la URI al WebView (la foto motivadora, el
    // escudo, el fondo de tarjeta — todo vuelve a subir).
    if (c.platform is AndroidWebViewController) {
      (c.platform as AndroidWebViewController)
          .setOnShowFileSelector((_) async {
        try {
          final canal = const MethodChannel('fuego/galeria');
          final uri = await canal.invokeMethod<String>('abrir');
          if (uri == null || uri.isEmpty) return <String>[];
          return <String>[uri];
        } catch (_) {
          return <String>[];
        }
      });
    }

    await c.loadRequest(Uri.parse(_server.url));
    if (!mounted) return;
    setState(() {
      _controller = c;
    });

    // v13.1.0 · EL DESPERTAR VIGILANTE — «a veces no funciona o se
    // queda en negro»: si en 7 s la casa no dibujó su home
    // (.home-wrap ausente), se recarga (máx. 2 veces). La casa ya
    // no muere negra en silencio.
    _armarDespertar(c);

    // v14.47 · EL BLANCO Y NEGRO, VESTIDO AL NACER — el modo
    // persistido (off/app/global) llega a la casa con su verdad:
    // ella se viste sola en el primer latido.
    _bridgeOrNull?.sincronizarBn();

    // La casa ya respira: la primera verdad del motor.
    // v13.0.1 (AUDITORÍA RENDIMIENTO): el metrónomo tenía TECHO DE
    // NUNCA — si la primera verdad no aterrizaba (un solo runJavaScript
    // con excepción tragada en silencio), el Timer.periodic vivía para
    // SIEMPRE serializando estado y despertando la casa cada 900ms.
    // Ahora: máximo 8 latidos (≈7 s) — la casa no se queda sin verdad
    // (didChangeAppLifecycleState y cada cambio del motor empujan de
    // nuevo), pero un arranque malo no paga el impuesto eterno.
    int latidos = 0;
    _bootRetry = Timer.periodic(const Duration(milliseconds: 900), (t) {
      if (++latidos > 8) {
        t.cancel();
        _bootRetry = null;
        return;
      }
      _pushTruth();
    });

    // El motor habla → la casa escucha (con aire: debounce 1,2 s).
    widget.fire.addListener(_onFireChanged);

    // v14.25 · EL PRECALENTAMIENTO DE LA LIGA DEL ZIP — 3 s después
    // de que la casa despierte, el app de FUEGO-NATIVA v2.0 (el ZIP
    // del Director, TAL CUAL) arranca en silencio: prefs →
    // league.json → boot → la primera foto del tablón. Puro I/O en
    // segundo plano (ni un fotograma robido). Cuando el Director
    // entre con swipe ←, LA LIGA YA ESTÁ CARGADA: entrada instantánea,
    // cero placeholder, cero arranque en frío — y el estado PERSISTE
    // entre entradas (la misma piscina, el mismo scroll).
    // (El viejo precalentamiento — las películas del cine de la liga
    // nativa v13 — murió con su liga: era trabajo para una pantalla
    // que ya no existe. Esta es su herencia, puesta al servicio del
    // app del ZIP.)
    _precalentarCanon?.cancel();
    // v14.29 · EL PRECALENTAMIENTO SE ADELANTA (orden del Director:
    // «el swipe entre la tribu y la home debe ser lo más rápido
    // posible»). La v14.25 esperaba 3 s de calma; el boot del ZIP es
    // puro I/O ligero (prefs + league.json de 484 bytes) y no roba ni
    // un fotograma — a 600 ms la Liga YA ESTÁ CALIENTE cuando el
    // Director desliza, y la vela de los 9 s sigue de red.
    _precalentarCanon = Timer(const Duration(milliseconds: 600), () {
      LigaCache.warm();
    });
    // v14.25 · LA SEGUNDA VELA — si el primer arranque tropezó (disco
    // lento en el arranque de la app), a los 9 s se enciende otra:
    // la Liga JAMÁS se queda fría por un tropiezo puntual.
    _precalentarLiga2?.cancel();
    _precalentarLiga2 = Timer(const Duration(seconds: 9), () {
      LigaCache.warm();
    });

    // v14.46 · EL CANAL DEL VOLVER — la carta flotante encoló su
  // VOLVER y trajo la casa al frente SIN pausarla (la carta flota
  // encima): ningún ciclo de vida dispara el drenaje. El nativo
  // habla por aquí (onNewIntent → 'nacer') y la casa drena YA —
  // la ruleta del alma cobra su vuelo al instante, como el VOLVER
  // de la hoja web (que llega por el telar, su camino de siempre).
  _kCanalVolver.setMethodCallHandler((call) async {
    if (call.method == 'nacer') {
      _bridgeOrNull?.drenarColasNativas();
      // v16.2.1 · F4.1 §1: la CARTA FLOTANTE (VOLVER_NACE) trajo la casa
      // al frente — si hay veredicto pendiente, la vela lo enseña y lo
      // limpia. (v16.2.2 · F4.2: las rutas de la sangre NO ponen
      // VOLVER_NACE — su gatillo real es el resume del ciclo de vida y,
      // desde ahora, el arranque de la casa.)
      _presentarSangre();
    }
    return null;
  });

  // v16.2.2 · F4.2 (P2-4): arranque en frío — el observer de Flutter
  // nace DESPUÉS del 'resumed' inicial (la notificación se pierde) y
  // sin esto un veredicto persistido esperaba al primer pause→resume
  // para presentarse. El peek es PULL: consultarlo al nacer es gratis
  // e idempotente.
  WidgetsBinding.instance.addPostFrameCallback((_) => _presentarSangre());

  // v14.64 · EL CANAL DEL CAJÓN — la carta-guía trajo a la casa al
  // frente pidiendo el cajón: el telar inyecta el gesto real de la
  // home (desliza a la derecha) en cuanto la home respira. Si la
  // casa amanece en otra vista, no se fuerza nada: el usuario ya
  // está en casa y el cajón queda a un gesto (la carta ya dijo el
  // camino).
  // v15.9 · EL CANAL DEL PEAJE DIRECTO — la carta-guía trajo al
  // enemigo: la casa abre PeajeScreen YA (respiración del cuarto
  // intento, la misma del cajón — orden del Director).
  // v15.9 · el handler vive con los demás canales (abajo).
  _kCanalPeajeDirecto.setMethodCallHandler((call) async {
    if (call.method == 'abrir') {
      try {
        final duo = await const MethodChannel('com.fuego.launcher/peaje_alarm')
            .invokeMethod<List<dynamic>>('consumirPeajeDirecto');
        if (duo != null && duo.length >= 2) {
          final pkg = duo[0].toString();
          final label = duo[1].toString();
          if (pkg.isNotEmpty) {
            // v15.9 · una sola implementación: el método de clase.
            _abrirPeaje(label, pkg);
          }
        }
      } catch (_) {}
    }
    return null;
  });

  _kCanalCajon.setMethodCallHandler((call) async {
    if (call.method == 'abrir') {
      final c = _controller;
      if (c != null) {
        try {
          await c.runJavaScript(
            'try{window.__FuegoAbrirCajon && window.__FuegoAbrirCajon();}catch(e){}',
          );
        } catch (_) {}
      }
    }
    return null;
  });

  // v14.56 · EL CANAL DEL JARDÍN — el receptor oficial de paquetes
  // (desinstalación/instalación REALES de Android) despierta el
  // refresco del cajón: el catálogo se renovó y la casa RECARGA su
  // semilla (BOOT.apps fresco). Si el usuario canceló el diálogo
  // del sistema, no hay aviso: la app SIGUE en el cajón, como debe.
  _kCanalPaquetes.setMethodCallHandler((call) async {
    if (call.method == 'cambio') {
      try {
        await widget.fire.refreshCatalogIfChanged();
      } catch (_) {}
      final c = _controller;
      if (mounted && c != null) {
        try {
          await c.reload();
        } catch (_) {}
      }
    }
    return null;
  });

  // v13.5 · EL CANAL DEL TECLADO — el nativo habla, la casa alza.
    // v13.18 · EL CANAL MANDA FÍSICOS (el contrato del WindowInsets
    // no cambia): aquí se convierten a lógicos ANTES de tocar el
    // cielo (el teclado ya viaja en físico hasta su ley propia).
    _kCanalTeclado.setMethodCallHandler((call) async {
      if (call.method == 'altura') {
        final h = (call.arguments as num?)?.toInt() ?? 0;
        _empujarTeclado(h);
      }
      if (call.method == 'sat') {
        // v13.8.0 · EL CIELO DE VERDAD — la altura real de la barra
        // de estado viaja a la casa como --fuego-sat: todas las
        // pantallas (menos la home) nacen DEBAJO del wifi.
        final h = (call.arguments as num?)?.toInt() ?? 0;
        final dpr = _dpr();
        _empujarSat(dpr > 0 ? (h / dpr).round() : h);
      }
      return null;
    });

    // v13.10 · EL CIELO, YA — la primera verdad no espera a nadie.
    _empujarSatReal();
  }

  /// La altura del teclado → variable CSS de la casa.
  /// v13.17 · SALTO + ASIENTO: dos escrituras por apertura (ver la
  /// ley arriba) — la GPU hace el vuelo, el IME nunca se persigue.
  void _empujarTeclado(int h) {
    if (h == _tecladoH) return;
    final abriendo = h > 40 && _tecladoH <= 40;
    final anterior = _tecladoH;
    _tecladoH = h;

    // EL CIERRE: inmediato — el pliegue baja ya, sin espera.
    if (h <= 40) {
      _tecladoT?.cancel();
      _tecladoEscribir(0);
      return;
    }

    // EL SALTO: primer frame del IME — la casa vuela YA a la altura
    // aprendida (una escritura; la transición CSS .26s hace el resto).
    if (abriendo && _tecladoAprendido > 40 && anterior <= 40) {
      _tecladoEscribir(_tecladoAprendido);
    }

    // EL ASIENTO: el IME calla (140ms sin insets nuevos) → UNA
    // escritura exacta + aprendizaje para el próximo salto.
    _tecladoT?.cancel();
    _tecladoT = Timer(const Duration(milliseconds: 140), () {
      _tecladoEscribir(_tecladoH);
      if (_tecladoH > 40) {
        if (_tecladoAprendido != _tecladoH) {
          _tecladoAprendido = _tecladoH;
          _js("try{localStorage.setItem('fuego.teclado.nativo',"
              "'$_tecladoH')}catch(e){}");
        }
      }
    });
  }

  /// UNA escritura en la casa — deduplicada (jamás dos iguales).
  /// v13.18 · LA LEY DE LAS UNIDADES: el nativo manda el IME en px
  /// FÍSICOS y la casa los consume en px de diseño (393) — la ley
  /// __fuegoTeclado del r86 traduce (÷ dpr ÷ fp-s). Escribir la
  /// variable a pelo era EL RECTÁNGULO NEGRO: el pliegue volaba
  /// 2,75× más alto y el pie quedaba por encima del teclado.
  void _tecladoEscribir(int h) {
    if (h == _tecladoEscrito) return;
    _tecladoEscrito = h;
    _js(
        'window.__fuegoTeclado ? window.__fuegoTeclado($h) : '
        'document.documentElement.style.setProperty('
        '"--fuego-teclado","${h}px")');
  }

  /// v13.17 · La altura aprendida sobrevive a los reinicios: vive en
  /// el localStorage de la casa — al despertar, el primer salto ya
  /// sabe a dónde vuela.
  Future<void> _recuperarTeclado() async {
    final c = _controller;
    if (c == null) return;
    try {
      final r = await c.runJavaScriptReturningResult(
          "try{parseInt(localStorage.getItem('fuego.teclado.nativo')||'0',10)||0}catch(e){0}");
      final h = int.tryParse(r.toString().replaceAll('"', '')) ?? 0;
      if (h > 40) _tecladoAprendido = h;
    } catch (_) {}
  }

  int _fuegoSat = -1;

  /// v13.18 · LA DENSIDAD DE VERDAD — px físicos ÷ dpr = px CSS.
  /// (El canal nativo manda WindowInsets crudos: son físicos.)
  double _dpr() {
    try {
      return WidgetsBinding
          .instance.platformDispatcher.views.first.devicePixelRatio;
    } catch (_) {
      return 1.0;
    }
  }

  // v13.10 · EL CIELO SIN DEPENDENCIAS — la altura real leída del
  // PROPIO Flutter (igual que hace el canon): la casa no depende de la
  // carrera del canal nativo. Se empuja al nacer la pantalla, con cada
  // cambio de métricas y tras cada página cargada.
  void _empujarSatReal() {
    try {
      final vista = WidgetsBinding.instance.platformDispatcher.views.first;
      final top = vista.padding.top;
      // v13.14 · TAMBIÉN EL CERO: escondida la barra, el cielo viaja
      // a 0 y las pantallas suben (nada de hueco en negro).
      _empujarSat(top.round());
    } catch (_) {}
  }

  /// La altura del cielo (barra de estado) → variable CSS de la casa.
  /// v13.18 · SIEMPRE EN PX CSS (lógicos): los dos escritores (el canal
  /// nativo, que manda físicos, y las métricas de Flutter) convergen
  /// aquí — y la ley __fuegoSat los traduce a píxeles de diseño (÷
  /// fp-s). Antes el canal escribía FÍSICOS y las métricas LÓGICOS: la
  /// carrera se llevaba el cielo a veces 2,75× más alto.
  void _empujarSat(int hCss) {
    final h = hCss.clamp(0, 200);
    if (h == _fuegoSat) return;
    _fuegoSat = h;
    _js(
        'window.__fuegoSat ? window.__fuegoSat($h) : '
        'document.documentElement.style.setProperty('
        '"--fuego-sat","${h}px")');
  }

  // v13.14 · EL FONDO DEL TEMA — el WebView nativo se viste con el
  // color de la pantalla viva: si el teclado destella la superficie
  // durante su apertura, lo que se ve es la tela de la casa (jamás
  // el negro de fábrica).
  static const _fondosDeTema = {
    'negro': 0xFF050505,
    'carbon': 0xFF151513,
    'medianoche': 0xFF0E1320,
    'bosque': 0xFF0D1510,
    'brasa': 0xFF1A1108,
    'papel': 0xFFEAE6DA,
    'cenote': 0xFF060A0A,
    'bruma': 0xFF080A12,
    'eclipse': 0xFF0A0508,
    'amanecer': 0xFF0D0806,
    'grad-custom': 0xFF0B0B0B,
  };
  int? _fondoActual;

  Future<void> _vestirFondo() async {
    final c = _controller;
    if (c == null) return;
    try {
      final tema = await c.runJavaScriptReturningResult(
              'document.documentElement.getAttribute("data-tema")||"negro"')
          as Object?;
      var nombre = tema.toString().replaceAll('"', '').trim();
      if (nombre.isEmpty) nombre = 'negro';
      final fondo = _fondosDeTema[nombre] ?? 0xFF050505;
      if (fondo != _fondoActual) {
        _fondoActual = fondo;
        await c.setBackgroundColor(Color(fondo));
      }
    } catch (_) {}
  }

  CasaBridge? get _bridgeOrNull {
    try {
      return _bridge;
    } catch (_) {
      return null;
    }
  }

  void _onFireChanged() {
    // v14.48 · EL ESPEJO DEL DUELO — cada latido del fuego del motor
    // viaja a la Liga viva: tu número de HOY en el duelo es el de
    // verdad, EN TIEMPO REAL (la notificación suma → el duelo lo
    // cuenta al instante; el contrincante vive del sondeo de siempre).
    _espejoDuelo();
    // v14.31 · EL VUELO DEL VOLVER: si la ley del fuente acaba de
    // pagar una resistencia (VOLVER del pase/pase flotante), el
    // vuelo nace AHORA — sin esperar el debounce de la verdad.
    if (widget.fire.pendingWallResist != null) {
      _nacerVueloResist();
    }
    // v14.52 · EL VUELO DE LA HORA DEL MONJE — la casa web reservó
    // el cobro del bloque completado (monkDone → reservarMonkHora):
    // el chip nace AHORA y vuela al número.
    if (widget.fire.monkHoraPendiente != null) {
      _nacerVueloMonje();
    }
    // v14.33 · EL PUNTO DE SANGRE: la cosecha amaneció (o se cobró) —
    // la casa se re-dibuja para pintar (o quitar) la notificación.
    if (widget.fire.amanecerPendiente != _teniaAmanecer) {
      _teniaAmanecer = widget.fire.amanecerPendiente;
      setState(() {});
      // v14.40 · LA GOTA NACE SOBRE ZONAS FRESCAS — la denuncia del
      // Director: «no sale el punto rojo sangre». La causa: las
      // zonas se median UNA vez al cargar y si la casa aún no había
      // despertado quedaban null PARA SIEMPRE (la gota exige
      // _zonas != null). Hoy, cada vez que el amanecer arma, las
      // zonas se re-miden AHORA: la gota siempre tiene su rect.
      if (widget.fire.amanecerPendiente) _medirZonas();
      // v14.49 · EL AMANECER COBRÓ — si el lunes guardaba además el
      // ritual de la semana, AHORA es su hora (primero la cosecha
      // del día, después el cine de la semana: el orden del original).
      _armarCeremoniaAscenso(); // v17.5.0 · P1 · la identidad, primero
      if (_teniaAmanecer && !widget.fire.amanecerPendiente) {
        _armarRitualSemana();
      }
    }
    _pushDebounce?.cancel();
    // v15.0.0 · EL EMPUJE AÚN MÁS VIVO — 1.2 s de debounce hacía
    // que la verdad del motor llegara a la casa UN SEGUNDO TARDE
    // en pleno gesto (la denuncia: «navegación lenta y tosca»).
    // 700 ms: sigue protegiendo la casa de las tormentas de
    // notifyListeners (el timer se re-arma completo en cada aviso)
    // pero el reflejo visible es casi inmediato.
    _pushDebounce = Timer(const Duration(milliseconds: 700), _pushTruth);
  }

  /// v14.31 · Las zonas reales de la casa (anclas del tour y del
  /// vuelo del +N) — medidas en frío, sin molestar a nadie.
  /// v14.40 · CON PACIENCIA DE VERDAD — antes se medía UNA vez: si
  /// la casa aún despertaba (React hidratando), quedaba null para
  /// siempre y el punto de sangre y el rodillo del proxy jamás
  /// encontraban su blanco (la gota que no nacía). Hoy se re-intenta
  /// con calma hasta que la home viva — y cada amanecer/vuelo puede
  /// pedir zonas frescas cuando quiera.
  Future<void> _medirZonas({int intentos = 22}) async {
    final c = _controller;
    if (c == null) return;
    for (var i = 0; i < intentos; i++) {
      final z = await CasaZonas.medir(c);
      if (z != null) {
        if (mounted) setState(() => _zonas = z);
        return;
      }
      // v14.43 · el ritmo del frame, no el del reloj de pared: la
      // re-medición late cada 180 ms — la gota nace en cuanto la
      // casa vuelve a su hogar, sin aire muerto.
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }
  }

  Future<void> _pushTruth() async {
    final b = _bridgeOrNull;
    if (b == null) return;
    _vestirFondo(); // v13.14 · el tema pudo cambiar
    try {
      await b.pushEstado();
      // La primera verdad aterrizó: se apaga el metrónomo de arranque.
      _bootRetry?.cancel();
      _bootRetry = null;
    } catch (_) {}
  }

  // ────────────────────────────────────────────────────────────
  // v13.1.0 «LA CASA NATIVA» · EL CANON EN PANTALLA PROPIA
  // ────────────────────────────────────────────────────────────

  /// Un pequeño latido de JS en la casa — fire and forget.
  Future<void> _js(String code) async {
    final c = _controller;
    if (c == null) return;
    try {
      await c.runJavaScript(code);
    } catch (_) {}
  }

  /// v13.12.0 · EL CIELO LIMPIO — la orden del borde viaja al nativo.
  void _setBorde(bool oculto) {
    if (_bordePedido == oculto) return;
    if (!mounted) return;
    _bordePedido = oculto;
    _aplicarBorde();
  }

  /// v13.13.0 · EL CIELO A TU GUSTO — el Director eligió en VISUAL
  /// si la barra vive en las demás pantallas o se oculta para
  /// siempre. Se persiste (la casa entera lo respeta al arrancar)
  /// y se aplica AL INSTANTE: la pantalla se adapta.
  Future<void> _setBarra(String valor) async {
    await VisualPrefs.setBarra(valor);
    if (!mounted) return;
    _aplicarBorde();
    // v13.14 · LA PANTALLA SE ADAPTA YA: escondida la barra, el cielo
    // baja a 0 al instante (full bleed); devuelta, su altura real
    // vuelve a viajar (las pantallas nacen bajo el reloj otra vez).
    _empujarSatReal();
  }

  /// La home pide cielo limpio; TODA otra pantalla (cajón, liga,
  /// ajustes, búsqueda…) mantiene el borde — SALVO que el Director
  /// haya elegido «oculta para siempre» en VISUAL: entonces toda la
  /// casa respira sin él (quien quiera verlo, desliza desde arriba).
  void _aplicarBorde() {
    final oculto = VisualPrefs.barraOculta || (_bordePedido && !_canonAbierto);
    try {
      const MethodChannel('com.fuego.launcher/casa')
          .invokeMethod('borde', {'visible': !oculto});
    } catch (_) {}
  }

  /// El stub del canon pidió pantalla: la Liga abre NUEVA, en su
  /// WebView dedicada — y la casa DESCANSA (llama a 4 fps) mientras
  /// el canon respir libre. Al cerrar, la casa despierta y la .85
  /// vuelve a 'home' (el stub queda atrás, en paz).
  ///
  /// v13.21 · LA PUERTA QUE NUNCA SE ATASCA, LEY DEFINITIVA — el
  /// Director reportó «la liga no abre después de abrirla por
  /// primera vez». Dos culpables hallados y ejecutados:
  ///   1) El PUSH vivía DETRÁS de dos `await _js(...)` (ack y
  ///      suspensión): si el WebView de la casa estaba ocupado o
  ///      lento, el stub esperaba… caía al canon HTML lento a los
  ///      1,6 s… y de ahí en adelante TODO era el canon web
  ///      («las animaciones van lentas»). Ahora: EL PUSH ES LO
  ///      PRIMERO (instantáneo, síncrono) y el ack sube DESPUÉS —
  ///      el stub ve la respuesta en el primer tick.
  ///   2) Cualquier excepción en el camino mataba al manejador del
  ///      canal para siempre (nadie volvía a abrir NADA). Ahora el
  ///      viaje entero vive en try/catch: la puerta responde SIEMPRE.
  /// v14.63 · §4 LA PUERTA DEL ESCUDO — Ajustes → El Escudo de Red
  /// en la casa abre la pantalla nativa del filtro de dominios
  /// (toggle VPN + lista editable). Encima de la casa, como el peaje.
  void _abrirEscudo() {
    // v17.7 · LA EXCLUSIÓN REAL DE VPN (mandato §9): la pantalla del
    // Escudo de Red (VpnService) no existe en este build — el
    // interruptor de la casa manda (ver lib/services/feature_flags.dart
    // y backup_vpn/README-RECUPERACION-VPN.md).
    if (!FeatureFlags.enableVpnFeature) return;
    if (!mounted) return;
    Navigator.of(context).push(
      FadeRoute(builder: (_) => const EscudoScreen()),
    );
  }

  Future<void> _abrirCanon(String view) async {
    // ¿Ya vive una Liga? Solo cambia su vista interna.
    final yaVive = LigaScreen.ir(view);
    if (yaVive) {
      // El ack SIEMPRE: el stub deja de insistir al instante.
      _js('window.__fuegoCanonAck = (window.__fuegoCanonAck||0)+1');
      return;
    }
    // v17.4.0 · LA PUERTA ÚNICA DE VERDAD — entre el push y el primer
    // initState de la Liga hay un fotograma de ventana: un segundo
    // mensaje del canon en ese hueco montaba DOS Ligas con el MISMO
    // estado precalentado y las MISMAS GlobalKeys estáticas de las
    // filas — la familia exacta de «_elements.contains(element)» y
    // «_dependents.isEmpty» que el dueño fotografía. El campo ya
    // existía; ahora también se CONSULTA: mientras un canon vive (o
    // su puerta aún se cierra), la nueva orden sólo recibe el ack.
    if (_canonAbierto) {
      _js('window.__fuegoCanonAck = (window.__fuegoCanonAck||0)+1');
      return;
    }
    if (!mounted) return;
    _canonAbierto = true;
    _aplicarBorde(); // el canon vive: el borde vuelve
    // v14.25 · EL ACK, JUSTO ANTES DEL PUSH — una sola orden JS al
    // WebView para que el stub del canon vea la respuesta EN EL
    // PRIMER TICK (suspend + ack juntos: la casa descansa y el stub
    // calla en la misma visita). Nunca cae al canon HTML lento.
    _js('window.__fuegoCanonAck = (window.__fuegoCanonAck||0)+1;'
        'window.__fuegoSuspender && window.__fuegoSuspender(1)');
    // EL PUSH, PRIMERO E INSTANTÁNEO — sin esperas en medio.
    // v14.63 · PuertaRoute: la entrada como siempre (170 ms) y la
    // SALIDA que sigue al dedo (slide-derecha 170 ms — continúa el
    // viaje de la PuertaCasa sin un salto).
    Navigator.of(context).push(
      PuertaRoute(
        builder: (_) => LigaScreen(
          initialView: view,
          onClosed: () {
            _canonAbierto = false;
            _aplicarBorde(); // la casa vuelve a mandar
            // La casa despierta…
            _js('window.__fuegoSuspender && window.__fuegoSuspender(0)');
            // …y la .85 vuelve a su home (el stub queda detrás).
            _js('window.__fuegoCanonCerrar && window.__fuegoCanonCerrar()');
          },
        ),
      ),
    );
    // (el ack y la suspensión YA viajaron arriba, antes del push —
    // una sola visita JS: el stub calla al instante.)
  }

  /// v14.37 · LA CASA QUE RENACE — el guardián recarga la casa: el
  /// confirmador se resetea para que el velo paciente vuelva a
  /// esperar el paint de la página nueva (y la confirmación de la
  /// página muerta muera con ella).
  void _renacer() {
    _confirmandoPaint = false;
    _paintGen++;
  }

  /// v14.37 · EL VELO PACIENTE — hasta 20 latidos de 300 ms esperando
  /// a que la home PINTARA de verdad (.home-wrap en el DOM, techo
  /// 6 s): solo entonces el velo se alza. Cada latido relee el
  /// controlador (el onPageFinished puede llegar antes del setState
  /// que lo planta en el campo).
  Future<void> _confirmarPrimerPaint() async {
    if (!mounted || _ready || _confirmandoPaint) return;
    _confirmandoPaint = true;
    final gen = ++_paintGen;
    for (var latido = 1; latido <= 20; latido++) {
      if (!mounted || gen != _paintGen) return;
      final c = _controller;
      if (c != null) {
        try {
          final r = await c.runJavaScriptReturningResult(
              "!!document.querySelector('.home-wrap')");
          if (r.toString() == 'true') break;
        } catch (_) {}
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    _confirmandoPaint = false;
    if (!mounted || gen != _paintGen) return;
    if (!_ready) {
      setState(() => _ready = true);
      // v14.38 · LA CASA DEL TIRÓN — el paint está confirmado: la
      // corona que esperaba bajo pedido puede fundirse YA sobre la
      // casa pintada (jamás sobre negro).
      widget.onPrimeraPintura?.call();
    }
  }

  /// v13.1.0 · EL DESPERTAR VIGILANTE — el guardián de «se queda en
  /// negro»: mira a la casa a los 7 s; si su home no dibujó
  /// (.home-wrap), la recarga. Máx. 2 veces — luego el velo se
  /// queda hablando (la casa nunca es un negro mudo).
  void _armarDespertar(WebViewController c) {
    _despertar?.cancel();
    _despertar = Timer(const Duration(seconds: 7), () async {
      if (!mounted) return;
      var viva = false;
      try {
        final r = await c.runJavaScriptReturningResult(
            "!!document.querySelector('.home-wrap')");
        viva = r.toString() == 'true';
      } catch (_) {
        viva = false;
      }
      if (viva) return;
      if (_revividas >= 2) return; // el velo queda — honesto, no mudo
      _revividas++;
      // v14.26 · EL DIAGNÓSTICO TEMPORAL: esta recarga es la del
      // guardián (home sin dibujar a los 7 s) — queda escrita para
      // distinguirla de la vieja recarga del telar.
      CrashGuard.diag('despertar', 'guardián recarga ($_revividas/2)');
      // v14.37 · el confirmador renace con la página.
      _renacer();
      try {
        c.reload();
      } catch (_) {}
      _armarDespertar(c);
    });
  }

  // ── El ciclo de vida: volver a la casa = reencontrar la verdad ──

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // v14.33 · EL AMANECER: la última vez que la casa se durmió es
    // la semilla de las «horas sin móvil» de la cosecha.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.fire.noteAppPausa();
      // v14.56 · el teatro de la sim del taller se cierra al irse:
      // la verdad nunca espera a nadie fuera de casa.
      widget.fire.cerrarTeatroSimPasiva();
      // v14.58 · P7.1 · el teatro del amanecer simulado, idem.
      widget.fire.cerrarTeatroSimAmanecer();
      // v14.62 · §F el teatro del test ±5 del taller, idem.
      widget.fire.cerrarTeatroDevTest();
    }
    // v14.26 · EL DIAGNÓSTICO TEMPORAL: cada ciclo de vida queda
    // escrito en el anillo local — si la casa volviera a
    // «reiniciarse sola», la huella dirá SI fue un recreate del
    // sistema (aquí aparecen pares paused/resumed inesperados) o
    // la vieja recarga del telar (web:reload).
    CrashGuard.diag('vida', state.name);
    if (state == AppLifecycleState.resumed) {
      // v17.8.0 · EL LAUNCHER NUNCA QUEDA DETRÁS DE SU HOJA (mandato
      // §2): al respirar el proceso (el usuario vuelve de la app
      // enemiga con el botón Home o Recientes), si la casa sigue
      // mostrando la hoja de dosis con su recibo (inset:0, sin
      // botones — la vista que traga todos los toques), se devuelve
      // a Home YA. Tres redes de salida conviven: la ley r129 (web,
      // 2,4 s), la red de Dart (4 s tras armar el pase) y ÉSTA.
      _bridgeOrNull?.verificarHojaViva();
      _bridgeOrNull?.drenarColasNativas();
      _presentarSangre(); // v16.2.1 · F4.1 §1 · vela del veredicto al volver
      _drenarPeajeDirecto(); // v15.9 · el cuarto intento llama a su puerta
      _refrescarCatalogo(); // v14.26 · el cajón fresco al volver
      _pushTruth();
      // v14.52 · LA LEY DE LA HORA: al volver a la casa con horas
      // sin desbloquear acumuladas, el +N vuela al número (la misma
      // animación del +5 que el Director ama — ahora cada regreso
      // a casa cobra sus horas con fuego visible).
      _nacerVueloPasivo();
      _aplicarBanderaBautismo();
    }
  }

  /// v16.2.1 · F4.1 §1 — LA VELA DEL RESULTADO DE LA SANGRE: peek sin
  /// consumir → presentar → limpiar. Guard de re-entrada (_sangreViva):
  /// el resume y el «nacer» del nativo pueden llegar juntos y el
  /// veredicto se enseña UNA sola vez.
  bool _sangreViva = false;

  Future<void> _presentarSangre() async {
    if (!mounted || _sangreViva) return;
    _sangreViva = true;
    try {
      final resultado = await peekSangreResult();
      if (resultado.isNotEmpty && mounted) {
        await mostrarVelaSangre(context, resultado);
      }
    } catch (_) {
      // la vela jamás rompe la casa: el veredicto queda para la
      // próxima vuelta (no se consume sin presentar).
    } finally {
      _sangreViva = false;
    }
  }

  /// v14.26 · EL CAJÓN FRESCO — al volver a la casa se mira si el
  /// jardín de apps cambió (consulta barata SIN iconos); sólo si
  /// hay novedades se paga el catálogo completo (con iconos) y la
  /// lista nueva viaja a la casa (el cajón la lee al nacer: BOOT
  /// vivo). Cero trabajo cuando nada cambió — el resume sigue
  /// siendo gratis en el móvil modesto.
  Future<void> _refrescarCatalogo() async {
    try {
      final cambio = await widget.fire.refreshCatalogIfChanged();
      if (!cambio || !mounted) return;
      final b = _bridgeOrNull;
      if (b == null) return;
      final json = b.appsJson();
      await _js(
          'window.__fuegoApps && window.__fuegoApps(${jsonEncode(json)})');
      await CrashGuard.diag('apps', 'catálogo cambió — sembrado');
    } catch (_) {}
  }

  // ── El back del sistema: la casa decide ──

  Future<bool> _onBack() async {
    final c = _controller;
    if (c == null) return false;
    try {
      final r = await c.runJavaScriptReturningResult(
        '(function(){try{if(window.__fuegoCanBack&&window.__fuegoCanBack()==="home"){return "stay";}}catch(e){}try{if(window.__fuegoGoHome){var r=window.__fuegoGoHome();if(r==="ok")return "back";}}catch(e){}return "stay";})()',
      );
      return r.toString().contains('back');
    } catch (_) {
      return false;
    }
  }

  // ── Los permisos y el silencio (canal de la base) ──

  Future<Map<String, String>> _perms() async {
    final b = _bridgeOrNull;
    if (b != null) {
      return b.permsSnapshot();
    }
    return {'overlay': '0', 'usage': '0'};
  }

  Future<String> _dnd() async {
    final b = _bridgeOrNull;
    if (b != null) return await b.dndSnapshot();
    return '0';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _onBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF050505),
        // v13.5 · EL TECLADO QUE NO ROMPE: este scaffold JAMÁS se
        // comprime con el IME (adjustNothing + cero insets aquí): el
        // WebView no cambia ni un pixel mientras el teclado sale.
        resizeToAvoidBottomInset: false,
        // v14.37 · LA TEXTURA TEMPRANA — el WebView se monta en
        // cuanto existe el controlador (NUNCA tras el velo): la
        // primera adjunta de textura ocurre bajo la corona o el velo
        // paciente, jamás en la transición (el instante del bug
        // TLHC de HyperOS). El velo ahora CUBRE (encima), no
        // reemplaza.
        body: Stack(children: [
          // La casa de verdad, debajo de todo.
          if (_controller != null)
            Positioned.fill(
              child: WebViewWidget(controller: _controller!),
            ),
                // v14.31 · Las anclas del fuente sobre la casa
                // real + el proxy del número (rueda con el +N).
                // v14.38 · EL PROXY EXACTO: el rect, el tamaño y el
                // color COMPUTADOS del «.n» real — y el controlador
                // para esconder el número verdadero mientras rueda
                // (sin cajas negras, sin tamaños de mentira).
                if (_zonas != null) ...[
                  Positioned.fill(child: CasaAnclas(zonas: _zonas!)),
                  Positioned.fill(
                    child: CasaNumeroProxy(
                      digito: _zonas!.fireDigit,
                      fontSize: _zonas!.nSize,
                      color: _zonas!.nColor,
                      controller: _controller,
                    ),
                  ),
                ],
                // v14.33 · EL PUNTO DE SANGRE — la cosecha de la
                // noche vive congelada bajo una gota roja que respira
                // sobre la llama: tocarla es deshielar el amanecer.
                // v14.40 · LA GOTA ABRAZA EL FUEGO ENTERO — orden del
                // Director: «al darle al fuego debe mostrar el fuego
                // ganado hoy y cuánto». El blanco de la gota es la
                // llama Y su número (el clúster entero): quien toque
                // el fuego, toca la gota.
                if (widget.fire.amanecerPendiente &&
                    !_amanecerAbierto &&
                    _zonas != null &&
                    _tourModo == null)
                  Positioned.fromRect(
                    rect: _zonas!.flame
                        .expandToInclude(_zonas!.fireDigit)
                        .inflate(4),
                    child: PuntoSangre(
                      // v14.42 · LA ESQUINA DEL FUEGO — la gota nace
                      // SOBRE la esquina superior derecha de la LLAMA
                      // (orden del Director: «que salga sobre una
                      // esquina del fuego de la homescreen el puntito
                      // rojo»), no al centro del clúster. El hit sigue
                      // abrazando el fuego entero: quien lo toque,
                      // deshiela el alba.
                      alignment: PuntoSangre.baseDeLaLlama(
                        llama: _zonas!.flame,
                        cluster: _zonas!.flame
                            .expandToInclude(_zonas!.fireDigit)
                            .inflate(4),
                      ),
                      onTap: () {
                        if (!mounted) return;
                        setState(() => _amanecerAbierto = true);
                      },
                    ),
                  ),
                // v14.51 · LA BRASA — EL RITUAL DE GANANCIA DESDE CERO
                // (orden del Director: «no me gusta nada, hazla desde
                // cero… como el tour spotlight, el fuego va hacia el
                // número, el número no se desplaza, sin blur, 60 fps,
                // minimalista y pro»). La casa queda VISIBLE y nítida:
                // los chips nacen junto a la llama, vuelan la Bézier
                // del tour AL NÚMERO REAL y el rodillo rueda en su
                // sitio. El cobro y el relevo, los de siempre.
                if (_amanecerAbierto &&
                    widget.fire.amanecerCosecha != null) ...[
                  // v14.59 · LA NOTIFICACIÓN DEL FUEGO ES LA COSECHA
                  // CINEMATOGRÁFICA — SIEMPRE la lista de motivos con
                  // su procesado secuencial (fila → contador, una a
                  // una, contador progresivo) y con SU trayecto
                  // elegible (v14.62: DESDE SU LUGAR directo, o el
                  // recorrido del Tour Spotlight desde abajo).
                  // v14.62 · §B EL COLOR DE ANTES, DE NUEVO — orden
                  // del Director: «en la notificación de fútbol los
                  // números tienen que ser en el color de antes, en
                  // el naranja ese»: aquí NO viaja ningún colorFinal
                  // — el «+N» de cada fila y el chip que vuela nacen
                  // del canon ámbar de siempre (la continuidad
                  // cromática del estado final vive en los PASES y
                  // el DESBLOQUEO, donde el Director la pidió).
                  Builder(builder: (context) {
                    final destino = _zonas?.fireDigit.center ??
                        Offset(
                            MediaQuery.sizeOf(context).width - 78, 181);
                    final cos = widget.fire.amanecerCosecha!;
                    return Positioned.fill(
                      child: CosechaCinematica(
                        chips: [
                          for (final l in cos.lineas)
                            BrasaChipData(l.etiqueta, l.valor, l.fuego),
                        ],
                        fromValue: widget.fire.intensity,
                        target: destino,
                        casa: _controller,
                        trayecto: _notifTrayecto,
                        titulo: cos.titulo ??
                            (cos.demo ? 'EL AMANECER · PRUEBA' : 'EL AMANECER'),
                        pie: cos.progreso,
                        onCommit: _cobrarAmanecer,
                        onDone: () {
                          // v14.39 · EL RELEVO TAMBIÉN AQUÍ — la overlay
                          // no se retira hasta que el «.n» de la casa
                          // ya dice el número nuevo (cero regresión).
                          _cerrarAmanecerConRelevo();
                        },
                      ),
                    );
                  }),
                ],
                // v14.31 · EL TOUR DEL FUENTE — las 8 tarjetas,
                // sus flechas y su spotlight sobre la casa.
                // v14.32 · las anclas las monta ESTA pantalla (la
                // dueña única); el host sólo reporta sus medidas.
                // v14.37 · con controlador (la textura temprana lo
                // garantiza: el tour nunca llega a una casa muda).
                if (_tourModo != null && _controller != null)
                  Positioned.fill(
                    child: CasaTourHost(
                      controller: _controller!,
                      modo: _tourModo!,
                      onZonas: _recibeZonasTour,
                      // v14.39 · el relevo invisible del +5 del tour.
                      pagarBienvenido: _pagarBienvenidoConRelevo,
                      // v14.43 · EL TOUR SE APAGA DE VERDAD — al
                      // terminar, la casa recupera `_tourModo = null`:
                      // la gota del amanecer (real o simulada) vuelve
                      // a poder nacer sobre la llama en la MISMA
                      // sesión. Antes, la sombra del tour la mataba
                      // hasta el próximo arranque.
                      onTerminado: () {
                        if (!mounted) return;
                        setState(() => _tourModo = null);
                      },
                    ),
                  ),
                // v14.52 · EL VUELO DE LAS HORAS SIN MÓVIL — la ley
                // de la hora (+1/h) cobra su +N al abrir la casa.
                // v14.62 · EL MOTOR, A TU GUSTO (orden del Director:
                // «las opciones sean como el tour spotlight, es
                // decir, las mismas animaciones exactas pero
                // solamente cambiando el número»): AMBAS opciones
                // son EL MISMO MOTOR del Tour Spotlight — nace ABAJO
                // (la cuna del bautismo) o ARRIBA de la pantalla (la
                // animación que el Director amaba, RESTAURADA), lo
                // elige en AJUSTES · VISUAL. Y el color del número
                // que sube ES el del estado FINAL (50+5=55 → viaja
                // del color del 55, para fundirse perfecto).
                if (_vueloPasivoActivo &&
                    widget.fire.passiveHorasPendientes >= 1)
                  Builder(builder: (context) {
                    final horas = widget.fire.passiveHorasPendientes;
                    final premio = horas * FireService.passiveRewardPerHour;
                    return Positioned.fill(
                      child: WallResistFlightOverlay(
                        amount: premio,
                        fromValue: widget.fire.intensity,
                        colorFinal: FireLeyColor.delTotal(
                            widget.fire.intensity, premio,
                            ley: _zonas?.nLey ?? 'mixto'),
                        origen: _desbloqueoTour ? 'abajo' : 'arriba',
                        casa: _controller,
                        onCommit: _commitVueloPasivo,
                        onDone: () {
                          if (mounted) {
                            setState(() => _vueloPasivoActivo = false);
                          }
                        },
                      ),
                    );
                  }),
                // v14.52 · EL VUELO DE LA HORA DEL MONJE — el bloque
                // completado en la casa cobra su +N sobre el número.
                if (_vueloMonjeActivo &&
                    widget.fire.monkHoraPendiente != null)
                  Builder(builder: (context) {
                    final destino = _zonas?.fireDigit.center ??
                        Offset(
                            MediaQuery.sizeOf(context).width - 78, 181);
                    final hora = widget.fire.monkHoraPendiente!;
                    return Positioned.fill(
                      child: _ritualGanancia(
                        chips: [
                          BrasaChipData('LA HORA DEL MONJE',
                              '${hora.minutes} min', hora.reward),
                        ],
                        fromValue: widget.fire.intensity,
                        target: destino,
                        flame: _zonas?.flame,
                        onCommit: _commitVueloMonje,
                        onDone: () {
                          if (mounted) {
                            setState(() => _vueloMonjeActivo = false);
                          }
                        },
                      ),
                    );
                  }),
                // v14.31 · EL VUELO DEL VOLVER — el +N de la
                // resistencia al número real de la casa.
                // v14.62 · EL MISMO MOTOR DEL DESBLOQUEO (orden del
                // Director: «eso tanto para cuando le das a volver a
                // pases, al volver en los pases, como cuando
                // desbloqueas el móvil»): nace ABAJO como el tour o
                // ARRIBA de la pantalla (la restaurada), con el
                // color del estado FINAL y EL NÚMERO REAL.
                if (_vueloResistActivo &&
                    widget.fire.pendingWallResist != null)
                  Builder(builder: (context) {
                    final premio = widget.fire.pendingWallResist!;
                    return Positioned.fill(
                      child: WallResistFlightOverlay(
                        amount: premio,
                        fromValue: widget.fire.intensity,
                        colorFinal: FireLeyColor.delTotal(
                            widget.fire.intensity, premio,
                            ley: _zonas?.nLey ?? 'mixto'),
                        origen: _desbloqueoTour ? 'abajo' : 'arriba',
                        casa: _controller,
                        onCommit: _commitVueloResist,
                        onDone: () {
                          if (mounted) {
                            setState(() => _vueloResistActivo = false);
                          }
                        },
                      ),
                    );
                  }),
                // v14.37 · EL VELO PACIENTE, ENCIMA — ya no reemplaza
                // a la casa: la CUBRE (último hijo del Stack) hasta
                // que el paint esté confirmado. Bajo él, la brasa de
                // 7 px respira mientras la casa viste.
                if (!_ready)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Color(0xFF050505),
                      child: Center(
                        // v14.33 · LA FRASE MUERE (orden del Director:
                        // «quita lo de la casa despierta»): el velo
                        // ahora calla — solo una brasa que respira
                        // dice que la casa vive.
                        child: _VelaDespertar(),
                      ),
                    ),
                  ),
              ]),
      ),
    );
  }
}

/// v14.33 · El velo del arranque — SIN PALABRAS (la frase «LA CASA
/// DESPIERTA» murió por orden del Director): una brasa de 7 px que
/// respira (2,6 s) es todo lo que dice la casa mientras despierta.
class _VelaDespertar extends StatefulWidget {
  const _VelaDespertar();

  @override
  State<_VelaDespertar> createState() => _VelaDespertarState();
}

class _VelaDespertarState extends State<_VelaDespertar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _respira = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _respira.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _respira,
      builder: (context, _) {
        final t = Curves.easeInOutSine.transform(_respira.value);
        return Container(
          width: 7 + 2.2 * t,
          height: 7 + 2.2 * t,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: FColors.flame
                .withValues(alpha: 0.55 + 0.3 * t),
            boxShadow: [
              BoxShadow(
                color: FColors.flame
                    .withValues(alpha: 0.28 * (0.6 + 0.4 * t)),
                blurRadius: 12 + 10 * t,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// v9.1.0 «LA CASA LITERAL» — LA CASA CON EL BAUTISMO ENCIMA.
///
/// Para las fases post-ceremonia (EL ENEMIGO, EL PACTO) y las
/// reanudaciones: la casa .85 vive DEBAJO y la pantalla del bautismo
/// se empuja encima en el primer frame. Al completar el pacto, su
/// `popUntil(isFirst)` vuelve SIEMPRE aquí — a la casa web .85,
/// nunca más a la home nativa de la .26 (muerta y enterrada).
class CasaConBautismo extends StatefulWidget {
  final Widget screen;

  const CasaConBautismo({super.key, required this.screen});

  @override
  State<CasaConBautismo> createState() => _CasaConBautismoState();
}

class _CasaConBautismoState extends State<CasaConBautismo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // v14.31 · el tour ya no es un gate web: es el overlay del
      // fuente MONTADO EN LA CASA (casa_tour.dart) — todas las
      // pantallas del bautismo siguen opacas como siempre.
      Navigator.of(context).push(
        FadeRoute(builder: (_) => widget.screen),
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      CasaVivaScreen(fire: context.read<FireService>());
}
