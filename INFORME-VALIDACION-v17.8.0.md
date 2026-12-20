# INFORME DE VALIDACIÓN · v17.8.0 — OPERACIÓN RESCATE TOTAL

## 0 · Contexto y punto de partida

El Director denunció que, con la v17.7.2 en el teléfono, persistían los
dos P0 («abro YouTube con pase de 2 min, sale "TikTok · 2 min", y al
volver al launcher esa pantalla sigue ahí BLOQUEÁNDOLO TODO»), el fuego
de Home se desplazaba a la derecha, el `+X` no viajaba al número y el
spotlight del onboarding nacía demasiado arriba. Esta entrega NO repite
parches: hace la autopsia de POR QUÉ la cura de v17.7.2 no curó, la
corrige de raíz con TRES capas independientes, y cierra los hallazgos
adicionales de la auditoría adversarial.

**Metodología (mandato §0):** tres auditorías sub-agente en paralelo
(nativo/ventanas · animaciones/coordenadas · adversarial general) + mi
verificación forense propia de CADA hallazgo antes de tocar código
(análisis estructural del bundle Next.js minificado con walker de
profundidad de llaves), + verificación REAL en navegador headless de las
leyes web contra el DOM, + banco de regresión completo con el SDK real.

## 1 · LA CAUSA RAÍZ DE LOS DOS P0 — LA CURA QUE NUNCA CORRIÓ

### 1.1 El parche r128 era un NO-OP (por eso «estaba arreglado» y seguía roto)

v17.7.2 diagnosticó BIEN el P0 (la hoja de dosis del bundle web queda
viva con su recibo porque el bundle sólo llama `nav('home')` cuando la
app NO abre) pero su cura tenía un error fatal de selector:

- r128.js:158/201 buscaba el recibo con `.passes .pa-entrega` —
  exigiendo que el recibo fuera DESCENDIENTE de `.passes`.
- El análisis estructural del chunk `9e5a232613b6633b.r85.js`
  (offsets 169194–174035, verificado con un walker de profundidad de
  llaves) demuestra que el recibo `.pa-entrega` es **HERMANO** de
  `.passes` (ambos hijos de `.f-safe`):

```
.f-safe (position:relative)
 ├─ .passes > .passes-inner > (…pa-head, dial «A TU MEDIDA»,
 │   pass-opt «2 MIN», pa-ritual, .pa-cancel «CANCELAR»)
 └─ [x&&j] .pa-entrega   ← EL RECIBO (kicker «TIKTOK» HARDCODEADO
     + «N MIN» + «−cost») — position:absolute;inset:0;z-index:30,
     SIN NINGÚN BOTÓN: traga TODOS los toques del launcher
```

El selector nunca matcheaba → `programarSalida()` jamás corría → la
hoja con el recibo seguía viva PARA SIEMPRE sobre el launcher. El
denominado P0 «ya corregido» no lo estaba: **sus dos síntomas (el
bloqueo y el nombre «TikTok») eran LA MISMA PANTALLA.**

### 1.2 La cura v17.8.0 · TRES capas independientes (ley r129 + Dart + resume)

1. **LEY r129 «LA SALIDA QUE EXISTE»** (`assets/web85/_r129/r129.js`,
   nueva, declarada en pubspec y cargada en index.html antes del
   bundle): detecta el recibo de la HOJA a nivel de documento
   (`querySelectorAll('.pa-entrega')` excluyendo por
   `closest('.flotante-bg')` el de la carta in-bundle, que ya sale
   solo), viste su kicker con la app REAL (`.pa-app` de la propia
   hoja → «YOUTUBE»; sin objetivo, «EL PASE» — JAMÁS el nombre de
   otra aplicación), y a los 2,4 s devuelve la casa a Home por el
   CANCELAR propio del bundle (`.pa-cancel`/`.passes-cancel`,
   selectores SÍ verificados como descendientes de `.passes`) con
   respaldo `__FuegoNav('home')` + `__fuegoGoHome()`. El toast
   mentiroso «PASE SIN GASTAR» se calla en la ventana de salida. Si el
   WebView se congeló con el recibo arriba, el reintento vive en
   `visibilitychange` (al volver a ser visible, se sale YA).
