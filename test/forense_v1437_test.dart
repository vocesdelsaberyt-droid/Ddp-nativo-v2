// test/forense_v1437_test.dart — LA VACUNA DEL 5º BLANCO.
//
// v14.37 «LA CASA YA ESPERA» — el 5º reporte de la pantalla blanca
// tras «Su solución» (fase CORONA) cerró el caso para siempre con
// tres leyes de arquitectura, no con más parches:
//
//   1 · LA CASA MONTADA BAJO LA CORONA — el patrón CasaConBautismo
//       (el de EL ENEMIGO y EL PACTO) llega a la corona: el WebView
//       arranca, carga y PINTA mientras el Director lee. La primera
//       adjunta de textura YA NO ocurre en la transición corona→casa
//       (el instante exacto del bug TLHC de HyperOS).
//   2 · LA CORONA SE FUNDE — _goTour no empuja ruta nueva: la UI
//       opaca se desvanece (260 ms) revelando la casa ya pintada.
//       Solo el respaldo (reanudación sin casa) conserva el push.
//   3 · EL VELO PACIENTE — onPageFinished ya NO alza el velo: la
//       brasa calla solo cuando '.home-wrap' existe de verdad en el
//       DOM (20 latidos de 300 ms, techo 6 s).
//
// Estos 6 contratos de fuente REVIENTAN si alguien reintroduce el
// WebView-en-la-transición, el velo impaciente o la casa que renace
// al armar el tour. Son la lápida del bug: que no resucite.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Los dos órganos de la cirugía, leídos como fuente.
  final onboarding =
      File('lib/screens/onboarding/ddp_onboarding_screen.dart')
          .readAsStringSync();
  final casa = File('lib/casa/casa_viva_screen.dart').readAsStringSync();

  group('v14.37 · LA CASA YA ESPERA (contratos de arquitectura)', () {
    // ════════════════════════════════════════════════════════════
    // 1 · LA CASA MONTADA BAJO LA CORONA
    // ════════════════════════════════════════════════════════════
    test(
        'CONTRATO 1: _goCorona monta la casa debajo (setState con _casaMontada)',
        () {
      expect(onboarding.contains('_casaMontada'), isTrue,
          reason: 'El campo _casaMontada debe existir: sin él la corona '
              'no puede montar la casa debajo y el bug TLHC regresa.');
      // _goCorona monta la casa EN el setState de la fase corona.
      final goCorona = _cuerpo(onboarding, 'Future<void> _goCorona() async');
      expect(goCorona, isNotNull,
          reason: '_goCorona debe existir (la coronación existe desde v6).');
      expect(goCorona!.contains('_casaMontada = true'), isTrue,
          reason: '_goCorona DEBE montar la casa (setState con '
              '_casaMontada = true). Si se quita, el WebView nace en la '
              'transición otra vez: 5º blanco.');
    });

    test(
        'CONTRATO 2: el Stack del build monta la casa DEBAJO y la UI opaca ENCIMA '
        '(llave estable ValueKey casa-espera)',
        () {
      expect(onboarding.contains("ValueKey('casa-espera')"), isTrue,
          reason: 'La casa bajo la corona necesita llave ESTABLE: sin '
              'ValueKey el elemento puede renacer al fundirse la corona y '
              'la textura se re-adjunta en la transición (el bug).');
      // La casa se monta ANTES que el Scaffold opaco en el Stack.
      final stackIdx = onboarding.indexOf('return Stack(');
      final casaIdx = onboarding.indexOf('_buildCasa()');
      final scaffoldIdx = onboarding.indexOf('child: Scaffold(');
      expect(stackIdx, greaterThanOrEqualTo(0),
          reason: 'El build del onboarding debe ser un Stack: casa debajo, '
              'UI del bautismo encima.');
      expect(casaIdx, greaterThan(0));
      expect(scaffoldIdx, greaterThan(casaIdx),
          reason: 'El Scaffold opaco de la corona debe pintarse DESPUÉS '
              '(encima) de la casa que espera debajo.');
      // El tour solo se arma tras el fundido: la casa recibe
      // tourModo null → bautismo sin renacer.
      expect(
          onboarding.contains(
              'tourModo: _tourArmado ? CasaTourModo.bautismo : null'),
          isTrue,
          reason: 'La casa nace con tourModo null (solo carga y pinta); el '
              'tour se arma al acabar el fundido, nunca antes — ninguna '
              'tarjeta corre a ciegas bajo la corona.');
    });

    // ════════════════════════════════════════════════════════════
    // 2 · LA CORONA SE FUNDE, NO EMPUJA
    // ════════════════════════════════════════════════════════════
    test(
        'CONTRATO 3: _goTour FUNDE la corona (AnimatedOpacity 260 ms) y el '
        'pushAndRemoveUntil SOLO vive en el respaldo',
        () {
      final goTour = _cuerpo(onboarding, 'Future<void> _goTour() async');
      expect(goTour, isNotNull);
      // El fundido existe.
      expect(onboarding.contains('AnimatedOpacity'), isTrue,
          reason: 'La corona se funde con AnimatedOpacity — sin fundido '
              'no hay revelado suave de la casa.');
      expect(onboarding.contains('_coronaFunda = false'), isTrue,
          reason: '_goTour debe apagar la corona (_coronaFunda = false), '
              'no empujar una ruta nueva.');
      expect(onboarding.contains('Duration(milliseconds: 260)'), isTrue,
          reason: 'El fundido dura 260 ms: seda, no telón.');
      // El push viejo SOLO puede existir tras el guardián del respaldo.
      expect(goTour!.contains('if (!_casaMontada)'), isTrue,
          reason: 'El pushAndRemoveUntil de _goTour solo puede vivir '
              'TRAS el respaldo if (!_casaMontada) — la reanudación sin '
              'casa. En el camino feliz la corona se FUNDE.');
      final guardIdx = goTour.indexOf('if (!_casaMontada)');
      final pushIdx = goTour.indexOf('pushAndRemoveUntil');
      expect(pushIdx, greaterThan(guardIdx),
          reason: 'El pushAndRemoveUntil debe ir DESPUÉS del guardián '
              '!_casaMontada: si va antes (camino feliz), el WebView nace '
              'en la transición y el 5º blanco resucita.');
    });

    // ════════════════════════════════════════════════════════════
    // 3 · EL VELO PACIENTE + LA TEXTURA TEMPRANA
    // ════════════════════════════════════════════════════════════
    test(
        'CONTRATO 4: onPageFinished llama a _confirmarPrimerPaint (el velo '
        'impaciente está MUERTO)',
        () {
      final onPage = _cuerpo(casa, 'onPageFinished: (_) {');
      expect(onPage, isNotNull);
      expect(onPage!.contains('_confirmarPrimerPaint()'), isTrue,
          reason: 'onPageFinished debe INICIAR la confirmación del paint, '
              'no alzar el velo directamente.');
      expect(
          onPage.contains('setState(() => _ready = true)'),
          isFalse,
          reason: 'EL VELO IMPACIENTE ESTÁ PROHIBIDO: alzar el velo en el '
              'mismo onPageFinished enseñaba el body desnudo (el blanco '
              'tras «Su solución»). La confirmación de .home-wrap es la '
              'única vía.');
    });

    test(
        'CONTRATO 5: la confirmación espera .home-wrap (20 latidos x 300 ms, techo 6 s)',
        () {
      final confirm = _cuerpo(casa, 'Future<void> _confirmarPrimerPaint() async');
      expect(confirm, isNotNull,
          reason: 'El método _confirmarPrimerPaint debe existir: es el '
              'corazón del velo paciente.');
      expect(confirm!.contains(".home-wrap"), isTrue,
          reason: 'La confirmación busca .home-wrap en el DOM — la señal '
              'de que la casa PINTÓ de verdad.');
      expect(confirm.contains('Duration(milliseconds: 300)'), isTrue,
          reason: 'Cada latido espera 300 ms.');
      expect(confirm.contains('latido <= 20'), isTrue,
          reason: 'Máximo 20 latidos (techo ~6 s): la casa nunca queda '
              'atrapada esperando para siempre — el guardián v13.1 sigue '
              'de guardia.');
    });

    test(
        'CONTRATO 6: el WebViewWidget se monta con el CONTROLADOR, no tras el '
        'velo — y el tour LLEGA sin renacer (didUpdateWidget)',
        () {
      // La vieja condición del bug: la textura se adjuntaba EXACTO
      // en la transición (_ready && _controller != null).
      expect(casa.contains('body: _ready && _controller != null'), isFalse,
          reason: 'PROHIBIDO montar el WebViewWidget tras el velo '
              '(`_ready && _controller != null`): la primera adjunta de '
              'textura ocurría en el cambio de pantalla — el instante '
              'exacto del bug TLHC de HyperOS. El WebView se monta con '
              'el controlador (temprano, bajo corona o velo).');
      expect(casa.contains('if (_controller != null)'), isTrue,
          reason: 'El WebViewWidget se monta en cuanto existe el '
              'controlador: textura adjunta y PINTANDO desde el primer '
              'latido, cubierta por el velo paciente.');
      // El velo ahora CUBRE (encima), no reemplaza.
      final veloIdx = casa.lastIndexOf('if (!_ready)');
      final webviewIdx = casa.indexOf('WebViewWidget(controller:');
      expect(veloIdx, greaterThan(webviewIdx),
          reason: 'El velo paciente vive ENCIMA del WebView en el Stack '
              '(último hijo): lo cubre hasta el paint confirmado.');
      // El tour llega a la casa viva SIN renacerla.
      final didUpdate = _cuerpo(casa, 'didUpdateWidget');
      expect(didUpdate, isNotNull,
          reason: 'didUpdateWidget debe existir: sin él, el tour '
              '(tourModo null → bautismo tras el fundido) es IGNORADO — '
              'el initState solo lee el parámetro una vez.');
      expect(didUpdate!.contains('_tourModo = widget.tourModo'), isTrue,
          reason: 'didUpdateWidget propaga el tour que llega: la MISMA '
              'casa (mismo controlador, misma textura) recibe al tour '
              'encima. La casa NO renace al armarlo.');
    });
  });
}

/// Extrae el cuerpo completo de un método/función por su firma
/// (balance de llaves, cadenas y comentarios al vuelo).
String? _cuerpo(String fuente, String firma) {
  final i = fuente.indexOf(firma);
  if (i < 0) return null;
  var prof = 0;
  var empezado = false;
  var j = i;
  while (j < fuente.length) {
    final ch = fuente[j];
    if (ch == '{') {
      prof++;
      empezado = true;
    } else if (ch == '}') {
      prof--;
      if (empezado && prof == 0) return fuente.substring(i, j + 1);
    }
    j++;
  }
  return fuente.substring(i);
}
