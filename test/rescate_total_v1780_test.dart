// test/rescate_total_v1780_test.dart
// ══════════════════════════════════════════════════════════════════
// v17.8.0 · OPERACIÓN RESCATE TOTAL — EL BANCO DE LA CIERA.
//
// Cada cura de la v17.8.0 tiene aquí su contrato. Las pruebas son
// de FUENTE (la convención del proyecto para las leyes web y los
// flujos nativos) y de LÓGICA pura donde es posible: la arquitectura
// casa-web (bundle Next.js compilado + leyes _rNNN + telar) no
// admite widget-tests del DOM real — esos viven en el teléfono
// (CHECKLIST-TELEFONO.md).
//
// Trazabilidad del mandato: §1 nombre del pase · §2 launcher
// bloqueado · §3 fuego quieta · §4 el +X viaja · §5 spotlight ·
// §7 tregua de compartir · §8 pantallazos · §11 auditoría.
// ══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) => File(ruta).readAsStringSync();
bool existe(String ruta) => File(ruta).existsSync();

void main() {
  final r129 = 'assets/web85/_r129/r129.js';
  final r127 = 'assets/web85/_r127/r127.js';
  final idx = leer('assets/web85/index.html');
  final pub = leer('pubspec.yaml');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final pantalla = leer('lib/casa/casa_viva_screen.dart');
  final tour = leer('lib/casa/casa_tour.dart');
  final drawer = leer('lib/screens/app_drawer_screen.dart');
  final flotante = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
  final watchdog = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/MuroWatchdogReceiver.kt');
  final fireState = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
  final manifest = leer('android/app/src/main/AndroidManifest.xml');

  group('v17.8.0 · §1+§2 · LA SALIDA QUE EXISTE (r129)', () {
    test('la ley r129 existe y VIAJA en el APK (pubspec + index.html)',
        () {
      expect(existe(r129), isTrue,
          reason: 'r129 debe existir — la salida de la hoja de dosis');
      expect(pub.contains('- assets/web85/_r129/'), isTrue,
          reason: 'r129 debe declararse en pubspec (la ley v17.4.0: el '
              'código ausente grita — un 404 es un fix que jamás corrió)');
      expect(idx.contains('/_r129/r129.js?v=r129'), isTrue,
          reason: 'index.html debe cargar r129');
      final posLey = idx.indexOf('src="/_r129/r129.js');
      final posBundle = idx.indexOf('9e5a232613b6633b.r85.js');
      expect(posLey, greaterThan(-1));
      expect(posBundle, greaterThan(posLey),
          reason: 'r129 debe correr antes que el bundle (parcha al nacer)');
    });

    test('LA CURA DEL SELECTOR: r128 buscaba el recibo DONDE NO ESTÁ '
        '(hermano de .passes, no descendiente) — r129 lo encuentra',
        () {
      final ley = leer(r129);
      // la detección es a NIVEL DE DOCUMENTO, sin exigir ancestro .passes
      expect(ley.contains("querySelectorAll('.pa-entrega')"), isTrue,
          reason: 'r129 busca todos los .pa-entrega del documento');
      // y excluye SOLO el de la carta in-bundle (que ya sale sola)
      expect(ley.contains("closest('.flotante-bg')"), isTrue,
          reason: 'el recibo de la carta in-bundle se excluye por '
              'ancestro .flotante-bg');
      // EL BUG DE r128 QUEDA DOCUMENTADO: su selector .passes .pa-entrega
      // NUNCA matchea (el recibo es HERMANO de .passes dentro de .f-safe
      // — verificado en el chunk 9e5a232613b6633b.r85.js offset 169268
      // y 173812: .f-safe > [.passes > .passes-inner > …CANCELAR],
      // .pa-entrega). r128 se conserva intacto (su parche de nombres y
      // su cota del día siguen vivos); su salida muerta es inofensiva.
      expect(ley.indexOf('HERMANO'), greaterThan(0),
          reason: 'la autopsia del bug queda escrita en la propia ley');
    });

    test('la salida usa el CANCELAR propio del bundle (dos pieles) con '
        'respaldo del telar', () {
      final ley = leer(r129);
      expect(ley.contains("'.passes .pa-cancel'"), isTrue);
      expect(ley.contains("'.passes .passes-cancel'"), isTrue);
      expect(ley.contains("__FuegoNav('home')"), isTrue,
          reason: 'respaldo si el bundle cambiara sus pieles');
      expect(ley.contains('__fuegoGoHome'), isTrue);
      expect(ley.contains('PASE SIN GASTAR'), isTrue,
          reason: 'el toast mentiroso se calla en la ventana de salida');
    });

    test('EL NOMBRE EN EL RECIBO: la app real o un neutro — JAMÁS '
        'otra aplicación', () {
      final ley = leer(r129);
      expect(ley.contains("k.textContent = nombreReal() || 'EL PASE';"),
          isTrue,
          reason: 'el kicker se viste con la app elegida (.pa-app de la '
              'propia hoja) o con EL PASE — nunca con el nombre demo');
      // la fuente de la verdad sigue siendo la hoja misma
      expect(ley.contains("'.passes .pa-app'"), isTrue);
    });

    test('la salida se re-intenta al volver a la casa (WebView congelado '
        'con el recibo arriba)', () {
      final ley = leer(r129);
      expect(ley.contains('visibilitychange'), isTrue);
      expect(ley.contains("document.visibilityState === 'visible'"),
          isTrue);
    });
  });

  group('v17.8.0 · §2 · LA RED DE DART (tres capas de salida)', () {
    test('tras armar el pase, la casa vuelve a su hogar (red de 4 s)',
        () {
      expect(bridge.contains('_volverCasaTrasPase'), isTrue,
          reason: 'la red de Dart existe');
      expect(bridge.contains('verificarHojaViva'), isTrue);
      // idempotente e inofensiva: sólo sale si el recibo vive
      expect(bridge.contains(".pa-entrega"), isTrue);
    });

    test('al RESUMIR el proceso, la casa sale de la hoja si el recibo '
        'sigue vivo (didChangeAppLifecycleState.resumed)', () {
      expect(pantalla.contains('verificarHojaViva();'), isTrue,
          reason: 'el resume de la casa consulta la hoja viva');
    });

    test('LA CARRERA CERRADA: el pase se ARMA antes de avisar al Muro '
        '(la carta jamás nace sobre la hoja del pase recién pagado)',
        () {
      final i = bridge.indexOf("if (pass != null && pass['pkg'] == pkg)");
      expect(i, greaterThan(-1), reason: 'la rama del pase nacido existe');
      final bloque = bridge.substring(i, i + 1400);
      final posArmar = bloque.indexOf('await _armarPase(');
      final posAvisar = bloque.indexOf('_avisarEnemigo(pkg);');
      expect(posArmar, greaterThan(-1));
      expect(posAvisar, greaterThan(-1));
      expect(posArmar, lessThan(posAvisar),
          reason: 'v17.7.2 avisaba ANTES de armar: con el sync de 450 ms '
              'reordenado, guardEnemy levantaba la carta sobre la casa y '
              'su «silence» de los 15 s EXPULSABA una app con pase '
              'válido. Hoy el pase nace primero');
    });

    test('LA ESCOBA DEL ZOMBI: una carta >25 s arriba se recoge (una '
        'legítima jamás pasa de ~20 s)', () {
      expect(flotante.contains('fun recogerZombi()'), isTrue);
      expect(flotante.contains('25_000L'), isTrue);
      expect(watchdog.contains('PaseFlotante.recogerZombi()'), isTrue,
          reason: 'el watchdog del Muro barre cada latido — la tercera '
              'red del ancla (doble fallo de WindowManager)');
    });

    test('el «silence» de la carta ya no expulsa con un pase válido',
        () {
      expect(flotante.contains('paseVivoQueCubreObjetivo()'), isTrue);
      expect(flotante.contains('resolverSalida(expulsar = true)'), isTrue,
          reason: 'la expulsión se decide, no se presupone');
    });
  });

  group('v17.8.0 · §3 · EL FUEGO QUIETA (la columna no re-fluye)', () {
    test('r127 ya NO libera el congelado del número del fuego al '
        'cambiar la voz (su fuente es SIEMPRE BebasNeue)', () {
      final ley = leer(r127);
      final i = ley.indexOf('function liberarR125()');
      expect(i, greaterThan(-1));
      final fn = ley.substring(i, ley.indexOf('}', ley.indexOf('}', i) + 1));
      expect(fn.contains('.home-clock-col'), isTrue,
          reason: 'el reloj SÍ se libera (su ancho depende de la voz)');
      expect(fn.contains('.home-fire-num'), isFalse,
          reason: 'liberar el número dejaba la columna re-fluyendo ≤2 s '
              'y la llama se desplazaba a la derecha (mandato §3)');
    });

    test('r129 re-clava el congelado EN EL MOMENTO del cambio '
        '(observador, no el interval de 2 s)', () {
      final ley = leer(r129);
      expect(ley.contains('function congelarNumeroAhora()'), isTrue);
      expect(ley.contains("nClon.textContent = '100';"), isTrue,
          reason: 'mismo peor caso que r125');
      expect(ley.contains('MutationObserver'), isTrue,
          reason: 'un observador re-clava al nacer/cambiar el número — '
              'cubre cada re-mount de la home (volver de una app)');
    });
  });

  group('v17.8.0 · §4+§5 · EL BLANCO DEL VUELO Y EL SPOTLIGHT', () {
    test('el vuelo mide su blanco DOS veces hasta asentar (la misma '
        'geometría en dos lecturas)', () {
      expect(pantalla.contains('_medirZonasEstables'), isTrue);
      expect(pantalla.contains('_mismaGeometriaZonas'), isTrue);
      // los 4 nacimientos de vuelo usan la medida estable
      expect(pantalla.contains('await _medirZonasEstables(c);'), isTrue);
    });

    test('el tour sólo acepta zonas ASSENTADAS (dos lecturas iguales '
        '— el spotlight abre sobre el fuego real)', () {
      expect(tour.contains('_mismaGeometria(candidata, z)'), isTrue);
      expect(tour.contains('estable'), isTrue);
      final i = tour.indexOf('Future<void> _medirConPaciencia()');
      final fn = tour.substring(i, i + 800);
      expect(fn.contains('_mismaGeometria'), isTrue,
          reason: 'la primera medida válida YA NO basta: la home puede '
              'existir antes de estar quieta');
    });
  });

  group('v17.8.0 · §7 · LA TREGUA DE COMPARTIR (30 s monotónicos)', () {
    test('la duración canónica son 30 s EXACTOS', () {
      expect(fireState.contains('const val TREGUA_SHARE_MS = 30_000L'),
          isTrue);
    });

    test('nace SOLO del gesto (4 concesores, todos botones de '
        'compartir) y es idempotente', () {
      expect(fireState.contains('if (treguaShareActiva()) return treguaShareId'),
          isTrue,
          reason: 'un share repetido NO reinicia la cuenta (una sola '
              'sesión por gesto)');
      expect(fireState.contains('SystemClock.elapsedRealtime()'), isTrue,
          reason: 'reloj monotónico: inmune a NTP y a cambios de hora');
    });
  });

  group('v17.8.0 · §8 · LOS PANTALLAZOS (excepciones curadas)', () {
    test('el clamp del tope JAMÁS cruza el 0 (ArgumentError imposible)',
        () {
      final fire = leer('lib/services/fire_service.dart');
      expect(
          fire.contains(
              'final huecoMonje = (monkDailyFireCap - _monkFireHoy).clamp(0, monkDailyFireCap);'),
          isTrue);
      expect(
          fire.contains(
              'final huecoFric = (frictionDailyCap - _frictionFireHoy).clamp(0, frictionDailyCap);'),
          isTrue);
    });

    test('los casts del telar son blindados (un payload raro ya no '
        'mata el mensaje entero)', () {
      expect(bridge.contains('passRaw is Map<String, dynamic>'), isTrue);
      expect(bridge.contains('stRaw is Map<String, dynamic>'), isTrue);
    });

    test('el RenderObject del dígito se castea SEGURO en el RPE',
        () {
      final rpe = leer('lib/widgets/rpe_celebration.dart');
      expect(rpe.contains('ro is RenderBox ? ro : null'), isTrue);
    });

    test('la intensidad se restaura CON RANGO (prefs corruptas '
        're-clavadas a 1–100)', () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('_intensity = s.intensity.clamp(1, 100);'),
          isTrue);
    });
  });

  group('v17.8.0 · §11 · LA AUDITORÍA ADVERSARIAL (curas)', () {
    test('COBRO SIN ENTREGA: las DOS puertas Dart reembolsan si la '
        'app no abre (mismo contrato que armarPase)', () {
      expect(drawer.contains('final abierta ='), isTrue);
      expect(drawer.contains('fire.refundPass(minutes);'), isTrue);
      expect(pantalla.contains('fire.refundPass(minutes);'), isTrue,
          reason: 'la puerta del peaje de la casa también devuelve el '
              'fuego íntegro si la entrega falla');
    });

    test('LA VERSIÓN, UNA SOLA VOZ (placa de Ajustes = CrashGuard = '
        'pubspec)', () {
      final appVersion = leer('lib/services/app_version.dart');
      final settings = leer('lib/screens/settings_screen.dart');
      final crash = leer('lib/services/crash_guard_service.dart');
      expect(existe('lib/services/app_version.dart'), isTrue);
      // v17.9.1 · el pin de la placa se ACTUALIZA con cada bump (la
      // convención del contrato: pubspec, placa y pin viajan juntos).
      expect(appVersion.contains("static const String appVersion = '17.9.1';"),
          isTrue);
      expect(settings.contains('AppVersion.appVersion'), isTrue);
      expect(crash.contains('AppVersion.appVersion'), isTrue);
      expect(settings.contains("'8.0.0'"), isFalse,
          reason: 'la placa congelada en 8.0.0 moría aquí');
      expect(crash.contains("'17.0.0'"), isFalse,
          reason: 'el crash-report mentía su versión');
      // el pin de versión del proyecto
      expect(pub.contains('version: 17.9.1+1709001'), isTrue);
    });

    test('LA CASA CIFRADA: cleartext SÓLO para el loopback (red de '
        'seguridad oficial)', () {
      final nsc =
          leer('android/app/src/main/res/xml/network_security_config.xml');
      expect(manifest.contains('android:networkSecurityConfig'), isTrue);
      expect(manifest.contains('android:usesCleartextTraffic="true"'),
          isFalse,
          reason: 'el flag global abría HTTP claro para TODOS los hosts');
      expect(nsc.contains('cleartextTrafficPermitted="false"'), isTrue);
      expect(nsc.contains('127.0.0.1'), isTrue);
      expect(nsc.contains('localhost'), isTrue);
    });

    test('EL GUARD DE FIRMA: el release YA NO firma debug en silencio',
        () {
      final gradle = leer('android/app/build.gradle');
      expect(gradle.contains('fuego.permitirFirmaDebug'), isTrue,
          reason: 'la firma debug sólo se permite EXPLÍCITAMENTE');
      expect(gradle.contains('throw new GradleException'), isTrue,
          reason: 'sin llave y sin permiso explícito: la build FALLA '
              'con instrucciones (jamás firma algo no publicable)');
    });
  });

  group('v17.8.0 · §9 · LA VPN SIGUE EXCLUIDA (verificación)', () {
    test('el manifest activo NO declara VpnService ni BIND_VPN_SERVICE',
        () {
      // NOTA: el manifest CONTIENE la palabra en su comentario de
      // exclusión (línea ~311) — el contrato mira las DECLARACIONES:
      // se retiran TODOS los comentarios (<!-- ... -->, multilineales)
      // y sobre lo que queda (el XML vivo) no existe servicio VPN.
      final vivo = manifest
          .replaceAll(RegExp(r'<!--[\s\S]*?-->'), '')
          .replaceAll(RegExp(r'<!--[\s\S]*?$'), '');
      expect(vivo.contains('VpnService'), isFalse,
          reason: 'ninguna declaración viva menciona VpnService');
      expect(vivo.contains('BIND_VPN_SERVICE'), isFalse);
      expect(vivo.contains('android.net.VpnService'), isFalse);
    });

    test('la implementación vive archivada en backup_vpn/ con su '
        'guía de restauración', () {
      expect(existe('backup_vpn/EscudoVpnService.kt'), isTrue);
      expect(existe('backup_vpn/EscudoDns.kt'), isTrue);
      expect(existe('backup_vpn/README-RECUPERACION-VPN.md'), isTrue);
      // y el flag sigue apagado
      final flags = leer('lib/services/feature_flags.dart');
      expect(flags.contains('enableVpnFeature = false'), isTrue);
    });
  });

  group('v17.8.0 · LA PLACA DE LA VERSIÓN (convención histórica)', () {
    test('pubspec y todos los pines dicen 17.9.1+1709001', () {
      expect(pub.contains('17.9.1+1709001'), isTrue);
      expect(pub.contains('1709000'), isFalse,
          reason: 'v17.9.1: el build viejo de v17.9.0 murió aquí');
      expect(pub.contains('1708000'), isFalse);
    });
  });
}
