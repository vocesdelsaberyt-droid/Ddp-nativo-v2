// lib/services/feature_flags.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · OPERACIÓN BLINDAJE TOTAL · LOS INTERRUPTORES DE LA CASA
//
// LA EXCLUSIÓN REAL DE VPN (mandato §9): la primera versión publicable
// NO incluye la funcionalidad VPN (el Escudo de Red por VpnService).
// Su código fuente se CONSERVA en backup_vpn/ para una versión futura
// (ver backup_vpn/README-RECUPERACION-VPN.md); aquí vive el único
// interruptor que decide qué se ve y qué se ejecuta.
//
// Con enableVpnFeature == false:
//   · NO se muestran botones ni ajustes de VPN.
//   · NO se piden permisos relacionados (VpnService.prepare jamás
//     se llama — el canal nativo responde «disponible: false»).
//   · NO se invoca ningún MethodChannel del servicio VPN («activar»
//     responde «no-disponible»: nada se enciende).
//   · La pantalla (EscudoScreen) queda inalcanzable — ninguna ruta
//     activable, ninguna simulación de estado activo.
//   · Ninguna excepción por canales inexistentes: el canal sigue
//     vivo y responde la verdad.
//
// El día en que la función vuelva: poner true y restaurar los pasos
// de backup_vpn/README-RECUPERACION-VPN.md (incluida la revisión de
// la política de Google Play sobre VpnService de ese momento).
// ─────────────────────────────────────────────────────────────────────

/// v17.7.1 · FIX BUILD: la DEFINICIÓN ÚNICA y CENTRALIZADA de los
/// interruptores de la casa. Antes el flag era una constante de nivel
/// superior (`const bool enableVpnFeature`) mientras los tres puntos
/// de uso (casa_bridge, casa_viva_screen, settings_screen) la
/// referenciaban como `FeatureFlags.enableVpnFeature` — un nombre de
/// clase que no existía: error de compilación «FeatureFlags isn't
/// defined». La clase restaura la referencia de clase que el contrato
/// del código y de test/exclusion_vpn_v1770_test.dart exigen, con
/// una sola fuente de verdad: ESTE archivo.
class FeatureFlags {
  FeatureFlags._();

  /// ¿La funcionalidad VPN (Escudo de Red) forma parte de ESTE build?
  static const bool enableVpnFeature = false;
}
