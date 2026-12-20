# DOPAMINE DETOX PHONE · FUENTE v16.2.1 «EL BASTIÓN DEFINITIVO»
### FASE 4.1 — Cierre de incidencias críticas · SIN compilar, SIN APK/AAB (prohibidos)

**Base:** v16.2.0 «EL BASTIÓN» (SHA-256 `bf3a718dccebc70d5584b4e17a6961fdbb837a2265e4159872ed722f8f6f2fe6`, verificado: ZIP ≡ git HEAD `6ee4104`, 569 archivos). **Copia de trabajo:** `work/fuego-16.2.1` (git, base 6ee4104). Método: auditoría propia en profundidad + 3 auditorías independientes en paralelo (Navegante/Kotlin, Dart/colas, Liga/compartir) → matriz de defectos con evidencia (archivo:línea) → correcciones por causa raíz → revisión adversarial del diff → tests de contrato escritos (NO ejecutados).

---

## 1 · SANGRE §1 — semántica y ciclo de vida (P0)

**Dos errores de COMPILACIÓN latentes en v16.2.0 corregidos** (la fuente entregada en F4 no compilaba):
- `cerrarSangreSiVencida` usaba `pkg` ANTES de declararlo (PeajeAlarmReceiver.kt:178 vs 180).
- `reevaluarSangre` (top-level) llamaba al método de INSTANCIA `usuarioDentro` sin instancia → ahora ambas funciones son top-level.

| Incidencia v16.2.0 | Corrección v16.2.1 | Evidencia |
|---|---|---|
| **[S2][CRÍTICO] SALVADA falsa al 1.er pulso:** el vigía de 700 ms leía el foco con ventana RODANTE de 20 s tomando el último RESUMED — un usuario quieto (su RESUMED nació ~60 s atrás) generaba CERO eventos → «se fue» → racha salvada SIEMPRE ~0,7 s tras aceptar | Ventana **ANCLADA** `nacio−120 s` (mismo baseline que la re-evaluación): último RESUMED + **USER_INTERACTION** sobre la enemiga («el ojo verdadero») como evidencia de permanencia | `SangreOverlay.kt` `ANCLA_MS`, `sigueDentro(ctx, nacio-ANCLA_MS)`, `estadoSalida` |
| **[S3][CRÍTICO] la oferta de sangre nunca nacía para quien se quedó:** `usuarioDentro` con la misma ventana de 20 s → `false` → camino clásico sin oferta | Misma ventana anclada de 120 s en `usuarioDentro` | `PeajeAlarmReceiver.kt` |
| **[S4/S5][ALTO] conjeturas sin evidencia:** sin permiso de uso `queryEvents` devuelve VACÍO (no error) → decisiones inventadas; apagones ignorados | **INDETERMINADA** (estado explícito): sin permiso (`tieneAccesoUso`, AppOps real), ventana sin eventos, o `DEVICE_SHUTDOWN/STARTUP` (API 29, 26/27, docs oficiales) dentro del latido → ni castigo injusto ni acceso evadido (racha viva, puerta cerrada, exit `prorroga_indeterminada` con cero castigo en Dart) | `reevaluarSangre` tri-estado; `fire_service.dart` case nuevo |
| **[S6][ALTO] resultado invisible:** `peekSangreResult`/`limpiarSangreResult` sin UN caller Dart | **Vela del veredicto** (nueva `lib/casa/sangre_result_velo.dart`): SALVADA/PERDIDA/RECHAZADA/INDETERMINADA con la identidad visual de la casa; la casa la presenta al volver (resume/«nacer») y PeajeScreen en su fase final; contrato **presentar → limpiar** (nunca consumir antes) | `casa_viva_screen.dart` `_presentarSangre`; `peaje_screen.dart` |
| [S8] PeajeScreen procesaba sólo `.last` (decisiones perdidas) | loop sobre TODAS las decisiones | `peaje_screen.dart` |
| [S7] texto falso del hachazo («Racha reiniciada · −50 % · Liga congelada 3 h» = regla del pase legacy, NO del peaje) | texto por veredicto + canon v3.1 (−10 %, la racha solo arde en `prorroga_perdida`) | `_buildAxed` |

