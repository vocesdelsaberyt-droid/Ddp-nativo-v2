# INFORME · v17.9.12 — LOS CINCO DEFECTOS DEL REDMI, CURADOS

**Fecha:** 21 de diciembre de 2026 · **Base:** v17.9.11 (auditoría `informe-visual-v17.9.11.pdf`)
**Alcance:** los cinco defectos con veto de cierre, 100 % curados antes de cualquier entrega.
**Entrega:** APK `arm64-v8a` release · `versionName 17.9.12` · `versionCode 1709012`
(actualiza sobre la 1709011 sin desinstalar) · PDF visual · ZIP del fuente.

---

## ① La fecha y el 45/100 rozaban la divisoria — CURADO

**La causa real (medida):** en la captura nativa `01_home_reposo.png` la fecha
terminaba a **3,3dp** de la divisoria (el DOM mide **7,34dp**) y el número
colgaba 5dp por encima de la fecha (el DOM: casi la misma línea). La raíz: la
altura de la caja del reloj dependía de la **métrica de fuente viva** del
cristal — crecía sobre los 78,19dp del DOM y empujaba la columna entera.

**La cura:**
- `cajaExactaPx` (HomeClock): el reloj reporta **78,19·s** y la fecha **16,92·s**
  — el nodo mide LO QUE EL DOM MIDE; los glifos sangran su caja como en CSS.
- La fila del número reporta **31,14·s** (FlameCounter).
- La llama se coloca por la CAJA DEL NÚMERO (`NUM_TOP_DOM = 111,53`), no por la
  altura del reloj: `fireP.y = (111,53 − 39,31)·s − (135,56 + NUM_OFFSET)·s`.
- Verdad resultante: fecha `124,83..141,75` · número `111,53..142,67` ·
  divisoria `149,09` → **aire 7,34dp / 6,42dp** y Δ fecha-número **0,92dp**.

**La prueba:** `VisualParityTest.bancoHome` en los 6 perfiles exige
`date.bottom ≤ divider.top − 4dp` y `num.bottom ≤ divider.top − 4dp` (el
mandato) **y** el aire EXACTO del DOM (±1,5dp). El CI (`certificar_8.py`,
captura 01) lo certifica sobre el emulador; `comparar_dom.py` añade las
cuatro aserciones de aire.

## ② El zoom de la foto ancla — CURADO (GPU, cero recomposición)

- **Pinch 1..4×** continuo con pan (`calculateZoom/calculatePan/calculateCentroid`).
- **La imagen jamás sale del marco 1:1:** `|t| ≤ (k−1)/2 · caja` en cada eje,
  re-sujeta tras cada frame del gesto y en el objetivo del doble toque.
- **Doble toque:** `spring(0.78, StiffnessMediumLow)` al **2,5×** con el punto
  tocado anclado bajo el dedo (`t = (f − centro)·(1 − k)`); un dedo explora
  con pan; otro doble toque vuelve al **1,0×** suave. Por debajo de 1,02 el
  gesto muerto hace spring de vuelta.
- **Cero recomposición:** escala/traslación viven en tres `Animatable` y se
  leen DENTRO del bloque `graphicsLayer` — invalidación de dibujo únicamente.
  El zoom reportado (semántica) solo se actualiza al morir el gesto o la
  animación.
- **A 1,0× el gesto NO se consume:** toque, long-press (ajustes) y el swipe
  del cajón respiran intactos — el detector propio (`awaitEachGesture`) solo
  toma el control con dos dedos o con la foto ya abierta.

**La prueba:** `foto_ancla_zoom_doble_toque` (2,5× → 1,0× vía semántica) y el
E2E (`03_home_foto_zoom.png` + `Zoom 2,5x` en el dump).

## ③ El arrastre sin límites y «DESINSTALA» recortado — CURADO

- `dragOffsetLimitado`: `dragOffsetY` vive SIEMPRE en
  `[−dragIndex·rowH, (última − dragIndex)·rowH]` — el dedo puede seguir su
  viaje hasta el infinito; la caja flotante se pega al contenedor físico
  (fila 1 arriba, fila 4 abajo). El E2E baja el dedo a y=2300px (bajo el pie
  de la fila 4) y dumpea CON EL DEDO ABAJO: la etiqueta queda dentro de
  `[techo, dock.top]` (certificar_8, captura 05).
- Háptica `TEXT_HANDLE_MOVE` por intercambio y persistencia del orden
  (force-stop + relanzo, `drag-persistencia.json`) — conservadas de v17.9.11.
- **«DESINSTALAR» completo:** el chip de 55dp recortaba la etiqueta (11 letras
  a 8px + ls 1px ≈ 69px). El original deja sangrar la etiqueta
  (`.action-chip` sin clip): `maxLines 1 + softWrap false + overflow Visible`
  — el sangrado (~4,6dp por lado) vive en el aire de 5,6dp entre chips.
  La barra ámbar de 6 s y los cinco chips (INFO · DESINSTALAR · NOMBRE ·
  BLOQUEAR · CERRAR) intactos.

## ④ El sello PASE incompleto — CURADO (PaseLaw)

El puente solo sellaba la lista estática: los detectores del nativo (los
mismos canales que el motor consulta) jamás entraban. La ley completa, PURA
y probada (`PaseLaw.kt` + `FireStateBridge.queryDrawerApps`):

