# INFORME · OPERACIÓN BLINDAJE TOTAL — DOPAMINE DETOX PHONE v17.7.0

> Entrega de la intervención completa. Base: v17.6.2 («la que
> compila»). Referencia de sólo lectura: FUEGO-FUENTE-v15.7.0-EDITABLE.
> Protocolo y decisiones: `PROMPT-OPERATIVO-AGENTE.md`.
> Validación ejecutada (cifras reales): `INFORME-VALIDACION.md`.

---

## 1 · TABLA DE HALLAZGOS (forense, con causa raíz y cura)

| # | Hallazgo | Archivo | Evidencia | Gravedad | Cura v17.7 |
|---|---|---|---|---|---|
| H1 | Al compartir desde la carta, el Muro bloquea INMEDIATAMENTE la app elegida como destino | PaseFlotante.kt (shareText) → MuroService.guardEnemy | ACTION_SEND abre el chooser; al elegir p.ej. WhatsApp (restringida), RESUMED→guardEnemy→carta encima del flujo de compartir | **P0** | TREGUA DEL COMPARTIR: 30 s exactos, monotónica, idempotente, nace sólo del gesto (§3) |
| H2 | El pase podía «vencer» por un salto de reloj de pared (NTP/hora) → expulsión anticipada con la cuenta atrás viva | FireState.isPassStillValid (sólo currentTimeMillis) + fire_service.startPassTimer (pared) | alarma 7779 monotónica vs validez de pared: divergencia real | **P0** | cuenta MONOTÓNICA del pase (anclas elapsedRealtime, pared como respaldo) + timer Dart consulta al nativo antes de expulsar |
| H3 | Sora: el día se volvía NEGRITA (r89 fuerza w500 !important) | web85/_r89/r89.css:216-217 | Sora Medium 14px MAYÚSCULAS = negrita visual | P1 | r127: `.font-sora .home-date{w300!important}` — quirúrgico (las otras voces intactas) |
| H4 | Sora: el reloj «crecía» (+13 % alto, +35 % ancho a igual px) y desbordaba su columna congelada | métricas TTF reales (cap 73 % vs 71,1/64,3 %) + r125 guard «ya clavada» | col congelada con la voz anterior | P1 | r127: 86px (paridad visual 62,8≈62,6px) + liberación/re-clavado por voz |
| H5 | El día saltaba al cambiar tipografía (cachés sin voz en la clave) | casa_server.dart (fuego.fechaFS\|ancho\|texto), r87 (__r87fechaCache/Cap) | el tamaño aprendido con una fuente se aplicaba a la siguiente | P1 | clave con voz + purga de las viejas al cambiar (r127) |
| H6 | El menú del Navegante se cerraba al arrastrar su contenido (scroll secuestrado) | NaveganteActivity GESTOS_JS v17.6.0 | heurística cazaba al Menú (clase/posición), agarre 120px/25 %, umbral 90px | P1 | nv-scroll excluido; agarre = asa real (≤52px/13 %) + scrollTop===0 |
| H7 | Cerrar el menú por gesto RETROCEDÍA la página | ftCerrar() puerta 1: __brasasBack() | navegación desde un dismiss de UI | P1 | puerta de navegación ELIMINADA; puertas progresivas |
| H8 | ATRÁS con el Menú abierto no lo cerraba (retrocedía/salía y el panel quedaba encima) | onBackPressed | orden de deshacer | P1 | paso cero: el panel se cierra primero (async, sin bloquear hilo) |
| H9 | VPN en la primera versión publicable | EscudoVpnService.kt + manifest + rutas UI | mandato §9 | P1 | exclusión REAL completa (backup_vpn/, manifest, flag, BootReceiver, BRASAS) — ver §7 |
| H10 | TOCTOU del bolsillo en la concesión de la carta | ConcesionTranquila.conceder (sin re-check) | la carta nació con pases que ya se gastaron | P2 | re-check en el gesto; RECHAZO sin sobreventa |
| H11 | Doppelpass incompleto en la home de favoritos | home_screen.dart:631 (sólo Dart) | concesión nativa + drain frío → doble cobro | P2 | unión Dart ∪ nativo (las 4 superficies) |
| H12 | Rollover diario no empujaba el bolsillo al nativo | fire_service._ensureDailyCounters | carta con el bolsillo de ayer | P2 | push en el rollover |
| H13 | Entrada del peaje duplicable (dos instancias) | onPeajeTriggered sin guard por pkg | −10 doble | P2 | guard por app+día persistido |
| H14 | Topes de fricción/monje superables en ventanas de carrera | fire_service (guards antes de sumar; camino muerto sin tope) | 5+5+5=15>12 | P2 | clamp al hueco restante en los 3 caminos |
| H15 | Poda del libro del guardián con aritmética de 24 h (DST) | MuroService.podarLibroGuardian | el día del cambio de hora borraba el día que cierra | P2 | «ayer» por calendario (mismo corte 04:00) |
| H16 | Drains at-most-once (apply sin fsync) | FireState drains | kill tras drain = cola revivida | P3 | commit() síncrono |
| H17 | Opacidad negativa en el drag del menú de enlaces | menuEnlace (1-dy/220 sin clamp) | valores inválidos | P3 | clamp [0,1] y translate ≤220 |
| H18 | Scroll del cajón repinta la casa debajo | app_drawer (sin RepaintBoundary) | coste por frame en primer swipe | P3 | RepaintBoundary en el scroll del cajón |

