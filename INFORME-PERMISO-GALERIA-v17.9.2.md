# INFORME DE AUDITORÍA · v17.9.2 · EL PERMISO MUERTO Y EL PHOTO PICKER

Pregunta del Director:

> «¿Para qué función exacta de la app declaraste READ_MEDIA_IMAGES en
> AndroidManifest.xml? Según las políticas de Google Play, ese permiso
> causa rechazo si solo elegimos una imagen puntual (como un fondo de
> pantalla). Audítalo y cámbialo por el selector nativo de Android
> (Photo Picker / image_picker) que no requiere READ_MEDIA_IMAGES.»

---

## 1 · RESPUESTA DIRECTA: para qué se declaró

El permiso se declaró (versión muy antigua del proyecto, ANTES de toda
la línea v17.x — ya estaba en la v15.7.0) para la función **«Anclaje
Visual»**: elegir UNA imagen puntual de la galería para:

| Función | Dónde vive | Cómo elige la foto |
|---|---|---|
| Fondo de pantalla de la Home (Anclaje Visual) | `lib/widgets/visual_anchor.dart` | plugin `image_picker` |
| Foto de la casa (tour «LA FOTO AL TOQUE») | `lib/casa/casa_tour.dart` | plugin `image_picker` |
| Foto motivadora de la casa (SUBIR FOTO del WebView) | `lib/casa/casa_viva_screen.dart` → canal `fuego/galeria` | Kotlin: selector del sistema |
| Escudo de la tribu + fondo de tarjeta (La Liga) | `lib/services/liga_viva.dart` → canal `fuego/galeria` | Kotlin: selector del sistema |

Es EXACTAMENTE el caso que Google Play señala: elección puntual de una
imagen → hay que usar los selectores del sistema, que no piden permiso.

## 2 · EL HALLAZGO DE LA AUDITORÍA: el permiso estaba MUERTO

La auditoría recorrió TODOS los caminos por los que la app toca una
imagen. Veredicto: **el permiso era una declaración heredada sin ningún
uso real** — ningún código lo pide ni lo necesita:

1. **`image_picker` (Anclaje Visual + tour)**: el plugin abre el
   selector del sistema y devuelve una COPIA de la foto vía su
   FileProvider interno. Verificado en su propio archivo
   `android/src/main/AndroidManifest.xml` (image_picker_android
   **0.8.13+17**, descargado de pub.dev): declara **CERO
   `uses-permission`** — solo el `ImagePickerFileProvider`. Además
   incluye el disparador del Photo Picker retroportado de Google Play
   services (`photopicker_activity:0:required`).
2. **Canal `fuego/galeria` (los WebViews)**: usaba
   `ACTION_GET_CONTENT` (SAF) — el framework de acceso al almacenamiento
   que **NO requiere permiso**: el sistema concede acceso temporal SOLO
   a la imagen devuelta. Ya lo decía un comentario del propio código
   (v15.19.3+): «La foto de la casa vive como data:URI en localStorage
   y no necesita este grant».
3. **Barrido global**: `MediaStore`, `content://media`,
   `permission_handler` y `Permission.photos/storage/media` → **CERO
   apariciones** en todo `lib/` y `android/`. Nada consulta la galería
   por su cuenta.
4. **¿Lo inyecta algún plugin?** (riesgo de manifest merger): verificados
   los manifests reales de TODOS los plugins con código Android
   (shared_preferences_android 2.4.23, url_launcher_android 6.3.29,
   webview_flutter_android 4.12.0, image_picker_android 0.8.13+17,
   supabase, vector_graphics, y el `device_apps` vendido en el repo):
   **NINGUNO declara permisos de medios/almacenamiento**.

Conclusión: quitar el permiso del manifest lo elimina del APK
definitivamente — no hace falta `tools:node="remove"` porque ninguna
otra fuente lo aporta.

## 3 · LA CURA (lo que cambió)

### 3a · AndroidManifest.xml — los DOS permisos eliminados

- `READ_MEDIA_IMAGES` — eliminado.
- `READ_EXTERNAL_STORAGE` (maxSdkVersion=32, su gemelo legado) —
  eliminado también: en API ≤ 32 el SAF tampoco lo necesita.
- Quedan **17 permisos**, todos con uso real y justificación previa.

### 3b · MainActivity.kt — el canal de galería estrena selector nativo

`registrarCanalGaleria` («fuego/galeria») ahora usa el **Photo Picker
nativo de Android**:

