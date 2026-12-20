// test/forense_v1438_test.dart — LA VACUNA DE LA CASA DEL TIRÓN.
//
// v14.38 «LA CASA DEL TIRÓN» — la auditoría entera del Director,
// cerrada con leyes de arquitectura (no parches):
//
//   1 · LA FOTO ENTERA VUELVE — el editor recupera su segmentado
//       FOTO ENTERA · ENCUADRE (retirado de raíz en v14.31 por error)
//       y la home honra el modo (la foto vive a SU ratio).
//   2 · LA PINZA PERSISTE — al soltar la pinza sobre la foto de la
//       home, el encuadre se commitea (photoZoom + photoOffset),
//       como en las versiones anteriores del launcher.
//   3 · LA RACHA NACE APAGADA — showStreak false por defecto +
//       migración única por instalación (sello fuego.v1438.racha).
//   4 · EL SPOTLIGHT QUE ABRAZA — el agujero del tour ES el rect
//       real del elemento (la foto visible con SU ratio, el reloj
//       SIN el día), no un tamaño fijo superpuesto.
//   5 · LA PRIMERA TARJETA NACE CON SU ANIMACIÓN — el overlay se
//       MONTA cuando el tour arranca (jamás escondido bajo
//       Visibility): su entrada premium corre VISIBLE.
//   6 · EL PROXY EXACTO — el rodillo pinta en el rect real del
//       «.n» con SU fontSize y SU color computados; el número real
//       se oculta por JS mientras rueda (sin cajas negras).
//   7 · LAS CUATRO POR SU PUERTA — deep-link __FuegoNav('favEditor')
//       + el tour NO roba el botón atrás de la página abierta +
//       re-medición de anclas tras cada vuelto.
//   8 · LA CASA DEL TIRÓN — la casa nace bajo la CEREMONIA y la
//       corona JAMÁS se funde sin pintura confirmada (callback
//       onPrimeraPintura, techo 8 s).
//   9 · EL PODIO A LA CADENCIA DEL CANON — 30 fps con dt real
//       (misma llama, mitad de coste).
//  10 · LA SIMULACIÓN TEMPORAL — la fila de AJUSTES · FUNCIONES y
//       su cadena r106 → bridge → MainActivity, marcada TEMPORAL.
//
// Estos contratos de fuente REVIENTAN si alguien reintroduce el
// segmentado muerto, la pinza lupa, el spotlight de tamaño fijo,
// la tarjeta sin animación, el proxy con caja negra, el atrás
// robado, la corona impaciente, el podio a 60 o la simulación
// sin su sello temporal.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();

  final bundle = leer(
      'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
  final cssR85 = leer('_next'.replaceFirst(
      '_next', 'assets/web85/_next/static/chunks/51d0331947ee28d9.r85.css'));
  final telar = leer('assets/web85/__telar.js');
  final index = leer('assets/web85/index.html');
  final tourTargets = leer('lib/screens/onboarding/tour_targets.dart');
  final overlay = leer('lib/screens/onboarding/ddp_tour_overlay.dart');
  final casaTour = leer('lib/casa/casa_tour.dart');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final onboarding =
      leer('lib/screens/onboarding/ddp_onboarding_screen.dart');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final podium = leer('lib/ligareal/widgets/podium_fire.dart');
  final mainActivity =
      leer('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');

  group('v14.38 · LA CASA DEL TIRÓN (contratos de arquitectura)', () {
    // ════════════════════════════════════════════════════════════
    // 1 · LA FOTO ENTERA VUELVE
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 1: el segmentado FOTO ENTERA vive en el editor', () {
      expect(bundle.contains('var esEntera = "entera" === moD'), isTrue,
          reason: 'esEntera debe VIVIR del modo (moD), no estar clavado a '
              'false — si vuelve !1, la FOTO ENTERA muere otra vez.');
      expect(bundle.contains('children: \'FOTO ENTERA\''), isTrue,
          reason: 'El botón FOTO ENTERA debe existir en el segmentado.');
      expect(bundle.contains('onClick: peModoEntera'), isTrue,
          reason: 'El botón FOTO ENTERA se cablea a peModoEntera (la '
              'función que ya vivía en el bundle).');
      expect(bundle.contains('(0,s.useState)(e.photoMode||"encuadre")'),
          isTrue,
          reason: 'El modo inicial del editor nace del photoMode guardado: '
              'una foto ENTERA abre en ENTERA.');
    });

    test('CONTRATO 1b: la home honra el modo (peFM revive) + el CSS', () {
      expect(bundle.contains('peFM="entera"===e.photoMode'), isTrue,
          reason: 'La home debe vestir la foto entera a SU ratio '
              '(peFM desde photoMode) — si vuelve !1, guardar en ENTERA '
              'no cambia nada en la home.');
      expect(cssR85.contains('.pe2-modo.on'), isTrue,
          reason: 'El CSS del segmentado (.pe2-modo) debe existir: sin él '
              'los botones del modo nacen desnudos.');
    });

    // ════════════════════════════════════════════════════════════
    // 2 · LA PINZA PERSISTE
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 2: la pinza commitea el encuadre al soltar', () {
      expect(
          bundle.contains(
              't({photoZoom:+ed.s.toFixed(3),photoOffset:{fx:+ed.fx.toFixed(4),fy:+ed.fy.toFixed(4)}'),
          isTrue,
          reason: 'Al soltar la pinza con zoom, el encuadre viaja al estado '
              '(photoZoom + photoOffset): sin el commit, la pinza vuelve a '
              'ser la lupa que «no va bien».');
    });

    // ════════════════════════════════════════════════════════════
    // 3 · LA RACHA NACE APAGADA
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 3: showStreak false por defecto + migración única', () {
      expect(bundle.contains('showStreak:!1/*v14.38:la racha nace apagada*/'),
          isTrue,
          reason: 'El default del estado debe ser showStreak:false.');
      expect(bundle.contains('phraseRest:"velo",showStreak:!1/*v14.38*/'),
          isTrue,
          reason: 'RESTAURAR también la deja apagada.');
      expect(telar.contains("'fuego.v1438.racha'"), isTrue,
          reason: 'La migración única (sello en localStorage) debe existir '
              'en el telar: los móviles que venían con true la apagan una '
              'sola vez.');
    });

    // ════════════════════════════════════════════════════════════
    // 4 · EL SPOTLIGHT QUE ABRAZA
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 4: foto y reloj con spotFit + el overlay lo resuelve',
        () {
      expect(tourTargets.contains('final bool spotFit;'), isTrue,
          reason: 'TourStep.spotFit debe existir.');
      final pasoFoto = tourTargets.indexOf("title: 'SU IMAGEN MOTIVADORA'");
      final segFoto = tourTargets.substring(pasoFoto, pasoFoto + 900);
      expect(segFoto.contains('spotFit: true'), isTrue,
          reason: 'El paso de la IMAGEN usa fit (el rect real de la foto).');
      final pasoReloj = tourTargets.indexOf("title: 'EL RELOJ'");
      final segReloj = tourTargets.substring(pasoReloj, pasoReloj + 900);
      expect(segReloj.contains('spotFit: true'), isTrue,
          reason: 'El paso del RELOJ usa fit (solo la hora, sin el día).');
      expect(overlay.contains('Rect? _rectOf(GlobalKey key)'), isTrue,
          reason: 'El overlay mide el RECT COMPLETO del ancla.');
      expect(overlay.contains('fitHole'), isTrue,
          reason: 'La rama del fit debe resolver el agujero con el rect.');
    });

    // ════════════════════════════════════════════════════════════
    // 5 · LA PRIMERA TARJETA NACE CON SU ANIMACIÓN
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 5: el overlay se MONTA al arrancar (sin Visibility)',
        () {
      // El build del HOST (el que sostiene el overlay), no el de las
      // cajas auxiliares: se busca dentro de la clase _CasaTourHostState.
      final iHost = casaTour.indexOf('class _CasaTourHostState');
      expect(iHost, greaterThan(0),
          reason: 'La clase del host debe existir.');
      final srcHost = casaTour.substring(iHost);
      final buildHost = _cuerpo(srcHost, 'Widget build(BuildContext context)');
      expect(buildHost, isNotNull);
      // La Visibility con maintainState del tour HA MUERTO.
      expect(buildHost!.contains('maintainState: true'), isFalse,
          reason: 'El overlay del tour NO puede vivir escondido bajo una '
              'Visibility: su animación de entrada corría a ciegas y la '
              'primera tarjeta «aparecía ya puesta».');
      expect(buildHost.contains('if (_tourActivo)'), isTrue,
          reason: 'El overlay se monta cuando el tour arranca.');
      expect(buildHost.contains('AnimatedOpacity'), isTrue,
          reason: 'El fundido de 180 ms al abrir/cerrar páginas reales.');
    });

    // ════════════════════════════════════════════════════════════
    // 6 · EL PROXY EXACTO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 6: el rodillo ES el número (rect y estilo medidos)', () {
      expect(casaTour.contains('final double nSize;'), isTrue,
          reason: 'CasaZonas lleva el fontSize computado del «.n».');
      expect(casaTour.contains('final Color nColor;'), isTrue,
          reason: 'CasaZonas lleva el color computado del «.n».');
      expect(casaTour.contains('digito.inflate'), isFalse,
          reason: 'PROHIBIDO inflar el rect del proxy: el rodillo pinta en '
              'el rect EXACTO del número.');
      expect(casaTour.contains('ColoredBox'), isFalse,
          reason: 'PROHIBIDA la caja negra del proxy: tapaba el fuego y el '
              'número «cambiaba de sitio».');
      expect(
          casaTour.contains(
              "n.style.visibility='\${ocultar ? 'hidden' : ''}'"),
          isTrue,
          reason: 'El «.n» real se oculta por JS mientras rueda.');
      expect(
          casaTour.contains(
              "r('.home-anchor .anchor-photo[class*=\"fx-\"]')"),
          isTrue,
          reason: 'La FOTO VISIBLE (con marco fx-*) es la que se mide — la '
              'sonda invisible ya no engaña al spotlight.');
    });

    // ════════════════════════════════════════════════════════════
    // 7 · LAS CUATRO POR SU PUERTA
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 7: deep-link + atrás de quien lo merece + re-medición',
        () {
      expect(telar.contains("favEditor: 'Las cuatro'"), isTrue,
          reason: '__FuegoNav sabe abrir el editor de LAS CUATRO.');
      expect(casaTour.contains("_abrirPorNav('favEditor')"), isTrue,
          reason: 'El CTA de LAS CUATRO usa la puerta del telar primero.');
      expect(overlay.contains('final bool absorbBack;'), isTrue,
          reason: 'El overlay tiene el absorbBack: con una página real '
              'abierta, el atrás es de la casa.');
      expect(overlay.contains('if (!widget.absorbBack) return;'), isTrue,
          reason: 'El PopScope del tour NO reacciona al atrás ajeno.');
      expect(casaTour.contains('_remedirZonas'), isTrue,
          reason: 'Las anclas se re-miden tras cada vuelto (foto nueva, '
              'cuatro elegidas, páginas reales).');
    });

    // ════════════════════════════════════════════════════════════
    // 8 · LA CASA DEL TIRÓN
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 8: la casa nace bajo la ceremonia y la corona espera',
        () {
      final goCeremony = _cuerpo(onboarding, 'void _goCeremony()');
      expect(goCeremony, isNotNull);
      expect(goCeremony!.contains('_casaMontada = true'), isTrue,
          reason: 'La casa nace bajo la CEREMONIA (le da minutos para '
              'pintar antes de la corona).');
      expect(onboarding.contains('_esperarCasaPintada'), isTrue,
          reason: 'La corona ESPERA el paint antes de fundirse (techo 8 s): '
              'jamás negro entre «Su solución» y la casa.');
      expect(onboarding.contains('onPrimeraPintura: _casaPintadaCb'), isTrue,
          reason: 'El callback de pintura viaja a la CasaVivaScreen.');
      expect(casaViva.contains('final VoidCallback? onPrimeraPintura;'),
          isTrue,
          reason: 'CasaVivaScreen declara onPrimeraPintura.');
      expect(
          casaViva.contains('widget.onPrimeraPintura?.call();'), isTrue,
          reason: 'El paint confirmado dispara el callback.');
    });

    // ════════════════════════════════════════════════════════════
    // 9 · EL PODIO A LA CADENCIA DEL CANON
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 9: 30 fps con dt real', () {
      expect(podium.contains('class _CadenciaCanon'), isTrue,
          reason: 'La cadencia del canon (30 fps) debe existir.');
      // v14.56 · EL OÍDO DEL RASTER — con el borde frenado por el
      // FrameTiming real, la cadencia respira a 50 ms (20 fps):
      // misma luz, cero robo al gesto (33 ms en plenitud).
      expect(podium.contains('PodiumFireOidoRaster.activo ? 50 : 33'),
          isTrue,
          reason: 'La cadencia adaptativa del raster (33/50 ms).');
      expect(podium.contains('super(repaint: _cadenciaCanon)'), isTrue,
          reason: 'El pintor del fuego del podio escucha la CADENCIA, no '
              'el motor a 60 fps.');
      expect(podium.contains('d.lastNow'), isTrue,
          reason: 'El dt de la simulación es el tiempo REAL transcurrido '
              '(nada en cámara lenta).');
    });

    // ════════════════════════════════════════════════════════════
    // 10 · LA SIMULACIÓN TEMPORAL
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 10: la cadena de la simulación, completa y sellada',
        () {
      expect(File('$raiz/assets/web85/_r106/r106.js').existsSync(), isTrue,
          reason: 'La ley r106 (la fila de FUNCIONES) debe existir.');
      expect(index.contains('/_r106/r106.js'), isTrue,
          reason: 'r106 viaja en el index.html.');
      expect(bridge.contains("case 'simularFuego':"), isTrue,
          reason: 'El bridge entiende el mensaje del telar.');
      // v14.39 · LA CADENA EVOLUCIONÓ — la simulación ya no es una
      // notificación de Android con texto: ES EL RITUAL (punto rojo
      // + cinemática + vuelo + rodillo). El eslabón nativo murió.
      expect(
          mainActivity.contains('"simularNotifFuego" ->'), isFalse,
          reason: 'v14.39: MainActivity ya NO publica la notificación '
              'simulada — vive como el ritual del amanecer.');
      expect(bridge.contains('forzarAmanecerNotificacion'), isTrue,
          reason: 'v14.39: el bridge arma EL RITUAL de verdad.');
      // El sello TEMPORAL en los eslabones vivos (fácil de quitar).
      expect(bridge.contains('TEMPORAL'), isTrue);
      expect(
          File('$raiz/assets/web85/_r106/r106.js')
              .readAsStringSync()
              .contains('TEMPORAL'),
          isTrue);
    });
  });
}

/// El cuerpo de una función hasta su llave de cierre (heurística de
/// la vacuna v1437: la indentación de la firma).
String? _cuerpo(String src, String firma) {
  final i = src.indexOf(firma);
  if (i < 0) return null;
  final j = src.indexOf('{', i + firma.length);
  if (j < 0) return null;
  var depth = 0;
  for (var k = j; k < src.length; k++) {
    final c = src[k];
    if (c == '{') depth++;
    if (c == '}') {
      depth--;
      if (depth == 0) return src.substring(j, k + 1);
    }
  }
  return null;
}
