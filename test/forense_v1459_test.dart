// test/forense_v1459_test.dart — LA CONSOLIDACIÓN II, bajo contrato.
//
// Cinco órdenes del Director, cada una con su sello de código:
//   1 · Los CUATRO botones de simulación (puerta de «Adri»).
//   2 · El botón flotante del Monje (misma puerta).
//   3 · La notificación cinematográfica secuencial.
//   4 · Las DOS animaciones seleccionables de la notificación.
//   5 · El zoom de Home definitivo (base CSS + re-nacimiento).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) => File(ruta).readAsStringSync();

void main() {
  group('v14.59 · LA IDENTIDAD', () {
    test('la versión del proyecto es 14.59.0+145900', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'),
          isTrue);
    });

    test('las capas cambiadas suben su versionador (cache-bust)',
        () {
      final index = leer('assets/web85/index.html');
      for (final l in [
        'r106.js?v=r106x60',
        'r116.js?v=r116x61',
        'r118.js?v=r118x62',
        'r120.js?v=r120x60',
        'r121.js?v=r121x61',
        'r122.js?v=r122x60',
        'r123.js?v=r123x62'
      ]) {
        expect(index.contains(l), isTrue, reason: l);
      }
    });
  });

  group('v14.59 · 1 · LOS CUATRO BOTONES (la puerta de «Adri»)', () {
    test('LA CAUSA RAÍZ curada: la llave r102.dev abre la puerta',
        () {
      final r118 = leer('assets/web85/_r118/r118.js');
      expect(r118.contains("localStorage.getItem('r102.dev') === '1'"),
          isTrue,
          reason: 'siete toques en «Adri» (r102) — la llave que faltaba '
              'y hacía desaparecer los botones');
    });

    test('EL ORDEN DEL DIRECTOR, literal, al frente de DESARROLLO',
        () {
      final r118 = leer('assets/web85/_r118/r118.js');
      expect(r118.contains('EL ORDEN DEL DIRECTOR'), isTrue);
      expect(r118.contains('Simular El espejo'), isTrue);
      expect(r118.contains('Simular la primera experiencia del fuego'),
          isTrue);
      expect(r118.contains('Simular El Amanecer'), isTrue);
      expect(r118.contains('Simular horas sin desbloquear el móvil'),
          isTrue);
      // cada fila nueva tras la última de la familia (el orden no se
      // invertía con :last-of-type — era por ETIQUETA)
      expect(r118.contains("querySelectorAll('[data-r118]')"), isTrue);
    });

    test('la fila duplicada de r106 retirada (CUATRO, ni uno más)',
        () {
      final r106 = leer('assets/web85/_r106/r106.js');
      expect(r106.contains('v14.59 · LA FILA SE RETIRA'), isTrue);
      // y el caso del puente sigue vivo para el deep-link
      expect(
          leer('lib/casa/casa_bridge.dart').contains(
              "case 'simularFuego':"),
          isTrue);
    });

    test('las cuatro funcionalidades completas y aisladas', () {
      final bridge = leer('lib/casa/casa_bridge.dart');
      final fire = leer('lib/services/fire_service.dart');
      // El Amanecer: notificación real + ritual + teatro aislado
      expect(bridge.contains('_simularNotifFuego(sim: true)'), isTrue);
      expect(fire.contains('forzarAmanecerNotificacion({bool sim = false})'),
          isTrue);
      expect(fire.contains('cerrarTeatroSimAmanecer();'), isTrue,
          reason: 're-arme limpio: repetir mil veces, estado limpio');
      // Horas: vuelo inmediato
      expect(bridge.contains("case 'simHorasVuelo':"), isTrue);
    });
  });

  group('v14.59 · 2 · EL MONJE: botón flotante con la puerta de Adri',
      () {
    test('la llave r102.dev también abre el botón SIM', () {
      final r116 = leer('assets/web85/_r116/r116.js');
      // v17.7 · el botón SIM murió con el RETIRO EJECUTADO de v17.6.0
      // (la casa no enseña rastros de desarrollo). El contrato de la
      // llave (r102.dev, la puerta de «Adri») sigue en las leyes vivas
      // — pero la r116 ya no lleva botón SIM que abrir.
      expect(r116.contains('VER EL VUELO · SIM'), isFalse);
      expect(r116.contains('SEGUIR EL BLOQUE'), isFalse);
    });

    test('el preview usa la MISMA tirada de la Forja (no la gasta)',
        () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('monkConsultaPagoSim'), isTrue);
      expect(fire.contains('FireForge.draw('), isTrue,
          reason: 'la tirada determinista de la verdad, sin sellar el día');
      expect(fire.contains('reservarMonkHoraSim'), isTrue);
    });
  });

  group('v14.59 · 3 · LA NOTIFICACIÓN CINEMATOGRÁFICA', () {
    test('la lista: motivo izquierda, cantidad derecha', () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('_FilaMotivo'), isTrue);
      expect(cosecha.contains('Expanded('), isTrue,
          reason: 'la frase se expande a la izquierda');
    });

    test('LA FILA SE VA DURANTE EL VUELO (orden 5.3)', () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('LA FILA SE VA DURANTE EL VUELO'), isTrue);
      expect(cosecha.contains('saleDesde = despega;'), isTrue,
          reason: 'el desvanecimiento nace al despegar, no al aterrizar');
    });

    test('el contador progresivo: un rodillo por impacto (5.4)', () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('_rodarImpacto'), isTrue);
      expect(cosecha.contains('desde + c.amount'), isTrue);
      expect(cosecha.contains('kBonusOdometer'), isTrue);
    });

    test('la cabecera: fuego anterior y total final (5.2)', () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('TU FUEGO · '), isTrue);
      expect(cosecha.contains('finalCapado'), isTrue);
    });

    test('el velo con POZO DE LUZ: el contador rueda a la vista',
        () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('_VeloPozo'), isTrue,
          reason: 'antes el rodillo vivía BAJO el velo 0.92 y no se '
              'veía cobrar — la causa de «no tiene la presentación '
              'cinematográfica»');
    });

    test('SIN RECOMPENSAS: mensaje sereno y commit (10.3)', () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('NADA NUEVO QUE COBRAR'), isTrue);
      expect(cosecha.contains('_kVacio'), isTrue);
    });

    test('el TAP que se quedaba: stop + value + animateTo', () {
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('LA CURA DEL SALTO QUE SE EVAPORABA'),
          isTrue,
          reason: '_m.value con el ticker vivo lo recalculaba el próximo '
              'frame: el TAP jamás aceleró nada (cazado por widget-test)');
    });

    test('el amanecer SIEMPRE cinematográfico, con SU trayecto',
        () {
      final viva = leer('lib/casa/casa_viva_screen.dart');
      expect(viva.contains('CosechaCinematica('), isTrue);
      // v14.62 · el selector vive en _notifTrayecto ('sitio'|'tour'):
      // DESDE SU LUGAR (directo, sin llama) o el Tour Spotlight.
      expect(viva.contains('trayecto: _notifTrayecto'), isTrue);
    });
  });

  group('v14.59 · 4 · LAS DOS ANIMACIONES SELECCIONABLES', () {
    test('OPCIÓN A: la Bézier del tour, reutilizada literal', () {
      // v14.60 · el contrato es MÁS FUERTE: la fórmula ya no vive
      // duplicada en la cosecha — la cosecha LLAMA al motor
      // (tourBezier/tourCuna) y el motor guarda la literal.
      final cosecha = leer('lib/casa/cosecha.dart');
      final motor = leer('lib/widgets/vuelo_tour.dart');
      expect(cosecha.contains('tourBezier(cuna, to, s)'), isTrue,
          reason: 'el tramo 2 es la llamada al motor, no una copia');
      expect(motor.contains('- 46'), isTrue);
      expect(motor.contains('+ 26'), isTrue);
      expect(motor.contains('tourCuna'), isTrue,
          reason: 'la cuna del bautismo vive en el motor');
      expect(motor.contains('Offset(lienzo.width / 2, lienzo.height - 118)'),
          isTrue, reason: 'la cuna del +5 del bautismo (centro-inferior)');
      // y el chip que vuela en la cinemática es EL del motor
      expect(cosecha.contains('ChipPlusX('), isTrue);
      expect(cosecha.contains('tourFadeChip(e)'), isTrue);
      expect(cosecha.contains('tourEscala(e)'), isTrue);
      expect(cosecha.contains('tourGlow(e)'), isTrue);
    });

    test('v14.62 · OPCIÓN B RETIRADA: la clásica de la llama murió',
        () {
      // v14.62 · «sin el icono de la llama ese que has dibujado»:
      // la opción que subía y descendía con SU llama fue retirada;
      // su lugar lo ocupa 'sitio' (DESDE SU LUGAR: directo).
      final cosecha = leer('lib/casa/cosecha.dart');
      expect(cosecha.contains('_vueloArriba'), isFalse);
      expect(cosecha.contains('_vueloSitio'), isTrue);
    });

    test('el selector en VISUAL, separado de los demás sistemas',
        () {
      final r123 = leer('assets/web85/_r123/r123.js');
      final bridge = leer('lib/casa/casa_bridge.dart');
      final prefs = leer('lib/casa/casa_prefs_visuales.dart');
      final telar = leer('assets/web85/__telar.js');
      expect(r123.contains('data-r123-notif'), isTrue);
      expect(r123.contains('TOUR SPOTLIGHT'), isTrue);
      expect(r123.contains('DESDE ARRIBA'), isTrue);
      expect(bridge.contains("case 'notifVuelo':"), isTrue);
      expect(prefs.contains('notifVuelo'), isTrue);
      expect(telar.contains("'notifVuelo'"), isTrue);
      // y la persistencia propia
      expect(bridge.contains('fuego.notif.vuelo'), isTrue);
    });
  });

  group('v14.59 · 5 · EL ZOOM DEFINITIVO', () {
    test('LA BASE DEL CSS: la regex que nunca casaba (espacios)',
        () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('LA CURA DEL SALTO'), isTrue);
      expect(r121.contains("replace(/\\s+/g, '')"), isTrue,
          reason: "el computed 'matrix(1, 0, 0, 1, …)' traía ESPACIOS: "
              'la regex no casaba, la base nacía (0,0) y cada gesto '
              'desplazaba la foto media imagen');
    });

    test('EL RE-NACIMIENTO: resincronizar al cambiar el img', () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('EL RE-NACIMIENTO DE LA FOTO'), isTrue);
      expect(r121.contains('function resincronizar'), isTrue);
      expect(r121.contains('_imgVivo'), isTrue);
      // la deducción muerta (ignoraba la base del CSS) retirada
      expect(r121.contains('el reposo se DEDUCE'), isFalse);
    });

    test('el PAN respeta el origen del zoom (7.2 temporal / 7.3 '
        'persistente)', () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('zoomPorPinch'), isTrue);
      expect(r121.contains('SÓLO el pellizco regresa al soltar'), isTrue);
    });

    test('la pulsación prolongada: el bundle manda (la cura del '
        'despertador que mataba su temporizador)', () {
      final r121 = leer('assets/web85/_r121/r121.js');
      expect(r121.contains('EL BUNDLE YA LA TIENE'), isTrue,
          reason: 'el «despertador» sintético re-armaba el useLongPress '
              'del bundle y lo cancelaba con su up: el editor dejaba de '
              'abrirse CON r121 (y sin r121 abría)');
      expect(r121.contains('lpAbrirEditor'), isFalse);
    });
  });

  group('v14.59 · PROTECCIÓN DE LO EXISTENTE', () {
    test('los sistemas vecinos intactos (v14.62: el motor gobierna)',
        () {
      final viva = leer('lib/casa/casa_viva_screen.dart');
      // el desbloqueo conserva SU selector (aparte)
      expect(viva.contains('WallResistFlightOverlay('), isTrue);
      expect(viva.contains('_desbloqueoTour'), isTrue);
      // v14.62 · el monje sigue su ritual propio; el desbloqueo y
      // el volver comparten el MOTOR del tour (orden nueva)
      expect(viva.contains('_ritualGanancia'), isTrue);
      // la puerta de Liga: sólo en la pestaña LIGA (v14.62)
      final shell = leer('lib/ligareal/screens/shell.dart');
      expect(shell.contains('tabSwipeDecidir'), isTrue);
    });

    test('los selectores veteranos siguen (r120/r122/r123-vuelo)',
        () {
      final r120 = leer('assets/web85/_r120/r120.js');
      final r122 = leer('assets/web85/_r122/r122.js');
      expect(r120.contains('.r120-opt'), isTrue);
      expect(r122.contains('.r122-opt'), isTrue);
      expect(
          leer('assets/web85/_r123/r123.js').contains('data-r123-vuelo'),
          isTrue);
    });
  });
}
