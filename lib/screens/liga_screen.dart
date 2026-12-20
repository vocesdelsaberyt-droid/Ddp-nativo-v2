// lib/screens/liga_screen.dart
// ═══════════════════════════════════════════════════════════════════
// v14.25.0 «LA LIGA FLUIDA» — LA PUERTA DE LA LIGA, YA CARGADA.
//
// Dos órdenes del Director, cumplidas sin tocar el app del ZIP:
//   1 · «que la liga vaya bien y no a tirones… todo debe ir fluido
//      y ya cargado» — el estado del app del ZIP (lib/ligareal)
//      vive PRECALENTADO en LigaCache (la casa lo arranca 3 s
//      después de despertar): la entrada es INSTANTÁNEA, sin el
//      placeholder «LA LIGA» ni arranque en frío. Y entre entradas
//      el estado PERSISTE (la misma piscina, el mismo scroll).
//   2 · «volver a salir si están en la tab liga y haces swipe
//      derecho» — el gesto de salida vive AQUÍ (en la mano que
//      sostiene el app, no dentro de él): swipe → en la pestaña
//      LIGA cierra la Liga y devuelve a la casa. En TRIBU/ESTILO el
//      swipe → sigue siendo del app (su navegación, TAL CUAL).
//
// El resto es la v14.23 intacta: el HOST del app COMPLETO de
// FUEGO-NATIVA v2.0 con su shell, su dock LIGA·TRIBU·ESTILO, SUS
// swipes y su sistema real (la liga vieja sigue desterrada).
// La entrada NO cambia: swipe ← en la casa → r89 → r86 →
// {t:'canon'} → LigaScreen — los reflejos del Director intactos.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../liga/liga_cache.dart';
import '../ligareal/app_state.dart';
import '../ligareal/boot.dart';
import '../ligareal/core/tokens.dart' as liga;
import '../ligareal/screens/shell.dart' as shell;
import '../ligareal/widgets/escudos_vela.dart';
import '../ligareal/widgets/podium_fire.dart'
    show PodiumFireOidoRaster;
import '../ligareal/widgets/puerta_casa.dart';

import 'permissions_gate_screen.dart';

class LigaScreen extends StatefulWidget {
  /// La vista con la que la Liga nace: 'liga' · 'tribu' · 'estilo'.
  final String initialView;

  /// Al cerrar la Liga: la casa se reanuda (llama + navegación home).
  final VoidCallback? onClosed;

  const LigaScreen({super.key, this.initialView = 'liga', this.onClosed});

  /// ¿Vive una Liga viva de verdad? Si vive, cambia su vista y
  /// devuelve true. v13.21 · LA PUERTA QUE JAMÁS MIENTE — la verdad se
  /// pregunta al estado MISMO (`mounted`): un zombi nunca cuenta como
  /// vivo. v14.23 · el destino del viaje es switchView() del app del
  /// ZIP (su propia ley de navegación: sin-tribu, espejo demo y badge).
  static bool ir(String view) {
    final a = _LigaScreenState._activa;
    if (a != null && a.mounted) {
      a._irVista(view);
      return true;
    }
    _LigaScreenState._activa = null; // el zombi muere aquí
    return false;
  }

  @override
  State<LigaScreen> createState() => _LigaScreenState();
}

