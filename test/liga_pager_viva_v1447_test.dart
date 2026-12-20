// test/liga_pager_viva_v1447_test.dart — EL PAGER VIVO, EN EL BANCO.
//
// La denuncia del Director con la app del ZIP viva:
//   · «la liga a veces se descentra … a veces se quedan por la
//      mitad» — tras swipes entre tabs y cambios de estilo, TODAS
//      las vistas deben quedar centradas (offset 0) y sin página
//      a medias.
// (Archivo separado del test del borde: el toImage/runAsync del
//  banco de píxeles envenenaba el binding de los tests siguientes.)
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/ligareal/app_state.dart';
import 'package:launcher_fuego/ligareal/boot.dart';
import 'package:launcher_fuego/ligareal/screens/shell.dart'
    show ligaShellExitHook;
import 'package:launcher_fuego/ligareal/widgets/podium_fire.dart';
import 'package:launcher_fuego/ligareal/screens/liga_view.dart';
import 'package:launcher_fuego/ligareal/screens/estilo2/estilo_view2.dart';
import 'package:launcher_fuego/ligareal/screens/tribu2/tribu_view2.dart';
import 'package:launcher_fuego/ligareal/screens/senda/senda_view.dart';

Future<AppState> arranca() async {
  SharedPreferences.setMockInitialValues({});
  final st = await bootLigaReal();
  return st;
}

Future<int> pixelesDe(WidgetTester tester, Key k) async {
  final rb = tester.renderObject(find.byKey(k)) as RenderRepaintBoundary;
  final ui.Image img = await rb.toImage(pixelRatio: 1.0);
  final data = await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  img.dispose();
  int vivos = 0;
  for (final px in data!.buffer.asUint32List()) {
    if ((px & 0xFF) > 24) vivos++;
  }
  return vivos;
}


