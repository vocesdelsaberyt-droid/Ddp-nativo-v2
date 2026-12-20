// lib/screens/onboarding/ddp_onboarding_screen.dart
// ─────────────────────────────────────────────────────────────────
// DDP v6.0.0 — Onboarding de Dopamine Detox Phone.
// SPRINT T1 · EL BAUTISMO REORDENADO (Fogg B=MAP: el aha en el
// minuto 1 — INVESTIGACION-ARSENAL-AMPLIADO.md §4):
//   1. BIENVENIDA — "Usted ya lo sabe." typewriter (Sora 48) +
//      EMPEZAR revelado al terminar TODAS las frases.
//   2. EL DIAGNÓSTICO (NUEVO v6.0.0) — la absolución («No es culpa
//      suya»), el enemigo nombrado (la economía de la distracción),
//      EL ANCLAJE 3 h/día = 45 días/año = 9 años de vida adulta
//      (BautismoAnchor — módulo puro con la aritmética auditable)
//      y la etiqueta Voss («Usted es de los que vuelve»). CTA:
//      ASÍ ES — el «that's right» de Voss: el usuario CONFIRMA el
//      diagnóstico y entra en coherencia con él (compromiso activo).
//   3. CEREMONIA — FUEGO ENCENDIDO (ver ddp_ceremony_screen.dart).
//      v6.0.0: SUBE ANTES de la coronación. El aha emocional llega
//      en el minuto 1, SIN la fricción de los diálogos del sistema
//      delante (Fogg: cada paso previo al aha cuesta usuarios
//      medidos). Su CTA entrega el testigo: HACERLO OFICIAL.
//   4. CORONACIÓN — La Bruma + El Notario (permisos REALES de
//      GUARDIA 2.0: overlay + ACCESO DE USO, sin accesibilidad),
//      acordeón CÓMO HACERLO por marca, CORONAR → diálogo "App de
//      inicio" del sistema (ANDROID PREGUNTA → ELIGE DETOX → SIEMPRE).
//      v7.0: la accesibilidad (turbo) YA NO se pide aquí — es opcional
//      y se ofrece en Ajustes. El Notario (acceso de uso) alimenta EL
//      MURO y da fe para la liga: sin él, la racha no puntúa.
//      Tras el ritual completo → CONTINUAR → Home + vuelo del +5.
//      v6.8.5 (heredado): página ENTERA desplazable, «Su solución»
//      termina ANTES de que arranque el texto de abajo, CTA
//      consciente del estado y link «hacerlo más tarde» sin confusión.
// Después → HomeScreen(showTour: true) para el tour de 7 pasos.
// Lo post-tour (EL ENEMIGO → EL PACTO) queda INTACTO: la
// configuración va DESPUÉS de la coronación, como manda Fogg.
//
// REANUDACIÓN SIN RE-ANIMAR (v6.8.5): si Android recrea la activity a
// mitad (recientes tras elegir launcher predeterminado), las frases
// de la fase afectada aparecen YA ESCRITAS — el Director no quiere que
// «la animación se lance desde cero» al volver.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../casa/casa_viva_screen.dart';
import '../../casa/casa_tour.dart';
import '../../services/crash_guard_service.dart';
import '../../services/bautismo_anchor.dart';
import '../../services/fire_service.dart';
import '../../services/notario_service.dart';
import 'ddp_atmosphere.dart';
import 'ddp_ceremony_screen.dart';
import 'ddp_enemy_screen.dart';
import 'ddp_widgets.dart';
import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';
import '../../theme/f_route.dart';

class DdpOnboardingScreen extends StatefulWidget {
  /// Fase de arranque — permite REANUDAR el onboarding si Android
  /// recrea la activity a mitad (p. ej. al convertir la app en launcher
  /// predeterminado con clearTaskOnLaunch="true"). Antes de este fix,
  /// elegir «Dopamine Detox» como launcher por defecto relanzaba el
  /// onboarding DESDE EL PRINCIPIO.
  final String initialPhase;

  const DdpOnboardingScreen({super.key, this.initialPhase = 'welcome'});

  @override
  State<DdpOnboardingScreen> createState() => _DdpOnboardingScreenState();
}

enum _Phase { welcome, diagnosis, ceremony, corona }

