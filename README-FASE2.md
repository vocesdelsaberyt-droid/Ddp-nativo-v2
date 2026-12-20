# DOPAMINE DETOX PHONE · FUENTE v16.1.2 «EL BALUARTE»
### FASE 2 — Auditoría adversarial, consolidación y correcciones · SIN APK (prohibida)

**Base:** v16.1.1 «LA FORTALEZA» (fase 1). **Método:** inventario → 5 auditorías adversariales independientes → implementación controlada → revisión adversarial independiente de los diffs (veredicto: APTO CON CORRECCIONES, todas aplicadas). **Historial:** git local (8 commits; `git diff 44bc880 HEAD` = todo el cambio desde la fuente original).

---

## 1 · RESULTADO DE LA AUDITORÍA ADVERSARIAL (sobre los cambios de la fase 1)

| Cambio v16.1.1 | Veredicto del adversario | Consecuencia |
|---|---|---|
| rescue_code Base32 | **CORRECTO** (verificado de forma independiente: round-trip 0/1280 fallos, CRC estándar, padding exacto) | — |
| Canal share unificado | **CORRECTO** (1 registro, FileProvider declarado, args coinciden) | — |
| Vela de escudos absorbente | **CORRECTO** (155/155 paréntesis, contenido íntegro, bloqueo real) | — |
| Puerta de permisos honesta + sello | **CORRECTO** (canPop verificado en los 3 push sites vivos) | Se añadió `dispose()` al timer del sello (N3) |
| Bolsillo de pases persistido (FireState) | **CON ERRORES — no funcionaba**: `setPassesAvailable` NO llamaba a `persistNow` (ningún escritor tocaba disco) y el `persistNow` de rebote grababa el valor PRE-concesión; `attach()` restauraba SIN guard y un re-attach pisaba la memoria viva | **Corregido en v16.1.2** (ver §2.1) |
| Nova rutaViva | CORRECTO con riesgos (ruta hardcodeada, arranque sin existsSync) | Corregidos (ver §2.7) |
| Peaje directo / doppelpass | PENDIENTES en fase 1 | **Terminados en v16.1.2** (ver §2.2/2.3) |
| league.json sanitizado | **COSMÉTICO**: las credenciales seguían hardcodeadas en `supabase_service.dart:254-256` (y contraseñas del keystore en claro en `build.gradle`) | **Corregido en v16.1.2** (ver §2.5) |

## 2 · CAMBIOS v16.1.2 (cada uno con motivo, evidencia y resultado de la revisión)

1. **FireState.kt — el bolsillo persiste de verdad** (fix del fix): `persistNow()` DENTRO de `setPassesAvailable` (antes ningún escritor lo llamaba y el disco quedaba rancio +1 justo al gastar); flag `passesSyncedByDart` + guard en `attach()` (un re-attach en proceso vivo ya no pisa la verdad de Dart con el disco rancio); `coerceAtLeast(0)` también al restaurar. Revisión: «correcto, el guard cura el re-attach en vivo».
2. **Doppelpass TERMINADO** (adversarial H6, la prioridad máxima del mandato): nuevo case `"isPassActiveNative"` en el canal dopamine de MainActivity.kt (devuelve `FireState.isPassStillValid()` = vivo Y no vencido, semántica verificada :741-765) + `AudioFadeService.isPassActiveNative()` + consulta `fire.isPassActive || await isPassActiveNative()` en **los tres puntos de decisión**: cajón (app_drawer), casa web (casa_viva) y puente (casa_bridge). Revisión: «el handler está en el canal correcto».
3. **Gate del peaje directo COMPLETO** (adversarial H3/H4): `_abrirPeaje` ahora decide en el MISMO orden que el cajón (monje → pase vivo Dart∪nativo → tregua → canUsePass→PassSelection → peaje) + candado `_peajeEnPantalla` que abraza TODO el cuerpo (doble push simultáneo web+PEAJE_DIRECTO = −10×2, curado) + `mounted` tras los awaits (revisión E2/E3).
4. **Navegante — perímetro de scheme cerrado de verdad** (adversarial H1/H3-H5): el filtro de fase 1 sólo cubría 2 rutas; ahora también (a) `abrirCapaReal` (chokepoint: TODA carga de la capa, incluida la de `shouldOverrideUrlLoading` de BRASAS, que dejaba pasar `data:`/`blob:`), (b) el `shouldOverrideUrlLoading` de la PROPIA capa real (redirects internos), (c) `openInNewWindow`. Revisión: «no hay ningún `loadUrl("file:` en todo el Kotlin/Dart — no hay hueco real».
5. **Secretos FUERA del fuente** (adversarial F/H1-H2): `supabase_service.dart` viaja con constantes VACÍAS (las URL/anonKey vivían hardcodeadas — la sanitización de league.json era cosmética); contraseñas del keystore fuera de `build.gradle` (se leen de `keys/keystore.properties`, NO versionado; plantilla + guía en `keys/`); `.gitignore` + keystore y local.properties fuera del índice git; contraseña borrada también del COMENTARIO (revisión: «grep de secretos en árbol y git grep: 0 apariciones en trackeados»).
6. **BRASAS renace** (adversarial H6): `onRenderProcessGone` para la WebView de BRASAS (antes sólo la capa real tenía cura: crash del renderer = pantalla muerta). La casa renace en índice 0 (los velos y la capa siguen encima, revisión E8).
7. **NOVA honesta** (adversarial N1/N2/N4): `_load` comprueba `File.existsSync` (archivo borrado → la clave se retira, `setHasPhoto(false)`, painter de invitación — antes: foto rota + flag mentiroso); el directorio de la copia permanente se `createSync` (multiusuario/perfiles); la caída ya no es invisible (`debugPrint`).
8. **Rescate endurecido al importar** (adversarial H3/H6): lista blanca al ENTRAR (`removeWhere` con el mismo predicado que al exportar — antes un código hostil podía pisar prefs arbitrarias), paquetes `__enemies` validados con regex de paquete Android, cast seguro `whereType<String>` (antes una lista mixta reventaba a mitad de restauración dejando estado PARCIAL).
9. **Menores**: `canUsePass` usa el getter `treguaActiva` (valida saldo del banco — antes una tregua agotada en vivo seguía dando canUsePass=true); `collectBotin` CIERRA la hoja dentro del guard (antes el no-op dejaba botinOpen/sheetOn clavados); `setPassesAvailable` nativo ya no re-pone 3 con argumento nulo; allowFileAccess/allowContentAccess = false explícito en las WebViews del Navegante.
10. **Tests**: 25 tests contractuales actualizados a la versión real (clavaban 15.0.0/15.1.0/15.6.0/15.7.0/15.8.0 y fallaban contra 16.1.x) + **4 tests NUEVOS de invariantes críticas** (rescate round-trip/checksum/whitelist, doppelpass economía+contratos, gate del peaje orden+antidoble, vela absorbente+botín). Ver §5.

