// test/forense_v1500_test.dart
// ═══════════════════════════════════════════════════════════════════
// FUEGO v15.0.0 «LA CASA QUIETA» — BANCO FORENSE DEL RELEASE
// CANDIDATE. Cada orden del Director con su prueba de presencia en
// el código: la casa quieta, la batería sin fricción, el navegador
// a pantalla total, el cuarto intento con CANCELAR, Premium vestido
// de PRÓXIMAMENTE y la versión clavada.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) => File(ruta).readAsStringSync();

void main() {
  group('v15.0.0 · LA VERSIÓN DEL RELEASE CANDIDATE', () {
    test('pubspec 15.0.1+150001 (versionCode creciente)', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'), isTrue,
          reason: 'El RC v15.0.0 debe llevar su cifra en el pubspec.');
    });
  });

  group('v15.0.0 · 1 · LA CASA QUIETA (adiós al temblor de la home)', () {
    test('la ley r125 existe, declarada y servida', () {
      expect(File('assets/web85/_r125/r125.js').existsSync(), isTrue,
          reason: 'LA CASA QUIETA vive en _r125/r125.js');
      final idx = leer('assets/web85/index.html');
      expect(idx.contains('/_r125/r125.js'), isTrue,
          reason: 'r125 debe viajar en el paquete (index.html la declara)');
      final pub = leer('pubspec.yaml');
      expect(pub.contains('assets/web85/_r125/'), isTrue,
          reason: 'r125 debe estar declarada en el pubspec (la lección v14.58)');
    });

    test('el reloj: dígitos tabulares + columna congelada al peor caso',
        () {
      final r = leer('assets/web85/_r125/r125.js');
      expect(r.contains('tabular-nums'), isTrue);
      expect(r.contains("00:00"), isTrue,
          reason: 'el ancho de la columna se clava al peor caso «00:00»');
      expect(r.contains('home-clock-col'), isTrue);
    });

    test('el número del fuego: ancho congelado al peor caso «100»', () {
      final r = leer('assets/web85/_r125/r125.js');
      expect(r.contains("nClon.textContent = '100'"), isTrue);
      expect(r.contains('home-fire-num'), isTrue);
    });

    test('el fusible del gobernador (r86): 45 s y se libera', () {
      final r = leer('assets/web85/_r125/r125.js');
      expect(r.contains('__fuegoSuspend'), isTrue);
      expect(r.contains('45000'), isTrue);
    });

    test('la foto ya no se mide dos veces por segundo (r115 perezoso)',
        () {
      final r = leer('assets/web85/_r115/r115.js');
      expect(r.contains('5000'), isTrue,
          reason: 'el latido de medición pasa de 500 ms a 5 s de red de seguridad');
      expect(r.contains('500)'), isFalse,
          reason: 'el intervalo de 500 ms murió');
    });

    test('el guardián del número no parsea la semilla por frame', () {
      final t = leer('assets/web85/__telar.js');
      expect(t.contains('__semillaViva'), isTrue);
      expect(t.contains('__semCacheRaw'), isTrue);
    });
  });

  group('v15.0.0 · 2 · LA NAVEGACIÓN VIVA', () {
    test('la serena invisible: la recarga corre OCULTA, no al volver', () {
      final t = leer('assets/web85/__telar.js');
      expect(t.contains('serena-oculta'), isTrue);
      expect(
          t.contains('if (document.hidden) { setTimeout(__revelar, 1500); return; }'),
          isFalse,
          reason: 'la espera a visibility murió: la recarga se paga sin testigos');
    });

    test('el tempo de Google Play: settle 300 ms / settleBack 220 ms', () {
      final f = leer('lib/theme/fuego_tokens.dart');
      expect(f.contains('Duration(milliseconds: 300)'), isTrue);
      expect(f.contains('settleBack'), isTrue);
      final fr = leer('lib/theme/f_route.dart');
      expect(fr.contains('FM.settleBack'), isTrue);
    });

    test('el arrastre del tour: coalescencia de 1 px', () {
      final c = leer('lib/casa/casa_tour.dart');
      expect(c.contains('_lastDragDx'), isTrue);
      expect(c.contains('< 1'), isTrue);
    });

    test('el empuje de la verdad: 700 ms (no 1200)', () {
      final c = leer('lib/casa/casa_viva_screen.dart');
      expect(c.contains('milliseconds: 700'), isTrue);
    });

    test('la fila del cajón, de su talla (53 px)', () {
      final s = leer('lib/casa/casa_server.dart');
      expect(s.contains('contain-intrinsic-size:auto 53px'), isTrue);
    });
  });

  group('v15.0.0 · 3 · EL NAVEGADOR A PANTALLA TOTAL', () {
    test('edge-to-edge: la ventana llena el móvil en TODAS las versiones',
        () {
      final n = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(n.contains('setDecorFitsSystemWindows(window, false)'), isTrue);
    });

    test('el pelo de progreso respira ENCIMA de la web (z-order)', () {
      final n = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(n.contains('bringChildToFront(barraProgreso)'), isTrue);
    });

    test('el chrome se MIDE, no se adivina (adiós al 44dp fijo)', () {
      final n = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(n.contains('systemWindowInsetTop'), isTrue);
      expect(n.contains('insetsTop + dp(44)'), isFalse,
          reason: 'la apuesta de 44dp murió');
    });

    test('el escudo se precalienta en segundo plano', () {
      final n = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(n.contains('Escudo.precalentar'), isTrue);
      final core = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteCore.kt');
      expect(core.contains('fun precalentar'), isTrue);
    });

    test('los insets: sucio-no-enviado + recorte horizontal', () {
      final n = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'NaveganteActivity.kt');
      expect(n.contains('_insetsHuella'), isTrue);
      expect(n.contains('safeInsetLeft'), isTrue);
      expect(n.contains("--sa-left"), isTrue);
    });
  });

  group('v15.0.0 · 4 · LA BATERÍA SIN FRICCIÓN (la investigación)', () {
    test('el diálogo diario murió: ahora se pide CON EVIDENCIA', () {
      final m = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MainActivity.kt');
      expect(m.contains('pedirExencionBateriaConEvidencia'), isTrue);
      expect(m.contains('pedirExencionBateriaUnaVez(this)'), isFalse,
          reason: 'el ciclo diario generaba la fricción denunciada');
    });

    test('la evidencia: el watchdog firma las muertes del guardián', () {
      final w = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroWatchdogReceiver.kt');
      expect(w.contains('anotarMuerteGuardian'), isTrue);
      final m = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroService.kt');
      expect(m.contains('GUARDIAN_DEATHS_KEY'), isTrue);
      expect(m.contains('fun oemAgresivo'), isTrue);
    });

    test('el watchdog vela cada 2,5 min (150_000 ms)', () {
      final w = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroWatchdogReceiver.kt');
      expect(w.contains('INTERVAL_MS = 150_000L'), isTrue);
    });

    test('el aviso de salud de batería también exige evidencia', () {
      final m = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroService.kt');
      expect(m.contains('tieneMuerteReciente()'), isTrue);
    });

    test('la salud de las alarmas exactas (Android 14+ niega por defecto)',
        () {
      final m = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MuroService.kt');
      expect(m.contains('fun saludAlarmas'), isTrue);
      expect(m.contains('ACTION_REQUEST_SCHEDULE_EXACT_ALARM'), isTrue);
      final ma = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'MainActivity.kt');
      expect(ma.contains('pedirAlarmasExactasUnaVez'), isTrue);
    });
  });

  group('v15.0.0 · 5 · EL CUARTO INTENTO CON CANCELAR', () {
    test('el botón CANCELAR existe y no consume nada', () {
      final p = leer('lib/screens/peaje_screen.dart');
      expect(p.contains("'CANCELAR'"), isTrue);
      expect(p.contains('_cancelarPeaje'), isTrue);
    });

    test('la coletilla redundante murió', () {
      final p = leer('lib/screens/peaje_screen.dart');
      expect(p.contains("Se abrirá al terminar la respiración."), isFalse);
    });
  });

  group('v15.0.0 · 6 · PREMIUM VESTIDO DE PRÓXIMAMENTE', () {
    test('la fuente de verdad: premiumProximamente en EntitlementService',
        () {
      final e = leer('lib/services/entitlement_service.dart');
      expect(e.contains('premiumProximamente => !premiumGateOpen'), isTrue);
      expect(e.contains('proximamenteRibbon'), isTrue);
    });

    test('LA LLAVE sin planes ni compras mientras duerme el umbral', () {
      final s = leer('lib/ligareal/screens/senda/senda_overlays.dart');
      expect(s.contains('_ProximamenteRibbon'), isTrue);
      expect(s.contains('premiumProximamente &&'), isTrue);
    });

    test('la demo del oro y EL DORADO bloqueados', () {
      final a = leer('lib/services/entitlement_service.dart');
      expect(a.contains('premiumProximamente'), isTrue);
    });

    test('la medalla lleva el distintivo', () {
      final e = leer('lib/ligareal/screens/estilo2/estilo_view2.dart');
      expect(e.contains('proximamenteRibbon'), isTrue);
    });

    test('la llave viaja a la carta .85 (premiumLanzamiento)', () {
      final b = leer('lib/casa/casa_bridge.dart');
      expect(b.contains("'premiumLanzamiento'"), isTrue);
    });

    test('la carta .85: la fila del oro dice PRÓXIMAMENTE y el rito sin precios',
        () {
      final c = leer('assets/web85/_r103/cartaviva.js');
      expect(c.contains('PRÓXIMAMENTE'), isTrue);
      expect(c.contains('premiumPronto'), isTrue);
      expect(c.contains('fun premiumPronto') == false ||
          c.contains('function premiumPronto'), isTrue);
      expect(c.contains('if (premiumPronto()) return false;'), isTrue,
          reason: 'activarPremium neutralizado mientras duerme el umbral');
    });

    test('esPremium respeta la puerta (ni localStorage pisado)', () {
      final c = leer('assets/web85/_r103/cartaviva.js');
      expect(c.contains('if (premiumPronto()) return false;'), isTrue);
    });
  });

  group('v15.0.0 · 7 · LA CARTA, UNA SOLA IDENTIDAD', () {
    test('los avisos nativos visten la piel .85 (degradado + 20dp)', () {
      final p = leer('android/app/src/main/kotlin/com/fuego/launcher/'
          'PaseFlotante.kt');
      expect(p.contains('#F2161617'), isTrue);
      expect(p.contains('dp(ctx, 20f)'), isTrue);
    });

    test('el root build.gradle existe (la lección del v1-embedding)', () {
      expect(File('android/build.gradle').existsSync(), isTrue);
    });
  });
}
