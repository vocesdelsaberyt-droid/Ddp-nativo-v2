// android/app/src/main/kotlin/com/fuego/launcher/AtardecerOverlay.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.8 «EL REFLEJO ESTABLE» — El Atardecer Digital (Fade 2.0).
//
// v6.9.8 (EL REFLEJO ESTABLE — la auditoría del Director: «haz auditoría
//   del código de ese servicio de la flotante y por qué no va. Tiene que
//   ir»): EL REFLEJO vuelve — y esta vez con la ley del fusible grabada
//   a fuego. El reflejo es el ritual que el Director amó: entrar sin
//   pase a una enemiga (venga del launcher, de una notificación o de
//   RECIENTES) y ver CAER EL SOL sobre la tentación — al abrirse el
//   cielo, LA CARTA decide. Lo que mató a la versión anterior fue un
//   ciclo de vida sin garantías: un velo que podía re-nacer solo y un
//   candado `running` que podía quedarse vivo — y mientras ese candado
//   viviera, guardEnemy() callaba PARA SIEMPRE (la carta no salía más).
//   Las CUATRO leyes del reflejo nuevo:
//     1. CORTO: 2,6 s de ocaso + 0,7 s de disipación. Nada más.
//     2. FUSIBLE: a los 6 s se retira SOLO, entregue o no entregue.
//     3. UNA SOLA ENTREGA: onReady (la carta) se dispara UNA vez —
//        con token de generación: los cadáveres de animadores viejos
//        no pueden hablar.
//     4. MUERE CON CUALQUIER DUEÑO: end()/cleanupQuiet() y la noche de
//        la expulsión lo matan al instante — jamás sobrevive a su
//        escenario. Y cancelReflejo() lo retira si el usuario vuelve
//        a casa o apaga la pantalla.
//   Además el Muro (tick) barre la salud del velo: un isRunning()
//   zombi de >30 s sin pase se retira a la fuerza (la carta nunca más
//   puede quedar muda por un velo muerto).
//
// v6.9.1 «EL REESCANEO» — El Atardecer Digital (Fade 2.0).
//
// v6.8.1 (LA ÚLTIMA LUZ, pedida por el Director tras el testeo del
// Interceptor): la noche de la CARTA (nightTransition) — fundido al
// 100 % de negro → en el negro SE LANZA LA CASA (la maquinaria corre
// a ciegas) → fundido 100 %→0 que revela el hogar de forma elegante.
// Y la ÚLTIMA LUZ ahora SE VE de verdad: un rescoldo ámbar sobre la
// noche cerrada — visible, premium, fluido — en vez del texto tenue
// que el negro se tragaba.
//
// EL PEDIDO DEL DIRECTOR: «el fade que oscurecía el móvil al final
// del pase era una maravilla, quisiera retomarlo». Su instinto era
// correcto y la neurociencia lo respalda:
//
//   • REGLA PEAK-END (Kahneman 1993): la memoria guarda el FINAL de
//     la experiencia, no su duración. Un pase que termina en un
//     atardecer hermoso se recuerda como un ritual; un pase que
//     termina en un muro que azota se recuerda como un secuestro.
//     El atardecer convierte el fin del pase en un BUEN recuerdo —
//     y el buen recuerdo es el que trae al usuario de vuelta.
//   • SALIENCIA TEMPORAL: el sol que se hunde hace visible e
//     irreversible el paso del tiempo — un hito temporal que ningún
//     número de cuenta atrás comunica (procesamiento analógico del
//     tiempo en corte parietal, mejor retenido que dígitos).
//   • AVERSIÓN A LA PÉRDIDA VISIBILIZADA (Kahneman-Tversky 1979):
//     la luz se va. Quedarse = perder el sol. La pérdida no se
//     explica: SE VE.
//   • FRICCIÓN AMBIENTAL SIN REACTANCIA (Brehm 1966): la
//     reactancia psicológica se dispara ante restricciones BRUSCAS
//     y tomadas de control. El atardecer es gradual, táctilmente
//     inofensivo (FLAG_NOT_TOUCHABLE: no robamos ni un toque) y
//     bellísimo — presión ambiental pura, cero rencor.
//   • one sec (Grüning, PNAS 2023) probó que la fricción al ENTRAR
//     reduce aperturas un 57%. FUEGO añade fricción al SALIR: un
//     ángulo que NINGÚN competidor cubre (Opal bloquea por VPN,
//     nadie ritualiza el cierre).
//
// POR QUÉ UN MOTOR NUEVO (y no arreglar el viejo):
// El fade original (v1.4.0) vivía DENTRO de DopamineFadeService, un
// AccessibilityService de la era v2.5.0. Desde v5.0.0 (GUARDIA 2.0)
// los usuarios nuevos NO conceden accesibilidad → instance() == null
// → startFade() caía al vacío: el fade llevaba MUERTO para toda
// instalación nueva. Este motor no depende de nada que el usuario
// pueda no haber concedido: solo SYSTEM_ALERT_WINDOW (ya obligatorio
// para EL MURO — sin él no hay producto).
//
// SEGURIDAD (lecciones del bug v4.6.0 «oscurecimiento persistente»):
//   1. NUNCA se escribe Settings.System.SCREEN_BRIGHTNESS: el velo
//      es una ventana de ESTE proceso — muere con él. Cero estado
//      global visual.
//   2. El volumen SÍ es estado global → se persiste el volumen
//      original en prefs ANTES de tocarlo (orphan_music_volume) y
//      MainActivity lo recupera al arrancar si un fade quedó a
//      medias por muerte de proceso (mismas claves que la era
//      anterior: recuperación retrocompatible).
//   3. FUSIBLE TTL: duración + 15 s y el atardecer se retira solo.
//      Jamás puede quedar un cielo pegado a la pantalla.
//   4. Idempotente: si ya hay un atardecer corriendo, begin() se
//      ignora (sin dobles cielos para usuarios turbo).
//   5. FLAG_NOT_TOUCHABLE: el usuario conserva TODO el control
//      táctil mientras anochece. La presión es el cielo, no el robo
//      de input. El MURO (expulsión) llega solo al vencer el pase.
//
// DOS MODOS:
//   • MODE_FULL  — pase mindful: el mundo llega al 92 % de noche.
//   • MODE_HALF  — peaje / prórroga de sangre: tope 50 % (hay que
//     ver para emergencias — canon v4.3.0: nunca negro total en el
//     peaje).
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.AccelerateInterpolator
import android.view.animation.DecelerateInterpolator
import android.view.animation.LinearInterpolator

object AtardecerOverlay {

    private const val TAG = "Fuego/Atardecer"

    /// Modos (canon del fade desde v4.3.0).
    const val MODE_FULL = 0 // pase mindful → 92 % de noche
    const val MODE_HALF = 1 // peaje / prórroga → 50 % máx

