// CONFIG DE LA LIGA — assets/league.json (o valores por defecto).
// El launcher puede activar la liga real SIN tocar Dart: edita el JSON
// (mode: "supabase" + URL + anon key) y recompila. URL vacía o caída =
// simulación local — la app JAMÁS se rompe por la red.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class LeagueConfig {
  final String mode; // local | supabase
  final String supabaseUrl;
  final String anonKey;
  final int pollSeconds;
  final int boardSize;

  const LeagueConfig({
    this.mode = 'local',
    this.supabaseUrl = '',
    this.anonKey = '',
    this.pollSeconds = 60,
    this.boardSize = 30,
  });

  bool get wantsRemote =>
      mode == 'supabase' && supabaseUrl.startsWith('http') && anonKey.length > 20;

  static const LeagueConfig fallback = LeagueConfig();

  static LeagueConfig fromJson(Map<String, dynamic> j) => LeagueConfig(
        mode: '${j['mode'] ?? 'local'}',
        supabaseUrl: '${j['supabaseUrl'] ?? ''}'.trim(),
        anonKey: '${j['anonKey'] ?? ''}'.trim(),
        pollSeconds: (j['pollSeconds'] as num?)?.toInt() ?? 60,
        boardSize: (j['boardSize'] as num?)?.toInt() ?? 30,
      );

  /// Carga assets/league.json. Cualquier fallo → fallback local.
  static Future<LeagueConfig> load() async {
    try {
      final txt = await rootBundle.loadString('assets/league.json');
      final j = jsonDecode(txt);
      if (j is Map<String, dynamic>) return fromJson(j);
    } catch (_) {}
    return fallback;
  }
}