2. **RED DE DART** (`casa_bridge.dart`): tras armar un pase con éxito,
   a los 4 s `verificarHojaViva()` hace la misma comprobación y sale
   si el recibo sigue vivo — no depende de que la ley web cargue.
3. **RED DEL RESUME** (`casa_viva_screen.dart`): al volver el proceso
   a primer plano (`didChangeAppLifecycleState.resumed` — el usuario
   pulsó Home o vino de Recientes), la misma comprobación. Nada
   propio del launcher puede dejarlo tras una hoja sin botones.

### 1.3 La carrera que expulsaba a mitad de pase (auditoría nativa R2)

`_launch` avisaba al Muro (`_avisarEnemigo` → puede levantar la CARTA
flotante) ANTES de armar el pase; con el sync de 450 ms reordenado, la
carta nacía sobre la hoja y su resolución «silence» de los 15 s
EXPULSABA la app con el pase válido (y traía la casa al frente).
Curas:
- El pase SE ARMA PRIMERO, el aviso llega después (casa_bridge.dart).
- `resolverWeb`: con un pase válido cubriendo el objetivo, «silence»
  recoge la carta en silencio (sin expulsar, sin traer la casa) y
  «home» (VOLVER) mantiene la salida del usuario pero NO mata la app
  autorizada (`resolverSalida(expulsar=false)`) (PaseFlotante.kt).
- **LA ESCOBA DEL ZOMBI**: una carta legítima jamás pasa de ~20 s;
  si una ventana queda >25 s arriba (doble fallo de WindowManager,
  OEM congelando el proceso), el watchdog del Muro la recoge
  (`PaseFlotante.recogerZombi()`, llamado desde MuroWatchdogReceiver
  cada latido) — la tercera red del ancla (auditoría R3).

## 2 · EL FUEGO DE HOME (§3) Y EL `+X` (§4) — LA CASA QUIETA

La auditoría de animaciones demostró que **el motor Dart es
byte-idéntico** entre v17.6.2 (la última buena) y v17.7.2 (la rota):
vuelo_tour, cosecha, brasa, amanecer, tour — 0 líneas de diff. La
regresión vivía en el WEB:

1. **El fuego**: el ancho del número se congela al peor caso («100»)
   por la ley r125 — pero SÓLO al montar y cada 2 s. Cada re-mount de
   la home (volver de YouTube) dejaba el número SIN congelar hasta el
   próximo latido → la columna re-fluía → **la llama se desplazaba**.
   Además r127 (LA VOZ JUSTA) liberaba el congelado del número al
   cambiar la voz — innecesario: su fuente es SIEMPRE BebasNeue
   (fijado en el CSS del bundle), la voz no le afecta.
   **Curas:** r127 ya sólo libera la columna del reloj (edición
   quirúrgica, la lógica del día INTACTA) y r129 re-clava el
   congelado EN EL MOMENTO (MutationObserver) cuando `.home-fire-num`
   nace o su texto cambia.
2. **El `+X`**: con la hoja atascada (§1) la home del DOM no existía
   → la medición del blanco caía al fallback fijo de esquina → el
   chip «terminaba en posición incorrecta». Y con el número
   descongelado, el blanco medido era el de hace un latido.
   **Curas:** la hoja ya no se atasca (§1), el número ya no se mueve
   (arriba) y además los CUATRO nacimientos de vuelo miden ahora
   `_medirZonasEstables()` — el blanco se acepta sólo cuando DOS
   lecturas separadas 140 ms devuelven la misma geometría (±1 px).
3. **Verificación REAL en navegador headless** (Chromium real, leyes
   reales, CSS real, DOM con la estructura exacta del bundle):
   - recibo de la hoja → CANCELAR clicado a los 2,4 s (reintenta
     mientras viva), kicker «TIKTOK»→«YOUTUBE» ✓
   - el recibo de la carta in-bundle NO dispara la salida (0 clicks
     en 3 s) ✓
   - número congelado 76 px al montar; con el cambio de voz a Sora
     el número SIGUE congelado y el reloj se re-clava (208→203 px,
     con la métrica nueva — la cura de la voz intacta) ✓
   - re-mount simulado (nodo nuevo) → re-congelado en <0,7 s (antes,
     hasta 2 s de ventana) ✓

## 3 · ONBOARDING / SPOTLIGHT (§5)