## 3 · REGLAS HISTÓRICAS (mandato §5) — evidencias y nivel de certeza

**A. TREGUA** — Comportamiento en v15.7/v16.1: idéntico (`app_drawer:486-489`, v15.9.2 «LA TREGUA: abre directo, sin pase y sin fuego»). Regla nativa NO persistida (FireState volátil, adversarial H8): tras proceso muerto el muro bloquea lo que la tregua permitiría hasta que Dart despierta. **Evidencia adicional nueva:** la duración `grantPassAndOpen(pkg, 5*60*60)` se interpreta en MINUTOS en MainActivity.kt:891-892 (`durationMinutes * 60 * 1000L`) = 18000 min = **12,5 días**, mientras el comentario histórico dice «5 h». Verbatim desde v15.9.2 (preexistente, no introducido aquí). **DECISIÓN DEL PROPIETARIO:** ¿la tregua debe abrir 5 h o 12,5 días? (si es 5 h, el valor correcto es 300).

**B. PiP / FuegoPip** — Regla (FASE 1, FuegoPip.kt): expulsión al agotar el pase con «última enemiga vista < 90 s» aunque el foco actual sea una app NORMAL. Sin cambios en ninguna versión entregada. **DECISIÓN DEL PROPIETARIO:** ¿exigir foco vacío/ilegible antes de expulsar? (evidencia en FuegoPip.kt; no se modificó).

**C. CUARTO INTENTO** — Evidencia (fire_service.dart:1656-1665, idéntico v15.7↔v16.1): `_dailyAttempts` se incrementa al CONCEDER (onPassUsed:3636), no al intentar abrir → el «4º intento» cuenta concesiones. `peajeTriggerAttempt=4`, `maxDailyPasses=3`. Comportamiento estable en todas las versiones → **no se cambió** (regla consistente históricamente, sólo el NOMBRE es impreciso). Certeza ALTA.

**D. Pase web del gate del Navegante nace UNIVERSAL** (adversarial H5-agente1): 2 min de web desbloquean TODAS las apps restringidas (`PaseFlotante.kt:1008` concede sin alcance aunque la carta fuera por un HOST; `ConcesionTranquila.conceder` con alcance web es código muerto). **DECISIÓN DEL PROPIETARIO:** ¿el pase del Navegante debe ser de dominio (web) o universal?

## 4 · IDENTIDAD VISUAL (mandato §6) — qué hay y qué falta EXACTAMENTE

