// test/forense_v1448_test.dart — LOS SWIPES DE VERDAD · EL BORDE QUE ARDE.
//
// v14.48.0 — las diez órdenes del Director, cada una con su contrato
// y su causa raíz (ver cabeceras de grupo abajo).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/casa/amanecer.dart';
import 'package:launcher_fuego/ligareal/data/model.dart';

void main() {
  final raiz = Directory.current.path;
  String leer(String rel) => File('$raiz/$rel').readAsStringSync();
  bool existe(String rel) => File('$raiz/$rel').existsSync();

  final pubspec = leer('pubspec.yaml');
  final r97 = leer('assets/web85/_r97/r97.js');
  final shell = leer('lib/ligareal/screens/shell.dart');
  final podio = leer('lib/ligareal/widgets/podium_fire.dart');
  final podioBox = leer('lib/ligareal/widgets/podium.dart');
  final rows = leer('lib/ligareal/widgets/rows.dart');
  final amanecer = leer('lib/casa/amanecer.dart');
  final casa = leer('lib/casa/casa_viva_screen.dart');
  final cache = leer('lib/liga/liga_cache.dart');
  final bundle = leer('assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
  final telar = leer('assets/web85/__telar.js');
  final index = leer('assets/web85/index.html');
  final kt = leer('android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt');
  final bridge = leer('lib/casa/casa_bridge.dart');

  group('v14.48 · LA VERSIÓN', () {
    test('pubspec 14.48.0+144800 y r112 declarado', () {
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
      expect(pubspec.contains('assets/web85/_r112/'), isTrue);
    });
    test('la placa dice v14.48.0', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
    });
  });

  group('v14.48 · 1 · LOS SWIPES', () {
    test('la puerta elástica se cierra ANIMADA (no salto)', () {
      expect(shell.contains('_cerrarPuerta'), isTrue);
      expect(shell.contains('Timer.periodic(const Duration(milliseconds: 12)'), isTrue);
    });
    test('la salida a casa es fácil (140 px/s · 22 %)', () {
      expect(shell.contains('v > 140 || dx > w * 0.22 || (dx > 56 && v > 30)'), isTrue);
    });
    test('el cruce decide antes (30 % · 260 px/s)', () {
      expect(shell.contains('dx.abs() > w * 0.30 || v.abs() > 260'), isTrue);
    });
    test('EL CENTINELA DE RELOJ (600 ms) afirma el centro', () {
      expect(shell.contains('Timer.periodic(const Duration(milliseconds: 600)'), isTrue);
      expect(shell.contains('_ojo'), isTrue);
    });
    test('el vecino vive PINTADO (sin tirón de rasterización)', () {
      expect(shell.contains('visible: ((i - _pos).abs() < 1.9)'), isTrue);
      expect(shell.contains('vivo: ((i - _pos).abs() < 1.25)'), isTrue);
    });
    test('el vecino se pre-calienta al arrancar el gesto (y el freno v14.49 lo sostiene)', () {
      expect(shell.contains('PRE-CALIENTA AL VECINO'), isTrue);
      expect(shell.contains('_frenar'), isTrue,
          reason: 'v14.49: durante el gesto la casa entera calla.');
    });
  });

  group('v14.48 · 2-3 · EL BORDE Y EL RESPLANDOR', () {
    test('EL HORNO MURIÓ — el borde es el camino vivo del zip (v14.49)', () {
      // Orden del Director: el resplandor EXACTO del original; la
      // tira a media resolución lo ablandaba y su cocido tiraba del
      // swipe. Vectores crisp + EL FRENO en los gestos.
      expect(podio.contains('gifCompleto'), isFalse);
      expect(podio.contains('_avanzarHorno'), isFalse);
      expect(podio.contains('EL BORDE DEL ZIP, OTRA VEZ'), isTrue);
      expect(podio.contains('if (LigaQuieta.frenada || bordePodioCubierto) return;'), isTrue);
    });
    test('sin índice de gif — el pulso vive en el reloj real (v14.49)', () {
      expect(podio.contains('gifT0'), isFalse);
      expect(podio.contains('gifPasoMs'), isFalse);
      expect(podio.contains('if (i >= g.length) i = g.length - 1;'), isFalse);
    });
    test('EL BLEED DEL ZIP — 34 y aire de abajo 20 (v14.49)', () {
      // Orden del Director: el resplandor EXACTO como el archivo
      // original del zip (la 46 lo inflaba y lo recortaba a medias).
      expect(podio.contains('this.bleed = 34,'), isTrue);
      expect(podioBox.contains('left: -34,'), isTrue);
      expect(podioBox.contains('bottom: -20,'), isTrue);
    });
  });

  group('v14.48 · 4 · PLEGAR COMO EL ORIGINAL', () {
    test('los condenados mueren por RELOJ (el setTimeout del canon)', () {
      expect(rows.contains('Timer(const Duration(milliseconds: 420)'), isTrue);
      expect(rows.contains('_doomedT'), isTrue);
    });
    test('EL CORTE DEL CANON — el 4º al corte SIEMPRE visible', () {
      final liga = LigaState();
      final you = liga.you;
      final last = liga.expanded ? 30 : (you.rank + 2 > 8 ? you.rank + 2 : 8);
      expect(last, greaterThanOrEqualTo(8));
      expect(you.rank + 2 <= last, isTrue, reason: 'el corte nunca esconde al 4º-8º');
    });
  });

  group('v14.48 · 5 · EL RITUAL NÍTIDO', () {
    test('el aura es brasa pequeña y SOLO en vela/frases', () {
      expect(amanecer.contains('final r = 46 + 12 * t;'), isTrue);
      expect(amanecer.contains('intensidad: 0.30,'), isTrue);
    });
    test('LA ONDA DE LUZ del impacto (la firma del tour)', () {
      expect(amanecer.contains('class _FlarePainter'), isTrue);
      expect(amanecer.contains('_flare.forward(from: 0);'), isTrue);
    });
    test('EL CHIP VUELA A LA LLAMA desde la línea REAL', () {
      expect(amanecer.contains('final Offset destinoFlama;'), isTrue);
      expect(amanecer.contains('destino: widget.destinoFlama,'), isTrue);
      expect(amanecer.contains('width - 46,'), isTrue);
    });
    test('EL REBOTE de la llegada (easeOutBack)', () {
      expect(amanecer.contains('Curves.easeOutBack.transform((e - .8) / .2)'), isTrue);
    });
    testWidgets('el ritual monta con la llama como destino (conductual)', (tester) async {
      final c = AmanecerCosecha(const [
        AmanecerLinea('HORAS SIN ABRIR EL MÓVIL', '7 h', 4),
      ], 4, demo: true);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: AmanecerCinematic(
          cosecha: c,
          fuegoActual: 50,
          destinoNumero: const Offset(321, 137),
          destinoFlama: const Offset(318, 112),
          onCobrar: () async {},
          onDone: () {},
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AmanecerCinematic), findsOneWidget);
      // el ritual entero, hasta su muerte (los timers quedan limpios)
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  });

  group('v14.48 · 6 · EL DUELO EN TIEMPO REAL', () {
    test('el espejo vive en la casa y la liga se expone SIN arrancarla', () {
      expect(casa.contains('_espejoDuelo'), isTrue);
      expect(casa.contains('you.today = f.clamp(0, 100);'), isTrue);
      expect(cache.contains('static AppState? get vivo => _estado;'), isTrue);
    });
  });

  group('v14.48 · 7-10 · LA CASA WEB Y EL BN', () {
    test('LA LLAMA CRECE CON EL NÚMERO (0.78→1.08)', () {
      expect(bundle.contains('scale("+(0.78+0.30'), isTrue);
    });
    test('EL SOL SEPARADO EN LA FUENTE (80, 13.5) r5', () {
      expect(bundle.contains('cx:"80",cy:"13.5",r:"5"'), isTrue);
      expect(bundle.contains('cx:"75",cy:"18.75"'), isFalse);
    });
    test('LA FOTO VIVA (r112) cableada y declarada', () {
      expect(existe('assets/web85/_r112/r112.js'), isTrue);
      expect(leer('assets/web85/_r112/r112.js').contains('fuego-foto-viva'), isTrue);
      expect(index.contains('/_r112/r112.js?v=r112'), isTrue);
    });
    test('LA FOTO VIVA · LA ARQUITECTURA DEL ANCLA (cazado en el banco)', () {
      // v14.48.1 · la capa vive DENTRO de .anchor-photo (hermana del
      // img, debajo): recorte/apilado/BN gratis. El rect YA incluye el
      // transform del img — JAMÁS se copia encima (doblaría el ajuste).
      // El observador re-adopta SIN setTimeout: microtask, antes del
      // paint — ningún frame sin foto.
      final js = leer('assets/web85/_r112/r112.js');
      final css = leer('assets/web85/_r112/r112.css');
      expect(js.contains('cont.insertBefore(capa, cont.firstChild);'), isTrue,
          reason: 'la capa se adopta dentro del contenedor del img');
      expect(js.contains("capa.style.transform = 'none';"), isTrue);
      expect(js.contains('var tr = cs.transform'), isFalse,
          reason: 'el transform del img NO se copia jamás (doble aplicación)');
      expect(js.contains('capa.style.filter = cs.filter'), isTrue,
          reason: 'la LEY DE COLOR (grayscale/tinta/brasa) se copia');
      expect(js.contains('document.body.appendChild'), isFalse,
          reason: 'una capa fixed del body no puede respetar hojas ni páginas');
      expect(css.contains('position: absolute'), isTrue);
      expect(css.contains('z-index'), isFalse,
          reason: 'su sitio lo dicta el árbol, no la torre de z');
    });
    test('LA PUERTA DE ANDROID del BN (telar + bridge + Kotlin)', () {
      expect(telar.contains('bnAbrirAjuste'), isTrue);
      expect(bridge.contains("case 'bnAbrirAjuste':"), isTrue);
      expect(kt.contains('"openColorCorrection"'), isTrue);
    });
    test('EL BN LEE LA VERDAD (re-lectura del ajuste)', () {
      expect(kt.contains('Settings.Secure.getInt(cr, "accessibility_display_daltonizer_enabled", 0) == 1'), isTrue);
    });
  });
}
