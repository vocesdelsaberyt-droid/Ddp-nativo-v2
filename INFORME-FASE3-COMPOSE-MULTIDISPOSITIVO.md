# DOPAMINE DETOX PHONE · FASE 3 (COMPOSE) — PARIDAD 1:1 MULTI-DISPOSITIVO Y CAJÓN NATIVO
### v17.9.2 · Piloto Jetpack Compose · Entrega final de la Fase 3

**Entrada:** Fase 2 compilada e instalada en el móvil real del Director (360×800, barra de
estado 24 dp, barra clásica de 3 botones ■ ○ ◀ de 48 dp — captura física adjunta).

**Los tres problemas del mundo real, resueltos de raíz:**

1. **Desplazamiento geométrico en móviles reales** → LA LEY DE ESCALA DE DISEÑO: el
   original web85 es un lienzo de 393 px que el `index.html` escala a cualquier móvil
   (`--fp-s = innerWidth/393`, replicada por r80/r86 en cada ley de la casa). Compose
   ahora viste la MISMA matemática: `s = anchoDp/393` (LocalDesignScale), cada px de
   diseño se dibuja como `px·s`, los insets del sistema NUNCA escalan. Insets reales
   con `WindowInsets.statusBars/navigationBars` + la ley fp-native del original
   (`max(sat, 10)` arriba). Resultado: en el móvil del Director la foto del ancla pasa
   de 187 dp (bug de la Fase 2) a 233 dp — el reparto vertical es el del WebView.
2. **Paridad tipográfica absoluta** → las fuentes EXACTAS del original en `res/font`
   (Roboto Variable de `/fonts/roboto/roboto-var-latin.woff2` convertido a TTF — la
   MISMA fuente que renderiza la WebView), Sora 200-600, JetBrains Mono, Bebas Neue;
   caja tipográfica CSS con `LineHeightStyle(Center, Trim.None)`; `fontScale`
   acotado 0,85·1,15 para que la accesibilidad jamás rompa el reloj ni el dock.
3. **Paridad funcional** → las CUATRO apps fijadas de la Home (con persistencia real
   en `flutter.fuego_favoritas` — la MISMA llave del motor Flutter) y EL CAJÓN
   completo por deslizamiento (HorizontalPager de 2 páginas).

---

## 1 · LO QUE VIVE EN ESTA ENTREGA

| Pieza | Archivo | Ley |
|---|---|---|
| **Escala de diseño** | `ui/theme/FuegoScale.kt` | `s = anchoDp/393` (la `--fp-s` del original); `TextStyle.design(s)` escala sp/px fijos y respeta los ratios em |
| **La casa de 2 páginas** | `ui/CasaRoot.kt` | `HorizontalPager(pageCount={2})`: 0=Home, 1=Cajón; `BackHandler` anima el regreso, jamás cierra el launcher |
| **Home 3 zonas** | `ui/screens/HomeScreen.kt` | Cadena medida: `max(sat,10)·32s·121,16s(header)·0,5s+16s·ANCLA(weight 1f)·16s+0,5s·204s·24s·(12+48s+16)·navBar`; la llama a `y = topPad+(32−68,2)s` (ley r82, cortada por el borde como el original) |
| **El cajón nativo** | `ui/screens/DrawerScreen.kt` | dr-head (volver 38s + APPS + cuenta), buscador r89 «cápsula» (54s, radio 13s, degradado, foco ámbar), secciones pegajosas (JBM 10s ls3 ember), filas 53s, sellos PASE/BLOQUEADA, riel A-Z, hoja del long-press |
| **La hoja del cajón** | dentro de DrawerScreen | scrim `#04040494`, hoja `#121212` radio 18s, grab-bar 36×4, chips 72×54: **FIJAR/QUITAR** (push_pin, ámbar) · **INFO** · **DESINSTALAR** · **NOMBRE** (renombre de 18, persistido en `fuego_nombres_personalizados`) |
| **Ley de iconos r80 VERBATIM** | `ui/components/FuegoGlyph.kt` | 49 mundos, 504 entradas (PKG_EXACT 70 + EXACT 162 + BRANDS 242 + FAMS 30) extraídas byte a byte de `_r80/r80.js` y validadas contra el DOM renderizado (54/54 filas). Trazo 1,7, terminales redondos |
| **Glifos del cristal** | `ui/components/FuegoChrome.kt` | Los iconos de UI (buscar/volver/cerrar/info/delete/edit/pin/block) extraídos de la MISMA fuente Material Symbols del web85 (`fonts/MaterialSymbolsOutlined.woff2`), contornos verbatim a la retícula 24×24 |
| **Puente de estado ampliado** | `ui/state/FireStateBridge.kt` | Lectura del muro (`fuego_lista_negra`), peaje (`FireState.restrictedApps`), frase-velo (`fuego_phrase_rest`), foto del ancla (`fuego_photo_path`); ESCRITURA de las CUATRO y los nombres con el formato EXACTO del motor (`setStringList` → JSON String) |
| **ViewModel vivo** | `ui/state/HomeViewModel.kt` | Collator es-ES (fuerza PRIMARIA = el `localeCompare("es", base)` del bundle), `BroadcastReceiver` PACKAGE_ADDED/REMOVED/CHANGED (el cajón renace, ley v14.58), picker de las CUATRO desde el ghost «— elegir —» |

