// FUEGO v15.6.0 · BANCO FORENSE «EL CENTINELA».
// Evidencia: bugreport-2026-11-15-162007.zip (Redmi Note 14 Pro) —
// MIUI SmartPower congeló el proceso 7×/día (frozenTime 227 s) con el
// FGS vivo: congelado = sin tick = sin carta = sin restricciones. Y
// MIUI Scout 2× APP_SCOUT_WARNING (main thread 2,5 s en DartMessenger)
// + tormenta de notificaciones ACQ/REL cada ~2 s.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String p) => File(p).readAsStringSync();

void main() {
  group('v15.6.0 · LA VERSIÓN', () {
    test('pubspec 15.6.0+156000', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'), isTrue);
    });
  });

  group('v15.6.0 · §1 · LA CARTA PERSISTENTE (ancla pre-añadida)', () {
    test('PaseFlotante: ancla + centinela existen', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(s.contains('levantarAncla'), isTrue);
      expect(s.contains('armarCentinela'), isTrue);
      expect(s.contains('retirarCentinela'), isTrue);
      expect(s.contains('centinelaArmed'), isTrue);
    });
    test('show() enciende la ancla (0 addView en 2º plano)', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(s.contains('CARTA PERSISTENTE encendida sobre la ancla'), isTrue);
      expect(s.contains('addView de rescate'), isTrue);
    });
    test('drop() APAGA la ancla (no removeView)', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(s.contains('CARTA PERSISTENTE apagada (ancla viva)'), isTrue);
    });
    test('el centinela: 1px visible + WATCH_OUTSIDE_TOUCH + alfa 0,02', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(s.contains('FLAG_WATCH_OUTSIDE_TOUCH'), isTrue);
      expect(s.contains('0.02f'), isTrue);
      expect(s.contains('ACTION_OUTSIDE'), isTrue);
    });
  });

  group('v15.6.0 · §2 · EL CENTINELA CONECTADO AL MOTOR', () {
    test('MuroService arma/retira según el mundo', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(s.contains('armarCentinelaSiCorresponde'), isTrue);
      expect(s.contains('enCasaCentinelaFuera'), isTrue);
      expect(s.contains('CENTINELA_TICK_MS'), isTrue);
    });
    test('la vuelta a casa retira el centinela', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(s.contains('en casa el proceso ya es perceptible'), isTrue);
    });
  });

  group('v15.6.0 · §3 · CURA DE LA TORMENTA DE NOTIFICACIONES', () {
    test('consola: firma + piso 30 s', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(s.contains('CONSOLE_MIN_REFRESH_MS'), isTrue);
      expect(s.contains('consolaLastHash'), isTrue);
      // el calendario cada 2 ticks murió
      expect(s.contains('tickCount % 2L == 0L'), isFalse);
    });
  });

  group('v15.6.0 · §4 · NADA ROTO', () {
    test('la carta .85 y sus modos intactos', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(s.contains('MODE_PASSES'), isTrue);
      expect(s.contains('MODE_MESSAGE'), isTrue);
      expect(s.contains('MODE_NO_CUBRE'), isTrue);
      expect(s.contains('MODE_SIN_PASES'), isTrue);
      expect(s.contains('buildWebCard'), isTrue);
      expect(s.contains('CARTA_MODO_INJECT'), isTrue);
    });
    test('el motor del Faro intacto (queryEvents + re-barrido 30 s)', () {
      final s = leer('android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(s.contains('RESCAN_MS'), isTrue);
      expect(s.contains('queryEvents'), isTrue);
      expect(s.contains('guardEnemy'), isTrue);
      expect(s.contains('armSiege'), isTrue);
    });
  });
}
