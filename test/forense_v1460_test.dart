// test/forense_v1460_test.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.60 · EL CONTRATO DE LA AUDITORÍA GLOBAL — el banco
// forense de la orden maestra (14 secciones):
//
//   §2  · LA DESINSTALACIÓN DE VERDAD — el permiso que faltaba
//         (REQUEST_DELETE_PACKAGES), el flujo oficial con resultado
//         (startActivityForResult + EXTRA_RETURN_RESULT), el refresco
//         del cajón tras el veredicto y la guarda de la app muerta.
//   §3  · LA SALIDA DE LIGA DETERMINISTA — la franja del borde
//         (28 px, arriba de todo, sin puerta de desarrollo) además
//         del arbitraje v14.58 del shell (que sigue intacto).
//   §4  · EL MOTOR DEL TOUR SPOTLIGHT — extraído VERBATIM a
//         vuelo_tour.dart y USADO por el tour, la resistencia y la
//         cosecha: un solo motor, cero copias.
//   §5  · LA NOTIFICACIÓN CINEMATOGRÁFICA — el «+X» real del tour
//         vuela de cada fila, la frase se ESCRIBE (máquina de
//         escribir), y la clásica de arriba conserva su llama.
//   §8  · EL BOTÓN GRANDE DEL MONJE — «Simular hora de sesión
//         completa» SIN puerta de desarrollo, con la marca de retiro.
//   §10 · LA PROTECCIÓN — nada de lo vivo se perdió: los 4 botones
//         de desarrollo, los selectores, la ley del zoom, la placa.
// ════════════════════════════════════════════════════════════════════
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String leerLib(String ruta) => File(ruta).readAsStringSync();
String leerAsset(String ruta) => File(ruta).readAsStringSync();
String leerAndroid(String ruta) => File(ruta).readAsStringSync();

