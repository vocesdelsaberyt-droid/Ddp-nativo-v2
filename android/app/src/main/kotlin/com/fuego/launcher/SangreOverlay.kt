package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.64 · «EL PROGRAMA DE SANGRE» — LA PRÓRROGA DE SANGRE 2.0.
//
// LA ORDEN DEL DIRECTOR (sus palabras, el concepto que recordaba y que
// vivía huérfano desde la v5.2.0 — la demolición del Escudo se llevó el
// overlay nativo donde nació en la v2.9.0):
//
//   «Una ventana flotante que sale cuando acaba el minuto del peaje
//    del cuarto intento y que para todo. Y dice: ¿Te puedo dejar 30
//    segundos más de prórroga pero pierdes toda tu racha? ¿Crees que
//    vale la pena o no? Obviamente tendría que poner que NO y le
//    sacas — y ya no puede acceder a ninguna app más. Pero si le da
//    que SÍ, son 30 segundos en los que vibra el móvil poco a poco
//    como un latido hasta que se acaba. Si sale antes de los 30
//    segundos, SE SALVA (la racha vive). Si se queda hasta el final,
//    la racha SE BORRA.»
//
// LA IMPLEMENTACIÓN (sin accesibilidad — el permiso de overlay que la
// carta ya usa, el UsageEvents oficial que el motor ya lee):
//   · Al DISPARARSE la alarma del peaje con el usuario DENTRO de la
//     app enemiga: esta ventana nace SOBRE la app (pararlo todo).
//   · NO → honor: expulsión clásica + exit=salir_ya (cero castigo —
//     elegir marcharse es la conducta que se refuerza).
//   · Silencio 12 s → la ventana se toma por un NO tímido, pero paga
//     el precio del que se quedó mirando: exit=timeout (−10 %).
//   · SÍ → 30 s de prórroga: el móvil late (vibración de corazón que
//     se apaga) mientras un vigía lee el foco cada 700 ms.
//       – SALE ANTES (o el PiP muere): SALVADO — exit=prorroga_salvado,
//         racha intacta, cero castigo. El latido calla al instante.
//       – SE QUEDA HASTA EL FINAL: exit=prorroga_perdida — LA RACHA SE
//         BORRA (streak = 0) + el −10 % del fin de peaje + expulsión.
//   · La contabilidad viaja por la cola canónica (FireState.enqueue
//     PeajeExit): una sola verdad, la drena quien despierta a Dart.
// ─────────────────────────────────────────────────────────────────────────────

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.Space
import android.widget.TextView
import android.util.TypedValue

object SangreOverlay {

    private const val TAG = "Fuego/Sangre"
    private const val PROLONG_MS = 30_000L       // la prórroga: 30 s latiendo
    private const val DECISION_MS = 12_000L      // el silencio también decide
    private const val PULSO_MS = 700L            // el vigía lee el foco

    // v16.2.1 · F4.1 §1 — LA VENTANA ANCLADA DEL VIGÍA. El RESUMED
    // original de la enemiga nació al ENTRAR (hace ~60 s con el minuto
    // del peaje): una ventana rodante de 20 s lo dejaba FUERA y el
    // usuario quieto DENTRO se leía como «ya se fue» (SALVADA falsa al
    // primer pulso — la regla «quedarse hasta el final borra la racha»
    // quedaba en humo). El vigía ahora ancla la consulta a
    // nacio−120 s (mismo baseline que reevaluarSangre) y decide por
    // EVIDENCIA: último RESUMED, toques (USER_INTERACTION) sobre la
    // enemiga, o nada demostrable → INDETERMINADA.
    private const val ANCLA_MS = 120_000L

    private val main = Handler(Looper.getMainLooper())
    private var view: View? = null
    private var windowManager: WindowManager? = null
    private var decidiendo = false               // re-entrada del receiver
    private var latiendo = false                 // la prórroga vive
    private val vigias = mutableListOf<Runnable>()
    private var enemigo = ""
    private var contadorVivo: TextView? = null          // v16.2.0 · §14: el latido SE VE
    // v16.2.1 · §1: ningún pulso pudo demostrar NI la permanencia NI
    // la salida (sin permiso de uso / eventos purgados / OEM callado).
    // Al vencer: INDETERMINADA (racha viva, puerta cerrada, sin fiesta).
    @Volatile private var indeterminado = false

