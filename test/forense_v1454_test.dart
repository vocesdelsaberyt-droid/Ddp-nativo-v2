// forense_v1454_test.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.54 «LA REVERENCIA» — la ley forense del bloque
// complementario. Cada orden del Director, verificada:
//   §1 · EL MONJE 14.44: la puerta LA VELA (agujero de luz sobre la
//        llama REAL, riel sin cajas, chispas, +N que vuela) y la
//        geometría de la HORA restaurada (rosario 9px gap 9 · tiempo
//        13px ls4 op.3 · hint 8.5px · rendirse al fondo con su
//        hairline) + la salida de 60 s con foco elegante. La ola
//        circular NO vuelve.
//   §2 · EL ESPEJO DE VERDAD: el motor siembra mirrorWeek real
//        (monje del motor, noches del cierre, uso del sistema con
//        permiso), el velo honesto sin datos, la simulación aislada.
//   §3 · LA NOTIFICACIÓN QUE DICE LA VERDAD: EL ENCENDIDO reporta
//        el fuego de AYER (congelado al cerrar el día), LA VIGILIA
//        el de hoy; el taller ve el aviso REAL al instante.
//   §4 · EL TUTORIAL: tres pasos (TÓCALO → Y CRECE → Y PARA QUÉ con
//        la frase del usuario) + la fila de AJUSTES para revivirlo.
//   §5 · LA LEY DE LA HORA BLINDADA: doble reloj (elapsedRealtime),
//        el vistazo sin desbloqueo cuenta, la sim 1/2/3/5 con la
//        verdad volviendo a los 5 s.
//   §6 · LA DESINSTALACIÓN: apps del sistema → su información.
//   §7 · LA LIGA: la promesa final del asentamiento.
//   §8 · LA FRASE: desnuda (sin comillas), default de la casa,
//        una sola fuente de verdad.
// ════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/services/espejo_service.dart';
import 'package:launcher_fuego/services/voss_interception.dart';
import 'package:shared_preferences/shared_preferences.dart';

String leer(String ruta) =>
    File(ruta).readAsStringSync();

