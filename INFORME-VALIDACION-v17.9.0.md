# INFORME DE VALIDACIÓN · v17.9.0 — OPERACIÓN CALIDAD MÁXIMA

Base: **v17.8.0** (todo su trabajo se conserva). Este informe documenta
lo ejecutado, lo medido y lo pendiente de verificación en teléfono.

---

## 1 · QUÉ SE HA ENTREGADO (por fase del mandato)

### FASE 1 · El día de Home estable — r130 «EL DÍA, UNA SOLA VOZ»
**Causa raíz (encontrada con laboratorio de píxeles, no a ciegas):**
el día tenía SEIS escritores peleando por él:

1. El formato del bundle Next.js: «Jueves, 10 diciembre» — **sin «de»**.
2. El telar: escribe el formato bueno («…de diciembre») pero **solo cada 15 s**.
   → El «de» aparecía y desaparecía (la denuncia literal del Director).
3. r82 «el sastre»: encogía la fuente del día **iterativamente** (22→18→15→…,
   releyendo su propia salida cada vez).
4. r89: en cada texto nuevo aplicaba `min(actual, 15)` — **encogía aunque cupiera**.
5. r123: sembraba tallas aprendidas con tope 15 px.
6. La piedra (v15.19.3): clavaba lo que veía (lo aprendido de los otros).

Y el pie del día cambiaba → la alianza de los pies (r87) re-anclaba la
columna del fuego → **la llama saltaba 3,9 px** (medido: −24,3 → −28,2).

**La cura:** una sola ley nueva (r130) que es la ÚNICA autoridad:
- El texto nace SIEMPRE con «de» — corregido en el microtask posterior al
  commit de React y ANTERIOR al paint (garantía de plataforma: los
  MutationObserver disparan antes del layout/paint del frame).
- La talla es determinista e idempotente: siempre calculada desde la talla
  de diseño (22 px), con margen de 6 px que deja a r82 desarmado por su
  propia condición (sólo actúa si el texto desborda — ya nunca desborda).
- Los sastres viejos (r89/r123) quedan desarmados plantando SUS PROPIAS
  guardas (`data-t89fecha`, `data-r123-fit`) antes de que despierten.
- La caché de tallas se purga cuando la webfont real termina de cargar.

**Resultado medido (Chromium 393×800, móvil, DPR 2):**

| Criterio del mandato | v17.7.2 (referencia) | v17.8.0 | v17.9.0 (r130) |
|---|---|---|---|
| «de» presente siempre | ✗ (desaparece hasta 15 s) | ✗ igual | **✓ 0/320 frames sin «de»** |
| Talla del día constante | ✗ 18→15 px al tick de 15 s | ✗ igual | **✓ 15 px fija** |
| Posición del día | ✗ salta con el texto | ✗ igual | **✓ cero saltos** |
| Abrir/cerrar hoja de pases | ✓ | ✓ | **✓** |
| Cambiar el número de fuego | ✗ el día re-encoge | ✗ igual | **✓** |
| Reconstruir la home | ✗ | ✗ | **✓** |
| Redimensionar ventana | — | — | **✓ re-mide una vez, 15 px, texto igual** |

Resto honesto: durante el arranque en frío existen **3 frames** (≈50 ms)
en los que la talla del día se acomoda mientras la webfont carga (comportamiento
estándar FOUT de toda web; en el teléfono parte lo cubre el velo de arranque).

### FASE 2 · El fuego de Home en su sitio
El fuego NUNCA se movía horizontalmente en el laboratorio (columna derecha
anclada por `space-between`, número congelado al peor caso «100» por r125/r129).
Lo que saltaba era **vertical** (3,9 px): la alianza de los pies siguiendo al
día que cambiaba de talla. Con el día quieto, la alianza ya no re-ancla.

**Medido v17.9.0:** llama en [268, −28,2] **constante** en arranque, cambios
de número (45→50→76→77→99→100), hoja de pases y cambio de voz. El número
crece 99→100 hacia la IZQUIERDA (dígito nuevo a la izquierda, centro del
dígito en 309,4 px — idéntico antes y después) — es el crecimiento legítimo
del cuentakilómetros, no un desplazamiento del conjunto.

### FASE 3 · La animación original de ganar fuego
**Hallazgo forense:** el motor de la animación del ZIP de referencia
(«MEJOR FUEGO 2», v17.6.2) es **byte a byte idéntico** al actual:
`ddp_odometer.dart` (rodillo tragaperras), `ddp_bonus_flight.dart` (vuelo
del +X), `vuelo_tour.dart` (Bézier del tour + curva easeOutQuint + luz de
impacto), `wall_resist_flight.dart`, hápticos y ceremonias — todo verificado
idéntico por diff.

**Lo que la mataba:** el vuelo necesita medir dónde está el número real
(`CasaZonas.medir` → dos lecturas estables). Con el día bailando (r82/r89/
r123 re-encogiendo), las dos lecturas NUNCA coincidían → el vuelo esperaba
hasta 16 relecturas (≈2,3 s) o aterrizaba en un blanco viejo («el +X no
llega al número»).

