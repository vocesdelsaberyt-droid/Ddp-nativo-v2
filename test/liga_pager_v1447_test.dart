// test/liga_pager_v1447_test.dart — EL PAGER BLINDADO, EN EL BANCO.
//
// «al hacer swipes entre las tabs se descentra o al cambiar entre
// clásico eléctrico y llama se descentra y se sale de la pantalla…
// a veces se quedan por la mitad.» La causa: el gesto ROBADO sin
// onHorizontalDragCancel + nadie re-centraba. Esta prueba viaja por
// TODAS las pestañas, cambia el borde en ESTILO y CANCELA un swipe
// a medias: el slot de la vista viva debe quedar SIEMPRE en x=0.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/ligareal/app_state.dart';
import 'package:launcher_fuego/ligareal/boot.dart';
import 'package:launcher_fuego/ligareal/screens/shell.dart'
    show ligaShellExitHook;
import 'package:launcher_fuego/ligareal/screens/liga_view.dart';
import 'package:launcher_fuego/ligareal/screens/estilo2/estilo_view2.dart';
import 'package:launcher_fuego/ligareal/screens/tribu2/tribu_view2.dart';
import 'package:launcher_fuego/ligareal/screens/senda/senda_view.dart';

Future<AppState> arranca() async {
  SharedPreferences.setMockInitialValues({});
  final st = await bootLigaReal();
  return st;
}

void main() {
  testWidgets('PAGER: swipes entre tabs y cambio de estilo, TODO centrado',
      (tester) async {
    tester.view.physicalSize = const Size(371, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    AppStateScope.enableTestMode = true;
    addTearDown(() => AppStateScope.enableTestMode = false);
    final st = await arranca();
    addTearDown(() {
      st.appResumed = false; // el sondeo duerme: el test termina
      st.dispose();
    });
    // el árbol se DESMONTA al final: los tickers vivos (el cursor
    // de la senda, las llamas) mueren con él y el test TERMINA.
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    await tester.pumpWidget(FuegoApp(preMade: st, keepAlive: true));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }

    // EL SLOT DE LA VISTA VIVA debe estar SIEMPRE en x=0 (centrado).
    // (Los vecinos viven legítimamente a ±ancho: no se miden.)
    double dxDeLaVista() {
      final tipos = <Type>[
        LigaView,
        TribuView2,
        SendaView,
        EstiloView2,
      ];
      for (final t in tipos) {
        try {
          final els = find.byType(t, skipOffstage: false).evaluate();
          if (els.isEmpty) continue;
          var mejor = 99999.0;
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
    Future<void> swipe(DragDirection dir) async {
      final g = dir == DragDirection.izq
          ? await tester.startGesture(const Offset(330, 400))
          : await tester.startGesture(const Offset(60, 400));
      // el viaje en PASOS con su tiempo: el recognizer del pager (y
      // el arena de verdad) necesita ver el arrastre vivir.
      final total = dir == DragDirection.izq ? -300.0 : 300.0;
      for (var k = 0; k < 10; k++) {
        await g.moveBy(Offset(total / 10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await swipe(DragDirection.izq); // → TRIBU
    expect(st.view, anyOf(AppView.tribu, AppView.sinTribe));
    await swipe(DragDirection.izq); // → ESTILO
    expect(st.view, AppView.estilo);
    // El Director cambia el borde AQUÍ (la denuncia del descentre).
    st.setBorder('electric');
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(dxDeLaVista(), 0.0,
        reason: 'cambiar el estilo jamás descentra el pager');
    st.setBorder('flame');
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(dxDeLaVista(), 0.0);
    st.setBorder('classic');
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(dxDeLaVista(), 0.0);

    // v17 · v14.62 · EL ARBITRAJE VIGENTE — la puerta SOLO nace en la
    // pestaña LIGA; en TRIBU/ESTILO la derecha vuelve una pestaña
    // atrás y el pager SIGUE vivo (el «desde CUALQUIER pestaña» del
    // v14.58 fue sustituido por orden posterior del Director).
    var salidas = 0;
    ligaShellExitHook = () => salidas++;
    await swipe(DragDirection.der); // desde ESTILO → una pestaña atrás
    expect(salidas, 0, reason: 'la puerta NO nace fuera de LIGA (v14.62)');
    expect(st.view, anyOf(AppView.tribu, AppView.sinTribe),
        reason: 'la derecha en ESTILO = una pestaña atrás');
    expect(dxDeLaVista(), 0.0, reason: 'centrado tras la pestaña');
    await swipe(DragDirection.der); // sinTribe → LIGA (otra atrás)
    expect(st.view, AppView.liga, reason: 'la segunda derecha aterriza en LIGA');
    await swipe(DragDirection.der); // desde LIGA → LA PUERTA
    expect(salidas, 1, reason: 'la derecha ABRE la puerta desde LIGA');
    ligaShellExitHook = null;

    // Swipe CORTO (no cruza): la página vuelve a su sitio.
    final g = await tester.startGesture(const Offset(330, 400));
    await g.moveBy(const Offset(-80, 0));
    await g.up();
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(st.view, AppView.liga, reason: 'no cruzó: sigue donde estaba');
    expect(dxDeLaVista(), 0.0, reason: 'la página volvió a su sitio');

    // Swipe que se CANCELA a medias (un hijo le roba el gesto):
    // tras el robo, el pager JAMÁS queda a medias.
    final g2 = await tester.startGesture(const Offset(330, 400));
    await g2.moveBy(const Offset(-200, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await g2.cancel(); // el sistema o un hijo se quedó con el gesto
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    final dxCancel = dxDeLaVista();
    debugPrint('tras cancel: dx=$dxCancel');
    expect(dxCancel, 0.0,
        reason: 'el gesto cancelado deja el pager EN SU SITIO (la .46 se quedaba a medias)');
  }, timeout: const Timeout(Duration(minutes: 9)));
}

enum DragDirection { izq, der }