El tour aceptaba la PRIMERA medida válida de las zonas: la home
existía antes de estar quieta (fuentes cargando, congelados sin
aplicar) y el spotlight abría sobre donde el fuego AÚN NO estaba —
todo el tour heredaba esa medida (no re-mide). **Cura:** el host del
tour exige DOS lecturas iguales (reloj, llama, número y dígito, ±1 px)
antes de aceptar las zonas; el techo sube a 6 s y, si la casa no asienta,
se usa la última candidata válida en lugar de descartar el tour.

## 4 · TREGUA DE COMPARTIR (§7) — verificación

La implementación nativa (FireState.kt) está SANNA y se mantiene:
30 s exactos (`TREGUA_SHARE_MS = 30_000L`), reloj MONOTÓNICO
(`SystemClock.elapsedRealtime`, inmune a NTP y cambios de hora),
idempotente (un share repetido devuelve SU id, no reinicia), muerta
por definición tras reboot, persistida (sobrevive al kill del
proceso), y nace SÓLO del gesto manual (4 concesores: los botones
compartir de la carta web/nativa y los canales de compartir
texto/imagen de MainActivity — ningún callback indirecto). El Muro la
consulta en todas sus puertas. Contrato anclado en el banco nuevo.

## 5 · PANTALLAZO ROJO (§8) — causas identificadas y curadas

Las candidatas reales de excepción (auditoría adversarial §6) con cura
en esta entrega:
1. `clamp(0, cap − hoy)` INVERTIDO en la economía (monje/fricción):
   con `_monkFireHoy` restaurado por encima del tope (prefs
   corruptas o tope rebajado en el futuro) lanzaba `ArgumentError` y
   el pago moría en silencio — el punto nº1 de la lista. Cura: el
   hueco se calcula con su propio clamp que jamás cruza el 0
   (fire_service.dart ×3) + la restauración de topes re-clava el
   rango al leer del disco.
2. Casts del telar (`msg['pass'] as Map`): un payload raro mataba el
   MENSAJE ENTERO en silencio → `is Map` que nunca lanza
   (casa_bridge.dart).
3. `as RenderBox?` sobre el dígito en el RPE (TypeError en paint) →
   comprobación `is` (rpe_celebration.dart).
4. Intensidad restaurada sin rango (prefs corruptas pintaban
   imposibles) → `clamp(1, 100)` al restaurar.
Si aparece un pantallazo nuevo: el guardián (CrashGuard) ya conecta
`FlutterError.onError` + `PlatformDispatcher.onError` y ahora etiqueta
la versión correcta (ver §6); el log §J del CHECKLIST lo canta.

## 6 · AUDITORÍA ADVERSARIAL (§11) — hallazgos y destino

Verificados los dos errores de tipos históricos: **el fix
`reward` num/int de v17.7.1 SIGUE SANO** (onFocusBlockCompleted con
`.round()` int) y **FeatureFlags sigue único y central** (una sola
definición, 3 usos, flag VPN en false). Curas adicionales de esta
entrega:
- **P1 · cobro sin entrega**: las dos puertas Dart (cajón y peaje de
  la casa) cobraban el pase y ABRÍAN sin mirar el resultado → ahora
  reembolsan íntegro si la app no abre (mismo contrato que armarPase).
- **P2 · la placa de versión mentía**: Ajustes mostraba «8.0.0»
  (congelada desde v6.0.5) y el CrashGuard etiquetaba «17.0.0» →
  voz única `AppVersion.appVersion` ('17.8.0') en ambas, anclada al
  pubspec por el banco.
- **P2 · cleartext global**: `usesCleartextTraffic="true"` abría HTTP
  claro para TODOS los hosts (el motivo era UNO: la casa en
  127.0.0.1) → `networkSecurityConfig` oficial: cleartext SÓLO
  loopback, el resto cifrado (Data Safety honesto para Play).
- **P2 · firma silenciosamente degradada**: la build de release
  firmaba con la llave DEBUG sin decir nada (una APK así subida a
  Play bloquearía TODAS las actualizaciones futuras) → el release
  ahora FALLA con instrucciones claras; la firma debug exige
  pedirla explícitamente: `-Pfuego.permitirFirmaDebug=1`.