    /// Alphas máximos por modo.
    private const val MAX_ALPHA_FULL = 0.92f
    private const val MAX_ALPHA_HALF = 0.50f

    /// v6.8.0 (EL FUNDIDO): los ÚLTIMOS 5 s del pase — el cielo se
    /// funde en NEGRO TOTAL («de a poco hasta fundirse en negro», el
    /// pedido del Director). El atardecer amaina en T-30→T-5, la
    /// noche absoluta cae en T-5→T-0, y el negro SE MANTIENE mientras
    /// la expulsión expulsa (FuegoPip corre detrás del velo) hasta que
    /// la casa llega al frente y funde DE VUELTA (900 ms) — «ojos
    /// cerrados → transición → ojos abiertos en el home».
    private const val BLACKOUT_S = 5f

    /// Mantener el velo negro mientras expulsa: máximo 12 s de espera
    /// a que la casa llegue (fusible anti-velo-eterno).
    private const val HOLD_TTL_MS = 12_000L

    /// El fundido de vuelta al llegar a casa.
    /// v6.8.0.1 (LA TRANSICIÓN DEL DIRECTOR): curva DECELERATE — se abre
    /// rápido y aterriza suave («ojos que se abren»), nunca lineal (el
    /// ojo percibe el brillo en escala logarítmica: lineal se ve como
    /// un tirón). Duración 900 ms: tiempo de un parpadeo largo.
    private const val RELEASE_MS = 900L

    /// Fundido de ENTRADA del velo cuando nace ya de noche (sin
    /// atardecer vivo): la noche CAE, no golpea.
    private const val FALL_IN_MS = 420L

    /// v6.8.1 (LA ÚLTIMA LUZ): la noche de la CARTA respira este tiempo
    /// en el 100 % de negro — con la última luz encendida — antes de
    /// fundir de vuelta y revelar la casa. El pico del ritual: un
    /// instante de quietud absoluta entre la decisión y el hogar.
    private const val NIGHT_BEAT_MS = 850L

    /// Vida mínima del negro cuando no hay engranaje que esperar: la
    /// noche respira un instante antes de abrir los ojos en casa.
    private const val HOLD_MIN_MS = 1_500L

    /// Margen del fusible TTL tras la duración nominal.
    private const val TTL_MARGIN_MS = 15_000L

    // ── v6.9.8 (EL REFLEJO ESTABLE) — el ocaso del encuentro ──────
    /// El sol cae en 2,6 s: suficiente para VERLO caer (el hito
    /// temporal), demasiado corto para ser un secuestro.
    private const val REFLEJO_RISE_MS = 2_600L

    /// El cielo se disipa en 0,7 s: la app enemiga reaparece y LA
    /// CARTA nace sobre ella (el reflejo entrega y se marcha).
    private const val REFLEJO_FADE_MS = 700L

    /// Fusible ABSOLUTO del reflejo: ocurra lo que ocurra (animador
    /// muerto, WM caído, OEM estrangulado), 6 s y se retira solo.
    /// Jamás un reflejo eterno — jamás un candado vivo.
    private const val REFLEJO_TTL_MS = 6_000L

    /// Umbral de «ÚLTIMA LUZ» (el aviso + háptica del final).
    private const val LAST_LIGHT_AT = 0.66f

    @Volatile private var view: SunsetView? = null
    @Volatile private var windowManager: WindowManager? = null
    @Volatile private var animator: android.animation.ValueAnimator? = null
    @Volatile private var running = false

    /// v6.8.0: EL VELÓDROMO — el negro ya cayó y la expulsión corre
    /// detrás. La casa abrirá los ojos (releaseIfHolding).
    @Volatile private var holding = false

    @Volatile private var audioManager: AudioManager? = null
    @Volatile private var savedMusicVolume = -1

    // ── v6.9.8 (EL REFLEJO): estado del ocaso del encuentro ───────
    /// True mientras el reflejo vive. Solo lo toca el hilo principal
    /// (todos los caminos de este objeto corren en `main`).
    @Volatile private var reflejoActivo = false

    /// Token de generación: cada reflejo nuevo y cada limpieza lo
    /// incrementan — un animador cadáver (cancelado, reemplazado,
    /// huérfano) ve un gen distinto y SE CALLA para siempre.
    private var reflejoGen = 0

    /// La entrega (onReady → la carta) ya se hizo: UNA sola verdad.
    private var reflejoEntregado = false

    private val main = Handler(Looper.getMainLooper())
    private var ttlRunnable: Runnable? = null
    private var lastLightPulsed = false

    fun isRunning(): Boolean = running

