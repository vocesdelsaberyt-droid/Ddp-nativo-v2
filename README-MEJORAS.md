# DOPAMINE DETOX PHONE · FUENTE v16.1.1 «LA FORTALEZA»
### Paquete de fuentes mejoradas tras la auditoría integral — SIN APK (prohibida en esta fase)

**Base:** `FUEGO-FUENTE-v16.1.0-EDITABLE.zip` (pubspec interno `15.19.3+165903`, archivos del 25-nov, la fuente MÁS EVOLUCIONADA de las tres entregadas: contiene PeajeDirecto, NaveganteRosas, rescate, escudos_vela, premium_umbral, reloj_colgado, sql v5/v6 y `allowBackup=false`). Además se restauró la carpeta `test/` (40 tests) que esta fuente había PERDIDO y que sí existía en el KIT-RESTAURACION.

**Versionado:** `16.1.1+161001` (evolución de la fuente v16.1; no usa el nombre v16.2.0 porque históricamente designa los cambios de BRASAS —llama clásica y NewTab— que NO están en ningún material entregado, ver §BRASAS).

---

## 1 · MATERIALES DE PARTIDA (inventario e integridad)

| Material | SHA-256 (primeros 16) | Archivos | Estado |
|---|---|---|---|
| DOPAMINE_DETOX_MATERIALES.zip | b95b05f340915f58 | 3 ZIP | íntegro |
| FUEGO-FUENTE-v15.7.0-EDITABLE.zip | 28d44c2130f7e4e4 | 543 | íntegro (referencia funcional Redmi) |
| FUEGO-FUENTE-v16.1.0-EDITABLE.zip | f91cf08347e9323d | 514 | íntegro → **BASE** (15.19.3 interna) |
| KIT-RESTAURACION.zip | b2fe36732128d41f | 705 | íntegro (= v15.7 + 8 parches v15.8, re-versionado 16.1.0, con artefactos .gradle/build) |

**Hallazgo clave de recuperación:** el KIT-RESTAURACION **NO** es la evolución posterior: su `lib/` es prácticamente v15.7 (8 archivos con los parches de rendimiento v15.8 «LA PIEDRA ANGULAR») y su `PaseFlotante.kt` es byte-idéntico al de v15.7 (sin cuenta SIN_PASES ni PEAJE_DIRECTO). Restaurar desde el KIT habría REVERTIDO el flujo del 4º intento. El ZIP «v16.1.0-EDITABLE» es el código más moderno de los tres.

## 2 · CAMBIOS IMPLEMENTADOS (verificados estáticamente; ver §6 honestidad)

