// lib/services/crash_guard_service.dart
// ─────────────────────────────────────────
// FUEGO v5.5.0 «BLINDAJE» — el guardián de errores.
//
// PROBLEMA QUE RESUELVE: la auditoría maestra v2 encontró que el
// producto NO tenía crash reporting. Con 50.000 usuarios, un crash
// que solo reproduce el 0,5% de la gente son 250 usuarios perdidos
// de los que NUNCA sabremos por qué se fueron. Google Play Console
// solo reporta los crashes NATIVOS; los errores Dart capturados
// por Flutter quedan invisibles.
//
// QUÉ CAPTURA (instalado en main(), primero de todo):
//   1. FlutterError.onError        → errores de build/layout/paint
//   2. PlatformDispatcher.onError  → errores async de la zona raíz
//   3. runZonedGuarded(main)       → última red de seguridad
//
// QUÉ HACE CON CADA ERROR:
//   · LOCAL: buffer circular en SharedPreferences (últimos 25) —
//     diagnóstico en el propio móvil, sin herramientas ni USB.
//   · REMOTO (best-effort): RPC log_crash en Supabase, fire-and-
//     forget, deduplicado por firma + techo de 5 envíos/día. El
//     servidor aplica SU PROPIO techo (anti-abuso, maestro v1.3).
//
// PRIVACIDAD (PRIVACIDAD.md §datos): viaja SOLO el stack trace
// (sanitizado, máx. 4.000 chars), la versión de la app y la de
// Android. CERO PII: sin nombre, sin email, sin lista de apps, sin
// contenido del usuario. El UUID anónimo solo si ya hay sesión de
// liga (si no, va sin user_id: igual de útil para agregar por firma).
//
// FILOSOFÍA: un launcher que FALLA debe fallar RUIDOSAMENTE para
// nosotros y SILENCIOSAMENTE para el usuario. Capturamos, seguimos
// vivos, y el siguiente arranque sale limpio.

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:shared_preferences/shared_preferences.dart';

import 'supabase_service.dart';
import 'app_version.dart';

/// Techo de envíos remotos por día (el servidor tiene el suyo propio).
const int _kMaxUploadsPerDay = 5;

/// Cuántos errores guarda el buffer local (los más recientes).
const int _kMaxLocalBuffer = 25;

/// Cuántas firmas recordamos como «ya enviadas» (evita re-envíos).
const int _kMaxSignatures = 40;

/// Límite de caracteres del stack que viaja al servidor.
const int _kMaxStackChars = 4000;

class CrashGuard {
  /// Versión de la app para el informe (se pisa con cada release).
  /// v6.3.0 (AUDITORÍA): venía congelada en 5.7.0 desde v5.7 — todos
  /// los crash reports viajaban mal etiquetados y el triaje por
  /// versión en el servidor era inservible. De ahora en adelante se
  /// actualiza EN CADA bump (mismo commit que pubspec/_kAppVersion).
  // v17.8.0 · LA VOZ ÚNICA: AppVersion.appVersion (mismo commit que
  // pubspec.yaml — el banco lo exige test/rescate_total_v1780_test.dart).
  static const String appVersion = AppVersion.appVersion;

  // ═══════════════════════════════════════════════════════════════
  // INSTALACIÓN — llamar desde main() antes de todo lo demás.
  // NUNCA lanza: un guardián que rompe es un guardián inútil.
  // ═══════════════════════════════════════════════════════════════

