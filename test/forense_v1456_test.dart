// FUEGO v14.56 «LA FUSIÓN PERFECTA» — la ley forense de la re-auditoría
// ──────────────────────────────────────────────────────────────────
// Cada orden del Director, verificada contra el código REAL (los
// archivos del árbol, leídos como fuente — el patrón de la casa):
//   §1  LA FRASE DE LOS PASES NORMALES (la causa raíz: la semilla
//       viajaba VACÍA y la hoja de pases .85 se quedaba sin frase).
//   §2  LAS CUATRO SIMULACIONES (las filas estaban MUERTAS — nadie
//       las pintaba — y la de la primera experiencia no existía).
//   §3  EL MONJE 14.44 (nodos del bundle, permiso explicado,
//       silencio honesto, causa raíz del telar pisando el acceso).
//   §4  LA HOME (zoom pegado a la foto viva, reloj real, asiento).
//   §5  EL TOUR: el selector de imágenes del sistema.
//   §6  LA LIGA: el borde de llama al raster de verdad.
//   §7  EL LANZADOR inmersivo persistente.
//   §8  EL CAJÓN: la desinstalación con broadcast oficial.
//   §9  EL BUSCADOR sin renormalizar por pulsación.
//   §10 EL FINAL DEL ESPEJO reestructurado.
//   §11 EL PASE FLOTANTE a tu gusto (con/sin frase).
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String p) => File(p).readAsStringSync();

