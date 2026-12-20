// lib/services/navegante_service.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v10.0.0 «EL NAVEGANTE» — el canal del navegador de la casa.
// El trasplante de la .23 murió con las builds 9.x: el Navegante es
// ahora SU PROPIA clase Kotlin (premium, canon .85). Este servicio
// sigue siendo la llave de Dart:
//   · openNavegante([query | url]) — lo abre (con búsqueda o con
//     destino directo: la búsqueda del web .85 y los enlaces de la
//     casa llegan con su URL entera).
//   · consumeNavegantePays() — los minutos pagados en el GATE del
//     Navegante que la economía canónica aún no ha cobrado.
//
// El nombre del canal («com.fuego.launcher/navegante») y el método
// («openNavegante» + args «query»/«url») son los EXACTOS de la casa.
// ─────────────────────────────────────────────────────────────────

import 'package:flutter/services.dart';

class NaveganteService {
  static const MethodChannel _channel =
      MethodChannel('com.fuego.launcher/navegante');

  /// Abre el Navegante. [url] = destino directo; [query] = búsqueda.
  static Future<bool> openNavegante({String? query, String? url}) async {
    try {
      final args = <String, dynamic>{};
      if (url != null && url.trim().isNotEmpty) {
        args['url'] = url.trim();
      } else if (query != null && query.trim().isNotEmpty) {
        args['query'] = query.trim();
      }
      final res = await _channel.invokeMethod<bool>(
        'openNavegante',
        args.isEmpty ? null : args,
      );
      return res == true;
    } catch (_) {
      return false;
    }
  }

  /// v6.9.25: los minutos pagados en el GATE del Navegante real
  /// (trasplante de la .23) que la economía canónica aún no ha
  /// cobrado. Lee y VACÍA la lista nativa — mismo patrón atómico
  /// que consumeWallResisted. Devuelve [] si no hay nada (o si el
  /// trasplante no está — tests).
  static Future<List<int>> consumeNavegantePays() async {
    try {
      final res =
          await _channel.invokeMethod<List<dynamic>>('consumeNavegantePays');
      if (res == null) return const [];
      return res
          .map((e) => (e is num) ? e.toInt() : 0)
          .where((m) => m > 0)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