Hallazgos documentados SIN cambio de código en esta entrega (riesgo
backend/infraestructura, ver §9): idempotencia de la Liga depende del
SQL v7 no desplegado (L1/L2); pérdida silenciosa del techo de la cola
offline (L3); testigo que acredita minutos sin libro (L16 — la
corrección exacta exige tocar WitnessService y el corte de racha:
recomendado para la siguiente iteración con pruebas en dispositivo).

## 2 · EL SISTEMA DEL PASE FLOTANTE (P0) — cómo funciona HOY

Mecanismo verificado en código (ambas versiones adjuntas lo comparten
— mismo linaje v15.6; no había una versión «más fiable» que rescatar):

- **MuroService** (FGS `specialUse`, notificación viva tipo consola):
  tick de 1 s; lectura dual de UsageStats (queryEvents con re-barrido
  de 30 s + lastTimeUsed cada 5 ticks); USER_TOUCH como «ojo
  verdadero»; trampa split-screen LRU; firma PiP
  (PAUSED-sin-STOPPED → asedio); purga al vencer el pase.
- **PaseFlotante**: LA CARTA = WebView .85 servida de los assets del
  APK (`appassets.androidplatform.net/flotante`), ventana
  `TYPE_APPLICATION_OVERLAY` al 86 % del ancho, dim 0,45; **ANCLA**:
  ventana pre-añadida en primer plano (onResume) que la carta ENCIENDE
  (updateViewLayout es legal siempre; MIUI sólo filtra el addView en
  2º plano); **CENTINELA**: 1 px, alfa 0,02, WATCH_OUTSIDE_TOUCH →
  cada toque en cualquier app = tick instantáneo (y el proceso queda
  perceptible: ni cached-freezer ni MIUI SmartPower lo congelan).
- **FireState**: única fuente de verdad en disco (pase+alcance+meta,
  bolsillo, enemigas, peaje, treguas, colas de contabilidad).
- **Autoridad.juzgar**: veredicto único por encuentro.

### 2.1 Máquina de estados del pase (real, como vive en el código)

