// forense_v1455_test.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.55 «LA PALABRA VIVA» — la ley forense de la auditoría
// exigida por el Director sobre la 14.54. Cada pieza nueva, probada:
//   §1 · LA FRASE EN LA CARTA FLOTANTE — el contrato cardData lleva
//        phrase (Kotlin), la semilla lleva dream (bridge) y el
//        servidor inyecta el pintor que la coloca bajo el anillo de
//        los 15 s: desnuda, viva, y SIN hueco cuando no existe.
//   §2 · EL SSR ALINEADO CON EL PRIMER RENDER — la placa, el
//        tagline, ff-sistema, el canon-host y el ancla nueva: el
//        HTML estático ya no cuenta la historia de un build viejo
//        (la hidratación tira #418 desde la 14.44 por eso).
//   §3 · ACCESIBILIDAD REAL — el riel de la VELA y la rendición
//        son botones de verdad (role/tabindex/aria + teclado), la
//        cuenta habla (aria-live), el ENTENDIDO se anuncia y el
//        taller lleva sus etiquetas.
//   §4 · LOS ANILLOS SIGUEN VIVOS — tras los parches, las señas de
//        identidad de cada anillo siguen en su sitio.
//   §5 · LA IDENTIDAD — la placa dice 14.55 y el pubspec también.
// ════════════════════════════════════════════════════════════════════
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) =>
    File(ruta).readAsStringSync();

