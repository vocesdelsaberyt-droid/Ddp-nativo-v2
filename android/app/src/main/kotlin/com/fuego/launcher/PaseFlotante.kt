// android/app/src/main/kotlin/com/fuego/launcher/PaseFlotante.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.13 «LA CONCESIÓN TRANQUILA» — pedido expreso del Director
//   («cuando te sale la ventana flotante y eliges un tiempo, que
//   simplemente se quite la ventana en vez de relanzar la app que
//   estabas abriendo, porque te lleva al inicio de la app y pierdes
//   tu progreso. ¿Es posible?»): SÍ. El PASE tocado ya NO abre
//   MainActivity ni relanza la app — concede AL INSTANTE en el
//   nativo (pase vivo + alarmas de expiración y de atardecer T-30
//   armadas aquí mismo) y encola la contabilidad en disco para que
//   Dart la booka al despertar. La tarea de la app NO se toca: el
//   usuario sigue EXACTAMENTE donde estaba. El viejo camino por
//   intent (PASS_WALL_REQUEST → Flutter concede → relanza) era de la
//   era LockoutActivity, cuando la carta vivía FUERA de la app.
//
// FUEGO v6.9.12 «EL FADE DE LA CARTA» — pedido expreso del Director
//   («Quiero que salga la ventana directamente con un Fade, así no
//   sale brusco pero que sea rápido, y que aparezca lo más temprano
//   que se pueda» + «solo haya UNA vibración sutil»): la carta nace
//   con un fundido de 140 ms (Decelerate: nace rápido, aterriza
//   suave) y UNA sola vibración corta y sutil (24 ms a amplitud
//   baja — el doble golpe de 400/400 queda SOLO para las expulsiones
//   SIN carta). Ambas viven AQUÍ, en show(): una vibración por
//   carta, venga del canal que venga (Muro, Vigía o pulso).
//
// FUEGO v6.9.11 «LA SALIDA DIRECTA» — el único cambio, pedido expreso
//   del Director («si le doy a volver a la home no salga la animación
//   esa, sino que me saque directo a la home»): VOLVER AL FUEGO (y la
//   cuenta del silencio al agotarse) ya NO pasa por la noche de la
//   última luz — la casa se lanza AL INSTANTE y el enemigo muere
//   detrás, sin fundido. El resto de la carta: INTACTO (la noche
//   elegante sigue viva para la expulsión del vencimiento del pase).
//
// FUEGO v6.9.1 «EL REESCANEO» — LA CARTA DE PASES FLOTANTE.
//
// EL PEDIDO DEL DIRECTOR (dos rondas, ahora cerrado):
//   «cuando entre a una app restringida desde notificación o recientes,
//    que se superponga una pantalla MÁS CHICA que la pantalla total del
//    móvil donde salgan los pases, SIN SALIR de la app».
//
// La vieja LockoutActivity (EL MURO a pantalla completa) está DEMOLIDA:
//   • Ocupaba TODO el móvil y se colaba en Recents («estoy harto,
//     quítala» — pedido cumplido: v6.8.0 la borra del Manifest y del
//     código).
//   • Expulsaba a la ANTES de ofrecer la puerta: goHome() + activity
//     nativa → bucle launcher↔enemigo en MIUI + PiP fantasma (YouTube
//     veía el intent HOME y se encogía a vídeo flotante).
//
// LA CARTA (esta ventana TYPE_APPLICATION_OVERLAY):
//   • Chica: 86 % del ancho, centrada, con esquinas. La app enemiga
//     SIGUE VISIBLE detrás — el usuario no ha «salido» de ella.
//   • 10 SEGUNDOS de cuenta: es la CUENTA DEL SILENCIO — solo decide
//     qué pasa si NO se toca nada (a casa, sin premio).
//   • v6.9.1 (PEDIDO EXPRESO DEL DIRECTOR — «el reescaneo»): TOCA Y SE
//     EJECUTA. Elegir pase o «volver al fuego» se hace AL INSTANTE, sin
//     esperar el fin de la cuenta. La vieja ley «marca, no ejecuta»
//     (decisión → espera → consecuencia) quedó retirada: el Director la
//     vivió como un bug («al darle a volver al fuego no va directamente
//     sin esperar a los 10 segundos») — y el instante ES la fricción
//     honesta: decidir cuesta, ejecutar no.
//   • Nada tocado al acabarse la cuenta → a casa (a FUEGO), sin premio.
//   • «VOLVER AL FUEGO» tocado → NOCHE de la ÚLTIMA LUZ: a casa + FUEGO
//     ganado (+4 de la batalla de fricción — misma economía de siempre).
//
// v6.8.1 (LA ÚLTIMA LUZ + EL FIN DEL BUCLE): la salida a casa ya no
//   es un salto seco — es la NOCHE de tres actos (negro 100 % →
//   lanzar la casa EN el negro → revelado 100 %→0 elegante, con la
//   última luz brillando sobre la noche). Y la carta ya NO sobrevive
//   fuera de su escenario: MuroService la retira al volver a casa y
//   calla mientras el engranaje o el velo tienen el escenario — el
//   bucle «sale y sale y sale» quedó muerto de raíz (tres leyes
//   nuevas en MuroService.kt §v6.8.1).
//
// EL BUG DE LA AUTO-DESVANECIDA («cuando me sale la pantalla flotante,
// automáticamente se quita — hay otro proceso de segundo plano que lo
// hace»): era el FUSIBLE de 2,6 s del viejo Escudo negro (ShieldOverlay
// se retiraba solo en cuanto nadie lo refrescaba). La CARTA no tiene
// ese fusible: su única muerte es la cuenta de 10 s (o apagar pantalla).
// MuroService ya no relanza ni martilla mientras isUp() — la cuenta
// MANDA sobre el encuentro.
//
// WHATSAPP, EXCEPCIÓN NATURAL (pedido del Director): marcar como leído
// o responder DESDE LA NOTIFICACIÓN jamás abre la Activity de WhatsApp
// (RemoteInput puro) → UsageEvents no emite RESUMED(watsapp) → el Muro
// no la ve → la carta NO SALE. Cero código de excepción: la física del
// sistema la regala.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.webkit.JavascriptInterface
import android.webkit.WebSettings
import android.webkit.WebView
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView


/// v14.56 · ¿La carta nativa lleva frase? La elección del usuario
/// (AJUSTES · VISUAL · «El pase flotante») vive en las prefs del
/// launcher: 'sin' = la carta de las versiones anteriores.
fun fraseViva(ctx: android.content.Context): Boolean {
    return try {
        val p = ctx.getSharedPreferences("FlutterSharedPreferences", android.content.Context.MODE_PRIVATE)
            .getString("flutter.fuego.flotante.frase", "con")
        p != "sin"
    } catch (_: Exception) { true }
}

object PaseFlotante {

    // ─────────────────────────────────────────────────────────────────
    // v14.65 · §1 · LA REGLA ABSOLUTA (auditoría de prepublicación):
    // UNA sola implementación del pase flotante — la carta .85 de
    // /flotante, servida de los ASSETS del APK (dominio virtual
    // appassets.androidplatform.net) con las mismas inyecciones que
    // la casa viva. Funciona en TODOS los escenarios: apertura
    // normal, RECIENTES, vuelta de suspensión, notificación, enlace
    // externo, cambio de app, PiP (firma PAUSED del Muro) y ventanas
    // flotantes (USER_TOUCH + asedio). La carta nativa antigua (v9)
    // fue ELIMINADA del flujo y del archivo: jamás el pase viejo,
    // jamás dos overlays (orden del Director).
    // ─────────────────────────────────────────────────────────────────

    private const val TAG = "Fuego/Carta"

    /// v6.9.24 (LA CUENTA DE 15): 15 SEGUNDOS de cuenta — el Director
    /// la pidió más larga («la cuenta atrás de 10 segundos sean 15»):
    /// más aire para pensarlo, más tiempo para que el impulso se
    /// apague solo. Sigue siendo LA CUENTA DEL SILENCIO: decide qué
    /// pasa si NO se toca nada (a casa, sin premio). La elección
    /// tocada se MARCA y se ejecuta AL LLEGAR A 0 (v6.8.0 de vuelta —
    /// el Director lo pidió: «cuando le des a una decisión se marque
    /// y solo se ejecute al llegar a 0»); VOLVER AL FUEGO es la
    /// excepción honrosa: sale DIRECTO, sin esperar (v6.9.11).
    const val CUENTA_MS = 15_000L

    /// Fusible de seguridad ABSOLUTO (cuenta + holgura): si por lo que
    /// sea el ticker muere, la carta jamás queda pegada.
    private const val TTL_MS = CUENTA_MS + 4_000L

    /// Modos de la carta.
    const val MODE_PASSES = 0   // la puerta: pases + volver + cuenta 10 s
    const val MODE_MESSAGE = 1  // aviso corto (bloqueo total): 2,6 s
    const val MODE_NO_CUBRE = 2 // v14.63 · pase vivo que NO cubre esta app
    const val MODE_SIN_PASES = 3 // v14.64 · bolsillo vacío: guía al cajón

    private const val MESSAGE_MS = 2_600L

    /// v6.9.12 (EL FADE DE LA CARTA): fundido de nacimiento — rápido
    /// (140 ms) pero suave con Decelerate: no brusco, no lento.
    private const val CARD_FADE_MS = 140L

    /// v6.9.12: la vibración sutil — UNA sola, 24 ms a amplitud baja
    /// (48/255). Anuncia la carta sin asustar: discreta, corta.
    private const val VIB_SUTIL_MS = 24L
    private const val VIB_SUTIL_AMP = 48

    /// La elección marcada. null = sin marcar.
    private const val MARK_NONE = 0
    private const val MARK_PASS = 1
    private const val MARK_HOME = 2

