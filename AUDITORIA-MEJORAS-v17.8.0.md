# AUDITORÍA ADVERSARIAL · v17.8.0 — HALLAZGOS Y DESTINO

Metodología: tres auditorías independientes en paralelo (nativo ·
animaciones · adversarial general) + verificación forense propia de
cada hallazgo antes de curar. Sólo se listan defectos demostrables.

## A · CURADOS EN v17.8.0

| # | Severidad | Hallazgo | Cura |
|---|---|---|---|
| A1 | **P0** | La salida de la hoja de dosis era un NO-OP (selector `.passes .pa-entrega` nunca matchea: el recibo es HERMANO de `.passes`) — launcher bloqueado + nombre «TikTok» = LA MISMA pantalla | Ley r129 (detector correcto a nivel documento + exclusion `.flotante-bg`) + red de Dart a los 4 s + red del resume — verificado en navegador real |
| A2 | **P0** | Carrera avisar→conceder: la carta nacía sobre la hoja un instante antes del pase y su «silence» de 15 s EXPULSABA la app con pase válido | El pase se arma ANTES del aviso; resolverWeb re-verifica el pase (silence = recogida en silencio; home = salida sin matar la app autorizada) |
| A3 | **P0** | Ventana zombi de la carta (doble fallo de WindowManager): 86 % × 430 dp interactivos + dim 0.45 sobre el launcher hasta la muerte del proceso | `PaseFlotante.recogerZombi()` — el watchdog del Muro barre cada latido (>25 s = zombi; una legítima jamás pasa de ~20 s) |
| A4 | **P1** | El fuego de Home se desplazaba (columna re-fluida hasta 2 s tras cada re-mount; r127 liberaba el congelado del número al cambiar voz — innecesario, su fuente es fija BebasNeue) | r127 quirúrgico (sólo reloj) + r129 congelado inmediato por MutationObserver — verificado en navegador (76 px estables, re-mount <0,7 s) |
| A5 | **P1** | El `+X` volaba a un blanco caducado (medición única sobre DOM en movimiento, o fallback fijo de esquina con la hoja atascada) | `_medirZonasEstables` en los 4 nacimientos de vuelo (dos lecturas iguales ±1 px) + la hoja ya no tapa la home (A1) |
| A6 | **P1** | Spotlight del tour clavado a la primera medida (home sin asentar) | `_medirConPaciencia` exige dos medidas iguales; techo 6 s; última candidata como reserva |
| A7 | **P1** | Cobro sin entrega en DOS puertas Dart (cajón y peaje de la casa): −fuego con LAUNCH_ERROR y pase-zombi armado | Reembolso `refundPass` íntegro en ambas (contrato armarPase) |
| A8 | **P1** | `clamp(0, cap − hoy)` invertido: con topes restaurados fuera de rango → `ArgumentError`, el pago del bloque moría en silencio (pantallazo rojo nº1 real) | Hueco con clamp propio (jamás cruza 0) en monje ×2 y fricción + restauración re-clavada del disco |
| A9 | **P2** | Casts del telar: un payload raro mataba EL MENSAJE ENTERO (pase web muerto sin síntoma) | `is Map` que nunca lanza |
| A10 | **P2** | `as RenderBox?` en el RPE (TypeError en paint durante desmontes) | comprobación `is` |
| A11 | **P2** | Placa de Ajustes «8.0.0» y CrashGuard «17.0.0» (la versión mentía al usuario y al triaje) | `AppVersion` única + test de coherencia |
| A12 | **P2** | Cleartext HTTP global (`usesCleartextTraffic="true"` para TODOS los hosts) | NSC oficial: claro SÓLO loopback |
| A13 | **P2** | Firma release degradada a DEBUG en silencio (riesgo de Play irrecuperable) | Guard con instrucciones + escape explícito `-Pfuego.permitirFirmaDebug=1` |
| A14 | **P2** | Intensidad restaurada sin rango (prefs corruptas pintaban imposibles) | `clamp(1, 100)` al restaurar |

## B · VERIFICADOS SANOS (sin cambios)

| # | Qué | Evidencia |
|---|---|---|
| B1 | Fix `reward` num/int (v17.7.1) | onFocusBlockCompleted con `.round()` int — SANO y sin variantes |
| B2 | FeatureFlags único y central | una definición, 3 usos, flag VPN false |
| B3 | Tregua de compartir (30 s) | monotónica (elapsedRealtime), idempotente, del gesto, persistida, muerta tras reboot |
| B4 | Re-arme del pase tras kill | triple: Dart (FireVault+alarma), alarma nativa con candado, cola en disco |
| B5 | `grantPassAndOpen` sin duration | MANTIENE la expiración del pase vivo (v4.1.0) — no la pisa a 5 min |
| B6 | Motor de vuelos (Dart) | byte-idéntico a la versión buena (diff 0 con v17.6.2) |
| B7 | VPN excluida | manifest limpio, flag false, backup_vpn íntegro |
| B8 | Recursos | todas las leyes _rNNN declaradas y en disco; sin huérfanos; fuentes completas |
| B9 | Tests | 0 `skip`, 0 borrados; los mismos 12 rojos preexistentes del baseline |

## C · PENDIENTES DOCUMENTADOS (decisión de producto — no son P0)

| # | Hallazgo | Por qué se queda |
|---|---|---|
| C1 | El pase-tregua del interruptor sobrevive al apagado (≤60 min, acotado) | Ya documentado como decisión del Director desde v17.7.2; rediseñar la vida del pase-tregua es decisión de producto |
| C2 | El banco de la tregua vive en reloj de pared (rollback de hora lo recarga) | El AntiTimeTravel lo revisa al arranque; el pase NATIVO y la tregua del compartir SÍ son monotónicos. Migrar el banco a monotónico toca la persistencia del toggle — pedir el cambio si se quiere |
| C3 | Estado demo del bundle visible antes del primer push (GUERRERO/racha 12) | Requiere editar el bundle compilado o una ley con más alcance — pedido como trabajo futuro |
| C4 | `sellarEnemigo` enmascara ≤3 s las vías SECUNDARIAS de re-entrada tras kill | La primaria (EV_RESUMED) queda intacta; acotado y documentado desde v17.7.2 |
| C5 | La re-concesión con pase ya vivo no re-valida el bolsillo (nativo) | Edge honrado en contabilidad; tocarlo exige decidir la política de re-concesión |
| C6 | Resurrección de listas demo al reiniciar (cajón/muro fallback) | Necesita decisión de producto sobre el fallback demo |
| C7 | Manifiesto combinado sin inspeccionar | Requiere Gradle (prohibido aquí); comando de verificación en el informe de investigación §8 |
| C8 | Hápticos de los vuelos no consultan la preferencia de vibración | Heredado del diseño original (igual en v15.7.0); cambiarlo alteraría el «clac» del impacto — se documenta, no se toca (mandato: no cambiar hápticos sin orden) |

## D · LO QUE ESTÁ INUSUALMENTE BIEN (evidencia de auditoría)

Monotonicidad nativa del pase y de la tregua; re-arme triple tras
kill; candados atómicos de expulsión; TOCTOU del bolsillo en la
carta; FeatureFlags único; VPN realmente excluida; cero `skip` en
tests; recursos 100 % reconciliados; 899 tests verdes.
