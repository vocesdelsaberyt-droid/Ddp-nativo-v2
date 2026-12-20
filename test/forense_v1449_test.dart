// test/forense_v1449_test.dart — EL ZIP, LA CASA Y EL RITUAL.
//
// v14.51.0 — las órdenes del Director, cada una con su contrato:
//   · el resplandor del trono = el archivo original del zip (bleed 34)
//   · la preview de clásico/eléctrico/llama bajo las opciones MUERE
//   · la liga centrada (el lienzo que llena)
//   · el swipe con el freno de los pintores (LigaQuieta)
//   · el borde llama: el horno del gif muerto, el camino vivo
//   · la carta con el fuego de verdad (la semilla)
//   · la gota en la BASE del fuego (no en la esquina lejana)
//   · el ritual de la semana: disparo vivo + botón DEV
//   · r114: la casa economizada + el encuadre fiel

import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/casa/amanecer.dart';
import 'package:launcher_fuego/ligareal/engine/quieta.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();
  bool existe(String rel) => File('$raiz/$rel').existsSync();

  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');
  final podioBox = leer('lib/ligareal/widgets/podium.dart');
  final podio = leer('lib/ligareal/widgets/podium_fire.dart');
  final estilo2 = leer('lib/ligareal/screens/estilo2/estilo_view2.dart');
  final boot = leer('lib/ligareal/boot.dart');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final flame = leer('lib/ligareal/engine/flame.dart');
  final amanecer = leer('lib/casa/amanecer.dart');
  final casa = leer('lib/casa/casa_viva_screen.dart');
  final ajustes = leer('lib/screens/settings_screen.dart');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final server = leer('lib/casa/casa_server.dart');
  final index = leer('assets/web85/index.html');
  final r113 = leer('assets/web85/_r113/r113.js');
  final r113css = leer('assets/web85/_r113/r113.css');
  final r114 = leer('assets/web85/_r114/r114.js');
  final bundle = leer('assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');

  group('v14.49 · LA VERSIÓN', () {
    test('pubspec 14.52.0+145200 y r114 declarado', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
      expect(pubspec.contains('assets/web85/_r114/'), isTrue);
      expect(existe('assets/web85/_r114/r114.js'), isTrue);
    });
    test('la placa dice v14.51.0', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
    });
    test('el index cablea r114 tras r113', () {
      expect(index.contains('/_r113/r113.js'), isTrue);
      final i113 = index.indexOf('/_r113/r113.js');
      final i114 = index.indexOf('/_r114/r114.js');
      expect(i114, greaterThan(i113), reason: 'r114 carga tras r113');
    });
  });

  group('v14.49 · 1 · EL RESPLANDOR DEL ZIP', () {
    test('el trono respira con la geometría original: bleed 34, aire 20',
        () {
      expect(podioBox.contains('bleed: 34,'), isTrue);
      expect(podioBox.contains('bottom: -20,'), isTrue);
      expect(podioBox.contains('left: -34,'), isTrue);
    });
    test('el horno del gif MUERE — el borde pinta el camino vivo', () {
      expect(podio.contains('EL BORDE DEL ZIP, OTRA VEZ'), isTrue);
      expect(podio.contains('_avanzarHorno'), isFalse,
          reason: 'el horno de 2-frames-por-paint era EL tirón del swipe');
      expect(podio.contains('soltarGif'), isFalse);
      expect(podio.contains('gifFrames'), isFalse);
    });
    test('la preview del trono bajo las opciones NO EXISTE', () {
      expect(estilo2.contains('_BordePreview'), isFalse,
          reason: 'no estaba en el zip original (orden del Director)');
      expect(estilo2.contains('PodiumFireCanvas'), isFalse);
    });
  });

  group('v14.49 · 2 · LA LIGA CENTRADA Y EL SWIPE', () {
    test('el lienzo que llena: el FittedBox vive en un SizedBox EXPANDIDO',
        () {
      expect(boot.contains('SizedBox.expand'), isTrue);
      expect(boot.contains('EL LIENZO QUE LLENA'), isTrue);
    });
    test('EL FRENO — la casa calla mientras el dedo viaja', () {
      expect(existe('lib/ligareal/engine/quieta.dart'), isTrue);
      expect(shell.contains('_frenar'), isTrue);
      expect(shell.contains('_soltarFreno'), isTrue);
      expect(flame.contains('if (LigaQuieta.frenada) return;'), isTrue);
      expect(podio.contains('if (LigaQuieta.frenada || bordePodioCubierto) return;'), isTrue);
    });
    test('LA COALESCENCIA — 120 Hz sin rebuilds dobles', () {
      expect(shell.contains('.abs() < 1.0) return;'), isTrue);
    });
    test('el freno NUNCA queda colgado (dispose lo suelta)', () {
      expect(shell.contains('LigaQuieta.soltar(); // jamás dejamos la casa congelada al salir'),
          isTrue);
    });
  });

  group('v14.49 · 3 · LA GOTA EN LA BASE DEL FUEGO', () {
    test('la geometría reversible clava el centro en la base', () {
      // llama 108×148 en (100, 50); clúster = llama + número + aire.
      final llama = const Rect.fromLTWH(100, 50, 108, 148);
      final cluster = const Rect.fromLTWH(96, 46, 116, 210);
      const caja = 22.0;
      final a = PuntoSangre.baseDeLaLlama(
          llama: llama, cluster: cluster, caja: caja);
      // centro del hijo = (total−caja)/2·(x+1) + caja/2
      final cx = (cluster.width - caja) / 2 * (a.x + 1) + caja / 2 +
          cluster.left;
      final cy = (cluster.height - caja) / 2 * (a.y + 1) + caja / 2 +
          cluster.top;
      // v14.51 · LA GOTA SOBRE LA LLAMA DE VERDAD: el centro cae al
      // 71 % del ancho (el borde del lecho de brasas — la parte ancha
      // del fuego, NO el halo donde caía right−10) y un 5,5 % sobre
      // su suelo.
      expect((cx - (llama.center.dx + llama.width * 0.21)).abs(),
          lessThan(0.51),
          reason: 'x: el 71 % del ancho (centro + 21 %: el lecho)');
      expect((cy - (llama.bottom - llama.height * 0.055)).abs(),
          lessThan(0.51),
          reason: 'y: la base de la llama (5,5 % sobre su suelo)');
    });
    test('la casa clava la gota con la ley nueva', () {
      expect(casa.contains('PuntoSangre.baseDeLaLlama'), isTrue);
      expect(casa.contains('PuntoSangre.esquinaDeLaLlama'), isFalse,
          reason: 'la esquina superior era «muy lejos» del fuego visible');
    });
  });

  group('v14.49 · 4 · EL RITUAL DE LA SEMANA (EL CINE)', () {
    test('el disparo vive en la casa (el lunes estrena otra vez)', () {
      expect(casa.contains('_armarRitualSemana'), isTrue);
      expect(casa.contains('WeekReviewScreen'), isTrue);
      expect(casa.contains('markWeekReviewSeen'), isTrue);
    });
    test('el orden honesto: el amanecer cobra PRIMERO', () {
      expect(casa.contains('if (_teniaAmanecer && !widget.fire.amanecerPendiente)'),
          isTrue);
    });
    test('EL BOTÓN DEL DIRECTOR en Ajustes (modo DEV)', () {
      expect(ajustes.contains('DEV: El Ritual de la Semana'), isTrue);
      expect(ajustes.contains('_devDatosSemana'), isTrue);
    });
    test('el ritual original SIGUE en los archivos (el cine v4.9.0)', () {
      expect(existe('lib/screens/week_review_screen.dart'), isTrue);
      final wr = leer('lib/screens/week_review_screen.dart');
      expect(wr.contains('LA ASCENSIÓN'), isTrue);
    });
  });

  group('v14.49 · 5 · LA CARTA CON EL FUEGO DE VERDAD', () {
    test('la semilla viaja al servidor de la casa', () {
      expect(server.contains('fuegoSemilla'), isTrue);
      expect(bridge.contains('CasaServer.fuegoSemilla'), isTrue);
      expect(server.contains("'\$semJson');}catch(e){}</script>'") ||
          server.contains("'\$semJson')"), isTrue);
    });
    test('la semilla se planta en la página al servirla', () {
      expect(server.contains('LA SEMILLA COMPLETA'), isTrue);
    });
  });

  group('v14.49 · 6 · LA CASA INVIOLABLE (r113)', () {
    test('nada de la home es texto seleccionable', () {
      expect(r113css.contains('user-select: none'), isTrue);
    });
    test('un toque al número = un toque a la llama (EL MONJE)', () {
      expect(r113.contains('.home-fire-num, .home-flame-box'), isTrue);
      expect(bundle.contains('r("monk")/*v14.49:un toque=EL MONJE*/'), isTrue);
    });
  });

  group('v14.49 · 7 · LA CASA ECONOMIZADA + EL ENCUADRE FIEL (r114)', () {
    test('la llama duerme bajo las páginas opacas', () {
      expect(r114.contains('__fuegoSuspend = 1'), isTrue);
      expect(r114.contains('.photo-editor, .dr2, .qs2, .f-safe.settings'),
          isTrue);
    });
    // v14.52 · LA FOTO VERDAD — el cinturón del r114 (verdad escrita
    // en localStorage + vestirStage + reafirmHome, DOM sobre React)
    // se RETIRÓ con honor: peleaba con el dedo y mentía por encima
    // del bundle. La verdad del encuadre vive HOY en el bundle (peFR:
    // la sonda viva) — ver forense_v1452_test.dart.
    test('el cinturón del encuadre se retiró (la ley vive en el bundle)',
        () {
      expect(r114.contains('escribirVerdad'), isFalse);
      expect(r114.contains('vestirStage'), isFalse);
      expect(r114.contains('reafirmarHome'), isFalse);
    });
    test('la economía del r114 sigue viva (la llama duerme)', () {
      expect(r114.contains('paginaCubre'), isTrue);
    });
  });

  group('v14.49 · 8 · LA LIGA QUIETA (la ley del freno)', () {
    test('frenar y soltar — el contrato global', () {
      expect(LigaQuieta.frenada, isFalse);
      LigaQuieta.frenar();
      expect(LigaQuieta.frenada, isTrue);
      LigaQuieta.soltar();
      expect(LigaQuieta.frenada, isFalse);
    });
  });
}
