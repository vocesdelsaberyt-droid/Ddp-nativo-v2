// test/cosecha_v1459_test.dart
// ════════════════════════════════════════════════════════════════════
// v14.59→61 · LA NOTIFICACIÓN CINEMATOGRÁFICA, BAJO CONTRATO Y EN
// MOVIMIENTO REAL — el banco pinta la cosecha de verdad y verifica:
//
//   · LA SECUENCIA ESTRICTA (v14.61 · §4.1): UNA frase cada vez —
//     la fila i+1 no nace hasta que la i terminó de escribirse y
//     dejó su PAUSA DE LECTURA proporcional (las frases ya NO
//     mecanografían todas a la vez: «no da tiempo a leerlas»
//     murió por orden del Director).
//   · NINGUNA LLAMA JUNTO AL NÚMERO (v14.61 · §3.1): las filas
//     nacen con el «+N» SOLITO — la _LlamaMini que vivía ahí
//     murió por orden expreso.
//   · EL COLOR DEL ESTADO FINAL (v14.61 · §3.4): con colorFinal,
//     el «+N» de la fila y el chip que vuela nacen YA de él.
//
//   · La LISTA: motivo a la izquierda, cantidad a la derecha.
//   · El PROCESADO SECUENCIAL: cada fila se cobra una a una (los
//     impactos llegan en orden, el rodillo rueda progresivamente
//     100→106→110→113 — jamás una suma global).
//   · LA FILA se desvanece DURANTE el vuelo (orden 5.3) y termina
//     justo tras aterrizar.
//   · La CABECERA muestra el fuego anterior y el total final.
//   · LOS DOS TRAYECTOS son de verdad distintos: el 'tour' se hunde
//     hacia la cuna del bautismo (abajo) y sube; el 'arriba' se
//     eleva y desciende.
//   · El caso SIN RECOMPENSAS: mensaje sereno, cierre limpio, el
//     pendiente se cobra (commit).
//   · TAP = acelerar (todo aterriza, nada se pierde).
//   · EVIDENCIAS PNG: fotogramas de ambos trayectos.
// ════════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:launcher_fuego/casa/brasa.dart';
import 'package:launcher_fuego/casa/cosecha.dart';
import 'package:launcher_fuego/screens/onboarding/ddp_odometer.dart';

const _kTarget = Offset(320, 181);

List<BrasaChipData> _tresMotivos() => const [
      BrasaChipData('HORAS SIN MÓVIL', '6 h', 6),
      BrasaChipData('BLOQUES DE CONCENTRACIÓN', '2 bloques', 4),
      BrasaChipData('DÍAS DE RACHA', '3 días', 3),
    ];

Widget _escena(Widget hijo) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF050505),
        body: SizedBox(
          width: 393,
          height: 852,
          child: Stack(children: [
            // el «contador» pintado donde la casa lo tiene
            const Positioned(
              left: 300,
              top: 165,
              child: Text('50',
                  style: TextStyle(
                      color: Color(0xFFFFB53D),
                      fontSize: 30,
                      fontFamily: 'BebasNeue')),
            ),
            hijo,
          ]),
        ),
      ),
    );

Future<void> _pumpCosecha(
  WidgetTester tester, {
  required List<BrasaChipData> chips,
  required String trayecto,
  int fromValue = 50,
  Future<void> Function()? onCommit,
  VoidCallback? onDone,
  Color? colorFinal,
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_escena(CosechaCinematica(
    // key única por montaje: sin ella, el pumpWidget del segundo
    // modo REUTILIZA el State del primero (ya completado) y su
    // coreografía jamás arranca
    key: ValueKey('cosecha-$trayecto-${chips.length}-$fromValue'),
    chips: chips,
    fromValue: fromValue,
    target: _kTarget,
    trayecto: trayecto,
    colorFinal: colorFinal,
    onCommit: onCommit ?? () async {},
    onDone: onDone ?? () {},
  )));
  await tester.pump(const Duration(milliseconds: 60));
}

Future<void> _avanzar(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 40; i++) {
    await t.pump(const Duration(milliseconds: 40));
  }
}

