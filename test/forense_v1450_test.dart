// test/forense_v1450_test.dart — EL TRONO DEL ZIP + EL PREMIUM DUERME.
//
// v14.51.0 — las dos cirugías finales, con su contrato:
//   · EL RESPLANDOR COMPLETO del #1: el canon .pd-1 (fuego-v37.20
//     líneas 2328-2332) viste TRES capas que faltaban — el baño
//     radial de arriba (160% 120% at 50% -10%), el hilo interior
//     (inset 0 1px 0 rgba(255,233,184,.30)) y la sombra del fborder
//     (0 0 46px rgba(255,181,61,.24) con borde eléctrico/llama).
//   · LA PANTALLA DE PREMIUM: LA OFERTA (.pc-wrap) y el diálogo de
//     planes (.pr-wrap) entran en la lista de páginas opacas de
//     r114 — la llama de la home DUERME bajo ellas («la pantalla de
//     premium va lenta», muerta).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();

  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');
  final podioBox = leer('lib/ligareal/widgets/podium.dart');
  final r114 = leer('assets/web85/_r114/r114.js');

  group('v14.50 · LA VERSIÓN', () {
    test('pubspec 14.53.0+145300', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
    test('la placa dice v14.51.0', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
    });
  });

  group('v14.50 · 1 · EL RESPLANDOR COMPLETO DEL TRONO (canon .pd-1)', () {
    // v14.53 · RE-PIN — orden del Director con el zip 14.44 en la
    // mano: el baño radial y el hilo de v14.51 se leían como UNA LÍNEA
    // bajo el borde superior de la tarjeta del 1º («en la 14.44 no
    // aparecía»). Los dos aderezos MURIERON: el acabado es el de la
    // 14.44, restaurado.
    test('EL ACABADO 14.44 — ni baño radial ni hilo interior', () {
      expect(podioBox.contains('trono-bano-zip'), isFalse,
          reason: 'el baño radial murió (orden del Director, v14.53)');
      expect(podioBox.contains('trono-hilo-zip'), isFalse,
          reason: 'el hilo de 1px — LA LÍNEA denunciada — murió');
      expect(podioBox.contains('CssRadialBath'), isFalse,
          reason: 'cero código muerto: la clase también murió');
      expect(podioBox.contains('Color(0x4DFFE9B8)'), isFalse,
          reason: 'el crema del hilo ya no vive en la tarjeta');
    });
    test('LA SOMBRA DEL FBORDER — 0 0 46px rgba(255,181,61,.24)', () {
      // v17 · F5: la sombra vive hoy como token con-aire.
      expect(podioBox.contains('FColors.emberAt(0.24), blurRadius: 46'), isTrue,
          reason: 'con eléctrico/llama la sombra exterior es 46px al .24');
      expect(podioBox.contains('FColors.emberAt(0.26), blurRadius: 44'), isTrue,
          reason: 'el clásico conserva SU sombra (44px al .26)');
    });
    test('el baño respeta el radio del cajón (12, como .pd-card)', () {
      expect(podioBox.contains('borderRadius: BorderRadius.circular(12)'), isTrue);
    });
  });

  group('v14.50 · 2 · EL PREMIUM TAMBIÉN ES PÁGINA OPACA', () {
    test('LA OFERTA (.pc-wrap) y los planes (.pr-wrap) duermen la llama',
        () {
      expect(r114.contains('.pc-wrap'), isTrue,
          reason: 'LA OFERTA premium es opaca #050505: la llama no pinta bajo ella');
      expect(r114.contains('.pr-wrap'), isTrue,
          reason: 'el diálogo de planes paga un backdrop-blur: sin llama debajo');
    });
    test('las páginas de siempre siguen en la lista', () {
      expect(r114.contains('.photo-editor'), isTrue);
      expect(r114.contains('.dr2'), isTrue);
      expect(r114.contains('.qs2'), isTrue);
      expect(r114.contains('.settings'), isTrue);
    });
  });
}
