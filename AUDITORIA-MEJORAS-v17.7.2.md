# AUDITORÍA INTEGRAL · v17.7.2 — hallazgos, causa raíz y destino

Cuatro ojos independientes sobre el proyecto: (1) ventanas nativas
[MuroService/PaseFlotante/AtardecerOverlay/Sangre/MainActivity],
(2) economía del pase Dart↔nativo↔web, (3) bundles web .85
(literales demo/fallback), (4) revisión adversarial de las propias
curas de esta entrega. Severidad P0–P3. Estado: CERRADO (corregido y
testeado aquí) · PENDIENTE (necesita decisión de producto o build del
bundle — documentado, no roto).

## P0 — CERRADOS EN v17.7.2

| # | Hallazgo (causa raíz) | Lugar | Estado |
|---|---|---|---|
| P0-1 | La hoja de dosis NUNCA volvía a Home si la app abría (`eq(pkg)\|\|fallback` cortocircuitaba `nav('home')`) → el launcher quedaba bloqueado por su propia hoja con el recibo «TIKTOK · N MIN» | r85.js (bundle, vista `passes`) | **CERRADO** — ley r128: salida automática por el camino propio del bundle (2,4 s) + toast mentiroso callado |
| P0-2 | 7 literales «TIKTOK» hardcodeados (recibo ×2, pa-app, peaje ×2, esqueleto, kicker) + fallback demo `{label:"TIKTOK"}` de /flotante sin puente (con cobro demo en localStorage y botones muertos) | r85.js + d6726f94.js | **CERRADO** — r128 viste la verdad + stub nativo con label real del PackageManager y canal de rescate `__fuego_*` |
| P0-3 | EL DÍA QUE NUNCA VIAJÓ: `_r127` (fix del día de v17.7.0) NO estaba declarado en pubspec.yaml → servido como 404 → nunca corrió en el teléfono | pubspec.yaml | **CERRADO** — `_r127`+`_r128` declarados; verificación de v17.7.0 se hizo sobre el FUENTE, no el APK: documentado |
| P0-4 | La tregua otorgaba un pase nativo universal de 12,5 DÍAS (`5*60*60` interpretado en MINUTOS) | casa_viva_screen / app_drawer / home_screen | **CERRADO** — el pase dura el banco restante: `ceil(ms/60000).clamp(1,60)` |
| P0-5 | La dosis premium «a tu medida» (1–30 min) salía GRATIS: la web cobraba la interpolación `ek()` pero Dart devolvía `passCost=-1` y `onPassUsed` abortaba el cobro (app abierta igual, repetible, sin contadores) | fire_economy.dart | **CERRADO** — `passCost` interpola con la MISMA ley que la web (paridad verificada, 30 valores) |
| P0-6 | Cobro sin entrega: si `grantPassAndOpen` fallaba tras el cobro, nadie reembolsaba (y el pase armado quedaba zombi) | casa_estado.dart / fire_service.dart | **CERRADO** — `refundPass` devuelve el fuego Y desmonta el pase (timer+alarma+nativo) |
| P0-7 | Bucle de la carta fantasma sobre el launcher: el «uso fantasma» del refresh-on-kill del OEM cruzaba el crossCheck y re-levantaba la carta en bucle | MuroService.crossCheck / PaseFlotante.resolverSalida | **CERRADO** — `sellarEnemigo` tras cada kill (3 s de gracia; vía primaria EV_RESUMED intacta) |

## P1 — CERRADOS EN v17.7.2

