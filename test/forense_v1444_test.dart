// test/forense_v1444_test.dart — LA VACUNA DE TODO FLUYE.
//
// v14.44.0 — las 8 órdenes del Director sobre la .43, cada una con
// su contrato y su causa raíz: las añadiduras «SIN FOTO» fuera (como
// la 14.37), el botón de la 8/8 SIEMPRE vivo, el velo de SU FRASE
// vigilado por un centinela, el borde «llama» al máximo (LA MADRE +
// sombras que no laten), el triángulo y su semana (la vista nunca
// renace), la liga fluida (pager animado sin impuestos), el swipe
// contrario fiable y el regreso del tour como una página más.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:launcher_fuego/screens/onboarding/ddp_tour_overlay.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();
  bool existe(String rel) => File('$raiz/$rel').existsSync();

  final index = leer('assets/web85/index.html');
  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final ligaView = leer('lib/ligareal/screens/liga_view.dart');
  final rows = leer('lib/ligareal/widgets/rows.dart');
  final podium = leer('lib/ligareal/widgets/podium_fire.dart');
  final casaTour = leer('lib/casa/casa_tour.dart');
  final tourOverlay = leer('lib/screens/onboarding/ddp_tour_overlay.dart');

  group('A · LAS AÑADIDURAS «SIN FOTO» FUERA (como la 14.37)', () {
    test('la ruta r107 no existe — ni archivos, ni index, ni pubspec', () {
      expect(existe('assets/web85/_r107/r107.js'), isFalse,
          reason: 'La ruta entera murió (orden del Director: «quita las '
              'cosas que has puesto de "sin foto" en el encuadre de las '
              'fotos y cuando eliges foto»).');
      expect(existe('assets/web85/_r107/r107.css'), isFalse);
      expect(index.contains('_r107'), isFalse,
          reason: 'Ni su css, ni su js, ni su comentario en el index.');
      expect(pubspec.contains('assets/web85/_r107'), isFalse,
          reason: 'Fuera del APK (no viaja en el paquete).');
    });

    test('lo que SÍ vive: el sol de la HOME (r109, orden del Director)', () {
      final r109 = leer('assets/web85/_r109/r109.js');
      expect(r109.contains('EL SOL CON SU AIRE'), isTrue,
          reason: 'El sol separado de la montaña (la orden buena).');
      expect(r109.contains('LA FOTO FIRME'), isTrue,
          reason: 'La foto sin parpadeo (la orden buena).');
    });
  });

  group('B · EL BOTÓN DE LA 8/8, SIEMPRE VIVO', () {
    // v14.65 · LA LEY SE INVIERTIÓ POR ORDEN DEL DIRECTOR (auditoría
    // §2: «no se pueda avanzar antes de que termine de escribirse el
    // texto de una tarjeta»). SIGUIENTE vuelve a nacer muerto durante
    // el tecleo — pero el bug 8/8 NO puede volver: el VELADOR completa
    // el texto por la fuerza si algo se atasca.
    test('el gating de la escritura vive (y el velador lo respalda)',
        () {
      expect(tourOverlay.contains('void _siguiente()'), isTrue);
      expect(
          tourOverlay
              .contains('(interactive && !typing) ? _siguiente : null'),
          isTrue,
          reason: 'SIGUIENTE sólo respira con el texto COMPLETO (§2).');
      expect(tourOverlay.contains('if (_typing.value) return;'), isTrue,
          reason: 'el toque en pleno tecleo ya no salta la tarjeta');
      expect(tourOverlay.contains('onPressed: interactive ? _prev : null'),
          isTrue,
          reason: 'ATRÁS sigue siempre vivo (volver no salta nada).');
      expect(tourOverlay.contains('_veladorTimer'), isTrue,
          reason: 'el fusible que mata al bug 8/8 de raíz');
      expect(tourOverlay.contains('final blocked = typing && isCurrent;'),
          isFalse,
          reason: 'el viejo bloqueo muerto sigue muerto.');
    });

    test('la arena limpia: sin drags que roben el toque en pasos sin swipe',
        () {
      expect(
          tourOverlay
              .contains('_isSwipeStep ? (d) => _liveDragStart() : null'),
          isTrue,
          reason: 'El drag horizontal sólo vive en los pasos de swipe '
              '(5·6·7): el toque de la 8/8 jamás es robado.');
      expect(tourOverlay.contains('TourGesture.swipeUp'), isTrue,
          reason: 'El drag vertical sólo en la BÚSQUEDA.');
    });
  });

  group('C · EL VELO DE SU FRASE (3/8), VIGILADO', () {
    test('la revelación + el centinela que la mantiene', () {
      expect(casaTour.contains('__fuegoVeloOjo'), isTrue,
          reason: 'El centinela vive: si la casa re-renderiza y la frase '
              'renace tras su velo, él la vuelve a encender.');
      expect(casaTour.contains('MutationObserver'), isTrue,
          reason: 'El ojo es un MutationObserver de verdad.');
      expect(casaTour.contains("q.style.opacity='1'"), isTrue,
          reason: 'La re-aplicación enciende la frase.');
      expect(casaTour.contains('__fuegoVeloOjo.disconnect();'), isTrue,
          reason: 'Al salir del paso, el centinela se retira con el velo.');
      expect(casaTour.contains("p.style.opacity=''"), isTrue,
          reason: 'El velo vuelve a su canon.');
      expect(casaTour.contains('_veloFrase(paso == 2);'), isTrue,
          reason: 'SÓLO en SU paso (3 de 8): «haz lo mismo que en la de '
              'elegir mis cuatro apps».');
    });
  });

  group('D · EL BORDE «LLAMA» AL MÁXIMO (LA MADRE + sombras mudas)', () {
    test('EL BORDE VIVO y el marco sin impuestos (ley v14.49)', () {
      // v14.49: la madre murió — el resplandor ES el del zip
      // (vectores crisp) y el freno lo congela en los gestos.
      expect(podium.contains('_hornearMadre'), isFalse,
          reason: 'v14.49: el filo horneado ablandaba el resplandor.');
      expect(podium.contains('if (LigaQuieta.frenada || bordePodioCubierto) return;'), isTrue,
          reason: 'v14.49: cero coste cuando el dedo viaja.');
      expect(podium.contains('_CadenciaCanon'), isTrue,
          reason: 'La cadencia del canon (30 fps, dt real): la brasa '
              'orgánica — el resto de la liga a 60.');
      expect(shell.contains('TickerMode('), isTrue,
          reason: 'Las vistas ausentes no laten: sus tickers se apagan '
              '(máximo fps para quien está en pantalla).');
      expect(shell.contains('RepaintBoundary(child: child)'), isTrue,
          reason: 'Cada vista en SU capa: el podio respira en su raster.');
    });
  });

  group('E · EL TRIÁNGULO Y SU SEMANA (la vista NUNCA renace)', () {
    test('el key dinámico que remontaba todo, muerto', () {
      // El key dinámico sólo puede quedar en el MOCKUP de
      // presentación (PhoneShell, pantalla aparte): el shell REAL de
      // la app (NativeShell) usa el slot vivo.
      final phoneIni = shell.indexOf('class PhoneShell');
      final real = phoneIni > 0 ? shell.substring(0, phoneIni) : shell;
      expect(real.contains("ValueKey('view-\${app.view}')"), isFalse,
          reason: 'Ese key REMONTABA el árbol en cada pestaña: el tablón '
              're-corria sus entradas («se pliega y despliega todos los '
              'nombres») y todo pagaba el rebuild («no va fluido»).');
      expect(real.contains("const ValueKey('view-viva')"), isTrue,
          reason: 'El slot es UNO para toda la familia del dock.');
    });

    test('el faldón sigue siendo de UNA sola fila (la ley del canon)', () {
      expect(rows.contains('liga.weekOpenRank == u.rank'), isTrue,
          reason: 'El triángulo abre SU semana, la de su número.');
      expect(rows.contains('setWeekOpen(u.rank)'), isTrue,
          reason: 'La puerta del triángulo vive.');
      // v14.47 · EL PLIEGUE COHERENTE — una sola animación en ambos
      // sentidos: _FaldonSemana (Align heightFactor) crece al abrir
      // y SE RECOGE al cerrar (el AnimatedSize viejo mataba el
      // contenido en un frame y luego encogía la caja vacía).
      expect(rows.contains('_FaldonSemana'), isTrue,
          reason: 'El pliegue/despliegue coherente de la v14.47.');
      expect(rows.contains('heightFactor'), isTrue,
          reason: 'La altura animada por fracción (sin medir nada).');
      expect(rows.contains('callarElVuelo'), isTrue,
          reason: 'El enjambre raro murió: el layout no viaja.');
    });

    test('los hijos inmutables: cero rebuilds ajenos por notify', () {
      expect(shell.contains('LOS HIJOS INMUTABLES'), isTrue,
          reason: 'Cada vista se construye UNA vez: la misma instancia '
              'vuelve en cada build (el subtree se SALTA).');
    });
  });

  group('F+G · LA LIGA FLUIDA Y SU PUERTA DE SALIDA', () {
    test('el pager: animado de verdad, sin capas de opacidad (v14.46)', () {
      expect(shell.contains('EL PAGER VIVO DE VERDAD'), isTrue);
      expect(shell.contains('EL DEDO MANDA'), isTrue,
          reason: 'v14.46: la página VIAJA bajo el dedo (cero delay).');
      expect(shell.contains('_asentarA('), isTrue,
          reason: 'Al soltar o cambiar: la página se ASIENTA (180 ms).');
      final pgIni = shell.indexOf('/// v14.46 · EL PAGER VIVO DE VERDAD');
      final pgFin = shell.indexOf('/// v4.6 · viewIn');
      final pager = shell.substring(pgIni, pgFin);
      expect(pager.contains('Opacity('), isFalse,
          reason: 'Cero opacidad sobre la vista entera (el impuesto).');
    });

    test('la salida a la casa: AL TOQUE (v14.46)', () {
      // «el swipe hacia la home screen de la liga no va. Haz que vaya
      // y al toque» — fling fácil O arrastre claro, y la liga CEDE
      // bajo el dedo mientras decides.
      expect(shell.contains('v > 140'), isTrue,
          reason: 'La fling fácil cuenta (200 px/s).');
      expect(shell.contains('dx > w * 0.22'), isTrue,
          reason: 'El arrastre claro (28% del lienzo) también sale.');
      expect(shell.contains('_salida'), isTrue,
          reason: 'La liga CEDE bajo el dedo: el gesto se SIENTE vivo.');
      expect(shell.contains('ligaShellExitHook?.call();'), isTrue,
          reason: 'La puerta instalada por LigaScreen vive.');
    });

    test('la tarjeta superpuesta y la barra, en su sitio (la .41)', () {
      expect(ligaView.contains('const Offset(0, 16)'), isTrue);
      expect(ligaView.contains('bottom: 78'), isTrue);
    });
  });

  group('H · EL TOUR: 0 DELAY Y EL REGRESO COMO UNA PÁGINA MÁS', () {
    test('el aire del gesto vivo, a un latido', () {
      expect(casaTour.contains('const Duration(milliseconds: 80)'), isTrue,
          reason: 'La fling viva se sondea a los 80 ms (antes 240).');
    });

    test('al volver de la página real, el morfo DE SIEMPRE corre', () {
      expect(tourOverlay.contains('EL REGRESO ES UNA PÁGINA MÁS'), isTrue,
          reason: 'Orden nueva: «al volver se pase a la siguiente tarjeta '
              'de forma suave y animada, como se pasan las tarjetas entre '
              'sí, no que ya esté de antemano».');
      expect(tourOverlay.contains('_next(alVuelo: true);'), isFalse,
          reason: 'El morfo instantáneo («ya estaba») murió.');
    });
  });

  group('LA CASA DICE LA VERDAD (v14.45)', () {
    test('la placa y el pubspec', () {
      expect(r97.contains("var VERSION = 'v14.62.0';"), isTrue);
      expect(r97.contains('LA FUSIÓN PERFECTA'), isTrue);
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
  });

  // ══════════════════════════════════════════════════════════════
  // EL TEST CONDUCTUAL — la denuncia de la 8/8, muerta de raíz:
  // el botón SIGUIENTE responde SIEMPRE, incluso con el tecleo
  // en plena marcha (lo completa y avanza).
  // ══════════════════════════════════════════════════════════════
  group('CONDUCTUAL · la 8/8 y el tecleo', () {
    // v14.65 · §2 — la nueva coreografía: mientras el texto se
    // escribe, SIGUIENTE está muerto (no salta la tarjeta); al
    // terminar la escritura, revive y avanza. El tour completo se
    // recorre esperando CADA texto — y la 9ª tarjeta (LA
    // NOTIFICACIÓN, v14.65) también termina el tour.
    testWidgets(
        'SIGUIENTE espera al texto (no salta) y al terminar AVANZA — '
        'el tour de 9 tarjetas se completa', (tester) async {
      tester.view.physicalSize = const Size(786, 1704); // 393×852 lógico
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      var terminado = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF0B0B0B),
          body: Stack(children: [
            DdpTourOverlay(
              onRevealApps: () {},
              onFinished: () => terminado++,
              onClockTap: () async => false, // sin app de reloj: avanza
            ),
          ]),
        ),
      ));

      // Recorrer las 9 tarjetas esperando CADA escritura completa:
      // el gating (§2) exige texto terminado antes de avanzar.
      for (var paso = 1; paso <= 9; paso++) {
        // el morfo (420 ms) + el candado (560 ms) + un frame de asiento
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(const Duration(milliseconds: 50));
        // LA PRUEBA DEL GATING: en pleno tecleo temprano (título a
        // medias) el toque NO avanza — la tarjeta no se salta.
        final temprano = find.text('SIGUIENTE');
        if (temprano.hitTestable().evaluate().isNotEmpty) {
          await tester.tap(temprano.last, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 120));
        }
        // La escritura entera (título + cuerpo a 34 ms + pausas) con
        // aire de sobra — y el VELADOR de respaldo si algo tarda.
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 50));
        final btn = find.text('SIGUIENTE');
        expect(btn, findsWidgets,
            reason: 'El botón vive en el paso $paso/9.');
        await tester.tap(btn.last, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(terminado, 1,
          reason: 'La 9ª tarjeta (LA NOTIFICACIÓN) termina el tour: el '
              'botón revive al completarse cada escritura (§2) — y el '
              'bug de la 8/8 sigue muerto por el velador.');
    });
  });
}