- **API 33+**: `MediaStore.ACTION_PICK_IMAGES` con `type = "image/*"` —
  el selector de fotos del sistema (el que Google Play exige para
  elección puntual). CERO permisos.
- **API < 33**: el SAF de siempre (`ACTION_GET_CONTENT` +
  `CATEGORY_OPENABLE`), que tampoco pide permiso.
- **Colchón OEM**: si un fabricante rompiera el picker nativo
  (`ActivityNotFoundException`), se cae al SAF con el chooser clásico
  «ELIGE TU FUEGO» — mismo request code (4711), mismo
  `onActivityResult`: la foto nace por la MISMA puerta de siempre y
  nada cambia para Dart ni para los WebViews.

### 3c · Lo que NO cambió (a propósito)

- El lado Dart (`visual_anchor.dart`, `casa_tour.dart`,
  `casa_viva_screen.dart`, `liga_viva.dart`): cero cambios —
  `image_picker` ya era la vía correcta, y el canal `fuego/galeria`
  devuelve la misma URI `content://` de siempre.
- La foto del Anclaje Visual sigue copiándose al archivo permanente de
  la app (`fuego_foto_permanente.jpg`) — no depende de ningún permiso.
- `pubspec.yaml`: solo sube la versión (17.9.2+1709002). Ninguna
  dependencia nueva ni actualizada (regla del Director).
- Data Safety: `assets-tienda/DATA-SAFETY-INVENTARIO.txt` actualizado —
  al quitar los permisos, la app tiene un permiso menos que declarar en
  Play Console.

## 4 · VERIFICACIÓN (compilador real, no a ojo)

| Prueba | Resultado |
|---|---|
| Compilación de los 30 `.kt` del módulo (kotlinc **2.2.20** = el del proyecto, `android.jar` **API 36** = el de `compileSdk`, embedding de Flutter **3.35.7**, androidx core/lifecycle/savedstate) | **EXIT=0, CERO errores** (2 warnings de deprecación preexistentes, ajenos al cambio) |
| Control de fidelidad del rig (archivo con el MISMO patrón de error que el bug v17.9.0: Unit usado como condición) | **Lo caza y reproduce el mensaje exacto** → el EXIT=0 de arriba es de verdad |
| `AndroidManifest.xml` parseado | Bien formado; `READ_MEDIA_IMAGES` y `READ_EXTERNAL_STORAGE` **AUSENTES** |
| Manifests de TODOS los plugins Android (descargados de pub.dev, no de memoria) | **CERO** permisos de medios → el APK final queda limpio por el merger |
| Uso de `MediaStore` / `permission_handler` en `lib/` y `android/` | **CERO** apariciones |

La compilación de Android completa la hace el Director en su PC
(`flutter build apk --debug`), como siempre.

## 5 · QUÉ LLEVA ESTA v17.9.2 (por si perdiste la v17.9.1)

Todo lo de v17.9.1, que a su vez conservaba todo lo de v17.9.0:

- **v17.9.1**: el error de compilación Kotlin 1526:37 curado
  (`setInterruptionFilter` es void y se usaba como condición) + 2
  respuestas `null` silenciosas hacia Dart corregidas.
- **v17.9.2 (esta)**: auditoría + eliminación de
  `READ_MEDIA_IMAGES`/`READ_EXTERNAL_STORAGE` + Photo Picker nativo en
  el canal de galería.

Día fijo (r130), fuego anclado, animación de rodillo + «+X», hoja de
pases sin flash «TikTok» (r131) y la auditoría del Monje: todo
intacto — esta cura es quirúrgica, no toca la Home.

## 6 · CHECKLIST EN TELÉFONO (3 minutos)

1. **Anclaje Visual** (fondo de la Home): elegir foto → debe salir el
   selector del sistema; la foto se ve, se encuadra y sobrevive a un
   reinicio (copia permanente).
2. **SUBIR FOTO** en la casa (WebView) y **escudo/fondo de tarjeta** en
   La Liga: en Android 13+ debe salir el **Photo Picker** (la rejilla
   de fotos nueva, sin pedir permiso); en Android < 13 el selector de
   documentos de siempre.
3. **Ajustes → Apps → DOPAMINE DETOX PHONE → Permisos**: ya NO debe
   aparecer «Fotos y vídeos» como permiso solicitable.
4. (Opcional, en PC) Ver el APK final:
   `apkanalyzer manifest print app-debug.apk | findstr READ_MEDIA` →
   sin salida.
