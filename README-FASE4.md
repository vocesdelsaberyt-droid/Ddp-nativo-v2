# FUEGO · FASE 4 — PARIDAD VISUAL 1:1 + INTEGRACIÓN TOTAL (v17.9.4)

> Continuación de `README-FASE3.md`. El veredicto de esta fase nace de las
> **dos capturas reales del Redmi físico** del Director (360×800, navbar de
> 3 botones, 21:17 del 16/12) y de su orden: *producto final completo,
> bucle de automejora de 3 rondas y tests REALES de Compose — prohibido
> simular con Python*.

---

## 1 · LOS 10 DEFECTOS REALES Y SUS CURAS (medidos píxel a píxel)

| # | Defecto medido en las capturas | Causa raíz (código) | Cura (FASE 4) |
|---|---|---|---|
| 1 | Riel A-Z flotando en el **centro** (letras a x=536/1080 = 49,6%) | `DrawerRail` era un Column a sangre (`matchParentSize`) con `CenterHorizontally` → las 27 letras caían en el centro X | Ley CSS VERBATIM `.dr-rail{right:3px}`: `align(Alignment.CenterEnd)` + `end 3·s`, área táctil 26·s, letra activa `.on` (ember + glow + fondo #FFB53D29), letras a 8,5px durante el drag y **la burbuja** `dr-bubble` 118×118 (#0B0B0DF2, borde #FFB53D85) con letra + nº de apps |
| 2 | Cajón con **2 apps** bajo la letra «A» (contador 2; YouTube+YT Music) | `buildSections` ordenaba un TreeMap con `compareBy{'#'→1, resto→0}`: TODAS las letras pesaban igual → cada sección PISABA a la anterior y solo la última sobrevivía (la «A» mostraba las apps de la Z) | Orden natural `thenBy{it}` con `#` al final: las 27 letras respiran. La altura de fila YA era correcta (pitch medido 48,7dp = 53·s) — el «hueco gigante» era la lista muerta |
| 3 | Iconos r80 rotos: YouTube **□**, YT Music **◦** | `FuegoGlyph.glyph()` compartía UN `PathParser` entre los paths de cada mundo y leía `toNodes()` tras cada parse: el estado sangraba y solo la ÚLTIMA geometría sobrevivía en todos los `addPath` | **Un parser NUEVO por path** — YouTube respira rect+triángulo, YT Music haz+2 círculos. Banco de regresión: `FuegoGlyphLawTest` |
| 4 | Cabecera descuadrada (back a y=80dp cuando la ley es 31dp) | El aire superior contaba la barra de estado DOS veces (`fPadTop + statusTopDp + 8·s`) + la ventana no era edge-to-edge (doble inset del decor) | `insets.top + 8·s` (calc(sat+8px) del CSS) con la ventana edge-to-edge de verdad |
| 5 | Falta el catálogo real, sellos y hoja | El catálogo YA consultaba PackageManager (real); lo que moría era la vista (defecto 2). Sellos PASE/BLOQUEADA y hoja FIJAR/INFO/DESINSTALAR/NOMBRE ya vivían | Con las secciones curadas: 54 apps reales del PackageManager, `Collator("es")`, sellos y hoja respiran. La app BLOQUEADA abre el **peaje real** (`peaje_screen.dart`) |
| 6 | Foto aplastada (169dp) con **324dp de negro muerto** hasta el dock | **Doble inset**: la ventana NO era edge-to-edge pese a `enableEdgeToEdge()` → el decor desplazaba 24dp arriba/48 abajo Y los insets se volvían a contar → la foto perdía 72dp y el reloj caía 24dp | `WindowCompat.setDecorFitsSystemWindows(window,false)` ANTES de `setContent` + tema `shortEdges` (values-v27) + lectura única de insets (`FuegoInsets`). La foto recupera TODO su `weight(1f)` (~302dp) |
| 7 | Reloj y fecha hundidos 24-31dp | El mismo doble inset (la tipografía en sí medía PERFECTA: 88·0,916sp W200, tinta 59dp ✓) | Con el cristal real: reloj a sat+32·s, fecha con auto-encogido eJ de una línea — la ley del original |
| 8 | Llama = «cono difuso» | El desenfoque de bandas escalaba DOS veces (spread × k DENTRO del `scale(k)`) → ±10,6px físicos por banda: las lenguas morían en papilla | `spread = blurE · br` (px de diseño, como el motor: `blur(e·w·br)`, br=0,89) — silueta orgánica NÍTIDA. Latido al ritmo del panel (hasta **120Hz**), física a paso fijo 1/60 |
| 9 | Dock | Ya estaba bien (medido: 3 puertas sobre la navbar) — pero AJUSTES abría los ajustes del SISTEMA | Dock intacto; AJUSTES abre **los Ajustes de la app** (ruta real del motor Flutter) |
| 10 | Revelado por pulsación larga | Ya vivía (velo eN de 5s) — invisible en la maqueta de 2 apps | Con las 4 favoritas reales de la bóveda (`fuego_favoritas`) + frase (`fuego_phrase`): mantener pulsada la zona de apps revela frase + 4 filas con iconos r80; el tap abre la app |

## 2 · FASE 4 · INTEGRACIÓN TOTAL (cero maquetas)

- **HomeActivity = LAUNCHER PRINCIPAL REAL**: `CATEGORY_HOME` + `DEFAULT`
  en el manifest, `singleTask` + `clearTaskOnLaunch` — Android la ofrece
  como casa al pulsar HOME. También **anfitrión del motor**: en `onStart`
  arranca `MuroService` (el muro vive aunque la casa Flutter duerma) y
  drena las colas del núcleo (`drainVolverFuegos` · `drainCardPassGrants`
  · `drainPeajeExits`).
- **LAS PANTALLAS REALES POR SU RUTA**: la casa nativa abre el motor
  Flutter con el extra `fuego.ruta` → `MainActivity` lo reenvía por el
  canal `fuego/ruta` → el Navigator de Dart viste la pantalla de verdad:
  `ajustes · liga · tribu · ranking · peaje (con app+pkg del enemigo) ·
  monje · forja · rescate · permisos · onboarding`.
- **SINCRONÍA BIDIRECCIONAL**: `FireState` + bóveda Dart
  (`fuego_intensidad`, `fuego_favoritas`, `fuego_lista_negra`,
  `fuego_nombres_personalizados`, `fuego_photo_path`, racha, pases) —
  lectura por segundo (tick del reloj) y al volver a la casa; escrituras
  de fijar/renombrar viajan a la MISMA llave que lee Flutter.
- El selector de **foto/frase del ancla**: mantener pulsada la foto abre
  los Ajustes reales.

## 3 · EL BANCO DE PARIDAD VISUAL (REAL · Robolectric + Compose)

`android/app/src/test/kotlin/com/fuego/launcher/`:

- `VisualParityTest.kt` — `createComposeRule()` + `@Config(qualifiers=…)`:
  **6 perfiles** (P1 Redmi 360×800 sat24/nav48 · P2 360×740 gestos · P3
  393×851 base · P4 412×915 notch · P5 600×960 tablet · P6 360×800
  **fontScale 1,30**) × aserciones estrictas:
  1. Riel A-Z: `width − boundsInRoot.right ≤ 24dp` y centro > 75% del ancho.
  2. Pitch de filas = `53·s ± 3dp`.
  3. Iconos r80 ≥ `20·s` dp.
  4. Cero hueco muerto: foto → bloque de apps (≤ 16·s+2dp) y foto → dock
     (≤ pila fija); foto ≥ 28% del cristal.
  5. Funcional: buscador filtra (54→26), contador, long-press revela
     frase + 4 apps, tap abre app, dock dispara `DockActivated`.
- `FuegoSectionsTest.kt` — la regresión del defecto 2 (colapso de letras).
- `FuegoGlyphLawTest.kt` — la regresión del defecto 3 (parser por path).

Ejecución: `./gradlew testDebugUnitTest` (la Actions de la nube lo corre
en cada push y publica el resumen en el Step Summary).

## 4 · EL BUCLE DE AUTOMEJORA (3 RONDAS)

- **Ronda 1 — Construcción y primera verificación**: auditoría estática
  completa (delimitadores, imports, patrones prohibidos, referencias
  cruzadas Kotlin+Dart). HALLAZGO crítico curado: `padding(vertical =
  Float·s)` sin `.dp` en las letras del riel (error de tipos). Refinado
  el auditor (falsos positivos de acceso cualificado).
- **Ronda 2 — Verificación semántica**: símbolos clave presentes, las 10
  rutas Dart coherentes con el extra `fuego.ruta` de MainActivity, el
  banco habla la misma lengua de `FuegoTestTags` que las pantallas,
  `MuroService.start` idempotente, firma de APIs Compose revisada.
  MEJORA: aserción adicional foto→dock con `HOME_DOCK`.
- **Ronda 3 — Cierre y empaquetado**: re-auditoría final, verificación de
  integridad del ZIP (presencia de los archivos críticos y de las curas
  exactas dentro del paquete), `gradle.properties` con
  `fuego.permitirFirmaDebug=1` y `-Xmx4096m`, providers del manifest con
  `${applicationId}` dinámico (instalación sin conflictos al renombrar
  el applicationId).

## 5 · COMPILACIÓN

```
cd android && ./gradlew assembleDebug        # APK de pruebas
cd android && ./gradlew testDebugUnitTest    # el banco de paridad
```

En GitHub Actions: workflow **«Build APK · Fase 4 · Compose + Banco de
Paridad»** (push o Run workflow). En Windows: Java 17 + Flutter stable,
mismos comandos.
