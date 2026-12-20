// lib/liga/estilo_prefs.dart
// ═══════════════════════════════════════════════════════════════════
// v13.19.0 «EL ESTILO NATIVO» — LOS GUSTOS DEL DIRECTOR.
//
// El espejo EXACTO del estado de estilo del canon (fuego-v37.20):
//   · lgEstilo → { crown, border, tick, medal, duelKnot }
//   · lgFirma  → { estilo, last }
// Mismos defectos (STYLE_DEF), misma lógica de ventana de la firma
// (FIRMA_ANCHOR 2026-09-01 · una forja por temporada), mismos meses
// de apertura. Vive en SharedPreferences y avisa a quien escucha.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Las coronas del trono — las llaves del canon.
const kCoronas = ['real', 'clasica', 'brasa', 'imperial'];

/// Los rótulos de corona del canon (CROWN_LABEL).
const kCoronaLabel = {
  'real': 'LA REAL',
  'clasica': 'LA CLÁSICA',
  'brasa': 'LA BRASA',
  'imperial': 'LA IMPERIAL',
};

/// La voz del canon al elegir (CROWN_TAG).
const kCoronaTag = {
  'real': 'LA CORONA REAL · 3 puntas y rubí — la de siempre',
  'clasica': 'LA CORONA DE ANTES · la simple que enamoró',
  'brasa': 'LA CORONA DE LA BRASA · la cresta ES la llama',
  'imperial': 'LA CORONA IMPERIAL · arcos y orbe — la de Estado',
};

/// Los bordes del trono (BORDER_LABEL).
const kBordeLabel = {
  'classic': 'CLÁSICO',
  'electric': 'ELÉCTRICO',
  'flame': 'LLAMA',
};

/// LA FIRMA — la librería del canon (FIRMA_LIB).
class FirmaFamilia {
  const FirmaFamilia(this.nm, this.tag, this.hue, this.opens);
  final String nm; // LA CASA
  final String tag; // LA DE SIEMPRE
  final String hue; // #FFB53D
  final List<int>? opens; // [mes, día] — null: siempre abierta
}

const kFirmaLib = <String, FirmaFamilia>{
  'casa': FirmaFamilia('LA CASA', 'LA DE SIEMPRE', '#FFB53D', null),
  'hoja': FirmaFamilia('LA HOJA', 'OTOÑO', '#FF7E4A', [8, 1]),
  'escarcha': FirmaFamilia('LA ESCARCHA', 'INVIERNO', '#9FD8FF', [11, 1]),
  'brote': FirmaFamilia('EL BROTE', 'PRIMAVERA', '#A8E063', [2, 1]),
  'sol': FirmaFamilia('EL SOL', 'VERANO', '#FFE08A', [5, 1]),
};

const _kMeses = [
  'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
  'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
];

final _kAnchor = DateTime(2026, 9, 1); // FIRMA_ANCHOR del canon

String _seasonKey(DateTime n) =>
    '${n.year}-${const {
          'otoño': 'O',
          'invierno': 'I',
          'primavera': 'P',
          'verano': 'V'
        }[seasonOf(n)] ?? 'X'}';

String seasonOf(DateTime d) {
  final m = d.month;
  return m >= 8
      ? 'otoño'
      : m >= 5
          ? 'verano'
          : m >= 2
              ? 'primavera'
              : 'invierno';
}

DateTime? firmaOpensAt(String k) {
  final f = kFirmaLib[k];
  if (f == null || f.opens == null) return null;
  var d = DateTime(_kAnchor.year, f.opens![0], f.opens![1]);
  if (d.isBefore(_kAnchor)) d = DateTime(d.year + 1, d.month, d.day);
  return d;
}

bool firmaUnlocked(String k, [DateTime? hoy]) {
  final d = firmaOpensAt(k);
  final ahora = hoy ?? DateTime.now();
  return d == null || !ahora.isBefore(d);
}

/// «SE ABRE EL 1 SEP» — la voz de la celda cerrada.
String firmaCellLock(String k) {
  final d = firmaOpensAt(k);
  return d == null ? '' : 'EL 1 ${_kMeses[d.month - 1]}';
}

DateTime firmaNextSeasonDate(DateTime ahora) {
  final m = ahora.month;
  if (m >= 8) return DateTime(ahora.year, 12, 1);
  if (m >= 5) return DateTime(ahora.year, 9, 1);
  if (m >= 2) return DateTime(ahora.year, 6, 1);
  return DateTime(ahora.year, 3, 1);
}

