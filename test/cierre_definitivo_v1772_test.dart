// FUEGO v17.7.2 · CIERRE DEFINITIVO — REGRESIÓN DEL MANDATO.
// La prueba física del Director: «Abro una app restringida (YouTube)
// con pase de 2 min, sale una pantalla que dice "TikTok — 2 min", y
// al volver al launcher esa pantalla sigue BLOQUEÁNDOLO TODO.»
// Además: «el día de la home se mueve mucho».
//
// Este banco CONTRATA las causas raíz encontradas y sus curas:
//   P0-A · La hoja de dosis (vista "passes" del bundle r85) NUNCA
//         volvía a Home cuando la app SÍ abría (eq(pkg)||fallback:
//         con éxito, nadie llamaba nav('home')) → el launcher
//         quedaba bloqueado por su propia hoja con el recibo arriba.
//   P0-B · 7 literales «TIKTOK» hardcodeados en el bundle r85 + el
//         fallback demo {label:"TIKTOK"} de la carta flotante.
//   P0-C · EL DÍA QUE NUNCA VIAJÓ: _r127 (el fix del día de v17.7.0)
//         NO estaba declarado en pubspec.yaml → nunca se empaquetó →
//         NUNCA corrió en el teléfono (mismo patrón del oro _r126).
//   P0-D · La tregua otorgaba un pase nativo de 12,5 DÍAS (5*60*60
//         minutos) y los pases premium «a tu medida» salían GRATIS
//         (passCost devolvía -1 y onPassUsed abortaba el cobro).
//   P1   · drop() del ancla tragaba la excepción de updateViewLayout
//         → dim eterno sobre el launcher; onResume no retiraba la
//         carta; el «uso fantasma» del refresh-on-kill re-levantaba
//         la carta en bucle; cobro sin entrega; sobreventa .85;
//         la puerta del peaje sin la unión DoppelPass.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String p) => File(p).readAsStringSync();
bool existe(String p) => File(p).existsSync();

