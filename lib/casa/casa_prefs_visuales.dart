// ════════════════════════════════════════════════════════════════════
// FUEGO v14.58 · CASA PREFS VISUALES — el caché de la verdad
// ────────────────────────────────────────────────────────────────────
// La causa raíz de «el pase flotante vuelve a la versión antigua»:
// la decisión (con/sin frase) vivía en un localStorage que el
// store de React re-escribía ENTERO (fuego_preview_state_r39) —
// resucitando valores caducos o borrando el campo. Desde v14.58
// LA VERDAD vive en el MOTOR (SharedPreferences) y viaja con la
// semilla del arranque (buildBoot) y con CADA push del engine
// (buildPush → telar → el store de React la absorbe y la lleva
// en SU persistencia): el localStorage ya no puede mentir.
//
// Este caché sincrono existe porque buildPush no puede esperar a
// SharedPreferences: se carga una vez al arrancar la casa y cada
// caso del puente lo refresca al persistir.
// ════════════════════════════════════════════════════════════════════
import 'package:shared_preferences/shared_preferences.dart';

class CasaPrefsVisuales {
  static bool _cargada = false;

  /// P1/P2 · la carta del pase flotante: 'con' (la nueva) o 'sin'.
  static String flotanteFrase = 'con';

  /// P14 · la presentación de las recompensas (r122).
  static String recompensaModo = 'clasica';

  /// P10 · el vuelo del desbloqueo: 'arriba' (la actual) o 'tour'
  /// (la del Tour Spotlight, desde abajo).
  static String desbloqueoVuelo = 'arriba';

  /// P5.4 · los gestos de ampliación de la foto: 'on' | 'off'.
  static String fotoZoom = 'on';

  /// P9 · la Forja ya se descubrió (primer bloque pagado): hasta
  /// entonces, NADA la adelanta (r123 vela sus menciones).
  static bool forjaVista = false;

  /// v14.59→14.62 · el trayecto de la NOTIFICACIÓN del fuego:
  /// 'sitio' (v14.62 · DESDE SU LUGAR: directo de su fila, sin
  /// llama — migra el legado 'arriba') o 'tour' (el Tour Spotlight
  /// desde abajo). Selector propio en VISUAL.
  static String notifVuelo = 'sitio';

  static Future<void> cargar() async {
    if (_cargada) return;
    _cargada = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      flotanteFrase =
          prefs.getString('fuego.flotante.frase') == 'sin' ? 'sin' : 'con';
      recompensaModo = prefs.getString('fuego.recompensa.modo') == 'cinematica'
          ? 'cinematica'
          : 'clasica';
      desbloqueoVuelo =
          prefs.getString('fuego.desbloqueo.vuelo') == 'tour' ? 'tour' : 'arriba';
      fotoZoom = prefs.getString('fuego.foto.zoom') == 'off' ? 'off' : 'on';
      forjaVista = prefs.getBool('fuego.forja.vista') ?? false;
      notifVuelo =
          prefs.getString('fuego.notif.vuelo') == 'tour' ? 'tour' : 'sitio';
    } catch (_) {}
  }

  /// El puente persistió un valor: el caché respira al instante
  /// (la persistencia real la hace el caso del puente).
  static void refrescar() {
    _cargada = true; // ya no re-leemos: la verdad la trae el puente
  }
}