    /// ¿Tenemos permiso de dibujar sobre otras apps?
    /// (Concedido por la puerta del MURO — requisito del producto.)
    private fun canDraw(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                android.provider.Settings.canDrawOverlays(context)

    // ─────────────────────────────────────────────────────────────────
    // EL COMIENZO DEL ATARDECER
    // ─────────────────────────────────────────────────────────────────
    /// Idempotente: si un atardecer ya vive, esta llamada se ignora.
    /// (Prórroga: el que EXTIEENDE el pase debe llamar end() antes —
    ///  FireService lo hace al reiniciar el temporizador: el sol
    ///  vuelve a salir para los minutos extra.)
    fun begin(context: Context, seconds: Int = 30, mode: Int = MODE_FULL) {
        if (running) {
            android.util.Log.w(TAG, "begin() ignorado — ya hay un atardecer corriendo")
            return
        }
        if (!canDraw(context)) {
            android.util.Log.w(TAG, "begin() sin permiso de overlay — el muro seguirá su curso")
            return
        }
        val appContext = context.applicationContext
        main.post {
            try {
                if (running) return@post
                running = true
                lastLightPulsed = false

                // 1) Capturar y persistir el volumen ANTES de tocarlo
                //    (defensa anti-huérfano — ver cabecera §2).
                audioManager = appContext
                    .getSystemService(Context.AUDIO_SERVICE) as AudioManager
                savedMusicVolume = audioManager
                    ?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: -1
                persistOrphanVolume(appContext)

                // 2) La ventana del cielo.
                // v6.9.1 «EL REESCANEO» (REVISIÓN): si el velo no nace
                // (permiso revocado a mitad, WM caído), NO dejar `running`
                // en true — era un STUCK que cegaba a guardEnemy() para
                // SIEMPRE (ninguna carta salía jamás). cleanup SIEMPRE.
                val sunset = createVeil(appContext, mode)
                if (sunset == null) {
                    android.util.Log.e(TAG, "begin(): el velo no nació — limpieza total (v6.9.1)")
                    cleanupQuiet(appContext)
                    return@post
                }

                // 3) Háptica de apertura: un pulso suave — el cielo
                //    anuncia su llegada (no asusta: informa).
                pulse(appContext)

                val durationMs = seconds * 1000L
                // v6.8.0 (EL FUNDIDO): el atardecer de siempre amaina en
                // T-30→T-5 y los ÚLTIMOS 5 s funden a NEGRO TOTAL —
                // «todo se oscurece de a poco hasta fundirse en negro».
                val sunsetFrac =
                    ((seconds - BLACKOUT_S).coerceAtLeast(0f)) / seconds.toFloat()
                animator = android.animation.ValueAnimator.ofFloat(0f, 1f).apply {
                    duration = durationMs
                    interpolator = LinearInterpolator()
                    addUpdateListener { a ->
                        val p = a.animatedValue as Float
                        if (sunsetFrac <= 0f || p <= sunsetFrac) {
                            // EL ATARDECER (la animación de antes).
                            val sp = if (sunsetFrac <= 0f) 1f else p / sunsetFrac
                            sunset.progress = sp
                            sunset.blackMix = 0f
                            sunset.viewAlpha = sp * sunset.maxAlpha
                            duckVolume(sp)
                        } else {
                            // EL FUNDIDO — la caída final a negro.
                            val bp = ((p - sunsetFrac) / (1f - sunsetFrac))
                                .coerceIn(0f, 1f)
                            sunset.progress = 1f
                            // El peaje (HALF) jamás llega a negro total —
                            // hay que VER para las emergencias.
                            val cap = sunset.maxAlpha
                            val target = if (sunset.duckToHalf) cap else 1f
                            sunset.viewAlpha = cap + bp * (target - cap)
                            if (!sunset.duckToHalf) sunset.blackMix = bp
                            duckVolume(1f)
                        }
                        if (!lastLightPulsed && p >= LAST_LIGHT_AT) {
                            lastLightPulsed = true
                            pulse(appContext)
                        }
                    }
                    start()
                }

                // 4) Fusible TTL: jamás un cielo eterno.
                ttlRunnable = Runnable {
                    android.util.Log.w(TAG, "TTL: el atardecer se retira solo")
                    end(appContext)
                }
                main.postDelayed(ttlRunnable!!, durationMs + TTL_MARGIN_MS)

                android.util.Log.i(
                    TAG,
                    "Atardecer INICIADO (${seconds}s · fundido final ${BLACKOUT_S}s · modo=${if (mode == MODE_HALF) "peaje/50%" else "pase/92%→negro"} · vol=$savedMusicVolume)"
                )
            } catch (e: Exception) {
                android.util.Log.e(TAG, "begin falló: ${e.message}")
                cleanupQuiet(appContext)
            }
        }
    }

    /// v6.8.0: la ventana del velo (compartida por begin y beginHold).
    private fun createVeil(appContext: Context, mode: Int = MODE_FULL): SunsetView? {
        if (!canDraw(appContext)) {
            android.util.Log.w(TAG, "sin permiso de overlay — el velo no nace")
            return null
        }
        val wm = appContext
            .getSystemService(Context.WINDOW_SERVICE) as WindowManager
        windowManager = wm

        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                    or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                    or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                    or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
                    or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
            setTitle("FUEGO · Atardecer del Pase")
        }

        val sunset = SunsetView(appContext).apply {
            maxAlpha = if (mode == MODE_HALF) MAX_ALPHA_HALF else MAX_ALPHA_FULL
            duckToHalf = mode == MODE_HALF
            // v16.1.3 · LA NOCHE SECA (orden del Director §8): la
            // preferencia de velo del Ajuste («negro») llega por
            // FuegoPrefs (PuenteFlotante.setVelo, cadena reparada).
            try {
                nocheSeca = appContext.getSharedPreferences("FuegoPrefs", Context.MODE_PRIVATE)
                    .getString("velo_style", "atardecer") == "negro"
            } catch (_: Exception) {}
        }
        wm.addView(sunset, lp)
        view = sunset
        return sunset
    }

    // ─────────────────────────────────────────────────────────────────
    // EL CIERRE — retira el cielo y devuelve el mundo (y el volumen).
    // ─────────────────────────────────────────────────────────────────
    fun end(context: Context) {
        val appContext = context.applicationContext
        main.post {
            try {
                // v6.8.1.1 (REVISIÓN DE ÉLITE): PRIMERO se baja el hold,
                // DESPUÉS se cancela — onAnimationEnd también corre en
                // cancel(), y el listener de la noche consulta `holding`
                // para no lanzar la casa en un aborto.
                holding = false
                animator?.cancel()
                view?.let { windowManager?.removeView(it) }
            } catch (_: Exception) {
                // Ya retirado o el WM murió: perfecto.
            }
            restoreVolume(appContext)
            cleanupQuiet(appContext)
            android.util.Log.i(TAG, "Atardecer retirado — el mundo vuelve")
        }
    }

    // ── v6.8.0 (EL FUNDIDO) — la noche que espera a la casa ──────────
    /**
     * Congela el velo en NEGRO TOTAL. Lo llama el camino GANADOR de
     * la expiración (FuegoPip.expelOnExpiry) justo cuando el pase
     * muere: la expulsión —con su expansión de PiP— corre A CIEGAS
     * detrás del velo. Si no había atardecer vivo (la alarma del fade
     * murió con el proceso), el velo NACE ya en negro: la noche no
     * es opcional en el final de un pase.
     */
    fun beginHold(context: Context) {
        val appContext = context.applicationContext
        main.post {
            try {
                if (view != null) {
                    // El atardecer (o el fundido a medias) se congela en
                    // negro YA: la cuenta del pase llegó a cero.
                    // v6.8.0.1 (LA TRANSICIÓN): si el cielo aún no estaba
                    // en negro (alpha < 0,98 — el timer pudo morir a mitad
                    // de atardecer), la caída final es un FUNDIDO corto y
                    // acelerado, jamás un corte duro de luz a noche.
                    animator?.cancel()
                    animator = null
                    val veil = view
                    if (veil != null) {
                        val from = veil.viewAlpha
                        veil.progress = 1f
                        veil.blackMix = 1f
                        if (from < 0.98f) {
                            val fall = android.animation.ValueAnimator
                                .ofFloat(from, 1f).apply {
                                    duration = ((1f - from).coerceIn(0.05f, 1f) * FALL_IN_MS)
                                        .toLong().coerceAtLeast(140L)
                                    interpolator = AccelerateInterpolator(0.85f)
                                    addUpdateListener { an ->
                                        veil.viewAlpha = an.animatedValue as Float
                                    }
                                    start()
                                }
                            animator = fall
                        } else {
                            veil.viewAlpha = 1f
                        }
                    }
                    duckVolume(1f)
                } else {
                    // No hay velo: nacer NEGRO con un fundido de entrada
                    // (capturando el volumen antes de callarlo — la
                    // defensa anti-huérfano). v6.8.0.1: la noche CAE en
                    // 420 ms acelerados — antes nacía negra de golpe.
                    audioManager = appContext
                        .getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    savedMusicVolume = audioManager
                        ?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: -1
                    persistOrphanVolume(appContext)
                    val veil = createVeil(appContext, MODE_FULL) ?: return@post
                    veil.progress = 1f
                    veil.blackMix = 1f
                    veil.viewAlpha = 0f
                    val fall = android.animation.ValueAnimator.ofFloat(0f, 1f).apply {
                        duration = FALL_IN_MS
                        interpolator = AccelerateInterpolator(0.85f)
                        addUpdateListener { an ->
                            veil.viewAlpha = an.animatedValue as Float
                        }
                        start()
                    }
                    animator = fall
                    duckVolume(1f)
                }
                holding = true
                running = true
                // Fusible propio del hold: el negro NUNCA es eterno.
                ttlRunnable?.let { main.removeCallbacks(it) }
                ttlRunnable = Runnable {
                    android.util.Log.w(TAG, "TTL del hold: el negro se retira solo")
                    end(appContext)
                }
                main.postDelayed(ttlRunnable!!, HOLD_TTL_MS)
                // La noche mínima: sin engranaje que esperar, los ojos
                // se abren en casa a los 1,5 s (el fundido de vuelta).
                main.postDelayed({
                    if (holding && !FuegoPip.isBusy()) {
                        releaseIfHolding(appContext)
                    }
                }, HOLD_MIN_MS)
                android.util.Log.i(TAG, "HOLD: negro total — la expulsión corre a ciegas")
            } catch (e: Exception) {
                android.util.Log.e(TAG, "beginHold falló: ${e.message}")
                holding = false
                cleanupQuiet(appContext)
            }
        }
    }