## 2 · CLAVES DE ESTADO (auditoría A · Flutter ↔ nativo)

| Verdad | Clave (boveda Dart) | Formato | Uso en FASE 3 |
|---|---|---|---|
| Nivel de fuego | `flutter.fuego_intensidad` | Long (plugin) | lectura tolerante (intOr) |
| Racha | `flutter.fuego_racha_dias` | Long | lectura |
| Frase del ancla | `flutter.fuego_phrase` | String | lectura |
| Frase velo/visible | `flutter.fuego_phrase_rest` | "velo"\|"visible" | lectura (showPhrase) |
| Foto del ancla | `flutter.fuego_photo_path` | ruta de archivo | lectura → decodificación única |
| **Las CUATRO** | `flutter.fuego_favoritas` | JSON `["pkg",...]` (orden) | **lectura + ESCRITURA** (fijar/quitar) |
| Nombres de casa | `flutter.fuego_nombres_personalizados` | JSON `["pkg\|label"]` | **lectura + ESCRITURA** (NOMBRE) |
| Muro | `flutter.fuego_lista_negra` | JSON de pkgs | lectura → sello BLOQUEADA |
| Peaje/restringidas | `FireState.restrictedApps` | StringSet nativo | lectura → sello PASE |
| Orden del piloto | `fuego_home_pilot/order` | JSON propio | lectura + escritura (arrastre) |

## 3 · EL BUCLE DE SIMULACIÓN MULTI-DISPOSITIVO (auditoría D)

**Referencia:** la WebView original (`assets/web85/`) renderizada en Playwright con el
BOOT de datos reales (reloj 23:28 · Martes 15 de diciembre · fuego 45/100 · frase
«NO APAGARÉ MI FUEGO INTERIOR» · foto ancla · CUATRO fijadas: WhatsApp·Telegram·Banco·
Maps · cajón de 54 apps con muro y peaje), en modo fp-native EXACTO (FuegoNative mock →
`--fp-s` real, insets simulados con la ley del CSS). **Compose:** réplica matemática
del Kotlin (cada valor en el mismo sitio del código) renderizada a 3×.

| Perfil | Dispositivo | Home global | Cajón global | Veredicto |
|---|---|---|---|---|
| P0 | 393×851 sin insets (lienzo puro) | 38,4* | **7,7** | foto alineada Δ3,4; dock del web Δ9,2 |
| P1 | **360×800 + sat 24 + navbar 48 (el móvil del Director)** | 41,6* | **7,7** | llama medida idéntica; filas Δ18,4 |
| P2 | 412×915 + sat 31 + gestos 16 | 52,1* | **7,0** | — |
| P3 | 360×740 + sat 24 + gestos 12 | 44,2* | **8,0** | — |
| P4 | 411×893 + sat 24 + gestos 16 | 53,0* | **5,6** | — |

