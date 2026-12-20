// lib/main.dart
// ─────────────
// Punto de entrada del Launcher Fuego.
//
// FILOSOFÍA: este Launcher se ejecuta SIEMPRE en modo local por defecto.
// El login y el ranking semanal son opcionales y se activan solo si el
// usuario decide sincronizar. La privacidad es el punto de partida.
//
// GRAYSCALE SIN ADB (Capa A):
//   En lugar de WRITE_SECURE_SETTINGS (que solo se concede vía ADB y
//   no sirve para Google Play), envolvemos toda la app con ColorFiltered
//   cuando el Modo Monje está activo. Esto grayscalea TODA la UI del
//   launcher sin permisos especiales. 100% Google Play-safe.
//
//   Para grayscale real de todo el sistema (no solo el launcher), el
//   usuario debe ir a Ajustes → Accesibilidad → Corrección de color.
//   Hay un botón en SettingsScreen que lo abre directamente.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show MethodChannel, SystemChrome, SystemUiMode, SystemUiOverlayStyle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services/crash_guard_service.dart';
import 'services/fire_service.dart';
import 'services/supabase_service.dart';
import 'services/rpe_service.dart';
import 'services/entitlement_service.dart';
// v4.5.0 (S3 EL JUEGO): la tribu (D7).
import 'services/tribe_service.dart';
import 'services/visual_prefs_service.dart'; // v8.0.0: el telar (tema/voz/marco/llenado)
import 'theme/app_theme.dart';
import 'screens/onboarding/ddp_onboarding_screen.dart';
import 'casa/casa_server.dart'; // v10.0.0: la casa siempre viva
import 'casa/casa_viva_screen.dart';
import 'casa/casa_tour.dart';
import 'screens/onboarding/ddp_enemy_screen.dart';
import 'screens/onboarding/ddp_pact_screen.dart';
import 'screens/permissions_gate_screen.dart';
import 'theme/fuego_tokens.dart';
import 'theme/f_route.dart';
import 'screens/settings_screen.dart';
import 'screens/liga_screen.dart';
import 'screens/tribe_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/peaje_screen.dart';
import 'screens/pass_selection_screen.dart';
import 'screens/monk_mode_screen.dart';
import 'screens/forge_screen.dart';
import 'screens/rescue_screen.dart';

// ═══ FASE 4 · INTEGRACIÓN TOTAL ═══════════════════════════════════════
// LA CASA NATIVA (HomeActivity, Jetpack Compose) ABRE LAS PANTALLAS
// REALES DE ESTE MOTOR por su ruta: MainActivity recibe el extra
// "fuego.ruta" y lo reenvía por el canal 'fuego/ruta'; aquí el
// Navigator global lo viste. Cero maquetas: Ajustes, Liga, Tribu,
// Ranking, Peaje (con el paquete enemigo), Modo Monje, Forja,
// Rescate, Permisos y Onboarding — LOS widgets de verdad.
const _canalRuta = MethodChannel('fuego/ruta');

/// La llave global del Navigator: la casa nativa llama cuando el
/// MaterialApp ya respira (o un frame después: la ruta espera).
final GlobalKey<NavigatorState> fuegoNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'fuego/rutas');

