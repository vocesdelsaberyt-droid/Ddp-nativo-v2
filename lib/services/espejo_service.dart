// lib/services/espejo_service.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v14.54.0 «LA REVERENCIA» — EL ESPEJO DE VERDAD.
//
// Orden del Director (bloque complementario §2):
//   «Comprueba si los datos que muestra son reales, de dónde
//   proceden, cómo se calculan… No inventes estadísticas ni
//   presentes estimaciones como si fueran mediciones exactas.»
//
// LA AUDITORÍA (el hallazgo que motivó este servicio):
//   El espejo de la casa web («LA PELÍCULA DEL FOCO», R39/40/41)
//   leía SU semana de `state.mirrorWeek` — un dato que en la app
//   real NADIE sembraba: vivían en el bundle los valores de
//   muestra (866/398/105/5) editables sólo en el taller. Es decir:
//   la pantalla existía, la fórmula era honesta… y los números,
//   teatro. Hoy el motor los calcula y los siembra:
//
//   · monkMin  — minutos de MONJE reales de la semana (log
//                persistente alimentado por cada sesión completada
//                en FireService.onMonkSessionCompleted: la misma
//                fuente que paga el fuego, NINGUNA otra).
//   · nightsKept — noches limpias de la semana (el cierre del día
//                que ya decide _trackPerfectWeek: una sola verdad).
//   · paseMin / normalMin — uso REAL del teléfono de la semana
//                (UsageStats del sistema, SOLO con el permiso
//                PACKAGE_USAGE_STATS concedido: apps con pase =
//                las del muro; normales = el resto, sin el launcher
//                ni el system UI). Sin permiso: null — y el espejo
//                lo DICE en vez de fingir un cero.
//
//   La semana del espejo es la última COMPLETA (lunes→domingo
//   pasados): la misma que congela el snapshot de LA SEMANA.
//
// Lugar: lib/services/espejo_service.dart
// ─────────────────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fire_calendar.dart';
import 'notario_service.dart';

class EspejoService {
  /// El log persistente: {'lunes-YYYY-MM-DD': {'focus': m, 'nights': n}}.
  /// Cuatro semanas de memoria — lo justo para el espejo y su futuro.
  static const _kLog = 'espejo_log_v1';

  // ── LA SEMANA ────────────────────────────────────────────────────

  /// La clave de la semana de un día (el lunes que la abre).
  static String weekKeyOf(DateTime day) {
    final monday = FireCalendar.mondayOf(day);
    String p2(int n) => n.toString().padLeft(2, '0');
    return '${monday.year.toString().padLeft(4, '0')}-'
        '${p2(monday.month)}-${p2(monday.day)}';
  }

  /// La última semana COMPLETA (lunes→domingo pasados): (inicio, fin).
  static (DateTime, DateTime) ultimaSemanaCompleta(DateTime now) {
    final thisMonday = FireCalendar.mondayOf(now);
    final start = thisMonday.subtract(const Duration(days: 7));
    final end = thisMonday.subtract(const Duration(days: 1));
    return (start, end);
  }

  // ── EL LOG (monje y noches: la verdad del motor) ─────────────────

