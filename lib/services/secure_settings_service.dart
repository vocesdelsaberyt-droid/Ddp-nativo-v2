// lib/services/secure_settings_service.dart
// ───────────────────────────────────────────
// Servicio que activa/desactiva la escala de grises del sistema usando
// Settings.Secure (accessibility_display_daltonizer).
//
// Puente nativo: MainActivity.kt (Kotlin) vía MethodChannel.
// Nombre del channel: 'com.fuego.launcher/secure_settings'
//
// ⚠ Requiere el permiso WRITE_SECURE_SETTINGS, concedido por ADB:
//   adb shell pm grant com.fuego.launcher android.permission.WRITE_SECURE_SETTINGS
//
// Métodos nativos implementados:
//   - hasWriteSecureSettings: verifica el permiso
//   - setGrayscale(enabled: bool): activa/desactiva grayscale real
//   - setSaturation(value: double): ajuste fino (0.0 = grayscale)
//
// Lugar: lib/services/secure_settings_service.dart

import 'package:flutter/services.dart';

class SecureSettingsService {
  /// Nombre del channel — DEBE coincidir con MainActivity.kt.
  static const _platform =
      MethodChannel('com.fuego.launcher/secure_settings');

  /// Devuelve true si el permiso WRITE_SECURE_SETTINGS está concedido.
  static Future<bool> hasPermission() async {
    try {
      final granted =
          await _platform.invokeMethod<bool>('hasWriteSecureSettings');
      return granted ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      // Web o plataforma sin implementación nativa.
      return false;
    }
  }

  /// Activa el grayscale del sistema (daltonizer = grayscale).
  /// Devuelve true si tuvo éxito.
  static Future<bool> enableGrayscale() async {
    try {
      await _platform.invokeMethod('setGrayscale', {'enabled': true});
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Desactiva el grayscale (restaura color completo).
  static Future<bool> disableGrayscale() async {
    try {
      await _platform.invokeMethod('setGrayscale', {'enabled': false});
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Ajuste fino de saturación (0.0 = grayscale, 1.0 = color completo).
  static Future<bool> setSaturation(double value) async {
    try {
      await _platform.invokeMethod('setSaturation', {'value': value});
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }


  /// v14.48 · LA PUERTA DE CORRECCIÓN DE COLOR — el ajuste de
  /// accesibilidad del sistema (donde vive la escala de grises de
  /// Android): sin permiso y sin ordenador, a un toque.
  static Future<bool> openColorCorrection() async {
    try {
      final ok = await _platform.invokeMethod<bool>('openColorCorrection');
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Fix #1: Abrir la app de Ajustes de Android directamente.
  /// Útil para que el usuario pueda cambiar el launcher o gestionar permisos.
  static Future<bool> openAndroidSettings() async {
    try {
      await _platform.invokeMethod('openAndroidSettings');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Abrir la pantalla de selección de Launcher por defecto.
  /// Permite al usuario volver a su launcher anterior si algo sale mal.
  static Future<bool> openLauncherSettings() async {
    try {
      await _platform.invokeMethod('openLauncherSettings');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Abrir Ajustes → Accesibilidad → Corrección de color.
  /// Permite al usuario activar grayscale REAL de todo el sistema manualmente
  /// (sin ADB, sin permisos especiales, 100% Google Play-safe).
  /// En Android 12+ abre directamente Corrección de color.
  /// En versiones anteriores abre Ajustes de Accesibilidad generales.
  static Future<bool> openColorCorrectionSettings() async {
    try {
      await _platform.invokeMethod('openColorCorrectionSettings');
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Abrir una URL con chooser explícito de Android.
  /// Bug buscador: si el usuario tiene Brave como navegador por defecto,
  /// url_launcher abre directamente Brave sin opción de elegir.
  /// Este método usa Intent.createChooser para forzar al SO a mostrar
  /// todos los navegadores instalados.
  static Future<bool> openUrlWithChooser(String url) async {
    try {
      await _platform.invokeMethod('openUrlWithChooser', {'url': url});
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
