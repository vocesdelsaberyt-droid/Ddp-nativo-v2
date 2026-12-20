# INFORME DE BLINDAJE RUNTIME · v17.9.2 FASE 2 — EL ARRANQUE BLINDADO

> Entregable: `DOPAMINE-DETOX-PHONE-v17.9.2-FASE2-Compose-BLINDADO.zip`
> Base: CURADO (que compilaba) + los dos síntomas reportados por el Director.
> Objetivo de esta ronda: **0 errores de compilación · 0 avisos · 0 crashes
> en runtime**, con la fidelidad visual 1:1 y los 120 Hz intactos.

---

## 1 · LOS DOS SÍNTOMAS

### 1.1 · Compilación (resuelto y ahora integrado en el zip)

```text
e: FuegoType.kt:98 — overflow = TextOverflow.Ellipsis dentro de TextStyle(...)
```

`TextStyle` no tiene parámetro `overflow` en Compose: la elipsis es ley del
componible `Text`, no del estilo. El Director lo eliminó a mano y obtuvo
`BUILD SUCCESSFUL`. **Este zip integra esa corrección de origen** — nada que
tocar a mano: además se retira el import `TextOverflow` que quedaba
sobrante (objetivo: 0 avisos) y la elipsis 1:1 del CSS `.fav-row .label`
(`text-overflow: ellipsis`) se reubica donde manda Compose:

```kotlin
// AppRow.kt — la etiqueta de la fila
Text(
    text = app.label,
    style = ...FuegoType.AppLabel,
    maxLines = 1,
    overflow = TextOverflow.Ellipsis,   // ← la elipsis vive aquí
    ...
)
```

La ley visual no se eliminó: se mudó a su sitio correcto. Sin ella, una
etiqueta larga se recorta en seco en lugar de mostrar «…» (rotura 1:1).

### 1.2 · Crash en dispositivo real Android 16 (el arreglo de esta ronda)

```text
java.lang.RuntimeException: Cannot create an instance of class com.fuego.launcher.ui.state.HomeViewModel
Caused by: java.lang.ClassCastException: java.lang.Long cannot be cast to java.lang.Integer
    at android.app.SharedPreferencesImpl.getInt(SharedPreferencesImpl.java:350)
    at com.fuego.launcher.ui.state.FireStateBridge.fireCounter(FireStateBridge.kt:65)
    at com.fuego.launcher.ui.state.HomeViewModel.refreshFire(HomeViewModel.kt:78)
    at com.fuego.launcher.ui.state.HomeViewModel.<init>(HomeViewModel.kt:41)
```

---

## 2 · CAUSA RAÍZ (forense, verificada contra el código de la casa)

`FireStateBridge` lee la boveda Dart EN DIRECTO (el fichero
`FlutterSharedPreferences` que escribe el plugin de Flutter, con prefijo
`flutter.`). El escritor real es `lib/services/fire_vault.dart`:

```dart
await prefs.setInt(kFireKey, s.intensity);      // 'fuego_intensidad'
await prefs.setInt(kStreakKey, s.streakDays);   // 'fuego_racha_dias'
```

**El plugin `shared_preferences` de Android persiste los enteros de Dart
como `Long` de 64 bits.** No es un capricho: la propia boveda guarda marcas
de tiempo `millisecondsSinceEpoch` (~1,7·10¹², fuera del rango de un `Int`
de 32 bits) con el mismo `setInt` — el plugin necesita 64 bits para que la
casa funcione. Consecuencia: en el XML de la boveda, `flutter.fuego_intensidad`
vive como `Long`, y la lectura **nativa** `prefs.getInt(...)` lanza
`ClassCastException` — exactamente el stack del crash — y mata la actividad
en el mismo constructor del ViewModel.

La bomba no estaba solo en la intensidad:

| Clave | Escritor Dart | Riesgo nativo previo | Estado |
|---|---|---|---|
| `flutter.fuego_intensidad` | `setInt` → **Long** | `getInt` crash (el reportado) | BLINDADO |
| `flutter.fuego_racha_dias` | `setInt` → **Long** | `getInt` crash latente (mismo escritor) | BLINDADO |
| `flutter.fuego_phrase` | `setString` | `getString` si un formato legado guardara otro tipo | BLINDADO |
| `flutter.fuego_favoritas` | `setStringList` (JSON) | `getString` crash si un formato viejo guardó `Set` | BLINDADO |
| `fuego_home_pilot/order` | Nuestro `putString` | Ninguno (fichero propio, tipos propios) | Ya OK |

---

## 3 · LA CURA (ley de la casa respetada: el piloto SOLO LEE)

`SharedPreferencesImpl` solo lanza cuando el tipo pedido no coincide con el
guardado. La cura lee la boveda **por el mapa completo** y coerciona el tipo
REAL — sin excepciones en la vía caliente (el mapa ya vive en memoria tras
la primera carga; el tick de 1 s no paga disco ni exceptions):

