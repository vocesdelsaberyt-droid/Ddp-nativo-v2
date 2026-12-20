// ════════════════════════════════════════════════════════════════════
// FUEGO v9.0.0 «LA CASA LITERAL» · CASA BRIDGE
// ────────────────────────────────────────────────────────────────────
// El traductor de la voluntad: cada evento del web .85 se ejecuta con
// LA LÓGICA DE LA BASE — exactamente la misma que usaba la home
// Flutter (home_screen._openApp), byte a byte en reglas:
//
//   launch → monje/hachazo/pase-vivo/restringida/muro: la PUERTA.
//   camera/dial → las apps del sistema, como el dock de la base.
//   dnd → el silencio de verdad (Kotlin).
//   sync → la casa del usuario (muro, favoritas, frase, monje).
//   passBorn → EL PASE REAL: onPassUsed + grantPassAndOpen.
//   boot/resume → la verdad del motor, empujada a la casa.
// ════════════════════════════════════════════════════════════════════
import 'dart:async';
import 'dart:convert';

import 'package:device_apps/device_apps.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/espejo_service.dart';
import '../services/entitlement_service.dart';
import '../services/notario_service.dart';
import '../services/audio_fade_service.dart';
import '../services/crash_guard_service.dart';
import '../services/fire_forge.dart';
import '../services/fire_service.dart';
import '../services/navegante_service.dart';
import '../services/secure_settings_service.dart';
import 'casa_estado.dart';
import 'casa_prefs_visuales.dart';
import 'casa_server.dart';

import '../services/feature_flags.dart';

/// Canal de permisos del motor (MainActivity.PERMISSIONS_CHANNEL).
const _permsChannel = MethodChannel('com.fuego.launcher/permissions');

/// v16.1 · §4 · EL CANAL DE COMPARTIR — el botón principal de la
/// cinemática de Próximamente comparte por el INTENT NATIVO de Android
/// (ACTION_SEND + chooser del sistema, handler v4.9.0 «shareText»).
const _shareChannel = MethodChannel('com.fuego.launcher/share');

/// v14.39 · TEMPORAL — LA SIMULACIÓN DE LA NOTIFICACIÓN DEL FUEGO
/// vive AHORA como EL RITUAL (punto de sangre + cinemática + vuelo):
/// cero canales nativos, cero notificaciones de Android. Fácil de
/// quitar: el caso 'simularFuego' de abajo + el método
/// forzarAmanecerNotificacion de FireService + la ley _r106.

/// v14.57 · P4 · la casa viva refresca SU elección de presentación
/// cuando el Director la cambia en AJUSTES · VISUAL (este puente lo
/// dispara al persistir 'fuego.recompensa.modo').
void Function()? casaRefrescaRecompensa;

/// v14.58 · P10 · la casa viva re-lee el vuelo del desbloqueo
/// ('arriba' | 'tour') cuando el Director lo cambia en VISUAL.
void Function()? casaRefrescaDesbloqueo;

/// v14.59 · la casa viva re-lee el trayecto de la NOTIFICACIÓN del
/// fuego ('tour' | 'arriba') — SU selector propio, separado del
/// desbloqueo (orden 6: «no mezcles sus configuraciones»).
void Function()? casaRefrescaNotifVuelo;

/// v14.58 · P7.2 · el taller pide ver el vuelo del desbloqueo
/// AL INSTANTE (datos de demostración — el motor arma el teatro
/// y ESTE hook pare el vuelo en la casa, sin esperar al ciclo de
/// vida real del teléfono).
void Function(int horas)? casaSimVueloPasivo;

class CasaBridge {
  final FireService fire;
  final CasaEstado estado;
  final WebViewController controller;

  /// v13.1.0 «LA CASA NATIVA»: la casa web pide el CANON en pantalla
  /// propia (liga/tribu/estilo en su WebView NUESTRA, no en el iframe
  /// de la .85 — el crimen de rendimiento que mataba la fluidez).
  /// La instala CasaVivaScreen: ella tiene el Navigator.
  final void Function(String view)? onCanonRequest;
  /// v14.63 · la casa pide EL ESCUDO DE RED (pantalla nativa).
  final void Function()? onEscudoRequest;
  /// v14.29 · EL TOUR TERMINÓ — la .85 avisa y el onboarding sigue.
  final void Function()? onTourDone;

  /// v14.46 · LA NOTIFICACIÓN SIMULADA, ESCALÓN VISUAL — el motor
  /// ya congeló la cosecha y pidió la vuelta a casa; AHORA la
  /// pantalla toma el relevo: espera la home viva, mide zonas
  /// frescas (la gota nace EN la llama) y, si la gota no pudiera
  /// nacer, abre el ritual DIRECTO. La instala CasaVivaScreen.
  final Future<void> Function()? onAmanecerSimulado;

  /// v14.32 · EL PEAJE DEL CUARTO INTENTO: la casa pide la
  /// respiración del fuente cuando los pases se acabaron (la
  /// pantalla viva decide cuándo — el motor sólo obedece).
  final void Function(String label, String pkg)? onPeaje;

  /// v13.12.0 «EL CIELO LIMPIO»: la casa web cuenta qué pantalla
  /// vive — solo la home pide un cielo sin borde del sistema.
  final void Function(bool oculto)? onBordeChange;

  /// v13.13.0 «EL CIELO A TU GUSTO»: el Director elige en VISUAL si
  /// la barra de estado (hora, batería, wifi) vive en las demás
  /// pantallas o se oculta para siempre. La casa re-aplica el borde
  /// al instante — la pantalla se adapta.
  final void Function(String valor)? onBarraChange;

  /// label → pkg, para resolver las voluntades de la casa web.
  Map<String, String> appsByLabel = {};

  /// Deduplicación del pase (la web lo anuncia en launch y en sync).
  String _lastArmedPassKey = '';

  CasaBridge({
    required this.fire,
    required this.estado,
    required this.controller,
    this.onCanonRequest,
    this.onTourDone,
    this.onAmanecerSimulado,
    this.onBordeChange,
    this.onBarraChange,
    this.onPeaje,
    this.onEscudoRequest,
  });

  // ──────────────────────────────────────────────────────────────
  // LAS APPS: el contrato getApps() con iconos reales enmascarados.
  // ──────────────────────────────────────────────────────────────

  /// La lista que el telar sirve a FuegoNative.getApps(): los mismos
  /// apps del cajón de la base (catálogo: launch-intent, sin
  /// nosotros, orden es-ES) con el icono como data URL — el CSS del
  /// web .85 (dr-ico-real + mask) lo pinta monocromo, su canon.
  String appsJson() {
    final list = <Map<String, Object?>>[];
    for (final a in fire.installedApps) {
      final m = <String, Object?>{
        'pkg': a.packageName,
        'label': a.label,
      };
      final bytes = a.iconBytes;
      if (bytes != null && bytes.isNotEmpty) {
        try {
          m['icon'] = 'data:image/png;base64,${base64Encode(bytes)}';
        } catch (_) {}
      }
      list.add(m);
    }
    appsByLabel = {
      for (final a in fire.installedApps) a.label: a.packageName,
    };
    return jsonEncode(list);
  }

  // ──────────────────────────────────────────────────────────────
  // EL CORAZÓN: cada mensaje del telar, su verdad en el motor.
  // ──────────────────────────────────────────────────────────────

