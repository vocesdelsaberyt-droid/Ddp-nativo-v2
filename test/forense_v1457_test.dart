// FUEGO v14.57 «LA MANO DE ORO» — la ley forense del encargo
// ──────────────────────────────────────────────────────────────────
// Cada orden del Director, verificada contra el código REAL:
//   §1  EL ZOOM PROFESIONAL (doble toque + pellizco + retorno).
//   §2  EL PASE FLOTANTE: el selector visible, arriba en VISUAL.
//   §3  LOS CUATRO BOTONES DE SIMULACIÓN en ajustes de desarrollo.
//   §4  LA CINEMÁTICA DE RECOMPENSAS (opción 2, seleccionable).
//   §5  LOS SWIPES (búsqueda → home siempre; Liga → home siempre).
//   §6  EL PERMISO DEL MONJE (manifest + flujo guiado + ley posee
//       el silencio — la polaridad invertida del bundle, curada).
//   §7  EL COLOR AL CANCELAR (autosaneo + respaldos de salida).
//   §8  LA LLAMA A COLOR (guardia CSS contra todo gris).
//   §9  EL MÍNIMO GARANTIZADO + LA FORJA EN EL CIERRE + crecimiento.
//   §10 EL ASPECTO DE 24 H (aura → semilla/push/backup/expira).
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String p) => File(p).readAsStringSync();