  /// Conecta FlutterError.onError (errores de build/layout/paint)
  /// y PlatformDispatcher.onError (errores async de la zona raíz).
  static void install() {
    // 1 · Errores del framework Flutter.
    FlutterError.onError = (FlutterErrorDetails details) {
      _record(
        details.exception,
        details.stack,
        zone: 'framework',
        context: details.context?.toString(),
      );
      // En debug mantenemos la consola roja de Flutter.
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
    };

    // 2 · Errores async no capturados por ninguna zona +
    //     platform channels. Devolver true = «manejado»: el
    //     proceso sigue vivo y el launcher sigue siendo launcher.
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      _record(error, stack, zone: 'platform');
      return true;
    };
  }

  /// Registro manual para catches que quieren dejar constancia sin
  /// morir (p. ej. fallos de persistencia en FireService).
  static Future<void> report(
    Object error,
    StackTrace? stack, {
    String zone = 'manual',
  }) async {
    await _record(error, stack, zone: zone);
  }

  // ═══════════════════════════════════════════════════════════════
  // v14.26 · EL DIAGNÓSTICO TEMPORAL — instrumentación pedida por
  // la auditoría para verificar que el «reinicio espontáneo a
  // Home» NO vuelve. Un anillo LIVIANO (40 entradas, sólo texto
  // corto) en SharedPreferences: cada arranque de proceso, cada
  // verdad del motor y su destino (parche/semilla/serena), cada
  // ciclo de vida y cada recarga del guardián quedan escritos con
  // su hora. Nada viaja al servidor: es una huella LOCAL para
  // leer con el próximo reporte del Director (o vía adb logcat
  // con la etiqueta [FUEGO-DIAG]).
  // ═══════════════════════════════════════════════════════════════

  static const String _kDiagKey = 'fuego.diag.v14260';
  static const int _kDiagMax = 40;

  /// Un latido del diagnóstico: 'proc-start', 'push → patch:…',
  /// 'reload serena', 'resume', 'despertar', 'no-abre:pkg'…
  static Future<void> diag(String k, [String? v]) async {
    final line =
        '${DateTime.now().toIso8601String()}|$k|${(v ?? '').trim()}';
    debugPrint('[FUEGO-DIAG] $k ${v ?? ''}');
    try {
      final prefs = await SharedPreferences.getInstance();
      final ring = prefs.getStringList(_kDiagKey) ?? <String>[];
      ring.add(line);
      if (ring.length > _kDiagMax) {
        ring.removeRange(0, ring.length - _kDiagMax);
      }
      await prefs.setStringList(_kDiagKey, ring);
    } catch (_) {
      // El diagnóstico JAMÁS rompe la app que observa.
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Núcleo — jamás lanza, jamás bloquea.
  // ═══════════════════════════════════════════════════════════════

  static Future<void> _record(
    Object error,
    StackTrace? stack, {
    required String zone,
    String? context,
  }) async {
    try {
      // PlatformException: conservar code/message (lo valioso) y
      // recortar detailschannel (suele repetir lo mismo 3 veces).
      final errorLine = error is PlatformException
          ? 'PlatformException(${error.code}): ${error.message ?? ''}'
          : error.toString().split('\n').first;
      final signature = _signatureOf(errorLine);

      // Primeras 8 líneas del stack — suficiente para triaje y
      // payload liviano.
      var stackText = '';
      if (stack != null) {
        stackText = stack.toString().split('\n').take(8).join('\n');
        if (stackText.length > _kMaxStackChars) {
          stackText = stackText.substring(0, _kMaxStackChars);
        }
      }

      final entry = <String, dynamic>{
        'ts': DateTime.now().toIso8601String(),
        'zone': zone,
        'context': context,
        'error': _clip(errorLine, 300),
        'stack': stackText,
        'os': _osVersion,
        'app': appVersion,
      };

      // LOCAL: buffer circular (siempre, incluso sin red).
      await _appendLocal(entry);

      // REMOTO: dedup + techo diario, fire-and-forget.
      unawaited(_uploadIfNew(signature, entry));
    } catch (_) {
      // El guardián JAMÁS rompe la app que protege.
    }
  }

  /// Firma del error: primera línea normalizada. Dos crashes con la
  /// misma causa → misma firma → al servidor llega UNO solo.
  /// Se enmascaran direcciones de memoria y números (ids/posiciones
  /// que harían firmas distintas para el mismo bug).
  static String _signatureOf(String errorLine) {
    var clean = errorLine
        .replaceAll(RegExp(r'0x[0-9a-fA-F]+'), '0xADDR')
        .replaceAll(RegExp(r'\d+'), 'N');
    if (clean.length > 120) clean = clean.substring(0, 120);
    return clean;
  }

  static String get _osVersion {
    try {
      return '${Platform.operatingSystem} '
          '${Platform.operatingSystemVersion}';
    } catch (_) {
      return 'unknown';
    }
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : s.substring(0, max);

  // ─── LOCAL: buffer circular en SharedPreferences ───────────────

  static const String _kLocalKey = 'crash_buffer_v1';

  static Future<void> _appendLocal(Map<String, dynamic> entry) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kLocalKey) ?? <String>[];
    // Una línea legible a simple vista (separador ┃).
    final line = [
      entry['ts'],
      entry['zone'],
      entry['error'],
      if ((entry['context'] as String?)?.isNotEmpty == true)
        'ctx:${entry['context']}',
      entry['os'],
    ].join(' ┃ ');
    raw.insert(0, line);
    if (raw.length > _kMaxLocalBuffer) {
      raw.removeRange(_kMaxLocalBuffer, raw.length);
    }
    await prefs.setStringList(_kLocalKey, raw);
  }

  /// Lectura del buffer local (diagnóstico avanzado).
  static Future<List<String>> readBuffer() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_kLocalKey) ?? const <String>[];
  }

  // ─── REMOTO: dedup + techo diario + fire-and-forget ────────────

  static const String _kSentKey = 'crash_sent_signatures';
  static const String _kDayKey = 'crash_upload_day';
  static const String _kCountKey = 'crash_upload_count';

  static Future<void> _uploadIfNew(
    String signature,
    Map<String, dynamic> entry,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = '${now.year}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';

      // Techo diario de envíos.
      final day = prefs.getString(_kDayKey);
      var count = prefs.getInt(_kCountKey) ?? 0;
      if (day != today) {
        count = 0;
        await prefs.setString(_kDayKey, today);
        await prefs.setInt(_kCountKey, 0);
      }
      if (count >= _kMaxUploadsPerDay) return;

      // Dedup por firma.
      final sent = prefs.getStringList(_kSentKey) ?? <String>[];
      if (sent.contains(signature)) return;

      final ok = await SupabaseService.logCrash(
        signature: signature,
        errorText: entry['error'] as String,
        stackText: entry['stack'] as String,
        zone: entry['zone'] as String,
        appVersion: entry['app'] as String,
        osVersion: entry['os'] as String,
      );
      if (!ok) return; // sin red/servidor: quedará en el buffer local

      sent.insert(0, signature);
      if (sent.length > _kMaxSignatures) {
        sent.removeRange(_kMaxSignatures, sent.length);
      }
      await prefs.setStringList(_kSentKey, sent);
      await prefs.setInt(_kCountKey, count + 1);
    } catch (_) {
      // Silencio total: la app del usuario sigue perfecta.
    }
  }
}
