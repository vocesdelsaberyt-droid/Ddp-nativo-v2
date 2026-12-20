// test/forense_v1464_test.dart — EL CONTRATO DE LA v14.64
// «EL REGRESO DE BRASAS · EL PROGRAMA DE SANGRE»
//
// Forense estático del paquete: cada aserto lee los archivos REALES
// del proyecto y comprueba el contrato literal de la orden del
// Director. Sin mocks: bytes contra bytes.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final root = Directory.current.path;
  String read(String rel) => File('$root/$rel').readAsStringSync();

  group('§A · EL REGRESO DE BRASAS (el navegador v14.10 de vuelta)', () {
    test('A1 · El export es el v14.10 (el ÚLTIMO que vio el Director)', () {
      final idx = read('assets/brasas/index.html');
      expect(idx, contains('<title>BRASAS · Navegador</title>'));
      expect(idx, contains('jwRbJR90_WtNvtAP0PE-I'),
          reason: 'buildID del export v14.10 (el v14.6 era stgUeIdx…)');
      // El export v14.10 NO trae el CSS de la v14.6 (7f9e27c2…).
      expect(idx.contains('7f9e27c20c76b816'), isFalse,
          reason: 'no puede ser el index de la v14.6');
    });

    test('A2 · El puente escucha ambos contratos (brasas/navegante)', () {
      final chunk = Directory('$root/assets/brasas/_next/static/chunks')
          .listSync()
          .whereType<File>()
          .map((f) => f.readAsStringSync())
          .toList();
      final escucha = chunk.any((s) =>
          s.contains('"brasas"===') ||
          s.contains('"navegante"===') ||
          s.contains('("brasas"===t.type||"navegante"===t.type)'));
      expect(escucha, isTrue,
          reason: 'la página debe oír el postMessage del casco nativo');
    });

    test('A3 · El casco nativo vive (BRASAS EN CASA) y usa la casa viva', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt');
      expect(kt, contains('BRASAS EN CASA'));
      expect(kt, contains('CasaViva.url'));
      expect(kt, contains('cargarBrasasConPaciencia'));
      expect(kt, contains('MuroService.PFg'),
          reason: 'el contrato P3 del silencio fino del Muro');
    });

    test('A4 · La casa sirve /brasas (rutas + caché honesta)', () {
      final srv = read('lib/casa/casa_server.dart');
      expect(srv, contains("path == '/brasas'"));
      expect(srv, contains('path.startsWith(\'/brasas/\')'));
      expect(srv, contains('_serveBrasasIndex'));
      expect(srv, contains('_serveBrasasAsset'));
      expect(srv, contains('contains(\'..\')'),
          reason: 'traversal cerrado');
    });

    test('A5 · El pubspec declara el buildID correcto', () {
      final pub = read('pubspec.yaml');
      expect(pub, contains('assets/brasas/_next/static/jwRbJR90_WtNvtAP0PE-I/'));
      expect(pub, contains('17.9.1+1709001'));
      expect(pub.contains('stgUeIdxOfscwISN_2pYb'), isFalse);
    });

    test('A6 · Las hojas del Navegante 4.0 NO viajan (linaje BRASAS)', () {
      // El casco v14.64 ES BRASAS: NaveganteHojas.kt no debe existir
      // (la sesión perdida lo retiró con motivo — las pestañas viven
      // en BRASAS, no en el casco nativo).
      expect(File('$root/android/app/src/main/kotlin/com/fuego/launcher/'
              'NaveganteHojas.kt')
          .existsSync(), isFalse);
      // Y nadie lo referencia (compilable).
      final dir = Directory(
          '$root/android/app/src/main/kotlin/com/fuego/launcher');
      for (final f in dir.listSync().whereType<File>()) {
        if (!f.path.endsWith('.kt')) continue;
        expect(f.readAsStringSync().contains('NaveganteHojas'), isFalse,
            reason: '${f.path} referencia a NaveganteHojas');
      }
    });
  });

  group('§B · EL PASE UNIVERSAL (la orden nueva)', () {
    test('B1 · ConcesionTranquila: pase de APP = universal', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/ConcesionTranquila.kt');
      expect(kt, contains('else -> emptySet()'));
      expect(kt, contains('!pkg.startsWith("web:")'));
      expect(kt, contains('TODAS'), reason: 'la orden del Director citada');
    });

    test('B2 · grantPassAndOpen (el cajón): universal + sin herencias', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(kt, contains('true, expiryTimeMs, null'));
    });

    test('B3 · El book de Dart re-arma universal (sin allowedApps)', () {
      final dart = read('lib/services/fire_service.dart');
      expect(dart, contains('bookCardPassGrant'));
      // v14.64: el book NO manda allowedApps (la orden nueva).
      expect(dart.contains('allowedApps: (appPackage'), isFalse);
    });
  });

  group('§C · LA MUERTE TRANQUILA DEL PASE', () {
    test('C1 · FuegoPip pregunta antes de expulsar', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/FuegoPip.kt');
      expect(kt, contains('MUERTE TRANQUILA'));
      expect(kt, contains('hayEnemigoVivo'));
      expect(kt, contains('foregroundActual'));
      expect(kt, contains('AtardecerOverlay.smartEnd'));
    });

    test('C2 · La pregunta mira PiP Y foco (la ley es la ley)', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/FuegoPip.kt');
      expect(kt, contains('queryPipSuspects(ctx, candidates.toSet())'));
      expect(kt, contains('ACTIVITY_RESUMED'));
    });
  });

  group('§D · LA CARTA SIEMPRE NUEVA', () {
    // v14.65 · LA ORDEN NUEVA SUPERÓ LA LEY DE ESTA SECCIÓN: la
    // paciencia y el relevo nativo murieron — la carta se sirve de
    // los ASSETS del APK (una sola implementación, jamás la vieja).
    // Los asserts se alinean a la verdad vigente (la nueva ley vive
    // completa en forense_v1465_test.dart §1).
    test('D1 · precalentar — instantáneo, de los assets del APK', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(kt, contains('fun precalentar(context: Context)'));
      expect(kt, contains('assetDominio + "/flotante"'));
      expect(kt, contains('assets del APK'));
    });

    test('D2 · el relevo nativo fue ELIMINADO — una sola carta', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(kt.contains('buildPassCard'), isFalse);
      expect(kt.contains('esperaCasa'), isFalse);
      expect(kt, contains('appassets.androidplatform.net'));
      expect(kt, contains('servirAssetCarta'));
    });
  });

  group('§E · LA GUÍA DEL CAJÓN (0 pases → el peaje nace del cajón)', () {
    test('E1 · El modo existe y la carta lo enseña', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(kt, contains('MODE_SIN_PASES = 3'));
      expect(kt, contains('GUÍA-CAJÓN ARRIBA'));
      expect(kt, contains('ABRIR_CAJON'));
      expect(kt, contains('resolverSalidaConCajon'));
    });

    test('E2 · La decisión nace en show() (todos los caminos la heredan)', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(kt, contains('cardModeEfectivo'));
      expect(kt, contains('MODE_SIN_PASES else cardMode'));
    });

    test('E3 · El canal del cajón existe en los tres pisos', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(kt, contains('canalCajon'));
      expect(kt, contains('"ABRIR_CAJON"'));
      final dart = read('lib/casa/casa_viva_screen.dart');
      expect(dart, contains("MethodChannel('fuego/cajon')"));
      expect(dart, contains('__FuegoAbrirCajon'));
    });

    test('E4 · El telar sabe abrir el cajón (el gesto real de la home)', () {
      final js = read('assets/web85/__telar.js');
      expect(js, contains('__FuegoAbrirCajon'));
      expect(js, contains('home-wrap'));
      expect(js, contains("querySelector('.f-safe')"));
      expect(js, contains('PointerEvent'));
    });
  });

  group('§F · EL PROGRAMA DE SANGRE', () {
    test('F1 · El overlay existe con la pregunta literal del Director', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
      expect(kt, contains('EL MINUTO SE ACABÓ'));
      expect(kt, contains('PERO TU RACHA ARDE'));
      expect(kt, contains('SÍ — 30 SEGUNDOS'));
      expect(kt, contains('NO — SALIR YA'));
    });

    test('F2 · El latido: 15 pares lub-dub que se apagan', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
      expect(kt, contains('createWaveform'));
      expect(kt, contains('220 - i * 13'),
          reason: 'amplitud menguante: de 220 a 22');
      expect(kt, contains('PROLONG_MS = 30_000L'));
    });

    test('F3 · Salir a tiempo salva; quedarse borra la racha', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
      expect(kt, contains('prorroga_salvado'));
      expect(kt, contains('prorroga_perdida'));
      expect(kt, contains('SALIÓ A TIEMPO'));
      expect(kt, contains('PERO TU RACHA ARDE?'));
    });

    test('F4 · La alarma del peaje dispara la sangre si sigue dentro', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/PeajeAlarmReceiver.kt');
      expect(kt, contains('SangreOverlay.mostrar'));
      expect(kt, contains('usuarioDentro'));
    });

    test('F5 · La cola de decisiones (persistente, canónica)', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
      expect(kt, contains('enqueuePeajeExit'));
      expect(kt, contains('drainPeajeExits'));
      expect(kt, contains('K_PEAJE_EXIT_QUEUE'));
      expect(kt, contains('setBloodExtensionUsed'));
    });

    test('F6 · La economía: salvado limpio, perdido sin racha', () {
      final eco = read('lib/services/fire_economy.dart');
      expect(eco, contains("peajeExitProrrogaSalvado = 'prorroga_salvado'"));
      expect(eco, contains("peajeExitProrrogaPerdida = 'prorroga_perdida'"));
      final fs = read('lib/services/fire_service.dart');
      expect(fs, contains('case peajeExitProrrogaPerdida'));
      expect(fs, contains('_streakDays = 0'));
      expect(fs, contains('case peajeExitProrrogaSalvado'));
    });

    test('F7 · PeajeScreen drena la decisión de la sangre primero', () {
      final dart = read('lib/screens/peaje_screen.dart');
      expect(dart, contains('consumePeajeExit'));
      expect(dart, contains('decisionSangre'));
    });

    test('F8 · El bridge drena (el salvado cobra sin pasar por casa)', () {
      final dart = read('lib/casa/casa_bridge.dart');
      expect(dart, contains('consumePeajeExit'));
      expect(dart, contains('EL PROGRAMA DE SANGRE'));
    });

    test('F9 · Anti-doble-cobro (dos caminos, un solo pago)', () {
      final fs = read('lib/services/fire_service.dart');
      expect(fs, contains('_peajeCobrado'));
      expect(fs, contains('sin doble cobro'));
    });

    test('F10 · El silencio también decide (12 s)', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/SangreOverlay.kt');
      expect(kt, contains('DECISION_MS = 12_000L'));
      expect(kt, contains('silencio'));
    });
  });

  group('§G · REGRESIÓN — lo de la v14.63 sigue intacto', () {
    test('G1 · La PuertaCasa (el swipe curado)', () {
      expect(File('$root/lib/ligareal/widgets/puerta_casa.dart').existsSync(),
          isTrue);
      final kt = read('lib/ligareal/widgets/puerta_casa.dart');
      expect(kt, contains('PuertaRecognizer'));
    });

    test('G2 · La Autoridad (el veredicto único)', () {
      final kt = read(
          'android/app/src/main/kotlin/com/fuego/launcher/Autoridad.kt');
      expect(kt, contains('EXPULSA_NO_CUBIERTO'));
      expect(kt, contains('fun juzgar'));
    });

    test('G3 · El Escudo de Red (VPN de filtrado DNS)', () {
      // v17.7 · MANDATO §9 — LA EXCLUSIÓN REAL DE VPN: el servicio ya
      // NO viaja en el build (su código vive en backup_vpn/); el motor
      // de dominios (r124) SIGUE — es el de los pases web.
      expect(File('$root/android/app/src/main/kotlin/com/fuego/launcher/'
              'EscudoVpnService.kt')
          .existsSync(), isFalse);
      expect(File('$root/backup_vpn/EscudoVpnService.kt').existsSync(),
          isTrue);
      expect(File('$root/assets/web85/_r124/r124.js').existsSync(), isTrue);
    });

    test('G4 · El barrido PiP vivo (v14.63)', () {
      final muro = read(
          'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      final pip = read(
          'android/app/src/main/kotlin/com/fuego/launcher/FuegoPip.kt');
      expect(muro, contains('PAUSED'),
          reason: 'la firma PiP del barrido vive en el Muro');
      expect(pip, contains('fun queryPipSuspects'),
          reason: 'la consulta PiP vive en FuegoPip (el Muro la consulta)');
    });
  });
}
