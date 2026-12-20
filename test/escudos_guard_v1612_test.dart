// test/escudos_guard_v1612_test.dart
// v16.1.2 · INVARIANTE CRÍTICA: la vela de escudos BLOQUEA de verdad
// (AbsorbPointer real, adversarial: la v16.1.1 lo dejó correcto y este
// test lo impide regresar) y el botín respeta el candado §2.2 sin
// dejar la hoja atascada (adversarial N1).
//
// ESTADO: examinado y diseñado en la fase 2 — NO ejecutado (sin SDK
// Flutter en el entorno de auditoría). Ejecutar con `flutter test`.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/ligareal/widgets/escudos_vela.dart';

void main() {
  testWidgets('la vela absorbe los toques hacia la Liga (§2.2)', (tester) async {
    var tocado = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              // La «Liga» detrás: si la vela no absorbe, esto se pulsa.
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => tocado = true,
                  child: Container(color: Colors.red),
                ),
              ),
              EscudosVela(
                onActivar: () {},
                onSalir: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    // Toque en el MARGEN del velo (x=20: fuera del contenido centrado,
    // que respira con padding horizontal 34). Debe morir en el
    // AbsorbPointer, jamás llegar a la Liga.
    await tester.tapAt(const Offset(20, 300));
    await tester.pump();
    expect(tocado, isFalse,
        reason: 'AbsorbPointer(absorbing: true) — la v16.1.1 lo curó; '
            'la v15.19.3 llevaba absorbing: false (código muerto)');

    // Un drag también debe morir en el velo.
    await tester.dragFrom(const Offset(20, 300), const Offset(100, 0));
    await tester.pump();
    expect(tocado, isFalse);
  });

  test('contrato de fuente: el botín con candado CIERRA la hoja', () {
    final s = File('lib/ligareal/app_state.dart').readAsStringSync();
    final i = s.indexOf('void collectBotin()');
    expect(i, greaterThan(0));
    final cuerpo = s.substring(i, i + 800);
    expect(cuerpo.contains('if (!Escudos.completos)'), isTrue,
        reason: 'el guard §2.2 existe');
    expect(cuerpo.contains('botinOpen = false'), isTrue,
        reason: 'adversarial N1: el no-op dejaba botinOpen/sheetOn '
            'clavados en true (hoja atascada)');
  });

  test('la vela sólo nace si faltan escudos (estado por defecto)', () {
    final s = File('lib/ligareal/widgets/escudos_vela.dart').readAsStringSync();
    expect(s.contains('absorbing: true'), isTrue,
        reason: 'el absorbente debe seguir ABSORBENDO');
    expect(s.contains('AbsorbPointer(absorbing: false)'), isFalse,
        reason: 'el código muerto de la v15.19.3 no debe volver');
  });
}
