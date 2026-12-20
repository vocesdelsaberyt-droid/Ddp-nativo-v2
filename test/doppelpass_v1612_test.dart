// test/doppelpass_v1612_test.dart
// v16.1.2 · INVARIANTE CRÍTICA del sistema de pases: la verdad del
// pase es la UNIÓN de Dart (timer) y del nativo (FireState) — nunca
// una sola de las dos (adversarial H6). Este test sella:
//   1. La economía de pases (3/día, el 4º intento es peaje).
//   2. onPassUsed NO cobra cuando ya no se puede (idempotencia).
//   3. El contrato de fuente del canal isPassActiveNative y de las
//      consultas en cajón/casa/puente.
//
// ESTADO: examinado y diseñado en la fase 2 — NO ejecutado (sin SDK
// Flutter en el entorno de auditoría). Ejecutar con `flutter test`.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:launcher_fuego/services/fire_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('economía de pases (FireService)', () {
    test('canUsePass arranca en true y agota tras 3 pases', () async {
      SharedPreferences.setMockInitialValues({});
      final fire = FireService();
      await fire.init();
      expect(fire.canUsePass, isTrue,
          reason: 'día fresco: 3 pases disponibles, intentos < 4');

      // Tres pases legítimos (5, 10 y 15 minutos).
      for (final mins in [5, 10, 15]) {
        expect(fire.canUsePass, isTrue);
        await fire.onPassUsed(mins);
      }
      expect(fire.canUsePass, isFalse,
          reason: 'los 3 pases del día están gastados');
      expect(fire.nextAttemptIsPeaje, isTrue,
          reason: 'el intento siguiente es el peaje del 4º intento');
    });

    test('onPassUsed es idempotente: sin pases NO cobra nada', () async {
      SharedPreferences.setMockInitialValues({});
      final fire = FireService();
      await fire.init();
      await fire.devForcePeaje(); // 3/3 pases usados, intento 4
      expect(fire.canUsePass, isFalse);

      final fuegoAntes = fire.intensity;
      final pasesAntes = fire.passesUsedToday;
      await fire.onPassUsed(10); // debe ser un no-op total
      expect(fire.intensity, fuegoAntes,
          reason: 'el guard `if (!canUsePass) return` protege el cobro');
      expect(fire.passesUsedToday, pasesAntes);
    });

    test('el monje manda: canAccessApps false bloquea pases y peaje',
        () async {
      SharedPreferences.setMockInitialValues({});
      final fire = FireService();
      await fire.init();
      await fire.setMonkMode(true);
      expect(fire.canAccessApps, isFalse);
      expect(fire.canUsePass, isFalse);
      await fire.setMonkMode(false);
      expect(fire.canAccessApps, isTrue);
    });
  });

  group('contrato de fuente: la doble verdad curada (v16.1.2)', () {
    test('el canal expone la lectura nativa del pase', () {
      final main =
          File('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt')
              .readAsStringSync();
      expect(main.contains('"isPassActiveNative" ->'), isTrue,
          reason: 'el handler del canal debe existir');
      expect(main.contains('FireState.isPassStillValid()'), isTrue,
          reason: 'la verdad nativa es vivo-Y-no-vencido, no el flag crudo');
    });

    test('cajón, casa y puente consultan Dart ∪ nativo', () {
      final cajon =
          File('lib/screens/app_drawer_screen.dart').readAsStringSync();
      expect(cajon.contains('await AudioFadeService.isPassActiveNative()'),
          isTrue);
      final casa = File('lib/casa/casa_viva_screen.dart').readAsStringSync();
      expect(casa.contains('await AudioFadeService.isPassActiveNative()'),
          isTrue);
      final puente = File('lib/casa/casa_bridge.dart').readAsStringSync();
      expect(puente.contains('await AudioFadeService.isPassActiveNative()'),
          isTrue);
    });

    test('el bolsillo de pases persiste de verdad (fix del fix)', () {
      final fireState =
          File('android/app/src/main/kotlin/com/fuego/launcher/FireState.kt')
              .readAsStringSync();
      // persistNow DENTRO del setter (la v16.1.1 lo añadía al
      // persistNow general pero ningún escritor lo llamaba).
      final i = fireState.indexOf('fun setPassesAvailable');
      final cuerpo = fireState.substring(i, i + 700);
      expect(cuerpo.contains('persistNow()'), isTrue,
          reason: 'adversarial H1: el setter debe persistir él mismo');
      // Y el guard anti-re-attach en attach().
      expect(fireState.contains('if (!passesSyncedByDart)'), isTrue,
          reason: 'adversarial H2: un re-attach no pisa la memoria viva');
    });
  });
}