    // ── LA PREGUNTA ─────────────────────────────────────────────────

    /**
     * Nace SOBRE la app enemiga cuando el minuto del peaje se apagó.
     * Devuelve false si no puede nacer (sin overlay / ya decidida):
     * el caller cae al camino clásico de la alarma.
     */
    /** v16.2.0 · ¿el latido vive? (FireState.attach lo consulta antes
     *  de cerrar una marca huérfana que aún respira). */
    fun latiendoAhora(): Boolean = latiendo

    @SuppressLint("SetTextI18n")
    fun mostrar(context: Context, pkg: String): Boolean {
        if (decidiendo || latiendo) return true   // ya vive su momento
        val ctx = context.applicationContext
        if (!PaseFlotante.canShow(ctx)) return false
        if (view != null) return true
        decidiendo = true
        enemigo = pkg
        main.post {
            try {
                val wm = ctx.getSystemService(Context.WINDOW_SERVICE) as WindowManager
                windowManager = wm
                val dm = ctx.resources.displayMetrics
                val ancho = (dm.widthPixels * 0.88f).toInt()

                val lp = WindowManager.LayoutParams(
                    ancho,
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                            or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                            or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.CENTER
                    dimAmount = 0.60f
                    flags = flags or WindowManager.LayoutParams.FLAG_DIM_BEHIND
                    setTitle("FUEGO · La Sangre")
                }

                wm.addView(buildPregunta(ctx), lp)
                view = cardVivo

                // El silencio también decide: 12 s sin elegir = el precio
                // del que se quedó mirando (timeout, −10 %).
                val guarda = Runnable {
                    if (decidiendo && view != null) {
                        Log.i(TAG, "SANGRE: silencio — se toma por timeout")
                        decidir(ctx, "timeout")
                    }
                }
                vigias.add(guarda)
                main.postDelayed(guarda, DECISION_MS)
            } catch (e: Exception) {
                Log.w(TAG, "mostrar falló: ${e.message}")
                decidiendo = false
            }
        }
        return true
    }

    // La vista viva (para que el guarda del silencio sepa que nació).
    private var cardVivo: View? = null

    private fun buildPregunta(ctx: Context): View {
        val bebas = try { FuegoBrand.bebas(ctx) } catch (_: Exception) { null }
        val sora = try { FuegoBrand.soraRegular(ctx) } catch (_: Exception) { null }

        fun dp(v: Float): Int =
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, v, ctx.resources.displayMetrics
            ).toInt()

