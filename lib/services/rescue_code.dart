// lib/services/rescue_code.dart
// v15.9.3 · EL CÓDIGO DE RESCATE — la respuesta del Director a «si cambio
// de móvil lo pierdo todo». Exporta TODO el estado del jugador (las prefs
// que empiezan por "fuego" — bóveda + servicio + economía — más las
// claves PRO_* y la vibración: lo ganado para siempre viaja) a un código
// humano FUEGO-XXXX-XXXX-XXXX-XXXX que se puede copiar en papel; y lo
// restaura en el dispositivo nuevo.
//
// Diseño (máximo rigor, mínimo fricción):
//   1. Recoger las prefs "fuego*", "pro_*" y "vibration_intensity".
//   2. JSON → UTF-8 → ZLib (dart:io) → bytes compactos.
//   3. Bytes → Base32 de 32 símbolos ÚNICOS (sin 1/O/I/L; el 0 es
//      inequívoco porque la O no está en el alfabeto).
//   4. Checksum CRC32 de los datos ANTES del prefijo: los últimos 2
//      caracteres del código lo llevan (10 bits → 2×5 bits exactos) →
//      un dígito mal copiado se detecta al importar, no tras restaurar.
//   5. Formato: FUEGO-XXXXX-XXXXX-XXXXX-XXXXX-XXXXX-XX
//      (datos Base32 + 2 símbolos de CRC).
//
// v16.1.1 · CURA DEL ALFABETO (auditoría): el alfabeto de la v15.9.3
// tenía 31 símbolos con comentario de «30» y el Base32 real añadía W y X
// DUPLICADOS (33 entradas): codificaba 31→'W' pero decodificaba 'W'→20 —
// el round-trip corrompía casi TODOS los códigos (el CRC lo delataba y
// el import rechazaba) y el índice `crc ~/ 30` desbordaba un alfabeto de
// 31. Ahora: UN solo alfabeto de 32 símbolos únicos para codificar,
// decodificar y validar, y el CRC se empaqueta con desplazamientos de 5
// bits exactos. Formato: __v = 161100.
//
// Honradez: el código lleva el fuego, la racha, los pases, la tregua, la
// Liga, el monje, el PRO y la vibración. También viaja la blocklist
// (v15.9.4: las apps enemigas elegidas). NO viaja el historial del
// Navegante (vive en su propio almacén nativo).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show MethodChannel;
import 'package:shared_preferences/shared_preferences.dart';

class RescueCode {
  /// v16.1.1 · El alfabeto ÚNICO de 32 símbolos (5 bits exactos, cero
  /// duplicados). Letras A–Z sin I/L/O (confusas con 1/1/0) + dígito 0
  /// (inequívoco: la O no existe aquí) + dígitos 2–9 sin el 1.
  static const String _b32 = 'ABCDEFGHJKMNPQRSTUVWXYZ023456789';

  /// Versión del formato del código (para migraciones futuras).
  static const int _kFormato = 161100;

  /// ¿La clave viaja en el código de rescate? Todo lo que el jugador
  /// ha ganado o configurado de verdad: economía/servicio (fuego.*),
  /// estatus PRO ganado por mérito (pro_*) y la preferencia de
  /// vibración. v16.1.1 (auditoría): antes el PRO se perdía al mudar
  /// de móvil, contradiciendo «lo ganado para siempre».
  static bool _viaja(String k) =>
      k.startsWith('fuego') ||
      k.startsWith('pro_') ||
      k == 'vibration_intensity';

  static const String prefijo = 'FUEGO';

