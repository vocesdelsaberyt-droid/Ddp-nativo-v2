// banco_podio_1444_test.dart
// ════════════════════════════════════════════════════════════════════
// v14.53 · LA PRUEBA VISUAL DEL ACABADO — la orden del Director: «en
// la tarjeta del primer clasificado aparece una línea debajo del
// borde superior que no debería estar ahí; en la 14.44 no aparecía».
//
// Este banco arranca la LIGA de verdad (FuegoApp, borde clásico),
// rasteriza la tarjeta del 1º y examina LA FRANJA bajo el borde
// superior: busca una línea horizontal clara (el hilo de 1px
// 0x4DFFE9B8 que vivía ahí desde v14.51). Con el acabado 14.44
// restaurado la franja es un DEGRADADO continuo: ningún pico.
// ════════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/ligareal/app_state.dart';
import 'package:launcher_fuego/ligareal/boot.dart';

Future<AppState> arranca() async {
  SharedPreferences.setMockInitialValues({});
  final st = await bootLigaReal();
  return st;
}



Future<void> asentar(WidgetTester t, [int ms = 2000]) async {
  for (int i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  // v17.0.0 · F6: el banco escribe evidencia PNG — el directorio debe
  // existir antes de la primera escritura (antes explotaba con
  // PathNotFoundException en entornos limpios). Los top-level de Dart
  // son PEREZOSOS: la creación vive AQUÍ, en el arranque real.
  Directory('/tmp/my-project/banco-v1453').createSync(recursive: true);
  testWidgets('EL ACABADO 14.44 — ninguna línea bajo el borde del trono',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    AppStateScope.enableTestMode = true;
    addTearDown(() => AppStateScope.enableTestMode = false);
    final st = await arranca();
    addTearDown(() {
      st.appResumed = false;
      tester.pumpWidget(const SizedBox.shrink());
      st.dispose();
    });
    await tester.pumpWidget(FuegoApp(preMade: st, keepAlive: true));
    await asentar(tester, 2600);

    // Con CLÁSICO el podio viste el filete de oro (el caso del zip).
    expect(st.liga.border, 'classic');

    final llave = find.byKey(const ValueKey('trono-tarjeta-1'));
    expect(llave, findsOneWidget, reason: 'la tarjeta del 1º, con su key');
    final card = llave.evaluate().first.findRenderObject() as RenderBox?;
    expect(card, isNotNull);
    // El ancestro RepaintBoundary (el podio entero): la foto se toma
    // de él y la tarjeta se recorta por su rect global.
    final ro = llave.evaluate().first.findAncestorRenderObjectOfType<RenderRepaintBoundary>();
    expect(ro, isNotNull);
    expect(ro!.debugNeedsPaint, isFalse);
    final cGlobal = card!.localToGlobal(Offset.zero);
    final bGlobal = ro.localToGlobal(Offset.zero);

    double? peorPico;
    int? picos;
    await tester.runAsync(() async {
      final img = await ro.toImage(pixelRatio: 2.0);
      final datos = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final b = datos!.buffer.asUint32List();
      // el rect de la tarjeta DENTRO de la imagen (pixelRatio 2.0)
      final x0 = ((cGlobal.dx - bGlobal.dx) * 2.0).round();
      final y0 = ((cGlobal.dy - bGlobal.dy) * 2.0).round();
      final w = (card!.size.width * 2.0).round();
      final h = (card!.size.height * 2.0).round();
      final wImg = img.width;

      double lumaFila(int y) {
        double s = 0;
        var n = 0;
        for (var x = x0; x < x0 + w; x++) {
          final p = b[(y0 + y) * wImg + x];
          s += 0.2126 * ((p >> 16) & 255) + 0.7152 * ((p >> 8) & 255) +
              0.0722 * (p & 255);
          n++;
        }
        return s / n;
      }

      final luma = <double>[for (var y = 0; y < h; y++) lumaFila(y)];

      // LA LÍNEA: una fila MÁS CLARA que sus vecinas en la franja
      // bajo el filo (3..16 px). El hilo de v14.51 (1px, 30% crema
      // sobre el degradado) era un pico de luma local. Hoy: cero.
      var pico = 0;
      var peor = 0.0;
      for (var y = 3; y < math.min(16, h - 2); y++) {
        final delta = luma[y] - (luma[y + 1] + luma[y - 1]) / 2;
        if (delta > 6) {
          pico++;
          peor = math.max(peor, delta);
        }
      }
      picos = pico;
      peorPico = peor;

      // La cordura del degradado 14.44: la parte alta, más CLARA.
      final alta = (luma[4] + luma[6]) / 2;
      final baja = (luma[h - 60] + luma[h - 40]) / 2;
      expect(alta > baja, isTrue,
          reason: 'el degradado dorado de siempre respira hacia abajo');

      // La prueba de la foto, para los ojos del Director (la tarjeta
      // recortada del podio: en la captura vive el trono tal cual).
      final pngTodo = await ro.toImage(pixelRatio: 2.0);
      final bytesTodo =
          await pngTodo.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/my-project/banco-v1453/PREVIA-PODIO-ACABADO-1444.png')
          .writeAsBytesSync(bytesTodo!.buffer.asUint8List());
    });
    expect(picos, 0,
        reason:
            'el hilo está muerto: degradado continuo bajo el borde (peor '
            'pico: ${peorPico?.toStringAsFixed(1)})');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
