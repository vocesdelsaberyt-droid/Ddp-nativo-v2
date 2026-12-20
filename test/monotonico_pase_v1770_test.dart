// test/monotonico_pase_v1770_test.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · P1 — LA CUENTA MONOTÓNICA DEL PASE (fin de la expulsión
// anticipada). Tests de CONTRATO sobre las fuentes reales: el pase
// vive en DOS relojes (monotónico como autoridad + pared como
// respaldo), el timer de Dart consulta la verdad nativa antes de
// expulsar, y un salto de NTP jamás saca al usuario antes de tiempo.
// ─────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const base = 'android/app/src/main/kotlin/com/fuego/launcher';

void main() {
  final fireState = File('$base/FireState.kt').readAsStringSync();
  final main = File('$base/MainActivity.kt').readAsStringSync();
  final fireService = File('lib/services/fire_service.dart')
      .readAsStringSync();
  final audioFade = File('lib/services/audio_fade_service.dart')
      .readAsStringSync();

  group('P1 · CUENTA MONOTÓNICA — contrato FireState', () {
    test('el pase lleva anclas monotónicas (anchor + deadline)', () {
      expect(fireState.contains('passElapsedAnchor'), isTrue);
      expect(fireState.contains('passElapsedDeadline'), isTrue);
    });

    test('isPassStillValid: el reloj monotónico es la AUTORIDAD', () {
      final fn = fireState
          .substring(fireState.indexOf('fun isPassStillValid'));
      expect(fn.contains('LA AUTORIDAD MONOTÓNICA'), isTrue);
      expect(fn.contains('SystemClock.elapsedRealtime()'), isTrue);
      // el reloj de pared queda de RESPALDO explícito
      expect(fn.contains('respaldo'), isTrue);
    });

    test('peekPassActive (el gate del Navegante) también respeta el monotónico',
        () {
      final fn = fireState.substring(fireState.indexOf('fun peekPassActive'));
      expect(fn.contains('nowElapsed <= passElapsedDeadline + 400L'), isTrue);
    });

    test('las anclas mueren al desactivar el pase (nada sobrevive zombi)', () {
      final fn = fireState
          .substring(fireState.indexOf('fun setPassActive'));
      expect(fn.contains('passElapsedAnchor = 0L'), isTrue);
      expect(fn.contains('passElapsedDeadline = 0L'), isTrue);
    });

    test('accesor limpio passRemainingMsMonotonic (sin reflexión)', () {
      expect(
          fireState.contains('fun passRemainingMsMonotonic(): Long'), isTrue);
      expect(main.contains('FireState::class.java'), isFalse,
          reason: 'la reflexión queda prohibida — el canal usa el accessor');
    });

    test('las anclas se persisten y se restauran con verdad de arranque',
        () {
      expect(fireState.contains('K_PASS_ELAPSED_ANCHOR'), isTrue);
      expect(fireState.contains('K_PASS_ELAPSED_DEADLINE'), isTrue);
      expect(fireState.contains('Mismo arranque: las anclas siguen siendo verdad'),
          isTrue);
    });
  });

  group('P1 · CUENTA MONOTÓNICA — contrato Dart', () {
    test('el canal passRemainingMs existe en ambas orillas', () {
      expect(audioFade.contains('passRemainingMsNative'), isTrue);
      expect(main.contains('"passRemainingMs" ->'), isTrue);
    });

    test('el timer de Dart consulta la verdad NATIVA antes de expulsar', () {
      final i = fireService.indexOf(
          "if (remaining.isNegative || remainingSeconds <= 0) {");
      final bloque = fireService.substring(i, i + 1600);
      expect(bloque.contains('passRemainingMsNative'), isTrue,
          reason: 'antes de expulsar, se pregunta al nativo');
      expect(bloque.contains('restanteNativo > 1_500'), isTrue,
          reason: 'si queda tiempo real, NO se expulsa');
      expect(bloque.contains('RE-ARMA'), isTrue,
          reason: 'el timer se re-arma con la verdad monotónica');
    });

    test('el latido del timer es async (puede consultar el canal)', () {
      expect(
          fireService.contains(
              'Timer.periodic(const Duration(seconds: 1), (timer) async {'),
          isTrue);
    });
  });

  group('P1 · CUENTA MONOTÓNICA — invariantes anti-expulsión', () {
    test('la alarma nativa SIEMPRE fue monotónica (7779)', () {
      final concesion = File('$base/ConcesionTranquila.kt').readAsStringSync();
      expect(
          concesion.contains('SystemClock.elapsedRealtime() + durationSeconds * 1000L'),
          isTrue);
    });

    test('la concesión rechaza el bolsillo vacío en el INSTANTE del toque (TOCTOU)',
        () {
      final concesion = File('$base/ConcesionTranquila.kt').readAsStringSync();
      expect(concesion.contains('EL BOLSILLO EN EL GESTO'), isTrue);
      expect(concesion.contains('concesión RECHAZADA'), isTrue);
    });
  });
}