  /// Exporta: devuelve el código FUEGO-… con todo el estado.
  static Future<String> exportar() async {
    final prefs = await SharedPreferences.getInstance();
    final mapa = <String, Object>{};
    for (final k in prefs.getKeys()) {
      if (!_viaja(k)) continue;
      final v = prefs.get(k);
      if (v == null) continue;
      if (v is List) {
        mapa[k] = v; // SharedPreferences solo guarda List<String>
      } else if (v is bool || v is int || v is double || v is String) {
        mapa[k] = v;
      }
    }
    // v15.9.4 · LA BLOCKLIST VIAJA (auditoría de producto): las apps
    // elegidas son el coste de setup real — sin ellas, migrar de móvil
    // es volver a empezar a mano. Se piden al FireState nativo (la
    // misma fuente que el Muro) y viajan como lista propia.
    try {
      final enemies = await MethodChannel('com.fuego.launcher/notario')
          .invokeListMethod<String>('snapshotEnemies');
      if (enemies != null && enemies.isNotEmpty) {
        mapa['__enemies'] = enemies;
      }
    } catch (_) {}
    if (mapa.isEmpty) {
      throw StateError('Nada que rescatar: la casa está recién nacida.');
    }
    mapa['__v'] = _kFormato; // versión del formato (migraciones futuras)

    final json = jsonEncode(mapa);
    final zlib = ZLibCodec(level: 9);
    final comprimido =
        Uint8List.fromList(zlib.encode(utf8.encode(json)));

    // Base32 de 32 símbolos únicos: 5 bits por símbolo, round-trip exacto.
    final datos = _aBase32(comprimido);
    final crc = _crc32(comprimido) & 0x3FF; // 10 bits → 2 símbolos de 5 bits
    final check = _b32[(crc >> 5) & 31] + _b32[crc & 31];
    final crudo = datos + check;

    // Agrupar en bloques de 5 con guiones (fácil de leer en voz alta).
    final buf = StringBuffer(prefijo);
    for (var i = 0; i < crudo.length; i += 5) {
      buf.write('-');
      buf.write(crudo.substring(
          i, i + 5 > crudo.length ? crudo.length : i + 5));
    }
    return buf.toString();
  }

  /// Importa: valida el checksum y restaura TODO el estado.
  /// Devuelve el número de claves restauradas.
  /// `sobrescribir: true` pisa el estado actual (flujo de dispositivo nuevo).
  static Future<int> importar(String codigo,
      {bool sobrescribir = true}) async {
    final limpio = codigo.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (!limpio.startsWith(prefijo)) {
      throw const FormatException('No es un código FUEGO (falta el prefijo).');
    }
    final crudo = limpio.substring(prefijo.length);
    if (crudo.length < 10) {
      throw const FormatException('Código incompleto.');
    }
    final datos = crudo.substring(0, crudo.length - 2);
    final check = crudo.substring(crudo.length - 2);

    // validar símbolos (el MISMO alfabeto que codifica: cero dúos)
    for (final c in crudo.split('')) {
      if (!_b32.contains(c)) {
        throw FormatException('Símbolo no válido: «$c».');
      }
    }

    final bytes = _deBase32(datos);
    final crc = _crc32(bytes) & 0x3FF;
    final esperado = _b32[(crc >> 5) & 31] + _b32[crc & 31];
    if (esperado != check) {
      throw const FormatException(
          'El código no cuadra (checksum). Revisa los caracteres — un '
          'símbolo mal copiado lo delata.');
    }

    final zlib = ZLibCodec(level: 9);
    final json = utf8.decode(zlib.decode(bytes));
    final mapa = jsonDecode(json) as Map<String, dynamic>;
    final version = (mapa['__v'] as int?) ?? 0;
    if (version > _kFormato) {
      throw const FormatException(
          'Código de una versión futura. Actualiza FUEGO antes de importar.');
    }
    mapa.remove('__v');
    // v16.1.2 · LA LISTA BLANCA TAMBIÉN AL ENTRAR (adversarial H3 +
    // revisión E6): el filtro _viaja existía SÓLO al exportar — un
    // código hostil (el CRC no es MAC: cualquiera recalcula) podía
    // restaurar prefs ARBITRARIAS. Ahora sólo entran las claves que
    // viajan de verdad (fuego*/pro_*/vibración) + metadatos (__*).
    // NOTA HONESTA: fuego.playerId y las pro_* SIGUEN viajando — es
    // el DISEÑO del rescate (migra identidad y PRO ganado). El código
    // de rescate es credencial AL PORTADOR, no una firma: quien tenga
    // el código, tiene el estado (documentado como decisión pendiente:
    // firma/derivación si algún día se quiere cripto de verdad).
    mapa.removeWhere((k, _) => !k.startsWith('__') && !_viaja(k));

    final prefs = await SharedPreferences.getInstance();
    if (!sobrescribir) {
      // flujo cauteloso: solo claves que NO existan aún
      for (final e in mapa.entries.toList()) {
        if (prefs.getKeys().contains(e.key)) mapa.remove(e.key);
      }
      if (mapa.isEmpty) {
        throw StateError('Ya tienes estado en este móvil — nada nuevo que traer.');
      }
    }
    // v15.9.4 · la blocklist primero: la casa despierta con muro.
    // v16.1.2 (adversarial H3): los paquetes se VALIDAN (sólo
    // identificaciones de paquete Android — sin basura hostil).
    final enemies = mapa.remove('__enemies');
    if (enemies is List && enemies.isNotEmpty) {
      final paquetes = enemies
          .whereType<String>()
          .where((p) =>
              p.isNotEmpty && RegExp(r'^[A-Za-z0-9_.]+$').hasMatch(p))
          .toList();
      if (paquetes.isNotEmpty) {
        try {
          await MethodChannel('com.fuego.launcher/notario')
              .invokeMethod('restoreEnemies', {'packages': paquetes});
        } catch (_) {}
      }
    }
    var n = 0;
    for (final e in mapa.entries) {
      final v = e.value;
      if (v is bool) {
        await prefs.setBool(e.key, v);
      } else if (v is int) {
        await prefs.setInt(e.key, v);
      } else if (v is double) {
        await prefs.setDouble(e.key, v);
      } else if (v is String) {
        await prefs.setString(e.key, v);
      } else if (v is List) {
        // v16.1.2 (adversarial H6): cast seguro — un elemento no-String
        // reventaba a mitad de la restauración dejando estado PARCIAL.
        // Ahora la lista se filtra a String y, si queda vacía, no se
        // escribe nada.
        final ls = v.whereType<String>().toList();
        if (ls.isNotEmpty) {
          await prefs.setStringList(e.key, ls);
        } else {
          continue;
        }
      } else {
        continue;
      }
      n++;
    }
    return n;
  }

