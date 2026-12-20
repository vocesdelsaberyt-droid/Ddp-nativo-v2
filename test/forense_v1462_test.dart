// test/forense_v1462_test.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.62 «LA FUSIÓN PERFECTA» — LA ORDEN DEL DIRECTOR, BAJO
// CONTRATO:
//
//   §A · LOS SWIPES ENTRE TABS VUELVEN — la puerta a casa SOLO
//        nace en la pestaña LIGA; en TRIBU/ESTILO el pager viaja
//        también hacia la derecha (una pestaña atrás). El
//        arbitraje es PURO (tabSwipeDecidir) y la franja del borde
//        sólo vive en la LIGA.
//   §B · LA NOTIFICACIÓN, EN NARANJA — el color de antes: sin
//        colorFinal en la cosecha del amanecer (el canon ámbar).
//   §C · EL COLOR DEL ESTADO FINAL viaja con los pases y el
//        desbloqueo (y también en el camino clásico del monje).
//   §D · EL NÚMERO NUNCA SE DESPLAZA — el rodillo crece en cifras
//        (99→100 con su columna en blanco), se ancla a la derecha
//        y REBOTA en la fusión (fusionBounceOf, por fin en la casa).
//   §E · LOS ORÍGENES A TU GUSTO — la notificación: DESDE SU LUGAR
//        (directo, sin llama) o TOUR SPOTLIGHT; el desbloqueo y el
//        volver: DESDE ARRIBA (restaurada) o TOUR SPOTLIGHT. El
//        mismo motor en todos.
//   §F · EL FUEGO DE LA ESQUINA, A MANO — el botón ±5 del taller
//        (teatro aislado, como todas las sims).
//   §G · EL AMANECER SUMA DE VERDAD — el relevo del store de
//        React: la verdad que llega en pleno vuelo se entrega al
//        morir el vuelo (la causa raíz del «50→70 pero la llama
//        sigue con el 50»).
// ════════════════════════════════════════════════════════════════════
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'dart:io';
import 'package:launcher_fuego/ligareal/screens/shell.dart'
    show tabSwipeDecidir;
import 'package:launcher_fuego/screens/onboarding/ddp_odometer.dart'
    show DdpOdometerDigits;