class _LigaScreenState extends State<LigaScreen>
    with WidgetsBindingObserver {
  /// La instancia viva — la .85 pide vistas por aquí.
  static _LigaScreenState? _activa;

  /// v15.19.3 · §2 · LA VELA DE LOS ESCUDOS — true mientras falte
  /// alguna de las dos llaves (superposición + uso). La Liga se ve
  /// detrás, translúcida, pero NO se puede participar.
  /// v16.2.1 · F4.1 §7 (defecto L-3): nace en TRUE (fail-closed) —
  /// la lectura de permisos es ASÍNCRONA y antes, durante esa ventana,
  /// la Liga cacheada renderizaba INTERACTIVA sin verificación. Para
  /// quien tiene los escudos, la vela se retira en cuanto el canal
  /// contesta (el fade de 260 ms la hace elegante).
  /// v17.2.0 · LA MEMORIA DEL ÚLTIMO VERIFICADO — el defecto L-3 se
  /// curó con vela-primero y el precio fue el PARPADEO: quien YA
  /// tiene los escudos veía el candado una fracción de segundo en
  /// cada entrada (la denuncia del dueño). Hoy la vela nace del
  /// ÚLTIMO RESULTADO VERIFICADO de la sesión: con escudos
  /// concedidos y verificados antes, la Liga aparece DIRECTO y la
  /// reverificación asíncrona sigue corriendo (el resume y cada
  /// entrada la repiten); primera entrada de la sesión o último
  /// verificado NEGADO → vela (fail-closed intacto: nunca se pinta
  /// «concedido» sin un verificado real detrás).
  static bool? _ultimoVerificado;
  bool _velaEscudos = _ultimoVerificado ?? true;

  /// El AppState del app del ZIP — null mientras arranca (su boot:
  /// prefs → config de liga → boot; el mismo main() de su app).
  AppState? _liga;

  /// v14.63 · LA SALIDA YA EN MARCHA — la PuertaCasa dispara A MITAD
  /// DE GESTO y el respaldo del shell puede llegar un latido detrás:
  /// el pop ocurre UNA sola vez (un doble pop se llevaría la casa
  /// por delante — el bug que jamás puede nacer).
  bool _saliendo = false;

  @override
  void initState() {
    super.initState();
    _activa = this;
    // v15.19.3 · §2.5 · releer al VOLVER de ajustes (el Director
    // concede los permisos fuera; la Liga despierta sola al volver).
    WidgetsBinding.instance.addObserver(this);
    _releerEscudos();
    // v14.25 · LA PUERTA DE SALIDA INSTALADA — el gesto vive DENTRO
    // del app del ZIP (su _TabSwipe gana SIEMPRE su arena): swipe →
    // en la pestaña LIGA llama aquí y la Liga se despide.
    shell.ligaShellExitHook = _salirACasa;
    // v14.25 · la respiración del sondeo vuelve con la Liga.
    LigaCache.despertarse();
    // v14.56 · EL OÍDO DEL RASTER — mientras la Liga vive, la casa
    // escucha los FrameTiming oficiales: si el borde de llama le
    // cuesta fotogramas a la GPU, su LOD cae y la cadencia respira
    // (el efecto NO se apaga: se doma).
    PodiumFireOidoRaster.instalar();
    _arrancar();
  }

  /// v14.25 · LA DESPEDIDA — swipe → en la pestaña LIGA: la Liga se
  /// cierra y la casa del launcher recupera el mando (onClosed).
  /// v14.63 · LA DESPEDIDA ES ÚNICA — la PuertaCasa (disparo a mitad
  /// de gesto) y el respaldo del shell comparten esta puerta: pase
  /// lo que pase, el pop ocurre una sola vez.
  void _salirACasa() {
    if (!mounted || _saliendo) return;
    _saliendo = true;
    Navigator.of(context).maybePop();
  }

  /// v14.25 · EL ARRANQUE YA CARGADO — el estado viene del cache
  /// (precalentado por la casa 3 s después de despertar): la
  /// PRIMERA entrada ya lo encuentra vivo (y si el Director llegara
  /// antes de que el cache cuajara, el boot aquí es el mismo del
  /// ZIP — la puerta nunca se queda sin Liga).
  Future<void> _arrancar() async {
    final st = await LigaCache.boot();
    if (!mounted) return;
    // La vista con la que nace (el canon pide liga/tribu/estilo; el
    // taller del Director pide 'ceremonia' para VER el ritual).
    st.switchView(_vistaInicial());
    // v14.51 · LA CEREMONIA VIVA (canon v37.12): «la ceremonia
    // aparece SOLA al cerrar la semana» — al entrar a la liga, si
    // la ventana lunes 04:00→+24 h vive y nadie la vio, ELLA manda.
    if (widget.initialView == 'ceremonia') {
      st.abrirCeremonia(forzar: true);
    } else {
      st.revisarCeremonia();
    }
    setState(() => _liga = st);
  }

  AppView _vistaInicial() => switch (widget.initialView) {
        'tribu' => AppView.tribu,
        'estilo' => AppView.estilo,
        // v14.51 · el taller del Director (btnDomingo) viaja por aquí
        'ceremonia' => AppView.cierre,
        _ => AppView.liga,
      };

  void _irVista(String v) {
    final st = _liga;
    if (st != null) {
      // v14.51 · 'ceremonia' (el taller del Director) fuerza EL RITUAL.
      if (v == 'ceremonia') {
        st.abrirCeremonia(forzar: true);
        return;
      }
      // LA LEY DE NAVEGACIÓN DEL ZIP (switchView): sin-tribu hereda
      // la pestaña TRIBU, el espejo demo se apaga, la badge respira.
      st.switchView(switch (v) {
        'tribu' => AppView.tribu,
        'estilo' => AppView.estilo,
        _ => AppView.liga,
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) _releerEscudos();
  }

  /// v15.19.3 · §2 · LA VERDAD DEL SISTEMA, por escudo — nada de
  /// flags persistidos: el canal nativo consulta canDrawOverlays y
  /// el acceso de uso AHORA. Sin canal (banco de pruebas), la Liga
  /// respira (la vela es un asunto del aparato de verdad).
  Future<void> _releerEscudos() async {
    try {
      final mapa = await const MethodChannel('com.fuego.launcher/permissions')
          .invokeMapMethod<String, dynamic>('permisosEscudos');
      if (!mounted) return;
      final overlay = mapa?['overlay'] == true;
      final usage = mapa?['usage'] == true;
      Escudos.overlay = overlay;
      Escudos.usage = usage;
      await Escudos.releer();
      if (!mounted) return;
      setState(() => _velaEscudos = !Escudos.completos);
      // v17.2.0 · LA MEMORIA DEL VERIFICADO — el próximo arranque de
      // la Liga nace ya con la verdad de esta lectura (cero candado
      // fantasma para quien tiene los escudos puestos).
      _ultimoVerificado = Escudos.completos;
      // v16.2.0 [L1]: los escudos REALES deciden la participación en
      // la Liga remota — sin ellos no hay alta ni reporte (warm gate).
      try {
        LigaCache.vivo?.sync?.marcarParticipacion(overlay && usage);
        if (overlay && usage) {
          LigaCache.vivo?.sync?.boot(); // activación diferida del alta
        }
      } catch (_) {}
    } catch (e) {
      // v16 · r19 (§13.2): sin canal NO se desbloquea la Liga — el
      // agujero anterior dejaba competir sin escudos si la lectura
      // fallaba. Ante la duda: vela puesta (bloqueo funcional).
      // v16.2.2 · F4.2 (P1-5): setState tras await SIN mounted — el
      // catch es el camino MÁS probable (fallo de canal) y mataba el
      // State si la Liga se cerraba con el round-trip en vuelo.
      if (mounted) setState(() => _velaEscudos = true);
    }
  }

  /// v15.19.3 · §2.3 · ACTIVAR MIS ESCUDOS → la puerta de permisos
  /// de la casa (explica, abre los ajustes de verdad, re-comprueba);
  /// al volver, la vela se releé sola.
  void _abrirEscudos() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PermissionsGateScreen()))
        .then((_) => _releerEscudos());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_activa == this) _activa = null;
    // v14.25 · la puerta de salida se retira con nosotros.
    if (shell.ligaShellExitHook == _salirACasa) {
      shell.ligaShellExitHook = null;
    }
    // v14.25 · la Liga descansa (el estado VIVE en el cache para la
    // próxima entrada; su sondeo duerme hasta entonces).
    LigaCache.dormirse();
    // v14.56 · el oído del raster se retira con la Liga.
    PodiumFireOidoRaster.retirar();
    // La casa se reanuda: su lienzo y sus barras vuelven a ser las
    // del launcher (edgeToEdge transparente — la costura invisible).
    try {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ));
    } catch (_) {}
    // La casa se reanuda: la llama despierta y la .85 vuelve a 'home'.
    widget.onClosed?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = _liga;
    if (app != null) {
      // EL APP DEL ZIP, TAL CUAL: su MaterialApp, su lienzo canon
      // 371×829, su NativeShell con el dock LIGA·TRIBU·ESTILO y sus
      // swipes (hoy también la puerta de salida: swipe → en LIGA,
      // instalada por el hook). LigaScreen es sólo la mano que lo
      // sostiene — y lo sostiene CALIENTE (keepAlive: el estado
      // precalentado vive en LigaCache entre entradas).
      //
      // v14.63 · §1 LA PUERTA A CASA — PuertaHost monta el detector
      // de la salida MÁS ARRIBA de todo (la capa que gana su arena:
      // los swipes diagonales reales ya no los roba el scroll de la
      // vista), traslada el app bajo el dedo con su rendija de luz y
      // dispara A CASA a mitad de gesto. El _TabSwipe del shell
      // queda como respaldo (si la puerta está apagada por un modal,
      // la ley del shell sigue viva tal cual).
      final cuerpo = PuertaHost(
        app: app,
        onSalir: _salirACasa,
        child: FuegoApp(preMade: app, keepAlive: true),
      );
      // v15.19.3 · §2 · LA VELA SOBRE LA LIGA — la Liga se ve
      // detrás (translúcida, su llama respirando al fondo) pero la
      // vela absorbe TODA interacción: no se entra, no se participa,
      // no se aviva. Sólo sus dos puertas: activar los escudos o
      // volver a la casa.
      if (_velaEscudos) {
        return Stack(
          children: [
            cuerpo,
            EscudosVela(onActivar: _abrirEscudos, onSalir: _salirACasa),
          ],
        );
      }
      return cuerpo;
    }
    // v14.25 · EL VELO DEL ARRANQUE — sólo visible si el Director
    // entra ANTES de que el cache termine (arranque de la app):
    // la casa de la liga en negro, su nombre en el oro del canon.
    // v16.1.3 · §6.1: el placeholder del arranque TAMBIÉN respeta la
    // vela — antes había una ventana de boot con «LA LIGA» sin
    // bloqueo visible (brecha de la auditoría de Liga).
    final cuerpoBoot = const Scaffold(
      backgroundColor: Color(0xFF060606),
      body: Center(
        child: Text(
          'LA LIGA',
          style: TextStyle(
            fontFamily: liga.F.fontDisplay,
            fontSize: 32,
            letterSpacing: 3.2,
            color: liga.F.gold,
          ),
        ),
      ),
    );
    if (_velaEscudos) {
      return Stack(
        children: [
          cuerpoBoot,
          EscudosVela(onActivar: _abrirEscudos, onSalir: _salirACasa),
        ],
      );
    }
    return cuerpoBoot;
  }
}

/// v14.63 · LA FRANJA ESTÁ SUBSUMIDA — su contrato (salida
/// determinista desde el borde) vive hoy ENTERO en PuertaHost
/// (lib/ligareal/widgets/puerta_casa.dart): la capa que gana su
/// arena en TODA la vista, dispara a mitad de gesto y escucha el
/// estado en vivo. Esta clase se retira del árbol para que no
/// vivan dos leyes de salida; su banco pasó a
/// test/puerta_casa_v1463_test.dart.