  Future<void> handleMessage(String raw) async {
    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (msg['t']) {
      case 'launch':
        // v17.8.0 · CASTS BLINDADOS (mandato §8 · auditoría adversarial
        // nº4): un `as Map<String, dynamic>?` sobre un payload que no
        // fuera mapa (lista, string — un _rNNN futuro que hable raro)
        // lanza TypeError y el `.catchError` del telar se tragaba EL
        // MENSAJE ENTERO en silencio (pase web muerto sin síntoma).
        // La comprobación `is` nunca lanza: se ignora el campo
        // inválido y el resto del mensaje sigue vivo.
        final passRaw = msg['pass'];
        await _launch(
          msg['pkg']?.toString() ?? '',
          passRaw is Map<String, dynamic> ? passRaw : null,
        );
        break;
      // ═══ v14.52 · LA HORA DEL MONJE (la ley r116 de la casa) ═══
      // El bloque terminó y la casa pregunta la VERDAD del pago
      // (tabla nueva + tope del día) ANTES de celebrar: el cierre
      // nunca promete un «+N» que no llega.
      case 'monkPago':
        final mins = int.tryParse(msg['mins']?.toString() ?? '') ?? 60;
        final r = await fire.monkConsultaPago(mins);
        await _decirMonkVerdad(r.minutes, r.reward, r.tablaCompleta,
            forja: r.forja);
        break;
      // El usuario pulsó VOLVER AL FUEGO tras completar su bloque:
      // el pago se RESERVA — el vuelo de la brasa sobre el número
      // lo cobra al aterrizar (la coreografía del +5 del bautismo).
      case 'monkDone':
        // v15.0.1 · §2 · EL B/N muere cuando el bloque termina: antes
        // reservaba el pago y dejaba monkModeActive vivo — la app
        // entera quedaba en grises tras completar el bloque (el bug
        // del Director). El motor suelta el silencio en el mismo
        // aliento en que la casa celebra.
        await fire.setMonkMode(false);
        final mins = int.tryParse(msg['mins']?.toString() ?? '') ?? 60;
        await fire.reservarMonkHora(mins);
        break;
      // La rendición de los 60 segundos: castigo canónico (fuego a
      // 1, racha a 0, LB congelado) — la casa web lo narra, el
      // motor lo ejecuta.
      case 'monkRendicion':
        await fire.setMonkMode(false);
        await fire.onMonkSurrender();
        break;
      // v17.6.0 · LA LEY DEL .monk (r116) — el voto MONTÓ o MURIÓ de
      // verdad: el blanco y negro del launcher vive SOLO mientras el
      // bloque corre. Idempotente con monkDone/monkRendicion (los tres
      // apagan; ninguno enciende lo que no debe).
      case 'monkVida':
        await fire.setMonkMode(msg['v'] == '1');
        break;
      // ═══ v14.52 · LAS PUERTAS DEL SISTEMA — INFO y DESINSTALAR ═══
      // El bundle manda la ETIQUETA (favoritas/chips) o el PAQUETE
      // (hoja del cajón): se resuelve a paquete y se llama al canal
      // de permisos, donde MainActivity abre los detalles de verdad
      // o el diálogo nativo de desinstalación (v14.52: el canal que
      // los botones ya llamaban — antes vivían en el canal errado y
      // morían en notImplemented).
      case 'appDetails':
        await _puertaSistema(
            msg['q']?.toString() ?? '', 'openAppDetails');
        break;
      case 'uninstall':
        await _puertaSistema(
            msg['q']?.toString() ?? '', 'uninstallApp');
        break;
      // v14.32 · EL PEAJE DEL CUARTO INTENTO: la home/casa pidió la
      // respiración del fuente (favorita enemiga con 0 pases).
      case 'peaje':
        await _peaje(msg['pkg']?.toString() ?? '',
            msg['label']?.toString() ?? '');
        break;
      case 'camera':
        await _camera();
        break;
      case 'dial':
        await _dial();
        break;
      // v13.8.0 «EL VUELO»: tocar el reloj de la home abre la app
      // de reloj del sistema (la que tenga el móvil).
      case 'clock':
        await _clock();
        break;
      // v13.12.0 «EL CIELO LIMPIO»: la pantalla viva de la casa dice
      // si el borde del sistema debe vivir (todo menos la home).
      case 'share':
        try {
          // v16.1.3 (H4-próximamente): la cinemática del oro manda SU
          // relato si lo trae; el texto fijo queda como respaldo.
          // v16.2.1 · F4.1 §5: SIN URL — el dominio de ejemplo que viajaba
          // aquí como enlace REAL a los contactos del
          // usuario (reconocido en el informe F4 como placeholder).
          // No existe enlace oficial de distribución: se comparte un
          // mensaje informativo SIN enlace. La arquitectura queda
          // lista: cuando exista URL oficial, se define aquí (una
          // sola constante) y el texto la incorpora.
          final textoWeb = msg['texto'];
          await _shareChannel.invokeMethod('shareText', {
            'texto': textoWeb is String && textoWeb.isNotEmpty
                ? textoWeb
                : 'Estoy usando Dopamine Detox Phone (FUEGO) para '
                    'cuidar mi atención — un launcher honesto, 100 % '
                    'local y sin anuncios. Búscala como '
                    'com.fuego.launcher en Android.',
          });
        } catch (_) { }
        break;
      case 'borde':
        onBordeChange?.call(msg['oculto'] == true);
        break;
      // v13.13 · LA BARRA A TU GUSTO: el interruptor de VISUAL viaja
      // aquí ('siempre' | 'oculta') — se persiste y la casa se adapta
      // al instante (la pantalla re-aplica su cielo).
      case 'barra':
        final valor = msg['valor'] == 'oculta' ? 'oculta' : 'siempre';
        onBarraChange?.call(valor);
        break;
      case 'dnd':
        await _dnd(msg['v']?.toString() ?? '0');
        break;
      // v14.47 · EL BLANCO Y NEGRO — 'off' | 'app' | 'global'.
      // 'app' viste la casa (CSS); 'global' enciende el DALTONIZER
      // del sistema (TODO el móvil en gris, incluso las apps que
      // abras — el permiso WRITE_SECURE_SETTINGS se concede una vez
      // por ordenador: la caja de AJUSTES trae el comando y su
      // botón de copiar). El modo se persiste y el arranque lo
      // re-empuja: la casa siempre sabe cómo vestirse.
      case 'bn':
        final modo = msg['m']?.toString() ?? 'off';
        await _blancoYNegro(modo);
        break;
      case 'openDnd':
        await _invoke('openDndAccess');
        break;
      // v14.56 · EL PULSO DEL SILENCIO — la ley del monje (r116)
      // pregunta por la verdad del DND: permiso + filtro REAL de
      // interrupción. La respuesta viaja al hook __fuegoDndEstado:
      // el indicador JAMÁS simula silencio que no hay.
      case 'dndPulso':
        await _dndPulso();
        break;
      // v14.56 · EL PASE FLOTANTE A TU GUSTO — con frase (la nueva)
      // o sin frase (la de las versiones anteriores): la elección
      // vive en el motor y la respetan la carta .85 y la nativa.
      case 'flotanteFrase':
        try {
          final v = msg['v']?.toString() == 'sin' ? 'sin' : 'con';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fuego.flotante.frase', v);
          // v14.58 · la verdad del caché viaja con el próximo push
          CasaPrefsVisuales.flotanteFrase = v;
          CasaPrefsVisuales.refrescar();
        } catch (_) {}
        break;
      // v14.57 · P4 · LA RECOMPENSA, A TU GUSTO — la presentación
      // del fuego ganado: 'clasica' (la brasa que vuela, la de
      // siempre) o 'cinematica' (la lista de motivos con su llama
      // viajando al contador, fila a fila). Se persiste y la casa
      // la respeta en cada montaje del ritual.
      case 'recompensaModo':
        try {
          final v = msg['v']?.toString() == 'cinematica'
              ? 'cinematica' : 'clasica';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fuego.recompensa.modo', v);
          CasaPrefsVisuales.recompensaModo = v;
          CasaPrefsVisuales.refrescar();
        } catch (_) {}
        // la casa viva (si vive) refresca su elección al instante
        try { casaRefrescaRecompensa?.call(); } catch (_) {}
        break;
      // ═══ v14.58 · P10 · EL VUELO DEL DESBLOQUEO, A TU GUSTO ═══
      // 'arriba' (la animación actual: el fuego desciende al
      // contador) o 'tour' (LA MISMA animación del Tour Spotlight,
      // desde abajo — el mismo widget, no una imitación). Aplica a
      // la recompensa por desbloquear el móvil, no a los pases.
      // ═══ v14.59→14.62 · LA NOTIFICACIÓN DEL FUEGO, A TU GUSTO ═══
      // Opción A = 'sitio' (v14.62 · DESDE SU LUGAR: directo de su
      // fila al contador, sin llama — el valor legado 'arriba'
      // migra aquí) · Opción B = 'tour' (el recorrido del Tour
      // Spotlight desde abajo, reutilizado). Aplica SOLO a la
      // notificación (El Amanecer): el desbloqueo y el volver
      // comparten SU selector; el monje vive su ritual propio.
      case 'notifVuelo':
        try {
          final v = msg['v']?.toString() == 'tour' ? 'tour' : 'sitio';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fuego.notif.vuelo', v);
          CasaPrefsVisuales.notifVuelo = v;
          CasaPrefsVisuales.refrescar();
        } catch (_) {}
        try { casaRefrescaNotifVuelo?.call(); } catch (_) {}
        break;
      case 'desbloqueoVuelo':
        try {
          final v = msg['v']?.toString() == 'tour' ? 'tour' : 'arriba';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fuego.desbloqueo.vuelo', v);
          CasaPrefsVisuales.desbloqueoVuelo = v;
          CasaPrefsVisuales.refrescar();
        } catch (_) {}
        try { casaRefrescaDesbloqueo?.call(); } catch (_) {}
        break;
      // ═══ v14.58 · P5.4 · LOS GESTOS DE AMPLIACIÓN DE LA FOTO ═══
      // 'on' | 'off' — la ley r121 la lee en cada gesto.
      case 'fotoZoomPref':
        try {
          final v = msg['v']?.toString() == 'off' ? 'off' : 'on';
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fuego.foto.zoom', v);
          CasaPrefsVisuales.fotoZoom = v;
          CasaPrefsVisuales.refrescar();
        } catch (_) {}
        break;
      // ═══ v14.58 · P8 · TEMPORAL · LA SIMULACIÓN DEL MONJE ═══
      // v17.6.0 · RETIRO EJECUTADO (v14.58 · P8 · TEMPORAL): los
      // casos monkPagoSim / monkDoneSim y su botón flotante de r116
      // mueren — la casa no enseña rastros de desarrollo. La verdad
      // del pago se pregunta con 'monkPago' y se cobra con 'monkDone'.
      case 'perm':
        await _perm(msg['kind']?.toString() ?? '');
        break;
      // v15.19.3 · §8 · EL COMPARTIR DE LOS 50 — la carta del oro
      // (TU MEDIDA → el objetivo de los 50) comparte la recomendación
      // por el mecanismo NATIVO de Android: ACTION_SEND con chooser
      // (WhatsApp, Telegram, correo…). Nunca pide contactos, nunca
      // envía solo — el usuario elige a quién.
      case 'shareText':
        await _compartirTexto(msg['texto']?.toString() ?? '');
        break;
      case 'openUrl':
        // v10.0.0 «EL NAVEGANTE»: la búsqueda del web .85 entrega su
        // URL — nace el Navegante con destino (y su puerta de dominios).
        // v14.25 «EL NAVEGANTE QUE NUNCA CALLA»: si el canal nativo
        // no responde (un reinicio del engine, una racha del proceso),
        // se reintenta UNA vez y, si sigue mudo, la URL se entrega al
        // sistema (url_launcher) — el Director JAMÁS se queda sin su
        // búsqueda: el Navegante o el navegador del móvil, pero
        // SIEMPRE algo abre.
        final url = msg['url']?.toString() ?? '';
        if (url.isNotEmpty) {
          var ok = false;
          try {
            ok = await NaveganteService.openNavegante(url: url);
          } catch (_) {
            ok = false;
          }
          if (!ok) {
            try {
              // aire para el reintento (el engine puede estar
              // despertando): 180 ms y otra vez.
              await Future<void>.delayed(const Duration(milliseconds: 180));
              ok = await NaveganteService.openNavegante(url: url);
            } catch (_) {
              ok = false;
            }
          }
          if (!ok) {
            try {
              await launchUrl(Uri.parse(url),
                  mode: LaunchMode.externalApplication);
            } catch (_) {}
          }
        }
        break;
      case 'sync':
        // v17.8.0 · mismos casts blindados que 'launch' (§8).
        final stRaw = msg['state'];
        final pbRaw = msg['passBorn'];
        await _sync(
          stRaw is Map<String, dynamic> ? stRaw : null,
          pbRaw is Map<String, dynamic> ? pbRaw : null,
        );
        break;
      case 'boot':
      case 'resume':
        await drenarColasNativas();
        await pushEstado();
        break;
      // ── v13.1.0 · EL TALLER DEL DIRECTOR (FUNCIONES) ──────────
      // La opción de desarrollador escribe el fuego EXACTO y el
      // MOTOR lo hace verdad: persiste, sube a la nube, notifica.
      // La respuesta es EN VIVO: el número del DOM se parchea al
      // instante; la semilla NO — el push del motor (1,2 s) verá
      // la diferencia y rehidratará la casa entera con la verdad
      // unificada (motor · nube · pantalla, un solo número).
      case 'devFire':
        final v = (msg['v'] as num?)?.toInt();
        if (v != null && v >= 0 && v <= 100) {
          fire.devSetIntensity(v);
          try {
            await controller.runJavaScript('''
(function(){try{
  var el = document.querySelector('[data-telar="num"] .n');
  if (el) { el.textContent = String($v); el.setAttribute('data-n', String($v)); }
}catch(e){}})();
''');
          } catch (_) {}
        }
        break;
      // ── v14.62 · §F EL FUEGO DE LA ESQUINA, A MANO (TALLER) ──
      // Los botones ±5 del taller: suben o bajan el contador para
      // probar las animaciones en CUALQUIER valor (el color del 100,
      // el rodillo de tres cifras, la fusión). TEATRO aislado (a los
      // 90 s la verdad vuelve, como todas las sims) y push YA: el
      // número de la casa respira el valor nuevo AL INSTANTE.
      case 'devFireTest':
        final dTest = (msg['v'] as num?)?.toInt() ?? 5;
        fire.devAjustarTest(dTest);
        await pushEstado();
        break;
      // ── v13.1.0 · EL CANON NATIVO ──────────────────────────
      // El stub del canon (servido por la casa) dice «QUIERO PANTALLA»:
      // la .85 queda en paz y LigaScreen abre el canon en su PROPIA
      // WebView nativa — fluido, sin el iframe comiendo la casa.
      case 'canon':
        final view = msg['view']?.toString() ?? 'liga';
        onCanonRequest?.call(view);
        break;
      // v14.33 · EL VOLVER CON PREMIO: la hoja de dosis de la casa
      // (o la carta flotante, vía su bandera) cuenta que el Director
      // VOLVIÓ AL FUEGO sin usar el pase — la conexión neuronal se
      // premia (+1, tope 3/día) y su vuelo nace con la casa.
      case 'volverFuego':
        await fire.onPassDeclined(
            msg['fuente']?.toString() ?? 'hoja');
        break;
      // v14.29 · EL TOUR QUE VUELVE: las 8 tarjetas del spotlight
      // terminaron en la casa .85 — el onboarding sigue su camino.
      case 'tourDone':
        onTourDone?.call();
        break;
      // ──────────────────────────────────────────────────────────
      // v14.38→14.39 · TEMPORAL · LA NOTIFICACIÓN DEL FUEGO
      // (SIMULACIÓN) — la fila de AJUSTES · FUNCIONES que pidió el
      // Director: «simular la notificación del fuego donde suma un
      // ejemplo de cómo sumaría cuántos fuegos ha ganado en el
      // día». v14.39: ES EL RITUAL COMPLETO — el punto rojo sangre
      // nace sobre la llama, la casa vuelve a su hogar para verlo
      // nacer, y al tocar la gota: cinemática épica + brasas que
      // vuelan al número + el rodillo clavando el total.
      // PARA QUITARLA: borrar este caso + forzarAmanecerNotificacion
      // + la fila r106.
      // ──────────────────────────────────────────────────────────
      case 'simularFuego':
        await _simularNotifFuego();
        break;
      // v14.48 · LA PUERTA DE ANDROID DEL BLANCO Y NEGRO — el botón
      // de la caja BN abre el ajuste de corrección de color del
      // sistema (la escala de grises de Android, a 3 toques y sin
      // permiso alguno).
      case 'bnAbrirAjuste':
        await SecureSettingsService.openColorCorrection();
        break;
      // v14.26 · EL DIAGNÓSTICO TEMPORAL — el telar cuenta cada
      // verdad del motor y su destino (parche en vivo / semilla /
      // serena). El anillo local (CrashGuard.diag) es la prueba
      // de que la casa YA NO SE REINICIA — y si volviera a hacerlo,
      // el porqué queda escrito con su hora.
      // v14.54 · EL ESPEJO DE VERDAD — el simulador del taller:
      // datos de PRUEBA sembrados por el telar (sessionStorage,
      // aislados de la verdad del motor) y la puerta del espejo.
      // v14.54 · EL AVISO REAL, AL INSTANTE — el taller ve la
      // notificación de EL ENCENDIDO tal cual llegará (texto,
      // cantidad, periodo) sin esperar a las 07:30.
      // v14.54 · LA SIMULACIÓN DE LA HORA — el taller ve el vuelo
      // completo (mismo código que el regreso real) con horas de
      // prueba: nada se persiste, la verdad vuelve a los 5 s.
      case 'simHoras':
        try {
          final n = int.tryParse(msg['n']?.toString() ?? '2') ?? 2;
          fire.simularPasivo(n);
        } catch (_) {}
        break;
      // v14.58 · P7.2 · EL FLUJO YA, NO MAÑANA — el botón +N del
      // taller reproduce el desbloqueo al INSTANTE: el motor arma
      // el teatro (nada se guarda) y el hook de la casa pare el
      // vuelo AHORA. Repetible, sin pasos extra, sin vencimientos
      // silenciosos (la denuncia: «al principio llegó a funcionar,
      // pero posteriormente dejó de aparecer»).
      case 'simHorasVuelo':
        try {
          final n = int.tryParse(msg['n']?.toString() ?? '2') ?? 2;
          fire.simularPasivo(n);
          try { casaSimVueloPasivo?.call(n); } catch (_) {}
        } catch (_) {}
        break;
      case 'simHorasCancelar':
        try {
          fire.desarmarSimPasivo();
        } catch (_) {}
        break;
      // v14.58 · P7.1 · LA SECUENCIA COMPLETA — antes SÓLO la
      // notificación nativa (sin punto rojo, sin ritual, sin
      // contador: el fallo denunciado). HOY: (1) la notificación
      // real de Android tal cual llegará a las 07:30, y (2) el
      // ritual in-app completo (punto rojo → cosecha del día de
      // ejemplo → animación → contador) con AISLAMIENTO de datos:
      // el cobro es TEATRO (a los 90 s la verdad vuelve; nada se
      // persiste — como la sim de horas desde v14.56).
      case 'simAvisoFuego':
        try {
          await NotarioService.simularAvisoFuego();
        } catch (_) {}
        await _simularNotifFuego(sim: true);
        break;
      case 'simEspejo':
        await _simularEspejo();
        break;
      // v14.54 · EL VELO HONESTO — la puerta del permiso de uso
      // (sin él, el espejo no finge: lo dice y ofrece el acceso).
      // v14.63 · §4 EL ESCUDO DE RED — la puerta nativa del filtro de
      // dominios (todos los navegadores). La casa la abre con
      // {t:'escudo'}: Ajustes → El Escudo de Red.
      case 'escudo':
        // v17.7 · LA EXCLUSIÓN REAL DE VPN: el interruptor de la casa
        // manda — sin VPN en el build, la puerta no se abre (ni se
        // simula: simplemente no hay nada que enseñar).
        if (FeatureFlags.enableVpnFeature) {
          onEscudoRequest?.call();
        }
        break;
      case 'abrirPermisosUso':
        try {
          await NotarioService.openSettings();
        } catch (_) {}
        break;
      case 'diag':
        await CrashGuard.diag(
          'web:${msg['k']?.toString() ?? '?'}',
          msg['v']?.toString(),
        );
        break;
    }
  }

