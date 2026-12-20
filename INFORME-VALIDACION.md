# INFORME DE VALIDACIÓN · v17.7.1 — qué se ejecutó DE VERDAD y qué no

## 0 · Contexto de esta entrega

La v17.7.0-RC NO COMPILABA: 7 errores de tipos/mundos (4 en
`lib/services/fire_service.dart:3070-3074`, 3 de `FeatureFlags`).
Causa raíz documentada: el RC se validó con `dart format --output=none`
(parseo sintáctico, SIN comprobación de tipos) porque el sandbox de
aquella sesión no tenía espacio para el SDK de Flutter completo.
Esta entrega corrige los 7 errores y ejecuta por PRIMERA VEZ la
validación completa con el SDK real.

## 1 · Lo ejecutado en este entorno (cifras exactas, reproducibles)

| Verificación | Herramienta | Resultado |
|---|---|---|
| **`flutter pub get`** | SDK real **Flutter 3.35.7 stable / Dart 3.9.2** (el que exige `pubspec.yaml`) | **OK · dependencias resueltas sin cambios** |
| **`flutter analyze`** | SDK real, proyecto íntegro | **0 ERRORES · 68 warnings · 67 infos** (todos preexistentes del RC; desglose en AUDITORIA-MEJORAS-v17.7.1.md §D) |
| **`flutter test` (54 suites, suite COMPLETA)** | SDK real | **862 tests · 850 PASAN · 12 fallan** (ver §2) |
| Tests de recompensas (`economia_v1770_test.dart`) | dentro de la suite completa | **10/10 PASAN** — importes verificados numéricamente idénticos a v17.6.3 (10-120 min, multiplicador 1.0 y 1.5, tope +60/día L18 intacto) |
| Tests de exclusión VPN (`exclusion_vpn_v1770_test.dart`) | dentro de la suite completa | **TODOS PASAN** — el flag sigue a `false`, sin VPN en el build |
| Pines de versión (26 archivos de test) | dentro de la suite completa | **TODOS PASAN** con `version: 17.7.1+1707001` |
| `dart format` | Dart 3.9.2 | ver §3 — decisión documentada, sin reformato masivo |
| Chequeo Kotlin (30 archivos, estructura) | verificador propio `tools/` | **0 problemas** (sin cambios Kotlin en esta entrega) |
| Verificación numérica de la economía | script Dart con las constantes reales de `FireEconomy` | **IDÉNTICA a v17.6.3** (tabla completa en §4) |

## 2 · Los 12 fallos de la suite: causa raíz de CADA UNO

Los 12 fallos son **preexistentes en el RC v17.7.0** (verificado: la
misma lista exacta de fallos se reproduce sobre el RC sin corregir).
Eran LATENTES porque el RC no pudo ejecutar esas suites (estaban en
`test/_no_ejecutables.json`). NINGUNO lo causa esta entrega. Análisis
completo con evidencia archivo:línea en AUDITORIA-MEJORAS-v17.7.1.md §C.

Resumen: 7 exigen el botón de simulación del monje que v17.6.0 RETIRÓ
deliberadamente («RETIRO SIM», r116.js:326); 5 exigen cadenas literales
que evolucionaron después (Kotlin `isNotEmpty`→`isNullOrEmpty`,
`private fun`, `dp(40)`→`dp(40f)`, `_velaEscudos` restaurable, versión
anclada a 17.0.0). **No se eliminó ningún test ni se añadió ningún
skip**; los tests se dejan TAL CUAL porque documentan decisiones
históricas — reconciliarlos es una decisión del Director (propuesta
concreta en la auditoría §C).

## 3 · `dart format` — decisión documentada (no un olvido)

`dart format` del SDK actual (Dart 3.7+, estilo «tall») reescribiría
**198 de 207** archivos: el código base está en el estilo de formateo
anterior. Hacerlo masivamente contradice el mandato («conserva todo el
trabajo de v17.7.0», «relación exacta de archivos modificados») y
enturbiaría la revisión. Lo verificado en su lugar:

- Los 4 archivos modificados siguen el estilo del archivo circundante;
  las líneas añadidas (imports, comentario de 2 líneas, `.round()`)
  se renderizan idéntico en ambos estilos de formateo.
- `dart format --output=none` parsea los 207 archivos sin errores
  (verificación sintáctica completa: la que sí aporta el comando sin
  reformato).
- Recomendación para el futuro: UNA pasada deliberada de reformato
  completo como cambio aislado (ver auditoría §A3), nunca mezclada con
  correcciones funcionales.

## 4 · Verificación numérica de la economía (FIX 1)

Con las constantes reales (`focusBaseRewardPer10Min = 2`,
`hardModeMultiplier = 1.5`, `monkDailyFireCap = 60`):

| Bloque | v17.6.3 (regla original) | v17.7.1 (este fix) | ¿Igual? |
|---|---|---|---|
| 10 min · mult 1.0 | 2 | 2 | SÍ |
| 20 min · mult 1.0 | 4 | 4 | SÍ |
| 30 min · mult 1.0 | 6 | 6 | SÍ |
| 45 min · mult 1.0 | 9 | 9 | SÍ |
| 60 min · mult 1.0 | 12 | 12 | SÍ |
| 90 min · mult 1.0 | 18 | 18 | SÍ |
| 120 min · mult 1.0 | 24 | 24 | SÍ |
| 60 min · modo difícil 1.5 | 18 | 18 | SÍ |
| 60 min con 40/60 ya pagados | (sin tope: 12) | 12 (hueco 20 ≥ 12) | tope L18 respetado |

Nota: `onFocusBlockCompleted` es hoy código muerto (nadie lo llama; la
sesión de monje vive en `onMonkSessionCompleted`) — se repara igualmente
porque el compilador no perdona lo muerto, y la auditoría L18 del RC
quería la ley del tope también aquí. El contrato del test
`economia_v1770_test.dart` (L17/L18) PASA.

## 5 · Lo NO ejecutado en este entorno (y por qué)

- **Compilación Android / `flutter build` / Gradle / APK / AAB**:
  PROHIBIDO por el mandato. El Director compila Debug en su ordenador
  (COMANDOS-BUILD.md). Tras estos fixes, `flutter analyze` da 0 errores
  con el mismo SDK que exige el proyecto — los errores reportados por
  el Director están cerrados en el código.
- **Tests en dispositivo físico / overlays / Doze**: requieren el
  teléfono — CHECKLIST-TELEFONO.md.
- La firma DEBUG y los 54/58 paquetes con versión más reciente NO son
  bloqueantes (confirmado por el Director; no se tocó ninguna
  dependencia: `pubspec.yaml`/`pubspec.lock` idénticos salvo `version:`).

## 6 · Archivos modificados respecto al RC v17.7.0-RC (lista exacta)

1. `lib/services/fire_service.dart` — FIX 1 (onFocusBlockCompleted:
   `.round()` restaurado antes del clamp L18).
2. `lib/services/feature_flags.dart` — FIX 2 (clase `FeatureFlags`
   con `static const enableVpnFeature = false` — definición única).
3. `lib/casa/casa_viva_screen.dart` — FIX 2 (import de feature_flags).
4. `lib/screens/settings_screen.dart` — FIX 2 (import de feature_flags).
5. `pubspec.yaml` — `version: 17.7.1+1707001`.
6. `test/*.dart` (26 archivos) — pines de versión
   `17.7.0+1707000` → `17.7.1+1707001` (convención del repo; sin
   tocar ninguna expectativa de comportamiento).
7. Documentación: `REGISTRO-CAMBIOS.txt`, `INFORME-VALIDACION.md`
   (este archivo), `AUDITORIA-MEJORAS-v17.7.1.md` (nuevo),
   `CHECKLIST-TELEFONO.md` y `COMANDOS-BUILD.md` (cabeceras de versión).

**Ningún otro archivo fue modificado.** El trabajo de v17.7.0
(blindaje, SORA, tregua del compartir, pases monotónicos, exclusión
VPN, economía) se conserva íntegro.
