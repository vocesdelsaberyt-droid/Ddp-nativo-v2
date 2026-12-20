// test/liga_borde_viva_v1447_test.dart — EL BORDE ELÉCTRICO, EN EL BANCO.
//
// La denuncia del Director con la app del ZIP viva:
//   · «le doy a eléctrico y no sale» — cambiar el borde desde la
//      pestaña ESTILO debe dejar el podio de LA LIGA ardiendo en
//      eléctrico (y el canvas SIGUE pintando tras el cambio).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/ligareal/app_state.dart';
import 'package:launcher_fuego/ligareal/boot.dart';
import 'package:launcher_fuego/ligareal/widgets/podium_fire.dart';

Future<AppState> arranca() async {
  SharedPreferences.setMockInitialValues({});
  final st = await bootLigaReal();
  return st;
}

/// v14.50 · EL ASENTADO ACOTADO — la casa vive animada: bombeos fijos.
Future<void> asentar(WidgetTester t, [int ms = 2000]) async {
  for (int i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('BORDE ELÉCTRICO desde ESTILO: el podio lo lleva puesto',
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
    expect(find.byType(PodiumFireCanvas, skipOffstage: false), findsNothing,
        reason: 'con CLÁSICO no hay canvas (el filete de oro manda)');

    // El Director elige ELÉCTRICO (lo que hace en ESTILO).
    st.setBorder('electric');
    await asentar(tester, 2000);
    final canvas = find.byType(PodiumFireCanvas, skipOffstage: false);
    expect(canvas, findsOneWidget,
        reason: 'el podio debe montar el canvas con borde eléctrico');
    final w = tester.widget<PodiumFireCanvas>(canvas);
    expect(w.style, 'electric');

    // El estilo persista al cambiar de pestaña y volver (el viaje real).
    st.switchView(AppView.tribu);
    await asentar(tester, 1000);
    st.switchView(AppView.liga);
    await asentar(tester, 1000);
    final w2 = tester.widget<PodiumFireCanvas>(
        find.byType(PodiumFireCanvas, skipOffstage: false));
    expect(w2.style, 'electric',
        reason: 'el borde elegido vive al viajar entre pestañas');

    // Y PINTA de verdad (píxeles encendidos en el canvas del podio).
    final k = find
        .byType(PodiumFireCanvas, skipOffstage: false)
        .evaluate()
        .first;
    final rb = (k.findAncestorRenderObjectOfType<RenderRepaintBoundary>() ??
        k.findRenderObject()) as RenderRepaintBoundary;
    int vivos = 0;
    await tester.runAsync(() async {
      final img = await rb.toImage(pixelRatio: 1.0);
      final data =
          await img.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      img.dispose();
      for (final px in data!.buffer.asUint32List()) {
        if ((px & 0xFF) > 24) vivos++;
      }
    });
    debugPrint('PODIO ELÉCTRICO en la app real: $vivos píxeles');
    expect(vivos, greaterThan(300),
        reason: 'el borde eléctrico debe verse en el podio real');
  }, timeout: const Timeout(Duration(minutes: 3)));

}
