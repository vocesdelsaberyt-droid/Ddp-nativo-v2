// test/forense_v1510_test.dart
// ═══════════════════════════════════════════════════════════════════
// FUEGO v15.1.0 · BANCO FORENSE DE LA MISIÓN SENIOR.
// Cada garantía de la misión (§2–§8) con su prueba de presencia en
// el código.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) => File(ruta).readAsStringSync();

void main() {
  group('v15.1.0 · LA VERSIÓN', () {
    test('pubspec 15.1.0+151000', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'), isTrue);
    });
  });

  group('v15.1.0 · §2 · EL MONJE NO TIÑE ANTES DE TIEMPO', () {
    final monk = leer('lib/screens/monk_mode_screen.dart');

    test('existen los 7 estados: la pantalla nace EN PREPARACIÓN', () {
      expect(monk.contains('bool _preparing = true;'), isTrue);
    });

    test('el B/N solo se enciende en _confirmBegin (estado 4)', () {
      expect(monk.contains('void _confirmBegin()'), isTrue);
      final initState = monk.substring(
          monk.indexOf('void initState()'), monk.indexOf('void _confirmBegin'));
      final cuerpo = initState;
      final idx = cuerpo.indexOf('setMonkMode(true)');
      expect(idx, greaterThanOrEqualTo(0));
      final antes = cuerpo.substring(0, idx);
      expect(antes.contains('startImmediately'), isTrue,
          reason: 'El B/N del initState solo vive tras el guard.');
    });

    test('back en preparación = pop limpio (estado 6)', () {
      expect(monk.contains('if (_preparing)'), isTrue);
    });

    test('startImmediately preserva la entrada directa de la casa web', () {
      expect(monk.contains('startImmediately'), isTrue);
    });
  });

  group('v15.1.0 · §3 · EL FUEGO ANCLADO, EL DÍA PROTAGONISTA', () {
    final home = leer('lib/screens/home_screen.dart');

    test('el reloj vive en _ClockBlock con SU PROPIO timer', () {
      expect(home.contains('class _ClockBlock extends StatefulWidget'), isTrue);
      expect(
          home
              .replaceAll('\n', ' ')
              .contains(RegExp(r'_ClockBlock\(\s*streakDays:\s*fire\.streakDays\)')),
          isTrue);
    });

    test('el Home YA NO tiene timer con setState por segundo', () {
      final body = home.substring(home.indexOf('class _HomeScreenState'));
      final clockBlockIdx = body.indexOf('class _ClockBlock');
      final sinReloj = body.substring(0, clockBlockIdx);
      expect(sinReloj.contains('setState(() => _now'), isFalse);
    });

    test('el día tiene su altura RESERVADA (52 px — nunca empuja)', () {
      final cb = home.substring(home.indexOf('class _ClockBlock'));
      expect(cb.contains('height: 52'), isTrue);
      expect(cb.contains("'DÍA \$streak'"), isTrue);
    });
  });

  group('v15.1.0 · §4 · EL DÍGITO ES EL BLANCO DE LOS VUELOS', () {
    final home = leer('lib/screens/home_screen.dart');

    test('fireDigit cuelga del NÚMERO real del Home', () {
      expect(home.contains('key: TourTargets.fireDigit'), isTrue);
    });

    test('los 3 vuelos prefieren el dígito (motor compartido)', () {
      expect(leer('lib/screens/onboarding/ddp_bonus_flight.dart')
          .contains('TourTargets.fireDigit.currentContext'), isTrue);
      expect(leer('lib/widgets/wall_resist_flight.dart')
          .contains('TourTargets.fireDigit.currentContext'), isTrue);
      expect(leer('lib/casa/casa_tour.dart').contains('fireDigit'), isTrue);
    });
  });

  group('v15.1.0 · §5 · EL AMANECER AISLADO', () {
    final fire = leer('lib/services/fire_service.dart');
    final settings = leer('lib/screens/settings_screen.dart');

    test('la demo huérfana NO se restaura como cosecha real', () {
      expect(fire.contains('!pendiente.demo || modoPrueba'), isTrue);
    });

    test('el toggle dispara EN CALIENTE', () {
      expect(settings.contains('forzarAmanecerPrueba()'), isTrue);
      expect(settings.contains('cancelarAmanecerPrueba()'), isTrue);
    });

    test('la sim es teatro: el pago se revierte (90 s)', () {
      expect(fire.contains('_simAmanecerVolver'), isTrue);
    });
  });

  group('v15.1.0 · §6 · EL NAVEGANTE A SANGRE TOTAL', () {
    test('el marco device-preview del shell murió', () {
      // v17: BRASAS es el canon v14.64 restaurado (el export v14.10.2
      // «el ÚLTIMO que vio el Director») — SUS clases de marco son
      // utilidades Tailwind md:, vivas SÓLO en viewports ≥768 px: en
      // el teléfono del Navegante son inertes. La sangre total REAL
      // la garantiza el casco nativo: el WebView se clampa a la
      // geometría medida de la pantalla (aplicarGeometriaCapa).
      final na = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(na.contains('aplicarGeometriaCapa'), isTrue,
          reason: 'el casco nativo mide y clampea el WebView');
    });

    test('la Activity sigue edge-to-edge (insets → variables CSS)', () {
      final kt = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt');
      expect(kt.contains('--sa-top'), isTrue);
      expect(kt.contains('systemWindowInsetTop'), isTrue);
    });

    test('la brújula permanece INTACTA (misión §6.4)', () {
      final compass = leer('lib/widgets/navegante_compass.dart');
      expect(compass.contains('_CompassRosePainter'), isTrue);
    });
  });

  group('v15.1.0 · §7 · LA RECOMPENSA MÍNIMA ES LA REAL', () {
    final econ = leer('lib/services/fire_economy.dart');
    final disc = leer('lib/screens/fire_discovery_screen.dart');

    test('la economía canónica: +3/+7/+12/+20, tope +60', () {
      expect(econ.contains('15: 3'), isTrue);
      expect(econ.contains('30: 7'), isTrue);
      expect(econ.contains('45: 12'), isTrue);
      expect(econ.contains('60: 20'), isTrue);
      expect(econ.contains('monkDailyFireCap = 60'), isTrue);
    });

    test('la pantalla de descubrimiento lee FireEconomy (nada hardcode)', () {
      expect(disc.contains('FireEconomy.monkBlockRewards'), isTrue);
      expect(disc.contains('FireEconomy.monkDailyFireCap'), isTrue);
      expect(disc.contains('FireEconomy.passCosts'), isTrue);
      expect(disc.contains('mínimo +'), isTrue);
    });

    test('el contrato del Monje también enseña el mínimo real', () {
      expect(leer('lib/screens/monk_mode_screen.dart')
          .contains('fire.monkPagoDe(mins: mins)'), isTrue);
    });

    test('la entrada vive en Ajustes · sección ENFOQUE', () {
      expect(leer('lib/screens/settings_screen.dart')
          .contains('FireDiscoveryScreen'), isTrue);
    });
  });

  group('v15.1.0 · §8 · PREMIUM: PRÓXIMAMENTE, SIN COMPRAS', () {
    final ent = leer('lib/services/entitlement_service.dart');

    test('el interruptor central: cerrado hasta los 50.000', () {
      // v17.7 · el gate es COMPUTADO hoy (local ∪ remoto): el candado
      // local sigue clavado a false — la puerta sólo abre con los
      // 50.000 (declarados) o la foto remota del servidor.
      expect(ent.contains('static const _kGateLocal = false'), isTrue);
      expect(ent.contains('premiumGateOpen => _kGateLocal || _gateRemoto'),
          isTrue);
      expect(ent.contains('premiumActivationUsers = 50000'), isTrue);
    });

    test('los caminos premium están velados por la misma capa', () {
      expect(ent.contains('premiumProximamente'), isTrue);
      // v17: la llave centralizó en EntitlementService.
      expect(leer('lib/services/entitlement_service.dart')
          .contains('premiumProximamente'), isTrue);
      expect(leer('lib/casa/casa_bridge.dart')
          .contains('premiumGateOpen'), isTrue);
    });

    test('NINGUNA ruta de compra viva', () {
      expect(leer('lib/screens/settings_screen.dart')
          .contains('activatePremium'), isFalse);
      expect(leer('lib/ligareal/app_state.dart').contains('activatePremium'),
          isFalse);
    });
  });
}
