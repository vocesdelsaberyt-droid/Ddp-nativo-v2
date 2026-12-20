// test/economia_v1770_test.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · AUDITORÍA INTEGRAL — cierres de los hallazgos de economía y
// persistencia (L4, L11, L13, L17, L18, L7/L9). Tests de CONTRATO
// sobre las fuentes reales.
// ─────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final fire = File('lib/services/fire_service.dart').readAsStringSync();
  final fireState = File(
          'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt')
      .readAsStringSync();
  final home = File('lib/screens/home_screen.dart').readAsStringSync();
  final peaje = File('lib/screens/peaje_screen.dart').readAsStringSync();
  final muro = File(
          'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt')
      .readAsStringSync();

  group('ECONOMÍA · doppelpass completo (L4)', () {
    test('la home de favoritos consulta la verdad nativa TAMBIÉN', () {
      expect(home.contains('paseVivoGlobal'), isTrue);
      expect(home.contains('await AudioFadeService.isPassActiveNative()'),isTrue,
          reason: 'la unión Dart ∪ nativo vive en las 4 superficies');
    });
  });

  group('ECONOMÍA · rollover del bolsillo (L11)', () {
    test('el día que rueda EMPUJA el bolsillo al nativo', () {
      expect(
          fire.contains(
              'v17.7 · EL ROLLOVER LLEGA AL NATIVO'),
          isTrue);
      expect(
          fire.contains(
              'AudioFadeService.setPassesAvailable(passesRemaining)'),
          isTrue);
    });
  });

  group('ECONOMÍA · una entrada de peaje por app y día (L13)', () {
    test('onPeajeTriggered lleva el paquete y el guard', () {
      expect(fire.contains('onPeajeTriggered({String? appPackage})'), isTrue);
      expect(fire.contains('_peajeEntradasHoy'), isTrue);
      expect(fire.contains('ya cobrada hoy — sin doble cargo'), isTrue);
    });

    test('la pantalla pasa el paquete al cargo', () {
      expect(peaje.contains('onPeajeTriggered(appPackage: widget.appPackage)'),
          isTrue);
    });

    test('la verdad persistida se siembra al renacer (muerte de proceso)', () {
      expect(fire.contains('fuego.peaje.entrada.apps'), isTrue);
      expect(fire.contains('se SIEMBRA en memoria'), isTrue);
    });
  });

  group('ECONOMÍA · topes que son verdad (L17, L18)', () {
    // v17.8.0 · EL CONTRATO EVOLUCIONA CON LA CURA DEL CLAMP INVERTIDO
    // (mandato §8/§11 · auditoría adversarial): la LEY L17/L18 NO
    // cambia (el pago se clava al hueco que queda del tope) pero su
    // letra se blindó — `clamp(0, cap - hoy)` lanza ArgumentError si
    // `hoy > cap` (prefs corruptas o tope rebajado): la muerte
    // silenciosa del pago nº1 de la lista de pantallazos. HOY el
    // hueco se calcula con su propio clamp que JAMÁS cruza el 0:
    //   final huecoX = (cap - hoy).clamp(0, cap);
    //   reward.clamp(0, huecoX);
    // El contrato ancla la ley viva (el hueco clavado), no la letra
    // vieja que rompía. Trazabilidad: test/economia_v1770_test.dart
    // original (v17.7.0) anclaba `reward.clamp(0, cap - hoy)` directo.
    test('la fricción clava el pago al hueco que queda (Modo Difícil incluido)',
        () {
      expect(
          fire.contains(
              'final huecoFric = (frictionDailyCap - _frictionFireHoy).clamp(0, frictionDailyCap);'),
          isTrue);
      expect(fire.contains('final rewardFinal = reward.clamp(0, huecoFric);'),
          isTrue);
    });

    test('el monje re-clampa en el aterrizaje de la brasa', () {
      expect(
          fire.contains(
              'final huecoMonje = (monkDailyFireCap - _monkFireHoy).clamp(0, monkDailyFireCap);'),
          isTrue);
      expect(fire.contains('final reward = rewardBruto.clamp(0, huecoMonje);'),
          isTrue);
    });

    test('el camino muerto (onFocusBlockCompleted) también respeta el tope',
        () {
      final i = fire.indexOf('Future<void> onFocusBlockCompleted');
      final fn = fire.substring(i, i + 1100);
      expect(fn.contains('_ensureMonkTope()'), isTrue);
      expect(
          fn.contains(
              '.clamp(0, huecoMonje)'),
          isTrue);
    });

    test('v17.8.0 · la restauración de topes re-clava el rango (el ArgumentError ya no nace)',
        () {
      expect(
          fire.contains(
              "_monkFireHoy = restMonje.clamp(0, monkDailyFireCap);"),
          isTrue);
      expect(
          fire.contains(
              "_frictionFireHoy = restFric.clamp(0, frictionDailyCap);"),
          isTrue);
    });
  });

  group('ECONOMÍA · drains atómicos (L7, L9)', () {
    test('los drains nativos usan commit síncrono (nada revive tras un kill)',
        () {
      // los 3 drains (carta/volver/sangre) usan commit() síncrono
      expect(
          fireState.contains(
              'sp.edit().putString(K_CARD_PASS_QUEUE, "").commit()'),
          isTrue);
      expect(
          fireState.contains(
              'sp.edit().putString(K_VOLVER_QUEUE, "").commit()'),
          isTrue);
      expect(
          fireState.contains(
              'sp.edit().putString(K_PEAJE_EXIT_QUEUE, "").commit()'),
          isTrue);
    });
  });

  group('ECONOMÍA · el libro del guardián no borra el día que cierra (L14)',
        () {
      test('la poda usa el cálculo de calendario (no aritmética de 24 h)', () {
        final fn = muro.substring(muro.indexOf('fun podarLibroGuardian'));
        expect(
            fn.contains('Calendar.DAY_OF_YEAR, -1') ||
                fn.contains('guardianDayKeyMs(hoy - 24L'),isTrue,
          reason: '«ayer» se calcula con el MISMO corte de vigilia (04:00), '
            'inmune al cambio de hora');
      });
    });
}