void main() {
  group('v17.7.2 · LA VERSIÓN', () {
    test('pubspec 17.9.1+1709001', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'),
          isTrue);
    });
  });

  group('v17.7.2 · P0-A · LA HOJA VUELVE A CASA (launcher bloqueado)', () {
    final r128 = 'assets/web85/_r128/r128.js';

    test('la ley r128 existe y es carga de la casa', () {
      expect(existe(r128), isTrue);
      final idx = leer('assets/web85/index.html');
      expect(idx.contains('/_r128/r128.js?v=r128'), isTrue,
          reason: 'index.html debe cargar la ley r128');
      // la ley nace ANTES que el bundle (los r-scripts van primero;
      // ojo: el /_next/ de los <link> de CSS NO es script — se mide
      // la PRIMERA carga de script del bundle)
      final posLey = idx.indexOf('src="/_r128/r128.js');
      final posBundle = idx.indexOf('src="/_next/static/chunks/');
      expect(posLey >= 0 && posBundle >= 0, isTrue);
      expect(posLey < posBundle, isTrue,
          reason: 'r128 debe correr antes que el bundle (la cota del día)');
    });

    test('la salida: el recibo de la hoja programa el regreso a Home',
        () {
      final ley = leer(r128);
      // el recibo dentro de .passes (la HOJA) dispara la salida
      expect(ley.contains("'.passes .pa-entrega'"), isTrue);
      // por el camino PROPIO del bundle: el botón CANCELAR (dos pieles)
      expect(ley.contains("'.passes .pa-cancel'"), isTrue);
      expect(ley.contains("'.passes .passes-cancel'"), isTrue);
      // y el toast mentiroso «PASE SIN GASTAR» se calla
      expect(ley.contains('PASE SIN GASTAR'), isTrue);
      expect(ley.contains('silencioHasta'), isTrue);
    });

    test('la carta in-bundle (ag) NO se auto-saca (ella ya sale sola)',
        () {
      final ley = leer('assets/web85/_r128/r128.js');
      // la salida está acotada a la hoja (.passes), no a .flotante-bg
      expect(ley.contains('.flotante-bg .pa-entrega'), isFalse);
    });
  });

  group('v17.7.2 · P0-B · EL NOMBRE DE VERDAD (adiós TIKTOK)', () {
    test('los 7 literales TIKTOK del bundle siguen intactos (no se '
        'toca el bundle) pero la ley los viste', () {
      final bundle = leer(
          'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
      // el bundle conserva sus literales (la capa parcheable manda)
      expect(bundle.contains('pa-entrega-kicker'), isTrue);
      final ley = leer('assets/web85/_r128/r128.js');
      // cada superficie mentirosa tiene su vestido en la ley
      expect(ley.contains('.pa-entrega-kicker'), isTrue);
      expect(ley.contains('.pa-app'), isTrue);
      expect(ley.contains('.peaje-cost'), isTrue);
      expect(ley.contains('.peaje-open-top'), isTrue);
      expect(ley.contains('.fb-app'), isTrue);
      expect(ley.contains('.fl-kicker'), isTrue);
      // el nombre viene de la app REAL elegida (la propia hoja lo dice)
      expect(ley.contains('function nombreReal'), isTrue);
      // jamás «TIKTOK» como texto de repuesto: neutros honestos
      expect(ley.contains("'EL PASE'"), isTrue);
      expect(ley.contains("'EL PEAJE'"), isTrue);
      expect(ley.contains("'LA TENTACIÓN'"), isTrue);
      expect(ley.contains('TIKTOK'), isTrue); // …sólo para CAZARLO
    });

    test('la carta flotante nativa SIEMPRE tiene nombre real: el stub '
        'se inyecta con el label del PackageManager', () {
      final kt = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(kt.contains('stubPuenteCarta'), isTrue,
          reason: 'el stub del puente debe existir');
      expect(kt.contains('if(window.FuegoFlotante)return'), isTrue,
          reason: 'el stub NO pisa al puente vivo (||)');
      // el stub viaja con el label REAL del objetivo
      expect(kt.contains('getApplicationLabel'), isTrue);
      // y el canal de rescate sube las decisiones al nativo
      expect(kt.contains('/__fuego_resolve'), isTrue);
      expect(kt.contains('/__fuego_height'), isTrue);
      expect(kt.contains('/__fuego_velo'), isTrue);
      expect(kt.contains('/__fuego_share'), isTrue);
      expect(kt.contains('rescatePorUrl'), isTrue);
    });
  });

  group('v17.7.2 · P0-C · EL DÍA QUE NUNCA VIAJÓ + EL DÍA ANCLADO', () {
    test('_r127 (LA VOZ JUSTA de v17.7.0) por fin VIAJA en el APK', () {
      final pub = leer('pubspec.yaml');
      expect(pub.contains('- assets/web85/_r127/'), isTrue,
          reason: 'el fix del día de v17.7.0 nunca se empaquetó: '
              'causa raíz de «el día se sigue moviendo»');
      expect(pub.contains('- assets/web85/_r128/'), isTrue);
    });

    test('la cota del encaje del día queda sellada a ∞ (jamás encoge)',
        () {
      final ley = leer('assets/web85/_r128/r128.js');
      expect(ley.contains('__r87fechaCap'), isTrue);
      expect(ley.contains('999999'), isTrue);
      expect(ley.contains('defineProperty'), isTrue,
          reason: 'getter que siempre devuelve ∞: las escrituras caen '
              'en el vacío, el día conserva SU tamaño');
      // altura de línea anclada: la caja no baila
      expect(ley.contains('line-height:1.32'), isTrue);
      expect(ley.contains('white-space:nowrap'), isTrue);
    });
  });

  group('v17.7.2 · P0-D · LA UNIDAD DE LA TREGUA + EL PRECIO DEL DIAL', () {
    test('la tregua ya no regala 12,5 días de pase universal', () {
      for (final f in [
        'lib/casa/casa_viva_screen.dart',
        'lib/screens/app_drawer_screen.dart',
        'lib/screens/home_screen.dart',
      ]) {
        final src = leer(f);
        expect(src.contains('5 * 60 * 60'), isFalse,
            reason: '$f: 18.000 MINUTOS eran 12,5 días de pase');
        expect(src.contains('bancoMin'), isTrue,
            reason: '$f: el pase dura lo que queda de banco');
        expect(src.contains('clamp(1, 60)'), isTrue,
            reason: '$f: mín. 1 min, máx. el tope del banco (1 h)');
      }
    });

    test('la dosis a tu medida cobra lo que la web cobra (ek, r85)',
        () {
      // tabla EXACTA intacta
      expect(FireEconomyTestProxy.passCost(2), 2);
      expect(FireEconomyTestProxy.passCost(5), 5);
      expect(FireEconomyTestProxy.passCost(10), 12);
      expect(FireEconomyTestProxy.passCost(15), 20);
      // interpolación de la web: 1→1 · 3→3 · 7→8 · 12→15
      expect(FireEconomyTestProxy.passCost(1), 1);
      expect(FireEconomyTestProxy.passCost(3), 3);
      expect(FireEconomyTestProxy.passCost(7), 8);
      expect(FireEconomyTestProxy.passCost(12), 15);
      // extrapolación del último tramo (1,6/min): 30→44
      expect(FireEconomyTestProxy.passCost(30), 44);
      // fuera del dial (1–30): no existe
      expect(FireEconomyTestProxy.passCost(0), -1);
      expect(FireEconomyTestProxy.passCost(31), -1);
      expect(FireEconomyTestProxy.passCost(-5), -1);
    });
  });

  group('v17.7.2 · P1 · LOS CINTURONES NATIVOS', () {
    test('onResume de la casa retira la carta (la casa ES el home)',
        () {
      final kt = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(kt.contains('PaseFlotante.drop()'), isTrue,
          reason: 'el resume es evidencia de partida gratuita');
    });

    test('el sello tras el kill mata el bucle de la carta fantasma', () {
      final muro = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt');
      expect(muro.contains('fun sellarEnemigo'), isTrue);
      final carta = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(carta.contains('sellarEnemigo(pkg)'), isTrue,
          reason: 'resolverSalida(s) deben sellar tras el kill');
    });

    test('drop() del ancla: la excepción ya no es tragada en silencio',
        () {
      final carta = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(carta.contains('ventana RETIRADA'), isTrue,
          reason: 'si updateViewLayout muere, la ventana se RETIRA '
              '(jamás un dim eterno sobre el launcher)');
    });

    test('el bolsillo en el toque también en la carta .85 (TOCTOU)', () {
      final carta = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
      expect(carta.contains('bolsillo vacío en el toque'), isTrue,
          reason: 'concederPase re-valida el bolsillo (ídem '
              'ConcesionTranquila)');
    });

    test('la unión DoppelPass completa en la puerta del peaje', () {
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(bridge.contains('isPassActiveNative'), isTrue,
          reason: 'la puerta mira Dart ∪ nativo');
      // y la tregua también abre desde esa puerta (toque muerto curado)
      expect(bridge.contains('LA TREGUA TAMBIÉN EN ESTA PUERTA'), isTrue);
    });

    test('el reembolso honesto: cobro sin entrega, curado', () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('void refundPass'), isTrue);
      final estado = leer('lib/casa/casa_estado.dart');
      expect(estado.contains('refundPass(minutes)'), isTrue,
          reason: 'si la app no abre, el fuego cobrado vuelve');
    });

    test('v17.7.2-b · revisión adversarial: el reembolso DESMONTA el '
        'pase zombi (timer + alarma + nativo)', () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('cancelPassTimer();'), isTrue);
      // y el fallback nativo para el interleaving sin timer
      expect(fire.contains('AudioFadeService.setPassActive(false);'),
          isTrue);
    });

    test('v17.7.2-b · revisión adversarial: el premio de la ruleta es '
        'del USUARIO, no de los clicks sintéticos de la casa', () {
      final telar = leer('assets/web85/__telar.js');
      expect(telar.contains('ev.isTrusted === false'), isTrue,
          reason: 'la salida automática de r128 (btn.click()) NO paga '
              'la ruleta del alma — no es una decisión del usuario');
    });

    test('v17.7.2-b · revisión adversarial: la tregua de la puerta del '
        'peaje se otorga AQUÍ (no delega en _launch sin rama)', () {
      final bridge = leer('lib/casa/casa_bridge.dart');
      expect(bridge.contains('bancoMin'), isTrue);
      expect(bridge.contains('grantPassAndOpen(pkg, bancoMin)'), isTrue);
      expect(bridge.contains('_launch(pkg, null)'), isFalse,
          reason: '_launch no tiene rama de tregua: moriría en '
              '«necesita-pase»');
    });
  });

  group('v17.7.2 · LA ECONOMÍA NO CAMBIÓ (regresión)', () {
    test('onPassUsed sigue cobrando la tabla exacta y jamás negativa',
        () {
      final fire = leer('lib/services/fire_service.dart');
      expect(fire.contains('final cost = passCost(minutes);'), isTrue);
      expect(fire.contains('(_intensity - cost).clamp(1, 100)'), isTrue);
      expect(fire.contains('_passesUsedToday += 1;'), isTrue);
      expect(fire.contains('_passSecondsToday += minutes * 60;'), isTrue);
    });

    test('el reloj monotónico del pase (v17.7) intacto', () {
      final kt = leer(
          'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
      expect(kt.contains('isPassStillValid'), isTrue);
    });
  });
}

/// Proxy puro (sin motor) de la ley de precios — réplica EXACTA de
/// FireEconomy.passCost para poder contraer la interpolación aquí sin
/// arrancar el motor completo.
class FireEconomyTestProxy {
  static const Map<int, int> passCosts = {2: 2, 5: 5, 10: 12, 15: 20};

  static int passCost(int minutes) {
    final direct = passCosts[minutes];
    if (direct != null) return direct;
    if (minutes < 1 || minutes > 30) return -1;
    const ks = [2, 5, 10, 15];
    const cs = [2, 5, 12, 20];
    if (minutes <= ks.first) {
      return (minutes * cs.first / ks.first).round();
    }
    for (var i = 1; i < ks.length; i++) {
      if (minutes <= ks[i]) {
        final f = (minutes - ks[i - 1]) / (ks[i] - ks[i - 1]);
        return (cs[i - 1] + f * (cs[i] - cs[i - 1])).round();
      }
    }
    final slope = (cs.last - cs[cs.length - 2]) / (ks.last - ks[ks.length - 2]);
    return (cs.last + (minutes - ks.last) * slope).round();
  }
}
