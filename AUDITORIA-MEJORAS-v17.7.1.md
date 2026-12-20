# AUDITORÍA DE MEJORAS · v17.7.1

Auditoría posterior a la reparación de compilación, pedida por el
Director («y luego haz auditoría del proyecto en busca de mejoras»).
**Nada de lo aquí descrito se ha aplicado al código de esta entrega**
(salvo los 7 fixes de compilación ya descritos): cada punto es una
propuesta priorizada para decisión del Director. No se rehace la
auditoría integral de v17.7.0 (economía/pases/sincronización): esa
sigue vigente (INFORME-BLINDAJE-TOTAL.md).

Prioridades: P1 = conviene antes de publicar · P2 = próxima versión ·
P3 = higiene/planificado.

---

## §A · Proceso de validación

**A1 (P1) · La RC partió sin compilar.** Causa raíz: validación
sintáctica (`dart format --output=none`) sin tipos. El sandbox actual
SÍ puede ejecutar el SDK completo (hecho: analyze + 862 tests).
Recomendación: `flutter analyze` con **0 errores** como puerta OBLIGATORIA
de cualquier entrega futura — no negociable — y `flutter test` completo.

**A2 (P2) · Regresión de proceso: `_version_truth.dart` eliminado.**
La v17.6.3 reconcilió los tests de versión con la «VERDAD MONÓTONA»
(pubspec ≥ 17.0.0 y versionCode ≥ 1700000, por orden del Director:
«sin borrar tests ni rebajar expectativas») en un helper compartido
`test/_version_truth.dart`. El RC v17.7.0 LO ELIMINÓ y volvió a los
pines duros en 26 archivos — por eso este bump a 17.7.1 ha tenido que
actualizar 26 pines a mano (hecho, tests en verde). Recomendación:
restaurar el helper monotónico de v17.6.3 y eliminar los pines duros;
así ninguna subida futura de versión rompe 26 tests.

**A3 (P3) · Formato del código.** 198/207 archivos están en el estilo
de formateo anterior a Dart 3.7; el `dart format` actual los
reescribiría (estilo «tall»). Recomendación: UNA pasada deliberada,
como commit aislado y sin cambios funcionales, el día que se decida.

---

## §B · Bugs reales encontrados (no corregidos: fuera de mandato)

**B1 (P2) · `horneaUnder()` no devuelve lo que hornea.**
`lib/liga/llama_nativa.dart:474` — declarada `ui.Image?`: si `_under ==
null` hornea la imagen… y cae del final SIN `return` → devuelve `null`
en la primera llamada aunque acabe de hornearla. El `draw()` (línea 530)
comprueba `under != null` y pinta el fallback: **el primer frame de la
llama de la Liga no usa el fondo horneado** (y se re-hornea sin usar).
La función hermana `_hojaDeSparks()` (línea 497) SÍ retorna (`return
_hoja;` línea 523) — el patrón correcto ya existe en el archivo.
Arreglo propuesto: cerrar con `return _under;` (o `return _under =
rec.endRecording().toImageSync(...);` como hace la hermana).
Impacto: un frame de fallback + hornear-para-nada en cada arranque de
pantalla de Liga. Riesgo del fix: mínimo.

**B2 (P3) · La telemetría miente sobre la versión.**
`lib/services/crash_guard_service.dart:61` — `appVersion = '17.0.0'`
estático, mientras el pubspec dice 17.7.1. Los reportes de CrashGuard
llegan etiquetados con una versión que no existe. Arreglo propuesto:
leerla de una sola fuente (constante generada o `package_info_plus` si
se quiere añadir dependencia — mejor: una constante `const appVersion`
actualizada en el mismo commit del bump, anclada por test como los
pines de pubspec).

---

## §C · Deuda de tests: los 12 fallos preexistentes (sin tocar)

Verificados fallando YA en el RC (lista idéntica). Ninguno es una
regresión de comportamiento actual: son expectativas ANCLADAS a
decisiones que después cambiaron deliberadamente. Propuesta de
reconciliación por grupo (criterio del Director v17.6.3: contabilidad
exacta, sin borrar tests ni rebajar expectativas — actualizar la
expectativa a la verdad presente, con comentario de por qué):

