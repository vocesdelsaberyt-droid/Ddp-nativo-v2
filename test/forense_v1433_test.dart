// test/forense_v1433_test.dart — LAS PRUEBAS DE LA CURA.
//
// 1 · EL ROLLOVER DEL TESTIGO: la pantalla blanca del Director era un
//     bucle infinito (el día de vigilia jamás avanzaba). Esta prueba
//     simula un hueco de 3 días y exige que init() TERMINE.
// 2 · EL BAUTISMO ENTERO: vuelo del +5 → 8 tarjetas → sin explosión.
//     v14.34: el escenario replica AHORA la estructura REAL de la casa
//     (casa_tour.dart — el Stack siempre presente): el overlay vive
//     DENTRO de una Visibility invisible+maintainState MIENTRAS vuela
//     el +5 — el momento exacto en que la Causa B mataba la pantalla.
//     (El test original de la v14.33 usaba la estructura rota y
//     reventaba con «Incorrect use of ParentDataWidget»: sus credenciales
//     de «cero excepciones» nunca pasaron por este banco.)
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/services/fire_service.dart';
import 'package:launcher_fuego/services/witness_service.dart';
import 'package:launcher_fuego/casa/casa_tour.dart';
import 'package:launcher_fuego/casa/amanecer.dart';
import 'package:launcher_fuego/screens/onboarding/ddp_bonus_flight.dart';
import 'package:launcher_fuego/screens/onboarding/ddp_tour_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('LA CURA: rollover de 3 días termina (antes: bucle infinito)',
      () async {
    // Un hueco de 3 días en el libro del testigo: el caso exacto que
    // colgaba el arranque con pantalla blanca.
    final hace3Dias =
        DateTime.now().subtract(const Duration(days: 3));
    SharedPreferences.setMockInitialValues({
      'fuego_witness_day': DateTime(
              hace3Dias.year, hace3Dias.month, hace3Dias.day)
          .millisecondsSinceEpoch,
      'fuego_witness_on': true,
      'fuego_witness_minutes': 42,
    });
    final sw = Stopwatch()..start();
    await WitnessService.init().timeout(const Duration(seconds: 20));
    expect(sw.elapsed.inSeconds, lessThan(15),
        reason: 'el rollover debe terminar (antes era infinito)');
    // La cosecha del amanecer también debe congelar sin colgar.
    final fire = FireService();
    await fire.init().timeout(const Duration(seconds: 25));
    debugPrint('CURA OK · init=${sw.elapsed.inMilliseconds}ms · '
        'amanecer=${fire.amanecerPendiente}');
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets('EL BAUTISMO: vuelo del +5 → tour de 8 tarjetas → fin',
      (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    // runAsync: los awaits con Timer internos (NTP 2 s) necesitan
    // reloj REAL — el reloj virtual del widget-test los congela.
    late FireService fire;
    await tester.runAsync(() async {
      fire = FireService();
      await fire.init().timeout(const Duration(seconds: 25));
    });

    final zonas = CasaZonas(
      clock: const Rect.fromLTWH(16, 32, 212, 85),
      flame: const Rect.fromLTWH(268, -20, 108, 148),
      fireNumber: const Rect.fromLTWH(294, 120, 55, 34),
      fireDigit: const Rect.fromLTWH(294, 120, 30, 34),
      photo: const Rect.fromLTWH(16, 178, 361, 279),
      phrase: const Rect.fromLTWH(24, 470, 345, 75),
      apps: const Rect.fromLTWH(24, 576, 345, 204),
    );

    var tourTerminado = false;
    await tester.pumpWidget(
      ChangeNotifierProvider<FireService>.value(
        value: fire,
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF050505),
            body: _EscenarioBautismo(
              zonas: zonas,
              onTourDone: () => tourTerminado = true,
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(DdpBonusFlightOverlay), findsOneWidget);
    // v14.34 · pacing calibrado con SONDA: el master solo avanza en
    // frames bombeados — pasos de 1 s + 500 ms llevan el vuelo hasta
    // el commit (45→50) y el relevo al tour. (El salto único de 3 s
    // del test v14.33 se saltaba el commit: el premio nunca existía
    // cuando el test miraba.)
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(fire.intensity, 50, reason: 'landWelcomeBonus: 45→50');
    expect(find.byType(DdpTourOverlay), findsOneWidget);
    expect(find.text('TU FUEGO'), findsWidgets,
        reason: 'la tarjeta 1/8 nace');

    for (var paso = 1; paso <= 8; paso++) {
      await tester.pump(const Duration(milliseconds: 700));
      final sig = find.text('SIGUIENTE');
      if (sig.evaluate().isNotEmpty) {
        await tester.tap(sig.first);
        await tester.pump(const Duration(milliseconds: 700));
      } else {
        final geo = tester.getRect(find.byType(DdpTourOverlay).first);
        await tester.dragFrom(geo.center, const Offset(-260, 0));
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(const Duration(milliseconds: 700));
      }
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull,
        reason: 'el tour entero, sin una sola explosión');
    debugPrint('BAUTISMO OK · tourTerminado=$tourTerminado');
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('EL AMANECER: la cinemática cobra frase a frase',
      (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    late FireService fire;
    await tester.runAsync(() async {
      fire = FireService();
      await fire.init().timeout(const Duration(seconds: 25));
      // Congelar una cosecha de prueba (como haría el modo PRUEBA).
      fire.forzarAmanecerPrueba();
    });

    var cobrado = false;
    await tester.pumpWidget(
      ChangeNotifierProvider<FireService>.value(
        value: fire,
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF050505),
            body: Builder(
              builder: (context) => Stack(
                children: [
                  Positioned.fill(
                    child: AmanecerCinematic(
                      cosecha: fire.amanecerCosecha!,
                      fuegoActual: fire.intensity,
                      destinoNumero: const Offset(321, 137),
                      destinoFlama: const Offset(318, 118),
                      onCobrar: () async {
                        cobrado = true;
                      },
                      onDone: () {},
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // La vela → las frases → el vuelo → la llama (todo por bombeos).
    await tester.pump(const Duration(milliseconds: 2800));
    // v14.34: la etiqueta se TECLEA (~62 ms/char) y solo empieza al
    // nacer la fase de frases (2,6 s): sin esta ventana extra el
    // texto aún está a medio escribir (el test de la v14.33 miraba
    // demasiado pronto).
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('HORAS SIN ABRIR EL MÓVIL'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    // Avanzar por las frases.
    await tester.tap(find.byType(AmanecerCinematic));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byType(AmanecerCinematic));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.byType(AmanecerCinematic));
    await tester.pump(const Duration(milliseconds: 800));
    // El vuelo entero: cada línea = vuelo 1,9 s (reloj de prueba,
    // aterriza al 62 %) + rodillo 0,9 s (¡RELOJ REAL!) + 620 ms de
    // desintegración. v14.34: el rodillo de _rodar() mide con
    // DateTime.now() — el bombeo solo NO avanza el reloj real; se
    // necesita el híbrido: esperas reales (runAsync) + bombeo.
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull,
        reason: 'la cinemática del amanecer, sin explosiones');
    expect(cobrado, isTrue,
        reason: 'el ritual completo cobra la cosecha congelada');
    debugPrint('AMANECER OK · cobrado=$cobrado '
        '(fuego ${fire.intensity})');
  }, timeout: const Timeout(Duration(minutes: 3)));
}

class _EscenarioBautismo extends StatefulWidget {
  final CasaZonas zonas;
  final VoidCallback onTourDone;
  const _EscenarioBautismo({required this.zonas, required this.onTourDone});
  @override
  State<_EscenarioBautismo> createState() => _EscenarioBautismoState();
}

class _EscenarioBautismoState extends State<_EscenarioBautismo> {
  bool _vueloActivo = false;
  bool _tourActivo = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _vueloActivo = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    // v14.34 · LA ESTRUCTURA REAL DE LA CASA (casa_tour.dart): el
    // Stack SIEMPRE PRESENTE (fit: expand) le da al Positioned.fill
    // del overlay un padre legítimo incluso con la Visibility
    // INVISIBLE + maintainState — la cura de la Causa B. El momento
    // crítico queda ejercitado: mientras vuela el +5, el tour vive
    // escondido (así mataba la pantalla antes).
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CasaAnclas(zonas: widget.zonas)),
        if (_vueloActivo)
          DdpBonusFlightOverlay(
            onDone: () {
              setState(() {
                _vueloActivo = false;
                _tourActivo = true;
              });
            },
          ),
        Stack(
          fit: StackFit.expand,
          children: [
            Visibility(
              visible: _tourActivo,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DdpTourOverlay(
                    onRevealApps: () {},
                    onFinished: widget.onTourDone,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
