# INFORME DE INVESTIGACIÓN · v17.8.0 — FUENTES CONSULTADAS

Fecha de consulta: 9-10 de diciembre de 2026. Sólo se listan fuentes
que se consultaron de verdad y qué decisión técnica justifica cada una.

## 1 · Requisitos de publicación (Google Play) — VIGENTES

**Consultado (dic 2026):**
- developer.android.com/google/play/requirements/target-sdk
  («Meet Google Play's target API level requirement»)
- support.google.com/googleplay/android-developer/answer/11926878
  («Target API level requirements for Google Play apps»)

**Hallazgo vigente:** desde el **31 de agosto de 2026**, las apps
nuevas y las actualizaciones deben apuntar a **Android 16 (API 36) o
superior** para poder subirse a Google Play (las existentes tuvieron
hasta el 1 de noviembre de 2026).

**Decisión que justifica:** el proyecto YA apunta a `targetSdk 36` /
`compileSdk 36` (android/app/build.gradle) — **cumple el requisito
vigente para una app nueva en diciembre de 2026**. No se tocó el
versionado del SDK (regla del mandato: sin actualizaciones
arbitrarias). Se recomienda vigilar la ventana de agosto de 2027
(API 37) para la siguiente publicación.

## 2 · Política de VpnService (Google Play)

**Consultado:** support.google.com/googleplay/android-developer/
answer/12564964 («Información sobre la política de VpnService»).

**Decisión que justifica:** una app que usa VpnService debe declararlo
en Play Console con divulgación prominente y consentimiento del
usuario. Como esta primera versión pública EXCLUYE la VPN por
completo (sin servicio en el manifest, sin `VpnService.prepare()`,
flag desactivado, código archivado en `backup_vpn/`), la app NO cae
en la categoría de «app VPN» del formulario de Data Safety: no hay
nada que divulgar. Cuando se restaure la VPN, habrá que responder el
formulario de VpnService de Play Console ANTES de publicar.

## 3 · Tráfico en claro (cleartext) — red de seguridad oficial

**Consultado:** developer.android.com/privacy-and-security/
security-config («Network security configuration»).

**Decisión que justifica:** la casa web se sirve desde `127.0.0.1`
(servidor efímero del propio launcher) y Android 9+ bloquea HTTP en
claro con `net::ERR_CLEARTEXT_NOT_PERMITTED`. La solución oficial no
es `usesCleartextTraffic="true"` global (lo que hacía v17.7.2: HTTP
claro permitido para TODOS los hosts) sino la configuración de red:
`cleartextTrafficPermitted="true"` SÓLO para los dominios `127.0.0.1`
y `localhost`, y `false` para todo lo demás. Implementado en
`android/app/src/main/res/xml/network_security_config.xml` + atributo
`android:networkSecurityConfig` del manifest.

## 4 · UsageEvents / detección de primer plano

**Consultado:** developer.android.com/reference/android/app/usage/
UsageEvents.Event (constantes ACTIVITY_RESUMED/PAUSED/STOPPED) y el
comportamiento documentado de `queryEvents`.

**Verificación sobre el código:** el Muro ya usa
`ACTIVITY_RESUMED/PAUSED` (alias confirmados API 29; los
`MOVE_TO_*` están obsoletos desde API 29 — el código era correcto,
se conserva). El conocido issue 309104474 (lastTimeUsed miente
navegando desde RECIENTES) ya está cubierto por la ventana
`DEPARTURE_EVIDENCE_MS` de 15 s. Ningún cambio necesario.

## 5 · Ventanas superpuestas (overlays)

**Consultado:** developer.android.com/reference/android/view/
WindowManager.LayoutParams (semántica de TYPE_APPLICATION_OVERLAY,
FLAG_NOT_TOUCHABLE, FLAG_NOT_FOCUSABLE, FLAG_DIM_BEHIND como
propiedad de la VENTANA).

**Verificación sobre el código (inventario de las 5 ventanas
reales de la app):**
- La carta (86 % × 430 dp, interactiva, dim 0.45): legítimamente
  interactiva — su ciclo de vida tiene ahora CUATRO redes de
  retirada (su propia cuenta de página, TTL nativo, drop de
  onResume, y NUEVO: la escoba del zombi del watchdog >25 s).
- El velo (AtardecerOverlay) es `MATCH_PARENT` pero
  `FLAG_NOT_TOUCHABLE` (sólo oscurece — no bloquea toques) y con TTL
  propio.
- El ancla y el centinela son 1×1 / 1 px NO táctiles.
- Ninguna ventana de la app es pantalla completa E interactiva a la
  vez. El «bloqueo del launcher» no era una ventana nativa: era la
  HOJA DEL DOM de la casa (ver INFORME §1) — curada con r129 + las
  dos redes de Dart.

## 6 · Animaciones Flutter (Overlay / coordenadas / controladores)

**Consultado:** docs.flutter.dev (Overlay y OverlayEntry),
api.flutter.dev (RenderBox.localToGlobal, AnimationController).

**Verificación sobre el código:** los vuelos de esta app NO usan
`OverlayEntry`: todo vive en un Stack interno de la casa
(Positioned.fill) con coordenadas coherentes (sonda
getBoundingClientRect del WebView = px lógicos del Stack). Los
`dispose` de los controladores y la limpieza de los overlays están
intactos (motor byte-idéntico a la versión buena). La cura del §4 no
tocó el motor: endureció la MEDICIÓN del blanco (dos lecturas
estables) y la quietud del DOM.

## 7 · Firma de release (Play)

**Consultado:** la documentación de Play sobre actualizaciones
(firma irreconciliable: una APK firmada con una llave distinta a la
publicada NO puede actualizarse jamás).

**Decisión que justifica:** el guard de firma de build.gradle —
el release YA NO firma debug en silencio (una candidata debug firmada
subida a Play cerraría la app para siempre); la firma debug para
PRUEBAS locales se pide explícitamente con
`-Pfuego.permitirFirmaDebug=1`. Instrucciones en keys/LEEME-SEGURIDAD
y COMANDOS-BUILD.md.

## 8 · Lo que NO se pudo verificar desde aquí

- El manifest COMBINADO de la build final (haría falta ejecutar
  Gradle — prohibido por el mandato). Ninguna dependencia del
  proyecto aporta servicios VPN (device_apps es local). Comando para
  tu verificación local: `aapt dump xmltree app.aab AndroidManifest.xml`.
- El comportamiento OEM real (MIUI/HyperOS congelando procesos): los
  cinturones del watchdog/latido siguen siendo la defensa, y el log
  ADB del CHECKLIST §J delatará cualquier residuo.
