# DOPAMINE DETOX PHONE · FUENTE v16.1.3 «LA ATALAYA»
### FASE 3 — Consolidación integral · SIN compilar, SIN APK (prohibida)

**Base:** v16.1.2 «EL BALUARTE». **Método:** inventario (ZIP≡copia, SHA-256, 9 commits) → 5 auditorías independientes → correcciones P0→P3 → tests de contrato → informe. **Copia:** `work/fuego-16.1.3` (git; `git diff ec07f1a HEAD` = fase 3).

---

## 1 · ETAPA A · MAPA FUNCIONAL (resumen)

| Capa | Módulos clave |
|---|---|
| **Núcleo Dart** | `fire_service.dart` (economía: pases/peaje/racha/tregua/monje), `fire_economy.dart`, `fire_vault.dart` (persistencia), `crash_guard_service.dart` |
| **Casa web** | `casa_viva_screen.dart` + `casa_bridge.dart` (puente JS) + `casa_server.dart` (assets/reader) + chunks web85/brasas (UI real) |
| **Pantallas** | peaje_screen (respiración/puerta/minuto), liga_screen+ligareal (Liga/escudos), permissions_gate, premium_umbral, monk_mode, app_drawer (huérfano), home_screen (huérfano) |
| **Nativo Kotlin** | MainActivity (canales: dopamine/peaje_alarm/share/notario), MuroService (FGS: UsageEvents+guardEnemy), FireState (estado nativo persistente), PaseFlotante (carta), SangreOverlay (Prórroga de Sangre), PeajeAlarmReceiver (7777/7778), PeajeDirecto, AtardecerOverlay (velo), FuegoPip, Autoridad (veredicto), NaveganteActivity (BRASAS+capa real), MuroService↔Escudo (80k hosts) |
| **Estados críticos** | pases: `maxDailyPasses=3`, `_dailyAttempts` (concesiones), `peajeTriggerAttempt=4`; pase: `_passTimer/_passEndTime` (Dart) ∪ `FireState.passActive/expiry` (Kotlin); peaje: `inPeajeMode` + `peajeTargetPackage` + alarma 7777; sangre: `sangre_at/sangre_pkg` + alarma 7778 + cola `peaje_exit_queue` (persistente); tregua: Dart `treguaActiva` + FireState volátil |

## 2 · ETAPA C · MATRIZ DE RECORRIDOS (4º intento, verificado por auditoría)

| Entrada | ¿Lleva a la respiración? | Punto |
|---|---|---|
| Cajón web vivo | SÍ (gate monje→pase∪nativo→tregua→canUsePass→peaje) | casa_bridge:894 → casa_viva._abrirPeaje |
| Carta flotante | SÍ (cuenta 10 s → PEAJE_DIRECTO) | PaseFlotante:576-595 |
| Navegante (enemiga web) | SÍ (velo puerta → carta → 10 s → peaje) | NaveganteActivity:1638-1698 |
| Recientes (proceso vivo) | SÍ (MuroService → Autoridad → carta) + **v16.1.3: PUERTA CENTRAL** | MuroService guardEnemy |
| Recientes (proceso muerto) | SÍ (attach restaura; respiración en curso se recupera — antes se perdía) | FireState.attach + H-04 |
| Deep links http/https | Van al Navegante → misma puerta | manifest:267-273 |
| **v16.1.3** | **UNA decisión para TODAS: sin pase+sin tregua+bolsillo 0 → PeajeDirecto + carta-guía (fricción honesta de 10 s)** | MuroService «PUERTA CENTRAL» |

**Regla de los 10 s (verificada):** NO es «primer acceso histórico» — es la cuenta de la carta SIN_PASES (v15.13.0): 10 s de gracia en los que el usuario puede VOLVER sin peaje; a 0 → expulsión + respiración. Al volver desde Recientes DURANTE la cuenta: no se reinicia (proceso vivo). La respiración ahora usa RELOJ DE PARED (H-03b) y el ATRÁS está bloqueado durante la respiración (H-03).

## 3 · HALLAZGOS → CORRECCIONES v16.1.3

**P0 (peaje/sangre):** H-01 target del peaje huérfano (se fija al programar la alarma) · H-03 ATRÁS grifeaba la respiración (PopScope) · H-03b respiración estirable (reloj de pared) · H-04 arranque Dart apagaba el peaje fresco nativo (isPeajeModeNative) · H-05 timeout sin overlay no encolaba salida (ahora sí; anti-doble en onAxePeaje) · H-06 Autoridad no conocía la tregua (juzgar+tregua→PERMITIDO) · **Sangre D1** kill del proceso salvaba la racha (marca persistente + alarma 7778) · **D2** doble oferta tras pagar la puerta (isBloodExtensionUsed en el receiver + reset eliminado de schedulePeajeAlarm) · **D5** salvado dormía en cola hasta el resume (lanza la casa) · **D8** flag de sangre no persistía (persistNow+attach) · **PUERTA CENTRALIZADA §4.2** en MuroService.guardEnemy.