- Pendientes documentados (decisión de producto, ver AUDITORIA):
  el pase-tregua sobrevive al apagado del interruptor (≤60 min,
  acotado); el banco de la tregua vive en reloj de pared (el
  AntiTimeTravel lo revisa al arranque); estado demo del bundle
  visible antes del primer push; `sellarEnemigo` enmascara ≤3 s las
  vías secundarias de re-entrada (la primaria queda intacta).

## 7 · VPN (§9) — verificación de exclusión

- Manifest activo: CERO declaraciones VpnService / BIND_VPN_SERVICE /
  intent-filter `android.net.VpnService` (verificado sobre el XML sin
  comentarios — el contrato vive en test).
- `VpnService.prepare()` no se ejecuta: el canal `fuego/escudo`
  responde «no disponible» (MainActivity) y el flag
  `FeatureFlags.enableVpnFeature = false` es la única llave.
- Implementación íntegra archivada en `backup_vpn/`
  (EscudoVpnService.kt + EscudoDns.kt + README-RECUPERACION-VPN.md).
- Lo que NO pude verificar: el MANIFEST COMBINADO de la build (haría
  falta Gradle, PROHIBIDO aquí). Riesgo conocido y nulo: ninguna
  dependencia del proyecto es un plugin VPN (device_apps es local).
  Verifica tú con: `aapt dump xmltree app.aab AndroidManifest.xml`.

## 8 · Lo ejecutado en este entorno (cifras exactas)

| Verificación | Herramienta | Resultado |
|---|---|---|
| `flutter pub get` | SDK real Flutter 3.35.7 / Dart 3.9.2 | **OK · sin cambios de dependencias** |
| `flutter analyze` | SDK real | **0 ERRORES · 135 warnings+infos (TODOS preexistentes; idéntico al baseline v17.7.2)** |
| `flutter test` (COMPLETA) | SDK real | **911 tests · 899 PASAN · 12 fallan — EXACTAMENTE los mismos 12 del baseline v17.7.2 (verificado con el mismo JSON reporter sobre el ZIP original)**: botón SIM retirado en v17.6.0 (×7) y literales evolucionados (×5). Cero borrados, cero `skip`, cero nuevos |
| **NUEVO: `rescate_total_v1780_test.dart`** | SDK real | **27/27 VERDES** — contratos de todas las curas (r129 selector+salida+nombre, r127 fuego, carrera cerrada, escoba zombi, tregua 30 s, clamps, casts, AppVersion, NSC, guard de firma, VPN excluida) |
| Contrato del clamp actualizado | economia_v1770_test | **11/11** — la ley L17/L18 se ancla a la letra nueva (hueco seguro) + test nuevo de restauración con rango |
| Verificación web EN NAVEGADOR | Chromium headless (agente) | **PASA** — salida a 2,4 s, kicker vestido, carta excluida, congelados inmediatos (evidencia en docs-v17/evidencia-navegador-r129.txt) |
| Chequeo Kotlin estructural (5 archivos tocados) | análisis de llaves | 0 desbalances |
| Investigación web | fuentes oficiales | ver INFORME-INVESTIGACION-v17.8.0.md |

**NO ejecutado (prohibido):** compilación Android/Gradle/APK/AAB —
lo haces tú (COMANDOS-BUILD.md actualizado con el guard de firma).
**Pendiente de teléfono:** overlay/OEM/UsageStats — CHECKLIST §A–J.

## 9 · Archivos modificados respecto a v17.7.2 (lista exacta)