void main() {
  final voss = leer('lib/services/voss_interception.dart');
  final estado = leer('lib/casa/casa_estado.dart');
  final fireStateKt = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/FireState.kt');
  final ritual = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/RitualReceiver.kt');
  final chunk = leer(
      'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
  final r112 = leer('assets/web85/_r112/r112.js');
  final r116 = leer('assets/web85/_r116/r116.js');
  final r117 = leer('assets/web85/_r117/r117.js');
  final r118 = leer('assets/web85/_r118/r118.js');
  final r119 = leer('assets/web85/_r119/r119.js');
  final r120 = leer('assets/web85/_r120/r120.js');
  final r87 = leer('assets/web85/_r87/r87.js');
  final r99 = leer('assets/web85/_r99/r99.js');
  final telar = leer('assets/web85/__telar.js');
  final index = leer('assets/web85/index.html');
  final fire = leer('lib/services/fire_service.dart');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final casaTour = leer('lib/casa/casa_tour.dart');
  final overlay = leer('lib/screens/onboarding/ddp_tour_overlay.dart');
  final tourTargets = leer('lib/screens/onboarding/tour_targets.dart');
  final podium = leer('lib/ligareal/widgets/podium_fire.dart');
  final ligaScreen = leer('lib/screens/liga_screen.dart');
  final main = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
  final paseFlotante = leer(
      'android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt');
  final server = leer('lib/casa/casa_server.dart');
  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');

  group('v14.56 · §1 · LA FRASE DE LOS PASES NORMALES', () {
    test('la frase exacta del Director, letra por letra', () {
      expect(voss.contains(
          "'No apagaré mi fuego interior por una distracción.'"),
          isTrue, reason: 'La constante única con el texto exacto.');
      expect(
          fireStateKt.contains(
              '"No apagaré mi fuego interior por una distracción."'),
          isTrue, reason: 'La constante nativa, idéntica.');
    });

    test('LA CAUSA RAÍZ curada: la semilla JAMÁS viaja vacía', () {
      expect(estado.contains('return VossInterception.kFraseCasa;'),
          isTrue, reason: 'vacío = la frase de la casa, siempre.');
      expect(estado.contains('_esFrasePredeterminada'), isTrue,
          reason: 'el default del bundle no "personaliza" jamás.');
    });

    test('la hoja de pases .85 pinta la frase SIN comillas', () {
      expect(chunk.contains('children:[e.phrase]'), isTrue);
      expect(chunk.contains('["«",e.phrase,"»"]'), isFalse,
          reason: 'las viejas comedianillas, muertas.');
    });

    test('el aviso matutino también dice la predeterminada', () {
      expect(ritual.contains('FireState.FRASE_CASA'), isTrue,
          reason: 'sin personalizar: la frase de la casa.');
    });
  });

  group('v14.56 · §2 · LAS CUATRO SIMULACIONES', () {
    test('las cuatro filas, CABLEADAS (antes: funciones muertas)', () {
      expect(r118.contains('function latido()'), isTrue);
      expect(r118.contains('pintarFilaHoras();'), isTrue);
      expect(r118.contains('pintarFilaAviso();'), isTrue);
      expect(r118.contains('pintarFilaFuego();'), isTrue,
          reason: 'la cuarta: la primera experiencia del fuego.');
      expect(r118.contains('Simular la primera experiencia del fuego'),
          isTrue);
    });

    test('SIM 2 aislada: la bandera del descubrimiento queda intacta', () {
      expect(r117.contains("K_SIM = 'r117.sim'"), isTrue);
      expect(r117.contains("sessionStorage.removeItem(K_SIM)"), isTrue);
      expect(r117.contains('if (esSim()) return false;'), isTrue);
    });

    test('SIM 4 con el FLUJO REAL: arma, nada vuela todavía', () {
      expect(bridge.contains('simHorasCancelar'), isTrue);
      expect(bridge.contains('casaVueloPasivoHook?.call();'), isFalse,
          reason: 'el vuelo JAMÁS nace del botón: nace del ciclo de '
              'vida real (apagar → volver → desbloquear).');
      expect(fire.contains("'fase': 'armada'"), isTrue);
      expect(fire.contains('Timer(const Duration(seconds: 90)'), isTrue,
          reason: 'el teatro dura 90 s (no 5).');
      expect(fire.contains('cerrarTeatroSimPasiva'), isTrue);
      expect(fire.contains('_restaurarSimPasivaAlNacer'), isTrue,
          reason: 'la sim no sobrevive a un reinicio del proceso.');
      expect(casaViva.contains('widget.fire.cerrarTeatroSimPasiva();'),
          isTrue, reason: 'al pausar, la verdad vuelve.');
    });

    test('la primera experiencia explica la ley de la hora en claro', () {
      expect(r117.contains('+1 fuego por cada hora completa'), isTrue);
      expect(r117.contains('15 min <b>+3</b> · 30 <b>+7</b> · 45 <b>+12</b>'),
          isTrue, reason: 'la tabla real, sin ambigüedad.');
      expect(r117.contains('manteniendo «rendirse» pulsado 60 segundos'),
          isTrue);
    });
  });

  group('v14.56 · §3 · EL MONJE (la calidad 14.44, de verdad)', () {
    test('la hora construye los NODOS del bundle (no un espejo)', () {
      expect(r116.contains("el('span', 'bead')"), isTrue);
      expect(r116.contains("el('div', 'monk-progress')"), isTrue);
      expect(r116.contains("el('span', 'surr-t', 'rendirse')"), isTrue);
      expect(r116.contains("el('span', 'surr-track')"), isTrue);
    });

    test('el permiso se PIDE explicado, jamás a lo bruto', () {
      expect(r116.contains('function permisoVelo()'), isTrue);
      expect(r116.contains('CONCEDER EL PERMISO'), isTrue);
      expect(r116.contains('SEGUIR SIN PERMISO'), isTrue);
      expect(r116.contains('window.FuegoNative.openDndAccess = function'),
          isTrue,
          reason: 'la intercepción: el bundle ya no abre ajustes solo.');
    });

    test('el silencio HONESTO: el estado real del DND manda', () {
      expect(r116.contains('__fuegoDndEstado'), isTrue);
      expect(r116.contains('NOTIFICACIONES ACTIVAS'), isTrue,
          reason: 'sin permiso no se finge silencio.');
      expect(main.contains('"dndFilter" ->'), isTrue);
      expect(bridge.contains("case 'dndPulso':"), isTrue);
    });

    test('LA CAUSA RAÍZ: el telar ya no pisa el acceso con el comando',
        () {
      expect(
          telar.contains(
              'window.__FUEGO_DND__ = String(v)'),
          isFalse,
          reason: 'el comando dnd ya no hace creer que el permiso '
              'desapareció (ese era el origen de los ajustes del '
              'sistema abriéndose solos).');
      expect(telar.contains('dndPulso: function ()'), isTrue);
    });
  });

  group('v14.56 · §4 · LA HOME (zoom, reloj real, asiento)', () {
    test('el zoom pegado a la foto viva (la causa del zoom muerto)', () {
      expect(r112.contains("attributeFilter: ['style', 'class']"),
          isTrue, reason: 'los transforms (style) al microtask.');
      expect(r112.contains('function seguir('), isTrue);
      expect(r112.contains('obsAtt'), isTrue);
    });

    test('la fecha y hora REALES (adiós, jueves 11 de septiembre)', () {
      expect(index.contains('23:14'), isFalse);
      expect(index.contains('septiembre'), isFalse);
      expect(telar.contains('data-telar="clock"'), isTrue);
      expect(telar.contains('DIAS[d.getDay()]'), isTrue);
    });

    test('el asiento firme: sólo medidas de una casa quieta y estable',
        () {
      expect(r87.contains('function quieto('), isTrue);
      expect(r87.contains('transitionend'), isTrue);
      expect(r87.contains('_medirAlianza'), isTrue);
    });
  });

  group('v14.56 · §5 · EL TOUR: EL SELECTOR DEL SISTEMA', () {
    test('la tecla sintética de la foto (el patrón del fuegoreal)', () {
      expect(chunk.contains('"fuegofoto"===s'), isTrue);
      expect(chunk.contains('window.__fuegoFoto'), isTrue);
    });

    test('el toque en la foto abre la galería y VUELVE AL MISMO PASO',
        () {
      expect(overlay.contains('onPhotoTap'), isTrue);
      expect(overlay.contains('TargetZone.photo'), isTrue);
      expect(casaTour.contains('Future<void> _fotoTap()'), isTrue);
      expect(casaTour.contains("key:'fuegofoto'"), isTrue);
      // el texto del paso enseña el gesto nuevo
      expect(tourTargets.contains('Toca la imagen y elige de la galería'),
          isTrue);
    });
  });

  group('v14.56 · §6 · LA LIGA: EL BORDE AL RASTER DE VERDAD', () {
    test('el oído del raster: FrameTiming oficial, LOD y cadencia', () {
      expect(podium.contains('class PodiumFireOidoRaster'), isTrue);
      expect(podium.contains('addTimingsCallback'), isTrue);
      expect(podium.contains('PodiumFireOidoRaster.activo ? 50 : 33'),
          isTrue);
      expect(podium.contains('rasterDuration'), isTrue);
      expect(ligaScreen.contains('PodiumFireOidoRaster.instalar();'),
          isTrue);
      expect(ligaScreen.contains('PodiumFireOidoRaster.retirar();'),
          isTrue);
      // el efecto NO se elimina: la matemática del borde sigue viva
      expect(podium.contains('_draw(canvas, now, dt)'), isTrue);
    });
  });

  group('v14.56 · §7 · EL LANZADOR INMERSIVO PERSISTENTE', () {
    test('la barra se oculta y RE-OCULTA (insets + foco)', () {
      expect(main.contains('fun ocultarBarraNavegacion()'), isTrue);
      expect(main.contains('onWindowFocusChanged'), isTrue);
      expect(main.contains('if (navVisible) ocultarBarraNavegacion()'),
          isTrue);
      expect(main.contains('BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE'),
          isTrue, reason: 'los gestos del sistema, respetados.');
    });
  });

  group('v14.56 · §8 · EL CAJÓN: LA DESINSTALACIÓN DE VERDAD', () {
    test('el receptor oficial de paquetes + el canal + la recarga', () {
      expect(main.contains('receptorPaquetes'), isTrue);
      expect(main.contains('Intent.ACTION_PACKAGE_REMOVED'), isTrue,
          reason: 'v14.56+ : la constante oficial con su prefijo');
      expect(main.contains('"fuego/paquetes"'), isTrue);
      expect(casaViva.contains('_kCanalPaquetes'), isTrue);
      expect(casaViva.contains('await c.reload();'), isTrue);
      // apps del sistema → sus detalles (lo honesto)
      expect(main.contains('ACTION_APPLICATION_DETAILS_SETTINGS'), isTrue);
      expect(main.contains('Intent.ACTION_DELETE'), isTrue);
    });
  });

  group('v14.56 · §9 · EL BUSCADOR', () {
    test('las etiquetas se normalizan UNA vez (caché por etiqueta)', () {
      expect(r99.contains('_normCache'), isTrue);
      expect(r99.contains('function normDe('), isTrue);
    });
  });

  group('v14.56 · §10 · EL FINAL DEL ESPEJO', () {
    test('la jerarquía qué-por qué-cómo, con TU semana', () {
      expect(r119.contains('function tuGiro()'), isTrue);
      expect(r119.contains('15 MINUTOS DE MONJE AL DÍA'), isTrue);
      expect(r119.contains('UN PASE MENOS AL DÍA'), isTrue);
      expect(r119.contains('91 HORAS'), isTrue);
      expect(r119.contains('TU SEMANA QUE EMPIEZA'), isTrue);
      // el CTA original sigue siendo el de la casa (su mismo clic)
      expect(r119.contains("document.querySelector('.ef-cta')"), isTrue);
    });

    test('el anillo vive: index + pubspec', () {
      expect(index.contains('_r119/r119.js'), isTrue);
      expect(pubspec.contains('assets/web85/_r119/'), isTrue);
    });
  });

  group('v14.56 · §11 · EL PASE FLOTANTE A TU GUSTO', () {
    test('la fila de AJUSTES · VISUAL (con frase / sin frase)', () {
      // v14.57: el título se clarificó («Versión del pase flotante»)
      // y la fila subió a las primeras opciones (orden del Director).
      // v14.58 · P1 · el rediseño: «El pase flotante», dos botones reales
      expect(r120.contains('El pase flotante'), isTrue);
      expect(r120.contains('CON FRASE'), isTrue);
      expect(r120.contains('SIN FRASE'), isTrue);
      expect(r120.contains("t !== 'VISUAL'"), isTrue,
          reason: 'la fila vive en VISUAL, como pidió el Director.');
    });

    test('la elección viaja al motor y la obedecen las dos cartas', () {
      expect(bridge.contains("case 'flotanteFrase':"), isTrue);
      expect(server.contains('flotanteFrase'), isTrue);
      expect(server.contains('flotanteFrase==="sin"'), isTrue);
      expect(paseFlotante.contains('fun fraseViva('), isTrue);
      expect(paseFlotante.contains('fuego.flotante.frase'), isTrue);
    });
  });

  group('v14.56 · LA IDENTIDAD', () {
    test('la placa y el pubspec dicen la verdad', () {
      // v14.57: la casa evolucionó — la placa y el pubspec dicen
      // 14.57.0+145700 (el test v14.57 clava la cifra exacta).
      expect(r97.contains('var VERSION = '), isTrue);
      expect(r97.contains("var APODO = 'LA FUSIÓN PERFECTA'"), isTrue);
    });
  });
}
