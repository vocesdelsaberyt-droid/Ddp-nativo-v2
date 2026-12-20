/// v17.8.0 · LA VERSIÓN, UNA SOLA VOZ (mandato §11 · auditoría
/// adversarial P2/P3).
/// ────────────────────────────────────────────────────────────────
/// El historial de este defecto: la placa de Ajustes congelada en
/// «8.0.0» (v6.0.5 la creó para que «no volviera a envejecer»… y
/// envejeció) y el CrashGuard etiquetando los informes como «17.0.0»
/// — el triaje por versión en el servidor era inservible y el
/// usuario no podía verificar que tenía el último APK.
///
/// HOY la versión vive AQUÍ y SOLO aquí:
///   · settings_screen (la placa que ve el usuario),
///   · CrashGuard.appVersion (la etiqueta de cada informe),
///   · test/rescate_total_v1780_test.dart (el contrato que la clava
///     a pubspec.yaml — si el bump no la arrastra, el banco lo canta).
class AppVersion {
  AppVersion._();

  /// La versión pública de la app. Se actualiza EN CADA bump, en el
  /// mismo commit que pubspec.yaml (el test lo exige).
  static const String appVersion = '17.9.1';
}
