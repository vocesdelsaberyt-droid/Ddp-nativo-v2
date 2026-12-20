// lib/services/audio_fade_service.dart
// ─────────────────────────────────────
// v1.5.0 — DOPAMINE FADE: atenuación de audio + overlay sobre apps externas.
//
// Puente Dart ↔ Kotlin con DOS MethodChannels:
//   1. 'com.fuego.launcher/audio' — control de STREAM_MUSIC (legacy v1.4.0).
//   2. 'com.fuego.launcher/dopamine' — overlay sobre apps externas (v1.5.0).
//
// FLUJO:
//   1. startFade()  → captura el volumen + crea el overlay (alpha 0.0).
//   2. setFadeProgress(p) → reduce el volumen linealmente + sube el alpha del overlay.
//   3. restore()    → restaura el volumen + quita el overlay.
//   4. forceExpulsion() → trae MainActivity al frente (al expirar el pase).
//
// Si el canal nativo falla (web/desktop, permisos no concedidos), los
// métodos fallan silenciosamente: la UI visual del launcher sigue
// cumpliendo su función con el overlay interno de Flutter.

import 'package:flutter/services.dart';

class AudioFadeService {
  static const _audioChannel = MethodChannel('com.fuego.launcher/audio');
  static const _dopamineChannel = MethodChannel('com.fuego.launcher/dopamine');
  // v1.7.0: canal para reducir brillo de pantalla (Dopamine Fade legal).
  static const _brightnessChannel = MethodChannel('com.fuego.launcher/brightness');

  /// v2.9.9: Callback que se llama cuando el peaje acaba con hachazo.
  /// v4.3.0 (FASE BLINDAJE): ahora lleva exitType — el CAMINO real de la
  /// salida (salirYa / prorroga / timeout / prorroga_paid). FireService
  /// decide la contabilidad según el camino, no según flags de estado.
  static void Function(String pkg, String exitType)? onPeajeAxeCallback;

  /// v2.9.9: Registrar el handler para recibir notificaciones de hachazo
  /// desde Kotlin (cuando el peaje acaba tras la prórroga).
  /// Usa un channel SEPARADO para no interferir con el channel principal.
  static void setupPeajeAxeHandler() {
    const callbackChannel = MethodChannel('com.fuego.launcher/peaje_callback');
    callbackChannel.setMethodCallHandler((call) async {
      if (call.method == 'onPeajeAxe') {
        // v6.3.0 (AUDITORÍA · NULL-SAFETY): si Kotlin manda arguments
        // null o sin forma de Map (versión mixta, ROM restaurada), el
        // handler lanzaba NoSuchMethodError y el evento de hachazo
        // se PERDÍA (el peaje nunca cobraba su contabilidad final).
        final args = call.arguments;
        if (args is! Map) return;
        final pkg = args['package'] as String? ?? '';
        final exitType = args['exit_type'] as String? ?? 'timeout';
        if (onPeajeAxeCallback != null) {
          onPeajeAxeCallback!(pkg, exitType);
        }
      }
    });
  }

  /// Llamar al inicio del Dopamine Fade (cuando quedan 30s).
  /// v2.2.1: SOLO usa el canal dopamine (DopamineFadeService nativo).
  /// NO usar el canal audio legacy porque compite con el nativo y causa altibajos.
  static Future<void> startFade() async {
    try {
      await _dopamineChannel.invokeMethod<bool>('startFade');
    } on PlatformException catch (_) {}
    on MissingPluginException catch (_) {}
    catch (_) {}
  }

  /// Llamar cada segundo durante el fade.
  /// v2.2.1: SOLO canal dopamine. El nativo baja volumen + brillo + overlay.
  static Future<void> setFadeProgress(double progress) async {
    if (progress < 0.0 || progress > 1.0) return;
    try {
      await _dopamineChannel.invokeMethod<bool>('setFadeProgress', {
        'progress': progress,
      });
    } on PlatformException catch (_) {}
    on MissingPluginException catch (_) {}
    catch (_) {}
  }

  /// Llamar al cerrar/cancelar/expirar el pase.
  static Future<void> restore() async {
    try {
      await _dopamineChannel.invokeMethod<bool>('restore');
    } on PlatformException catch (_) {}
    on MissingPluginException catch (_) {}
    catch (_) {}
  }

  /// Llamar al expirar el pase. Ejecuta expulsión forzosa:
  /// trae MainActivity al frente con prioridad ultra-alta.
  static Future<void> forceExpulsion() async {
    try {
      await _dopamineChannel.invokeMethod<bool>('forceExpulsion');
    } on PlatformException catch (_) {}
    on MissingPluginException catch (_) {}
    catch (_) {}
  }