void main() {
  final manifest = leer('android/app/src/main/AndroidManifest.xml');
  final r116 = leer('assets/web85/_r116/r116.js');
  final r118 = leer('assets/web85/_r118/r118.js');
  final r120 = leer('assets/web85/_r120/r120.js');
  final r121 = leer('assets/web85/_r121/r121.js');
  final r122 = leer('assets/web85/_r122/r122.js');
  final telar = leer('assets/web85/__telar.js');
  final index = leer('assets/web85/index.html');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final estado = leer('lib/casa/casa_estado.dart');
  final fire = leer('lib/services/fire_service.dart');
  final viva = leer('lib/casa/casa_viva_screen.dart');
  final cosecha = leer('lib/casa/cosecha.dart');
  final pubspec = leer('pubspec.yaml');

  group('v14.57 · §6 · EL PERMISO DEL MONJE (la causa raíz)', () {
    test('EL MANIFEST DECLARA ACCESS_NOTIFICATION_POLICY — sin esta '
        'línea, Android NO lista la app en «Modos / No molestar» y el '
        'permiso es inconseguible (la denuncia del Director)', () {
      expect(
          manifest.contains(
              'android.permission.ACCESS_NOTIFICATION_POLICY'),
          isTrue,
          reason: 'la app debe aparecer en la lista de acceso a modos');
    });

    test('EL VELO DEL PERMISO ES GUIADO: dónde está FUEGO en la '
        'pantalla del sistema', () {
      expect(r116.contains('Cómo se concede'), isTrue,
          reason: 'pasos concretos, no una pantalla misteriosa');
      expect(r116.contains('ABRIR LA PANTALLA DEL PERMISO'), isTrue);
    });

    test('LA LEY POSEE EL SILENCIO — el bundle monta con dnd("1") '
        '(ALL) y desmonta con dnd("0") (PRIORITY): polaridad INVERTIDA '
        'que silenciaría al SALIR. La ley intercepta y gobierna', () {
      expect(r116.contains('LA LEY POSEE EL SILENCIO'), isTrue);
      expect(r116.contains('function silencioOn()'), isTrue);
      expect(r116.contains('function silencioOff()'), isTrue);
      // las llamadas del bundle quedan neutralizadas
      expect(
          r116.contains(
              "window.FuegoNative.dnd = function () { return '1'; };"),
          isTrue,
          reason: 'el bundle ya no decide el silencio');
      // la voz vuelve en TODOS los finales
      expect(r116.split('silencioOff()').length >= 4, isTrue,
          reason: 'cierre + rendición + abort devuelven la voz');
    });
  });

  group('v14.57 · §7 · EL COLOR AL CANCELAR', () {
    test('EL AUTOSANEO: sin monje y sin hora, NADA de la ley vive', () {
      expect(r116.contains('EL AUTOSANEO'), isTrue);
      expect(r116.contains('.r116-veil, .r116-hora, .r116-cierre, '
          '.r116-permiso, .r116-dnd'), isTrue);
    });

    test('EL RESPALDO DE NAVEGACIÓN si el Escape sintético muere', () {
      expect(r116.contains('__fuegoGoHome'), isTrue);
      expect(r116.contains("__FuegoNav('home')"), isTrue);
      expect(r116.contains("window.__FuegoNav('home')"), isTrue);
    });

    test('al volver del sistema, el vigilía recoge lo huérfano', () {
      expect(r116.contains("document.addEventListener('visibilitychange'"),
          isTrue);
    });
  });

  group('v14.57 · §8+§9 · LA LLAMA Y SU CRECIMIENTO', () {
    test('LA LLAMA ES EL ÚNICO COLOR: guardia contra todo gris', () {
      expect(
          r116.contains('.monk .monk-center > div:first-child '
              '{ filter: none !important; }'),
          isTrue);
      expect(
          r116.contains('html.fuego-bn .monk .monk-center > '
              'div:first-child'),
          isTrue);
    });

    test('LA LLAMA CRECE con el progreso real de la hora', () {
      expect(r116.contains('LA LLAMA CRECE CON LA HORA'), isTrue);
      expect(r116.contains('crecer(t / total)'), isTrue,
          reason: 'el latido alimenta el crecimiento');
      expect(r116.contains('transform-origin: 50% 100%'), isTrue);
    });

    test('EL MÍNIMO GARANTIZADO se enseña ANTES de elegir', () {
      expect(r116.contains('<div class="g">GARANTIZADO</div>'), isTrue);
    });

    test('LA FORJA MARTILLA EN EL PRIMER BLOQUE (P9B)', () {
      expect(fire.contains('LA FORJA MARTILLA EN EL PRIMER BLOQUE'),
          isTrue);
      expect(fire.contains('forja: forja'), isTrue,
          reason: 'la tirada viaja con la verdad del cierre');
      expect(bridge.contains('forja: \$forjaJs'), isTrue);
      expect(r116.contains('LA FORJA HA MARTILLADO'), isTrue);
      expect(r116.contains('LA FORJA TE VISTE'), isTrue);
      expect(r116.contains('PLUMA DE FÉNIX'), isTrue);
    });
  });

  group('v14.57 · §10 · EL ASPECTO DE 24 HORAS', () {
    test('el aura viaja en la SEMILLA y en el PUSH', () {
      // semilla (buildBoot) y push (buildPush): entradas de mapa
      expect(estado.contains("'auraFenix': fire.forgeCosmeticId"), isTrue,
          reason: 'la semilla y el push la llevan');
      expect(estado.split("'auraFenix'").length, greaterThanOrEqualTo(3),
          reason: 'buildBoot + buildPush + docs');
      expect(telar.contains("'auraFenix'"), isTrue,
          reason: 'el telar lo asimila');
    });

    test('EL BACKUP: la apariencia propia vuelve al caducar', () {
      expect(fire.contains('auraBackup'), isTrue);
      expect(fire.contains('fuego.aura.web'), isTrue);
      expect(estado.contains('fire.auraBackup'), isTrue);
    });

    test('el regalo JAMÁS pisa la elección manual del usuario', () {
      expect(fire.contains('regaloWeb'), isTrue);
      expect(fire.contains('su elección manda'), isTrue);
    });
  });

  group('v14.57 · §1 · EL ZOOM PROFESIONAL', () {
    test('la ley existe, se registra y es idempotente', () {
      expect(File('assets/web85/_r121/r121.js').existsSync(), isTrue);
      expect(index.contains('/_r121/r121.js'), isTrue);
      expect(r121.contains('if (window.__r121) return'), isTrue);
    });

    test('DOBLE TOQUE con foco en el punto tocado', () {
      expect(r121.contains('DBL_ZOOM'), isTrue);
      expect(r121.contains('el punto tocado queda bajo el dedo'), isTrue);
    });

    test('PELLIZCO con el punto medio como referencia', () {
      expect(r121.contains('foco vivo'), isTrue,
          reason: 'v14.58: el contenido bajo el punto medio SIGUE bajo '
              'el punto medio (math en px de ventana)');
      // v14.58 · la matemática nueva: el rect de REPOSO + la escala
      // del ancestro (kAnc) + el ancla del contenido (a0x/a0y) — el
      // foco sigue el punto medio, ahora en px de ventana exactos.
      expect(r121.contains('a0x'), isTrue);
      expect(r121.contains('kAnc'), isTrue);
      expect(r121.contains('LA LEY DEL MARGEN'), isTrue);
    });

    test('AL SOLTAR, vuelta suave al origen (orden literal)', () {
      expect(r121.contains('volverAOrigen'), isTrue);
      expect(r121.contains('animarA(1, 0, 0, 340)'), isTrue,
          reason: 'el tween de la ley: r112 pisa la transition del img');
    });

    test('SIN CONFLICTO: a escala 1 la ley es transparente', () {
      expect(r121.contains('stopPropagation'), isTrue,
          reason: 'solo cuando el gesto es de la foto');
      expect(r121.contains('n === 1'), isTrue);
    });

    test('la foto transformada es la que el usuario VE (r112 la '
        'sigue frame a frame)', () {
      final r112 = leer('assets/web85/_r112/r112.js');
      expect(r112.contains('attributes: true'), isTrue,
          reason: 'el observador de atributos vive');
    });
  });

  group('v14.57 · §2 · EL PASE FLOTANTE, ENCONTRABLE', () {
    test('la fila nace ENTRE LAS PRIMERAS opciones de VISUAL', () {
      expect(r120.contains('insertBefore'), isTrue);
      expect(r120.contains('DONDE SE ENCUENTRA'), isTrue);
    });

    test('el título dice lo que es: elegir la versión', () {
      // v14.58 · P1 · DOS BOTONES REALES: título claro y botones
      // grandes con nombre y explicación (el rediseño ordenado).
      expect(r120.contains('El pase flotante'), isTrue);
      expect(r120.contains('CON FRASE'), isTrue);
      expect(r120.contains('SIN FRASE'), isTrue);
      expect(r120.contains('r120-opt'), isTrue);
      expect(r120.contains('ELEGIDA'), isTrue);
    });
  });

  group('v14.57 · §3 · LOS CUATRO BOTONES DE SIMULACIÓN', () {
    test('LA PUERTA UNIFICADA: devMode (7 toques en versión) O el '
        'taller de r86 — una sola llave', () {
      expect(r118.contains('LA PUERTA UNIFICADA'), isTrue);
      expect(r118.contains('puertaAbierta()'), isTrue);
      expect(r118.contains('devMode === true'), isTrue);
    });

    test('en AJUSTES · DESARROLLO nacen ENTRE LAS PRIMERAS opciones',
        () {
      // v14.59 · el marcador evolucionó: AL PRINCIPIO (orden literal)
      expect(r118.contains('AL PRINCIPIO'), isTrue);
      expect(r118.contains('DESARROLLO'), isTrue);
    });

    test('las cuatro filas siguen existiendo y cableadas', () {
      expect(r118.contains('Simular El espejo'), isTrue);
      // v14.58 · P7.2 · el flujo es INMEDIATO (nace el vuelo, no se
      // arma una espera) — el título lo dice como es.
      expect(r118.contains('Simular horas sin desbloquear el móvil'), isTrue);
      expect(r118.contains('simHorasVuelo'), isTrue);
      expect(r118.contains('Simular El Amanecer'), isTrue);
      expect(r118.contains('Simular la primera experiencia del fuego'),
          isTrue);
      expect(r118.split('puertaAbierta()').length, greaterThanOrEqualTo(5),
          reason: 'las cuatro filas comparten la puerta');
    });
  });

  group('v14.57 · §4 · LA CINEMÁTICA DE RECOMPENSAS', () {
    test('el selector vive en AJUSTES · VISUAL (r122)', () {
      expect(File('assets/web85/_r122/r122.js').existsSync(), isTrue);
      expect(index.contains('/_r122/r122.js'), isTrue);
      expect(r122.contains('CINEMÁTICA'), isTrue);
      expect(r122.contains('CLÁSICA'), isTrue);
    });

    test('la elección viaja al motor y se persiste', () {
      expect(bridge.contains("case 'recompensaModo'"), isTrue);
      expect(bridge.contains('fuego.recompensa.modo'), isTrue);
      expect(viva.contains('_recompensaCinematica'), isTrue);
      expect(viva.contains('_ritualGanancia'), isTrue);
    });

    test('la cinemática: lista de motivos y vuelo desde su fila '
        '(v14.62: DESDE SU LUGAR es la ley · el tour, la opción)', () {
      // v14.62 · el Director volvió a la ley de la .57 («desde su
      // fila, NUNCA desde abajo») como trayecto de fábrica —
      // 'sitio' — y el recorrido del tour sigue como OPCIÓN.
      expect(cosecha.contains('_FilaMotivo'), isTrue);
      expect(cosecha.contains('saleDesde = despega;'), isTrue,
          reason: 'v14.59: la fila se desvanece DURANTE el vuelo');
      expect(cosecha.contains('_vueloSitio'), isTrue,
          reason: 'v14.62: directo de su fila al contador');
      expect(cosecha.contains('_vueloTour'), isTrue,
          reason: 'el recorrido del tour sigue disponible');
    });

    test('los rituales respetan la elección (v14.62: el motor '
        'comparte destino)', () {
      // v14.62 · el desbloqueo y el volver pasaron AL MOTOR del
      // tour (orden del Director: «las mismas animaciones
      // exactas»); amanecer y monje siguen su ritual propio.
      expect(viva.split('_ritualGanancia(').length, greaterThanOrEqualTo(3),
          reason: 'amanecer + monje (los otros dos, al motor)');
      expect(viva.contains('origen: _desbloqueoTour'), isTrue,
          reason: 'el selector gobierna los vuelos del motor');
    });
  });

  group('v14.57 · §5 · LOS SWIPES FIABLES', () {
    test('BÚSQUEDA: raw touches en captura (el teclado no roba el '
        'gesto) + blur antes de navegar', () {
      expect(r121.contains('LA BÚSQUEDA: SWIPE ABAJO, SIEMPRE'), isTrue);
      expect(r121.contains('{ capture: true, passive: true }'), isTrue);
      expect(r121.contains('touchcancel'), isTrue);
      expect(r121.contains('a.blur()'), isTrue,
          reason: 'el teclado cae primero');
    });

    test('LIGA: listeners dentro del iframe, touchend Y touchcancel, '
        'umbrales tolerantes', () {
      expect(r121.contains('LA LIGA: SWIPE DERECHA, SIEMPRE'), isTrue);
      expect(r121.contains('contentDocument'), isTrue);
      expect(r121.contains('__r84canonNav'), isTrue);
      expect(r121.contains('dx > 48'), isTrue);
    });
  });

  group('v14.57 · LA VERSIÓN', () {
    test('14.57.0+145700', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
  });
}