```
FUEGO_INACTIVO (sin enemigas armadas)
  └─[Dart sincroniza blocklist]→ FUEGO_ACTIVO (enemigas + muro vivo)
       └─[tick 1 s + centinela + re-barrido]→ MONITORIZACION_ACTIVA
            ├─ fg neutro (launcher/otra) → APLICACION_NEUTRA (nada)
            ├─ fg enemigo + pase que CUBRE → PASE_EN_CURSO
            │     ├─ vence (monotónico) → [purga] → FUEGO_ACTIVO
            │     └─ sale a neutra → MONITORIZACION_ACTIVA
            ├─ fg enemigo + pase que NO cubre → EXPULSA_NO_CUBIERTO
            ├─ fg enemigo + sin pase + bolsillo → PASE_VISIBLE (carta)
            │     ├─ resolve("pass:N") → concede → PASE_EN_CURSO
            │     ├─ resolve("home")  → casa (+batalla de fricción)
            │     └─ resolve("silence") → casa (sin premio)
            ├─ fg enemigo + sin pase + bolsillo vacío → PUERTA DEL
            │     4º INTENTO (peaje directo / guía al cajón)
            └─ [gesto COMPARTIR en la carta] → SHARE_GRACE (30 s
                  monotónicos: carta calla, asedios depuestos; al
                  vencer → re-evaluación del primer plano real)
```

Transiciones de vida del servicio: proceso muerto →
AlarmManager revivía (watchdog 10 min, boot, MY_PACKAGE_REPLACED) →
attach() restaura el núcleo de disco → RECUPERACION; sin permiso de
uso/overlay → SERVICIO_NO_DISPONIBLE con AVISOS de salud que hablan
(nunca silencio) y degradación honesta (expulsión dura sin overlay).

### 2.2 Máquina de estados de la tregua del compartir (30 s)

```
SIN_TREGUA ──[gesto: shareText/sharePng (3 funnels, sólo usuario)]──▶
  SHARE_GRACE(id++, deadline=elapsedRealtime+30.000)
    ├─ share repetido durante la tregua ──▶ MISMA sesión (idempotente)
    ├─ pase vence durante la tregua ──▶ purga DIFERIDA (no perdida)
    ├─ tick con deadline vencida ──▶ RE-EVALUACIÓN:
    │     fg enemigo → guardEnemy (la carta nace)
    │     fg neutro  → nada (sin pancarta fantasma)
    │     ──────────────▶ SIN_TREGUA
    └─ proceso muere ──▶ restaurada de disco si queda vida
         (≤35 s de pared y coherencia de arranque; si no: muerta)
Anti-bucle por construcción: la carta NUNCA llama a share; el share
sólo nace del dedo del usuario. Un reintento no reinicia la cuenta.
```

## 3 · TREGUA DEL COMPARTIR — decisiones de diseño (mandato §3)

- **30 s EXACTOS** (`FireState.TREGUA_SHARE_MS = 30_000L`), reloj
  `SystemClock.elapsedRealtime()` — inmune a NTP/hora del sistema.
- **Idempotencia**: `iniciarTreguaShare()` devuelve la sesión viva.
- **El usuario tarda en elegir / cambia de destino**: cubierto — la
  tregua es un estado GLOBAL del guardián (no por app): cualquier
  restringida usada como destino queda libre durante la ventana.
- **Cierra el Sharesheet sin compartir**: al volver a neutra, nada;
  al vencer, la re-evaluación juzga el presente.
- **El temporizador termina con el Sharesheet abierto**: el chooser
  del sistema es neutro (no dispara la carta); al elegir una
  restringida DESPUÉS del vencimiento, la carta aparece (tregua real,
  no infinita — como ordenó el Director).
- **Proceso interrumpido**: persistida; restaurada sólo si le queda
  vida real (≤35 s de pared + coherencia de arranque anti-reboot).
- **Sin bucles**: la carta reaparece por el Muro (re-evaluación),
  jamás por una nueva acción de compartir.

## 4 · EXPULSIÓN ANTES DE TIEMPO — causa raíz y cura

Causa raíz (H2): el pase vivía en reloj de pared (epoch) y el timer
de Dart medía con pared — un salto de NTP/hora «vencía» el pase al
instante, con la alarma monotónica (7779) aún a futuro. La cuenta
visible y la expulsión real divergían → el usuario salía «antes de
tiempo».

