// lib/services/witness_service.dart
// ─────────────────────────────────────
// v4.3.0 (FASE BLINDAJE) — EL TESTIGO.
//
// Regla del testigo (idea del Director, formalizada r10):
//   «el que apaga el árbitro, no juega el partido».
//
//   • El ESCUDO (DopamineFadeService de accesibilidad) es el testigo del
//     juego. Sin él no hay forma honesta de competir.
//   • Día SIN testigo → racha CONGELADA (no muere: no avanza, no
//     retrocede), sin corona, y FUERA de la liga (witness_ok = false).
//   • El CONTADOR DE VIDA jamás se borra (eso es lo único eterno).
//
// Cómo se mide: cada vez que la pantalla se enciende, la app despierta o
// pasa el intervalo de reloj, preguntamos si el escudo está activo y
// acumulamos «minutos testificados» del día. Un día cuenta como
// testificado con ≥ 30 minutos de escudo — cubre el caso de ROMs que
// matan el servicio a mitad de día SIN culpar al usuario por ello
// (castigar un bug de HyperOS sería fabricar desesperanza aprendida).
//
// La PUERTA DE LA LIGA es más dura y más simple: para sincronizar al
// leaderboard hace falta el escudo ACTIVO AHORA (witness_ok en Supabase).
// Así el que compite siempre está jugando con el mismo árbitro que todos.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_fade_service.dart';
import 'notario_service.dart';

/// v6.9.12 (LA JUSTICIA DE LA LIGA): el canal del LIBRO DEL GUARDIÁN.
/// El Muro firma latidos en disco (ranuras de 5 min, día de vigilia
/// 04:00); este servicio los lee por aquí. Sin canal (tests/web):
/// fallback silencioso al comportamiento puro de Dart.
const MethodChannel _guardianChannel = MethodChannel(
  'com.fuego.launcher/guardian',
);

class WitnessService {
  // Claves de persistencia.
  static const _kWitnessOnKey = 'fuego_testigo_activo';
  static const _kWitnessMinutesKey = 'fuego_testigo_minutos_hoy';
  static const _kWitnessDayKey = 'fuego_testigo_dia';
  static const _kWitnessYesterdayKey = 'fuego_testigo_ayer_testificado';
  static const _kLastCheckKey = 'fuego_testigo_ultima_comprobacion';

  /// Minutos mínimos de escudo para que un día cuente como testificado.
  /// 30 min es el umbral de gracia anti-ROM (no exige perfección, exige
  /// que el escudo existiera de verdad durante el día).
  static const int minWitnessMinutesPerDay = 30;

  /// Tope de minutos acumulables por hueco entre checks: si la app estuvo
  /// muerta 6 horas con el escudo ON, no regalamos 360 minutos — regalamos
  /// 30. El testigo es lo que se COMPROBÓ, no lo que se asumió.
  static const int _maxMinutesPerGap = 30;

  static bool _on = false;
  static int _minutesToday = 0;
  static DateTime? _day;
  static bool _yesterdayWitnessed = true;
  static DateTime? _lastCheckAt;
  static Timer? _periodic;

  /// v6.9.12: ¿el GUARDIÁN (MuroService) vive AHORA? (canal nativo —
  /// latido fresco o servicio corriendo). false si el canal calla.
  static bool _guardianAlive = false;

  /// v6.9.12: ¿la batería estaba exenta en el último latido del libro?
  static bool _batteryExempt = false;

  /// v6.9.12: ¿el canal del guardián respondió alguna vez? (tests/web:
  /// sin canal, el testigo queda como estaba — cero regresión).
  static bool _guardianChannelUp = false;

  /// Callback opcional (FireService lo registra para re-sincronizar el
  /// estado de la liga cuando el escudo cambia).
  static void Function(bool on)? onWitnessChanged;

  // ─── Getters ───────────────────────────────────────────────────────
  /// ¿El escudo está activo AHORA? (puerta de la liga).
  static bool get on => _on;

  /// v6.9.12: ¿el guardián vive AHORA? (latido fresco del libro).
  static bool get guardianAlive => _guardianAlive;

  /// v6.9.12: ¿la batería estaba exenta en el último latido?
  static bool get batteryExempt => _batteryExempt;

  /// Minutos testificados hoy.
  static int get minutesToday => _minutesToday;

  /// ¿El día de AYER fue testificado? (para el cierre del día).
  static bool get yesterdayWitnessed => _yesterdayWitnessed;

  /// ¿Hoy ya alcanza el mínimo de testificación?
  static bool get todayWitnessed => _minutesToday >= minWitnessMinutesPerDay;

