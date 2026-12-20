// test/exclusion_vpn_v1770_test.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · §9 — LA EXCLUSIÓN REAL DE VPN. Tests de CONTRATO estáticos:
// sin VpnService en los fuentes compilables, sin BIND_VPN_SERVICE en
// el manifest, backup_vpn/ documentado, feature flag a false, cero
// rutas activables y el canal respondiendo SIN excepciones.
// ─────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Quita comentarios (// y /* */) de una fuente Kotlin: lo que queda
/// es el CÓDIGO — el sitio donde una referencia es activa de verdad.
String _sinComentarios(String src) {
  final sb = StringBuffer();
  var i = 0;
  while (i < src.length) {
    final c = src[i];
    if (c == '/' && i + 1 < src.length && src[i + 1] == '/') {
      final j = src.indexOf('\n', i);
      i = j < 0 ? src.length : j;
    } else if (c == '/' && i + 1 < src.length && src[i + 1] == '*') {
      final j = src.indexOf('*/', i + 2);
      i = j < 0 ? src.length : j + 2;
    } else if (c == '"') {
      if (src.startsWith('"""', i)) {
        final j = src.indexOf('"""', i + 3);
        sb.write('""""');
        i = j < 0 ? src.length : j + 3;
      } else {
        var j = i + 1;
        while (j < src.length) {
          if (src[j] == r'\') {
            j += 2;
            continue;
          }
          if (src[j] == '"') break;
          j++;
        }
        sb.write('""');
        i = j + 1;
      }
    } else {
      sb.write(c);
      i++;
    }
  }
  return sb.toString();
}

