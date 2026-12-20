// android/app/src/main/kotlin/com/fuego/launcher/FuegoPip.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.1 «EL REESCANEO» — LA EXPULSIÓN QUE RESPETA EL PiP.
//
// EL BUG DEL DIRECTOR (dos rondas seguidas):
//   «me saca de youtube y sigue estando el pip» — al expulsar, el
//   vídeo flotante SOBREVIVE flotando sobre la casa. killBackground-
//   Processes NO toca una ventana PiP (el propio Manifest lo admite),
//   y traer la casa al frente tampoco: las ventanas PiP viven en una
//   capa aparte, POR ENCIMA de las activities.
//
// LA TÉCNICA (ingeniería inversa de los blockers top, sin
// accesibilidad y sin API oculta):
//   1. CUBRIR   — lanzar NUESTRA MainActivity con FLAG_ACTIVITY_
//                NO_USER_ACTION. Ese flag es la joya: impide que el
//                sistema llame onUserLeaveHint() de la app enemiga,
//                y sin onUserLeaveHint NO HAY auto-PiP (Android 12+
//                solo encoge a PiP cuando el USUARIO sale). El enemigo
//                pasa a segundo plano como ventana normal.
//   2. EXPANDIR — si el enemigo YA estaba en PiP (firma: PAUSED sin
//                STOPPED posterior en UsageEvents), relanzamos su
//                launch intent: Android expande el PiP a pantalla
//                completa. No hay API pública «cierra el PiP ajeno» —
//                esta es la vía canónica.
//   3. CUBRIR+KILL — con el enemigo ya expandido y luego cubierto por
//                la casa, es un proceso en CACHE: killBackground-
//                Processes AHORA sí funciona. El PiP muere con él.
//
// TODO el engranaje corre (si el atardecer está vivo) DETRÁS del velo
// negro del FUNDIDO: el usuario no ve la maquinaria, solo la noche.
//
// FIRMA PiP (queryPipSuspects): en UsageEvents, una app en PiP emite
// PAUSED(2) y NUNCA recibe STOPPED(23)/DESTROYED(24) — su ventana
// sigue visible. Una app en segundo plano normal recibe PAUSED→STOPPED.
// Una app en primer plano termina en RESUMED(1). Solo «último evento
// == PAUSED» es sospechoso de vídeo flotante vivo.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.app.ActivityManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log

object FuegoPip {

    private const val TAG = "Fuego/Pip"

    /// Duración de cada fase del engranaje (ms). Cortas: el velo negro
    /// cubre el proceso, pero si no hay velo el usuario no debe esperar.
    private const val COVER_MS = 600L
    private const val EXPAND_MS = 650L
    /// v14.47 · LA VERIFICACIÓN — espera antes de re-consultar la
    /// firma PiP (dar tiempo al OEM a enterrar al muerto).
    private const val VERIFY_MS = 1400L

    /// Eventos UsageEvents (alias API 29 — mismos que MuroService).
    private const val EV_RESUMED = 1
    private const val EV_PAUSED = 2
    private const val EV_STOPPED = 23
    private const val EV_DESTROYED = 24

    private val main = Handler(Looper.getMainLooper())

    /// v6.8.0: el engranaje está girando (AtardecerOverlay aplaza su
    /// fundido de vuelta mientras esto esté true).
    @Volatile private var busy = false

    /// Cola de expulsiones que llegaron con el engranaje ocupado: jamás
    /// se pierden — se ejecutan al terminar la pasada en curso.
    private val pendingLock = Any()
    private val pending = HashSet<String>()

    fun isBusy(): Boolean = busy

