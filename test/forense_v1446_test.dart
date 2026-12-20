// test/forense_v1446_test.dart — TODO A SU SITIO.
//
// v14.46.0 — las siete órdenes del Director, cada una con su
// contrato y su causa raíz:
//
//   A · EL VUELO DEL VOLVER NACE EN CASA — el fuego que sube llega
//       EXACTO al número real (la casa vuelve a su hogar, la home
//       vive, las zonas se miden FRESCAS — el canon del tour), vibra
//       al sumarse y la carta nativa lo dispara AL INSTANTE (canal
//       fuego/volver: la app no se pausó, el resume nunca llegaba).
//   B · LA LIGA SIGUE AL DEDO — la página VIAJA en vivo (transform
//       de capas rasterizadas: cero repaint) y se asienta en 180 ms.
//   C · EL BORDE DEL PODIO ES UN GIF — la vida entera horneada en
//       65 frames (un ciclo exacto del pulso): DOS drawImage por
//       latido; ni la liga ni los fuegos del podio pagan por él.
//   D · LA SALIDA A CASA, AL TOQUE — fling fácil o arrastre claro,
//       y la liga CEDE bajo el dedo mientras decides.
//   E · LA NOTIFICACIÓN DEL FUEGO, BLINDADA — el botón (renombrado
//       «Simular el amanecer») espera la home, mide zonas frescas y
//       si la gota no pudiera nacer abre el ritual DIRECTO: jamás
//       un botón mudo. Y el amanecer cuenta EL PROGRESO del camino
//       («DÍA N DE TU CAMINO» — desde que empezaste).
//   F · LA TALLA DEL CAJÓN, EN VISUAL Y DE VERDAD — la caja vive
//       junto a «Las cuatro en la home», el click viaja en CAPTURA
//       (nadie lo roba) y el CSS gana SIEMPRE (important).
//   G · LA PRIMERA FOTO SIN PARPADEO — mientras decodifica, un
//       resplandor de brasa sostiene el hueco y la foto ENTRA
//       fundida (140 ms) en cuanto el decode real resuelve.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();
  bool existe(String rel) => File('$raiz/$rel').existsSync();

  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');
  final r106 = leer('assets/web85/_r106/r106.js');
  final r110 = leer('assets/web85/_r110/r110.js');
  final r110css = leer('assets/web85/_r110/r110.css');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final casaBridge = leer('lib/casa/casa_bridge.dart');
  final amanecer = leer('lib/casa/amanecer.dart');
  final fireService = leer('lib/services/fire_service.dart');
  final wallFlight = leer('lib/widgets/wall_resist_flight.dart');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final podium = leer('lib/ligareal/widgets/podium_fire.dart');
  final mainKt = leer('android/app/src/main/kotlin/com/fuego/launcher/'
      'MainActivity.kt');
  final flotanteKt = leer('android/app/src/main/kotlin/com/fuego/launcher/'
      'PaseFlotante.kt');

  group('LA CASA ES LA v14.46.0', () {
    test('pubspec y placa dicen la verdad de la versión', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue,
          reason: 'La versión del paquete.');
      expect(r97.contains("var VERSION = 'v14.62.0';"), isTrue,
          reason: 'La placa de AJUSTES.');
      expect(r97.contains("var APODO = 'LA FUSIÓN PERFECTA';"), isTrue,
          reason: 'El apodo de la placa.');
    });
  });

  group('A · EL VUELO DEL VOLVER NACE EN CASA', () {
    test('la coreografía del tour: hogar → home viva → zonas frescas',
        () {
      expect(casaViva.contains('_asegurarHomeViva'), isTrue,
          reason: 'La casa vuelve a su hogar ANTES de que el chip '
              'despegue.');
      expect(casaViva.contains('_kHomeVivaJs'), isTrue,
          reason: 'La home se comprueba VIVA (.home-wrap con altura).');
      expect(casaViva.contains('_vueloNaciendo'), isTrue,
          reason: 'La ESPERA es su propia bandera: un rebuild ajeno '
              'jamás pinta el chip sobre la pantalla vieja.');
      expect(
          casaViva.contains(
              "window.__fuegoGoHome && window.__fuegoGoHome()") ||
              casaViva.contains(
                  "window.__fuegoGoHome&&window.__fuegoGoHome()"),
          isTrue,
          reason: 'La cadena de vueltas reales (la ley v14.45) es el '
              'camino de vuelta.');
    });

    test('el impacto vibra de verdad y la ceremonia es sagrada', () {
      expect(
          wallFlight
              .contains("HapticService.pattern(const [0, 22, 46, 30])"),
          isTrue,
          reason: 'El móvil VIBRA al sumarse (el clac-clac del '
              'Vibrator nativo — orden del Director).');
      expect(wallFlight.contains('_decirVueloVivo(true)'), isTrue,
          reason: 'La bandera __fuegoVueloVivo se enciende AL '
              'DESPEGAR: la casa no recarga a media ceremonia.');
      expect(wallFlight.contains('_decirVueloVivo(false)'), isTrue,
          reason: '…y se apaga al morir (con el rodillo).');
    });

    test('la carta nativa dispara el vuelo AL INSTANTE', () {
      expect(flotanteKt.contains('putExtra("VOLVER_NACE", true)'), isTrue,
          reason: 'El intent de la carta anuncia su VOLVER.');
      expect(mainKt.contains('canalVolver'), isTrue,
          reason: 'El canal fuego/volver nace con el motor.');
      expect(mainKt.contains('invokeMethod("nacer", null)'), isTrue,
          reason: 'onNewIntent despierta el drenaje YA (la carta '
              'flotaba sobre la casa: ningún resume llegaría).');
      expect(casaViva.contains('_kCanalVolver'), isTrue,
          reason: 'Dart escucha el canal y drena al instante.');
    });
  });

  group('B+D · LA LIGA SIGUE AL DEDO (y su puerta, al toque)', () {
    test('la página VIAJA con el dedo, cero repaint', () {
      expect(shell.contains('EL DEDO MANDA'), isTrue,
          reason: 'La posición sigue el arrastre EN VIVO.');
      expect(shell.contains('_sigueDedo'), isTrue,
          reason: 'El listener del arrastre vivo.');
      expect(shell.contains('Duration(milliseconds: 180)'), isTrue,
          reason: 'El asentamiento es seda (180 ms), no teatro.');
      expect(shell.contains('dx.abs() > w * 0.30 || v.abs() > 260'), isTrue,
          reason: 'La decisión se toma con el dedo (distancia o '
              'velocidad).');
    });

    test('la salida a la casa: AL TOQUE y se SIENTE', () {
      expect(shell.contains('v > 140'), isTrue,
          reason: 'La fling fácil cuenta.');
      expect(shell.contains('dx > w * 0.22'), isTrue,
          reason: 'El arrastre claro también sale.');
      expect(shell.contains('_salida'), isTrue,
          reason: 'La liga CEDE bajo el dedo (tope elástico): el '
              'gesto se siente vivo.');
      expect(shell.contains('64 * (1 - 1 / (1 + _dx / 110))'), isTrue,
          reason: 'El tope elástico de la puerta.');
    });
  });

  group('C · EL BORDE DEL PODIO ES UN GIF', () {
    test('la tira murió: el borde ES el camino vivo del zip (v14.49)', () {
      // Orden del Director: «que sea el mismo que el archivo original
      // y economízalo» — la tira a media resolución ablandaba el
      // resplandor y su cocido era EL tirón del swipe.
      expect(podium.contains('toImageSync'), isFalse);
      expect(podium.contains('gifFrames'), isFalse);
      expect(podium.contains('_pintarGif'), isFalse);
      expect(podium.contains('_avanzarHorno'), isFalse);
      expect(podium.contains('soltarGif'), isFalse);
      expect(podium.contains('gifRengo'), isFalse);
      expect(podium.contains('_strokePath(ctx, cable'), isTrue,
          reason: 'el cable de 5 capas, vivo y crisp');
    });

    test('la madre murió y el freno nació (v14.49)', () {
      expect(podium.contains('_hornearMadre'), isFalse,
          reason: 'v14.49: el filo horneado ablandaba el resplandor.');
      expect(podium.contains("d.enHorno = w.style != 'electric';"), isFalse);
      expect(podium.contains('_CadenciaCanon'), isTrue,
          reason: 'La cadencia del canon (30 fps) sigue mandando.');
      expect(podium.contains('if (LigaQuieta.frenada || bordePodioCubierto) return;'), isTrue,
          reason: 'v14.49: el borde calla mientras el dedo viaja.');
    });
  });

  group('E · LA NOTIFICACIÓN DEL FUEGO, BLINDADA', () {
    test('el botón renombrado dice lo que es', () {
      expect(r106.contains('Simular el amanecer'), isTrue,
          reason: 'El nombre nuevo: la notificación del día nuevo.');
      expect(r106.contains('el fuego de ayer, noche y foco'), isTrue,
          reason: 'El subtítulo cuenta la cosecha de verdad.');
    });

    test('la cadena: hogar → zonas frescas → gota → o ritual directo',
        () {
      expect(casaBridge.contains('onAmanecerSimulado'), isTrue,
          reason: 'El puente delega el escalón visual a la pantalla.');
      expect(casaViva.contains('_blindarAmanecerSimulado'), isTrue,
          reason: 'La pantalla espera la home y mide zonas FRESCAS.');
      expect(casaViva.contains('setState(() => _amanecerAbierto = true)'),
          isTrue,
          reason: 'Si la gota no puede nacer, el ritual se abre '
              'DIRECTO: jamás un botón mudo.');
      expect(casaViva.contains('target: destino'), isTrue,
          reason: 'La cinemática SIEMPRE montable (destino de '
              'respaldo si las zonas murieran).');
    });

    test('el progreso desde que empezaste, contado', () {
      expect(fireService.contains('diaDelCamino'), isTrue,
          reason: 'El día del camino existe.');
      expect(fireService.contains('fuego.nacio'), isTrue,
          reason: 'El día UNO queda sellado en disco.');
      expect(fireService.contains('DESDE QUE EMPEZASTE'), isTrue,
          reason: 'La línea del camino en las frases.');
      expect(fireService.contains('DE TU CAMINO'), isTrue,
          reason: '…y bajo el total de la llama final.');
      expect(amanecer.contains('widget.cosecha.progreso'), isTrue,
          reason: 'La cinemática pinta el progreso.');
      expect(fireService.contains("'g': c.progreso"), isTrue,
          reason: 'El progreso sobrevive al disco.');
    });
  });

  group('F · LA TALLA DEL CAJÓN, EN VISUAL Y DE VERDAD', () {
    test('la caja vive en VISUAL, junto a «Las cuatro en la home»', () {
      expect(r110.contains("indexOf('Las cuatro en la home') === 0"),
          isTrue,
          reason: 'Su familia de verdad (orden del Director: es una '
              'cosa VISUAL).');
      expect(r110.contains("querySelectorAll('.st-box')"), isTrue,
          reason: 'Busca las cajas de la página viva.');
    });

    test('el click en CAPTURA + el CSS gana SIEMPRE', () {
      expect(r110.contains("}, true);"), isTrue,
          reason: 'El click de los chips viaja en fase de captura: '
              'nadie le roba el toque (el «gesto que no hace nada», '
              'muerto).');
      expect(r110css.contains('font-size: 16.5px !important'), isTrue,
          reason: 'La talla exacta de las cuatro, con important.');
      expect(r110css.contains('font-weight: 300 !important'), isTrue,
          reason: 'El peso de las cuatro, con important.');
      expect(r110css.contains('.dr-row:not(.picker) .label'), isTrue,
          reason: 'Sólo la palabra del cajón (el picker, fuera).');
      expect(
          r110.contains('setInterval(function () { try { vestirTalla(); }'),
          isTrue,
          reason: 'El vestido se re-afirma cada 500 ms (React puede '
              'borrar la clase: vuelve antes de notarse).');
    });
  });

  group('G · LA PRIMERA FOTO, SIN PARPADEO', () {
    test('resplandor de brasa + entrada fundida', () {
      expect(r110.contains('radial-gradient(circle at 50% 38%'), isTrue,
          reason: 'La PRIMERA foto también tiene defensa: un '
              'resplandor cálido sostiene el hueco (no un negro '
              'roto).');
      expect(
          r110.contains("im.style.transition = 'opacity .14s ease-out'"),
          isTrue,
          reason: 'La foto ENTRA fundida (140 ms).');
      expect(r110.contains('revelar'), isTrue,
          reason: 'El reveal llega con el decode REAL.');
    });
  });
}