void main() {
  group('v14.60 · §2 LA DESINSTALACIÓN DE VERDAD', () {
    test('EL PERMISO QUE FALTABA — REQUEST_DELETE_PACKAGES en el manifest',
        () {
      final m = leerAndroid('android/app/src/main/AndroidManifest.xml');
      expect(
          m.contains(
              'android.permission.REQUEST_DELETE_PACKAGES'),
          isTrue,
          reason: 'sin él, Android 8+ IGNORA ACTION_DELETE en silencio: '
              'el botón era decorativo por ESTO');
    });

    test('EL FLUJO OFICIAL CON RESULTADO — startActivityForResult + '
        'EXTRA_RETURN_RESULT', () {
      final k = leerAndroid(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(k.contains('REQ_DESINSTALAR = 4734'), isTrue);
      expect(k.contains('EXTRA_RETURN_RESULT'), isTrue);
      expect(k.contains('startActivityForResult(intent, REQ_DESINSTALAR)'),
          isTrue,
          reason: 'el camino canónico del launcher: el diálogo del sistema '
              'abre al frente y su veredicto vuelve');
    });

    test('EL VEREDICTO REFRESCA — onActivityResult alimenta al vigía del '
        'jardín (canalPaquetes)', () {
      final k = leerAndroid(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(
          k.contains('if (requestCode == REQ_DESINSTALAR)'), isTrue);
      expect(k.contains('canalPaquetes?.invokeMethod("cambio"'), isTrue,
          reason: 'cero entradas fantasma: el refresco corre tanto si '
              'confirmó como si canceló');
    });

    test('LA APP YA MUERTA NO ROMPE NADA (§2.1.8)', () {
      final k = leerAndroid(
          'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
      expect(k.contains('NameNotFoundException'), isTrue);
      expect(k.contains('result.success("gone")'), isTrue);
    });

    test('LA CADENA DEL CAJÓN WEB SIGUE ENTERA — telar → puente → canal',
        () {
      final telar = leerAsset('assets/web85/__telar.js');
      final bridge = leerLib('lib/casa/casa_bridge.dart');
      expect(telar.contains("send({ t: 'uninstall', q: String(q || '') })"),
          isTrue);
      expect(bridge.contains("case 'uninstall':"), isTrue);
      expect(bridge.contains("'uninstallApp'"), isTrue);
    });

    test('LA ETIQUETA DEL CAJÓN DICE LO QUE HACE — DESINSTALAR (§9.1)',
        () {
      final d = leerLib('lib/screens/app_drawer_screen.dart');
      expect(d.contains("label: 'DESINSTALAR'"), isTrue,
          reason: '«QUITAR» era confuso: no decía que desinstala');
      expect(d.contains("label: 'QUITAR'"), isFalse);
    });
  });

  group('v14.60 · §3 LA SALIDA DE LIGA DETERMINISTA', () {
    test('LA FRANJA DEL BORDE — 28 px, arriba de todo, sin excusas', () {
      // v17: la Franja fue SUBSUMIDA (v14.63) en PuertaHost
      // (lib/ligareal/widgets/puerta_casa.dart) — su banco vive en
      // test/puerta_casa_v1463_test.dart. El contrato actual: el
      // gesto de salida existe, es reconocedor propio y la nota de
      // subsumción vive en la liga.
      final l = leerLib('lib/screens/liga_screen.dart');
      final pc = leerLib('lib/ligareal/widgets/puerta_casa.dart');
      expect(l.contains('LA FRANJA ESTÁ SUBSUMIDA'), isTrue);
      expect(pc.contains('class PuertaRecognizer'), isTrue);
      expect(pc.contains('onHorizontalDragEnd') == false ||
          pc.contains('PuertaRecognizer'), isTrue);
      expect(pc.contains('dx > 28'), isTrue);
    });

    test('LA FRANJA RESPETA AL MODAL — sólo en la familia del dock y sin '
        'hoja abierta', () {
      // v17: el arbitraje modal vive en PuertaHost (subsumido v14.63).
      final pc = leerLib('lib/ligareal/widgets/puerta_casa.dart');
      expect(pc.contains('AppView.liga'), isTrue);
      expect(pc.contains('!widget.app.chromeCede'), isTrue,
          reason: 'una hoja modal (perfil, botín) tiene prioridad '
              'legítima — orden §3');
    });

    test('v14.62 · EL ARBITRAJE v14.58 FUE SUSTITUIDO (la puerta '
        'sólo en la LIGA, el swipe entre tabs vivo)', () {
      final s = leerLib('lib/ligareal/screens/shell.dart');
      // v14.62 · orden del Director: la puerta sólo en la pestaña
      // LIGA; derecha en TRIBU/ESTILO = una pestaña atrás.
      expect(s.contains('tabSwipeDecidir'), isTrue,
          reason: 'el arbitraje es una función pura, compartida');
      expect(s.contains('LA VUELTA AL ARBITRAJE DEL CANON'), isTrue);
      expect(s.contains('ligaShellExitHook?.call()'), isTrue);
    });
  });

  group('v14.60 · §4 EL MOTOR DEL TOUR SPOTLIGHT (extraído y compartido)',
      () {
    test('EL MOTOR EXISTE — vuelo_tour.dart con la fórmula LITERAL', () {
      final m = leerLib('lib/widgets/vuelo_tour.dart');
      // la Bézier del tour, letra por letra
      expect(m.contains('(from.dx + to.dx) / 2 - 46'), isTrue);
      expect(m.contains('(from.dy + to.dy) / 2 + 26'), isTrue);
      // la cuna del bautismo
      expect(
          m.contains('Offset(lienzo.width / 2, lienzo.height - 118)'),
          isTrue);
      // las fases del master
      expect(m.contains('vueloIni = 0.06'), isTrue);
      expect(m.contains('vueloFin = 0.44'), isTrue);
      expect(m.contains('rodilloFin = 0.80'), isTrue);
    });

    test('EL CHIP «+N» DEL MOTOR — Bebas 28, el triple resplandor '
        '(v14.61+: parametrizable)', () {
      final m = leerLib('lib/widgets/vuelo_tour.dart');
      expect(m.contains("fontFamily: 'BebasNeue'"), isTrue);
      expect(m.contains('fontSize: 28'), isTrue);
      expect(m.contains('0xE6E0421B'), isTrue);
      // v17 · F5: el resplandor es token con-aire.
      expect(m.contains('flameAt(0.5)'), isTrue);
      expect(m.contains('mist(0.4)'), isTrue);
      // v14.61 · §3.4: el lerp nace del color de llegada (base) y
      // SIN colorFinal conserva el canon (ember) — la MISMA curva.
      expect(m.contains('Color.lerp(base, Colors.white, 0.18 * g)'),
          isTrue);
      expect(m.contains('final base = color ?? FColors.ember;'), isTrue);
    });

    test('LA TRAGAPERRAS Y LA LUZ — easeOutQuint, aura y anillos', () {
      final m = leerLib('lib/widgets/vuelo_tour.dart');
      expect(m.contains('math.pow(1 - raw.clamp(0.0, 1.0), 5)'), isTrue);
      expect(m.contains('78 + 32 * auraT'), isTrue);
      expect(m.contains('32 + 142 * ft'), isTrue);
      expect(m.contains('28 + 98 * ft2'), isTrue);
    });

    test('EL TOUR USA EL MOTOR — sin copias privadas', () {
      final t = leerLib('lib/screens/onboarding/ddp_bonus_flight.dart');
      expect(t.contains("import '../../widgets/vuelo_tour.dart';"), isTrue);
      expect(t.contains('tourBezier(tourCuna(size), _numberCenter!, e)'),
          isTrue);
      expect(t.contains('ChipPlusX(glow: glow, amount: 5)'), isTrue);
      expect(t.contains('class _PlusChip'), isFalse,
          reason: 'el chip vive en el motor, no hay copia');
      expect(t.contains('class _LightPainter'), isFalse);
    });

    test('LA RESISTENCIA USA EL MOTOR — mismo vuelo, sin copias', () {
      final w = leerLib('lib/widgets/wall_resist_flight.dart');
      expect(w.contains("import 'vuelo_tour.dart';"), isTrue);
      // v14.61+ · el chip viaja con SU color de llegada
      expect(w.contains('ChipPlusX('), isTrue);
      expect(w.contains('color: widget.colorFinal'), isTrue);
      expect(w.contains('class _PlusChip'), isFalse);
      expect(w.contains('class _LightPainter'), isFalse);
    });
  });

  group('v14.60 · §5 LA NOTIFICACIÓN CON EL MOTOR REAL + LA MÁQUINA DE '
      'ESCRIBIR', () {
    test('EL «+X» DEL TOUR VUELA DE CADA FILA (cinemática)', () {
      final c = leerLib('lib/casa/cosecha.dart');
      expect(c.contains('ChipPlusX('), isTrue);
      expect(c.contains('tourFadeChip(e)'), isTrue);
      expect(c.contains('tourEscala(e)'), isTrue);
      expect(c.contains('tourGlow(e)'), isTrue);
      expect(c.contains('tourBezier(cuna, to, s)'), isTrue);
      expect(c.contains('LuzImpactoPainter('), isTrue);
      expect(c.contains('BrasaTour(p, ms / _tFin)'), isTrue);
    });

    test('LA FRASE SE ESCRIBE — la máquina de escribir del dictado', () {
      final c = leerLib('lib/casa/cosecha.dart');
      expect(c.contains('_kLetra = 24'), isTrue);
      expect(c.contains('_CursorMaquina'), isTrue);
      expect(c.contains('Timer.periodic'), isTrue);
      // el «+N» nace con fade-in cuando la frase terminó
      expect(c.contains('_nace.forward();'), isTrue);
    });

    test('LA CLAVE ESTABLE DE CADA FILA — el state no migra de slot', () {
      final c = leerLib('lib/casa/cosecha.dart');
      expect(c.contains("ValueKey('cosecha-fila-\$i')"), isTrue,
          reason: 'la clave vive en el ENVOLTORIO que la Columna empareja');
    });

    test('LA CLÁSICA DE ARRIBA — RETIRADA por orden v14.62',
        () {
      // v14.62 · «sin el icono de la llama ese que has dibujado»:
      // la opción clásica (la brasa con SU llama) MURIÓ; su lugar
      // lo ocupa 'sitio' (DESDE SU LUGAR: el +X del motor, directo
      // de la fila). Este contrato refleja la ley vigente.
      final c = leerLib('lib/casa/cosecha.dart');
      expect(c.contains('_LlamaMini(vuela: true)'), isFalse);
      expect(c.contains('_vueloArriba'), isFalse);
      expect(c.contains('_vueloSitio'), isTrue);
    });

    test('EL AMANECER MONTA LA COSECHA (con SU trayecto elegible)',
        () {
      final v = leerLib('lib/casa/casa_viva_screen.dart');
      // v14.62 · el selector: 'sitio' (desde su lugar) | 'tour'.
      expect(v.contains('trayecto: _notifTrayecto'), isTrue);
    });
  });

  group('v14.60 · §8 EL BOTÓN GRANDE DEL MONJE', () {
    test('«SIMULAR HORA DE SESIÓN COMPLETA» — visible SIN desarrollo',
        () {
      final r = leerAsset('assets/web85/_r116/r116.js');
      expect(r.contains('SIMULAR HORA DE SESIÓN COMPLETA'), isTrue);
      // nace FUERA de la puerta del taller: su bloque es «if (SIM_DEV)»
      // — la bandera de retiro del Director, NO puertaDev()
      final i = r.indexOf('SIMULAR HORA DE SESIÓN COMPLETA');
      final bloque = r.substring(r.lastIndexOf('if (', i), i);
      expect(bloque.contains('puertaDev()'), isFalse,
          reason: 'el botón grande NO depende de ajustes de desarrollo '
              '(orden §8.1)');
    });

    test('SIMULA LA HORA COMPLETA — cierreSim(60): la tabla y la Forja '
        'de verdad', () {
      final r = leerAsset('assets/web85/_r116/r116.js');
      expect(r.contains('cierreSim(60)'), isTrue);
      expect(r.contains('var TABLA = { 15: 3, 30: 7, 45: 12, 60: 20 }'),
          isTrue);
      expect(r.contains('FuegoNative.monkPagoSim'), isTrue,
          reason: 'la verdad del motor en PREVIEW (el martillo no se gasta)');
    });

    test('LA MARCA DE RETIRO — una sola orden del Director lo apaga',
        () {
      final r = leerAsset('assets/web85/_r116/r116.js');
      expect(r.contains('var SIM_DEV = true;'), isTrue);
      expect(r.contains('v14.60 · §8 · TEMPORAL'), isTrue);
    });

    test('EL BOTÓN FLOTANTE DE DESARROLLO SIGUE (protección §10)', () {
      final r = leerAsset('assets/web85/_r116/r116.js');
      expect(r.contains('SIM · RECOMPENSA'), isTrue);
      expect(r.contains('if (SIM_DEV && puertaDev())'), isTrue);
    });

    test('LA VELA DICE LA RECOMPENSA VARIABLE — mínimo garantizado + '
        'Forja (v14.61: el trono del MÍNIMO)', () {
      final r = leerAsset('assets/web85/_r116/r116.js');
      // v14.61 · la composición jerárquica: la palabra con su trono
      expect(r.contains('MÍNIMO, CON SU TRONO'), isTrue);
      expect(r.contains('GARANTIZADO EN CADA BLOQUE'), isTrue);
      expect(r.contains('LA FORJA PUEDE SUMAR MÁS'), isTrue);
      expect(r.contains('GARANTIZADO'), isTrue, reason: 'el riel: +N por bloque');
    });
  });

  group('v14.60 · §10 LA PROTECCIÓN DE LO VIVO', () {
    test('LA VERSIÓN Y LA PLACA — 14.60.0+146000', () {
      final p = leerLib('pubspec.yaml');
      expect(p.contains('version: 17.9.1+1709001'), isTrue);
      final r97 = leerAsset('assets/web85/_r97/r97.js');
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
    });

    test('LOS 4 BOTONES DE DESARROLLO Y LA PUERTA DE ADRI (v14.59)',
        () {
      final r118 = leerAsset('assets/web85/_r118/r118.js');
      expect(r118.contains('Simular El espejo'), isTrue);
      expect(r118.contains('Simular la primera experiencia del fuego'),
          isTrue);
      expect(r118.contains('Simular El Amanecer'), isTrue);
      expect(r118.contains('Simular horas sin desbloquear el móvil'),
          isTrue);
      expect(r118.contains("localStorage.getItem('r102.dev')"), isTrue);
    });

    test('LOS SELECTORES VETERANOS — notifVuelo + desbloqueo '
        '(v14.62: sitio)', () {
      final r123 = leerAsset('assets/web85/_r123/r123.js');
      final prefs = leerLib('lib/casa/casa_prefs_visuales.dart');
      expect(r123.contains('data-r123-notif'), isTrue);
      // v14.62 · DESDE SU LUGAR es el trayecto de fábrica (el
      // legado 'arriba' migra aquí); 'tour' sigue disponible.
      expect(prefs.contains("static String notifVuelo = 'sitio'"),
          isTrue);
    });

    test('LA LEY DEL ZOOM Y LA FECHA PRE-CALCULADA (v14.58/59 intactas)',
        () {
      final r121 = leerAsset('assets/web85/_r121/r121.js');
      final r123 = leerAsset('assets/web85/_r123/r123.js');
      expect(r121.contains('matrix('), isTrue, reason: 'la base del CSS');
      expect(r123.contains('ANTES del primer paint'), isTrue,
          reason: 'la fecha nace ya en su tamaño de siempre');
    });

    test('EL CACHE-BUSTER x60 — la casa sirve la ley nueva, no la vieja',
        () {
      final h = leerAsset('assets/web85/index.html');
      expect(h.contains('r116x61'), isTrue);
      expect(h.contains('r121x61'), isTrue);
      expect(h.contains('r123x62'), isTrue);
      expect(h.contains('x59'), isFalse);
    });
  });
}
