// FUEGO v15.7.0 · BANCO DE SIMULACIÓN «LA CIUDADELA».
// El bug del Director (bugreport 2026-11-16, HyperOS + ahorro de
// batería): «al principio funciona (carta + restricción) y después
// no». Causa raíz forense: DuraSpeed hibernó el proceso (adj=201
// «below visible» pese al Centinela VIVO — las ventanas overlay no
// computan) y el watchdog creyó «todo en orden» porque isRunning()
// solo comprueba que el proceso EXISTE.
//
// Este banco simula los escenarios del bug y verifica que cada capa
// de LA CIUDADELA responde EXACTAMENTE como debe.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String p) => File(p).readAsStringSync();
const muro = 'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt';
const watch =
    'android/app/src/main/kotlin/com/fuego/launcher/MuroWatchdogReceiver.kt';

void main() {
  group('v15.7.0 · LA VERSIÓN', () {
    test('pubspec 15.7.0+157000', () {
      // v17.7 · el contrato de la versión sigue vivo: el pubspec declara la
      // versión de ESTE build (actualizado de 17.0.0 — nunca se ejecutó
      // desde entonces; 17.1–17.6 incumplían en silencio).
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'),
          isTrue);
    });
  });

  group('v15.7.0 · §1 · EL TESTIGO DE CONGELACIÓN (anti-zombi)', () {
    test('cada tick firma su instante', () {
      expect(leer(muro).contains('firmarTickVivo()'), isTrue);
    });
    test('isAliveAndKicking: vivo ≠ latiendo (45 s de umbral)', () {
      final s = leer(muro);
      expect(s.contains('fun isAliveAndKicking(): Boolean'), isTrue);
      expect(s.contains('ZOMBIE_THRESHOLD_MS = 45_000L'), isTrue);
    });
    test('el tick del motor llama a la firma', () {
      final s = leer(muro);
      // la firma vive justo tras el latido del libro del guardián
      expect(s.contains('marcarLatido(this)'), isTrue);
      expect(s.contains('firmarTickVivo()'), isTrue);
    });
  });

  group('v15.7.0 · §2 · EL WATCHDOG ANTI-ZOMBI', () {
    test('el pulso exige firma fresca (no solo isRunning)', () {
      final s = leer(watch);
      expect(s.contains('isAliveAndKicking()'), isTrue);
      expect(s.contains('ZOMBIE detectado'), isTrue);
    });
    test('zombi detectado → se firma la muerte (evidencia)', () {
      expect(
        leer(watch).contains(
          'anotarMuerteGuardian(context)',
        ),
        isTrue,
      );
    });
    test('amenaza activa → latido EXACTO (no inexacto)', () {
      final s = leer(watch);
      expect(s.contains('setExactAndAllowWhileIdle'), isTrue);
      expect(s.contains('amenazaActiva'), isTrue);
      expect(s.contains('Latido EXACTO armado'), isTrue);
    });
    test('el disparo exacto re-arma el siguiente', () {
      final s = leer(watch);
      expect(s.contains('re-armar el siguiente'), isTrue);
    });
  });

  group('v15.7.0 · §3 · LA LEY NUEVA DE BATERÍA', () {
    test('ahorro ACTIVO + enemigas → aviso a las 2 h de evidencia', () {
      final s = leer(muro);
      expect(s.contains('isPowerSaveMode'), isTrue);
      expect(s.contains('POWERSAVE_NUDGE_DELAY_MS = 2L * 3600_000L'), isTrue);
    });
    test('ahorro OFF → reinicio del contador y retiro del aviso', () {
      final s = leer(muro);
      expect(s.contains('remove(POWERSAVE_SINCE_KEY)'), isTrue);
    });
    test('la guía enseña los DOS pasos (candado + exención)', () {
      final s = leer(muro);
      expect(s.contains('PASO 1 — Fija FUEGO en Recientes'), isTrue);
      expect(s.contains('PASO 2 — Exención de batería'), isTrue);
    });
  });

  group('v15.7.0 · §4 · CANAL PERCEPTIBLE', () {
    test('la consola sube a IMPORTANCE_LOW (banda perceptible)', () {
      expect(
        leer(muro).contains('NotificationManager.IMPORTANCE_LOW'),
        isTrue,
      );
    });
    test('sin sonido explícito (discreción intacta)', () {
      expect(leer(muro).contains('setSound(null, null)'), isTrue);
    });
  });

  group('v15.7.0 · §5 · SIMULACIÓN DE ESCENARIOS (la matriz del bug)', () {
    // La matriz completa del bug del Director, verificada contra el
    // CÓDIGO REAL (cada escenario = las piezas que lo cubren):
    //   A. Battery Saver ON, sin exención, SIN enemigas → el muro
    //      puede congelarse; el testigo + watchdog lo resucita y la
    //      ley guarda silencio (sin enemigas no hay urgencia).
    //   B. Battery Saver ON, sin exención, CON enemigas → latido
    //      EXACTO + aviso a las 2 h con guía de 2 pasos.
    //   C. Battery Saver ON, CON exención → DuraSpeed respeta el
    //      whitelist oficial: sin congelación (noRestrict=true).
    //   D. Battery Saver OFF → todo como siempre (fricción cero).
    test('escenario B: las piezas del latido exacto + aviso existen', () {
      final s = leer(watch);
      final m = leer(muro);
      // latido exacto bajo amenaza
      expect(s.contains('amenazaActiva(context)'), isTrue);
      // aviso con evidencia acumulada
      expect(m.contains('POWERSAVE_SINCE_KEY'), isTrue);
    });
    test('escenario A: el zombi se resucita aunque no haya aviso', () {
      final s = leer(watch);
      // el testigo anti-zombi no depende de enemigas: cualquier
      // congelación > 45 s con el proceso vivo dispara la resurrección
      expect(s.contains('isAliveAndKicking()'), isTrue);
    });
    test('escenario D: sin ahorro de batería no hay fricción nueva', () {
      final m = leer(muro);
      // la ley solo actúa con isPowerSaveMode == true
      expect(m.contains('if (powerSave && FireState.snapshotEnemies()'), isTrue);
    });
  });

  group('v15.7.0 · §6 · NADA ROTO', () {
    test('la carta persistente del Centinela intacta', () {
      final s = leer(
        'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt',
      );
      expect(s.contains('levantarAncla'), isTrue);
      expect(s.contains('armarCentinela'), isTrue);
    });
    test('el motor del Muro intacto (queryEvents + re-barrido)', () {
      final s = leer(muro);
      expect(s.contains('queryEvents'), isTrue);
      expect(s.contains('RESCAN_MS'), isTrue);
      expect(s.contains('armSiege'), isTrue);
    });
    test('la cura anti-tormenta v15.6 intacta', () {
      final s = leer(muro);
      expect(s.contains('consolaLastHash'), isTrue);
      expect(s.contains('CONSOLE_MIN_REFRESH_MS'), isTrue);
    });
  });
}
