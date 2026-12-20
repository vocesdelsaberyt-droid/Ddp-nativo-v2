// lib/ligareal/boot.dart
// ═══════════════════════════════════════════════════════════════════
// v14.23.0 «LA LIGA NATIVA TAL CUAL» — EL BOOT DEL APP DEL ZIP.
//
// Este archivo es el main.dart de FUEGO-NATIVA v2.0 (el ZIP del
// Director) convertido en librería para vivir DENTRO del launcher:
//   · _aplicarInmersivo — TAL CUAL (el modo nativo del dueño)
//   · AppStateScope — TAL CUAL (el ciclo de vida: sondeo sólo con
//     la app viva, foto fresca al volver)
//   · _Home — TAL CUAL (EL LIENZO CANON 371×829 + NativeShell)
//   · FuegoApp → LigaRealApp (único renombre: aquí no hay runApp,
//     LigaScreen la aloja como widget huésped)
// El resto del app (ligar eal/*) viaja SIN TOCAR — sus imports
// absolutos reescritos 1:1 (package:fuego_nativo → ligareal).
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'core/tokens.dart';
import 'data/store.dart';
import 'screens/shell.dart';

/// v4.1 · EL MODO NATIVO (orden del dueño: «ocupa toda la pantalla del
/// móvil nativo, con espacio para los botones de navegación, y quita el
/// tab de hora de la preview»):
/// · Status bar FUERA — sin reloj del sistema ni la 21:47 DIBUJADA del
///   mockup (que era lo que «seguía ahí»: v4.0 escondió las barras de
///   Android pero dejó el chrome pintado del PhoneShell).
/// · Barra de navegación PRESENTE con su hueco: overlays [bottom] +
///   tinta #0B0B0B (la app fluye continua bajo los botones) y el dock
///   respeta el inset del sistema (NativeShell · padding.bottom).
void _aplicarInmersivo() {
  // v4.6 · EL INMERSIVO DEL DUEÑO, V2 (encargo: «el banner lo más arriba
  // que se pueda» + «los tabs lo más abajo posible, tapando los botones
  // de navegación, haz que se escondan»):
  //  · la STATUSBAR VIVE transparente sobre la app — con su reloj — y el
  //    banner de LA LIGA pega justo debajo (canon: 12px bajo la statusbar);
  //  · los BOTONES DE NAVEGACIÓN SE ESCONDEN — asoman al deslizar desde
  //    abajo (transitorios) y el dock, pegado al borde, los TAPA.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    statusBarIconBrightness: Brightness.light,
  ));
}

/// El boot del app del ZIP: misma secuencia que su main() — prefs →
/// KVStore → config de la liga (assets/league.json) → boot. Devuelve
/// el AppState LISTO para LigaRealApp(preMade: ...).
Future<AppState> bootLigaReal() async {
  KVStore? kv;
  try {
    final prefs = await SharedPreferences.getInstance();
    kv = PrefsKV(prefs);
  } catch (_) {}
  final st = AppState();
  // v2.0 · LA LIGA REAL: la config del asset se lee ANTES del boot
  // (assets/league.json · modo local por defecto — ver INTEGRACION).
  await st.loadLeagueConfig();
  if (kv != null) {
    st.boot(kv);
  } else {
    st.bootLeagueOnly(); // sin prefs: al menos el sync de la liga
  }
  return st;
}

/// El app del ZIP como widget huésped (su FuegoApp, sin runApp).
/// v14.25 · `keepAlive`: cuando el estado es PRECALIENTADO (vive en
/// LigaCache entre entradas), el scope NO lo dispone al cerrarse —
/// la mano que lo sostiene lo guarda caliente; su respiración la
/// apaga LigaCache.dormirse(). El ciclo de vida del ZIP queda
/// INTACTO para su uso solitario (keepAlive=false por defecto).
class FuegoApp extends StatelessWidget {
  final AppState? preMade;
  final bool keepAlive;
  const FuegoApp({super.key, this.preMade, this.keepAlive = false});

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      preMade: preMade,
      keepAlive: keepAlive,
      child: MaterialApp(
        title: 'FUEGO · LA LIGA',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: F.fontData,
          scaffoldBackgroundColor: const Color(0xFF060606),
        ),
        home: const _Home(),
      ),
    );
  }
}

class AppStateScope extends StatefulWidget {
  static bool enableTestMode = false;
  static AppState? testState;

  final Widget child;
  final KVStore? bootStore;
  final AppState? preMade;
  /// v14.25 · el estado precalentado NO se dispone al cerrar el
  /// scope (vive en LigaCache): su dueño es el cache.
  final bool keepAlive;
  const AppStateScope({super.key, required this.child, this.bootStore, this.preMade, this.keepAlive = false});

