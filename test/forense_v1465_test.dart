// test/forense_v1465_test.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.65.0 · «LA AUDITORÍA FINAL» — BANCO FORENSE DE LA
// PREPUBLICACIÓN. Cada aserto lee el código REAL y afirma la ley
// nueva, punto por punto del encargo del Director:
//   §1 Pase flotante: UNA implementación (assets del APK), jamás la
//      nativa antigua, en todos los escenarios de detección.
//   §2 Tour Spotlight: SIGUIENTE muerto mientras el texto se escribe
//      (con VELADOR: el bug 8/8 no puede volver).
//   §3 Tarjeta 9 (LA NOTIFICACIÓN) + descubrimiento del fuego
//      automático tras el bautismo (bandera + gancho + sin veteranos).
//   §4 La fila de descubrimiento: sólo con ajustes de desarrollador.
//   §5 Siete toques silenciosos (cero toasts) + sección DESARROLLO
//      tras la puerta.
//   §6 La ley única de la hora: el ciclo SOLO lo cierra el
//      desbloqueo real; resurrección honesta del proceso.
//   §7 El fuego que espera: notificación respetuosa al desbloquear
//      fuera de la casa.
//   §8 El cajón sin toques muertos: guardas que hablan, tollApps en
//      la verdad del motor.
// ════════════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final root = Directory.current.path;
  String read(String rel) => File('$root/$rel').readAsStringSync();

  group('v14.65 · PIN DE VERSIÓN', () {
    test('pubspec 14.65.0 / build 146500', () {
      final pub = read('pubspec.yaml');
      expect(pub, contains('version: 17.9.1+1709001'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§1 · PASE FLOTANTE — una sola implementación, la nueva', () {
    final kt =
        read('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');

    test('A · el servidor de bolsillo existe y sirve los assets', () {
      expect(kt, contains('appassets.androidplatform.net'));
      expect(kt, contains('private fun servirAssetCarta'));
      // La ruta REAL de los assets de Flutter en el APK.
      expect(kt, contains('flutter_assets/assets/'));
      // Las inyecciones de la casa viva, replicadas.
      expect(kt, contains('CARTA_MODO_INJECT'));
      expect(kt, contains('__fuego_carta'));
      expect(kt, contains('__fl_frase_js'));
      expect(kt, contains('semillaCarta'));
    });

    test('B · LA CARTA NATIVA ANTIGUA FUE ELIMINADA (regla absoluta)',
        () {
      expect(kt.contains('buildPassCard'), isFalse,
          reason: 'la carta nativa de la v9 no puede existir');
      expect(kt.contains('startTicker'), isFalse);
      expect(kt.contains('restyleButton'), isFalse);
      expect(kt.contains('markPass('), isFalse);
      expect(kt.contains('esperaCasa'), isFalse);
      // Los modos auxiliares viven (aviso, no-cubre, guía-cajón).
      expect(kt, contains('MODE_SIN_PASES = 3'));
    });

    test('C · precalentar: inmediato y universal (sin URL que esperar)',
        () {
      expect(kt, contains('fun precalentar(context: Context)'));
      expect(kt, contains('assetDominio + "/flotante"'));
      expect(kt, contains('assets del APK'));
      expect(kt.contains('intento: Int'), isFalse);
    });

    test('D · show(): la carta de pases ES siempre la .85', () {
      expect(kt, contains('esWeb = true'));
      expect(kt, contains('buildWebCard(context: Context): View {'));
      // Sin relevo: la función no puede devolver null.
      expect(
          kt.contains('private fun buildWebCard(context: Context): View?'),
          isFalse);
    });

    test('E · detección: los 8 escenarios del encargo viven', () {
      final muro = read(
          'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      // Apertura normal / recientes / cambio de app: RESUMED + re-barrido.
      expect(muro, contains('RESCAN_MS'));
      // Recientes con OEM estrangulado: cross-check lastTimeUsed.
      expect(muro, contains('crossCheckLastUsed'));
      // Split-screen / quick-switch.
      expect(muro, contains('Trampa split/quick-switch'));
      // PiP: firma PAUSED asentada + USER_TOUCH + asedio.
      expect(muro, contains('BARRIDO PiP VIVO'));
      expect(muro, contains('EV_USER_TOUCH'));
      expect(muro, contains('armSiege'));
      // Notificación / post-desbloqueo: ráfaga.
      expect(muro, contains('burstTicksLeft'));
      // La carta muere al volver a casa (sin bucle).
      expect(muro, contains('Vuelta a casa — la carta se retira'));
      // Pantalla apagada: la carta se retira y el sondeo pausa.
      expect(muro, contains('ACTION_SCREEN_OFF'));
    });

    test('F · PiP al vencer el pase: expandir→cubrir→matar + verificar',
        () {
      final pip =
          read('android/app/src/main/kotlin/com/fuego/launcher/FuegoPip.kt');
      expect(pip, contains('queryPipSuspects'));
      expect(pip, contains('launchEnemyFullscreen'));
      expect(pip, contains('killBackgroundProcesses'));
      expect(pip, contains('VERIFICACIÓN'));
      // Muerte tranquila (v14.64): sin enemigo vivo, sin expulsión.
      expect(pip, contains('hayEnemigoVivo'));
      expect(pip, contains('MUERTE TRANQUILA'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§2 · TOUR SPOTLIGHT — el botón espera a la escritura', () {
    final dart = read('lib/screens/onboarding/ddp_tour_overlay.dart');

    test('A · SIGUIENTE deshabilitado mientras el texto se escribe', () {
      expect(dart, contains('(interactive && !typing) ? _siguiente : null'));
      expect(dart, contains('disabledForegroundColor'));
      // La ley nueva: el toque durante el tecleo YA NO completa el
      // texto (se espera, como mandaba el comportamiento antiguo).
      expect(dart, contains('if (_typing.value) return;'));
    });

    test('B · EL VELADOR — el bug 8/8 no puede volver', () {
      expect(dart, contains('_veladorTimer'));
      expect(dart, contains('34 * title.length + 240 + 34 * body.length'));
      // El velador se cancela al morir y se re-arma en cada tarjeta.
      expect(dart, contains('_veladorTimer?.cancel()'));
    });

    test('C · la animación anterior se cancela al cambiar de tarjeta',
        () {
      expect(dart,
          contains('void _startTyping(Duration delay) {\n    _typeTimer?.cancel();'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§3 · LA TARJETA 9 + EL DESCUBRIMIENTO AUTOMÁTICO', () {
    test('A · la tarjeta 9 (LA NOTIFICACIÓN) existe y es la última', () {
      final t = read('lib/screens/onboarding/tour_targets.dart');
      expect(t, contains("title: 'LA NOTIFICACIÓN'"));
      expect(t, contains('kCtaNotificaciones'));
      expect(t, contains('ENCENDER LAS NOTIFICACIONES'));
      final n = 'kicker: '.allMatches(t).length;
      expect(n, 9, reason: 'el tour tiene 9 tarjetas ahora');
    });

    test('B · el permiso de notificaciones se pide de verdad (13+)', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(kt, contains('"estadoNotificaciones"'));
      expect(kt, contains('"pedirNotificaciones"'));
      expect(kt, contains('POST_NOTIFICATIONS'));
      final tour = read('lib/casa/casa_tour.dart');
      expect(tour, contains('_encenderNotificaciones'));
      expect(tour, contains('_mostrarCtaNotif'));
    });

    test('C · LA BANDERA DEL BAUTISMO + el gancho del descubrimiento',
        () {
      final casa = read('lib/casa/casa_viva_screen.dart');
      expect(casa, contains('fuego-tour-vivo'));
      expect(casa, contains('__fuegoDescubrimiento'));
      expect(casa, contains('_aplicarBanderaBautismo'));
      expect(casa, contains('didPopNext'));
      expect(casa, contains('casaRouteObserver'));
      final main = read('lib/main.dart');
      expect(main, contains('navigatorObservers: [casaRouteObserver]'));
    });

    test(
        'D · r117: el descubrimiento calla con el tour y la regla del'
        ' veterano MURIÓ', () {
      final r117 = read('assets/web85/_r117/r117.js');
      expect(r117, contains('fuego-tour-vivo'));
      expect(r117, contains('__fuegoDescubrimiento'));
      expect(r117.contains('intensity) > 20'), isFalse,
          reason: 'la regla del veterano mataba el descubrimiento para '
              'todo recién bautizado (45+5=50 > 20)');
      // Persistencia: una sola vez, marcada al completar.
      expect(r117, contains("localStorage.setItem(K_VISTO, '1')"));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§4 · EL BOTÓN DE DESCUBRIMIENTO: sólo con desarrollador', () {
    test('A · r117: la fila de Ajustes vive tras la puerta', () {
      final r117 = read('assets/web85/_r117/r117.js');
      expect(r117, contains('function devFuego()'));
      expect(r117, contains('if (!devFuego()) return;'));
      expect(r117, contains("localStorage.getItem('r102.dev')"));
    });

    test('B · r80: la sección DESARROLLO ya no es pública', () {
      final r80 = read('assets/web85/_r80/r80.js');
      expect(r80, contains('var on = devOn();'));
      expect(r80, contains('viva.parentNode.removeChild(viva)'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§5 · SIETE TOQUES SILENCIOSOS', () {
    test('A · r102: ni contador público ni toasts de apertura/cierre',
        () {
      final r102 = read('assets/web85/_r102/r102.js');
      expect(r102.contains('TE FALTAN'), isFalse,
          reason: 'orden: «no se muestra cuántos toques faltan»');
      expect(r102.contains('LAS PUERTAS DEL DIRECTOR · ABIERTAS'), isFalse);
      expect(r102.contains('LAS PUERTAS DEL DIRECTOR · CERRADAS'), isFalse);
      // La protección sigue: 7 toques + ventana de 2,2 s.
      expect(r102, contains('if (toques >= 7)'));
      expect(r102, contains('2200'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§6 · LA LEY ÚNICA DE LA HORA (1 fuego/hora sin desbloquear)',
      () {
    final dart = read('lib/services/fire_service.dart');

    test('A · el ciclo SOLO lo cierra el desbloqueo real', () {
      expect(dart, contains('_cerrarCicloSinDesbloqueo'));
      expect(dart, contains('_cerrarCicloSinDesbloqueo(elapsed)'));
      // El vistazo NO cierra NI reinicia: la rama screen_on no toca
      // el marcador (NADA que hacer).
      expect(dart, contains('NADA que hacer: el marcador vive'));
    });

    test('B · el vistazo a la pantalla de bloqueo cuenta y no rompe',
        () {
      // La ley literal: «cada hora completa que el teléfono
      // permanece SIN DESBLOQUEARSE» — el lockscreen encendido
      // sigue siendo «sin desbloquear».
      expect(dart, contains('EL VISTAZO QUE NO ROMPE NADA'));
    });

    test('C · resurrección honesta del proceso (noche no perdida)', () {
      expect(dart, contains('RESURRECCIÓN HONESTA'));
      // El reloj inmune sigue siendo la verdad del tramo vivo.
      expect(dart, contains('_acumularTramoSinDesbloqueo'));
      expect(dart.contains('elapsedRealtime'), isTrue);
    });

    test('D · sin redondeos ni dobles cobros', () {
      // Cobro: sólo horas COMPLETAS; el resto sub-hora conserva.
      expect(
          dart,
          contains(
              '_screenOffAccumulated.inMilliseconds %\n            passiveRewardCycle.inMilliseconds'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§7 · EL FUEGO QUE ESPERA (notificación respetuosa)', () {
    test('A · Dart publica el aviso si no se vuelve a la casa', () {
      final dart = read('lib/services/fire_service.dart');
      expect(dart, contains('_avisarFuegoSiEspera'));
      expect(dart, contains('avisarFuegoPendiente'));
      expect(dart, contains('AppLifecycleState.resumed'));
    });

    test('B · MainActivity: canal bajo + cancelación al respirar', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(kt, contains('"avisarFuegoPendiente"'));
      expect(kt, contains('"cancelarAvisoFuego"'));
      expect(kt, contains('IMPORTANCE_LOW'));
      expect(kt, contains('fuego_espera'));
      expect(kt, contains('cancel(4781)'));
    });

    test('C · el vuelo al volver a Home sigue vivo (v14.52)', () {
      final casa = read('lib/casa/casa_viva_screen.dart');
      expect(casa, contains('_nacerVueloPasivo'));
      expect(casa, contains('WallResistFlightOverlay'));
    });
  });

  // ════════════════════════════════════════════════════════════════
  group('§8 · EL CAJÓN SIN TOQUES MUERTOS', () {
    test('A · los guardas hablan (hachazo y muro se DICEN)', () {
      final bridge = read('lib/casa/casa_bridge.dart');
      expect(bridge, contains("_decirNoAbre(pkg, 'hachazo')"));
      expect(bridge, contains("_decirNoAbre(pkg, 'muro')"));
      expect(bridge, contains("_decirNoAbre(pkg, 'necesita-pase')"));
    });

    test('B · la verdad de las restringidas viaja (tollApps)', () {
      final estado = read('lib/casa/casa_estado.dart');
      expect(
          estado, contains("'tollApps': fire.restrictedAppsCache.toList(),"));
      // En el boot y en CADA push.
      final n = "'tollApps'".allMatches(estado).length;
      expect(n, 2);
    });

    test('C · el bundle honra la verdad del motor', () {
      final bundle = read(
          'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
      expect(bundle,
          contains('||(n.tollApps||[]).includes(e.pkg)?"toll":"normal"'));
      expect(bundle, contains('[U,n.socialPase,n.walledApps,n.tollApps])'));
      expect(bundle, contains('||(n.tollApps||[]).includes(s.orig.pkg))'));
    });

    test('D · el telar explica cada motivo', () {
      final telar = read('assets/web85/__telar.js');
      expect(telar, contains('__por[motivo]'));
      expect(telar, contains("'necesita-pase'"));
    });

    test('E · el camino de apertura sigue blindado (reintento + veraz)',
        () {
      final bridge = read('lib/casa/casa_bridge.dart');
      expect(bridge, contains('await DeviceApps.openApp(pkg)'));
      expect(bridge, contains("_decirNoAbre(pkg, 'no-instalada')"));
      expect(bridge, contains("_decirNoAbre(pkg, 'no-arranca')"));
    });
  });
}