**P1-P2:** MODO NEGRO §8 — causa raíz: `window.FuegoFlotante.setVelo` NO existía (la cadena moría en silencio y el sol salía siempre): añadido `PuenteFlotante.setVelo` → FuegoPrefs/velo_style → `SunsetView.nocheSeca` (fundido progresivo a negro, sin sol; el atardecer intacto) · H2-intensidad nativa default 50→45 (una sola verdad 1-100) · Liga H2: `_espejoDuelo` ahora REPORTA el delta (el servidor ya no pisa el pool) · Liga brecha §6.1: placeholder de arranque bajo vela · Próximamente: COMPARTIR usa el relato de la cinemática (texto del web, respaldo fijo) · liga/vela textos exactos del Director ya cumplidos (auditoría).

## 4 · REGLAS HISTÓRICAS → DECISIONES DEL PROPIETARIO

1. **Tregua «5 h» vs 12,5 días** (MainActivity:891-892, verbatim v15.9.2): recomendación 5 h (valor 300) — el comentario histórico dice 5 h.
2. **Pase del gate web UNIVERSAL vs web:dominio** (PaseFlotante:1005-1008; ConcesionTranquila web es código muerto): recomendación `web:$host` + `recordarDominioWeb` — pero cambia la economía: DECISIÓN.
3. **Sangre si el usuario NO está en la enemiga al expirar** (D3): hoy sin oferta (camino v14.32). Recomendación: pintar la pregunta en Flutter con la MISMA regla.
4. **Umbral premium 50 vs 50.000** (Dart=50, web=50.000, v15.7=50.000): DECISIÓN de copy; la lógica (premiumGateOpen) no cambia.
5. **PiP 90 s / 4º intento cuenta concesiones / rescate al portador**: sin cambio, documentados.
6. **Brújula §11**: el widget Flutter fue SIEMPRE estático; la rotación ~90° de v15.7 era la ROSA-MINI NATIVA del velo del peaje (NaveganteRosas.kt, ValueAnimator 0→90°), hoy viva en el flujo de búsqueda nativo (fuego_query). Para que rote desde el omnibar de BRASAS haría falta notificar al nativo — pendiente de decisión (los chunks son compilados).

## 5 · PRUEBAS (honestas)

EJECUTADAS: verificación ZIP (diff), hashes, balance de llaves (todos los Dart editados), greps de confirmación, pdftotext del informe. EXAMINADAS SIN EJECUTAR: 45 tests Dart (44 de fases previas + `test/sangre_v1613_test.dart` NUEVO con 13 pruebas de contrato/lógica de la sangre, puerta centralizada, noche seca, espejo). REQUIEREN ANDROID: doble-paso Dart↔Kotlin, alarmas 7777/7778, carta, velo, brújula, Redmi. **Sin compilación (prohibida).** Protocolo de 30 ciclos de navegación Home↔Liga↔Navegante↔Cajón: diseñado (ver informe §12), no ejecutado.

## 6 · INCIDENCIAS ABIERTAS

- **ALTAS:** Liga H3 reportFire sin cola persistente (botín offline se pierde para el servidor); H6 warm-join sin gate de escudos; Navegante H1 goBack sin re-consultar la puerta; H4 homoglifos/IDN sin normalizar (parche propuesto); H2/H3 pase web universal (decisión); casa_server /api/reader CORS * (fase 2).
- **MEDIAS:** vela sin teatro de entrada/salida (fade, candado respirando — parche diseñado); D6 contador de la sangre invisible durante los 30 s (sólo vibración); D9 sin umbral anti-falso-positivo del foco (P9 propuesto); tregua nativa volátil; monk sin persistencia; onLenaReceived sin dedupe.
- **BAJAS:** comentario rancio escudos_vela:20; botón RECARGAR ausente en BRASAS; a1 trata about:/file: como URL.
- **VALIDACIÓN ANDROID:** toda la lista §5.

## 7 · CONTINUIDAD

Copia: `work/fuego-16.1.3` (git). Secretos: seguir `keys/LEEME-SEGURIDAD.txt` (v16.1.2). **APK/compilación prohibidas hasta autorización expresa.**