**Regla conservada intacta:** salir <30 s salva la racha pero NO el acceso (app bloqueada hoy en todos los exits); quedarse hasta el vencimiento la pierde; rechazar no cuesta. Contadores/monótonos/alarma 7778 con fallback/una-oferta-por-peaje: sin cambios.

## 2 · NAVEGANTE §2 — catálogo de dominios v3 (P0)
- **PORN (10 raíces) y JUEGOS (29 raíces) CON DATOS REALES** + 4 altas de SOCIAL: 61 raíces. Versión 2→**3** (re-siembra automática del Escudo de Red). Política, conteo y limitaciones documentados en **`CATALOGO-DOMINIOS.md`** (alcance honesto: exactamente estas raíces + subdominios por sufijo; lo sin clasificar es NEUTRO; sin cobertura universal; el informe público NO enumera direcciones del segmento adulto).
- **Homógrafos:** dobla de confusables (cirílico/griego + ancho completo U+FF01–FF5E) tras des-pliegue IDN — `уoutube.com` → SOCIAL. Misma tabla en Kotlin y Dart (limitación documentada: no es la tabla Unicode completa).
- **Pase por dominio: sin cambios** (regla del Director): concesión `web:dominio`, subdominios por sufijo, un pase no abre otro dominio, goBack/redirecciones/iframes re-juzgados (verificado en los 20 puntos de entrada de la auditoría).

## 3 · NAVEGADORES EXTERNOS §3 — ventana lanzamiento→bloqueo
- **Rutas controladas (se cierra la ventana ANTES de lanzar):** respaldo nativo en `DeviceAppsPlugin.openApp` (por reflexión — módulo aparte, mismo classloader): enemiga sin pase/tregua/peaje → NO se lanza, se abre la puerta (`PeajeDirecto`). Fail-open si la reflexión falla (no rompe el plugin). El cajón además ya mira «hacheada hoy» (defecto D-17).
- **[A-5] contaminación `web:host`:** `PassAlarmReceiver` ya no pisa el target del peaje con seudopaquetes.
- **[A-1][ALTO] contenido restringido sobreviviendo al vencimiento del pase web:** nuevo **VIGÍA DEL PASE WEB** en la capa real (re-juzga cada 1 s; pase muerto → capa cerrada + carta con la URL retenida).
- **[A-3][ALTO] NaveganteActivity revivía con FireState VACÍO** (pase pagado invisible → doble cobro; bolsillo renacía en 3): ahora llama `FireState.attach`.
- **Límites de Android documentados (no fingidos):** lanzamientos de TERCEROS hacia el navegador no son interceptables sin rol adicional (uso especial/VPN/admin); el Muro detecta en ≤1 tick y la carta aparece; el Escudo VPN (opt-in) filtra DNS a nivel de sistema. NO se afirma protección universal.

## 4 · COLA OFFLINE §4 — idempotencia (cliente listo, servidor PENDIENTE)
- **Cliente v7:** cada operación nace con **op_id** único (cola persistente + payload RPC `p_op_id`); drain del boot arreglado (corría con `_playerId==null` → no-op eterno); pérdidas del techo 50/7d registradas (antes silenciosas); diagnóstico de pendientes en registro.
- **Servidor:** `sql/PENDIENTE-BACKEND-fn_add_fire-v7.sql` — `fn_add_fire` idempotente (ledger `league_fire_ops` + `on conflict do nothing` + tope diario 100 + rollover de día en servidor). **⚠️ PENDIENTE DE DESPLIEGUE: no se puede cerrar la incidencia hasta validarlo contra la BD real** (el SQL no se ha ejecutado — sin base de datos en esta fase). El cliente degrada a at-least-once sin pérdida.