  /// v14.54 · SIMULAR EL ESPEJO — la película con datos de
  /// prueba: el telar siembra una semana plausible (aislada en
  /// sessionStorage, JAMÁS persistente) y abre la puerta. Al
  /// salir, la verdad del motor se restaura sola (r118).
  Future<void> _simularEspejo() async {
    try {
      final datos = EspejoService.datoSimulado();
      final mirror = {
        'paseMin': datos['paseMin'],
        'normalMin': datos['normalMin'],
        'monkMin': datos['monkMin'],
        'nightsKept': datos['nightsKept'],
      };
      final js = 'window.__fuegoEspejoSim && '
          'window.__fuegoEspejoSim(${jsonEncode(mirror)});';
      await controller.runJavaScript(js);
    } catch (_) {}
  }

  // ── v10.0.0 · LA CONTABILIDAD QUE LA CASA HEREDÓ ────────────
  // La home nativa de la base drenaba las colas del motor (concesión
  // tranquila de la carta, pagos del gate, resistencias del muro) —
  // pero la home murió en la v9 y NADIE bookaba. La casa hereda el
  // deber: cada arranque y cada reencuentro, la verdad se cobra.

  /// v14.39 · TEMPORAL · La notificación del fuego, simulada: EL
  /// RITUAL COMPLETO — no un aviso de Android con texto, sino la
  /// experiencia de verdad: el PUNTO ROJO SANGRE nace sobre la
  /// llama de la casa (la cosecha de un día de ejemplo, congelada),
  /// la casa vuelve a su hogar para que se vea nacer… y al tocar la
  /// gota, LA CINEMÁTICA: las frases épicas frase a frase, los
  /// números volando como brasas al fuego de la esquina y el rodillo
  /// de la máquina de premios clavando el total. «Así sumaría tu
  /// fuego en el día» — visto, no leído.
  Future<void> _simularNotifFuego({bool sim = false}) async {
    try {
      // 1 · LA COSECHA DE UN DÍA DE EJEMPLO — congelada, con el
      //     punto de sangre encendido sobre la llama de la casa.
      //     v14.58 · sim=true: el cobro será TEATRO aislado (nada
      //     se persiste — ver landAmanecer del motor).
      fire.forzarAmanecerNotificacion(sim: sim);
      // 2 · LA CASA VUELVE A SU HOGAR — que el Director VEA nacer
      //     la gota roja sobre su fuego (está en AJUSTES al pulsar).
      //     v14.43 · POR DOBLE PUERTA: primero el deep-link del telar
      //     (__FuegoNav('home')), y si el mapa no lo conoce, el botón
      //     del panel (__fuegoGoHome). Y un tercer aire: si tras la
      //     vuelta la home no vive, se reintenta una vez más — la
      //     gota JAMÁS se queda sin testigo.
      try {
        await controller.runJavaScript(
            "try{if(window.__fuegoCanBack&&window.__fuegoCanBack()!=='home'){"
            "var __f1=(window.__FuegoNav?window.__FuegoNav('home'):null);"
            "if(__f1!=='ok'){window.__fuegoGoHome&&window.__fuegoGoHome()}"
            "}}catch(e){}");
      } catch (_) {}
      // 3 · v14.46 · EL ESCALÓN VISUAL, BLINDADO — la pantalla
      //     espera la home VIVA, mide zonas frescas (la gota nace
      //     EN la llama de verdad) y, si la gota no pudiera nacer,
      //     abre el ritual DIRECTO: el botón NUNCA más sale mudo.
      await onAmanecerSimulado?.call();
      await CrashGuard.diag('sim', 'notificación del fuego: ritual armado');
    } catch (_) {}
  }
  Future<void> drenarColasNativas() async {
    // 1) LA COLA DE LA CARTA (v6.9.13 — el camino vivo).
    try {
      final grants = await const MethodChannel('com.fuego.launcher/peaje_alarm')
          .invokeMethod<List<dynamic>>('consumeCardPassGrant');
      if (grants != null && grants.isNotEmpty) {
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
      }
    } catch (_) {}
    // 1b) v14.41 · LA COLA DEL VOLVER DE LA CARTA — cada toque de
    // VOLVER en la carta flotante (web o nativa) vive aquí desde que
    // la carta lo encoló (vía nativa, atómica). La casa despierta,
    // drena y la RULETA DEL ALMA nace con su vuelo: la conexión
    // neuronal se cobra SIEMPRE, sin depender de wraps del bundle.
    try {
      // v15.9 · LA RECONCILIACIÓN DE ARRANQUE — tras drenar las colas,
      // el bolsillo nativo SIEMPRE recibe la verdad canónica de Dart
      // (arranque en frío tras una concesión de la carta con la casa
      // muerta: el contador nativo quedaba huérfano hasta el próximo
      // cambio de estado — la causa raíz de «el cajón y la carta no
      // decían lo mismo»).
      try {
        AudioFadeService.setPassesAvailable(fire.passesRemaining);
      } catch (_) {}
      final volvers = await const MethodChannel('com.fuego.launcher/peaje_alarm')
          .invokeMethod<List<dynamic>>('drainVolverFuegos');
      if (volvers != null && volvers.isNotEmpty) {
        for (final raw in volvers) {
          await fire.onPassDeclined('carta');
        }
      }
    } catch (_) {}
    // 2) LOS PAGOS DEL GATE DEL NAVEGANTE (d0 → onPassUsed).
    try {
      final minutos = await NaveganteService.consumeNavegantePays();
      if (minutos.isNotEmpty) {
        for (final m in minutos) {
          await fire.onPassUsed(m, appPackage: null);
        }
      }
    } catch (_) {}
    // 3) LA RESISTENCIA DEL MURO (+4 canónico — la ley antifarmeo).
    try {
      final res = await const MethodChannel('com.fuego.launcher/peaje_alarm')
          .invokeMethod<Map<dynamic, dynamic>>('consumeWallResisted');
      if (res != null) {
        final resisted = res['resisted'] == true;
        final pkg = (res['package'] ?? '').toString();
        await fire.onWallResisted(paysFire: resisted, appPackage: pkg);
      }
    } catch (_) {}

    // 4) v14.64 · EL PROGRAMA DE SANGRE — las decisiones del peaje que
    // el overlay nativo tomó sin la casa delante (el SALVADO por salir
    // a tiempo no pasa por PeajeScreen: el usuario se fue por su pie
    // y la victoria cobra al volver a casa).
    try {
      final decisiones = await const MethodChannel(
              'com.fuego.launcher/peaje_alarm')
          .invokeMethod<List<dynamic>>('consumePeajeExit');
      if (decisiones != null && decisiones.isNotEmpty) {
        for (final raw in decisiones) {
          final parts = (raw as String).split(';');
          if (parts.length < 2) continue;
          final exitType = parts[0];
          final pkg = parts[1];
          if (pkg.isEmpty) continue;
          // El PERDIDO también pasó por la expulsión clásica (su
          // PeajeScreen pudo drenarlo ya): el drain atómico nativo
          // garantiza UN solo cobro — quien drena primero, cobra.
          await fire.onAxePeaje(pkg, exitType: exitType);
        }
      }
    } catch (_) {}
  }

