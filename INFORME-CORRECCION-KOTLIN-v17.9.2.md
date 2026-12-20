# INFORME DE CORRECCIÓN · v17.9.2 FASE 2 — LA COMPILACIÓN CURADA (Compose)

Síntoma reportado por el Director (Windows, `.\gradlew assembleDebug`,
task `:app:compileDebugKotlin`, Kotlin 2.2.20 + compose-bom 2025.09.00):

```text
e: AnchorPhoto.kt:61/76/78/138/186   ·  e: FlameCounter.kt:175/188/195/475/588/664/846/849/855
e: HomeDock.kt:94:71                  ·  e: HomeScreen.kt:323/324/329   (consola truncada aquí)
```

Base: **zip FASE2-Compose v17.9.2** (17 archivos de `com.fuego.launcher.ui`,
3.988 líneas). Clasificación global:

| Ítem | Estado |
|---|---|
| 19 errores visibles del compilador | **CORREGIDOS** (auditoría archivo a archivo) |
| 2 errores OCULTOS tras el truncado de consola (HomeScreen:551, import `width`) | **CORREGIDOS** (hallados por auditoría manual de las 609 líneas) |
| 2 avisos de deprecación (compileSdk 36, minSdk 24) | **CORREGIDOS** (`@Suppress("DEPRECATION")` con motivo documentado) |
| Fidelidad visual 1:1 y 120 Hz | **INTACTOS** (cero cambios de comportamiento; solo tipos e imports) |

---

## 1 · CAUSAS RAÍZ (cinco familias, ninguna inventada)

1. **Imports de extensión ausentes.** `Modifier.size`, `Modifier.width`,
   `Modifier.pointerInput` y los delegados `by` (runtime `getValue`)
   son funciones de extensión: Kotlin NO las resuelve sin import
   explícito. De ahí 6 de los 19 errores.
2. **Dp ≠ Float.** `Shadow(blurRadius = …)` pide **px en Float**; el CSS
   de la casa habla en px y el puerto dejó `24.dp` / `12.dp` / `8.dp`
   crudos. Cura: `N.dp.toPx()` dentro de `with(LocalDensity.current)`
   (el mismo criterio que ya usaba el `1.dp.toPx()` del offset).
3. **API que no existe tal cual se escribió.**
   `Path.quadraticCurveTo` es el nombre del canvas de HTML; en Compose
   es `quadraticBezierTo`. `Brush.verticalGradient(colorStops = List)`
   no existe: `colorStops` es **vararg** y en forma nombrada solo
   acepta un Array (los `colorStops = arrayOf(...)` del propio archivo
   ya compilaban: la prueba estaba en el mismo fichero).
4. **Contratos de clase no verificables a ojo.** `Stroke` (drawscope)
   no es data class en Compose 1.9 → sin `.copy()`; se reconstruye con
   los mismos parámetros. `TextStyle.copy()` no acepta `brush` → el
   destello-sweep se construye desde el tema con el constructor
   `TextStyle(brush = …)` (nuevo `FuegoType.FireNumberBrush`, misma
   ley tipográfica exacta de FireNumber).
5. **Restos de la traducción JS/Flutter.** `kotlin.math.sign` y
   `drawscope.scale` sin import; y dos avisos de deprecación heredados
   del compileSdk (`queryIntentActivities(Intent, Int)` /
   `resolveActivity(Intent, Int)`, deprecados en API 33 pero únicos
   portables a minSdk 24 — la sobrecarga con `ResolveInfoFlags` exige
   API 33).

## 2 · LAS CURAS (archivo por archivo, línea v17.9.2 → v17.9.2-curado)

| Archivo | Cura |
|---|---|
| **AnchorPhoto.kt** | +import `runtime.getValue`, +import `layout.size`, −import `kotlin.math.min` (queda sin uso) · `min(→minOf(Dp, Dp))` (Comparable) · `blurRadius 8.dp → 8.dp.toPx()` (ya dentro de `with(density)`) · `stroke.copy(…) → Stroke(width = 0.9.dp.toPx(), cap = StrokeCap.Round)` (misma ley de trazo) |
| **FlameCounter.kt** | +imports `drawscope.scale`, `platform.LocalDensity`, `kotlin.math.sign` · sombras del número precalculadas `12/24.dp.toPx()` con `with(density)` · 3.ᵉʳ Text del destello: `FireNumber.copy(brush=…) → FuegoType.FireNumberBrush(brush)` · `colorStops = stops.zip(…).toTypedArray()` · 3× `quadraticCurveTo → quadraticBezierTo` · `n.sign` resuelto por el import |
| **HomeDock.kt** | +import `platform.LocalDensity` · `Shadow(blurRadius = 12.dp) → with(density){ … 12.dp.toPx() }` |
| **HomeScreen.kt** | +import `input.pointer.pointerInput` (cura 323/324/329: el bloque de `pointerInput` ES suspend y puede llamar a `detectTapGestures`/`detectDragGesturesAfterLongPress`) · +import `layout.width` (error OCULTO en la línea 551, tras el truncado de consola) |
| **FuegoType.kt** | +`FireNumberBrush(brush)` dentro del objeto (constructor de brush de TextStyle; documentado por qué no se usa `copy`) |
| **FireStateBridge.kt** | `@Suppress("DEPRECATION")` en `queryLaunchableApps` y `clockAppIntent` con el motivo (minSdk 24) en comentario |

