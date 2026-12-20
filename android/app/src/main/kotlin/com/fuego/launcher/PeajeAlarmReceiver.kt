// android/app/src/main/kotlin/com/fuego/launcher/PeajeAlarmReceiver.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v2.3.0 — Receiver que se dispara cuando el AlarmManager expira.
// v5.2.0 (LA DEMOLICIÓN) — reescrito sin AccessibilityService.
//
// ANTES (dos caminos): si el Escudo (accesibilidad) vivía, su overlay
// nativo de expiración tomaba el mando (typewriter + Prórroga de Sangre
// + callback onPeajeAxe). Si no, el fallback reabría el launcher.
//
// AHORA (un camino, 100 % de los usuarios):
//   1. FireState.setPeajeTargetPackage — EL MURO sabe a quién bloquear
//      tras la expulsión (anti-reentrada, canon v2.9.9).
//   2. Reabrir MainActivity con PEAJE_ALARM_FIRED — saca al usuario de
//      la app enemiga y despierta a Dart.
//   3. La CONTABILIDAD (hachazo −10 %, app bloqueada hoy, exit=timeout)
//      la hace PeajeScreen al ver isAlarmFired — desde v5.0.0 los
//      usuarios sin Escudo ya no la recibían (bug cazado en la
//      auditoría de la demolición); ahora es EL camino y está arreglado.
//   4. El atardecer a media luz (50 %) ya corrió 30 s antes vía
//      DopamineFadeReceiver → AtardecerOverlay.
//
// NOTA DE PRODUCTO (v5.3): la Prórroga de Sangre (+30 s por −5 fuego)
// vivía en el overlay nativo del Escudo y no existe para nadie desde
// v5.0.0. Candidata a renacer como PUERTA DE PRÓRROGA en la estética
// de LockoutActivity (botones nativos, sin accesibilidad).

package com.fuego.launcher

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class PeajeAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.i("Fuego/PeajeAlarm", "Alarma DISPARADA — fin del peaje (v5.2.0)")

        // v16.2.0 · SANGRE §3 (DEFINITIVA) — LA ALARMA DEL LATIDO
        // (requestCode 7778) ya NO cobra por marca presente: RE-EVALÚA
        // la verdad con UsageEvents. La marca de salida anticipada
        // manda sobre la alarma tardía; un resultado ya escrito es la
        // verdad final (idempotencia). El cierre completo vive en
        // cerrarSangreSiVencida (también la llama FireState.attach
        // para las marcas huérfanas tras kill/reboot).
        if (intent.getBooleanExtra("SANGRE_EXPIRY", false)) {
            cerrarSangreSiVencida(context)
            return
        }

        // v2.3.0 fix H5: leer el appPackage pasado desde PeajeScreen.
        val appPackage = intent.getStringExtra("APP_PACKAGE") ?: ""
        Log.i("Fuego/PeajeAlarm", "App del peaje: '$appPackage'")

        // v2.9.9 FIX CRÍTICO: guardar el paquete del peaje para que
        // EL MURO bloquee la reentrada tras la expulsión.
        if (appPackage.isNotEmpty() && !appPackage.startsWith("web:")) {
            // v16.2.2 · F4.2: objetivos web no son paquetes.
            FireState.setPeajeTargetPackage(appPackage)
        }

        // v14.64 · EL PROGRAMA DE SANGRE (la orden del Director): si el
        // usuario SIGUE DENTRO de la app enemiga cuando el minuto muere,
        // la pregunta nace SOBRE la app — 30 s de prórroga con TODA la
        // racha en juego (el latido que se apaga; salir a tiempo salva).
        // Si ya se fue (o el overlay no puede nacer), el camino clásico.
        // v16.1.3 (sangre D2): la sangre se ofrece UNA sola vez por
        // peaje — si la puerta v14.32 ya pagó su prórroga, no re-nace.
        if (appPackage.isNotEmpty() && !FireState.isBloodExtensionUsed() &&
            usuarioDentro(context, appPackage)) {
            if (SangreOverlay.mostrar(context, appPackage)) {
                Log.i("Fuego/PeajeAlarm", "LA SANGRE pregunta sobre $appPackage")
                return
            }
        }

        // v16.1.3 (H-05): el camino sin overlay (usuario fuera / sin
        // permiso de ventana) también encola su salida — la contabilidad
        // ya no depende de que una PeajeScreen viva despierte a tiempo;
        // onAxePeaje tiene su guard anti-doble-cobro (10 min).
        if (appPackage.isNotEmpty()) {
            try { FireState.enqueuePeajeExit("timeout", appPackage) } catch (_: Exception) {}
        }

        // Reabrir el launcher: expulsa de la app externa y despierta a
        // Dart (PeajeScreen verá isAlarmFired y hará la contabilidad).
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
            )
            putExtra("PEAJE_ALARM_FIRED", true)
        }
        context.startActivity(launchIntent)
    }

}

