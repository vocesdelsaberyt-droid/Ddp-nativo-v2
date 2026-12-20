// test/rescate_v1612_test.dart
// v16.1.2 · INVARIANTE CRÍTICA: el código de rescate viaja y vuelve
// SANO. La v15.9.3 corrompía el round-trip (alfabeto con duplicados);
// la v16.1.1 lo curó (verificado por simulación Python, 300/300) y
// este test lo sella en Dart. Además: la lista blanca al IMPORTAR
// (adversarial H3) y la detección de símbolo alterado (CRC).
//
// ESTADO: examinado y diseñado en la fase 2 — NO ejecutado (sin SDK
// Flutter en el entorno de auditoría). Ejecutar con `flutter test`.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:launcher_fuego/services/rescue_code.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('exportar → importar: round-trip exacto de las claves viajeras',
      () async {
    SharedPreferences.setMockInitialValues({
      'fuego_prueba_fuego': 42,
      'fuego_prueba_racha': 7,
      'pro_prueba_until': '2027-01-01T00:00:00',
      'vibration_intensity': 'media',
      'otra_clave_que_no_viaja': 'SECRETO AJENO',
    });
    final codigo = await RescueCode.exportar();
    expect(RescueCode.validaFormato(codigo), isTrue,
        reason: 'el código exportado debe pasar la validación de formato');
    expect(codigo.startsWith('FUEGO-'), isTrue);

    // Dispositivo nuevo: prefs vacías, importar con sobrescritura.
    SharedPreferences.setMockInitialValues({});
    final n = await RescueCode.importar(codigo, sobrescribir: true);
    expect(n, greaterThanOrEqualTo(4));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('fuego_prueba_fuego'), 42);
    expect(prefs.getInt('fuego_prueba_racha'), 7);
    expect(prefs.getString('pro_prueba_until'), '2027-01-01T00:00:00');
    expect(prefs.getString('vibration_intensity'), 'media');
    // La lista blanca del EXPORT ya excluye lo ajeno.
    expect(prefs.getString('otra_clave_que_no_viaja'), isNull);
  });

  test('un símbolo alterado en los datos es delatado por el checksum',
      () async {
    SharedPreferences.setMockInitialValues({
      'fuego_prueba_fuego': 42,
    });
    final codigo = await RescueCode.exportar();
    final limpio = codigo.replaceAll('-', '');
    final crudo = limpio.substring(RescueCode.prefijo.length);
    // Alterar un símbolo de DATOS (no el check) por otro válido del
    // alfabeto: el CRC-10 debe notar el cambio.
    final pos = crudo.length ~/ 3;
    final original = crudo[pos];
    final alfabeto = 'ABCDEFGHJKMNPQRSTUVWXYZ023456789';
    final reemplazo = alfabeto[(alfabeto.indexOf(original) + 7) % 32];
    final corrupto = crudo.replaceRange(pos, pos + 1, reemplazo);
    final reagrupado = StringBuffer();
    for (var i = 0; i < corrupto.length; i += 5) {
      if (i > 0) reagrupado.write('-');
      reagrupado.write(corrupto.substring(
          i, i + 5 > corrupto.length ? corrupto.length : i + 5));
    }
    expect(
      () => RescueCode.importar(
          '${RescueCode.prefijo}-$reagrupado', sobrescribir: true),
      throwsA(isA<FormatException>()),
      reason: 'el checksum de 10 bits delata la corrupción',
    );
  });

  test('contrato de fuente: la lista blanca también filtra al IMPORTAR',
      () {
    final s = File('lib/services/rescue_code.dart').readAsStringSync();
    expect(
      s.contains(
          "mapa.removeWhere((k, _) => !k.startsWith('__') && !_viaja(k))"),
      isTrue,
      reason: 'adversarial H3: sin este filtro un código hostil pisa '
          'prefs arbitrarias (fuego.playerId, pro_founder…)',
    );
    // El alfabeto es ÚNICO: 32 símbolos sin duplicados.
    final m = RegExp(r"_b32 = '([A-Z0-9]+)'").firstMatch(s);
    expect(m, isNotNull);
    final alfabeto = m!.group(1)!;
    expect(alfabeto.length, 32);
    expect(alfabeto.split('').toSet().length, 32,
        reason: 'v15.9.3 tenía 33 símbolos con W/X duplicados');
  });
}