    // ── v6.8.1 (LA ÚLTIMA LUZ) — la noche de la CARTA ───────────────
    /**
     * LA TRANSICIÓN PREMIUM DE LA CARTA, tal como la pidió el Director:
     * «quiero que el fade negro llegue al 100 por cien. Estando en cien
     * por cien se lance a la homescreen, y ahí, baje del 100 al 0
     * revelando la homescreen de forma elegante».
     *
     * TRES ACTOS:
     *   1. LA NOCHE CAE   — fundido 0 → 100 % de negro (420 ms acelerados
     *      o la caída proporcional si un atardecer vivía). La ÚLTIMA
     *      LUZ prende conforme cae la noche: el rescoldo se niega a
     *      morir («que se vea, no tan transparente» — más visible, más
     *      premium, más FLUIDO).
     *   2. EN EL NEGRO    — onBlack() dispara TODO: lanzar la CASA y
     *      expulsar/matar al enemigo a CIEGAS detrás del velo. La
     *      maquinaria nunca se ve — solo la noche y su última luz.
     *   3. EL AMANECER    — fundido 100 % → 0 (900 ms decelerate):
     *      la casa se revela de forma elegante, la última luz muere
     *      con el velo y el hogar amanece.
     *
     * El compás lo lleva el engranaje: si FuegoPip sigue girando tras
     * el beat mínimo (850 ms), el amanecer espera a que acabe — su
     * finish() llama a releaseIfHolding. La noche NUNCA es eterna
     * (fusible TTL de 12 s).
     */
    fun nightTransition(context: Context, onBlack: (() -> Unit)? = null) {
        val appContext = context.applicationContext
        main.post {
            try {
                val launch = {
                    try {
                        onBlack?.invoke()
                    } catch (e: Exception) {
                        android.util.Log.w(TAG, "onBlack falló: ${e.message}")
                    }
                }
                val beat = Runnable {
                    // El amanecer: solo cuando el engranaje acabó (si
                    // aún gira, su finish() abrirá los ojos).
                    if (holding && !FuegoPip.isBusy()) {
                        releaseIfHolding(appContext)
                    }
                }
                // v6.8.1.1 (REVISIÓN DE ÉLITE · MODE_HALF): el velo del
                // PEAJE jamás llega a negro (canon v4.3.0). Si el que
                // vive es de peaje, se RETIRA y la noche nace de un
                // velo FULL propio — el invariante aguanta cualquier
                // solapamiento de alarmas.
                if (view?.duckToHalf == true) {
                    try {
                        view?.let { windowManager?.removeView(it) }
                    } catch (_: Exception) {
                    }
                    view = null
                    animator?.cancel()
                    animator = null
                    android.util.Log.i(
                        TAG,
                        "Velo de peaje retirado — la noche nace con velo propio"
                    )
                }
                if (view != null) {
                    // Un atardecer vivía: congelarlo en negro YA (la
                    // caída proporcional de siempre, jamás un corte).
                    animator?.cancel()
                    animator = null
                    val veil = view
                    if (veil != null) {
                        val from = veil.viewAlpha
                        veil.progress = 1f
                        veil.blackMix = 1f
                        if (from < 0.98f) {
                            val fall = android.animation.ValueAnimator
                                .ofFloat(from, 1f).apply {
                                    duration = ((1f - from).coerceIn(0.05f, 1f) * FALL_IN_MS)
                                        .toLong().coerceAtLeast(140L)
                                    interpolator = AccelerateInterpolator(0.85f)
                                    addUpdateListener { an ->
                                        veil.viewAlpha = an.animatedValue as Float
                                    }
                                    // v6.8.1.1 (REVISIÓN DE ÉLITE · ALTO):
                                    // onAnimationEnd TAMBIÉN corre tras
                                    // cancel() — sin esta bandera, un
                                    // aborto (end/restore durante la
                                    // caída) lanzaba la casa y mataba al
                                    // enemigo justo cuando el usuario
                                    // pidió CANCELAR. Solo el final
                                    // NATURAL dispara la noche.
                                    var cancelled = false
                                    addListener(object : android.animation.AnimatorListenerAdapter() {
                                        override fun onAnimationCancel(a: android.animation.Animator) {
                                            cancelled = true
                                        }
                                        override fun onAnimationEnd(a: android.animation.Animator) {
                                            if (cancelled || !holding) return
                                            launch()
                                            main.postDelayed(beat, NIGHT_BEAT_MS)
                                        }
                                    })
                                    start()
                                }
                            animator = fall
                        } else {
                            veil.viewAlpha = 1f
                            launch()
                            main.postDelayed(beat, NIGHT_BEAT_MS)
                        }
                    }
                    duckVolume(1f)
                } else {
                    // No había velo: la noche NACE aquí — y CAE fundida
                    // (0 → 100 %), con la última luz prendida desde el
                    // primer instante de oscuridad.
                    audioManager = appContext
                        .getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    savedMusicVolume = audioManager
                        ?.getStreamVolume(AudioManager.STREAM_MUSIC) ?: -1
                    persistOrphanVolume(appContext)
                    val veil = createVeil(appContext, MODE_FULL) ?: return@post
                    veil.progress = 1f
                    veil.blackMix = 1f
                    veil.viewAlpha = 0f
                    val fall = android.animation.ValueAnimator.ofFloat(0f, 1f).apply {
                        duration = FALL_IN_MS
                        interpolator = AccelerateInterpolator(0.85f)
                        addUpdateListener { an ->
                            veil.viewAlpha = an.animatedValue as Float
                        }
                        // v6.8.1.1 (REVISIÓN DE ÉLITE · ALTO): igual que
                        // arriba — cancel() también invoca onAnimationEnd.
                        var cancelled = false
                        addListener(object : android.animation.AnimatorListenerAdapter() {
                            override fun onAnimationCancel(a: android.animation.Animator) {
                                cancelled = true
                            }
                            override fun onAnimationEnd(a: android.animation.Animator) {
                                if (cancelled || !holding) return
                                // 100 % de negro alcanzado: LANSAR LA CASA.
                                launch()
                                main.postDelayed(beat, NIGHT_BEAT_MS)
                            }
                        })
                        start()
                    }
                    animator = fall
                    duckVolume(1f)
                }
                holding = true
                running = true
                // Fusible propio de la noche: jamás eterna.
                ttlRunnable?.let { main.removeCallbacks(it) }
                ttlRunnable = Runnable {
                    android.util.Log.w(TAG, "TTL de la noche: se retira sola")
                    end(appContext)
                }
                main.postDelayed(ttlRunnable!!, HOLD_TTL_MS)
                android.util.Log.i(
                    TAG,
                    "NOCHE DE LA CARTA: 0→100 % negro → casa → 100→0 elegante"
                )
            } catch (e: Exception) {
                android.util.Log.e(TAG, "nightTransition fallió: ${e.message}")
                holding = false
                cleanupQuiet(appContext)
            }
        }
    }

