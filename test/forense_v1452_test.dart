// test/forense_v1452_test.dart — LA FOTO VERDAD + LA HORA VIVA +
// LAS PUERTAS + EL MONJE DE VERDAD.
//
// v14.52 FINAL (la ronda 2, verificada en el banco con la visión):
//
//   1 · LA FOTO VERDAD — WYSIWYG de píxel por LEY, no por cirugía
//      frágil: el bundle mide la ventana CUANDO LA FOTO VIVE
//      (dep e.photoUrl del effect del marco), la capa eterna r112
//      vive en el mat SIN transform (z² muerto), y EL CINTURÓN
//      r115 (reescrito) conoce TRES verdades: gesto vivo → calla;
//      editor sucio → el transform es del usuario (el FIT, que es
//      de la VENTANA, se endereza con la ventana de la CASA);
//      reposo → viste el WYSIWYG. UNA ventana de verdad: el mat
//      de la home (rect exacto) — el editor y los espejos visten
//      con ELLA. Banco: editor-final → home = 0,2 px de fuente.
//      r114: sólo la economía (el cinturón viejo, retirado).
//   2 · LA HORA VIVA — +1 fuego por hora COMPLETA lejos del móvil,
//      congelada y cobrada AL ABRIR LA CASA con el vuelo de la
//      brasa — número sólo, sin texto (orden del Director).
//   3 · LAS PUERTAS DEL SISTEMA — INFO y DESINSTALAR llaman de
//      verdad: 6 sitios en el bundle, el telar expone, el puente
//      resuelve etiqueta→paquete y llama al canal permissions con
//      contexto de ACTIVIDAD (el diálogo, AL FRENTE).
//   4 · EL MONJE DE VERDAD — la ley r116: la puerta de duración
//      ANTES de entrar (15/30/45/60 con el pago a la vista), la
//      salida de los 60 SEGUNDOS (anillo, cuenta y copy por
//      etapas), el silencio que respeta (DND PRIORITY del sistema
//      con guardado/restauración del filtro del usuario) y la
//      economía NUEVA (15→+3 · 30→+7 · 45→+12 · 60→+20, tope
//      +60/día) — la hora cobra la VERDAD (monkPago antes de
//      celebrar, monkDone reserva el vuelo, monkRendicion paga el
//      castigo canónico).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/services/fire_economy.dart';
import 'package:launcher_fuego/services/fire_service.dart';