  // ── LA PUERTA (home_screen._openApp de la base, sin su UI) ──

  /// v14.26 · LA APP QUE NO ABRE SE DICE — la casa entera habla su
  /// lengua: un velo breve con el nombre de la app, sin bloquear,
  /// sin asustar. Y el diagnóstico queda escrito (anillo local).
  Future<void> _decirNoAbre(String pkg, String motivo) async {
    var label = pkg;
    try {
      for (final a in fire.installedApps) {
        if (a.packageName == pkg && a.label.isNotEmpty) {
          label = a.label;
          break;
        }
      }
    } catch (_) {}
    unawaited(CrashGuard.diag('no-abre', '$pkg · $motivo'));
    try {
      await controller.runJavaScript(
          'window.__fuegoNoAbre && window.__fuegoNoAbre('
          '${jsonEncode(label)}, ${jsonEncode(motivo)})');
    } catch (_) {}
  }

  /// v14.52 · LAS PUERTAS DEL SISTEMA — la etiqueta o el paquete de
  /// la casa web, resueltos a PAQUETE de verdad, y la llamada al
  /// canal de permisos (donde MainActivity v14.52 abre los detalles
  /// o el diálogo nativo de desinstalación, AL FRENTE de la casa).
  Future<void> _puertaSistema(String q, String metodo) async {
    var pkg = q.trim();
    if (pkg.isEmpty) return;
    final porEtiqueta = appsByLabel[q];
    if (porEtiqueta != null && porEtiqueta.isNotEmpty) {
      pkg = porEtiqueta;
    } else if (!pkg.contains('.')) {
      // una etiqueta sin catálogo detrás (getApps aún no servido):
      // sin paquete no hay puerta que abrir.
      return;
    }
    try {
      await _permsChannel.invokeMethod(metodo, {'package': pkg});
    } catch (_) {
      // el diálogo puede negarse (app ya desinstalada): silencio.
    }
  }

