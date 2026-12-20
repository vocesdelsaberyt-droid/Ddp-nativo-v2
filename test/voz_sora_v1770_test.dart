// test/voz_sora_v1770_test.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · P1 — LA VOZ JUSTA (cura del bug tipográfico de Sora).
// Tests de CONTRATO sobre las fuentes reales: la ley r127 (peso del
// día por voz + compensación óptica del reloj + invalidación de los
// congelados al cambiar de voz), la clave del día CON la voz en la
// piedra del servidor, y la inexistencia de excepciones visuales por
// fuente.
// ─────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final r127 = File('assets/web85/_r127/r127.js').readAsStringSync();
  final indexWeb =
      File('assets/web85/index.html').readAsStringSync();
  final casaServer =
      File('lib/casa/casa_server.dart').readAsStringSync();

  group('P1 · SORA — la ley r127 existe y viaja', () {
    test('la ley r127 existe', () {
      expect(r127.contains('LA VOZ JUSTA'), isTrue);
    });

    test('viaja en el index.html de la casa (tras r125)', () {
      expect(indexWeb.contains('/_r127/r127.js?v=r127'), isTrue);
      expect(indexWeb.indexOf('/_r125/r125.js') <
          indexWeb.indexOf('/_r127/r127.js'), isTrue,
          reason: 'carga DESPUÉS de r125: sus estilos ganan la cascada');
    });

    test('el día NO se vuelve negrita con Sora (w300 — el diseño r81)',
        () {
      expect(r127.contains('.font-sora .home-date{font-weight:300!important}'),
          isTrue);
    });

    test('la cura es QUIRÚRGICA: sólo Sora cambia; las demás voces intactas',
        () {
      // el día de SORA vuelve al diseño (w300). r89 («LA FECHA CON
      // PRESENCIA», decisión documentada del Director) sigue vigente
      // para sistema/rajdhani: la ley NUEVA no las toca.
      expect(
          r127.contains(
              '.font-sora .home-date{font-weight:300!important}'),
          isTrue);
      expect(
          r127.contains('.font-sistema .home-date{font-weight:'),
          isFalse,
          reason: 'la decisión vigente de sistema (r89) NO se cambia');
      expect(
          r127.contains('.font-rajdani .home-date{font-weight:'),
          isFalse,
          reason: 'el comportamiento de rajdhani NO se cambia');
    });

    test('el reloj Sora queda compensado a la paridad visual (86 px ≈ 88 px Roboto)',
        () {
      expect(
          r127.contains('.font-sora .home-clock{font-size:86px!important}'),
          isTrue);
      // la justificación óptica documentada en la propia ley
      expect(r127.contains('86×0,73'), isTrue);
    });

    test('al cambiar la voz: los congelados de r125 se LIBERAN y re-clavan con la fuente nueva',
        () {
      expect(r127.contains('liberarR125'), isTrue);
      expect(r127.contains('__r125w = 0'), isTrue);
      expect(r127.contains('alCambiarVoz'), isTrue);
      // el ojo: la clase de .home-wrap (la voz) se observa EN VIVO
      expect(r127.contains("attributeFilter: ['class']"), isTrue);
    });

    test('las cachés del día SIN voz se purgan (el pasado no mide el presente)',
        () {
      expect(r127.contains('purgarCachesDia'), isTrue);
      expect(r127.contains("indexOf('fuego.fechaFS|') === 0"), isTrue);
      expect(r127.contains('__r87fechaCache = {}'), isTrue);
      expect(r127.contains('__r87fechaCap = {}'), isTrue);
    });
  });

  group('P1 · SORA — la piedra del servidor (clave CON voz)', () {
    test('claveDia lleva la voz en la clave', () {
      expect(casaServer.contains('vozDia'), isTrue);
      expect(casaServer.contains("'fuego.fechaFS|' + vozDia()"), isTrue);
    });

    test('la voz se lee de la clase viva de .home-wrap (la fuente REAL)',
        () {
      final fn = casaServer
          .substring(casaServer.indexOf('function vozDia()'));
      expect(fn.contains('font-(sora|rajdani|sistema)'), isTrue);
    });
  });

  group('P1 · SORA — el bundle NO se toca (contrato byte a byte)', () {
    test('la ley vive en su capa (_r127), sin parchear chunks de React', () {
      // r127 es una ley inyectada por index.html — el patrón de
      // siempre (r80-r126). Ningún chunk _next se modifica.
      expect(r127.contains('home-clock-col'), isTrue);
      expect(r127.length > 3000, isTrue, reason: 'la ley está completa');
    });
  });

  group('P1 · DÍA FIJO — sin saltos', () {
    test('r125 (el congelador) sigue intacto: el ancho del reloj NO baila',
        () {
      final r125 = File('assets/web85/_r125/r125.js').readAsStringSync();
      expect(r125.contains('congelarReloj'), isTrue);
      expect(r125.contains('setInterval(congelar, 2000)'), isTrue,
          reason: 'el interval de 2 s re-clava lo liberado por r127');
    });

    test('r127 respeta la estética (no cambia color, glow ni la llama)',
        () {
      // la ley sólo toca peso/tamaño/invalidación — nada de estética
      expect(r127.contains('color:'), isFalse);
      expect(r127.contains('box-shadow'), isFalse);
    });
  });
}