void main() {
  group('LA CASA DICE LA VERDAD (v14.52)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final r97 = File('assets/web85/_r97/r97.js').readAsStringSync();

    test('pubspec 14.52.0+145200', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });

    test('la placa dice v14.52.0', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
    });
  });

  group('LA FOTO VERDAD — una sola ventana (la ley r115)', () {
    final bundle = File(
            'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js')
        .readAsStringSync();
    final r112 = File('assets/web85/_r112/r112.js').readAsStringSync();
    final r114 = File('assets/web85/_r114/r114.js').readAsStringSync();
    final r115 = File('assets/web85/_r115/r115.js').readAsStringSync();

    test('el bundle mide la ventana CUANDO LA FOTO VIVE (dep e.photoUrl)',
        () {
      // el effect del marco corría antes de hidratar el store y JAMÁS
      // volvía: hoy re-mide al llegar la foto (la denuncia original).
      expect(bundle.contains('},[e.photoUrl'), isTrue);
    });

    test('r112: la capa eterna vive en la mat sin transform (z² muerto)',
        () {
      expect(r112.contains("im.closest('.anchor-mat')"), isTrue);
    });

    test('r114: sólo la economía (el cinturón viejo, retirado con honor)',
        () {
      expect(r114.contains('escribirVerdad'), isFalse);
      expect(r114.contains('vestirStage'), isFalse);
      expect(r114.contains('reafirmarHome'), isFalse);
      expect(r114.contains('paginaCubre'), isTrue); // la economía vive
    });

    test('r115: LA VENTANA DE LA CASA (el mat exacto, una sola verdad)',
        () {
      expect(r115.contains('ventanaDeMat'), isTrue,
          reason: 'la ventana se mide del MAT: rect exacto, estático, '
              'jamás viaja con el transform (los offsets redondeaban: '
              '361/311 la home, 297/255 el marco — dos recortes)');
      expect(r115.contains('winHome'), isTrue,
          reason: 'la ventana de la casa es LA verdad que el editor y '
              'los espejos heredan');
    });

    test('r115: las TRES verdades del editor (la ley no pelea)', () {
      expect(r115.contains('gestoHasta'), isTrue,
          reason: 'verdad 1: gesto vivo (<700 ms) — la ley calla');
      expect(r115.contains('editorSucio'), isTrue,
          reason: 'verdad 2: edición sin LISTO — el transform es del '
              'usuario, la ley no lo toca');
      expect(r115.contains('aplicarFit'), isTrue,
          reason: 'el FIT es de la VENTANA: se endereza incluso sucio '
              '(lo que ves al pulsar LISTO es lo que la casa viste)');
      expect(r115.contains('vestirEspejos'), isTrue,
          reason: 'el espejo de AJUSTES viste con la misma ley');
    });
  });

  group('LA HORA VIVA — +1 por hora, vuelo al abrir', () {
    test('la economía: +1 por hora completa', () {
      expect(FireService.passiveRewardPerHour, 1);
    });

    test('las horas ESPERAN y se cobran AL ABRIR (no en el desbloqueo)',
        () {
      final src = File('lib/services/fire_service.dart').readAsStringSync();
      expect(src.contains('passiveHorasPendientes'), isTrue,
          reason: 'ciclos completos congelados, listos para cobrar');
      expect(src.contains('cobrarPasivoPendiente'), isTrue,
          reason: 'la casa lo cobra al volver al primer plano');
      expect(src.contains('passiveRewardPerHour'), isTrue);
    });

    test('la casa monta el vuelo de apertura (número sólo, sin '
        'texto · v14.62: con el MOTOR del tour)', () {
      final casa =
          File('lib/casa/casa_viva_screen.dart').readAsStringSync();
      expect(casa.contains('_vueloPasivoActivo'), isTrue);
      expect(casa.contains('_nacerVueloPasivo'), isTrue);
      // v14.62 · el desbloqueo y el volver son EL MOTOR del tour
      // (ChipPlusX: número sólo, con el color del estado final) —
      // las palabras siguen desterradas (el fuego brilla solo).
      expect(casa.contains("BrasaChipData('HORAS SIN MÓVIL'"), isFalse);
      expect(casa.contains("BrasaChipData('EL VOLVER'"), isFalse);
      final iPasivo = casa.indexOf('if (_vueloPasivoActivo &&');
      final bloque = casa.substring(
          iPasivo, casa.indexOf('if (_vueloMonjeActivo &&', iPasivo));
      expect(bloque.contains('WallResistFlightOverlay('), isTrue);
    });

    test('la moneda del monje vuela con su nombre (la hora celebrada)',
        () {
      final casa =
          File('lib/casa/casa_viva_screen.dart').readAsStringSync();
      expect(casa.contains("BrasaChipData('LA HORA DEL MONJE'"), isTrue);
      expect(casa.contains('monkHoraPendiente'), isTrue);
    });
  });

  group('LAS PUERTAS DEL SISTEMA — INFO y DESINSTALAR de verdad', () {
    test('el bundle llama de verdad (6 sitios cableados)', () {
      final bundle = File(
              'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js')
          .readAsStringSync();
      expect(bundle.contains('e\$.appDetails(e.favApps[P])'), isTrue);
      expect(bundle.contains('e\$.uninstall(e.favApps[P])'), isTrue);
      expect(bundle.contains('e\$.appDetails(e)'), isTrue); // la hoja
      expect(bundle.contains('e\$.uninstall(u.pkg)'), isTrue);
      expect(bundle.contains('e\$.appDetails(i[v])'), isTrue);
      expect(bundle.contains('e\$.uninstall(i[v])'), isTrue);
    });

    test('el telar expone appDetails y uninstall', () {
      final telar = File('assets/web85/__telar.js').readAsStringSync();
      expect(telar.contains('appDetails: function'), isTrue);
      expect(telar.contains('uninstall: function'), isTrue);
    });

    test('el puente escucha los casos y resuelve etiqueta→paquete', () {
      final bridge =
          File('lib/casa/casa_bridge.dart').readAsStringSync();
      expect(bridge.contains("case 'appDetails'"), isTrue);
      expect(bridge.contains("case 'uninstall'"), isTrue);
      expect(bridge.contains('_puertaSistema'), isTrue);
    });

    test('Kotlin: las puertas en el canal permissions + AL FRENTE', () {
      final kt = File(
              'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt')
          .readAsStringSync();
      expect(kt.contains('"openAppDetails" ->'), isTrue);
      expect(kt.contains('"uninstallApp" ->'), isTrue);
      // contexto de ACTIVIDAD: el diálogo abre AL FRENTE de la casa
      // (applicationContext lo manda al fondo en algunos OEM).
      final iUn = kt.indexOf('"uninstallApp" ->');
      final bloque = kt.substring(iUn, kt.indexOf('"enemyLaunching"'));
      expect(bloque.contains('applicationContext'), isFalse);
      expect(bloque.contains('startActivity(intent)'), isTrue);
    });

    test('el cajón Flutter también tiene sus puertas', () {
      final cajon =
          File('lib/screens/app_drawer_screen.dart').readAsStringSync();
      expect(cajon.contains('openAppDetails'), isTrue);
      expect(cajon.contains('uninstallApp'), isTrue);
    });
  });

  group('EL MONJE DE VERDAD — la ley r116', () {
    final r116 = File('assets/web85/_r116/r116.js').readAsStringSync();

    test('la puerta de duración ANTES de entrar (pago a la vista)', () {
      // v14.54 · LA VELA: el título mayúsculo murió con las cartas;
      // la una-línea serena vive («Elige tu bloque. Después, la
      // puerta no existe.») — mismo contrato, menos grito.
      expect(r116.contains('Elige tu bloque.'), isTrue);
      expect(r116.contains('AÚN NO'), isTrue);
      expect(r116.contains('TABLA'), isTrue);
      expect(r116.contains('EL MÁXIMO'), isTrue);
    });

    test('la salida de los 60 segundos (anillo, cuenta y copy por etapas)',
        () {
      expect(r116.contains('HOLD = 60'), isTrue);
      // v14.54 · LA REVERENCIA: la cuenta es la palabra que calla —
      // «MANTÉN · 60 S» al empezar, «58 S» latiendo (la elegancia
      // nueva del mismo contrato de 60 segundos).
      expect(r116.contains('MANTÉN · '), isTrue);
      expect(r116.contains('cuenta.textContent'), isTrue);
      expect(r116.contains('COPY_OLA'), isTrue);
      expect(r116.contains('COPY_COSTE'), isTrue);
      expect(r116.contains('COPY_IDENTIDAD'), isTrue);
      // soltar = seguir (el tiempo NUNCA se pausa)
      expect(r116.contains('la ola bajó sola'), isTrue);
    });

    test('la hora bloquea el back (la única salida es la rendición)', () {
      expect(r116.contains('__fuegoCanBack'), isTrue);
    });

    test('la economía cobra la VERDAD (pregunta antes de celebrar)', () {
      expect(r116.contains('FuegoNative.monkPago'), isTrue);
      expect(r116.contains('__fuegoMonkVerdad'), isTrue);
      expect(r116.contains('FuegoNative.monkDone'), isTrue);
      expect(r116.contains('FuegoNative.monkRendicion'), isTrue);
    });

    test('el tope del día se confiesa (nada de promesas vacías)', () {
      expect(r116.contains('ya pagó su tope de hoy'), isTrue);
      expect(r116.contains('+60'), isTrue);
    });

    test('los botones PREVIEW y el texto de pases mueren (órdenes)', () {
      expect(r116.contains('.monk ~ div > button'), isTrue,
          reason: 'los botones de preview, rastro de desarrollo');
      expect(r116.contains('.forge-hint'), isTrue,
          reason: '«EL FUEGO PAGA TUS PASES» fuera del cierre');
    });

    test('el telar y el puente hablan la lengua del monje', () {
      final telar = File('assets/web85/__telar.js').readAsStringSync();
      expect(telar.contains('monkPago'), isTrue);
      expect(telar.contains('monkDone'), isTrue);
      expect(telar.contains('monkRendicion'), isTrue);
      final bridge =
          File('lib/casa/casa_bridge.dart').readAsStringSync();
      expect(bridge.contains("case 'monkPago'"), isTrue);
      expect(bridge.contains("case 'monkDone'"), isTrue);
      expect(bridge.contains("case 'monkRendicion'"), isTrue);
    });

    test('Kotlin: el silencio que respeta (guarda y restaura el filtro)',
        () {
      final kt = File(
              'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt')
          .readAsStringSync();
      expect(kt.contains('INTERRUPTION_FILTER_PRIORITY'), isTrue);
      expect(kt.contains('savedInterruptionFilter'), isTrue,
          reason: 'al entrar recuerda el filtro del usuario; al salir '
              'lo RESTAURA (su propio DND no se apaga)');
    });
  });

  group('LA ECONOMÍA v14.52 — los números del Director', () {
    test('el monje: la escalera NUEVA (la economía baja)', () {
      expect(FireEconomy.monkRewardFor(15), 3);
      expect(FireEconomy.monkRewardFor(30), 7);
      expect(FireEconomy.monkRewardFor(45), 12);
      expect(FireEconomy.monkRewardFor(60), 20);
    });

    test('el tope anti-farm del monje: +60 por día', () {
      expect(FireEconomy.monkDailyFireCap, 60);
    });

    test('la fricción baja y se topa (el hábito, no la mina)', () {
      expect(FireEconomy.frictionBaseReward, 3);
      expect(FireEconomy.frictionDailyCap, 12);
      expect(FireEconomy.focusBaseRewardPer10Min, 2);
    });

    test('los pases cuestan lo suyo', () {
      expect(FireEconomy.passCost(2), 2);
      expect(FireEconomy.passCost(15), 20);
    });

    test('la hora viva: +1 por hora completa', () {
      expect(FireEconomy.passiveRewardPerHour, 1);
      expect(FireEconomy.passiveRewardCycle, const Duration(hours: 1));
    });
  });
}