## 5 · COMPARTIR §5 — sin URL provisional
- `example.org` eliminado del texto de respaldo (mensaje informativo sin enlace, «búscala como com.fuego.launcher»). Arquitectura lista para la URL oficial (un solo punto de cambio). No se inventa enlace de distribución.

## 6 · BRÚJULA §6
- Rosa de v15.7 (0→90°, 640 ms, PARALELA) conservada; ahora también en la entrada **por URL en frío** (v16.2.0 la omitía: el comentario prometía lo que el código no hacía).
- **Precalentado de la capa real: implementado de forma verificablemente segura** (solo CONSTRUYE la WebView 1,2 s tras el arranque, sin adjuntar ni cargar nada — la puerta no se consulta ni se esquiva, cookies de sesión intactas, ciclo de vida ya la cubría). **Mejora NO medida:** sin mediciones no se promete velocidad (pendiente de validar en Android).

## 7 · LIGA §7 — validación estática rigurosa
- **[L-3] ventana fail-open inicial cerrada:** la vela nace en TRUE (fail-closed) hasta que el canal lee los escudos reales.
- Semantics de la vela: `container+excludeSemantics` (el lector anuncia el texto completo UNA vez, no duplicado con el typewriter). CTA disponible desde el frame 0, typewriter 26 ms, `disableAnimations` respetado (ya en v16.2.0, verificado de nuevo).
- **Premium 50.000 centralizado y ahora COHERENTE:** la carta web decía «A LOS 50»/«50 usuarios» (5 puntos) y pass_selection «50 usuarios» → todo a 50.000. El panel nativo ya era correcto.

## 8 · SEGURIDAD DEL MOTOR WEB §9
- Descargas: puerta + escudo ANTES de encolar en DownloadManager (antes bajaban contenido restringido por debajo de toda la ley).
- Puente JS endurecido: `copyText`/`share` solo http/https (un iframe remoto ya podía escribir texto arbitrario en el portapapeles o lanzar un chooser con texto libre — sin gesto). `laPuertaDejaPasar` coteja el scheme sin distinguir mayúsculas. Cookies de terceros OFF en ambas capas + `flush()` al pausar. Residual documentado: `closeCapa/velarCapa/capaRect/setDesktopMode` siguen expuestos a iframes embebidos (molestia, no exfiltración) — migración a WebMessageListener pendiente de validar en ejecución.

## 9 · REGLAS CONSERVADAS (§8)
Sangre (salvar≠acceder, permanecer=perder, rechazo gratis) · 3 pases y 4.º intento · pase web por dominio · navegadores externos tras pases · **Premium 50.000** · brújula animada · Liga con activación real de escudos · Noche Seca · persistencia de Nova. **Tregua D3 (5 h vs banco 1 h) sigue PENDIENTE de decisión del Director — sin cambios.** `enqueueSync` ya no promete trabajo inexistente (devuelve false honesto).

## 10 · PRUEBAS Y REVISIÓN
`test/fase4_1_test.dart` NUEVO (~40 casos: contrato de fuente + lógica pura del catálogo/homógrafos/veredictos) + `fase4_test.dart` actualizado (versión 3). **NADA EJECUTADO NI COMPILADO** (prohibido): todos «escritos», verificación estática. Dos pasadas adversariales del diff (cumplimiento + romper) — ver informe §6. Cifras reales reconciliadas: 153 Dart, 32 Kotlin, 47 archivos de test.

## 11 · INCIDENCIAS ABIERTAS (honestidad final)
1. **Backend:** desplegar y validar `fn_add_fire` v7 (la incidencia §4 NO está cerrada).
2. **Validación Android pendiente de TODO:** comportamiento del vigía (eventos OEM), INDETERMINADA real, vela del veredicto, precalentado (medir), vigía del pase web, respaldo del plugin.
3. Puente JS: migración completa a `WebMessageListener` (validación en ejecución).
4. `home_screen.dart` y `VigilanteService` son **código huérfano** documentado (decisión de limpieza pendiente del Director).
5. Bots del tablero sin etiquetar (honestidad de producto — decisión del Director).
6. URL oficial de distribución (para compartirla).