        val card = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24f), dp(22f), dp(24f), dp(20f))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#F5101010"))
                cornerRadius = dp(12f).toFloat()
                setStroke(dp(1f), Color.parseColor("#80FF3B3B"))
            }
        }

        card.addView(TextView(ctx).apply {
            text = "EL MINUTO SE ACABÓ"
            setTextColor(Color.parseColor("#FF6B6B"))
            textSize = 11f
            letterSpacing = 0.16f
            typeface = sora
        })
        card.addView(TextView(ctx).apply {
            text = "¿30 SEGUNDOS MÁS…\nPERO TU RACHA ARDE?"
            setTextColor(Color.parseColor("#FFF3E4"))
            textSize = 25f
            typeface = bebas
            setLineSpacing(dp(2f).toFloat(), 1f)
            setPadding(0, dp(10f), 0, dp(8f))
        })
        card.addView(TextView(ctx).apply {
            text = "Te dejo la prórroga, pero si te quedas hasta el " +
                    "final, PIERDES TODA TU RACHA. Si sales antes de que " +
                    "el latido se apague, te salvas. ¿Crees que vale la pena?"
            setTextColor(Color.parseColor("#B8B2A8"))
            textSize = 11.5f
            typeface = sora
            setLineSpacing(dp(3f).toFloat(), 1f)
            setPadding(0, 0, 0, dp(6f))
        })

        val botones = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(14f), 0, 0)
        }
        val no = Button(ctx).apply {
            text = "NO — SALIR YA"
            setTextColor(Color.parseColor("#FFF3E4"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = try { FuegoBrand.soraMedium(ctx) } catch (_: Exception) { null }
            isAllCaps = false
            stateListAnimator = null
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FF202020"))
                cornerRadius = dp(3f).toFloat()
                setStroke(dp(1f), Color.parseColor("#59FF3B3B"))
            }
            setPadding(dp(18f), dp(15f), dp(18f), dp(15f))
            setOnClickListener { decidir(ctx, "salirYa") }
        }
        val si = Button(ctx).apply {
            text = "SÍ — 30 SEGUNDOS"
            setTextColor(Color.parseColor("#FF6B6B"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = try { FuegoBrand.soraMedium(ctx) } catch (_: Exception) { null }
            isAllCaps = false
            stateListAnimator = null
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FF202020"))
                cornerRadius = dp(3f).toFloat()
                setStroke(dp(1f), Color.parseColor("#CCFF3B3B"))
            }
            setPadding(dp(18f), dp(15f), dp(18f), dp(15f))
            setOnClickListener { arrancarLatido(ctx) }
        }
        botones.addView(no, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        botones.addView(Space(ctx), LinearLayout.LayoutParams(dp(8f), 1))
        botones.addView(si, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        card.addView(botones)
        cardVivo = card
        return card
    }

    // ── LAS DECISIONES ──────────────────────────────────────────────

    private fun cerrarVentana() {
        try { cardVivo?.let { windowManager?.removeView(it) } } catch (_: Exception) {}
        cardVivo = null
        view = null
        vigias.forEach { main.removeCallbacks(it) }
        vigias.clear()
    }

    /** NO / silencio: expulsión clásica con SU verdad encolada. */
    private fun decidir(ctx: Context, exitType: String) {
        if (!decidiendo) return
        decidiendo = false
        // v16.2.2 · F4.2 (P1-4): el SILENCIO de 12 s ya no se disfraza de
        // RECHAZADA — paga el −10 % del timeout y la vela lo cuenta
        // («RECHAZADA» queda para el NO del botón: cero castigo). D-2:
        // escritura condicional + reemplazo (purga) del exit de ese paquete.
        val propioRechazo = escribirResultado(
            ctx, if (exitType == "timeout") "SILENCIO" else "RECHAZADA")
        if (propioRechazo) {
            try { FireState.reemplazarPeajeExit(exitType, enemigo) } catch (_: Exception) {}
        }
        // La prórroga de la casa (v14.32) no debe ofrecer su puerta:
        // esta decisión ya cerró el peaje.
        try { FireState.setBloodExtensionUsed() } catch (_: Exception) {}
        try { FireState.setPeajeMode(false) } catch (_: Exception) {}
        cerrarVentana()
        // La expulsión clásica: la casa al frente (su contabilidad
        // drena la decisión al despertar).
        main.postDelayed({
            try {
                val intent = Intent(ctx, MainActivity::class.java).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                                Intent.FLAG_ACTIVITY_NO_USER_ACTION
                    )
                    putExtra("PEAJE_ALARM_FIRED", true)
                }
                ctx.startActivity(intent)
            } catch (e: Exception) {
                Log.w(TAG, "expulsión post-sangre falló: ${e.message}")
            }
            if (enemigo.isNotEmpty()) {
                try { FuegoPip.expel(ctx, listOf(enemigo), kill = true) } catch (_: Exception) {}
            }
        }, 120)
    }

    // ── EL LATIDO ───────────────────────────────────────────────────

    /**
     * SÍ: 30 s de prórroga. El móvil LATE como un corazón que se
     * apaga (pares lub-dub cada 2 s, amplitud menguante) mientras el
     * vigía lee el foco. Salir a tiempo = salvado.
     */
    private fun arrancarLatido(ctx: Context) {
        if (!decidiendo) return
        decidiendo = false
        latiendo = true
        indeterminado = false // v16.2.1 · §1: la evidencia empieza limpia
        // v16.2.0 · §14: la ventana NO se cierra — MUTA a contador mm:ss
        // (el usuario ve lo que abandona y cuánto queda de una vez).
        mutarAContador(ctx)
        Log.i(TAG, "SANGRE: la prórroga late 30 s — la racha está en juego")
        // El minuto muerto NO puede abrir la puerta de la carta: el
        // peaje sigue vivo (su protección) hasta que el latido decida.
        try { FireState.setPeajeMode(true) } catch (_: Exception) {}
        try { FireState.setPeajeTargetPackage(enemigo) } catch (_: Exception) {}
        arrancarCorazon(ctx)
        val nacio = System.currentTimeMillis()
        // v16.1.3 · SANGRE D1 (el kill del proceso ya no salva): el
        // latido se PERSISTE (fuego_fire_state/sangre_at+sangre_pkg) y
        // una alarma REAL (PeajeAlarmReceiver, requestCode 7778) cierra
        // la verdad a T+30 aunque HyperOS mate el proceso. Las ramas de
        // decisión BORRAN la marca — el vigía vivo manda si decide antes.
        try {
            // v16.2.0 · la marca viaja con reloj MONÓTONO (sangre_elapsed,
            // inmune a cambios de hora) y la alarma lleva respaldo set():
            // un SecurityException (Android 14+ sin «Alarmas y
            // recordatorios») dejaba la marca viva SIN alarma — huérfana.
            ctx.getSharedPreferences("fuego_fire_state", Context.MODE_PRIVATE)
                .edit().putLong("sangre_at", nacio)
                .putLong("sangre_elapsed", android.os.SystemClock.elapsedRealtime())
                .putString("sangre_pkg", enemigo).apply()
            val intent = Intent(ctx, PeajeAlarmReceiver::class.java).apply {
                putExtra("SANGRE_EXPIRY", true)
                putExtra("APP_PACKAGE", enemigo)
            }
            val pi = android.app.PendingIntent.getBroadcast(
                ctx, 7778, intent,
                android.app.PendingIntent.FLAG_IMMUTABLE or
                        android.app.PendingIntent.FLAG_UPDATE_CURRENT)
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as? android.app.AlarmManager
            val triggerAt = android.os.SystemClock.elapsedRealtime() + PROLONG_MS
            try {
                am?.setExactAndAllowWhileIdle(
                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            } catch (_: SecurityException) {
                am?.set(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            }
        } catch (_: Exception) {}

        val vigia = object : Runnable {
            override fun run() {
                if (!latiendo) return
                val transcurrido = System.currentTimeMillis() - nacio
                // v16.2.0 · §14: el contador VISIBLE (mm:ss) — real, del
                // mismo reloj que decide, no una animación suelta.
                val restante = ((PROLONG_MS - transcurrido) / 1000L).coerceAtLeast(0L)
                contadorVivo?.let { c ->
                    main.post { c.text = "${restante / 60}:${"%02d".format(restante % 60)}" }
                }
                // v16.2.2 · F4.2 (D-1): la salida se comprueba TAMBIÉN en el
                // instante del vencimiento — el último pulso corrió a
                // T+29,3 s y una salida en el último ~0,7 s se cobraba como
                // PERDIDA. La regla manda: SALIR antes del fin SALVA.
                val vencioDentro = transcurrido >= PROLONG_MS &&
                        sigueDentro(ctx, nacio - ANCLA_MS)
                if (vencioDentro) {
                    // SE QUEDÓ HASTA EL FINAL: la racha arde… salvo que
                    // NINGÚN pulso pudiera demostrar nada (v16.2.1 · §1:
                    // sin permiso de uso / eventos purgados / OEM callado
                    // no se castiga por conjetura — INDETERMINADA).
                    val finala = if (indeterminado) "INDETERMINADA" else "PERDIDA"
                    Log.w(TAG, "SANGRE: venció el latido — $finala")
                    detenerLatido(ctx)
                    borrarMarcaSangre(ctx)
                    // v16.2.2 · F4.2 (G-1): la ventana-contador muere con el
                    // latido — antes quedaba ZOMBI sobre el launcher y la
                    // SIGUIENTE oferta de sangre del proceso era un no-op
                    // silencioso (mostrar() veía view!=null): el programa
                    // moría con el proceso.
                    cerrarVentana()
                    // v16.2.2 · F4.2 (D-2): escritura CONDICIONAL — el primer
                    // veredicto es la verdad (regla E); el perdedor de la
                    // carrera 7778↔vigía calla: ni cola ni expulsión.
                    val propio = escribirResultado(ctx, finala)
                    if (propio) {
                        val exit = if (indeterminado) "prorroga_indeterminada"
                                   else "prorroga_perdida"
                        try {
                            FireState.reemplazarPeajeExit(exit, enemigo)
                        } catch (_: Exception) {}
                        try { FireState.setBloodExtensionUsed() } catch (_: Exception) {}
                        try { FireState.setPeajeMode(false) } catch (_: Exception) {}
                    }
                    main.postDelayed({
                        try {
                            val intent = Intent(ctx, MainActivity::class.java).apply {
                                addFlags(
                                    Intent.FLAG_ACTIVITY_NEW_TASK or
                                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                                            Intent.FLAG_ACTIVITY_NO_USER_ACTION
                                )
                                putExtra("PEAJE_ALARM_FIRED", true)
                            }
                            ctx.startActivity(intent)
                        } catch (e: Exception) {
                            Log.w(TAG, "expulsión final falló: ${e.message}")
                        }
                        if (enemigo.isNotEmpty()) {
                            try {
                                FuegoPip.expel(ctx, listOf(enemigo), kill = true)
                            } catch (_: Exception) {}
                        }
                    }, 120)
                    return
                }
                // ¿SIGUE dentro (foco, toques o PiP vivo)? Si se fue: SALVADO.
                // v16.2.1 · §1: la consulta se ANCLA al nacimiento del
                // latido (−120 s) — ver ANCLA_MS.
                val sigue = sigueDentro(ctx, nacio - ANCLA_MS)
                if (!sigue) {
                    Log.i(TAG, "SANGRE: SALIÓ A TIEMPO — SE SALVA (racha viva)")
                    detenerLatido(ctx)
                    borrarMarcaSangre(ctx)
                    // v16.2.0 · §3.C: el resultado SALVADA_POR_SALIDA_
                    // ANTICIPADA queda persistido — la reentrada no
                    // reactiva la sesión y una alarma tardía no lo revierte.
                    // v16.2.2 · F4.2 (G-1 + D-2): ventana cerrada y escritura
                    // condicional (el primer veredicto manda).
                    cerrarVentana()
                    val propioSalvado =
                        escribirResultado(ctx, "SALVADA_POR_SALIDA_ANTICIPADA")
                    if (propioSalvado) {
                        try {
                            FireState.reemplazarPeajeExit("prorroga_salvado", enemigo)
                        } catch (_: Exception) {}
                    }
                    try { FireState.setBloodExtensionUsed() } catch (_: Exception) {}
                    try { FireState.setPeajeMode(false) } catch (_: Exception) {}
                    // v16.1.3 (D5): despertar la casa YA — antes la
                    // victoria dormía en la cola hasta el próximo resume
                    // (y si el proceso moría antes, hasta la vuelta).
                    try {
                        val intent = Intent(ctx, MainActivity::class.java).apply {
                            addFlags(
                                Intent.FLAG_ACTIVITY_NEW_TASK or
                                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                                        Intent.FLAG_ACTIVITY_NO_USER_ACTION
                            )
                        }
                        ctx.startActivity(intent)
                    } catch (_: Exception) {}
                    return
                }
                main.postDelayed(this, PULSO_MS)
            }
        }
        vigias.add(vigia)
        main.postDelayed(vigia, PULSO_MS)
    }

    /** v16.1.3 · la decisión ya está tomada: la marca del latido se
     *  borra para que la alarma 7778 (si el proceso murió) respete. */
    private fun borrarMarcaSangre(ctx: Context) {
        try {
            ctx.getSharedPreferences("fuego_fire_state", Context.MODE_PRIVATE)
                .edit().remove("sangre_at").remove("sangre_elapsed")
                .remove("sangre_pkg").apply()
        } catch (_: Exception) {}
    }

    /** v16.2.0 · §3: el resultado persistido de la sangre — la
     *  reentrada (Recientes/launcher/notificación) lo consulta por el
     *  canal peekSangreResult y ninguna alarma tardía lo pisa. */
    private fun escribirResultado(ctx: Context, resultado: String): Boolean {
        return try {
            val sp = ctx.getSharedPreferences("fuego_fire_state", Context.MODE_PRIVATE)
            // v16.2.2 · F4.2 (D-2): el PRIMER veredicto es la verdad —
            // una alarma tardía (7778) o el vigía perdedor de la carrera
            // ya NO pueden pisar un resultado definitivo (regla E).
            if (!sp.getString("sangre_result", "").isNullOrEmpty()) return false
            sp.edit().putString("sangre_result", resultado).apply()
            true
        } catch (_: Exception) { false }
    }

    /** v16.2.0 · §14 — EL LATIDO SE VE: la ventana de la pregunta
     *  muta a contador mm:ss sin cerrarse (el usuario conserva el
     *  contexto visual y sabe qué hacer para salvarse). */
    @SuppressLint("SetTextI18n")
    private fun mutarAContador(ctx: Context) {
        try {
            val card = cardVivo as? LinearLayout ?: return cerrarVentana()
            card.removeAllViews()
            card.addView(TextView(ctx).apply {
                text = "EL LATIDO SE APAGA"
                setTextColor(Color.parseColor("#FF6B6B"))
                textSize = 11f
                letterSpacing = 0.16f
                gravity = Gravity.CENTER
            })
            contadorVivo = TextView(ctx).apply {
                text = "0:30"
                setTextColor(Color.parseColor("#FFF3E4"))
                textSize = 54f
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                gravity = Gravity.CENTER
                setPadding(0, dp(ctx, 12f), 0, dp(ctx, 8f))
            }
            card.addView(contadorVivo)
            card.addView(TextView(ctx).apply {
                text = "Sal ahora y tu racha vive.\nQuédate y la racha arde."
                setTextColor(Color.parseColor("#B8B2A8"))
                textSize = 11.5f
                gravity = Gravity.CENTER
            })
            windowManager?.updateViewLayout(card, card.layoutParams)
        } catch (_: Exception) { cerrarVentana() }
    }

    private fun dp(ctx: Context, v: Float): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP, v, ctx.resources.displayMetrics).toInt()

    /** ¿El enemigo tiene el foco, recibe toques o respira en PiP?
     *
     *  v16.2.1 · F4.1 §1 — LA LECTURA POR EVIDENCIA (antes: ventana
     *  rodante de 20 s tomando el ÚLTIMO RESUMED; un usuario quieto
     *  generaba CERO eventos en esa ventana → fuga en blanco →
     *  SALVADA FALSA al primer pulso de 700 ms). Ahora:
     *    · último ACTIVITY_RESUMED de [desdeMs, ahora] == enemigo
     *      → dentro (el RESUMED original, emitido al entrar, vive en
     *      la ventana anclada);
     *    · último RESUMED de OTRO paquete → se fue (para salir, la
     *      enemiga PAUSA y otra app RESUME: es evidencia dura);
     *    · USER_INTERACTION (el «ojo verdadero» del Muro) sobre la
     *      enemiga → dentro (OEM que traga el RESUMED de RECIENTES);
     *    · sin permiso de uso / ventana muda → INCIERTO: no decide
     *      «se fue» (marca `indeterminado`); al vencer, INDETERMINADA.
     *  El PiP vivo sigue contando como «dentro» (la duda protege la
     *  racha — regla histórica). */
    private fun sigueDentro(ctx: Context, desdeMs: Long): Boolean {
        try {
            if (FuegoPip.queryPipSuspects(ctx, setOf(enemigo)).isNotEmpty()) {
                return true
            }
        } catch (_: Exception) { return true } // la duda protege la racha: sigue
        return when (estadoSalida(ctx, desdeMs)) {
            "fue" -> false
            else -> true // "dentro" o "incierto": la salida NO está demostrada
        }
    }

    /** v16.2.1 · §1 — la lectura cruda del canal de uso, ANCLADA:
     *  "dentro" | "fue" | "incierto". Nunca lanza, nunca conjetura. */
    private fun estadoSalida(ctx: Context, desdeMs: Long): String {
        if (!tieneAccesoUso(ctx)) {
            indeterminado = true
            return "incierto"
        }
        return try {
            val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE)
                    as? UsageStatsManager ?: run {
                indeterminado = true; return "incierto"
            }
            val events = usm.queryEvents(desdeMs, System.currentTimeMillis() + 50)
            val ev = UsageEvents.Event()
            var ultimo = ""          // último RESUMED (cualquier paquete)
            var tocoEnemigo = false  // USER_INTERACTION sobre la enemiga
            // v16.2.2 · F4.2 (B-3): KEYGUARD/pantalla-off — bloquear o
            // apagar la pantalla NO emite RESUMED: el usuario con el
            // móvil cerrado en el bolsillo se cobraba como PERDIDA. La
            // pantalla apagada DESPUÉS del último RESUMED = ni dentro ni
            // «fue»: INCIERTO (al vencer, INDETERMINADA — ni castigo por
            // un bolsillo, ni celebración por una app que no abandonó).
            var tsResumen = 0L       // ts del último ACTIVITY_RESUMED
            var tsPantalla = 0L      // ts del último KEYGUARD_SHOWN/SCREEN_OFF
            while (events.hasNextEvent() && events.getNextEvent(ev)) {
                val p = ev.packageName ?: continue
                when (ev.eventType) {
                    UsageEvents.Event.ACTIVITY_RESUMED -> {
                        ultimo = p
                        tsResumen = ev.timeStamp
                    }
                    UsageEvents.Event.USER_INTERACTION ->
                        if (p == enemigo) tocoEnemigo = true
                    UsageEvents.Event.KEYGUARD_SHOWN,
                    UsageEvents.Event.SCREEN_NON_INTERACTIVE ->
                        tsPantalla = ev.timeStamp
                }
            }
            when {
                tsPantalla > tsResumen -> {
                    // pantalla cerrada y sin RESUMED posterior: zona ciega
                    indeterminado = true; "incierto"
                }
                ultimo == enemigo -> "dentro"
                ultimo.isNotEmpty() -> "fue"
                tocoEnemigo -> "dentro"
                else -> { indeterminado = true; "incierto" }
            }
        } catch (_: Exception) {
            indeterminado = true
            "incierto"
        }
    }

    /** EL CORAZÓN: 15 pares lub-dub en 30 s, muriendo de a poco. */
    @Suppress("DEPRECATION")
    private fun arrancarCorazon(ctx: Context) {
        try {
            val vib: Vibrator =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as? VibratorManager)?.defaultVibrator ?: return
                } else {
                    ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator ?: return
                }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val timings = ArrayList<Long>()
                val amps = ArrayList<Int>()
                // 15 latidos (cada 2 s): lub (fuerte) - dub (suave) - reposo.
                for (i in 0 until 15) {
                    val a = (220 - i * 13).coerceAtLeast(22)
                    timings.addAll(listOf(0L, 140L, 90L, 90L, 1680L))
                    amps.addAll(listOf(0, a, (a * 0.45f).toInt().coerceAtLeast(10), a / 3, 0))
                }
                vib.vibrate(
                    VibrationEffect.createWaveform(
                        timings.toLongArray(), amps.toIntArray(), -1
                    )
                )
            } else {
                val patron = ArrayList<Long>()
                for (i in 0 until 15) {
                    patron.addAll(listOf(0L, 140L, 90L, 90L, 1680L))
                }
                vib.vibrate(patron.toLongArray(), -1)
            }
        } catch (e: Exception) {
            Log.w(TAG, "el corazón no late: ${e.message}")
        }
    }

    private fun detenerLatido(ctx: Context) {
        latiendo = false
        vigias.forEach { main.removeCallbacks(it) }
        vigias.clear()
        try {
            val vib: Vibrator? =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as? VibratorManager)?.defaultVibrator
                } else {
                    ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                }
            vib?.cancel()
        } catch (_: Exception) {}
    }

    /// Introspección para el Muro: la sangre está en pantalla (la
    /// carta calla — su minuto ya decidió).
    fun vive(): Boolean = decidiendo || latiendo
}