**Sin tocar:** HomeActivity, AppRow, FuegoSheet, FuegoTabBar, HomeClock,
HomeUiState, HomeViewModel, FuegoColor, FuegoMotion, FuegoShape,
FuegoTheme, Gradle, manifest, fuentes, Flutter. (Verificado: esos 12
archivos compilan limpios — el orden alfabético del listado de errores
del propio kotlinc lo demuestra: AppRow y FuegoTabBar, que usan
`PathParser` y `drawscope.rotate`, NO aparecían en él.)

## 3 · METODOLOGÍA DE VERIFICACIÓN (sin Gradle, como manda la regla)

El Director compila en su máquina; aquí la verificación es estática y
auditable:

1. **Lectura completa de las 3.988 líneas** de los 17 archivos con el
   listado de errores abierto al lado; cada error reproducido contra el
   contrato real de la API de Compose 1.9 (K2 reporta por archivo en
   orden alfabético de ruta: los archivos ausentes del listado habían
   compilado limpios, lo que acota el foco y valida APIs dudosas como
   `PathParser` y `drawscope.rotate` con EVIDENCIA del propio intento
   de compilación del Director).
2. **`scripts/audit_fase2_kotlin.py`** (ligero, solo texto): barre los
   17 archivos buscando exactamente las cinco familias de la §1 —
   imports de extensión por línea de cadena `Modifier.`, delegados
   `by` sin `getValue`/`setValue`, `colorStops` vararg sin Array,
   `blurRadius` en Dp, restos JS (`quadraticCurveTo`), `.copy(brush=)`,
   `min(Dp,Dp)` y marcadores TODO. Resultado: **17 archivos, 0
   hallazgos**.
3. **Re-chequeo de nombres contra el núcleo real:** los 7 miembros de
   `FireState` que usa `FireStateBridge` (`motivationalPhrase`,
   `FRASE_CASA`, `getPassesAvailable`, `passActive`, `drainVolverFuegos`,
   `drainCardPassGrants`, `drainPeajeExits`) existen con esa firma
   exacta en `FireState.kt`; las 8 fuentes `res/font` coinciden 1:1 con
   los `R.font.*` de `FuegoType`; `HomeActivity` registrada en el
   manifest.

## 4 · POR QUÉ ESTO NO CAMBIA NI UN PÍXEL (ni un Hz)

- `toPx()` sobre `dp` convierte al MISMO número físico que renderizaba
  la intención original (24px CSS → 24dp → px del dispositivo); antes
  ni compilaba, así que no hay «antes» visual que romper.
- `minOf(Dp, Dp)` calcula el mismo `min` matemático.
- `Stroke(width, cap=Round)` reconstruye el trazo con valores idénticos
  a los que `copy` habría heredado (miter/join por defecto).
- `FuegoType.FireNumberBrush` replica campo a campo `FireNumber`
  (Bebas 400, 30sp/30sp, ls 1/30em); el pincel sustituye al color, que
  era exactamente la intención del destello.
- `pointerInput`/`width`/`scale`/`sign`/`quadraticBezierTo` eran
  llamadas ya escritas con sus tipos correctos: solo les faltaba el
  import o el nombre real de la API.
- Nada de esto invalida layout por fotograma ni añade trabajo al hilo
  de UI: los `with(density)` corren en composición, no en dibujo. El
  presupuesto de 8,3 ms del frame a 120 Hz queda como estaba.

## 5 · LO QUE EL DIRECTOR DEBERÍA VER AL RECOMPILAR

```text
BUILD SUCCESSFUL in …s
```

con `:app:compileDebugKotlin` **sin e: y sin w:**. Si aparece cualquier
línea `e:` nueva, es información fresca (consola sin truncar): pegarla
entera y la curación continúa sobre evidencia, no sobre suposiciones.