  /// v1.9.5 BUG 2: enviar la lista de paquetes bloqueados al servicio nativo.
  static Future<void> setBlockedPackages(Set<String> packages) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setBlockedPackages', {
        'packages': packages.toList(),
      });
    } catch (_) {}
  }

  /// v2.7.5: establecer apps restringidas (requieren pase).
  static Future<void> setRestrictedApps(Set<String> packages) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setRestrictedApps', {
        'packages': packages.toList(),
      });
    } catch (_) {}
  }

  /// v2.7.5: establecer apps bloqueadas (no entrar nunca).
  static Future<void> setFullyBlockedApps(Set<String> packages) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setFullyBlockedApps', {
        'packages': packages.toList(),
      });
    } catch (_) {}
  }

  /// v2.5.10: enviar la blacklist ALWAYS-ON del usuario al servicio nativo.
  /// Estas apps se monitorizan SIEMPRE (no solo tras peaje).
  static Future<void> setUserBlacklist(Set<String> packages) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setUserBlacklist', {
        'packages': packages.toList(),
      });
    } catch (_) {}
  }

  /// v2.5.10: establecer el pase activo actual.
  /// @param pkg package name de la app con pase, o null si no hay pase.
  static Future<void> setActivePass(String? pkg) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setActivePass', {
        'package': pkg,
      });
    } catch (_) {}
  }

  /// v2.6.1: establecer número de pases disponibles.
  static Future<void> setPassesAvailable(int count) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setPassesAvailable', {
        'count': count,
      });
    } catch (_) {}
  }

  /// v2.6.2: activar/desactivar modo peaje.
  static Future<void> setPeajeMode(bool active) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setPeajeMode', {
        'active': active,
      });
    } catch (_) {}
  }

  /// v2.8.4: PASE UNIVERSAL — activar/desactivar pase para TODAS las apps.
  /// Cuando active=true, todas las apps restringidas (YouTube, WhatsApp,
  /// TikTok, juegos, etc.) se permiten hasta que se llame con false.
  /// El temporizador lo controla Flutter (startPassTimer en FireService).
  ///
  /// v6.9.1 «EL REESCANEO» (EL PASE ZOMBI): expiryMs pasa a ser la VERDAD
  /// del pase — se envía SIEMPRE que Dart la conozca. Antes el canal viajaba
  /// sin expiración y el nativo marcaba el pase como «sin tope» = VÁLIDO
  /// PARA SIEMPRE: si el proceso de Dart moría (MIUI mata el launcher en
  /// background), nadie llamaba a setPassActive(false) y el muro quedaba
  /// ciego («entro a YouTube desde recientes y puedo estar sin problema»).
  /// El nativo además impone su propio tope (defensa en profundidad).
  ///
  /// v14.63 «LA AUTORIDAD» · EL ALCANCE DEL PASE — la orden del
  /// Director: «si no se utiliza ninguna opción permitida del pase,
  /// debe expulsar automáticamente». allowedApps viaja con el pase:
  /// null = universal (el modo histórico / re-arme del alcance vivo),
  /// [app] = el pase cubre SÓLO esa app.
  static Future<void> setPassActive(bool active,
      {int? expiryMs, List<String>? allowedApps}) async {
    try {
      final args = <String, dynamic>{'active': active};
      if (expiryMs != null) args['expiryMs'] = expiryMs;
      if (allowedApps != null) args['allowedApps'] = allowedApps;
      await _dopamineChannel.invokeMethod<bool>('setPassActive', args);
    } catch (_) {}
  }

  /// v17.7 · LA CUENTA MONOTÓNICA DEL PASE (mandato P1 — fin de la
  /// expulsión anticipada): ms que le quedan al pase según el reloj
  /// MONOTÓNICO del nativo (elapsedRealtime — inmune a saltos de
  /// NTP/hora del sistema). El timer de Dart lo consulta en su
  /// «vencimiento» de pared: si el nativo dice que aún queda tiempo,
  /// el timer se re-arma con la verdad monotónica y NO expulsa. Un
  /// -1 = «sin dato» (sin pase o sin canal): el caller decide.
  static Future<int> passRemainingMsNative() async {
    try {
      final v = await _dopamineChannel
          .invokeMethod<int>('passRemainingMs');
      return v ?? -1;
    } catch (_) {
      return -1; // sin canal: no bloqueamos el flujo
    }
  }

  /// v16.1.2 · DOPPELPASS — la verdad del nativo (pase vivo Y no
  /// vencido, leído de FireState). Se consulta ANTES de ofrecer la
  /// selección de pases: si la CARTA concedió en nativo (con el
  /// proceso Dart muerto o despertando), el cajón debe ABRIR con el
  /// pase vivo, no cobrar otro pase encima.
  static Future<bool> isPassActiveNative() async {
    try {
      return await _dopamineChannel
              .invokeMethod<bool>('isPassActiveNative') ??
          false;
    } catch (_) {
      return false; // sin canal: no bloqueamos el flujo por precaución
    }
  }

  /// v16.1.3 (H-04): ¿el nativo tiene un modo peaje FRESCO restaurado
  /// de disco? Al arrancar, Dart ya no apaga un minuto pagado vivo.
  static Future<bool> isPeajeModeNative() async {
    try {
      return await _dopamineChannel
              .invokeMethod<bool>('isPeajeModeNative') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// v2.6.5: Nativo Primero — conceder pase Y abrir app desde Kotlin.
  /// Elimina la race condition: el pase se establece ANTES de abrir la app.
  /// v2.8.2 FIX CRÍTICO: durationMinutes hecho opcional — los callers
  /// (home_screen, app_drawer_screen) no lo pasaban y Dart no compilaba.
  /// El Kotlin no usa durationMinutes de todos modos (solo setActivePass + launch).
  static Future<bool> grantPassAndOpen(String pkg, [int? durationMinutes]) async {
    try {
      final args = <String, dynamic>{'package': pkg};
      if (durationMinutes != null) args['duration'] = durationMinutes;
      final result = await _dopamineChannel.invokeMethod<bool>('grantPassAndOpen', args);
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// v2.5.12: verificar si el usuario ha concedido PACKAGE_USAGE_STATS.
  /// Retorna true si el permiso está concedido.
  static Future<bool> hasUsageAccess() async {
    try {
      final result = await _dopamineChannel.invokeMethod<bool>('hasUsageAccess');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// v2.5.12: abrir Ajustes → Acceso de uso (para que el usuario conceda el permiso).
  static Future<void> openUsageAccessSettings() async {
    try {
      await _dopamineChannel.invokeMethod<bool>('openUsageAccessSettings');
    } catch (_) {}
  }

  /// v2.5.12: arrancar UsageMonitorService (foreground service).
  /// Este servicio monitoriza apps en foreground vía UsageStatsManager.
  static Future<void> startUsageMonitor() async {
    try {
      await _dopamineChannel.invokeMethod<bool>('startUsageMonitor');
    } catch (_) {}
  }

  /// v2.9.0: verificar si se usó la Prórroga de Sangre del Peaje.
  /// Cuando el usuario vuelve al launcher tras el Peaje, Flutter comprueba
  /// esto para aplicar el coste de −15 fuego si se usó.
  static Future<bool> isBloodExtensionUsed() async {
    try {
      final result = await _dopamineChannel.invokeMethod<bool>('isBloodExtensionUsed');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// v2.9.0: resetear el flag de Prórroga de Sangre.
  /// Llamar al iniciar un nuevo Peaje.
  static Future<void> resetBloodExtension() async {
    try {
      await _dopamineChannel.invokeMethod<bool>('resetBloodExtension');
    } catch (_) {}
  }

  /// v2.9.8: establecer la frase motivacional del usuario.
  /// Se usa en el overlay tipográfico durante Force Stop.
  static Future<void> setMotivationalPhrase(String phrase) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('setMotivationalPhrase', {
        'phrase': phrase,
      });
    } catch (_) {}
  }

  /// v2.9.6: abrir Ajustes de Picture-in-Picture de una app específica.
  /// Esto permite al usuario revocar el permiso PiP de YouTube, TikTok, etc.
  /// Es la ÚNICA solución 100% fiable para evitar que el vídeo siga
  /// reproduciéndose en PiP flotante tras la expulsión.
  static Future<void> openPipSettings(String packageName) async {
    try {
      await _dopamineChannel.invokeMethod<bool>('openPipSettings', {
        'package': packageName,
      });
    } catch (_) {}
  }

  // v2.5.13: wrappers de permisos para la pantalla de Ajustes.
  static const _permissionsChannel = MethodChannel('com.fuego.launcher/permissions');

  /// Verifica si el usuario ha concedido SYSTEM_ALERT_WINDOW.
  static Future<bool> hasOverlayPermission() async {
    try {
      final result = await _permissionsChannel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Abre Ajustes para conceder SYSTEM_ALERT_WINDOW.
  static Future<void> requestOverlayPermission() async {
    try {
      await _permissionsChannel.invokeMethod<bool>('requestOverlayPermission');
    } catch (_) {}
  }

  /// Verifica si el AccessibilityService está activo.
  static Future<bool> isAccessibilityEnabled() async {
    try {
      final result = await _permissionsChannel.invokeMethod<bool>('isAccessibilityEnabled');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Abre Ajustes → Accesibilidad.
  static Future<void> openAccessibilitySettings() async {
    try {
      await _permissionsChannel.invokeMethod<bool>('openAccessibilitySettings');
    } catch (_) {}
  }

  /// Verifica si el usuario ha concedido WRITE_SETTINGS.
  static Future<bool> hasWriteSettingsPermission() async {
    try {
      final result = await _permissionsChannel.invokeMethod<bool>('hasWriteSettingsPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Abre Ajustes para conceder WRITE_SETTINGS.
  static Future<void> requestWriteSettingsPermission() async {
    try {
      await _permissionsChannel.invokeMethod<bool>('requestWriteSettingsPermission');
    } catch (_) {}
  }
}
