// test/forense_v1445_test.dart — LA VACUNA DEL TOQUE MAESTRO.
//
// v14.46.0 — las seis leyes nuevas del Director, cada una con su
// contrato y su causa raíz: el teclado abre con la PÁGINA del cajón
// (la hoja sigue con su ley r99 y manda sobre la página), la foto
// del encuadre jamás enseña el negro (decodificador por delante +
// la foto de abajo), CADA toque vibra de verdad (el WebView no
// ejecuta navigator.vibrate: el canal FuegoVibra viaja al Vibrator
// nativo), la talla de la palabra del cajón se elige en AJUSTES
// (palabra del cajón 14 px o como las cuatro 16,5 px), y la casa y
// su fuego VUELVEN de verdad (botones de vuelta reales en cadena +
// el swipe de la página viva con la receta exacta del tour).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();
  bool existe(String rel) => File('$raiz/$rel').existsSync();

  final index = leer('assets/web85/index.html');
  final pubspec = leer('pubspec.yaml');
  final r110 = leer('assets/web85/_r110/r110.js');
  final r110css = leer('assets/web85/_r110/r110.css');
  final r97 = leer('assets/web85/_r97/r97.js');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final telar = leer('assets/web85/__telar.js');

  group('LA CASA ES LA v14.46.0', () {
    test('pubspec y placa dicen la verdad de la versión', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue,
          reason: 'La versión del paquete.');
      expect(r97.contains("var VERSION = 'v14.62.0';"), isTrue,
          reason: 'La placa de AJUSTES.');
      expect(r97.contains("var APODO = 'LA FUSIÓN PERFECTA';"), isTrue,
          reason: 'El apodo de la placa (v14.46).');
    });

    test('la ruta r110 viaja: archivos, index y pubspec', () {
      expect(existe('assets/web85/_r110/r110.js'), isTrue);
      expect(existe('assets/web85/_r110/r110.css'), isTrue);
      expect(index.contains('/_r110/r110.css?v=r110'), isTrue,
          reason: 'El vestido carga con la casa.');
      expect(index.contains('/_r110/r110.js?v=r110'), isTrue,
          reason: 'La ley carga con la casa.');
      // r110 vive DESPUÉS de r109 (y del telar): sus overrides ganan.
      expect(index.indexOf('/_r110/r110.js') > index.indexOf('/_r109/r109.js'),
          isTrue,
          reason: 'El orden de carga: r110 manda sobre el telar.');
      expect(pubspec.contains('assets/web85/_r110/'), isTrue,
          reason: 'Dentro del APK.');
    });
  });

  group('1 · EL TECLADO DE VERDAD (la PÁGINA del cajón)', () {
    test('el swipe abre el teclado: la página .dr2, no sólo la hoja', () {
      expect(r110.contains(".dr2 .dr-search input"), isTrue,
          reason: 'La ley busca el buscador de la PÁGINA que el swipe '
              'abre (la denuncia: «el teclado no sube al swipear»).');
      expect(r110.contains('.dr2'), isTrue);
    });

    test('la hoja manda sobre la página (la ley r99, intacta)', () {
      expect(r110.contains("hoja && hoja.isConnected"), isTrue,
          reason: 'La precedencia: si la hoja de acciones vive sobre la '
              'página, SU buscador es el que se enfoca.');
      expect(telar.contains('.dr-sheet .dr-search input') ||
          leer('assets/web85/_r99/r99.js').contains('.dr-search input'),
          isTrue,
          reason: 'La ley r99 (la hoja) sigue viva.');
    });

    test('el tour manda: el foco calla con __fuegoTourVivo', () {
      expect(r110.contains('__fuegoTourVivo'), isTrue,
          reason: '«menos en el tour spotlight» — el tour manda.');
    });
  });

  group('2 · LA FOTO SIN NEGRO (el encuadre que sí se ve)', () {
    test('el decodificador va por delante del guardado', () {
      expect(
          r110.contains("Storage.prototype.setItem = function (k, v)"),
          isTrue,
          reason: 'El guardián intercepta el guardado del estado.');
      expect(r110.contains("im.decoding = 'sync';"), isTrue,
          reason: 'La foto NUEVA se decodifica ANTES de que React '
              're-nazca la home (la cura del negro).');
    });

    test('la foto de abajo sostiene el recorte mientras decodifica', () {
      expect(r110.contains('.anchor-mat img, .anchor-photo img'), isTrue,
          reason: 'Los dos anclas del encuadre.');
      expect(r110.contains("backgroundImage = 'url(\"' + base + '\""),
          isTrue,
          reason: 'El FONDO del img es la foto anterior: jamás hay '
              'hueco negro.');
      expect(r110.contains("el.style.backgroundImage = '';"), isTrue,
          reason: '…y cuando decode() —el decode de VERDAD— resuelve, '
              'el fondo se retira.');
    });
  });

  group('3 · LA VIBRACIÓN DE VERDAD (FuegoVibra → el Vibrator)', () {
    test('navigator.vibrate viaja al canal nativo', () {
      expect(r110.contains('window.FuegoVibra.postMessage'), isTrue,
          reason: 'El puente: el WebView NO ejecuta navigator.vibrate; '
              'cada toque viaja al motor.');
      expect(r110.contains('navigator.vibrate = function (p)'), isTrue,
          reason: 'La ley global que reescribe la API muerta.');
    });

    test('el toque universal vibra y el tour calla', () {
      expect(r110.contains('pointerdown'), isTrue,
          reason: 'La ley escucha el toque de verdad.');
      expect(r110.contains('if (!ev.isTrusted) return;'), isTrue,
          reason: 'Los gestos sintéticos del tour NO vibran.');
      expect(r110.contains('vibra(5)'), isTrue,
          reason: '5 ms: el toque, no el estruendo.');
    });

    test('el canal vive en el motor Flutter y llama al Vibrator', () {
      expect(casaViva.contains("'FuegoVibra'"), isTrue,
          reason: 'El JavascriptChannel de la vibración.');
      expect(casaViva.contains('HapticService.pattern([0, ms])'), isTrue,
          reason: 'Llega al Vibrator nativo (vibratePattern) — la '
              'vibración de verdad, no la API callada del WebView.');
    });
  });

  group('4 · EL TAMAÑO DEL CAJÓN (la palabra, como las cuatro)', () {
    test('la caja vive en VISUAL, junto a «Las cuatro en la home» (v14.46)', () {
      expect(r110.contains('El tamaño de las apps'), isTrue,
          reason: 'La caja nueva en AJUSTES.');
      // v14.46 · ORDEN DEL DIRECTOR: «esa opción… esté en visual, ya
      // que es una cosa visual, no en funciones».
      expect(r110.contains("indexOf('Las cuatro en la home') === 0"), isTrue,
          reason: 'Su familia de verdad: la talla que imita (VISUAL).');
      expect(r110.contains("querySelectorAll('.st-box')"), isTrue,
          reason: 'Busca las cajas de la página viva.');
      expect(r110.contains('EL ORIGINAL'), isTrue,
          reason: 'Los chips dicen lo que son: EL ORIGINAL / COMO LAS '
              'CUATRO.');
      expect(r110.contains('COMO LAS CUATRO'), isTrue);
    });

    test('se persiste y viste al instante', () {
      expect(r110.contains("localStorage.setItem(K, v)"), isTrue,
          reason: 'La elección persiste.');
      expect(r110.contains("classList.toggle('r110-talla-home', home)"),
          isTrue,
          reason: 'La clase global que viste la palabra al instante.');
    });

    test('la talla de la home es la de las cuatro (16,5 px, peso 300)',
        () {
      expect(r110css.contains('font-size: 16.5px !important'), isTrue,
          reason: 'La talla exacta de .fav-row .label (las cuatro de '
              'la home) — v14.46: con important, NADIE la calla.');
      expect(r110css.contains('font-weight: 300 !important'), isTrue,
          reason: 'El peso de las cuatro, no el del cajón (400).');
      expect(r110css.contains('.r110-talla-home .dr-row:not(.picker) .label'),
          isTrue,
          reason: 'SÓLO la palabra del cajón cambia — nada más.');
    });
  });

  group('5+6 · LA CASA Y SU FUEGO VUELVEN DE VERDAD', () {
    test('los botones de vuelta REALES, en cadena', () {
      expect(r110.contains('[aria-label="Volver a la home"]'), isTrue,
          reason: 'La puerta primera: los botones que dicen «Volver a '
              'la home» (la .44 clickaba un botón del panel oculto).');
      expect(r110.contains('.dr-back'), isTrue);
      expect(r110.contains('.ef-back'), isTrue,
          reason: 'El encuadre también vuelve.');
      expect(r110.contains('.st-bar-back'), isTrue,
          reason: 'Las hijas de ajustes suben su piso.');
      expect(r110.contains('vivos < 5'), isTrue,
          reason: 'La cadena: una vuelta por piso, hasta la home.');
    });

    test('el swipe de la página viva (la receta exacta del tour)', () {
      expect(r110.contains('new Touch('), isTrue,
          reason: 'PointerEvent + TouchEvent por pares (la receta del '
              'tour nativo, que ya funciona).');
      expect(r110.contains('requestAnimationFrame(paso)'), isTrue,
          reason: '16 pasos al ritmo del frame.');
      expect(r110.contains(".f-safe.dr2, .f-safe.qs2, .f-safe.ef-film"),
          isTrue,
          reason: 'El swipe cae sobre la página VIVA.');
      expect(r110.contains("el.classList.contains('qs2')"), isTrue,
          reason: 'La búsqueda vuelve hacia ABAJO (su ley), no en '
              'horizontal.');
    });

    test('el mapa de deep-links aprende la puerta nueva', () {
      expect(r110.contains("dest === 'home' || dest === 'casa'"), isTrue,
          reason: "__FuegoNav('home') delega en la vuelta de verdad.");
      expect(r110.contains('navViejo ? navViejo(dest) : null'), isTrue,
          reason: 'El resto de destinos, su camino de siempre.');
    });

    test('la casa ya no clicka el botón del panel oculto', () {
      expect(r110.contains('.fp-panel button'), isFalse,
          reason: 'La puerta vieja murió: en el móvil real ese botón '
              'está oculto y sin handler — la casa JAMÁS volvía.');
    });
  });
}