- **Llama nativa Flutter: INTACTA.** `lib/liga/llama_nativa.dart`, `borde_fuego.dart` y `lib/casa/amanecer.dart` son BYTE-IDÉNTICOS entre v15.7 y la fuente actual (diff verificado en esta fase). Nada que recuperar.
- **Llama clásica de BRASAS (v16.2): IMPOSIBLE con estos materiales.** Las clases `nv-llama-grad`/`nv-llama-core` NO están en los chunks compilados de NINGUNA de las tres fuentes (sólo existe `nv-llama-live`). **Falta exactamente:** el proyecto FUENTE Next.js de BRASAS (los .tsx: `TimerUI.tsx`, `NewTab.tsx`) — sólo se entregaron chunks compilados/minificados. Para recuperarla: re-exportar BRASAS desde su fuente con la llama clásica y el `pt-[9.5vh]`, regenerar `assets/brasas/` y actualizar el build id del pubspec.
- **Brújula animada de Búsqueda rápida:** `navegante_compass.dart` es 100 % estática y pertenece al árbol nativo huérfano (HomeScreen no navegable desde v9.1). La superficie real de búsqueda es el omnibar de BRASAS. El giro ~90° pedido requiere la misma re-export de BRASAS.
- **Buscador duplicado:** VERIFICADO que BRASAS tiene UN solo omnibar en Home (`nv-omni`); el duplicado era `_IntentionalSearchScreen` (home_screen.dart:1858, código muerto no ejecutable). Sin duplicado real en la app viva.

## 5 · INFORME DE PRUEBAS (clasificación honesta)

| Categoría | Contenido | Resultado |
|---|---|---|
| **Ejecutadas** | Balance de llaves/paréntesis mecánico (todos los Dart editados, incl. 4 tests nuevos: OK); greps de confirmación de los 20 cambios; verificación de símbolos Kotlin citados (isPassStillValid, NavUi.cBg, etc.); grep de secretos en árbol trackeado (0); simulación Python del algoritmo de rescate (FASE 1: 300/300 round-trip, 200/200 detecciones) | TODO OK |
| **Examinadas, NO ejecutadas** | 44 tests Dart (40 restaurados + 4 nuevos): 25 actualizados (clavaban versiones viejas), 4 de lógica pura válidos, 7 de widgets válidos, 4 nuevos diseñados con getters/imports verificados | Pendientes de `flutter test` |
| **Simulaciones aisladas** | Algoritmo de rescate (Python fiel) | Descrita como simulación, no como test de Android |
| **Comprobaciones estáticas** | Contratos de fuente en los tests nuevos (orden del gate, whitelist, canal único) | OK |
| **Requieren Android real** | Todo el doble-paso Dart↔Kotlin (isPassActiveNative en vivo), renderer crash, velos, peaje háptico, geometría de la capa, foto NOVA tras reboot | Lista §6 |

**NO se compiló, NO se ejecutó flutter test, NO se generó APK** (prohibido en esta fase; sin SDK Flutter en el entorno).

## 6 · PENDIENTES (clasificadas)

- **CRÍTICAS:** — (las 4 críticas de fase 2 están corregidas y revisadas; quedan las VALIDACIONES de dispositivo).
- **ALTAS:** (1) `shouldInterceptRequest` de BRASAS deja pasar hosts vacíos (adversarial H3 residual); (2) `/api/reader` del CasaServer sigue con CORS `*` y sin techo de tamaño (bind loopback ✓ — decide si acotar); (3) `copyText`/`capaRect` expuestos a iframes remotos (decisión de producto).
- **MEDIAS:** tregua nativa no persistida (H8); `_ultimoDominioWeb` no restaurado; monk sin persistencia (la sesión muere en silencio con el proceso); reportFire silencioso (`_online` no baja); `Esudos.completos` estático rancio fuera de LigaScreen; `onLenaReceived` sin idempotencia (sólo path DEV).
- **BAJAS:** comentarios obsoletos (10 s vs 15 s en PaseFlotante), `devForcePeaje` sin gate DEV, N9 reloj_colgado TextPainter.
- **DECISIONES DEL PROPIETARIO:** §3A (tregua 5 h vs 12,5 días), §3B (PiP 90 s), §3D (pase web universal vs dominio), umbral 50 (texts 50.000 supervivientes en settings — interpolar o dejar), `esBuildDelDirector` (true=build privada; false al distribuir) y si se quiere firma real en el código de rescate (hoy: credencial al portador).
- **VALIDACIONES PENDIENTES EN DISPOSITIVO:** `flutter analyze` + `flutter test`; pase por carta+cajón con proceso muerto (bolsillo + doppelpass); peaje del 4º intento end-to-end; rescate export→papel→import; NOVA tras reboot; scheme rejects en Navegante; renderer crash (chrome://crash); Redmi: blindaje y expulsión (regresión v15.7).

## 7 · CONTINUIDAD

- Copia de trabajo: `/home/z/my-project/work/fuego-16.1.1` (git, 8 commits; `git diff 44bc880 HEAD`).
- Scripts de la fase: `scripts/verificar_rescate.py`, `scripts/fix_tests_v1612.py`, `scripts/informe_v1612.py`.
- Materiales originales intactos: `/home/z/my-project/materials/{v15-7,v16-1,kit}`.
- **Restaurar secretos en tu build privada:** ver `keys/LEEME-SEGURIDAD.txt` (league.json para la Liga Real; constantes para el Altar; keystore + keystore.properties para firmar).
- **APK DEBUG/RELEASE: PROHIBIDA hasta tu autorización expresa** (incluida la compilación de verificación).