/// ¿El usuario sigue dentro de la app del peaje? El foco lo dice
/// (el mismo canal oficial UsageEvents del motor).
/// v16.2.1 · F4.1 §1: ventana ANCLADA de 120 s. La versión v16.2.0
/// miraba sólo los últimos 20 s: el RESUMED original de la enemiga
/// (emitido al ENTRAR, ~60 s atrás con el minuto del peaje) quedaba
/// FUERA de la consulta y un usuario quieto DENTRO de la app se
/// leía como «ya se fue» (la oferta de sangre no nacía jamás para
/// el que se quedó — exactamente al revés de la regla). 120 s =
/// minuto del peaje (60) + margen de entrada por RECIENTES.
/// Sin evidencia (sin eventos / OEM estrangulado) NO se conjetura:
/// false = camino clásico (nadie ofrece una apuesta que no puede
/// vigilar).
/// v16.2.1: ahora es FUNCIÓN DE NIVEL SUPERIOR — en v16.2.0 vivía
/// como método de instancia y reevaluarSangre (top-level) la llamaba
/// sin instancia: el archivo NO compilaba (error latente nº 2).
fun usuarioDentro(context: Context, pkg: String): Boolean {
    return try {
        val usm = context.applicationContext
            .getSystemService(Context.USAGE_STATS_SERVICE)
                as? android.app.usage.UsageStatsManager ?: return false
        val now = System.currentTimeMillis()
        val events = usm.queryEvents(now - 120_000, now + 50)
        val ev = android.app.usage.UsageEvents.Event()
        var fg = ""
        while (events.hasNextEvent() && events.getNextEvent(ev)) {
            if (ev.eventType == android.app.usage.UsageEvents.Event.ACTIVITY_RESUMED) {
                fg = ev.packageName ?: fg
            }
        }
        fg == pkg
    } catch (_: Exception) { false }
}

/// v16.2.1 · F4.1 §1 — ¿el acceso especial de uso está CONCEDIDO de
/// verdad? PACKAGE_USAGE_STATS es un appop: sin él, queryEvents
/// devuelve una lista VACÍA (no lanza error) y toda decisión basada
/// en «no vi eventos» sería una conjetura. Mismo criterio que
/// hasUsageAccess de MainActivity: unsafeCheckOpNoThrow (API 29+,
/// refleja el estado real) con fallback al deprecated.
fun tieneAccesoUso(context: Context): Boolean {
    return try {
        val ctx = context.applicationContext
        val appOps = ctx.getSystemService(Context.APP_OPS_SERVICE)
                as? android.app.AppOpsManager ?: return false
        val mode = if (android.os.Build.VERSION.SDK_INT >= 29) {
            appOps.unsafeCheckOpNoThrow(
                android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                ctx.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                ctx.packageName
            )
        }
        mode == android.app.AppOpsManager.MODE_ALLOWED
    } catch (_: Exception) { false }
}

/// v16.2.1 · F4.1 §1 — LA RE-EVALUACIÓN DE LA SANGRE (reescrita):
/// reconstruye la verdad con UsageEvents (canal oficial) cuando nadie
/// pudo decidir en vivo. Baseline [at-120s, at): conserva el RESUMED
/// original de la enemiga (quedarse quieto no genera eventos); el
/// ÚLTIMO RESUMED ≤ at+30s decide: enemiga → PERDIDA; cualquier otra
/// app → SALVADA_POR_SALIDA_ANTICIPADA (racha viva, acceso bloqueado).
///
/// NUEVO (orden del Director, F4.1 §1): SIN CONJETURAS.
///   · Sin permiso de uso, ventana sin eventos o apagón del sistema
///     dentro de la prórroga → INDETERMINADA: ni castigo injusto ni
///     acceso que evada la puerta (la racha vive, la reentrada pasa
///     por la puerta — la vela Dart lo explica).
///   · DEVICE_SHUTDOWN / DEVICE_STARTUP (constantes oficiales de la
///     API 29, valores 26/27 — docs de Android): la sesión murió con
///     el sistema; la documentación ordena IGNORAR los eventos
///     abiertos entre ambos. Nada demostrable → INDETERMINADA.
fun reevaluarSangre(context: Context, at: Long, pkg: String): String {
    if (pkg.isEmpty()) return "INDETERMINADA"
    if (!tieneAccesoUso(context)) return "INDETERMINADA"
    return try {
        val usm = context.applicationContext
            .getSystemService(Context.USAGE_STATS_SERVICE)
                as? android.app.usage.UsageStatsManager
            ?: return "INDETERMINADA"
        val events = usm.queryEvents(at - 120_000L, at + 30_000L)
        val ev = android.app.usage.UsageEvents.Event()
        var ultimo = ""
        var apagon = false // SHUTDOWN/STARTUP dentro de la prórroga
        // v16.2.2 · F4.2 (B-3, misma ley que el vigía en vivo): pantalla
        // apagada/keyguard tras el último RESUMED = zona ciega honesta.
        var tsResumen = 0L
        var tsPantalla = 0L
        while (events.hasNextEvent() && events.getNextEvent(ev)) {
            when (ev.eventType) {
                android.app.usage.UsageEvents.Event.DEVICE_SHUTDOWN ->
                    if (ev.timeStamp > at) apagon = true
                android.app.usage.UsageEvents.Event.DEVICE_STARTUP ->
                    if (ev.timeStamp > at) apagon = true
                android.app.usage.UsageEvents.Event.KEYGUARD_SHOWN,
                android.app.usage.UsageEvents.Event.SCREEN_NON_INTERACTIVE ->
                    tsPantalla = ev.timeStamp
                android.app.usage.UsageEvents.Event.ACTIVITY_RESUMED -> {
                    if (ev.timeStamp <= at + 30_000L) {
                        ultimo = ev.packageName ?: ultimo
                        tsResumen = ev.timeStamp
                    }
                }
            }
        }
        when {
            apagon -> "INDETERMINADA" // el sistema cortó la sesión: nada demostrable
            tsPantalla > tsResumen -> "INDETERMINADA" // pantalla cerrada: zona ciega
            ultimo == pkg -> "PERDIDA" // la enemiga mandaba al vencer el latido
            ultimo.isNotEmpty() -> "SALVADA_POR_SALIDA_ANTICIPADA"
            // Ventana vacía con permiso concedido (purga/throttle OEM) o
            // eventos sin ningún RESUMED: la evidencia no alcanza.
            else -> "INDETERMINADA"
        }
    } catch (_: Exception) {
        "INDETERMINADA"
    }
}

