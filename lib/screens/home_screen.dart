// lib/screens/home_screen.dart
// ─────────────────────────────
// FUEGO v1.6.0 — TRADUCCIÓN 1:1 DE LA PREVIEW WEB (page.tsx v1.5.7).
// Cada widget Flutter es traducción directa del DOM/CSS de la preview.
//
// Estructura (replica exacta de page.tsx):
//   Scaffold
//     body: SafeArea
//       GestureDetector (swipes: right→cajón, left→leaderboard, down→Google)
//         Stack (clipBehavior: Clip.none, overflow:visible)
//           Padding (42px top, 24px sides, 24px bottom)
//             Column (flexDirection: column)
//               Row (space-between, alignItems: flex-start, marginBottom: 16)
//                 Column (marginLeft: -8) → reloj 88px + fecha 18px
//                 SizedBox (100×120, overflow: visible) → FireIndicator + intensity + labels
//               if (hasPhoto) → divisoria superior 0.5px
//               Expanded (flex:1, justifyContent: center) → VisualAnchor
//               if (appsRevealed) → divisoria inferior 0.5px
//               SizedBox (minHeight: 140) → apps con opacity
//               Positioned (bottom:12, right:18) → settings icon
//               Positioned (bottom:14, left:18) → MONJE
//           Positioned (bottom:14, left:18) → TELÉFONO
//           Positioned (bottom:14, center) → AJUSTES
//           Positioned (bottom:14, right:42) → CÁMARA

import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'permissions_gate_screen.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:device_apps/device_apps.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/fire_service.dart';
import '../services/audio_fade_service.dart';
import '../services/notario_service.dart';
import '../services/witness_service.dart';
import '../services/secure_settings_service.dart';
import '../services/rank_service.dart';
import '../services/haptic_service.dart';
import '../services/day_frame.dart';
import '../services/near_miss.dart';
import '../widgets/fire_indicator.dart';
import '../widgets/favorite_apps.dart';
import '../widgets/visual_anchor.dart';
import '../widgets/rpe_celebration.dart';
import '../widgets/wall_resist_flight.dart';
import '../widgets/navegante_compass.dart';
import '../services/navegante_service.dart';
import '../widgets/rank_progress.dart';
import '../widgets/reloj_colgado.dart';
import 'app_drawer_screen.dart';
import 'liga_screen.dart'; // v8.0.0: la liga es el canon v37.20
// (leaderboard_screen.dart v6.5.0 queda de archivo)
import 'redemption_screen.dart';
import 'monk_mode_screen.dart';
import 'pass_selection_screen.dart';
import 'peaje_screen.dart';
import 'guard_close_screen.dart';
import 'rank_ceremony_screen.dart';
import 'week_review_screen.dart';
import 'onboarding/ddp_bonus_flight.dart';
import 'onboarding/ddp_odometer.dart';
import 'onboarding/ddp_tour_overlay.dart';
import 'onboarding/tour_targets.dart';
import 'onboarding/ddp_enemy_screen.dart';
import 'favorite_apps_editor_screen.dart';
import 'settings_screen.dart';
import '../theme/fuego_tokens.dart';
import '../theme/f_route.dart';

class HomeScreen extends StatefulWidget {
  /// DDP v6.8: si true, arranca el tour del onboarding (7 pasos) sobre
  /// el home real. Al completarlo, navega a EL PACTO.
  final bool showTour;

  /// v6.8.5 — EL VUELO DEL +5: si true, al llegar aquí se reproduce la
  /// secuencia cinematográfica del bonus (pantalla en oscuro con
  /// spotlight sobre el FUEGO DE LA ESQUINA, chip «+5» con estela de
  /// brasas, impacto 45→50 con onda de choque y «50» fantasma) y SOLO
  /// DESPUÉS arranca el tour con sus tarjetas y flechas.
  final bool welcomeBonusPending;