Cura (tres capas):
1. **FireState**: anclas monotónicas (anchor+deadline) con la pared de
   respaldo entre arranques; `isPassStillValid`/`peekPassActive`
   obedecen al monotónico.
2. **Canal `passRemainingMs`**: el timer de Dart, en su «vencimiento»
   de pared, pregunta al nativo; si queda tiempo real > 1,5 s, se
   RE-ARMA con la verdad y NO expulsa.
3. **La concesión sigue naciendo monotónica** (alarma 7779, siempre
   lo fue) y ahora la validez también.

Nota honesta: NO se cambió ninguna duración de cuenta atrás (mandato
§4: «No cambies la duración para disimular»).

## 5 · RENDIMIENTO — PRIMEROS SWIPES (mandato §5)

Estado verificado (estático + auditoría):
- Cajón: `ListView.builder`/`SliverChildBuilderDelegate` (listas
  perezosas ✓), iconos `Image.memory` con `cacheWidth:40` y
  `gaplessPlayback` ✓. **NUEVO**: `RepaintBoundary` aísla el
  repintado del scroll (H18) — el swipe no repinta la casa-WebView
  debajo.
- Home: es la CASA WEB (WebView). El precalentamiento vivo: la casa
  nace con el arranque de la app (no hay WebView fría en el primer
  swipe real), la carta .85 se precalienta desde MainActivity
  («la segunda tentación nace en milisegundos»), Impeller está
  DESACTIVADO a propósito (regresión documentada con TextureViews —
  decisión vigente, no se toca).
- Liga: pre-carga (LigaCache.warm tras 600 ms) + el pager vivo
  (Transform + Offstage, sin impuestos de opacidad) — contratos
  heredados verificados verdes.
- Lo que NO puedo afirmar: números de fps/latencia medidos (sin
  dispositivo). Metodología Profile para el Director (en
  CHECKLIST-TELEFONO.md §Rendimiento): modo Profile (nunca Debug),
  DevTools Performance, comparar primeros 3 swipes vs siguientes,
  Baseline Profiles si se quiere techo (codelab oficial citado en
  PROMPT-OPERATIVO).

## 6 · VPN — EXCLUSIÓN REAL (mandato §9) — resumen

Verificado estáticamente (tests de contrato + procedimiento AAB en
`backup_vpn/README-RECUPERACION-VPN.md`):
- EscudoVpnService.kt + EscudoDns.kt: **fuera de los source sets**
  (backup_vpn/, con guía de recuperación de 6 pasos + revisión de la
  política de Play ANTES de volver).
- Manifest: **sin servicio, sin BIND_VPN_SERVICE** (el resto intacto:
  Muro, receivers, alarmas, HOME role).
- MainActivity: canal `fuego/escudo` responde la verdad sin excepciones
  (`disponible:false` / `no-disponible` / permiso=false).
- BootReceiver: sin renacimiento VPN; el watchdog del Muro sigue.
- Flutter: `enableVpnFeature=false` (feature_flags.dart) — sin botones
  ni ajustes ni rutas (casa, puente, settings legacy).
- BRASAS: la fila «El Escudo de Red» se oculta (ESCUDO_OFF_JS).
- El MotorDeDominios (DomainRules/EscudoEstado) SIGUE — es el motor
  de los pases web del Navegante, no la VPN.
- La ausencia en fuente NO prueba la ausencia en el AAB: el README
  trae el procedimiento reproducible (aapt2 dump + strings del dex).

## 7 · COMPATIBILIDAD ANDROID/OEM (matriz honesta)