**Medido v17.9.0:** convergencia del blanco en **2 lecturas / 140 ms**,
incluso con un push de intensidad en plena medición (rect del dígito
[294, 111, 30, 34] idéntico en ambas lecturas). El +X vuelve a despegar
casi inmediato y aterriza en el número real.

**No necesité ningún ZIP adicional:** el ZIP de la animación buena era
«MEJOR FUEGO 2 del mundo mudial de verda la oficial esta increible.zip»
(v17.6.2, ya en mi poder) y el código estaba íntegro en v17.8.0.

### FASE 4 · La hoja de pases sin TikTok — r131 «LA HOJA SIN MENTIRAS»
**Causa raíz (byte a byte, offset 170153 del chunk):** el componente de la
hoja guarda la app elegida en `useState(null)` y la rellena desde la
selección pendiente dentro de un `useEffect` — que corre DESPUÉS del primer
paint. El primer frame pinta SIEMPRE el demo del bundle:
`N ? N.label.toUpperCase() : "TIKTOK"`. No es una carrera con el motor:
es el diseño interno del bundle compilado (intocable).

**La cura:** r131, el vestidor pre-paint: un MutationObserver reescribe los
cinco literales del demo («.pa-app», «.pa-entrega-kicker», «.peaje-cost»,
«.peaje-open-top», «.fb-app») en el mismo frame en que nacen. Nombre neutro
honrado («EL PASE» / «EL PEAJE») hasta que la verdad de React llega y lo
sustituye. Además cura una herida de r128: su parche OCULTABA (display:none)
el nombre demo, y cuando React escribía el nombre real, el display:none
quedaba pegado — el nombre verdadero moría escondido. Hoy el texto se VISTE,
no se esconde.

**Medido v17.9.0: 112 frames vigilados, 0 frames con «TIKTOK».**

**Rendimiento de la hoja (medido):** monta en **16 ms**, con **0 tareas
largas (>50 ms)** durante su entrada. La lentitud percibida era el flash del
demo y su coreografía de salidas (r129/r128 re-escaneando), no el cómputo.
La animación de entrada (pa-row-in, 0,48 s escalonada) es diseño del bundle.

### FASE 5 · El Monje y las notificaciones (auditoría honesta)
Qué hace HOY el Monje: activa el **DND del sistema** (filtro
INTERRUPTION_FILTER_PRIORITY) con el permiso especial «No molestar»
(ACCESS_NOTIFICATION_POLICY) que el usuario debe conceder en Ajustes.
Al salir, restaura el filtro que el usuario tenía (no fuerza «todo»).

Qué consigue REALMENTE (verificado contra la documentación de Android):
- **SÍ** calla sonidos, vibraciones y avisos emergentes (heads-up) de las
  apps no prioritarias durante el bloque.
- **SÍ** respeta las excepciones del usuario (llamadas de contactos,
  repetidas, alarmas) — configuradas por el usuario en Ajustes.
- **NO** retira las notificaciones ya presentes ni impide que lleguen al
  panel: en modo «solo prioridad» las notificaciones **siguen apareciendo
  en el panel, silenciosas** (comportamiento de Android, no un fallo).
- **NO** hay bloqueo por app (eso requeriría NotificationListenerService,
  no implementado, y con permiso especial del usuario; y solo quitaría
  SUS notificaciones del panel).
- **NOTIFICACIONES DEL PROPIO SISTEMA** (batería, USB): Android no permite
  a una app de terceros suprimirlas; el DND las silencia solo si el usuario
  las marcó como no prioritarias.

**Defecto real encontrado y corado:** si el proceso moría en plena sesión
del Monje, el DND quedaba encendido **para siempre** y el filtro original
del usuario se perdía (era una variable volátil). Hoy:
- el filtro previo viaja a disco (SharedPreferences «fuego_dnd»),
- al arrancar la app sin sesión viva del Monje, el nativo restaura el
  filtro del usuario y desarma la marca («dndRestaurarSiHuerfano»),
- con el Monje vivo no se toca nada (su propia salida restaura).

### FASE 8 · Navegante (revisión + corrección segura)
El ciclo de vida de sus DOS WebViews es correcto y sigue la práctica
oficial: `onPause` pausa timers + persiste cookies (flush), `onResume`
despierta, `onDestroy` destruye ambas WebViews y desarma el vigía, y
`onRenderProcessGone` retira y destruye la capa real si el render muere.

**Defecto real corregido:** el vigía del pase web estaba **triplicado**
(parche apilado por copy-paste): el mismo bloque se armaba y desarmaba
tres veces por cada página cargada. Dejado en una sola verdad.

**Plan de interfaz (FASE 8, para fase posterior):** la UI del Navegante
(BRASAS) ya es un componente web LOCAL (servido por la casa en
127.0.0.1 — no una página remota). Una migración a Compose es posible sin
romper nada porque la separación ya existe; ver el informe de arquitectura.

---

## 2 · AUDITORÍA ADVERSARIAL DE MIS PROPIOS CAMBIOS