String _lee(String ruta) =>
    File(ruta).readAsStringSync();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final shell = _lee('lib/ligareal/screens/shell.dart');
  final ligaScreen = _lee('lib/screens/liga_screen.dart');
  final casaViva = _lee('lib/casa/casa_viva_screen.dart');
  final cosecha = _lee('lib/casa/cosecha.dart');
  final wallResist = _lee('lib/widgets/wall_resist_flight.dart');
  final brasa = _lee('lib/casa/brasa.dart');
  final casaTour = _lee('lib/casa/casa_tour.dart');
  final odometer = _lee('lib/screens/onboarding/ddp_odometer.dart');
  final telar = _lee('assets/web85/__telar.js');
  final r123 = _lee('assets/web85/_r123/r123.js');
  final r118 = _lee('assets/web85/_r118/r118.js');
  final bridge = _lee('lib/casa/casa_bridge.dart');
  final fireService = _lee('lib/services/fire_service.dart');
  final prefs = _lee('lib/casa/casa_prefs_visuales.dart');

  // ══ §A · EL ARBITRAJE PURO DE LOS SWIPES ════════════════════════
  group('§A · LOS SWIPES ENTRE TABS (el arbitraje puro)', () {
    const w = 393.0;

    test('LA PUERTA A CASA sólo nace en la pestaña LIGA (tab 0)',
        () {
      final d = tabSwipeDecidir(tab: 0, dx: 120, v: 300, w: w);
      expect(d.puerta, isTrue, reason: 'derecha en LIGA = la puerta');
      expect(d.abre, isTrue, reason: 'fling claro: abre la casa');
      // sin intención: la puerta cede pero NO abre
      final tibio = tabSwipeDecidir(tab: 0, dx: 40, v: 0, w: w);
      expect(tibio.puerta, isTrue);
      expect(tibio.abre, isFalse,
          reason: '40 px quietos: la puerta se asoma, no abre');
      // los umbrales honestos: 140 px/s · 22 % · medio con intención
      expect(tabSwipeDecidir(tab: 0, dx: 30, v: 150, w: w).abre, isTrue);
      expect(
          tabSwipeDecidir(tab: 0, dx: w * 0.23, v: 0, w: w).abre, isTrue);
      expect(tabSwipeDecidir(tab: 0, dx: 60, v: 40, w: w).abre, isTrue);
      expect(tabSwipeDecidir(tab: 0, dx: 50, v: 20, w: w).abre, isFalse);
    });

    test('DERECHA EN TRIBU Y ESTILO = UNA PESTAÑA ATRÁS (el swipe '
        'entre tabs VIVE de nuevo)', () {
      // izquierda en LIGA → TRIBU (avanza)
      final avanzaDesdeLiga =
          tabSwipeDecidir(tab: 0, dx: -160, v: 0, w: w);
      expect(avanzaDesdeLiga.destino, 1);
      // derecha en TRIBU → LIGA: LA LEY RESTAURADA (la v14.58 P4 la
      // había convertido en puerta y el swipe entre tabs murió)
      final volverDesdeTribu =
          tabSwipeDecidir(tab: 1, dx: 160, v: 300, w: w);
      expect(volverDesdeTribu.puerta, isFalse,
          reason: 'en TRIBU ningún swipe derecho abre la casa');
      expect(volverDesdeTribu.destino, 0,
          reason: 'derecha en TRIBU: el pager vuelve a LIGA');
      final volverDesdeEstilo =
          tabSwipeDecidir(tab: 2, dx: 160, v: 300, w: w);
      expect(volverDesdeEstilo.puerta, isFalse);
      expect(volverDesdeEstilo.destino, 1,
          reason: 'derecha en ESTILO: el pager vuelve a TRIBU');
    });

    test('EL PAGER CRUZA CON LOS UMBRALES DE SIEMPRE (30 % o 260 '
        'px/s) y nunca se pierde en los extremos', () {
      // corto y lento: vuelve a su pestaña (siempre centrada)
      expect(tabSwipeDecidir(tab: 1, dx: -80, v: 0, w: w).destino, -1);
      // claro por distancia
      expect(tabSwipeDecidir(tab: 1, dx: -w * 0.31, v: 0, w: w).destino, 2);
      // claro por velocidad
      expect(tabSwipeDecidir(tab: 0, dx: -10, v: -300, w: w).destino, 1);
      // el extremo derecho del dock: no hay cuarta pestaña
      expect(tabSwipeDecidir(tab: 2, dx: -200, v: -300, w: w).destino, -1);
      // fuera del dock: su navegación es suya
      final fuera = tabSwipeDecidir(tab: -1, dx: 200, v: 300, w: w);
      expect(fuera.puerta, isFalse);
      expect(fuera.destino, -1);
    });

    test('EL SHELL OBEDECE AL ARBITRAJE PURO (no hay ley paralela)',
        () {
      expect(shell.contains('tabSwipeDecidir(tab: cur, dx: _dx'),
          isTrue,
          reason: '_alUpdate decide con la función pura');
      expect(shell.contains('tabSwipeDecidir(tab: cur, dx: dx'),
          isTrue,
          reason: '_soltar decide con la función pura');
      expect(shell.contains('if (veredicto.destino >= 0)'), isTrue);
      expect(shell.contains('cur == 0 && _dx > 0'), isFalse,
          reason: 'la condición vive UNA vez, en la función pura');
    });

    test('LA FRANJA DEL BORDE vive SOLO en la pestaña LIGA', () {
      // v17: la condición vive en PuertaHost (subsumido v14.63).
      expect(
          _lee('lib/ligareal/widgets/puerta_casa.dart').contains(
              'widget.app.view == AppView.liga && !widget.app.chromeCede'),
          isTrue,
          reason: '«solo debería volver a la home si swipeas hacia '
              'la derecha en el tab de la liga»');
    });
  });

  // ══ §B/§C · LOS COLORES, EN SU SITIO ═══════════════════════════
  group('§B/§C · EL COLOR (la notificación naranja · el final en '
      'pases y desbloqueo)', () {
    test('LA NOTIFICACIÓN VIAJA SIN colorFinal — el canon ámbar de '
        'antes («en el naranja ese»)', () {
      // la rama de la notificación (de la cosecha congelada al
      // relevo) pasa SU trayecto y NINGÚN color del estado final
      final a = casaViva.indexOf('widget.fire.amanecerCosecha!;');
      final b = casaViva.indexOf('_cerrarAmanecerConRelevo();', a);
      expect(a, greaterThan(0));
      expect(b, greaterThan(a));
      final bloque = casaViva.substring(a, b);
      expect(bloque.contains('trayecto: _notifTrayecto'), isTrue);
      expect(bloque.contains('colorFinal'), isFalse,
          reason: 'la notificación no viaja con el color del estado '
              'final: el naranja de siempre');
    });

    test('PASES Y DESBLOQUEO SÍ VIAJAN CON EL COLOR DEL ESTADO '
        'FINAL («el color del 55»)', () {
      expect(casaViva.contains('colorFinal: FireLeyColor.delTotal'),
          isTrue,
          reason: 'los vuelos del desbloqueo y el volver nacen del '
              'color final');
      // el camino clásico (BrasaFlight) también lo respeta
      expect(brasa.contains('final Color? colorFinal;'), isTrue);
      expect(casaViva.contains('colorFinal: color,'), isTrue,
          reason: '_ritualGanancia lo pasa también a BrasaFlight');
    });
  });

  // ══ §D · EL NÚMERO QUE NUNCA SE DESPLAZA ═══════════════════════
  group('§D · LA FUSIÓN PERFECTA (crece · anclado · rebota)', () {
    test('EL RODILLO CRECE EN CIFRAS — 99→100 con la columna en '
        'blanco del cuentakilómetros', () {
      expect(odometer.contains("padLeft(digits, ' ')"), isTrue);
      expect(odometer.contains("<String>['', '\$toV']"), isTrue,
          reason: 'la columna que nace rueda del BLANCO a su dígito');
      expect(odometer.contains('final digits = toStr.length;'), isTrue,
          reason: 'las columnas del FINAL: 99→100 son TRES, no dos');
    });

    testWidgets('99→100 pinta TRES columnas y termina en «100»',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: const Scaffold(
          body: Center(
            child: DdpOdometerDigits(
              from: 99,
              to: 100,
              progress: 1.0,
              style: TextStyle(
                fontFamily: 'BebasNeue',
                fontSize: 30,
                height: 1.0,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget,
          reason: 'la centena que NACE (columna en blanco → 1)');
      expect(find.text('0'), findsNWidgets(2),
          reason: 'decenas y unidades clavadas en 0');
      // el «9» viejo ya ruedó FUERA de la ventana (la tira lo
      // carga, pero el ClipRect sólo deja ver la celda final)
    });

    test('EL PROXY: anclado a la derecha (el número crece hacia la '
        'izquierda, como el real) + EL REBOTE DE FUSIÓN', () {
      expect(casaTour.contains('Alignment.centerRight'), isTrue);
      expect(casaTour.contains('final bounce = fusionBounceOf(odo);'),
          isTrue,
          reason: '«el efecto ese de rebote»: 1 → 1.065 → 1 en los '
              'primeros ticks del rodillo');
      expect(casaTour.contains('Transform.scale('), isTrue);
      // y la sonda del relevo también excluye al gemelo
      expect(casaTour.contains('.home-fire-num:not(.ghost) .n'), isTrue);
    });
  });

  // ══ §E · LOS ORÍGENES, A TU GUSTO ══════════════════════════════
  group('§E · LOS ORÍGENES (su lugar · tour · desde arriba)', () {
    test('LA COSECHA: DESDE SU LUGAR directo, sin llama — o el tour',
        () {
      expect(cosecha.contains("Offset _vueloSitio(double e, Offset from)"),
          isTrue,
          reason: 'el trayecto directo: tourBezier(fila → contador)');
      expect(cosecha.contains('trayecto = ' "'sitio'"), isTrue,
          reason: 'sitio es el trayecto de fábrica de la cosecha');
      expect(cosecha.contains('class _LlamaMini'), isFalse,
          reason: 'NIGUNA llama vuela en la cosecha');
      expect(cosecha.contains('_vueloArriba'), isFalse,
          reason: 'la clásica de la llama murió');
    });

    test('EL MOTOR DEL DESBLOQUEO/EL VOLVER: nace ABAJO (la cuna) o '
        'ARRIBA de la pantalla (la restaurada)', () {
      expect(wallResist.contains("origen == 'arriba'"), isTrue);
      expect(
          wallResist.contains('Offset(size.width / 2, 64)'),
          isTrue,
          reason: '«salía desde arriba de la pantalla hacia el '
              'número»: centro-superior');
      expect(wallResist.contains('tourCuna(size)'), isTrue,
          reason: 'abajo sigue siendo LA cuna del bautismo');
      expect(
          casaViva.contains("origen: _desbloqueoTour ? 'abajo' : 'arriba'"),
          isTrue,
          reason: 'el selector gobierna el nacimiento en ambos vuelos');
      // el volver comparte el motor del desbloqueo (orden expresa)
      expect(
          casaViva.indexOf('EL VUELO DEL VOLVER') <
              casaViva.indexOf('WallResistFlightOverlay('),
          isTrue);
    });

    test('LOS SELECTORES DE VISUAL: DESDE SU LUGAR y la migración '
        'del legado', () {
      expect(r123.contains("'DESDE SU LUGAR'"), isTrue);
      expect(r123.contains("return v === 'tour' ? 'tour' : 'sitio';"),
          isTrue,
          reason: 'el valor legado «arriba» migra a «sitio»');
      expect(prefs.contains("== 'tour' ? 'tour' : 'sitio'"), isTrue);
      expect(bridge.contains("== 'tour' ? 'tour' : 'sitio'"), isTrue);
      // el desbloqueo: su etiqueta ahora dice la verdad de arriba
      expect(r123.contains('El número nace arriba de la pantalla'),
          isTrue);
    });
  });

  // ══ §F · EL FUEGO DE LA ESQUINA, A MANO ════════════════════════
  group('§F · EL BOTÓN DE TEST (±5, teatro aislado)', () {
    test('EL TALLER: la fila y el caso del puente', () {
      expect(r118.contains('"fuegotest"'), isTrue);
      expect(r118.contains('devFireTest'), isTrue);
      expect(bridge.contains("case 'devFireTest':"), isTrue);
      expect(fireService.contains('void devAjustarTest(int delta)'),
          isTrue);
      expect(fireService.contains('_kDevTest'), isTrue,
          reason: 'el marcador del teatro (la verdad vuelve a los '
              '90 s o al renacer)');
      expect(casaViva.contains('cerrarTeatroDevTest'), isTrue,
          reason: 'el ciclo de vida cierra el teatro al irse');
    });
  });

  // ══ §G · EL AMANECER SUMA DE VERDAD ════════════════════════════
  group('§G · EL RELEVO DEL STORE (la causa raíz del «sigue con el '
      '50»)', () {
    test('LA VERDAD QUE LLEGA EN PLENO VUELO SE ENTREGA AL MORIR EL '
        'VUELO', () {
      expect(telar.contains('__fuegoSetRealPend'), isTrue,
          reason: 'el pendiente viaja con la bandera del vuelo');
      expect(telar.contains('EL VIGÍA DEL RELEVO'), isTrue,
          reason: 'el vigía lo entrega cuando el vuelo muere');
      expect(telar.contains('key: \'fuegoreal\''), isTrue);
    });
  });

  // ══ LA IDENTIDAD DE LA VERSIÓN ═════════════════════════════════
  group('LA VERSIÓN', () {
    test('pubspec 14.62.0+146200 y la placa de la casa', () {
      expect(_lee('pubspec.yaml').contains('version: 17.9.1+1709001'),
          isTrue);
      final r97 = _lee('assets/web85/_r97/r97.js');
      expect(r97.contains("VERSION = 'v14.62.0'"), isTrue);
      expect(r97.contains('LA FUSIÓN PERFECTA'), isTrue);
    });
  });
}