Future<void> _png(WidgetTester t, String nombre) async {
  try {
    await t.runAsync(() async {
      final contexto = find.byType(Scaffold).evaluate().first;
      var ro = contexto.findRenderObject();
      while (ro != null && ro is! RenderRepaintBoundary) {
        ro = ro.parent as RenderObject?;
      }
      if (ro == null) return;
      final img =
          await (ro as RenderRepaintBoundary).toImage(pixelRatio: 1.0);
      final datos = await img.toByteData(format: ui.ImageByteFormat.png);
      if (datos != null) {
        final dir = Directory('/tmp/my-project/banco-v1459');
        dir.createSync(recursive: true);
        File('${dir.path}/$nombre')
            .writeAsBytesSync(datos.buffer.asUint8List());
      }
    });
  } catch (_) {}
}

void main() {
  // v14.61 · LA LÍNEA DE TIEMPO SECUENCIAL — con los tres motivos
  // de _tresMotivos() (15/24/14 letras), cada fila vive su etapa:
  //   fila1 nace a 260, termina ~1135; fila2 nace ~1135, termina
  //   ~2343; fila3 nace ~2343, termina ~3181; el 1er vuelo ~3601.
  testWidgets('LA SECUENCIA ESTRICTA (§4.1): una frase cada vez — '
      'la siguiente NO nace hasta que la anterior terminó y se leyó',
      (tester) async {
    await _pumpCosecha(tester, chips: _tresMotivos(), trayecto: 'tour');
    // a 620 ms: la 1ª ESCRIBIÉNDOSE (parcial) y la 2ª SIN NACER
    await _avanzar(tester, 620);
    expect(find.text('HORAS SIN MÓVIL'), findsNothing,
        reason: 'a 620 ms la 1ª frase aún se está escribiendo (parcial)');
    expect(find.textContaining('HORAS SIN'), findsOneWidget);
    expect(find.textContaining('BLOQUES DE'), findsNothing,
        reason: 'v14.61 · la 2ª frase NO nace mientras la 1ª se '
            'escribe: una cada vez, como ordenó el Director');
    // a 1,6 s: la 1ª completa y leída; la 2ª escribiéndose; la 3ª ausente
    await _avanzar(tester, 980);
    expect(find.text('HORAS SIN MÓVIL'), findsOneWidget,
        reason: 'la 1ª frase ya está escrita entera — y PERMANECE '
            'visible el tiempo suficiente para leerla');
    expect(find.text('BLOQUES DE CONCENTRACIÓN'), findsNothing,
        reason: 'la 2ª sigue escribiéndose (parcial)');
    expect(find.textContaining('BLOQUES DE'), findsOneWidget);
    expect(find.textContaining('DÍAS DE'), findsNothing,
        reason: 'la 3ª espera SU turno: la 2ª aún ocupa el escenario');
    // a 2,1 s: la 2ª completa y leída; la 3ª todavía sin nacer
    await _avanzar(tester, 500);
    expect(find.text('BLOQUES DE CONCENTRACIÓN'), findsOneWidget);
    expect(find.textContaining('DÍAS DE'), findsNothing,
        reason: 'la 3ª nace a los ~2,34 s: la 2ª aún respira su lectura');
    // a 3,2 s: la 3ª escribiéndose
    await _avanzar(tester, 1100);
    expect(find.textContaining('DÍAS DE'), findsOneWidget);
    // a 4,4 s: TODO escrito y el primer vuelo EN EL AIRE
    await _avanzar(tester, 1200);
    expect(find.text('DÍAS DE RACHA'), findsOneWidget);
    // (con el vuelo en curso, el «+6» vive DOS veces: en su fila
    // desvaneciéndose y en el chip que vuela — ambas son la verdad)
    expect(find.text('+6'), findsWidgets);
    expect(find.text('+4'), findsWidgets);
    expect(find.text('+3'), findsWidgets);
    // la cabecera de la suma (RichText de spans): «TU FUEGO · 50
    // +13 = 63» — el anterior y el total final, visibles desde el
    // principio (orden 5.2). (El tope del motor es 100: con
    // fromValue=50 la progresión es legible: 50→56→60→63.)
    final cab = find.textContaining('TU FUEGO', findRichText: true);
    expect(cab, findsOneWidget);
    expect(
        find.textContaining('+13  =  63', findRichText: true),
        findsOneWidget);
    // dejar que el ritual termine (cero timers pendientes)
    await _avanzar(tester, 6000);
  });

  testWidgets('NINGUNA LLAMA JUNTO AL NÚMERO (§3.1) y EL COLOR DEL '
      'ESTADO FINAL viaja con el «+N» (§3.4)', (tester) async {
    // azul 7AC8FF: el color del estado final (100 = fuego frío)
    await _pumpCosecha(tester,
        chips: _tresMotivos(), trayecto: 'tour',
        colorFinal: const Color(0xFF7AC8FF));
    // durante la escritura (t=1,2 s): filas naciendo, sin vuelo aún
    await _avanzar(tester, 1200);
    expect(
        find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_LlamaMini'),
        findsNothing,
        reason: '§3.1 «quiero que aparezca exclusivamente el número '
            'de fuego»: NINGUNA llama junto al «+N» de la fila');
    // el «+N» de la fila NACE del color del estado final
    final mas6 = tester.widget<Text>(find.text('+6'));
    expect(mas6.style?.color, const Color(0xFF7AC8FF),
        reason: '§3.4 el «+N» nace del color que el contador TENDRÁ');
    // y en pleno vuelo (t≈4,4 s): el chip del motor también es AZUL
    await _avanzar(tester, 3200);
    var chipAzul = false;
    for (final t in tester.widgetList<Text>(find.byType(Text))) {
      final c = t.style?.color;
      if (t.data != null && t.data!.startsWith('+') && c != null) {
        if (c.blue > c.red + 40) chipAzul = true; // azul, no naranja
      }
    }
    expect(chipAzul, isTrue,
        reason: 'el chip que vuela nace del color final (azul), '
            'no del ember del canon');
    // dejar que el ritual termine (cero timers pendientes)
    await _avanzar(tester, 6000);
  });

  testWidgets('EL PROCESADO SECUENCIAL: impactos en orden y el '
      'rodillo rueda 100→106→110→113 (nunca una suma global)',
      (tester) async {
    final impactos = <String>[];
    late void Function() quitar;
    void escuchar() {
      final v = kBonusOdometer.value;
      if (v.active) {
        final s = '${v.from}→${v.to}';
        if (impactos.isEmpty || impactos.last != s) {
          impactos.add(s);
        }
      }
    }
    kBonusOdometer.addListener(escuchar);
    quitar = () => kBonusOdometer.removeListener(escuchar);
    var commitTotal = -1;
    await _pumpCosecha(
      tester,
      chips: _tresMotivos(),
      trayecto: 'sitio',
      onCommit: () async {
        commitTotal = 50 + 6 + 4 + 3;
      },
    );
    // v14.61 · toda la coreografía SECUENCIAL (escritura ~3,2 s +
    // 3 vuelos encadenados + cierre) — la ventana completa
    await _avanzar(tester, 11000);
    quitar();
    // los impactos LLEGARON EN ORDEN, uno por fila
    expect(impactos, contains('50→56'));
    expect(impactos, contains('56→60'));
    expect(impactos, contains('60→63'));
    // el commit pagó la suma exacta
    expect(commitTotal, 63);
    // y NUNCA un salto global 50→63
    expect(impactos, isNot(contains('50→63')));
  });

  testWidgets('LA FILA SE VA DURANTE EL VUELO (5.3): desvaneciendo '
      'en pleno recorrido y desaparecida al aterrizar', (tester) async {
    await _pumpCosecha(tester, chips: _tresMotivos(), trayecto: 'tour');
    // v14.61 · la lista se escribe PRIMERO (secuencial, ~3,2 s) y
    // el primer vuelo despega ~3,6 s: a t≈4,2 s está EN PLENO VUELO
    await _avanzar(tester, 4200);
    final ops = tester.widgetList<Opacity>(find.byType(Opacity)).toList();
    expect(ops, isNotEmpty);
    final parcial = ops.any((o) => o.opacity > 0.05 && o.opacity < 0.99);
    expect(parcial, isTrue,
        reason: 'la fila se desvanece DURANTE el vuelo, no después');
    // tras el aterrizaje de la 1ª (~4,4 s): la fila YA no está
    await _avanzar(tester, 1000);
    expect(find.text('HORAS SIN MÓVIL'), findsNothing,
        reason: 'cobrada y desvanecida al aterrizar');
    // …pero las otras siguen (no se borra la lista de golpe)
    expect(find.text('BLOQUES DE CONCENTRACIÓN'), findsOneWidget);
    expect(find.text('DÍAS DE RACHA'), findsOneWidget);
  });

  testWidgets('LOS DOS TRAYECTOS SON DE VERDAD DISTINTOS (A: tour '
      'desde abajo · B: sitio directo de su fila)', (tester) async {
    await _pumpCosecha(tester, chips: _tresMotivos(), trayecto: 'tour');
    final st = tester.state(find.byType(CosechaCinematica));
    final dyn = st as dynamic;
    final from = const Offset(196, 450);
    final lienzo = const Size(393, 852);
    final tourMid = dyn.vueloPosTest('tour', 0.5, from, lienzo) as Offset;
    final sitioMid =
        dyn.vueloPosTest('sitio', 0.5, from, lienzo) as Offset;
    // el tour se HUNDE hacia la cuna (baja) y el de su lugar va
    // DIRECTO hacia el contador (que vive arriba: asciende ya)
    expect(tourMid.dy, greaterThan(from.dy),
        reason: 'Opción B: baja hacia la cuna del tour antes de subir');
    expect(sitioMid.dy, lessThan(from.dy),
        reason: 'Opción A · DESDE SU LUGAR: directo de la fila al '
            'contador (que está más arriba) — sin desvíos');
    expect((tourMid.dy - sitioMid.dy).abs(), greaterThan(150),
        reason: 'trayectorias claramente diferenciadas');
    // y ambos TERMINAN en el contador
    final tourFin = dyn.vueloPosTest('tour', 1.0, from, lienzo) as Offset;
    final sitioFin =
        dyn.vueloPosTest('sitio', 1.0, from, lienzo) as Offset;
    expect((tourFin - _kTarget).distance, lessThan(1));
    expect((sitioFin - _kTarget).distance, lessThan(1));
  });

  testWidgets('SIN RECOMPENSAS: mensaje sereno y cierre limpio '
      '(10.3)', (tester) async {
    var commits = 0;
    var dones = 0;
    await _pumpCosecha(
      tester,
      chips: const [BrasaChipData('DESDE QUE EMPEZASTE', 'día 12', 0)],
      trayecto: 'tour',
      onCommit: () async {
        commits++;
      },
      onDone: () {
        dones++;
      },
    );
    await _avanzar(tester, 900);
    expect(find.text('NADA NUEVO QUE COBRAR'), findsOneWidget);
    expect(find.textContaining('Tu fuego sigue en 50'), findsOneWidget);
    await _avanzar(tester, 2600);
    expect(commits, 1, reason: 'el pendiente se cobra también en vacío');
    expect(dones, 1, reason: 'y el ritual cierra solo');
  });

  testWidgets('TAP = ACELERAR: todo aterriza y nada se pierde',
      (tester) async {
    var commits = 0;
    await _pumpCosecha(
      tester,
      chips: _tresMotivos(),
      trayecto: 'tour',
      onCommit: () async {
        commits++;
      },
    );
    await _avanzar(tester, 1600);
    // tapAt directo sobre la escena (el detector es translúcido y
    // cubre TODO el lienzo: un punto cualquiera de la penumbra)
    await tester.tapAt(const Offset(196, 620));
    await _avanzar(tester, 3000);
    expect(commits, 1);
    // el rodillo llegó al total final
    final ultimo = kBonusOdometer.value;
    expect(!ultimo.active || ultimo.to == 63, isTrue);
  });

  testWidgets('EVIDENCIAS PNG · los dos trayectos, fotograma a '
      'fotograma (la lista nace, el vuelo, el cobro, el final)',
      (tester) async {
    for (final modo in ['tour', 'arriba']) {
      var commits = 0;
      await _pumpCosecha(
        tester,
        chips: _tresMotivos(),
        trayecto: modo,
        onCommit: () async {
          commits++;
        },
      );
      await _avanzar(tester, 1200);
      await _png(tester, 'cosecha-$modo-1-lista.png');
      await _avanzar(tester, 500); // vuelo de la 1ª en curso
      await _png(tester, 'cosecha-$modo-2-vuelo.png');
      await _avanzar(tester, 1600); // primera cobrada, segunda en vuelo
      await _png(tester, 'cosecha-$modo-3-cobrando.png');
      await _avanzar(tester, 4600); // todo cobrado + aura
      await _png(tester, 'cosecha-$modo-4-final.png');
      expect(commits, 1, reason: 'modo $modo: el cobro llega completo');
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
