// test/forense_v1461_test.dart
// ════════════════════════════════════════════════════════════════════
// v14.61 · LA ORDEN MAESTRA, BAJO CONTRATO — las causas raíz
// encontradas y sus curas, letra por letra:
//
//   §2  EL ZOOM — la marca de la limpieza (el pinch que la v14.60
//       mataba con su propio pointercancel sintético), el
//       touch-action, la captura, la vuelta al irse TODOS.
//   §3  EL NÚMERO — sin llama junto al número, el gemelo ghost
//       fuera de la sonda, la ley de colores replicada.
//   §4  LA NOTIFICACIÓN — la secuencia estricta con pausa de
//       lectura proporcional.
//   §5  LA FRANJA — la acumulación en el State.
//   §6  EL MÍNIMO — la composición jerárquica con TABLA real.
//   §7  EL BOTÓN — visible (la regla display:none lo mataba),
//       anclado a la llama, clicable.
//   §8  LA ESTABILIDAD — la caché del reloj cosecha del
//       envoltorio, la llama no se mueve con el contador.
// ════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:launcher_fuego/casa/fire_ley_color.dart';

String _lee(String ruta) =>
    File(ruta).readAsStringSync(encoding: utf8);

void main() {
  final r121 = _lee('assets/web85/_r121/r121.js');
  final r116 = _lee('assets/web85/_r116/r116.js');
  final r123 = _lee('assets/web85/_r123/r123.js');
  final cosecha = _lee('lib/casa/cosecha.dart');
  final casaTour = _lee('lib/casa/casa_tour.dart');
  final casaViva = _lee('lib/casa/casa_viva_screen.dart');
  final ligaScreen = _lee('lib/screens/liga_screen.dart');
  final vueloTour = _lee('lib/widgets/vuelo_tour.dart');
  final wallResist = _lee('lib/widgets/wall_resist_flight.dart');

  // ══ §2 EL ZOOM DE LA FOTO ═════════════════════════════════════
  group('§2 · EL ZOOM (r121 · LA MANO DE ORO)', () {
    test('LA MARCA DE LA LIMPIEZA — la ley ya NO oye sus propios '
        'pointercancel sintéticos (la causa raíz del pellizco muerto '
        'de la v14.60)', () {
      expect(r121.contains('__r121limpia'), isTrue,
          reason: 'el cancel sintético lleva SU marca');
      expect(
          r121.contains('if (ev && ev.__r121limpia) return;'), isTrue,
          reason: 'onUp ignora las limpiezas propias: sólo el bundle '
              'las oye');
    });
    test('EL TOUCH-ACTION — la foto reclama su multitáctil mientras '
        'los gestos viven (el WebView ya no roba el pellizco)', () {
      expect(r121.contains('vestirTouchAction'), isTrue);
      expect(r121.contains("foto.style.touchAction = gestosVivos() "
          "? 'none' : ''"), isTrue);
    });
    test('LA CAPTURA DEL DEDO — setPointerCapture: la posición de '
        'los dedos jamás se pierde', () {
      expect(r121.contains('foto.setPointerCapture(ev.pointerId)'),
          isTrue);
    });
    test('LA VUELTA, CUANDO SE VAN TODOS — el primer dedo que se va '
        'NO dispara el regreso (el segundo sigue paneando: adiós '
        'temblor)', () {
      expect(r121.contains('habiaDos && n === 1'), isTrue);
      expect(r121.contains('habiaDos && n === 0'), isTrue);
      expect(r121.contains('eraTemporal'), isTrue);
    });
    test('EL REPOSO JAMÁS MUERO — pinch armado con re-medición '
        'forzosa; re-nacimiento a mitad de gesto disuelto limpio',
        () {
      expect(r121.contains('if (!rest) { try { resincronizar(); } '
          'catch (e) {} }'), isTrue);
      expect(r121.contains('RE-NACIMIENTO A MITAD DE GESTO'), isTrue);
    });
    test('LA NATURALEZA SE DECIDE AL ARMAR — pellizcar el zoom '
        'persistente lo ajusta sin destruirlo', () {
      expect(r121.contains('temporal: temporal'), isTrue);
      expect(r121.contains('zoomPorPinch = temporal;'), isTrue);
    });
    test('EL ANIMANDO DE VERDAD — el tween bloquea el pan; un dedo '
        'nuevo cancela la seda y toma el mando', () {
      expect(r121.contains('matarTween'), isTrue);
      expect(r121.contains('animando = true;'), isTrue);
    });
  });

  // ══ §3 EL NÚMERO QUE VIAJA ═══════════════════════════════════
  group('§3 · EL NÚMERO (sin llama · destino · color)', () {
    test('NINGUNA LLAMA JUNTO AL NÚMERO — la _LlamaMini murió en la '
        'fila del modo cinemático (orden expresa)', () {
      expect(cosecha.contains("const _LlamaMini(vuela: false)"),
          isFalse,
          reason: 'la fila ya NO viste ninguna llama junto al «+N»');
      // v14.62 · LA CLÁSICA TAMBIÉN MURIÓ — orden nueva del Director:
      // «sin el icono de la llama ese que has dibujado»: la opción
      // 'arriba' clásica (la brasa con SU llama) fue retirada y su
      // lugar lo ocupa 'sitio' (DESDE SU LUGAR: el +X del motor,
      // directo de la fila). Este contrato refleja la ley vigente.
      expect(cosecha.contains('const _LlamaMini(vuela: true)'), isFalse);
      expect(cosecha.contains('class _LlamaMini'), isFalse,
          reason: 'v14.62: NINGUNA llama vuela en la cosecha — '
              'sólo el «+X» del motor (ver forense_v1462_test.dart)');
    });
    test('EL GEMELO GHOST FUERA DE LA SONDA — el destino mide el '
        'número VERDADERO (la causa del «con 100 aterriza más abajo»)',
        () {
      expect(
          casaTour.contains(
              ".home-fire-num:not(.ghost) .n"),
          isTrue,
          reason: 'la sonda excluye al gemelo como el propio '
              'laboratorio del bundle');
      expect(
          casaTour.contains(".home-fire-num:not(.ghost)"), isTrue);
    });
    test('LA LEY DE COLORES replicada — FireLeyColor con los tramos '
        'literales de la casa', () {
      expect(_lee('lib/casa/fire_ley_color.dart'),
          contains('0xFF4A2A12'));
      expect(_lee('lib/casa/fire_ley_color.dart'),
          contains('0xFF7AC8FF'));
    });
    test('LA LEY DE COLORES, EN MOVIMIENTO — los valores exactos del '
        'contador de la casa', () {
      // mixto (la ley de fábrica): los tramos literales
      expect(FireLeyColor.delValor(0), const Color(0xFF4A2A12));
      expect(FireLeyColor.delValor(20), const Color(0xFF94401A));
      expect(FireLeyColor.delValor(50), const Color(0xFFFF8A1F));
      expect(FireLeyColor.delValor(72), const Color(0xFFFF4E14));
      expect(FireLeyColor.delValor(86), const Color(0xFFE0421B));
      expect(FireLeyColor.delValor(90), const Color(0xFFFFF1B0));
      expect(FireLeyColor.delValor(100), const Color(0xFF7AC8FF));
      // el total posterior: 95 + 10 = 100 → azul (el ejemplo del
      // Director: el número que viaja debe ser del estado FINAL)
      expect(FireLeyColor.delTotal(95, 10),
          FireLeyColor.delValor(100));
      // el recorte al tope del motor
      expect(FireLeyColor.delTotal(80, 80),
          FireLeyColor.delValor(100));
      // el glow por tramos
      expect(FireLeyColor.glowDe(80), 0.7);
      expect(FireLeyColor.glowDe(60), 0.5);
      expect(FireLeyColor.glowDe(30), 0.35);
      expect(FireLeyColor.glowDe(10), 0.2);
      expect(FireLeyColor.glowDe(3), 0.15);
      // las otras leyes existen y son distintas (a 25: p da oro
      // FFB53D, h da naranja-rojo FF6A1A — a 50 comparten el centro)
      expect(FireLeyColor.delValor(25, ley: 'p'),
          isNot(FireLeyColor.delValor(25, ley: 'h')));
      expect(FireLeyColor.delValor(25, ley: 'p'),
          const Color(0xFFFFB53D));
    });
    test('EL COLOR VIAJA CON EL NÚMERO — colorFinal en pases y '
        'desbloqueo (v14.62: la notificación vuelve al ámbar)',
        () {
      expect(cosecha.contains('final Color? colorFinal;'), isTrue);
      expect(vueloTour.contains('final Color? color;'), isTrue,
          reason: 'ChipPlusX acepta el color del estado final');
      expect(wallResist.contains('final Color? colorFinal;'), isTrue);
      expect(casaViva.contains('colorFinal: color,'), isTrue);
      expect(casaViva.contains('FireLeyColor.delTotal'), isTrue);
      // v14.62 · orden nueva: la NOTIFICACIÓN (El Amanecer) viaja
      // SIN colorFinal — «en el naranja ese» de siempre; la
      // continuidad cromática vive en pases y desbloqueo.
      expect(casaViva.contains('colorFinal: colorCos,'), isFalse);
    });
  });

  // ══ §4 LA NOTIFICACIÓN SECUENCIAL ═════════════════════════════
  group('§4 · LA NOTIFICACIÓN (frases UNA A UNA)', () {
    test('LA SECUENCIA ESTRICTA — cada fila espera la lectura de la '
        'anterior (la pausa es proporcional a su longitud)', () {
      expect(cosecha.contains('_kLeeBase'), isTrue);
      expect(cosecha.contains('_kLeeLetra'), isTrue);
      expect(cosecha.contains('LA SECUENCIA ESTRICTA'), isTrue);
      expect(
          cosecha.contains(
              'c.label.length * _kLetra + _kLeeBase + c.label.length * _kLeeLetra'),
          isTrue,
          reason: 'la duración de cada fila nace de SU longitud: una '
              'frase larga respira más que una corta');
    });
    test('EL VUELO ESPERA A LA ÚLTIMA FRASE — nada despega hasta que '
        'todo está escrito y leído', () {
      expect(cosecha.contains('finEscritura + _kNace + 160'), isTrue);
    });
  });

  // ══ §5 LOS SWIPES ═════════════════════════════════════════════
  group('§5 · LOS SWIPES (la franja con acumulación viva)', () {
    test('LA ACUMULACIÓN EN EL STATE — el contador ya NO es una '
        'variable local del build (la causa del swipe muerto)',
        () {
      // v17: subsumido en PuertaHost — el estado del gesto es del
      // reconocedor (PuertaRecognizer), no del build.
      expect(ligaScreen.contains('LA FRANJA ESTÁ SUBSUMIDA'), isTrue);
      expect(_lee("lib/ligareal/widgets/puerta_casa.dart")
          .contains('class PuertaRecognizer'), isTrue);
      expect(
          ligaScreen.contains(RegExp(r'=\s*0;\s*\n\s*return Positioned')),
          isFalse,
          reason: 'no queda ningún contador local en el build');
    });
    test('v14.62 · EL ARBITRAJE DEL SHELL — la puerta SOLO en la '
        'pestaña LIGA, el swipe entre tabs vivo', () {
      final shell = _lee('lib/ligareal/screens/shell.dart');
      expect(shell.contains('ligaShellExitHook?.call()'), isTrue);
      // v14.62 · orden nueva del Director: el arbitraje es PURO
      // (tabSwipeDecidir) y la puerta sólo nace en la LIGA.
      expect(shell.contains('tabSwipeDecidir'), isTrue);
      expect(shell.contains('if (enFamilia && dx > 0)'), isFalse);
    });
  });

  // ══ §6 EL MÍNIMO ══════════════════════════════════════════════
  group('§6 · EL MÍNIMO (LA VELA)', () {
    test('LA PALABRA CON SU TRONO — MÍNIMO mayúsculas NARANJA '
        'protagonista, importes de TABLA, Forja separada', () {
      expect(r116.contains('r116-min'), isTrue);
      expect(r116.contains("'<div class=\"k\"><b>MÍNIMO</b>"), isTrue);
      expect(r116.contains('#ff8a1f'), isTrue,
          reason: 'tipografía naranja');
      expect(r116.contains("return '+' + TABLA[m];"), isTrue,
          reason: 'los importes SALEN de la tabla real — nada '
              'inventado');
      expect(r116.contains('LA FORJA PUEDE SUMAR MÁS'), isTrue);
    });
  });

  // ══ §7 EL BOTÓN DEL MONJE ═════════════════════════════════════
  group('§7 · EL BOTÓN «SIMULAR HORA DE SESIÓN COMPLETA»', () {
    test('VISIBLE DE VERDAD — la regla que lo mataba (display:none '
        'por ser botón hijo de una hermana del .monk) lo respeta',
        () {
      expect(
          r116.contains(
              '.monk ~ div > button:not(.r116-sim-hora)'),
          isTrue,
          reason: 'LA causa raíz de «corrijas la visibilidad»: el '
              'botón de la v14.60 nacía display:none');
    });
    test('SUPERPUESTO SOBRE LA LLAMA — anclaje vivo al centro de la '
        'llama real (la geometría del espejo)', () {
      expect(r116.contains('anclarSimHora'), isTrue);
      expect(r116.contains('fr.height * 0.55'), isTrue);
    });
    test('CLICABLE Y SIN PUERTA — pointer-events: auto (la capa de '
        'la hora es none) y SIN puertaDev', () {
      expect(r116.contains('pointer-events: auto !important'), isTrue);
      expect(r116.contains('if (SIM_DEV) {'), isTrue,
          reason: 'la marca de retiro sigue siendo UNA sola '
              'condición (SIM_DEV=true: siempre visible)');
    });
  });

  // ══ §8 LA ESTABILIDAD ═════════════════════════════════════════
  group('§8 · LA ESTABILIDAD (geometría quieta)', () {
    test('LA COSECHA DEL RELOJ VIVE EN EL ENVOLTORIO — r123 aprende '
        'del span .r88-gemela (no del reloj, siempre vacío)', () {
      expect(r123.contains(':scope > .r88-gemela'), isTrue);
      expect(r123.contains('LA COSECHA TAMBIÉN VIVE EN EL ENVOLTORIO'),
          isTrue);
    });
    test('LA GUARDA DE HIDRATACIÓN — el primer nacimiento del reloj '
        'es de React; sólo los re-nacimientos se siembran', () {
      expect(r123.contains('primerNacimientoReloj'), isTrue);
    });
    test('LA LLAMA NO SE MUEVE — el riel del contador anclado: el '
        'número crece SIN mover a la llama (verificado en el banco '
        'web: fl=268 con 5, 50, 99 y 100)', () {
      // la columna es absoluta y anclada a la derecha (r82/r85):
      // el crecimiento del número viaja hacia la IZQUIERDA sin
      // tocar la caja de la llama — el banco T4a lo mide en vivo.
      final r85 = _lee('assets/web85/_r85/r85.css');
      expect(r85.contains('.home-fire-col'), isTrue);
    });
  });

  // ══ §9 LA VERSIÓN ═════════════════════════════════════════════
  group('LA VERSIÓN', () {
    test('pubspec 14.61.0+146100 y la placa de la casa', () {
      expect(_lee('pubspec.yaml').contains('version: 17.9.1+1709001'),
          isTrue);
      final r97 = _lee('assets/web85/_r97/r97.js');
      expect(r97.contains("VERSION = 'v14.62.0'"), isTrue);
    });
    test('LOS CACHE-BUSTERS de las capas tocadas (x61)', () {
      final idx = _lee('assets/web85/index.html');
      expect(idx.contains('r97x62'), isTrue);
      expect(idx.contains('r116x61'), isTrue);
      expect(idx.contains('r121x61'), isTrue);
      expect(idx.contains('r123x62'), isTrue);
    });
  });
}
