// test/forense_v1439_test.dart — LA VACUNA DEL VUELO PERFECTO.
//
// v14.39 «EL VUELO PERFECTO» — la segunda auditoría del Director,
// cerrada con leyes de arquitectura (no parches):
//
//   1 · EL DÍGITO EXACTO — el vuelo del +N apunta al DÍGITO «.n»
//       (el bloque «45/100» entero caía a la derecha: «va un poco
//       a la derecha», denuncia del Director).
//   2 · EL RELEVO INVISIBLE DE VERDAD — pagar → empujar la verdad
//       → ESPERAR al «.n» nuevo → y sólo entonces soltar el
//       rodillo. El número jamás regresa (50→45→50 murió).
//   3 · LA TARJETA VIVE EN EL SWIPE — el overlay del tour NO se
//       funde antes del gesto: se funde cuando la página real ya
//       cubrió la home (dos fases: partida → fundido).
//   4 · LA VUELTA DE LAS CUATRO — al salir del editor de LAS
//       CUATRO la casa vuelve a su hogar SOLA y la tarjeta
//       resucita: jamás se queda esperando en AJUSTES.
//   5 · EL SWIPE AL RITMO DEL FRAME — requestAnimationFrame en el
//       gesto sintético (el vsync del WebView, no el temporizador).
//   6 · EL TECLADO RESPETA — el cajón ya NO enfoca su buscador al
//       nacer (ni el riel al arrastrar): el IME no sube con el
//       swipe (sólo en la búsqueda del spotlight).
//   7 · LA FOTO SIN NEGRO — .enc-move overflow:visible: el
//       transform ya no arrastra la ventana recortada (los márgenes
//       negros del encuadre mueren; el polaroid conserva SU marco).
//   8 · LA LEY QUE NO PARPADEA — la ley del margen calla mientras
//       la foto nueva decodifica (img.complete).
//   9 · EL VACÍO VESTIDO — el editor sin foto enseña LA VENTANA
//       QUE ESPERA (montaña y sol a línea + ELEGIR FOTO), no un
//       escenario de recorte vacío que «parece roto».
//  10 · EL CLÁSICO POR DEFECTO — el borde de la llama es ELECCIÓN:
//      el trono amanece con el filete de oro (rápido) + migración
//      única para quien traía el viejo default.
//  11 · EL BORDE OPTIMIZADO — sprites de luz horneados UNA vez,
//      paths del cable y los 18 tramos cacheados, la ventana del
//      pulso cacheada y la paleta viva calculada al mudar de
//      campeón: misma llama, costo por frame desplomado.
//  12 · LA NOTIFICACIÓN ES EL RITUAL — la simulación de la
//      notificación del fuego arma el ritual completo (punto rojo
//      sangre + cinemática + vuelo + rodillo con SU rótulo), no
//      una notificación de Android con texto.
//
// Estos contratos REVIENTAN si alguien reintroduce el blanco
// corrido, la regresión del número, la tarjeta que se esconde antes
// del swipe, la vuelta a AJUSTES, el teclado ladón, el negro del
// encuadre, el parpadeo de la ley, el vacío desnudo, el borde
// lento por defecto, el pintor sin caché o la notificación plana.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();

  final bundle =
      leer('assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
  final cssR85 =
      leer('assets/web85/_next/static/chunks/51d0331947ee28d9.r85.css');
  final r99 = leer('assets/web85/_r99/r99.js');
  final r102 = leer('assets/web85/_r102/r102.js');
  final r106 = leer('assets/web85/_r106/r106.js');
  final index = leer('assets/web85/index.html');
  final pubspec = leer('pubspec.yaml');
  final tourTargets = leer('lib/screens/onboarding/tour_targets.dart');
  final bonusFlight = leer('lib/screens/onboarding/ddp_bonus_flight.dart');
  final wallFlight = leer('lib/widgets/wall_resist_flight.dart');
  final casaTour = leer('lib/casa/casa_tour.dart');
  final casaViva = leer('lib/casa/casa_viva_screen.dart');
  final amanecer = leer('lib/casa/amanecer.dart');
  final fireService = leer('lib/services/fire_service.dart');
  final bridge = leer('lib/casa/casa_bridge.dart');
  final estilo = leer('lib/liga/estilo_prefs.dart');
  final podium = leer('lib/ligareal/widgets/podium_fire.dart');
  final mainActivity =
      leer('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');

  group('v14.39 · EL VUELO PERFECTO (contratos de arquitectura)', () {
    // ════════════════════════════════════════════════════════════
    // 1 · EL DÍGITO EXACTO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 1: la llave del dígito existe y está anclada', () {
      expect(tourTargets.contains('static final GlobalKey fireDigit'),
          isTrue,
          reason: 'TourTargets.fireDigit debe existir: el blanco exacto de '
              'los vuelos del +N.');
      expect(casaTour.contains("_Ancla(TourTargets.fireDigit, zonas.fireDigit)"),
          isTrue,
          reason: 'El dígito debe estar anclado sobre el «.n» real de la '
              'casa (una ancla invisible más).');
    });

    test('CONTRATO 1b: los vuelos apuntan al DÍGITO', () {
      expect(bonusFlight.contains(
          'TourTargets.fireDigit.currentContext ??\n        TourTargets.fireNumber.currentContext'),
          isTrue,
          reason: 'El vuelo del +5 debe preferir el dígito (el bloque entero '
              '«45/100» caía a la derecha del número).');
      expect(wallFlight.contains(
          'TourTargets.fireDigit.currentContext ??\n        TourTargets.fireNumber.currentContext'),
          isTrue,
          reason: 'El vuelo del VOLVER también apunta al dígito exacto.');
      // v14.46 · el amanecer clava sus brasas en el dígito CON
      // respaldo (si las zonas murieran, el rincón canónico).
      // v14.51 · LA BRASA: el vuelo nuevo (BrasaFlight) clava sus
      // chips en el número real medido del DOM (target: destino).
      expect(casaViva.contains('target: destino'), isTrue,
          reason: 'El vuelo del amanecer clava sus brasas en el dígito '
              '(desde v14.46, con destino de respaldo: jamás mudo).');
      expect(casaViva.contains('_zonas?.fireDigit.center'), isTrue,
          reason: 'El dígito sigue siendo el blanco primero.');
    });

    // ════════════════════════════════════════════════════════════
    // 2 · EL RELEVO INVISIBLE DE VERDAD
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 2: esperarNumeroCasa vive y los commits la usan', () {
      expect(casaTour.contains('Future<void> esperarNumeroCasa('), isTrue,
          reason: 'La espera del «.n» nuevo debe existir en la casa del '
              'tour (helper público).');
      expect(bonusFlight.contains('final Future<void> Function()? pagarYConfirmar;'),
          isTrue,
          reason: 'El vuelo del +5 gana su compromiso de pago con '
              'confirmación.');
      expect(bonusFlight.contains('await widget.pagarYConfirmar!()'), isTrue,
          reason: 'El commit del +5 espera el pago Y el número antes de '
              'soltar el rodillo.');
      expect(wallFlight.contains('await esperarNumeroCasa(widget.casa,'),
          isTrue,
          reason: 'El vuelo del VOLVER espera el número nuevo antes de '
              'apagar el rodillo.');
      expect(wallFlight.contains('final WebViewController? casa;'), isTrue,
          reason: 'El vuelo del VOLVER lleva la casa consigo.');
    });

    test('CONTRATO 2b: la casa paga con relevo (bautismo + amanecer)', () {
      expect(casaViva.contains('Future<void> _pagarBienvenidoConRelevo()'),
          isTrue,
          reason: 'El pago del +5 del tour vive en la casa dueña.');
      expect(casaViva.contains('pagarBienvenido: _pagarBienvenidoConRelevo'),
          isTrue,
          reason: 'El host del tour recibe el compromiso del relevo.');
      expect(casaViva.contains('_cerrarAmanecerConRelevo'), isTrue,
          reason: 'El amanecer también cierra con relevo: la cinemática no '
              'se retira hasta que el número real dice el total.');
    });

    // ════════════════════════════════════════════════════════════
    // 3 · LA TARJETA VIVE EN EL SWIPE
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 3: dos fases — el gesto va con la tarjeta viva', () {
      expect(casaTour.contains('bool _gestoEnCurso = false;'), isTrue,
          reason: 'El estado del gesto en curso debe existir.');
      expect(casaTour.contains(
          'opacity: _paginaRealAbierta ? 0.0 : 1.0'), isTrue,
          reason: 'La opacidad sólo responde a la PÁGINA REAL abierta '
              '(jamás al gesto).');
      expect(casaTour.contains('ignoring: _paginaRealAbierta || _gestoEnCurso'),
          isTrue,
          reason: 'Durante el gesto los toques se sueltan, pero la tarjeta '
              'permanece VISIBLE.');
      expect(casaTour.contains('Future<bool> _esperarPartida()'), isTrue,
          reason: 'La fase de partida debe existir (fundir SÓLO cuando la '
              'página real cubre la home).');
    });

    // ════════════════════════════════════════════════════════════
    // 4 · LA VUELTA DE LAS CUATRO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 4: el tour vela el editor y vuelve a casa', () {
      expect(casaTour.contains('Future<bool> _editorCuatroAbierto()'), isTrue,
          reason: 'El tour debe poder preguntar si LAS CUATRO siguen '
              'abiertas.');
      expect(casaTour.contains('__fuegoGoHome&&window.__fuegoGoHome()'),
          isTrue,
          reason: 'Al cerrarse el editor, la casa vuelve a su hogar SOLA '
              '(jamás se queda en AJUSTES esperando).');
    });

    // ════════════════════════════════════════════════════════════
    // 5 · EL SWIPE AL RITMO DEL FRAME
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 5: el gesto sintético cabalga el vsync', () {
      expect(casaTour.contains('requestAnimationFrame(paso)'), isTrue,
          reason: 'El swipe sintético debe usar requestAnimationFrame (el '
              'ritmo del frame), no setInterval.');
      expect(casaTour.contains('var iv=setInterval(function(){'), isFalse,
          reason: 'El setInterval del gesto murió: era el tirón.');
    });

    // ════════════════════════════════════════════════════════════
    // 6 · EL TECLADO RESPETA
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 6: el cajón no roba el foco al nacer', () {
      // v14.41 · ENMENDADO por orden nueva del Director: «cuando
      // abres el cajón de apps, automáticamente se te abra el
      // teclado, MENOS en el tour spotlight». La ley del autofoco
      // RESUCITA con la bandera del tour como única excepción.
      expect(r99.contains('focoCajon'), isTrue,
          reason: 'v14.41: el teclado abre la puerta del cajón.');
      expect(r99.contains('__fuegoTourVivo'), isTrue,
          reason: 'v14.41: mientras el tour spotlight vive, el foco calla.');
    });

    test('CONTRATO 6b: el riel del cajón tampoco enfoca', () {
      expect(
          bundle.contains(
              "__fs&&document.activeElement!==__fs&&__fs.focus({preventScroll:true})"),
          isFalse,
          reason: 'El foco robado del riel (arrastrar el alfabeto) murió: '
              'el IME no sube al deslizar.');
    });

    // ════════════════════════════════════════════════════════════
    // 7 · LA FOTO SIN NEGRO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 7: la ventana ya no viaja con el transform', () {
      expect(
          cssR85.contains(
              '.enc-move{will-change:transform;position:absolute;inset:0;overflow:visible}'),
          isTrue,
          reason: 'overflow:visible en .enc-move: el transform del pan ya '
              'no arrastra la ventana recortada (los márgenes negros '
              'morirían otra vez).');
      expect(
          cssR85.contains(
              '.anchor-mat.polaroid .enc-move,.fp-mat.polaroid .enc-move{overflow:hidden}'),
          isTrue,
          reason: 'El polaroid conserva SU ventana de papel: la foto vive '
              'dentro de su marco (inset 5% 7.5% 22%).');
    });

    // ════════════════════════════════════════════════════════════
    // 8 · LA LEY QUE NO PARPADEA
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 8: la ley del margen espera a la foto', () {
      expect(r102.contains('if (!img.complete) return;'), isTrue,
          reason: 'Mientras la foto nueva decodifica, la ley calla: pelear '
              'contra React con la geometría a medio mudar era el '
              'parpadeo.');
    });

    // ════════════════════════════════════════════════════════════
    // 9 · EL VACÍO VESTIDO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 9: el vacío descansa (r107 murió por orden nueva)', () {
      // v14.44 · ORDEN NUEVA del Director: «quita las cosas que has
      // puesto de "sin foto" en el encuadre de las fotos y cuando
      // eliges foto… que se vea y funcione como en versiones
      // anteriores (como pasaba en la 14.37, que no tenía esas
      // añadiduras)». La ruta r107 entera (SIN FOTO, ELEGIR FOTO, el
      // gesto vestido del editor) murió: el editor es el de la .37.
      expect(File('$raiz/assets/web85/_r107').existsSync(), isFalse,
          reason: 'La ruta r107 no existe (las añadiduras murieron).');
      expect(index.contains('/_r107/'), isFalse,
          reason: 'Ni su css, ni su js, ni su comentario en el index.');
      expect(pubspec.contains('assets/web85/_r107'), isFalse,
          reason: 'Ni su entrada en el pubspec (fuera del APK).');
    });

    // ════════════════════════════════════════════════════════════
    // 10 · EL CLÁSICO POR DEFECTO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 10: el trono amanece clásico + migración única', () {
      expect(estilo.contains("this.border = 'classic',"), isTrue,
          reason: 'El default del borde es el CLÁSICO (el filete de oro '
              'rápido): la llama es ELECCIÓN.');
      expect(estilo.contains("'fuego.v1439.borde'"), isTrue,
          reason: 'La migración única (sello) debe existir: quien traía el '
              'viejo default amanece clásico; quien lo ELIGE, queda '
              'sellado.');
    });

    // ════════════════════════════════════════════════════════════
    // 11 · EL BORDE OPTIMIZADO
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 11: sprites de luz + paths cacheados + paleta viva', () {
      expect(podium.contains('static final Map<int, ui.Image> _sprites'),
          isTrue,
          reason: 'El almacén de sprites de luz debe existir: cada color '
              'hornea su radial UNA vez (cero creaciones de shader por '
              'frame).');
      expect(podium.contains('ui.Path? cablePath;'), isTrue,
          reason: 'El cable (el lazo de 5 capas) vive horneado.');
      expect(podium.contains('List<ui.Path>? segPaths;'), isTrue,
          reason: 'Los 18 tramos que respiran viven horneados.');
      expect(podium.contains('int surgeIdx = -999999;'), isTrue,
          reason: 'La ventana del pulso se cachea por casilla.');
      expect(podium.contains('double palKey = -1;'), isTrue,
          reason: 'La paleta viva se calcula UNA vez por campeón/día.');
      expect(podium.contains('d.cablePath = cable;'), isTrue,
          reason: 'El horneado de paths se ejecuta al reconstruir el '
              'cajón.');
    });

    // ════════════════════════════════════════════════════════════
    // 12 · LA NOTIFICACIÓN ES EL RITUAL
    // ════════════════════════════════════════════════════════════
    test('CONTRATO 12: la simulación arma el ritual completo', () {
      // v14.58 · P7.1 · la firma ganó la bandera sim (teatro
      // aislado: a los 90 s la verdad vuelve, nada se cobra).
      expect(fireService.contains('void forzarAmanecerNotificacion({bool sim = false})'),
          isTrue,
          reason: 'El motor congela la cosecha del día de ejemplo y enciende '
              'el punto de sangre.');
      expect(bridge.contains('fire.forzarAmanecerNotificacion(sim: sim);'), isTrue,
          reason: 'La fila r106 arma EL RITUAL (no una notificación de '
              'texto).');
      expect(bridge.contains('_simulaChannel'), isFalse,
          reason: 'El canal nativo de la simulación murió: cero '
              'notificaciones planas de Android.');
      expect(mainActivity.contains('"simularNotifFuego" -> {'), isFalse,
          reason: 'El caso nativo muerto no puede volver.');
      expect(fireService.contains("titulo: 'EL FUEGO DEL DÍA'"), isTrue,
          reason: 'El ritual de la simulación estrena SU rótulo.');
      expect(amanecer.contains('final String? titulo;'), isTrue,
          reason: 'La cosecha lleva su título propio.');
      expect(bridge.contains('__fuegoGoHome&&window.__fuegoGoHome()'),
          isTrue,
          reason: 'La casa vuelve a su hogar para que el Director VEA nacer '
              'la gota roja.');
    });

    test('CONTRATO 12b: la fila r106 sigue sellada TEMPORAL', () {
      expect(r106.contains('TEMPORAL'), isTrue,
          reason: 'La fila de la simulación debe seguir marcada TEMPORAL '
              '(se quita con una orden).');
      expect(r106.contains("t:'simularFuego'"), isTrue,
          reason: 'El canal del telar sigue siendo {t: simularFuego}.');
    });
  });
}
