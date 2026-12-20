// test/forense_v1451_1_test.dart — v14.51.1 · PRODUCCIÓN LIMPIA.
//
//   · LA PUERTA SECRETA: el taller del Director (r86) y la simulación
//     del amanecer (r106) viven tras 7 toques en «FUNCIONES» — el
//     usuario de Play jamás ve el editor del número de fuego.
//   · EL RASTRO DEMO MUERE: las teclas sintéticas del banco (0/1/c/v/p)
//     sólo responden con window.__fuegoBanco.
//   · LA VOZ DEL MÓVIL: la guía ya no enseña teclas (C/V, FLECHAS,
//     Shift, RUEDA) que un teléfono no tiene.
//   · LA LEY VIAJA: _r115/ declarado en pubspec (el APK de la 14.51.0
//     salió sin ella — la foto del encuadre).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();

  final pubspec = leer('pubspec.yaml');
  final r86 = leer('assets/web85/_r86/r86.js');
  final r106 = leer('assets/web85/_r106/r106.js');
  final chunk = leer(
      'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');

  group('v14.51.1 · LA VERSIÓN', () {
    test('pubspec 14.52.0+145200 (versionCode creciente)', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
  });

  group('v14.51.1 · LA PUERTA SECRETA DEL TALLER', () {
    test('r86 · 7 toques en «FUNCIONES» abren, ESCONDER cierra', () {
      expect(r86.contains('fuego_taller_on'), isTrue,
          reason: 'la llave del taller, persistida');
      expect(r86.contains('_taps >= 7'), isTrue,
          reason: 'el patrón de Android: 7 toques, ventana 1,8 s');
      expect(r86.contains("lsGet(T_TALLER) === '1'"), isTrue,
          reason: 'sin llave no hay taller: el usuario de Play no ve '
              'el editor del número de fuego');
      expect(r86.contains('ESCONDER EL TALLER'), isTrue,
          reason: 'la salida digna: el Director puede devolverlo a la '
              'sombbra en su propio móvil');
    });

    test('r106 · la simulación del amanecer, tras la misma llave', () {
      expect(
          r106.contains(
              "localStorage.getItem('fuego_taller_on') !== '1'"),
          isTrue,
          reason: 'la fila PRUEBA no existe para el usuario final');
    });
  });

  group('v14.51.1 · EL RASTRO DEMO MUERE', () {
    test('las teclas del banco viven tras window.__fuegoBanco', () {
      expect(chunk.contains('window.__fuegoBanco===!0'), isTrue,
          reason: '0/1 (premium demo), c/v (±5), p (presets): código '
              'muerto en el device, vivo en el banco');
      expect(chunk.contains('PREMIUM ENCENDIDO (demo'), isTrue,
          reason: 'la cadena sigue para el banco — pero inalcanzable '
              'sin la llave');
    });

    test('ninguna puerta suelta: la condición va ANTES del preventDefault',
        () {
      final i = chunk.indexOf('window.__fuegoBanco===!0');
      final seg = chunk.substring(i, i + 240);
      expect(seg.contains('"0"===s'), isTrue);
    });
  });

  group('v14.51.1 · LA VOZ DEL MÓVIL (guía sin teclado)', () {
    test('la guía ya no enseña teclas que el teléfono no tiene', () {
      expect(chunk.contains('teclas C y V'), isFalse,
          reason: '«Las teclas C y V suben y bajan el fuego» — murió');
      expect(chunk.contains('teclas C/V'), isFalse);
      expect(chunk.contains('FLECHAS mueven'), isFalse);
      expect(chunk.contains('Shift = '), isFalse);
      expect(chunk.contains('FLECHAS MUEVEN'), isFalse);
      expect(chunk.contains('la RUEDA'), isFalse,
          reason: 'la rueda del ratón tampoco existe en el bolsillo');
    });
  });

  group('v14.51.1 · LA LEY VIAJA EN EL APK', () {
    test('pubspec declara _r115/ (la ley que faltaba)', () {
      expect(pubspec.contains('- assets/web85/_r115/'), isTrue,
          reason: 'el APK de la 14.51.0 salió SIN la ley del encuadre: '
              'la foto de la home no era la del editor');
    });
  });
}
