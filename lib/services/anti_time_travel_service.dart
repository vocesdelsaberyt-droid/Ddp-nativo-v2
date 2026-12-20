// lib/services/anti_time_travel_service.dart
// ──────────────────────────────────────────
// FUEGO v1.5.0 — CAPA 3: MOTOR PERSISTENTE ANTI-FRAUDE DE TIEMPO.
//
// Protege la racha local (1 a 100) contra la manipulación horaria en
// los ajustes de Android. En cada ciclo de _restorePassTimer, ejecuta
// un check asíncrono ligero contra un servidor NTP. Si la hora del
// dispositivo difiere en más de 5 minutos de la red o si detecta un
// DateTime.now() regresivo, activa el estado 'FraudeTemporalActive':
// bloquea el móvil en Modo Hielo durante 48 horas e inyecta un hachazo
// de -20 puntos enviado directo a Supabase.

import 'dart:async';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fire_service.dart';

class AntiTimeTravelService {
  static const _channel = MethodChannel('com.fuego.launcher/ntp');

  static const _kLastCheckedTimeKey = 'fuego_anti_time_last_checked';
  static const _kFraudActiveKey = 'fuego_fraude_temporal_active';
  static const _kFraudUnfreezeKey = 'fuego_fraude_unfreeze_at';
  static const _kLastKnownNowKey = 'fuego_last_known_now';

  static const Duration _maxDrift = Duration(minutes: 5);
  static const Duration _iceModeDuration = Duration(hours: 48);
  static const int _axeFireCost = 20;

  /// Última hora conocida del dispositivo (para detectar DateTime.now()
  /// regresivo: si el usuario cambia la hora hacia atrás).
  static int? _lastKnownNowMs;

  /// Ejecuta un check NTP completo. Llamar desde FireService._restorePassTimer
  /// y desde FireService.init().
  ///
  /// Retorna:
  ///   - true si el tiempo es legítimo.
  ///   - false si se detectó fraude (y se activó el Modo Hielo).
  static Future<bool> runCheck(FireService fire) async {
    // 1. Verificar si el fraude ya está activo.
    final prefs = await SharedPreferences.getInstance();
    final fraudActive = prefs.getBool(_kFraudActiveKey) ?? false;
    if (fraudActive) {
      final unfreezeMs = prefs.getInt(_kFraudUnfreezeKey) ?? 0;
      if (DateTime.now().millisecondsSinceEpoch < unfreezeMs) {
        // Modo Hielo aún activo.
        return false;
      } else {
        // El Modo Hielo ha expirado, limpiar.
        await prefs.setBool(_kFraudActiveKey, false);
        await prefs.remove(_kFraudUnfreezeKey);
      }
    }

    // 2. S1-FIX6 (hallazgo 6): leer el timestamp persistido ANTES de
    //    sobrescribirlo. Antes se hacía _kLastKnownNowKey = nowMs y LUEGO se
    //    leía → el paso 4 comparaba nowMs consigo mismo: check muerto.
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final savedLastMs = prefs.getInt(_kLastKnownNowKey);

    // 3. Verificar DateTime.now() regresivo (memoria de la sesión actual).
    if (_lastKnownNowMs != null && nowMs < _lastKnownNowMs! - 60000) {
      // El usuario cambió la hora hacia atrás más de 60 segundos.
      await _triggerFraud(fire, prefs, nowMs,
          reason: 'DateTime.now() regresivo detectado');
      return false;
    }

    // 4. Verificar el último timestamp persistido (leído en el paso 2,
    //    ANTES de la escritura — así sí detecta cambios de hora entre
    //    sesiones: app cerrada, hora atrás, app reabierta).
    if (savedLastMs != null && nowMs < savedLastMs - 60000) {
      await _triggerFraud(fire, prefs, nowMs,
          reason: 'Timestamp persistido mayor que ahora');
      return false;
    }

    // Solo ahora persistir el nuevo valor conocido.
    _lastKnownNowMs = nowMs;
    await prefs.setInt(_kLastKnownNowKey, nowMs);

    // 5. Verificar drift contra NTP.
    final ntpMs = await _getNetworkTimeMillis();
    if (ntpMs > 0) {
      final drift = (nowMs - ntpMs).abs();
      if (drift > _maxDrift.inMilliseconds) {
        // Diferencia > 5 minutos = fraude.
        await _triggerFraud(fire, prefs, nowMs,
            reason: 'Drift NTP de ${drift ~/ 1000}s detectado');
        return false;
      }
    }

    return true;
  }