void main() {
  final r116 = leer('assets/web85/_r116/r116.js');
  final r117 = leer('assets/web85/_r117/r117.js');
  final r118 = leer('assets/web85/_r118/r118.js');
  final telar = leer('assets/web85/__telar.js');
  final index = leer('assets/web85/index.html');
  final espejoDart = leer('lib/services/espejo_service.dart');
  final notarioDart = leer('lib/services/notario_service.dart');
  final fire = leer('lib/services/fire_service.dart');
  final ritual = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/RitualReceiver.kt');
  final kotlinMain = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
  final paseFlotante = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
  final fireStateKt = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final voss = leer('lib/services/voss_interception.dart');

  group('v14.54 · 0 · LA IDENTIDAD', () {
    test('la casa conoce el anillo nuevo', () {
      expect(index.contains('/_r118/r118.js'), isTrue,
          reason: 'r118 montado en el index');
    });
  });

  group('v14.54 · §1 · EL MONJE 14.44 + LA VELA', () {
    test('LA PUERTA ya no son cartas planas: es la vela', () {
      expect(r116.contains('r116-carta'), isFalse,
          reason: 'las cartas con borde murieron (orden: nada de tarjetas)');
      expect(r116.contains('r116-riel'), isTrue,
          reason: 'el riel de bloques vive bajo la llama');
      expect(r116.contains('r116-noche'), isTrue,
          reason: 'la noche con el agujero de luz');
      expect(r116.contains('r116-luz'), isTrue,
          reason: 'la nube que atenúa la llama real');
      expect(r116.contains('r116-chispa'), isTrue,
          reason: 'las chispas suben al elegir');
      expect(r116.contains('r116-premio'), isTrue,
          reason: 'el +N vuela a la llama');
    });

    test('LA HORA viste la geometría 14.44 (medida en su bundle)', () {
      // v14.56 · LOS NODOS 14.44 DE VERDAD: el overlay construye las
      // CLASES del bundle (la CSS original — idéntica a la 14.44 —
      // los viste: .bead 9px gap 9, .monk-time 13px ls4 op.3, .surr-*).
      expect(r116.contains("el('span', 'bead')"), isTrue,
          reason: 'las cuentas son .bead de la 14.44.');
      expect(r116.contains("el('div', 'monk-time-col')"), isTrue,
          reason: 'la columna de tiempo de la 14.44.');
      expect(r116.contains("el('span', 'surr-fill')"), isTrue,
          reason: 'la rendición con su hairline de la 14.44.');
      expect(r116.contains('.r116-hora.hold .monk-rosary { opacity: .13; }'),
          isTrue, reason: 'el foco de los 60 s descansa el rosario.');
      // La salida: hairline de 1px, l/r 40, bottom 14 (la 14.44) —
      // ahora en la CSS ORIGINAL del bundle (.surr-track).
      expect(r116.contains('.monk-surrender .surr-track'), isFalse,
          reason: 'el hairline lo pinta la CSS 14.44 del bundle.');
      // La columna de tiempo del bundle VIVE en el flujo (la llama
      // centra como en la 14.44) — sin tinta; el oculto se ENCUADRA
      // en el .monk del bundle (v14.56: el overlay usa las mismas
      // clases y NO debe ser ocultado).
      expect(r116.contains('.monk-time-col { display: flex !important; }'), isTrue);
      expect(r116.contains(
          '.monk .monk-time, .monk .monk-time-hint { visibility: hidden !important; }'),
          isTrue);
      expect(r116.contains(
          '.monk .monk-rosary, .monk .monk-surrender { display: none !important; }'),
          isTrue);
    });

    test('la ola circular NO vuelve y la salida son 60 s con foco', () {
      expect(r116.contains('monk-wave'), isFalse,
          reason: 'el temporizador circular de la ola, muerto (orden)');
      expect(r116.contains('var HOLD = 60;'), isTrue);
      expect(r116.contains('r116-foco'), isTrue,
          reason: 'la cuenta y el copy viven sobre el rosario');
      expect(r116.contains('la ola bajó sola'), isTrue,
          reason: 'soltar cancela con poesía');
      expect(r116.contains('setPointerCapture'), isTrue,
          reason: 'la pulsación sobrevive a los dedos que se mueven');
      expect(r116.contains('visibilitychange'), isTrue,
          reason: 'la pantalla apagada cancela la pulsación');
    });
  });

  group('v14.54 · §2 · EL ESPEJO DE VERDAD', () {
    test('el motor siembra la semana real', () {
      expect(espejoDart.contains('registrarMonje'), isTrue);
      expect(espejoDart.contains('registrarNocheLimpia'), isTrue);
      expect(espejoDart.contains("static const _kLog = 'espejo_log_v1'"), isTrue);
      expect(fire.contains('EspejoService.registrarMonje'), isTrue,
          reason: 'la sesión que paga el fuego llena el espejo');
      expect(fire.contains('EspejoService.registrarNocheLimpia'), isTrue);
      expect(fire.contains("refrescarEspejo()"), isTrue);
    });

    test('el uso del sistema: sólo con permiso, jamás inventado', () {
      expect(notarioDart.contains('weekUsage'), isTrue);
      expect(kotlinMain.contains('weekUsageRange'), isTrue);
      expect(kotlinMain.contains('queryAndAggregateUsageStats'), isTrue);
      expect(espejoDart.contains("hasPermission()"), isTrue);
    });

    test('el velo honesto y la simulación aislada (r118)', () {
      expect(r118.contains('r118-velo'), isTrue);
      expect(r118.contains('DAR ACCESO DE USO'), isTrue);
      expect(r118.contains('TU SEMANA AÚN NO CIERRA'), isTrue);
      expect(r118.contains('SIMULACIÓN'), isTrue);
      expect(r118.contains("sessionStorage.getItem('espejo.sim')"), isTrue);
      expect(telar.contains('__fuegoEspejoSim'), isTrue);
      expect(telar.contains('__fuegoEspejoRestaurar'), isTrue);
      expect(telar.contains("espejo: 'El Espejo de la Semana'"), isTrue);
    });

    test('la semana del espejo es la última COMPLETA (lunes→domingo)', () {
      // Lunes 2 de noviembre de 2026 → semana cerrada: 26/10 → 01/11.
      final (ini, fin) =
          EspejoService.ultimaSemanaCompleta(DateTime(2026, 11, 2));
      expect(ini, DateTime(2026, 10, 26));
      expect(fin, DateTime(2026, 11, 1));
      expect(EspejoService.weekKeyOf(DateTime(2026, 11, 4)),
          EspejoService.weekKeyOf(DateTime(2026, 11, 3)),
          reason: 'miércoles y martes de la misma semana comparten clave');
      expect(EspejoService.weekKeyOf(DateTime(2026, 11, 4)),
          isNot(EspejoService.weekKeyOf(DateTime(2026, 10, 27))),
          reason: 'otra semana, otra clave');
    });

    test('el log del espejo acumula y poda (SharedPreferences)', () async {
      SharedPreferences.setMockInitialValues({});
      final lunes = DateTime(2026, 10, 26);
      await EspejoService.registrarMonje(minutes: 30, day: lunes);
      await EspejoService.registrarMonje(minutes: 15, day: lunes);
      await EspejoService.registrarNocheLimpia(lunes);
      await EspejoService.registrarMonje(minutes: 60, day: lunes.add(const Duration(days: 1)));
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('espejo_log_v1')!;
      expect(raw.contains('"focus":105'), isTrue,
          reason: '30+15+60 de la misma semana (una sola entrada)');
      // la noche del lunes y los 60 del martes viven en su semana
      expect(raw.contains('"nights":1'), isTrue);
      // poda: 6 semanas viejas → quedan 4
      for (var i = 0; i < 6; i++) {
        await EspejoService.registrarMonje(
            minutes: 1, day: lunes.add(Duration(days: 7 * (i + 2))));
      }
      final raw2 = (await SharedPreferences.getInstance())
          .getString('espejo_log_v1')!;
      final Map<String, dynamic> log2 =
          raw2.isNotEmpty ? (raw2.startsWith('{') ? Map<String, dynamic>.from(
              // ignore: avoid_dynamic_calls
              (const JsonDecoder().convert(raw2) as Map<dynamic, dynamic>))
              : <String, dynamic>{}) : <String, dynamic>{};
      expect(log2.keys.length <= 5, isTrue,
          reason: 'el log nunca crece sin fin');
    });

    test('datoSimulado: plausible, marcado, jamás persistente', () {
      final d = EspejoService.datoSimulado();
      expect(d['sim'], true);
      expect(d['listo'], true);
      expect((d['paseMin'] as int) > 0, isTrue);
      expect((d['monkMin'] as int) > 0, isTrue);
    });
  });

  group('v14.54 · §3 · LA NOTIFICACIÓN QUE DICE LA VERDAD', () {
    test('EL ENCENDIDO reporta el fuego de AYER (congelado al cierre)', () {
      expect(fire.contains("prefs.setInt('fuego_ayer', _fireGainedToday)"), isTrue);
      expect(ritual.contains('fuegoAyer'), isTrue);
      expect(ritual.contains('Ayer ganaste \$fuegoAyer fuego.'), isTrue);
    });

    test('LA VIGILIA dice el fuego de HOY (vivo del disco)', () {
      expect(fire.contains("prefs.setInt('fuego_hoy', _fireGainedToday)"), isTrue);
      expect(ritual.contains('fuegoHoy'), isTrue);
      expect(ritual.contains('Hoy: \$fuegoHoy fuego.'), isTrue);
    });

    test('el taller ve el AVISO REAL al instante', () {
      expect(kotlinMain.contains('"simularAvisoFuego"'), isTrue);
      expect(kotlinMain.contains('RitualReceiver().showSim'), isTrue);
      expect(ritual.contains('fun showSim'), isTrue);
      // v17: la etiqueta evolucionó — hoy el banco dice «Simular
      // horas sin desbloquear el móvil» (la ley de la hora v14.54+).
      expect(r118.contains('Simular horas sin desbloquear el móvil'), isTrue);
    });
  });

  group('v14.54 · §4 · EL TUTORIAL (3 pasos + la vuelta)', () {
    test('el tercer paso explica CÓMO SE GANA (v14.56, sin frase)', () {
      // Orden del Director: explicaciones concretas — y la frase, si
      // no corresponde al paso, FUERA (su sitio es la home y pases).
      expect(r117.contains("'CÓMO SE GANA'"), isTrue);
      expect(r117.contains('fraseUsuario'), isFalse,
          reason: 'la frase ya no vive en el tour del fuego.');
      expect(r117.contains('r117-frase'), isFalse);
      // el orden del Director: qué es → el monje → cómo se gana → el contador
      final i1 = r117.indexOf("'TU FUEGO'");
      final i2 = r117.indexOf("'EL MONJE'");
      final i3 = r117.indexOf("'CÓMO SE GANA'");
      final i4 = r117.indexOf("'EL CONTADOR'");
      expect(i1 < i2 && i2 < i3 && i3 < i4, isTrue);
    });

    test('los puntos y el botón acompañan a los TRES pasos', () {
      expect(r117.contains('for (var i = 0; i < PASOS.length; i++)'), isTrue);
    });

    test('la fila de AJUSTES revive el descubrimiento', () {
      expect(r117.contains('pintarFilaAyuda'), isTrue);
      expect(r117.contains('El descubrimiento del fuego'), isTrue);
      expect(r117.contains("localStorage.removeItem(K_VISTO)"), isTrue);
    });

    test('el halo sobrevive a la hidratación de la casa', () {
      expect(r117.contains('!halo.isConnected'), isTrue,
          reason: 'React puede reemplazar la llama: el halo renace');
    });

    test('la mecánica de devolución NO se revela (orden expresa)', () {
      final cuerpo = r117.replaceAll(RegExp(r'\s+'), ' ');
      expect(cuerpo.contains('devoluc'), isFalse);
      expect(cuerpo.contains('pierde fuego'), isFalse);
      expect(cuerpo.contains('se devuelve'), isFalse);
    });
  });

  group('v14.54 · §5 · LA LEY DE LA HORA BLINDADA', () {
    test('doble reloj: elapsedRealtime viaja con cada evento', () {
      expect(kotlinMain.contains('"elapsed" to android.os.SystemClock.elapsedRealtime()'), isTrue);
      expect(fire.contains('_acumularTramoSinDesbloqueo'), isTrue);
      expect(fire.contains('_screenOffElapsed'), isTrue);
    });

    test('el vistazo sin desbloquear cuenta (ACTION_SCREEN_ON)', () {
      expect(kotlinMain.contains('Intent.ACTION_SCREEN_ON'), isTrue);
      expect(fire.contains("event == 'screen_on'"), isTrue);
    });

    test('la sim 1/2/3/5: mismo vuelo, verdad que vuelve', () {
      expect(fire.contains('simularPasivo'), isTrue);
      expect(fire.contains('_simPasivaVolver'), isTrue);
      // v17: la etiqueta y el chip evolucionaron — hoy dice «sin
      // desbloquear el móvil» y el +N viaja en el span del chip.
      expect(r118.contains('Simular horas sin desbloquear el móvil'), isTrue);
      expect(r118.contains("+ n + '</span>'"), isTrue);
      // las horas de prueba nunca se persisten
      expect(fire.contains('if (_simPasiva != null) {'), isTrue);
    });

    test('la concesión sigue siendo idempotente (el cobro consume)', () {
      expect(fire.contains('_screenOffAccumulated = Duration('), isTrue);
      expect(fire.contains('inMilliseconds %'), isTrue);
    });
  });

  group('v14.54 · §6 · LA DESINSTALACIÓN', () {
    test('las apps del sistema abren SU información (alternativa honesta)', () {
      expect(kotlinMain.contains('FLAG_SYSTEM'), isTrue);
      expect(kotlinMain.contains('ACTION_APPLICATION_DETAILS_SETTINGS'), isTrue);
      expect(kotlinMain.contains('"details"'), isTrue);
    });

    test('el cajón se refresca al volver (el jardín cambió)', () {
      expect(fire.contains('refreshCatalogIfChanged'), isTrue);
      expect(fire.contains('loadInstalledApps'), isTrue);
    });
  });

  group('v14.54 · §7 · LA LIGA (la promesa final)', () {
    test('el asentamiento termina SIEMPRE en su pestaña', () {
      expect(shell.contains('addStatusListener'), isTrue);
      expect(shell.contains('AnimationStatus.completed'), isTrue);
    });
  });

  group('v14.54 · §8 · LA FRASE (una sola voz)', () {
    test('mirrorFor: desnuda, sin comillas, con default', () {
      expect(VossInterception.mirrorFor(''), isNotNull,
          reason: 'el vacío muestra la frase de la casa, no un agujero');
      expect(VossInterception.mirrorFor('')!,
          'No apagaré mi fuego interior por una distracción.');
      expect(VossInterception.mirrorFor('Mi propia frase'),
          'Mi propia frase');
      expect(VossInterception.mirrorFor('  Mi frase  '), 'Mi frase');
    });

    test('la carta flotante: sin comillas, default de la casa', () {
      expect(paseFlotante.contains('\\u201C\$phrase\\u201D'), isFalse,
          reason: 'las comillas tipográficas murieron (orden del Director)');
      expect(fireStateKt.contains('FRASE_CASA'), isTrue);
      expect(fireStateKt.contains('DALE LEÑA'), isFalse,
          reason: 'el lema interno ya no se lee como frase del usuario');
    });

    test('una sola fuente de verdad para el default', () {
      expect(voss.contains('kFraseCasa'), isTrue);
      expect(fireStateKt.contains(
          'No apagaré mi fuego interior por una distracción.'), isTrue);
    });
  });
}
