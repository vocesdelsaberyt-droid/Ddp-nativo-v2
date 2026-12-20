// android/app/src/main/kotlin/com/fuego/launcher/MuroService.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.13 «LA CONCESIÓN TRANQUILA» — GUARDIA 4.5 (cero cambios
//   de código aquí: la carta concede en silencio desde PaseFlotante;
//   el Muro entero, INTACTO).
//
// v6.9.12 (TRES PEDIDOS DEL DIRECTOR, confirmada la cadena v6.9.11
//   con un «Ahora sí va» — el reflejo, la expulsión y la carta
//   funcionan; esta build NO puede romper lo que ya va):
//
//   (1) LA CARTA AL INSTANTE — «se reproduce muy rápido y luego sale
//       la ventana»: LA ÚLTIMA LUZ (el ocaso del reflejo: 2,6 s de
//       sol + 0,7 de disipación) SALE DEL CAMINO DEL ENCUENTRO.
//       reflejoDisparar ya no llama a AtardecerOverlay.beginReflejo:
//       la ENTREGA corre SÍNCRONA con las MISMAS leyes (pase,
//       candados, evidencia) y la carta nace al DETECTARSE el
//       enemigo — con su fade de 140 ms y UNA vibración sutil (ambas
//       viven en PaseFlotante.show: una por carta, venga del canal
//       que venga; el doble golpe 400/400 queda SOLO para las
//       expulsiones SIN carta). El ocaso de los PASES (fade T-30) y
//       la noche de la EXPULSIÓN (beginHold) quedan INTACTOS — el
//       Vigía autónomo recibe la misma cirugía (sin ocaso, sin
//       vibrarAviso: la carta trae la suya).
//   (2) LA BATERÍA QUE NO MATA AL GUARDIÁN — «a mí no me funcionó
//       hasta que lo puse en modo sin restricciones»: con la batería
//       restringida HyperOS congela al Muro y TODO muere en silencio
//       (el permiso SIGUE concedido — el aviso de salud no salta).
//       Ahora MainActivity pide la EXENCIÓN con el diálogo nativo UNA
//       VEZ AL DÍA al abrir FUEGO (ACTION_REQUEST_IGNORE_BATTERY_
//       OPTIMIZATIONS — manifest ya lo declara) y el aviso de salud
//       de siempre sigue de refuerzo.
//   (3) LA JUSTICIA DE LA LIGA — «tenemos que garantizar justicia en
//       el leaderboard y no quiero que se trampee por ese método»:
//       el método = dejar la batería RESTRICTED → guardián muerto →
//       nadie expulsa ni cobra peaje → el fuego se acumula gratis
//       mientras el resto paga sus pases. LA CURA: EL LIBRO DEL
//       GUARDIÁN — el Muro firma LATIDOS en disco (ranuras de 5 min,
//       día de vigilia 04:00, el mismo corte de Dart). El Testigo
//       (WitnessService) lee el libro: sin latidos HOY → día NO
//       testificado → racha CONGELADA, 0 fuego pasivo y liga
//       cerrada. «El que apaga al árbitro con la batería, no juega
//       el partido» — la regla del testigo v4.3.0, extendida al
//       guardián. (Canal 'com.fuego.launcher/guardian' en
//       MainActivity: isAlive / isBatteryExempt / ledgerMinutes.)
//
// FUEGO v6.9.11 «EL OJO VERDADERO Y LA SALIDA DIRECTA» — GUARDIA 4.4.
//
// v6.9.11 (LA FORENSIA DE LA CAPTURA): el Director subió la captura
//   que cerró el caso — dentro de WhatsApp la consola decía
//   «Primer plano: com.miui.home (fresco hace 0 s)» y «Última
//   acción: REFLEJO sobre com.whatsapp (hace 11 s)» con la carta C0
//   y el velo V0: el reflejo DISPARÓ y su ENTREGA mató la carta. El
//   porqué: la re-entrada por RECIENTES traga el RESUMED de la
//   enemiga (issue Google 309104474, re-confirmado mar-2026 por el
//   490300839) y el evento de com.miui.home queda como único
//   testigo — la entrega leía ese fantasma, «el usuario se fue», y
//   sellaba el encuentro SIN carta. CUATRO curas:
//   (1) EL OJO VERDADERO — un USER_INTERACTION del enemigo es la
//       prueba más fuerte de primer plano que existe (QUÉ app recibe
//       los toques): ahora ACTUALIZA el mapa del primer plano (la
//       consola deja de mentir) y el re-ataque por RECIENTES cae al
//       primer toque.
//   (2) FRESCURA HONESTA — solo los eventos NUEVOS firman el reloj
//       de frescura. El re-barrido de 30 s re-leía el MISMO evento
//       cada tick y mantenía «fresco hace 0 s» PARA SIEMPRE (el
//       fantasma eterno de la captura) — y el degradado de 60 s a
//       desconocido era código MUERTO.
//   (3) LA EVIDENCIA MANDA EN LA ENTREGA — la partida solo es cierta
//       si OTRO paquete recibió RESUMED POSTERIOR al arranque del
//       ocaso (evidencia real, no el primer plano fantasma); y la
//       gracia del enemigo visto crece 3 s → 5 s: el ocaso dura
//       3,3 s, una gracia MÁS CORTA que su propio decorado era un
//       error matemático (la carta nacía sellada por diseño).
//   (4) LA FUGA — si el usuario deja el encuentro a mitad del ocaso,
//       el velo NO le persigue: se retira AL INSTANTE en cuanto
//       llega un RESUMED de otro paquete (cancelReflejo + sello).
//       El que se va, llega limpio a su destino — el pedido del
//       Director: «si le doy a volver a la home, que me saque
//       directo a la home». (La salida de la CARTA también es
//       directa ahora — ver PaseFlotante.kt v6.9.11.)
//
// FUEGO v6.9.10 «EL FARO QUE HABLA» — GUARDIA 4.3.
//
// v6.9.10 (EL FARO QUE HABLA — el diagnóstico que el Director
//   merece): el síntoma persistente «entro a una enemiga SIN pase y
//   no pasa NADA — ni me saca, ni ventana, ni atardecer» fue auditado
//   de punta a punta (esta vez TODO el archivo, línea a línea). La
//   LÓGICA de la cadena es correcta… y por eso mismo era imposible
//   de cazar: CINCO puertas pueden morir en SILENCIO ABSOLUTO —
//   (P0) el Muro muerto tras actualizar la APK (MY_PACKAGE_REPLACED
//   no estaba en el BootReceiver: tras cada instalación el guardián
//   quedaba muerto hasta abrir FUEGO a mano en un OEM que no
//   reinicia los sticky); (P1) el «Acceso de uso» negado/revocado →
//   el tick retorna a los 0 ms SIN log ni aviso, para siempre;
//   (P2) enemigas vacías en FireState; (P3) candados pegados;
//   (P4) el permiso «Mostrar sobre otras apps» revocado → todo el
//   engranaje corre y produce CERO salida visible (beginReflejo
//   false, show «sin carta» — solo en logcat, que nadie lee).
//   Tres builds se dispararon a ciegas porque ningún fallo hablaba.
//   Esta build hace DOS cosas y las hace de verdad:
//   1. LA CONSOLA VIVA: la notificación permanente se refresca cada
//      2 s con el estado COMPLETO del guardián — ticks, enemigas,
//      pase, candados, primer plano con frescura, uso/overlay/
//      batería/vigía y la ÚLTIMA ACCIÓN con su reloj. El reloj de la
//      notificación ES el latido: congelado = muro muerto, a simple
//      vista, sin logcat. El Director ya no reporta «no va»: reporta
//      qué dice la consola — y eso es diagnóstico de verdad.
//   2. NINGUNA PUERTA MUDA: (P0) BootReceiver revive tras
//      MY_PACKAGE_REPLACED; (P1) uso negado con enemigas armadas →
//      aviso urgente con intent directo al ajuste; (P4) overlay
//      negado cuando el encuentro pide la carta → EXPULSIÓN DURA
//      + kill + asedio + aviso con intent directo a re-conceder:
//      sin teatro, el muro NUNCA se queda callado — el Director
//      SALE de la enemiga aunque la carta no pueda nacer.
//   ORO: FuegoPip.kt y PaseFlotante.kt sin UNA línea de cambio.
//
// FUEGO v6.9.9 «EL PULSO RESTAURADO» — GUARDIA 4.2.
//
// v6.9.9 (EL PULSO RESTAURADO — la reconstrucción honesta): v6.9.8 se
//   construyó sobre la base v6.9.4 porque las v6.9.5–6.9.7 se perdieron
//   con el sandbox — y con ellas se perdió EL PULSO de 6.9.7 (EL
//   PULSO de verdad, recuperado hoy de su APK por ingeniería inversa):
//   el encuentro diferido. Cuando guardEnemy llegaba con candados
//   ocupados (engranaje de la expulsión girando, velo de la noche
//   vivo), 6.9.7 NO abandonaba: re-posteaba un pulso de 600 ms (máx
//   8 s) y al caer los candados «LA CARTA SALÍA SOLA» («el encuentro
//   esperó a los candados», decía su log). v6.9.8 hacía `return` seco
//   — la carta llegaba siempre con candados ocupados tras la noche de
//   la expulsión y NADIE reintentaba jamás: «después no se ve NUNCA la
//   ventana flotante», el reporte del Director, palabra por palabra.
//   RESTAURADO con las leyes v6.9.8 grabadas: cada latido re-verifica
//   el mundo COMPLETO (candados, foco, pase, bloqueo total) y la
//   entrega SELLA el encuentro (ledger fresco — ni bucle ni cadáveres).
//   También de vuelta de 6.9.7: (a) la purga arma el asedio GANE O
//   PIERDA la reclamación («otro camino reclamó el vencimiento — el
//   asedio vela igual»), arma el pulso por cada caído y devuelve el
//   primer plano a la CASA; (b) EL FOCO SE DISOLVIÓ — la carta muere
//   cuando el foco cae en una app que no es su enemiga (no solo en
//   casa); (c) el orden del testigo: passActive se lee ANTES de
//   isPassStillValid() (su efecto secundario de reset hacía el camino
//   de gracia INALCANZABLE: guardEnemy caía siempre en carta en vez
//   de la expulsión nativa del vencido).
//
// FUEGO v6.9.4 «EL VIGILANTE AUTÓNOMO» — GUARDIA 4.1: FARO (UsageStats
// 1 s) + VIGÍA (accesibilidad, ~0 ms) + AUTONOMÍA (Vigía sin Muro).
//
// v6.9.4 (EL QUIRÓFANO del «va a veces y después de tres veces no sale
//   más»): DOS causas raíz cazadas y curadas en VigilanteService/
//   VigilanteKernel/MuroWatchdogReceiver (ver sus cabeceras): (1) la
//   CEGUERA DEL REBIND — el Vigía revinculado tras un kill del OEM nacía
//   con FireState vacío y clasificaba a todo enemigo como NADA; ahora
//   onServiceConnected lo auto-abastece del disco. (2) EL MURO MUERTO —
//   el aviso dependía de arrancar el FGS desde background (prohibido en
//   Android 12+, ForegroundServiceStartNotAllowedException tragada en
//   silencio); ahora el Vigía decide SOLO (decidirAutonomo: mismas
//   leyes que guardEnemy) y el watchdog revive al Muro por ALARMA
//   EXACTA (la exención documentada que la inexacta no tiene). Este
//   archivo NO cambia su lógica de guardia — solo la versión visible.
//
// INVESTIGACIÓN (Flint 2025-26 · Opal · minimalist phone · dev.to/rexa):
// Android NO ofrece una API nativa «bloquea esta app». TODOS los
// blockers creíbles componen los mismos primitivos:
//   1. DETECTAR  quién está en primer plano.
//   2. DECIDIR   si está en la lista / sin pase.
//   3. FORZAR    cubriendo o expulsando al enemigo.
// La accesibilidad solo añade latencia 0 y lectura de URLs. Para
// bloquear APPS ENTERAS (nuestro caso) NO es necesaria — lo demostró
// la v4.4.0 y lo confirma la ingeniería inversa de los líderes del
// mercado. Esta versión iguala su precisión PERCIBIDA:
//
//   v2.0 (v4.4.0): sondeo fijo 1 s → flash del enemigo 1-2 s.
//   v3.0 (aquí) : sondeo ADAPTATIVO + ESCUDO instantáneo:
//     • TURBO 350 ms  — 60 s tras detectar al enemigo (los re-ataques
//       por notificación/recientes se agrupan ahí) y tras encender
//       pantalla (ráfaga 6×150 ms).
//     • NORMAL 700 ms — cadencia canónica de los blockers top (Flint:
//       «~0.7-1 s»). El estándar del mercado, no un número inventado.
//     • IDLE 1000 ms  — nuestro launcher en calma (nunca peor que v2).
//     • PANTALLA OFF  — sondeo en pausa total (ahorro; nada puede pasar).
//     • HEARTBEAT 3 s — sin acceso de uso o sin UsageStatsManager:
//       reposo vigilante que se auto-reactiva (auto-curación).
//       v5.2.0 (LA DEMOLICIÓN): eliminado el latido «si la accesibilidad
//       está viva, reposo» — el Escudo ya no existe y ESTE motor es el
//       único guardián. Un solo motor, sin copiloto fantasma.
//
//   LECTURA DUAL: queryEvents (eventos) + queryUsageStats cada 5 ticks
//   (lastTimeUsed) — en MIUI/HyperOS algunos OEM estrangulan los
//   eventos; la segunda opinión los destapa.
//
//   ESCUDO — v6.8.0.1 (LA DEMOLICIÓN DEL ESCUDO): la pantalla negra
//   «E L   M U R O» está RETIRADA (pedido expreso del Director, dos
//   rondas). La carta (PaseFlotante) pinta en ~16 ms sin activity y
//   el PiP muere de verdad con FuegoPip (expandir+cubrir+kill) y el
//   asedio. Una sola superficie de decisión: LA CARTA.
//
//   FIRMA PiP: RESUMED(enemigo) → PAUSED(sin STOPPED) = sospechoso de
//   vídeo flotante → ASEDIO: killBackgroundProcesses cada 3 s. Y el
//   detector quirúrgico: USER_INTERACTION (tipo 7) reporta QUÉ app
//   recibe toques — si un enemigo los recibe fuera de pase, está
//   vivo en PiP/overlay → asedio + LA CARTA.
//
//   SPLIT-SCREEN / QUICK-SWITCH: registro LRU de los últimos RESUMED
//   (ventana 12 s). En pantalla dividida AMBAS apps emiten RESUMED; el
//   truco de «abrir enemigo y cambiar rápido» también queda atrapado.
//
//   ANDROID 15 (regla verificada Flint §5.5): arrancar un FGS desde
//   background con solo SYSTEM_ALERT_WINDOW lanza
//   ForegroundServiceStartNotAllowedException. Nosotros NO dependemos
//   de eso: el FGS ya vive (persistente), el escudo se limita a
//   añadir una ventana. Cumplimos la regla por construcción.
//
//   ANDROID 17 (Advanced Protection): revoca la accesibilidad a las
//   apps que no son «isAccessibilityTool». Las apps que DEPENDEN de
//   accesibilidad mueren ahí. FUEGO no dependía: este motor es el
//   PRIMARIO — y desde v5.2.0 ni siquiera la declara (Escudo demolido).
//   Future-proof de verdad: cero accesibilidad, cero riesgo.
//
// v5.2.0 (LA DEMOLICIÓN): el estado compartido (pases, enemigas, peaje)
// vive en FireState — objeto puro que reemplaza al companion del viejo
// DopamineFadeService (demolido). Una sola verdad, sin dueño muerto:
// Dart sincroniza por canal, FireState recuerda, este motor obedece.
//
// v6.8.1 (EL FIN DEL BUCLE — el bug del Director tras el testeo):
//   «la ventana flotante no para de salir, y cuando ya has salido de
//   la app. Está en bucle». TRES leyes nuevas:
//   1. LA CARTA MUERE AL VOLVER A CASA — RESUMED(nuestro paquete)
//      retira la carta al instante (el encuentro se cerró; una puerta
//      flotante sobre la casa es un fantasma que martilla).
//   2. EL ESCENARIO TIENE DUEÑO — mientras FuegoPip gira o un velo
//      (atardecer/noche) cubre la pantalla, la carta NO se levanta:
//      el propio engranaje genera RESUMED del enemigo (la maniobra
//      expandir-PiP) que antes re-disparaba la puerta SOBRE EL NEGRO,
//      y cada resolución volvía a expulsar — el bucle se alimentaba
//      a sí mismo.
//   3. EVIDENCIA DE PARTIDA — el crossCheck ya no confunde «el enemigo
//      acaba de ser usado» con «ataque nuevo»: si el último RESUMED es
//      de OTRA app y es posterior, el usuario SE FUE — no hay ataque.
//
// v6.9.1 «EL REESCANEO» — EL CONTRATO DE UN SEGUNDO:
//   El Director reportó: «entro desde recientes a YouTube y puedo
//   estar sin problema, no me sale». Causa de raíz (no era el sondeo,
//   que siempre fue ≤1 s): EL PASE ZOMBI. El canal setPassActive de
//   Dart viajaba SIN expiración → FireState marcaba el pase «sin
//   tope» = VÁLIDO PARA SIEMPRE → guardEnemy() retornaba sin carta
//   jamás → y attach() lo RESTAURABA DEL DISCO en cada reboot. Si el
//   proceso de Dart moría a mitad de pase (MIUI mata el launcher en
//   background), el muro quedaba ciego para siempre. Curas:
//     • FireState: expiry==0 YA NO es válido (vencido por definición,
//       reset + persist) y attach() jamás revive un pase sin tope.
//     • Canal Kotlin: setPassActive sin expiryMs → tope de 20 min.
//     • Dart: onPassUsed/_restorePassTimer mandan SIEMPRE el expiry
//       real (misma verdad que el timer y la alarma nativa).
//     • Autopurga: el tick ve la transición válido→vencido y expulsa
//       a TODO enemigo que hubiera quedado vivo (enemigos vistos
//       durante el pase + su PiP) — el usuario sale de YouTube en el
//       MISMO segundo en que el reescaneo destapa al zombi.
//   Además: AtardecerOverlay.begin() ya no puede dejar `running`
//   atascado (velo que no nace → limpieza total) y FuegoPip.expel
//   gira TAMBIÉN sin candidatos (la caída del negro ya no se aborta
//   a mitad). El reescaneo es total: ningún estado viejo sobrevive.
//
// v6.9.2 «EL FARO» — POR QUÉ «ENTRO DESDE RECIENTES Y PUEDO ESTAR SIN
//   IMPEDIMENTO» (contraste con internet, 5 fuentes):
//   (1) Reddit (nov-2025, r/androiddev): «queryEvents starts returning
//       empty values at some point» cuando se llama con FRECUENCIA
//       sub-segundo. Nuestro TURBO de 350 ms × 60 s = ~171 consultas/min
//       — el propio blindaje cegaba al guardián JUSTO en la ventana de
//       re-ataque (la expulsión arma el turbo; el re-ataque por
//       RECIENTES cae dentro). El faro barre cada SEGUNDO: menos
//       preguntas, más luz.
//   (2) Google Issue Tracker 309104474: getLastTimeUsed() devuelve
//       tiempos INCORRECTOS al navegar desde el overview de RECIENTES.
//   (3) Reddit (r/AutomateUser): «the app usage isn't updated until the
//       app LEAVES the foreground» — con la ventana de 8 s y el lag
//       máximo de 4 s, el crossCheck estaba ciego POR DEFINICIÓN para
//       quien entraba por RECIENTES y se quedaba dentro.
//   (4) La «evidencia de partida» (v6.8.1) usaba el ÚLTIMO RESUMED
//       visto como prueba de que el usuario «se fue a casa» — con el
//       stream estrangulado, ese RESUMED era NUESTRA portada de casa
//       de la expulsión: el muro concluía «no hay ataque» para siempre.
//       Ahora la evidencia CADUCA (15 s): una partida vieja no prueba
//       dónde está el usuario HOY.
//   (5) El cursor incremental + solape de 250 ms no relee eventos que
//       el OEM hace visibles TARDE (flush perezoso). EL FARO re-barrre
//       los últimos 30 s cada tick (todo idempotente: debounces,
//       ledger, sellos) y rescata al RESUMED invisible con DOS
//       testigos nuevos: el toque histórico del enemigo posterior a su
//       sello, y el primer plano rancio que se degrada a desconocido.
//
// v6.9.3 «EL VIGILANTE» — LA TERCERA Y DEFINITIVA (research_v693/, 8
//   fuentes): el Director seguía entrando desde RECIENTES sin ventana.
//   El Faro optimizó UsageStats hasta su techo físico y el techo resultó
//   ser el SUELO: el issue Google 309104474 (re-confirmado) documenta
//   que lastTimeUsed DEVUELVE TIEMPOS EQUIVOCADOS al navegar desde el
//   overview de Recientes, y r/AppLocker (StackOverflow 79874087,
//   ene-2026) describe el caso EXACTO de FUEGO. UsageStats tiene un
//   CIEGO STRUCTURAL en ese pasillo en ciertos OEM — ninguna cadencia
//   lo cura. La cura es el canal de los blockers premium (AppBlock:
//   «accessibility is required for advanced blocking»): EL VIGÍA
//   (VigilanteService, AccessibilityService minimalista) escucha
//   TYPE_WINDOW_STATE_CHANGED — el paquete de cada ventana que TOMA EL
//   FOCO, al milisegundo, VENGA DE DONDE VENGA (launcher, notificación,
//   RECIENTES, split-screen). Higiene total: canRetrieveWindowContent
//   =false, sin toques, sin gestos — SOLO nombres de paquetes.
//   El Vigía AVISA (VigilanteKernel clasifica → avistamientoVentana →
//   guardEnemy → LA CARTA, con TODOS sus candados); el Faro queda como
//   red secundaria si el usuario no activa al Vigía (degradación
//   honesta, nunca apagón). El Muro barre su salud cada 30 s: la
//   notificación permanente enseña ON/OFF y un aviso silencioso lo
//   despierta si duerme con enemigas armadas.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import androidx.core.app.NotificationCompat