| # | Hallazgo | Lugar | Estado |
|---|---|---|---|
| P1-1 | El día encogía su fuente contra la cota global `__r87fechaCap` (cada texto/re-medida lo re-ajustaba) | r85.js (eJ) | **CERRADO** — r128 sella la cota a ∞ (getter constante) + line-height/nowrap anclados |
| P1-2 | Retirada de la carta al pulsar Home con un ÚNICO punto de fallo (EV_RESUMED del Faro; OEM estrangulado = 15–19 s de dim + zona muerta) | MainActivity.onResume | **CERRADO** — onResume retira la carta (+ cancelReflejo) |
| P1-3 | drop() del ancla tragaba la excepción de updateViewLayout → dim 0.45 + 430 dp de zona táctil muerta PARA SIEMPRE sobre el launcher (view=null cerraba toda reparación) | PaseFlotante.drop | **CERRADO** — rescate con removeView + baja del ancla (se re-arma en el mismo onResume) + log del doble fallo |
| P1-4 | Sobreventa TOCTOU de la carta .85: `concederPase` no re-validaba el bolsillo en el toque | PaseFlotante.concederPase | **CERRADO** — mismo guard que ConcesionTranquila |
| P1-5 | La puerta del peaje sin la unión DoppelPass (un pase concedido por la CARTA no la abría libre: −10 injusto) y sin tregua (toque muerto) | casa_bridge._peaje | **CERRADO** — Dart ∪ nativo + tregua con banco otorgado EN la puerta |
| P1-6 | show() a medias dejaba `webEnVuelo=true` sin carta (`estaViva()` mentía al gate del Navegante) | PaseFlotante.show | **CERRADO** — el catch resetea el vuelo y el TTL |
| P1-7 | La regla adversarial: la salida automática de la hoja (r128) pagaría la «ruleta del alma» del telar (premio por una decisión que el usuario no tomó) | __telar.js | **CERRADO** — clicks sintéticos (`isTrusted===false`) no pagan |
| P1-8 | El reembolso sin desmontaje (hallazgo de la revisión adversarial sobre la cura de P0-6): pase zombi universal tras reembolsar | fire_service.refundPass | **CERRADO** — cancelPassTimer + setPassActive(false) |
| P1-9 | La tregua de `_peaje` delegaba en `_launch` (sin rama de tregua → «necesita-pase»: toque MUERTO con velo de error) | casa_bridge._peaje | **CERRADO** — banco otorgado directamente |

## P2 — ACOTADOS Y DOCUMENTADOS (pendientes de decisión/producto)

1. **El pase de la tregua sobrevive al interruptor** (≤60 min; antes
   12,5 días). Matarlo al apagar exige rediseñar la vida del
   pase-tregua: decisión del Director.
2. **El estado demo `eI`** (GUERRERO, racha 12, fuego 50, 2/3 pases)
   es visible hasta el primer push del motor (arranque frío lento).
3. **`webRecents` demo resucita al reiniciar** (la hidratación del
   store descarta los reales guardados en r39) — la ROSA muestra las
   3 búsquedas falsas.
4. **Listas demo como fallback** del cajón (32 apps) y del muro (12),
   y **uso DIRECTO** en el editor de HORARIOS (amurallas apps que no
   tienes; las tuyas no aparecen).
5. **Tarjeta REENCENDIDO 100% horneada** («TU RACHA DE 12 DÍAS…»).
6. **La Liga del canon sin nube** muestra competidores SIM (así lo
   documenta el propio canon; con Supabase configurada, la nube manda).
7. **El `/flotante` del servidor de la casa** (hoy sin consumidor)
   quedaría sin stub si algo lo cargara (el nativo usa appassets).
8. `sellarEnemigo` enmascara ≤3 s las vías secundarias (crossCheck/
   USER_TOUCH); primaria intacta; auto-curado a los 3 s.
9. El stub congela `cardData()` al instante del serve (pushes
   refrescan; lecturas secundarias van un latido atrás).
10. `concederPase` rechaza en silencio con la entrega pintada (recibo
    mentiroso 1,6 s; el Muro re-nace: protegido, cosmético).
11. Peaje/peajeOpen in-bundle horneadas («TIKTOK · −10 FUEGO»):
    vestidas por r128 con neutros; el nombre real requiere pasar el
    estado al bundle (build del .85).
12. La compra web con fuego insuficiente no se bloquea en la hoja
    (el clamp nativo la deja en 1: preexistente, acotado al coste).
13. ~25 `setInterval` perpetuos de las leyes rNN + telar (la
    arquitectura «leyes»: baratos individualmente, ejército en
    conjunto — vigilancia de rendimiento recomendada en Profile).
14. SangreOverlay puede reportar «en pantalla» sin ventana hasta ~30 s
    (estado/ventana desincronizados en un catch del muteo).

## P3 — registro

- Sellos «GUERRERO · DESDE 12/03» con fecha fija en LA SEMANA;
  pago del monje «de oído» si el motor calla >900 ms (tabla local);
  previews 23:14/LUNES 15 SEPT latentes (rama muerta si `useNow`
  fallara); toggles PREMIUM·DEMO etiquetados (intencionales).

## Lo verificado CORRECTO (sin acción)

Ciclo completo de AtardecerOverlay (TTL por generación en todos los
caminos, NOT_TOUCHABLE: jamás bloquea toques); idempotencia de
drop()/show() en el hilo principal; barrido PiP con doctrina
1-carta/min; tregua del compartir (v17.7, intacta); pases monotónicos
(v17.7, intactos — test propio en verde); economía de tabla intacta
(2→2 · 5→5 · 10→12 · 15→20, tests de pin en verde); exclusión VPN
(manifest limpio, flag false, tests en verde); peaje sin doble cobro
(consumePeajeExit atómico); la casa web es «teatro» en economía (el
motor re-impone la verdad — sin doble cobro web+Dart).
