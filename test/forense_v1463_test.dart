// test/forense_v1463_test.dart
// ════════════════════════════════════════════════════════════════════
// v14.63 «LA AUTORIDAD» — EL CONTRATO FORENSE de la versión:
//   §1 · LA PUERTA A CASA (PuertaCasa en LigaScreen, la salida
//        determinista que gana su arena; FranjaSalida subsumida).
//   §2/§3 · LA AUTORIDAD (el veredicto único consultado por los
//        caminos; el pase con SUS opciones permitidas).
//   §4 · EL ESCUDO DE RED (VpnService declarado, la puerta de la
//        casa, el r124 en el índice y el pubspec — la lección de
//        la v14.61: lo no declarado NUNCA llega al móvil).
// ════════════════════════════════════════════════════════════════════
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) => File(ruta).readAsStringSync();

void main() {
  group('v14.63 · LA IDENTIDAD', () {
    test('la versión del proyecto es 14.63.0+146300', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'), isTrue);
    });

    test('la placa de la casa', () {
      expect(leer('assets/web85/index.html').contains('/_r124/r124.js'),
          isTrue,
          reason: 'el r124 viaja en el índice de la casa');
    });

    test('r124 DECLARADO en el pubspec (la lección de la v14.61)', () {
      expect(leer('pubspec.yaml').contains('assets/web85/_r124/'), isTrue,
          reason: 'sin declaración no hay asset dentro del APK');
      expect(File('assets/web85/_r124/r124.js').existsSync(), isTrue);
    });
  });

  group('§1 · LA PUERTA A CASA', () {
    test('PuertaHost vive en LigaScreen (la capa que gana su arena)',
        () {
      final liga = leer('lib/screens/liga_screen.dart');
      expect(liga.contains('PuertaHost('), isTrue,
          reason: 'el anfitrión de la puerta sostiene al app del ZIP');
      expect(liga.contains('_saliendo'), isTrue,
          reason: 'el pop es ÚNICO (guarda anti-doble)');
      expect(liga.contains('PuertaRoute'), isFalse,
          reason: 'la ruta vive en su archivo (f_route)');
    });

    test('la ley pura existe y viaja con su reconocedor', () {
      final puerta = leer('lib/ligareal/widgets/puerta_casa.dart');
      expect(puerta.contains('class PuertaGesto'), isTrue);
      expect(puerta.contains('class PuertaRecognizer'), isTrue);
      expect(puerta.contains('extends OneSequenceGestureRecognizer'), isTrue);
      // LOS TRES PILARES de la cura:
      expect(puerta.contains('umbralDisparo'), isTrue,
          reason: 'disparo a mitad de gesto');
      expect(puerta.contains('abreAlSoltar'), isTrue,
          reason: 'al soltar manda la distancia, no la velocidad');
      expect(puerta.contains("dx >= v * 0.9"), isTrue,
          reason: 'la dominancia derecha gana las diagonales');
    });

    test('la salida rápida: PuertaRoute con reverse 170ms', () {
      final f = leer('lib/theme/f_route.dart');
      expect(f.contains('class PuertaRoute'), isTrue);
      expect(f.contains('reverseTransitionDuration:'), isTrue);
      expect(f.contains('const Duration(milliseconds: 170)'), isTrue);
    });

    test('FranjaSalida SUBSUMIDA (la salida determinista vive en la '
        'puerta nueva)', () {
      final liga = leer('lib/screens/liga_screen.dart');
      expect(liga.contains('class FranjaSalida'), isFalse,
          reason: 'dos leyes de salida jamás: la franja se retiró');
    });
  });

  group('§2/§3 · LA AUTORIDAD Y EL PASE CON OPCIONES', () {
    test('el veredicto único existe y es puro', () {
      final a = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/Autoridad.kt');
      expect(a.contains('object Autoridad'), isTrue);
      expect(a.contains('EXPULSA_NO_CUBIERTO'), isTrue,
          reason: 'la orden nueva: pase que no cubre → expulsión');
      expect(a.contains('import android'), isFalse,
          reason: 'Kotlin puro para el banco JVM');
    });

    test('el pase con alcance: FireState persiste las opciones', () {
      final fs = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
      expect(fs.contains('passAllowedPackages'), isTrue);
      expect(fs.contains('pass_scope_universal'), isTrue);
      expect(fs.contains('isPassValidAndAuthorizedFor'), isTrue);
    });

    test('el Muro consulta a la Autoridad', () {
      final muro = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(muro.contains('Autoridad.juzgar('), isTrue);
      expect(muro.contains('MODE_NO_CUBRE'), isTrue,
          reason: 'la carta del pase que no cubre');
      expect(muro.contains('BARRIDO PiP VIVO'), isTrue,
          reason: 'el barrido del vídeo flotante');
      expect(muro.contains('pipPagado'), isTrue,
          reason: 'el PiP sólo respira si el pase lo cubre');
    });

    test('el Vigía autónomo también obedece (con alcance)', () {
      final k = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/VigilanteKernel.kt');
      expect(k.contains('passAutoriza'), isTrue);
      expect(k.contains('AUTON_EXPULSA_NO_CUBRE'), isTrue);
    });

    // v14.65 · LA LEY DE ALCANCE POR APP MURIÓ EN v14.64 (orden del
    // Director: «ese pase te vale para TODAS las apps restringidas»).
    // El pase es UNIVERSAL: el test ancla la ley VIGENTE.
    test('El pase es UNIVERSAL (la orden v14.64, vigente)', () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('allowedApps:'), isFalse,
          reason: 'el alcance por-app fue revocado');
      final concesion = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/ConcesionTranquila.kt');
      expect(concesion.contains('alcanceUniversal'), isTrue,
          reason: 'la concesión nativa nace universal');
      expect(
          concesion
              .contains('if (alcanceUniversal) null else alcance'),
          isTrue,
          reason: 'alcance null = TODAS las restringidas');
    });

    test('la concesión tranquila con alcance + escudo', () {
      final c = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/ConcesionTranquila.kt');
      expect(c.contains('startsWith("web:")'), isTrue,
          reason: 'pase de dominio: no abre apps, abre SU dominio');
      expect(c.contains('EscudoEstado.concederDominio'), isTrue,
          reason: 'el pase web abre el dominio en el escudo');
    });
  });

  group('§4 · EL ESCUDO DE RED', () {
    test('el VpnService declarado con su permiso', () {
      // v17.7 · MANDATO §9 — LA EXCLUSIÓN REAL DE VPN: el servicio ya
      // NO se declara (su código vive en backup_vpn/). El contrato
      // sigue: NADA de VPN en el manifest del build publicable.
      final man = leer('android/app/src/main/AndroidManifest.xml');
      final sinComentarios = man.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
      expect(sinComentarios.contains('EscudoVpnService'), isFalse);
      expect(
          sinComentarios.contains('android.permission.BIND_VPN_SERVICE'),
          isFalse);
    });

    test('la investigación hecha carne: DNS + holdout DoH', () {
      // v17.7 · el código viaja en backup_vpn/ (conservado para una
      // versión futura — mandato §9.1): el contrato se lee allí.
      final v = leer('backup_vpn/EscudoVpnService.kt');
      expect(v.contains('addDnsServer'), isTrue,
          reason: 'el DNS del sistema es el nuestro');
      expect(v.contains('HOLDOUT_DOH'), isTrue,
          reason: 'las IPs DoH/DoT caen en el túnel');
      expect(v.contains('onRevoke'), isTrue,
          reason: 'el aviso honesto si el Director apaga la VPN');
    });

    test('la puerta de la casa: el puente y el r124', () {
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(bridge.contains("case 'escudo'"), isTrue);
      expect(bridge.contains('onEscudoRequest'), isTrue);
      final telar = leer('assets/web85/__telar.js');
      expect(telar.contains('escudo: function'), isTrue);
      final r124 = leer('assets/web85/_r124/r124.js');
      expect(r124.contains('El Escudo de Red'), isTrue);
      expect(r124.contains('FuegoNative.escudo'), isTrue);
    });

    test('el boot revive el escudo si estaba armado', () {
      // v17.7 · MANDATO §9: el renacimiento tras reboot fue RETIRADO
      // con el servicio (vive en backup_vpn/). El contrato nuevo:
      // el boot JAMÁS arranca nada de VPN en el build publicable.
      final boot = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/BootReceiver.kt');
      expect(boot.contains('EscudoVpnService'), isFalse);
      expect(boot.contains('VpnService'), isFalse);
      expect(boot.contains('MuroWatchdogReceiver.schedule'), isTrue,
          reason: 'el watchdog del Muro sigue renaciendo tras reboot');
    });
  });
}