    // ─────────────────────────────────────────────────────────────────
    // EL CAMINO CANÓNICO: vencimiento del pase.
    // ─────────────────────────────────────────────────────────────────
    /**
     * v6.8.0: LA expulsión del vencimiento — UNA sola vez por pase
     * (candado de FireState), con velo negro si el atardecer vive.
     *
     * Devuelve true solo al CAMINO GANADOR (el primero que llega); los
     * demás (alarma nativa, timer de Dart, purga del Muro, camino de
     * gracia) ven false y se quedan quietos.
     */
    fun expelOnExpiry(context: Context, candidates: Collection<String>): Boolean {
        if (!FireState.consumePassExpiry()) {
            Log.i(TAG, "Expiración ya reclamada por otro camino — no-op")
            return false
        }
        val ctx = context.applicationContext
        // v14.64 · LA MUERTE TRANQUILA DEL PASE (la orden del Director):
        // «si al acabar el pase estás en una aplicación normal como
        // Google o ChatGPT, no se te saque de la aplicación — se te
        // acaba el pase y ya está». Solo expulsa si un enemigo tiene
        // el foco o respira en PiP (contenido restringido jamás
        // sobrevive a su pase). En cualquier otro sitio: el pase muere
        // en silencio donde el usuario está.
        if (!hayEnemigoVivo(ctx, candidates)) {
            Log.i(TAG, "MUERTE TRANQUILA: el usuario no está en zona " +
                    "restringida — el pase expira SIN expulsión")
            // El atardecer (si cayó) se retira con su fundido de vuelta:
            // la noche solo cierra sobre la casa, jamás sobre el mundo
            // de una app normal.
            AtardecerOverlay.smartEnd(ctx)
            return true
        }
        // El fundido se congela en negro mientras expulsamos: la
        // maquinaria corre a ciegas, el usuario solo ve la noche.
        AtardecerOverlay.beginHold(ctx)
        expel(ctx, candidates)
        return true
    }

    /**
     * v14.64 · ¿Hay un enemigo al frente (foco) o respirando en PiP?
     * LA pregunta de la muerte tranquila: candidates = el objetivo
     * del pase MÁS todas las enemigas (el canon de la v6.8.0).
     */
    private fun hayEnemigoVivo(ctx: Context, candidates: Collection<String>): Boolean {
        // ¿Algún candidato con PiP vivo? La ley es la ley: si el vídeo
        // flotante de una enemiga respira, la maquinaria gira (no hay
        // API pública para cerrar un PiP ajeno sin frontarlo).
        try {
            if (queryPipSuspects(ctx, candidates.toSet()).isNotEmpty()) return true
        } catch (_: Exception) {}
        // ¿El foreground es un candidato? El último ACTIVITY_RESUMED de
        // la ventana reciente dice quién tiene el foco (el mismo canal
        // oficial que el resto del motor).
        val fg = foregroundActual(ctx)
        if (fg.isNotEmpty() && fg in candidates) return true
        // v15.9 · LA ÚLTIMA ENEMIGA VISTA (90 s) — con el proceso
        // revivido por la alarma, UsageEvents puede llegar VACÍO en
        // los OEM estrangulados: la «muerte tranquila» declaraba paz
        // con el usuario DENTRO de la enemiga. La evidencia persistida
        // del muro manda: visto hace <90 s = sigue ahí (la expulsión
        // es la ley de siempre — orden del Director).
        return try {
            val visto = FireState.lastEnemySeenAtMs
            visto > 0 &&
                    System.currentTimeMillis() - visto < 90_000L &&
                    FireState.lastEnemySeenPkg in candidates
        } catch (_: Exception) { false }
    }