| # | Archivo | Cambio | Severidad del bug |
|---|---|---|---|
| 1 | `lib/services/rescue_code.dart` | **Cura del Base32**: alfabeto único de 32 símbolos (`ABCDEFGHJKMNPQRSTUVWXYZ023456789`) para codificar/decodificar/validar; CRC empaquetado en 2×5 bits exactos (antes `crc ~/ 30` sobre alfabeto de 31 → `RangeError` ~9% de casos); el alfabeto viejo tenía 33 entradas con W/X DUPLICADOS → round-trip corrupto en ~100% de códigos. Además las claves `pro_*` y `vibration_intensity` viajan (el PRO ganado ya no se pierde al migrar). `__v=161100`. | CRÍTICO |
| 2 | `android/.../MainActivity.kt` | **Canal `share` unificado**: el registro v15.19.3 (`shareText`) era SOBREESCRITO por el v4.9.0 (`sharePng`, mismo canal: el último `setMethodCallHandler` gana) → el CTA «COMPARTIR DOPAMINE DETOX PHONE» devolvía `notImplemented` y el `catch(_)` lo tragaba. Ahora un solo registro con ambos métodos. | CRÍTICO |
| 3 | `lib/ligareal/widgets/escudos_vela.dart` | **La vela absorbe de verdad**: `AbsorbPointer(absorbing:false)` era código muerto (drags/swipes atravesaban hacia la Liga). Ahora el velo visual absorbe TODO y el contenido propio (botones) vive encima, fuera del AbsorbPointer. | CRÍTICO |
| 4 | `lib/screens/permissions_gate_screen.dart` | El flag `fuego_permissions_granted` se escribe con la VERDAD (`_requiredGranted`) en vez de `true` fijo (la sesión ya no miente; el arranque lo corregía, la sesión no). Pila curada: si la puerta fue empujada (desde la vela), `_enterApp` hace `pop` (antes dejaba `LigaScreen→CasaViva` duplicada). **Sello typewriter** breve «TUS ESCUDOS ESTÁN SELLADOS» al conceder las dos llaves (mandato §9). La puerta sigue SIN cerrojo (regla v15.9.4 intacta). | ALTO |
| 5 | `lib/ligareal/app_state.dart` | `collectBotin()` respeta la guardia de escudos §2.2 (igual que `sumarFuego`): sin escudos no hay +5 ni reporte al servidor. | ALTO |
| 6 | `lib/widgets/visual_anchor.dart` | NOVA persiste `rutaViva` (la copia permanente `fuego_foto_permanente.jpg`) en vez de la ruta de caché del picker → la foto sobrevive a reinicios/limpieza. | ALTO |
| 7 | `lib/services/crash_guard_service.dart` | `appVersion` 14.28.0 → 16.1.1 (los crash reports viajaban mal etiquetados). | ALTO |
| 8 | `android/.../FireState.kt` | **El bolsillo de pases se persiste** (`passes_available` en `fuego_fire_state`, restaurado en `attach()`): tras la muerte del proceso, la carta ofrecía 3 pases ya gastados (pase gratis + SIN_PASES falso). | ALTO |
| 9 | `android/.../NaveganteActivity.kt` | `openWeb` y `openExternal` del puente `BrasasNative` sólo aceptan **http/https** (antes un `file://`/`intent://` llegado desde un iframe remoto se cargaba/lanzaba tal cual). | ALTO |
| 10 | `lib/services/entitlement_service.dart` + `lib/ligareal/net/league_sync.dart` | **Interruptor `esBuildDelDirector`**: la siembra del UUID del Director sólo ocurre en su build privada. Hoy `true` (comportamiento idéntico, CERO cambio de regla); al distribuir la app se pone `false` — sembrar ese UUID en cada instalación nueva COLISIONA en la BD real de Supabase (todos serían fundador/PRO/PENEGORDODETOR). El Director migra su identidad con el código de rescate (ya sano). | CRÍTICO (bloqueante de release) |
| 11 | `assets/league.json` | **Sanitizado**: URL y anon key VACÍOS para que las credenciales no viajen en el ZIP (el KIT ya venía así; la fuente v16.1 las llevaba rellenadas). Ver §5 para restaurarlas. | CRÍTICO (fuga) |
| 12 | `pubspec.yaml` | Versión `16.1.1+161001` con historial de la auditoría. | — |

**Verificaciones ejecutadas:** balance de llaves/paréntesis de los 7 Dart editados (OK), greps de confirmación de cada parche, y **simulación Python fiel del algoritmo de rescate**: viejo 300/300 códigos corruptos; corregido **0/300 fallos** y detección de 200/200 símbolos alterados (script: `/home/z/my-project/scripts/verificar_rescate.py`).

## 3 · HALLAZGOS VERIFICADOS Y DOCUMENTADOS (sin cambio de código — requieren decisión o entorno Android)