    /**
     * El fundido DE VUELTA: negro → mundo en 900 ms. Lo llama FuegoPip
     * cuando el engranaje acabó (ya estamos en casa). Si no hay hold
     * activo, no hace nada: la casa no abre ojos que no cerró.
     */
    fun releaseIfHolding(context: Context) {
        if (!holding) return
        val appContext = context.applicationContext
        main.post {
            if (!holding) return@post
            holding = false
            val v = view
            if (v == null) {
                end(appContext)
                return@post
            }
            android.util.Log.i(TAG, "RELEASE: fundido de vuelta — la casa abre los ojos")
            // v6.8.1.1 (REVISIÓN DE ÉLITE · ALTO): matar ANTES el
            // animador vivo (la caída de la noche podía seguir viva y
            // pelear por viewAlpha contra el amanecer cada frame — y su
            // onAnimationEnd natural re-lanzaba la casa a mitad del
            // amanecer). Con holding=false su listener ya es inofensivo.
            animator?.cancel()
            val a = android.animation.ValueAnimator.ofFloat(1f, 0f).apply {
                duration = RELEASE_MS
                // v6.8.0.1 (LA TRANSICIÓN): decelerate — se abre rápido,
                // aterriza suave. Lineal se percibía como un tirón de
                // persiana; así se percibe como un parpadeo que amaina.
                interpolator = DecelerateInterpolator(1.35f)
                addUpdateListener { an ->
                    v.viewAlpha = an.animatedValue as Float
                }
                addListener(object : android.animation.AnimatorListenerAdapter() {
                    override fun onAnimationEnd(animation: android.animation.Animator) {
                        end(appContext)
                    }
                })
                start()
            }
            animator = a
        }
    }

    /**
     * La casa llegó al frente (MainActivity.onResume): si el velo está
     * en hold y el engranaje ya acabó, abrir los ojos. Si el engranaje
     * sigue girando, FuegoPip llamará a releaseIfHolding al terminar.
     */
    fun maybeRelease(context: Context) {
        if (!holding) return
        if (FuegoPip.isBusy()) return
        releaseIfHolding(context)
    }

    /**
     * Cierre inteligente (canal «restore» de Dart): si el velo está en
     * hold → fundido de vuelta (la transición del Director); si es un
     * cierre a mitad de atardecer (cancelación de pase, peaje) → el
     * end() instantáneo de siempre.
     */
    fun smartEnd(context: Context) {
        if (holding) releaseIfHolding(context) else end(context)
    }

    // ── v6.9.8 (EL REFLEJO) — el ocaso del encuentro ─────────────────
    /**
     * EL REFLEJO: el ritual del Director (la versión que amó, vuelta
     * a nacer blindada). Cuando una app enemiga toma el foco SIN pase
     * — venga del launcher, de una notificación o de RECIENTES — el
     * sol cae sobre la tentación (~2,6 s, tope 50 %: la app se VE
     * detrás), el cielo se disipa (~0,7 s) y EN ESE INSTANTE se llama
     * a [onReady] para levantar LA CARTA. El usuario decide sobre la
     * tentación con el eco del atardecer en los ojos.
     *
     * LAS GARANTÍAS (por qué esta versión no puede quedarse viva):
     *   • Devuelve false (y NO anima) si ya hay un velo, si no hay
     *     permiso o si el proceso de arranque falla: el caller cae en
     *     la carta seca de siempre — el aviso JAMÁS depende del
     *     decorado.
     *   • El velo nace con `running=true` (REGLA DE ESCENARIO: mientras
     *     viva, guardEnemy no martilla) y muere en ≤ 6 s pase lo que
     *     pase (fusible).
     *   • [onReady] se dispara UNA sola vez (bandera + gen).
     *   • CERO volumen secuestrado: el reflejo es un aviso visual, no
     *     un secuestro de audio. Nada global que restaurar.
     *   • Si la noche de la expulsión, un end() o la vuelta a casa
     *     llegan a mitad del ocaso, el reflejo MUERE sin entregar —
     *     el escenario tiene dueño y el dueño no es él.
     *
     * @param onReady la entrega: levantar LA CARTA. Se llama en el
     *        hilo principal, UNA vez, solo si el ocaso terminó suyo.
     * @return true si el ocaso va a Sonar (y la carta llega vía
     *         onReady); false si no (el caller muestra la carta ya).
     */
    fun beginReflejo(context: Context, onReady: (() -> Unit)? = null): Boolean {
        // El escenario tiene dueño (otro velo vivo): sin decorado.
        if (running) return false
        if (!canDraw(context)) return false
        val appContext = context.applicationContext
        main.post {
            try {
                // Re-verificar DENTRO del post: la carrera la decide
                // el hilo principal, una sola vez.
                if (running || reflejoActivo) return@post
                reflejoActivo = true
                reflejoEntregado = false
                val gen = ++reflejoGen
                val veil = createVeil(appContext, MODE_HALF)
                if (veil == null) {
                    // El velo no nació (permiso revocado a mitad, WM
                    // caído): ni ocaso ni silencio — la carta YA.
                    android.util.Log.e(
                        TAG, "beginReflejo: el velo no nació — entrega directa (v6.9.8)"
                    )
                    cleanupQuiet(appContext)
                    entregar(onReady)
                    return@post
                }
                // Nuestro cielo: sol que cae, sin fundido a negro, sin
                // volumen — el enemigo SIGUE visible detrás (tope 50 %).
                running = true
                veil.progress = 0f
                veil.blackMix = 0f
                veil.viewAlpha = 0f
                val rise = android.animation.ValueAnimator.ofFloat(0f, 1f).apply {
                    duration = REFLEJO_RISE_MS
                    interpolator = LinearInterpolator()
                    addUpdateListener { an ->
                        val p = an.animatedValue as Float
                        veil.progress = p
                        veil.viewAlpha = p * veil.maxAlpha
                    }
                    addListener(object : android.animation.AnimatorListenerAdapter() {
                        var cancelado = false
                        override fun onAnimationCancel(a: android.animation.Animator) {
                            cancelado = true
                        }
                        override fun onAnimationEnd(a: android.animation.Animator) {
                            // Cadáver (end/noche/nuevo reflejo) o aborto:
                            // este ocaso no entrega nada.
                            if (cancelado || gen != reflejoGen) return
                            disiparReflejo(appContext, gen, onReady)
                        }
                    })
                    start()
                }
                animator = rise
                // Fusible: ocurra lo que ocurra, 6 s y el ocaso acaba.
                ttlRunnable?.let { main.removeCallbacks(it) }
                val fuse = Runnable {
                    if (gen != reflejoGen) return@Runnable
                    android.util.Log.w(TAG, "TTL del reflejo — el ocaso se retira solo")
                    terminarReflejo(appContext, gen, onReady)
                }
                ttlRunnable = fuse
                main.postDelayed(fuse, REFLEJO_TTL_MS)
                android.util.Log.i(
                    TAG,
                    "REFLEJO: el sol se pone sobre el encuentro (${REFLEJO_RISE_MS} ms · tope 50 %)"
                )
            } catch (e: Exception) {
                android.util.Log.e(TAG, "beginReflejo falló: ${e.message}")
                reflejoActivo = false
                cleanupQuiet(appContext)
                entregar(onReady)
            }
        }
        return true
    }