  Future<void> _launch(String pkg, Map<String, dynamic>? pass) async {
    if (pkg.isEmpty) return;
    // Monje: bloqueo total (la ley del producto: el silencio ES la
    // fricción — aquí no hay nada que decir).
    if (fire.monkModeActive) return;
    // v14.65 · §8 · SIN TOQUES MUERTOS (orden del Director: «hay
    // aplicaciones que les doy y no abren»): el hachazo de hoy y el
    // muro ya no callan — la casa lo DICE con su velo breve. (El
    // monje sigue mudo por diseño: su silencio ES la fricción.)
    if (fire.isAppBlockedToday(pkg)) {
      await _decirNoAbre(pkg, 'hachazo');
      return;
    }
    if (fire.isBlacklisted(pkg)) {
      await _decirNoAbre(pkg, 'muro');
      return;
    }

    // v14.26 · LA PUERTA QUE NO MIENTE: «no está instalada» puede
    // ser un catálogo AÑEJO (app recién instalada que aún no conoce)
    // — se refresca EN FRÍO y se reintenta UNA vez antes de darla
    // por muerta. Si de verdad no está: la casa lo DICE (el viejo
    // silencio era un misterio hostil — orden de la auditoría).
    if (!fire.isPackageInstalled(pkg)) {
      try {
        await fire.loadInstalledApps();
      } catch (_) {}
      if (!fire.isPackageInstalled(pkg)) {
        await _decirNoAbre(pkg, 'no-instalada');
        return;
      }
    }

    final restricted = fire.isRestricted(pkg);

    // v16.1.2 · DOPPELPASS: la verdad del pase = Dart ∪ nativo (la
    // carta pudo conceder con el proceso Dart despertando). Sin esto,
    // la casa ofrecía peaje/pase con el pase ya vivo.
    final paseVivo =
        fire.isPassActive || await AudioFadeService.isPassActiveNative();

    // Pase universal vivo: la app restringida entra directo.
    if (paseVivo && restricted) {
      // v13.1.0: LA CARTA AL MILISEGUNDO — el lanzamiento nace de la
      // casa: el Muro lo sabe ANTES de que la app enemiga abra su
      // ventana (la .10 dependía de accesibilidad para esto; ahora
      // el propio launcher es el vigía instantáneo).
      _avisarEnemigo(pkg);
      AudioFadeService.setPeajeMode(true);
      try {
        await AudioFadeService.grantPassAndOpen(pkg);
      } finally {
        AudioFadeService.setPeajeMode(false);
      }
      return;
    }

    // App normal: directo, como la base.
    if (!restricted) {
      // v14.26 · SIN SILENCIOS (auditoría): openApp puede callar (sin
      // intent de lanzamiento, activity deshabilitada, app congelada)
      // o tropezar (PackageManager). Se reintenta con aire y, si sigue
      // muda, la casa lo DICE y el diagnóstico queda escrito — jamás
      // un toque muerto sin explicación.
      var ok = false;
      try {
        ok = await DeviceApps.openApp(pkg);
      } catch (e) {
        unawaited(CrashGuard.report(e, StackTrace.current, zone: 'cajon'));
        ok = false;
      }
      if (!ok) {
        await Future<void>.delayed(const Duration(milliseconds: 140));
        try {
          ok = await DeviceApps.openApp(pkg);
        } catch (_) {
          ok = false;
        }
      }
      if (!ok) {
        // ¿La desinstalaron mientras tanto? El catálogo decide la lengua.
        try {
          await fire.loadInstalledApps();
        } catch (_) {}
        if (!fire.isPackageInstalled(pkg)) {
          await _decirNoAbre(pkg, 'no-instalada');
        } else {
          await _decirNoAbre(pkg, 'no-arranca');
          unawaited(CrashGuard.report(
              StateError('openApp sin respuesta: $pkg'),
              StackTrace.current,
              zone: 'cajon'));
        }
      }
      return;
    }

    // Restringida: la casa web ya corrió SU hoja de dosis (el flujo
    // .85). Si trajo el pase recién nacido, el motor lo arma REAL.
    if (pass != null && pass['pkg'] == pkg) {
      final mins = (pass['mins'] as num?)?.toInt() ?? 0;
      if (mins > 0) {
        // v17.8.0 · LA CARRERA CERRADA (mandato §2 · auditoría nativa
        // R2): ANTES el aviso al Muro (que puede levantar la CARTA
        // sobre la casa si el pase aún no estaba armado) corría
        // ANTES de armar el pase — con el sync de 450 ms perdido o
        // reordenado, la carta nacía sobre la hoja y su resolución
        // «silence» a los 15 s EXPULSABA una app con pase válido.
        // HOY el pase SE ARMA PRIMERO (abre la app con la entrega
        // cubierta) y el aviso llega DESPUÉS con el pase ya vivo:
        // guardEnemy lo permite, la carta jamás nace por esta puerta.
        await _armarPase(pkg: pkg, minutes: mins, at: pass['at']);
        _avisarEnemigo(pkg);
        return;
      }
    }
    // v14.32 · EL PEAJE DEL CUARTO INTENTO (el fuente, resucitado):
    // restringida, sin pase vivo y SIN pases disponibles — antes un
    // callejón mudo (la casa no abría y no decía nada); hoy la misma
    // respiración del fuente (45 s · háptica por fase · −10 fuego) y
    // su minuto con atardecer a T-30 s. El cajón y las favoritas
    // vuelven a tener salida honrosa — y la racha, su fricción.
    if (!fire.canUsePass) {
      final label = _labelDe(pkg);
      onPeaje?.call(label, pkg);
      return;
    }
    // v14.65 · §8 · EL CALLEJÓN MUERTO, CURADO: la web no abrió su
    // hoja de dosis porque su lista social no conocía a esta app (los
    // juegos del GameDetector y las familias del DistractorDetector
    // viven SOLO en el motor). El toque ya no muere en silencio: la
    // casa lo DICE, empuja la verdad (tollApps) y el siguiente toque
    // abre la hoja como debe ser.
    await _decirNoAbre(pkg, 'necesita-pase');
    await pushEstado();
  }

