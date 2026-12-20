// lib/services/tribe_service.dart
// ──────────────────────────────────────
// v4.5.0 (S3 EL JUEGO, decisión D7) — LA TRIBU: el fuego compartido
// de 2 a 6 amigos.
//
//   • Cada día se ve quién encendió y a qué hora.
//   • La tribu acumula una racha común que solo sobrevive si la
//     semana la aguanta el grupo.
//   • UN solo gesto social: ECHAR LEÑA — un toque que suma 1 punto
//     de fuego a un amigo, limitado a 1 por amigo y día.
//     Se da, no se compara: el gesto celebra al otro.
//
// LOCAL-FIRST: la tribu vive en el móvil desde ya (crear, código,
// miembros, leña diaria). El cruce por red (el +1 real al amigo, quién
// encendió y a qué hora) llega con el servidor de S4 — la migración
// SQL EL JUEGO ya trae las tablas `tribes` / `tribe_members` /
// `lena_events`, y `syncTribe()` intenta empujar el estado cada vez
// que cambia (silencioso si la tabla aún no existe).
//
// Regla comercial (canon): UNA tribu es gratis para siempre; tribus
// ilimitadas e historia de la tribu son PRO.
//
// Lugar: lib/services/tribe_service.dart

import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'supabase_service.dart';

class TribeService extends ChangeNotifier {
  static const _kTribeNameKey = 'fuego_tribu_nombre';
  static const _kTribeCodeKey = 'fuego_tribu_codigo';
  static const _kTribeSinceKey = 'fuego_tribu_desde';
  static const _kTribeMembersKey = 'fuego_tribu_miembros';
  static const _kLenaDayKey = 'fuego_tribu_lena_dia';
  static const _kLenaSentKey = 'fuego_tribu_lena_enviada';
  // v6.3.0 (AUDITORÍA · AMIGO RESUCITADO): exclusiones persistentes —
  // quitar a un amigo solo borraba local, y fetchRemoteState
  // (initState de la pantalla) reconstruía la lista desde el
  // servidor → el amigo «quitado» reaparecía al reabrir.
  static const _kRemovedFriendsKey = 'fuego_tribu_excluidos';

  /// Máximo de miembros (D7: 2-6 amigos — tú + 5).
  static const int maxMembers = 6;

  String? _name;
  String? _code;
  DateTime? _since;
  List<String> _members = [];
  // Leña enviada HOY: set de nombres de amigo.
  Set<String> _lenaSentToday = {};
  DateTime? _lenaDay;
  // v6.3.0: amigos quitados explícitamente (exclusión vs servidor).
  Set<String> _removedFriends = {};

  String? get name => _name;
  String? get code => _code;
  bool get hasTribe => _name != null && _code != null;
  List<String> get members => List.unmodifiable(_members);
  int get memberCount => _members.length + 1; // + tú
  bool get full => memberCount >= maxMembers;

  /// Días de vida de la tribu (la racha común nace con la tribu y
  /// solo sobrevive si la semana la aguanta el grupo — S4 la audita).
  int get commonStreakDays {
    if (_since == null) return 0;
    return DateTime.now().difference(_since!).inDays;
  }

  /// ¿Ya le echó leña a [friend] hoy? (1 por amigo y día).
  bool lenaSentToday(String friend) =>
      _lenaDay != null && _sameDay(_lenaDay!) && _lenaSentToday.contains(friend);

  // ─── Ciclo de vida ─────────────────────────────────────────────────

  /// Crear una tribu: nombre + código de invitación.
  /// v4.6.0: además intenta crearla en el SERVIDOR vía RPC create_tribe
  /// (migración PRODUCTO FINAL — silencioso si aún no está migrado).
  Future<void> create(String tribeName) async {
    _name = tribeName.trim().isEmpty ? 'MI TRIBU' : tribeName.trim().toUpperCase();
    _code = _generarCodigo();
    _since = DateTime.now();
    _members = [];
    _lenaSentToday = {};
    _lenaDay = null;
    await _persist();
    await _createOnServer();
    notifyListeners();
  }

