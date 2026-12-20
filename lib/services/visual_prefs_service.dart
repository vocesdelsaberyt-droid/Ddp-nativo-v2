// lib/services/visual_prefs_service.dart
// ═══════════════════════════════════════════════════════════════════
// v8.0.0 «LA CASA ENTERA» — EL TELAR de la .88, en Flutter.
//
// La .88 guarda su estado visual en localStorage (fuego_state):
//   theme · clockFont · encuadre (fill) · marco (frame) · img-tone…
// Aquí vive el mismo contrato sobre SharedPreferences, con claves
// .88-alineadas. El servicio es ESTÁTICO y sincronizado en memoria:
// las pantallas leen VisualPrefs.theme/voice/frame/fill sin await.
// ═══════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/fuego_tokens.dart';

/// El marco fotográfico — los MOLDES de la .88 (CSS .fx-*).
enum FFrame {
  ninguna('SIN MARCO', 'La foto, al ras — la ley de la Actual.'),
  vieja('LA VIEJA', 'Grano, rayos y virado cálido del tiempo.'),
  agrietado('LA AGRIETADA', 'Craquelado sereno, vetas de porcelana.'),
  ceniza('LA CENIZA', 'El día gris: bruma y sombra fría.'),
  expediente('EL EXPEDIENTE', 'Esquinas de archivo, etiqueta monoespaciada.'),
  redondeadas('LAS REDONDEADAS', 'El negativo recortado a óvalo.'),
  sello('EL SELLO', 'Troquelado de estampilla, papel sellado.'),
  pelicula('LA PELÍCULA', 'Perforaciones de 35 mm · K-07.'),
  craquelado('LA CRAQUELADA', 'Barniz cuarteado a fuego antiguo.'),
  halftone('EL ROTOGRABADO', 'Trama de puntos, la tinta del periódico.'),
  vineta('LA VIÑETA', 'El ojo va al centro: bordes que respiran.'),
  polaroid('LA POLAROID', 'Marco blanco, la foto espera abajo.');

  const FFrame(this.nombre, this.nota);
  final String nombre;
  final String nota;

  String get id => name;
}

/// El llenado — la ley de la foto en la zona (st-fill .88).
enum FFill {
  normal('NORMAL', 'El mayor 4:3 que quepa, centrado — la foto con su aire.'),
  grande('GRANDE', 'La foto a TODO el espacio de la zona, de borde a borde.');

  const FFill(this.nombre, this.nota);
  final String nombre;
  final String nota;

  String get id => name;
}

class VisualPrefs {
  VisualPrefs._();

  // ── Estado en memoria (cargado al arrancar) ──
  static String _theme = 'casa';
  static String _voice = 'sora';
  static String _frame = 'ninguna';
  static String _fill = 'normal';
  static double _flameHue = -1; // <0 = la llama original (la pinta la disciplina)
  // v13.13 «EL CIELO A TU GUSTO»: ¿la barra de estado (hora, batería,
  // wifi) vive en las demás pantallas o se oculta para siempre?
  // 'siempre' (por defecto — solo la home está limpia, como la ama el
  // Director) · 'oculta' (toda la casa limpia: quien quiera verla,
  // desliza desde arriba y la ve un instante).
  static String _barra = 'siempre';
  static bool _loaded = false;

  static String get theme => _theme;
  static String get voice => _voice;
  static String get frame => _frame;
  static String get fill => _fill;
  static double get flameHue => _flameHue;
  static String get barra => _barra;
  static bool get barraOculta => _barra == 'oculta';

  static FFrame get frameEnum =>
      FFrame.values.firstWhere((f) => f.id == _frame, orElse: () => FFrame.ninguna);
  static FFill get fillEnum =>
      FFill.values.firstWhere((f) => f.id == _fill, orElse: () => FFill.normal);

  /// El tono de la llama como Color .88 (si hay uno elegido).
  static Color? get flameColor {
    if (_flameHue < 0) return null;
    return hslToColor(_flameHue, 0.85, 0.55);
  }

  /// hsl(h, 85%, 55%) → Color, el generador de tonos del .88 (fl-hue).
  static Color hslToColor(double h, double s, double l) {
    final c = (1 - (2 * l - 1).abs()) * s;
    final hp = (h % 360) / 60;
    final x = c * (1 - (hp % 2 - 1).abs());
    double r = 0, g = 0, b = 0;
    if (hp < 1) {
      r = c; g = x;
    } else if (hp < 2) {
      r = x; g = c;
    } else if (hp < 3) {
      g = c; b = x;
    } else if (hp < 4) {
      g = x; b = c;
    } else if (hp < 5) {
      r = x; b = c;
    } else {
      r = c; b = x;
    }
    final m = l - c / 2;
    return Color.fromRGBO(
        ((r + m) * 255).round(), ((g + m) * 255).round(), ((b + m) * 255).round(), 1);
  }

  /// Carga el estado del telar. Idempotente.
  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      _theme = p.getString('fuego.theme') ?? 'casa';
      _voice = p.getString('fuego.voice') ?? 'sora';
      _frame = p.getString('fuego.frame') ?? 'ninguna';
      _fill = p.getString('fuego.fill') ?? 'normal';
      _flameHue = p.getDouble('fuego.flame_hue') ?? -1;
      _barra = p.getString('fuego.barra') ?? 'siempre';
      FTheme.set(_theme);
      FVoice.set(_voice);
    } catch (_) {}
  }

  static Future<void> setTheme(String id) async {
    _theme = id;
    FTheme.set(id);
    final p = await SharedPreferences.getInstance();
    await p.setString('fuego.theme', id);
  }

  static Future<void> setVoice(String id) async {
    _voice = id;
    FVoice.set(id);
    final p = await SharedPreferences.getInstance();
    await p.setString('fuego.voice', id);
  }

  static Future<void> setFrame(String id) async {
    _frame = id;
    final p = await SharedPreferences.getInstance();
    await p.setString('fuego.frame', id);
  }

  static Future<void> setFill(String id) async {
    _fill = id;
    final p = await SharedPreferences.getInstance();
    await p.setString('fuego.fill', id);
  }

  static Future<void> setFlameHue(double hue) async {
    _flameHue = hue;
    final p = await SharedPreferences.getInstance();
    await p.setDouble('fuego.flame_hue', hue);
  }

  /// v13.13 · LA BARRA DE ESTADO — 'siempre' (las demás pantallas la
  /// conservan, solo la home está limpia) · 'oculta' (limpia para
  /// siempre). La pantalla se adapta: quien quiera ver la batería,
  /// desliza desde arriba.
  static Future<void> setBarra(String valor) async {
    _barra = valor == 'oculta' ? 'oculta' : 'siempre';
    final p = await SharedPreferences.getInstance();
    await p.setString('fuego.barra', _barra);
  }
}