- **r130 vs r82 (riesgo de ping-pong):** la primera versión de r130 encogía
  al límite y r82 re-encogía en bucle (la página se colgó en el banco).
  Detectado por contador de mutaciones; curado con el margen de 6 px que
  deja la condición de r82 falsa para siempre. Verificado: 117 mutaciones
  en 3 s = idéntico al baseline sin r130.
- **r130 techo de salud:** la versión inicial agotaba su tope de correcciones
  en un día largo de uso. Ahora el tope (4000) renace con cada sesión
  visible; un bucle loco sigue frenándose solo.
- **r131 vs r128:** los dos visten los mismos literales; ambos son
  idempotentes (solo tocan texto «TIKTOK») y r131 corre primero (pre-paint),
  así que r128 ya no encuentra nada — sin conflicto.
- **DND huérfano:** revisada la restauración con permiso revocado (limpia
  la marca y no insiste), con filtro no guardado (vuelve a «todo»), y con
  el Monje vivo al arrancar (no toca nada).
- **Los 12 tests que fallaban ANTES de mis cambios siguen fallando igual**
  (mismos nombres): cero regresiones nuevas. Mis 2 fallos iniciales
  (asunciones equivocadas sobre el telar/epoch) corregidos en el banco.

---

## 3 · VALIDACIÓN EJECUTADA (real, sin omisiones)

| Prueba | Resultado |
|---|---|
| `flutter pub get` | **OK** (dependencias sin cambios) |
| `flutter analyze` | **0 errores · 135 warnings+infos** (idéntico al baseline v17.8.0; ningún issue nuevo en mis archivos) |
| `flutter test` | **987 tests · 975 pasan · 12 fallan** — exactamente los 12 del baseline documentados (botón SIM retirado en v17.6.0 ×7 + literales evolucionados ×5). Cero nuevos, cero omitidos, cero saltados |
| Banco nuevo `calidad_maxima_v1790_test.dart` | **19/19 VERDES** |
| Chequeo estático Kotlin (llaves/estructura) | MainActivity ✓ · NaveganteActivity ✓ |
| Laboratorio web (Chromium 393×800, DPR 2) | 619 muestras de geometría · 323-331 frames rAF · 0 errores · evidencia en INFORME-RENDIMIENTO-v17.9.0.md |
| Integridad del bundle | chunk r85 = 360.370 bytes (intacto, no tocado — test que lo clava) |
| Manifiesto / MethodChannels | auditados: 0 NotificationListenerService (coherente con el diseño) |

**COMPILACIÓN ANDROID: NO EJECUTADA** (prohibida por el Director —
se compila desde su ordenador con COMANDOS-BUILD.md).

---

## 4 · ESTADO DE CADA PROBLEMA

| Problema | Estado |
|---|---|
| El día pierde el «de» / cambia de tamaño / se mueve | **CORREGIDO, PERO PENDIENTE DE COMPROBACIÓN EN TELÉFONO** (verificado en laboratorio web) |
| La llama/contador saltan al cambiar el fuego | **CORREGIDO, PERO PENDIENTE DE COMPROBACIÓN EN TELÉFONO** |
| Animación de ganar fuego casi desaparecida | **CORREGIDO, PERO PENDIENTE DE COMPROBACIÓN EN TELÉFONO** (motor íntegro + blanco converge en 140 ms) |
| Flash de «TikTok» en la hoja de pases | **CORREGIDO, PERO PENDIENTE DE COMPROBACIÓN EN TELÉFONO** (0 frames en laboratorio) |
| DND huérfano si el proceso muere en el Monje | **CORREGIDO, PERO PENDIENTE DE COMPROBACIÓN EN TELÉFONO** |
| Vigía del pase web triplicado en el Navegante | **CORREGIDO, PERO PENDIENTE DE COMPROBACIÓN EN TELÉFONO** |
| Notificaciones que «aparecen igual» en el panel | **NO RESUELTO — limitación de Android** (el DND silencia interrupciones; el panel conserva las notificaciones silenciosas). Ver auditoría Monje. |
| Retirar notificaciones de apps concretas del panel | **NO IMPLEMENTADO — requiere NotificationListenerService** + permiso especial del usuario; decisión de producto pendiente del Director |
| 12 tests históricos que fallan desde ≤ v17.6 | **NO RESUELTO** (baseline documentado; no se han tocado por mandato de no parchear de más) |
| 3 frames de asentamiento de la webfont al arranque | **NO RESUELTO — FOUT estándar de la web**, cubierto en parte por el velo de arranque |

---

## 5 · QUÉ NECESITO DEL DIRECTOR (nada más)

Nada de material: los ZIPs entregados eran suficientes y se usaron los dos.
Solo queda la **comprobación en su teléfono** (CHECKLIST-TELEFONO.md, §K):
compilar, probar el día, el fuego, la animación, la hoja de pases y el
Monje. Si algo no cuadra, el diagnóstico de la casa (anillo CrashGuard +
diag del telar) ya viaja con esta versión.
