# INFORME DE RENDIMIENTO, INVENTARIO Y ARQUITECTURA · v17.9.0

Mediciones reales (no estimadas): laboratorio Chromium headless 393×800
(DPR 2, isMobile, touch, es-ES) sirviendo la casa web real con la inyección
exacta del servidor (pulso + BOOT + telar + piedra + aliento). El banco y
los resultados en bruto viven con esta entrega (ver §5).

---

## 1 · ¿QUÉ ES REALMENTE TU APLICACIÓN? (inventario medido)

**Cifras calculadas contando archivos y líneas del propio proyecto**
(método: `find` + `wc` sobre el workspace; sin porcentajes inventados):

| Capa | Archivos | Líneas | Bytes de fuente |
|---|---|---|---|
| Flutter/Dart (`lib/`) | 154 | 92.405 | 3.645.053 |
| Kotlin nativo (`android/`) | 30 | 18.226* | 935.307 |
| Capa web servida (`assets/web85/`) | 101 | 27.429* | — |
| · Bundle Next.js compilado (`_next/`) | 12 | ~448** | 992.005 |
| · Leyes propias (`_r80.._r131` + telar + piedra) | 89 | ~13.880 | 613.485 |

*Líneas de Kotlin y JS minificado (el bundle tiene líneas kilométricas —
por eso también se dan bytes, que no engañan).
**El bundle es intocable (compilado); las leyes son fuente propia.

**Cómo se cuentan:** Dart y Kotlin son fuente editable línea a línea. La
capa web se divide en (a) el chunk compilado de Next.js (992 KB — no se
edita, es un producto de build) y (b) las 50+ revisiones «_rNNN» más el
telar (613 KB de JS propio, ES5, cargadas en cascada sobre el bundle).

### Mapa de pantallas y tecnología de cada una

| Pantalla | Tecnología | Archivo principal | Comunicación |
|---|---|---|---|
| **Home (la Casa)** | WebView (bundle React .85) + 51 leyes JS + overlays Flutter para vuelos | `assets/web85/index.html` + `lib/casa/casa_viva_screen.dart` | MethodChannel `FuegoFlutter` (JS→Dart) + `__FuegoEnginePush` (Dart→JS) sobre HttpServer 127.0.0.1 |
| Hoja de pases | WebView (vista «passes» del bundle) | ídem | ídem + r131 (vestidor pre-paint) |
| Modo Monje | WebView (vista «monk») | ídem | ídem + DND nativo (Kotlin) |
| Liga / Tribu / Espejo | WebView (vistas del bundle + canon) | `assets/web85/canon/…` | ídem + WebView dedicada para el canon |
| Cajón de apps | WebView (vista «drawer» del bundle) | ídem | ídem |
| **Navegante (BRASAS)** | Activity Kotlin + 2 WebViews (UI local servida + capa real para la web) | `NaveganteActivity.kt` (2.518 líneas) | `BrasasNative` (addJavascriptInterface) + dominios/Escudo en Kotlin |
| Búsqueda intencional | Flutter puro | `lib/screens/home_screen.dart` (muerto) / integrada en la casa | — |
| Onboarding / bautismo | Flutter puro | `lib/screens/onboarding/*` | Navigator de Flutter |
| Ajustes / Peaje / Permisos | Flutter puro | `lib/screens/*.dart` | MethodChannels varios |
| Carta flotante (RECIENTES) | Activity Kotlin + WebView flotante | `PaseFlotante.kt` | canal propio + casa servida |
| Muro / Escudo / Vigilante | Servicios Kotlin en segundo plano | `MuroService.kt`, `VigilanteService.kt` | SharedPreferences + canales |
| Ceremonias (vuelos +N, rodillo) | Overlays Flutter SOBRE el WebView | `lib/casa/brasa/cosecha/amanecer.dart` + `casa_tour.dart` | medición de zonas por JS (`getBoundingClientRect`) |

**Jetpack Compose: NO EXISTE en el proyecto** (0 importaciones). Android
Views tradicionales: solo piezas mínimas en el Navegante (barras de progreso)
y la carta flotante. Contenido web REMOTO: solo dentro del Navegante
(capa real); toda la UI de la casa se sirve desde 127.0.0.1 (assets locales).

### Respuesta directa a «¿es un WebView?»
**La Home visible (casa .85) es un WebView servido localmente** — pero NO una
página remota: el HTML/CSS/JS viaja dentro del APK y se sirve por un
HttpServer propio en localhost. Los vuelos del +X y el rodillo del contador
son **overlays Flutter** pintados encima midiendo el DOM. El Navegante es
Kotlin nativo que aloja dos WebViews. Los servicios (muro, escudo, vigilante,
alarmas, peaje) son **Kotlin nativo puro**. Onboarding, ajustes, ceremonias y
peaje de respiración son **Flutter puro**.

---

## 2 · DIAGNÓSTICO DE FLUIDEZ (lo medido vs lo inspeccionado)

**LO MEDIDO (laboratorio):**
- Home en reposo: **117 mutaciones DOM en 3 s** (flame SVG + 1 ajuste de
  estilo) — sin tormenta de observadores. Con r130/r131: idéntico.
- Apertura de la hoja de pases: **monta en 16 ms**, **0 tareas largas
  (>50 ms)** en su entrada. El «tarda» era percepción del flash, no cómputo.
- Convergencia del blanco de los vuelos: **140 ms** (antes: hasta 2,3 s).
- El baile del día (3 re-encogidos + salto de la llama) consumía además
  trabajo de re-layout en cada push del motor — hoy no ocurre.