  /// ¿El código es válido SIN restaurarlo? (para feedback en vivo del UI)
  static bool validaFormato(String codigo) {
    final limpio = codigo.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (!limpio.startsWith(prefijo)) return false;
    final crudo = limpio.substring(prefijo.length);
    if (crudo.length < 10) return false;
    for (final c in crudo.split('')) {
      if (!_b32.contains(c)) return false;
    }
    return true;
  }

  // ─── Base32 de 32 símbolos únicos (v16.1.1 · cura del alfabeto) ───
  // 5 bits por símbolo SIN duplicados: el mismo alfabeto codifica,
  // decodifica y valida. El 0 es inequívoco porque la O no existe
  // aquí; el 1, la I, la L y la O quedan fuera (confusos de verdad).
  // (Histórico: la v15.9.3 partía de un alfabeto de 31 con comentario
  // de «30» y le añadió W y X YA PRESENTES — 33 entradas, round-trip
  // corrupto. Ver auditoría v16.1.1.)

  static String _aBase32(Uint8List bytes) {
    final out = StringBuffer();
    var bits = 0;
    var acc = 0;
    for (final b in bytes) {
      acc = (acc << 8) | b;
      bits += 8;
      while (bits >= 5) {
        bits -= 5;
        out.write(_b32[(acc >> bits) & 31]);
      }
    }
    if (bits > 0) {
      out.write(_b32[(acc << (5 - bits)) & 31]);
    }
    return out.toString();
  }

  static Uint8List _deBase32(String s) {
    final out = BytesBuilder();
    var bits = 0;
    var acc = 0;
    for (final c in s.split('')) {
      final i = _b32.indexOf(c);
      if (i < 0) throw FormatException('Símbolo no válido: «$c».');
      acc = (acc << 5) | i;
      bits += 5;
      if (bits >= 8) {
        bits -= 8;
        out.addByte((acc >> bits) & 0xFF);
      }
    }
    return out.toBytes();
  }

  // CRC32 (IEEE 802.3) — polinomio reflejado, sin librerías.
  static int _crc32(List<int> datos) {
    var crc = 0xFFFFFFFF;
    for (final b in datos) {
      crc ^= b;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
      }
    }
    return crc ^ 0xFFFFFFFF;
  }
}