  /// v14.32 · la etiqueta honesta para el peaje (el nombre real de
  /// la app, no su paquete — la respiración del fuente hablaba con
  /// nombre de pila).
  String _labelDe(String pkg) {
    try {
      for (final a in fire.installedApps) {
        if (a.packageName == pkg) return a.label;
      }
    } catch (_) {}
    return pkg;
  }

  /// v14.32 · LA PUERTA DEL PEAJE (favoritas de la casa con 0 pases):
  /// mismos guardas que _launch (monje, hachazo de hoy, muro) — la
  /// respiración sólo respira por quien de verdad puede abrirla.
  Future<void> _peaje(String pkg, String label) async {
    if (pkg.isEmpty) return;
    if (fire.monkModeActive) return;
    // v14.65 · §8 · mismos guardas que _launch, mismas palabras.
    if (fire.isAppBlockedToday(pkg)) {
      await _decirNoAbre(pkg, 'hachazo');
      return;
    }
    if (fire.isBlacklisted(pkg)) {
      await _decirNoAbre(pkg, 'muro');
      return;
    }
    // v17.7.2 · LA UNIÓN DOPPELPASS COMPLETA (auditoría economía #13):
    // _launch y _abrirPeaje miran «Dart ∪ nativo» — esta puerta miraba
    // SOLO Dart: con un pase concedido por la CARTA FLOTANTE (nativo),
    // la casa abría el peaje (−10) por una app que entraba libre.
    if (fire.isPassActive) return;
    if (await AudioFadeService.isPassActiveNative()) return;
    // v17.7.2 · LA TREGUA TAMBIÉN EN ESTA PUERTA (auditoría economía
    // #12): con la tregua viva, la app enemiga abre directo (sin
    // pase, sin fuego) — antes este camino retornaba en silencio:
    // toque muerto. v17.7.2-b (revisión adversarial #2): NO se
    // delega en _launch (esa puerta no tiene rama de tregua y
    // moriría en «necesita-pase») — el banco se otorga AQUÍ, la
    // misma ley del cajón y de las favoritas: el pase dura lo que
    // queda de banco (mín. 1 min, máx. el tope de 1 h).
    if (fire.treguaActiva) {
      final bancoMin =
          (fire.treguaMsDisponible / 60000).ceil().clamp(1, 60);
      await AudioFadeService.grantPassAndOpen(pkg, bancoMin);
      return;
    }
    if (fire.canUsePass) return; // aún le quedan pases: la hoja manda
    onPeaje?.call(label.isEmpty ? _labelDe(pkg) : label, pkg);
  }