    /// ¿Vive el ocaso del encuentro? (introspección / canciones de casa)
    fun isReflejoActivo(): Boolean = reflejoActivo

    /**
     * La vuelta a casa (o pantalla apagada) mata al reflejo SIN
     * entregar: el encuentro se cerró, no hay carta que mostrar sobre
     * el hogar. Idempotente y barato — se llama desde los caminos de
     * casa del Muro y del Vigía sin pensar.
     */
    fun cancelReflejo(context: Context) {
        if (!reflejoActivo) return
        android.util.Log.i(TAG, "REFLEJO cancelado — el usuario volvió a casa")
        // end() retira el velo, restaura (nada, no tocamos volumen) y
        // cleanupQuiet mata el gen: ningún cadáver entregará la carta.
        end(context)
    }

    /// El cielo se disipa (0,7 s) y entrega la carta.
    private fun disiparReflejo(
        appContext: Context,
        gen: Int,
        onReady: (() -> Unit)?
    ) {
        val v = view
        if (v == null || gen != reflejoGen) {
            terminarReflejo(appContext, gen, onReady)
            return
        }
        val from = v.viewAlpha
        val fade = android.animation.ValueAnimator.ofFloat(from, 0f).apply {
            duration = REFLEJO_FADE_MS
            interpolator = DecelerateInterpolator(1.2f)
            addUpdateListener { an ->
                v.viewAlpha = an.animatedValue as Float
            }
            addListener(object : android.animation.AnimatorListenerAdapter() {
                var cancelado = false
                override fun onAnimationCancel(a: android.animation.Animator) {
                    cancelado = true
                }
                override fun onAnimationEnd(a: android.animation.Animator) {
                    if (cancelado || gen != reflejoGen) return
                    terminarReflejo(appContext, gen, onReady)
                }
            })
            start()
        }
        animator = fade
    }

    /// La retirada total del reflejo: velo fuera, candados fuera y
    /// UNA sola entrega. Corre en el hilo principal.
    private fun terminarReflejo(
        appContext: Context,
        gen: Int,
        onReady: (() -> Unit)?
    ) {
        if (gen != reflejoGen) return
        if (reflejoEntregado) {
            // Ya entregó (o ya murió): solo asear el escenario.
            try { view?.let { windowManager?.removeView(it) } } catch (_: Exception) {}
            cleanupQuiet(appContext)
            return
        }
        try { view?.let { windowManager?.removeView(it) } } catch (_: Exception) {}
        cleanupQuiet(appContext)
        android.util.Log.i(TAG, "REFLEJO entregado — la carta nace sobre la tentación")
        entregar(onReady)
    }

    /// La entrega: UNA vez, protegida, jamás dos verdades.
    private fun entregar(onReady: (() -> Unit)?) {
        if (reflejoEntregado) return
        reflejoEntregado = true
        try {
            onReady?.invoke()
        } catch (e: Exception) {
            android.util.Log.w(TAG, "onReady del reflejo falló: ${e.message}")
        }
    }

    private fun cleanupQuiet(context: Context) {
        ttlRunnable?.let { main.removeCallbacks(it) }
        ttlRunnable = null
        animator = null
        view = null
        windowManager = null
        running = false
        holding = false
        lastLightPulsed = false
        // v6.9.8: TODO dueño del escenario mata al reflejo — end(),
        // la noche de la expulsión, un begin() nuevo. El gen invalida
        // de un plumazo a todos los animadores y callbacks cadáver.
        reflejoActivo = false
        reflejoGen++
        // Limpiar la marca de huérfano: el volumen ya está restaurado.
        try {
            context.getSharedPreferences("FuegoPrefs", Context.MODE_PRIVATE)
                .edit().putBoolean("fade_volume_active", false).apply()
        } catch (_: Exception) {
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // VOLUMEN — curva suave (Cialdini: pie en la puerta; primero
    // apenas se nota, al final el mundo enmudece).
    // ─────────────────────────────────────────────────────────────────
    private fun duckVolume(p: Float) {
        val am = audioManager ?: return
        if (savedMusicVolume < 0) return
        try {
            val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            // Tramo 0→0.7: baja suave (mitad de velocidad).
            // Tramo 0.7→1: baja rápido (el crepúsculo acelera).
            val eased = if (p < 0.7f) p * 0.5f else 0.35f + (p - 0.7f) * 2.17f
            val floorRatio = if (view?.duckToHalf == true) 0.5f else 0.0f
            val target = (savedMusicVolume *
                    (1f - eased.coerceIn(0f, 1f - floorRatio)))
                .toInt().coerceIn(0, maxVol)
            am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
        } catch (_: Exception) {
        }
    }

    private fun restoreVolume(context: Context) {
        val am = audioManager ?: context.applicationContext
            .getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (savedMusicVolume >= 0) {
            try {
                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                am.setStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    savedMusicVolume.coerceAtMost(maxVol), 0
                )
            } catch (_: Exception) {
            }
        }
        savedMusicVolume = -1
    }

    /// Persiste el volumen original ANTES del duck. Si el proceso
    /// muere a medias, MainActivity lo recupera al arrancar.
    private fun persistOrphanVolume(context: Context) {
        try {
            if (savedMusicVolume >= 0) {
                context.getSharedPreferences("FuegoPrefs", Context.MODE_PRIVATE)
                    .edit()
                    .putInt("orphan_music_volume", savedMusicVolume)
                    .putBoolean("fade_volume_active", true)
                    .apply()
            }
        } catch (_: Exception) {
        }
    }

    /// Llamar desde MainActivity.onCreate(): ¿quedó un fade huérfano
    /// (proceso muerto a medias)? Devolver el volumen secuestrado.
    fun recoverOrphanVolume(context: Context) {
        try {
            val prefs = context.getSharedPreferences("FuegoPrefs", Context.MODE_PRIVATE)
            if (!prefs.getBoolean("fade_volume_active", false)) return
            val orphan = prefs.getInt("orphan_music_volume", -1)
            if (orphan >= 0 && !running) {
                val am = context.applicationContext
                    .getSystemService(Context.AUDIO_SERVICE) as AudioManager
                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                am.setStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    orphan.coerceAtMost(maxVol), 0
                )
                android.util.Log.i(TAG, "Volumen huérfano recuperado: $orphan")
            }
            prefs.edit().putBoolean("fade_volume_active", false).apply()
        } catch (_: Exception) {
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // HÁPTICA — un latido suave, no una alarma.
    // ─────────────────────────────────────────────────────────────────
    private fun pulse(context: Context) {
        try {
            val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = context.applicationContext
                    .getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as VibratorManager
                vm.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.applicationContext
                    .getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(18, 40))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(18)
            }
        } catch (_: Exception) {
        }
    }

