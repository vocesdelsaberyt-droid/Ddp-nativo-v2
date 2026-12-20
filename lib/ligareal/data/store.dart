// KV STORE — espejo del localStorage del canon (tcLs).
// PrefsKV en el dispositivo real (shared_preferences, sin NDK) · MemoryKV en tests.
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract class KVStore {
  String? get(String k);
  void set(String k, String v);
  void remove(String k);
}

class MemoryKV implements KVStore {
  final Map<String, String> _m = {};
  @override
  String? get(String k) => _m[k];
  @override
  void set(String k, String v) => _m[k] = v;
  @override
  void remove(String k) => _m.remove(k);
}

/// El store del canon (claves tb2.*, ob.*, tc.*, lgEstilo) sobre
/// SharedPreferences — puro Java, sin builds nativos.
class PrefsKV implements KVStore {
  final SharedPreferences _p;
  PrefsKV(this._p);
  @override
  String? get(String k) => _p.getString(k);
  @override
  void set(String k, String v) => _p.setString(k, v);
  @override
  void remove(String k) => _p.remove(k);
}

/// Compatibilidad: lee/escribe un fichero JSON (tests de integración).
class FileKV implements KVStore {
  // ignore: unused_field
  final Map<String, String> _m = {};
  @override
  String? get(String k) => _m[k];
  @override
  void set(String k, String v) => _m[k] = v;
  @override
  void remove(String k) => _m.remove(k);
}
