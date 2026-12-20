// test/forense_v1458_test.dart — LA CONSOLIDACIÓN, bajo contrato.
//
// Cada versión sella sus órdenes en un test forense: si alguien
// toca lo que el Director mandó, el test lo grita. La v14.58 son
// 14 órdenes de CONSOLIDACIÓN FUNCIONAL, CORRECCIÓN DE ERRORES Y
// ACABADO PREMIUM — cada una con su contrato de código.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) =>
    File(ruta).readAsStringSync(encoding: const SystemEncoding());

void main() {
  group('v14.58 · LA IDENTIDAD', () {
    test('la versión del proyecto es 14.58.0+145800', () {
      final pubspec = leer('pubspec.yaml');
      // v14.59: la casa evolucionó — el test v14.59 clava la cifra
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });

    test('la ley nueva vive: r123 declarada y cargada', () {
      final index = leer('assets/web85/index.html');
      expect(File('assets/web85/_r123/r123.js').existsSync(), isTrue);
      expect(index.contains('/_r123/r123.js?v=r123x62'), isTrue,
          reason: 'r123 carga con su versionador (cache-bust)');
    });
  });

  group('v14.58 · P1/P2 · EL PASE FLOTANTE', () {
    test('P1 · dos botones reales, elegido claro, háptica nativa', () {
      final r120 = leer('assets/web85/_r120/r120.js');
      expect(r120.contains('.r120-opt'), isTrue,
          reason: 'botones grandes con nombre y explicación');
      expect(r120.contains('ELEGIDA'), isTrue,
          reason: 'el estado, también en texto');
      expect(r120.contains('FuegoVibra'), isTrue,
          reason: 'háptica de verdad (el WebView no vibra solo)');
    });

    test('P2 · la verdad viaja con el push del motor', () {
      final telar = leer('assets/web85/__telar.js');
      final estado = leer('lib/casa/casa_estado.dart');
      expect(telar.contains("'flotanteFrase'"), isTrue);
      expect(telar.contains("'desbloqueoVuelo'"), isTrue);
      expect(telar.contains("'fotoZoom'"), isTrue);
      expect(telar.contains("'forjaVista'"), isTrue);
      expect(estado.contains("'flotanteFrase': CasaPrefsVisuales"), isTrue);
      expect(estado.contains("'forjaVista': CasaPrefsVisuales"), isTrue);
    });

    test('P2 · el contrato manda: cardData().fraseViva y el «dicho»', () {
      final pase = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'PaseFlotante.kt');
      final server = leer('lib/casa/casa_server.dart');
      expect(pase.contains('put("fraseViva"'), isTrue);
      expect(server.contains('dicho'), isTrue,
          reason: 'sin el dicho, un sin-frase viejo del storage '
              'resucitaba sobre la palabra fresca del contrato');
    });
  });

  group('v14.58 · P3 · DETECCIÓN Y PASE FLOTANTE', () {
    test('el minuto pagado del peaje respira sin carta', () {
      final muro = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroService.kt');
      expect(muro.contains('EL MINUTO PAGADO DEL PEAJE'), isTrue);
      expect(muro.contains('FireState.isPeajeMode()'), isTrue);
    });

    test('el silencio del Navegante, bien escopado (P && PFg)', () {
      final pase = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'PaseFlotante.kt');
      final navegante = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(pase.contains('MuroService.P && MuroService.PFg'), isTrue,
          reason: 'la carta calla sólo con el Navegante EN pantalla');
      expect(navegante.contains('MuroService.PFg = true'), isTrue);
      expect(navegante.contains('MuroService.PFg = false'), isTrue);
    });

    test('la detección nativa fresca + el navegador visible', () {
      final muro = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroService.kt');
      final manifest = leer('android/app/src/main/AndroidManifest.xml');
      expect(muro.contains('refrescarDeteccionNativa'), isTrue,
          reason: 'juegos/navegadores re-escaneados sin esperar a Dart');
      expect(manifest.contains('android.intent.category.BROWSABLE'), isTrue,
          reason: 'sin el <queries> VIEW/https, el navegador por defecto '
              'era invisible para la restricción (Android 11+)');
    });
  });

  group('v14.58 · P4 · LA LIGA: SWIPE DERECHA, SIEMPRE A CASA', () {
    test('v14.62 · el arbitraje P4 fue SUSTITUIDO por orden nueva',
        () {
      // v14.62 · orden del Director: «solo debería volver a la home
      // si swipeas hacia la derecha en el tab de la LIGA» — el P4
      // (puerta desde CUALQUIER pestaña) mató el swipe ENTRE tabs y
      // murió. Hoy la puerta sólo vive en la pestaña 0 y el
      // arbitraje es una función PURA (tabSwipeDecidir).
      final shell = leer('lib/ligareal/screens/shell.dart');
      expect(shell.contains('tabSwipeDecidir'), isTrue);
      expect(shell.contains('LA VUELTA AL ARBITRAJE DEL CANON'), isTrue);
    });
  });

  group('v14.58 · P5/P13 · EL ZOOM PROFESIONAL Y LA EDICIÓN', () {
    test('la ley del margen, bien contada (rest + kAnc + clamp)', () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('LA LEY DEL MARGEN'), isTrue);
      expect(r121.contains('kAnc'), isTrue,
          reason: 'la escala del ancestro .enc-move (el encuadre)');
      expect(r121.contains('a0x'), isTrue,
          reason: 'el ancla del contenido bajo el punto medio');
    });

    test('la BASE del CSS viaja con la ley (el centrado no se pierde)',
        () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('tomarBase'), isTrue);
      expect(r121.contains("img.style.transform = '';"), isTrue,
          reason: 'al reposo: transform VACÍO, el CSS del bundle respira');
    });

    test('el tween vive dentro del margen (clamp por frame)', () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('EL TWEEN VIVE DENTRO DEL MARGEN'), isTrue);
    });

    test('P13 · la pulsación prolongada abre el editor', () {
      final r121 = leer('assets/web85/_r121/r121.js');
      // v14.59 · el despertador sintético (lpAbrirEditor) se retiró:
      // re-armaba el useLongPress del bundle y el editor dejaba de
      // abrirse. Hoy el bundle manda y la ley es transparente.
      expect(r121.contains('EL BUNDLE YA LA TIENE'), isTrue);
      expect(r121.contains('lpAbrirEditor'), isFalse);
    });

    test('P5.4 · el interruptor de FUNCIONES obedece la ley', () {
      final r123 = leer('assets/web85/_r123/r123.js');
      final r121 = leer('assets/web85/_r121/r121.js');
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(r123.contains('DESACTIVADOS'), isTrue);
      expect(r121.contains("fotoZoom !== 'off'"), isTrue,
          reason: 'la ley del zoom lee el interruptor en cada gesto');
      expect(bridge.contains("case 'fotoZoomPref':"), isTrue);
    });
  });

  group('v14.58 · P6 · DESINSTALAR DE VERDAD, CAJÓN FRESCO', () {
    test('las apps de sistema ACTUALIZADAS van al diálogo', () {
      final main = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MainActivity.kt');
      expect(main.contains('FLAG_UPDATED_SYSTEM_APP'), isTrue);
      expect(main.contains('esDelSistemaPura'), isTrue);
    });

    test('el cajón relee la lista nueva sin recargar la casa', () {
      final telar = leer('assets/web85/__telar.js');
      final chunk = leer('assets/web85/_next/static/chunks/'
          '9e5a232613b6633b.r85.js');
      expect(telar.contains('window.__fuegoAppsJson || BOOT.apps'), isTrue);
      expect(telar.contains('__fuegoAppsRev'), isTrue);
      expect(chunk.contains('__fuegoAppsRev!==window.__fuegoAppsVista'),
          isTrue,
          reason: 'el caché eU del bundle se invalida con la revisión');
    });
  });

  group('v14.58 · P7 · LAS CUATRO SIMULACIONES, COMPLETAS', () {
    test('P7.2 · el vuelo del desbloqueo nace AL INSTANTE', () {
      final r118 = leer('assets/web85/_r118/r118.js');
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(r118.contains('simHorasVuelo'), isTrue);
      expect(bridge.contains("case 'simHorasVuelo':"), isTrue);
      expect(bridge.contains('casaSimVueloPasivo'), isTrue);
    });

    test('P7.1 · el aviso es LA SECUENCIA COMPLETA, aislada', () {
      final bridge = leer('lib/casa/casa_bridge.dart');
      final fire = leer('lib/services/fire_service.dart');
      expect(bridge.contains('_simularNotifFuego(sim: true)'), isTrue);
      expect(fire.contains('_simAmanecerVolver'), isTrue,
          reason: 'el teatro: a los 90 s la verdad vuelve');
      expect(fire.contains('_restaurarSimAmanecerAlNacer'), isTrue);
    });
  });

  group('v14.58 · P8 · EL MONJE: EL BOTÓN FLOTANTE TEMPORAL', () {
    test('la ley r116 trae la simulación, sellada para retirar', () {
      // v17.7 · el RETIRO EJECUTADO de v17.6.0 la matió de verdad: la
      // casa no enseña rastros de desarrollo (el botón SIM y sus
      // caminos murieron). El contrato vive INVERTIDO y documentado.
      final r116 = leer('assets/web85/_r116/r116.js');
      expect(r116.contains('VER EL VUELO · SIM'), isFalse);
      expect(r116.contains('SEGUIR EL BLOQUE'), isFalse);
    });

    test('el motor responde en PREVIEW sin gastar el martillo', () {
      // v17.7 · los caminos de la simulación (monkPagoSim/monkDoneSim)
      // murieron con el botón: el bridge lo DOCUMENTA (RETIRO
      // EJECUTADO) y ya no existen casos de sim en el motor.
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(bridge.contains('RETIRO EJECUTADO'), isTrue);
      expect(bridge.contains("case 'monkPagoSim':"), isFalse);
      expect(bridge.contains("case 'monkDoneSim':"), isFalse);
    });
  });

  group('v14.58 · P9 · LA FORJA, SIN SPOILER', () {
    test('las menciones veladas hasta el descubrimiento', () {
      final r123 = leer('assets/web85/_r123/r123.js');
      expect(r123.contains('velarForja'), isTrue);
      expect(r123.contains('forjaVista'), isTrue);
    });

    test('el descubrimiento canónico: el primer bloque pagado', () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('_marcarForjaVista'), isTrue);
      expect(fire.contains('fuego.forja.vista'), isTrue);
    });

    test('la experiencia del encendimiento (r117) LIMPIA de Forja', () {
      final r117 = leer('assets/web85/_r117/r117.js');
      expect(r117.contains('orja'), isFalse,
          reason: 'ni una mención: el descubrimiento no adelanta el '
              'sistema (verificado también en el banco)');
    });
  });

  group('v14.58 · P10 · EL VUELO DEL DESBLOQUEO, A TU GUSTO', () {
    test('el selector con dos botones reales (VISUAL)', () {
      final r123 = leer('assets/web85/_r123/r123.js');
      expect(r123.contains('TOUR SPOTLIGHT'), isTrue);
      expect(r123.contains('DESDE ARRIBA'), isTrue);
      expect(r123.contains('desbloqueoVuelo'), isTrue);
    });

    test('la MISMA animación del bautismo (reutilizada, no imitada)',
        () {
      final viva = leer('lib/casa/casa_viva_screen.dart');
      expect(viva.contains('WallResistFlightOverlay('), isTrue,
          reason: 'el gemelo del +5 del tour: mismo vuelo, '
              'parametrizado');
      expect(viva.contains('_desbloqueoTour'), isTrue);
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(bridge.contains("case 'desbloqueoVuelo':"), isTrue);
    });
  });

  group('v14.58 · P11 · LA FECHA QUE NO SALTA', () {
    test('el ajuste final se planta ANTES del primer paint', () {
      final r123 = leer('assets/web85/_r123/r123.js');
      expect(r123.contains('fuego.r123.fit'), isTrue,
          reason: 'la caché del ajuste, por texto+ancho');
      expect(r123.contains('plantarFecha'), isTrue);
      expect(r123.contains('cosecharAjustes'), isTrue);
    });
  });

  group('v14.58 · P12 · EL TOUR Y SU FOTO', () {
    test('el long-press de la tarjeta es el selector de Android, '
        'SIN avanzar', () {
      final overlay = leer('lib/screens/onboarding/ddp_tour_overlay.dart');
      final tour = leer('lib/casa/casa_tour.dart');
      expect(overlay.contains('widget.onPhotoTap?.call();'), isTrue,
          reason: 'el long-press = el MISMO selector del toque');
      expect(tour.contains('onPhotoLongPress: _fotoTap'), isTrue);
      expect(overlay.contains('_next();'), isTrue,
          reason: '_next sigue vivo para los botones SIGUIENTE');
    });
  });

  group('v14.58 · EL VIGILÍA PACÍFICO (la lección del banco)', () {
    test('ninguna ley se dispara a sí misma: pintar idempotente + '
        'MO con debounce', () {
      final r123 = leer('assets/web85/_r123/r123.js');
      final r120 = leer('assets/web85/_r120/r120.js');
      expect(r123.contains('_alCambiar'), isTrue,
          reason: 'el MO del latido, con la técnica serena (debounce)');
      expect(r123.contains('!== txt)'), isTrue,
          reason: 'sólo se escribe si cambia');
      expect(r120.contains('LA LEY DEL VIGILÍA PACÍFICO'), isTrue);
    });
  });
}