1. **Doppelpass (fuente dual del pase):** Dart (`isPassActive` = timer) y Kotlin (`FireState.passActive`) pueden divergir; la carta concede en nativo sin armar el timer Dart → el cajón puede ofrecer PassSelection con el pase ya vivo. **Plan exacto:** añadir `peekPassActive` al canal `fire` en MainActivity.kt, exponerlo en `AudioFadeService` y consultarlo en `app_drawer_screen.dart` (línea ~478) antes de ofrecer PassSelection; el fix #8 (bolsillo persistido) ya elimina el disparador más frecuente.
2. **Peaje directo sin gate Dart:** `_abrirPeaje`/`_drenarPeajeDirecto` (casa_viva_screen.dart:520-548) empuja PeajeScreen sin comprobar `canUsePass`. Con el bolsillo sincronizado (#8) la ventana se estrecha; el gate definitivo necesita pruebas Android (riesgo de romper el flujo del 4º intento sin poder validarlo).
3. **Espera de 10 s:** NO existe como regla de primera entrada al cajón. Los únicos 10 s reales: cuenta SIN_PASES→peaje (`PaseFlotante.kt:579-595`) con comentarios que dicen «10 s» mientras `CUENTA_MS=15_000`. Se documenta; NO se cambió la regla (el código manda: 15 s).
4. **Tregua:** `setTregua` nativo es volátil y el Muro no la consulta cuando Dart está muerto (la carta aparece durante la tregua). Requiere decisión de producto (regla de negocio).
5. **FuegoPip:** expulsión con «última enemiga vista <90 s» aunque el foco sea una app NORMAL. Requiere decisión del Director.
6. **«4º intento»** cuenta CONCESIONES, no intentos de apertura (`_dailyAttempts` sólo sube al conceder). Desajuste semántico documentado.
7. **`_ultimoDominioWeb`** volatile en `ConcesionTranquila.kt`: tras reinicio, el pase web revive pero el dominio pagado no se restaura de `passAllowedPackages`. Pendiente.
8. **CasaServer `/api/reader`** con `Access-Control-Allow-Origin: *`: cualquier página web del móvil puede usarlo como proxy de lectura. Pendiente de validación (el endpoint ya valida http/https).
9. **`onRenderProcessGone`** sólo cubre la capa real; si muere el renderer de la WebView de BRASAS queda pantalla muerta. Pendiente.
10. **HomeScreen Flutter huérfano (~6.000 líneas):** la home real es la casa web .85 (`CasaVivaScreen`); el árbol nativo no se instancia. NO se elimina (decisión conservadora: documentado como deuda).
11. **Brújula de búsqueda rápida** (`navegante_compass.dart`) es estática y vive en el árbol huérfano; la superficie real de búsqueda es el omnibar de BRASAS. El giro ~90° pedido pertenece a la re-export de BRASAS (§BRASAS).
12. **Modo monje:** el timer es `Timer.periodic` sin persistencia — si el proceso muere, la sesión se pierde en silencio (sin castigo, sin premio). Documentado; el análisis del auditor que afirmaba «queda bloqueado» era incorrecto: `_monkModeActive` NO se persiste.
13. **`reportFire` falla en silencio** (`_online` no baja). Documentado.
14. **devForcePeaje/devResetPasses** sin gate DEV visible. Documentado.

## 4 · UMBRAL PREMIUM (50 vs 50.000) — RESUELTO DOCUMENTALMENTE

La constante activa es **50** (`entitlement_service.dart:86`: «v16: la meta REAL (§12) — era 50000», presente en v15.7 como 50000). Los 50.000 que aparecen en `settings_screen.dart:672,1589` (texto VISIBLE en consola DEV) y varios comentarios son restos NO barridos del cambio de meta; ninguna lógica los usa. Recomendación (no aplicada para no tocar copy del Director): interpolar `premiumActivationUsers` en esos textos. `premiumGateOpen=false` (PRÓXIMAMENTE) intacto; CTAs «COMPARTIR…» (ahora funcional, fix #2) y «CONTINUAR» verificados.

## 5 · SEGURIDAD / CREDENCIALES

- **league.json viaja VACÍO** (ver arriba). Restaurar para build privada: copia tus valores de tu ZIP v16.1.0-EDITABLE original y pega URL + anon key. **Rota la anon key** si ese ZIP salió alguna vez de tu entorno privado.
- `keys/fuego-release.keystore` viaja como en los materiales originales (es TU material de firma, necesario para la APK futura que autorices). NO lo compartas; nunca se modificó.
- AndroidManifest: `allowBackup=false` (v16.1, correcto), exported mínimos, sin cambios.

## 6 · HONESTIDAD TÉCNICA (qué está probado y qué no)

- **A. Encontrado en código:** todo lo de §2 y §3 (evidencia archivo:línea en el informe docx adjunto).
- **B. Corregido en código:** los 12 cambios de §2.
- **C. Analizado estáticamente:** los 12 cambios (balance de sintaxis + greps).
- **D. Probado por simulación:** algoritmo del código de rescate (Python, 300 códigos, ver §2).
- **I. Pendiente:** NO hay compilación Flutter, tests Dart, emulador ni dispositivo (sin SDK/entorno en esta fase, y APK PROHIBIDA). La carpeta `test/` restaurada (40 tests) debe correrse con `flutter test`.

## 7 · VALIDACIÓN ANDROID PENDIENTE (orden recomendado)

1. `flutter analyze` + `flutter test` (40 tests restaurados).
2. Build DEBUG local (cuando autorices compilar): arranque, bautismo completo, permisos→sello typewriter→casa.
3. Pase: concesión desde cajón y desde carta; matar el proceso durante el pase → reabrir por Recientes: la carta NO debe ofrecer pases gastados (fix #8) y no debe haber doppelpass.
4. Liga sin permisos: la vela debe bloquear drags/swipes (fix #3) y el botín no suma (fix #5).
5. CTA «COMPARTIR DOPAMINE DETOX PHONE» → Sharesheet (fix #2).
6. Código de rescate: exportar → apuntar en papel → importar en instalación limpia (fix #1).
7. NOVA: elegir foto → reiniciar el móvil → la foto sigue (fix #6).
8. Navegante: enlaces `intent://`/`file://` desde la web embebida ya no abren la capa (fix #9).
9. Geometría del Home (web .85): indicador del día fijo, 30+ ciclos de navegación.
10. Redmi del Director: blindaje del pase y expulsión al agotar (regresión v15.7).

## 8 · BRASAS — LA LLAMA CLÁSICA v16.2 NO ESTÁ EN NINGÚN MATERIAL

Los chunks compilados de las TRES fuentes NO contienen `nv-llama-grad`/`nv-llama-core` (solo `nv-llama-live`), ni `pt-[9.5vh]`, ni `TimerUI` como componente. El buscador del Home de BRASAS es ÚNICO (`nv-omni`); el «buscador duplicado» real era la pantalla nativa `_IntentionalSearchScreen` (home_screen.dart:1858-2027, árbol huérfano — no ejecutable). Para la llama clásica: re-exportar BRASAS desde SU fuente Next.js con esos cambios y regenerar assets/brasas; después actualizar el build id en pubspec (sección assets). Además falta botón RECARGAR en el menú (requiere la misma re-export).

## 9 · CONTINUIDAD

- Copia de trabajo con git: `/home/z/my-project/work/fuego-16.1.1` (rama main; commits: BASE → rescue_code → v16.1.1; `git log` = registro de cambios; `git diff 44bc880 HEAD` = diff completo).
- Materiales originales intactos: `/home/z/my-project/materials/{v15-7,v16-1,kit}` (NUNCA se modificaron).
- Script de verificación: `/home/z/my-project/scripts/verificar_rescate.py`.
- Informe formal: `download/INFORME-AUDITORIA-V16.1.1.docx` (+ PDF de control visual).
- Próxima acción sugerida: validación Android §7 y los planes exactos de §3 (1, 2, 7, 8, 9).
