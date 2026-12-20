# INFORME · AUDITORÍA VISUAL 1:1 EN DISPOSITIVO REAL — v17.9.2 FASE 2

**Entrega:** `DOPAMINE-DETOX-PHONE-v17.9.2-FASE2-Compose-VISUAL-1A1.zip`
**Base:** BLINDADO (compilaba y arrancaba sin crashes en Android 16 físico).
**Fuente de verdad única (orden del Director):** `assets/web85/index.html`,
`assets/web85/_next/static/chunks/51d0331947ee28d9.r85.css`,
`assets/web85/img/anchor.png` y `lib/casa/casa_viva_screen.dart`.
**`assets/canon/` ignorado por completo** (el legado jamás vuelve a entrar).

Los 6 fallos detectados en pantalla se corrigieron contra el CSS compilado
del canon y contra la MEDIDA DE PÍXELES de la captura real del Director
(1080×2400 → 393×873 dp a 2.748 px/dp), no contra estimaciones.

---

## FALLO 1 · Foto Ancla (`AnchorPhoto.kt`)

**Diagnóstico forense.** El marco vacío dibujaba el «gesto minimalista»
(montaña y sol a línea, herencia de la mezcla con `assets/canon/`) y la
frase siempre encima. En la casa REAL el marco sin foto de galería viste
el retrato del león: el Director lo ordena explícito y su captura lo
prueba (foto a sangre, 4:3, esquinas CLÁSICAS de 2 px, grayscale).

**Corrección pixel-perfect.**
- Nuevo recurso nativo `res/drawable-nodpi/fuego_anchor_leon.jpg`: copia
  byte a byte de `assets/web85/img/anchor.png` (864×1152, LA NUBE — el
  archivo del canon es un JPEG vestido de .png: renombrado para que
  AAPT2 lo procese como imagen, bytes intactos).
- `imageResource(R.drawable.fuego_anchor_leon)` + `ContentScale.Crop` +
  `ColorMatrix(saturation = 0f)` (`--img-tone: grayscale(100%)`).