| Familia | Fuente | Sello |
| --- | --- | --- |
| Juegos | `CATEGORY_GAME` + blocklist curada + heurística r80 (`juego|game|puzzle|chess|…`) | **PASE** |
| Redes sociales | `CATEGORY_SOCIAL` + heurística r80 (`redes|social|facebook|insta|tiktok|twitter|…`) | **PASE** |
| Tiendas/compras | heurística r80 VERBATIM (`compra|tienda|shop|store|amazon|ebay|wallapop|temu|aliexpress|mercadolibre|shein`) | **PASE** |
| Vídeo/streaming | `CATEGORY_VIDEO` + heurística r80 | **PASE** |
| Navegadores | curados + el navegador POR DEFECTO del usuario | **PASE** |
| Defaults del canon | `AppCatalog.defaultRestrictedApps` (sin Reddit ni YT Music) | **PASE** |
| Música/audio | `CATEGORY_AUDIO` + mundo music + marcas (Spotify/Deezer…) | **SIN** |
| Telegram / Gmail | `protectedApps` v15.9.1 (gana a todo el auto) | **SIN** |
| Reddit | orden del Director v17.9.12 (r12 del motor queda anulada) | **SIN** |
| Manual del usuario | `FireState.restrictedApps` + semilla CI | **PASE siempre** (el usuario manda sobre los vetos, jamás sobre el muro) |

**La prueba:** `PaseLawTest` (tabla completa, sin PackageManager) y el CI que
**siembra cinco APKs de prueba reales** (`semilla_testapps.sh`: game/social/
tienda/telegram/music con `appCategory` declarado y etiquetas adyacentes
«Prueba *») y certifica fila a fila en la captura 06.

## ⑤ La Hoja de Pases vieja/vacía — CURADO (la hoja nueva NATIVA)

Tocar una fila con sello abría la `PassSelectionScreen` del motor Dart (la
hoja vieja) o una pantalla vacía. Ahora **la hoja del web85 v17.7.2 vive en
Compose 1:1** (`HojaPases.kt`), reconstruida sobre el DOM medido con
Playwright (`passes_boxes.json` + `51d033…r85.css` + `r103.css`):

- `.pa-head` — «PASES» Sora 600 11 · ls 2 + «· 5 AL DÍA» JBM 10,5 + **los 5
  tokens circulares** (28px, gap 11): vivos con radial de oro y brillo,
  gastados brasas con borde `#ffb53d29`.
- `.pa-app` — «EL PASE» (el nombre neutro honesto de r128).
- `.pass-opt ×4` — **2 MIN −2 · 5 MIN −5 · 10 MIN −12 · 15 MIN −20** con la
  llama que se paga (20×27,5) y el coste en JBM 11.
- `.r103-oro` — **«TU MEDIDA»** / «de 1 a 30 min · al precio justo de tu
  fuego» + la píldora **«PRÓXIMAMENTE»** + «›».
- `.passes-mirror` — la frase de la casa en itálica; `.passes-cancel` —
  **CANCELAR**.
- **Las dosis conceden pase REAL** (`ConcesionTranquila.conceder`: bolsillo
  honesto, alarmas, contabilidad diferida de la carta v6.9.13) y la app nace.
  Cero lógica r85 vieja, cero peaje, cero pantalla vacía.
- La puerta: `OpenDrawerApp(TOLL)` viste `drawer.passesApp` y la hoja respira
  sobre el cajón; ATRÁS y CANCELAR la cierran. `drawerRouteFor(TOLL) → null`
  (el peaje queda solo para las BLOQUEADAS).

**La prueba:** `cajon_sello_pase_abre_la_hoja_nueva` (abre desde el toque,
contenidos, dosis `GrantPass(2)`, cancelar) y el E2E (`07_hoja_pases_abierta.png`
con los 9 textos y los 5 tokens certificados).

---

## EL CI (un solo empujón lo certifica todo)

`.github/workflows/unzip-and-build.yml` v17.9.12:
1. Robolectric (banco de paridad 6 perfiles + PaseLawTest + zoom + drag law +
   la hoja nueva) y Compose reports (0 unstable UI).
2. APK release arm64-v8a (R8 · Baseline Profile · firma fija) — identidad
   exigida `17.9.12/1709012` por aapt2.
3. Emulador 360×800: **siembra los 5 APKs de prueba**, corre los 8 flujos,
   `certificar_8.py` veta la corrida si una sola aserción cae, gfxinfo 0
   frames congelados, monkey 250.
4. `informe-visual-v17.9.12.pdf` con el veredicto defecto a defecto, capturas
   a página completa y las comparaciones side-by-side.
5. Release con APK + PDF + evidencia + fuente.

## ARCHIVOS TOCADOS

`ui/screens/HomeMetrics.kt` · `ui/components/HomeClock.kt` ·
`ui/components/FlameCounter.kt` · `ui/screens/HomeScreen.kt` ·
`ui/components/AnchorPhoto.kt` · `ui/screens/HojaPases.kt` (nuevo) ·
`ui/screens/DrawerScreen.kt` (testTags) · `ui/state/HomeUiState.kt` ·
`ui/state/HomeViewModel.kt` · `ui/state/FireStateBridge.kt` ·
`ui/CasaRoot.kt` · `PaseLaw.kt` (nuevo) · `GameDetector.kt` ·
`DistractorDetector.kt` · `pubspec.yaml` (17.9.12+1709012) ·
`tools/ci/e2e.sh` · `tools/ci/semilla_testapps.sh` (nuevo) ·
`tools/ci/certificar_8.py` (nuevo) · `tools/ci/comparar_dom.py` ·
`tools/ci/informe_visual.py` · `.github/workflows/unzip-and-build.yml` ·
`test/.../VisualParityTest.kt` · `test/.../PaseLawTest.kt` (nuevo)