/// v16.2.0 · §3.F — cierre IDEMPOTENTE del latido para la alarma 7778
/// y para FireState.attach (marca huérfana tras kill del proceso o
/// reboot). Orden de prioridad: resultado ya escrito > re-evaluación.
/// SALVADA: encola prorroga_salvado (cero castigo), SIN expulsión (él
/// ya se fue) — pero la app queda bloqueada hoy y el peaje sigue su
/// ley. PERDIDA: racha arde, expulsión, contabilidad despierta la casa.
/// v16.2.1 · INDETERMINADA: la ley del SALVADO sin celebración — racha
/// viva (nadie arde por conjetura), cero expulsión (nadie demostró que
/// siga dentro), la puerta sigue cerrada igual (blockedPackages hoy).
fun cerrarSangreSiVencida(context: Context, forzarSiSinLatido: Boolean = false) {
    val sp = context.getSharedPreferences("fuego_fire_state", Context.MODE_PRIVATE)
    if (!sp.getString("sangre_result", "").isNullOrEmpty()) return
    val at = sp.getLong("sangre_at", 0L)
    if (at <= 0L) return
    // v16.2.1 · F4.1 (BUG DE COMPILACIÓN v16.2.0): `pkg` se usaba en la
    // rama de «no vencido» ANTES de declararse (línea posterior) — el
    // archivo NO compilaba. Ahora se lee primero, como manda Kotlin.
    val pkg = sp.getString("sangre_pkg", "") ?: ""
    val elapsed = sp.getLong("sangre_elapsed", 0L)
    // Vencimiento MONÓTONO (inmune a cambios de hora NTP); el fallback
    // wall-clock cubre la marca legacy sin elapsed.
    val vencido = if (elapsed > 0L)
        android.os.SystemClock.elapsedRealtime() - elapsed >= 30_000L
    else System.currentTimeMillis() - at >= 30_000L
    if (!vencido) {
        // v16.2.0 · §3.F: proceso revivido con el latido en marcha PERO
        // sin vigía (murió con el proceso) y sin alarma (force-stop/
        // reboot): si el usuario YA abandonó la enemiga, la salida es
        // un hecho — cerrar YA evita que una alarma tardía pise la
        // verdad. Si sigue dentro sin vigía ni alarma, se espera al
        // próximo cierre (limitación documentada).
        if (!forzarSiSinLatido || SangreOverlay.latiendoAhora()) return
        if (pkg.isNotEmpty() && usuarioDentro(context, pkg)) return
    }
    val veredicto = reevaluarSangre(context, at, pkg)
    sp.edit().remove("sangre_at").remove("sangre_elapsed").remove("sangre_pkg")
        .putString("sangre_result", veredicto).apply()
    try { FireState.setBloodExtensionUsed() } catch (_: Exception) {}
    try { FireState.setPeajeMode(false) } catch (_: Exception) {}
    if (pkg.isNotEmpty()) {
        val exit = when (veredicto) {
            "PERDIDA" -> "prorroga_perdida"
            "INDETERMINADA" -> "prorroga_indeterminada"
            else -> "prorroga_salvado"
        }
        try { FireState.enqueuePeajeExit(exit, pkg) } catch (_: Exception) {}
        if (veredicto == "PERDIDA") {
            try { FuegoPip.expel(context, listOf(pkg), kill = true) } catch (_: Exception) {}
        }
    }
    try {
        val launch = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
            if (veredicto == "PERDIDA") putExtra("PEAJE_ALARM_FIRED", true)
        }
        context.startActivity(launch)
    } catch (_: Exception) {}
}