class MuroService : Service() {

    /// v6.3.0 (AUDITORÍA · VOLUMEN HUÉRFANO): prefs del duck de audio.
    private val duckPrefsName = "fuego_muro_duck"

    companion object {
        const val TAG = "Fuego/Muro"
        const val CHANNEL_ID = "fuego_muro"
        const val NOTIFICATION_ID = 4210
        // v6.9.3: el aviso «El Vigilante duerme» (canal silencioso).
        const val VIGILANTE_CHANNEL_ID = "fuego_vigilante_avisos"
        const val VIGILANTE_NUDGE_ID = 4212
        // v6.9.10 (EL FARO QUE HABLA): el canal de SALUD del guardián —
        // los permisos que la OEM revoca son la causa nº1 de «no va
        // nada», y hasta hoy morían en silencio. IMPORTANCE_HIGH: el
        // primer aviso salta como heads-up (una vez); los refrescos con
        // el mismo ID solo actualizan — cero spam, toda la señal.
        const val SALUD_CHANNEL_ID = "fuego_salud_guardian"
        const val NUDGE_USO_ID = 4214
        const val NUDGE_OVERLAY_ID = 4215
        const val NUDGE_BATERIA_ID = 4216
        const val ACTION_START = "com.fuego.launcher.muro.START"

        // v6.9.25 (EL NAVEGANTE DE VERDAD · trasplante binario de v6.9.23):
        // EL NAVEGANTE VIVE — mientras el navegador de la casa esté en
        // pantalla, la CARTA FLOTANTE calla (la puerta de dominios vive
        // DENTRO del Navegante: «ESTO PIDE PASE» con fuego://pay — no
        // tiene sentido dos fricciones a la vez sobre el mismo
        // usuario).
        //
        // EL CAMPO SE LLAMA «P» A PROPÓSITO: el NaveganteActivity REAL
        // de la .23 vive ahora como código compilado ORIGINAL en
        // classes2.dex (trasplante, no copia) y escribe este campo por
        // SU nombre de smali: Lcom/fuego/launcher/MuroService;->P:Z.
        // @JvmField lo deja como CAMPO ESTÁTICO PÚBLICO VOLATILE
        // DIRECTO sobre MuroService — exactamente el descriptor que el
        // trasplante espera. No renombrar sin tocar el trasplante.
        @JvmField
        @Volatile var P: Boolean = false

        // v14.58 · P3 · «P Foreground» — ¿el Navegante está EN
        // PANTALLA ahora? (P = la tarea vive; PFg = el usuario lo
        // mira). La carta flotante calla SÓLO con P && PFg: el
        // Navegante en primer plano tiene SU puerta de pases; el
        // Navegante de fondo NO silencia la protección.
        @JvmField
        @Volatile var PFg: Boolean = false

        // ── Cadencias adaptativas (la precisión que exige el Director) ──
        // v6.9.2 (EL FARO · LA CADENCIA HONESTA): suelo de 1 s para TODAS
        // las cadencias de CONSULTA. El TURBO de 350 ms hacía ~171
        // consultas/min justo tras la expulsión — la frecuencia
        // sub-segundo es la condición documentada (Reddit nov-2025) para
        // que el OEM empiece a devolver VACÍO: el re-ataque por
        // RECIENTES caía EXACTAMENTE en esa ventana cegada. Con el
        // re-barrido de 30 s, 1 s de cadencia detecta igual (la latencia
        // física de UsageStats nunca fue sub-segundo) sin agotar el
        // presupuesto del OEM.
        private const val TURBO_MS = 1000L       // era 350 — cegaba al motor
        private const val NORMAL_MS = 1000L      // era 700 — idem sostenido
        private const val IDLE_MS = 1000L        // nuestro launcher en calma
        private const val HEARTBEAT_MS = 3000L   // accesibilidad viva
        private const val BURST_MS = 150L        // ráfaga al encender pantalla
        private const val BURST_TICKS = 6

        // Enemigo visto hace poco → turbo. Ventana de re-ataques.
        private const val TURBO_WINDOW_MS = 60_000L
        // Nuestro launcher en primer plano este tiempo → idle.
        private const val IDLE_AFTER_MS = 20_000L

        // El Debounce por app: no relanzar la PUERTA en bucle.
        private const val WALL_DEBOUNCE_MS = 4000L

        // v6.9.11 (EL REFLEJO · LA EVIDENCIA MANDA): gracia de la
        // entrega del ocaso. El ocaso dura 3,3 s — la gracia vieja de
        // 3 s era MÁS CORTA que su propio decorado: un enemigo visto
        // justo antes del disparo ya estaba «rancio» al abrirse el
        // cielo. 5 s cubre el decorado COMPLETO.
        private const val REFLEJO_GRACE_MS = 5_000L

        // ── v6.9.9 (EL PULSO RESTAURADO): el reloj del reintento —
        // exactamente los tiempos de 6.9.7 (600 ms / 8 s / 2,5 s).
        private const val PULSE_MS = 600L
        private const val PULSE_TTL_MS = 8_000L
        private const val PULSE_FOCUS_GRACE_MS = 2_500L
        // v6.8.0.1: SHIELD_DEBOUNCE_MS y todo el Escudo — retirados con
        // la pantalla del muro (ver LA DEMOLICIÓN DEL ESCUDO arriba).
        // Si el pase venció y Flutter no reaccionó, actuamos nosotros.
        private const val EXPIRY_GRACE_MS = 5000L
        // Asedio PiP: mientras dure, kill cada 3 s al enemigo flotante.
        private const val SIEGE_MS = 90_000L
        private const val SIEGE_KILL_EVERY_MS = 3000L
        // Ventana LRU de RESUMED (split-screen / quick-switch).
        private const val RECENT_WINDOW_MS = 12_000L
        private const val RECENT_MAX = 8

        // v6.9.2 (EL FARO · RE-BARRIDO): ventana FIJA de re-lectura. Los
        // eventos pueden volverse visibles en la base TARDE (flush
        // perezoso del OEM: el cursor incremental jamás los relee). El
        // faro re-barrre los últimos 30 s cada tick y los rescata.
        private const val RESCAN_MS = 30_000L
        // v6.9.2: la evidencia de partida CADUCA — solo una partida
        // vista hace <15 s desactiva al testigo (issue Google
        // 309104474: lastTimeUsed miente navegando desde RECIENTES).
        private const val DEPARTURE_EVIDENCE_MS = 15_000L
        // v6.9.2: ventana del crossCheck amplia (45 s — con el flush
        // perezoso, la fila del enemigo ni entraba en los 8 s viejos) y
        // lag tolerado en silencio de stream (45 s) SIEMPRE que el uso
        // supere el sello del muro (el sello mata a los fantasmas del
        // kill — v6.8.1.1).
        private const val CROSS_WINDOW_MS = 45_000L
        private const val CROSS_LAG_SILENT_MS = 45_000L
        // v6.9.2: primer plano sin refresco (eventos ni testigos) durante
        // 60 s = conocimiento RANCIO → se degrada a desconocido.
        private const val FOREGROUND_STALE_MS = 60_000L

        // v6.9.8 (LA SALUD DEL VELO): un velo vivo SIN pase durante más
        // de 30 s es un cadáver con el candado puesto — retiro forzoso.
        // (El del pase vive lo que el pase: horas si hace falta.)
        private const val VELO_ZOMBIE_MS = 30_000L

        // ── v6.9.12 (LA JUSTICIA DE LA LIGA): EL LIBRO DEL GUARDIÁN ──
        // El Director: «no quiero que se trampee por ese método». El
        // método: batería restringida → HyperOS congela al guardián →
        // nadie expulsa ni cobra pases → el fuego se acumula gratis.
        // La cura es la REGLA DEL TESTIGO aplicada al guardián: el Muro
        // firma latidos en disco; el Testigo (Dart) lee el libro y sin
        // latidos el día NO cuenta (racha congelada, 0 pasivo, liga
        // cerrada). «El que apaga al árbitro con la batería, no juega
        // el partido.»
        private const val GUARDIAN_PREFS = "fuego_guardian"
        private const val GUARDIAN_BEAT_KEY = "beat_at"
        private const val GUARDIAN_BAT_KEY = "bat_exempt"
        private const val GUARDIAN_SLOTS_PREFIX = "slots_"
        private const val GUARDIAN_WHITELIST_ASKED_KEY = "whitelist_asked_day"
        private const val GUARDIAN_SLOT_MS = 5L * 60_000L   // ranura de 5 min
        private const val GUARDIAN_SLOTS_PER_DAY = 288      // 24 h / 5 min
        private const val GUARDIAN_FRESH_MS = 5L * 60_000L  // latido fresco
        private const val GUARDIAN_WRITE_EVERY_TICKS = 30L   // firma ~cada 30 s
        // v15.7 «LA CIUDADELA»
        private const val POWERSAVE_NUDGE_DELAY_MS = 2L * 3600_000L  // 2 h de evidencia
        private const val POWERSAVE_SINCE_KEY = "ciudadela.powersave.since"
        private const val CONSOLE_MIN_REFRESH_MS = 30_000L  // v15.6: piso consola
        private const val CENTINELA_TICK_MS = 300L          // v15.6: antirrebote toque

        // UsageEvents.Event: constantes reales (alias confirmados API 29).
        private const val EV_RESUMED = 1    // ACTIVITY_RESUMED == MOVE_TO_FOREGROUND
        private const val EV_PAUSED = 2     // ACTIVITY_PAUSED  == MOVE_TO_BACKGROUND
        private const val EV_USER_TOUCH = 7 // USER_INTERACTION: quién RECIBE toques
        private const val EV_STOPPED = 23   // ACTIVITY_STOPPED (API 29+)
        private const val EV_DESTROYED = 24 // ACTIVITY_DESTROYED

        @Volatile private var running = false
        fun isRunning(): Boolean = running

        // v6.9.3 (EL VIGILANTE): la instancia VIVA del Muro — el Vigía
        // le avisa al instante (avistamientoVentana), cero IPC.
        @Volatile var instancia: MuroService? = null
            private set

        fun start(context: Context) {
            val intent = Intent(context, MuroService::class.java)
            intent.action = ACTION_START
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (e: Exception) {
                Log.w(TAG, "No se pudo arrancar MuroService: ${e.message}")
            }
        }

        /// ¿Tiene el usuario concedido el «Acceso de uso»?
        /// (canon v4.4.1d: OPSTR_GET_USAGE_STATS + unsafeCheckOpNoThrow 29+)
        fun hasUsageAccess(context: Context): Boolean {
            return try {
                val appOps = context.getSystemService(Context.APP_OPS_SERVICE)
                        as android.app.AppOpsManager
                val mode = (if (android.os.Build.VERSION.SDK_INT >= 29) {
                    appOps.unsafeCheckOpNoThrow(
                        android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                        android.os.Process.myUid(),
                        context.packageName
                    )
                } else {
                    @Suppress("DEPRECATION")
                    appOps.checkOpNoThrow(
                        android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                        android.os.Process.myUid(),
                        context.packageName
                    )
                }) ?: android.app.AppOpsManager.MODE_DEFAULT
                mode == android.app.AppOpsManager.MODE_ALLOWED
            } catch (e: Exception) {
                false
            }
        }

        // ── v4.8.0: supervivencia OEM (investigación Flint §6.1) ──
        /// ¿Estamos exentos de la optimización de batería? Sin esto,
        /// Samsung/Xiaomi/HyperOS matan el Muro al primer rato de reposo.
        fun isBatteryExempt(context: Context): Boolean {
            return try {
                val pm = context.getSystemService(Context.POWER_SERVICE)
                        as PowerManager
                pm.isIgnoringBatteryOptimizations(context.packageName)
            } catch (_: Exception) {
                false
            }
        }

        /// Intent para pedir la exención (diálogo nativo del sistema).
        fun batteryExemptionIntent(context: Context): Intent? {
            return try {
                Intent(
                    android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                    android.net.Uri.parse("package:${context.packageName}")
                )
            } catch (_: Exception) {
                null
            }
        }

        // ── v6.9.12 (LA JUSTICIA DE LA LIGA): el libro del guardián ──
        /// Día de vigilia (04:00) en ms de época — el MISMO corte del
        /// día que FireService._today() en Dart (canon v4.3.0). El libro
        /// y el Testigo hablan el mismo calendario.
        fun guardianDayKeyMs(nowWall: Long = System.currentTimeMillis()): Long {
            val cal = java.util.Calendar.getInstance()
            cal.timeInMillis = nowWall
            if (cal.get(java.util.Calendar.HOUR_OF_DAY) < 4) {
                cal.add(java.util.Calendar.DAY_OF_YEAR, -1)
            }
            cal.set(java.util.Calendar.HOUR_OF_DAY, 4)
            cal.set(java.util.Calendar.MINUTE, 0)
            cal.set(java.util.Calendar.SECOND, 0)
            cal.set(java.util.Calendar.MILLISECOND, 0)
            return cal.timeInMillis
        }

        /// Firma UN latido del guardián en el libro: marca la ranura de
        /// 5 min del día de vigilia y sella el reloj del latido + el
        /// estado de la batería. Barato (una ranura por escritura);
        /// llamado desde el tick (~cada 30 s) y desde onCreate.
        fun marcarLatido(context: Context) {
            try {
                val ctx = context.applicationContext
                val nowWall = System.currentTimeMillis()
                val dayKey = guardianDayKeyMs(nowWall)
                val slot = ((nowWall - dayKey) / GUARDIAN_SLOT_MS).toInt()
                    .coerceIn(0, GUARDIAN_SLOTS_PER_DAY - 1)
                val sp = ctx.getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                val key = GUARDIAN_SLOTS_PREFIX + dayKey
                val cur = sp.getString(key, null)
                    ?: "0".repeat(GUARDIAN_SLOTS_PER_DAY)
                if (cur.length == GUARDIAN_SLOTS_PER_DAY && cur[slot] != '1') {
                    val chars = cur.toCharArray()
                    chars[slot] = '1'
                    sp.edit().putString(key, String(chars)).apply()
                }
                sp.edit()
                    .putLong(GUARDIAN_BEAT_KEY, nowWall)
                    .putBoolean(GUARDIAN_BAT_KEY, isBatteryExempt(ctx))
                    .apply()
            } catch (_: Exception) {}
        }

        /// ¿El guardián vive AHORA? TRUE si el servicio corre EN este
        /// proceso (el canal pregunta desde él) o si el último latido
        /// es fresco (≤ 5 min — cubre el app-cerrado-hace-un-momento).
        fun latidoFresco(context: Context): Boolean {
            if (running) return true
            return try {
                val sp = context.applicationContext
                    .getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                val beat = sp.getLong(GUARDIAN_BEAT_KEY, 0L)
                beat > 0L && System.currentTimeMillis() - beat < GUARDIAN_FRESH_MS
            } catch (_: Exception) {
                false
            }
        }

        /// Minutos testificados por el guardián en un día de vigilia
        /// (ranuras marcadas × 5). Esta es la EVIDENCIA REAL del día —
        /// no una estimación de hueco: el guardián muerto no firma.
        fun minutosGuardian(context: Context, dayKeyMs: Long): Int {
            return try {
                val sp = context.applicationContext
                    .getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                val s = sp.getString(GUARDIAN_SLOTS_PREFIX + dayKeyMs, null) ?: return 0
                if (s.length != GUARDIAN_SLOTS_PER_DAY) return 0
                s.count { it == '1' } * 5
            } catch (_: Exception) {
                0
            }
        }

        /// ¿La batería estaba exenta en el último latido firmado?
        /// (lectura del libro — sobrevive a la muerte del proceso).
        fun bateriaExentaEnLibro(context: Context): Boolean {
            return try {
                context.applicationContext
                    .getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                    .getBoolean(GUARDIAN_BAT_KEY, false)
            } catch (_: Exception) {
                false
            }
        }

        /// Poda: borrar los libros de días viejos (deja HOY y AYER).
        /// v17.7 · LA ARITMÉTICA DEL CALENDARIO (auditoría L14): «ayer»
        /// se calculaba como hoy−24 h — el día del CAMBIO DE HORA esa
        /// resta caía a las 03:00 y la clave no casaba con el corte
        /// real de la vigilia (04:00): el libro del día que CIERRA
        /// entraba en la poda y la racha se congelaba sin culpa.
        /// Ayer = MISMO cálculo de calendario del corte (un día atrás).
        fun podarLibroGuardian(context: Context) {
            try {
                val sp = context.applicationContext
                    .getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                val hoy = guardianDayKeyMs()
                val calAyer = java.util.Calendar.getInstance()
                calAyer.timeInMillis = hoy
                calAyer.add(java.util.Calendar.DAY_OF_YEAR, -1)
                val ayer = calAyer.timeInMillis
                val vivos = setOf(
                    GUARDIAN_SLOTS_PREFIX + hoy,
                    GUARDIAN_SLOTS_PREFIX + ayer
                )
                val morir = sp.all.keys.filter {
                    it.startsWith(GUARDIAN_SLOTS_PREFIX) && it !in vivos
                }
                if (morir.isNotEmpty()) {
                    val ed = sp.edit()
                    for (k in morir) ed.remove(k)
                    ed.apply()
                }
            } catch (_: Exception) {}
        }

        /// v6.9.12 (LA BATERÍA QUE NO MATA AL GUARDIÁN): el DIÁLOGO
        /// NATIVO de exención, UNA VEZ AL DÍA, desde la Activity (en
        /// primer plano — permitido). El Director lo vivió: «a mí no
        /// me funcionó hasta que lo puse en modo sin restricciones».
        /// El aviso de salud sigue de refuerzo (HyperOS a veces manda
        /// a su propio ajuste — el aviso enseña el camino completo).
        /// ── v15.0.0 · RETIRADA del ciclo diario (orden del
        /// Director: el permiso genera fricción) — sustituida por
        /// pedirExencionBateriaConEvidencia. Se conserva para el
        /// camino MANUAL (Ajustes → permisos): el usuario que QUIERE
        /// eximirse, puede.
        fun pedirExencionBateriaUnaVez(context: Context): Boolean {
            try {
                if (isBatteryExempt(context)) return false
                if (FireState.snapshotEnemies().isEmpty()) return false
                val ctx = context.applicationContext
                val sp = ctx.getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                val cal = java.util.Calendar.getInstance()
                val stamp = cal.get(java.util.Calendar.YEAR) * 1000 +
                        cal.get(java.util.Calendar.DAY_OF_YEAR)
                if (sp.getInt(GUARDIAN_WHITELIST_ASKED_KEY, -1) == stamp) return false
                sp.edit().putInt(GUARDIAN_WHITELIST_ASKED_KEY, stamp).apply()
                val intent = batteryExemptionIntent(ctx) ?: return false
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(intent)
                Log.w(TAG, "BATERÍA: diálogo de exención pedido (una vez hoy)")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "pedirExencionBateria falló: ${e.message}")
                return false
            }
        }

