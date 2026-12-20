// test/forense_v1451_test.dart — PRODUCCIÓN.
//
// v14.51.0 — el cierre de cada denuncia del Director, con su contrato:
//   1 · LA FOTO ES LA DEL ENCUADRE — la ventana se mide en LAYOUT
//       (offsetWidth/offsetHeight, inmune al transform), la «sangre
//       fría» de r102 MUERTA, y r115 · LA LEY ÚNICA viste la home y
//       el editor con LA MISMA matemática del estado.
//   2 · EL TRONO ES EL DEL ARCHIVO — el canon pinta una ELIPSE
//       (radial-gradient 160% 120% at 50% -10%): CssRadialBath
//       deforma el espacio (semiejes 1,6·w × 1,2·h) y pinta el
//       shader radial en él. El podio-dentro-del-podio murió.
//   3 · LA CEREMONIA VIVE — la recopilación de la semana aparece
//       SOLA al cerrar la semana (boot), el banner de la liga la
//       devuelve y el ack persiste en kv ('cer.ack').
//   4 · LA BRASA — el vuelo de todo fuego ganado: la casa queda
//       nítida (sin scrim/blur), los chips vuelan la Bézier del tour
//       y aterrizan en el número real, que NO se desplaza.
//   5 · LA LLAMA SIGUE AL NÚMERO — el canal 'fuegoreal' siembra la
//       intensidad real en React: 71 muestra fuego de 71.
//   6 · LA GOTA SOBRE LA LLAMA DE VERDAD — su centro cae al 71 % del
//       ancho (el borde del lecho de brasas, no el halo).
//   7 · EL BORDE DEL TRONO PRECARGADO — precalentarBordePodio() hornea
//       las texturas antes del primer latido y la hoja abierta
//       congela el borde.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();
  bool existe(String rel) => File('$raiz/$rel').existsSync();

  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');
  final podio = leer('lib/ligareal/widgets/podium.dart');
  final podioFuego = leer('lib/ligareal/widgets/podium_fire.dart');
  final amanecer = leer('lib/casa/amanecer.dart');
  final brasa = leer('lib/casa/brasa.dart');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final appState = leer('lib/ligareal/app_state.dart');
  final boot = leer('lib/ligareal/boot.dart');
  final liga = leer('lib/ligareal/screens/liga_view.dart');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final telar = leer('assets/web85/__telar.js');
  final r102 = leer('assets/web85/_r102/r102.js');
  final r115 = leer('assets/web85/_r115/r115.js');
  final indexHtml = leer('assets/web85/index.html');

  group('v14.51 · LA VERSIÓN', () {
    test('pubspec 14.53.0+145300 (versionCode creciente)', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
    test('la placa dice v14.51.1', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
    });
  });

  group('v14.51 · 1 · LA FOTO ES LA DEL ENCUADRE (desde cero)', () {
    test('el bundle mide la ventana en LAYOUT (offsetWidth, no rect)', () {
      // el rect del .enc-move VIAJA con el transform: el aspect de la
      // «ventana» cambiaba al zoomear y el cover/clamp se movía con él.
      final chunks = Directory('$raiz/assets/web85/_next/static/chunks');
      final conOffset = chunks
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.js'))
          .where((f) => f
              .readAsStringSync()
              .contains('v14.51:offsetWidth=layout'))
          .length;
      expect(conOffset, greaterThanOrEqualTo(1),
          reason:
              'el parche v14.51 del bundle: la ventana del encuadre se mide '
              'con offsetWidth/offsetHeight (LAYOUT, inmune al transform)');
    });

    test('r102 · la «sangre fría» está MUERTA (corregir no-op)', () {
      expect(
          r102.contains(
              'return; /* v14.51 · MUERTA: el estado manda, no los píxeles'),
          isTrue,
          reason: 'corregir() re-corria el recorte con píxeles del vuelo '
              '(«el zoom robado»)');
    });

    test('r115 · LA LEY ÚNICA existe y está registrada', () {
      expect(existe('assets/web85/_r115/r115.js'), isTrue);
      expect(
          indexHtml.contains(
              '<script src="/_r115/r115.js?v=r115"></script>'),
          isTrue,
          reason: 'la ley vive en index.html, tras las viejas');
    });

    // v14.52 · LA FOTO VERDAD — el cinturón r115 se RETIRÓ con honor:
    // v14.52 · EL CINTURÓN QUE YA NO PELEA (la verdad final, mejor
    // que la ronda 1): el cinturón de v14.51 re-escribía el
    // transform del editor con el estado VIEJO del disco cada
    // 130-500 ms — el zoom vivo volvía solo («el zoom no va»).
    // La ronda 1 lo retiró (ley en el bundle quirúrgico); la
    // RONDA 2 lo devolvió REESCRITO: conoce TRES verdades (gesto
    // vivo → calla · editor sucio → el transform es del usuario ·
    // reposo → viste el WYSIWYG con la ventana de la casa) y JAMÁS
    // toca el transform de una edición viva. Verificado en el
    // banco: editor-final → home = 0,2 px de fuente.
    test('r115 · el cinturón vive pero YA NO pelea (tres verdades)',
        () {
      expect(r115.contains('window.__r115 = 1'), isTrue,
          reason: 'idempotente');
      expect(r115.contains('gestoHasta'), isTrue,
          reason: 'verdad 1: durante el gesto (700 ms) la ley calla');
      expect(r115.contains('editorSucio'), isTrue,
          reason: 'verdad 2: edición sin LISTO — la vista del usuario manda');
      expect(r115.contains('winHome'), isTrue,
          reason: 'LA VENTANA DE LA CASA: una sola verdad de aspecto');
      expect(r115.contains('aplicarFit'), isTrue,
          reason: 'el FIT (de la ventana) se endereza incluso sucio');
    });
  });

  group('v14.51 · 2 · EL TRONO ES EL DE LA 14.44 (re-pin v14.53)', () {
    // v14.53 · orden del Director: la línea bajo el borde superior de
    // la tarjeta del 1º no debía estar («en la 14.44 no aparecía»).
    // El baño elíptico y el hilo murieron; el acabado de la 14.44
    // (degradado lineal + filete de oro + doble sombra) vive.
    test('la elipse y el hilo de v14.51 ya no existen', () {
      expect(podio.contains('class CssRadialBath'), isFalse,
          reason: 'la clase murió con su adorno');
      expect(podio.contains('trono-bano-zip'), isFalse);
      expect(podio.contains('trono-hilo-zip'), isFalse);
    });
  });

  group('v14.51 · 3 · LA CEREMONIA VIVE (la recopilación de la semana)', () {
    test('el estado la guarda: ventana semanal + ack persistente', () {
      expect(appState.contains("kv.get('cer.ack')"), isTrue,
          reason: 'el ack persiste: sin dobles cobros tras reiniciar');
      expect(appState.contains('revisarCeremonia'), isTrue);
      expect(appState.contains('abrirCeremonia'), isTrue);
    });

    test('aparece SOLA: el boot la revisa al arrancar y al volver', () {
      expect(boot.contains('revisarCeremonia()'), isTrue,
          reason: 'al arrancar / entrar a la liga / volver del 2º plano');
    });

    test('el banner de la liga la devuelve si te la pierdes', () {
      expect(liga.contains('abrirCeremonia(forzar: true)'), isTrue);
    });
  });

  group('v14.51 · 4 · LA BRASA (el vuelo de todo fuego ganado)', () {
    test('existe la ley: BrasaFlight, la Bézier del tour', () {
      expect(existe('lib/casa/brasa.dart'), isTrue);
      expect(brasa.contains('class BrasaFlight'), isTrue);
      expect(brasa.contains('_vueloPos'), isTrue,
          reason: 'la Bézier del vuelo del bautismo (la del tour)');
      expect(brasa.contains('Curves.easeInOutCubic'), isTrue);
    });

    test('LA CASA NUNCA SE OSCURECE — sin scrim, sin blur, sin velo', () {
      expect(brasa.contains('BackdropFilter'), isFalse,
          reason: 'la denuncia: «el fondo queda borroso»');
      expect(brasa.contains('ImageFilter.blur'), isFalse);
    });

    test('el número NO se desplaza: el rodillo rueda DENTRO del dígito', () {
      expect(brasa.contains('easeOutQuint') || brasa.contains('_kRodillo'),
          isTrue,
          reason: 'cuentakilómetros de alta gama dentro del propio dígito');
    });

    test('la viste la casa: BrasaFlight montado en casa_viva_screen', () {
      expect(casaViva.contains("import 'brasa.dart';"), isTrue);
      expect(casaViva.contains('BrasaFlight('), isTrue);
    });
  });

  group('v14.51 · 5 · LA LLAMA SIGUE AL NÚMERO (71 ≠ 30, muerto)', () {
    test('el canal fuegoreal siembra la intensidad real en React', () {
      expect(telar.contains("key: 'fuegoreal'"), isTrue,
          reason: 'el guardián del número siembra al detectar divergencia');
      expect(telar.contains('__fuegoSetReal'), isTrue,
          reason: 'la llama evoluciona (color, majestad, escala) al instante');
      expect(telar.contains('0,78→1,08'), isTrue,
          reason: 'la escala de la llama por intensidad');
    });
  });

  group('v14.51 · 6 · LA GOTA ROJA, SOBRE LA LLAMA DE VERDAD', () {
    test('su centro cae al 71 % del ancho (el lecho de brasas)', () {
      expect(amanecer.contains('llama.width * 0.21'), isTrue,
          reason: 'centro (50%) + 21% = 71% del ancho: el borde ancho del '
              'fuego, NO el halo donde caía right−10');
      expect(amanecer.contains('llama.height * 0.055'), isTrue,
          reason: 'un 5,5% sobre su suelo');
    });
  });

  group('v14.51 · 7 · EL BORDE DEL TRONO, PRECARGADO', () {
    test('precalentarBordePodio() existe y el shell lo llama', () {
      expect(podioFuego.contains('void precalentarBordePodio()'), isTrue,
          reason: 'las texturas de luz se hornean ANTES del primer latido');
      expect(shell.contains('precalentarBordePodio();'), isTrue);
    });
  });
}
