# INFORME DE VALIDACIÓN · v17.7.2 — OPERACIÓN CIERRE DEFINITIVO

## 0 · Contexto de esta entrega

La v17.7.1 compilaba y pasaba el banco, pero la prueba física del
Director volvió a reproducir los dos P0 declarados corregidos:
«abro YouTube con pase de 2 min, sale pantalla "TikTok 2 min", y al
volver al launcher SIGUE ESA PANTALLA BLOQUEÁNDOLO TODO», más el P1
«el día de la home se mueve mucho». Esta entrega NO repite parches
sobre los síntomas: encuentra las causas raíz REALES en el código que
existe (el bundle web .85 incluido), las corrige, y cierra los P0/P1
que la auditoría integral (3 subagentes + 1 revisor adversarial)
encontró más allá de la denuncia.

**Metodología propia (mandato §0):** forense de los bundles Next.js
reales (no del diseño), lectura completa de MuroService/PaseFlotante/
MainActivity/AtardecerOverlay/casa_bridge/FireService, tres auditorías
independientes en paralelo (nativo · economía Dart↔nativo · bundle
web), contraste con la documentación vigente de Android
(UsageEvents.Event: MOVE_TO_* obsoletos desde API 29, sustituidos por
ACTIVITY_RESUMED/PAUSED/STOPPED — developer.android.com; FLAG_DIM_BEHIND
es propiedad de la VENTANA en WindowManagerService: quitar la View de
pantalla NO lo retira, sólo updateViewLayout/removeView), y una
revisión adversarial de las propias curas (hallazgos corregidos en el
mismo cierre).

## 1 · Causa raíz de CADA síntoma (con evidencia)

### 1.1 El launcher bloqueado — LA HOJA QUE NUNCA VOLVÍA

**El bug NO era una ventana nativa:** era la propia hoja de dosis de la
casa web (vista `passes`, componente `ab` del chunk
`9e5a232613b6633b.r85.js`). Al conceder el pase ejecuta:

```js
eq(N.pkg) || (toast, nav('home'))
```

Si la app SÍ abre (`eq==true`), el `||` cortocircuita y **nadie llama
`nav('home')`**: la hoja con su recibo queda viva PARA SIEMPRE. La
denuncia es literal: esa pantalla «TIKTOK 2 MIN» ES la hoja (su recibo
`pa-entrega`); al pulsar Home, el launcher (que ES esa misma casa)
vuelve a mostrarla. El informe anterior buscaba en ventanas nativas:
por eso «arregló» lo que no era el bug.

**La cura (ley r128, la capa parcheable — el bundle NO se toca):**
cuando aparece el recibo de la hoja (`.passes .pa-entrega`), la casa
vuelve sola a Home 2,4 s después — por SU PROPIO camino (click en el
CANCELAR del bundle, con sus dos pieles `.pa-cancel`/`.passes-cancel`)
— y el toast mentiroso «PASE SIN GASTAR» se calla (el pase SÍ corrió:
cancelar tras la entrega ya no es gratis ni anuncia que lo sea).
La carta in-bundle (vista `flotante`, que ya sale sola) no se toca.

### 1.2 El nombre incorrecto — SIETE «TIKTOK» + UN DEMO

El nombre venía hardcodeado, no «mal resuelto»: **7 literales
«TIKTOK»** en el bundle r85 (recibo ×2, `pa-app` fallback, las dos
pantallas de peaje, el esqueleto `fb-app`, el kicker de la carta
in-bundle) y un **fallback demo `{label:"TIKTOK",pkg:"demo"}`** en la
página `/flotante` (d6726f94.js) cuando `window.FuegoFlotante` no
existe — además ese fallback «coba» en localStorage y sus botones
mueren en silencio sin puente. La cura es doble:

- **r128 viste cada «TIKTOK» con la verdad**: el nombre real viaja en
  la propia hoja (`.pa-app`); sin objetivo elegido no se dice NINGÚN
  nombre; el resto viste neutros honestos («EL PASE», «EL PEAJE»,
  «LA TENTACIÓN»).
- **El puente que nunca muere (nativo):** el HTML de la carta recibe
  en `<head>` un stub de `window.FuegoFlotante` que sólo vive si el
  puente Java murió — con LOS DATOS REALES (label del PackageManager
  sobre `targetPkg`) y un canal de rescate `__fuego_resolve/height/
  velo/share` (fetch interceptado por `shouldInterceptRequest`):
  sin puente, la carta conserva su nombre real y SUS BOTONES SIGUEN
  VIVOS (VOLVER incluido).

### 1.3 El día que se mueve — EL FIX QUE NUNCA VIAJÓ + EL ENCOGIMIENTO

Dos causas encadenadas:

1. **`_r127` (LA VOZ JUSTA, v17.7.0) NUNCA se declaró en
   `pubspec.yaml`**: la build del Director lo servía como 404 (la ley
   v17.4.0 del «código ausente grita») y **el fix del día jamás corrió
   en su teléfono**. Mismo patrón del oro (`_r126`, v17.4.0) y de
   `_r123` (v14.61). La verificación visual de v17.7.0 se hizo sobre
   el FUENTE, no sobre el APK empaquetado: por eso declaró victoria
   sin que nada llegara al dispositivo. **Cura:** `_r127` y `_r128`
   declarados hoy.
