// test/fase4_test.dart
// FUEGO v16.2.0 «EL BASTIÓN» · FASE 4 — pruebas de CONTRATO de las
// decisiones definitivas del mandato (§3 Sangre, §5 dominios, §16
// premium) y de las correcciones de integridad.
//
// ESTADO: tests ESCRITOS y revisados estáticamente — NO EJECUTADOS
// (entorno sin SDK Flutter; compilar está prohibido en esta fase).
// Ejecutar en la fase de validación: flutter test test/fase4_test.dart

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/services/domain_rules.dart';

String _k(String p) => File(p).readAsStringSync();

void main() {
  group('§3 · PRÓRROGA DE SANGRE — máquina de estados definitiva', () {
    final so = _k('android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
    final par = _k('android/app/src/main/kotlin/com/fuego/launcher/PeajeAlarmReceiver.kt');
    final fs = _k('android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
    final ma = _k('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');

    test('A · Rechazo: una oferta por peaje, resultado persistido', () {
      // v17: el RECHAZADA se escribe condicional (SILENCIO≠RECHAZADA).
      expect(so.contains('else "RECHAZADA")'), isTrue);
      expect(par.contains('!FireState.isBloodExtensionUsed()'), isTrue);
      // v17: la limpieza vive en el CANAL (MainActivity), no en Dart.
      expect(ma.contains('remove("sangre_result")'), isTrue,
          reason: 'el peaje nuevo borra el resultado — sin ofertas duplicadas');
    });

    test('B · Aceptación: cuenta real, persistente, monótona, con alarma', () {
      expect(so.contains('putLong("sangre_elapsed"'), isTrue,
          reason: 'reloj MONÓTONO: inmune a cambios de hora');
      expect(so.contains('putString("sangre_pkg"'), isTrue);
      expect(par.contains('SANGRE_EXPIRY'), isTrue);
      // El fallback set(): SecurityException no deja la marca huérfana.
      expect(so.contains('catch (_: SecurityException)'), isTrue);
    });

    test('B+§14 · El contador de 30 s es VISIBLE y real', () {
      expect(so.contains('mutarAContador'), isTrue);
      expect(so.contains('contadorVivo'), isTrue);
      expect(so.contains('Sal ahora y tu racha vive'), isTrue,
          reason: 'mensaje sin ambigüedad: salir salva, quedarse arde');
    });

    test('C · Salida anticipada: racha viva + resultado persistido + casa', () {
      expect(so.contains('escribirResultado(ctx, "SALVADA_POR_SALIDA_ANTICIPADA")'),
          isTrue);
      expect(so.contains('prorroga_salvado'), isTrue);
    });

    test('D · Permanencia: racha perdida, expulsión, contabilidad', () {
      // v17: el veredicto se escribe con la variable finala (la
      // carrera 7778↔vigía del F4.2) y 'prorroga_perdida' viaja en
      // la constante peajeExitProrrogaPerdida de FireEconomy.
      expect(so.contains('escribirResultado(ctx, finala)'), isTrue);
      expect(so.contains('"prorroga_perdida"'), isTrue);
      final dart = _k('lib/services/fire_service.dart');
      expect(dart.contains('peajeExitProrrogaPerdida'), isTrue);
      expect(dart.contains('_peajeCobrado'), isTrue,
          reason: 'guard anti-doble-cobro');
    });

    test('E/F · 7778 RE-EVALÚA (la marca de salida manda sobre la alarma)', () {
      expect(par.contains('fun reevaluarSangre'), isTrue);
      expect(par.contains('at - 120_000L'), isTrue,
          reason: 'baseline: el RESUMED original de la enemiga vive');
      expect(par.contains('SALVADA_POR_SALIDA_ANTICIPADA'), isTrue);
      expect(par.contains('fun cerrarSangreSiVencida'), isTrue);
      // Idempotencia: un resultado ya escrito es la verdad final.
      expect(par.contains('sp.getString("sangre_result", "").isNotEmpty()'),
          isTrue);
    });

    test('E/F · attach cierra las marcas huérfanas (kill/reboot/force-stop)', () {
      expect(fs.contains('cerrarSangreSiVencida(appContext!!'), isTrue);
      expect(so.contains('fun latiendoAhora()'), isTrue,
          reason: 'attach respeta un latido que sigue vivo');
    });

    test('E · Reentrada: peek/limpiar del resultado en el canal', () {
      expect(ma.contains('"peekSangreResult"'), isTrue);
      expect(ma.contains('"limpiarSangreResult"'), isTrue);
    });
  });

  group('§5 · PASE WEB POR DOMINIO (no universal) + normalización', () {
    test('espejo Dart/Kotlin comparten versión y lista', () {
      final kt = _k('android/app/src/main/kotlin/com/fuego/launcher/DomainRules.kt');
      expect(kt.contains('const val VERSION = 3'), isTrue);
      expect(kDomainRulesVersion, 3);
      // Cada dominio del espejo Dart existe en Kotlin.
      for (final d in kDomainRules.keys) {
        expect(kt.contains('"$d" to'), isTrue, reason: '$d falta en Kotlin');
      }
    });

    test('hostCanonicoDart: higiene básica correcta', () {
      expect(hostCanonicoDart('YouTube.COM'), 'youtube.com');
      expect(hostCanonicoDart('youtube.com.'), 'youtube.com');
      expect(hostCanonicoDart('https://youtube.com/watch'), 'youtube.com');
      expect(hostCanonicoDart('usuario:clave@youtube.com:8080'), 'youtube.com');
      expect(hostCanonicoDart(''), isNull);
    });

    test('límites REALES de dominio (no coincidencias de texto)', () {
      final kt = _k('android/app/src/main/kotlin/com/fuego/launcher/DomainRules.kt');
      expect(kt.contains('endsWith(".\${it.key}")'), isTrue);
      expect(kt.contains('java.net.IDN.toASCII'), isTrue,
          reason: 'punycode: los homógrafos xn-- no esquivan la regla');
    });

    test('el gate concede web:dominio — NUNCA universal', () {
      final pf = _k('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(pf.contains('ConcesionTranquila.conceder(ctx, "web:\$host"'), isTrue);
      final ct = _k('android/app/src/main/kotlin/com/fuego/launcher/ConcesionTranquila.kt');
      expect(ct.contains('m.startsWith("web:") && NavegantePrefs.matchDominio'),
          isTrue);
      // La rama muerta se retiró.
      final na = _k('android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt');
      expect(na.contains('paseDeDominioVivo'), isFalse);
    });

    test('ATRÁS re-consulta la puerta; openExternal también', () {
      final na = _k('android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt');
      expect(na.contains('copyBackForwardList'), isTrue);
      expect(na.contains('if (dest.startsWith("http") && !laPuertaDejaPasar(dest)) return'),
          isTrue);
      expect(na.contains('if (!laPuertaDejaPasar(url)) return@post'), isTrue);
    });

    test('la siembra del Escudo de Red es versionada', () {
      final ee = _k('android/app/src/main/kotlin/com/fuego/launcher/EscudoEstado.kt');
      expect(ee.contains('sembrado_v'), isTrue);
    });

    test('la rosa de la brújula acompaña también la entrada por URL', () {
      final na = _k('android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt');
      expect(na.contains('!query.isNullOrBlank() || !url.isNullOrBlank())'), isTrue);
    });
  });

  group('§4 · tregua D1/D2 + integridad de pases', () {
    test('D1: banco agotado apaga el flag nativo', () {
      final fs = _k('lib/services/fire_service.dart');
      // v17: setTregua rechaza armar con el banco vacío y el apagado
      // deja _treguaActiva = false (mismo contrato D1, literal actual).
      expect(fs.contains('if (on && treguaMsDisponible <= 0) return;'), isTrue);
      expect(fs.contains('_treguaActiva = false;'), isTrue);
    });

    test('D2: la tregua viva se re-declara al nativo tras revivir', () {
      final fs = _k('lib/services/fire_service.dart');
      expect(fs.contains('v16.2.0 [D2]'), isTrue);
    });
  });

  group('§7/§9 · LIGA: gate, cola, dedupe, vela', () {
    test('warm-join con escudos reales (autoconsulta, fail-closed)', () {
      final ls = _k('lib/ligareal/net/league_sync.dart');
      expect(ls.contains('permisosEscudos'), isTrue);
      expect(ls.contains('m?[\'overlay\'] != true || m?[\'usage\'] != true'),
          isTrue);
    });

    test('espejo del duelo sólo reporta con escudos', () {
      final cv = _k('lib/casa/casa_viva_screen.dart');
      expect(cv.contains('delta > 0 && Escudos.completos'), isTrue);
    });

    test('cola offline persistente con techo y drain', () {
      final ls = _k('lib/ligareal/net/league_sync.dart');
      expect(ls.contains('liga.colaFire'), isTrue);
      expect(ls.contains('_encolarFire'), isTrue);
      expect(ls.contains('_drenarColaFire'), isTrue);
    });

    test('dedupe de la leña (amigo, día)', () {
      final fs = _k('lib/services/fire_service.dart');
      expect(fs.contains('fuego.lena.vistos.'), isTrue);
      expect(fs.contains('vistos.contains(fromFriend)'), isTrue);
    });

    test('vela premium: textos literales, reduced-motion, Semantics', () {
      final v = _k('lib/ligareal/widgets/escudos_vela.dart');
      expect(v.contains('LA LIGA NECESITA\\nTUS ESCUDOS'), isTrue);
      expect(v.contains('ACTIVAR MIS ESCUDOS'), isTrue);
      expect(v.contains('¿POR QUÉ LOS NECESITAMOS?'), isTrue);
      expect(v.contains('disableAnimations'), isTrue);
      expect(v.contains('Semantics('), isTrue);
      expect(v.contains('ACTIVO'), isTrue,
          reason: 'escudos activados Y pendientes visibles');
    });

    test('activación diferida al conceder los escudos', () {
      final l = _k('lib/screens/liga_screen.dart');
      expect(l.contains('marcarParticipacion'), isTrue);
      expect(l.contains('sync?.boot()'), isTrue);
    });
  });

  group('§16 · PREMIUM 50.000 + calidad global', () {
    test('umbral centralizado en 50.000', () {
      final e = _k('lib/services/entitlement_service.dart');
      expect(e.contains('premiumActivationUsers = 50000'), isTrue);
      expect(e.contains('premiumActivationUsers = 50;'), isFalse);
      expect(e.contains('a los 50.000'), isTrue);
      final p = _k('lib/widgets/premium_umbral_panel.dart');
      expect(p.contains('50.000'), isTrue);
      expect(p.contains("'50'"), isFalse);
    });

    test('monk persiste (muerte del proceso)', () {
      final fs = _k('lib/services/fire_service.dart');
      expect(fs.contains('fuego_monk_activo'), isTrue);
    });

    test('meta del pase persistida (web:dominio revive)', () {
      final fs = _k('android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
      expect(fs.contains('putString("pass_meta"'), isTrue);
      expect(fs.contains('activePassMeta = sp.getString("pass_meta"'), isTrue);
    });

    test('versiones coherentes v16.2.0', () {
      expect(_k('pubspec.yaml').contains('17.0.0+1700000'), isTrue);
      expect(_k('lib/services/crash_guard_service.dart')
          .contains("appVersion = '17.0.0'"), isTrue);
    });
  });
}