/// v14.50 · EL ASENTADO ACOTADO — la casa vive animada (centinela de
/// reloj, llama, borde): pumpAndSettle JAMÁS termina. Bombeos fijos.
Future<void> asentar(WidgetTester t, [int ms = 2000]) async {
  for (int i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('PAGER: swipes entre tabs y cambio de estilo, TODO centrado',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    AppStateScope.enableTestMode = true;
    addTearDown(() => AppStateScope.enableTestMode = false);
    final st = await arranca();
    // v14.50 · LA LIMPIEZA — PRIMERO el árbol se desmonta (los tickers
    // mueren con él), LUEGO el estado se apaga: el orden inverso
    // dejaba el dispose notificando a oyentes ya muertos.
    addTearDown(() {
      st.appResumed = false;
      tester.pumpWidget(const SizedBox.shrink());
      st.dispose();
    });
    await tester.pumpWidget(FuegoApp(preMade: st, keepAlive: true));
    await asentar(tester, 2000);

    /// v14.50 · LA MEDIDA DEL PAGER DE VERDAD (como el banco del
    /// pager): la VISTA ACTIVA por su tipo, el |dx| MÍNIMO — los
    /// vecinos viven legítimamente a ±ancho (pre-cargados) y el
    /// fondo de ESTILO viaja con su parallax: medir «el Transform
    /// más lejano» era medir al vecino, no a la vista.
    double dxDeVista() {
      final tipos = <Type>[LigaView, TribuView2, SendaView, EstiloView2];
      var mejor = 99999.0;
      for (final t in tipos) {
        try {
          final els = find.byType(t, skipOffstage: false).evaluate();
          if (els.isEmpty) continue;
          for (final e in els) {
            final ro = e.findAncestorRenderObjectOfType<RenderTransform>();
            if (ro == null) continue;
            final dx = ro.getTransformTo(null).getTranslation().x.abs();
            if (dx < mejor) mejor = dx;
          }
          if (mejor < 99998) return mejor;
        } catch (_) {}
      }
      return -1; // sin vistas: raro
    }

    // Viaje completo LIGA→TRIBU→ESTILO→TRIBU→LIGA con flings reales.
    // v14.50 · EL VIAJE EN PASOS (como el banco del pager): el
    // recognizer del pager (y la coalescencia v14.49) necesita ver
    // el arrastre VIVIR — un solo salto de -300 no es un dedo.
    Future<void> swipe(DragDirection dir) async {
      final g = dir == DragDirection.izq
          ? await tester.startGesture(const Offset(330, 400))
          : await tester.startGesture(const Offset(60, 400));
      final total = dir == DragDirection.izq ? -300.0 : 300.0;
      for (var k = 0; k < 10; k++) {
        await g.moveBy(Offset(total / 10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await asentar(tester, 1000);
    }

    await swipe(DragDirection.izq); // → TRIBU
    expect(st.view, anyOf(AppView.tribu, AppView.sinTribe));
    await swipe(DragDirection.izq); // → ESTILO
    expect(st.view, AppView.estilo);
    // El Director cambia el borde AQUÍ (la denuncia del descentre).
    st.setBorder('electric');
    await tester.pump(const Duration(milliseconds: 100));
    await asentar(tester, 1000);
    expect(dxDeVista(), closeTo(0.0, 0.5),
        reason: 'cambiar el estilo jamás descentra el pager');
    st.setBorder('flame');
    await asentar(tester, 1000);
    expect(dxDeVista(), closeTo(0.0, 0.5));
    st.setBorder('classic');
    await asentar(tester, 1000);
    expect(dxDeVista(), closeTo(0.0, 0.5));

    // v17 · v14.62 · EL ARBITRAJE VIGENTE — la puerta SOLO nace en
    // la pestaña LIGA (el «desde CUALQUIER pestaña» del v14.58 fue
    // sustituido por orden posterior del Director): en TRIBU/ESTILO
    // la derecha vuelve una pestaña atrás y el pager SIGUE vivo;
    // izquierda = el pager; el dock = directo.
    var salidas = 0;
    ligaShellExitHook = () => salidas++;
    await swipe(DragDirection.der); // desde ESTILO → una pestaña atrás
    expect(salidas, 0,
        reason: 'v14.62: la puerta NO nace fuera de LIGA');
    expect(st.view, anyOf(AppView.tribu, AppView.sinTribe),
        reason: 'v14.62: la derecha en ESTILO = una pestaña atrás');
    expect(dxDeVista(), closeTo(0.0, 0.5),
        reason: 'la pestaña se asienta y el pager queda centrado');
    await swipe(DragDirection.der); // sinTribe → LIGA (otra atrás)
    expect(st.view, AppView.liga, reason: 'la segunda derecha aterriza en LIGA');
    await swipe(DragDirection.der); // desde LIGA → LA PUERTA
    expect(salidas, 1,
        reason: 'v14.62: la puerta responde desde LIGA');
    // un swipe derecho CORTO (sin intención): la puerta respira y
    // vuelve — nada se abre, nada viaja.
    final gDer = await tester.startGesture(const Offset(60, 400));
    for (var k = 0; k < 4; k++) {
      await gDer.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gDer.up();
    await asentar(tester, 1000);
    expect(salidas, 1, reason: 'el arrastre corto no abre (dx < 22 %)');
    expect(st.view, AppView.liga);
    ligaShellExitHook = null;

    // Swipe CORTO (no cruza): la página vuelve a su sitio.
    final g = await tester.startGesture(const Offset(330, 400));
    for (var k = 0; k < 4; k++) {
      await g.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await asentar(tester, 1000);
    // v14.58 · con el arbitraje nuevo la vista SIGUE en ESTILO (la
    // derecha ya no retrocede pestañas: es la puerta a casa).
    expect(st.view, AppView.liga, reason: 'no cruzó: sigue donde estaba');
    expect(dxDeVista(), closeTo(0.0, 0.5), reason: 'la página volvió a su sitio');

    // Swipe que se CANCELA a medias (un hijo le roba el gesto):
    // tras el robo, el pager JAMÁS queda a medias.
    final g2 = await tester.startGesture(const Offset(330, 400));
    for (var k = 0; k < 8; k++) {
      await g2.moveBy(const Offset(-25, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 50));
    await g2.cancel(); // el sistema o un hijo se quedó con el gesto
    await asentar(tester, 2000);
    final dxCancel = dxDeVista();
    debugPrint('tras cancel: dx=$dxCancel');
    expect(dxCancel, closeTo(0.0, 0.5),
        reason: 'el gesto cancelado deja el pager EN SU SITIO (la .46 se quedaba a medias)');
  }, timeout: const Timeout(Duration(minutes: 3)));
}

enum DragDirection { izq, der }