  // ─── Ciclo de vida ─────────────────────────────────────────────────
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _on = prefs.getBool(_kWitnessOnKey) ?? false;
    _minutesToday = prefs.getInt(_kWitnessMinutesKey) ?? 0;
    _yesterdayWitnessed = prefs.getBool(_kWitnessYesterdayKey) ?? true;
    final dayMs = prefs.getInt(_kWitnessDayKey);
    _day = dayMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(dayMs);
    final lastMs = prefs.getInt(_kLastCheckKey);
    _lastCheckAt = lastMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lastMs);
    await checkNow();
    // Revisión periódica mientras el proceso viva (cada 10 min).
    _periodic?.cancel();
    _periodic = Timer.periodic(
      const Duration(minutes: 10),
      (_) => checkNow(),
    );
  }

  /// Comprobar el testigo AHORA y acumular testificación.
  /// Se llama: al iniciar, cada 10 min, en cada desbloqueo de pantalla
  /// (FireService.onFirstUnlock) y desde la UI al volver a primer plano.
  ///
  /// v4.4.0 (GUARDIA 2.0): el testigo acepta DOS árbitros —
  ///   • el ESCUDO (accesibilidad), o
  ///   • el ACCESO DE USO (UsageStats, el que usa EL MURO).
  /// Con cualquiera de los dos hay vigilancia verificable del día y la
  /// liga es justa. Sin ninguno: racha congelada y liga cerrada.
  ///
  /// v6.9.12 (EL GUARDIÁN EN EL LIBRO — «tenemos que garantizar
  /// justicia en el leaderboard y no quiero que se trampee por ese
  /// método»): el permiso concedido NO basta — la restricción de
  /// batería mata al Muro CON el permiso intacto. Ahora el testigo
  /// exige que el GUARDIÁN viva de verdad (latido fresco del libro
  /// nativo) y lee del libro los minutos REALES firmados HOY (no
  /// estimaciones de hueco: el guardián muerto no firma). Un día sin
  /// latidos = día NO testificado → racha congelada, 0 fuego pasivo
  /// y liga cerrada. «El que apaga al árbitro con la batería, no
  /// juega el partido.»
  static Future<void> checkNow() async {
    final now = DateTime.now();
    await _rolloverIfNeeded(now);
    final wasOn = _on;
    // v4.4.0: escudo O acceso de uso — cualquiera de los dos testifica.
    bool accessibility = false;
    bool usageAccess = false;
    try {
      accessibility = await AudioFadeService.isAccessibilityEnabled();
    } catch (_) {}
    try {
      usageAccess = await NotarioService.hasPermission();
    } catch (_) {}
    // v6.9.12: EL GUARDIÁN — latido fresco + minutos del LIBRO. El
    // libro es EVIDENCIA (ranuras firmadas por el Muro vivo); si dice
    // MÁS minutos que nuestra estimación de hueco, manda el LIBRO.
    try {
      final dayKeyMs = _vigiliaDay(now).millisecondsSinceEpoch;
      _guardianAlive =
          await _guardianChannel.invokeMethod<bool>('isAlive') ?? false;
      final ledger = await _guardianChannel.invokeMethod<int>(
            'ledgerMinutes', dayKeyMs,
          ) ?? -1;
      _batteryExempt =
          await _guardianChannel.invokeMethod<bool>('isBatteryExempt') ??
          false;
      _guardianChannelUp = true;
      if (ledger >= 0 && ledger > _minutesToday) {
        _minutesToday = ledger;
      }
    } catch (_) {
      // Sin canal (tests/web): el testigo queda como estaba.
    }
    // v6.9.12: con canal, el testigo exige GUARDIÁN vivo (permiso
    // concedido + guardián muerto = árbitro apagado). Sin canal
    // (tests/web), la regla vieja manda — cero regresión.
    _on = _guardianChannelUp
        ? (accessibility || usageAccess) && _guardianAlive
        : (accessibility || usageAccess);
    // Acumular minutos desde el último check (con tope por hueco).
    // v6.6.0 (TESTEO · TESTIGO HONESTO): antes se acreditaba TODO el
    // hueco si el árbitro estaba activo EN EL INSTANTE del check —
    // tenerlo apagado todo el día y encenderlo 10 s antes de abrir
    // FUEGO acreditaba 30 min «testificados» y el día contaba como
    // vigilado. Ahora el hueco solo cuenta si el testigo YA estaba
    // encendido al INICIO del mismo (wasOn && on): si se acaba de
    // encender, el conteo empieza en ESTE check. Honesto con la
    // regla y sin ventaja para el que solo enciende para la foto.
    if (_lastCheckAt != null) {
      final delta = now.difference(_lastCheckAt!).inMinutes;
      if (_on && wasOn && delta > 0) {
        _minutesToday += delta.clamp(0, _maxMinutesPerGap);
      }
    }
    _lastCheckAt = now;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kWitnessOnKey, _on);
      await prefs.setInt(_kWitnessMinutesKey, _minutesToday);
      await prefs.setInt(
          _kLastCheckKey, now.millisecondsSinceEpoch);
    } catch (_) {}
    if (wasOn != _on) {
      debugPrint('Fuego/Testigo: escudo ${_on ? "ACTIVO" : "APAGADO"} '
          '— liga ${_on ? "habilitada" : "bloqueada"}');
      onWitnessChanged?.call(_on);
    }
  }

  /// Rollover de día alineado con el día de vigilia de FUEGO (04:00).
  /// El día que cierra queda registrado como testificado (o no) para que
  /// FireService._evaluateClosedDay pueda aplicar la regla.
  static Future<void> _rolloverIfNeeded(DateTime now) async {
    final dayKey = _vigiliaDay(now);
    if (_day == null) {
      _day = dayKey;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
          _kWitnessDayKey, dayKey.millisecondsSinceEpoch);
      return;
    }
    if (_day!.isBefore(dayKey)) {
      // v6.6.0 (TESTEO · HUECO DE DÍAS): antes solo se cerraba UN
      // salto — una ausencia de 3 días dejaba los días intermedios
      // SIN declarar y la racha sobrevivía a huecos que la regla de
      // los 2 días habría matado. Ahora cada día del hueco se
      // cierra EN ORDEN: los intermedios, con 0 minutos, quedan
      // como NO testificados y la regla puede actuar.
      // ★ v14.33 · LA CURA DE LA PANTALLA BLANCA ★
      // EL BUG que brickeaba el móvil del Director: _day es una LLAVE
      // de medianoche (hour=0) y el avance hacía
      // `_vigiliaDay(_day.add(1 día))` — pero _vigiliaDay RESTA un día
      // a cualquier hora < 4, y la medianoche SIEMPRE es < 4: el
      // «día siguiente» volvía a ser EL MISMO día → el while jamás
      // terminaba → FireService.init() colgaba ANTES de runApp() →
      // pantalla BLANCA eterna (las prefs sobreviven a la actualización:
      // la v14.32 siguió blanca «tras la solución»). Cura: avanzar en
      // puro calendario (DateTime normaliza el overflow) + tope
      // defensivo de 4.000 vueltas (~11 años): la casa NUNCA vuelve a
      // nacer blanca, aunque el disco mienta.
      final prefs = await SharedPreferences.getInstance();
      var vueltas = 0;
      while (_day!.isBefore(dayKey) && vueltas < 4000) {
        vueltas++;
        // El día que cierra: ¿tuvo testigo?
        final dayWitnessed = _minutesToday >= minWitnessMinutesPerDay;
        _yesterdayWitnessed = dayWitnessed;
        _minutesToday = 0;
        // Avance de CALENDARIO puro: _day ya ES una llave de vigilia
        // normalizada (medianoche) — no puede volver a pasar por
        // _vigiliaDay, que castigaría su hour=0 restando el día entero.
        _day = DateTime(_day!.year, _day!.month, _day!.day + 1);
        await prefs.setBool(_kWitnessYesterdayKey, dayWitnessed);
        await prefs.setInt(_kWitnessMinutesKey, 0);
        await prefs.setInt(
            _kWitnessDayKey, _day!.millisecondsSinceEpoch);
        debugPrint('Fuego/Testigo: día cerrado — testificado=$dayWitnessed');
      }
      // Autocura de emergencia: si el día aún no llegó (disco roto),
      // se clava al HOY de verdad — mejor un día sin libro que una
      // casa blanca.
      if (_day!.isBefore(dayKey)) {
        _day = dayKey;
        await prefs.setInt(
            _kWitnessDayKey, dayKey.millisecondsSinceEpoch);
      }
    }
  }

  /// Día de vigilia (04:00): si es antes de las 04:00, el día vigente es
  /// el anterior. Mismo criterio que FireService._today().
  static DateTime _vigiliaDay(DateTime now) {
    if (now.hour < 4) {
      final y = now.subtract(const Duration(days: 1));
      return DateTime(y.year, y.month, y.day);
    }
    return DateTime(now.year, now.month, now.day);
  }

  /// Dart puro (tests): forzar el estado del testigo sin canal nativo.
  @visibleForTesting
  static void debugSetState({
    required bool on,
    int minutesToday = 0,
    bool yesterdayWitnessed = true,
  }) {
    _on = on;
    _minutesToday = minutesToday;
    _yesterdayWitnessed = yesterdayWitnessed;
  }
}