  Future<void> _armarPase({
    required String pkg,
    required int minutes,
    dynamic at,
  }) async {
    final key = '$pkg@$at';
    if (key == _lastArmedPassKey) return; // idempotente: launch+sync
    _lastArmedPassKey = key;
    await estado.armarPase(pkg: pkg, minutes: minutes);
    // v17.8.0 · LA CASA VUELVE A SU HOGAR (mandato §2): la hoja de
    // dosis del bundle queda con su recibo (inset:0, sin botones)
    // cubriendo el launcher si nadie llama nav('home') — el bundle
    // sólo sale cuando la app NO abre. La ley r129 la cierra a los
    // 2,4 s; ESTA red de Dart la cierra a los 4 s si la ley no
    // corriera (WebView congelado, ley 404, DOM cambiado): pase
    // concedido = la casa en Home, SIEMPRE.
    _volverCasaTrasPase();
  }

  /// v17.8.0 · LA RED DE LA SALIDA — si la casa sigue mostrando la
  /// hoja de dosis con su recibo (la vista que bloquea el launcher),
  /// se devuelve a Home por el camino del telar. Idempotente e
  /// inofensiva si la casa ya está en Home.
  Future<void> _volverCasaTrasPase() async {
    await Future<void>.delayed(const Duration(milliseconds: 4000));
    await verificarHojaViva();
  }

  /// v17.8.0 · ¿La hoja de dosis sigue viva con su recibo? Se sale
  /// YA (público: la casa lo llama al RESUMIR el proceso — el
  /// launcher vuelve de una app enemiga y su home debe ser usable,
  /// nunca una pantalla de recibo que traga los toques).
  Future<void> verificarHojaViva() async {
    try {
      final c = controller;
      const js = "try{var rs=document.querySelectorAll('.pa-entrega');"
          "for(var i=0;i<rs.length;i++){var en=false;"
          "try{en=!!rs[i].closest('.flotante-bg')}catch(e0){}"
          "if(!en){"
          "var b=document.querySelector('.passes .pa-cancel')||"
          "document.querySelector('.passes .passes-cancel');"
          "if(b){b.click()}else{"
          "var f=window.__FuegoNav?window.__FuegoNav('home'):null;"
          "if(f!=='ok'&&window.__fuegoGoHome)window.__fuegoGoHome()}"
          "break;}}catch(e){}";
      await c.runJavaScript(js);
    } catch (_) {}
  }

  // ── v13.1.0 · EL VIGÍA DE LA CASA ─────────────────────────────
  // El launcher SABE qué app enemiga va a abrir (el canal de arriba).
  // Se lo dice al Muro nativo en el acto: la carta flotante nace al
  // milisegundo, como en la .10 — sin accesibilidad, sin esperar
  // al sondeo. Fire-and-forget: si el canal no contesta, el Faro de
  // 1 s sigue siendo la red de seguridad.
  Future<void> _avisarEnemigo(String pkg) async {
    try {
      await _permsChannel.invokeMethod('enemyLaunching', {'pkg': pkg});
    } catch (_) {}
  }

  // ── EL DOCK: cámara y teléfono, como la base ──