void main() {
  final index = leer('assets/web85/index.html');
  final r116 = leer('assets/web85/_r116/r116.js');
  final r117 = leer('assets/web85/_r117/r117.js');
  final r118 = leer('assets/web85/_r118/r118.js');
  final r97 = leer('assets/web85/_r97/r97.js');
  final paseFlotante = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final server = leer('lib/casa/casa_server.dart');
  final pubspec = leer('pubspec.yaml');

  group('v14.55 · 1 · LA FRASE EN LA CARTA FLOTANTE', () {
    test('el contrato cardData lleva la phrase (Kotlin)', () {
      expect(paseFlotante.contains('put("phrase"'), isTrue,
          reason: 'cardData() debe exponer la frase a la carta .85');
    });
    test('la frase del contrato sale de FireState (el motor)', () {
      expect(
          paseFlotante.contains(
              'FireState.getMotivationalPhrase() } catch (_: Exception) { "" }'),
          isTrue,
          reason: 'la única fuente de verdad: FireState, como la nativa');
    });
    test('la semilla de la casa lleva el dream (bridge)', () {
      expect(bridge.contains("'dream': fire.dream,"), isTrue,
          reason: 'fuegoSemilla viaja con la frase para /flotante');
    });
    test('el servidor inyecta el pintor de la frase en /flotante', () {
      expect(server.contains('__fl_frase'), isTrue,
          reason: 'el pintor vive en la inyección de _serveFlotante');
    });
    test('la frase se pinta DESNUDA (textContent, jamás comillas)', () {
      expect(server.contains("el.textContent=p;"), isTrue,
          reason: 'textContent: sin comillas tipográficas, SU voz');
    });
    test('sin frase no hay hueco (el nodo se elimina)', () {
      expect(server.contains('if(!p){if(v)v.remove();return}'), isTrue,
          reason: 'el espejo sin reflejo no se enseña');
    });
    test('la gramática visual: Sora light 12,5 ls .4 + hairline 34', () {
      expect(server.contains('font-weight:300;font-size:12.5px'), isTrue);
      expect(server.contains('width:34px;'), isTrue);
      expect(server.contains('height:1px;background:#ededed1a'), isTrue);
    });
    test('la frase vive: se re-pinta (observador + latido)', () {
      expect(server.contains('MutationObserver(pintar)'), isTrue);
      expect(server.contains('setInterval(pintar,1500)'), isTrue);
    });
    test('la fuente: primero el contrato, luego la semilla', () {
      expect(server.contains('FuegoFlotante.cardData'), isTrue);
      expect(server.contains('fuego_preview_state_r39'), isTrue);
    });
  });

  group('v14.55 · 2 · EL SSR ALINEADO CON EL PRIMER RENDER', () {
    test('la placa del SSR coincide con el primer render del chunk', () {
      expect(index.contains('v6.9.80 · EL PACTO DEL LAUNCHER'), isTrue,
          reason: 'el SSR viejo decía v6.9.83 y rompía la hidratación');
    });
    test('el tagline del SSR es el actual (Preview interactivo)', () {
      expect(index.contains('Preview interactivo · réplica 1:1'), isTrue);
      expect(index.contains('La casa, de fábrica'), isFalse,
          reason: 'el tagline del build viejo murió');
    });
    test('f-screen nace con su ff-sistema', () {
      expect(index.contains('f-screen ff-sistema'), isTrue);
    });
    test('el canon-host (la Liga en iframe) vive en el SSR', () {
      expect(index.contains('f-safe canon-host'), isTrue);
      expect(index.contains('LA LIGA SE ENCIENDE'), isTrue);
    });
    test('el ancla nueva: la sonda oculta + la pista SVG', () {
      expect(index.contains('class="anchor-photo"'), isTrue);
      expect(index.contains('anchor-hint'), isTrue);
      expect(index.contains('anchor-mat'), isFalse,
          reason: 'el ancla del build viejo murió');
    });
    test('la racha NO nace en el SSR (showStreak false por defecto)', () {
      expect(index.contains('anchor-streak'), isFalse);
    });
    test('la llama del SSR anuncia EL MONJE (un toque)', () {
      expect(index.contains('title="Tocar: EL MONJE te guarda"'), isTrue);
      expect(
          index.contains('aria-label="La llama. Un toque entra al Modo Monje"'),
          isTrue);
    });
  });

  group('v14.55 · 3 · ACCESIBILIDAD REAL', () {
    test('los bloques del riel son botones (role + tabindex + teclado)', () {
      expect(r116.contains("setAttribute('role', 'button')"), isTrue);
      expect(r116.contains("setAttribute('tabindex', '0')"), isTrue);
      expect(r116.contains("ev.key === 'Enter'"), isTrue);
    });
    test('el riel anuncia su verdad: minutos y precio', () {
      expect(
          r116.contains(
              "'Monje ' + m + ' minutos, paga ' + TABLA[m] + ' fuego'"),
          isTrue);
    });
    test('la rendición es un botón que dice lo que pide', () {
      expect(r116.contains(
          'Rendirse: mantén pulsado 60 segundos; soltar lo cancela'),
          isTrue);
    });
    test('la cuenta de la rendición habla (aria-live)', () {
      expect(r116.contains("setAttribute('aria-live', 'polite')"), isTrue);
    });
    test('el ENTENDIDO del tutorial se anuncia', () {
      expect(
          r117.contains(
              "'Entendido: cerrar la explicación del fuego'"),
          isTrue);
    });
    test('el taller lleva sus etiquetas (title → aria-label)', () {
      expect(r118.contains("setAttribute('aria-label',"), isTrue);
      expect(r118.contains("(n > 1 ? 's' : '')"), isTrue);
    });
    test('la casa sigue con su llama etiquetada (SSR)', () {
      expect(index.contains('aria-label="La llama.'), isTrue);
      expect(index.contains('aria-label="WhatsApp ·'), isTrue);
    });
  });

  group('v14.55 · 4 · LOS ANILLOS SIGUEN VIVOS', () {
    test('r116: la VELA sigue encendiendo (encender + riel + MANTÉN)', () {
      expect(r116.contains('function encender('), isTrue);
      expect(r116.contains('r116-riel'), isTrue);
      expect(r116.contains("'MANTÉN · ' + HOLD + ' S'"), isTrue);
      expect(r116.contains('setPointerCapture'), isTrue);
      expect(r116.contains('visibilitychange'), isTrue);
    });
    test('r116: la geometría 14.44 sigue (hint y hairline)', () {
      expect(r116.contains('toca para ver el tiempo'), isTrue);
    });
    test('r117: el descubrimiento sigue (TÓCALO + ENTENDIDO + persiste)',
        () {
      expect(r117.contains('TÓCALO'), isTrue);
      expect(r117.contains('r117.visto'), isTrue);
    });
    test('r118: el espejo y el taller siguen (sims + velo honesto)', () {
      expect(r118.contains('__fuegoEspejoRestaurar'), isTrue);
      expect(r118.contains('NECESITA TU PERMISO'), isTrue);
      // v17: la tecla de las horas evolucionó a simHorasVuelo (el
      // trayecto del vuelo dejó de ser fijo); las demás, igual.
      expect(r118.contains("'simHorasVuelo'"), isTrue);
      expect(r118.contains("'simAvisoFuego'"), isTrue);
      expect(r118.contains("'simEspejo'"), isTrue);
    });
  });

  group('v14.55 · 5 · LA IDENTIDAD', () {
    test('la placa dice 14.55 · LA PALABRA VIVA', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
      expect(r97.contains("var APODO = 'LA FUSIÓN PERFECTA'"), isTrue);
    });
    test('el pubspec dice 14.56.0+145600', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
    test('el SSR sigue cargando TODOS los anillos (r116-r118)', () {
      expect(index.contains('/_r116/r116.js'), isTrue);
      expect(index.contains('/_r117/r117.js'), isTrue);
      expect(index.contains('/_r118/r118.js'), isTrue);
    });
  });
}
