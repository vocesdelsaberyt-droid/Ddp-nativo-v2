// lib/services/haptic_service.dart
// ─────────────────────────────────────
// v2.3.0 — HapticService: vibración ajustable según preferencia del usuario.
//
// 3 niveles de intensidad:
//   • baja  → HapticFeedback.lightImpact ( vibración mínima)
//   • media → HapticFeedback.mediumImpact (vibración estándar, default)
//   • alta  → HapticFeedback.heavyImpact + Vibrator nativo con patrón
//             (vibración contundente, recomendada para el peaje)
//
// La preferencia se persiste en SharedPreferences como 'vibration_intensity'.
// Llamada típica:
//   await HapticService.impact();          // usa la intensidad configurada
//   await HapticService.breathTick();      // tick suave durante respiración
//   await HapticService.bloodExtension();  // vibración pesada tras prórroga

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum VibrationIntensity { baja, media, alta }

class HapticService {
  static const _kVibrationIntensityKey = 'vibration_intensity';
  static const _channel = MethodChannel('com.fuego.launcher/haptic');

  static VibrationIntensity _cached = VibrationIntensity.media;
  static bool _loaded = false;

  /// Carga la preferencia persistida. Llamar al arranque de la app.
  static Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kVibrationIntensityKey) ?? 'media';
      _cached = _parse(raw);
    } catch (_) {
      _cached = VibrationIntensity.media;
    }
    _loaded = true;
  }

  /// Establece y persiste la intensidad.
  static Future<void> setIntensity(VibrationIntensity intensity) async {
    _cached = intensity;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kVibrationIntensityKey, _serialize(intensity));
    } catch (_) {}
  }

  static VibrationIntensity get current => _cached;
  static String get currentLabel => _label(_cached);

  /// Impacto estándar (respiración del peaje, ticks).
  static Future<void> impact() async {
    if (!_loaded) await load();
    switch (_cached) {
      case VibrationIntensity.baja:
        await HapticFeedback.lightImpact();
        break;
      case VibrationIntensity.media:
        await HapticFeedback.mediumImpact();
        break;
      case VibrationIntensity.alta:
        // v2.9.26 FIX: usar SOLO vibratePattern nativo (no heavyImpact).
        // Antes llamaba heavyImpact + vibratePattern → doble vibración.
        try {
          await _channel.invokeMethod('vibratePattern', {
            'pattern': [0, 30, 50, 30],
          });
        } catch (_) {
          // Fallback si el canal nativo falla.
          await HapticFeedback.heavyImpact();
        }
        break;
    }
  }

  /// Tick de respiración (más sutil que impact).
  static Future<void> breathTick() async {
    if (!_loaded) await load();
    switch (_cached) {
      case VibrationIntensity.baja:
        // Sin vibración en baja — solo visual.
        break;
      case VibrationIntensity.media:
        await HapticFeedback.selectionClick();
        break;
      case VibrationIntensity.alta:
        await HapticFeedback.mediumImpact();
        break;
    }
  }

  /// Vibración pesada de prórroga (corazón a mil).
  /// v2.9.26 FIX: usar SOLO vibratePattern nativo (no heavyImpact + vibratePattern).
  static Future<void> bloodExtension() async {
    try {
      await _channel.invokeMethod('vibratePattern', {
        'pattern': [0, 80, 60, 80, 60, 120],
      });
    } catch (_) {
      await HapticFeedback.heavyImpact();
    }
  }

  /// v4.7.0 — MOTOR RPE: patrón háptico arbitrario (ms on/off).
  /// Los tiers ALTO (2 pulsos) y LEYENDA (3 pulsos, nivel 5) del canon
  /// §13 necesitan patrones propios; antes cada efecto tenía su método
  /// hardcodeado. Fallback a heavyImpact si el canal nativo no existe
  /// (tests).
  static Future<void> pattern(List<int> ms) async {
    try {
      await _channel.invokeMethod('vibratePattern', {'pattern': ms});
    } catch (_) {
      await HapticFeedback.heavyImpact();
    }
  }

  /// Vibración final del hachazo (cierre drástico).
  static Future<void> axe() async {
    if (!_loaded) await load();
    switch (_cached) {
      case VibrationIntensity.baja:
        await HapticFeedback.mediumImpact();
        break;
      case VibrationIntensity.media:
        await HapticFeedback.heavyImpact();
        break;
      case VibrationIntensity.alta:
        // v2.9.26 FIX: SOLO vibratePattern, no heavyImpact + vibratePattern.
        try {
          await _channel.invokeMethod('vibratePattern', {
            'pattern': [0, 200, 100, 200],
          });
        } catch (_) {
          await HapticFeedback.heavyImpact();
        }
        break;
    }
  }

  /// v5.15.0 «EL BUCLE» — LA FIRMA DEL ENCENDIDO (Arsenal §6.3):
  /// el rescoldo prende. Dos pulsos crecientes — la chispa que
  /// coge y la llama que florece — se sienten como el fuego
  /// despertando BAJO el dedo. Respeta la preferencia del usuario
  /// (baja = un solo toque suave: el ritual, no el espectáculo).
  static Future<void> encendido() async {
    if (!_loaded) await load();
    switch (_cached) {
      case VibrationIntensity.baja:
        await HapticFeedback.mediumImpact();
        break;
      case VibrationIntensity.media:
        await pattern(const [0, 18, 90, 110]);
        break;
      case VibrationIntensity.alta:
        await pattern(const [0, 25, 60, 40, 90, 150]);
        break;
    }
  }

  /// v5.15.0 — EL SELLO DE LA VIGILIA (Arsenal §6.3): el bucle del
  /// día se CIERRA y se siente cerrado — un golpe seco, una pausa,
  /// un latido. La completitud que el feed jamás concede, hecha
  /// carne (háptica de conclusión, no de alarma).
  static Future<void> sello() async {
    if (!_loaded) await load();
    switch (_cached) {
      case VibrationIntensity.baja:
        await HapticFeedback.lightImpact();
        break;
      case VibrationIntensity.media:
        await pattern(const [0, 45, 110, 45]);
        break;
      case VibrationIntensity.alta:
        await pattern(const [0, 60, 90, 40, 60, 110]);
        break;
    }
  }

  // ─── Helpers ───

  static VibrationIntensity _parse(String raw) {
    switch (raw) {
      case 'baja': return VibrationIntensity.baja;
      case 'alta': return VibrationIntensity.alta;
      case 'media':
      default: return VibrationIntensity.media;
    }
  }

  static String _serialize(VibrationIntensity v) {
    switch (v) {
      case VibrationIntensity.baja: return 'baja';
      case VibrationIntensity.alta: return 'alta';
      case VibrationIntensity.media:
      default: return 'media';
    }
  }

  static String _label(VibrationIntensity v) {
    switch (v) {
      case VibrationIntensity.baja: return 'Baja';
      case VibrationIntensity.media: return 'Media';
      case VibrationIntensity.alta: return 'Alta';
    }
  }
}