/// Abre una ruta de la casa nativa sobre el Navigator del motor.
/// Reintenta por frame hasta 3 s (arranque frío: el motor puede
/// nacer un instante después de la llamada).
Future<bool> _abrirRutaNativa(Map<dynamic, dynamic> msg) async {
  final ruta = (msg['ruta'] ?? '').toString();
  final app = (msg['app'] ?? '').toString();
  final pkg = (msg['pkg'] ?? '').toString();
  if (fuegoNavigatorKey.currentContext == null) return false;
  final navigator = fuegoNavigatorKey.currentState!;
  // UNA ruta por llamada: si la misma pantalla ya vive arriba, respira.
  switch (ruta) {
    case 'ajustes':
      navigator.push(FadeRoute(builder: (_) => const SettingsScreen()));
      break;
    case 'liga':
      navigator.push(FadeRoute(builder: (_) => const LigaScreen()));
      break;
    case 'tribu':
      navigator.push(FadeRoute(builder: (_) => const TribeScreen()));
      break;
    case 'ranking':
      navigator.push(FadeRoute(builder: (_) => const LeaderboardScreen()));
      break;
    case 'peaje':
      navigator.push(
        FadeRoute(
          builder: (_) => PeajeScreen(
            appName: app.isEmpty ? 'la app' : app,
            appPackage: pkg.isEmpty ? null : pkg,
          ),
        ),
      );
      break;
    // v17.9.11 · LA HOJA DE PASES REAL: el cajón con sello PASE abre el
    // menú de los pases mindful del original (PassSelectionScreen), igual
    // que el app_drawer_screen.dart — no el peaje (que es el 4º intento).
    case 'pases':
      navigator.push(
        FadeRoute(
          builder: (_) => PassSelectionScreen(
            appName: app.isEmpty ? 'la app' : app,
          ),
        ),
      );
      break;
    case 'monje':
      navigator.push(
          FadeRoute(builder: (_) => const MonkModeScreen(minutes: 15)));
      break;
    case 'forja':
      navigator.push(FadeRoute(builder: (_) => const ForgeScreen()));
      break;
    case 'rescate':
      navigator.push(FadeRoute(builder: (_) => const RescueScreen()));
      break;
    case 'permisos':
      navigator.push(FadeRoute(builder: (_) => const PermissionsGateScreen()));
      break;
    case 'onboarding':
      navigator.push(
          FadeRoute(builder: (_) => const DdpOnboardingScreen()));
      break;
    default:
      return true; // ruta desconocida: no rompe la casa
  }
  return true;
}

/// El registro del canal: la casa nativa llama y la ruta vuela (con
/// reintento si el Navigator aún no respira).
Future<void> _registrarCanalRutas() async {
  _canalRuta.setMethodCallHandler((call) async {
    if (call.method != 'abrir') return null;
    final msg = (call.arguments ?? const <String, String>{})
        as Map<dynamic, dynamic>;
    var entregada = false;
    var intentos = 0;
    while (!entregada && intentos < 180) {
      // 3 s de cortesía a 60 fps de reintento por frame.
      if (fuegoNavigatorKey.currentContext != null) {
        entregada = await _abrirRutaNativa(msg);
        if (entregada) break;
      }
      intentos++;
      await Future<void>.delayed(
          const Duration(milliseconds: 16));
    }
    return null;
  });
}
// ═══ fin FASE 4 · rutas de la casa nativa ═══════════════════════════

/// Matriz de luminancia ITU-R BT.709 para grayscale perceptualmente correcto.
/// Convierte RGB a grayscale conservando luminancia percibida.
const _grayscaleMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0,      0,      0,      1, 0,
];

void main() {
  // v5.5.0 (BLINDAJE): TODO dentro de runZonedGuarded — ninguna
  // excepción async escapa sin dejar rastro en CrashGuard. La
  // auditoría maestra v2 destapó que un launcher con 50.000
  // usuarios NO puede volar a ciegas: cada crash invisible es un
  // usuario que se va sin explicación.
  runZonedGuarded(() async {
    await _bootstrap();
  }, (error, stack) {
    // Última red de seguridad — no re-lanza, solo deja constancia.
    CrashGuard.report(error, stack, zone: 'zone');
  });
}