| Función | Por diseño | Depende de permiso | Depende del OEM | No garantizable |
|---|---|---|---|---|
| Carta .85 sobre apps enemigas | ✓ (overlay + ancla pre-añadida) | SYSTEM_ALERT_WINDOW | MIUI/HyperOS: el addView en 2º plano (por eso el ANCLA nace en primer plano) | — |
| Detección de entrada a restringida | tick 1 s + centinela (toque instantáneo) + re-barrido 30 s | PACKAGE_USAGE_STATS | flush perezoso de eventos (mitigado) | latencia sub-segundo en RECIENTES de ciertos OEM (issue Google 309104474) |
| Expulsión al vencer | alarma exacta 7779 + purga del tick + respaldo Dart | SCHEDULE_EXACT_ALARM (14+ pide ajuste una vez) | OEM que ignore alarmas exactas | — |
| Supervivencia del guardián | watchdog 10 min + boot + MY_PACKAGE_REPLACED + libro del guardián | — | gestores de batería agresivos | congelaciones pese a todo (mitigado por centinela perceptible) |
| PiP de YouTube/Twitch | firma PAUSED-sin-STOP + asedio + purga | — | que el OEM honre killBackgroundProcesses | PiP sobre capas del sistema |
| Doze / App Standby | el Muro NO sondea con pantalla off (cero coste en reposo); FGS specialUse + notificación | — | — | — |
| Android 12+ untrusted touch | la carta es táctil por diseño (decide); el centinela 1px NOT_TOUCH_MODAL | — | — | — |
| Android 15 (FGS desde 2º plano) | el FGS ya vive (no dependemos del arranque en frío en 2º plano); exención SAW+ventana visible documentada | — | — | — |
| Split-screen / multiventana | LRU de RESUMED (12 s) + barrido por app | PACKAGE_USAGE_STATS | ambos RESUMED visibles | distinguir foco vs visibilidad en algunos OEM |
| Tregua del compartir | 30 s monotónicos, global al guardián | — | — | — |

Recomendación de onboarding (ya vive el flujo de evidencia): pedir
batería «sin restricciones» SÓLO con evidencia de muertes del
guardián (≥2 en 7 días, OEM agresivo, máx. 1 vez/7 días) — la
fricción se paga sólo cuando el problema es real.

## 8 · QUÉ NO SE HA PODIDO VERIFICAR AQUÍ (honestidad)

1. `flutter analyze` y `flutter test` completo (26 suites reales) —
   sin SDK de Flutter en el sandbox (2,1 GB libres). Sustituido por
   parseo completo + 503 tests de contrato ejecutados (INFORME-
   VALIDACION.md). **Ejecútalos tú antes de compilar.**
2. Compilación Android (prohibida por mandato).
3. Comportamientos de overlay/Doze/OEM/PiP/gestos EN EL TELÉFONO.
4. El vídeo adjunto corresponde a una build más moderna que ambos
   ZIP (contiene «TU MEDIDA» y «PASES · 3 AL DÍA», literales que NO
   existen en ninguno): la entrega parte de v17.6.2 — esas dos
   piezas concretas del vídeo (un teaser desactivado y una cabecera
   distinta de la hoja) NO viajan en esta candidata. Si tu build
   del teléfono las incluye por otro camino, dímelo y las portamos.
5. Rendimiento en fps (sin dispositivo): sólo auditoría estática +
   metodología.

## 9 · PRÓXIMA ITERACIÓN (recomendado, no bloqueante)

- Desplegar el SQL v7 de la Liga (dedupe por op_id en el SERVIDOR) —
  el cliente ya es idempotente; sin el despliegue, un reintento tras
  timeout puede sumar dos veces (hallazgo L1/L2 del auditor).
- WitnessService: que el libro del guardián sea LÍMITE además de
  máximo (L16) — exige pruebas de racha en dispositivo.
- Techo de la cola offline de la Liga: exponer la pérdida en UI (L3).
- Baseline Profiles + Macrobenchmark cuando haya pipeline de build.

Archivos de la entrega: REGISTRO-CAMBIOS-v17.7.txt (detalle completo
por archivo) · INFORME-VALIDACION.md · CHECKLIST-TELEFONO.md ·
COMANDOS-BUILD.md · docs-v17/visual/ (evidencia Sora).