| # | Tests | Esperan (era) | Realidad actual | Propuesta |
|---|---|---|---|---|
| 1-7 | `forense_v1460_test` (4) + `forense_v1461_test` (3) | botón «SIMULAR HORA DE SESIÓN COMPLETA», `SIM_DEV`, `cierreSim(60)`, `monkPagoSim` (v14.60/61) | v17.6.0 lo RETIRÓ deliberadamente («RETIRO SIM», r116.js:326); v17.7.0 conservó el retiro | reescribir los 7 como contratos del RETIRO (afirmar que NO existe ni el botón ni `cierreSim`), documentando la orden del retiro |
| 8 | `fase4_test §16` | pubspec `17.0.0+1700000` + `appVersion = '17.0.0'` | pubspec 17.7.1; crash_guard 17.0.0 (B2) | anclar a la fuente única de B2 o a la verdad monótona de A2 |
| 9 | `fase4_test §3` | `sp.getString("sangre_result", "").isNotEmpty()` | `!sp.getString(...).isNullOrEmpty()` (misma idempotencia, API moderna) | actualizar la cadena esperada |
| 10 | `fase4_2_test §3` | `fun escribirResultado(...)` pública + `isNotEmpty()` | ahora es `private fun` + `isNullOrEmpty()` (v17.6.2 endureció el scope) | actualizar ambas cadenas |
| 11 | `fase4_2_test §4-5` | `coerceAtLeast(dp(40f))` / `dp(20f)` | `coerceAtLeast(dp(40))` / `dp(20)` (literal Int) | actualizar el literal esperado |
| 12 | `fase4_1_test §7` | `bool _velaEscudos = true;` (fail-closed puro) | `= _ultimoVerificado ?? true` (restaura el último verificado, fallback fail-closed) | actualizar la expectativa al contrato real: `?? true` ES fail-closed ante ausencia de estado |

**No se ha modificado ninguno de estos 12 tests en esta entrega** (el
Director no lo pidió y su reconciliación cambia expectativas — es una
deción de producto, no de compilación).

---

## §D · Higiene del análisis (`flutter analyze`: 68 warnings + 67 infos)

Desglose exacto del estado (preexistente; recuento idéntico antes y
después de los fixes):

**Warnings (68):**
- 14 `unused_local_variable` + 12 `unused_import` + 9 `unused_field` +
  6 `unused_element` + 5 `unused_element_parameter` (46 en total) —
  limpieza mecánica de bajo riesgo, ideal para una pasada «higiene»
  aislada. OJO: algunos `unused_element` pueden ser APIs intencionalmente
  reservadas (p.ej. `monkPagoDe` se creó «por si alguien revive el camino
  muerto») — revisar caso a caso, no en masa a ciegas.
- 9 `unnecessary_non_null_assertion` — quitar `!` sobrantes.
- 3 `dead_code` + 2 `dead_null_aware_expression` +
  2 `invalid_null_aware_operator` (casa_server:207, app_state:150-151,
  tribu_view:259, peaje_screen:229) — analizan tipos que ya no pueden
  ser null; sin impacto runtime, limpieza cosmética.
- 2 `unnecessary_null_comparison`, 1 `unreachable_switch_default`
  (haptic_service:198), 1 `unnecessary_type_check`, 1 `unnecessary_cast`.
- 1 `body_might_complete_normally_nullable` → **es el bug B1** (no cosmético).

**Infos (67):**
- ~40 `withOpacity` deprecado → `.withValues(alpha:)` (migración
  mecánica; cambio visual nulo si se pasan los mismos valores).
- 8 `translate`/`scale` deprecados (visual_anchor.dart, matrices de
  vector_math) → `translateByVector3`/`scaleByVector3`.
- 1 `anonKey` deprecado (supabase_service.dart:324) → **ver §E1**: el
  único info con fecha de caducidad REAL.
- 2 `Color.blue/red` + 2 `window/physicalSize` (tests) → migración
  puntual.
- 8 `unnecessary_import` — cosmético.

## §E · Dependencias y plataforma

**E1 (P3) · `Supabase.initialize(anonKey:)` deprecado.**
`supabase_service.dart:324` — supabase_flutter marca `anonKey` como
deprecado a favor de `publishableKey` (se eliminará en una major
futura). Mientras el constraint actual no se mueva, funciona; el día
que se actualice supabase_flutter, migrar el parámetro en el mismo
commit (cambio de 1 línea + revisar changelog de roturas). **No se
actualiza nada ahora** (mandato del Director: los 54/58 paquetes
desactualizados no son el problema y no se tocan).

**E2 (P3) · Kotlin sin cambios en esta entrega** — el chequeo
estructural de 30 archivos sigue en 0 problemas; no hay nada nuevo que
auditar del lado nativo respecto a la auditoría v17.7.0.

---

## §F · Resumen ejecutivo

| Prioridad | Ítem | Esfuerzo |
|---|---|---|
| P1 | A1 analyze=0 como puerta obligatoria de entrega (ya cumplido aquí) | 0 (práctica) |
| P2 | B1 `return` en `horneaUnder()` | 1 línea |
| P2 | A2 restaurar `_version_truth.dart` (fin de los 26 pines) | ~1 hora |
| P2 | C reconciliar los 12 tests heredados (propuesta arriba) | ~2 horas |
| P3 | B2 appVersion de CrashGuard anclado a la verdad | 1 línea + pin |
| P3 | A3 reformato «tall» completo como commit aislado | 1 commit |
| P3 | D higiene de warnings (46 unused, 9 `!`, etc.) | 1-2 commits |
| P3 | E1 migrar `anonKey`→`publishableKey` junto a la próxima subida de supabase | 1 línea |

Estado entregado: `flutter analyze` **0 errores** · suite completa
**850/862** con los 12 fallos heredados explicados uno a uno ·
recompensas **verificadas numéricamente idénticas** · VPN **sigue
excluida** (`enableVpnFeature = false`).
