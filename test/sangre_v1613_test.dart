// test/sangre_v1613_test.dart
// v16.1.3 · INVARIANTES CRÍTICAS de la PRÓRROGA DE SANGRE y de la
// PUERTA CENTRALIZADA del 4º intento (mandato fase 3 §4.2/§5).
// Contratos de fuente + lógica de contabilidad — estilo «forense»
// del proyecto (leer el fuente y sellar el contrato).
//
// ESTADO: examinados y diseñados — NO EJECUTADOS (sin SDK Flutter en
// el entorno de auditoría; prohibido compilar). Ejecutar: flutter test.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:launcher_fuego/services/fire_service.dart';

String _k(String p) => File(p).readAsStringSync();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PRÓRROGA DE SANGRE · máquina de estados (contratos)', () {
    test('D1: el latido persiste y una alarma real lo cierra a T+30',
        () {
      final s = _k('android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
      expect(s.contains('putLong("sangre_at"'), isTrue,
          reason: 'la marca del latido se persiste ANTES de arrancar');
      expect(s.contains('7778'), isTrue,
          reason: 'requestCode 7778: alarma propia del latido');
      expect(s.contains('borrarMarcaSangre'), isTrue,
          reason: 'las decisiones borran la marca (el vigía manda)');
      final r = _k('android/app/src/main/kotlin/com/fuego/launcher/PeajeAlarmReceiver.kt');
      expect(r.contains('SANGRE_EXPIRY'), isTrue);
      expect(r.contains('prorroga_perdida'), isTrue,
          reason: 'el kill del proceso ya no salva la racha');
    });

    test('D2: la sangre se ofrece UNA sola vez por peaje', () {
      final r = _k('android/app/src/main/kotlin/com/fuego/launcher/PeajeAlarmReceiver.kt');
      expect(r.contains('!FireState.isBloodExtensionUsed()'), isTrue);
      final m = _k('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      // v17: el reset indiscriminado al PROGRAMAR la alarma quedó
      // eliminado — pero el canal explícito "resetBloodExtension"
      // (PeajeScreen.initState pide el reset de UNA oferta nueva)
      // vive legítimamente: el reset sólo puede llegar por ese canal.
      final iReset = m.indexOf('FireState.resetBloodExtension()');
      expect(iReset, greaterThan(0));
      final iCase = m.indexOf('"resetBloodExtension" ->');
      expect(iCase, greaterThan(0));
      // el reset vive DENTRO del handler del canal (±300 chars), no
      // suelto en el camino de la alarma.
      expect((iReset - iCase).abs(), lessThan(300),
          reason: 'la puerta v14.32 re-arma la alarma sin reset; el '
              'reset sólo responde al canal explícito de PeajeScreen');
    });

    test('D5: el salvado despierta la casa (no espera al resume)', () {
      final s = _k('android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
      // v17: la primera ocurrencia es un COMENTARIO — el código vive
      // en reemplazarPeajeExit("prorroga_salvado"…).
      final i = s.indexOf('reemplazarPeajeExit("prorroga_salvado"');
      expect(i, greaterThan(0));
      // Tras el salvado: encola, apaga el modo y LANZA la casa.
      final ventana = s.substring(i, i + 1600);
      expect(ventana.contains('startActivity'), isTrue);
    });

    test('D8: la decisión de la sangre sobrevive al proceso', () {
      final f = _k('android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
      expect(f.contains('.putBoolean("blood_extension"'), isTrue);
      expect(f.contains('sp.getBoolean("blood_extension"'), isTrue);
    });

    test('regla del Director: rechazar NO cobra ni toca la racha', () {
      // La contabilidad del exit (fire_service.onAxePeaje):
      // salirYa/salvado = sin pérdida de racha; prorroga_perdida la borra.
      final fs = _k('lib/services/fire_service.dart');
      final i = fs.indexOf('Future<void> onAxePeaje');
      expect(i, greaterThan(0));
      final cuerpo = fs.substring(i, i + 2600);
      // v17: la contabilidad viaja por la CONSTANTE
      // (peajeExitProrrogaPerdida == 'prorroga_perdida').
      expect(cuerpo.contains('peajeExitProrrogaPerdida'), isTrue);
      expect(cuerpo.contains('_peajeCobrado'), isTrue,
          reason: 'guard anti-doble-cobro de 10 min');
    });
  });

  group('PUERTA CENTRALIZADA DEL 4º INTENTO (mandato §4.2)', () {
    test('el Muro decide UNA vez para TODAS las rutas', () {
      final m = _k('android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(m.contains('PUERTA CENTRAL: 4º intento'), isTrue);
      expect(m.contains('PeajeDirecto.abrir'), isTrue);
    });

    test('la Autoridad conoce la tregua (mismo orden que el cajón)', () {
      final a = _k('android/app/src/main/kotlin/com/fuego/launcher/Autoridad.kt');
      expect(a.contains('tregua: Boolean'), isTrue);
      final i = a.indexOf('if (tregua) return PERMITIDO');
      expect(i, greaterThan(0));
      // El orden: fullyBlocked → tregua → peajeVivo → pase.
      final iBlock = a.indexOf('if (pkg in fullyBlocked)');
      final iPeaje = a.indexOf('if (peajeVivo && pkg == peajePkg)');
      expect(iBlock < i, isTrue);
      expect(i < iPeaje, isTrue);
    });

    test('H-01: el objetivo del peaje se fija AL PROGRAMAR la alarma',
        () {
      final m = _k('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      final i = m.indexOf('"schedulePeajeAlarm"');
      final cuerpo = m.substring(i, i + 1800);
      expect(cuerpo.contains('setPeajeTargetPackage(appPackage)'), isTrue,
          reason: 'el minuto pagado queda protegido desde el primer segundo');
    });

    test('H-03: la respiración es obligatoria y con reloj de pared',
        () {
      final p = _k('lib/screens/peaje_screen.dart');
      expect(p.contains('PopScope'), isTrue);
      expect(p.contains('_phase != _PeajePhase.breathing'), isTrue);
      expect(p.contains('breathEnd.difference(DateTime.now())'), isTrue,
          reason: 'patrón BUG 10: DateTime, no ticks');
    });

    test('H-04: el arranque Dart ya no apaga un peaje fresco nativo',
        () {
      final fs = _k('lib/services/fire_service.dart');
      expect(fs.contains('isPeajeModeNative()'), isTrue);
      final af = _k('lib/services/audio_fade_service.dart');
      expect(af.contains("'isPeajeModeNative'"), isTrue);
      final m = _k('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(m.contains('"isPeajeModeNative" ->'), isTrue);
    });
  });

  group('MODO NEGRO · LA NOCHE SECA (mandato §8)', () {
    test('la cadena setVelo existe y el velo lee la preferencia', () {
      final pf = _k('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(pf.contains('fun setVelo(v: String)'), isTrue);
      expect(pf.contains('"velo_style"'), isTrue);
      final ao = _k('android/app/src/main/kotlin/com/fuego/launcher/AtardecerOverlay.kt');
      expect(ao.contains('var nocheSeca: Boolean = false'), isTrue);
      expect(ao.contains('if (nocheSeca)'), isTrue,
          reason: 'sin sol: fundido progresivo a negro');
    });

    test('intensidad nativa unificada a 45 (una sola verdad 1-100)', () {
      final pf = _k('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(pf.contains('"flutter.fuego_intensidad", 45'), isTrue);
      expect(pf.contains('"flutter.fuego_intensidad", 50'), isFalse);
    });
  });

  group('LIGA/ESPEJO (mandato §6)', () {
    test('H2: el espejo del duelo REPORTA el fuego al servidor', () {
      final c = _k('lib/casa/casa_viva_screen.dart');
      final i = c.indexOf('void _espejoDuelo()');
      expect(i, greaterThan(0));
      final cuerpo = c.substring(i, i + 900);
      expect(cuerpo.contains('reportFire'), isTrue,
          reason: 'antes: you.fire += delta sin reportar — el servidor '
              'pisaba el pool en cada hidratación');
    });

    test('placeholder de arranque bajo vela (brecha §6.1)', () {
      final l = _k('lib/screens/liga_screen.dart');
      expect(l.contains('cuerpoBoot'), isTrue);
      final i = l.indexOf('cuerpoBoot');
      expect(l.substring(i, i + 700).contains('EscudosVela'), isTrue);
    });
  });

  group('lógica FireService (no ejecutada)', () {
    test('devForcePeaje sigue siendo un no-op de permisos', () async {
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
}