**LO INSPECCIONADO (código, no medido en dispositivo):**
- El bundle React re-monta el nodo del día ~13 veces durante el arranque
  (hidratar/esqueleto/real) — hoy invisible (correcciones pre-paint) pero
  sigue costando CPU. Es interno del bundle compilado.
- Los 33 `Timer.periodic` de Dart viven en widgets/servicios con cancel
  en dispose (auditados); la casa usa un solo Timer de 1 s para el reloj
  (widget autónomo con RepaintBoundary — patrón correcto).
- El servidor de la casa (HttpServer) es singleton y sobrevive a la
  pantalla — correcto para la carta flotante.

**SOBRE DEBUG vs RELEASE:** todo lo anterior se mide en la web real, que se
ejecuta igual en debug y release. El coste de JIT/AOT de Flutter NO se ha
medido aquí: los 60/120 Hz reales del launcher se validan en el teléfono
(CHECKLIST §K). No se ha medido ningún FPS de dispositivo — no se puede
afirmar nada de frames de teléfono desde este banco.

---

## 3 · ARQUITECTURA: ¿QUÉ CONVIENE A LARGO PLAZO?

### Lo que dicen las MEDICIONES (no la moda)
1. La web de la casa es **rápida en montaje** (16 ms la hoja) y su carga
   inicial está protegida por el velo. El problema NO era la tecnología:
   era la inestabilidad del layout (ya curada) y el flash del demo.
2. Todo el dolor de esta operación nació de **una capa (el bundle) que
   nadie puede editar** + 51 leyes parcheadas encima para corregirlo.
   Ese es el riesgo estructural real: cualquier bug de la casa requiere
   cirugía (MO pre-paint, guardas plantadas) en vez de arreglar la línea.
3. El vuelo del +X necesita **puentes de coordenadas** entre el DOM y
   Flutter (medir zonas, reintentar hasta estabilizar). En una UI nativa
   esas coordenadas son directas.

### Alternativa A · Flutter + Kotlin nativo (la actual, refinada)
✓ Conserva TODO. ✗ Mantiene el bundle intocable + leyes apiladas.
**Coste de quedarse: 0.** Los bugs de hoy ya están curados.

### Alternativa B · Todo nativo Kotlin + Compose
✓ Una sola fuente de verdad; coordenadas directas; animaciones del
sistema; arranque en frío mejor.
✗ **Reescribir 92.000 líneas Dart + 27.000 de casa web**, con alto riesgo
de romper la economía (5.062 líneas de fire_service ya blindadas y
testeadas), la Liga, el Escudo, el Notario… Coste estimado: meses.
✗ Ninguna medición de ESTE proyecto justifica la migración completa:
la web no es el cuello de botella medido.

### Alternativa C · Híbrida por módulos (LA RECOMENDADA)
Migrar SOLO lo que las mediciones justifiquen, manteniendo la economía
en Dart (única fuente de verdad ya probada):
1. **La Home podría migrarse a Flutter puro** (un día, si el bundle
   vuelve a doler): el widget del reloj ya existe (`reloj_colgado.dart`,
   probado en v15.x) y los vuelos ya son Flutter. El día/fecha/llama
   nativos eliminan de raíz la clase de bug de esta operación.
2. **El Navegante ya es casi-nativo** (Kotlin + WebViews): su UI (BRASAS)
   podría pasar a Compose sin tocar la capa real de páginas web, que
   seguiría siendo WebView por necesidad.
3. **El resto (Monje, Liga, ceremonias, ajustes): FLUTTER está bien** —
   no hay mediciones que justifiquen cambiarlas.
4. **WebView queda solo donde es necesario**: las páginas web del
   Navegante. Jamás para UI propia si se sigue este camino.

**Decisión como responsable a largo plazo: C**, con la migración de la
Home como único gran hito futuro (cuando toque), SIN reescritura total.
Ninguna migración se recomienda HOY: la versión actual queda fluida y
estable con las curas de esta operación.

### ¿Qué se considera fluido (referencia)?
- 60 Hz: ningún frame >16 ms; 120 Hz: >8 ms. La casa web en el banco
  no genera tareas largas (>50 ms) — quedará validar los frames de
  teléfono con el modo desarrollador «Perfil de GPU» o Perfetto,
  que ya puede hacer el Director con el APK de release.

---

## 4 · MONJE Y NOTIFICACIONES (resumen ejecutivo)
(ver detalle en INFORME-VALIDACION §FASE 5)
- Lo que hace: DND del sistema (solo-prioridad) con permiso especial.
- Lo que consigue: callar sonidos/vibraciones/heads-up; respetar las
  excepciones del usuario. Lo que NO puede: retirar notificaciones del
  panel (Android las conserva, silenciosas) ni bloquear por app sin
  NotificationListenerService + permiso especial del usuario.
- Curado: el DND huérfano (proceso muerto en sesión) se restaura solo.

---

## 5 · EVIDENCIA EN BRUTO
- Banco del laboratorio: `work/opcalidad/lab/` (servidor fiel + sonda +
  analizador + pruebas de flash/zonas/hoja) — NO viaja en el APK.
- Mediciones en bruto (JSON): `medidas_v1772.json`, `medidas_v1780.json`,
  `medidas_final_r130_r131.json` y pruebas de flash/resize/convergencia.
- Fuentes oficiales contrastadas: MDN «MutationObserver» (callbacks en
  microtask antes del paint), developer.android.com «NotificationManager»
  (setInterruptionFilter / isNotificationPolicyAccessGranted),
  developer.android.com WebView (ciclo onPause/onResume/destroy — ya
  aplicado correctamente en NaveganteActivity).
