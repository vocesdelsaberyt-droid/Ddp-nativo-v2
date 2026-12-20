// test/peaje_gate_v1612_test.dart
// v16.1.2 · INVARIANTE CRÍTICA: TODAS las rutas hacia el peaje pasan
// por el mismo ORDEN de decisión (monje → pase vivo → tregua →
// canUsePass → peaje) y nadie respira dos veces (adversarial H3/H4).
// El gate vivía SOLO en el cajón; la casa web lo saltaba.
//
// ESTADO: examinado y diseñado en la fase 2 — NO ejecutado (sin SDK
// Flutter en el entorno de auditoría). Ejecutar con `flutter test`.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:launcher_fuego/services/fire_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('regla del 4º intento (FireService)', () {
    test('devForcePeaje: el siguiente intento es peaje, no pase', () async {
      SharedPreferences.setMockInitialValues({});
      final fire = FireService();
      await fire.init();
      await fire.devForcePeaje();
      expect(fire.nextAttemptIsPeaje, isTrue);
      expect(fire.canUsePass, isFalse);
      // El peaje NO bloquea el acceso (no es un muro: es un cobro).
      expect(fire.canAccessApps, isTrue);
    });

    test('con pases frescos, el siguiente intento NO es peaje', () async {
      SharedPreferences.setMockInitialValues({});
      final fire = FireService();
      await fire.init();
      expect(fire.nextAttemptIsPeaje, isFalse,
          reason: 'día fresco: intentos 0/3');
    });
  });

  group('contrato de fuente: el gate del peaje directo (v16.1.2)', () {
    test('la casa decide en el MISMO orden que el cajón', () {
      final casa = File('lib/casa/casa_viva_screen.dart').readAsStringSync();
      final i = casa.indexOf('Future<void> _abrirPeaje');
      expect(i, greaterThan(0), reason: '_abrirPeaje debe existir');
      // v17.8.0 · la ventana se amplía (2400 → 3200): la puerta del
      // peaje ganó el reembolso del cobro sin entrega (auditoría
      // adversarial P1 — mismo contrato que armarPase de la casa web)
      // y el cuerpo creció; la LEY del orden no cambia (monje → pase
      // vivo → tregua → canUsePass → peaje).
      final cuerpo = casa.substring(i, i + 3200);

      // Orden: monje → pase vivo → tregua → canUsePass → peaje.
      final iMonje = cuerpo.indexOf('fire.monkModeActive');
      final iPase = cuerpo.indexOf('isPassActiveNative()');
      final iTregua = cuerpo.indexOf('fire.treguaActiva');
      final iCanUse = cuerpo.indexOf('fire.canUsePass');
      final iPeaje = cuerpo.indexOf('PeajeScreen(');
      expect(iMonje, greaterThan(0));
      expect(iPase, greaterThan(0));
      expect(iTregua, greaterThan(0));
      expect(iCanUse, greaterThan(0));
      expect(iPeaje, greaterThan(0));
      expect(iMonje < iPase, isTrue, reason: 'el monje decide primero');
      expect(iPase < iTregua, isTrue, reason: 'un pase vivo abre directo');
      expect(iTregua < iCanUse, isTrue, reason: 'la tregua antes que gastar');
      expect(iCanUse < iPeaje, isTrue,
          reason: 'si quedan pases se ofrece PassSelection, NO peaje');

      // Antidoble-push: nadie respira dos veces.
      expect(cuerpo.contains('_peajeEnPantalla'), isTrue,
          reason: 'adversarial H4: doble push simultáneo = −10×2');
    });

    test('el peaje web también está guardado (casa_bridge)', () {
      final puente = File('lib/casa/casa_bridge.dart').readAsStringSync();
      // La ruta web equivalente consulta canUsePass antes del peaje
      // (preexistente) y ahora también la verdad nativa del pase.
      expect(puente.contains('fire.canUsePass'), isTrue);
      expect(puente.contains('isPassActiveNative()'), isTrue);
    });
  });
}