    @Volatile private var view: View? = null
    @Volatile private var windowManager: WindowManager? = null
    @Volatile private var markType = MARK_NONE
    @Volatile private var markMinutes = 0
    @Volatile private var targetPkg = ""
    @Volatile private var mode = MODE_PASSES
    @Volatile private var upSince = 0L
    @Volatile private var resolved = false

    // ── v15.6 «EL CENTINELA» · LA CARTA PERSISTENTE ─────────────────
    // Evidencia del bugreport (Redmi Note 14 Pro · MIUI SmartPower):
    // el proceso congelado 7×/día no ejecuta NADA — ni tick ni carta;
    // y MIUI bloquea AÑADIR ventanas desde 2º plano. La cura doble:
    //  · LA ANCLA: la ventana de la carta se PRE-AÑADE en primer plano
    //    (MainActivity.onResume) y desde entonces solo se ENCIENDE y se
    //    APAGA — mutar una ventana viva es legal siempre (el patrón
    //    con el que los chat heads sobreviven en MIUI).
    //  · EL CENTINELA: ventana de 1 px técnicamente visible que (1)
    //    mantiene el proceso PERCEPTIBLE (jamás congelado) y (2) recibe
    //    ACTION_OUTSIDE por cada gesto del usuario en cualquier app →
    //    tick instantáneo del Muro (recientes/notificaciones cubiertos).
    @Volatile private var anclaViva = false
    @Volatile private var anclaView: View? = null
    @Volatile private var anclaWm: WindowManager? = null
    @Volatile private var anclaIntentada = false
    @Volatile private var centinelaView: View? = null
    @Volatile private var onOutsideTouch: (() -> Unit)? = null

    private val main = Handler(Looper.getMainLooper())
    private var ttlRunnable: Runnable? = null
    /// v15.13.0 · LA CUENTA DEL PEAJE — el ticker del modo SIN PASES:
    /// 10 latidos visibles que al llegar a 0 abren el peaje del
    /// cuarto intento (la orden del Director). Muere con la carta.
    private var sinPasesTick = 0
    private var sinPasesRunnable: Runnable? = null
    /// v14.65 · La carta nativa antigua (v9) fue ELIMINADA — con ella
    /// murieron su ticker, sus marcas, su repintado y su resolución
    /// (§1: una sola implementación, la .85 de /flotante). El TTL y
    /// la cuenta de 15 s viven en la PROPIA página (su reloj), con el
    /// fusible nativo de siempre (scheduleTtl) velando por encima.

    // ── v10.0.0 «EL NAVEGANTE» · LA CARTA .85 ─────────────────────
    // La carta es ahora una PÁGINA del web .85 (la ventana flotante
    // del canon, servida por LA CASA VIVA en /flotante). El contrato
    // nativo (window.FuegoFlotante) nació en la propia .85:
    //   · cardData()      → JSON {label, pkg, passesLeft, passesTotal, live, seq}
    //   · resolve("pass:N"|"home"|"silence")
    //   · reportHeight(h) → la carta se mide a sí misma para la ventana
    // La WebView se CACHEA entre cartas (precalentada): la segunda
    // tentación nace en milisegundos, no en una carga de página.
    private var webCard: WebView? = null
    private var webSeq = 0
    private var webEnVuelo = false   // ¿la carta .85 está en pantalla?

    fun isUp(): Boolean =
        view != null && view!!.visibility == View.VISIBLE

    /// v14.65 · §1 · EL DOMINIO VIRTUAL — la carta se sirve de los
    /// ASSETS del APK bajo este host (el canon de WebViewAssetLoader,
    /// sin la dependencia: puro shouldInterceptRequest). Sin casa
    /// viva, sin puerto efímero, sin esperas: la carta NUEVA es la
    /// única que existe — en proceso completo o solo-servicios.
    private const val assetDominio = "https://appassets.androidplatform.net"

    /// v6.9.9 (EL PULSO · LECTURA PURA): el objetivo del encuentro
    /// vivo. Solo consulta — la carta (ORO) no cambia NI UN LATIDO de
    /// su comportamiento; el Muro lo lee para el foco-disolución de
    /// 6.9.7 (la carta muere cuando el foco cae en otra app).
    fun targetPackage(): String = targetPkg

    /// v15.19 · S8 · ¿la carta está en pantalla? (el Navegante la
    /// espera: mientras viva, su puerta es LA puerta).
    fun estaViva(): Boolean = webEnVuelo && !resolved

    fun canShow(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                android.provider.Settings.canDrawOverlays(context)

    // ─────────────────────────────────────────────────────────────────
    // LEVANTAR LA CARTA
    // ─────────────────────────────────────────────────────────────────
    /**
     * Muestra la carta sobre la app enemiga (el usuario NO sale de
     * ella). Idempotente: si ya vive una carta, esta llamada se ignora
     * — la cuenta en curso MANDA (nunca dos verdades compitiendo).
     */
    fun show(context: Context, pkg: String, cardMode: Int = MODE_PASSES) {
        // v6.9.24 (EL REGRESO DEL NAVEGANTE · portado de v6.9.23 EL RUMBO):
        // «show silenciada — el Navegante vive». Mientras el navegador de
        // la casa está en pantalla, la puerta de dominios vive DENTRO de
        // él («ESTO PIDE PASE» con fuego://pay) — dos fricciones a la
        // vez sobre el mismo usuario no enseñan nada: solo molestan.
        // v6.9.25: «P» es el campo que enciende el Navegante REAL
        // trasplantado de la .23 (ver MuroService.P — el nombre es el
        // contrato del trasplante binario).
        // v14.58 · P3 · EL SILENCIO, BIEN ESCOPADO — la carta calla
        // SÓLO si el usuario está DENTRO del Navegante (P && PFg:
        // su puerta de pases vive en pantalla). Antes bastaba que la
        // TAREA viviera de fondo: abrir una enemiga por RECIENTES
        // quedaba DESPROTEGIDO mientras el Navegante existiera.
        if (MuroService.P && MuroService.PFg) {
            android.util.Log.i(TAG, "show silenciada — el Navegante en pantalla")
            return
        }
        if (!canShow(context)) {
            android.util.Log.w(TAG, "show sin permiso de overlay — sin carta")
            return
        }
        val appContext = context.applicationContext
        // v14.64 · LA GUÍA DEL CAJÓN (la orden del Director): «si
        // entras a una app con los tres pases completados pero sin
        // hacer el peaje del cuarto intento, dile que lo abra desde
        // el cajón para que le salga el peaje con su respiración».
        // Con el bolsillo vacío (y sin pase ni peaje vivos), la carta
        // de dosis sería una puerta sin candado: la guía manda. El
        // UM cobra por su rito: la casa de verdad (el cajón) nace del
        // gesto consciente de ir a buscarla.
        val cardModeEfectivo = if (cardMode == MODE_PASSES) {
            val bolsillo = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 } // v16 · r22 (§7): sin lectura no se inventan pases — 0, jamás sobreventa
            val paseVivo = try { FireState.peekPassActive() } catch (_: Exception) { false }
            val peajeVivo = try { FireState.isPeajeMode() } catch (_: Exception) { false }
            if (bolsillo <= 0 && !paseVivo && !peajeVivo) MODE_SIN_PASES else cardMode
        } else cardMode
        main.post {
            try {
                if (view != null) {
                    // Ya vive: su cuenta manda. (El «refresh» del viejo
                    // escudo era el que hacía parpadear el blindaje.)
                    return@post
                }
                resolved = false
                markType = MARK_NONE
                markMinutes = 0
                targetPkg = pkg
                mode = cardMode

                // v15.6 · LA CARTA PERSISTENTE: con la ancla viva no se
                // AÑADE nada (MIUI bloquea addView en 2º plano) — la
                // carta ENCENDE la ancla pre-añadida en primer plano.
                val wm: WindowManager =
                    if (anclaViva && anclaView != null) {
                        anclaWm ?: (appContext.getSystemService(
                            Context.WINDOW_SERVICE) as WindowManager)
                    } else {
                        appContext.getSystemService(
                            Context.WINDOW_SERVICE) as WindowManager
                    }
                windowManager = wm

                val dm = appContext.resources.displayMetrics
                val cardWidth = (dm.widthPixels * 0.86f).toInt()

                val lp = WindowManager.LayoutParams(
                    cardWidth,
                    WindowManager.LayoutParams.WRAP_CONTENT,
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                    else
                        @Suppress("DEPRECATION")
                        WindowManager.LayoutParams.TYPE_PHONE,
                    // NOT_FOCUSABLE: no roba teclado; IMPLICA NOT_TOUCH_MODAL:
                    // los toques FUERA de la carta pasan a la app de abajo
                    // (el usuario sigue «dentro» de su app, como se pidió).
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                            or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                            or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.CENTER
                    setTitle("FUEGO · El Peaje")
                }

                // v10.0.0 «EL NAVEGANTE» · LA CARTA .85: si la CASA VIVA
                // está servida (el proceso Flutter vive), la carta ES la
                // página /flotante del web .85 — el canon literal. Sin
                // casa (proceso solo-servicios), la carta nativa .85 de
                // la v9 sigue siendo el cuerpo honesto.
                var esWeb = false
                val root = if (cardModeEfectivo == MODE_MESSAGE) {
                    buildMessageCard(appContext)
                } else if (cardModeEfectivo == MODE_NO_CUBRE) {
                    buildNoCubreCard(appContext)
                } else if (cardModeEfectivo == MODE_SIN_PASES) {
                    // v14.64 · LA GUÍA DEL CAJÓN (la orden del Director):
                    // con el bolsillo vacío, la carta no ofrece dosis —
                    // enseña el camino del peaje del cuarto intento.
                    buildSinPasesCard(appContext)
                } else {
                    // v14.65 · §1 · LA REGLA ABSOLUTA — una sola
                    // implementación del pase flotante: LA NUEVA. Se
                    // sirve de los ASSETS del APK (casa viva o proceso
                    // solo-servicios: da igual). La carta nativa
                    // antigua quedó ELIMINADA del flujo de ejecución —
                    // jamás dos sistemas de overlay, jamás el pase
                    // viejo (orden del Director).
                    esWeb = true
                    buildWebCard(context)
                }

                if (esWeb) {
                    // La ventana de la carta .85: alta como la página diga
                    // (reportHeight la mide); el fondo del enemigo se
                    // ATENUA detrás (la .85 usa blur — las ventanas de
                    // Android no pueden, el dim es la traducción honesta).
                    lp.height = dp(appContext, 430f).toInt()
                    lp.dimAmount = 0.45f
                    lp.flags = lp.flags or WindowManager.LayoutParams.FLAG_DIM_BEHIND
                }

                // v15.6: ENCENDER. Con ancla viva: la carta entra como
                // contenido de la ancla y la ventana revive con la
                // geometría de ESTA carta (anchura, alto, dim) —
                // updateViewLayout sobre una ventana viva es legal
                // SIEMPRE, incluso desde segundo plano (MIUI solo
                // filtra el AÑADIR). Sin ancla: addView de rescate,
                // el mejor esfuerzo de toda la vida.
                var encendidaSobreAncla = false
                if (anclaViva && anclaView != null) {
                    try {
                        (anclaView as? android.widget.FrameLayout)?.let { shell ->
                            shell.removeAllViews()
                            shell.addView(
                                root,
                                android.widget.FrameLayout.LayoutParams(
                                    android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                                    android.view.ViewGroup.LayoutParams.MATCH_PARENT
                                )
                            )
                        }
                        wm.updateViewLayout(anclaView, lp)
                        anclaView!!.visibility = View.VISIBLE
                        view = anclaView
                        upSince = System.currentTimeMillis()
                        encendidaSobreAncla = true
                        android.util.Log.i(
                            TAG, "CARTA PERSISTENTE encendida sobre la ancla ($pkg)"
                        )
                    } catch (e: Exception) {
                        android.util.Log.w(
                            TAG,
                            "encender sobre ancla falló (${e.message}) — addView de rescate"
                        )
                    }
                }
                if (!encendidaSobreAncla) {
                    wm.addView(root, lp)
                    view = root
                    upSince = System.currentTimeMillis()
                }

                // v6.9.12 (EL FADE DE LA CARTA — pedido expreso del
                // Director): «que salga la ventana directamente con un
                // Fade, así no sale brusco pero que sea rápido». El
                // addView ya la pintó; el fade la hace NACER suave en
                // 140 ms. Y «solo haya una vibración sutil»: UNA sola
                // por carta, aquí — Muro y Vigía ya NO vibran fuerte
                // antes de enseñarla.
                try {
                    root.alpha = 0f
                    root.animate()
                        .alpha(1f)
                        .setDuration(CARD_FADE_MS)
                        .setInterpolator(DecelerateInterpolator())
                        .start()
                } catch (_: Exception) {}
                vibrarSutil(appContext)

                android.util.Log.i(
                    TAG,
                    if (cardModeEfectivo == MODE_MESSAGE) "Carta-aviso ARRIBA ($pkg)"
                    else if (cardModeEfectivo == MODE_NO_CUBRE) "Carta NO-CUBRE ARRIBA ($pkg)"
                    else if (cardModeEfectivo == MODE_SIN_PASES) "Carta GUÍA-CAJÓN ARRIBA ($pkg · 0 pases)"
                    else if (esWeb) "CARTA .85 ARRIBA ($pkg · /flotante · 15 s)"
                    else "Carta de pases ARRIBA ($pkg · 15 s)"
                )

                if (cardModeEfectivo == MODE_MESSAGE || cardModeEfectivo == MODE_NO_CUBRE) {
                    main.postDelayed({ drop() }, MESSAGE_MS)
                }
                // v15.13.0 · SIN_PASES ya NO se retira sola a los 4 s:
                // su CUENTA DE 10 S (buildSinPasesCard) lleva DIRECTO
                // al peaje del cuarto intento al llegar a 0 — la carta
                // jamás desaparece dejando la puerta del enemigo libre.
                // v14.65 · la carta .85 trae SU PROPIA cuenta de 15 s
                // (la página manda — una sola implementación); el TTL
                // nativo sigue de fusible en todos los mundos.
                scheduleTtl()
            } catch (e: Exception) {
                android.util.Log.w(TAG, "show falló: ${e.message}")
                view = null
                // v17.7.2 (auditoría nativa #5): un show a medias dejaba
                // webEnVuelo=true sin carta — estaViva() mentía y el gate
                // del Navegante esperaba a una carta muerta. Sin carta,
                // no hay vuelo.
                webEnVuelo = false
                ttlRunnable?.let { main.removeCallbacks(it) }
                ttlRunnable = null
            }
        }
    }