```kotlin
private fun SharedPreferences.intOr(key: String, def: Int): Int {
    val raw = runCatching { all?.get(key) }.getOrNull() ?: return def
    val value = when (raw) {
        is Int -> raw
        is Number -> raw.toInt()          // Long del plugin, Float, Double
        is String -> raw.toIntOrNull()    // números como texto
        else -> null
    } ?: return def
    if (raw !is Int) logForeignTypeOnce(key, raw.javaClass.simpleName)
    return value
}
```

`stringOr` / `stringSetOr` envuelven `getString` / `getStringSet` en
`runCatching`: si la clave guarda otro tipo, devuelven `null` en lugar de
tumbar el proceso. Un único `Log.i` por proceso deja la anomalía visible
para QA sin ensuciar el logcat en cada tick.

**Por qué no se «cura» el tipo escribiendo un Int**: la regla de la casa
(Tabla 12 #8, §4.4) es que el paquete `ui` jamás escribe la verdad del núcleo.
Reescribir la boveda desde el piloto rompería el criterio de regresión cero
de la app Flutter (§5.2) y crearía dos escritores del mismo dato. El motor
Flutter sigue siendo el único dueño de la boveda; el piloto lee y coerciona.

---

## 4 · ENDURECIDO ADICIONAL (misma ronda, cero cambios visuales)

1. **`FlameCounter.kt` — 0 avisos.** Los 3 `path.quadraticBezierTo(...)`
   pasan a `path.quadraticTo(...)`: el nombre canónico en Compose 1.9 (el
   viejo está deprecado y habría generado avisos). Argumentos idénticos,
   curva idéntica: la llama no cambia ni un píxel.
2. **`HomeScreen.kt` — el arrastre multi-intercambio.** `pointerInput` solo
   se reinicia cuando cambia su clave (`packageName`); el gesto en vuelo
   seguía viendo el índice con el que nació, de modo que tras el primer
   intercambio el drag dejaba de reordenar. `rememberUpdatedState(index)`
   entrega el índice vivo a la corrutina que sigue corriendo (patrón
   canónico de la documentación de Compose). El micro-interacción de
   arrastre + capa flotante + hápticos queda completa.
3. **Inventario 1:1 re-verificado.** Paleta (Tabla 6), tipografía
   (res/font, Tablas 7-8), movimiento (Tabla 10), radios (Tabla 9), lienzo
   393×851, scrim del tabbar en lugar del blur de 22px, latido 48 fps con
   paso fijo 1/60 y pausa ON_STOP: todo intacto — esta ronda no toca
   ninguna ley visual ni de rendimiento.

---

## 5 · VERIFICACIÓN (sin Gradle en el contenedor, como siempre)

| Verificación | Resultado |
|---|---|
| `scripts/verify_fase2_blindado.py` — 86 invariantes (fix de FuegoType integrado, cero `getInt` crudos, lectores tolerantes en TODA la boveda, elipsis reubicada, 3× `quadraticTo`, índice vivo del drag, balance léxico de los 17 archivos) | **0 fallos · 0 avisos** |
| Simulación de `intOr` contra la boveda real (Long 45, boveda vacía, String «77», Boolean extrano, rango 0-100 de la ley zip) | **5/5 correctos** |
| `scripts/audit_fase2_kotlin.py` (las 5 familias de error de la ronda CURADO) re-ejecutado | **17 archivos · 0 hallazgos** |
| Diff del zip: solo los 5 archivos tocados + 2 documentos | **confirmado al empaquetar** |

**Prueba de humo en el móvil del Director** (lo único que queda por ver):
`.\gradlew.bat assembleDebug` → `BUILD SUCCESSFUL` sin avisos, instalar,
abrir «Fuego · Piloto»: la casa debe nacer con el fuego de verdad de la
boveda (no el default 45) y la racha real. Si el fuego aparece en 45 con la
boveda recién migrada, es simplemente que `fuego_intensidad` aún no existe:
el default de la casa (ley v5.9.0 de LA BÓVEDA).

---

## 6 · QUÉ NO SE TOCÓ (límites de la ronda)

- `FireState.kt`, MainActivity, servicios, muro y manifest: **intactos**
  (el piloto sigue siendo una actividad de prueba MAIN+LAUNCHER, sin HOME).
- La boveda Dart: **jamás se escribe** desde el piloto (regla de la casa).
- `keys/`, `proguard-rules.pro`, `applicationId`, dependencias Flutter:
  **intactos**.
- Las tres colas de contabilidad diferida (`drainVolverFuegos` y compañía):
  siguen SEMBRADAS para la Fase 3, como manda §4.4.
