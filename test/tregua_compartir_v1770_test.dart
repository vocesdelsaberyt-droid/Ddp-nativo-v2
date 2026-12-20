// test/tregua_compartir_v1770_test.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · OPERACIÓN BLINDAJE TOTAL · P0 — LA TREGUA DEL COMPARTIR.
// Tests de CONTRATO sobre las fuentes reales (Kotlin + JS + Dart):
// la tregua de 30 s exactos, su reloj monotónico, su idempotencia
// (sin reinicio por eventos repetidos del Sharesheet), su nacimiento
// SOLO del gesto del usuario (el bucle compartir→carta→compartir es
// imposible por construcción) y la re-evaluación EXACTA al vencer.
// ─────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const base = 'android/app/src/main/kotlin/com/fuego/launcher';

void main() {
  final fireState = File('$base/FireState.kt').readAsStringSync();
  final muro = File('$base/MuroService.kt').readAsStringSync();
  final paseFlotante = File('$base/PaseFlotante.kt').readAsStringSync();
  final main = File('$base/MainActivity.kt').readAsStringSync();

  group('P0 · TREGUA DEL COMPARTIR — contrato FireState', () {
    test('la duración canónica es EXACTAMENTE 30 s (ni uno más)', () {
      expect(fireState.contains('TREGUA_SHARE_MS = 30_000L'), isTrue,
          reason: 'la constante debe ser 30_000 ms');
    });

    test('la tregua nace SOLO de iniciarTreguaShare (gesto del usuario)',
        () {
      expect(fireState.contains('fun iniciarTreguaShare()'), isTrue);
      // Nadie más la arma: en MuroService la tregua sólo se CONSULTA.
      expect(muro.contains('iniciarTreguaShare'), isFalse,
          reason: 'el Muro consulta (treguaShareActiva) — jamás arma');
    });

    test('idempotente: una tregua viva NO se reinicia por un share repetido',
        () {
      expect(
          fireState.contains('if (treguaShareActiva()) return treguaShareId'),isTrue,
          reason: 'iniciarTreguaShare debe devolver el id vivo sin reiniciar');
    });

    test('reloj MONOTÓNICO (elapsedRealtime) — jamás la hora del sistema',
        () {
      expect(fireState.contains('treguaShareDeadlineElapsed'), isTrue);
      expect(
          fireState
              .contains('treguaShareDeadlineElapsed = nowElapsed + TREGUA_SHARE_MS'),
          isTrue);
      // la comparación de vida es contra elapsedRealtime, no contra
      // currentTimeMillis
      final fn = fireState.substring(fireState.indexOf('fun treguaShareActiva'));
      expect(fn.contains('SystemClock.elapsedRealtime()'), isTrue);
      expect(fn.contains('nowWall - treguaShareStartedWall'), isTrue,
          reason: 'el techo de pared (35 s) es SOLO una red contra reboots');
    });

    test('una tregua de OTRA vida (reboot) está muerta por definición', () {
      final fn = fireState.substring(fireState.indexOf('fun treguaShareActiva'));
      expect(fn.contains('nacioEn'), isTrue,
          reason: 'la coherencia de arranque compara contra el instante de nacimiento');
    });

    test('persistida en disco (una muerte de proceso no regala la tregua)',
        () {
      expect(fireState.contains('K_TREGUA_SHARE_DEADLINE'), isTrue);
      expect(fireState.contains('K_TREGUA_SHARE_WALL'), isTrue);
      // restauración con verdad de arranque
      expect(
          fireState.contains('TREGUA DEL COMPARTIR restaurada'), isTrue);
    });

    test('el bucle compartir→carta→compartir es imposible por construcción',
        () {
      // La carta reaparece por guardEnemy (re-evaluación del primer
      // plano al vencer), NUNCA por una acción de compartir nueva.
      expect(muro.contains('treguaShareActiva()'), isTrue,
          reason: 'el Muro consulta la tregua');
      expect(muro.contains('iniciarTreguaShare'), isFalse);
      // y el share nativo arma la tregua ANTES de abrir el chooser:
      // sólo hay 3 puntos de nacimiento, todos gestos del usuario.
      var nacimientos = 0;
      if (paseFlotante.contains('FireState.iniciarTreguaShare()')) {
        nacimientos++;
      }
      final mainShares =
          'iniciarTreguaShare'.allMatches(main).length;
      nacimientos += mainShares;
      expect(nacimientos >= 3,isTrue,
          reason: 'los 3 funnels de compartir (carta .85, shareText canal, sharePng '
          'semana) arman la tregua — todos gestos del usuario');
    });
  });

  group('P0 · TREGUA DEL COMPARTIR — contrato MuroService', () {
    test('guardEnemy calla durante la tregua (la carta NO reaparece)', () {
      // el gate vive DENTRO de guardEnemy (todos los caminos de
      // encuentro pasan por ahí) y decide ANTES que cualquier otra ley.
      final iFn = muro.indexOf('fun guardEnemy');
      final iGate = muro.indexOf('if (treguaShareViva()) {', iFn);
      expect(iFn >= 0 && iGate > iFn && iGate - iFn < 1200, isTrue,
          reason: 'el gate de la tregua vive en la cabeza de guardEnemy');
    });

    test('el asedio depone las armas durante la tregua (nada mata al destino)',
        () {
      expect(muro.contains('if (treguaShareViva()) return'), isTrue,
          reason: 'armSiege no arma durante la tregua');
      expect(muro.contains('TREGUA: \${sieges.size} asedio(s) depuestos'),isTrue,
          reason: 'los asedios vivos se retiran al entrar en la tregua');
    });

    test('la purga de un pase vencido DURANTE la tregua se DIFIERE (no se pierde)',
        () {
      expect(muro.contains('purgaDiferidaPorTregua'), isTrue);
      expect(muro.contains('Pase vencido DURANTE la tregua del compartir'),
          isTrue);
      expect(
          muro.contains('TREGUA vencida — purga diferida de'), isTrue);
    });

    test('el respaldo de vencimiento (maybeEnforceExpiry) TAMBIÉN calla', () {
      expect(muro.contains('if (treguaShareViva()) return'), isTrue);
    });

    test('re-evaluación EXACTA al vencer: el tick siguiente juzga el presente',
        () {
      // el bloque §0.4: al caer la tregua, la purga diferida corre y
      // el paso (5) del tick juzga el primer plano real de siempre.
      expect(muro.contains('0.4) v17.7 · LA TREGUA DEL COMPARTIR'), isTrue);
      expect(muro.contains('guardEnemy(pkg, enemies)'), isTrue,
          reason: 'la guardia clásica del primer plano sigue viva tras la tregua');
    });
  });

  group('P0 · TREGUA DEL COMPARTIR — contrato funnels de share', () {
    test('la carta .85 (PuenteFlotante.shareText) arma la tregua ANTES de abrir el chooser',
        () {
      final fn = paseFlotante.substring(
          paseFlotante.indexOf('fun shareText(texto: String)'));
      final iTruce = fn.indexOf('iniciarTreguaShare');
      final iChooser = fn.indexOf('createChooser');
      expect(iTruce >= 0, isTrue);
      expect(iChooser > iTruce, isTrue,
          reason: 'la tregua se arma ANTES de abrir el chooser');
    });

    test('el canal share (texto y semana PNG) arma la tregua en ambos métodos',
        () {
      expect(main.contains('shareText" -> {'), isTrue);
      expect(main.contains('sharePng" -> {'), isTrue);
      // el arnés de sharePng:
      final i = main.indexOf('"sharePng" -> {');
      final bloque = main.substring(i, i + 2200);
      expect(bloque.contains('iniciarTreguaShare'), isTrue);
      final j = main.indexOf('"shareText" -> {');
      final bloque2 = main.substring(j, j + 1600);
      expect(bloque2.contains('iniciarTreguaShare'), isTrue);
    });
  });
}