    // ═════════════════════════════════════════════════════════════════
    // LA VISTA — un cielo que anochece, pintado a mano.
    // ═════════════════════════════════════════════════════════════════
    private class SunsetView(context: Context) : View(context) {

        var progress: Float = 0f
            set(value) {
                field = value
                invalidate()
            }

        var maxAlpha: Float = MAX_ALPHA_FULL
        var duckToHalf: Boolean = false

        /// v16.1.3 · LA NOCHE SECA (orden del Director §8): velo NEGRO —
        /// fundido progresivo a negro puro, sin sol ni cielo.
        var nocheSeca: Boolean = false

        /// v6.8.0 (EL FUNDIDO): 0 = cielo pleno; 1 = NEGRO ABSOLUTO.
        /// Los últimos 5 s del pase cruzan el atardecer hacia la noche
        /// cerrada — «de a poco hasta fundirse en negro».
        var blackMix: Float = 0f
            set(value) {
                field = value
                invalidate()
            }

        /// El alpha global del velo (lo anima el ValueAnimator). Delega
        /// en View.alpha — cero estado extra.
        var viewAlpha: Float = 0f
            set(value) {
                field = value
                alpha = value
            }

        // — Cielo (LinearGradient vertical): la escala del crepúsculo —
        private val skyPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val horizonPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val sunPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val vignettePaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val starPaint = Paint(Paint.ANTI_ALIAS_FLAG)

        /// v6.8.0: EL FUNDIDO — el negro que lo traga todo.
        private val blackoutPaint = Paint().apply { color = Color.BLACK }

        /// v6.8.1 (LA ÚLTIMA LUZ): el RESCOLDO — el halo cálido que se
        /// niega a morir sobre la noche cerrada. Cacheado como el sol
        /// (centro en 0,0, se mueve con translate: cero GC por frame).
        private val emberGlowPaint = Paint(Paint.ANTI_ALIAS_FLAG)

