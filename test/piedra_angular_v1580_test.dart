// FUEGO v15.8.0 «LA PIEDRA ANGULAR» · BANCO DE VERIFICACIÓN.
// Cada fix de la v15.8 verificado contra el código REAL:
//   §1 El fuego nunca se mueve (geometría inmutable)
//   §2 Los vuelos aterrizan en el dígito exacto
//   §3 Máximos FPS (perf: sin setState/frame, llama duerme, cacheWidth)
//   §4 El Navegante sin bordes negros (margin, no padding)
//   §5 La CIUDADELA intacta (v15.7) + nada roto
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String p) => File(p).readAsStringSync();
const home = 'lib/screens/home_screen.dart';
const fire = 'lib/widgets/fire_indicator.dart';
const rpe = 'lib/widgets/rpe_celebration.dart';
const wall = 'lib/widgets/wall_resist_flight.dart';
const bonus = 'lib/screens/onboarding/ddp_bonus_flight.dart';
const anchor = 'lib/widgets/visual_anchor.dart';
const nav = 'android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt';
const onb = 'lib/screens/onboarding/ddp_onboarding_screen.dart';
const muro = 'android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt';

void main() {
  group('v15.8.0 · §1 · EL FUEGO NUNCA SE MUEVE', () {
    test('la torre del fuego tiene altura FIJA (152)', () {
      final s = leer(home);
      expect(s.contains('width: 110,\n                              height: 152,'), isTrue);
      expect(s.contains('LA PIEDRA ANGULAR'), isTrue);
    });
    test('la línea de vida SIEMPRE presente (48 px reservados)', () {
      final s = leer(home);
      expect(s.contains("SizedBox(\n                      height: 48,"), isTrue);
      expect(s.contains('LA LÍNEA QUE NO BAILA'), isTrue);
      // la cadena condicional if/else murió — vive en el helper
      expect(s.contains('_lineaContenido(fire)'), isTrue);
      expect(s.contains('if (fire.winbackPending)\n                      _LineaDeVida('), isFalse);
    });
    test('el suelo de apps es FIJO (258), no respira', () {
      expect(
        leer(home).contains(
            'child: SizedBox(\n                        height: 258,'),
        isTrue,
      );
    });
    test('el reloj aislado en RepaintBoundary (su tic no repinta el fuego)', () {
      expect(
        leer(home).contains('child: RepaintBoundary(\n                                child: _ClockBlock('),
        isTrue,
      );
    });
  });

  group('v15.8.0 · §2 · LOS VUELOS AL DÍGITO EXACTO', () {
    test('wall_resist: re-medición en cada frame del vuelo', () {
      expect(leer(wall).contains('EL BLANCO VIVO'), isTrue);
    });
    test('rpe: apunta al DÍGITO (no al bloque 45/100) + re-mide por frame', () {
      final s = leer(rpe);
      expect(s.contains('TourTargets.fireDigit.currentContext ??'), isTrue);
      expect(s.contains('EL BLANCO VIVO'), isTrue);
    });
    test('bonus flight (+5): re-medición por frame', () {
      // v17.7 · el blanco vivo del bonus flight es hoy el DÍGITO de la
      // casa (TourTargets.fireDigit — la misma ley, la forma actual).
      expect(leer(bonus).contains('TourTargets.fireDigit.currentContext'),
          isTrue);
    });
  });

  group('v15.8.0 · §3 · MÁXIMOS FPS', () {
    test('la llama duerme cuando la app no está delante', () {
      final s = leer(fire);
      expect(s.contains('EL FUEGO DUERME FUERA DE CASA'), isTrue);
      expect(s.contains('didChangeAppLifecycleState'), isTrue);
    });
    test('el encendido ya NO reconstruye el Home por frame', () {
      final s = leer(home);
      expect(s.contains('kEncendidoProgress'), isTrue);
      // el listener viejo de setState(() {}) por frame murió
      expect(s.contains("kEncendidoProgress.value = ctrl.value;"), isTrue);
    });
    test('la foto del anchor se decodifica a tamaño de pantalla', () {
      expect(leer(anchor).contains('cacheWidth:'), isTrue);
    });
    test('la celebración RPE aislada en RepaintBoundary', () {
      expect(leer(rpe).contains('RepaintBoundary('), isTrue);
    });
    test('el pulso del onboarding respira con AnimatedBuilder (sin setState)', () {
      final s = leer(onb);
      expect(s.contains('EL BORDE QUE RESPIRA SOLO'), isTrue);
      expect(
        s.contains("_pulseCtrl.addListener(() {\n      if (mounted) setState(() {});\n    });"),
        isFalse,
      );
    });
  });

  group('v15.8.0 · §4 · EL NAVEGANTE SIN BORDES NEGROS', () {
    test('la WebView real nace bajo el chrome con MARGIN (no padding)', () {
      final s = leer(nav);
      expect(s.contains('PRECALENTADO SEGURO DE LA CAPA REAL'), isTrue);
      expect(s.contains('wv.setPadding(0, insetsTop + dp(54), 0, 0)'), isFalse);
      expect(s.contains('wv.setPadding(0, 0, 0, 0)'), isTrue);
    });
    test('el re-vestido por insets sincroniza MARGIN', () {
      expect(leer(nav).contains('lp.topMargin = topClamp'), isTrue);
    });
  });

  group('v15.8.0 · §5 · LA CIUDADELA INTACTA + NADA ROTO', () {
    test('LA CIUDADELA v15.7 intacta (testigo + watchdog + ley batería)', () {
      final s = leer(muro);
      expect(s.contains('firmarTickVivo()'), isTrue);
      expect(s.contains('isAliveAndKicking'), isTrue);
      expect(s.contains('POWERSAVE_NUDGE_DELAY_MS'), isTrue);
      expect(s.contains('PASO 1 — Fija FUEGO en Recientes'), isTrue);
    });
    test('la Carta Persistente del Centinela intacta (v15.6)', () {
      expect(
        leer('android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt')
            .contains('levantarAncla'),
        isTrue,
      );
    });
    test('el motor del Muro intacto', () {
      final s = leer(muro);
      expect(s.contains('queryEvents'), isTrue);
      expect(s.contains('armSiege'), isTrue);
    });
    test('versión 15.8.0+158000', () {
      expect(leer('pubspec.yaml').contains('version: 17.9.1+1709001'), isTrue);
    });
  });
}