    /** El paquete con el foco AHORA: el último RESUMED de los últimos
     *  20 s (canal UsageEvents oficial — sin accesibilidad). Vacío si
     *  el sistema no responde: en la duda, la expulsión clásica manda
     *  (la seguridad nunca degrada). */
    private fun foregroundActual(ctx: Context): String {
        return try {
            val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE)
                    as? UsageStatsManager ?: return ""
            val now = System.currentTimeMillis()
            val events = usm.queryEvents(now - 20_000, now + 50)
            val ev = UsageEvents.Event()
            var fg = ""
            while (events.hasNextEvent() && events.getNextEvent(ev)) {
                if (ev.eventType == UsageEvents.Event.ACTIVITY_RESUMED) {
                    fg = ev.packageName ?: fg
                }
            }
            fg
        } catch (e: Exception) {
            Log.w(TAG, "foregroundActual falló: ${e.message}")
            ""
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // EL ENGRANAJE (fases encadenadas en el hilo principal).
    // ─────────────────────────────────────────────────────────────────
    /**
     * Expulsa a los enemigos con conciencia de PiP. Idempotente en
     * solape (busy) pero re-ejecutable en serie: cada llamada consulta
     * de nuevo a UsageEvents, así que una segunda pasada tras una
     * primera expulsión encuentra a los muertos (STOPPED) y no los
     * revive — jamás relanzamos a un enemigo sin ventana viva.
     *
     * LA CONSULTA VA PRIMERO (FASE 0): hay que leer la firma PiP ANTES
     * de que nuestro cover ensucie el flujo de eventos — tras cubrir,
     * TODO enemigo emite PAUSED y la firma dejaría de distinguir
     * «vídeo flotante vivo» de «acabamos de taparlo».
     */
    fun expel(context: Context, candidates: Collection<String>, kill: Boolean = true) {
        val ctx = context.applicationContext
        if (candidates.isEmpty()) {
            // Sin objetivos: solo asegurar la casa al frente.
            // v6.9.1 «EL REESCANEO» (REVISIÓN): el engranaje TAMBIÉN gira
            // aquí. Antes este camino no tocaba `busy` — y si un velo
            // (beginHold/noche) estaba cayendo, MainActivity.onResume →
            // maybeRelease() veía «engranaje libre» y ABORTABA la caída
            // del negro a mitad: nunca se veía el 100 % ni la última luz.
            // Con busy + finish() el compás es el mismo para todos.
            busy = true
            coverHome(ctx)
            main.postDelayed({ finish(ctx, emptyList(), kill) }, COVER_MS)
            return
        }
        if (busy) {
            // Ya gira el engranaje: encolar (jamás perder una expulsión
            // — el vencimiento de un pase no espera a nadie).
            synchronized(pendingLock) { pending.addAll(candidates) }
            return
        }
        busy = true

        // FASE 0 — ¿quién tiene un PiP VIVO? (antes de cubrir).
        val suspects = queryPipSuspects(ctx, candidates.toSet())
        Log.w(TAG, "Expulsión PiP-aware: ${candidates.size} candidato(s), " +
                "${suspects.size} en PiP — cubrir")

        // FASE 1 — cubrir YA (el usuario sale del enemigo; NO_USER_ACTION
        // mata el auto-PiP de YouTube antes de que nazca).
        coverHome(ctx)

        if (suspects.isEmpty()) {
            main.postDelayed({ finish(ctx, candidates, kill) }, COVER_MS)
            return
        }

        main.postDelayed({
            // FASE 2 — expandir los PiP vivos: traer su tarea al frente
            // es la única vía pública de cerrar un PiP ajeno.
            Log.w(TAG, "PiP vivo: $suspects — expandir para destruir")
            for (pkg in suspects) launchEnemyFullscreen(ctx, pkg)

            main.postDelayed({
                // FASE 3 — cubrir otra vez: el enemigo expandido queda en
                // segundo plano como ventana normal (y SIN auto-PiP por
                // NO_USER_ACTION). Ahora sí es matable.
                coverHome(ctx)
                main.postDelayed({
                    // v14.47 · LA MATANZA COMPLETA — caen TODOS: los PiP
                    // expandidos Y el resto de enemigos de a pie (el
                    // objetivo del pase incluido). El pase vencido no
                    // deja a nadie vivo de fondo.
                    val todos = suspects + candidates
                    finish(ctx, todos, kill)
                }, COVER_MS)
            }, EXPAND_MS)
        }, COVER_MS)
    }

    /// Llevar la casa al frente SIN disparar el auto-PiP del cubierto.
    /// Esta es la corrección del «me saca y queda el pip»: el intent
    /// genérico HOME (ACTION_MAIN+CATEGORY_HOME) SÍ provoca onUserLeave-
    /// Hint en el enemigo → YouTube se encoge a PiP en vez de morir.
    /// El componente EXPLÍCITO + NO_USER_ACTION no.
    fun coverHome(context: Context) {
        try {
            val home = Intent(context, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_NO_USER_ACTION
                )
            }
            context.startActivity(home)
        } catch (e: Exception) {
            Log.w(TAG, "coverHome falló: ${e.message}")
        }
    }