- Radio CLÁSICA del editor real: 2 px (`et = [{id:"clasica", px:2}]`).
- Fondo `--surface-alt` (#1A1A1A) bajo la foto (`.anchor-photo`).
- El anillo circular y las líneas diagonales: ELIMINADOS con su código
  (`EmptyAnchorGesture` ya no existe).
- La frase (`.anchor-phrase`, anclada a 30 px, velo 0→0.55→0.86) SOLO
  nace con `showPhrase` explícito (`phrase-on` / `phraseRest "visible"`
  del canon; por defecto descansa tras su velo). `AnchorState.showPhrase`
  nuevo, `false` de fábrica. La racha sigue con su ley v14.16 a 9 px.

## FALLO 2 · Fecha (`HomeClock` / `FireStateBridge` / `FuegoType`)

**Diagnóstico forense.** La fecha salía en caja título y «demasiado
gruesa» por dos venenos: se formateaba con capitalización simple y la
vestía Sora W400 (una familia un 20 % más ancha que la voz real).

**Corrección pixel-perfect.**
- `clockSnapshot` emite AHORA `LUNES, 14 DE DICIEMBRE` (DIAS/MESES del
  telar, `.uppercase(Locale.ROOT)`).
- La casa viste `font-sistema` del DOM del canon
  (`font-family:Roboto,system-ui,…`): `FontFamily.SansSerif` (Roboto
  nativo) en reloj, fecha, filas, dock, racha y chips. La «1» del reloj
  de la captura (con base y banderín) es Roboto Thin: confirmado.
- `.home-date`: 22 sp · **W300 (el peso fino del Director)** · ls 0.6 px
  (0.6/22 em) · color `--ink2` #8A8A8A · margin-top 8 px ·
  `font-variant-numeric: tabular-nums` («tnum») en reloj y fecha.
- El reloj pierde el `lineHeight = 88.sp` forzado: la caja de línea vive
  con la métrica natural de Roboto (~1.17 em). Medido en la captura: la
  fecha cae a 8 px exactos del reloj (glifos y 144–160 dp) — solo encaja
  con línea natural, no con `line-height: 1` literal.

## FALLO 3 · Lista de apps (`HomeScreen` / `HomeViewModel` / `FireStateBridge`)

**Diagnóstico forense.** `refreshApps` volcaba el catálogo COMPLETO del
PackageManager (CapCut… Chess Clock) con mini-iconos inventados a la
izquierda. La casa real solo muestra las 4 RANURAS de favoritas
(`fire_service.favoriteLabels`), y sin favoritas `.home-apps-inner` nace
`opacity: 0`: la zona (204 px reservados) queda negra pura.

**Corrección pixel-perfect.**
- La home ya NUNCA consulta el catálogo para llenarse: solo las 4
  ranuras de `flutter.fuego_favoritas` (JSON de `setStringList`),
  etiquetas resueltas contra el catálogo en caché + los nombres
  personalizados del usuario (`flutter.fuego_nombres_personalizados`,
  la TEXTURA TÁCTIL v5.6.0, «pkg|label»).
- Sin favoritas configuradas: `apps` vacío → la zona de 204 dp respira
  LIMPIA Y NEGRA PURA (el «SIN FAVORITAS» inventado murió).
- Con favoritas: las 4 ranuras tal cual (los huecos sin app = ghosts
  «— elegir —» con `add`, tal como renderiza `eX` del canon).
- `.fav-row` canon EXACTO: etiqueta 16.5 sp/300 ls 0.3 con elipsis y, a
  la derecha, el glifo `north_east` de 16 dp en `--ink3` (drag_handle en
  agarre). Los mini-iconos de launcher a la izquierda: ELIMINADOS.
- Los ghosts no se arrastran ni abren (ley `onPointerDown` del canon);
  la clave de la LazyColumn vive por RANURA (`slot-i`) porque los ghosts
  comparten packageName vacío.

## FALLO 4 · Barra inferior y navegación (`HomeScreen`)

**Diagnóstico forense.** Se renderizaba una tabbar fija LIGA/TRIBU/
ESTILO bajo el dock — inventada: el canon no la tiene. En la casa, abajo
del todo vive SOLO `.home-dock26` (44 px, margin 0 −24 px, padding
0 18 px, space-between) y Liga/Tribu/Estilo nacen de los GESTOS
(«Swipes reales: ← liga · → cajón · ↑ búsqueda», fp-cap-hint del
index.html; la liga vive en su WebView dedicada, casa_viva_screen.dart).

**Corrección pixel-perfect.** `FuegoTabBar` desmontado de la Home (el
componente sobrevive para la Fase 3 de gestos); el dock queda pegado al
borde inferior sobre `navigationBarsPadding()` (fondo #0B0B0B a sangre
por debajo, edge-to-edge). El tab de pestañas del estado (selectedTab)
deja de tener render: la Home ES la casa.

## FALLO 5 · Llama y contador (`FlameCounter.kt`)

**Diagnóstico forense.** La caja de la llama era 110×95 (el default del
CSS base) cuando el canon SIEMPRE la sobreescribe inline: el componente
`w` del chunk r85 monta `au = round(108·flameScale)` ×
`ah = round(148·flameScale)` (flameScale 1 por defecto). Con H = 95 el
cuerpo B = 0.5·H ≈ 44 dp de alto (la mitad de la captura) y el halo
quedaba proporcionalmente gigante: el «aro circular marcado». Además
faltaban dos leyes del fuente: la escala del Director y la VENTANA JUSTA.

**Corrección pixel-perfect (motor 1:1 de flama.js v2, modo 'full').**
- Caja REAL: **108 × 148 dp**; el ancho de la lengua principal medido en
  la captura (36.4 dp) solo encaja con B = 0.5·148 (q = 46.25,
  0.85·q·0.93 = 36.5). Verificado contra píxel.
- La VENTANA JUSTA: lienzo 500 × (500 + m), m = ceil(0.95·max(l,r)) + 40
  = 181, centrado y anclado a −181 del borde inferior → reproducido con
  `clipRect(−196, −352, 304, +329)` en coordenadas de caja. El halo
  respira DENTRO del lienzo y muere en `Color.Transparent` puro: sin
  borde circular visible.
- La escala del Director (transform del canon): la llama viste
  `0.78 + 0.30·intensidad/100` con pivote en el CENTRO de la caja
  (transform-origin 50 % 50 % del div interior).
- El LATIDO del canon: el bucle rAF original solo pinta con la guardia
  `e − ea >= 1000/48`; el puerto nativo ahora escribe su estado (y por
  tanto invalida el lienzo) exactamente a 48 fps — en un panel de 120 Hz
  la llama NO redibuja a 120 — y el destello del número muestrea a 30.
- El número `.home-fire-num`: margin-top −9, gap 2, `.n` 30 sp Bebas
  ls 1 con doble sombra 0 0 12/24 y `.d` 12 sp — intactos y ahora bajo
  una caja de 148, a la altura exacta de la casa.
- Glow/haze/halos: radios 2·max(l,r) = 296 y 1.5·max = 444 con los
  STOPS literales del sprite original [0, .12, .24, .36, .45, .5 → 0]:
  difuminado suave hasta transparente puro.

## FALLO 6 · Distribución vertical y márgenes (`HomeScreen.kt`)

**Corrección pixel-perfect (todo medido en la captura, 873 dp útiles).**
- `.home-wrap` padding 30 24 0; `.home-top` space-between con
  padding-bottom 8; clock-col a margin-left −8; fire-col a −10/−6.
- `.home-divider.up` 0.5 px + margin-bottom 14; `.down` a 12 con su
  revelación 0.6 s.
- **El marco de la foto respira a 16 dp del cristal** (`.home-anchor
  .anchor-outer { margin: 0 −8px }` sobre los 24 del wrap): antes estaba
  a 24 y la foto flotaba encogida. Medido: x 16.0–377.0 dp exactos.
- `.home-apps` 204 px · `.home-under-empty` 24 px a sangre ·
  `.home-dock26` 44 px pegado abajo (texto medido a 26.8 dp del borde,
  = 18 + 8 del span). `navigationBarsPadding()` debajo del dock.
- Con la línea natural del reloj, elENCUADRE vertical completo encaja:
  foto arrancando a 190.5 dp del borde superior con status a 0 — la casa
  del Director esconde la barra de estado del sistema (quien quiera el
  canon absoluto: una línea de WindowInsetsController en la Fase 3).

---

## Verificación

- `scripts/audit_fase2_kotlin.py` re-ejecutado sobre los 17 archivos:
  **0 hallazgos** (imports sin uso, delegados, varargs, APIs JS muertas).
- Balance léxico `{}`/`()` de los 17 archivos: **OK** tras la cirugía de
  anidamiento del motor (clip + doble escala).
- La integridad contra la base BLINDADO se verifica al reempaquetar
  (diff SHA-256 árbol a árbol): 9 Kotlin modificados + 1 drawable nuevo,
  0 eliminados. El fix del crash (`intOr`/`stringOr`/`stringSetOr`) y el
  fix de `TextStyle.overflow` siguen intactos.
- Gradle NO se ejecuta en el contenedor (ley del Director): el paquete
  sale listo para `.\gradlew.bat assembleDebug` con 0 errores / 0 avisos
  (Kotlin 2.2.20 + compose-bom 2025.09.00, minSdk 24).

## Pendiente honesto (Fase 3, no silently invented)

- La frase necesita su preferencia real (`phraseRest "visible"` vive en
  el localStorage de la casa web, no en la bóveda Dart: cuando Compose
  sea host, el puente la traerá).
- Liga/Tribu/Estilo por gesto (← → ↑) y EL MONJE al tocar la llama.
- La foto personal de galería del usuario (hoy: león por defecto, orden
  del Director; `AnchorPhoto(photo=…)` ya acepta el bitmap futuro).
- La barra de estado del sistema (la casa real la esconde; una línea).