String firmaNextLabel(DateTime ahora) =>
    'EL 1 ${_kMeses[firmaNextSeasonDate(ahora).month - 1]}';

int firmaDaysLeft(DateTime ahora) => firmaNextSeasonDate(ahora)
    .difference(ahora)
    .inDays
    .clamp(1, 9999);

/// EL ESTADO — el espejo de lgEstilo + lgFirma.
class Estilo {
  const Estilo({
    this.crown = 'real',
    // v14.39 · EL CLÁSICO POR DEFECTO — orden del Director: el borde
    // de la llama ahogaba a los móviles modestos y «hacía que toda
    // la liga fuese lenta». El filete de oro de siempre es la voz
    // natural del trono; la llama queda como ELECCIÓN en ESTILO
    // (v14.39 la optimizó a fondo — quien la quiera, la tiene rápida).
    this.border = 'classic',
    this.tick = true,
    this.medal = true,
    // v17.6.0 · LA GEMA DE SIEMPRE (orden del Director): el rombo de
    // EL DUELO nace ENCENDIDO — la llama queda como elección.
    this.duelKnot = 'rombo',
    this.firma = 'casa',
    this.firmaLast = '',
  });

  final String crown; // corona del trono
  final String border; // borde del trono
  final bool tick; // mostrar el sello (3 semanas #1)
  final bool medal; // mostrar la medalla EL DORADO
  final String duelKnot; // 'brasa' (la llama) · 'rombo' (la gema)
  final String firma; // la firma forjada
  final String firmaLast; // la temporada de la última forja

  Estilo copyWith({
    String? crown,
    String? border,
    bool? tick,
    bool? medal,
    String? duelKnot,
    String? firma,
    String? firmaLast,
  }) =>
      Estilo(
        crown: crown ?? this.crown,
        border: border ?? this.border,
        tick: tick ?? this.tick,
        medal: medal ?? this.medal,
        duelKnot: duelKnot ?? this.duelKnot,
        firma: firma ?? this.firma,
        firmaLast: firmaLast ?? this.firmaLast,
      );

  /// ¿La ventana de forja está abierta? (firmaWindowOpen del canon)
  bool firmaAbierta(DateTime ahora) => firmaLast.isEmpty || firmaLast != _seasonKey(ahora);

  /// ¿La firma forjada está desbloqueada HOY? (el canon la protege)
  bool firmaViva(DateTime ahora) => firmaUnlocked(firma, ahora);
}

/// LA VOZ DEL ESTADO — un solo contenedor, aviso a quien escucha.
class EstiloPrefs {
  EstiloPrefs._();
  static Estilo _e = const Estilo();
  static final ValueNotifier<Estilo> estado = ValueNotifier(_e);
  static bool _cargado = false;

  static Estilo get actual => _e;

  /// Carga inicial (idempotente) — el main la llama al despertar.
  static Future<void> cargar() async {
    if (_cargado) return;
    _cargado = true;
    try {
      final sp = await SharedPreferences.getInstance();
      _leer(sp);
      // v14.39 · LA MIGRACIÓN DEL BORDE — una sola vez por
      // instalación: quien traía el LLAMA (el viejo default, nunca
      // elegido a mano) amanece con el CLÁSICO rápido. Quien lo
      // elija de verdad en ESTILO, lo vuelve a elegir y queda
      // sellado para siempre: nunca más se le toca.
      if (sp.getBool('fuego.v1439.borde') != true &&
          _e.border == 'flame') {
        _e = _e.copyWith(border: 'classic');
        await _guardarPreferido(sp);
      }
      await sp.setBool('fuego.v1439.borde', true);
      // v17.6.0 · LA GEMA DE SIEMPRE — migración única (el patrón del
      // borde v14.39): quien traía la llama por SER el default viejo
      // (nunca elegida a mano) amanece en rombo; quien la elija de
      // verdad en ESTILO la vuelve a elegir y queda sellada.
      if (sp.getBool('fuego.v176.knot') != true &&
          _e.duelKnot == 'brasa') {
        _e = _e.copyWith(duelKnot: 'rombo');
        await _guardarPreferido(sp);
      }
      await sp.setBool('fuego.v176.knot', true);
    } catch (_) {}
    estado.value = _e;
  }

  /// Persiste el estilo actual (lo usa la migración única).
  static Future<void> _guardarPreferido(SharedPreferences sp) async {
    try {
      await sp.setString('fuego.lgEstilo.v3719',
          '{"crown":"${_e.crown}","border":"${_e.border}",'
          '"tick":${_e.tick},"medal":${_e.medal},'
          '"duelKnot":"${_e.duelKnot}"}');
    } catch (_) {}
  }