  static const _cameraPackages = [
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

  /// v15.19.3 · §8 · compartir nativo (ACTION_SEND + chooser) — el
  /// mismo arte del Navegante (BrasasNative.share), ahora para la
  /// casa. Sin canal (banco de pruebas): la casa no muere por un
  /// share — la carta ya tiene su respaldo de portapapeles.
  Future<void> _compartirTexto(String texto) async {
    if (texto.isEmpty) return;
    try {
      await const MethodChannel('com.fuego.launcher/share')
          .invokeMethod<bool>('shareText', {'texto': texto});
    } catch (_) {}
  }

  Future<void> _camera() async {
    for (final pkg in _cameraPackages) {
      try {
        final opened = await DeviceApps.openApp(pkg);
        if (opened) return;
      } catch (_) {}
    }
  }

  Future<void> _dial() async {
    try {
      await launchUrl(Uri.parse('tel:'));
    } catch (_) {}
  }

  /// v13.8.0 · EL RELOJ DE VERDAD — el paquete del sistema (o el
  /// que el fabricante quiera), resuelto con el catálogo vivo.
  Future<void> _clock() async {
    const known = [
      'com.sec.android.app.clockpackage',
      'com.google.android.deskclock',
      'com.android.deskclock',
      'com.android.clock',
      'com.huawei.clock',
      'com.miui.clock',
    ];
    for (final pkg in known) {
      try {
        if (await DeviceApps.openApp(pkg)) return;
      } catch (_) {}
    }
    // Plan B: cualquier app cuyo nombre hable de relojes.
    try {
      final rel = fire.installedApps
          .where((a) =>
              a.label.toLowerCase().contains('reloj') ||
              a.label.toLowerCase().contains('clock'))
          .toList();
      if (rel.isNotEmpty) {
        rel.sort((a, b) => a.label.length.compareTo(b.label.length));
        try {
          await DeviceApps.openApp(rel.first.packageName);
        } catch (_) {}
      }
    } catch (_) {}
  }

  // ── EL SILENCIO: DND de verdad (Kotlin) ──

  Future<void> _dnd(String v) async {
    await _invoke('dnd', args: {'v': v});
  }

  Future<void> _perm(String kind) async {
    if (kind == 'overlay') {
      await _invoke('requestOverlayPermission');
    } else if (kind == 'usage') {
      await _invoke('openUsageAccessSettings');
    }
  }

  /// v14.56 · EL PULSO DEL SILENCIO — permiso + filtro real al
  /// hook __fuegoDndEstado de la casa (el indicador honesto del
  /// monje). Filtros: 1=ALL 2=PRIORITY 3=NONE 4=ALARMS.
  Future<void> _dndPulso() async {
    try {
      final r = await _permsChannel
          .invokeMethod<Map>('dndFilter')
          .timeout(const Duration(seconds: 2));
      final a = (r?['access'] == true) ? '1' : '0';
      final f = (r?['filter'] as num?)?.toInt() ?? 0;
      await controller.runJavaScript(
          "try{window.__fuegoDndEstado && "
          "window.__fuegoDndEstado({a:'$a',f:$f});}catch(e){}");
    } catch (_) {}
  }

  /// v14.52 · LA VERDAD DEL MONJE — el cierre de la casa web
  /// (ley r116) pregunta cuánto paga el bloque: se responde con el
  /// hook __fuegoMonkVerdad (paga real + tabla + tope).
  /// v14.57 · P9B · LA FORJA VIAJA CON LA VERDAD — si el martillo
  /// golpeó en este cierre, su resultado (común/raro/pluma) llega
  /// para que la pantalla lo narre: mínimo garantizado + variable.
  Future<void> _decirMonkVerdad(int mins, int paga, int tabla,
      {ForgeResult? forja}) async {
    final c = controller;
    var forjaJs = 'null';
    if (forja != null) {
      final prize = forja.prize.name; // comun | raro | pluma
      forjaJs = '{prize: "$prize", gain: ${forja.fireGain}, '
          'cosmetic: "${forja.cosmeticId}", '
          'downgraded: ${forja.featherDowngraded}}';
    }
    final js = 'window.__fuegoMonkVerdad && window.__fuegoMonkVerdad('
        '{mins: $mins, paga: $paga, tabla: $tabla, '
        'tope: ${paga < tabla ? 'true' : 'false'}, '
        'forja: $forjaJs});';
    try {
      await c.runJavaScript(js);
    } catch (_) {}
  }

  Future<void> _invoke(String method, {Map<String, Object?>? args}) async {
    try {
      await _permsChannel.invokeMethod(method, args);
    } catch (_) {}
    await pushEstado();
  }

  /// v14.47 · EL BLANCO Y NEGRO — aplica el modo, lo persiste y
  /// devuelve la verdad (qué modo vive de verdad, y si el global
  /// necesitó el permiso que no está).
  Future<void> _blancoYNegro(String modo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fuego.bn.modo', modo);
    var viveGlobal = false;
    if (modo == 'global') {
      viveGlobal = await SecureSettingsService.enableGrayscale();
      // sin permiso, la casa viste gris igualmente (lo que se puede
      // hacer HOY se hace) — y la caja enseña el permiso único.
    } else {
      // apagar el daltonizer si estaba vivo (off y app lo liberan)
      try { await SecureSettingsService.disableGrayscale(); } catch (_) {}
    }
    await prefs.setBool('fuego.bn.globalVivo', viveGlobal);
    await _decirCasa(
        '__fuegoBn', [modo == 'off' ? 'off' : modo, viveGlobal ? '1' : '0']);
  }

  /// Habla a la casa (mejor esfuerzo, sin ruido).
  Future<void> _decirCasa(String fn, List<Object?> args) async {
    try {
      final a = args.map((x) => x is String ? "'$x'" : '$x').join(',');
      await controller.runJavaScript(
          "try{window.$fn && window.$fn($a);}catch(e){}");
    } catch (_) {}
  }

  /// v14.47 · LA SINCRONÍA DEL BLANCO Y NEGRO — al arrancar la casa
  /// (o al re-nacer), el modo persistido se re-empuja: la casa
  /// siempre sabe cómo vestirse (y si el global vive de verdad).
  Future<void> sincronizarBn() async {
    String modo = 'off';
    bool globalVivo = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      modo = prefs.getString('fuego.bn.modo') ?? 'off';
      globalVivo = prefs.getBool('fuego.bn.globalVivo') ?? false;
    } catch (_) {}
    await _decirCasa(
        '__fuegoBn', [modo == 'off' ? 'off' : modo, globalVivo ? '1' : '0']);
  }

  // ── LA CASA: la voluntad del usuario, al motor ──

  Future<void> _sync(Map<String, dynamic>? st, Map<String, dynamic>? passBorn) async {
    if (st != null) {
      try {
        await estado.applyWebState(st, appsByLabel);
      } catch (_) {}
    }
    if (passBorn != null) {
      final pkg = passBorn['pkg']?.toString() ?? '';
      final mins = (passBorn['mins'] as num?)?.toInt() ?? 0;
      if (pkg.isNotEmpty && mins > 0) {
        await _armarPase(pkg: pkg, minutes: mins, at: passBorn['at']);
      }
    }
  }

  // ── LA VERDAD: motor → web ──

  /// Las dos llaves, ahora mismo.
  Future<Map<String, String>> permsSnapshot() async {
    try {
      final overlay = await _permsChannel.invokeMethod<bool>('hasOverlayPermission');
      final usage = await _permsChannel.invokeMethod<bool>('hasUsageAccess');
      return {
        'overlay': overlay == true ? '1' : '0',
        'usage': usage == true ? '1' : '0',
      };
    } catch (_) {
      return {'overlay': '0', 'usage': '0'};
    }
  }

  /// El silencio, ahora mismo.
  Future<String> dndSnapshot() async {
    try {
      final v = await _permsChannel.invokeMethod<bool>('dndAccess');
      return v == true ? '1' : '0';
    } catch (_) {
      return '0';
    }
  }

  /// v14.54 · ABRIR EL ESPEJO — la casa camina a la película del
  /// foco (deep-link del telar; el dato ya viajó en el push).
  Future<void> abrirEspejo() async {
    try {
      await controller.runJavaScript(
          "try{window.__FuegoNav && window.__FuegoNav('espejo');}catch(e){}");
    } catch (_) {}
  }

  Future<void> pushEstado() async {
    final push = estado.buildPush();
    // v14.49 · LA SEMILLA DE LA CARTA — el fuego de verdad viaja al
    // servidor de la casa: la página /flotante (su WebView propio,
    // localStorage vacío) lo planta en su estado y LA LÍNEA FUEGO
    // de la carta muestra EL NÚMERO REAL (jamás el guion «—»).
    try {
      final ui = push['ui'] as Map<String, Object?>?;
      if (ui != null) {
        CasaServer.fuegoSemilla = {
          'intensity': ui['intensity'],
          'premium': fire.isPremium,
          // v15.0.0 · LA CAPA PRÓXIMAMENTE — la llave que viaja a la
          // carta .85 (r103 la lee): mientras el umbral duerme, la
          // fila del oro dice PRÓXIMAMENTE, el rito de la corona
          // jamás enseña precios y activarPremium queda neutralizado.
          // El día del lanzamiento: premiumGateOpen = true y esta
          // llave viaja en 'si' — el oro respira solo.
          'premiumLanzamiento':
              EntitlementService.premiumGateOpen ? 'si' : 'no',
          // v14.55 · LA FRASE TAMBIÉN VIAJA — la carta flotante la
          // pinta bajo el anillo de los 15 s (orden del Director:
          // el texto REAL de la Home, sin comillas, nunca vacío).
          'dream': fire.dream,
        };
      }
    } catch (_) {}
    // El pase vivo: si el motor ya no lo tiene, la casa lo suelta.
    if (!fire.isPassActive) {
      (push['ui'] as Map<String, Object?>)['passOpen'] = null;
    }
    final js =
        'window.__FuegoEnginePush && window.__FuegoEnginePush(${jsonEncode(jsonEncode(push))});';
    try {
      await controller.runJavaScript(js);
    } catch (_) {}
  }
}
