# INFORME DE CORRECCIÓN · v17.9.1 — LA COMPILACIÓN CURADA (Kotlin)

Síntoma reportado por el Director (Windows, `flutter build apk --debug`):

```
e: MainActivity.kt:1526:37 Condition type mismatch:
   inferred type is 'Unit' but 'Boolean' was expected.
Execution failed for task ':app:compileDebugKotlin'.
```

Base: **v17.9.0** (todo su trabajo se conserva). Clasificación global:

| Ítem | Estado |
|---|---|
| Error de compilación MainActivity.kt:1526 | **CORREGIDO Y VERIFICADO** (compilador real, no a ojo) |
| 2 respuestas `null` silenciosas hacia Dart (mismo origen) | **CORREGIDO Y VERIFICADO** (estático) |
| Monje/DND en teléfono | **CORREGIDO PENDIENTE DE TELÉFONO** (checklist §L) |

---

## 1 · CAUSA RAÍZ (con fuente oficial, no a ciegas)

`android.app.NotificationManager.setInterruptionFilter()` es **VOID**
en Android. Fuente: AOSP `platform_frameworks_base`,
`core/java/android/app/NotificationManager.java` (API 36, la que
compila este proyecto — `compileSdk 36` en `android/app/build.gradle`):

```java
public final void setInterruptionFilter(@InterruptionFilter int interruptionFilter) {
    setInterruptionFilter(interruptionFilter, /* fromUser= */ false);
}
```

En Kotlin, un método Java `void` se ve como **`Unit`**. El código del
Monje (Fase 5 de la Operación Calidad Máxima, nuevo en v17.9.0) trató
ese «retorno» como si fuera `Boolean` — error mío al escribirlo, sin
excusa: la firma pública siempre fue `void`.

**Por qué solo 1 error de compilación y no 3:** el método se usaba mal
en TRES sitios. Solo el de la línea 1526 usaba el valor como condición
(`||`) → error de compilación. Los otros dos lo pasaban a
`result.success(...)`, que acepta cualquier tipo → **compilaban**, y
habrían enviado `null` a Dart en tiempo de ejecución (bug silencioso:
el canal responde «éxito desconocido» en vez de `true`).

## 2 · LOS TRES PUNTOS CURADOS (causa, no parche)

| Línea v17.9.0 | Qué hacía | Cura v17.9.1 |
|---|---|---|
| 1526 (`dndRestaurarSiHuerfano`) | `nm.setInterruptionFilter(salvado) \|\| …` (Unit en condición) | Se APLICA y se CONFIRMA leyendo el filtro real: `nm.setInterruptionFilter(salvado); result.success(nm.currentInterruptionFilter == salvado)` |
| 1599 (`dnd` salida con filtro propio) | `result.success(nm.setInterruptionFilter(saved))` → null a Dart | `nm.setInterruptionFilter(saved); result.success(true)` — si revienta, el catch responde false |
| 1610 (`dnd` salida normal) | `result.success(nm.setInterruptionFilter(filter))` → null a Dart | `nm.setInterruptionFilter(filter); result.success(true)` |

**El contrato con Dart NO cambia:** el lado Dart (`casa_bridge.dart:1126`
y `main.dart:174`) ignora el valor de retorno de ambos comandos
(`Future<void>`), así que la cura es invisible para la capa Flutter.

## 3 · VERIFICACIÓN CON COMPILADOR REAL (no gradle, no APK)

Respetando la regla del Director (él compila; aquí solo verificación
estática), monté la misma verificación que hace `flutter analyze` pero
para Kotlin:

| Pieza | Versión | Coincide con el proyecto |
|---|---|---|
| kotlinc | **2.2.20** | ✓ `android/settings.gradle:33` |
| android.jar | **API 36** | ✓ `compileSdk 36` |
| androidx.core | 1.15.0 | (solo para resolver la vista) |
| androidx.lifecycle | 2.8.7 | (supertipos de FlutterActivity) |
| Flutter embedding | engine `0353165…` de **Flutter 3.35.7** | ✓ el SDK del Director |

- **Experimento de control (prueba de que la verificación es fiel):**
  compilé el `MainActivity.kt` del ZIP v17.9.0 TAL CUAL lo descargó el
  Director → reproduce **exactamente 1 error, en 1526:37, con el mismo
  mensaje** que su PC. 1:1 con su log.
- **Workspace curado** (los 32 ficheros `.kt` del módulo): **EXIT=0,
  CERO errores.**
- La cura elimina el error Y los dos bugs silenciosos; no hay terceros
  usos de `setInterruptionFilter` en todo el proyecto.

## 4 · PREVENCIÓN (que esto no vuelva a pasar por mi mano)

Nuevo banco: `scripts/kotlin_barrido_void.py` — barrido de toda la
clase del error (llamadas sospechosas de devolver VOID usadas como
valor: en condiciones `||`/`&&`, en `result.success(...)` o en
asignaciones) sobre TODOS los `.kt` del módulo:

- 22 candidatos detectados → **3 reales** (los tres curados arriba).
- 19 falsos positivos verificados a mano: todos devuelven `Boolean`,
  `Int`, `Map` o colecciones (firmas comprobadas en el propio código
  y en la API de Android).

## 5 · VERIFICACIÓN EN TELÉFONO (checklist §L de CHECKLIST-TELEFONO)

1. `flutter build apk --debug` compila limpio.
2. Monje entra/sale: el DND se aplica y restaura tu filtro — ahora el
   `true` del canal es de verdad.
3. Matar la app en plena sesión del monje y reabrir: el DND huérfano
   se restaura (misma cura que el punto 2).

## 6 · QUÉ NO CAMBIÓ

Todo lo demás de v17.9.0 queda intacto: día fijo (r130), fuego
anclado, animación de rodillo + «+X» recuperada, hoja de pases sin
flash «TikTok» (r131), auditoría del Monje, y el plan de migración de
la Home a Flutter puro (documento aparte: `PLAN-MIGRACION-HOME.md`).