2. **El encogimiento del día (bundle):** el día (`eJ`) mide su texto
   contra una cota GLOBAL (`window.__r87fechaCap` = ancho de la
   columna del reloj) y encoge la fuente para caber — cada texto
   distinto (cada día) y cada re-medida cambiaba su tamaño.
   **Cura (r128):** la cota queda sellada a ∞ (getter constante,
   escrituras al vacío): `r>t` es imposible, el día conserva SU
   tamaño, su peso, su alineación; line-height 1.32 y nowrap anclan
   su caja.

### 1.4 Hallazgos P0 adicionales de la auditoría integral

- **La tregua regalaba 12,5 DÍAS** de pase universal nativo
  (`grantPassAndOpen(pkg, 5*60*60)` interpretado en MINUTOS; el
  comentario histórico decía «5 h»). Curado en las 3 superficies: el
  pase dura lo que queda de BANCO (clamp 1–60 min).
- **La dosis premium «a tu medida» salía GRATIS**: la web cobra la
  interpolación `ek()` pero Dart devolvía `passCost=-1` y el cobro se
  abortaba (app abierta igual, sin fuego, sin contador, repetible).
  Curado: `passCost` interpola con la MISMA ley que la web (paridad
  verificada para los 30 valores del dial).
- **Cobro sin entrega / sobreventa / puerta ciega**: `refundPass`
  (nuevo) devuelve el fuego Y desmonta el pase armado (timer+alarma+
  nativo) si la app no abre; `concederPase` (carta .85) re-valida el
  bolsillo en el toque; `_peaje` mira la unión Dart ∪ nativo y abre
  directo con la tregua (antes: toque muerto o peaje injusto).

## 2 · Lo ejecutado en este entorno (cifras exactas, reproducibles)

| Verificación | Herramienta | Resultado |
|---|---|---|
| **`flutter pub get`** | SDK real **Flutter 3.35.7 stable / Dart 3.9.2** (re-descargado y verificado en esta sesión) | **OK · dependencias resueltas sin cambios** |
| **`flutter analyze`** | SDK real, proyecto íntegro | **0 ERRORES · 135 warnings+infos (TODOS preexistentes; ninguno en los archivos tocados)** |
| **`flutter test` (suite COMPLETA)** | SDK real | **883 tests · 871 PASAN · 12 fallan** — exactamente LOS MISMOS 12 preexistentes de v17.7.1 (botón SIM retirado en v17.6.0 y literales evolucionados; AUDITORIA-MEJORAS-v17.7.1.md §C). Cero tests eliminados, cero skips |
| **NUEVO: `cierre_definitivo_v1772_test.dart`** | SDK real | **21/21 PASAN** — contratos de todas las curas de este cierre (r128 carga y orden, salida de la hoja, TIKTOK vestidos, stub nativo, r127+r128 empaquetados, cota ∞ del día, tregua con unidad, paridad ek↔passCost, cinturones nativos, reembolso, telar blindado) |
| Chequeo Kotlin estructural (3 archivos tocados) | `kotlin_check.py` | **0 problemas** |
| `dart format --output=none` (8 archivos tocados) | parsea sin errores | decisión de estilo v17.7.1 conservada (sin reformato masivo; los archivos siguen el estilo circundante) |
| Contraste técnico Android | developer.android.com (UsageEvents.Event, LayoutParams) | MOVE_TO_FOREGROUND/BACKGROUND obsoletos desde API 29 → el Muro ya usa ACTIVITY_RESUMED/PAUSED/STOPPED (correcto); FLAG_DIM_BEHIND vive en la VENTANA (no en la View) → base de la cura del «dim eterno» |

**Lo NO ejecutado aquí (y por qué):** compilación Android/Gradle/APK
(PROHIBIDO por el mandato — el Director compila), y pruebas físicas
de overlay/UsageStats/OEM (CHECKLIST-TELEFONO.md v17.7.2, sección A–J).
La verificación visual del día (§1.3) no puede ejecutarse sin el
teléfono: por eso esta vez la cura es un contrato TESTEADO (r128 en
pubspec + cota sellada) y no una declaración de victoria.

## 3 · Archivos modificados respecto a v17.7.1 (lista exacta)