| # | Archivo | Cambio |
|---|---|---|
| 1 | `assets/web85/_r129/r129.js` | **NUEVO** · la salida que existe + el nombre en el recibo + el fuego clavado ya |
| 2 | `assets/web85/index.html` | carga r129 (tras r128, antes del bundle) |
| 3 | `assets/web85/_r127/r127.js` | liberarR125 ya NO toca `.home-fire-num` (la lógica del día INTACTA) |
| 4 | `pubspec.yaml` | declara `_r129/` + versión 17.8.0+1708000 |
| 5 | `lib/casa/casa_bridge.dart` | carrera cerrada (armar→avisar) + red de salida `verificarHojaViva` + casts blindados |
| 6 | `lib/casa/casa_viva_screen.dart` | resume-sale-de-la-hoja + reembolso en la puerta del peaje + `_medirZonasEstables` |
| 7 | `lib/casa/casa_tour.dart` | el tour exige DOS medidas iguales (spotlight sobre el fuego real) |
| 8 | `lib/screens/app_drawer_screen.dart` | reembolso si la app no abre |
| 9 | `lib/services/fire_service.dart` | clamps seguros (monje ×2, fricción) + restauración con rango + intensidad clamp |
| 10 | `lib/services/app_version.dart` | **NUEVO** · la versión, una sola voz |
| 11 | `lib/screens/settings_screen.dart` | placa = AppVersion.appVersion |
| 12 | `lib/services/crash_guard_service.dart` | informes etiquetados con AppVersion.appVersion |
| 13 | `lib/widgets/rpe_celebration.dart` | cast RenderBox seguro |
| 14 | `android/.../PaseFlotante.kt` | silence/home no expulsan con pase válido + `recogerZombi()` |
| 15 | `android/.../MuroWatchdogReceiver.kt` | la escoba del zombi cada latido |
| 16 | `android/app/src/main/AndroidManifest.xml` | NSC en lugar de cleartext global |
| 17 | `android/app/src/main/res/xml/network_security_config.xml` | **NUEVO** · cleartext sólo loopback |
| 18 | `android/app/build.gradle` | guard de firma de release (con llave de escape documentada) |
| 19 | `test/rescate_total_v1780_test.dart` | **NUEVO** · 27 contratos |
| 20 | `test/economia_v1770_test.dart` | contrato del clamp evoluciona con la cura (trazado) |
| 21 | `test/peaje_gate_v1612_test.dart` | ventana del contrato ampliada (la ley del orden no cambia) |
| 22 | 27 tests de pin de versión | 17.8.0+1708000 (convención histórica) |
| 23 | Documentación | INFORME-VALIDACION (este), AUDITORIA-MEJORAS, INFORME-INVESTIGACION, CHECKLIST-TELEFONO, REGISTRO-CAMBIOS, COMANDOS-BUILD, evidencia navegador |

## 10 · Matriz de aceptación del mandato §13 — estado HONESTO

| Área | Estado |
|---|---|
| Nombre del pase (YouTube≠TikTok) | **CORREGIDO, PENDIENTE DE TELÉFONO** — navegador real + contratos; CHECKLIST A1–A6 |
| Launcher usable tras Home | **CORREGIDO, PENDIENTE DE TELÉFONO** — 3 capas (r129, red Dart, resume) + navegador; A2–A3, F |
| Sin overlays bloqueantes | **CORREGIDO, PENDIENTE DE TELÉFONO** — escoba del zombi + carrera cerrada; F1–F5 |
| Fuego de Home en posición fija | **CORREGIDO, PENDIENTE DE TELÉFONO** — r127 quirúrgico + r129 inmediato; navegador verificó congelado y re-mount; B1–B4 |
| Contador no desplaza icono | ídem (congelado al peor caso «100», cifras tabulares del reloj intactas) |
| `+X` viaja al contador | **CORREGIDO, PENDIENTE DE TELÉFONO** — motor intacto + blanco estable ×2 lecturas + hoja que ya no tapa la home; C1–C5 |
| Onboarding: spotlight alineado | **CORREGIDO, PENDIENTE DE TELÉFONO** — medidas asentadas; D1–D3 |
| Compartir: tregua 30 s sin bucles | **VERIFICADO EN CÓDIGO Y CONTRATOS, PENDIENTE DE TELÉFONO** — implementación nativa sana (monotónica, idempotente, del gesto); E1–E7 |
| Pantalla roja | **CAUSAS IDENTIFICADAS Y CORREGIDAS** (4 curas de excepción); si aparece una nueva, CrashGuard + §J la cazan |
| VPN archivada y excluida | **CORREGIDO Y VERIFICADO** (manifest, flag, código, backup_vpn/); manifest combinado: pendiente de tu build (§7) |
| Textos: Excel editable | **GENERADO** — 3.976 textos, 4 hojas, ID estables, TSV + guía |
| Regresiones: fix del día intacto | **VERIFICADO** — r127/r128 sin tocar su lógica del día; misma base de tests (899 + 28 nuevas) |

**No declaro resuelto en teléfono lo que sólo verifiqué en código y
navegador.** El CHECKLIST-TELEFONO.md §A–J es el juez final, con la
captura ADB de 30 s para cualquier residuo.