  static void _leer(SharedPreferences sp) {
    try {
      final lg = sp.getString('fuego.lgEstilo.v3719');
      final fr = sp.getString('fuego.lgFirma.v3719');
      var e = const Estilo();
      if (lg != null && lg.isNotEmpty) {
        // tolerante: solo claves conocidas
        final m = _mapa(lg);
        e = e.copyWith(
          crown: kCoronas.contains(m['crown']) ? m['crown'] as String : null,
          border:
              kBordeLabel.containsKey(m['border']) ? m['border'] as String : null,
          tick: m['tick'] is bool ? m['tick'] as bool : null,
          medal: m['medal'] is bool ? m['medal'] as bool : null,
          duelKnot:
              m['duelKnot'] == 'rombo' || m['duelKnot'] == 'brasa' ? m['duelKnot'] as String : null,
        );
      }
      if (fr != null && fr.isNotEmpty) {
        final m = _mapa(fr);
        final f = m['estilo'];
        if (f is String && kFirmaLib.containsKey(f) && firmaUnlocked(f)) {
          e = e.copyWith(
              firma: f, firmaLast: (m['last'] as String?) ?? '');
        }
      }
      _e = e;
    } catch (_) {}
  }

  static Map<String, dynamic> _mapa(String s) {
    // un mini-parser JSON sin dart:convert para no romper el estilo
    final m = <String, dynamic>{};
    final cuerpo = s.trim();
    if (!cuerpo.startsWith('{')) return m;
    final interior = cuerpo.substring(1, cuerpo.length - 1);
    var saldo = 0, act = '', clave = '';
    final pares = <String>[];
    for (var i = 0; i < interior.length; i++) {
      final c = interior[i];
      if (c == '"' && (i == 0 || interior[i - 1] != '\\')) {
        saldo = saldo == 0 ? 1 : 0;
      }
      if (c == ',' && saldo == 0) {
        pares.add(act);
        act = '';
      } else {
        act += c;
      }
    }
    if (act.trim().isNotEmpty) pares.add(act);
    for (final par in pares) {
      final ix = par.indexOf(':');
      if (ix < 0) continue;
      clave = par.substring(0, ix).trim().replaceAll('"', '');
      final v = par.substring(ix + 1).trim();
      if (v.startsWith('"')) {
        m[clave] = v.substring(1, v.length - 1);
      } else if (v == 'true' || v == 'false') {
        m[clave] = v == 'true';
      } else if (v.startsWith('{')) {
        m[clave] = v; // crudo: no se usa
      }
    }
    return m;
  }

  static Future<void> _guardar() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString('fuego.lgEstilo.v3719',
          '{"crown":"${_e.crown}","border":"${_e.border}","tick":${_e.tick},"medal":${_e.medal},"duelKnot":"${_e.duelKnot}"}');
      await sp.setString('fuego.lgFirma.v3719',
          '{"estilo":"${_e.firma}","last":"${_e.firmaLast}"}');
    } catch (_) {}
  }

  static void _aplicar(EstiloCambio fn) {
    final nueva = fn(_e);
    if (nueva == _e) return;
    _e = nueva;
    estado.value = _e;
    _guardar();
  }

  /// setCrownStyle del canon (silencioso en el banco).
  static void corona(String k) {
    if (!kCoronas.contains(k)) return;
    _aplicar((e) => e.copyWith(crown: k));
  }

  /// setBorderStyle del canon.
  static void borde(String b) {
    if (!kBordeLabel.containsKey(b)) return;
    _aplicar((e) => e.copyWith(border: b));
  }

  static void sello(bool on) => _aplicar((e) => e.copyWith(tick: on));
  static void medalla(bool on) => _aplicar((e) => e.copyWith(medal: on));
  static void rombo(bool on) =>
      _aplicar((e) => e.copyWith(duelKnot: on ? 'rombo' : 'brasa'));

  /// setFirma del canon — respeta la ventana y el desbloqueo.
  /// Devuelve true si la forja prendió.
  static bool forjar(String k, [DateTime? hoy]) {
    final ahora = hoy ?? DateTime.now();
    if (!kFirmaLib.containsKey(k) || !firmaUnlocked(k, ahora)) return false;
    if (!_e.firmaAbierta(ahora)) return false;
    _aplicar((e) =>
        e.copyWith(firma: k, firmaLast: _seasonKey(ahora)));
    return true;
  }
}

typedef EstiloCambio = Estilo Function(Estilo e);