    /// Expandir el PiP del enemigo a pantalla completa (la única vía
    /// pública para «cerrar» un PiP ajeno: traer su tarea al frente).
    private fun launchEnemyFullscreen(ctx: Context, pkg: String) {
        try {
            val li = ctx.packageManager.getLaunchIntentForPackage(pkg) ?: return
            li.addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
            )
            ctx.startActivity(li)
        } catch (e: Exception) {
            Log.w(TAG, "expandir $pkg falló: ${e.message}")
        }
    }

    /// Cierre del engranaje: kill de los enemigos ya backgrounded + aviso
    /// al atardecer de que puede fundir de vuelta (estamos en casa).
    /// v14.47 · LA VERIFICACIÓN — a los 1,4 s se re-consulta la firma
    /// PiP: si un vídeo flotante sobrevivió (un OEM terco, un kill
    /// ignorado), el engranaje gira OTRA VEZ. «Que realmente vayan
    /// matando el PiP» — de verdad.
    private fun finish(ctx: Context, targets: Collection<String>, kill: Boolean) {
        if (kill) {
            for (pkg in targets) killProcess(ctx, pkg)
        }
        busy = false
        // Estamos en casa y el engranaje acabó: fundido de vuelta.
        AtardecerOverlay.releaseIfHolding(ctx)
        // ¿Llegó alguien mientras girábamos? Su turno ahora.
        val queued = synchronized(pendingLock) {
            val q = pending.toList(); pending.clear(); q
        }
        if (queued.isNotEmpty()) {
            Log.i(TAG, "Cola de expulsión: ${queued.size} pendiente(s)")
            expel(ctx, queued, true)
        }
        // LA VERIFICACIÓN — una sola re-visita (no un bucle): el PiP
        // que sobrevivió al kill encuentra el engranaje otra vez.
        if (kill && targets.isNotEmpty()) {
            main.postDelayed({
                try {
                    val zombis = queryPipSuspects(ctx, targets.toSet())
                    if (zombis.isNotEmpty()) {
                        Log.w(TAG, "VERIFICACIÓN: $zombis siguen en PiP — segunda vuelta")
                        expel(ctx, zombis, true)
                    }
                } catch (_: Exception) {}
            }, VERIFY_MS)
        }
    }

    private fun killProcess(ctx: Context, pkg: String) {
        try {
            val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            am.killBackgroundProcesses(pkg)
            Log.i(TAG, "killBackgroundProcesses($pkg)")
        } catch (e: Exception) {
            Log.w(TAG, "kill $pkg falló: ${e.message}")
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // LA FIRMA PiP — ¿quién termina en PAUSED sin STOPPED?
    // ─────────────────────────────────────────────────────────────────
    /**
     * Consulta UsageEvents (ventana de 60 s) y devuelve los candidatos
     * cuyo ÚLTIMO evento es PAUSED (ni RESUMED=foreground, ni STOPPED/
     * DESTROYED=muerto): la firma exacta de una ventana PiP viva.
     */
    fun queryPipSuspects(context: Context, candidates: Set<String>): Set<String> {
        if (candidates.isEmpty()) return emptySet()
        val suspects = HashSet<String>()
        try {
            val usm = context.applicationContext
                .getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val now = System.currentTimeMillis()
            val events = usm.queryEvents(now - 60_000, now + 50)
            val ev = UsageEvents.Event()
            // Último tipo de evento visto por paquete.
            val lastType = HashMap<String, Int>()
            while (events.hasNextEvent() && events.getNextEvent(ev)) {
                val pkg = ev.packageName ?: continue
                if (pkg in candidates) lastType[pkg] = ev.eventType
            }
            for ((pkg, type) in lastType) {
                if (type == EV_PAUSED) suspects.add(pkg)
            }
            // Los que NO aparecieron en 60 s: sin ventana reciente —
            // ni tocarlos (relanzar a un muerto = resucitar al enemigo).
        } catch (e: Exception) {
            Log.w(TAG, "queryPipSuspects falló: ${e.message}")
        }
        return suspects
    }

    /// El antiguo goHome() genérico — ELIMINADO de los caminos de
    /// expulsión (provocaba el PiP fantasma). Queda aquí documentado
    /// para que nadie lo vuelva a escribir:
    //   Intent(ACTION_MAIN).addCategory(CATEGORY_HOME)  ← NUNCA MÁS
}