Future<void> _bootstrap() async {
  // 0. v5.5.0 (BLINDAJE): el guardián de errores se instala ANTES
  // que cualquier cosa que pueda romper. A partir de aquí, todo
  // crash (build, layout, async, platform channel) queda capturado:
  // buffer local + informe anónimo best-effort al servidor.
  CrashGuard.install();

  // v14.26 · EL DIAGNÓSTICO TEMPORAL (auditoría): el nacimiento del
  // proceso queda escrito en el anillo local. Si la casa «se
  // reinicia sola», la huella dirá si el proceso murió de verdad o
  // si fue la vieja recarga del telar (web:reload) — la prueba de
  // que NO vuelve a pasar queda en el móvil, lista para leer.
  unawaited(CrashGuard.diag('proc-start', 'v14.26.0 · arranque limpio'));

  // 1. Bindings garantizados antes de cualquier llamada nativa.
  WidgetsFlutterBinding.ensureInitialized();

  // FASE 4 · INTEGRACIÓN TOTAL: el canal de rutas de la casa nativa
  // (Compose) nace con el motor — las pantallas reales esperan.
  unawaited(_registrarCanalRutas());

  // v6.4.0 «LA PIEL» — LA CASA ES INMERSIVA: edge-to-edge con la
  // barra de estado TRANSPARENTE sobre el negro de la casa (iconos
  // claros). Antes el sistema pintaba su propia franja — un corte
  // visible entre el launcher y el sistema. Un launcher de calma
  // no puede empezar con una costura.
  try {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ));
  } catch (_) {
    // Entorno de test: el estilo visual no puede bloquear el arranque.
  }

  // 2. Bug #1 fix: inicializar locale data de intl para 'es_ES'.
  try {
    await initializeDateFormatting('es_ES', null);
  } catch (_) {
    try {
      await initializeDateFormatting();
    } catch (_) {
      // Último recurso: seguir sin locale data, DateFormat usará en-US.
    }
  }

  // 3. Bug #2 fix: inicializar FireService con await explícito.
  // v14.33 · EL GUARDIÁN DEL ARRANQUE: el rollover infinito del
  // testigo ya está curado DE RAÍZ — pero un launcher con 50.000
  // usuarios JAMÁS vuelve a nacer blanco: si CUALQUIER init interno
  // se atrancara (disco roto, canal colgado), a los 25 s la casa
  // abre IGUAL (degradada, viva, diagnosticada por CrashGuard).
  final fireService = FireService();
  try {
    await fireService.init().timeout(const Duration(seconds: 25));
  } catch (e, st) {
    CrashGuard.report(e, st, zone: 'bootstrap-init');
  }
  fireService.startScreenEventListening();
  // v14.54 · EL ESPEJO DE VERDAD: el dato de la semana nace con el
  // motor (launch-and-forget: la casa lo siembra en cada push).
  unawaited(fireService.refrescarEspejo());

  // v4.5.0 (S3 EL JUEGO): la TRIBU (D7) — local-first, se carga
  // silenciosamente junto al resto del estado.
  final tribeService = TribeService();
  await tribeService.load();

  // v8.0.0 «LA CASA ENTERA» · EL TELAR: tema, voz, marco y llenado
  // de la .88 — se cargan ANTES del primer frame para que la casa
  // nazca ya afinada (FTheme/FVoice sincronizan desde aquí).
  await VisualPrefs.load();

  // v4.7.0 (MOTOR RPE): estadísticas de celebraciones de por vida
  // (contadores de tiers — curiosidad y diagnóstico, nunca presión).
  await RpeService.load();

  // v4.7.0 (R6 · CAMINO DEL MÉRITO): estado PRO (7 días limpios =
  // 30 días PRO; el fundador no vence). Las compras llegan con Play
  // Billing en S5 — el mérito YA corre desde hoy.
  await EntitlementService.instance.load();

  // v4.7.0 (R3): re-anclar LOS AVISOS DEL PACTO en cada arranque —
  // corrección de deriva de las alarmas (reinicio, Doze agresivo de
  // HyperOS, cambios de hora). RitualReceiver.scheduleAll es
  // idempotente y respeta los flags del pacto.
  try {
    await const MethodChannel('com.fuego.launcher/permissions')
        .invokeMethod('scheduleRituals');
  } catch (_) {
    // Sin canal (tests): el BootReceiver y el pacto lo cubren.
  }

  // v17.9.0 · EL SILENCIO HUÉRFANO, DESARMADO (auditoría FASE 5):
  // si el proceso murió en plena sesión del monje, el DND del sistema
  // quedó encendido y nadie lo restauró. Si el monje NO sigue vivo,
  // el nativo devuelve el filtro de interrupción del usuario (o la
  // normalidad) y limpia la marca. Con el monje VIVO no se toca:
  // su propia salida (dnd "1") restaura.
  if (!fireService.monkModeActive) {
    unawaited(() async {
      try {
        await const MethodChannel('com.fuego.launcher/permissions')
            .invokeMethod('dndRestaurarSiHuerfano');
      } catch (_) {
        // Sin canal (tests): la salida manual del monje lo cubre.
      }
    }());
  }

  // v1.5.5: inicializar Supabase. Si no está configurado (URL/key vacíos),
  // la app funciona en modo MOCK con datos locales.
  //
  // v5.5.0 (BLINDAJE ANR): UNAWAITED y en ÚLTIMO lugar. Hasta v5.4
  // esto se awaitaba ANTES del primer frame y dentro esperaba la
  // auth anónima de red → sin cobertura el launcher tardaba hasta
  // 60 s en dibujarse (ANR de producción: Android mata o el usuario
  // desinstala). Ahora el primer frame sale en milisegundos y el
  // backend (init + auth anónima, todo con timeouts propios) se
  // conecta en segundo plano. Los primeros syncs que lleguen antes
  // de que esté listo se reintentan solos — el launcher NUNCA
  // depende del servidor para existir.
  unawaited(SupabaseService.init());

  // 4. Comprobar si es primer arranque (para mostrar onboarding).
  final prefs = await SharedPreferences.getInstance();

  // ─── v7.0.0 «EL RENACIMIENTO» ─────────────────────────────────────
  // La casa se reconstruyó con la piel de la .88 (LA CASA AFINADA),
  // y el Director pidió ver NACER la app de nuevo: el bautismo tiene
  // que salir también para quien ya vivía en una casa antigua (la
  // actualización conserva las SharedPreferences del paquete
  // com.fuego.launcher — sin esto, «onboarding_completed=true» del
  // mundo viejo se tragaba el bautismo entero y la app amanecía en
  // un home huérfano).
  //
  // EL SEGUNDO BAUTISMO: si esta instalación hereda una generación
  // anterior a la v7 (mundo ≤6.9.26), se limpia la casa COMPLETA
  // una sola vez y el pacto se renueva desde cero — con la nueva
  // piel, el tour y la ceremonia. La limpieza se marca al final:
  // si el proceso muere a mitad, el próximo arranque la reintenta.
  {
    const kGeneration = 'fuego_generation';
    final String generation = prefs.getString(kGeneration) ?? 'pre-v7';
    if (generation != 'v7') {
      final bool legacyCompleted =
          prefs.getBool('onboarding_completed') ?? false;
      if (legacyCompleted) {
        // La casa vieja existía: barrer TODO lo vivido para que el
        // bautismo (permisos, enemigos, pacto, ceremonia) vuelva a
        // nacer. Las concesiones de sistema (acceso de uso, launcher
        // por defecto) las conserva Android a nivel de paquete: el
        // bautismo las re-verifica y re-sella.
        // (Se limpia PRIMERO y se marca DESPUÉS: si el proceso muere
        // a mitad, el marcador ausente hace que el próximo arranque
        // reintente la limpieza — idempotente y a prueba de balas.)
        await prefs.clear();
      }
      // El sello de la generación SIEMPRE al final: solo una casa
      // limpia (o recién nacida) queda marcada como v7.
      await prefs.setString(kGeneration, 'v7');
    }
  }

  final bool onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;
  // v6.8.4: fase persistida del onboarding — si Android recrea la
  // activity a mitad del bautismo (típico al elegirla launcher
  // predeterminado: clearTaskOnLaunch="true" + HOME intent), la app
  // REANUDA donde estaba en vez de relanzar el onboarding desde cero.
  final String onboardingPhase = onboardingCompleted
      ? 'done'
      : (prefs.getString('ddp_onboarding_phase') ?? 'welcome');
  // v1.5.0: comprobar si los permisos críticos ya están concedidos.
  // Si no lo están, mostrar PermissionsGateScreen antes del Home.
  // v15.19 · S9 · EL ESTADO REAL, NO EL FLAG: Android puede revocar
  // un permiso con la app cerrada y el flag persistido seguiría
  // «true» — la puerta de permisos jamás reaparecía. Ahora se
  // pregunta AL SISTEMA en cada arranque (canal permissions); el
  // flag queda solo como pista de sesión. Si el canal no responde
  // (tests), se confía en el flag.
  bool permissionsGranted = prefs.getBool('fuego_permissions_granted') ?? false;
  try {
    final real = await const MethodChannel('com.fuego.launcher/permissions')
        .invokeMethod<bool>('hasRequiredPermissions');
    if (real == false) {
      permissionsGranted = false;
      await prefs.setBool('fuego_permissions_granted', false);
    }
  } catch (_) {
    // sin canal: el flag manda (entorno de pruebas)
  }

  // v6.8.5: si el bautismo llegó al tour pero la activity se recreó a
  // mitad del VUELO DEL +5, sellar el bonus en frío (landWelcomeBonus
  // es idempotente: si ya aterrizó, no hace nada). Así el usuario nunca
  // se queda estancado en 45 tras una recreación.
  if (!onboardingCompleted && onboardingPhase == 'tour') {
    await fireService.landWelcomeBonus();
  }

  // v10.0.0 «EL NAVEGANTE» · LA CASA SIEMPRE VIVA: el servidor de la
  // casa nace AQUÍ, con la app — ANTES de cualquier pantalla. ¿Por
  // qué? Porque LA CARTA FLOTANTE .85 (la ventana que aparece al
  // entrar por RECIENTES a una app enemiga) es una PÁGINA del web
  // .85: necesita la casa servida aunque la casa no esté en
  // pantalla. El motor manda; la casa sirve; la carta flota.
  try {
    await CasaServer.instance.start();
  } catch (_) {}

  runApp(FuegoApp(
    fireService: fireService,
    tribeService: tribeService,
    showOnboarding: !onboardingCompleted,
    showPermissionsGate: onboardingCompleted && !permissionsGranted,
    onboardingPhase: onboardingPhase,
  ));
}

