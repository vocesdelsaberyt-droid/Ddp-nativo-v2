// lib/services/notario_service.dart
// ─────────────────────────────────────
// v4.3.0 (FASE BLINDAJE) — EL NOTARIO.
//
// Auditoría diaria de FUGAS: uso de apps enemiga POR FUERA de las
// puertas oficiales (pases mindful, cuarto intento, prórroga).
//
// REGLA DE LA FUGA (canon v3.1, explicada fácil):
//   fuga = enemiga_total_del_día − tiempo_en_pases > 60 segundos.
//
//   • Día de fuga 1        → AVISO: «tu racha está en riesgo».
//   • Día de fuga 2 SEGUIDO → la racha muere al cierre del día.
//     (Un tropiezo es humano y se avisa; dos seguidos es una decisión.)
//   • El CONTADOR DE VIDA nunca muere (los días limpios acumulados
//     son historia, no racha).
//
// Fuente de datos: UsageStatsManager.queryAndAggregateUsageStats
// (AGREGADOS diarios — sobreviven semanas aunque nos maten el proceso;
// los eventos solo duran "unos pocos días" según los docs de Android).
//
// Sin permiso de uso (PACKAGE_USAGE_STATS): el notario queda INACTIVO.
// Degradación honesta: sin auditoría retroactiva, pero el escudo de
// accesibilidad (testigo) sigue protegiendo la liga en tiempo real.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NotarioService {
  static const _channel = MethodChannel('com.fuego.launcher/notario');

  /// Umbral de fuga: más de 60s de enemiga fuera de puertas en el día.
  /// (60s descarta falsos positivos: thumbnails en el drawer, widgets,
  /// notificaciones que se cuentan como foreground de un instante.)
  static const int fugaThresholdMs = 60 * 1000;

  /// ¿El usuario concedió acceso de uso? (Ajustes → Control de uso).
  static Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasUsageStatsPermission') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Abrir Ajustes → Control de uso (concesión manual del permiso).
  static Future<void> openSettings() async {
    try {
      await _channel.invokeMethod('openUsageStatsSettings');
    } catch (_) {}
  }

  /// Auditar un rango [startMs, endMs] (epoch ms).
  /// Devuelve {enemyMs, passMs, fugaMs} o null si no se puede auditar
  /// (sin permiso, canal caído, etc.).
  static Future<Map<String, dynamic>?> auditRange({
    required int startMs,
    required int endMs,
    required Set<String> restrictedPackages,
    required int passSeconds,
  }) async {
    if (restrictedPackages.isEmpty) return null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'auditRange',
        {
          'startMs': startMs,
          'endMs': endMs,
          'restrictedPackages': restrictedPackages.toList(),
          'passSeconds': passSeconds,
        },
      );
      return res;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// ¿El resultado de una auditoría constituye FUGA?
  /// Se expone como método puro para los tests del canon.
  static bool isFuga(Map<String, dynamic>? audit) {
    if (audit == null) return false;
    final fugaMs = (audit['fugaMs'] as num?)?.toInt() ?? 0;
    return fugaMs > fugaThresholdMs;
  }
  /// v14.54 · EL AVISO REAL, AL INSTANTE — el botón del taller:
  /// dispara EL ENCENDIDO tal cual llegará a las 07:30 (con los
  /// datos reales del disco). Sólo lo muestra; no programa nada.
  static Future<bool> simularAvisoFuego() async {
    try {
      return await _channel.invokeMethod<bool>('simularAvisoFuego') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// v14.54 · EL ESPEJO DE VERDAD — el uso REAL de una semana,
  /// clasificado: apps del muro (con pase) vs apps normales.
  /// Devuelve {walledMs, normalMs} o null si no se puede consultar
  /// (sin permiso, canal caído). El launcher y el system UI no
  /// cuentan: el espejo mira al USUARIO, no a la casa.
  static Future<Map<String, int>?> weekUsage({
    required int startMs,
    required int endMs,
    required Set<String> walledPackages,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'weekUsage',
        {
          'startMs': startMs,
          'endMs': endMs,
          'walledPackages': walledPackages.toList(),
        },
      );
      if (res == null) return null;
      return {
        'walledMs': (res['walledMs'] as num?)?.toInt() ?? 0,
        'normalMs': (res['normalMs'] as num?)?.toInt() ?? 0,
      };
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
