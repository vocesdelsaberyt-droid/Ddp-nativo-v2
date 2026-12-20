// test/forense_v1434_test.dart — LAS PRUEBAS DE LAS DOS LEYES NUEVAS.
//
// v14.34 «EL ESFUERZO HONESTO» — sobre la v14.33 (EL AMANECER), las
// dos órdenes directas del Director:
//
//   1 · LA LEY SIN TECHO: las HORAS SIN MÓVIL pagan +1/hora SIN
//       LÍMITE (la v14.33 pagaba +1/h con tope +4 y clamp de 10 h —
//       castigaba justo al que más durmió lejos del móvil).
//   2 · LA RULETA DEL ALMA: el VOLVER paga VARIABLE (RPE — programa
//       de razón variable de Skinner) con tabla 42/24/17/10/5/2 %
//       → +1/+2/+3/+5/+8/+12, PLENA una sola al día, y tope de 3
//       tiradas/día PERSISTIDO en disco (matar el proceso NO reabre
//       la ruleta: el antifarmeo es de verdad).
//
// Y la prueba de que la casa sigue viva: el flujo del bautismo que
// mataba la pantalla (v14.33 Causa B) se ejercita de nuevo AQUÍ con
// la estructura REAL de la casa (el Stack siempre presente).

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:launcher_fuego/services/fire_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ══════════════════════════════════════════════════════════════
  // 1 · LA LEY SIN TECHO — 26 h lejos del móvil = +26 (antes: +4).
  // ══════════════════════════════════════════════════════════════
  test('LEY SIN TECHO: 26 h sin móvil pagan 26 (la v14.33 pagaba 4)',
      () async {
    // La última vida conocida de la casa: hace 26,5 h (ayer por la
    // tarde). La cosecha debe contar TODAS las horas, sin clamp.
    final vida =
        DateTime.now().subtract(const Duration(hours: 26, minutes: 30));
    SharedPreferences.setMockInitialValues({
      'fuego.amanecer.vida': vida.millisecondsSinceEpoch,
      // La cosecha de hoy aún no existe: día nuevo de vigilia.
      'fuego.amanecer.dia': 0,
    });

    final fire = FireService();
    await fire.init().timeout(const Duration(seconds: 25));

    final cosecha = fire.amanecerCosecha;
    expect(cosecha, isNotNull,
        reason: 'la cosecha de la noche debe congelarse al alba');
    final horas = cosecha!.lineas
        .where((l) => l.etiqueta == 'HORAS SIN ABRIR EL MÓVIL')
        .toList();
    expect(horas, isNotEmpty,
        reason: 'la línea de horas sin móvil debe existir');
    expect(horas.first.fuego, 26,
        reason: 'SIN LÍMITE: 26 h lejos del móvil = +26 '
            '(la v14.33 pagaba min(clamp(26,0,10),4) = 4)');
    expect(horas.first.valor, '26 h');
    expect(cosecha.total, greaterThanOrEqualTo(26),
        reason: 'el total incluye las 26 horas completas');
    debugPrint('LEY SIN TECHO OK · 26 h → +${horas.first.fuego} '
        '(total cosecha ${cosecha.total})');
  }, timeout: const Timeout(Duration(minutes: 2)));

  // ══════════════════════════════════════════════════════════════
  // 2 · LA RULETA DEL ALMA — tabla, EV y la PLENA de una vez al día.
  // ══════════════════════════════════════════════════════════════
  test('RULETA: la tabla canónica, el EV ≈ 2,55 y la PLENA 1/día',
      () async {
    // La tabla pública es el contrato: 42/24/17/10/5/2 = 100 exacto.
    expect(FireService.volverTabla.values.fold<int>(0, (s, v) => s + v),
        100,
        reason: 'las probabilidades de la ruleta suman 100 exacto');
    expect(FireService.volverPlenaMin, 8);

    final rng = DateTime.now().microsecondsSinceEpoch; // semilla fija
    final counts = <int, int>{};
    var suma = 0;
    const tiradas = 20000;

    // 1 · LA TABLA PURA — EV sin degradación: cada tirada sobre una
    // instancia FRESCA (como el mundo real, donde la PLENA casi nunca
    // alcanza a caer dos veces en un día de solo 3 tiradas).
    for (var i = 0; i < tiradas; i++) {
      final fire = FireService();
      final p = fire.tirarVolver(rng: math.Random(rng + i));
      expect(FireService.volverTabla.containsKey(p), isTrue,
          reason: 'la tirada solo puede pagar premios de la tabla');
      counts[p] = (counts[p] ?? 0) + 1;
      suma += p;
    }
    final ev = suma / tiradas;

    // EV canónico = 2,55 exacto (255/100).
    expect(ev, inInclusiveRange(2.45, 2.66),
        reason: 'EV de la ruleta = 2,55 (vuelve MENOS que la batalla '
            'de fricción +4: es un hábito, no una hazaña)');
    // El premio más frecuente es la BRASA (+1) — como el canon manda.
    expect(counts[1], greaterThan(counts[5]!),
        reason: '+1 BRASA (42%) debe caer más que +5 FUEGO (10%)');

    // 2 · LA PLENA DE UNA VEZ AL DÍA — una SOLA instancia a lo largo
    // de 20.000 tiradas: la PLENA (+8/+12) cae EXACTAMENTE una vez y
    // toda tirada alta posterior se degrada (+12→+5, +8→+3).
    final dia = FireService();
    var plenas = 0;
    for (var i = 0; i < tiradas; i++) {
      final p = dia.tirarVolver(rng: math.Random(rng + 1000003 + i));
      if (p >= FireService.volverPlenaMin) plenas++;
    }
    expect(plenas, 1,
        reason: 'la PLENA cae exactamente una vez al día '
            '(toda tirada posterior se degrada)');
    debugPrint('RULETA OK · EV=$ev · plenas=$plenas · counts=$counts');
  }, timeout: const Timeout(Duration(minutes: 2)));

  // ══════════════════════════════════════════════════════════════
  // 3 · EL ANTI-FARMO — tope 3/día PERSISTIDO: matar el proceso NO
  //     reabre la ruleta (la v14.33 guardaba el contador en memoria:
  //     cada reinicio del proceso regalaba 3 tiradas nuevas).
  // ══════════════════════════════════════════════════════════════
  test('ANTI-FARMO: 3 tiradas/día y el proceso muerto no las devuelve',
      () async {
    SharedPreferences.setMockInitialValues({});
    final fire = FireService();
    await fire.init().timeout(const Duration(seconds: 25));

    // Tres VOLVER: tres premios (el vuelo nace).
    for (var i = 0; i < 3; i++) {
      await fire.onPassDeclined('test');
    }
    expect(fire.pendingWallResist, isNotNull);
    final premioTercero = fire.pendingWallResist;

    // La cuarta: sin premio (tope diario).
    await fire.onPassDeclined('test');
    expect(fire.pendingWallResist, premioTercero,
        reason: 'la 4ª tirada del día NO paga ni re-tira');

    // El contador vive en disco.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('fuego.volver.hoy'), 3,
        reason: 'las 3 tiradas quedan escritas en disco');
    expect(prefs.getInt('fuego.volver.dia'), isNotNull);

    // EL PROCESO MUERE. Un FireService nuevo (mismo disco) NO puede
    // volver a tirar: el antifarmeo es persistente.
    final fire2 = FireService();
    await fire2.init().timeout(const Duration(seconds: 25));
    await fire2.onPassDeclined('test');
    expect(fire2.pendingWallResist, isNull,
        reason: 'tras reiniciar el proceso, el tope de hoy SIGUE: '
            'matar la app no reabre la ruleta');
    debugPrint('ANTI-FARMO OK · tope persistido entre procesos');
  }, timeout: const Timeout(Duration(minutes: 2)));

  // ══════════════════════════════════════════════════════════════
  // 4 · LA MODO PRUEBA — la cosecha de muestra también sin techo.
  // ══════════════════════════════════════════════════════════════
  test('MODO PRUEBA: la cosecha de muestra obedece la ley sin techo',
      () async {
    // El día de vigilia de AHORA (antes de las 04:00 es ayer):
    // sin esto, el test daría vueltas distintas entre día y noche.
    final now = DateTime.now();
    final vigilia = now.hour < 4
        ? DateTime(now.year, now.month, now.day - 1)
        : DateTime(now.year, now.month, now.day);
    SharedPreferences.setMockInitialValues({
      'amanecer.test': true,
      'fuego.amanecer.dia': vigilia.millisecondsSinceEpoch,
    });
    final fire = FireService();
    await fire.init().timeout(const Duration(seconds: 25));
    final cosecha = fire.amanecerCosecha;
    expect(cosecha, isNotNull,
        reason: 'el modo prueba congela la cosecha de muestra');
    expect(cosecha!.demo, isTrue);
    final horas = cosecha.lineas
        .firstWhere((l) => l.etiqueta == 'HORAS SIN ABRIR EL MÓVIL');
    expect(horas.fuego, 9,
        reason: 'la muestra muestra la ley: 9 h → +9 (antes 7 h → 4)');
    debugPrint('MODO PRUEBA OK · 9 h → +${horas.fuego} '
        '(total ${cosecha.total})');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