class FuegoApp extends StatelessWidget {
  final FireService fireService;
  // v4.5.0 (S3 EL JUEGO): la tribu (D7).
  final TribeService tribeService;
  final bool showOnboarding;
  // v1.5.0: si true, mostrar PermissionsGateScreen antes del Home.
  final bool showPermissionsGate;

  /// v6.8.4: fase del onboarding persistida (welcome/corona/ceremony/
  /// tour/enemy/pact/done) para REANUDAR tras recreaciones.
  final String onboardingPhase;

  const FuegoApp({
    super.key,
    required this.fireService,
    required this.tribeService,
    required this.showOnboarding,
    this.showPermissionsGate = false,
    this.onboardingPhase = 'welcome',
  });

  @override
  Widget build(BuildContext context) {
    // v8.0.0 «LA CASA ENTERA» · EL TELAR VIVE: cuando el Director
    // cambia el TEMA o la VOZ en Ajustes, la casa entera respira
    // el nuevo aire en el mismo frame — FTheme/FVoice notifican y
    // aquí se reconstruye el MaterialApp (los getters de FColors
    // y FT ya entregan los valores nuevos).
    return ValueListenableBuilder<String>(
      valueListenable: FTheme.notifier,
      builder: (context, themeId, _) => ValueListenableBuilder<String>(
        valueListenable: FVoice.notifier,
        builder: (context, voiceId, _) => _buildApp(context),
      ),
    );
  }