  const HomeScreen({
    super.key,
    this.showTour = false,
    this.welcomeBonusPending = false,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late Timer _ceremonyTimer; // v15.1.0 §3: solo ceremonias — sin setState

  /// v4.4.1: canal de la puerta nativa (LockoutActivity modo wall).
  /// FIX COMPILACIÓN: faltaba `import 'package:flutter/services.dart'`
  /// (MethodChannel no vive en material.dart) y el const local no
  /// resolvía. Mismo patrón estático que peaje_screen/fire_service.
  static const _passWallChannel =
      MethodChannel('com.fuego.launcher/peaje_alarm');

  bool _appsRevealed = false;
  Timer? _appsRevealTimer;
  /// v5.6.0 (TEXTURA TÁCTIL): hay menú contextual o arrastre activo
  /// en la zona de apps → el velo de 5 s se PAUSA y la zona crece
  /// para la barra de acciones.
  bool _appsInteractionActive = false;
  bool _phraseVisible = false;

  // Swipe accumulator.
  double _verticalDragAccum = 0;
  bool _searchOpened = false;
  // v15.18 · A5 · el drag bajo observación (nacimiento y recorrido).
  double _dragStartY = 0;
  double _dragDy = 0;

  // DDP v6.8: tour del onboarding.
  bool _tourActive = false;

  /// v6.9.24: listener del provider (el vuelo de la batalla).
  void Function()? _fireWallListener;

  // v6.8.5 — vuelo cinematográfico del +5 al fuego de la esquina.
  bool _bonusFlightActive = false;

  // v6.9.24 (EL VUELO DE LA BATALLA): el +N de resistir en el muro
  // vuela con la MISMA animación del tour del onboarding (pedido del
  // Director). Nace SOLO cuando la LEY ANTIFARMO dejó pagar.
  bool _wallFlightActive = false;

  // ─── v4.9.0 «LA ASCENSIÓN» — orquestador de ceremonias ────────
  // Una ceremonia a la vez (el pico no se compite con otro pico:
  // sonido y silencio — escasez estética §3.6). El gate evita el
  // doble push (init + resume + timer pueden coincidir).
  bool _ceremonyInFlight = false;
  DateTime _lastCeremonyCheck = DateTime.fromMillisecondsSinceEpoch(0);

  // ─── v5.15.0 «EL BUCLE» — EL ENCENDIDO (Arsenal §6.3) ──────────
  // El fuego amanece como RESCOLDO en la primera apertura de la
  // ventana matutina (04:00–12:00) y el primer gesto útil del día
  // — tocarlo — lo devuelve a la vida: 3 s de reencendido con
  // respuesta háptica. El controller solo existe mientras anima.
  AnimationController? _encendidoCtrl;
  bool _encendidoCatchDone = false;
  bool _encendidoBloomDone = false;

  @override
  void initState() {
    super.initState();
    // v4.3.0 (FASE BLINDAJE): observar el ciclo de vida para re-chequear
    // el TESTIGO al volver de Ajustes (el usuario activa/desactiva el
    // Escudo fuera de la app — el banner debe reaccionar al vuelo).
    WidgetsBinding.instance.addObserver(this);
    _tourActive = widget.showTour && !widget.welcomeBonusPending;
    _bonusFlightActive = widget.welcomeBonusPending;
    // v15.1.0 (§3): EL TIMER DEL RELOJ MUERE AQUÍ. El Home ya no se
    // reconstruye cada segundo (era la causa de que el fuego de la
    // esquina «subiera y bajara»). El reloj vive en _ClockBlock con
    // su propio timer; el chequeo de ceremonias va SIN setState.
    _ceremonyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _maybeStartCeremoniesThrottled();
    });
    // v4.9.0: primera pasada tras el primer frame (push seguro).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeStartCeremonies();
      // v6.9.13 (LA CONCESIÓN TRANQUILA): arranque EN FRÍO sin transición
      // de ciclo de vida (la app ya nace «resumed»): si la carta concedió
      // pases en silencio y el proceso murió antes del book, la cola se
      // drena AQUÍ — la contabilidad no espera al primer pause/resume.
      _maybeConsumePassWall();
      // v6.9.25 (EL NAVEGANTE DE VERDAD): drenar también los pagos del
      // GATE del Navegante trasplantado (arranque en frío).
      _maybeConsumeNavegantePays();
      // v6.9.24 (EL BUG FRÍO DE LA RECOMPENSA): el arranque en frío
      // TAMBIÉN consume la resistencia — HyperOS mata la activity a
      // menudo y el viejo camino (solo «resumed») dejaba el +4 sin
      // cobrar Y sin animación («la animación no se ve»): si el proceso
      // murió tras el gesto y renació con MainActivity, la señal estaba
      // viva pero nadie la leía. Ahora sí: SIEMPRE.
      _maybeConsumeWallResisted();
    });
    // v6.9.24: escuchar el premio pendiente del muro — nace el vuelo.
    try {
      _fireWallListener = () {
        if (!mounted) return;
        final fire = context.read<FireService>();
        if (fire.pendingWallResist != null && !_wallFlightActive) {
          setState(() => _wallFlightActive = true);
        }
      };
      context.read<FireService>().addListener(_fireWallListener!);
    } catch (_) {}
  }

  /// v4.3.0: al volver a primer plano (p. ej. desde Ajustes de
  /// accesibilidad), re-comprobar el testigo YA (sin esperar al timer
  /// de 10 min del WitnessService).
  /// v4.4.0: también consumir la elección de la PUERTA nativa (motor
  /// sin accesibilidad): LockoutActivity guardó el pase elegido en
  /// MainActivity; aquí lo concedemos con la economía canónica.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // v6.3.0 (FIX MOTOR DIARIO): cinturón sobre tirantes — si el
      // EventChannel nativo murió silenciosamente (OEM agresivo que
      // congela el proceso, stream en error), el ciclo de vida
      // re-arma el motor del día. Idempotente (guard interno por
      // _firstUnlockToday) y barato: una comparación de fechas.
      unawaited(context.read<FireService>().onFirstUnlock());
      // Estático y sin await: fire-and-forget. El refresh visual llega
      // vía WitnessService.onWitnessChanged → notifyListeners del provider.
      WitnessService.checkNow();
      _maybeConsumePassWall();
      _maybeConsumeWallResisted();
      // v6.9.25: al volver de una sesión del Navegante, cobrar los
      // pagos de su GATE («ESTO PIDE PASE» con fuego://pay).
      _maybeConsumeNavegantePays();
      // v4.9.0: el usuario VOLVIÓ (pull) — ¿hay ceremonia pendiente?
      _maybeStartCeremonies();
    }
  }

  // ─── v4.9.0 «LA ASCENSIÓN» — EL ORQUESTADOR DE CEREMONIAS ─────
  //
  // Prioridad (una a la vez, la más importante primero):
  //   1. ASCENSO DE RANGO — el pico programado (persistido: si el
  //      proceso murió tras cruzar el umbral, se paga al volver).
  //   2. SEMANA EN EL FUEGO — el lunes abre con la cosecha.
  //   3. CIERRE DE GUARDIA — la ventana 22:00-04:00 (pull puro:
  //      SOLO si el usuario viene; jamás push — canon 3 avisos).
  //
  // Cortesías del momento: si el tour o el vuelo del +5 están
  // vivos, o si una celebración RPE vuela, la ceremonia ESPERA (el
  // primer día del usuario es sagrado — nada compite con el
  // onboarding, «la base»).
  void _maybeStartCeremoniesThrottled() {
    final now = DateTime.now();
    if (now.difference(_lastCeremonyCheck).inSeconds < 30) return;
    _lastCeremonyCheck = now;
    _maybeStartCeremonies();
  }

  Future<void> _maybeStartCeremonies() async {
    if (!mounted || _ceremonyInFlight) return;
    if (_tourActive || _bonusFlightActive) return;
    // v6.9.24: el vuelo de la batalla también tiene la sala para él.
    if (_wallFlightActive) return;
    final fire = context.read<FireService>();

    // Cortesía RPE: la celebración variable está volando ahora.
    if (fire.pendingCelebration != null) return;

    // ── 1. LA CEREMONIA DE ASCENSO ──
    final pending = RankService.instance.pendingCeremony;
    if (pending != null && pending >= 0 && pending < kFireRanks.length) {
      final rank = kFireRanks[pending];
      final seal = RankService.instance.sealDateFor(rank.name);
      _ceremonyInFlight = true;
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
      _ceremonyInFlight = false;
      // La siguiente ceremonia (semana/guardia) se evalúa al volver.
      _lastCeremonyCheck = DateTime.now();
      _maybeStartCeremonies();
      return;
    }

    // ── 2. LA SEMANA EN EL FUEGO (lunes de cosecha) ──
    final snap = fire.weekSnapshot;
    if (snap != null && !fire.weekReviewSeen && (snap['fire'] as num) > 0) {
      _ceremonyInFlight = true;
      await Navigator.of(context).push(CeremonyRoute(
        builder: (_) => WeekReviewScreen(
          data: WeekReviewData(
            weekFire: (snap['fire'] as num).toInt(),
            wallsResisted: (snap['walls'] as num?)?.toInt() ?? 0,
            cleanDays: (snap['cleanDays'] as num?)?.toInt() ?? 0,
            streakDays: (snap['streak'] as num?)?.toInt() ?? 0,
            rankName: RankService.rankFor(fire.streakDays)?.name ?? 'INICIADO',
            rankColor: Color(
                (RankService.rankFor(fire.streakDays) ?? kFireRanks.first)
                    .colorValue),
            sealDate: _currentSealShort(fire),
            flameSeed: fire.effectiveFlameSeed,
            crownColor: fire.flameCrownColor,
            midColor: fire.flameMidColor,
            coreColor: fire.flameCoreColor,
            emberColor: fire.flameParticleColor,
            dateRangeLabel: _weekRangeLabel(snap),
            // v5.15.0 «EL BUCLE»: LA LÍNEA DEL CASI (Arsenal §6.2) —
            // la distancia al ascenso cuando el casi es real. Los
            // datos de liga (score de la 7ª plaza) llegan con el
            // servidor post-50k: hasta entonces, el casi local
            // honesto son los días que faltaron para la perfecta.
            nearMiss: WeekNearMiss.forWeek(
              cleanDays: (snap['cleanDays'] as num?)?.toInt() ?? 0,
              brasaEarned: (snap['brasa'] as bool?) ?? false,
            ),
          ),
          onSeen: () => fire.markWeekReviewSeen(),
        ),
      ));
      _ceremonyInFlight = false;
      _lastCeremonyCheck = DateTime.now();
      _maybeStartCeremonies();
      return;
    }

    // ── 3. EL CIERRE DE GUARDIA (ventana 22:00-04:00, pull puro) ──
    if (FireService.inGuardWindow && !fire.guardCloseSeen) {
      _ceremonyInFlight = true;
      await Navigator.of(context).push(CeremonyRoute(
        builder: (_) => GuardCloseScreen(
          data: GuardCloseData(
            streakDays: fire.streakDays,
            fireGained: fire.fireGainedToday,
            wallsResisted: fire.wallsResistedToday,
            focusMinutes: fire.focusMinutesToday,
            dream: fire.dream,
            flameSeed: fire.effectiveFlameSeed,
            crownColor: fire.flameCrownColor,
            midColor: fire.flameMidColor,
            coreColor: fire.flameCoreColor,
            emberColor: fire.flameParticleColor,
          ),
          onConcluded: () => fire.markGuardCloseSeen(),
        ),
      ));
      _ceremonyInFlight = false;
      _lastCeremonyCheck = DateTime.now();
    }
  }

  /// Sello corto del rango actual (o vacío si aún sin sello).
  String _currentSealShort(FireService fire) {
    final rank = RankService.rankFor(fire.streakDays);
    if (rank == null) return '';
    final seal = RankService.instance.sealDateFor(rank.name);
    return seal != null ? RankService.sealShortFormat(seal) : '';
  }

  /// Rango de fechas de la semana del snapshot: «12–18 AGO».
  String _weekRangeLabel(Map<String, dynamic> snap) {
    const meses = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
    ];
    final weekStartMs = (snap['weekStart'] as num?)?.toInt() ?? 0;
    if (weekStartMs <= 0) return '';
    final start = DateTime.fromMillisecondsSinceEpoch(weekStartMs);
    final end = start.add(const Duration(days: 6));
    return '${start.day}–${end.day} ${meses[start.month - 1]}';
  }

  /// v4.7.0 (MOTOR RPE): consumir la RESISTENCIA de la puerta nativa.
  /// El usuario pulsó «VOLVER AL FUEGO · GRATIS» en el muro → vuelve
  /// al home → aquí se paga el +4 (economía fija) y FireService
  /// RESERVA la celebración variable (pendingCelebration) — el build
  /// la pinta solo (patrón reactivo del provider).
  Future<void> _maybeConsumeWallResisted() async {
    try {
      // v6.9.24 (LA LEY ANTIFARMO): el canal devuelve un MAPA —
      // {resisted: bool, package: str}. resisted solo es true cuando
      // la LEY dejó pagar (el slot se consumió en el gesto, en la
      // carta nativa); el paquete es para el conteo honesto.
      final res = await _passWallChannel
          .invokeMethod<Map<dynamic, dynamic>>('consumeWallResisted');
      if (res == null || !mounted) return;
      final resisted = res['resisted'] == true;
      final pkg = (res['package'] ?? '').toString();
      final fire = context.read<FireService>();
      // La batalla SIEMPRE cuenta; el fuego (y su vuelo del tour)
      // solo cuando la ley dejó pagar.
      await fire.onWallResisted(paysFire: resisted, appPackage: pkg);
    } catch (_) {
      // Canal no disponible (tests) — nada que consumir aquí.
    }
  }

  /// v6.9.25 (EL NAVEGANTE DE VERDAD): los minutos pagados en el
  /// GATE del Navegante real (trasplante binario de la .23) se
  /// cobran AQUÍ con la economía canónica — el trasplante apunta los
  /// minutos en su lista nativa (d0) y NO toca fuego (fiel a la .23);
  /// la contabilidad (coste + contador de pases + setPassesAvailable,
  /// que a su vez espeja al gate) vive en FireService.onPassUsed.
  Future<void> _maybeConsumeNavegantePays() async {
    try {
      final minutos = await NaveganteService.consumeNavegantePays();
      if (minutos.isEmpty || !mounted) return;
      final fire = context.read<FireService>();
      for (final m in minutos) {
        await fire.onPassUsed(m, appPackage: null);
      }
    } catch (_) {
      // Canal no disponible (tests) — nada que consumir aquí.
    }
  }

  /// v4.7.0 (GUARDIA 2.0): consumir la petición de pase de la PUERTA
  /// nativa (LockoutActivity modo wall). Si hay una, conceder el pase
  /// con la MISMA economía que la selección en Flutter y abrir la app.
  /// v6.9.13 (LA CONCESIÓN TRANQUILA): la carta ya NO manda peticiones
  /// por intent (PASS_WALL_REQUEST quedó como legado defensivo) —
  /// concede EN SILENCIO desde el nativo y encola su contabilidad en
  /// disco. Aquí se DRENA la cola al despertar: cada concesión se
  /// booka con su expiry REAL y SIN ABRIR NADA (el usuario ya estaba
  /// en la app; relanzarla era justo el bug del «pierdo mi progreso»).
  Future<void> _maybeConsumePassWall() async {
    try {
      // 1) LA COLA DE LA CARTA (v6.9.13 — el camino vivo).
      final grants = await _passWallChannel
          .invokeMethod<List<dynamic>>('consumeCardPassGrant');
      if (grants != null && grants.isNotEmpty && mounted) {
        final fire = context.read<FireService>();
        for (final raw in grants) {
          final parts = (raw as String).split(';');
          if (parts.length < 3) continue;
          final minutes = int.tryParse(parts[1]) ?? 0;
          final expiresAtMs = int.tryParse(parts[2]) ?? 0;
          if (minutes <= 0 || expiresAtMs <= 0) continue;
          await fire.bookCardPassGrant(
            minutes: minutes,
            expiresAtMs: expiresAtMs,
            appPackage: parts[0],
          );
        }
        return;
      }
      // 2) EL LEGADO (intent extras de la era LockoutActivity — la
      // carta ya no lo dispara, pero un camino viejo despierto no
      // debe morir en silencio: misma economía, misma apertura).
      final req = await _passWallChannel
          .invokeMethod<Map<dynamic, dynamic>>('consumePassWallRequest');
      if (req == null) return;
      final minutes = (req['minutes'] as num?)?.toInt() ?? 0;
      final pkg = req['package'] as String? ?? '';
      if (minutes <= 0 || pkg.isEmpty || !mounted) return;
      final fire = context.read<FireService>();
      if (!fire.canUsePass) return;
      // Mismo flujo canónico que la selección en el drawer.
      AudioFadeService.setPeajeMode(true);
      // v15.18 · D6 · finally: el modo peaje se apaga SIEMPRE.
      try {
        await fire.onPassUsed(minutes, appPackage: pkg);
        await AudioFadeService.grantPassAndOpen(pkg, minutes);
      } finally {
        await AudioFadeService.setPeajeMode(false);
      }
    } catch (_) {
      // Canal no disponible (p. ej. entorno de test) — silencio.
    }
  }

  /// DDP v6.8: revelar la zona de apps (usado por el tour, paso 3).
  void _revealAppsForTour() => _revealApps();

  /// DDP v6.8.4: persistir la fase del onboarding para que, si Android
  /// recrea la activity (p. ej. al elegirla como launcher predeterminado
  /// con clearTaskOnLaunch="true"), la app REANUDE donde estaba en vez
  /// de relanzar el onboarding desde el principio.
  Future<void> _saveOnboardingPhase(String phase) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ddp_onboarding_phase', phase);
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ceremonyTimer.cancel();
    _appsRevealTimer?.cancel();
    _encendidoCtrl?.dispose();
    // v6.9.24: despedir el listener del vuelo de la batalla.
    try {
      if (_fireWallListener != null) {
        context.read<FireService>().removeListener(_fireWallListener!);
      }
    } catch (_) {}
    super.dispose();
  }

  // ─── v5.15.0 — EL RITUAL DEL ENCENDIDO ─────────────────────────

  /// ¿El rescoldo espera? (pull puro: primera apertura del día en
  /// la ventana matutina; el día 1 es del BAUTISMO — ver
  /// FireService.encendidoRitualPending). El tour y el vuelo del +5
  /// tienen cortesía de primera fila: con ellos vivos no hay ritual
  /// (la base no se compite — pero el día 1 ya los excluye por
  /// diseño; esto es cinturón sobre tirantes).
  bool _encendidoPending(FireService fire) =>
      _encendidoCtrl == null &&
      fire.encendidoRitualPending &&
      !_tourActive &&
      !_bonusFlightActive;

  /// v6.0.1 (Sprint T2) — EL RELOJ DE BRASA. v6.0.3 (T4): delegado
  /// a FireService.brasaClockLabel (fachada de FireEconomy): la
  /// misma etiqueta en home y redención — una sola verdad del
  /// deadline («23 H 40 MIN» / «40 MIN» / «AHORA»).
  String _brasaClockLabel(FireService fire) => fire.brasaClockLabel;

  /// La evolución que pinta la llama HOY:
  ///   • RESCOLDO (DayFrame.rescoldoEvolution) mientras el ENCENDIDO
  ///     espera — tenue y desaturada, dormida pero viva;
  ///   • el tween rescoldo → llama durante el reencendido
  ///     (easeInOutCubic: primero coge, luego florece);
  ///   • la vitalidad real el resto del día (comportamiento
  ///     heredado INTACTO fuera de la ventana del ritual).
  double _flameEvolution(FireService fire) {
    final real = (fire.intensity / 100).clamp(0.0, 1.0);
    final ctrl = _encendidoCtrl;
    if (ctrl != null) {
      final t = Curves.easeInOutCubic.transform(ctrl.value);
      return DayFrame.rescoldoEvolution +
          (real - DayFrame.rescoldoEvolution) * t;
    }
    if (_encendidoPending(fire)) return DayFrame.rescoldoEvolution;
    return real;
  }

  /// El usuario tocó su rescoldo: el fuego despierta (3 s,
  /// rescoldo → llama, con firma háptica). Al completarse se marca
  /// la mañana como encendida — el marker se paga SOLO con el ritual
  /// completo (un toque a medias no enciende nada).
  void _startEncendido() {
    if (_encendidoCtrl != null) return; // ya está despertando
    final ctrl = AnimationController(
      vsync: this,
      duration: DayFrame.encendidoAnimation,
    );
    _encendidoCtrl = ctrl;
    _encendidoCatchDone = false;
    _encendidoBloomDone = false;
    // El reconocimiento del gesto: sutil, inmediato.
    HapticService.breathTick();
    ctrl.addListener(() {
      if (!mounted || ctrl != _encendidoCtrl) return;
      // La chispa coge (~1 s): un tick suave.
      if (!_encendidoCatchDone && ctrl.value >= 0.35) {
        _encendidoCatchDone = true;
        HapticService.breathTick();
      }
      // La llama florece (~2,5 s): la FIRMA del encendido.
      if (!_encendidoBloomDone && ctrl.value >= 0.85) {
        _encendidoBloomDone = true;
        HapticService.encendido();
      }
      // v15.8 · PERF: SIN setState por frame — el progreso del
      // encendido viaja por kEncendidoProgress (ValueNotifier) y solo
      // el _EncendidoHint lo escucha. Antes esto reconstruía el Home
      // ENTERO 60 veces/s durante 3 s.
      kEncendidoProgress.value = ctrl.value;
    });
    ctrl.forward().whenComplete(() {
      if (!mounted || ctrl != _encendidoCtrl) {
        ctrl.dispose();
        return;
      }
      ctrl.dispose();
      _encendidoCtrl = null;
      _encendidoCatchDone = false;
      _encendidoBloomDone = false;
      // v15.8 · PERF: el progreso vuelve a dormir (el hint se apaga).
      kEncendidoProgress.value = 0.0;
      // La mañana quedó encendida (pull, persistido, una vez).
      context.read<FireService>().markEncendidoSeen();
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  void _revealApps() {
    setState(() => _appsRevealed = true);
    _appsRevealTimer?.cancel();
    _appsRevealTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _appsRevealed = false);
    });
  }

  Future<void> _openApp(int index) async {
    final fire = context.read<FireService>();
    if (fire.monkModeActive) {
      // Modo Monje: bloqueo total.
      _showMonkModeDialog(context);
      return;
    }
    final favPackages = fire.favoritePackages;
    final pkg = (index >= 0 && index < favPackages.length)
        ? favPackages[index]
        : '';
    // v5.6.0 (TEXTURA TÁCTIL) · FIX PASE FANTASMA: hueco vacío o app
    // desinstalada → al EDITOR a elegir, NUNCA al flujo de pases.
    // Antes, un hueco consumía un pase para abrir… nada.
    if (pkg.isEmpty || !fire.isPackageInstalled(pkg)) {
      Navigator.of(context).push(
        FadeRoute(builder: (_) => const FavoriteAppsEditorScreen()),
      );
      return;
    }
    // v1.9.0 BUG 1: apps hacheadas hoy no se pueden volver a abrir
    // hasta el reseteo diario de las 04:00 AM.
    if (pkg.isNotEmpty && fire.isAppBlockedToday(pkg)) {
      _showBlockedAppDialog(context);
      return;
    }
    // v2.8.8: si ya hay un pase UNIVERSAL activo, abrir directamente
    // sin pedir otro pase. El pase cubre TODAS las apps restringidas.
    // v17.7 · DOPPELPASS COMPLETO (auditoría L4): la home consultaba
    // SOLO la verdad de Dart — si la carta nativa concedió el pase y
    // el drain aún no corrió (proceso despertando / canal frío), la
    // home ofrecía la selección de pases y COBRABA otro pase encima.
    // La misma unión del cajón/casa/puente vive aquí: Dart ∪ nativo.
    final paseVivoGlobal =
        fire.isPassActive || await AudioFadeService.isPassActiveNative();
    if (paseVivoGlobal && pkg.isNotEmpty && fire.isRestricted(pkg)) {
      AudioFadeService.setPeajeMode(true);
      // v15.18 · D6 · mismo finally honrado.
      try {
        await AudioFadeService.grantPassAndOpen(pkg);
      } finally {
        await AudioFadeService.setPeajeMode(false);
      }
      return;
    }
    // v2.8.9 FIX: si la app NO es restringida, abrirla directamente
    // sin pedir pase. Antes, TODAS las apps favoritas pedían pase.
    // Ahora solo lo piden las que están en la lista de restringidas
    // (YouTube, WhatsApp, TikTok, juegos, etc.) o en la blacklist.
    if (pkg.isNotEmpty && !fire.isRestricted(pkg) && !fire.isBlacklisted(pkg)) {
      // App normal (no restringida) → abrir directamente.
      // v6.6.0 (LA BRASA · VOZ): un fallo de apertura era silencio
      // absoluto — el usuario tocaba y «no pasaba nada». Ahora la
      // casa lo dice, sin drama.
      try {
        await DeviceApps.openApp(pkg);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
              content: Text('La app no respondió · vuelve a intentarlo'),
              backgroundColor: FColors.surface,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
      return;
    }
    if (fire.treguaActiva) {
      // v15.9.2 · LA TREGUA: abre directo, sin pase y sin fuego.
      // v17.7.2 · LA UNIDAD DE LA TREGUA (auditoría economía #4):
      // 5*60*60 eran MINUTOS para el nativo = 12,5 días de pase.
      // El pase dura lo que queda de banco (mín. 1 min, máx. 1 h).
      // (home_screen.dart es hoy código no enrutado — misma ley por
      // si volviera a conectarse.)
      final bancoMin =
          (fire.treguaMsDisponible / 60000).ceil().clamp(1, 60);
      await AudioFadeService.grantPassAndOpen(pkg, bancoMin);
      return;
    }
    if (fire.canUsePass) {
      final minutes = await Navigator.of(context).push<int>(
        FadeRoute(
          builder: (_) => PassSelectionScreen(
            appName: fire.favoriteLabels[index],
          ),
        ),
      );
      if (minutes == null || minutes < 0 || !mounted) return;
      // v2.8.2: activar modo peaje durante la transición para evitar que
      // el overlay nativo se dispare si grantPassAndOpen tarda >500ms
      // (p.ej. si HyperOS tiene el servicio pausado temporalmente).
      AudioFadeService.setPeajeMode(true);
      // v2.7.0: Nativo Primero — el nativo concede el pase Y abre la app.
      // v15.18 · D6 · finally: el modo peaje se apaga SIEMPRE.
      try {
        await fire.onPassUsed(minutes, appPackage: pkg);
        // v2.9.8: pasar minutes para que Kotlin sepa cuándo expira el pase.
        await AudioFadeService.grantPassAndOpen(pkg, minutes);
      } finally {
        // Quitar modo peaje — el pase ya está activo.
        await AudioFadeService.setPeajeMode(false);
      }
      return;
    }
    final axed = await Navigator.of(context).push<bool>(
      FadeRoute(
        builder: (_) => PeajeScreen(
          appName: fire.favoriteLabels[index],
          appPackage: pkg,
        ),
      ),
    );
    if (!mounted) return;
    if (axed != true) {
      // v1.6.5: si no fue hachazo, la app ya se abrió dentro del peaje.
      // Solo lanzar si no se abrió automáticamente.
    }
  }

  Future<void> _launchApp(String pkg) async {
    if (pkg.isEmpty) return;
    try {
      await DeviceApps.openApp(pkg);
    } catch (_) {}
  }

  /// v6.8.5 — abre la app de RELOJ nativa (la misma lista universal de
  /// paquetes por fabricante que usaba el onTap del reloj). Devuelve
  /// true si consiguió abrirla — el tour del onboarding lo usa para
  /// saber si debe esperar al RETURN (lifecycle resumed) para avanzar.
  /// Lo pidió el Director: «que si toca el reloj, realmente le abra la
  /// app del reloj, y nada más eso, vuelva al onboarding».
  static const _clockPackages = [
    'com.android.deskclock', // AOSP/Pixel/Motorola
    'com.android.deskclock.miui', // Xiaomi MIUI antiguo
    'com.sec.android.app.clockpackage', // Samsung
    'com.coloros.alarmclock', // OPPO/Realme (ColorOS)
    'com.oneplus.clock', // OnePlus (OxygenOS)
    'com.huawei.deskclock', // Huawei EMUI
    'com.sonyericsson.organizer', // Sony Xperia
    'com.lge.clock', // LG
    'com.asus.deskclock', // Asus ZenUI
    'com.mediatek.alarmclock', // MediaTek (chinos genéricos)
  ];

  Future<bool> _openClockApp() async {
    for (final pkg in _clockPackages) {
      try {
        final opened = await DeviceApps.openApp(pkg);
        if (opened) return true;
      } catch (_) {}
    }
    return false;
  }

  void _openIntentionalSearch() {
    Navigator.of(context).push(
      FadeRoute(
        builder: (_) => const _IntentionalSearchScreen(),
      ),
    ).then((_) {
      _searchOpened = false;
    });
  }

  void _openAppDrawer() {
    Navigator.of(context).push(
      FadeRoute(builder: (_) => const AppDrawerScreen()),
    );
  }

  /// v15.19 · S9 · LA LIGA SUSPENDIDA: sin las dos llaves no hay
  /// liga — juego justo para todos. Se comprueba EL ESTADO REAL antes
  /// de entrar (no flags): si falta algo, la puerta con candado explica
  /// qué falta y cómo concederlo (la pantalla de permisos).
  Future<void> _openLeaderboardChecked() async {
    bool ok = true;
    try {
      ok = await const MethodChannel('com.fuego.launcher/permissions')
              .invokeMethod<bool>('hasRequiredPermissions') ??
          true;
    } catch (_) {
      ok = true; // sin canal (tests): la liga respira
    }
    if (!ok) {
      HapticService.breathTick();
      Navigator.of(context).push(
        FadeRoute(builder: (_) => const PermissionsGateScreen()),
      );
      return;
    }
    _openLeaderboard();
  }

  void _openLeaderboard() {
    // v8.0.0 «LA CASA ENTERA»: LA LIGA ES EL CANON v37.20 — la .88
    // la abre como página entera (iframe del Director). Aquí es
    // la LigaScreen: mismo HTML, mismo estudio sin marco, mismos
    // gestos (derecha→casa, izquierda→tribu→estilo), misma nube.
    Navigator.of(context).push(
      FadeRoute(builder: (_) => const LigaScreen()),
    );
  }

  void _showMonkModeDialog(BuildContext context) {
    // v6.4.0: los diálogos utilitarios visten la piel del TEMA
    // (superficie, radio, tipografía y botones ya vienen del
    // dialogTheme) — cero maquillaje manual, una sola carta formal.
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modo Monje activo'),
        content: const Text(
          'No puedes abrir apps hasta que termine el bloque de enfoque.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  /// v5.7.0 (RETENCIÓN HONESTA) · El diálogo de LA RACHA EN RIESGO.
  /// La regla de los 2 días explicada sin melodrama: qué pasó, qué
  /// está en juego, qué lo salva. Loss aversion CON datos y SIN
  /// vergüenza (la evidencia es clara: el castigo moralizzato
  /// empuja al abandono; el coste concreto empuja a la acción —
  /// Kahneman-Tversky + Gollwitzer: «si X, entonces Y» concreto).
  void _showStreakRiskDialog(BuildContext context, FireService fire) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side:       BorderSide(color: FColors.hairline, width: 0.5),
        ),
        title:       Text(
          'TU RACHA ESTÁ EN RIESGO',
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: FColors.ember,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                  Text(
              'Hoy el Notario vio una app enemiga fuera de las '
              'puertas oficiales.',
              style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 13,
                  height: 1.5,
                  color: FColors.ink),
            ),
            const SizedBox(height: 10),
            Text(
              'En juego: tu racha de ${fire.streakDays} '
              '${fire.streakDays == 1 ? 'día' : 'días'}.',
              style:       TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                  color: FColors.pearl),
            ),
            const SizedBox(height: 10),
                  Text(
              'La regla de los 2 días: la racha aguanta UNA fuga. Si '
              'mañana hay otra, se rompe al cierre. Un día limpio '
              'mañana lo borra todo.',
              style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 13,
                  height: 1.5,
                  color: FColors.ink2),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child:       Text(
              'ENTENDIDO',
              style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 11,
                  letterSpacing: 1.5,
                  color: FColors.ink2),
            ),
          ),
          TextButton(
            // La salida concreta y disponible YA (intención de
            // implementación de Gollwitzer: «si hay riesgo, monje»).
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(
                FadeRoute(
                    builder: (_) => const MonkModeScreen(minutes: 15)),
              );
            },
            child:       Text(
              'PROTEGER CON EL MONJE',
              style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: FColors.ember),
            ),
          ),
        ],
      ),
    );
  }

  // v1.9.0 BUG 1: diálogo cuando el usuario intenta abrir una app que fue
  // hacheada hoy. No se puede volver a abrir hasta el reseteo de las 04:00 AM.
  void _showBlockedAppDialog(BuildContext context) {
    // v6.4.0: piel del tema, igual que el diálogo del Monje.
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('App bloqueada'),
        content: const Text(
          'Esta app está bloqueada hasta las 04:00 AM.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final isAsh = fire.intensity <= 5;
    final lbFrozen = fire.leaderboardFrozen;
    final lbRemaining = fire.leaderboardFrozenRemaining;
    final lbHours = lbRemaining.inHours;
    final lbMins = lbRemaining.inMinutes % 60;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      // DDP v6.8.4 — EL TOUR A PANTALLA COMPLETA: el overlay vive FUERA
      // del SafeArea (en un Stack por encima de todo el contenido) para
      // que el scrim oscurezca TODA la pantalla, barra de estado
      // incluida. Antes estaba dentro del SafeArea → quedaba una franja
      // superior sin oscurecer y un «corte» visible.
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (details) {
                final vx = details.primaryVelocity ?? 0;
                // Swipe Right → Cajón de Apps.
                if (vx > 60) {
                  _openAppDrawer();
                }
                // Swipe Left → Leaderboard.
                else if (vx < -60) {
                  _openLeaderboardChecked();
                }
              },
              onVerticalDragStart: (details) {
                // v15.18 · A5 · LA FRANJA DEL SISTEMA: un drag que nace
                // abajo (barra de navegación/Recientes) no es nuestro.
                _dragStartY = details.globalPosition.dy;
                _dragDy = 0;
              },
              onVerticalDragUpdate: (details) {
                _dragDy = _dragStartY - details.globalPosition.dy;
              },
              onVerticalDragEnd: (details) {
                // v15.18 · A5 · UMBRAL DOBLE: velocidad real (-420) Y
                // recorrido real (≥48px); los nacidos en la franja
                // inferior (34dp sobre el gesto del sistema) nunca abren.
                final vy = details.primaryVelocity ?? 0;
                final media = MediaQuery.of(context).size;
                final zonaSistema =
                    media.height - MediaQuery.of(context).padding.bottom - 34;
                final nacioEnFranja = _dragStartY >= zonaSistema;
                final flickDecidido = vy < -420 && _dragDy >= 48;
                if (flickDecidido && !nacioEnFranja && !_searchOpened) {
                  _searchOpened = true;
                  _openIntentionalSearch();
                } else if (vy > 200) {
                  Navigator.of(context).maybePop();
                }
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
              // ─── CONTENIDO PRINCIPAL ──
              // <div padding: 42px 24px 24px, overflow: visible, display: flex flexDirection: column>
              Padding(
                // R88 «LA CASA AFINADA»: el aire superior del canon —
                // la home de la .88 respira 30px arriba; aquí 26 para
                // dejar al reloj gigante mandar sin robarle a la llama.
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── 1. ZONA SUPERIOR: Row space-between, marginBottom: 16 ──
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // v15.9.2 · LA FILA, CONGELADA — el bloque
                          // reloj+fecha pide su ancho UNA sola vez (la
                          // fecha ya no puede empujar al fuego: escala
                          // dentro de su caja). Ninguna animación de
                          // ganancia de fuego verá nunca un número que
                          // se recoloca.
                          // Reloj + fecha (marginLeft: -8).
                          // v2.9.0: reloj táctil — abre la app de reloj nativa.
                          // v2.9.2: probamos TODOS los paquetes conocidos de
                          // reloj por fabricante. findAccessibilityNodeInfosByText
                          // no funciona aquí, así que iteramos la lista.
                          // DDP v6.8.4 FIX (cazado por la réplica móvil a
                          // 360×800): reloj 88px + fuego 110px desbordaban
                          // la fila en pantallas estrechas. Flexible +
                          // FittedBox → a 393 se ve IGUAL (88px, 1:1 con la
                          // preview) y en móviles estrechos el reloj se
                          // encoge lo justo para no pisar el fuego.
                          // v15.18 · D5 · escala contra el aire real:
                          // la caja congelada (≈220-240px) desbordaba a
                          // 360px; scaleDown la encoge SOLO si no cabe.
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Transform.translate(
                            offset: const Offset(-8, 0),
                            child: GestureDetector(
                              key: TourTargets.clock,
                              onTap: _openClockApp,
                              // v15.1.0 (§3 MISIÓN · EL RELOJ AUTÓNOMO):
                              // reloj + fecha + DÍA + rango viven ahora
                              // en _ClockBlock con SU PROPIO timer. El
                              // DÍA pasa a PROTAGONISTA (Bebas grande,
                              // altura RESERVADA) y el fuego queda
                              // anclado: nada del Home baila por segundo.
                              // v15.8: boundary de pintura — el tic
                              // del reloj (1 Hz) repinta SOLO el reloj.
                              // El fuego y su número jamás se repintan
                              // por la hora.
                              child: RepaintBoundary(
                                child: _ClockBlock(
                                    streakDays: fire.streakDays),
                              ),
                            ),
                            ),
                            ),
                          ),
                          // ─── R88 «EL FUEGO, EN SU SITIO» ──────────────
                          // La columna del fuego, afinada como la .88:
                          // nace ARRIBA (translate −10px, el margin-top
                          // del canon), la llama vive en su caja 110×95
                          // con el canvas 121×165 desbordando hacia abajo
                          // (overflow visible — igual que el
                          // fire_indicator de la casa web), y el NÚMERO
                          // Bebas se acoda contra la base de la llama con
                          // el margen negativo del canon (calc(−165×0.18
                          // + 10) ≈ −20px) y su glow ámbar. La columna
                          // SOLO dice fuego: la cuenta atrás de rango se
                          // mudó a la columna del reloj, MONJE/DIFÍCIL
                          // quedan en un susurro micro, el sello LB solo
                          // cuando hay congelación que contar.
                          // DDP v6.8.2: TourTargets.fire — el spotlight
                          // del paso 1 (TU FUEGO) se ancla AQUÍ.
                          // v15.8 «LA PIEDRA ANGULAR»: la torre del
                          // fuego tiene AHORA una ALTURA FIJA (152 px). Los
                          // elementos condicionales (susurros MONJE/DIFÍCIL,
                          // badge LB) viven apilados igual que antes — pero la
                          // caja EXTERNA jamás cambia de tamaño: el fuego
                          // queda clavado en su sitio para SIEMPRE y los
                          // vuelos que aterrizan en el dígito encuentran
                          // SIEMPRE la misma posición.
                          Transform.translate(
                            offset: const Offset(0, -10),
                            child: RepaintBoundary(
                              child: SizedBox(
                              key: TourTargets.fire,
                              width: 110,
                              height: 152,
                              child: Stack(
                                alignment: Alignment.topCenter,
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                  // FireIndicator con long-press.
                                  // v5.15.0 «EL BUCLE» · EL ENCENDIDO (Arsenal
                                  // §6.3): en la primera apertura de la ventana
                                  // matutina la llama amanece como RESCOLDO
                                  // (tenue, dormida) y el primer gesto útil del
                                  // día — tocarla — la devuelve a la vida:
                                  // 3 s de reencendido + firma háptica.
                                  GestureDetector(
                                    onLongPress: () {
                                      // v6.3.0 (AUDITORÍA · GESTO MUERTO):
                                      // el long-press prometía «ajustes de
                                      // fuego» y no hacía NADA. Ahora abre
                                      // Ajustes — descubribilidad sin
                                      // añadir iconos a la home minimal.
                                      HapticService.breathTick();
                                      Navigator.of(context).push(
                                        FadeRoute(
                                            builder: (_) =>
                                                const SettingsScreen()),
                                      );
                                    },
                                    onTap: () {
                                      if (_encendidoPending(fire)) {
                                        _startEncendido();
                                      }
                                    },
                                    child: SizedBox(
                                      width: 110,
                                      height: 95,
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          // R88: el canvas generativo,
                                          // anclado arriba y centrado —
                                          // 121×165 (220×300 a escala
                                          // 0.55), desbordando la caja
                                          // de 95 hacia abajo, como en
                                          // la casa web. v4.9.0: LA LLAMA
                                          // GENERATIVA — semilla única de
                                          // la instalación (dos usuarios
                                          // jamás ven la misma llama).
                                          Positioned(
                                            top: 0,
                                            left: -5.5,
                                            child: RepaintBoundary(
                                              child: FireIndicator(
                                                evolutionLevel:
                                                    _flameEvolution(fire),
                                                size: const Size(220, 300),
                                                scale: 0.55,
                                                seed:
                                                    fire.effectiveFlameSeed,
                                                backgroundColor:
                                                    Colors.transparent,
                                              ),
                                            ),
                                          ),
                                          // La invitación del rescoldo (no
                                          // captura el toque: la LLAMA es el
                                          // objetivo, la píldora solo señala).
                                          // R88: sentada contra la base real
                                          // de la llama (el 82 % del canvas).
                                          if (_encendidoPending(fire) ||
                                              _encendidoCtrl != null)
                                            Positioned(
                                              bottom: -38,
                                              left: 0,
                                              right: 0,
                                              child: IgnorePointer(
                                                child: _EncendidoHint(
                                                  waking:
                                                      _encendidoCtrl != null,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // v2.5.7: número gamificado dopaminérgico.
                                  // Bebas Neue, color dinámico según
                                  // intensidad, formato X/100.
                                  // v5.15.0: durante el ENCENDIDO el número
                                  // DUERME con la llama; despierta al
                                  // encender — con el fuego ya vivo.
                                  // R88: ACODADO contra la base de la llama
                                  // (margen negativo del canon .home-fire-num).
                                  Transform.translate(
                                    offset: const Offset(0, -22),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (!_encendidoPending(fire) &&
                                            _encendidoCtrl == null)
                                          _FireNumber(
                                              intensity: fire.intensity,
                                              isAsh: isAsh),
                                        // R88: los estados, en UN susurro
                                        // micro — la esquina del fuego no
                                        // grita: MONJE · DIFÍCIL 1.5×.
                                        if (fire.monkModeActive ||
                                            fire.hardModeActive)
                                          Text(
                                            [
                                              if (fire.monkModeActive)
                                                'MONJE',
                                              if (fire.hardModeActive)
                                                'DIFÍCIL 1,5×',
                                            ].join(' · '),
                                            style: TextStyle(
                                              fontSize: 8,
                                              fontWeight: FontWeight.w400,
                                              letterSpacing: 1.5,
                                              color: fire.monkModeActive
                                                  ? FColors.pearl
                                                  : FColors.ink2,
                                            ),
                                          ),
                                        // LB frozen badge.
                                        if (lbFrozen)
                                          Container(
                                            margin: const EdgeInsets.only(
                                                top: 4),
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 3),
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: FColors.ash,
                                                  width: 0.5),
                                            ),
                                            child: Text(
                                              'LB −${lbHours}h ${lbMins}m',
                                              style:       TextStyle(
                                                fontSize: 8,
                                                fontWeight: FontWeight.w400,
                                                letterSpacing: 0.5,
                                                color: FColors.ash,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                                  ),
                                )
                                ],
                              ),
                            ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ─── v4.5.0 (S3 EL JUEGO): LA LÍNEA DE VIDA DEL FUEGO ──
                    // v15.8 «LA LÍNEA QUE NO BAILA»: la fila vive AHORA en
                    // una caja de 48 px SIEMPRE presente — el contenido
                    // entra y sale con AnimatedOpacity (cruce fundido) y el
                    // LAYOUT de la home ya no se desplaza NUNCA cuando el
                    // estado cambia (antes: insertar/quitar 48 px movía el
                    // eje vertical completo y el fuego «bailaba» al volver
                    // del swipe con un estado distinto).
                    // Prioridad de la cadena (v6.1.0): EL RESCOLDO (el
                    // retorno) > la celebración del día > el riesgo > las
                    // brasas. El que vuelve se recibe PRIMERO — antes de
                    // cualquier otra conversación.
                    SizedBox(
                      height: 48,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 260),
                        opacity: _lineaViva(fire) ? 1.0 : 0.0,
                        child: _lineaContenido(fire),
                      ),
                    ),

                    // v16 · r23 (§8): la divisoria NUNCA condiciona la
                    // geometría — 16.5px SIEMPRE reservados (canon v15.8
                    // "LA LÍNEA QUE NO BAILA"); solo su opacidad respira
                    // con hasPhoto. El eje vertical no baila al cargar la
                    // foto async ni al volver de Ajustes.
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 260),
                      opacity: fire.hasPhoto ? 1.0 : 0.0,
                      child: Container(
                        height: 0.5,
                        color: FColors.hairline,
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 16),
                      ),
                    ),

                    // ─── 2. NÚCLEO CENTRAL — Expanded justifyContent: center ──
                    // DDP v6.8.2: la key va en el propio VisualAnchor para
                    // que el tour mida la foto Y pueda reenviar el long-press
                    // (pickPhoto) durante el paso 2.
                    Expanded(
                      child: VisualAnchor(
                        key: TourTargets.photo,
                        appsRevealed: _appsRevealed,
                      ),
                    ),

                    // Divisoria inferior: SOLO al revelar apps.
                    if (_appsRevealed)
                      Container(
                        height: 0.5,
                        color: FColors.hairline,
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 12),
                      ),

                    // ─── 3. ZONA INFERIOR — Apps (VELO DE INTENCIONALIDAD) ──
                    // minHeight: 140, opacity: appsRevealed ? 1 : 0.
                    // BUG 4 fix: behavior opaque + onLongPressStart (evita conflicto
                    //            con el GestureDetector exterior de swipes).
                    // v5.6.0 (TEXTURA TÁCTIL): altura VIVA — 4 items de 48dp
                    // (204) o 48dp + barra de acciones (258). El AnimatedContainer
                    // cede/roba el diferencial al anchor visual (Expanded arriba)
                    // con una curva suave: la composición respira en vez de saltar.
                    GestureDetector(
                      key: TourTargets.apps,
                      behavior: HitTestBehavior.opaque,
                      onLongPressStart: (_) => _revealApps(),
                      // v15.8 «EL SUELO FIRME»: altura FIJA (258 — la
                      // máxima: 4 apps + barra de acciones). Antes el
                      // contenedor respiraba 180/204/258 y el Expanded del
                      // anchor central crecía/decrecía con cada revelado:
                      // TODO el eje vertical de la home «bailaba». Ahora
                      // el layout es PIEDRA; el velo es solo opacidad.
                      child: SizedBox(
                        height: 258,
                        child: Stack(
                          children: [
                            AnimatedOpacity(
                              opacity: _appsRevealed ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 600),
                              child: IgnorePointer(
                                ignoring: !_appsRevealed,
                                child: FavoriteApps(
                                  favoriteLabels: fire.favoriteLabels,
                                  favoritePackages: fire.favoritePackages,
                                  onTap: _openApp,
                                  onEditSlot: (_) => Navigator.of(context).push(
                                    FadeRoute(
                                      builder: (_) =>
                                          const FavoriteAppsEditorScreen(),
                                    ),
                                  ),
                                  onInteractionChanged: (active) {
                                    if (!mounted) return;
                                    // v15.18 · D7 · nadie lee este campo:
                                    // no reconstruir la home entera.
                                    _appsInteractionActive = active;
                                    if (active) {
                                      _appsRevealTimer?.cancel();
                                    } else {
                                      _revealApps();
                                    }
                                  },
                                ),
                              ),
                            ),
                            // ─── R88 · .home-ind: LA PÍLDORA QUE SUSURRA ──
                            // 128×4.5px de ámbar tenue besando el suelo —
                            // la señal de la .88 de que hay algo AQUÍ,
                            // bajo el velo (long-press para revelar).
                            // Se desvanece cuando las apps amanecen.
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 7,
                              child: IgnorePointer(
                                child: AnimatedOpacity(
                                  opacity: _appsRevealed ? 0.0 : 1.0,
                                  duration: FM.flow,
                                  child: Center(
                                    child: Container(
                                      width: 128,
                                      height: 4.5,
                                      decoration: BoxDecoration(
                                        color: const Color(0x59FFF4D9),
                                        borderRadius:
                                            BorderRadius.circular(99),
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
                  ],
                ),
              ),

              // ─── v6.8.5: el símbolo ⚙ de ajustes y el texto MONJE de la
              // esquina inferior HAN DESAPARECIDO (lo pidió el Director:
              // «quiero que también desaparezcan el símbolo de ajustes y
              // monje de la pantalla de abajo»). AJUSTES sigue
              // accesible en la fila TELÉFONO/AJUSTES/CÁMARA de abajo. ───
            ],
          ),
            )),

          // ─── DDP v6.8.9: EL VUELO DEL +5 AL NÚMERO DEL FUEGO ───
          // Cinemática del bautismo: SIN spotlight ni scrim (lo pidió el
          // Director: «no debería haber spotlight, el fuego y el número
          // deben brillar por sí solos»). El Home queda VISIBLE. El chip
          // «+5» vuela al número, deja estela de brasas y al impactar
          // emana una onda de LUZ (no de sombra) + el número rueda 45→50
          // con easeOutQuint. Al terminar, arranca el tour.
          if (_bonusFlightActive)
            DdpBonusFlightOverlay(
              onDone: () {
                setState(() {
                  _bonusFlightActive = false;
                  _tourActive = true;
                });
              },
            ),

          // ─── v4.7.0 (MOTOR RPE): LA CELEBRACIÓN VARIABLE ───
          // El +4 de resistir vuela al fuego con un teatro que cambia
          // cada vez (BASE 49,9% / MEDIO 40% / ALTO 10% / LEYENDA 0,1%
          // + jitter de anticipación). NUNCA bloquea el home: es un
          // fantasma de luz sobre la casa. Reactivo: FireService
          // reserva la celebración (muro o bloque monje) → el build la
          // monta → la overlay la consume al terminar.
          if (fire.pendingCelebration != null)
            RpeCelebrationOverlay(
              outcome: fire.pendingCelebration!,
              onDone: () => fire.consumePendingCelebration(),
            ),

          // ─── v6.9.24 (EL VUELO DE LA BATALLA · LA LEY ANTIFARMO) ───
          // La MISMA animación del tour del onboarding (pedido expreso
          // del Director: «haz que sea la misma que la del tour»): el
          // chip +N vuela al número, el rodillo rueda y el commit paga
          // (landWallResist) justo al congelarse — percepción y economía
          // en el mismo instante. Nace SOLO cuando la ley dejó pagar.
          if (_wallFlightActive)
            WallResistFlightOverlay(
              amount: fire.pendingWallResist ?? 4,
              fromValue: fire.intensity,
              onCommit: fire.landWallResist,
              onDone: () {
                if (mounted) setState(() => _wallFlightActive = false);
              },
            ),

          // ─── DDP v6.8: TOUR DEL ONBOARDING — A PANTALLA COMPLETA ──
          // Overlay con spotlight + tarjeta + flecha + dedo viajero.
          // Absorbe todos los gestos mientras el tour está activo.
          if (_tourActive)
            DdpTourOverlay(
              onRevealApps: _revealAppsForTour,
              onClockTap: _openClockApp,
              // v6.7.0 (EL RETORNO · PÁGINAS REALES): los swipes del
              // tour abren las páginas REALES de la casa — no maquetas.
              // El Director: «quiero que en el onboarding los swipes
              // muestren las páginas reales, no simulaciones».
              realPages: {
                'drawer': (_) => const AppDrawerScreen(),
                'leaderboard': (_) => const LigaScreen(),
                'search': (_) => const _IntentionalSearchScreen(),
              },
              onPhotoLongPress: () {
                // Long-press sobre la foto durante el paso 2 → abre
                // el selector REAL (equivalente al pointerdown del
                // prototipo sobre photoArea).
                (TourTargets.photo.currentState as dynamic)?.pickPhoto();
              },
              // CTA «ELEGIR MIS 4 APPS» (paso 3) → editor REAL.
              onPickApps: () {
                Navigator.of(context).push(
                  FadeRoute(
                    builder: (_) => const FavoriteAppsEditorScreen(),
                  ),
                );
              },
              onFinished: () {
                setState(() => _tourActive = false);
                // Fase persistida: si Android recrea la activity aquí,
                // reanudamos en EL ENEMIGO (no desde el principio).
                _saveOnboardingPhase('enemy');
                // El tour termina → EL ENEMIGO → EL PACTO (como el
                // prototipo: endTour → s-enemy → s-pact).
                Navigator.of(context).push(
                  FadeRoute(
                    builder: (_) => const DdpEnemyScreen(),
                  ),
                );
              },
            ),

          // ── BANNER «SIN TESTIGO». v4.6.0: superficie oscura con
          // hairline fuego superior y voz kicker de marca — la casa es
          // MONOCROMA y el fuego es un ACENTO. Sigue al pie y táctil.
          // v6.6.0 (LA BRASA · ENLACE VIVO): el CTA apuntaba al ESCUDO
          // (accesibilidad) — servicio DEMOLIDO en v5.2.0: el usuario
          // caía en Ajustes donde FUEGO ya no ofrece nada y el banner
          // se hacía eterno. El árbitro real es el NOTARIO (acceso de
          // uso): misma llave que la puerta de la liga (canon: cero
          // enlaces muertos).
          if (!fire.witnessOn)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Material(
                  color: FColors.veil, // 95% negro tarjeta
                  child: InkWell(
                    onTap: () => NotarioService.openSettings(),
                    child: Container(
                      decoration:       BoxDecoration(
                        border: Border(
                          top: BorderSide(
                              width: 0.5, color: FColors.flame),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 11),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children:       [
                          Icon(Icons.gavel_outlined,
                              size: 13, color: FColors.ember),
                          SizedBox(width: 8),
                          Text(
                            'SIN NOTARIO — la liga te ignora · TOCA PARA ACTIVARLO',
                            style: TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 10,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 1.2,
                              color: FColors.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      // ─── Accesos rápidos de esquina (opacity 0.4) + botones dev ──
      // DDP v6.8.4: OCULTOS durante el tour — interferían con la tarjeta
      // (se solapaban) y quedaban fuera del scrim. Desaparecen cuando el
      // tour está activo y vuelven al terminar. v6.8.5: también ocultos
      // durante la cinemática del +5 (pantalla en oscuro).
      bottomNavigationBar: (_tourActive || _bonusFlightActive)
          ? null
          : SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // v2.9.12: dev buttons solo visibles si devModeEnabled.
            if (FireService.devModeEnabled)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () {
                    context.read<FireService>().devAdjustIntensity(-5);
                  },
                  child:       Text('−5',
                      style: TextStyle(fontSize: 10, color: FColors.ink3)),
                ),
                TextButton(
                  onPressed: () {
                    context.read<FireService>().devAdjustIntensity(5);
                  },
                  child:       Text('+5',
                      style: TextStyle(fontSize: 10, color: FColors.ink3)),
                ),
                // Botón DEV descongelar (copo de nieve).
                TextButton(
                  onPressed: () {
                    context.read<FireService>().devUnfreezeLeaderboard();
                  },
                  child:       Text('DESCONGELAR',
                      style: TextStyle(fontSize: 9, color: FColors.ink3, letterSpacing: 1)),
                ),
                // v1.7.0 FIX 4: botón RESET PASES.
                TextButton(
                  onPressed: () {
                    context.read<FireService>().devResetPasses();
                  },
                  child:       Text('RESET PASES',
                      style: TextStyle(fontSize: 9, color: FColors.ink3, letterSpacing: 1)),
                ),
              ],
            ),
            // ─── R88 «EL SUELO DE LA CASA» ──────────────────────────
            // El dock de la .88: PALABRAS, no iconos — 9px, tracking 2,
            // opacidad 0.4 que se enciende a 0.9 al tocar y destella
            // ámbar (el .flash del canon). La brújula del Navegante
            // conserva su rosa: es el cuarto rumbo de la casa y la
            // única que gana icono en el suelo.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HomeDockLink(
                  label: 'TELÉFONO',
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    try {
                      await launchUrl(Uri.parse('tel:'));
                    } catch (_) {}
                  },
                ),
                _HomeDockLink(
                  label: 'AJUSTES',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).push(
                      FadeRoute(
                          builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
                _HomeDockLink(
                  label: 'CÁMARA',
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    // v2.9.13 FIX: 'camera:' no es un scheme válido.
                    // Usar DeviceApps para abrir la app de cámara nativa.
                    try {
                      const cameraPackages = [
                        'com.android.camera',
                        'com.android.camera2',
                        'com.sec.android.app.camera',
                        'com.huawei.camera',
                        'com.coloros.camera',
                        'com.oneplus.camera',
                        'com.miui.camera',
                        'org.lineageos.camera',
                        'com.motorola.camera',
                      ];
                      var anyCamera = false;
                      for (final pkg in cameraPackages) {
                        try {
                          final opened = await DeviceApps.openApp(pkg);
                          if (opened) {
                            anyCamera = true;
                            return;
                          }
                        } catch (_) {}
                      }
                      // v6.6.0 (LA BRASA · VOZ): sin ninguna cámara
                      // encontrada, el botón «moría» en silencio.
                      if (!anyCamera && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                            content: Text(
                                'No se encontró la app de cámara de este móvil'),
                            backgroundColor: FColors.surface,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    } catch (_) {
                      // v6.6.0 (LA BRASA · VOZ): ídem, canal roto.
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                            content: Text(
                                'No se pudo abrir la cámara desde aquí'),
                            backgroundColor: FColors.surface,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    }
                  },
                ),
                // ─── v6.9.24 (EL REGRESO DEL NAVEGANTE): LA BRÚJULA ───
                // R88: la rosa de los vientos de la casa — el navegador
                // blindado conserva su icono (es rumbo, no utilidad) y
                // su palabra, vestida con la voz del dock.
                _HomeDockLink(
                  label: 'NAVEGANTE',
                  icon:       NaveganteCompassRose(
                      size: 14, color: FColors.ink2),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    NaveganteService.openNavegante();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── v15.8 «LA LÍNEA QUE NO BAILA»: el contenido de la línea de
  // vida, extraído de la cadena if/else que insertaba/quitaba 48 px
  // del layout. MISMA prioridad y MISMO contenido — ahora dentro de
  // una caja de altura constante (el layout no se entera del estado).
  bool _lineaViva(FireService fire) {
    return fire.winbackPending ||
        fire.streakCelebrationPending ||
        (fire.fugaToday && fire.streakDays > 0) ||
        fire.brasasVivas ||
        (fire.brasaFrias > 0 && fire.featherCount > 0);
  }

  Widget _lineaContenido(FireService fire) {
    if (fire.winbackPending) {
      return _LineaDeVida(
        texto: 'VOLVISTE · TUS SELLOS SIGUEN AHÍ · '
            'LO GANADO NO SE PIERDE',
        color: FColors.pearl,
        onTap: () => fire.markWinbackSeen(),
      );
    }
    if (fire.streakCelebrationPending) {
      return _LineaDeVida(
        texto: 'DÍA ${fire.streakDays} · TU FUEGO AGUANTÓ LA NOCHE · +5',
        color: FColors.ember,
        onTap: () => fire.markStreakCelebrationSeen(),
      );
    }
    if (fire.fugaToday && fire.streakDays > 0) {
      return _LineaDeVida(
        texto: 'TU RACHA DE ${fire.streakDays} DÍAS ESTÁ EN RIESGO · TOCA AQUÍ',
        color: FColors.ember,
        onTap: () => _showStreakRiskDialog(context, fire),
      );
    }
    if (fire.brasasVivas) {
      return _LineaDeVida(
        texto: 'TUS BRASAS SIGUEN VIVAS · '
            '${_brasaClockLabel(fire)} · REENCENDER',
        color: FColors.ember,
        onTap: () => Navigator.of(context).push(
          FadeRoute(builder: (_) => const ReencendidoScreen()),
        ),
      );
    }
    return _LineaDeVida(
      texto: 'TUS BRASAS SE ENFRIARON · LA PLUMA DE FÉNIX ESPERA',
      color: FColors.gold,
      onTap: () => Navigator.of(context).push(
        FadeRoute(builder: (_) => const ReencendidoScreen()),
      ),
    );
  }

}

/// ───────────────────────────────────────────────────────────────────
/// R88 «EL SUELO DE LA CASA»: _HomeDockLink — el enlace del dock como
/// la .88 lo pide: PALABRA, 9px, tracking 2, opacidad 0.4 (la casa
/// descansa) que se enciende a 0.9 y destella ámbar al tocar (el
/// .flash del canon: text-shadow ámbar + color ember). Targets de
/// 48px intactos — discretos jamás fue invisible. El Navegante, único
/// rumbo de la casa, gana su rosa sobre la palabra.
/// ───────────────────────────────────────────────────────────────────
class _HomeDockLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  /// Icono opcional sobre la palabra (la rosa del Navegante).
  final Widget? icon;

  const _HomeDockLink({
    required this.label,
    required this.onTap,
    this.icon,
  });

  @override
  State<_HomeDockLink> createState() => _HomeDockLinkState();
}

class _HomeDockLinkState extends State<_HomeDockLink> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ink = _pressed ? FColors.ember : FColors.ink;
    return Semantics(
      label: widget.label,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedOpacity(
          duration: FM.tap,
          // .home-dock26 span: opacity .4 → :active .9.
          opacity: _pressed ? 0.9 : 0.4,
          child: AnimatedContainer(
            duration: FM.tap,
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  widget.icon!,
                  const SizedBox(height: 4),
                ],
                Text(
                  widget.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 2,
                    color: ink,
                    // .flash: destello ámbar al tocar.
                    shadows: _pressed
                        ? [
                            Shadow(
                                color: FColors.flameAt(0.4),
                                blurRadius: 12,
                                offset: Offset(0, 0)),
                          ]
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ───────────────────────────────────────────────────────────────────
/// Pantalla del Buscador Intencional.
/// Traducción 1:1 del {searchOpen && (...)} de la preview.
/// ───────────────────────────────────────────────────────────────────
class _IntentionalSearchScreen extends StatefulWidget {
  const _IntentionalSearchScreen();

  @override
  State<_IntentionalSearchScreen> createState() =>
      _IntentionalSearchScreenState();
}

class _IntentionalSearchScreenState extends State<_IntentionalSearchScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _searched = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_focusNode);
      }
    });
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && !_searched && !_isClosing && mounted) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted && !_focusNode.hasFocus && !_searched && !_isClosing) {
            _closeSearch();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _closeSearch() {
    if (_isClosing) return;
    _isClosing = true;
    _focusNode.unfocus();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _executeSearch() async {
    if (_isClosing) return;
    final q = _controller.text.trim();
    if (q.isEmpty) {
      _closeSearch();
      return;
    }
    _searched = true;
    _isClosing = true;
    _focusNode.unfocus();
    // v6.9.24 (EL REGRESO DEL NAVEGANTE): la búsqueda YA NO abre el
    // navegador EXTERNO (la puerta trasera perfecta) — nace DENTRO de
    // EL NAVEGANTE de la casa: el escudo anti-anuncios, la puerta de
    // dominios y las pestañas privadas escoltan la búsqueda. La query
    // viaja con la señal (fuego_query): nace ya disparada.
    await NaveganteService.openNavegante(query: q);
    _controller.clear();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        // v2.5.5: interceptar BACK y cerrar todo en un solo gesto.
        // canPop: false evita que el sistema haga el pop automático.
        // _closeSearch() cierra el teclado (unfocus) Y hace Navigator.pop().
        if (didPop) return;
        _closeSearch();
      },
      child: Scaffold(
        backgroundColor: FColors.bg,
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragEnd: (details) {
              final vy = details.primaryVelocity ?? 0;
              // v2.5.3: Swipe Down → cerrar teclado + cerrar buscador + volver a home.
              // v6.6.0 (TESTEO · DOBLE POP): _closeSearch() YA hace
              // Navigator.pop() — el maybePop() que seguía recaía en la
              // ruta raíz del launcher y SystemNavigator.pop() mandaba
              // la app a segundo plano: «busco y la app se me va». Un
              // solo pop, el del buscador.
              if (vy > 200 || vy < -500) {
                _closeSearch();
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Lupa + TextField.
                  Row(
                    children: [
                            Icon(Icons.search, size: 18, color: FColors.ink2),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          autofocus: true,
                          onSubmitted: (_) => _executeSearch(),
                          style:       TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w300,
                            color: FColors.ink,
                            letterSpacing: 0.3,
                          ),
                          decoration:       InputDecoration(
                            hintText: 'Busca algo o escribe una dirección…',
                            hintStyle: TextStyle(
                                color: FColors.ink3,
                                fontSize: 16,
                                fontWeight: FontWeight.w300),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                  color: FColors.hairline, width: 0.5),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                  color: FColors.ink, width: 0.5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Botón "Buscar en Google".
                  GestureDetector(
                    onTap: _executeSearch,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: FColors.ink, width: 0.5),
                      ),
                      child:       Text(
                        'BUSCAR EN TU NAVEGANTE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: FColors.ink,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  // SIN botón "Cancelar" (v1.5.6: quitado, se cierra con teclado o swipe up).
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════
// v2.5.10: _FireNumber — versión Stateless (sin animación, más fluida).
// v6.8.7: ESCUCHA kBonusOdometer — durante el vuelo del +5, pinta el
// RODILLO (DdpOdometerDigits) en lugar del número estático. El rodillo
// vive DENTRO de la misma fila X/100: relevo pixel-perfect (mismo
// estilo, misma altura de línea) → al congelarse (progress=1) muestra
// EXACTAMENTE lo mismo que el Text estático que lo sustituye: el
// relevo es invisible. Lleva TourTargets.fireNumber para que el vuelo
// del +5 pueda medir su posición real (no un offset hardcodeado).
// ══════════════════════════════════════════════════════════════════════

/// v5.15.0 «EL BUCLE» — la invitación del rescoldo (Arsenal §6.3).
///
/// Una píldora mínima bajo la llama dormida. Esperando: «TOCA TU
/// FUEGO» — el fuego necesita al usuario, y lo dice una sola vez,
/// en silencio (sin parpadeos: la llama tenue YA está pidiendo el
/// gesto; el texto solo señala dónde). Despertando: «EL FUEGO
/// DESPIERTA» — la frase que acompaña los 3 s del reencendido.
class _EncendidoHint extends StatelessWidget {
  const _EncendidoHint({required this.waking});

  /// true durante los 3 s del reencendido.
  final bool waking;

  @override
  Widget build(BuildContext context) {
    // v15.8 · PERF: el hint respira con kEncendidoProgress (sin
    // reconstruir el Home). El texto es binario: duerme/despierta.
    return ValueListenableBuilder<double>(
      valueListenable: kEncendidoProgress,
      builder: (context, progress, _) {
        return _buildHint(waking && progress > 0.0);
      },
    );
  }

  Widget _buildHint(bool waking) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: FColors.bg.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        waking ? 'EL FUEGO DESPIERTA' : 'TOCA TU FUEGO',
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
          color: FColors.ember
              .withValues(alpha: waking ? 0.95 : 0.8),
        ),
      ),
    );
  }
}

class _FireNumber extends StatelessWidget {
  final int intensity;
  final bool isAsh;
  const _FireNumber({required this.intensity, required this.isAsh});

  /// v2.6.1: Color INTERPOLADO de la llama (igual que _FlamePalette._lerp).
  /// Usa los mismos stops y la misma fórmula que fire_indicator.dart.
  Color _colorForIntensity() {
    // Mismos stops que _FlamePalette en fire_indicator.dart.
    const stops = <Color>[
      Color(0xFFE0421B), // ember mid (0.0)
      Color(0xFFFF6A1A), // warm mid (0.25)
      FColors.flame, // standard mid (0.50)
      FColors.ember, // hot mid (0.75)
      Color(0xFF7AC8FF), // plasma mid (1.0)
    ];
    final e = (intensity / 100.0).clamp(0.0, 1.0);
    if (isAsh) return stops[0];
    final scaled = e * (stops.length - 1);
    final i = scaled.floor().clamp(0, stops.length - 2);
    final t = scaled - i;
    return Color.lerp(stops[i], stops[i + 1], t)!;
  }

  /// v2.5.20: Glow del mismo color que la llama.
  Color _glowColor() {
    final c = _colorForIntensity();
    if (intensity >= 76) {
      return c.withOpacity(0.7);
    } else if (intensity >= 51) {
      return c.withOpacity(0.5);
    } else if (intensity >= 26) {
      return c.withOpacity(0.35);
    } else if (intensity >= 6) {
      return c.withOpacity(0.2);
    }
    return c.withOpacity(0.15);
  }

  @override
  Widget build(BuildContext context) {
    // v6.8.7 — El NÚMERO (Text '$intensity') lleva la GlobalKey
    // TourTargets.fireNumber. Así el vuelo del +5 (ddp_bonus_flight)
    // mide su posición REAL: el chip aterriza justo sobre el dígito.
    // El rodillo (DdpOdometerDigits) usa el MISMO estilo del número →
    // relevo pixel-perfect al congelarse.
    // v15.18 · A6 · LA CAJA DEL NÚMERO, CONGELADA al peor caso
    // ('100/100'): 9 → 10 → 100 crece hacia dentro, sin re-escala.
    final anchoPeor = DiaEstable.ancho('100', fontSize: 30) +
        2 +
        DiaEstable.ancho('/100', fontSize: 12, tracking: 0.5);
    return SizedBox(
      width: anchoPeor,
      child: FittedBox(
        key: TourTargets.fireNumber,
        fit: BoxFit.scaleDown,
        child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          // v6.8.7 — ValueListenableBuilder escucha kBonusOdometer.
          // Mientras `active` (progreso 0..1 del vuelo del +5), pinta
          // el RODILLO (45→50 con curva fast→slow→clamp). Al llegar a
          // progress=1, kBonusOdometer se apaga y se revela el número
          // estático (que ya es 50, tras landWelcomeBonus). El relevo
          // es invisible: el rodillo usa el MISMO estilo del número.
          ValueListenableBuilder<DdpOdometerState>(
            valueListenable: kBonusOdometer,
            builder: (context, odo, _) {
              // Rebote de FUSIÓN: el único bounce permitido. Ocurre
              // en los primeros 0..0.20 del progress (instante en que
              // el chip +5 se FUSIONA con el número).
              final bounce = fusionBounceOf(odo);
              // R88 «.home-fire-num .n»: Bebas 30px del canon, con su
              // letter-spacing de 1px y el doble glow ámbar que funde
              // el número con la base de la llama.
              final numberStyle = TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w400,
                color: _colorForIntensity(),
                letterSpacing: 1,
                fontFamily: 'BebasNeue',
                height: 1.0,
                shadows: _glowColor() != Colors.transparent
                    ? [
                        Shadow(
                            color: _glowColor(),
                            blurRadius: 12,
                            offset: const Offset(0, 0)),
                        Shadow(
                            color: _glowColor().withOpacity(0.5),
                            blurRadius: 24,
                            offset: const Offset(0, 0)),
                      ]
                    : null,
              );
              // v15.1.0 (§4 MISIÓN · EL DÍGITO ES EL BLANCO): el Text
              // del número cuelga de TourTargets.fireDigit — SOLO el
              // dígito, no el «45/100» entero. fireNumber queda en el
              // FittedBox (spotlight del tour); el DESTINO de los
              // vuelos (+5, resistencia, hora del monje) es el dígito:
              // su RenderBox mide el centro EXACTO del número real.
              final child = SizedBox(
                key: TourTargets.fireDigit,
                child: odo.active
                    ? DdpOdometerDigits(
                        from: odo.from,
                        to: odo.to,
                        progress: odo.progress,
                        style: numberStyle,
                      )
                    : Text(
                        '$intensity',
                        style: numberStyle,
                      ),
              );
              // Aplica el rebote solo cuando hay fusión activa.
              return bounce != 0
                  ? Transform.scale(scale: 1 + bounce, child: child)
                  : child;
            },
          ),
          const SizedBox(width: 2),
                Text(
            '/100',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: FColors.ink3,
              letterSpacing: 0.5,
              fontFamily: 'BebasNeue',
              height: 1.0,
            ),
          ),
        ],
      ),
      ),
    );
  }
}