    /// v6.9.12 (LA VIBRACIÓN SUTIL — «solo haya una vibración sutil»):
    /// UNA sola, 24 ms a amplitud baja. Corre en el hilo principal
    /// (la llama show); VibratorManager en S+, Vibrator clásico antes.
    /// VIBRATE ya está en el manifest (HapticService).
    private fun vibrarSutil(ctx: Context) {
        try {
            val vib: android.os.Vibrator =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as? android.os.VibratorManager)?.defaultVibrator
                        ?: return
                } else {
                    @Suppress("DEPRECATION")
                    ctx.getSystemService(Context.VIBRATOR_SERVICE)
                            as? android.os.Vibrator ?: return
                }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vib.vibrate(
                    android.os.VibrationEffect.createOneShot(
                        VIB_SUTIL_MS, VIB_SUTIL_AMP
                    )
                )
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(VIB_SUTIL_MS)
            }
        } catch (_: Exception) {}
    }

    // ─────────────────────────────────────────────────────────────────
    // LA CARTA-AVISO (bloqueo total: ni pases ni cuenta)
    // ─────────────────────────────────────────────────────────────────
    /// v14.63 · LA CARTA DEL PASE QUE NO CUBRE — la orden nueva del
    /// Director: un pase vivo NO autoriza esta app; el usuario sale
    /// (expulsión) y el aviso explica POR QUÉ (la honestidad de la
    /// casa: nunca un error incomprensible).
    private fun buildNoCubreCard(ctx: Context): LinearLayout {
        val card = cardShell(ctx)
        card.addView(FuegoBrand.kicker(ctx, "EL PASE EN CURSO").apply {
            setPadding(0, 0, 0, dp(ctx, 10f).toInt())
        })
        card.addView(FuegoBrand.fireTitle(ctx, "TU PASE NO CUBRE ESTA APP", 18f).apply {
            setPadding(0, 0, 0, dp(ctx, 8f).toInt())
        })
        card.addView(FuegoBrand.body(ctx,
            "El pase activo sólo abre las opciones que pagaste. " +
                "Esta app queda fuera: vuelves al fuego.", 11f).apply {
            setPadding(0, dp(ctx, 10f).toInt(), 0, 0)
        })
        return card
    }

    /// v14.64 · LA GUÍA DEL CAJÓN — el bolsillo está vacío y el
    /// cuarto intento (el peaje con su respiración) solo nace del
    /// gesto consciente: buscar la app en el cajón de la casa. La
    /// carta señala el camino y puede LLEVARTE ahí.
    private fun buildSinPasesCard(ctx: Context): LinearLayout {
        val card = cardShell(ctx)
        card.addView(FuegoBrand.kicker(ctx, "LOS PASES DE HOY SE ACABARON").apply {
            setPadding(0, 0, 0, dp(ctx, 10f).toInt())
        })
        // v15.13.0 · LA CUENTA QUE LLEVA AL PEAJE (orden del Director):
        // «si agotaste los pases, el pase flotante te lleva DIRECTO al
        // peaje del cuarto intento si pasa una cuenta de 10 segundos».
        // La cuenta vive VISIBLE en la carta y al llegar a 0 la casa
        // abre el peaje YA — sin cartel que desaparece dejando la
        // puerta del enemigo abierta. El toque también lleva.
        val cuenta = FuegoBrand.fireTitle(ctx, "10", 40f).apply {
            setPadding(0, 0, 0, dp(ctx, 2f).toInt())
        }
        card.addView(cuenta)
        card.addView(FuegoBrand.body(ctx,
            "La casa te lleva al peaje del cuarto intento — su " +
                "respiración de 45 segundos. Un toque, ya.", 11f).apply {
            setPadding(0, dp(ctx, 6f).toInt(), 0, dp(ctx, 6f).toInt())
        })
        val frase = if (fraseViva(ctx)) FireState.getMotivationalPhrase() else ""
        if (frase.isNotEmpty()) {
            card.addView(FuegoBrand.userPhrase(ctx, frase))
        }
        val botones = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(ctx, 14f).toInt(), 0, 0)
        }
        val alCajon = FuegoBrand.button(ctx, "AL PEAJE, YA", "fire", 12f)
        alCajon.setOnClickListener {
            markType = MARK_HOME
            resolverSalidaConCajon()
        }
        val volver = FuegoBrand.button(ctx, "VOLVER AL FUEGO", "ghost", 12f)
        volver.setOnClickListener {
            markType = MARK_HOME
            resolverSalida()
        }
        botones.addView(alCajon, LinearLayout.LayoutParams(
            0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f
        ))
        botones.addView(android.widget.Space(ctx), LinearLayout.LayoutParams(
            dp(ctx, 8f).toInt(), 1
        ))
        botones.addView(volver, LinearLayout.LayoutParams(
            0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f
        ))
        card.addView(botones)
        // LA CUENTA VIVA: 10 latidos de 1 s; el último ABRE el peaje
        // (la carta muere con dignidad: nadie la cierra en la cara).
        sinPasesTick = 10
        sinPasesRunnable = object : Runnable {
            override fun run() {
                sinPasesTick -= 1
                if (sinPasesTick <= 0) {
                    if (view != null && mode == MODE_SIN_PASES) {
                        markType = MARK_HOME
                        resolverSalidaConCajon()
                    }
                    return
                }
                try {
                    cuenta.text = sinPasesTick.toString()
                    main.postDelayed(this, 1_000L)
                } catch (_: Exception) {}
            }
        }
        main.postDelayed(sinPasesRunnable!!, 1_000L)
        return card
    }

    /// La salida de la guía que LLEVA al cajón: misma maquinaria que
    /// resolverSalida, pero el Intent despierta la casa pidiendo el
    /// cajón abierto (v14.64 · MainActivity lo drena al respirar).
    /// v15.9 · ORDEN DEL DIRECTOR — «el cuarto intento lleva DIRECTO a
    /// la pantalla de respiración del peaje (la misma del cajón)»:
    /// el extra PEAJE_DIRECTO viaja con el paquete enemigo y la casa
    /// abre PeajeScreen ya elegida. Sin esperas de 6 s, sin paseos.
    private fun resolverSalidaConCajon() {
        val ctx = view?.context?.applicationContext ?: return
        val pkg = targetPkg
        try { FireState.enqueueVolverFuego(pkg) } catch (_: Exception) {}
        drop()
        main.postDelayed({
            try {
                val intent = Intent(ctx, MainActivity::class.java).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                                Intent.FLAG_ACTIVITY_NO_USER_ACTION
                    )
                    putExtra("VOLVER_NACE", true)
                    putExtra("ABRIR_CAJON", true)
                    // v15.9 · EL PEAJE DIRECTO DEL CUARTO INTENTO.
                    if (pkg.isNotEmpty()) putExtra("PEAJE_DIRECTO", pkg)
                }
                ctx.startActivity(intent)
            } catch (e: Exception) {
                android.util.Log.w(TAG, "salida al cajón falló: ${e.message}")
            }
            if (pkg.isNotEmpty()) {
                FuegoPip.expel(ctx, listOf(pkg), kill = true)
                // v17.7.2 · EL SELLO TRAS EL KILL (ídem resolverSalida):
                // el «uso fantasma» del refresh-on-kill no puede volver a
                // levantar la carta sobre el launcher.
                try { MuroService.instancia?.sellarEnemigo(pkg) } catch (_: Exception) {}
            }
        }, 120)
    }

    private fun buildMessageCard(ctx: Context): LinearLayout {
        val card = cardShell(ctx)
        card.addView(FuegoBrand.kicker(ctx, "EL GUARDIÁN").apply {
            setPadding(0, 0, 0, dp(ctx, 10f).toInt())
        })
        card.addView(FuegoBrand.fireTitle(ctx, "ESTA APP NO ENTRA EN TU VIDA", 18f).apply {
            setPadding(0, 0, 0, dp(ctx, 8f).toInt())
        })
        val phrase = if (fraseViva(ctx)) FireState.getMotivationalPhrase() else ""
        if (phrase.isNotEmpty()) {
            card.addView(FuegoBrand.userPhrase(ctx, phrase))
        }
        card.addView(FuegoBrand.body(ctx, "Vuelves al fuego.", 11f).apply {
            setPadding(0, dp(ctx, 10f).toInt(), 0, 0)
        })
        return card
    }

    /// El shell visual de la carta: superficie de la casa + borde ámbar
    /// tenue. Chica, plana, cero ruido — «mira qué bonito» no vende aquí.
    /// v15.0.0 · LA PIEL .85 — los avisos (guía del cajón, no-cubre,
    /// bloqueo) visten el MISMO degradado y las MISMAS esquinas que
    /// la carta .85: una sola identidad, jamás una pantalla «antigua»
    /// conviviendo con la nueva (la orden del Director).
    private fun cardShell(ctx: Context): LinearLayout {
        return LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(
                dp(ctx, 24f).toInt(), dp(ctx, 22f).toInt(),
                dp(ctx, 24f).toInt(), dp(ctx, 20f).toInt()
            )
            background = GradientDrawable().apply {
                orientation = GradientDrawable.Orientation.TOP_BOTTOM
                colors = intArrayOf(
                    Color.parseColor("#F2161617"),
                    Color.parseColor("#F20F0F10")
                )
                cornerRadius = dp(ctx, 20f)
                setStroke(dp(ctx, 1f).toInt(), Color.parseColor("#33FFB53D"))
            }
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // v10.0.0 · LA CARTA .85 — la página /flotante en una WebView.
    // ─────────────────────────────────────────────────────────────────
    /**
     * v14.65 · Construye (o reusa) la carta .85 — SIEMPRE disponible:
     * el export /flotante es 100 % estático y vive en los ASSETS del
     * APK; el servidor de bolsillo (shouldInterceptRequest sobre
     /// assetDominio) lo sirve con las MISMAS inyecciones que la casa
     * viva (semilla + modo carta + frase). No hay null que devolver:
     * la carta nueva es la única que existe (§1, regla absoluta).
     */
    private fun buildWebCard(context: Context): View {
        val ctx = context.applicationContext

        // La etiqueta viva del enemigo (para el kicker de la página).
        val label = try {
            ctx.packageManager.getApplicationLabel(
                ctx.packageManager.getApplicationInfo(targetPkg, 0)
            ).toString()
        } catch (_: Exception) { targetPkg }

        webSeq += 1
        val pases = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 } // v16 · r22 (§7): sin lectura no se inventan pases — 0, jamás sobreventa
        // v14.58 · P2 · LA BANDERA VIAJA EN EL CONTRATO Y EN EL
        // PUSH: la carta cacheada (webSeq > 1) también recibe la
        // verdad de la frase — la misma llave que la carta nativa.
        val conFrase = try { fraseViva(context) } catch (_: Exception) { true }
        val json = org.json.JSONObject().apply {
            put("label", label)
            put("pkg", targetPkg)
            put("passesLeft", pases)
            put("passesTotal", 3)
            put("live", true)
            put("seq", webSeq)
            put("fraseViva", if (conFrase) "con" else "sin")
        }.toString()

        // Contenedor con el DEGRADADO de la carta (mientras la página
        // respira, ya se ve LA CARTA — no un agujero negro).
        val contenedor = FrameLayout(ctx).apply {
            background = GradientDrawable().apply {
                orientation = android.graphics.drawable.GradientDrawable.Orientation.TOP_BOTTOM
                colors = intArrayOf(
                    Color.parseColor("#F2161617"), Color.parseColor("#F20F0F10")
                )
                cornerRadius = dp(ctx, 20f)
            }
            setClipToOutline(true)
        }

        var wv = webCard
        val puenteReciclado = wv != null
        if (wv == null) {
            wv = crearWebView(ctx)
            webCard = wv
        }
        try {
            (wv.parent as? android.view.ViewGroup)?.removeView(wv)
        } catch (_: Exception) {}
        wv.setBackgroundColor(Color.TRANSPARENT)
        contenedor.addView(
            wv,
            FrameLayout.LayoutParams(
                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                android.view.ViewGroup.LayoutParams.MATCH_PARENT
            )
        )

        webEnVuelo = true
        val url = assetDominio + "/flotante"
        if (webSeq == 1) {
            // Arranque frío: la página nace y LLAMA a cardData() ella sola.
            wv.loadUrl(url)
        } else {
            // Carta cacheada: la verdad nueva entra por el push del telar.
            wv.evaluateJavascript(
                "try{window.__flotantePush && window.__flotantePush($json);}catch(e){}",
                null
            )
        }
        android.util.Log.i(
            TAG,
            "CARTA .85 servida: $url (seq $webSeq · objetivo: $targetPkg · «$label» · " +
                "pases: $pases · puente: ${if (puenteReciclado) "reciclado" else "nuevo"})"
        )
        return contenedor
    }

    private fun crearWebView(ctx: Context): WebView =
        WebView(ctx).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.cacheMode = WebSettings.LOAD_DEFAULT
            settings.mediaPlaybackRequiresUserGesture = true
            settings.setSupportZoom(false)
            settings.useWideViewPort = false
            overScrollMode = View.OVER_SCROLL_NEVER
            isVerticalScrollBarEnabled = false
            isHorizontalScrollBarEnabled = false
            addJavascriptInterface(PuenteFlotante(), "FuegoFlotante")
            // v14.65 · §1 · EL SERVIDOR DE BOLSILLO — todo lo que la
            // carta pida bajo el dominio virtual nace de los ASSETS
            /// del APK (web85), con las inyecciones de la casa viva
            // cuando toca. La carta NO depende del proceso Flutter.
            webViewClient = object : android.webkit.WebViewClient() {
                override fun shouldInterceptRequest(
                    view: WebView?,
                    request: android.webkit.WebResourceRequest?
                ): android.webkit.WebResourceResponse? {
                    val url = request?.url ?: return null
                    if (url.host != "appassets.androidplatform.net") {
                        // v16.2.2 · F4.2: la carta sólo respira del dominio
                        // virtual LOCAL — antes cualquier host ajeno pasaba a
                        // RED, y el puente PuenteFlotante (shareText con texto
                        // ARBITRARIO, resolve: la ruta del dinero de los
                        // pases) quedaba expuesto a ese contenido. Cortado.
                        return android.webkit.WebResourceResponse(
                            "text/plain", "utf-8",
                            java.io.ByteArrayInputStream(ByteArray(0)))
                    }
                    // v17.7.2 · EL CANAL DE RESCATE: la página llama a
                    // /__fuego_* desde el stub cuando el puente Java murió
                    // (addJavascriptInterface perdido). Cada llamada sube al
                    // MISMO camino nativo que el puente de siempre — la
                    // ley no cambia, sólo la carretera.
                    val p = url.path ?: ""
                    if (p.startsWith("/__fuego_")) {
                        return rescatePorUrl(p, url.getQueryParameter("m")
                            ?: url.getQueryParameter("h")
                            ?: url.getQueryParameter("v")
                            ?: url.getQueryParameter("t") ?: "")
                    }
                    return servirAssetCarta(ctx, url.path ?: return null)
                }
            }
        }

    /// El MIME honesto por extensión (el canon del web .85).
    private fun mimeDe(path: String): String = when {
        path.endsWith(".html") -> "text/html"
        path.endsWith(".js") -> "text/javascript"
        path.endsWith(".css") -> "text/css"
        path.endsWith(".svg") -> "image/svg+xml"
        path.endsWith(".png") -> "image/png"
        path.endsWith(".woff2") -> "font/woff2"
        path.endsWith(".ttf") -> "font/ttf"
        path.endsWith(".json") -> "application/json"
        path.endsWith(".txt") -> "text/plain"
        else -> "application/octet-stream"
    }

    /// v14.65 · §1 · LA SEMILLA NATIVA — la misma que el servidor de
    /// la casa inyecta (casa_server._serveFlotante), replicada aquí
    /// para que la carta de assets nazca IDÉNTICA: el número REAL del
    /// fuego (bóveda de Dart en disco), la bandera de la frase y la
    /// frase misma (respaldo del arranque frío).
    private fun semillaCarta(ctx: Context): String {
        val intensidad = try {
            ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getInt("flutter.fuego_intensidad", 45)
        } catch (_: Exception) { 45 }
        val conFrase = try { fraseViva(ctx) } catch (_: Exception) { true }
        val frase = try { FireState.getMotivationalPhrase() } catch (_: Exception) { "" }
        val sem = org.json.JSONObject().apply {
            put("intensity", intensidad.toString())
            put("photoUrl", "")
            put("flotanteFrase", if (conFrase) "con" else "sin")
            if (frase.isNotEmpty()) put("dream", frase)
        }
        return sem.toString()
    }

    /// Sirve un path del web .85 desde los ASSETS del APK. El index
    /// de la carta recibe las inyecciones (semilla + modo carta +
    /// frase); el resto, byte a byte. Cualquier path que no exista:
    /// null (la WebView sigue su curso — un 404 honesto).
    private fun servirAssetCarta(
        ctx: Context,
        path: String
    ): android.webkit.WebResourceResponse? {
        return try {
            val limpio = path.substringBefore('?').trimEnd('/')
            val esFlotante = limpio == "/flotante" || limpio == "/flotante/index.html"
            // Los assets de Flutter viajan en el APK bajo
            // flutter_assets/assets/ (verificado contra el APK real):
            // web85/... vive en flutter_assets/assets/web85/...
            val rel =
                "flutter_assets/assets/" +
                    (if (esFlotante) "web85/flotante/index.html"
                     else "web85" + (if (limpio.isEmpty()) "/index.html" else limpio))
            if (esFlotante) {
                val html = ctx.assets.open(rel).bufferedReader().use {
                    it.readText()
                }
                val inject =
                    "<script>try{localStorage.setItem(" +
                        "'fuego_preview_state_r39','" + semillaCarta(ctx) + "');" +
                        "}catch(e){}</script>" +
                        stubPuenteCarta(ctx) +
                        CARTA_MODO_INJECT
                val htmlFinal = html.replaceFirst(
                    "</head>", inject + "</head>"
                )
                android.webkit.WebResourceResponse(
                    "text/html", "utf-8",
                    java.io.ByteArrayInputStream(htmlFinal.toByteArray())
                )
            } else {
                android.webkit.WebResourceResponse(
                    mimeDe(limpio), null, ctx.assets.open(rel)
                )
            }
        } catch (_: Exception) {
            null
        }
    }
    /// v17.7.2 · EL PUENTE QUE NUNCA MUERE (mandato P0 · «el nombre
    /// incorrecto del pase»): la página /flotante nace con un fallback
    /// demo {label:"TIKTOK", pkg:"demo"} cuando window.FuegoFlotante
    /// no existe — y con el puente muerto, CADA botón de la carta calla
    /// (VOLVER incluido) y la carta demo incluso «cobra» en su
    /// localStorage. addJavascriptInterface es fiable, pero si el
    /// objeto se pierde (WebView reciclado por el OEM, renderProcessGone
    /// parcial, carrera de inyección tardía), la carta miente para
    /// siempre: el read de cardData() es ONE-SHOT, sin reintento.
    /// ESTE stub se inyecta en <head> ANTES de que corra la página:
    /// si el puente nativo vive, el stub NO lo pisa (||); si murió, la
    /// carta recibe LOS DATOS REALES (label del PackageManager sobre
    /// targetPkg — la misma ley del puente) y SUS botones funcionan por
    /// el canal de rescate /__fuego_* (shouldInterceptRequest lo sube
    /// al nativo: resolverWeb, altura, velo y compartir siguen vivos).
    private fun stubPuenteCarta(ctx: Context): String {
        return try {
            val label = try {
                ctx.packageManager.getApplicationLabel(
                    ctx.packageManager.getApplicationInfo(targetPkg, 0)
                ).toString()
            } catch (_: Exception) { targetPkg }
            val pases = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 }
            val frase = try { FireState.getMotivationalPhrase() } catch (_: Exception) { "" }
            val conFrase = try { fraseViva(ctx) } catch (_: Exception) { true }
            val data = org.json.JSONObject().apply {
                put("label", label)
                put("pkg", targetPkg)
                put("passesLeft", pases)
                put("passesTotal", 3)
                put("live", true)
                put("seq", 1)
                put("phrase", frase)
                put("fraseViva", if (conFrase) "con" else "sin")
            }.toString()
            val jsonSeguro = data
                .replace("\\", "\\\\")
                .replace("'", "\\'")
                // v17.7.2 · anti-inyección: una etiqueta de app hostil
                // («</script>…») no puede romper el <script> del stub.
                .replace("<", "\\u003c")
                .replace(">", "\\u003e")
            "<script>(function(){try{" +
                "if(window.FuegoFlotante)return;" +
                "var D=JSON.parse('$jsonSeguro');" +
                "var g=function(k){try{return" +
                "(k||'').replace(/[^a-zA-Z0-9 .:_-]/g,'')." +
                "substring(0,180)}catch(e){return ''}};" +
                "window.FuegoFlotante={" +
                "cardData:function(){return JSON.stringify(D)}," +
                "resolve:function(m){try{fetch('/__fuego_resolve?m='+" +
                "encodeURIComponent(g(m)),{cache:'no-store'})." +
                "catch(function(){})}catch(e){}}," +
                "reportHeight:function(h){try{fetch('/__fuego_height?h='+" +
                "encodeURIComponent(h),{cache:'no-store'})." +
                "catch(function(){})}catch(e){}}," +
                "setVelo:function(v){try{fetch('/__fuego_velo?v='+" +
                "encodeURIComponent(g(v)),{cache:'no-store'})." +
                "catch(function(){})}catch(e){}}," +
                "shareText:function(t){try{fetch('/__fuego_share?t='+" +
                "encodeURIComponent((t||'').substring(0,4000))," +
                "{cache:'no-store'}).catch(function(){})}catch(e){}}" +
                "};" +
                "}catch(e){}})();</script>"
        } catch (_: Exception) { "" }
    }

    /// v14.65 · EL MODO CARTA — el MISMO velo de estilos y la MISMA
    /// frase bajo el anillo que el servidor de la casa inyecta
    /// (casa_server.dart §_serveFlotante, verbatim).
    private val CARTA_MODO_INJECT = """
<style id="__fuego_carta">html,body{background:transparent!important;margin:0!important;padding:0!important;overflow:hidden!important;height:auto!important}.fl-house{background:transparent!important;min-height:0!important;height:auto!important;width:100%!important;overflow:visible!important}.flotante{position:static!important;top:0!important;left:0!important;right:0!important;margin:0!important;width:auto!important;box-shadow:0 18px 46px #000000c7,0 2px 10px #00000080!important}[role="region"],.fixed{display:none!important}</style>
<style id="__fl_frase_css">#__fl_frase{margin:13px auto 1px;padding:0 30px;font-family:Sora,"Segoe UI",system-ui,sans-serif;font-weight:300;font-size:12.5px;line-height:1.55;letter-spacing:.4px;color:#b9b2a6;text-align:center}#__fl_frase:before{content:"";display:block;width:34px;height:1px;background:#ededed1a;margin:0 auto 9px}</style>
<script id="__fl_frase_js">(function(){function fuente(){try{var cd=window.FuegoFlotante&&window.FuegoFlotante.cardData&&window.FuegoFlotante.cardData();if(cd){var p=(JSON.parse(cd).phrase||"").toString().trim();if(p)return p}}catch(e){}try{var d=JSON.parse(localStorage.getItem("fuego_preview_state_r39")||"{}").dream;if(d&&(d=""+d).trim())return d.trim()}catch(e){}return null}function pintar(){try{var off=false,dicho=false;try{var cd=window.FuegoFlotante&&window.FuegoFlotante.cardData&&window.FuegoFlotante.cardData();if(cd){var fv=(JSON.parse(cd).fraseViva||"").toString();if(fv){off=fv==="sin";dicho=true}}}catch(e){}if(!dicho){try{off=JSON.parse(localStorage.getItem("fuego_preview_state_r39")||"{}").flotanteFrase==="sin"}catch(e){}}if(off){var vieja=document.getElementById("__fl_frase");if(vieja)vieja.remove();return}var fila=document.querySelector(".fl-ring-row");if(!fila)return;var p=fuente();var v=document.getElementById("__fl_frase");if(!p){if(v)v.remove();return}if(v&&v.getAttribute("data-p")===p)return;if(v)v.remove();var el=document.createElement("div");el.id="__fl_frase";el.setAttribute("data-p",p);el.textContent=p;fila.insertAdjacentElement("afterend",el);}catch(e){}}function arrancar(){if(document.querySelector(".fl-ring-row")){pintar();try{new MutationObserver(pintar).observe(document.body,{childList:true,subtree:true})}catch(e){}}else setTimeout(arrancar,80)}arrancar();setInterval(pintar,1500);})();</script>"""


    /**
     * EL PUENTE — el contrato que la .85 nació esperando:
     * cardData() / resolve(msg) / reportHeight(h).
     */
    private class PuenteFlotante {

        /** v16.1.3 · LA NOCHE SECA (orden del Director §8, auditoría
            H1-modo-negro): la carta del Ajuste elige el velo (NEGRO |
            ATARDECER) y lo declara aquí. La cadena
            web85→r94→flotante/index.html llamaba
            window.FuegoFlotante.setVelo y MORÍA en silencio porque
            este método NO existía: el sol salía SIEMPRE. La
            preferencia vive en FuegoPrefs/velo_style y la lee
            AtardecerOverlay.createVeil. */
        @JavascriptInterface
        fun setVelo(v: String) {
            try {
                val ctx = webCard?.context?.applicationContext ?: return
                ctx.getSharedPreferences("FuegoPrefs", android.content.Context.MODE_PRIVATE)
                    .edit()
                    .putString("velo_style", if (v == "negro") "negro" else "atardecer")
                    .apply()
            } catch (_: Exception) {}
        }

        /** v15.19.3 · §8 (AUD-2) · EL COMPARTIR DE LOS 50 — la carta
            del oro vive en ESTA WebView (no en la casa: FuegoFlutter
            no existe aquí). Su botón COMPARTIR llega a este puente y
            nace el ACTION_SEND nativo de Android con chooser — nunca
            pide contactos, nunca envía solo.
            v17.7 · LA TREGUA DEL COMPARTIR (mandato P0): el gesto
            del usuario arma los 30 s exactos — mientras el usuario
            elige/usa el destino, el Muro NO vuelve a bloquearlo con
            la carta. La tregua es idempotente (un share repetido no
            la reinicia) y nace SOLO de este gesto: jamás del propio
            sistema (el bucle compartir→carta→compartir es imposible
            por construcción). */
        @JavascriptInterface
        fun shareText(texto: String) {
            try {
                val ctx = webCard?.context ?: return
                // v17.7 · LA TREGUA: 30 s monotónicos, una sola sesión
                // por gesto (FireState decide la verdad).
                try { FireState.iniciarTreguaShare() } catch (_: Exception) {}
                val send = android.content.Intent(android.content.Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(android.content.Intent.EXTRA_TEXT, texto)
                    putExtra(android.content.Intent.EXTRA_SUBJECT, "Dopamine Detox Phone")
                }
                val chooser = android.content.Intent.createChooser(send, "Compartir")
                chooser.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                try { ctx.startActivity(chooser) } catch (_: Exception) {}
            } catch (_: Exception) {}
        }

        @JavascriptInterface
        fun cardData(): String {
            val pases = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 } // v16 · r22 (§7): sin lectura no se inventan pases — 0, jamás sobreventa
            val label = try {
                val ctx = webCard?.context ?: return "{}"
                ctx.packageManager.getApplicationLabel(
                    ctx.packageManager.getApplicationInfo(targetPkg, 0)
                ).toString()
            } catch (_: Exception) { targetPkg }
            // v14.55 · LA FRASE DEL BAUTISMO VIAJA EN EL CONTRATO —
            // la carta .85 la pinta bajo el anillo de los 15 s: el
            // texto REAL de la Home (FireState), desnudo, sin comillas.
            // v14.56 · el contrato sigue llevando la frase (la carta .85
        // decide con SU bandera); la nativa ya decidió en fraseViva().
        val frase = try { FireState.getMotivationalPhrase() } catch (_: Exception) { "" }
            // v14.58 · P2 · LA BANDERA DE LA FRASE, FRESCA EN CADA
            // LATIDO — el script inyectado por el servidor lee ESTA
            // llave primero: la carta JAMÁS resucita la versión
            // antigua por un localStorage pisado (la causa raíz de
            // la denuncia «vuelve la versión antigua del pase»).
            val conFrase = try {
                val pctx = webCard?.context?.applicationContext
                    ?: view?.context?.applicationContext
                if (pctx != null) fraseViva(pctx) else true
            } catch (_: Exception) { true }
            return org.json.JSONObject().apply {
                put("label", label)
                put("pkg", targetPkg)
                put("passesLeft", pases)
                put("passesTotal", 3)
                put("live", true)
                put("seq", webSeq)
                put("phrase", frase)
                put("fraseViva", if (conFrase) "con" else "sin")
            }.toString()
        }

        @JavascriptInterface
        fun resolve(msg: String) {
            android.util.Log.i(TAG, "LA CARTA .85 resolvió: «$msg»")
            main.post { resolverWeb(msg) }
        }

        @JavascriptInterface
        fun reportHeight(h: Float) {
            if (!webEnVuelo || h <= 40f) return
            main.post { aplicarAltura(h) }
        }
    }

    /// v17.7.2 · la altura de la carta, UNA sola verdad: la usa el
    /// puente Java (reportHeight) y el canal de rescate (/__fuego_height).
    /// Corre en el hilo principal (la llama un main.post).
    private fun aplicarAltura(h: Float) {
        try {
            if (!webEnVuelo || h <= 40f) return
            val v = view ?: return
            val wm = windowManager ?: return
            val dens = v.resources.displayMetrics.density
            val altoPx = (h * dens).toInt().coerceIn(
                dp(v.context, 200f).toInt(), dp(v.context, 720f).toInt()
            )
            val lp2 = v.layoutParams as? WindowManager.LayoutParams
                ?: return
            if (lp2.height != altoPx) {
                lp2.height = altoPx
                wm.updateViewLayout(v, lp2)
            }
        } catch (_: Exception) {}
    }

    /// v17.7.2 · EL CANAL DE RESCATE (/__fuego_*): el stub de la página
    /// llama aquí (vía shouldInterceptRequest) cuando el puente Java
    /// murió. MISMA ley que el puente — sólo cambia la carretera.
    /// Corre en el hilo de la red: LO SUBE TODO al principal.
    private fun rescatePorUrl(
        path: String,
        valor: String
    ): android.webkit.WebResourceResponse {
        android.util.Log.i(TAG, "RESCATE .85 ($path): «$valor»")
        when {
            path.startsWith("/__fuego_resolve") -> {
                val msg = valor.ifBlank { "silence" }
                main.post { resolverWeb(msg) }
            }
            path.startsWith("/__fuego_height") -> {
                val h = valor.toFloatOrNull() ?: 0f
                main.post { aplicarAltura(h) }
            }
            path.startsWith("/__fuego_velo") -> {
                val v = valor
                main.post {
                    try {
                        val ctx = webCard?.context?.applicationContext
                            ?: anclaView?.context?.applicationContext
                        ctx?.getSharedPreferences(
                            "FuegoPrefs", android.content.Context.MODE_PRIVATE
                        )?.edit()
                            ?.putString("velo_style", if (v == "negro") "negro" else "atardecer")
                            ?.apply()
                    } catch (_: Exception) {}
                }
            }
            path.startsWith("/__fuego_share") -> {
                val texto = valor.take(4000)
                main.post {
                    try {
                        val ctx = webCard?.context ?: return@post
                        try { FireState.iniciarTreguaShare() } catch (_: Exception) {}
                        val send = android.content.Intent(
                            android.content.Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(android.content.Intent.EXTRA_TEXT, texto)
                            putExtra(
                                android.content.Intent.EXTRA_SUBJECT,
                                "Dopamine Detox Phone"
                            )
                        }
                        val chooser =
                            android.content.Intent.createChooser(send, "Compartir")
                        chooser.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                        try { ctx.startActivity(chooser) } catch (_: Exception) {}
                    } catch (_: Exception) {}
                }
            }
        }
        return android.webkit.WebResourceResponse(
            "text/plain", "utf-8",
            java.io.ByteArrayInputStream(ByteArray(0))
        )
    }

    /**
     * La resolución de la carta .85 — la MISMA ley que la nativa, con
     * su único lujo: al pagar el pase, la ENTREGA (pa-entrega-card de
     * la .85: «2 MIN · −2») respira un instante antes de morir.
     */
    private fun resolverWeb(msg: String) {
        if (resolved) return
        when {
            msg.startsWith("pass:") -> {
                resolved = true
                markType = MARK_PASS
                markMinutes = msg.substringAfter("pass:").trim().toIntOrNull() ?: 0
                if (markMinutes <= 0) {
                    resolved = false
                    return
                }
                val ctx = view?.context?.applicationContext ?: return
                // v16.2.0 · §5(A) DEFINITIVA: si la carta nació del GATE
                // DEL NAVEGANTE (targetPkg = HOST, no un paquete
                // instalado), el pase es web:dominio — POR DOMINIO, no
                // universal. Mismo bolsillo, mismas alarmas, misma
                // contabilidad; otro alcance. Los hosts no resuelven
                // como aplicación instalada: esa es la prueba.
                val esWeb = try {
                    ctx.packageManager.getApplicationInfo(targetPkg, 0)
                    false
                } catch (_: Exception) { true }
                if (esWeb) {
                    val host = DomainRules.hostCanonico(targetPkg) ?: targetPkg
                    ConcesionTranquila.conceder(ctx, "web:$host", markMinutes)
                } else {
                    concederPase(ctx, targetPkg, markMinutes)
                }
                // La entrega .85 vive 1,6 s — la puerta se cierra tras
                // mostrar el premio concedido.
                main.postDelayed({ drop() }, 1_600L)
            }
            msg == "home" -> {
                resolved = true
                markType = MARK_HOME
                // v17.8.0 · EL PASE MANDA (mandato §2 · auditoría nativa
                // R2): si la carta murió por su TTL con un pase VÁLIDO
                // cubriendo el objetivo (la carrera del flujo de la
                // casa: la carta nació un instante antes de que el
                // pase se armara), VOLVER sigue siendo VOLVER — pero
                // NO se mata a la app autorizada: el pase la cubre.
                resolverSalida(expulsar = !paseVivoQueCubreObjetivo())
            }
            else -> {
                // "silence" — nada tocado: a casa, sin premio…
                // SALVO que un pase VÁLIDO cubra el objetivo (mandato
                // v17.8.0 §2): el usuario está LEGÍTIMAMENTE en la app
                // autorizada — la carta sólo se recoge en silencio,
                // SIN expulsar y SIN traer la casa al frente (nadie
                // pidió volver). Antes: expulsión injusta a mitad de
                // un pase válido (el bug de la carrera avisar→conceder).
                resolved = true
                if (paseVivoQueCubreObjetivo()) {
                    markType = MARK_NONE
                    drop()
                    return
                }
                markType = MARK_NONE
                resolverSalida(expulsar = true)
            }
        }
    }

    /// v17.8.0 · ¿Un pase VÁLIDO cubre el objetivo de esta carta?
    /// (La carta pudo nacer un instante antes de que el pase se
    /// armara — con el pase vivo, la app es legítima.)
    private fun paseVivoQueCubreObjetivo(): Boolean {
        return try {
            targetPkg.isNotEmpty() &&
                FireState.isPassValidAndAuthorizedFor(targetPkg)
        } catch (_: Exception) { false }
    }

    /// LA CONCESIÓN TRANQUILA (v6.9.13) — los mismos 4 pasos de la
    /// carta nativa, extraídos para que ambas cartas los ejecuten.
    private fun concederPase(ctx: Context, pkg: String, minutes: Int) {
        try {
            // v17.7.2 · EL BOLSILLO EN EL TOQUE (auditoría economía #5 —
            // el MISMO TOCTOU que curó ConcesionTranquila v17.7): la
            // carta nació con pases que pudieron gastarse en otra
            // superficie entre su nacimiento y este toque. Sin pase
            // vivo que cubra y con bolsillo agotado: RECHAZO — jamás
            // sobreventa (el book de Dart ya no regalará el edge:
            // la concesión ni siquiera nace).
            val paseVivoQueCubre = try {
                FireState.isPassValidAndAuthorizedFor(pkg)
            } catch (_: Exception) { false }
            if (!paseVivoQueCubre) {
                val bolsillo = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 }
                if (bolsillo <= 0) {
                    android.util.Log.w(
                        TAG,
                        "concesión (.85) RECHAZADA: bolsillo vacío en el toque ($pkg)"
                    )
                    return
                }
            }
            val expiry = System.currentTimeMillis() + minutes * 60_000L
            FireState.setPassActive(true, expiry)
            FireState.setPassesAvailable(
                (FireState.getPassesAvailable() - 1).coerceAtLeast(0))
            PassAlarmReceiver.schedule(ctx, minutes * 60L, pkg)
            val fadeDelay = minutes * 60L - 30L
            if (fadeDelay > 5L) {
                DopamineFadeReceiver.schedule(ctx, fadeDelay, AtardecerOverlay.MODE_FULL)
            }
            FireState.enqueueCardPassGrant(pkg, minutes, expiry)
            android.util.Log.i(
                TAG,
                "CONCESIÓN TRANQUILA (.85): pase de $minutes min para $pkg"
            )
        } catch (e: Exception) {
            android.util.Log.w(TAG, "concesión tranquila falló: ${e.message}")
        }
    }

    /// La salida directa (v6.9.11): VOLVER y el silencio — mismo camino.
    /// v17.8.0 · `expulsar=false` cuando un pase VÁLIDO cubre el
    /// objetivo: la casa se trae al frente (el usuario pidió VOLVER o
    /// el TTL murió) pero la app autorizada NO se mata — el pase la
    /// cubre y el usuario puede volver a ella.
    private fun resolverSalida(expulsar: Boolean = true) {
        val ctx = view?.context?.applicationContext ?: return
        val pkg = targetPkg
        // v14.41 · EL VOLVER, POR VÍA NATIVA — si la carta dice VOLVER,
        // se encola ANTES de lanzar la casa: el puente lo drena al
        // despertar y la ruleta del alma nace con su vuelo (la vieja
        // bandera localStorage dependía de un wrap frágil que podía
        // no existir al inyectarse — el VOLVER moría en silencio).
        if (markType == MARK_HOME) {
            try { FireState.enqueueVolverFuego(pkg) } catch (_: Exception) {}
        }
        drop()
        val resisted = markType == MARK_HOME && try {
            FireState.wallResistCanPay(pkg)
        } catch (_: Exception) { false }
        if (resisted) {
            try { FireState.wallResistRegisterPay(pkg) } catch (_: Exception) {}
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
                    if (resisted) putExtra("WALL_RESISTED", true)
                    putExtra("WALL_RESISTED_PKG", pkg)
                    // v14.46 · EL VOLVER NACE — la carta encoló su
                    // fuego y la casa está a punto de quedar sola:
                    // que drene YA (sin esperar un resume que no
                    // llega — la carta flotaba SOBRE la casa viva).
                    if (markType == MARK_HOME) putExtra("VOLVER_NACE", true)
                }
                ctx.startActivity(intent)
            } catch (e: Exception) {
                android.util.Log.w(TAG, "salida falló: ${e.message}")
            }
            if (pkg.isNotEmpty() && expulsar) {
                FuegoPip.expel(ctx, listOf(pkg), kill = true)
                // v17.7.2 · EL SELLO TRAS EL KILL (auditoría nativa #1):
                // algunos OEM refrescan lastTimeUsed del enemigo AL
                // MATARLO — ese «uso fantasma», posterior al sello del
                // muro, era leído por crossCheckLastUsed como ataque
                // fresco y re-levantaba la carta SOBRE EL LAUNCHER en
                // bucle. Se sella el libro AQUÍ, tras el kill: la
                // víctima del kill no puede testificar (MuroService
                // sella con margen hacia adelante).
                try { MuroService.instancia?.sellarEnemigo(pkg) } catch (_: Exception) {}
            } else if (pkg.isNotEmpty()) {
                // v17.8.0 · SALIDA SIN EXPULSIÓN (pase válido): la app
                // autorizada queda viva en segundo plano — el usuario
                // puede volver a ella con el pase aún corriendo. Se
                // sella igualmente el avistamiento para que el Muro no
                // la confunda con un regreso hostil al traer la casa.
                try { MuroService.instancia?.sellarEnemigo(pkg) } catch (_: Exception) {}
            }
        }, 120)
    }

    /// v10: precalienta la carta .85 (MainActivity la llama al respirar
    /// la casa) — la próxima tentación nace en milisegundos.
    /// v14.65 · §1 · SIN PACIENCIA QUE ESPERAR: la carta vive en los
    /// ASSETS del APK — el precalentamiento es INMEDIATO y universal
    /// (arranque frío o proceso solo-servicios: la WebView nace
    /// cargando /flotante desde el primer milisegundo, sin esperar a
    /// que la casa registre su URL).
    fun precalentar(context: Context) {
        // v15.6: LA ANCLA PRIMERO — se pre-añade AQUÍ, en primer plano
        // (MainActivity.onResume), donde MIUI no bloquea addView. A
        // partir de ahora la carta solo enciende/apaga esta ventana.
        levantarAncla(context)
        if (webCard != null) return
        main.post {
            try {
                val wv = crearWebView(context.applicationContext)
                webCard = wv
                wv.loadUrl(assetDominio + "/flotante")
                android.util.Log.i(TAG, "CARTA .85 precalentada (assets del APK)")
            } catch (_: Exception) {}
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // v15.6 · LA ANCLA — la ventana pre-añadida de la carta
    // ─────────────────────────────────────────────────────────────────
    /**
     * Pre-añade la ventana de la carta EN PRIMER PLANO. La ventana nace
     * INVISIBLE, VACÍA y a 1×1 — pero con las flags TÁCTILES de la
     * carta (NOT_FOCUSABLE sin NOT_TOUCHABLE: cuando se encienda, los
     * toques DENTRO van a la carta y los de FUERA pasan a la app de
     * abajo, exactamente como la carta de toda la vida). Idempotente;
     * reintenta si el primer intento no pudo (p. ej. permiso concedido
     * después del arranque).
     */
    fun levantarAncla(context: Context) {
        if (anclaView != null || anclaIntentada) return
        val appContext = context.applicationContext
        main.post {
            try {
                if (anclaView != null) return@post
                if (!canShow(appContext)) {
                    // Sin permiso aún: NO marcar intentada — el próximo
                    // onResume reintenta (el permiso llega a mitad de sesión).
                    android.util.Log.w(
                        TAG, "ancla sin permiso overlay — se reintenta al volver"
                    )
                    return@post
                }
                val wm = appContext.getSystemService(
                    Context.WINDOW_SERVICE) as WindowManager
                val lp = WindowManager.LayoutParams(
                    1, 1,
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                    else
                        @Suppress("DEPRECATION")
                        WindowManager.LayoutParams.TYPE_PHONE,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                            or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                            or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                            or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.CENTER
                    setTitle("FUEGO · ancla")
                }
                val shell = android.widget.FrameLayout(appContext)
                shell.visibility = View.INVISIBLE
                wm.addView(shell, lp)
                anclaView = shell
                anclaWm = wm
                anclaViva = true
                anclaIntentada = true
                android.util.Log.i(
                    TAG, "ANCLA pre-añadida en primer plano — carta persistente ARMADA"
                )
            } catch (e: Exception) {
                android.util.Log.w(
                    TAG, "levantarAncla falló (${e.message}) — addView de rescate en show"
                )
            }
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // v15.6 · EL CENTINELA — la ventana de 1 px que impide la congelación
    // ─────────────────────────────────────────────────────────────────
    /**
     * Arma el centinela: ventana de 1 px TÉCNICAMENTE VISIBLE (alfa
     * 0,02 — invisible al ojo) en la esquina superior izquierda, con
     * NOT_FOCUSABLE | NOT_TOUCH_MODAL | WATCH_OUTSIDE_TOUCH. Efectos:
     *   1. El proceso tiene una ventana visible → PERCEPTIBLE → ni el
     *      cached-app-freezer ni MIUI SmartPower lo congelan (la causa
     *      raíz de las 7 congelaciones del bugreport: SmartPower solo
     *      congela lo que pasó a «invisible → idle», y una ventana
     *      visible lo impide — el mismo motivo por el que los
     *      reproductores flotantes y los filtros de pantalla sobreviven).
     *   2. Cada gesto del usuario en CUALQUIER app dispara UN
     *      ACTION_OUTSIDE aquí → tick instantáneo del Muro: la entrada
     *      por recientes/notificaciones se detecta al primer toque.
     * El 1 px es intocable por un dedo (slop táctil ~40 px); con
     * NOT_TOUCH_MODAL, todo toque fuera de ese píxel pasa limpio.
     */
    fun armarCentinela(context: Context, onTouch: () -> Unit) {
        val appContext = context.applicationContext
        if (centinelaView != null) {
            onOutsideTouch = onTouch
            return
        }
        main.post {
            try {
                if (!canShow(appContext)) return@post
                val wm = appContext.getSystemService(
                    Context.WINDOW_SERVICE) as WindowManager
                val lp = WindowManager.LayoutParams(
                    1, 1,
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                    else
                        @Suppress("DEPRECATION")
                        WindowManager.LayoutParams.TYPE_PHONE,
                    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                            or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL
                            or WindowManager.LayoutParams.FLAG_WATCH_OUTSIDE_TOUCH
                            or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.TOP or Gravity.START
                    x = 0
                    y = 0
                    setTitle("FUEGO · centinela")
                }
                val v = View(appContext)
                v.alpha = 0.02f
                v.setOnTouchListener { _, event ->
                    if (event.action ==
                        android.view.MotionEvent.ACTION_OUTSIDE
                    ) {
                        onOutsideTouch?.invoke()
                    }
                    false
                }
                wm.addView(v, lp)
                centinelaView = v
                onOutsideTouch = onTouch
                android.util.Log.i(TAG, "CENTINELA armado (1 px · alfa 0,02)")
            } catch (e: Exception) {
                android.util.Log.w(TAG, "armarCentinela falló: ${e.message}")
            }
        }
    }

    /// Retira el centinela (FUEGO en primer plano o sin enemigas).
    fun retirarCentinela() {
        main.post {
            try {
                centinelaView?.let { v ->
                    (appContextOf(v)?.getSystemService(
                        Context.WINDOW_SERVICE) as? WindowManager
                    )?.removeView(v)
                }
            } catch (_: Exception) {}
            centinelaView = null
            onOutsideTouch = null
        }
    }

    private fun appContextOf(v: View): Context? =
        v.context?.applicationContext

    fun centinelaArmed(): Boolean = centinelaView != null

    private fun scheduleTtl() {
        ttlRunnable = Runnable {
            android.util.Log.w(TAG, "TTL: la carta se retira sola")
            drop()
        }
        main.postDelayed(ttlRunnable!!, if (mode == MODE_MESSAGE) MESSAGE_MS + 2_000L else TTL_MS)
    }

    /// Retira la carta de forma segura. Llamar desde cualquier hilo.
    /// v15.6: con la ancla viva, retirar = APAGAR (contenido fuera,
    /// ventana a 1×1 sin dim, INVISIBLE) — permanece pre-añadida para
    /// el próximo encuentro. Sin ancla: removeView de siempre.
    /// v17.8.0 · LA ESCOBA DEL ZOMBI (mandato §2 · auditoría nativa
    /// R3): una carta legítima NUNCA vive más de ~20 s (página 15 s +
    /// TTL nativo 4 s + entrega 1,6 s). Si la ventana lleva más de
    /// 25 s arriba, sus propios relojes murieron (doble fallo de
    /// WindowManager, proceso congelado por el OEM, handler perdido)
    /// y esa ventana interactiva con su dim 0.45 queda SOBRE lo que
    /// haya — incluido el launcher — hasta la muerte del proceso.
    /// El watchdog del Muro barre cada latido: seguro llamarlo
    /// SIEMPRE (una carta viva y legítima nunca llega a la cota).
    fun recogerZombi() {
        try {
            val up = upSince
            if (up > 0L && System.currentTimeMillis() - up > 25_000L) {
                android.util.Log.w(
                    TAG,
                    "ZOMBI de carta detectado (${(System.currentTimeMillis() - up) / 1000} s arriba) — escoba del watchdog"
                )
                drop()
            }
        } catch (_: Exception) {}
    }

    fun drop() {
        resolved = true
        // v15.13.0 · la cuenta del peaje muere con la carta.
        sinPasesRunnable?.let { main.removeCallbacks(it) }
        sinPasesRunnable = null
        sinPasesTick = 0
        val main = Handler(Looper.getMainLooper())
        main.post {
            try {
                val v = view ?: return@post
                if (anclaViva && v === anclaView) {
                    var apagada = false
                    // Separar la WebView cacheada ANTES de vaciar (sigue
                    // viva en webCard — la próxima tentación nace caliente).
                    try {
                        (v as? android.widget.FrameLayout)?.let { shell ->
                            if (shell.childCount > 0) {
                                val hijo = shell.getChildAt(0)
                                (hijo.parent as? android.view.ViewGroup)
                                    ?.removeView(hijo)
                            }
                            shell.removeAllViews()
                        }
                        // Ventana a su estado descansado: 1×1, sin dim,
                        // misma esquina/flags — cero píxeles en pantalla.
                        val lpOff = WindowManager.LayoutParams(
                            1, 1,
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                            else
                                @Suppress("DEPRECATION")
                                WindowManager.LayoutParams.TYPE_PHONE,
                            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                                    or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                                    or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
                                    or WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                            PixelFormat.TRANSLUCENT
                        ).apply {
                            gravity = Gravity.CENTER
                            setTitle("FUEGO · ancla")
                        }
                        (anclaWm ?: windowManager)?.updateViewLayout(v, lpOff)
                        apagada = true
                    } catch (e: Exception) {
                        // v17.7.2 · EL DIM ETERNO (auditoría nativa #3): si
                        // updateViewLayout muere con la ventana viva, el dim
                        // 0.45 y su zona táctil de 430 dp quedaban SOBRE EL
                        // LAUNCHER PARA SIEMPRE (la excepción se tragaba y el
                        // finally cerraba la única vía de reparación —
                        // INVISIBLE no retira el dim: vive en la ventana, no
                        // en la View). Degradación honesta: se RETIRA la
                        // ventana entera y el ancla muere — el próximo
                        // onResume la re-arma sola. Mejor sin ancla que con
                        // un velo eterno.
                        android.util.Log.w(
                            TAG,
                            "apagado del ancla falló (${e.message}) — ventana RETIRADA " +
                                "y ancla dada de baja (se re-arma al volver a casa)"
                        )
                        try {
                            (anclaWm ?: windowManager)?.removeView(v)
                            apagada = true
                        } catch (e2: Exception) {
                            // v17.7.2-b (revisión adversarial #7): ni el
                            // update NI el remove pudieron — queda documentado
                            // en consola (antes: silencio absoluto). El
                            // ancla se da de baja igual: la próxima ventana
                            // nacerá por addView limpio.
                            android.util.Log.e(
                                TAG,
                                "rescate del ancla TAMBIÉN falló (${e2.message}) — " +
                                    "quedan ${v.width}x${v.height}px de ventana zombi"
                            )
                        }
                        anclaViva = false
                        anclaView = null
                        anclaWm = null
                        anclaIntentada = false
                    }
                    v.visibility = View.INVISIBLE
                    if (apagada) {
                        android.util.Log.i(TAG, "CARTA PERSISTENTE apagada (ancla viva)")
                    }
                } else {
                    windowManager?.removeView(v)
                }
            } catch (_: Exception) {
                // Ya retirada o el WM murió: perfecto.
            } finally {
                view = null
                windowManager = null
                ttlRunnable?.let { this.main.removeCallbacks(it) }
                ttlRunnable = null
                upSince = 0L
                markType = MARK_NONE
                markMinutes = 0
                // v10: la carta .85 se retira de la ventana pero su WebView
                // SIGUE VIVA (cacheada) — la próxima tentación nace caliente.
                webEnVuelo = false
            }
        }
    }

    private fun dp(ctx: Context, v: Float): Float =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP, v, ctx.resources.displayMetrics
        )
}