  @override
  State<AppStateScope> createState() => _AppStateScopeState();
}

class _AppStateScopeState extends State<AppStateScope> with WidgetsBindingObserver {
  late final AppState _state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // v4.0 · D02: re-aplicar inmersivo al volver del borde
    AppState.testMode = AppStateScope.enableTestMode;
    _state = widget.preMade ?? AppState();
    if (widget.preMade == null && widget.bootStore != null) {
      _state.boot(widget.bootStore!);
    }
    if (AppStateScope.enableTestMode) {
      _state.skeleton = false;
    }
    AppStateScope.testState = _state;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // v4.0 · D02: Android devuelve la statusbar al tocar el borde — cada
    // `resumed` la vuelve a esconder (el dueño ve UN solo reloj: el del canon).
    // v2.0 · LA LIGA REAL: el sondeo sólo respira con la app viva.
    _state.appResumed = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed && !AppState.testMode) {
      _aplicarInmersivo();
      _state.sync?.refresh(force: false); // al volver: foto fresca
      // v14.51 · LA CEREMONIA VIVA — al volver del segundo plano,
      // si la semana cerró y su ceremonia no se vio, toma la pantalla
      // (canon v37.12: aparece SOLA al cerrar la semana).
      _state.revisarCeremonia();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // v14.25 · keepAlive: el estado precalentado sobrevive al scope
    // (LigaCache es su dueño); sin él, el ciclo del ZIP manda.
    if (!widget.keepAlive) _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(notifier: _state, child: widget.child);
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    // v17.2.0 · LA DEPENDENCIA VIVE EN LA FASE DE BUILD — antes los dos
    // MediaQuery.paddingOf(context) se leían DENTRO del builder del
    // LayoutBuilder, que corre en plena fase de LAYOUT. Registrar ahí
    // las dependencias de ASPECTOS de MediaQuery es la causa raíz de
    // las tres pantallas rojas del launcher: al cambiar los insets
    // (teclado animándose, o _aplicarInmersivo() en cada resume como
    // launcher), el InheritedModel audita dependientes cuya cadena de
    // padres está a medio actualizar — de ahí la aserción «check that
    // it really is our descendant» (framework.dart:6417), el «RenderFlex
    // was mutated in _RenderLayoutBuilder.performLayout» y el «State
    // unmounted». Leyendo los paddings en build, la dependencia se
    // registra en su fase legítima y el builder sólo RECIBE números.
    final mq = MediaQuery.paddingOf(context);
    // v4.2 · EL LIENZO CANON: el .screen del canon mide 371×829 lógicos
    // (el .phone es 393×851 con padding 11 — la pantalla de verdad donde
    // vive la UI es 371×829). Dibujar a 393 estiraba TODA la composición
    // 22px: tarjetas 361 en vez de 339, textos rompiendo en otras líneas,
    // el círculo descentrado. Ahora el canvas ES el del canon y se escala
    // uniforme al aparato real (como el zoom del mockup).
    // El hueco de los botones de navegación lo respeta NativeShell
    // (inset del sistema bajo el dock, reescalado a unidades canvas).
    return Scaffold(
      backgroundColor: const Color(0xFF060606),
      body: LayoutBuilder(builder: (context, c) {
        final scale = c.maxWidth / 371.0;
        final lh = c.maxHeight / scale;
        final inset = mq.bottom / scale;
        // v4.6 · la statusbar real, reescalada al canvas (como bottomInset):
        // NativeShell la expone a las vistas — el banner de LA LIGA arranca
        // a 12px bajo ella, lo más arriba que se pueda.
        final topInset = mq.top / scale;
        // v14.49 · EL LIENZO QUE LLENA — causa raíz de «la liga está
        // descentrada, hay más margen derecho que izquierdo»: el
        // RenderFittedBox de Flutter moderno se dimensiona AL HIJO
        // (constrain…preserveAspectRatio NO agranda: 371×829 se
        // quedaba en 371 y la pantalla pintaba 22 px de negro a la
        // derecha). Hoy el padre del FittedBox es un SizedBox
        // EXPANDIDO (tamaño = pantalla): la caja de contención ES la
        // pantalla y el canvas 371×lh escala uniforme hasta LLENARLA
        // — como el zoom del mockup, como el canon manda.
        return SizedBox.expand(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(width: 371, height: lh, child: NativeShell(bottomInset: inset, topInset: topInset)),
          ),
        );
      }),
    );
  }
}
