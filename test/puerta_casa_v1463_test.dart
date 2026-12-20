// test/puerta_casa_v1463_test.dart
// ════════════════════════════════════════════════════════════════════
// v14.63 · §1 LA PUERTA A CASA — EL BANCO DE LA SALIDA DETERMINISTA.
//
// La causa raíz que esta versión cura: los swipes DIAGONALES reales
// los ganaba el reconocedor vertical del scroll de la vista LIGA
// (slop euclidiano sin mirar dx + dispatch descendiente-primero).
// Por eso este banco NO inyecta drags horizontales perfectos como
// el de la v14.62: inyecta DEDOS DE VERDAD — diagonales 2:1, 1.2:1,
// verticales con deriva, lentos, cortos, a mitad de gesto — contra
// un scrollable REAL compitiendo en la arena REAL del framework.
// ════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:launcher_fuego/ligareal/app_state.dart';
import 'package:launcher_fuego/ligareal/widgets/puerta_casa.dart';

void main() {
  // ── LA LEY PURA ───────────────────────────────────────────────────
  group('LA LEY PURA (PuertaGesto)', () {
    test('derecha dominante → acepta (incluso en empate cercano)', () {
      expect(PuertaGesto.decidir(11, 0), 'acepta');
      expect(PuertaGesto.decidir(20, 10), 'acepta'); // 2:1
      expect(PuertaGesto.decidir(13, 13), 'acepta'); // 45°: empate → puerta
      expect(PuertaGesto.decidir(60, 50), 'acepta'); // 1.2:1
      expect(PuertaGesto.decidir(20, -15), 'acepta'); // arriba-derecha suave
    });
    test('vertical manda → rechaza (libera la arena YA)', () {
      expect(PuertaGesto.decidir(5, 20), 'rechaza');
      expect(PuertaGesto.decidir(12, 40), 'rechaza'); // deriva derecha
      expect(PuertaGesto.decidir(0, 15), 'rechaza');
      expect(PuertaGesto.decidir(12, -40), 'rechaza'); // arriba con deriva
    });
    test('izquierda → rechaza (el viaje es del pager)', () {
      expect(PuertaGesto.decidir(-12, 0), 'rechaza');
      expect(PuertaGesto.decidir(-60, 5), 'rechaza');
    });
    test('espera en el limbo del slop', () {
      expect(PuertaGesto.decidir(5, 5), 'espera');
      expect(PuertaGesto.decidir(0, 0), 'espera');
    });
    test('elástica y umbrales', () {
      expect(PuertaGesto.elastico(0), 0);
      expect(PuertaGesto.elastico(-30), 0);
      expect(PuertaGesto.elastico(110), closeTo(32, 0.01));
      expect(PuertaGesto.umbralDisparo(371), 56);
      expect(PuertaGesto.umbralDisparo(412), closeTo(61.8, 0.1));
      expect(PuertaGesto.abreAlSoltar, 28);
    });
  });

  // ── LA ARENA REAL (contra un scrollable de verdad) ───────────────
  group('LA PUERTA EN LA ARENA', () {
    Future<void> montar(WidgetTester tester, AppState app,
        void Function() onSalir) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PuertaHost(
            app: app,
            onSalir: onSalir,
            child: ListView(
              children: [
                for (var i = 0; i < 40; i++)
                  ListTile(title: Text('fila $i')),
              ],
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('SWIPE HORIZONTAL CLARO → A CASA (siempre)',
        (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 1, reason: 'swipe claro = A CASA, siempre');
    });

    testWidgets('DIAGONAL 2:1 (el dedo humano) → A CASA — la cura de '
        'la causa raíz', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      // dx=80, dy=40: el scroll VIEJO ganaba esto (dy neto > 18).
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(10, 5));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 1,
          reason: 'la diagonal real ya no la roba el scroll vertical');
    });

    testWidgets('DIAGONAL 1.2:1 → A CASA', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 7; i++) {
        await g.moveBy(const Offset(10, 8));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 1);
    });

    testWidgets('VERTICAL CON DERIVA DERECHA → el scroll recibe SU '
        'gesto y la puerta NO sale (cero interferencia)', (tester) async {
      // NOTA DE ENTORNO: el pipeline drag→Scrollable de este sandbox
      // está roto para LISTAS (un ListView desnudo no scrollea en
      // NINGÚN test — verificado contra el árbol v14.62 prístino),
      // pero la arena de gestos y los reconocedores sí corren de
      // verdad. El «scroll» del banco es un reconocedor vertical
      // REAL (GestureDetector): si la puerta le robara el gesto,
      // sus callbacks jamás llegarían — la misma competencia de la
      // vista LIGA real, observada donde el entorno puede verla.
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      var scrollRecibido = 0;
      double scrollViaje = 0;
      await tester.binding.setSurfaceSize(const Size(412, 915));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PuertaHost(
            app: app,
            onSalir: () => salidas++,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: (d) {
                scrollRecibido++;
                scrollViaje += d.delta.dy;
              },
              child: const SizedBox.expand(
                child: ColoredBox(color: Color(0xFF101010)),
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
      final g = await tester.startGesture(const Offset(200, 450));
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(3, 22));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 0,
          reason: 'lo vertical es del scroll, jamás de la puerta');
      expect(scrollRecibido, greaterThan(0),
          reason: 'el reconocedor vertical GANÓ su arena (la puerta no la robó)');
      expect(scrollViaje, greaterThan(60),
          reason: 'y recibió el viaje ENTERO del dedo');
    });

    testWidgets('SWIPE LENTO Y CORTO (30 px, velocidad 0) → A CASA '
        '(independiente de la velocidad)', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 3; i++) {
        await g.moveBy(const Offset(10, 1));
        await tester.pump(const Duration(milliseconds: 220)); // lento
      }
      await g.up(); // sin fling: velocity ≈ 0
      await tester.pumpAndSettle();
      expect(salidas, 1,
          reason: '30 px con intención, sin velocidad: A CASA igual');
    });

    testWidgets('CORTO DE VERDAD (20 px) → NO sale; la puerta se '
        'cierra con seda', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 2; i++) {
        await g.moveBy(const Offset(10, 2));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 0, reason: 'sin intención suficiente: la puerta se cierra');
    });

    testWidgets('DISPARO A MITAD DE GESTO — la casa nace ANTES de '
        'soltar (inmediato)', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      // 70 px > umbral (max(56, 412*0.15)=61.8): dispara YA.
      for (var i = 0; i < 7; i++) {
        await g.moveBy(const Offset(10, 3));
        await tester.pump();
      }
      expect(salidas, 1,
          reason: 'la salida nace con el dedo aún en pantalla');
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 1, reason: 'y no dispira dos veces');
    });

    testWidgets('IZQUIERDA → NO sale (ese viaje es del pager)',
        (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(300, 450));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(-10, 2));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 0);
    });

    testWidgets('EN TRIBU/ESTILO la puerta calla (sólo la LIGA sale)',
        (tester) async {
      AppState.testMode = true;
      final app = AppState()..view = AppView.tribu;
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(10, 2));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 0, reason: 'la salida a casa vive SOLO en la LIGA');
    });

    testWidgets('CON HOJA MODAL (chromeCede) la puerta respeta al '
        'modal — y lo escucha EN VIVO', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      // El modal nace DESPUÉS del arranque: la puerta debe APAGARSE
      // sola (el bug de la v14.62: la franja no re-accionaba).
      app.sheetOn = true;
      app.notifyListeners();
      await tester.pump();
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 10; i++) {
        await g.moveBy(const Offset(10, 2));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 0, reason: 'el modal manda: su navegación es suya');
      // El modal cae: la puerta VUELVE.
      app.sheetOn = false;
      app.notifyListeners();
      await tester.pump();
      final g2 = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 8; i++) {
        await g2.moveBy(const Offset(10, 2));
        await tester.pump();
      }
      await g2.up();
      await tester.pumpAndSettle();
      expect(salidas, 1, reason: 'caído el modal, la puerta se re-arma');
    });

    testWidgets('UN REBUILD A MITAD DE GESTO NO MATA EL SWIPE (la '
        'lección v14.61 aplicada a la puerta)', (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      final g = await tester.startGesture(const Offset(80, 450));
      for (var i = 0; i < 2; i++) {
        await g.moveBy(const Offset(10, 4));
        await tester.pump();
      }
      // Un rebuild ajeno (el cache, un inherited): el gesto sigue.
      app.notifyListeners();
      await tester.pump();
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(10, 4));
        await tester.pump();
      }
      await g.up();
      await tester.pumpAndSettle();
      expect(salidas, 1, reason: 'el contador vive en el reconocedor');
    });

    testWidgets('TAP simple → nada (los toques pasan a la vista)',
        (tester) async {
      AppState.testMode = true;
      final app = AppState();
      var salidas = 0;
      await montar(tester, app, () => salidas++);
      await tester.tap(find.text('fila 3'));
      await tester.pumpAndSettle();
      expect(salidas, 0);
    });
  });
}