| # | Archivo | Cambio |
|---|---|---|
| 1 | `assets/web85/_r128/r128.js` | **NUEVO** · ley del cierre: salida de la hoja, TIKTOK vestidos, día anclado |
| 2 | `assets/web85/index.html` | carga r128 (tras r127, antes del bundle) |
| 3 | `assets/web85/__telar.js` | clicks sintéticos (isTrusted===false) no pagan la ruleta |
| 4 | `pubspec.yaml` | declara `_r127/` y `_r128/` (el fix del día por fin viaja) + versión 17.7.2+1707002 |
| 5 | `android/.../PaseFlotante.kt` | stub del puente + canal de rescate `__fuego_*` + drop() endurecido + guard TOCTOU de concederPase + sello tras kill + ancla NOT_TOUCHABLE + catch de show + logs con el nombre real |
| 6 | `android/.../MuroService.kt` | `sellarEnemigo()` (anti-bucle del refresh-on-kill) |
| 7 | `android/.../MainActivity.kt` | `onResume` retira la carta (+ cancelReflejo) |
| 8 | `lib/services/fire_economy.dart` | `passCost` interpola el dial (paridad web) |
| 9 | `lib/services/fire_service.dart` | `refundPass` (con desmontaje del pase) |
| 10 | `lib/casa/casa_estado.dart` | `armarPase` reembolsa si la app no abre |
| 11 | `lib/casa/casa_bridge.dart` | `_peaje`: unión DoppelPass + tregua con banco |
| 12 | `lib/casa/casa_viva_screen.dart` | tregua: banco en minutos (no 5*60*60) |
| 13 | `lib/screens/app_drawer_screen.dart` | ídem |
| 14 | `lib/screens/home_screen.dart` | ídem (código no enrutado — misma ley) |
| 15 | `test/cierre_definitivo_v1772_test.dart` | **NUEVO** · 21 tests del cierre |
| 16 | 26 tests de pin de versión | 17.7.2+1707002 (convención histórica) |
| 17 | `CHECKLIST-TELEFONO.md` | reescrito para este cierre + §J captura ADB |
| 18 | `REGISTRO-CAMBIOS.txt` / este informe / AUDITORIA | documentación |

## 4 · Revisión adversarial (mandato §8) — hallazgos y destino

La revisión independiente atacó las 10 curas (A–J). RESULTADO:
**3 P1 encontrados y CORREGIDOS en esta misma entrega** (reembolso sin
desmontaje del pase → desmontado; tregua de `_peaje` delegada en un
`_launch` sin rama de tregua → banco otorgado en la puerta; la ruleta
del telar pagada por el click sintético de la salida → `isTrusted`
blindaje). Los P2 que sobreviven, documentados y acotados:

1. **El pase de la tregua sobrevive al interruptor** (bounded: ≤60 min;
   antes 12,5 días). Rediseñar la vida del pase-tregua (matarlo al
   apagar) es decisión de producto — pendiente del Director.
2. `sellarEnemigo` enmascara ≤3 s las vías SECUNDARIAS de re-entrada
   (crossCheck/USER_TOUCH); la primaria (EV_RESUMED) queda intacta.
3. El stub congela `cardData()` al instante del serve (los pushes
   refrescan; lecturas secundarias pueden ir un latido atrás).
4. `concederPase` rechaza en silencio con la entrega ya pintada (recibo
   mentiroso 1,6 s; el Muro re-nace — protegido, cosmético).
5. eJ re-mide en cada resize (thrash acotado, sin cambio visual).
6. Hallazgos P1 de auditoría NO corregidos aquí por diseño (necesitan
   decisión de producto o build del bundle): estado demo `eI` visible
   antes del primer push (GUERRERO/racha 12), resurrección de
   `webRecents` demo al reiniciar, listas demo como fallback de
   cajón/muro y USO DIRECTO en Horarios, tarjeta REENCENDIDO 100%
   fija, Liga falsa del canon sin nube, la peaje/peajeOpen horneadas
   (vestidas por r128), el camino `/flotante` del servidor de la casa
   (hoy sin consumidor) quedaría sin stub si algo lo cargara.

## 5 · Criterios de éxito del mandato §10 — estado honesto

| # | Criterio | Estado |
|---|---|---|
| 1 | YouTube muestra YouTube, no TikTok | **Código: contrato testeado** (r128 + stub nativo). Físico: CHECKLIST A1–A6 |
| 2 | La ventana desaparece al volver al launcher | **Código: la hoja sale sola + drop en onResume + drop endurecido** (A2–A3, F1–F5) |
| 3 | Home utilizable sin bloqueos | ídem A3 |
| 4 | El pase reaparece al reentrar a una restringida | intacto (A7, F-series) |
| 5 | El día deja de moverse | **r127+r128 POR FIN EMPAQUETADOS + cota sellada** (B1–B5) |
| 6 | Sin defectos nuevos en los flujos | 871 tests verdes (misma base +21), 0 errores analyze |
| 7 | Funcionalidades existentes no destruidas | tabla intacta de pases, monotónico, tregua del compartir, VPN excluida |
| 8 | Sin P0 conocidos | los 5 P0 de esta operación, cerrados en código |
| 9 | Tests reales documentados | §2 |
| 10 | Limitaciones físicas identificadas | CHECKLIST §J (ADB de 30 s) |

**No prometo compatibilidad universal:** los caminos OEM estrangulados
(MIUI/HyperOS tragándose eventos) tienen los cinturones descritos, y el
log ADB §J delatará cualquier residuo en tu dispositivo real.