  /// Verifica si el Modo Hielo por fraude está activo.
  static Future<bool> isFraudActive() async {
    final prefs = await SharedPreferences.getInstance();
    final active = prefs.getBool(_kFraudActiveKey) ?? false;
    if (!active) return false;
    final unfreezeMs = prefs.getInt(_kFraudUnfreezeKey) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch >= unfreezeMs) {
      // Expiró, limpiar.
      await prefs.setBool(_kFraudActiveKey, false);
      await prefs.remove(_kFraudUnfreezeKey);
      return false;
    }
    return true;
  }

  /// Retorna cuándo expira el Modo Hielo (DateTime), o null si no está activo.
  static Future<DateTime?> fraudUnfreezeAt() async {
    final prefs = await SharedPreferences.getInstance();
    final active = prefs.getBool(_kFraudActiveKey) ?? false;
    if (!active) return null;
    final unfreezeMs = prefs.getInt(_kFraudUnfreezeKey) ?? 0;
    return DateTime.fromMillisecondsSinceEpoch(unfreezeMs);
  }

  /// Activa el estado de fraude: Modo Hielo 48h + hachazo -20 fuego.
  static Future<void> _triggerFraud(
    FireService fire,
    SharedPreferences prefs,
    int nowMs, {
    required String reason,
  }) async {
    await prefs.setBool(_kFraudActiveKey, true);
    final unfreezeMs = nowMs + _iceModeDuration.inMilliseconds;
    await prefs.setInt(_kFraudUnfreezeKey, unfreezeMs);

    // Aplicar hachazo de -20 fuego (vía el motor conductual existente).
    // El -20 se aplica sobre la intensidad actual, clamp 0..100.
    // fire.onAxe() aplica -50% y resetea racha; no queremos eso aquí.
    // Solo queremos -20 puntos adicionales como castigo.
    // Usamos devAdjustIntensity(-20) si existe, o applyFireDelta(-20).
    // FireService tiene devAdjustIntensity que aplica un delta al fuego.
    fire.devAdjustIntensity(-_axeFireCost);

    // Forzar activación del Modo Monje (Modo Hielo) durante 48h.
    // fire.setMonkMode(true) — el Modo Monje bloquea pases y peaje.
    // Pero necesitamos que dure 48h exactas, no hasta cancelación manual.
    // Lo gestionamos desde FireService al leer isFraudActive() en cada
    // restorePassTimer.

    // Expulsión forzosa: traer MainActivity al frente.
    try {
      await _channel.invokeMethod<bool>('forceExpulsionToHome');
    } catch (_) {}

    // Notificar a Supabase (silencioso si falla).
    // El payload se encola en la cola offline (SyncQueueService).
    // Aquí solo dejamos una marca para que el siguiente sync la envíe.
    await prefs.setString(
      'fuego_pending_fraud_event',
      '$nowMs|$reason|axe=-$_axeFireCost',
    );

    // Trigger de la cola offline.
    try {
      const MethodChannel('com.fuego.launcher/sync_queue')
          .invokeMethod<bool>('enqueueSync');
    } catch (_) {}
  }

  /// Consulta NTP pública (pool.ntp.org). Retorna el timestamp en millis,
  /// o -1 si falla (sin red, timeout, etc.).
  static Future<int> _getNetworkTimeMillis() async {
    try {
      // v6.3.0 (AUDITORÍA · ARRANQUE REHÉN DEL NTP): esta llamada cuelga
      // del init() del FireService → del primer frame del launcher. Con
      // una red que blackholea UDP (captive portal, túnel a medias), el
      // DNS + el socket de Kotlin podían tardar 5-8 s con la pantalla
      // en negro — contradiciendo el BLINDAJE ANR v5.5.0. Techo de 2 s:
      // si el NTP no contesta rápido, la verificación de drift se SALTA
      // (retorna 0 = desconocido) y el arranque sigue. Las comprobaciones
      // locales (reloj regresivo + timestamp persistido) siguen siendo
      // instantáneas y cubren la inmensa mayoría del fraude casual.
      final result = await _channel
          .invokeMethod<int>('getNetworkTimeMillis')
          .timeout(const Duration(seconds: 2));
      return result ?? -1;
    } catch (_) {
      return -1;
    }
  }
}