        private val earlyTextPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#FFD9A0")
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif-light", Typeface.NORMAL)
            letterSpacing = 0.28f
        }
        private val lastLightPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#FFB53D")
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif", Typeface.BOLD)
            letterSpacing = 0.42f
        }

        // — Estrellas deterministas (LCG con semilla fija: el cielo
        //   NUNCA parpadea — cada estrella vive en su sitio siempre) —
        private var starX = FloatArray(0)
        private var starY = FloatArray(0)
        private var starR = FloatArray(0)
        private var starT = FloatArray(0) // umbral de aparición (0.5..0.95)
        private var starsReady = false

        private var w = 0f
        private var h = 0f
        private var horizonY = 0f

        override fun onSizeChanged(width: Int, height: Int, ow: Int, oh: Int) {
            super.onSizeChanged(width, height, ow, oh)
            w = width.toFloat()
            h = height.toFloat()
            horizonY = h * 0.72f

            // La escala completa del atardecer: noche índigo arriba,
            // violeta de crepúsculo, cirra cálida y brasa en el horizonte.
            skyPaint.shader = LinearGradient(
                0f, 0f, 0f, h,
                intArrayOf(
                    Color.parseColor("#070B1E"),
                    Color.parseColor("#231543"), // violeta de crepúsculo
                    Color.parseColor("#4A2140"), // cirra morada
                    Color.parseColor("#8A3A3B"), // resplandor cálido
                    Color.parseColor("#C4503B")  // brasa del horizonte
                ),
                floatArrayOf(0f, 0.34f, 0.55f, 0.72f, 0.80f),
                Shader.TileMode.CLAMP
            )

            // La línea de brasa del horizonte (fina, viva).
            horizonPaint.shader = LinearGradient(
                0f, horizonY - 6f, 0f, horizonY + 6f,
                intArrayOf(
                    Color.parseColor("#00FF8A3D"),
                    Color.parseColor("#B3FF8A3D"),
                    Color.parseColor("#00FF8A3D")
                ),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP
            )

            vignettePaint.shader = RadialGradient(
                w / 2f, h / 2f, kotlin.math.max(w, h) * 0.75f,
                intArrayOf(
                    Color.TRANSPARENT,
                    Color.TRANSPARENT,
                    Color.parseColor("#CC05070F")
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )

            // El sol (RadialGradient cacheado con centro en 0,0: se
            // MUEVE con canvas.translate — cero allocations por frame,
            // cero presión de GC en gama baja).
            sunPaint.shader = RadialGradient(
                0f, 0f, minOf(w, h) * 0.30f,
                intArrayOf(
                    Color.parseColor("#FFE9C8"),
                    Color.parseColor("#FF8A3D"),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.35f, 1f),
                Shader.TileMode.CLAMP
            )

            // v6.8.1 — EL RESCOLDO: halo ámbar de la última luz (más
            // compacto y cálido que el sol — es un carbón, no una
            // estrella). Nace apagado; su alpha lo decide onDraw con
            // blackMix: prende conforme cae la noche.
            emberGlowPaint.shader = RadialGradient(
                0f, 0f, minOf(w, h) * 0.17f,
                intArrayOf(
                    Color.parseColor("#FFD9A0"),
                    Color.parseColor("#FFB53D"),
                    Color.parseColor("#66FFB53D"),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.30f, 0.62f, 1f),
                Shader.TileMode.CLAMP
            )

            // Estrellas: 44 puntos fijos en el tercio superior.
            val n = 44
            starX = FloatArray(n)
            starY = FloatArray(n)
            starR = FloatArray(n)
            starT = FloatArray(n)
            var s = 987654321L
            fun rnd(): Float {
                s = s * 6364136223846793005L + 1442695040888963407L
                return ((s ushr 33) % 10000) / 10000f
            }
            for (i in 0 until n) {
                starX[i] = rnd() * w
                starY[i] = rnd() * horizonY * 0.82f
                starR[i] = 0.8f + rnd() * 1.6f
                starT[i] = 0.52f + rnd() * 0.40f
            }
            starsReady = true
        }

        override fun onDraw(canvas: Canvas) {
            val p = progress
            if (p <= 0f) return

            // v16.1.3 · LA NOCHE SECA (orden del Director §8): con el
            // velo NEGRO no hay sol ni cielo — la pantalla se oscurece
            // PROGRESIVAMENTE hasta el negro (el ValueAnimator de
            // begin() sigue mandando el proyepto de alpha; aquí sólo
            // pintamos la oscuridad creciente). El atardecer conserva
            // su camino completo, sin tocar.
            if (nocheSeca) {
                canvas.drawColor(android.graphics.Color.argb(
                    (p * 255f).toInt().coerceIn(0, 255), 0, 0, 0))
                return
            }

            // 1) El cielo (el alpha global ya lo anima el ValueAnimator
            //    sobre la vista entera — aquí pintamos la escena plena).
            canvas.drawRect(0f, 0f, w, h, skyPaint)

            // 2) El sol que se hunde: un resplandor cálido que baja
            //    del 42 % de la pantalla hasta bajo el horizonte.
            val sunX = w * 0.5f
            val sunY = lerp(h * 0.42f, h * 0.92f, p)
            sunPaint.alpha = (255 * (1f - p * 0.45f)).toInt().coerceIn(0, 255)
            canvas.save()
            canvas.translate(sunX, sunY)
            canvas.drawCircle(0f, 0f, minOf(w, h) * 0.30f, sunPaint)
            canvas.restore()

            // 3) La línea de brasa del horizonte — se aviva al hundirse
            //    el sol y muere con la noche.
            val emberA = (255 * (1f - p)).toInt().coerceIn(0, 255)
            horizonPaint.alpha = (emberA * 0.8f).toInt()
            canvas.drawRect(0f, horizonY - 6f, w, horizonY + 6f, horizonPaint)

            // 4) Estrellas: aparecen conforme oscurece (cada una con
            //    su umbral — el cielo se enciende poco a poco).
            if (starsReady) {
                for (i in starX.indices) {
                    val a = ((p - starT[i]) / 0.10f).coerceIn(0f, 1f)
                    if (a <= 0f) continue
                    starPaint.color = withAlpha("#FFE9C8", (a * 220).toInt())
                    canvas.drawCircle(starX[i], starY[i], starR[i], starPaint)
                }
            }

            // 5) Viñeta: los bordes se cierran primero — el túnel de
            //    la noche (atención focal por oscurecimiento periférico).
            vignettePaint.alpha = (p * 235).toInt()
            canvas.drawRect(0f, 0f, w, h, vignettePaint)

            // 6) Los avisos del cielo — el guion en tres actos.
            //    Acto I (p<0.5): «el sol se pone» — informativo, cálido.
            //    Acto II (p>=0.66): «ÚLTIMA LUZ» — urgencia serena.
            if (p < 0.55f) {
                val a = if (p < 0.10f) p / 0.10f
                else if (p > 0.42f) (0.55f - p) / 0.13f
                else 1f
                earlyTextPaint.alpha = (a.coerceIn(0f, 1f) * 210).toInt()
                earlyTextPaint.textSize = sp(13f)
                val y = h * 0.16f
                canvas.drawText("E L   S O L   S E   P O N E", w / 2f, y, earlyTextPaint)
            }
            if (p >= LAST_LIGHT_AT && blackMix <= 0.30f) {
                // Pulso sereno (no estroboscópico): 0.72 + 0.28·seno.
                val t = SystemClock.uptimeMillis() / 1000f
                val pulseA = 0.72f + 0.28f * kotlin.math.sin(t * 2.4f)
                lastLightPaint.alpha = (pulseA * 255).toInt()
                lastLightPaint.textSize = sp(15f)
                canvas.drawText("Ú L T I M A   L U Z", w / 2f, h * 0.16f, lastLightPaint)
            }

            // 7) v6.8.0 — EL FUNDIDO: el negro que lo traga todo. Los
            //    últimos 5 s cruzan el cielo hacia la noche cerrada.
            val bm = blackMix
            if (bm > 0f) {
                blackoutPaint.alpha = (255 * bm).toInt().coerceIn(0, 255)
                canvas.drawRect(0f, 0f, w, h, blackoutPaint)
            }

            // 8) v6.8.1 (LA ÚLTIMA LUZ) — sobre la noche cerrada, la
            //    última luz del día: un rescoldo que se NIEGA a morir
            //    mientras viajamos a casa. El Director: «quiero que la
            //    pantalla de la última luz al final SE VEA y no sea tan
            //    transparente». Alpha ALTO (nítida sobre el negro),
            //    pulso sereno — premium y fluido, nunca estroboscópico.
            if (bm > 0.30f) {
                val ember = ((bm - 0.30f) / 0.70f).coerceIn(0f, 1f)
                val t = SystemClock.uptimeMillis() / 1000f
                val breathe = 0.90f + 0.10f * kotlin.math.sin(t * 2.1f)
                // El rescoldo vive donde se puso el sol: sobre el
                // horizonte, latiendo despacio (respira, no parpadea).
                emberGlowPaint.alpha = (255 * ember * breathe).toInt()
                canvas.save()
                canvas.translate(w * 0.5f, horizonY - h * 0.045f)
                canvas.drawCircle(0f, 0f, minOf(w, h) * 0.17f, emberGlowPaint)
                canvas.restore()
                // El rótulo — FUERTE sobre el negro (visible de verdad).
                lastLightPaint.alpha = (255 * ember * breathe).toInt()
                lastLightPaint.textSize = sp(15f)
                canvas.drawText(
                    "Ú L T I M A   L U Z", w / 2f, h * 0.16f, lastLightPaint
                )
            }
        }

        private fun sp(v: Float): Float =
            TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_SP, v,
                context.resources.displayMetrics
            )

        private fun lerp(a: Float, b: Float, t: Float): Float = a + (b - a) * t

        private fun withAlpha(hex: String, alpha: Int): Int {
            val c = Color.parseColor(hex)
            return (alpha.coerceIn(0, 255) shl 24) or (c and 0x00FFFFFF)
        }
    }
}