        // ── v15.0.0 · LA BATERÍA SIN FRICCIÓN ────────────────────────
        // La investigación del Director: «¿puede el blindaje (y su
        // pase flotante) vivir SIN el permiso de sin restricciones?».
        // Respuesta técnica (documentada en el informe RC):
        //   · Android puro: SÍ. Un FGS specialUse con notificación
        //     viva sobrevive «Optimizada» (Doze no mata FGS activos;
        //     el muro NO sondea con pantalla apagada: cero coste en
        //     reposo). La cadena de revivir (HOME + watchdog 2,5 min
        //     + boot + MY_PACKAGE_REPLACED + alarma exacta) sostiene
        //     el guardián SIN el permiso.
        //   · OEM agresivos: SUS gestores (HyperOS «Control de
        //     batería», Samsung «Deep sleep», EMUI, ColorOS…) matan
        //     servicios PERO su ajuste NO es el diálogo AOSP — y
        //     algunos ignoran hasta la exención.
        // CONCLUSIÓN DE INGENIERÍA: el diálogo diario castigaba al
        // 100% de los usuarios por un problema del ~30% de los
        // dispositivos. La nueva ley: EVIDENCIA → pedido. El
        // watchdog anota cada muerte del guardián (anotarMuerte);
        // sólo cuando el OEM está MATANDO de verdad (≥2 muertes en
        // 7 días), en un OEM agresivo, y sin exención ya concedida,
        // se abre el diálogo nativo — máx. 1 vez cada 7 días.
        private const val GUARDIAN_DEATHS_KEY = "guardian_deaths_log"
        private const val GUARDIAN_ASK_EVIDENCE_DAY = "guardian_ask_evidence_day"
        private const val GUARDIAN_ASK_EVIDENCE_STAMP = 7   // días entre pedidos

        /// ¿El fabricante tiene gestor de batería agresivo con los
        /// servicios de terceros? (dontkillmyapp.com + Flint §6.1).
        /// En Android puro (Pixel/generic) la respuesta es NO: el
        /// guardián vive sin exención y jamás se le molesta.
        fun oemAgresivo(): Boolean {
            val m = (Build.MANUFACTURER ?: "").lowercase()
            return m.contains("xiaomi") || m.contains("redmi") ||
                    m.contains("poco") || m.contains("samsung") ||
                    m.contains("huawei") || m.contains("honor") ||
                    m.contains("oppo") || m.contains("realme") ||
                    m.contains("oneplus") || m.contains("vivo") ||
                    m.contains("iqoo") || m.contains("meizu") ||
                    m.contains("tecno") || m.contains("infinix")
        }

        /// El watchdog (o el START_STICKY tardío) firma cada muerte
        /// del guardián: sello de tiempo en disco. Es la EVIDENCIA
        /// que decide si el usuario necesita oír hablar de batería.
        fun anotarMuerteGuardian(context: Context) {
            try {
                val ctx = context.applicationContext
                val sp = ctx.getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                val now = System.currentTimeMillis()
                val muertes = leerMuertes(sp)
                muertes.add(now)
                // conserva sólo los últimos 7 días
                val vivas = muertes.filter { now - it <= 7L * 24 * 3600_000L }
                sp.edit().putString(
                    GUARDIAN_DEATHS_KEY,
                    vivas.joinToString(",") { it.toString() }
                ).apply()
            } catch (_: Exception) {}
        }

        private fun leerMuertes(sp: android.content.SharedPreferences): MutableList<Long> {
            val crudo = sp.getString(GUARDIAN_DEATHS_KEY, "") ?: ""
            return crudo.split(",").mapNotNull { it.toLongOrNull() }.toMutableList()
        }

        // ── v15.7 «LA CIUDADELA» · EL TESTIGO DE CONGELACIÓN ────────
        /// Instante del último tick REAL del muro (elapsedRealtime).
        /// Lo lee el watchdog: firma fresca = muro vivo de verdad.
        @Volatile private var lastTickAtMs: Long = 0L

        /// ¿Está el ahorro de batería ACTIVO ahora mismo?
        fun isPowerSaveMode(context: Context): Boolean {
            return try {
                val pm = context.getSystemService(Context.POWER_SERVICE)
                        as PowerManager
                pm.isPowerSaveMode
            } catch (_: Exception) {
                false
            }
        }

        /// Umbral de zombificación: sin ticks reales durante este
        /// tiempo con el proceso vivo = congelado (DuraSpeed/MIUI).
        /// 45 s = 45 ticks perdidos de 1 s (el re-barrido de RESCAN_MS
        /// es 30 s: al despertar, un ciclo completo repone todo).
        private const val ZOMBIE_THRESHOLD_MS = 45_000L

        /// Firma del tick — la escribe el bucle del motor en CADA tick.
        private fun firmarTickVivo() {
            lastTickAtMs = SystemClock.elapsedRealtime()
        }

        /// ¿Late el muro DE VERDAD? (proceso vivo Y ticks frescos).
        /// El watchdog ya no se fía de isRunning() solo: congelado
        /// también «corre» (el FGS existe) pero no late.
        fun isAliveAndKicking(): Boolean {
            if (!running) return false
            val last = lastTickAtMs
            if (last == 0L) return true  // aún sin firma: no acusar
            return SystemClock.elapsedRealtime() - last < ZOMBIE_THRESHOLD_MS
        }

        /// ¿El guardián murió hace menos de 7 días? (la evidencia
        /// mínima para que el aviso de batería hable).
        fun tieneMuerteReciente(): Boolean {
            return try {
                val sp = instancia?.getSharedPreferences(
                    GUARDIAN_PREFS, Context.MODE_PRIVATE
                )
                if (sp == null) false
                else {
                    val ahora = System.currentTimeMillis()
                    leerMuertes(sp).any { ahora - it <= 7L * 24 * 3600_000L }
                }
            } catch (_: Exception) { false }
        }