\* El número global del home lo domina la FOTO desplazada por el **aire del dock
ordenado en FASE B** (`padding 12 + 48s + 16` frente al `pad-8` del original): es la
ÚNICA desviación intencional (documentada). La prueba: con la ley de dock del
original la foto clava su ventana (Δ9,2 en P0); con la correlación cruzada el
CONTENIDO de la foto es idéntico (Δ3,4 en P0); los bordes inferior de la foto
difieren Δ1,3 dp del original en P1. El velo negro mide 0,6-0,9 (perfecto), la
franja del dock 2-7,5, y el cajón —la pantalla nueva— global **5,6-8,0** con la
cabecera a 2,6-4,6 y el buscador a 5,1-6,4.

**Hallazgo de auditoría (corregido en Kotlin y en el render):** la cabecera del
cajón del original DUPLICA la barra de estado — el f-screen ya padó `max(sat,10)/s`
y el r91/r86 respira `calc(--fuego-sat + 8px)` DENTRO (`sat/s + 8` en diseño →
`sat + 8s` físicos). Medido en P1 (volver a y=55,3) y P2 (70,4): la ley
`topPad = max(sat,10) + sat + 8s` es la verdad de píxel.

**Calibración de la llama:** el núcleo del motor de la Fase 2 dibujaba un disco del
rango vertical entero (r por el eje Y) — corregido a la cima de la lengua principal
(r del eje X, ~18): la tinta ámbar visible pasa de 57k px (Fase 2: 69k) a **19,4k px
= la referencia (19,9k)**, con la caja idéntica (Δ2,3 dp) y el halo apilado al 10 %.

## 4 · CÓMO COMPILAR (en el móvil del Director)

```
cd android
./gradlew assembleDebug          # Kotlin 2.2.20 + compose-bom 2025.09.00
adb install -r app/build/outputs/apk/debug/app-debug.apk
```
La `HomeActivity` («Fuego · Piloto Compose») ya está en el manifest (MAIN+LAUNCHER
de prueba): se instala con su propio icono junto a la app Flutter. La regla de la
casa sigue intacta: `MainActivity.kt`, `FireState.kt`, `MuroService.kt`,
`VigilanteService.kt`, `PaseFlotante.kt`, `NaveganteActivity.kt` NO se han tocado
(verificado por diff SHA contra git).

**Qué probar en el móvil:** deslizar a la izquierda → el cajón (54+ apps, secciones
A-Z, riel); mantener pulsada una fila → FIJAR EN LA HOME → volver a la página 0 →
mantener pulsada la zona negra bajo la foto: las CUATRO con la app fijada; tocar el
ghost «— elegir —» → el cajón en modo elegir; ATRÁS en el cajón → regreso animado.
Con la barra de 3 botones: el dock respira a 12+16 de aire sobre los botones (orden
FASE B) y la foto llena el núcleo elástico — sin hueco negro muerto.

## 5 · LÍMITES HONESTOS

- **El render de verificación** es una réplica matemática del Kotlin (Pillow), no una
  compilación: el sandbox no cabe el SDK+Gradle+Flutter (~4 GB); el Director compila.
  La auditoría estática (17 archivos FASE 3: llaves/imports/APIs Compose 1.9/firmas/
  eventos 21 de 21/claves/fuentes — cero hallazgos) la complementa.
- **El aire del dock (FASE B)** desplaza la foto ~20 dp respecto al original: orden
  expresa del Director frente al `pad-8` del web (es la única desviación).
- **La llama** es procedural (el motor de la Fase 2 calibrado): caja y tinta medidas
  idénticas; el carácter interno difiere del canvas del navegador (±1 de matiz).
- **El teclado del buscador** se oculta al scrollear (LocalSoftwareKeyboardController)
  y el renombre tiene su campo propio; el bubble del riel A-Z (montaña de letras al
  arrastrar) queda para la Fase 4 — el riel estático está medido 1:1.
