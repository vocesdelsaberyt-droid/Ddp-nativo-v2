# backup_vpn/ — EL ESCUDO DE RED, retirado de la primera versión publicable

## Qué es esto

`EscudoVpnService.kt` (VpnService local que filtra el DNS del sistema para
bloquear dominios en TODOS los navegadores) y `EscudoDns.kt` (su resolvedor
DNS: parser de paquetes UDP, forja de respuestas NXDOMAIN, reenvío al
resolvedor del sistema) vivían en
`android/app/src/main/kotlin/com/fuego/launcher/`.

## Por qué no está en la primera versión

Mandato del Director (OPERACIÓN BLINDAJE TOTAL, §9): la funcionalidad VPN
no debe formar parte de la aplicación distribuida en la primera versión
publicable, pero su código se conserva para una versión futura. La
exclusión es REAL (no una función oculta que siga activa):

1. Los dos archivos .kt están FUERA de los source sets que Gradle
   compila (esta carpeta está en la raíz del proyecto; `android/app/`
   no la mira).
2. `AndroidManifest.xml` NO declara el servicio ni el permiso
   `BIND_VPN_SERVICE`.
3. `MainActivity` responde el canal `fuego/escudo` con la verdad
   (`disponible: false`) — sin excepciones.
4. `BootReceiver` ya no lo renace tras el reboot.
5. La UI de Dart lo oculta con `enableVpnFeature = false`
   (`lib/services/feature_flags.dart`).
6. Nada llama al servicio, lo enciende ni lo simula.

La gestión de DOMINIOS (`EscudoEstado.kt`, `DomainRules.kt`,
`EscudoReglas.kt`) SIGUE en la app: es el motor de los pases web por
dominio del Navegante, no la VPN.

## Cómo recuperarlo (versión futura)

1. Copiar `EscudoVpnService.kt` y `EscudoDns.kt` a
   `android/app/src/main/kotlin/com/fuego/launcher/`.
2. En `AndroidManifest.xml`, volver a declarar el servicio:
   ```xml
   <service
       android:name=".EscudoVpnService"
       android:exported="false"
       android:label="FUEGO · Escudo de Red"
       android:permission="android.permission.BIND_VPN_SERVICE"
       android:foregroundServiceType="specialUse">
       <property
           android:name="android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE"
           android:value="Local DNS filter that blocks distracting websites across all browsers as part of the app-blocker." />
   </service>
   ```
3. En `BootReceiver`, restaurar el bloque de renacimiento tras reboot
   (ver git history de este archivo, v17.6.2):
   arrancar `EscudoVpnService` con `ACTION_START` si
   `EscudoEstado.habilitado(context)` y el consentimiento VPN sigue vivo.
4. En `MainActivity.kt`, restaurar los handlers `estado`/`activar`/
   `pedirPermiso` del canal `fuego/escudo` (ver git history v17.6.2) y el
   import `android.net.VpnService` + el bloque `REQ_ESCUDO_VPN` de
   `onActivityResult`.
5. En `lib/services/feature_flags.dart`, poner `enableVpnFeature = true`
   y devolver la pantalla (EscudoScreen) a las rutas de Ajustes.
6. ANTES de publicar: revisar la política vigente de Google Play sobre
   VpnService (declaraciones de VPN, permisos, información al usuario):
   https://support.google.com/googleplay/android-developer/answer/18265346
   La política exige declaraciones específicas para apps que usan
   VpnService — la recuperación exige pasar por esa revisión.

## Verificación de que NO está en el bundle (tras compilar tú el AAB)

```bash
# 1) El servicio no puede aparecer en el merged manifest:
AAPT=$(ls -1 $HOME/Android/Sdk/build-tools/*/aapt2 | tail -1)
$AAPT dump xmltree --file AndroidManifest.xml app-release.aab 2>/dev/null | grep -i vpn || echo "SIN VPN ✓"

# 2) Ninguna clase VpnService en el dex:
unzip -p app-release.aab classes*.dex 2>/dev/null | strings | grep -c "EscudoVpnService" || echo "0 clases ✓"

# 3) BIND_VPN_SERVICE ausente del merged manifest:
$AAPT dump permissions app-release.aab | grep -i BIND_VPN || echo "SIN BIND_VPN_SERVICE ✓"
```

La ausencia en un archivo fuente no demuestra por sí sola la ausencia en
el AAB — por eso este procedimiento reproducible (mandato §9.4).