        /// El pedido CON EVIDENCIA (la nueva ley): sólo si el OEM
        /// está matando al guardián de verdad.
        fun pedirExencionBateriaConEvidencia(context: Context): Boolean {
            try {
                if (isBatteryExempt(context)) return false
                if (FireState.snapshotEnemies().isEmpty()) return false
                if (!oemAgresivo()) return false    // Android puro: sin fricción
                val ctx = context.applicationContext
                val sp = ctx.getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                // ¿evidencia de muertes? ≥2 en 7 días
                val ahora = System.currentTimeMillis()
                val muertes = leerMuertes(sp).filter { ahora - it <= 7L * 24 * 3600_000L }
                if (muertes.size < 2) return false
                // ¿ya se pidió hace poco? máx. 1 vez / 7 días
                val ultima = sp.getLong(GUARDIAN_ASK_EVIDENCE_DAY, 0L)
                if (ultima > 0 && ahora - ultima < GUARDIAN_ASK_EVIDENCE_STAMP * 24L * 3600_000L) {
                    return false
                }
                sp.edit().putLong(GUARDIAN_ASK_EVIDENCE_DAY, ahora).apply()
                val intent = batteryExemptionIntent(ctx) ?: return false
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(intent)
                Log.w(TAG, "BATERÍA: diálogo con EVIDENCIA (${muertes.size} muertes del guardián en 7 días)")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "pedirExencionBateriaConEvidencia falló: ${e.message}")
                return false
            }
        }

        // ── v15.0.0 · LA SALUD DE LAS ALARMAS ────────────────────────
        // Android 14+ (targetSdk 34+): SCHEDULE_EXACT_ALARM se niega
        // POR DEFECTO a las instalaciones nuevas — la expiración del
        // pase, el atardecer T-30 y el revive exacto del watchdog
        // caen en silencio a set() inexacto (lotes de hasta ~15 min
        // en reposo). Se ofrece el ajuste UNA VEZ por instalación
        // (Activity del sistema, desde primer plano, sólo con
        // enemigas armadas). El silencio de siempre, muerto.
        fun saludAlarmas(context: Context): Boolean {
            return try {
                val am = context.getSystemService(Context.ALARM_SERVICE)
                        as android.app.AlarmManager
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) am.canScheduleExactAlarms()
                else true
            } catch (_: Exception) { true }
        }

        fun pedirAlarmasExactasUnaVez(context: Context): Boolean {
            try {
                if (saludAlarmas(context)) return false
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return false
                if (FireState.snapshotEnemies().isEmpty()) return false
                val ctx = context.applicationContext
                val sp = ctx.getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
                if (sp.getBoolean("alarmas_exactas_pedidas", false)) return false
                sp.edit().putBoolean("alarmas_exactas_pedidas", true).apply()
                val intent = android.content.Intent(
                    android.provider.Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                    android.net.Uri.parse("package:${ctx.packageName}")
                )
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(intent)
                Log.w(TAG, "ALARMAS: ajuste de alarmas exactas ofrecido (Android 14+)")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "pedirAlarmasExactasUnaVez falló: ${e.message}")
                return false
            }
        }

        // ── v6.9.10 (EL FARO QUE HABLA): la salud que HABLA ──────────
        /// El estado de los permisos críticos, legible desde cualquier
        /// componente (consola viva + barridos de salud).
        fun saludUsage(context: Context): Boolean = hasUsageAccess(context)

        fun saludOverlay(context: Context): Boolean {
            return Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                    android.provider.Settings.canDrawOverlays(context)
        }

        fun saludBateria(context: Context): Boolean = isBatteryExempt(context)

        /// Canal de salud (HIGH: el primer post es heads-up, único).
        private fun canalSalud(context: Context) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                            as NotificationManager
                    val ch = NotificationChannel(
                        SALUD_CHANNEL_ID, "El guardián necesita algo",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Permisos revocados por el sistema: sin ellos el muro no ve o no pinta"
                    }
                    nm.createNotificationChannel(ch)
                }
            } catch (_: Exception) {}
        }

        /// P1 CURADA: el «Acceso de uso» negado ya no es silencio — aviso
        /// con intent DIRECTO al ajuste. Devuelve true si lo publicó.
        @Volatile private var nudgeUsoPosted = false
        fun nudgeUso(context: Context): Boolean {
            if (nudgeUsoPosted) return false
            try {
                canalSalud(context)
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                val pi = PendingIntent.getActivity(
                    context, 3,
                    Intent(android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                val n = NotificationCompat.Builder(context, SALUD_CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.ic_menu_view)
                    .setContentTitle("EL MURO ESTÁ CIEGO")
                    .setContentText(
                        "Sin «Acceso de uso» no puede ver qué app abres. " +
                                "Toca para concederlo."
                    )
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build()
                nm.notify(NUDGE_USO_ID, n)
                nudgeUsoPosted = true
                Log.w(TAG, "SALUD: acceso de uso NEGADO — aviso publicado")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "nudgeUso falló: ${e.message}")
                return false
            }
        }

        fun cancelNudgeUso(context: Context) {
            if (!nudgeUsoPosted) return
            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                nm.cancel(NUDGE_USO_ID)
                nudgeUsoPosted = false
            } catch (_: Exception) {}
        }

        /// P4 CURADA: «Mostrar sobre otras apps» negado — aviso con
        /// intent directo al ajuste de ESTE paquete.
        @Volatile private var nudgeOverlayPosted = false
        fun nudgeOverlay(context: Context): Boolean {
            if (nudgeOverlayPosted) return false
            try {
                canalSalud(context)
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                val intent = Intent(
                    android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    android.net.Uri.parse("package:${context.packageName}")
                )
                val pi = PendingIntent.getActivity(
                    context, 4, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                val n = NotificationCompat.Builder(context, SALUD_CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.ic_menu_view)
                    .setContentTitle("EL MURO NO PUEDE PINTAR")
                    .setContentText(
                        "«Mostrar sobre otras apps» fue revocada: sin ella no " +
                                "hay ventana flotante ni atardecer. Toca para concederla."
                    )
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build()
                nm.notify(NUDGE_OVERLAY_ID, n)
                nudgeOverlayPosted = true
                Log.w(TAG, "SALUD: overlay NEGADO — aviso publicado")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "nudgeOverlay falló: ${e.message}")
                return false
            }
        }

        fun cancelNudgeOverlay(context: Context) {
            if (!nudgeOverlayPosted) return
            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                nm.cancel(NUDGE_OVERLAY_ID)
                nudgeOverlayPosted = false
            } catch (_: Exception) {}
        }

        /// Batería con restricciones (HyperOS matará al guardián).
        @Volatile private var nudgeBateriaPosted = false
        fun nudgeBateria(context: Context): Boolean {
            if (nudgeBateriaPosted) return false
            try {
                canalSalud(context)
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                val intent = batteryExemptionIntent(context) ?: return false
                val pi = PendingIntent.getActivity(
                    context, 5, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                // v15.7 «LA CIUDADELA» · LA GUÍA DE LOS DOS PASOS: la
                // evidencia del bugreport (DuraSpeed hibernando al
                // guardián con el Centinela vivo) exige DOS gestos en
                // DOS sitios distintos. El aviso enseña AMBOS, con el
                // texto completo desplegable (BigText) y el toque abre
                // el PASO 2 (diálogo nativo de exención).
                val n = NotificationCompat.Builder(context, SALUD_CHANNEL_ID)
                    .setSmallIcon(android.R.drawable.ic_menu_view)
                    .setContentTitle("EL AHORRO DE BATERÍA CONGELA AL GUARDIÁN")
                    .setContentText("Dos pasos y FUEGO respira siempre — toca para el paso 2")
                    .setStyle(
                        NotificationCompat.BigTextStyle().bigText(
                            "El ahorro de batería de HyperOS congela al guardián " +
                            "aunque esté vivo: por eso la carta a veces sale y a veces no.\n\n" +
                            "PASO 1 — Fija FUEGO en Recientes: abre Recientes, mantén " +
                            "pulsada la tarjeta de FUEGO → candado 🔒.\n\n" +
                            "PASO 2 — Exención de batería: toca este aviso y concede " +
                            "«Permitir» en el diálogo del sistema."
                        )
                    )
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setCategory(NotificationCompat.CATEGORY_RECOMMENDATION)
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .build()
                nm.notify(NUDGE_BATERIA_ID, n)
                nudgeBateriaPosted = true
                Log.w(TAG, "SALUD: batería restringida — aviso publicado")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "nudgeBateria falló: ${e.message}")
                return false
            }
        }

        fun cancelNudgeBateria(context: Context) {
            if (!nudgeBateriaPosted) return
            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
                        as NotificationManager
                nm.cancel(NUDGE_BATERIA_ID)
                nudgeBateriaPosted = false
            } catch (_: Exception) {}
        }

        /// P4 CURADA — LA REACCIÓN SIN TEATRO: el encuentro pide la carta
        /// pero el permiso de overlay está caído. Hasta v6.9.9 este
        /// camino era SILENCIO ABSOLUTO (el usuario dentro de la
        /// enemiga, sin ventana, sin vibración apreciable, sin
        /// expulsión). Ahora el muro NUNCA se queda mudo: expulsión
        /// dura de verdad (cover + PiP-aware + kill) + asedio + aviso
        /// que enseña a re-conceder. Compartida por el Muro y la
        /// guardia autónoma del Vigía — mismas leyes, misma boca.
        fun reaccionSinTeatro(context: Context, pkg: String) {
            Log.w(
                TAG,
                "SIN TEATRO (overlay NEGADO): expulsión dura sobre $pkg — " +
                        "la carta no puede nacer, el muro no calla"
            )
            try {
                val vib = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vib.vibrate(
                        VibrationEffect.createWaveform(
                            longArrayOf(0, 400, 150, 400), -1
                        )
                    )
                } else {
                    @Suppress("DEPRECATION")
                    vib.vibrate(500)
                }
            } catch (_: Exception) {}
            FuegoPip.expel(context, listOf(pkg), kill = true)
            nudgeOverlay(context)
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private var pollRunnable: Runnable? = null
    private var usageStatsManager: UsageStatsManager? = null
    private var screenReceiver: BroadcastReceiver? = null

    // ─── Estado del sondeo ────────────────────────────────────────────
    private var lastEventTs = 0L
    private var foregroundPkg = ""
    private var previousPkg = ""
    private var lastWallAt = 0L
    private var lastWallPkg = ""
    private var lastExpiryActedAt = 0L
    private var lastEnemySeenAt = 0L
    private var lastSiegeKillAt = 0L
    private var idleSince = 0L
    private var burstTicksLeft = 0
    private var tickCount = 0L

    // v6.8.1 (EL FIN DEL BUCLE): el último RESUMED de cualquier paquete
    // — la «evidencia de partida» que desactiva al crossCheck cuando el
    // usuario YA se fue del enemigo (ver EV_RESUMED y crossCheckLastUsed).
    private var lastResumedPkg = ""
    private var lastResumedAt = 0L

    // v6.7.0 (EL RETORNO · EL AGUJERO DE RECIENTES): cuándo vimos el
    // ÚLTIMO evento de uso. Si la pantalla está encendida y el flujo
    // de eventos lleva >2,5 s callado, el OEM (MIUI/HyperOS trucados)
    // está ESTRANGULANDO queryEvents — la red secundaria
    // (crossCheckLastUsed) pasa de «cada 5 ticks» a CADA TICK.
    private var lastEventSeenWall = 0L

    // v6.9.2 (EL FARO): reloj de frescura del primer plano y el estado
    // previo de la carta. Un foregroundPkg sin eventos ni testigos
    // durante >60 s es conocimiento RANCIO (stream estrangulado) y se
    // degrada a desconocido — los testigos vuelven a decidir. Y una
    // carta que CAE sin pase vigente = el usuario resolvió y está en
    // casa: el primer plano vuelve a ser la casa (fin del fantasma que
    // re-martillaba la puerta sobre el hogar).
    private var foregroundFreshAt = 0L
    private var wasCartaUpLastTick = false

    // v6.9.3 (EL VIGILANTE): salud del Vigía — barrido cada 30 ticks.
    private var vigilanteOnLast: Boolean? = null
    private var vigilanteNudgePosted = false

    // v6.9.8 (EL REFLEJO): reloj de vida del velo — el guardián de
    // la salud del candado isRunning() (ver tick §4.6).
    private var atardecerVivoDesde = 0L

    // ── v6.9.10 (EL FARO QUE HABLA): LA CONSOLA VIVA ─────────────
    // La última decisión del guardián, en palabras, con su reloj —
    // el Director la lee en la notificación permanente sin logcat:
    // «REFLEJO sobre com.whatsapp (hace 12 s)», «carta diferida:
    // engranaje girando», «velo zombi retirado»… El diagnóstico ya
    // no vive solo en el logcat que nadie lee: vive en la pantalla.
    private var ultimaAccionDesc = "guardián armado — esperando el primer tick"
    private var ultimaAccionAt = 0L

    /// Anota la última acción del guardián para la consola viva.
    private fun anotarAccion(desc: String) {
        ultimaAccionDesc = desc
        ultimaAccionAt = System.currentTimeMillis()
    }

    /// v6.8.0 (EL INTERCEPTOR): el goHome() genérico (ACTION_MAIN +
    // CATEGORY_HOME) está DEMOLIDO con su campo — era la causa del
    // «me saca de youtube y SIGUE el pip»: el intent HOME dispara
    // onUserLeaveHint en el enemigo → YouTube se encogía a PiP en
    // vez de morir. La casa SIEMPRE se lanza explícita y con
    // NO_USER_ACTION (FuegoPip.coverHome).

    // v6.8.0.1 (LA DEMOLICIÓN DEL ESCUDO): ShieldOverlay — la pantalla
    // negra «E L   M U R O» — está RETIRADA por pedido expreso del
    // Director («quita la pantalla del muro, sigue saliendo», dos
    // rondas). Sus dos funciones quedan cubiertas sin pantalla:
    //   • anti-flash  → LA CARTA (PaseFlotante) ya es una ventana
    //     TYPE_APPLICATION_OVERLAY: se pinta en ~16 ms, sin activity
    //     que inflar. No hay flash que cubrir.
    //   • anti-PiP    → FuegoPip (expandir + cubrir + kill) y el
    //     asedio (kill cada 3 s) matan al vídeo flotante de verdad.
    // Una sola superficie de decisión: LA CARTA. Nada más parpadea.

    /// Ledger por paquete: cuándo se levantó el muro para cada enemigo.
    /// Solo los eventos del enemigo POSTERIORES a su muro son «ataques
    /// nuevos» (split-screen, quick-switch, recents) — los anteriores
    /// ya fueron juzgados.
    private val wallLedger = HashMap<String, Long>()

    /// v17.7.2 · EL SELLO TRAS EL KILL (auditoría nativa #1 — el bucle
    /// de la carta sobre el launcher): algunos OEM refrescan
    /// lastTimeUsed del enemigo AL MATARLO (documentado v6.8.1.1 a
    /// propósito del asedio). Ese «uso fantasma» — posterior al sello
    /// que estampó el muro al LEVANTAR la carta — cruzaba los tres
    /// filtros del crossCheck y re-levantaba la carta SOBRE EL
    /// LAUNCHER, en bucle, cada vez que la resolución mataba al
    /// enemigo. Este sello se estampa DESPUÉS del kill (con 3 s de
    /// margen hacia adelante: la víctima del kill no puede testificar)
    /// y también refresca el debounce de expiración. La re-entrada
    /// REAL del usuario no se pierde: el camino primario (EV_RESUMED)
    /// no consulta el ledger.
    fun sellarEnemigo(pkg: String) {
        if (pkg.isEmpty()) return
        try {
            wallLedger[pkg] = System.currentTimeMillis() + 3_000L
            lastExpiryActedAt = SystemClock.elapsedRealtime()
            Log.i(TAG, "sello tras kill: $pkg (3 s de gracia anti-fantasma)")
        } catch (_: Exception) {}
    }

    /// v14.63 · EL BARRIDO PiP VIVO — el reloj de la última carta que
    /// el barrido levantó por paquete (la carta del barrido no
    /// martilla: una por minuto — la doctrina anti-martillo).
    private val barridoCartaAt = HashMap<String, Long>()

    /// LRU de RESUMED recientes (ventana 12 s): la trampa anti
    /// split-screen y anti quick-switch.
    private val recentResumed = LinkedHashMap<String, Long>(16, 0.75f, true)

    /// Asedio PiP: enemigo → hora en que se armó el asedio.
    private val sieges = HashMap<String, Long>()

    /// Paquete con firma PiP (PAUSED sin STOPPED posterior).
    private var pipSuspect = ""

    /// v4.8.0: enemigos vistos durante el pase vigente. Cuando el pase
    /// muere, TODOS caen (incluidos sus PiP flotantes) — la puerta se
    /// cierra de golpe, no gotea.
    private val enemiesSeenDuringPass = HashSet<String>()
    private var passWasValidLastTick = false

    // v6.9.9 (EL PULSO RESTAURADO): el encuentro diferido — target,
    // deadline y runnable del latido de 600 ms (ver scheduleCover).
    private var pulsoTarget = ""
    private var pulsoDeadline = 0L
    private var pulsoRunnable: Runnable? = null

    // v6.9.11 (LA EVIDENCIA MANDA): cuándo se armó el encuentro
    // diferido — su partida solo es cierta con un RESUMED de OTRO
    // paquete POSTERIOR a este instante (no basta el primer plano
    // fantasma del pasillo de RECIENTES).
    private var pulsoArranqueAt = 0L

    // v6.9.11 (LA FUGA): objetivo del ocaso vivo. Mientras el reflejo
    // corre, cualquier RESUMED NUEVO de OTRO paquete = el usuario
    // dejó el encuentro → el velo se retira YA (no persigue a quien
    // se va) y el encuentro queda sellado.
    @Volatile private var reflejoTargetPkg = ""

    // ─── Ciclo de vida ────────────────────────────────────────────────
    override fun onCreate() {
        super.onCreate()
        running = true
        instancia = this
        // v6.3.0 (AUDITORÍA · MURO CIEGO TRAS REINICIO): restaurar el
        // núcleo del muro (enemigas + pase vigente) ANTES del primer
        // tick. Hasta v6.2.1 este servicio renacía con las listas
        // VACÍAS tras un reboot o una actualización — el usuario podía
        // abrir cualquier enemiga sin bloqueo hasta volver a abrir
        // FUEGO a mano. Con attach(), el muro armado sigue armado.
        FireState.attach(this)
        // v6.3.0: ¿murió el proceso a mitad de un duck de audio? El
        // volumen del sistema es estado GLOBAL — devolverlo ya.
        recoverDuckVolume()
        usageStatsManager =
            getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        createChannel()
        startForegroundWithNotification()
        registerScreenReceiver()
        // v6.9.12 (EL LIBRO DEL GUARDIÁN): el primer latido se firma EN
        // CREAR — el Testigo pregunta por el canal nada más abrir FUEGO
        // y el libro ya debe tener HOY una ranura firmada. Y de paso,
        // poda los libros de días viejos (HOY y AYER se quedan).
        // (El DIÁLOGO de exención de batería NO se pide aquí: un
        // Service en background no puede abrir activities en 10+ —
        // lo pide MainActivity.onResume, en primer plano.)
        marcarLatido(this)
        podarLibroGuardian(this)
        // v14.58 · P3 · LA DETECCIÓN FRESCA SIN ESPERAR A DART —
        // la lista de restringidas sólo se refrescaba cuando el
        // motor Dart corría (FireService._load): un juego instalado
        // esta mañana vigilaba contra la lista AYER hasta que el
        // usuario abriera FUEGO. El Muro re-escanea SOLO al nacer
        // (juegos + navegadores + social/vídeo por categoría) y hace
        // la UNIÓN con la lista persistida: un SUBCONJUNTO de lo que
        // Dart computaría — nunca restringe de más, sólo deja menos
        // huecos. Cuando Dart corre, SU verdad (defaults + blacklist
        // del usuario + detectores) la sobreescribe como siempre.
        refrescarDeteccionNativa()
        // v6.7.0 (EL AGUJERO DE RECIENTES · WATCHDOG): alarma inexacta
        // cada 10 min que REVIVE el muro si el OEM lo mató (MIUI congela
        // procesos de servicios en primer plano). La alarma vive en el
        // sistema: sobrevive a la muerte del proceso. No despierta al
        // móvil (ELAPSED_REALTIME, no _WAKEUP) — solo actúa cuando el
        // usuario ya está usando el dispositivo.
        MuroWatchdogReceiver.schedule(this)
        Log.i(TAG, "MuroService v4 creado — Faro (1 s) + Vigilante (instantáneo)")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startForegroundWithNotification()
        // v17.9.5 · LA LEY DEL GUARDIÁN OCIOSO (verdad cazada por el
        // monkey real del CI, ciclo 15): un FGS latiendo cada segundo en
        // una casa SIN muros es grasa pura — roba el aire al resto del
        // sistema y el launcher del sistema muere de ANR bajo la carga.
        // Si el núcleo restaurado (FireState.attach) no tiene NADA que
        // vigilar — cero enemigas, cero bloqueadas, sin pase ni peaje
        // vivo — el guardián se retira con dignidad (stopSelf). Quien
        // arme paredes (Dart vía MainActivity, la carta, el peaje) vuelve
        // a llamar MuroService.start(): ahí el núcleo respira y el
        // guardián vuelve a su puesto.
        val hayParedes = runCatching {
            FireState.restrictedApps.isNotEmpty() ||
                FireState.fullyBlockedApps.isNotEmpty() ||
                FireState.passActive ||
                FireState.inPeajeMode
        }.getOrDefault(true) // si el núcleo no respira, por prudencia: vigilar
        if (!hayParedes) {
            Log.i(TAG, "Muro sin paredes armadas: el guardián se retira (stopSelf)")
            running = false
            stopSelf()
            return START_NOT_STICKY
        }
        startPolling()
        // v15.6 · EL CENTINELA: tras arrancar el motor, armarlo si hay
        // enemigas y no estamos en primer plano (proceso perceptible →
        // MIUI SmartPower no lo congela jamás).
        armarCentinelaSiCorresponde()
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // El usuario barrió la app de recientes: el guardián NO se va.
        Log.w(TAG, "Task removed — re-armando el sondeo")
        handler.postDelayed({ startPolling() }, 800)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        running = false
        instancia = null
        pollRunnable?.let { handler.removeCallbacks(it) }
        pollRunnable = null
        // v6.9.9: el pulso muere con su dueño.
        cancelCover()
        unregisterScreenReceiver()
        // La carta muere con su dueño (v6.8.0.1: el escudo ya no existe).
        PaseFlotante.drop()
        Log.i(TAG, "MuroService destruido")
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // ─── Pantalla: ON/OFF (ahorro + precisión donde importa) ──────────
    private fun registerScreenReceiver() {
        if (screenReceiver != null) return
        screenReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    Intent.ACTION_SCREEN_OFF -> {
                        // Nada puede pasar con la pantalla muerta: pausa
                        // total del sondeo (la batería lo agradece) y la
                        // carta se retira (su cuenta no tiene público).
                        pausePolling()
                        AtardecerOverlay.cancelReflejo(applicationContext)
                        PaseFlotante.drop()
                    }
                    Intent.ACTION_SCREEN_ON, Intent.ACTION_USER_PRESENT -> {
                        // Ráfaga: los ataques se agrupan justo tras
                        // encender/desbloquear (notificaciones acumuladas).
                        burstTicksLeft = BURST_TICKS
                        lastEventTs = 0L // re-sincronizar desde ahora
                        startPolling()
                    }
                }
            }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
        }
        try {
            // v6.9.10: flag explícito en 33+ (targetSdk 36 — el mismo
            // patrón que MainActivity; las emisiones del sistema lo
            // respetan sin romper nada).
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(screenReceiver, filter)
            }
        } catch (e: Exception) {
            Log.w(TAG, "screenReceiver no registrado: ${e.message}")
        }
    }

    private fun unregisterScreenReceiver() {
        try {
            screenReceiver?.let { unregisterReceiver(it) }
        } catch (_: Exception) {}
        screenReceiver = null
    }

    // ─── Notificación permanente (servicio en primer plano) ──────────
    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // v15.7 «LA CIUDADELA» · CANAL PERCEPTIBLE: bajo ahorro
            // de batería, MIUI demora los servicios cuya notificación
            // NO es perceptible (IMPORTANCE_MIN vive en la banda que
            // Battery Saver congela primero — la evidencia del
            // bugreport). IMPORTANCE_LOW: sin sonido, sin badge, sin
            // heads-up (idéntico al ojo del Director), pero el
            // servicio cuenta como PERCEPTIBLE para el scheduler del
            // OEM — la banda de reproductores y navegadores.
            val channel = NotificationChannel(
                CHANNEL_ID,
                "El Muro vela",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Guardia de FUEGO contra apps enemigas"
                setShowBadge(false)
                // v15.7: sonido EXPLÍCITAMENTE nulo — la importancia
                // LOW no suena por defecto, pero lo dejamos firmado
                // para que ninguna migración de canal lo despierte.
                setSound(null, null)
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE)
                    as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun startForegroundWithNotification() {
        val notification = construirNotificacion(
            try { VigilanteService.estaActivo(this) } catch (_: Exception) { false }
        )
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    NOTIFICATION_ID, notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                )
            } else {
                @Suppress("DEPRECATION")
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            Log.w(TAG, "startForeground falló: ${e.message}")
        }
    }

    /// v6.9.10 (EL FARO QUE HABLA): LA CONSOLA VIVA. La notificación
    /// permanente ya no es un adorno estático — es el TABLERO del
    /// guardián: cada refresco (≤2 s) enseña ticks, enemigas, pase,
    /// candados, primer plano con su frescura, la salud de los
    /// permisos (uso/overlay/batería/vigía) y la ÚLTIMA ACCIÓN con su
    /// reloj. El `when` de la notificación ES el latido: si el reloj
    /// se congela, el Muro está muerto — visible a simple vista,
    /// sin logcat. El diagnóstico del Director se convierte en «qué
    /// dice la consola», y cada puerta muda de la v6.9.9 habla.
    private fun construirNotificacion(vigilanteOn: Boolean): Notification {
        val openIntent = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val nowWall = System.currentTimeMillis()
        val enemies = FireState.snapshotEnemies()
        val passOn = try { FireState.isPassStillValid() } catch (_: Exception) { false }
        val passTxt = if (passOn) {
            val rest = (FireState.currentPassExpiry() - nowWall) / 1000L
            "sí (${(rest / 60L).coerceAtLeast(0)}m)"
        } else "no"
        val fg = if (foregroundPkg.isEmpty()) "?" else foregroundPkg
        val fgAge = if (foregroundFreshAt > 0L) {
            ((nowWall - foregroundFreshAt) / 1000L).coerceAtLeast(0).toString() + " s"
        } else "—"
        val pip = if (FuegoPip.isBusy()) 1 else 0
        val velo = if (AtardecerOverlay.isRunning()) 1 else 0
        val carta = if (PaseFlotante.isUp()) 1 else 0
        val uso = if (saludUsage(this)) "SÍ" else "NO"
        val ov = if (saludOverlay(this)) "SÍ" else "NO"
        val bat = if (saludBateria(this)) "SÍ" else "NO"
        // v6.9.12 (EL LIBRO DEL GUARDIÁN): minutos testificados HOY en
        // el libro — la evidencia que decide racha y liga. Visible en
        // la consola: el Director ve la justicia funcionando.
        val libro = minutosGuardian(this, guardianDayKeyMs())
        val accion = if (ultimaAccionAt > 0L) {
            val hace = ((nowWall - ultimaAccionAt) / 1000L).coerceAtLeast(0)
            "$ultimaAccionDesc (hace ${hace} s)"
        } else ultimaAccionDesc
        // v13.1.0: el Vigía se retiró — la consola ya no lo nombra
        // (decir «vig OFF» era pedir accesibilidad de lado).
        val compact = "t$tickCount · E${enemies.size} · pase $passTxt · " +
                "P$pip V$velo C$carta · uso $uso · ov $ov"
        val detalle = "Primer plano: $fg (fresco hace $fgAge)\n" +
                "Candados: engranaje P$pip · velo V$velo · carta C$carta\n" +
                "Salud: uso $uso · overlay $ov · batería $bat · " +
                "libro ${libro}min\n" +
                "Última acción: $accion"
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_menu_view)
            .setContentTitle("el fuego vela por ti")
            .setContentText(compact)
            .setStyle(NotificationCompat.BigTextStyle().bigText(detalle))
            .setWhen(nowWall)
            .setShowWhen(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setOngoing(true)
            .setContentIntent(openIntent)
            .build()
    }

    /// v6.9.10: refresca la consola viva.
    /// v15.6 (cura bugreport): la vieja republicaba cada 2 ticks (~2 s)
    /// — el bugreport del Director enseña la tormenta ACQ/REL de
    /// NotificationManagerService cada 2 s (16:13): el patrón que
    /// delata al Muro ante MIUI SmartPower. Ahora: SOLO cuando la
    /// FIRMA de la consola cambia (enemigas, pase, foco, candados,
    /// última acción) y con piso de 30 s entre publicaciones. La
    /// consola vive callada; SmartPower deja de verla respirar.
    private var consolaLastHash = 0
    private var consolaLastAt = 0L
    private fun refrescarConsola(vigilanteOn: Boolean) {
        try {
            val now = SystemClock.elapsedRealtime()
            val firma = buildString {
                append(vigilanteOn); append('|')
                append(FireState.snapshotEnemies().size); append('|')
                append(try { FireState.isPassStillValid() }
                       catch (_: Exception) { false }); append('|')
                append(foregroundPkg); append('|')
                append(FuegoPip.isBusy()); append('|')
                append(AtardecerOverlay.isRunning()); append('|')
                append(PaseFlotante.isUp()); append('|')
                append(ultimaAccionDesc)
            }
            val h = firma.hashCode()
            if (h == consolaLastHash &&
                now - consolaLastAt < CONSOLE_MIN_REFRESH_MS
            ) return
            consolaLastHash = h
            consolaLastAt = now
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, construirNotificacion(vigilanteOn))
        } catch (_: Exception) {}
    }

    // ─── MOTOR: sondeo adaptativo de UsageStats ──────────────────────
    private fun startPolling() {
        if (pollRunnable != null) return
        pollRunnable = object : Runnable {
            override fun run() {
                var delay = NORMAL_MS
                try {
                    delay = tick()
                } catch (e: Exception) {
                    Log.w(TAG, "tick error: ${e.message}")
                }
                handler.postDelayed(this, delay)
            }
        }
        handler.post(pollRunnable!!)
    }

    private fun pausePolling() {
        pollRunnable?.let { handler.removeCallbacks(it) }
        pollRunnable = null
    }

    /// Un tick del motor. Devuelve el próximo intervalo (adaptativo).
    private fun tick(): Long {
        // v5.2.0 (LA DEMOLICIÓN): el latido «si la accesibilidad vive,
        // SU motor manda» se elimina con el Escudo. ESTE motor es el
        // único guardián desde ahora — sin copiloto fantasma que nunca
        // vuelve a existir.
        val usm = usageStatsManager ?: return HEARTBEAT_MS
        if (!hasUsageAccess(this)) {
            // v6.9.10 (P1 CURADA — LA CEGUERA SILENCIOSA): hasta v6.9.9
            // este retorno a los 0 ms era SILENCIO ABSOLUTO — sin log,
            // sin aviso, PARA SIEMPRE. El Muro respiraba ciego: el
            // usuario dentro de la enemiga sin ventana ni expulsión,
            // y ninguna build podía cazarlo sin logcat. Ahora la
            // consola enseña «uso NO» y el aviso de salud abre el
            // ajuste con un toque — la puerta muda habla.
            if (FireState.snapshotEnemies().isNotEmpty()) nudgeUso(this)
            refrescarConsola(vigilanteOnLast ?: false)
            return HEARTBEAT_MS
        }

        val nowWall = System.currentTimeMillis()
        val nowUp = SystemClock.elapsedRealtime()
        tickCount++
    /// v6.9.12 (EL LIBRO DEL GUARDIÁN): firma un latido cada ~30 s —
        // la evidencia con la que el Testigo decide si el día cuenta
        // para la racha y la liga. Sin firma no hay partido.
        if (tickCount % GUARDIAN_WRITE_EVERY_TICKS == 1L) {
            marcarLatido(this)
        }

        // v15.7 «LA CIUDADELA» · EL TESTIGO DE CONGELACIÓN: cada tick
        // firma su instante. El watchdog compara esta firma con el
        // reloj real: un proceso VIVO con firma VIEJA es un ZOMBIE
        // (DuraSpeed lo congeló: FGS presente, cero ticks — el patrón
        // exacto del bugreport 2026-11-16, hibernado 7 min con el
        // Centinela visible). El viejo isRunning() no podía verlo.
        firmarTickVivo()

        // 0.5) v6.9.3 (EL VIGILANTE): avistamiento pendiente de cuando
        //      el Muro estaba muerto — el Vigía lo anotó y nos arrancó;
        //      SU primer tick consume la nota (frescura de 10 s).
        val pendiente = VigilanteKernel.tomarPendiente(nowUp)
        if (pendiente.isNotEmpty()) {
            Log.w(TAG, "Consumiendo avistamiento pendiente del Vigía: $pendiente")
            avistamientoVentana(pendiente)
        }

        // 0) TRANSICIÓN DEL PASE: válido → muerto. Todo enemigo que
        //    estuvo vivo durante el pase (¡incluido su vídeo PiP!)
        //    cae en el mismo instante — y TODO corre detrás del velo
        //    NEGRO del fundido (beginHold): el usuario no ve la
        //    maquinaria, solo la noche que se abre en casa.
        val passValidNow = FireState.isPassStillValid()
        if (passWasValidLastTick && !passValidNow && enemiesSeenDuringPass.isNotEmpty()) {
            // v17.7 · LA TREGUA DEL COMPARTIR: si el pase venció en
            // plena tregua, la purga NO se pierde — se DIFIERE (el
            // usuario está compartiendo; expulsarlo ahora sería
            // bloquear el destino a mitad del gesto). El primer tick
            // libre la ejecuta (§0.4).
            if (treguaShareViva()) {
                purgaDiferidaPorTregua.addAll(enemiesSeenDuringPass)
                if (pipSuspect.isNotEmpty() &&
                    pipSuspect in FireState.snapshotEnemies()
                ) purgaDiferidaPorTregua.add(pipSuspect)
                Log.w(TAG, "Pase vencido DURANTE la tregua del compartir — purga de " +
                        "${purgaDiferidaPorTregua.size} diferida hasta el fin de la tregua")
                enemiesSeenDuringPass.clear()
            } else {
            Log.w(TAG, "El pase murió — purga de ${enemiesSeenDuringPass.size} enemigo(s) vivo(s)")
            anotarAccion("pase vencido: purga de ${enemiesSeenDuringPass.size} enemigo(s)")
            val targets = enemiesSeenDuringPass.toMutableSet()
            if (pipSuspect.isNotEmpty() &&
                pipSuspect in FireState.snapshotEnemies()
            ) targets.add(pipSuspect)
            // v6.8.0: UNA sola expulsión por vencimiento (candado de
            // FireState.claim): alarma, timer de Dart, esta purga y el
            // camino de gracia compiten — solo uno expulsa.
            val ganoPurga = FuegoPip.expelOnExpiry(this, targets)
            if (!ganoPurga) {
                // v6.9.9 (de 6.9.7): otro camino reclamó el vencimiento
                // (alarma nativa / timer de Dart) — pero el ASEDIO vela
                // IGUAL: la expulsión del ganador cubre la casa, y si el
                // usuario resbala de vuelta, el cuchillo sigue afilado.
                Log.i(TAG, "Purga: otro camino reclamó el vencimiento — el asedio vela igual")
            }
            // Backstop: si el OEM honra el kill tarde, el asedio sigue
            // apuñalando cada 3 s — GANE O PIERDA la purga (6.9.7).
            for (e in enemiesSeenDuringPass) armSiege(e)
            if (pipSuspect.isNotEmpty()) armSiege(pipSuspect)
            // v6.9.9 (EL PULSO): la purga también difiere el encuentro
            // por cada caído — si el usuario vuelve a caer en la enemiga
            // antes de que la noche se abra (o la expulsión se atasca en
            // un OEM lento), la carta sale sola cuando los candados caen.
            for (e in enemiesSeenDuringPass) scheduleCover(e)
            if (pipSuspect.isNotEmpty() &&
                pipSuspect in FireState.snapshotEnemies()
            ) scheduleCover(pipSuspect)
            // v6.9.9 (de 6.9.7): la purga volvió a la casa — el primer
            // plano ES la casa (la expulsión acaba de cubrirla). Sin
            // este reset, el próximo tick juzgaba a la enemiga recién
            // expulsada como «ataque fresco» y re-martillaba.
            foregroundPkg = packageName
            foregroundFreshAt = System.currentTimeMillis()
            lastWallPkg = ""
            enemiesSeenDuringPass.clear()
            }
        }
        passWasValidLastTick = passValidNow

        // 0.4) v17.7 · LA TREGUA DEL COMPARTIR — el reloj que vence:
        //      (a) mientras VIVE: los asedios deponen las armas (el
        //          destino del compartir no puede recibir estocadas)
        //          y la purga diferida espera; (b) al CAER (el tick
        //          que ve el vencimiento): re-evaluación EXACTA del
        //          primer plano — la purga diferida corre y si el
        //          usuario sigue en una restringida, guardEnemy la
        //          juzga en el paso (5) como siempre. Ni bucle ni
        //          carta fantasma: la re-evaluación usa el presente.
        if (treguaShareViva()) {
            if (sieges.isNotEmpty()) {
                Log.i(TAG, "TREGUA: ${sieges.size} asedio(s) depuestos mientras el usuario comparte")
                sieges.clear()
            }
        } else if (purgaDiferidaPorTregua.isNotEmpty()) {
            val targets = purgaDiferidaPorTregua.toMutableSet()
            purgaDiferidaPorTregua.clear()
            Log.w(TAG, "TREGUA vencida — purga diferida de ${targets.size} enemigo(s)")
            anotarAccion("fin de la tregua: purga de ${targets.size} enemigo(s)")
            val ganoPurga = FuegoPip.expelOnExpiry(this, targets)
            if (!ganoPurga) {
                Log.i(TAG, "Purga diferida: otro camino reclamó el vencimiento — el asedio vela igual")
            }
            for (e in targets) armSiege(e)
            // La casa vuelve a ser el frente conocido: el próximo
            // tick juzga con el mapa limpio (ley de la purga de siempre).
            foregroundPkg = packageName
            foregroundFreshAt = System.currentTimeMillis()
            lastWallPkg = ""
        }
        // v15.6: el mundo pudo cambiar (enemigas nuevas, salida de
        // casa) — el centinela se re-evalúa cada tick (barato).
        armarCentinelaSiCorresponde()
        if (passValidNow) {
            // Memoria de guerra: registrar enemigos ACTIVOS durante el
            // pase para la purga del vencimiento — v14.63: SÓLO los
            // AUTORIZADOS por el pase (los no cubiertos ya van camino
            // de su expulsión por guardEnemy; sumarlos a la purga sería
            // matar dos veces al mismo fantasma).
            if (foregroundPkg.isNotEmpty() &&
                foregroundPkg != packageName &&
                foregroundPkg in FireState.snapshotEnemies() &&
                try { FireState.isPassAuthorizedFor(foregroundPkg) }
                catch (_: Exception) { false }
            ) enemiesSeenDuringPass.add(foregroundPkg)
            if (pipSuspect.isNotEmpty() &&
                try { FireState.isPassAuthorizedFor(pipSuspect) }
                catch (_: Exception) { false }
            ) enemiesSeenDuringPass.add(pipSuspect)
            if (enemiesSeenDuringPass.size > 12) {
                // Cota de memoria: conserva los 12 más recientes.
                enemiesSeenDuringPass.clear()
                if (foregroundPkg.isNotEmpty()) enemiesSeenDuringPass.add(foregroundPkg)
                if (pipSuspect.isNotEmpty()) enemiesSeenDuringPass.add(pipSuspect)
            }
        } else {
            enemiesSeenDuringPass.clear()
        }

        // 1) LECTURA PRIMARIA — v6.9.2 (EL FARO · RE-BARRIDO): ventana
        //    FIJA de 30 s en vez del cursor incremental con solape de
        //    250 ms. Un evento puede volverse VISIBLE en la base TARDE
        //    (flush perezoso del OEM: el cursor ya pasó su milisegundo)
        //    — con el cursor incremental jamás se relee → ceguera
        //    permanente justo en el re-ataque por RECIENTES. El faro
        //    re-barrre los últimos 30 s y lo rescata: todo el procesado
        //    es idempotente (debounces, ledger, sellos), y los eventos
        //    HISTÓRICOS (ya vistos) solo alimentan a los testigos,
        //    jamás al estado.
        val events = usm.queryEvents(nowWall - RESCAN_MS, nowWall + 50)
        // v14.63 · EL BARRIDO PiP VIVO — el último tipo de evento por
        // enemigo en la ventana del Faro (la firma PAUSED-sin-STOPPED
        // leída GRATIS: ya estamos re-barrriendo estos eventos), con
        // su marca de tiempo (para distinguir el PAUSED asentado de
        // la transición PAUSED→STOPPED de un fondo normal).
        val ultimoTipoEnemigo = HashMap<String, Pair<Int, Long>>()
        val ev = UsageEvents.Event() // reutilizado en todo el bucle (cero GC)
        while (events.hasNextEvent() && events.getNextEvent(ev)) {
            val pkg = ev.packageName ?: continue
            if (pkg != packageName && pkg.isNotEmpty() &&
                pkg in FireState.snapshotEnemies()
            ) {
                ultimoTipoEnemigo[pkg] = Pair(ev.eventType, ev.timeStamp)
            }
            // «Novedad» estricta: más nuevo que TODO lo visto. Solo ella
            // mueve el reloj de silencio (el detector de OEM estrangulado
            // no puede confiarse a eventos re-barridos).
            val strictlyNew = ev.timeStamp > lastEventTs
            // «Estado»: igual-o-más-nuevo que lo visto. Los empates del
            // mismo milisegundo que el re-barrido re-procesa son
            // idempotentes (mismo paquete, mismo efecto, mismos sellos).
            val stateEligible = ev.timeStamp >= lastEventTs
            if (strictlyNew) lastEventSeenWall = nowWall
            when (ev.eventType) {
                EV_RESUMED -> {
                    if (stateEligible && pkg.isNotEmpty() && pkg != packageName) {
                        previousPkg = foregroundPkg
                        foregroundPkg = pkg
                        // v15.9 · LA ÚLTIMA ENEMIGA VISTA — la expulsión
                        // del pase ya no dependerá de que el foco se lea
                        // vivo tras revivir el proceso (OEM estrangulado).
                        try { FireState.anotarEnemigaVista(pkg) } catch (_: Exception) {}
                        // v6.9.11 (FRESCURA HONESTA): solo los eventos
                        // NUEVOS firman el reloj. El re-barrido de 30 s
                        // re-leía el MISMO evento cada tick y mantenía
                        // «fresco hace 0 s» PARA SIEMPRE — el fantasma
                        // eterno de la captura del Director (com.miui.home
                        // fresco 0 s con el usuario DENTRO de WhatsApp).
                        if (strictlyNew) foregroundFreshAt = nowWall
                        recentResumed[pkg] = ev.timeStamp
                        // v6.9.11 (LA FUGA — el velo no persigue): el
                        // usuario dejó el encuentro a mitad del ocaso —
                        // un RESUMED NUEVO de OTRO paquete es evidencia
                        // DURA de partida. El ocaso se retira AL INSTANTE
                        // (el que se va llega limpio a su destino: «si le
                        // doy a volver a la home, que me saque directo») y
                        // el encuentro queda sellado — ni bucle ni carta
                        // persiguiendo (ley v6.8.1 extendida al ocaso).
                        if (reflejoTargetPkg.isNotEmpty() && strictlyNew &&
                            pkg != reflejoTargetPkg &&
                            AtardecerOverlay.isReflejoActivo()
                        ) {
                            val objetivo = reflejoTargetPkg
                            reflejoTargetPkg = ""
                            Log.i(TAG, "FUGA del ocaso hacia $pkg — el velo se retira ya")
                            anotarAccion("fuga a $pkg a mitad del ocaso — velo retirado")
                            AtardecerOverlay.cancelReflejo(this)
                            sellarEncuentro(objetivo)
                        }
                        // v6.9.9 (de 6.9.7 · EL FOCO SE DISOLVIÓ): la
                        // carta solo tiene sentido SOBRE su enemiga. Si
                        // el foco cae en otra app (neutra o enemiga
                        // distinta) con la carta arriba, el encuentro se
                        // cerró — la carta muere sin esperar a la casa.
                        disolverCartaSiFocoNeutro(pkg)
                    } else if (stateEligible && pkg == packageName) {
                        foregroundPkg = pkg
                        if (strictlyNew) foregroundFreshAt = nowWall
                        // v15.6: en casa el proceso ya es perceptible
                        // por la actividad — el centinela se retira.
                        enCasaCentinelaFuera()
                        // v6.9.8: la vuelta a casa también mata al
                        // REFLEJO — el encuentro se cerró, el ocaso no
                        // entrega su carta sobre el hogar.
                        AtardecerOverlay.cancelReflejo(this)
                        // v6.8.1 (EL FIN DEL BUCLE): al volver a casa, la
                        // CARTA MUERE — el encuentro se dio por cerrado
                        // aunque su cuenta no hubiera acabado. El Director
                        // lo cazó: «la ventana flotante no para de salir
                        // y cuando ya has salido de la app. Está en
                        // bucle». La puerta flotante solo tiene sentido
                        // SOBRE la app enemiga; sobre la casa es un
                        // fantasma que martilla.
                        if (PaseFlotante.isUp()) {
                            Log.i(TAG, "Vuelta a casa — la carta se retira")
                            PaseFlotante.drop()
                        }
                        lastWallPkg = ""
                        // Volvimos a casa: el encuentro se dio por cerrado.
                    } else if (!stateEligible && pkg.isNotEmpty() &&
                        pkg != packageName
                    ) {
                        // HISTÓRICO (re-barrido): solo alimenta la trampa
                        // split/quick-switch — que se auto-guarda con el
                        // ledger en el paso (6).
                        recentResumed[pkg] = ev.timeStamp
                    }
                    // v6.8.1: evidencia de partida — el ÚLTIMO paquete
                    // que recibió RESUMED y cuándo. La lectura secundaria
                    // (crossCheck) la usa para NO confundir «acabo de
                    // salir del enemigo» con «ataque nuevo»: si el usuario
                    // reanudó OTRA app DESPUÉS del último uso del enemigo,
                    // no hay ataque — se fue. (El bucle también nacía aquí.)
                    // v6.9.2: solo la RESUMEDA FRESCA es evidencia — la
                    // histórica ya testificó cuando llegó.
                    if (stateEligible) {
                        lastResumedPkg = pkg
                        lastResumedAt = ev.timeStamp
                    }
                }
                EV_PAUSED -> {
                    // FIRMA PiP: la app enemiga activa se pausó SIN
                    // detenerse (onPause sin onStop = sigue viva en la
                    // ventana flotante). Android emite: PAUSED(X) →
                    // RESUMED(Y). Si X es el enemigo que estaba en
                    // primer plano → sospechoso de PiP → asedio.
                    // EXCEPCIÓN v14.63: con pase que CUBRE a esta app,
                    // su PiP está PAGADO — la purga al vencer el pase
                    // se encarga de él. Un pase que NO la cubre ya no
                    // la salva (la orden del Director: expulsar).
                    // v6.9.2: solo eventos de estado — un PAUSED histórico
                    // re-barrido no re-arma asedios viejos.
                    if (stateEligible && pkg == foregroundPkg && pkg != packageName &&
                        pkg in FireState.snapshotEnemies() &&
                        !pipPagado(pkg)
                    ) {
                        pipSuspect = pkg
                        armSiege(pkg)
                    }
                }
                EV_STOPPED, EV_DESTROYED -> {
                    if (stateEligible) {
                        if (pkg == pipSuspect) pipSuspect = ""
                        sieges.remove(pkg)
                    }
                }
                EV_USER_TOUCH -> {
                    // Detector quirúrgico: un ENEMIGO está recibiendo
                    // toques AHORA (vídeo PiP vivo, overlay de juego…)
                    // aunque el primer plano sea otro.
                    // v6.8.0: si LA CARTA está arriba, su cuenta manda —
                    // el usuario está decidiendo con la tentación a la
                    // vista (así lo pidió el Director); martillar aquí
                    // era lo que desvanecía la pantalla flotante antes
                    // de tiempo. Al resolver la carta, FuegoPip mata al
                    // PiP que haya quedado vivo.
                    // v6.8.0.1: sin Escudo — el asedio apuñala y LA
                    // CARTA decide. Nada más que levantar aquí.
                    if (PaseFlotante.isUp()) {
                        if (strictlyNew && pkg != packageName && pkg.isNotEmpty() &&
                            pkg in FireState.snapshotEnemies()
                        ) {
                            lastEnemySeenAt = nowWall
                        }
                    } else if (pkg != packageName && pkg.isNotEmpty() &&
                        pkg in FireState.snapshotEnemies() &&
                        !pipPagado(pkg)
                    ) {
                        if (stateEligible) {
                            Log.w(TAG, "USER_TOUCH del enemigo $pkg — PiP/overlay vivo")
                            lastEnemySeenAt = nowWall
                            // v6.9.11 (EL OJO VERDADERO — LA CURA DE LA
                            // CAPTURA): QUÉ app recibe los toques es la
                            // prueba MÁS FUERTE de primer plano que
                            // existe — más que el RESUMED, que el OEM
                            // traga al re-entrar por RECIENTES (issue
                            // 309104474: exactamente el pasillo donde
                            // la carta moría sellada). El mapa del
                            // primer plano ahora OBEDECE al toque: la
                            // consola dice la verdad y la entrega del
                            // reflejo encuentra a su enemigo aunque el
                            // RESUMED de su entrada nunca llegara.
                            foregroundPkg = pkg
                            // El toque es presencia: el reloj de
                            // frescura sigue vivo mientras el enemigo
                            // recibe caricias (solo eventos nuevos
                            // firman — frescura honesta v6.9.11).
                            if (strictlyNew) foregroundFreshAt = nowWall
                            // Asedio: kill cada 3 s mientras el flotante viva.
                            armSiege(pkg)
                            // LA CARTA (con su debounce de 4 s): la única
                            // superficie de decisión — sin pantalla negra.
                            guardEnemy(pkg, FireState.snapshotEnemies())
                        } else if (ev.timeStamp > (wallLedger[pkg] ?: 0L)) {
                            // v6.9.2 (EL FARO · TESTIGO HISTÓRICO): un
                            // toque del enemigo POSTERIOR a su último
                            // muro, rescatado por el re-barrido = el
                            // usuario está DENTRO aunque el RESUMED de su
                            // entrada nunca llegó visible (stream
                            // estrangulado o flush tardío). El sello del
                            // muro (wallLedger) es la línea que separa
                            // «toque nuevo» de «toque ya juzgado».
                            Log.w(
                                TAG,
                                "Re-barrido destapa toques en $pkg — el usuario sigue dentro"
                            )
                            lastEnemySeenAt = nowWall
                            armSiege(pkg)
                            guardEnemy(pkg, FireState.snapshotEnemies())
                        }
                    }
                }
            }
            if (ev.timeStamp > lastEventTs) lastEventTs = ev.timeStamp
        }

        // 1.5) v14.63 · EL BARRIDO PiP VIVO — la orden del Director:
        //      «debe funcionar incluso cuando la aplicación abierta
        //      está en Picture-in-Picture». Un enemigo que TERMINA en
        //      PAUSED ASENTADO (≥ 1,5 s sin STOPPED/DESTROYED — el que
        //      va a fondo normal se PARA enseguida) es un vídeo
        //      flotante RESPIRANDO — venga de RECIENTES, de un cambio
        //      de app o del propio PiP. Si su pase no lo cubre: asedio
        //      YA (kill cada 3 s) y la carta (una por minuto — jamás
        //      martillo).
        for ((epkg, par) in ultimoTipoEnemigo) {
            val etipo = par.first
            val ets = par.second
            if (etipo != EV_PAUSED) continue
            if (epkg == packageName || epkg.isEmpty()) continue
            if (nowWall - ets < 1500L) continue // transición sin asentar
            if (pipPagado(epkg)) continue
            pipSuspect = epkg
            armSiege(epkg)
            val ultimaCarta = barridoCartaAt[epkg] ?: 0L
            if (nowWall - ultimaCarta > 60_000L) {
                barridoCartaAt[epkg] = nowWall
                Log.w(TAG, "BARRIDO PiP VIVO: $epkg en PAUSED asentado — asedio + carta")
                anotarAccion("barrido PiP vivo: $epkg")
                guardEnemy(epkg, FireState.snapshotEnemies())
            }
        }
        if (barridoCartaAt.size > 16) {
            barridoCartaAt.entries.removeAll { nowWall - it.value > 120_000L }
        }

        // 2) LECTURA SECUNDARIA: lastTimeUsed destapa a los OEM que
        //    estrangulan queryEvents (MIUI/HyperOS trucados).
        //    v6.7.0 (EL AGUJERO DE RECIENTES): cada 5 ticks COMO MÍNIMO
        //    — y CADA TICK si el flujo de eventos lleva >2,5 s callado
        //    con la pantalla encendida (señal de OEM estrangulado: la
        //    red secundaria deja de ser «respaldo» y se vuelve la
        //    primaria). Así, el enemigo que entra por RECIENTES sin
        //    evento RESUMED cae igual por lastTimeUsed.
        val eventsSilent = lastEventSeenWall <= 0L ||
                nowWall - lastEventSeenWall > 2_500L
        if (tickCount % 5L == 0L || eventsSilent) {
            crossCheckLastUsed(usm, nowWall, eventsSilent)
        }

        // 3) Purga del LRU y del ledger (memoria acotada siempre).
        while (recentResumed.size > RECENT_MAX) {
            recentResumed.remove(recentResumed.entries.first().key)
        }
        recentResumed.entries.removeAll {
            nowWall - it.value > RECENT_WINDOW_MS * 3
        }
        if (wallLedger.size > 32) {
            wallLedger.entries.removeAll { nowWall - it.value > SIEGE_MS * 2 }
        }
        sieges.entries.removeAll { nowWall - it.value > SIEGE_MS }

        // 4) Asedio activo: el enemigo flotante sigue respirando →
        //    nueva estocada de kill cada 3 s (algunos OEM la honran).
        //    v6.8.0.1: un pase VÁLIDO depone las armas al instante —
        //    v14.63: SOLO para los asedios que el pase CUBRE (un pase
        //    de YouTube no salva al PiP de TikTok: sigue cayendo).
        if (sieges.isNotEmpty()) {
            sieges.keys.removeAll {
                try { FireState.isPassValidAndAuthorizedFor(it) }
                catch (_: Exception) { false }
            }
        }
        if (sieges.isNotEmpty()) {
            if (nowUp - lastSiegeKillAt > SIEGE_KILL_EVERY_MS) {
                lastSiegeKillAt = nowUp
                sieges.keys.forEach {
                    killProcess(it)
                    // v6.8.1.1 (REVISIÓN DE ÉLITE · MEDIO): el kill SELLA
                    // el encuentro — algunos OEM refrescan lastTimeUsed
                    // del enemigo AL MATARLO, y ese «uso fantasma» podía
                    // parecer un ataque fresco para el cross-check (con
                    // el ledger viejo y el debounce de 4 s ya vencido:
                    // carta re-levantada sobre la casa a los ~13 s — la
                    // resurrección del bucle). Sello fresco = ventana
                    // cerrada de verdad.
                    wallLedger[it] = System.currentTimeMillis()
                }
            }
        }

        // 4.5) v6.9.2 (EL FARO · EL RELOJ DE FRESCURA): dos verdades que
        //      el stream estrangulado escondía. (a) Una CARTA que cae sin
        //      pase vigente = el usuario resolvió y volvió a casa: el
        //      primer plano ES la casa — sin esto, un primer plano fantasma
        //      re-martillaba la carta sobre el hogar cada 4 s (el bucle
        //      v6.8.1 renacía por la puerta trasera). (b) Un primer plano
        //      sin refresco durante 60 s = conocimiento RANCIO: se degrada
        //      a desconocido y dejan de decidir los testigos.
        val cartaUpNow = PaseFlotante.isUp()
        if (wasCartaUpLastTick && !cartaUpNow && !passValidNow) {
            foregroundPkg = packageName
            foregroundFreshAt = nowWall
            lastWallPkg = ""
        }
        wasCartaUpLastTick = cartaUpNow
        if (foregroundPkg.isNotEmpty() && foregroundPkg != packageName &&
            foregroundFreshAt > 0L &&
            nowWall - foregroundFreshAt > FOREGROUND_STALE_MS
        ) {
            Log.i(
                TAG,
                "Primer plano rancio ($foregroundPkg, " +
                    "${nowWall - foregroundFreshAt} ms sin vida) — degradado"
            )
            foregroundPkg = ""
        }

        // v6.9.8: el pulso del velo (para el barrido de salud 4.6).
        val veloOn = AtardecerOverlay.isRunning()
        if (veloOn) {
            if (atardecerVivoDesde == 0L) atardecerVivoDesde = nowWall
        } else {
            atardecerVivoDesde = 0L
        }

        // 4.6) v6.9.8 (LA SALUD DEL VELO): isRunning()==true es un VETO
        //      para guardEnemy — un velo zombi es el APAGÓN de la
        //      carta (el bug del Director: «después no se ve NUNCA la
        //      ventana flotante»). Los velos legítimos SIN pase viven
        //      ≤12 s (hold/noche/reflejo); el del pase, lo que el pase.
        //      Sin pase y >30 s de velo: retiro FORZOSO — el candado
        //      muerto jamás vuelve a callar al Muro.
        if (veloOn && !passValidNow && atardecerVivoDesde > 0L &&
            nowWall - atardecerVivoDesde > VELO_ZOMBIE_MS
        ) {
            Log.w(
                TAG,
                "VELO ZOMBI (${(nowWall - atardecerVivoDesde) / 1000} s sin pase) — retiro forzoso"
            )
            anotarAccion("velo zombi retirado a los ${(nowWall - atardecerVivoDesde) / 1000} s")
            AtardecerOverlay.end(this)
            atardecerVivoDesde = 0L
        }

        // 5) Guardia clásica: app enemiga en primer plano.
        //    v6.7.0: eliminado el chequeo muerto contra
        //    "com.fuego.launcher.LockoutActivity" — LockoutActivity ES
        //    este paquete (el guard `pkg != packageName` ya la cubre:
        //    los eventos de uso informan PAQUETES, no actividades).
        val pkg = foregroundPkg
        if (pkg.isNotEmpty() && pkg != packageName) {
            val enemies = FireState.snapshotEnemies()
            if (pkg in enemies) {
                lastEnemySeenAt = nowWall
                guardEnemy(pkg, enemies)
            } else {
                // App permitida en uso: cadencia normal (el ataque puede
                // llegar por notificación en cualquier instante).
            }
        }

        // 6) Trampa split-screen / quick-switch: ¿algún enemigo con
        //    RESUMED reciente y POSTERIOR a su último muro?
        for ((rpkg, rts) in recentResumed) {
            if (rpkg == packageName) continue
            if (nowWall - rts > RECENT_WINDOW_MS) continue
            val enemies = FireState.snapshotEnemies()
            if (rpkg !in enemies) continue
            val wallAt = wallLedger[rpkg] ?: 0L
            if (rts > wallAt && rpkg != pkg) {
                // Ataque fresco que NO es el primer plano juzgado arriba:
                // segunda app de un split-screen o switch relámpago.
                Log.w(TAG, "Trampa split/quick-switch: $rpkg (hace ${nowWall - rts} ms)")
                lastEnemySeenAt = nowWall
                // v6.8.0.1: sin Escudo — LA CARTA es la única superficie.
                guardEnemy(rpkg, enemies)
                break
            }
        }

        // 7.5) v6.9.3 (EL VIGILANTE): salud del Vigía cada 30 ticks —
        //      la notificación permanente enseña ON/OFF y un aviso
        //      silencioso lo despierta si duerme con enemigas armadas.
        //      v6.9.10 (EL FARO QUE HABLA): el barrido crece a SALUD
        //      TOTAL — vigía + uso + overlay + batería, cada falta con
        //      su aviso de cura y cada cura con su cancelación. Y la
        //      CONSOLA VIVA late cada 2 ticks: el tablero completo en
        //      la notificación permanente, sin logcat.
        // v15.6: la consola ya no refresca por calendario (cada 2
        // ticks) — solo por CAMBIO de firma con piso de 30 s (cura
        // de la tormenta de notificaciones del bugreport).
        refrescarConsola(vigilanteOnLast ?: false)
        if (tickCount % 30L == 0L) vigilaVigilante()

        // 7) Cadencia adaptativa del siguiente tick.
        return nextDelay(nowWall)
    }

    private fun nextDelay(nowWall: Long): Long {
        // Ráfaga post-encendido: precisión máxima cuando el usuario
        // desbloquea y entra directo desde una notificación.
        if (burstTicksLeft > 0) {
            burstTicksLeft--
            return BURST_MS
        }
        // Enemigo visto hace poco: turbo (los re-ataques se agrupan).
        if (nowWall - lastEnemySeenAt < TURBO_WINDOW_MS) return TURBO_MS
        // Nuestro launcher en calma: economía (nunca peor que v2).
        if (foregroundPkg == packageName && idleSince > 0 &&
            nowWall - idleSince > IDLE_AFTER_MS
        ) return IDLE_MS
        if (foregroundPkg == packageName && idleSince == 0L) idleSince = nowWall
        if (foregroundPkg != packageName) idleSince = 0L
        return NORMAL_MS
    }

    // ─── v6.9.3 (EL VIGILANTE): el aviso del Vigía ───────────────────

    /// El Vigía (AccessibilityService) vio tomar el foco a `pkg`.
    /// Evidencia de primer plano FRESCA por definición — venga del
    /// launcher, de una notificación o de RECIENTES (el pasillo donde
    /// UsageStats miente, issue Google 309104474). Enemigo → la misma
    /// guardia de siempre (guardEnemy, con TODOS sus candados); casa →
    /// la carta muere al instante (ley v6.8.1, sin esperar al RESUMED);
    /// neutro → el mapa mental del primer plano se refresca (el reloj
    /// de frescura del Faro deja de especular).
    fun avistamientoVentana(pkg: String) {
        val ahora = System.currentTimeMillis()
        if (pkg == packageName) {
            foregroundPkg = pkg
            foregroundFreshAt = ahora
            // v6.9.8: casa = el reflejo muere sin entregar (no hay
            // carta sobre el hogar — ley v6.8.1 extendida al ocaso).
            AtardecerOverlay.cancelReflejo(this)
            if (PaseFlotante.isUp()) {
                Log.i(TAG, "Vigía: vuelta a casa — la carta se retira")
                anotarAccion("vuelta a casa — la carta se retira")
                PaseFlotante.drop()
            }
            lastWallPkg = ""
            return
        }
        foregroundPkg = pkg
        foregroundFreshAt = ahora
        // v6.9.11 (LA FUGA por el canal del Vigía): el Vigía ve enfocarse
        // a OTRO paquete mientras el ocaso del encuentro sigue vivo — el
        // usuario se fue: el velo se retira YA (no persigue) y el
        // encuentro queda sellado. La misma ley del tick, en el canal
        // que NUNCA miente.
        if (reflejoTargetPkg.isNotEmpty() && pkg != reflejoTargetPkg &&
            AtardecerOverlay.isReflejoActivo()
        ) {
            val objetivo = reflejoTargetPkg
            reflejoTargetPkg = ""
            Log.i(TAG, "Vigía: FUGA del ocaso hacia $pkg — el velo se retira ya")
            anotarAccion("Vigía: fuga a $pkg a mitad del ocaso — velo retirado")
            AtardecerOverlay.cancelReflejo(this)
            sellarEncuentro(objetivo)
        }
        val enemies = FireState.snapshotEnemies()
        if (pkg in enemies) {
            Log.w(TAG, "Vigía ve al enemigo $pkg tomar el foco — guardia YA")
            anotarAccion("Vigía ve a $pkg tomar el foco — guardia")
            lastEnemySeenAt = ahora
            guardEnemy(pkg, enemies)
        }
    }

    /// Barrido de salud: ¿el usuario activó al Vigía? La notificación
    /// permanente lo enseña (ON/OFF) y, si duerme con enemigas armadas,
    /// un aviso silencioso con enlace directo a Ajustes lo despierta.
    /// v6.9.10 (EL FARO QUE HABLA · SALUD TOTAL): el barrido ahora
    /// cubre los CUATRO permisos que mataban al guardián en silencio —
    /// Vigía, acceso de uso, overlay y batería. Cada falta publica su
    /// aviso con intent de cura (una sola vez); cada cura lo cancela.
    private fun vigilaVigilante() {
        // v13.1.0 (LA CASA NATIVA): el Vigía se retiró (orden del
        // Director — la accesibilidad no se puede pedir en Android 13+
        // fuera de Play). La consola lo dice en silencio y la SALUD
        // vela los TRES permisos que de verdad sostienen al Muro:
        // el uso es el OJO, el overlay la VOZ, la batería la vida.
        if (vigilanteOnLast != false) {
            vigilanteOnLast = false
            refrescarConsola(false)
        }
        if (saludUsage(this)) cancelNudgeUso(this) else nudgeUso(this)
        if (saludOverlay(this)) cancelNudgeOverlay(this) else nudgeOverlay(this)
        // v15.0.0 · LA BATERÍA SIN FRICCIÓN: el aviso de salud de la
        // batería ya no se dispara por el simple hecho de «no estar
        // exento» (el guardián VIVE sin exención en Android puro).
        // Habla sólo con EVIDENCIA: OEM agresivo Y el guardián
        // murió de verdad (≥1 muerte en 7 días firmada por el
        // watchdog). El que no necesita oír de batería, no la oye.
        if (saludBateria(this)) {
            cancelNudgeBateria(this)
        } else if (FireState.snapshotEnemies().isNotEmpty() && oemAgresivo() &&
            tieneMuerteReciente()
        ) {
            nudgeBateria(this)
        } else {
            cancelNudgeBateria(this)
        }

        // v15.7 «LA CIUDADELA» · LA LEY NUEVA DE BATERÍA: el permiso
        // de exención es la ÚNICA llave que DuraSpeed respeta (su
        // whitelist oficial = noRestrict). La vieja ley esperaba a
        // que el guardián MURIESE (fricción cero, pero el Director
        // con ahorro de batería quedaba desprotegido semanas). La
        // nueva: con el AHORRO DE BATERÍA ACTIVO y enemigas armadas,
        // el aviso sale a las 2 h de evidencia acumulada — el tiempo
        // que dura una tarde de uso real — con el intent directo al
        // diálogo nativo de exención. Sin ahorro de batería: silencio
        // absoluto (quien no lo usa no necesita la exención).
        try {
            val sp = getSharedPreferences(GUARDIAN_PREFS, Context.MODE_PRIVATE)
            val activoDesde = sp.getLong(POWERSAVE_SINCE_KEY, 0L)
            val powerSave = isPowerSaveMode(this)
            if (powerSave && FireState.snapshotEnemies().isNotEmpty()) {
                if (activoDesde == 0L) {
                    sp.edit().putLong(POWERSAVE_SINCE_KEY,
                        System.currentTimeMillis()).apply()
                } else if (System.currentTimeMillis() - activoDesde >
                    POWERSAVE_NUDGE_DELAY_MS && !nudgeBateriaPosted
                ) {
                    nudgeBateria(this)
                    Log.w(TAG, "CIUDADELA: ahorro de batería + enemigas " +
                        "durante 2 h — pidiendo la exención oficial")
                }
            } else if (!powerSave) {
                if (activoDesde != 0L) {
                    sp.edit().remove(POWERSAVE_SINCE_KEY).apply()
                }
                if (nudgeBateriaPosted && !tieneMuerteReciente()) {
                    // el modo se apagó y no hay muertes: retiramos el
                    // aviso (la exención sigue siendo recomendable,
                    // pero sin urgencia)
                    cancelNudgeBateria(this)
                }
            }
        } catch (_: Exception) {}
    }

    // v13.1.0: postNudgeVigilante/cancelNudgeVigilante RETIRADOS —
    // el Vigía ya no vive en el manifest y NADA vuelve a pedir
    // accesibilidad (orden del Director).

    /// v6.9.10: refreshNotification fue absorbido por la CONSOLA VIVA
    /// (refrescarConsola) — un solo tablero, una sola verdad.

    /// Lectura secundaria: el enemigo con lastTimeUsed MUY reciente que
    /// los eventos no reportaron (OEM trucado) se trata como ataque.
    /// v6.9.2 (EL FARO): tres curas para el agujero de RECIENTES:
    ///   • VENTANA 45 s (era 8 s): con el flush perezoso del OEM, la fila
    ///     del enemigo ni siquiera entraba en la ventana de consulta —
    ///     el testigo miraba por una rendija y no veía NADA.
    ///   • LAG en silencio (45 s): si el stream está callado, un uso del
    ///     enemigo con retardo PERO POSTERIOR AL SELLO del muro es
    ///     ataque — el sello mata a los fantasmas del kill (v6.8.1.1).
    ///   • EVIDENCIA DE PARTIDA CON CADUCIDAD (15 s): una partida vista
    ///     hace rato no prueba que el usuario siga en la casa — el OEM
    ///     pudo tragarse el RESUMED del re-ataque por RECIENTES (issue
    ///     Google 309104474: getLastTimeUsed miente desde Recientes).
    private fun crossCheckLastUsed(
        usm: UsageStatsManager,
        nowWall: Long,
        streamSilent: Boolean
    ) {
        try {
            val stats = usm.queryUsageStats(
                android.app.usage.UsageStatsManager.INTERVAL_DAILY,
                nowWall - CROSS_WINDOW_MS, nowWall + 50
            )
            if (stats == null || stats.isEmpty()) return
            var bestPkg = ""
            var bestTs = 0L
            for (s in stats) {
                if (s.lastTimeUsed > bestTs && s.packageName != packageName) {
                    bestTs = s.lastTimeUsed
                    bestPkg = s.packageName
                }
            }
            if (bestPkg.isEmpty() || bestTs <= 0L) return
            // El SELLO PRIMERO — un «uso fresco» que no supera el último
            // sello del muro de ese paquete es fantasma del kill (v6.8.1.1)
            // o ya juzgado: ni con retardo OEM puede testificar.
            val seal = wallLedger[bestPkg] ?: 0L
            if (bestTs <= seal) return
            val lag = nowWall - bestTs
            if (lag > 4_000L &&
                !(streamSilent && lag <= CROSS_LAG_SILENT_MS)
            ) return // stale: no es primer plano real
            // v6.8.1 (EL FIN DEL BUCLE · EVIDENCIA DE PARTIDA): si el
            // usuario reanudó OTRA app DESPUÉS del último uso del
            // enemigo, no hay ataque — SE FUE. El lastTimeUsed del
            // enemigo se refresca AL SALIR/ser matado: sin esta prueba,
            // el crossCheck confundía la partida con un «ataque fresco»
            // y re-abría la puerta flotante sobre la casa, en bucle, con
            // cadencia turbo.
            // v6.9.2: la prueba solo vale FRESCA — con el stream callado,
            // una partida de hace >15 s no sabe dónde está el usuario
            // HOY (el RESUMED de su re-entrada pudo ser tragado por el
            // OEM justo al pasar por RECIENTES).
            if (lastResumedPkg.isNotEmpty() &&
                lastResumedPkg != bestPkg &&
                lastResumedAt > bestTs &&
                (!streamSilent || nowWall - lastResumedAt < DEPARTURE_EVIDENCE_MS)
            ) {
                return
            }
            val enemies = FireState.snapshotEnemies()
            if (bestPkg in enemies && bestPkg != foregroundPkg) {
                Log.w(
                    TAG,
                    "Cross-check destapa a $bestPkg (stream " +
                        "${if (streamSilent) "SILENTE" else "sano"}, lag ${lag} ms)"
                )
                anotarAccion("cross-check destapa a $bestPkg")
                // v6.9.9: mismo foco-disolución — el cross-check puede
                // destapar a OTRA enemiga mientras una carta vive: la
                // vieja muere, el encuentro nuevo manda (6.9.7).
                disolverCartaSiFocoNeutro(bestPkg)
                foregroundPkg = bestPkg
                foregroundFreshAt = nowWall
                lastEnemySeenAt = nowWall
                // v6.8.0.1: sin Escudo — LA CARTA es la única superficie.
                guardEnemy(bestPkg, enemies)
            }
        } catch (_: Exception) {
            // Lectura secundaria es best-effort: jamás tumbar el motor.
        }
    }

    /// La guardia clásica contra el enemigo detectado en primer plano.
    /// v6.8.0 (EL INTERCEPTOR): sin goHome, sin LockoutActivity, sin
    /// pantalla del muro — LA CARTA DE PASES FLOTANTE (PaseFlotante)
    /// se superpone a la app enemiga sin sacar al usuario de ella.
    /// v14.58 · P3 · Re-escaneo nativo de juegos y distracciones
    /// (PackageManager puro, sin Dart) — UNIÓN con lo persistido.
    private fun refrescarDeteccionNativa() {
        try {
            val ctx = applicationContext
            val juegos = try { GameDetector.listInstalledGames(ctx) } catch (_: Exception) { emptyList() }
            val navs = try { DistractorDetector.listInstalledBrowsers(ctx) } catch (_: Exception) { emptyList() }
            val cats = try { DistractorDetector.listInstalledCategoryDistractions(ctx) } catch (_: Exception) { emptyList() }
            val nuevas = (juegos + navs + cats).toSet()
            if (nuevas.isEmpty()) return
            val actuales = try { FireState.restrictedApps } catch (_: Exception) { emptySet() }
            val faltan = nuevas - actuales
            if (faltan.isEmpty()) return
            FireState.setRestrictedApps(actuales + faltan)
            Log.i(TAG, "Detección nativa: +${faltan.size} restringidas sin esperar a Dart")
        } catch (_: Exception) {}
    }

    private fun guardEnemy(pkg: String, enemies: Set<String>) {
        // v17.7 · LA TREGUA DEL COMPARTIR (mandato P0): durante los
        // 30 s exactos que siguen al gesto de compartir, el Muro NO
        // levanta la carta sobre ninguna enemiga — el usuario puede
        // elegir y usar cualquier app restringida como destino sin
        // que el propio pase lo vuelva a bloquear. Al vencer, el tick
        // re-evalúa el primer plano real (ver tick §0.4). SIN bucle:
        // la tregua nace SOLO del gesto del usuario (shareText), la
        // carta jamás la re-arma sola.
        if (treguaShareViva()) {
            if (!anotadaTreguaShare) {
                anotadaTreguaShare = true
                val tid = try { FireState.treguaShareId } catch (_: Exception) { 0 }
                val trest = try { FireState.treguaShareRemainingMs() / 1000L } catch (_: Exception) { 0L }
                anotarAccion("tregua del compartir viva (id $tid · $trest s) — la carta calla")
            }
            return
        }
        anotadaTreguaShare = false
        // v6.8.1 (EL FIN DEL BUCLE · REGLA DE ESCENARIO): mientras el
        // engranaje de expulsión corre o un velo (atardecer / noche)
        // cubre la pantalla, LA CARTA NO SE LEVANTA. El propio
        // engranaje genera RESUMED del enemigo (la maniobra expandir
        // del PiP) y el velo recibe los toques que pasan a través —
        // antes eso re-disparaba la carta SOBRE EL NEGRO, en bucle
        // infinito (cada resolución expulsaba → cada expulsión
        // re-levantaba la carta). El escenario tiene dueño: la noche.
        if (FuegoPip.isBusy()) {
            // v6.9.9 (EL PULSO RESTAURADO): el engranaje de la expulsión
            // gira — el encuentro se DIFIERE, no se pierde. El pulso
            // re-postea cada 600 ms y la carta sale sola cuando el
            // engranaje acaba (máx 8 s). El `return` seco de v6.9.8 era
            // la carta muerta: llegaba siempre con candados ocupados y
            // nadie reintentaba JAMÁS.
            anotarAccion("encuentro diferido: engranaje girando ($pkg)")
            scheduleCover(pkg)
            return
        }
        if (AtardecerOverlay.isRunning()) {
            // v6.9.9 (EL PULSO): la noche (o el ocaso del reflejo) cubre
            // el escenario — mismo diferimiento: el velo vive ≤ 12 s
            // (fusible), el pulso espera su caída y entrega la carta.
            anotarAccion("encuentro diferido: velo vivo ($pkg)")
            scheduleCover(pkg)
            return
        }

        // La carta YA está encima: su cuenta de 10 s MANDA sobre este
        // encuentro — no relanzar, no martillar, no parpadear.
        if (PaseFlotante.isUp()) return

        // BLOQUEO TOTAL (lista del usuario): sin puerta, sin pases.
        // v6.8.0: la vieja pantalla negra a pantalla completa está
        // DEMOLIDA — un aviso flotante chiquito + expulsión dura.
        if (FireState.isFullyBlockedPkg(pkg)) {
            if (SystemClock.elapsedRealtime() - lastExpiryActedAt < WALL_DEBOUNCE_MS) {
                return
            }
            lastExpiryActedAt = SystemClock.elapsedRealtime()
            wallLedger[pkg] = System.currentTimeMillis()
            Log.w(TAG, "BLOQUEO TOTAL: $pkg — expulsión dura + aviso flotante")
            anotarAccion("bloqueo total: expulsión dura ($pkg)")
            // v6.9.12: sin vibrateWarning — la carta trae SU vibración
            // sutil única (pedido: «solo haya una vibración sutil").
            PaseFlotante.show(this, pkg, PaseFlotante.MODE_MESSAGE)
            armSiege(pkg)
            FuegoPip.expel(this, listOf(pkg), kill = true)
            return
        }

        // v14.63 · LA AUTORIDAD MANDA — un solo veredicto para todos
        // los caminos (la orden del Director: «arquitectura de
        // autorización centralizada, con comprobaciones consistentes»).
        // La lectura del testigo (passActive ANTES de la validez) y el
        // camino de gracia se CONSERVAN: la Autoridad sólo unifica QUÉ
        // se decide, no cómo se lee el reloj.
        val passActive = FireState.passActiveNow()
        val passValid = FireState.isPassStillValid()
        val passAutoriza = if (passValid) {
            try { FireState.isPassAuthorizedFor(pkg) } catch (_: Exception) { false }
        } else false
        val veredicto = Autoridad.juzgar(
            pkg = pkg,
            propio = packageName,
            enemigos = enemies,
            fullyBlocked = try { FireState.fullyBlockedApps } catch (_: Exception) { emptySet() },
            peajeVivo = try { FireState.isPeajeMode() } catch (_: Exception) { false },
            peajePkg = try { FireState.getPeajeTargetPackage() } catch (_: Exception) { "" },
            passValid = passValid,
            passAutoriza = passAutoriza,
            // v16.1.3 (H-06): la tregua también viaja a la Autoridad.
            tregua = try { FireState.treguaActiva } catch (_: Exception) { false }
        )

        when (veredicto) {
            Autoridad.PERMITIDO -> {
                // EL MINUTO PAGADO DEL PEAJE también cae aquí (la
                // Autoridad lo declara PERMITIDO): su alarma lo
                // expulsa a su hora. Pase cubriendo ESTA app: vigilar
                // su vencimiento desde aquí (el motor Dart pone
                // Alarmas, pero si su proceso muere, este reloj
                // nativo es el respaldo que cierra la puerta).
                maybeEnforceExpiry(pkg)
                return
            }
            Autoridad.EXPULSA_NO_CUBIERTO -> {
                // v14.63 · LA ORDEN NUEVA — «si no se utiliza ninguna
                // opción permitida del pase, debe expulsar
                // automáticamente»: hay pase vivo pero NO cubre esta
                // app. Aviso + expulsión, con el debounce de siempre
                // (el asedio vela mientras el proceso resista).
                if (SystemClock.elapsedRealtime() - lastExpiryActedAt < WALL_DEBOUNCE_MS) {
                    return
                }
                lastExpiryActedAt = SystemClock.elapsedRealtime()
                wallLedger[pkg] = System.currentTimeMillis()
                Log.w(TAG, "PASE NO CUBRE: $pkg — expulsión (alcance del pase en curso)")
                anotarAccion("pase no cubre a $pkg: expulsión")
                PaseFlotante.show(this, pkg, PaseFlotante.MODE_NO_CUBRE)
                armSiege(pkg)
                FuegoPip.expel(this, listOf(pkg), kill = true)
                return
            }
            else -> {
                // Pase vencido hace un momento (grace) o sin pase:
                // LA CARTA.
                // v16.1.3 · LA PUERTA CENTRALIZADA DEL 4º INTENTO (orden
                // del Director, fase 3 §4.2): sin pase, sin tregua y
                // bolsillo vacío → la RESPIRACIÓN es el destino por
                // TODAS las rutas de entrada (Recientes, reanudación,
                // asedio, notificación, PiP). UNA sola decisión, no una
                // por evento. La carta-guía de 10 s sigue siendo la
                // fricción honesta de la entrada externa y el peaje
                // directo es idempotente (PeajeDirecto guarda lo pendiente).
                val bolsillo = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 }
                val tregua = try { FireState.treguaActiva } catch (_: Exception) { false }
                if (bolsillo <= 0 && !passActive && !tregua &&
                    try { !FireState.isPeajeMode() } catch (_: Exception) { true }) {
                    anotarAccion("PUERTA CENTRAL: 4º intento → peaje directo ($pkg)")
                    val label = try {
                        packageManager.getApplicationLabel(
                            packageManager.getApplicationInfo(pkg, 0)).toString()
                    } catch (_: Exception) { pkg }
                    try { PeajeDirecto.abrir(this, pkg, label) } catch (_: Exception) {}
                    maybeEnforceExpiry(pkg, forceWall = true)
                    return
                }
                maybeEnforceExpiry(pkg, forceWall = !passActive)
            }
        }
    }

    /// v14.63 · ¿El pase vivo CUBRE a este paquete? (lectura segura —
    /// la usan la firma PiP, el USER_TOUCH, el asedio y el barrido).
    private fun pipPagado(pkg: String): Boolean {
        return try {
            FireState.isPassValidAndAuthorizedFor(pkg)
        } catch (_: Exception) {
            false
        }
    }

    // ─── v6.9.12 (LA CARTA AL INSTANTE): el reflejo sin ocaso ──────
    /// v6.9.12 (pedido expreso del Director): «se reproduce muy rápido
    /// y luego sale la ventana» — la ÚLTIMA LUZ sale del camino del
    /// encuentro. El sol ya NO cae: la ENTREGA corre SÍNCRONA, al
    /// DETECTARSE el enemigo, con las MISMAS leyes que la entrega del
    /// ocaso de v6.9.8/6.9.11 (pase, candados, evidencia de partida):
    /// el mundo no cambió desde guardEnemy hace milisegundos, pero las
    /// puertas se respetan igual. La carta nace con su fade de 140 ms
    /// y UNA vibración sutil (ambas viven en PaseFlotante.show). El
    /// ocaso de los PASES (fade T-30) y la noche de la EXPULSIÓN
    /// (beginHold) quedan INTACTOS — el reflejo simplemente dejó de
    /// usar teatro propio.
    ///
    /// La ENTREGA re-verifica el mundo: si a última hora llegó un
    /// pase, otra carta, o el engranaje de expulsión, el encuentro se
    /// DIFIERE con el pulso (nunca se pierde) o se SELLA — ni bucle
    /// ni re-disparo con cadáveres.
    private fun reflejoDisparar(pkg: String) {
        val ctx = applicationContext
        reflejoTargetPkg = pkg
        try {
            // LA ENTREGA — instantánea (v6.9.12): las mismas leyes de
            // la entrega del ocaso, sin los 3,3 s de decorado.
            if (reflejoTargetPkg == pkg) reflejoTargetPkg = ""
            if (FireState.isPassStillValid()) {
                Log.i(TAG, "REFLEJO: llegó un pase a última hora — encuentro pagado")
                return
            }
            if (PaseFlotante.isUp() || FuegoPip.isBusy()) {
                // Candado vivo a última hora: el pulso vela — el
                // encuentro se DIFIERE, no se pierde (v6.9.9).
                scheduleCover(pkg)
                return
            }
            // v6.9.11 (LA EVIDENCIA MANDA — conservada): la partida solo
            // existe con un RESUMED de OTRO paquete POSTERIOR al
            // arranque — el fantasma del primer plano (ceguera de
            // RECIENTES) no puede matar la carta. Con entrega
            // instantánea ese arranque es AHORA: la partida dura es
            // prácticamente imposible (el mundo acaba de pasar por
            // guardEnemy), pero la ley se mantiene — la gracia del
            // enemigo visto (5 s) cubre el disparo entero.
            val arranqueAt = System.currentTimeMillis()
            val partidaDura = lastResumedPkg.isNotEmpty() &&
                    lastResumedPkg != pkg &&
                    lastResumedAt > arranqueAt
            val enemigoFresco = !partidaDura && (
                    foregroundPkg == pkg ||
                            (System.currentTimeMillis() - lastEnemySeenAt) < REFLEJO_GRACE_MS)
            if (!enemigoFresco) {
                // Partida con evidencia real (otro paquete tomó el foco
                // después del arranque): la carta no persigue — se
                // SELLA el encuentro (la lección del bucle v6.8.1).
                sellarEncuentro(pkg)
                return
            }
            anotarAccion("REFLEJO sobre $pkg — carta al instante (sin ocaso)")
            PaseFlotante.show(ctx, pkg, PaseFlotante.MODE_PASSES)
        } catch (_: Exception) {
            reflejoTargetPkg = ""
            Log.i(TAG, "REFLEJO falló en la entrega — carta seca (v6.9.12)")
            PaseFlotante.show(ctx, pkg, PaseFlotante.MODE_PASSES)
        }
    }

    /// Sello fresco de encuentro: ledger + debounce al AHORA — ni el
    /// crossCheck, ni el testigo histórico, ni la trampa split pueden
    /// re-abrir un encuentro cerrado con evidencia VIEJA.
    private fun sellarEncuentro(pkg: String) {
        lastWallPkg = pkg
        lastWallAt = SystemClock.elapsedRealtime()
        lastExpiryActedAt = SystemClock.elapsedRealtime()
        wallLedger[pkg] = System.currentTimeMillis()
    }

    // ─── v6.9.9 (EL PULSO RESTAURADO) — el encuentro diferido ───────
    /// EL PULSO de 6.9.7, recuperado de su APK y reconstruido con las
    /// leyes v6.9.8: cuando un encuentro no puede resolverse AHORA
    /// (candados vivos), se difiere con un latido de 600 ms y un
    /// fusible de 8 s. Cada latido re-verifica el mundo COMPLETO —
    /// candados, foco, pase, bloqueo total — y la entrega SELLA el
    /// encuentro (evidencia fresca, jamás cadáveres).
    private fun scheduleCover(pkg: String) {
        if (pkg.isEmpty() || pkg == packageName) return
        pulsoTarget = pkg
        pulsoArranqueAt = System.currentTimeMillis()
        pulsoDeadline = SystemClock.elapsedRealtime() + PULSE_TTL_MS
        if (pulsoRunnable == null) {
            val r = Runnable { pulsoTick() }
            pulsoRunnable = r
            handler.postDelayed(r, PULSE_MS)
        }
    }

    private fun cancelCover() {
        pulsoRunnable?.let { handler.removeCallbacks(it) }
        pulsoRunnable = null
        pulsoTarget = ""
        pulsoDeadline = 0L
    }

    /// Un latido del pulso. Corre en el hilo del servicio (el mismo
    /// del tick): lee el mundo, decide, y se re-postea si el encuentro
    /// sigue diferido. Fusible ABSOLUTO: 8 s.
    private fun pulsoTick() {
        val target = pulsoTarget
        if (target.isEmpty()) {            // cancelado a mitad de camino
            pulsoRunnable = null
            return
        }
        val nowUp = SystemClock.elapsedRealtime()
        if (nowUp > pulsoDeadline) {
            // Fusible: 8 s y el encuentro diferido expira. Sin bucle
            // eterno, sin martilleo — el próximo evento del enemigo
            // abrirá un encuentro nuevo con evidencia fresca.
            Log.i(TAG, "PULSO: el encuentro diferido ($target) expiró su fusible")
            cancelCover()
            return
        }
        // (a) EL FOCO SE DISOLVIÓ: el usuario se fue de la enemiga (a
        //     la casa o a una neutra) — el encuentro se SELLA y muere en
        //     silencio (ni bucle ni carta persiguiendo al usuario — la
        //     ley v6.8.1). v6.9.11 (LA EVIDENCIA MANDA): la partida ya
        //     no se infiere del mapa del primer plano (fantasma de
        //     RECIENTES) — exige un RESUMED de OTRO paquete POSTERIOR al
        //     arranque del encuentro diferido.
        val partidaDura = lastResumedPkg.isNotEmpty() &&
                lastResumedPkg != target &&
                lastResumedAt > pulsoArranqueAt
        val focoVivo = !partidaDura && (
                foregroundPkg == target ||
                        (System.currentTimeMillis() - lastEnemySeenAt) < PULSE_FOCUS_GRACE_MS)
        if (!focoVivo) {
            Log.i(TAG, "PULSO: el foco se disolvió de $target — encuentro sellado")
            sellarEncuentro(target)
            cancelCover()
            return
        }
        // (b) Candados vivos: OTRO latido — así esperaba 6.9.7 a la
        //     noche de la expulsión y al engranaje del PiP («la carta
        //     salió sola — el encuentro esperó a los candados»).
        if (FuegoPip.isBusy() || AtardecerOverlay.isRunning() || PaseFlotante.isUp()) {
            repostPulso()
            return
        }
        // (c) Candados caídos — LA ENTREGA re-verifica TODO el mundo.
        cancelCover()
        if (FireState.isPassStillValid()) {
            // Llegó un pase durante la espera: el encuentro está pagado.
            Log.i(TAG, "PULSO: llegó un pase durante la espera — encuentro pagado")
            return
        }
        // Sello fresco ANTES de entregar: ningún testigo rancio puede
        // re-abrir este encuentro con la evidencia vieja.
        sellarEncuentro(target)
        if (FireState.isFullyBlockedPkg(target)) {
            Log.w(TAG, "PULSO: carta-aviso sobre $target — el candado cayó y la puerta salió sola")
            anotarAccion("PULSO: aviso de bloqueo total sobre $target")
            // v6.9.12: la carta trae SU vibración sutil única.
            PaseFlotante.show(this, target, PaseFlotante.MODE_MESSAGE)
            armSiege(target)
            FuegoPip.expel(this, listOf(target), kill = true)
        } else {
            // v6.9.10 (EL TEATRO CAÍDO — también en la entrega del pulso):
            // si el overlay cayó mientras esperábamos a los candados, la
            // carta no puede nacer — el muro no se queda mudo: expulsa.
            if (!saludOverlay(this)) {
                anotarAccion("PULSO sin teatro: overlay negado → expulsión dura ($target)")
                reaccionSinTeatro(this, target)
                armSiege(target)
                return
            }
            Log.w(TAG, "PULSO: la carta de pases sale sola sobre $target — el encuentro esperó a los candados")
            anotarAccion("PULSO: carta de pases sobre $target (esperó a los candados)")
            // v6.9.12: la carta trae SU vibración sutil única.
            PaseFlotante.show(this, target, PaseFlotante.MODE_PASSES)
        }
    }

    private fun repostPulso() {
        val r = pulsoRunnable ?: Runnable { pulsoTick() }.also { pulsoRunnable = it }
        handler.postDelayed(r, PULSE_MS)
    }

    /// v6.9.9 (de 6.9.7 · EL FOCO SE DISOLVIÓ): la carta muere cuando
    /// el foco cae en una app que no es su enemiga (ni la casa).
    private fun disolverCartaSiFocoNeutro(pkg: String) {
        if (!PaseFlotante.isUp()) return
        val objetivo = PaseFlotante.targetPackage()
        if (objetivo.isEmpty()) return
        if (pkg == packageName || pkg == objetivo) return
        Log.i(TAG, "El foco se disolvió hacia $pkg — la carta muere (encuentro cerrado)")
        PaseFlotante.drop()
    }

    /// Vencimiento del pase: si Flutter no reaccionó (su alarma pudo
    /// morir con el proceso), este método es el candado nativo.
    private fun maybeEnforceExpiry(pkg: String, forceWall: Boolean = false) {
        val now = SystemClock.elapsedRealtime()

        // v17.7 · LA TREGUA DEL COMPARTIR: este respaldo nativo no
        // expulsa a mitad de un gesto de compartir — la purga
        // diferida (tick §0.4) cierra el vencimiento al caer la
        // tregua, con la re-evaluación real del primer plano.
        if (treguaShareViva()) return

        if (forceWall) {
            // Sin pase en absoluto → LA CARTA DE PASES FLOTANTE AL
            // INSTANTE (v6.9.12): el reflejo ya NO pone el sol — la
            // carta nace al DETECTARSE el enemigo con su fade de
            // 140 ms y SU vibración sutil (10 s de fricción, SIN
            // sacar al usuario de la app). La vieja puerta a pantalla
            // completa (LockoutActivity) sigue demolida.
            if (PaseFlotante.isUp()) return
            if (pkg == lastWallPkg && (now - lastWallAt) < WALL_DEBOUNCE_MS) return
            if (now - lastExpiryActedAt < WALL_DEBOUNCE_MS) return
            lastWallPkg = pkg
            lastWallAt = now
            lastExpiryActedAt = now
            wallLedger[pkg] = System.currentTimeMillis()
            // v6.9.10 (P4 CURADA — EL TEATRO CAÍDO): sin permiso de
            // overlay NI la carta NI el ocaso pueden nacer, y este
            // camino entero era SILENCIO ABSOLUTO en v6.9.9 (la
            // vibración solitaria, imperceptible, era la única señal).
            // El muro NUNCA se queda mudo: sin teatro, EXPULSIÓN DURA
            // de verdad (cover PiP-aware + kill + asedio) + el aviso
            // que enseña a re-conceder el permiso con un toque. El
            // Director SALE de la enemiga aunque la carta no pueda
            // nacer — «me saca de la app» garantizado, venga lo que
            // venga de la OEM.
            if (!saludOverlay(this)) {
                anotarAccion("SIN TEATRO: overlay negado → expulsión dura ($pkg)")
                reaccionSinTeatro(this, pkg)
                armSiege(pkg)
                return
            }
            Log.w(TAG, "REFLEJO (sin pase): $pkg — la carta nace al instante")
            reflejoDisparar(pkg)
            return
        }

        // Pase activo pero vencido: dar 5s de gracia a la alarma de
        // Flutter; si no reaccionó, expulsión nativa (con candado —
        // solo UN camino expulsa) y el negro del fundido tapando la
        // retirada.
        val expiry = FireState.currentPassExpiry()
        if (expiry <= 0L) return
        val overdueMs = System.currentTimeMillis() - expiry
        if (overdueMs < EXPIRY_GRACE_MS) return
        if (now - lastExpiryActedAt < WALL_DEBOUNCE_MS) return

        val targets = mutableSetOf(pkg)
        if (pipSuspect.isNotEmpty() &&
            pipSuspect in FireState.snapshotEnemies()
        ) targets.add(pipSuspect)
        if (FuegoPip.expelOnExpiry(this, targets)) {
            Log.w(TAG, "Vencimiento nativo del pase ($overdueMs ms tarde): $pkg")
            lastExpiryActedAt = now
            wallLedger[pkg] = System.currentTimeMillis()
            vibrateWarning()
            duckAudioBriefly()
            armSiege(pkg)
            if (pipSuspect.isNotEmpty()) armSiege(pipSuspect)
        }
    }

    // ─── v17.7 · LA TREGUA DEL COMPARTIR (30 s — mandato P0) ────────
    // Mientras vive, el Muro calla para las enemigas: ni carta, ni
    // asedio, ni purga — el usuario está ELIGIENDO/USANDO un destino
    // de compartir. La re-evaluación llega EXACTAMENTE al vencer:
    // el tick siguiente juzga el primer plano real y la carta nace
    // si el usuario quedó dentro de una restringida.
    // La purga de un pase que venció DURANTE la tregua se DIFIERE
    // (no se pierde): la transición válida→muerto de un tick con
    // tregua viva guarda los objetivos y el primer tick libre los
    // expulsa.

    /// Objetivos de purga diferidos por la tregua del compartir.
    private val purgaDiferidaPorTregua = LinkedHashSet<String>()
    @Volatile private var anotadaTreguaShare = false

    private fun treguaShareViva(): Boolean =
        try { FireState.treguaShareActiva() } catch (_: Exception) { false }

    // ─── Asedio ──────────────────────────────────────────────────────

    private fun armSiege(pkg: String) {
        // v17.7 · LA TREGUA DEL COMPARTIR: durante los 30 s exactos,
        // el destino del compartir no recibe estocadas (el asedio
        // mataría al proceso de la app elegida).
        if (treguaShareViva()) return
        sieges[pkg] = System.currentTimeMillis()
        Log.i(TAG, "Asedio armado contra $pkg (90 s de kill cada 3 s)")
    }

    // ─── v15.6 · EL CENTINELA (gestión) ───────────────────────────────
    /**
     * Arma o retira el centinela según el mundo real:
     *   · Enemigas armadas y FUEGO fuera de primer plano → ARMADO: el
     *     proceso es perceptible (ventana visible de 1 px) → MIUI
     *     SmartPower y el cached-app-freezer JAMÁS lo congelan (la
     *     causa raíz de las 7 congelaciones del bugreport), y cada
     *     gesto del usuario en cualquier app despierta un tick
     *     INSTANTÁNEO (recientes/notificaciones: detección al primer
     *     toque, sin esperar al sondeo).
     *   · FUEGO en primer plano o sin enemigas → RETIRADO: cero
     *     ventanas, cero coste, cero fricción (Android vitals limpio).
     */
    private var lastOutsideTickAt = 0L
    private fun armarCentinelaSiCorresponde() {
        try {
            val enemies = FireState.snapshotEnemies()
            val enCasa = foregroundPkg == packageName
            if (enemies.isNotEmpty() && !enCasa) {
                if (!PaseFlotante.centinelaArmed()) {
                    PaseFlotante.armarCentinela(applicationContext) {
                        // ACTION_OUTSIDE: el usuario acaba de tocar en
                        // cualquier app → tick INSTANTÁNEO con
                        // antirrebote de 300 ms (el scroll no ametralla).
                        val now = SystemClock.elapsedRealtime()
                        if (now - lastOutsideTickAt > CENTINELA_TICK_MS) {
                            lastOutsideTickAt = now
                            handler.post {
                                try { tick() } catch (_: Exception) {}
                            }
                        }
                    }
                    anotarAccion("centinela armado (enemigas ${enemies.size})")
                }
            } else if (PaseFlotante.centinelaArmed()) {
                PaseFlotante.retirarCentinela()
                anotarAccion("centinela retirado (en casa o sin enemigas)")
            }
        } catch (_: Exception) {}
    }

    /// v15.6: en casa el proceso ya es perceptible (la actividad) —
    /// el centinela sobra. Se llama en el RESUMED propio.
    private fun enCasaCentinelaFuera() {
        try {
            if (PaseFlotante.centinelaArmed()) {
                PaseFlotante.retirarCentinela()
            }
        } catch (_: Exception) {}
    }

    // ─── Herramientas ─────────────────────────────────────────────────
    private fun killProcess(pkg: String) {
        try {
            val am = getSystemService(Context.ACTIVITY_SERVICE)
                    as android.app.ActivityManager
            am.killBackgroundProcesses(pkg)
            Log.i(TAG, "killBackgroundProcesses($pkg) — PiP/aniquilación")
        } catch (e: Exception) {
            Log.w(TAG, "killBackgroundProcesses falló: ${e.message}")
        }
    }

    /// v6.8.0 (EL INTERCEPTOR): el goHome() genérico (ACTION_MAIN +
    /// CATEGORY_HOME) está DEMOLIDO — era la causa del «me saca de
    /// youtube y SIGUE el pip»: el intent HOME dispara onUserLeaveHint
    /// en el enemigo → YouTube se encogía a vídeo flotante en vez de
    /// morir. La casa SIEMPRE se lanza explícita con NO_USER_ACTION
    /// (FuegoPip.coverHome).

    private fun vibrateWarning() {
        try {
            val vib = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vib.vibrate(
                    VibrationEffect.createWaveform(longArrayOf(0, 400, 150, 400), -1)
                )
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(500)
            }
        } catch (_: Exception) {}
    }

    /// Bajada rápida del volumen (rampa corta de 2s) y restauración.
    /// Envuelta en try/catch: algunos OEM la bloquean desde servicios.
    private fun duckAudioBriefly() {
        Thread {
            var recovered = false
            try {
                val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                val original = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                // v6.3.0 (AUDITORÍA · VOLUMEN HUÉRFANO): persistir el
                // volumen ANTES de la rampa. Si el proceso muere a mitad
                // del duck (window de ~3,2 s), onCreate() lo recupera al
                // renacer el servicio — antes el móvil podía quedarse
                // MUDO hasta que el usuario lo notara (AtardecerOverlay
                // ya tenía esta defensa para su propio fade; el duck no).
                try {
                    getSharedPreferences(duckPrefsName, Context.MODE_PRIVATE)
                        .edit().putInt("duck_music_volume", original).apply()
                } catch (_: Exception) {}
                val steps = 6
                for (i in 1..steps) {
                    val target = original - (original * i / steps).coerceAtLeast(0)
                    if (target >= 0) {
                        try {
                            am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
                        } catch (_: Exception) { break }
                    }
                    Thread.sleep(300)
                }
                Thread.sleep(1200)
                try {
                    am.setStreamVolume(
                        AudioManager.STREAM_MUSIC,
                        original.coerceAtMost(max), 0
                    )
                    recovered = true
                } catch (_: Exception) {}
            } catch (_: Exception) {
            } finally {
                if (recovered) clearDuckVolume()
            }
        }.start()
    }

    /// v6.3.0: limpia el volumen huérfano guardado (restauración OK).
    private fun clearDuckVolume() {
        try {
            getSharedPreferences(duckPrefsName, Context.MODE_PRIVATE)
                .edit().remove("duck_music_volume").apply()
        } catch (_: Exception) {}
    }

    /// v6.3.0: recupera el volumen si el proceso murió a mitad de un
    /// duck (llamar en onCreate — el móvil nunca queda mudo solo).
    private fun recoverDuckVolume() {
        try {
            val sp = getSharedPreferences(duckPrefsName, Context.MODE_PRIVATE)
            val v = sp.getInt("duck_music_volume", -1)
            if (v >= 0) {
                val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                am.setStreamVolume(AudioManager.STREAM_MUSIC, v, 0)
                Log.i(TAG, "Volumen huérfano del duck recuperado: $v")
            }
            sp.edit().remove("duck_music_volume").apply()
        } catch (_: Exception) {}
    }
}