// ─── v4.5.0 (S3 EL JUEGO): LA LÍNEA DE VIDA DEL FUEGO ──────────────
/// D5 — línea compacta bajo el cabezal de la home: la ceremonia del
/// +5 (DÍA 12 · TU FUEGO AGUANTÓ LA NOCHE · +5) o el aviso de brasas
/// vivas (TUS BRASAS SIGUEN VIVAS · 39 H · REENCENDER). Un solo estilo,
/// cero ruido: la vida del fuego se lee en una línea.
class _LineaDeVida extends StatelessWidget {
  final String texto;
  final Color color;
  final VoidCallback onTap;

  const _LineaDeVida({
    required this.texto,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      // v6.6.0 (TESTEO · ÁREA TÁCTIL EN LA LÍNEA DE VIDA): la línea
      // más importante de la home (racha en riesgo, brasas, winback)
      // medía ~22 px de altura táctil — menos de la mitad del mínimo
      // de 48. ConstrainedBox de 48 px: la línea se respira y se
      // ACIERTA, justo en el peor momento (la tentación).
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w400,
                letterSpacing: 2,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── v15.8 · PERF: EL PROGRESO DEL ENCENDIDO SIN setState ──────────
/// El listener del ritual de encendido ya NO reconstruye el Home por
/// frame: publica el progreso aquí y solo los widgets que respiran con
/// él (_EncendidoHint) escuchan.
final ValueNotifier<double> kEncendidoProgress = ValueNotifier<double>(0.0);

// ═══════════════════════════════════════════════════════════════════
// v15.1.0 (§3 MISIÓN) — EL BLOQUE DE TIEMPO AUTÓNOMO.
// Reloj + fecha + DÍA + rango con SU PROPIO ciclo de vida: un timer
// de 1 s que solo reconstruye ESTE widget. El Home deja de bailar
// cada segundo y el fuego de la esquina queda anclado para siempre.
// EL DÍA, PROTAGONISTA: «DÍA N» en Bebas grande con la altura
// RESERVADA (52 px): de BRASA a FUEGO ETERNO sin mover un píxel.
// ═══════════════════════════════════════════════════════════════════
/// v15.18 · A6 · DÍAESTABLE — el medidor del peor caso (caché).
class DiaEstable {
  static final TextPainter _medidor = TextPainter(
    textDirection: ui.TextDirection.ltr,
    maxLines: 1,
  );
  static final Map<String, double> _cache = {};

  static double ancho(String cadena,
      {double fontSize = 34, String familia = 'BebasNeue', double tracking = 1.5}) {
    final clave = '$familia|$fontSize|$tracking|$cadena';
    return _cache.putIfAbsent(clave, () {
      _medidor.text = TextSpan(
        text: cadena,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w400,
          fontFamily: familia,
          letterSpacing: tracking,
          height: 1.0,
        ),
      );
      _medidor.layout();
      return _medidor.size.width;
    });
  }

  /// Atajo canon: el día, Bebas 34.
  static double anchoDia(String cadena) => ancho(cadena);
}

class _ClockBlock extends StatefulWidget {
  final int streakDays;

  const _ClockBlock({required this.streakDays});

  @override
  State<_ClockBlock> createState() => _ClockBlockState();
}

class _ClockBlockState extends State<_ClockBlock> {
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final ms = DateTime.now().millisecondsSinceEpoch;
    final toNextSecond = 1000 - (ms % 1000);
    Timer(Duration(milliseconds: toNextSecond), () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('HH:mm').format(_now);
    final dateStr = DateFormat('EEEE, d MMMM', 'es_ES').format(_now);
    final dateDisplay =
        '${dateStr[0].toUpperCase()}${dateStr.substring(1)}';
    final streak = widget.streakDays;
    final rank = RankService.rankFor(streak);

    // El cuerpo DÍA+rango+ascensión que cuelga bajo la fecha.
    final cuerpo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── v15.1.0 (§3): EL DÍA, PROTAGONISTA ───────────────────
        // Altura RESERVADA de 52 px: «DÍA 1» o «DÍA 999» — el layout
        // NUNCA se mueve, el fuego de la esquina nunca se desplaza.
        SizedBox(
          height: 52,
          child: streak >= 1
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // v15.18 · A6 · EL DÍA EN CAJA CONGELADA (peor caso
                    // 'DÍA 888'): el dígito crece hacia dentro, JAMÁS
                    // re-escala ni mueve al reloj (patrón RelojColgado).
                    SizedBox(
                      width: DiaEstable.anchoDia('DÍA 888'),
                      child: Text(
                        'DÍA $streak',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'BebasNeue',
                          letterSpacing: 1.5,
                          height: 1.15,
                          color: Color(rank?.colorValue ?? 0xFFEDEDED),
                        ),
                      ),
                    ),
                    Text(
                      rank?.name ?? 'BRASA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.5,
                        color: Color(rank?.colorValue ?? 0xFFEDEDED),
                      ),
                    ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
        // ─── R88: LA ASCENSIÓN (cuenta atrás de rango).
        Container(
          margin: const EdgeInsets.only(top: 8),
          child: RankProgress(
            streakDays: streak,
            width: 132,
          ),
        ),
      ],
    );

    // v15.9.4 · EL RELOJ COLGADO — la cura de raíz del bailoteo: el
    // ancho de la columna se congela contra «00:00»+fecha-larga y los
    // dígitos tabulares hacen que NI el tic del reloj NI el cambio de
    // día puedan volver a mover el layout. La fecha escala contra su
    // propia cota (la cadena más larga del español), nunca contra el
    // reloj. El fuego y su número quedan clavados PARA SIEMPRE.
    return RelojColgado(
      timeStr: timeStr,
      dateStr: dateDisplay,
      child: cuerpo,
    );
  }
}