void main() {
  final ktDir = Directory(
      'android/app/src/main/kotlin/com/fuego/launcher');
  final manifest =
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  List<File> ktFiles() => ktDir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.kt'))
      .toList();

  group('§9 · EXCLUSIÓN REAL DE VPN — fuentes compilables', () {
    test('NINGÚN fuente compilable extiende VpnService', () {
      final offenders = <String>[];
      for (final f in ktFiles()) {
        if (f.readAsStringSync().contains(': VpnService()')) {
          offenders.add(f.path.split('launcher/').last);
        }
      }
      expect(offenders, isEmpty,
          reason: 'VpnService vive SOLO en backup_vpn/ (fuera del build): $offenders');
    });

    test('NINGÚN fuente compilable referencia (EN CÓDIGO) a EscudoVpnService',
        () {
      // El contrato es de referencias ACTIVAS: el stripper quita los
      // comentarios (un comentario que DOCUMENTA la retirada no es
      // una referencia — pero el código no puede nombrar la clase).
      final offenders = <String>[];
      for (final f in ktFiles()) {
        if (_sinComentarios(f.readAsStringSync())
            .contains('EscudoVpnService')) {
          offenders.add(f.path.split('launcher/').last);
        }
      }
      expect(offenders, isEmpty,
          reason: 'referencias activas a EscudoVpnService: $offenders');
    });

    test('NINGÚN fuente compilable referencia EscudoDns (el resolvedor del VPN)',
        () {
      final offenders = <String>[];
      for (final f in ktFiles()) {
        if (f.readAsStringSync().contains('EscudoDns')) {
          offenders.add(f.path.split('launcher/').last);
        }
      }
      expect(offenders, isEmpty, reason: 'EscudoDns viaja con su servicio: $offenders');
    });

    test('el MotorDeDominios (DomainRules/EscudoEstado) SIGUE vivo (pases web)',
        () {
      // la exclusión es del SERVICIO VPN, no del motor de dominios
      // que usan los pases web del Navegante.
      expect(File('${ktDir.path}/DomainRules.kt').existsSync(), isTrue);
      expect(File('${ktDir.path}/EscudoEstado.kt').existsSync(), isTrue);
    });
  });

  group('§9 · EXCLUSIÓN REAL DE VPN — manifest', () {
    test('sin declaración de servicio VPN', () {
      final xml = manifest
          .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '')
          .replaceAll(RegExp(r'\s+'), ' ');
      expect(xml.contains('EscudoVpnService'), isFalse);
      expect(xml.contains('BIND_VPN_SERVICE'), isFalse);
      expect(xml.contains('<service'), isTrue,
          reason: 'los demás servicios (Muro) siguen declarados');
    });

    test('el comentario documenta la retirada y la recuperación', () {
      expect(manifest.contains('LA EXCLUSIÓN REAL DE VPN'), isTrue);
      expect(manifest.contains('backup_vpn/README-RECUPERACION-VPN.md'),
          isTrue);
    });
  });

  group('§9 · EXCLUSIÓN REAL DE VPN — backup_vpn/', () {
    test('el código fuente conservado existe (2 archivos Kotlin)', () {
      expect(File('backup_vpn/EscudoVpnService.kt').existsSync(), isTrue);
      expect(File('backup_vpn/EscudoDns.kt').existsSync(), isTrue);
    });

    test('el README de recuperación existe y documenta el camino + verificación AAB',
        () {
      final readme = File('backup_vpn/README-RECUPERACION-VPN.md')
          .readAsStringSync();
      expect(readme.contains('Cómo recuperarlo'), isTrue);
      expect(readme.contains('Verificación de que NO está en el bundle'),
          isTrue);
      expect(readme.contains('18265346'), isTrue,
          reason: 'la política de Google Play citada con su URL real');
    });
  });

  group('§9 · EXCLUSIÓN REAL DE VPN — Flutter (feature flag)', () {
    test('el interruptor existe y está APAGADO', () {
      final flags = File('lib/services/feature_flags.dart')
          .readAsStringSync();
      expect(flags.contains('enableVpnFeature = false'), isTrue);
    });

    test('la puerta de la casa (casa_bridge) respeta el interruptor', () {
      final bridge = File('lib/casa/casa_bridge.dart').readAsStringSync();
      expect(bridge.contains("case 'escudo':"), isTrue);
      expect(bridge.contains('FeatureFlags.enableVpnFeature'), isTrue);
    });

    test('la pantalla nativa del escudo NO se abre con el flag apagado', () {
      final casa = File('lib/casa/casa_viva_screen.dart').readAsStringSync();
      final i = casa.indexOf('void _abrirEscudo()');
      final fn = casa.substring(i, i + 500);
      expect(fn.contains('if (!FeatureFlags.enableVpnFeature) return'),
          isTrue);
    });

    test('la fila de ajustes (pantalla legacy) también respeta el flag', () {
      final settings = File('lib/screens/settings_screen.dart')
          .readAsStringSync();
      expect(settings.contains('if (FeatureFlags.enableVpnFeature)'), isTrue);
    });

    test('el canal fuego/escudo responde SIN excepciones (verdad honesta)',
        () {
      final main =
          File('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt')
              .readAsStringSync();
      expect(main.contains('"disponible" to false'), isTrue);
      expect(main.contains('result.success("no-disponible")'), isTrue);
      // y sin excepciones por canales inexistentes: el handler VIVE
      expect(main.contains('canalEscudo!!.setMethodCallHandler'), isTrue);
    });

    test('BootReceiver ya no renace el servicio VPN tras el reboot', () {
      final boot = File(
              'android/app/src/main/kotlin/com/fuego/launcher/BootReceiver.kt')
          .readAsStringSync();
      expect(boot.contains('EscudoVpnService'), isFalse);
      expect(boot.contains('VpnService'), isFalse);
    });

    test('BRASAS oculta la fila «El Escudo de Red» (ESCUDO_OFF_JS)', () {
      final nav = File(
              'android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt')
          .readAsStringSync();
      expect(nav.contains('ESCUDO_OFF_JS'), isTrue);
      expect(nav.contains("indexOf('Escudo de Red')"), isTrue);
      // y se inyecta en el ciclo de vida de la página
      expect(nav.contains('evaluateJavascript(ESCUDO_OFF_JS'), isTrue);
    });
  });
}