  Widget _buildApp(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<FireService>.value(value: fireService),
        // v4.5.0 (S3 EL JUEGO): la tribu (D7).
        ChangeNotifierProvider<TribeService>.value(value: tribeService),
      ],
      // v17.4.0 · EL SELECTOR ESTRECHO — el Consumer<FireService>
      // reconstruía el MaterialApp ENTERO en cada notifyListeners del
      // motor del fuego: el conteo del pase a 1 Hz, el +5 del bautismo
      // y cada cierre de día pagaban un rebuild global (el pico justo
      // cuando el rodillo del 50 se clava). Aquí el MaterialApp sólo
      // re-nace cuando cambian de verdad las tres señales que su
      // builder usa. Mismo pixel, cero pico.
      child: Selector<FireService, (bool, bool, double)>(
        selector: (_, fire) => (
          fire.monkModeActive,
          fire.dopamineFadeActive,
          fire.dopamineFadeActive ? fire.dopamineFadeIntensity : 0.0,
        ),
        builder: (context, sel, _) {
          // CAPA A: grayscale del launcher cuando Modo Monje está activo.
          final useGrayscale = sel.$1;
          // v1.4.0: Dopamine Fade overlay.
          final fadeActive = sel.$2;
          final fadeIntensity = sel.$3;
          return MaterialApp(
            title: 'Fuego',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            // FASE 4 · la llave del Navigator: la casa nativa (Compose)
            // abre estas pantallas reales por el canal 'fuego/ruta'.
            navigatorKey: fuegoNavigatorKey,
            builder: (context, child) {
              Widget result = child!;
              // Grayscale del Modo Monje.
              if (useGrayscale) {
                result = ColorFiltered(
                  colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
                  child: result,
                );
              }
              // v1.6.5 FIX 3: Dopamine Fade — overlay negro translúcido.
              // Los botones de control (Prórroga/Salir) deben flotar POR ENCIMA
              // del overlay. Usamos Stack con el overlay PRIMERO (abajo) y los
              // botones DESPUÉS (arriba). El IgnorePointer del overlay permite
              // que los toques pasen a los botones.
              if (fadeActive) {
                result = Stack(
                  children: [
                    result,
                    // Overlay de ceniza (capa inferior, ignora toques).
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          color: Colors.black.withOpacity(fadeIntensity * 0.85),
                        ),
                      ),
                    ),
                    // v1.6.5: botones de control flotando encima del overlay.
                    // Se posicionan en la parte inferior central.
                    Positioned(
                      bottom: 100,
                      left: 24,
                      right: 24,
                      child: IgnorePointer(
                        ignoring: false,
                        child: Column(
                          children: [
                            // v4.3.0 (FASE BLINDAJE): ELIMINADO el botón
                            // «Prórroga de Sangre» del PASE — la prórroga
                            // vive SOLO en el Peaje del 4º intento desde
                            // v2.9.0, con su mini-puerta de respiración
                            // nativa. Este botón legacy cobraba fuego sin
                            // conceder nada (decoy pagado = bug de marca).
                            const SizedBox(height: 12),
                            // Botón "Salir del pase" siempre visible.
                            GestureDetector(
                              onTap: () {
                                // v17.5.1 · FIX COMPILACIÓN: el campo de
                                // FuegoApp es 'fireService' (línea 274) — el
                                // 'fire' huérfano no existía en este ámbito.
                                fireService.cancelPassTimer();
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  border: Border.all(
                                    color: FColors.ink,
                                    width: 0.5,
                                  ),
                                ),
                                child: Text(
                                  'SALIR DEL PASE',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w400,
                                    color: FColors.ink.withOpacity(
                                      1.0 - fadeIntensity * 0.5,
                                    ),
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              }
              return result;
            },
            navigatorObservers: [casaRouteObserver],
            home: _homeWidget(),
          );
        },
      ),
    );
  }

  /// v6.8.4: raíz según la fase persistida del onboarding.
  /// v9.0.0 «LA CASA LITERAL»: terminado el bautismo (y su gate de
  /// permisos), la casa ES el web .85 — verbatim, con el telar vivo
  /// tejiendo el motor debajo. La .85 se dibuja a sí misma.
  /// v9.1.0: LA HOME NATIVA .26 MUERE. El tour y todos los aterrizajes
  /// post-bautismo van a la CASA .85 (CasaConBautismo la monta debajo
  /// y el pacto vuelve a ella con popUntil). Ninguna ruta raíz vuelve
  /// a pintar la home Flutter de la .26 — se acabó la recreación.
  Widget _homeWidget() {
    // Onboarding terminado → flujo normal (gate de permisos o Casa).
    if (!showOnboarding) {
      return showPermissionsGate
          ? const PermissionsGateScreen()
          : CasaVivaScreen(fire: fireService);
    }
    switch (onboardingPhase) {
      // v6.0.0 (Sprint T1) — nueva fase 'diagnosis' (EL DIAGNÓSTICO):
      // reanudar dentro del onboarding igual que corona/ceremony.
      case 'diagnosis':
      case 'corona':
      case 'ceremony':
        // Reanudar DENTRO del onboarding, en la fase guardada.
        return DdpOnboardingScreen(initialPhase: onboardingPhase);
      case 'tour':
        // v14.31 · EL TOUR DEL FUENTE VIVE: la activity revivió a
        // mitad del tour — la casa con el tour de 8 tarjetas montado
        // (el +5 ya lo selló main() al arrancar, en frío e
        // idempotente). Al acabar siguen EL ENEMIGO y EL PACTO.
        return CasaVivaScreen(
            fire: fireService, tourModo: CasaTourModo.bautismo);
      case 'enemy':
      case 'pact':
        // Post-ceremonia: LA CASA .85 debajo + la pantalla del
        // bautismo encima. Al completar el pacto: popUntil → CASA.
        return CasaConBautismo(
          screen: onboardingPhase == 'enemy'
              ? const DdpEnemyScreen()
              : const DdpPactScreen(),
        );
      default:
        return const DdpOnboardingScreen();
    }
  }
}
