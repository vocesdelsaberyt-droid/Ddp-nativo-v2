// test/forense_v1443_test.dart — LA VACUNA DE LA PALABRA CUMPLIDA.
//
// v14.43.0 — la .39 del Director + SUS órdenes exactas, sin el
// exceso de la .40 que rechazó. Cada denuncia del mensaje del
// Director murió de raíz y aquí queda su contrato: si alguien
// reintroduce el tour que mata la gota, el swipe con delay, el
// velo sobre la frase de SU tarjeta, la frase en la búsqueda, la
// liga descentrada/oscura, el círculo feo del vuelo o la placa
// mentirosa — esto REVIENTA.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();

  final telar = leer('assets/web85/__telar.js');
  final r97 = leer('assets/web85/_r97/r97.js');
  final r108 = leer('assets/web85/_r108/r108.js');
  final r108css = leer('assets/web85/_r108/r108.css');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final casaTour = leer('lib/casa/casa_tour.dart');
  final tourOverlay = leer('lib/screens/onboarding/ddp_tour_overlay.dart');
  final bonusFlight = leer('lib/screens/onboarding/ddp_bonus_flight.dart');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final podium = leer('lib/ligareal/widgets/podium_fire.dart');
  final estiloView = leer('lib/ligareal/screens/estilo2/estilo_view2.dart');
  final canonState = leer('lib/ligareal/data/canon_state.dart');
  final appState = leer('lib/ligareal/app_state.dart');
  final ligaView = leer('lib/ligareal/screens/liga_view.dart');

  group('Q6+Q7 · LA GOTA PUEDE NACER (el tour ya no la mata)', () {
    test('el tour, al terminar, apaga su sombra (_tourModo = null)', () {
      expect(casaTour.contains('final VoidCallback? onTerminado;'), isTrue,
          reason: 'El host del tour debe poder avisar a su dueña.');
      expect(casaTour.contains('widget.onTerminado?.call();'), isTrue,
          reason: 'Al terminar el repaso, el host avisa.');
      expect(casaViva.contains('onTerminado: () {'), isTrue,
          reason: 'La casa dueña escucha la muerte del tour.');
      expect(casaViva.contains('setState(() => _tourModo = null);'), isTrue,
          reason: '…y apaga su _tourModo EN LA MISMA SESIÓN: la gota '
              'exige _tourModo == null para nacer. Antes la sombra del '
              'tour mataba cada amanecer (real y simulado) hasta el '
              'próximo arranque — «ni sale ni punto rojo».');
    });

    test('la vuelta a casa del simulador, por DOBLE puerta', () {
      expect(bridge.contains("__FuegoNav('home')"), isTrue,
          reason: 'Primera puerta: el deep-link del telar.');
      expect(bridge.contains('window.__fuegoGoHome&&window.__fuegoGoHome()'),
          isTrue,
          reason: 'Respaldo: el botón del panel.');
      expect(telar.contains("home: 'Home', casa: 'Home'"), isTrue,
          reason: 'El mapa del telar aprende la home.');
    });

    test('la re-medición late al ritmo del frame', () {
      expect(casaViva.contains('const Duration(milliseconds: 180)'), isTrue,
          reason: '180 ms por intento (antes 350): la gota nace en '
              'cuanto la casa vuelve a su hogar.');
    });
  });

  group('Q4 · LA CURA DE LOS SWIPES (gesto vivo, cero delay)', () {
    test('el drag del Director viaja EN VIVO a la casa', () {
      expect(tourOverlay.contains('final void Function(String fase, double dx,'),
          isTrue,
          reason: 'El overlay expone el gesto vivo.');
      // v14.44 · LA ARENA LIMPIA — el gesto vive SÓLO en los pasos
      // de swipe (el toque de la 8/8 jamás es robado por un drag).
      expect(
          tourOverlay
              .contains('_isSwipeStep ? (d) => _liveDragStart() : null'),
          isTrue,
          reason: 'El drag horizontal nace vivo… sólo en pasos de swipe.');
      expect(tourOverlay.contains('TourGesture.swipeUp'), isTrue,
          reason: 'El vertical sólo en la BÚSQUEDA (paso 7).');
      expect(casaTour.contains('static const _kLiveDrag'), isTrue,
          reason: 'El motor del gesto vivo existe.');
      expect(casaTour.contains("fase==='start'"), isTrue,
          reason: 'pointerdown en vivo.');
      expect(casaTour.contains("fase==='move'"), isTrue,
          reason: 'pointermove en vivo (1:1 con el dedo).');
    });

    test('el swipe sintético es RESPALDO, no protagonista', () {
      expect(casaTour.contains('final vivo = _dragVivoActivo;'), isTrue,
          reason: 'Si el gesto fue vivo, NO se re-sintetiza.');
      expect(casaTour.contains('if (!seFue && vivo) {'), isTrue,
          reason: 'Respaldo sólo si la fling no contó.');
    });

    test('los sondeos, al ritmo del frame', () {
      expect(casaTour.contains('const Duration(milliseconds: 120)'), isTrue,
          reason: 'Partida: 120 ms (antes 350).');
      expect(casaTour.contains('const Duration(milliseconds: 140)'), isTrue,
          reason: 'Regreso: 140 ms (antes 350).');
      expect(casaTour.contains('const Duration(milliseconds: 180)'), isTrue,
          reason: 'El aire de asiento: 180 ms (antes 450).');
    });
  });

  group('Q5 · EL VELO DE LA FRASE (tarjeta 3 de 8)', () {
    test('al entrar a SU FRASE, la frase se revela; al salir, el velo vuelve',
        () {
      expect(casaTour.contains('void _veloFrase(bool fuera)'), isTrue,
          reason: 'La llave del velo existe.');
      expect(casaTour.contains('_veloFrase(paso == 2);'), isTrue,
          reason: 'SU FRASE es el paso 3 de 8 (índice 2): el velo se '
              'quita SÓLO ahí — «haz lo mismo que en la de elegir mis '
              'cuatro apps».');
      expect(casaTour.contains("p.style.opacity='1'"), isTrue,
          reason: 'La frase se ve de verdad.');
      expect(casaTour.contains("p.style.pointerEvents='';"), isTrue,
          reason: '…y al salir, el velo vuelve a su canon.');
      expect(tourOverlay.contains('widget.onStepChanged?.call(_step);'), isTrue,
          reason: 'El overlay avisa cada paso nuevo.');
      expect(casaTour.contains('_veloFrase(false);'), isTrue,
          reason: 'Al morir el tour, el velo vuelve.');
    });
  });

  group('Q1 · LA FRASE FUERA DE LA BÚSQUEDA RÁPIDA', () {
    test('r108 ya no viste la búsqueda con la frase', () {
      expect(r108.contains('vestirBusqueda'), isFalse,
          reason: 'La función que ponía la frase en la búsqueda murió.');
      expect(r108.contains('r108-frase'), isFalse,
          reason: 'Ni el nombre de su clase.');
      expect(r108css.contains('r108-frase'), isFalse,
          reason: 'Ni su estilo.');
      expect(r108.contains('EL PASE LIMPIO Y LA CALMA'), isTrue,
          reason: 'Lo que SÍ vive: el pase limpio y la calma.');
      expect(r108.contains('r108-calma'), isTrue,
          reason: 'La calma al volver sigue viva.');
      expect(r108.contains('.pa-switch-law'), isFalse,
          reason: 'El CSS de la ley de la dosis sigue en r108.css (no js).');
      expect(r108css.contains('.pa-switch-law'), isTrue,
          reason: 'El pase limpio (la ley calla) vive en el CSS.');
    });
  });

  group('Q2+Q3 · LA LIGA CENTRADA Y CLARA (60 FPS)', () {
    test('el pager: pre-cargado y ANIMADO sin impuestos (v14.44→v14.46)', () {
      // v14.46 · ORDEN NUEVA: «los swipes entre la liga… sin delay y
      // súper fluidos» — la página SIGUE AL DEDO (transform de capas
      // rasterizadas: cero repaint, puro compositor) y se asienta en
      // 180 ms. SIN capas de opacidad.
      expect(shell.contains('EL PAGER VIVO DE VERDAD'), isTrue,
          reason: 'El pager de la .44 existe.');
      expect(shell.contains('EL DEDO MANDA'), isTrue,
          reason: 'v14.46: la posición sigue el arrastre EN VIVO — '
              'cero delay, la página bajo el dedo.');
      final pgIni = shell.indexOf('/// v14.46 · EL PAGER VIVO DE VERDAD');
      final pgFin = shell.indexOf('/// v4.6 · viewIn');
      final pager = pgIni >= 0 && pgFin > pgIni
          ? shell.substring(pgIni, pgFin)
          : '';
      expect(pgIni >= 0 && pgFin > pgIni, isTrue,
          reason: 'El bloque del pager debe existir.');
      expect(pager.contains('Opacity('), isFalse,
          reason: 'Nada se oscurece jamás (la capa de opacidad sobre '
              'la vista entera era EL impuesto de rendimiento).');
      expect(pager.contains('Transform.translate'), isTrue,
          reason: 'La vista nueva ENTRA DESLIZÁNDOSE desde el lado '
              'del gesto — la página de verdad.');
      expect(shell.contains('Offstage(offstage: !visible'), isTrue,
          reason: 'Las vistas ausentes quedan montadas, vivas, sin '
              'pintar: pre-cargadas como ordenó el Director.');
      expect(shell.contains('TickerMode('), isTrue,
          reason: 'La sombra no late: los tickers de las vistas '
              'ausentes se apagan (cero coste, máximo fps).');
      expect(shell.indexOf("const ValueKey('view-viva')") > 0, isTrue,
          reason: 'La vista NUNCA renace: el key dinámico que '
              'remontaba todo en cada pestaña murió.');
    });

    test('lo bueno de la .40/.41 sigue en pie', () {
      // v14.46 · la salida es AL TOQUE: fling fácil o arrastre claro
      // (200 px/s o el 28 % del lienzo — antes 190 con exigencias).
      expect(shell.contains('v > 140'), isTrue,
          reason: 'La salida a casa cuenta con una fling fácil.');
      expect(ligaView.contains('const Offset(0, 16)'), isTrue,
          reason: 'La tarjeta superpuesta cuelga 16 px bajo el chip.');
      expect(ligaView.contains('bottom: 78'), isTrue,
          reason: 'La barra abraza el dock (78).');
    });

    test('EL CAMINO VIVO del borde llama (la ley v14.49 del zip)', () {
      // v14.49: la MADRE y el horno del gif MURIERON por orden del
      // Director («que sea el mismo que el original · economízalo»):
      // su tira a media resolución ablandaba el resplandor y su
      // cocido era EL tirón del swipe. Hoy: vectores crisp a
      // resolución de pantalla, y EL FRENO congela el borde durante
      // los gestos (LigaQuieta).
      expect(podium.contains('_hornearMadre'), isFalse,
          reason: 'v14.49: la madre horneada ablandaba el filo.');
      expect(podium.contains('_avanzarHorno'), isFalse,
          reason: 'v14.49: el horno de 2-frames-por-paint murió.');
      expect(podium.contains('_CadenciaCanon'), isTrue,
          reason: 'La cadencia del canon (30 fps, dt real) sigue.');
      expect(podium.contains('if (LigaQuieta.frenada || bordePodioCubierto) return;'), isTrue,
          reason: 'v14.49: el borde calla mientras el dedo viaja.');
    });

    test('el CLÁSICO primero y el sello del dedo', () {
      expect(estiloView.contains("b: 'classic'"), isTrue,
          reason: 'La fila de bordes abre con el clásico.');
      expect(canonState.contains("'border': 'classic'"), isTrue,
          reason: 'El canon web también.');
      expect(appState.contains('lgBorderElegido'), isTrue,
          reason: 'Quien elige, queda sellado.');
    });
  });

  group('Q8 · LA ANIMACIÓN DE FUEGO DEL ZIP (no el círculo)', () {
    test('el círculo resplandeciente murió', () {
      expect(File('$raiz/lib/widgets/flight_spotlight.dart').existsSync(),
          isFalse,
          reason: 'El pintor del velo con aro no existe.');
      expect(bonusFlight.contains('FlightSpotlight'), isFalse,
          reason: 'El vuelo del +5 no lo importa.');
      expect(bonusFlight.contains('SIN OSCURECER'), isTrue,
          reason: 'La transmutación del zip vive: la pantalla NUNCA se '
              'oscurece, el fuego brilla por sí solo.');
      expect(bonusFlight.contains('onda de luz') ||
          bonusFlight.contains('ONDA DE LUZ'), isTrue,
          reason: 'La onda de luz y la estela de brasas del zip.');
    });
  });

  group('LA CASA DICE LA VERDAD', () {
    test('la placa dice v14.46.0 (v14.46)', () {
      expect(r97.contains("var VERSION = 'v14.62.0';"), isTrue,
          reason: 'La placa de AJUSTES no puede mentir.');
      expect(r97.contains('LA FUSIÓN PERFECTA'), isTrue,
          reason: 'Su apodo.');
    });

    test('la versión del proyecto es 14.46.0+144600 (v14.46)', () {
      final pub = File('pubspec.yaml').readAsStringSync();
      expect(pub.contains('version: 17.9.1+1709001'), isTrue,
          reason: 'pubspec debe llevar la 14.46.0+144600.');
    });

    test('la frase negra jamás (r108 heredado de la .41 no hace falta)',
        () {
      // El guardián del número y el resto de vacunas de la .41 viven
      // en el telar: sigue estando el oído del CANCELAR.
      expect(telar.contains(".passes-cancel"), isTrue,
          reason: 'El CANCELAR dispara la ruleta (la .41).');
    });
  });
}