class _DdpOnboardingScreenState extends State<DdpOnboardingScreen>
    with WidgetsBindingObserver {
  _Phase _phase = _Phase.welcome;

  // ─── Bienvenida ───
  bool _titleDone = false;
  bool _bodyDone = false;
  bool _resumeWelcome = false;
  // v14.29 · reanudar directo en el tour (fase 'tour' persistida).
  bool _reanudarEnTour = false;

  // ─── v14.37 · LA CASA YA ESPERA ───
  // La casa montada DEBAJO de la corona (el patrón CasaConBautismo
  // de EL ENEMIGO y EL PACTO, ahora en la coronación): el WebView
  // arranca, carga y PINTA mientras el Director lee — la primera
  // adjunta de textura ocurre bajo la corona, JAMÁS en la transición
  // (el instante exacto del bug TLHC de HyperOS: 5º blanco).
  // v14.38 · LA CASA DEL TIRÓN — nace aún ANTES: bajo la CEREMONIA
  // (el Director la lee un buen rato) y la corona sólo se funde
  // cuando su pintura está CONFIRMADA: jamás negro entre «Su
  // solución» y la casa.
  bool _casaMontada = false;
  // La UI opaca del bautismo vive ENCIMA de la casa hasta el fundido.
  bool _coronaFunda = true;
  // El tour se arma SOLO al acabar el fundido: ninguna tarjeta del
  // bautismo corre a ciegas bajo la corona.
  bool _tourArmado = false;
  // v14.38 · la casa confirmó su primer paint de verdad.
  bool _casaPintada = false;

  // ─── Diagnóstico (v6.0.0) ───
  bool _diagTitleDone = false;
  bool _diagBodyDone = false;
  bool _resumeDiagnosis = false;
  // Etapa del revelado escalonado: 0 = solo texto, 1..3 = cada ancla
  // del anclaje, 4 = etiqueta Voss, 5 = CTA ASÍ ES.
  int _anchorStage = 0;

  // ─── Coronación: permisos reales ───
  static const _channel = MethodChannel('com.fuego.launcher/permissions');
  bool _overlayGranted = false;
  // v7.0 GUARDIA 2.0 — la 2ª llave es el ACCESO DE USO (AppOps), no la
  // accesibilidad: es lo que usa MuroService (UsageEvents) y lo que el
  // Notario necesita para dar fe en la liga. Menos invasivo, concede
  // en 2 toques y Google no lo señala como permiso sensible.
  bool _usageGranted = false;
  bool _noteVisible = false;
  String _brand = 'default';

  // v6.8.5 — estado del ritual de coronación.
  bool _isDefaultLauncher = false; // ¿ya es el launcher del usuario?
  bool _h2Done = false; // «Su solución» terminó → arranca el texto de abajo.
  bool _coronaBodyDone = false; // cuerpo terminado → FADE-IN de permisos + CTA.
  bool _resumeCorona = false; // reanudar SIN teclear (activity recreada).
  bool _pulseBruma = false; // destello de «-incitación» al tocar CORONAR.
  bool _pulseEscudo = false;
  final ScrollController _coronaScroll = ScrollController();
  final GlobalKey _brumaCardKey = GlobalKey();
  final GlobalKey _escudoCardKey = GlobalKey();

  static const _title = 'Usted ya lo sabe.';
  static const _body =
      'Su móvil le quita horas. Lo ha comprobado.\n\n'
      'Hoy empezamos a devolvérselas: juntos, paso a paso.';

  static const _coronaBody =
      'Sin estos permisos, otros harían trampa en su lugar y en su '
      'ranking. Ninguna lee su pantalla, y es 100% privado y '
      'local. Usted las puede revocar cuando quiera.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _phase = switch (widget.initialPhase) {
      'diagnosis' => _Phase.diagnosis,
      'ceremony' => _Phase.ceremony,
      'corona' => _Phase.corona,
      // v14.29 · la fase 'tour' reanuda EN EL TOUR: la activity se
      // recreó con el tour en marcha — directo a la casa con el
      // gate (r106 se arma solo por el flag del localStorage).
      'tour' => _Phase.welcome,
      _ => _Phase.welcome,
    };
    _reanudarEnTour = widget.initialPhase == 'tour';
    if (_reanudarEnTour) _phase = _Phase.corona;
    _persistPhase();
    _checkPermissions();
    _detectBrand();
    _checkDefaultLauncher();
    // v14.31 · reanudar EN EL TOUR (la activity revivió a mitad):
    // sin ceremonias — la casa con EL TOUR DEL FUENTE montado (el
    // +5 ya lo selló main() al arrancar, en frío e idempotente).
    if (_reanudarEnTour) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          FadeRoute(
              builder: (_) => CasaVivaScreen(
                  fire: context.read<FireService>(),
                  tourModo: CasaTourModo.bautismo)),
          (route) => false,
        );
      });
    }
    _loadResumeFlags();
  }

  /// DDP v6.8.4: persistir la fase actual para poder REANUDAR tras una
  /// recreación de la activity (launcher predeterminado, proceso
  /// matado, etc.). Se marca 'done' en el Pacto.
  Future<void> _persistPhase() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ddp_onboarding_phase', _phase.name);
    } catch (_) {}
  }

  @override
  void dispose() {
    _coronaScroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // El usuario vuelve de Ajustes (o del diálogo «App de inicio») →
    // re-comprobar permisos Y si ya somos su launcher: las tarjetas y
    // el botón se actualizan solos (el CTA pasa a CONTINUAR al coronar).
    if (state == AppLifecycleState.resumed) {
      if (_phase == _Phase.corona) {
        _checkPermissions();
        _checkDefaultLauncher();
      }
    }
  }

  /// v6.8.5 — flags de reanudación: si la fase ya se había VISTO, la
  /// activity fue recreada (recientes / launcher predeterminado) → los
  /// textos aparecen YA escritos, sin teclear desde cero.
  Future<void> _loadResumeFlags() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _resumeWelcome = prefs.getBool('ddp_seen_welcome') ?? false;
        _resumeDiagnosis = prefs.getBool('ddp_seen_diagnosis') ?? false;
        _resumeCorona = prefs.getBool('ddp_seen_corona') ?? false;
      });
      // Marcar la fase actual como vista (para la próxima recreación).
      switch (_phase) {
        case _Phase.welcome:
          await prefs.setBool('ddp_seen_welcome', true);
        case _Phase.diagnosis:
          await prefs.setBool('ddp_seen_diagnosis', true);
        case _Phase.corona:
          await prefs.setBool('ddp_seen_corona', true);
        case _Phase.ceremony:
          break;
      }
    } catch (_) {}
  }

  // ═════════════════════════════════════════════════════════════════
  // PERMISOS + MARCA (canal nativo real)
  // ═════════════════════════════════════════════════════════════════

  Future<void> _checkPermissions() async {
    bool overlay = false, usage = false;
    try {
      overlay = await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;
    } catch (_) {}
    try {
      usage = await NotarioService.hasPermission();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _overlayGranted = overlay;
      _usageGranted = usage;
    });
  }

  Future<void> _detectBrand() async {
    String manufacturer = '';
    try {
      manufacturer =
          await _channel.invokeMethod<String>('getManufacturer') ?? '';
    } catch (_) {}
    String brand = 'default';
    if (manufacturer.contains('xiaomi') ||
        manufacturer.contains('redmi') ||
        manufacturer.contains('poco')) {
      brand = 'xiaomi';
    } else if (manufacturer.contains('samsung')) {
      brand = 'samsung';
    } else if (manufacturer.contains('huawei') ||
        manufacturer.contains('honor')) {
      brand = 'huawei';
    } else if (manufacturer.contains('oppo') ||
        manufacturer.contains('realme') ||
        manufacturer.contains('oneplus')) {
      brand = 'oppo';
    } else if (manufacturer.contains('vivo') || manufacturer.contains('iqoo')) {
      brand = 'vivo';
    }
    if (mounted) setState(() => _brand = brand);
  }

  Future<void> _requestOverlay() async {
    try {
      await _channel.invokeMethod('requestOverlayPermission');
    } catch (_) {}
  }

  Future<void> _requestUsage() async {
    // Abre directamente la pantalla «Acceso de uso» del sistema con la
    // lista de apps: conceder son 2 toques (vs. la accesibilidad, que
    // exigía desbloquear «ajustes restringidos» y superar 2 avisos).
    try {
      await NotarioService.openSettings();
    } catch (_) {}
  }

  /// v6.8.5 — ¿ya somos el launcher predeterminado del usuario?
  /// RoleManager.ROLE_HOME en Android 10+; fallback pre-Q resolviendo
  /// la actividad HOME por defecto.
  Future<void> _checkDefaultLauncher() async {
    bool isDefault = false;
    try {
      isDefault =
          await _channel.invokeMethod<bool>('isDefaultLauncher') ?? false;
    } catch (_) {}
    if (!mounted) return;
    if (_isDefaultLauncher != isDefault) {
      setState(() => _isDefaultLauncher = isDefault);
    }
  }

  /// Estados del ritual (el CTA los sigue — «una montaña cada vez»):
  ///   permisos pendientes → CORONAR incita a concederlos primero
  ///   permisos listos     → CORONAR abre el diálogo del sistema
  ///   coronado            → CONTINUAR (y el link gris desaparece).
  bool get _permsDone => _overlayGranted && _usageGranted;

  int get _pendingCount =>
      (_overlayGranted ? 0 : 1) + (_usageGranted ? 0 : 1);

  List<String> get _pendingNames => [
        if (!_overlayGranted) 'La Bruma',
        if (!_usageGranted) 'El Notario',
      ];

  /// CORONAR: si faltan permisos, INCITA (destello sobre las tarjetas
  /// pendientes + nota) sin abrir el diálogo del sistema; si están
  /// listos, revela la nota y abre «App de inicio» (ANDROID PREGUNTA →
  /// ELIGE DETOX → SIEMPRE).
  Future<void> _coronate() async {
    await _checkPermissions();
    await _checkDefaultLauncher();
    if (!mounted) return;
    if (!_permsDone) {
      // Incitar sin castigar: destello suave en las tarjetas pendientes
      // y scroll hasta ellas (una sola montaña cada vez).
      _flashPendingCards();
      return;
    }
    if (_isDefaultLauncher) {
      // Ya coronado (p. ej. volvió del diálogo tras elegir DETOX):
      // el botón ya es CONTINUAR — esto es un no-op defensivo.
      _goTour();
      return;
    }
    setState(() => _noteVisible = true);
    await Future.delayed(const Duration(milliseconds: 700));
    try {
      await _channel.invokeMethod('showHomePicker');
    } catch (_) {}
  }

  /// Destello de incitación sobre las tarjetas de permiso pendientes:
  /// borde ember + glow que respira 3 veces (1.8s) y scroll hasta la
  /// primera. El botón NO abre Ajustes por su cuenta — el usuario
  /// mantiene el control (tocar la tarjeta = conceder).
  /// v6.8.7 — sin nota textual: las tarjetas pulsando + el «TOCA PARA
  /// CONCEDER» interno son la única incitación (lo pidió el Director:
  /// quitar el «pendiente bruma y escudo»).
  void _flashPendingCards() {
    final first = !_overlayGranted ? _brumaCardKey : _escudoCardKey;
    final ctx = first.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        alignment: 0.4,
      );
    }
    final pulseBruma = !_overlayGranted;
    final pulseEscudo = !_usageGranted;
    setState(() {
      if (pulseBruma) _pulseBruma = true;
      if (pulseEscudo) _pulseEscudo = true;
    });
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      setState(() {
        _pulseBruma = false;
        _pulseEscudo = false;
      });
    });
  }

  // ═════════════════════════════════════════════════════════════════
  // NAVEGACIÓN — v6.0.0: welcome → diagnosis → ceremony → corona
  // → tour. El aha (FUEGO ENCENDIDO) llega ANTES que cualquier
  // diálogo del sistema; la configuración (enemigo/pacto/favoritas)
  // queda DESPUÉS de la coronación, como manda Fogg.
  // ═════════════════════════════════════════════════════════════════

  void _goDiagnosis() {
    setState(() => _phase = _Phase.diagnosis);
    _persistPhase();
    _loadResumeFlags();
  }

  void _goCeremony() {
    // v6.0.0 — la ceremonia ya NO sella la puerta de permisos (viene
    // ANTES que ellos): el sellado ocurre en _goTour, cuando el
    // ritual de la coronación ha terminado con las 2 llaves.
    // v14.38 · LA CASA DEL TIRÓN — la casa nace AQUÍ, bajo la
    // ceremonia: el Director la lee despacio (y la corona después),
    // así el WebView pinta con toda calma mientras tanto. Cuando
    // toque entrar, la casa lleva MINUTOS vestida.
    CrashGuard.diag('v1438', 'casa montada bajo ceremonia');
    setState(() {
      _phase = _Phase.ceremony;
      _casaMontada = true;
    });
    _persistPhase();
  }

  /// v6.8.0 (LA CORONACIÓN → reanudación): la coronación ya se sella
  /// con las llaves; el regreso tras una recreación de la activity
  /// (recientes / proceso muerto) recarga flags y estado del launcher
  /// ANTES del primer frame de la corona — el congelamiento que el
  /// Director reportó al deslizar y volver nace de aquí: la pantalla
  /// montaba con `_resumeCorona` sin cargar y sin saber si éramos ya
  /// el launcher por defecto.
  Future<void> _goCorona() async {
    // v14.37 · LA CASA YA ESPERA — al entrar en la corona la casa
    // ya vive debajo (nacida bajo la ceremonia en v14.38): carga y
    // pinta en silencio mientras el Director lee «Su solución».
    // La textura del WebView se adjunta AQUÍ, bajo pantalla opaca —
    // no en la transición (donde HyperOS la mataba).
    setState(() {
      _phase = _Phase.corona;
      _casaMontada = true; // por si la reanudación saltó la ceremonia
    });
    _persistPhase();
    await _loadResumeFlags();
    await _checkDefaultLauncher();
  }

  Future<void> _sealPermissionsGate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('fuego_permissions_granted', true);
    } catch (_) {}
  }

  Future<void> _goTour() async {
    if (!mounted) return;
    // v6.0.0 — la coronación precede al tour: si el ritual se cerró
    // CON las 2 llaves (overlay + acceso de uso), sellar también la
    // puerta de permisos: así la PermissionsGateScreen redundante
    // JAMÁS aparece tras el bautismo (el usuario ya concedió exactamente
    // lo mismo que ella exigía).
    if (_permsDone) _sealPermissionsGate();
    // v14.31 · EL TOUR DEL FUENTE, EN SU SITIO (orden del Director:
    // «cuando acabes el tour, luego ya aparece lo de bloquear las
    // apps y lo de darle a notificaciones»). El +5 de bienvenida
    // VUELA al número del fuego de la casa ANTES de las tarjetas
    // (DdpBonusFlightOverlay del fuente, welcomeBonusPending), el
    // DdpTourOverlay del fuente dibuja las 8 tarjetas con sus
    // spotlights anclados a la casa REAL, y al acabar siguen EL
    // ENEMIGO y EL PACTO — el flujo del fuente, tal cual.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ddp_onboarding_phase', 'tour');
    } catch (_) {}
    if (!mounted) return;
    // El RESPALDO primero — la reanudación SIN casa debajo (la
    // activity revivió en pleno tour): el camino viejo sigue vivo.
    if (!_casaMontada) {
      CrashGuard.diag('v1437', 'respaldo: push sin casa');
      Navigator.of(context).pushAndRemoveUntil(
        FadeRoute(
            builder: (_) => CasaVivaScreen(
                fire: context.read<FireService>(),
                tourModo: CasaTourModo.bautismo)),
        (route) => false,
      );
      return;
    }
    // v14.37 · LA CORONA SE FUNDE — en el camino feliz ya NO se
    // empuja ruta nueva: la UI opaca se desvanece (260 ms de seda) y
    // revela la casa que esperaba debajo, YA PINTADA. Cero rutas,
    // cero texturas nuevas en la transición: el 5º blanco murió aquí.
    //
    // v14.38 · LA CASA DEL TIRÓN — el fundido ESPERA al paint: si el
    // móvil fue lento y la casa aún se viste, la corona SE QUEDA
    // (legible, viva) hasta que la pintura se confirma — y entonces
    // se funde sobre la casa vestida. Jamás negro, jamás espera a
    // ciegas: la casa aparece DEL TIRÓN o la corona sigue en pie.
    if (!_casaPintada) {
      CrashGuard.diag('v1438', 'corona espera el paint de la casa');
      final pinto = await _esperarCasaPintada();
      if (!mounted) return;
      if (!pinto) {
        CrashGuard.diag('v1438', 'paint sin llegar (techo 8s): funde igual');
      }
    }
    CrashGuard.diag('v1438', 'corona se funde (casa pintada)');
    setState(() => _coronaFunda = false);
  }

  /// v14.38 · La corona espera (techo 8 s) a que la casa confirme su
  /// primer paint — el callback onPrimeraPintura de CasaVivaScreen.
  Future<bool> _esperarCasaPintada() async {
    // v15.9 · techo 5 s (la casa v15 pinta bajo la corona en <2 s en
    // el banco; 8 s era una eternidad muerta cuando algo fallaba).
    final techo = DateTime.now().add(const Duration(seconds: 5));
    while (mounted && !_casaPintada && DateTime.now().isBefore(techo)) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    return _casaPintada;
  }

  /// v14.38 · La casa confirmó su pintura: si la corona estaba
  /// esperando, ya puede fundirse (el flag la libera).
  void _casaPintadaCb() {
    if (!mounted) return;
    _casaPintada = true;
    CrashGuard.diag('v1438', 'paint confirmado bajo la corona');
  }

  @override
  Widget build(BuildContext context) {
    // v14.37 · LA CASA YA ESPERA — la casa vive DEBAJO de toda la UI
    // del bautismo: nace al entrar en la corona y PINTA mientras el
    // Director lee. Al entrar, la corona se FUNDE (260 ms) sobre ella:
    // cero rutas nuevas, cero texturas adjuntándose en la transición.
    return Stack(
      children: [
        // La casa que espera, debajo de todo (llave estable).
        if (_casaMontada) _buildCasa(),
        // La UI opaca del bautismo, ENCIMA — se funde al entrar y
        // deja de tocar (IgnorePointer) para que la casa respire.
        IgnorePointer(
          ignoring: !_coronaFunda,
          child: AnimatedOpacity(
            opacity: _coronaFunda ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 260),
            onEnd: () {
              // El fundido acabó: el tour se arma SOLO AHÍ — la casa
              // ya estaba pintada, ahora sí corren las tarjetas.
              if (!_coronaFunda && !_tourArmado && mounted) {
                CrashGuard.diag('v1437', 'tour armado tras fundido');
                setState(() => _tourArmado = true);
              }
            },
            child: Scaffold(
              backgroundColor: DdpColors.bg,
              // v6.8.2 — la atmósfera del prototipo: glow naranja
              // superior, lift radial y grano de película (la
              // «esencia premium»).
              body: DdpAtmosphere(
                child: SafeArea(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0.02, 0),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _buildPhase(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// v14.37 · LA CASA QUE ESPERA — la casa viva montada bajo la
  /// corona con LLAVE ESTABLE (sin ella el elemento renacería al
  /// fundirse la corona y la textura se re-adjuntaría: el bug).
  /// Nace con tourModo null (solo carga y pinta); el tour llega al
  /// acabar el fundido — didUpdateWidget lo recibe SIN renacerla
  /// (misma textura, mismo controlador, misma casa).
  Widget _buildCasa() {
    return CasaVivaScreen(
      key: const ValueKey('casa-espera'),
      fire: context.read<FireService>(),
      tourModo: _tourArmado ? CasaTourModo.bautismo : null,
      // v14.38 · LA CASA DEL TIRÓN — la corona sólo se funde cuando
      // la casa confirma su pintura de verdad.
      onPrimeraPintura: _casaPintadaCb,
    );
  }

  Widget _buildPhase() {
    switch (_phase) {
      case _Phase.welcome:
        return _welcomeScreen();
      case _Phase.diagnosis:
        return _diagnosisScreen();
      case _Phase.ceremony:
        // `resume` — si la activity se recreó EN la ceremonia, se monta
        // ya completa (fuego encendido + textos visibles, sin ascenso).
        return DdpCeremonyScreen(
          onContinue: _goCorona,
          resume: widget.initialPhase == 'ceremony',
        );
      case _Phase.corona:
        return _coronaScreen();
    }
  }

  // ═════════════════════════════════════════════════════════════════
  // FASE 1 — BIENVENIDA
  // ═════════════════════════════════════════════════════════════════

  Widget _welcomeScreen() {
    return Padding(
      key: const ValueKey('welcome'),
      padding: const EdgeInsets.fromLTRB(28, 0, 28, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(flex: 3),
          // Título — Sora 48 w300, typewriter con cursor.
          SizedBox(
            width: double.infinity,
            child: DdpTypewriter(
              text: _title,
              style: DdpType.display,
              speed: 65, // título GRANDE → tecleo lento y dramático
              punctPause: 260,
              startDelay: 380,
              instant: _resumeWelcome, // activity recreada → ya escrito
              onDone: () => setState(() => _titleDone = true),
            ),
          ),
          SizedBox(height: 30),
          // Cuerpo — Sora 15 w300. La altura final se reserva desde el
          // principio con el texto completo invisible (anti layout-shift,
          // como reserveTypeSpace del prototipo).
          //
          // v6.8.11 — FIX «USTED YA LO SABE SE BAJA AL COMPLETARSE»:
          // ANTES el body slot cambiaba condicionalmente entre
          // `Opacity(0, Text)` (altura natural del RenderParagraph) y
          // `DdpTypewriter` (SizedBox con `tp.height` del TextPainter).
          // Aunque en teoría ambas alturas deberían ser idénticas, en la
          // práctica pequeñas diferencias sub-pixel entre el
          // RenderParagraph interno del Text y el TextPainter cacheado
          // del DdpRevealText hacían que el body slot creciese ~1-2px al
          // montarse el DdpTypewriter → los Spacers redistribuían → el
          // título «Usted ya lo sabe» se desplazaba hacia abajo un poco
          // (lo que el Director vio como «se baja un poco, queda feo»).
          //
          // FIX DEFINITIVO: el body slot es ahora un Stack. El
          // `Opacity(0, Text)` está SIEMPRE montado (es el hijo
          // non-positioned → determina el tamaño del Stack). El
          // `DdpTypewriter` se monta en `Positioned.fill` (hijo
          // positioned → NO afecta el tamaño del Stack). Así, cuando
          // `_titleDone` pasa a true, el DdpTypewriter entra ENCIMA del
          // placeholder invisible SIN que el body slot cambie de
          // altura → cero redistribución de Spacers → cero shift del
          // título.
          SizedBox(
            width: double.infinity,
            child: Stack(
              children: [
                // Placeholder invisible SIEMPRE montado: sostiene el
                // layout del body slot. Su altura (calculada por el
                // RenderParagraph interno del Text) es la referencia
                // estable para el Stack.
                      Opacity(
                  opacity: 0,
                  child: Text(
                    _body,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 15,
                      fontWeight: FontWeight.w300,
                      height: 1.7,
                      letterSpacing: 0.1,
                      color: DdpColors.muted,
                    ),
                  ),
                ),
                // DdpTypewriter SOLO cuando el título ha terminado.
                // Positioned.fill: rellena el Stack SIN alterar su
                // tamaño → el body slot no crece al montarse.
                if (_titleDone)
                  Positioned.fill(
                    child: DdpTypewriter(
                      text: _body,
                      style:       TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 15,
                        fontWeight: FontWeight.w300,
                        height: 1.7,
                        letterSpacing: 0.1,
                        color: DdpColors.muted,
                      ),
                      speed: 36,
                      startDelay: 260,
                      instant: _resumeWelcome,
                      onDone: () => setState(() => _bodyDone = true),
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(flex: 4),
          // EMPEZAR — se revela SOLO tras todas las frases (fade + rise).
          AnimatedOpacity(
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOut,
            opacity: _bodyDone ? 1 : 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOut,
              offset: _bodyDone ? Offset.zero : const Offset(0, 0.27),
              child: _bodyDone
                  ? DdpButton(
                      label: 'EMPEZAR',
                      onTap: _goDiagnosis,
                      letterSpacing: 4)
                  : SizedBox(height: 52),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FASE 2 — EL DIAGNÓSTICO (v6.0.0): absolución + enemigo + anclaje
  // + etiqueta Voss. Un solo gesto por pantalla (Fogg: reducir ciclos
  // mentales): el CTA ASÍ ES es lo único que se puede tocar.
  // ═════════════════════════════════════════════════════════════════

  /// Arranca la cascada del anclaje: cada 700 ms sube una etapa
  /// (ancla 1 → 2 → 3 → etiqueta → CTA). Determinista: sin animación
  /// de números, solo revelado secuencial — el puñetazo es el ORDEN
  /// (3 → 45 → 9), no el movimiento.
  void _beginAnchorCascade() {
    if (_anchorStage > 0) return; // ya arrancó (o reanudación)
    // v17.6.0 (orden del Director): los tres datos nacen MÁS TARDE —
    // el cuerpo acaba de decir su verdad y el silencio respira un
    // instante antes del puñetazo numérico (antes salían muy rápido).
    Future.delayed(const Duration(milliseconds: 1100), _bumpAnchorStage);
  }

  void _bumpAnchorStage() {
    if (!mounted || _phase != _Phase.diagnosis) return;
    setState(() => _anchorStage++);
    if (_anchorStage < 5) {
      // v17.6.0 · cadencia algo más lenta: 3 → 45 → 9, con aire.
      Future.delayed(const Duration(milliseconds: 850), _bumpAnchorStage);
    }
  }

  Widget _diagnosisScreen() {
    final resume = _resumeDiagnosis;
    // En reanudación (activity recreada): todo visible YA, sin teclear.
    final stage = resume ? 5 : _anchorStage;
    final showBody = _diagTitleDone || resume;
    final revealAnchors = _diagBodyDone || resume;
    return Padding(
      key: const ValueKey('diagnosis'),
      padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('EL DIAGNÓSTICO', style: DdpType.kickerGlow),
          SizedBox(height: 14),
          // ── Título: la absolución (Stack anti layout-shift, como la
          //    bienvenida: placeholder invisible SIEMPRE montado) ──
          // v17.6.0 · FUENTES DE «SU SOLUCIÓN» (orden del Director): el
          // título del diagnóstico usa EL MISMO cuerpo tipográfico que
          // la coronación — Sora 53 con FittedBox de protección — y el
          // cuerpo de abajo respira en el 17 de siempre. Misma voz,
          // misma escala, una sola casa.
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DdpTypewriter(
                text: BautismoAnchor.absolucion,
                speed: 55,
                punctPause: 260,
                startDelay: 380,
                instant: resume,
                onDone: () => setState(() => _diagTitleDone = true),
                // DdpColors.fg es static final (vive en runtime): un
                // TextStyle const con él no compila. Sin const.
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 53,
                  fontWeight: FontWeight.w300,
                  height: 1.05,
                  color: DdpColors.fg,
                ),
              ),
            ),
          ),
          SizedBox(height: 10),
          // ── Cuerpo: el enemigo nombrado ──
          SizedBox(
            width: double.infinity,
            child: showBody
                ? DdpTypewriter(
                    text: BautismoAnchor.cuerpo,
                    // v17.6.0 · el 17 de «Su solución».
                    style: DdpType.sub.copyWith(fontSize: 17),
                    speed: 34,
                    startDelay: 300,
                    instant: resume,
                    onDone: () {
                      setState(() => _diagBodyDone = true);
                      _beginAnchorCascade();
                    },
                  )
                : Opacity(
                    opacity: 0,
                    child: Text(
                      BautismoAnchor.cuerpo,
                      style: DdpType.sub.copyWith(fontSize: 17),
                    ),
                  ),
          ),
          SizedBox(height: 22),
          // ── EL ANCLAJE: revelado escalonado 3 → 45 → 9 ──
          Expanded(
            child: SingleChildScrollView(
              physics: revealAnchors
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                opacity: revealAnchors ? 1 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < BautismoAnchor.anclas.length; i++)
                      _anchorRow(BautismoAnchor.anclas[i], visible: stage > i),
                    // ── La etiqueta Voss: la identidad que adopta ──
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOut,
                      opacity: stage >= 4 ? 1 : 0,
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOut,
                        offset: stage >= 4
                            ? Offset.zero
                            : const Offset(0, 0.15),
                        child: Padding(
                          padding: const EdgeInsets.only(top: 18, left: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                    color: FColors.flameAt(0.6), width: 1.5),
                              ),
                            ),
                            padding: const EdgeInsets.only(left: 12),
                            child:       Text(
                              BautismoAnchor.etiqueta,
                              style: TextStyle(
                                fontFamily: 'Sora',
                                fontSize: 15,
                                fontWeight: FontWeight.w300,
                                height: 1.5,
                                letterSpacing: 0.1,
                                color: DdpColors.fg,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ── CTA: ASÍ ES — el «that's right» de Voss ──
          AnimatedOpacity(
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOut,
            opacity: stage >= 5 ? 1 : 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOut,
              offset: stage >= 5 ? Offset.zero : const Offset(0, 0.27),
              child: stage >= 5
                  ? DdpButton(
                      label: BautismoAnchor.cta,
                      onTap: _goCeremony,
                      fire: true,
                      letterSpacing: 4,
                    )
                  : SizedBox(height: 52),
            ),
          ),
        ],
      ),
    );
  }

  /// Una fila del anclaje: cifra grande (Bebas + brasa) + dos líneas.
  /// La cifra sale SIEMPRE de BautismoAnchor (nunca escrita a mano).
  Widget _anchorRow(({String cifra, String linea1, String linea2}) ancla,
      {required bool visible}) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOut,
      opacity: visible ? 1 : 0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOut,
        offset: visible ? Offset.zero : const Offset(0, 0.12),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 74,
                child: Text(
                  ancla.cifra,
                  style:       TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 44,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 1.5,
                    height: 1.0,
                    color: DdpColors.fireBright,
                    shadows: [
                      Shadow(color: FColors.flameSoft, blurRadius: 18),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ancla.linea1,
                      style:       TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 2,
                        height: 1.4,
                        color: DdpColors.fireBright,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      ancla.linea2,
                      style:       TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w300,
                        height: 1.45,
                        color: DdpColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FASE 4 — CORONACIÓN
  // ═════════════════════════════════════════════════════════════════

  Widget _coronaScreen() {
    final coronated = _isDefaultLauncher;
    final ritualDone = _permsDone && coronated;
    // v6.8.7 — REVEAL ESCALONADO: los permisos + CTA aparecen SOLO tras
    // completarse TODO el texto de arriba (fade, lo pidió el Director).
    // En reanudación (activity recreada) aparecen ya visibles.
    final revealPermits = _coronaBodyDone || _resumeCorona;
    return Padding(
      key: const ValueKey('corona'),
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── HEADER (fijo arriba — kicker + título + cuerpo typewriter) ──
          // El header ocupa su espacio natural y NUNCA scrollea: en el
          // móvil del Director (393×852) cabe de sobra.
          Text('LA CORONACIÓN', style: DdpType.kickerGlow),
          SizedBox(height: 14),
          // "Su solución" — Sora 53 centrado (como el prototipo).
          // FittedBox + espacio duro (\u00A0) → NUNCA se parte en
          // «su» / «solución» en pantallas estrechas.
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DdpTypewriter(
                text: 'Su\u00A0solución',
                textAlign: TextAlign.center,
                speed: 62, // título grande → lento
                punctPause: 260,
                startDelay: 560,
                instant: _resumeCorona,
                onDone: () => setState(() => _h2Done = true),
                style:       TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 53,
                  fontWeight: FontWeight.w300,
                  height: 1.05,
                  color: DdpColors.fg,
                ),
              ),
            ),
          ),
          SizedBox(height: 14),
          // Texto de abajo — arranca SOLO cuando «Su solución» ha
          // TERMINADO (secuencia pedida por el Director: «primero
          // acabe su solución, y luego el texto de abajo»). Altura
          // reservada con el texto completo invisible (anti shift).
          // Al terminar → _coronaBodyDone → FADE de permisos + CTA.
          SizedBox(
            width: double.infinity,
            child: _h2Done
                ? DdpTypewriter(
                    text: _coronaBody,
                    speed: 34,
                    startDelay: 300,
                    instant: _resumeCorona,
                    onDone: () => setState(() => _coronaBodyDone = true),
                    style:       TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 17,
                      fontWeight: FontWeight.w300,
                      height: 1.65,
                      letterSpacing: 0.1,
                      color: DdpColors.muted,
                    ),
                  )
                :       Opacity(
                    opacity: 0,
                    child: Text(
                      _coronaBody,
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 17,
                        fontWeight: FontWeight.w300,
                        height: 1.65,
                        letterSpacing: 0.1,
                        color: DdpColors.muted,
                      ),
                    ),
                  ),
          ),
          // ── CUERPO SCROLLEABLE (permisos) — solo si no cabe ──
          // El fadeIn es el REVEAL ESCALONADO pedido por el Director:
          // los cajones de permisos aparecen con un fade suave después
          // de que TODO el texto de arriba se haya escrito.
          Expanded(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOut,
              opacity: revealPermits ? 1 : 0,
              child: SingleChildScrollView(
                controller: _coronaScroll,
                padding: const EdgeInsets.only(top: 20, bottom: 8),
                physics: revealPermits
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Tarjetas de permiso ──
                    _KeyPermissionCard(
                      key: _brumaCardKey,
                      granted: _overlayGranted,
                      kind: _KeyKind.bruma,
                      brand: _brand,
                      pulse: _pulseBruma,
                      onTap: _requestOverlay,
                    ),
                    SizedBox(height: 10),
                    _KeyPermissionCard(
                      key: _escudoCardKey,
                      granted: _usageGranted,
                      kind: _KeyKind.escudo,
                      brand: _brand,
                      pulse: _pulseEscudo,
                      onTap: _requestUsage,
                    ),
                    SizedBox(height: 14),
                    // v6.8.7 — Nota SOLO cuando ya hay permisos y solo
                    // falta elegir el launcher. El estado «pendiente
                    // bruma y escudo» ya NO se muestra: las tarjetas
                    // mismas con TOCA PARA CONCEDER + el destello de
                    // incitación bastan (lo pidió el Director).
                    AnimatedSize(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOut,
                      alignment: Alignment.topCenter,
                      child: (_noteVisible && _permsDone && !coronated)
                          ? Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: FColors.flameSoft,
                                    width: 0.5),
                                borderRadius: BorderRadius.circular(2),
                                color: FColors.flameAt(0.04),
                                boxShadow: [
                                  BoxShadow(
                                      color: FColors.flameAt(0.18),
                                      blurRadius: 30,
                                      spreadRadius: -8),
                                ],
                              ),
                              child:       Text(
                                // v2.9.33 — nombre nuevo del launcher +
                                // diálogo nativo RoleManager: «Elige tu
                                // app de inicio» con botón SIEMPRE.
                                'Vuelva aquí tras elegir DOPAMINE DETOX '
                                'PHONE como su app de inicio.',
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w300,
                                  height: 1.55,
                                  color: DdpColors.fireBright,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ── BOTTOM FIJO — botones SIEMPRE visibles en pantalla ──
          // (lo pidió el Director: «que los botones de abajo, tanto el
          // gris, salgan en la pantalla; quiero que sea scrolleable
          // todo lo demás solo si no cabe»). El fadeIn acompaña al
          // reveal escalonado: el bottom aparece junto con los permisos.
          AnimatedOpacity(
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOut,
            opacity: revealPermits ? 1 : 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 8),
                // ── CTA consciente del estado ──
                // v2.9.33 — nombre completo del launcher (el mismo que
                // aparece en el diálogo nativo del sistema). El botón
                // escala su texto si hiciera falta (FittedBox DdpButton).
                DdpButton(
                  label: ritualDone
                      ? 'CONTINUAR'
                      : 'CORONAR DOPAMINE DETOX PHONE',
                  // v6.0.0 — tras el ritual completo, el testigo va al
                  // Home (+5 + tour). La configuración (ENEMIGO/PACTO)
                  // queda DESPUÉS, como manda Fogg.
                  onTap: ritualDone ? _goTour : _coronate,
                  fire: !ritualDone,
                ),
                SizedBox(height: 14),
                // ── Flujo de 3 chips ──
                const _CoronaFlow(),
                // ── Link «hacerlo más tarde» (gris) ──
                // Solo mientras falte algo; al coronar DESAPARECE.
                AnimatedSize(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: ritualDone
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 4),
                          child: Center(
                            child: TextButton(
                              // v6.0.0 — «más tarde» salta al Home+tour
                              // SIN permisos; la PermissionsGateScreen
                              // recoge al usuario después (red de
                              // seguridad intacta). La puerta abierta
                              // es Brehm: sin fricción forzada.
                              onPressed: _goTour,
                              style: TextButton.styleFrom(
                                // v6.7.0 (EL RETORNO): link discreto de
                                // siempre — sin área táctil agrandada.
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                minimumSize: Size.zero,
                              ),
                              child:       Text(
                                'hacerlo más tarde →',
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: 1.5,
                                  color: DdpColors.deep,
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// TARJETA DE PERMISO — La Bruma / El Escudo Antitrampas
// ═════════════════════════════════════════════════════════════════════

enum _KeyKind { bruma, escudo }

class _KeyPermissionCard extends StatefulWidget {
  final bool granted;
  final _KeyKind kind;
  final String brand;
  final VoidCallback onTap;

  /// v6.8.5 — destello de incitación: cuando el usuario toca CORONAR
  /// sin permisos, la tarjeta pendiente respira en ember 1.8s para
  /// señalar QUÉ hay que conceder (una sola montaña cada vez).
  final bool pulse;

  const _KeyPermissionCard({
    super.key,
    required this.granted,
    required this.kind,
    required this.brand,
    required this.onTap,
    this.pulse = false,
  });

  @override
  State<_KeyPermissionCard> createState() => _KeyPermissionCardState();
}

class _KeyPermissionCardState extends State<_KeyPermissionCard>
    with SingleTickerProviderStateMixin {
  bool _open = false;

  /// Pulso suave (opacity 0→.55→0 ×3) mientras `widget.pulse`.
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  @override
  void initState() {
    super.initState();
    // v15.8 · PERF · «EL BORDE QUE RESPIRA SOLO»: muere el listener
    // que reconstruía ESTA tarjeta por frame (600 ms por ciclo, todo
    // el onboarding). El pulso viaja ahora por AnimatedBuilder — solo
    // el borde se repinta, el resto de la tarjeta vive en paz.
  }

  @override
  void didUpdateWidget(covariant _KeyPermissionCard old) {
    super.didUpdateWidget(old);
    // v6.8.5 — al CONCEDER el permiso, el acordeón «CÓMO HACERLO» se
    // pliega SOLO: los pasos ya no hacen falta (lo pidió el Director:
    // «cuando tenga los permisos activados, si abrí el desplegable,
    // que se cierre automático»).
    if (!old.granted && widget.granted && _open) {
      setState(() => _open = false);
    }
    if (widget.pulse && !old.pulse) {
      _pulseCtrl.repeat(reverse: false);
    } else if (!widget.pulse && old.pulse) {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  bool get _isBruma => widget.kind == _KeyKind.bruma;

  String get _title => _isBruma ? 'La Bruma' : 'El Notario';

  String get _subtitle => widget.granted
      ? (_isBruma
          ? 'Activa · la bruma cubre apps externas.'
          : 'Activo · su foco cuenta para la liga.')
      // v6.1.0 (PULIDO): el registro de la coronación es USTED —
      // «cuando te pases» era reliquia del prototipo.
      : (_isBruma
          ? 'Cubre Instagram o TikTok con bruma y silencio cuando se pase.'
          : 'Sin él su racha no puntúa. Vigila el juego limpio, no a usted.');

  List<String> get _steps {
    final m = kPermSteps[widget.brand] ?? kPermSteps['default']!;
    return _isBruma ? m['overlay']! : m['usage']!;
  }

  @override
  Widget build(BuildContext context) {
    final granted = widget.granted;
    // v15.8 · PERF: el pulso de incitación (onda triangular 0→1→0,
    // 600 ms por ciclo) vive AHORA en un AnimatedBuilder — sin el
    // listener que reconstruía la tarjeta por frame con setState.
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, _) {
      final pv =
          widget.pulse ? (1 - (_pulseCtrl.value * 2 - 1).abs()) : 0.0;
      final pulseBorder = pv * 0.5;
      return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      padding: EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: granted
              ? [FColors.flameAt(0.04), FColors.scrim(0.18)]
              : [FColors.mist(0.02), FColors.scrim(0.12)],
        ),
        color: DdpColors.card,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(
          color: granted
              ? FColors.flameAt(0.5)
              : (widget.pulse
                  ? Color.lerp(DdpColors.borderHair, DdpColors.rescalo,
                      0.3 + pv * 0.5)!
                  : DdpColors.borderHair),
          width: 0.5 + pulseBorder,
        ),
        boxShadow: granted
            ? [
                BoxShadow(
                    color: FColors.flameAt(0.2),
                    blurRadius: 48,
                    spreadRadius: -10),
                BoxShadow(
                    color: FColors.flameAt(0.08),
                    blurRadius: 1,
                    spreadRadius: 0,
                    offset: Offset(0, 0)),
              ]
            : (widget.pulse
                ? [
                    BoxShadow(
                        color: Color(0x59E0421B)
                            .withValues(alpha: 0.3 + pv * 0.3),
                        blurRadius: 28 + pv * 18,
                        spreadRadius: -6),
                    BoxShadow(
                        color: FColors.scrim(0.6),
                        blurRadius: 30,
                        offset: Offset(0, 12),
                        spreadRadius: -16),
                  ]
                : [
                    BoxShadow(
                        color: FColors.scrim(0.55),
                        blurRadius: 30,
                        offset: Offset(0, 12),
                        spreadRadius: -16),
                  ]),
      ),
      child: Column(
        children: [
          // ── Cabecera (tappable para conceder) ──
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: granted ? null : widget.onTap,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icono artesanal → check con glow al conceder.
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: granted
                      ? Container(
                          key: const ValueKey('granted'),
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                  color: FColors.flameAt(0.5), blurRadius: 8),
                            ],
                          ),
                          child: DdpCheckIcon(size: 26),
                        )
                      : _isBruma
                          ? DdpBrumaIcon(
                              key: ValueKey('bruma'), size: 26)
                          : DdpEscudoIcon(
                              key: ValueKey('escudo'), size: 26),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title,
                        style:       TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.3,
                          height: 1.2,
                          color: DdpColors.fg,
                        ),
                      ),
                      SizedBox(height: 5),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w300,
                          height: 1.5,
                          letterSpacing: 0.1,
                          color: granted
                              ? FColors.emberAt(0.7)
                              : DdpColors.muted,
                        ),
                        child: Text(_subtitle),
                      ),
                      if (!granted) ...[
                        SizedBox(height: 8),
                              Text(
                          'TOCA PARA CONCEDER',
                          style: TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 2,
                            color: DdpColors.fireBright,
                            height: 1.3,
                          ),
                        ),
                      ],
                      SizedBox(height: 12),
                      // ── CÓMO HACERLO (acordeón) ──
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _open = !_open),
                        child: Row(
                          children: [
                            DdpChevronIcon(rotated: _open),
                            SizedBox(width: 8),
                                  Text(
                              'CÓMO HACERLO',
                              style: TextStyle(
                                fontFamily: 'Sora',
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 2,
                                color: DdpColors.fireBright,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                // Check / chevron derecho.
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: granted
                      ? DdpCheckIcon(
                          key: ValueKey('chk'), size: 14)
                      : DdpChevronIcon(
                          key: ValueKey('chev'),
                          size: 12,
                          color: DdpColors.deep,
                        ),
                ),
              ],
            ),
          ),
          // ── Acordeón con pasos por marca ──
          AnimatedSize(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open
                ? Container(
                    margin: const EdgeInsets.only(left: 4, top: 12),
                    padding: const EdgeInsets.fromLTRB(14, 14, 0, 4),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                            color: FColors.flameAt(0.25), width: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _steps.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 20,
                                  child: Text(
                                    '${i + 1}.',
                                    style:       TextStyle(
                                      fontFamily: 'JetBrainsMono',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      height: 1.55,
                                      color: DdpColors.fireBright,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _steps[i],
                                    style:       TextStyle(
                                      fontFamily: 'Sora',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w300,
                                      height: 1.55,
                                      letterSpacing: 0.1,
                                      color: DdpColors.fg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        // v6.7.0 (EL RETORNO · EL AVISO DE XIAOMI): la
                        // línea de calma BAJO los pasos del Notario. El
                        // Director: «me lanza el aviso ese que puede dar
                        // miedo a los usuarios». El aviso del OS no se
                        // puede callar — pero el usuario que ya leyó
                        // QUÉ le dirá y POR QUÉ es seguro, lo ve sin
                        // susto (priming de permisos, no marketing).
                        if (!granted && !_isBruma)
                          Padding(
                            padding: const EdgeInsets.only(
                                left: 20, top: 4, bottom: 10),
                            child: Text(
                              'Si su móvil le enseña un aviso al activarlo: '
                              'es el texto estándar del sistema, no una '
                              'alerta sobre FUEGO. Nada se envía, nada se '
                              'recopila — y puede revocarlo cuando quiera.',
                              style:       TextStyle(
                                fontFamily: 'Sora',
                                fontSize: 10,
                                fontWeight: FontWeight.w300,
                                height: 1.55,
                                letterSpacing: 0.1,
                                color: DdpColors.deep,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      );
      },
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// FLUJO DE 3 CHIPS — ANDROID PREGUNTA → ELIGE DETOX → SIEMPRE
// ═════════════════════════════════════════════════════════════════════

class _CoronaFlow extends StatelessWidget {
  const _CoronaFlow();

  @override
  Widget build(BuildContext context) {
    // v6.8.4 FIX (cazado por la réplica móvil a 360×800): el Row de los
    // 3 chips desbordaba 2.7px en pantallas estrechas. FittedBox con
    // scaleDown → a 393 se ve EXACTAMENTE igual (1:1 con la preview) y
    // en móviles más estrechos se escala con elegancia en vez de
    // desbordar.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _FlowChip(n: '1', label: 'ANDROID\nPREGUNTA'),
          SizedBox(width: 6),
          DdpFlowArrow(),
          SizedBox(width: 6),
          _FlowChip(n: '2', label: 'ELIGE\nDETOX PHONE'),
          SizedBox(width: 6),
          DdpFlowArrow(),
          SizedBox(width: 6),
          _FlowChip(n: '3', label: 'SIEMPRE', highlight: true),
        ],
      ),
    );
  }
}

class _FlowChip extends StatelessWidget {
  final String n;
  final String label;
  final bool highlight;
  _FlowChip({required this.n, required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [FColors.mist(0.02), FColors.scrim(0.2)],
        ),
        border: Border.all(
          color: highlight ? FColors.emberAt(0.35) : DdpColors.border,
          width: 0.5,
        ),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
              color: FColors.scrim(0.5),
              blurRadius: 16,
              offset: Offset(0, 6),
              spreadRadius: -10),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: FColors.emberAt(0.45),
                width: 0.5,
              ),
            ),
            child: Text(
              n,
              style:       TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: DdpColors.fireBright,
                shadows: [Shadow(color: FColors.flameSoft, blurRadius: 8)],
              ),
            ),
          ),
          SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 8,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              height: 1.35,
              color: highlight ? DdpColors.fireBright : DdpColors.muted,
              shadows: highlight
                  ? [Shadow(color: FColors.flameAt(0.35), blurRadius: 10)]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
// PASOS DE PERMISO POR MARCA (igual que el prototipo v6.8.0)
// ═════════════════════════════════════════════════════════════════════

const Map<String, Map<String, List<String>>> kPermSteps = {
  'xiaomi': {
    'overlay': [
      'Abre Ajustes',
      'Toca Protección de la privacidad (en MIUI 14: Aplicaciones → Permisos)',
      'Toca Permisos especiales',
      'Toca «Mostrar sobre otras apps»',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor «Permitir mostrar sobre otras apps»',
    ],
    'usage': [
      // v6.7.0 (EL RETORNO · EL AVISO DE XIAOMI): el Director denunció
      // que MIUI/HyperOS muestra un aviso que «puede dar miedo» al
      // activar el acceso de uso (el mismo tono que el de
      // accesibilidad que ya eliminamos). No se puede callar al OS —
      // pero se puede desactivar su miedo ANTES: priming honesto en
      // el primer paso (permission UX: explica el aviso ANTES de que
      // aparezca y el aviso deja de asustar).
      'Xiaomi le mostrará un aviso del sistema: es el texto ESTÁNDAR '
          'para este permiso — el mismo que ve en cualquier app que lo '
          'pida. FUEGO no recopila nada: todo se queda en su móvil.',
      'Se abre la lista «Estadísticas de uso» del sistema',
      'Busca y toca Dopamine Detox',
      'Activa «Permitir acceso de uso»',
      'Si la lista no se abrió: Ajustes → Privacidad y protección → '
          'Permisos especiales → Estadísticas de uso',
    ],
  },
  'samsung': {
    'overlay': [
      'Abre Ajustes',
      'Toca Aplicaciones',
      'Toca «Acceso especial de la app»',
      'Toca «Mostrar sobre otras apps»',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor «Permitido»',
    ],
    'usage': [
      'Se abre la pantalla «Acceso de uso» del sistema',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor «Permitido»',
      'Si no se abrió: Ajustes → Aplicaciones → Acceso especial de la app → '
          'Información de uso del dispositivo',
    ],
  },
  'huawei': {
    'overlay': [
      'Abre Ajustes',
      'Toca Aplicaciones',
      'Toca el menú ⋮ → «Acceso especial»',
      'Toca «Mostrar sobre otras apps»',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor',
    ],
    'usage': [
      'Se abre la pantalla «Estadísticas de uso» del sistema',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor',
      'Si no se abrió: Ajustes → Aplicaciones → Acceso especial → '
          'Estadísticas de uso',
    ],
  },
  'oppo': {
    'overlay': [
      'Abre Ajustes',
      'Toca Aplicaciones',
      'Toca «Acceso especial de la app»',
      'Toca «Mostrar sobre otras apps» (puede ser «Ventana flotante»)',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor',
    ],
    'usage': [
      'Se abre la pantalla «Acceso de uso» del sistema',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor',
      'Si no se abrió: Ajustes → Privacidad → Permisos especiales → '
          '«Estadísticas de uso»',
    ],
  },
  'vivo': {
    'overlay': [
      'Abre Ajustes',
      'Toca Aplicaciones',
      'Toca «Acceso especial de la app»',
      'Toca «Mostrar sobre otras apps» (puede ser «Ventana flotante»)',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor',
    ],
    'usage': [
      'Se abre la pantalla «Acceso de uso» del sistema',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor',
      'Si no se abrió: Ajustes → Privacidad → Permisos especiales → '
          '«Estadísticas de uso»',
    ],
  },
  'default': {
    'overlay': [
      'Abre Ajustes',
      'Toca Aplicaciones',
      'Toca «Acceso especial de la app»',
      'Toca «Mostrar sobre otras aplicaciones»',
      'Busca y toca Dopamine Detox',
      'Activa el interruptor «Permitir mostrar sobre otras apps»',
    ],
    'usage': [
      'Se abre la pantalla «Acceso de uso» del sistema',
      'Busca y toca Dopamine Detox',
      'Activa «Permitir acceso de uso»',
      'Si no se abrió: Ajustes → Aplicaciones → Acceso especial de la app → '
          'Acceso de uso',
    ],
  },
};