  /// Unirse por código. v4.6.0: RPC join_tribe en el servidor + lectura
  /// del nombre REAL de la tribu y sus miembros (tabla pública).
  ///
  /// v6.3.0 (AUDITORÍA · UNIÓN FANTASMA): antes devolvía true con solo
  /// validar longitud ≥4 y dejaba _name = null → hasTribe seguía false
  /// → la pantalla volvía a «sin tribu» SIN ningún mensaje (y el código
  /// tecleado se perdía). Ahora:
  ///   • Con red: se VERIFICA que el código exista → false honesto si
  ///     no existe (la pantalla avisa «Código no encontrado»).
  ///   • Sin red: unión PROVISIONAL local-first con nombre = código
  ///     (el nombre real llega con la siguiente sincronización) —
  ///     nunca el limbo silencioso.
  Future<bool> join(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.length < 4) return false;
    // 1) Verificación honesta con red: ¿existe la tribu?
    bool? existsOnServer;
    try {
      final client = SupabaseService.client;
      if (client != null) {
        final row = await client
            .from('tribes')
            .select('name')
            .eq('code', clean)
            .maybeSingle();
        existsOnServer = row != null;
        if (row != null && row['name'] != null) {
          _name = (row['name'] as String).toUpperCase();
        }
      }
    } catch (_) {
      existsOnServer = null; // sin red: no sabemos — no castigar.
    }
    if (existsOnServer == false) return false; // verificado inexistente
    // 2) Materializar la unión (local-first).
    _code = clean;
    _since = DateTime.now();
    _members = [];
    _removedFriends = {};
    _name ??= 'TRIBU $clean'; // provisional hasta que la red diga más
    await _persist();
    await _joinOnServer();
    await fetchRemoteState();
    notifyListeners();
    return true;
  }

  /// Disolver / salir de la tribu.
  Future<void> leave() async {
    _name = null;
    _code = null;
    _since = null;
    _members = [];
    _lenaSentToday = {};
    _lenaDay = null;
    _removedFriends = {};
    await _persist();
    notifyListeners();
  }

  /// Invitar a un amigo (hasta 5 además de ti).
  Future<bool> addFriend(String friendName) async {
    final n = friendName.trim();
    if (n.isEmpty || full || _members.contains(n)) return false;
    _members.add(n);
    await _persist();
    await _joinOnServerFor(friendName);
    notifyListeners();
    return true;
  }

  Future<void> removeFriend(String friendName) async {
    _members.remove(friendName);
    _lenaSentToday.remove(friendName);
    // v6.3.0: la exclusión se PERSISTE — fetchRemoteState la respeta
    // (el amigo quitado no resucita al reabrir la pantalla).
    _removedFriends.add(friendName);
    await _persist();
    notifyListeners();
  }

  /// ECHAR LEÑA: registra el gesto del día hacia un amigo.
  /// v4.6.0 (PRODUCTO FINAL): el +1 REAL al amigo cruza por el servidor
  /// vía RPC echar_lena (sum week_fire del receptor, UNIQUE 1/día,
  /// anti auto-lenado — la regla vive en la base). El gesto local
  /// cuenta igual si no hay red: la intención se sincroniza luego.
  Future<bool> throwLena(String friendName) async {
    if (!hasTribe || lenaSentToday(friendName)) return false;
    _rolloverLenaDay();
    _lenaSentToday.add(friendName);
    await _persist();
    await _lenaOnServer(friendName);
    notifyListeners();
    return true;
  }

  // ─── Internos ──────────────────────────────────────────────────────

  void _rolloverLenaDay() {
    final now = DateTime.now();
    if (_lenaDay == null || !_sameDay(_lenaDay!)) {
      _lenaSentToday = {};
      _lenaDay = now;
    }
  }

  bool _sameDay(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  String _generarCodigo() {
    const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return 'TRIBU-${List.generate(4, (_) => chars[rng.nextInt(chars.length)]).join()}';
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _name = prefs.getString(_kTribeNameKey);
    _code = prefs.getString(_kTribeCodeKey);
    final sinceMs = prefs.getInt(_kTribeSinceKey);
    _since = sinceMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(sinceMs);
    try {
      final raw = prefs.getString(_kTribeMembersKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw);
        if (list is List) _members = list.map((e) => '$e').toList();
      }
    } catch (_) {}
    final lenaDayMs = prefs.getInt(_kLenaDayKey);
    _lenaDay = lenaDayMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lenaDayMs);
    try {
      final raw = prefs.getString(_kLenaSentKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw);
        if (list is List) _lenaSentToday = list.map((e) => '$e').toSet();
      }
    } catch (_) {}
    try {
      final raw = prefs.getString(_kRemovedFriendsKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw);
        if (list is List) _removedFriends = list.map((e) => '$e').toSet();
      }
    } catch (_) {}
    if (_lenaDay != null && !_sameDay(_lenaDay!)) {
      _lenaSentToday = {};
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    if (_name != null) {
      await prefs.setString(_kTribeNameKey, _name!);
    } else {
      await prefs.remove(_kTribeNameKey);
    }
    if (_code != null) {
      await prefs.setString(_kTribeCodeKey, _code!);
    } else {
      await prefs.remove(_kTribeCodeKey);
    }
    if (_since != null) {
      await prefs.setInt(_kTribeSinceKey, _since!.millisecondsSinceEpoch);
    }
    await prefs.setString(_kTribeMembersKey, jsonEncode(_members));
    await prefs.setInt(_kLenaDayKey,
        (_lenaDay ?? DateTime.now()).millisecondsSinceEpoch);
    await prefs.setString(_kLenaSentKey, jsonEncode(_lenaSentToday.toList()));
    await prefs.setString(
        _kRemovedFriendsKey, jsonEncode(_removedFriends.toList()));
  }

  // ─── v4.6.0 (PRODUCTO FINAL): el servidor de la TRIBU ──────────────
  // Todos silenciosos: sin migración o sin red, la tribu sigue viva
  // en local (local-first de siempre). Con la migración aplicada:
  // crear/unirse/leña cruzan por RPC SECURITY DEFINER (RLS permite
  // leer las tablas públicas pero bloquea la escritura directa).

  Future<void> _createOnServer() async {
    if (!hasTribe) return;
    try {
      final username = await SupabaseService.getUsername();
      await SupabaseService.client?.rpc('create_tribe', params: {
        'p_code': _code,
        'p_name': _name,
        'p_creator': username,
      });
    } catch (e) {
      debugPrint('[TribeService] createOnServer silencioso: $e');
    }
  }

  Future<void> _joinOnServer() => _joinOnServerFor(null);

  /// Une a [memberOrNull] (o a MÍ si null) a mi tribu en el servidor.
  Future<void> _joinOnServerFor(String? memberOrNull) async {
    if (!hasTribe) return;
    try {
      final who = memberOrNull ?? await SupabaseService.getUsername();
      await SupabaseService.client?.rpc('join_tribe', params: {
        'p_code': _code,
        'p_username': who,
        'p_display_name': who,
      });
    } catch (e) {
      debugPrint('[TribeService] joinOnServer silencioso: $e');
    }
  }

  /// El +1 REAL al amigo (sum week_fire del receptor en la base).
  Future<void> _lenaOnServer(String friend) async {
    if (!hasTribe) return;
    try {
      final username = await SupabaseService.getUsername();
      await SupabaseService.client?.rpc('echar_lena', params: {
        'p_code': _code,
        'p_from': username,
        'p_to': friend,
      });
    } catch (e) {
      debugPrint('[TribeService] lenaOnServer silencioso: $e');
    }
  }

  /// Lee del servidor el nombre REAL de la tribu y sus miembros
  /// (tablas públicas: tribes / tribe_members). Si hay miembros
  /// remotos, sustituyen la lista local: la verdad del grupo es la del
  /// grupo. Llamar al abrir la pantalla de la tribu.
  Future<void> fetchRemoteState() async {
    if (!hasTribe) return;
    try {
      final client = SupabaseService.client;
      if (client == null) return;

      // Nombre real de la tribu.
      final tribe = await client
          .from('tribes')
          .select('name')
          .eq('code', _code!)
          .maybeSingle();
      if (tribe != null && tribe['name'] != null) {
        final remoteName = (tribe['name'] as String).toUpperCase();
        if (_name != remoteName) {
          _name = remoteName;
          await _persist();
        }
      }

      // Miembros reales (si ya se unieron desde sus móviles).
      final members = await client
          .from('tribe_members')
          .select('username')
          .eq('tribe_code', _code!)
          .limit(maxMembers);
      if (members is List && members.isNotEmpty) {
        final username = await SupabaseService.getUsername();
        final remote = members
            .map((m) => (m['username'] ?? '') as String)
            .where((u) =>
                u.isNotEmpty &&
                u != username &&
                // v6.3.0: las exclusiones locales mandan sobre el
                // servidor — quitar a un amigo es una decisión que
                // la sincronización no puede deshacer.
                !_removedFriends.contains(u))
            .toSet()
            .toList();
        // Mezcla: remotos primero, locales que no estén ya.
        final merged = <String>[...remote];
        for (final m in _members) {
          if (!merged.contains(m) && merged.length < maxMembers - 1) {
            merged.add(m);
          }
        }
        _members = merged;
        await _persist();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[TribeService] fetchRemoteState silencioso: $e');
    }
  }
}
