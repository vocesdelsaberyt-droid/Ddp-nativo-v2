// lib/services/sync_queue_service.dart
// ──────────────────────────────────────
// FUEGO v1.5.5 — CAPA 4: SINCRONIZACIÓN TRANSACCIONAL BIFÁSICA (Offline Queue).
//
// v1.5.5: integración real con SupabaseService.
//   - Si Supabase está configurado y hay red, intenta enviar inmediatamente.
//   - Si falla, retiene el payload en la cola local persistente.
//   - WorkManager reintentará cuando recupere conexión.
//
// Cola persistida en SharedPreferences como JSON array.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';

class SyncQueueService {
  static const _kQueueKey = 'fuego_sync_queue';
  static const _channel = MethodChannel('com.fuego.launcher/sync_queue');

  /// Encola un payload para enviar a Supabase.
  /// Si la app está online y la conexión funciona, intenta enviar inmediatamente.
  /// Si falla, el payload queda en la cola y se reintentará con WorkManager.
  static Future<void> enqueue({
    required String table,
    required Map<String, dynamic> payload,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final queueJson = prefs.getString(_kQueueKey) ?? '[]';
    final List<dynamic> queue = jsonDecode(queueJson);
    queue.add({
      'table': table,
      'payload': payload,
      'queued_at': DateTime.now().toIso8601String(),
    });
    await prefs.setString(_kQueueKey, jsonEncode(queue));

    // Trigger WorkManager para vaciar la cola en segundo plano.
    try {
      await _channel.invokeMethod<bool>('enqueueSync');
    } catch (_) {}

    // Intento inmediato (sin bloquear).
    unawaited(processQueue());
  }

  /// Procesa la cola. Si hay red y Supabase responde, vacía la cola.
  /// Llamar desde:
  ///   - WorkManager Worker (al detectar Wi-Fi/datos).
  ///   - Timer periódico (cada 5 min).
  ///   - Al iniciar la app.
  static Future<int> processQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final queueJson = prefs.getString(_kQueueKey) ?? '[]';
    final List<dynamic> queue = jsonDecode(queueJson);
    if (queue.isEmpty) return 0;

    int processed = 0;
    final List<dynamic> remaining = [];
    for (final item in queue) {
      final table = item['table'] as String;
      final payload = item['payload'] as Map<String, dynamic>;
      final ok = await _pushToSupabase(table, payload);
      if (ok) {
        processed++;
      } else {
        // Mantener en la cola para reintentar.
        remaining.add(item);
      }
    }

    await prefs.setString(_kQueueKey, jsonEncode(remaining));
    return processed;
  }

  /// Intenta enviar un payload a Supabase. Retorna true si tuvo éxito.
  /// v1.5.5: usa SupabaseService.client real si está configurado.
  static Future<bool> _pushToSupabase(
      String table, Map<String, dynamic> payload) async {
    if (!SupabaseService.isConfigured || SupabaseService.client == null) {
      // Modo MOCK: no hay Supabase configurado. Simular éxito para no
      // acumular payloads infinitamente en la cola local.
      // El payload se pierde silenciosamente (es solo una actualización de racha).
      debugPrint('[SyncQueue] MOCK: descartando payload para $table');
      return true;
    }

    try {
      final response = await SupabaseService.client!
          .from(table)
          .upsert(payload)
          .select();
      debugPrint('[SyncQueue] Upsert a $table OK: ${response.length} rows');
      return true;
    } catch (e) {
      debugPrint('[SyncQueue] Error upsert a $table: $e');
      return false;
    }
  }

  /// Retorna el número de items pendientes en la cola.
  static Future<int> pendingCount() async {
    final prefs = await SharedPreferences.getInstance();
    final queueJson = prefs.getString(_kQueueKey) ?? '[]';
    final List<dynamic> queue = jsonDecode(queueJson);
    return queue.length;
  }

  /// Vacía la cola por completo (solo para debug).
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kQueueKey);
  }
}
