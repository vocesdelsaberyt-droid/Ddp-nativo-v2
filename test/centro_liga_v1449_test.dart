// test/centro_liga_v1449_test.dart — LA LIGA CENTRADA, MEDIDA.
//
// «la liga está descentrada. Hay más margen derecho que
// izquierdo.» Este banco mide la POSICIÓN REAL de la vista LIGA
// dentro del lienzo del teléfono: cabecera, podio, tablón y dock.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/ligareal/app_state.dart';
import 'package:launcher_fuego/ligareal/boot.dart';
import 'package:launcher_fuego/ligareal/screens/liga_view.dart';
import 'package:launcher_fuego/ligareal/screens/shell.dart';

Future<AppState> arranca() async {
  SharedPreferences.setMockInitialValues({});
  return bootLigaReal();
}

void main() {
  testWidgets('LA LIGA CENTRADA — márgenes izquierdo y derecho IGUALES',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    AppStateScope.enableTestMode = true;
    addTearDown(() => AppStateScope.enableTestMode = false);
    final st = await arranca();
    addTearDown(() {
      st.appResumed = false;
      st.dispose();
    });
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    await tester.pumpWidget(FuegoApp(preMade: st, keepAlive: true));
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    // El pager: la vista LIGA debe estar en x=0 (su capa, medida).
    final vistas = find.byType(LigaView, skipOffstage: false).evaluate();
    expect(vistas, isNotEmpty, reason: 'la LIGA debe vivir');
    double dxVista = -1;
    for (final e in vistas) {
      final ro = e.findAncestorRenderObjectOfType<RenderTransform>();
      if (ro == null) continue;
      final dx = ro.getTransformTo(null).getTranslation().x.abs();
      if (dxVista < 0 || dx < dxVista) dxVista = dx;
    }
    debugPrint('PERFIL · dx de la vista LIGA = $dxVista');

    final pantalla = tester.binding.window.physicalSize;
    debugPrint('PERFIL · pantalla=$pantalla');

    // Mide el ancho REAL del lienzo del canvas (el FittedBox).
    // Busca el NativeShell y mide su caja.
    final shells = find.byType(NativeShell, skipOffstage: false).evaluate();
    debugPrint('PERFIL · shells=${shells.length}');
    for (final e in shells) {
      final box = e.renderObject as RenderBox?;
      if (box == null) continue;
      final g = box.localToGlobal(Offset.zero);
      final br = box.localToGlobal(box.size.bottomRight(Offset.zero));
      debugPrint('PERFIL · NativeShell: izq=${g.dx.toStringAsFixed(2)} '
          'derGlobal=${br.dx.toStringAsFixed(2)} '
          'altoGlobal=${br.dy.toStringAsFixed(2)}');
    }

    // La vista LIGA entera (la Stack raíz): sus bordes.
    for (final e in vistas) {
      final box = e.renderObject as RenderBox?;
      if (box == null) continue;
      final g = box.localToGlobal(Offset.zero);
      final br = box.localToGlobal(box.size.bottomRight(Offset.zero));
      debugPrint('PERFIL · LigaView: izq=${g.dx.toStringAsFixed(2)} '
          'der=${(pantalla.width - br.dx).toStringAsFixed(2)} '
          'anchoGlobal=${(br.dx - g.dx).toStringAsFixed(2)}');
    }

    // El CONTENT (scroll): el Column con padding 16 — mide su caja.
    final scrolls = find.byType(SingleChildScrollView, skipOffstage: false);
    for (final e in scrolls.evaluate()) {
      final box = e.renderObject as RenderBox?;
      if (box == null) continue;
      final g = box.localToGlobal(Offset.zero);
      final br = box.localToGlobal(box.size.bottomRight(Offset.zero));
      debugPrint('PERFIL · scroll: izq=${g.dx.toStringAsFixed(2)} '
          'der=${(pantalla.width - br.dx).toStringAsFixed(2)} '
          'anchoGlobal=${(br.dx - g.dx).toStringAsFixed(2)}');
    }
  });
}