  static Future<Map<String, Map<String, int>>> _leerLog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLog);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final out = <String, Map<String, int>>{};
      decoded.forEach((k, v) {
        if (k is String && v is Map) {
          out[k] = {
            'focus': (v['focus'] as num?)?.toInt() ?? 0,
            'nights': (v['nights'] as num?)?.toInt() ?? 0,
          };
        }
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  static Future<void> _escribirLog(Map<String, Map<String, int>> log) async {
    try {
      // Poda: sólo las 4 semanas más recientes.
      final claves = log.keys.toList()..sort();
      while (claves.length > 4) {
        log.remove(claves.removeAt(0));
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLog, jsonEncode(log));
    } catch (_) {}
  }

  /// Cada sesión de monje COMPLETADA suma sus minutos a su semana.
  /// La llama que paga el fuego es la que llena el espejo — una
  /// sola fuente de verdad.
  static Future<void> registrarMonje({
    required int minutes,
    required DateTime day,
  }) async {
    if (minutes <= 0) return;
    final log = await _leerLog();
    final k = weekKeyOf(day);
    final e = log.putIfAbsent(k, () => {'focus': 0, 'nights': 0});
    e['focus'] = (e['focus'] ?? 0) + minutes;
    await _escribirLog(log);
  }

  /// Cada noche limpia que cierra suma una a su semana.
  static Future<void> registrarNocheLimpia(DateTime closedDay) async {
    final log = await _leerLog();
    final k = weekKeyOf(closedDay);
    final e = log.putIfAbsent(k, () => {'focus': 0, 'nights': 0});
    e['nights'] = (e['nights'] ?? 0) + 1;
    await _escribirLog(log);
  }

  // ── EL DATO (lo que la casa siembra en el espejo) ────────────────

  /// Caché en memoria del uso de la semana (la consulta al sistema
  /// cuesta; una por semana basta).
  static String? _cacheWeekKey;
  static Map<String, int>? _cacheUso;

  /// El contrato del espejo:
  /// {
  ///   'paseMin': int?    — uso en apps del muro (null sin permiso)
  ///   'normalMin': int?  — uso en apps normales (null sin permiso)
  ///   'monkMin': int     — minutos de monje reales
  ///   'nightsKept': int  — noches limpias
  ///   'permiso': bool    — ¿el usuario concedió acceso de uso?
  ///   'listo': bool      — ¿hay una semana REAL que mirar?
  ///   'weekLabel': 'DD/MM → DD/MM'
  /// }
  static Future<Map<String, Object?>> dato({DateTime? now}) async {
    final hoy = now ?? DateTime.now();
    final (ini, fin) = ultimaSemanaCompleta(hoy);
    final k = weekKeyOf(ini);
    final log = await _leerLog();
    final entrada = log[k] ?? {'focus': 0, 'nights': 0};
    final monkMin = entrada['focus'] ?? 0;
    final nightsKept = entrada['nights'] ?? 0;

    // El uso del sistema: sólo con permiso, sólo una vez por semana.
    var permiso = false;
    Map<String, int>? uso;
    try {
      permiso = await NotarioService.hasPermission();
    } catch (_) {
      permiso = false;
    }
    if (permiso) {
      if (_cacheWeekKey == k && _cacheUso != null) {
        uso = _cacheUso;
      } else {
        final walled = await _leerMuro();
        uso = await NotarioService.weekUsage(
          startMs: ini.millisecondsSinceEpoch,
          endMs: fin.millisecondsSinceEpoch +
              const Duration(days: 1).inMilliseconds,
          walledPackages: walled,
        );
        _cacheWeekKey = k;
        _cacheUso = uso;
      }
    } else {
      _cacheWeekKey = null;
      _cacheUso = null;
    }

    final paseMin =
        uso == null ? null : ((uso['walledMs'] ?? 0) / 60000).round();
    final normalMin =
        uso == null ? null : ((uso['normalMs'] ?? 0) / 60000).round();

    // ¿Hay una semana REAL que mirar? El monje y las noches son
    // verdad del motor; el uso, verdad del sistema. Con cualquiera
    // de las dos, el espejo tiene algo honesto que contar.
    final hayMotor = monkMin > 0 || nightsKept > 0;
    final hayUso =
        uso != null && ((uso['walledMs'] ?? 0) + (uso['normalMs'] ?? 0)) > 0;
    final listo = hayMotor || hayUso;

    String p2(int n) => n.toString().padLeft(2, '0');
    return {
      'paseMin': paseMin,
      'normalMin': normalMin,
      'monkMin': monkMin,
      'nightsKept': nightsKept > 7 ? 7 : nightsKept,
      'permiso': permiso,
      'listo': listo,
      'weekLabel':
          '${p2(ini.day)}/${p2(ini.month)} → ${p2(fin.day)}/${p2(fin.month)}',
    };
  }

  /// El muro del motor (apps vigiladas) — resuelto desde el
  /// SharedPreferences del motor.
  static Future<Set<String>> _leerMuro() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList('fuego_blacklist') ?? const [];
      return raw.where((s) => s.trim().isNotEmpty).toSet();
    } catch (_) {
      return const {};
    }
  }

  /// Datos de PRUEBA para el simulador del taller — plausibles,
  /// marcados como simulación y JAMÁS persistentes.
  static Map<String, Object?> datoSimulado({int seed = 7}) {
    final r = (seed * 2654435761) % 1000 / 1000.0;
    final paseMin = 640 + (r * 500).round(); // 10h24 + algo
    final normalMin = 300 + ((1 - r) * 300).round();
    return {
      'paseMin': paseMin,
      'normalMin': normalMin,
      'monkMin': 95 + (r * 40).round(),
      'nightsKept': 4 + ((r * 3).floor().clamp(0, 3)),
      'permiso': true,
      'listo': true,
      'sim': true,
      'weekLabel': 'SIMULACIÓN',
    };
  }

  /// Para los tests: limpiar la caché de uso.
  @visibleForTesting
  static void limpiarCache() {
    _cacheWeekKey = null;
    _cacheUso = null;
  }
}
