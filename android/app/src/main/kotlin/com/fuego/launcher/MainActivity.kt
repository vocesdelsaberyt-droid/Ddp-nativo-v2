// android/app/src/main/kotlin/com/fuego/launcher/MainActivity.kt
// ─────────────────────────────────────────────────────────────────
// PUENTE NATIVO KOTLIN — Escala de Grises + Fuego Pasivo + Audio Fade
//
// CANALES:
//   1. MethodChannel 'com.fuego.launcher/secure_settings'
//      - hasWriteSecureSettings: verifica permiso ADB.
//      - setGrayscale(bool): activa/desactiva grayscale real.
//      - setSaturation(double): ajuste fino.
//      - openAndroidSettings / openLauncherSettings / openColorCorrectionSettings
//      - isCameraInForeground
//      - openUrlWithChooser(url): abre URL con chooser de navegadores.
//
//   2. EventChannel 'com.fuego.launcher/screen_events'
//      - Stream de eventos de pantalla hacia Flutter.
//      - Eventos: "screen_off" (timestamp ms) y "user_present" (timestamp ms).
//
//   3. MethodChannel 'com.fuego.launcher/audio'  (v1.4.0 — Dopamine Fade)
//      - startFade(): captura el volumen actual de STREAM_MUSIC y lo guarda.
//      - setFadeProgress(double 0.0..1.0): reduce el volumen linealmente
//        hasta 0 (silencio absoluto) cuando progress = 1.0.
//      - restore(): restaura el volumen original capturado en startFade.
//      Usa AudioManager.setStreamVolume (no requiere permisos especiales
//      para STREAM_MUSIC dentro de la propia app; Android lo permite).
//
// Requiere permiso WRITE_SECURE_SETTINGS concedido vía ADB:
//   adb shell pm grant com.fuego.launcher android.permission.WRITE_SECURE_SETTINGS

package com.fuego.launcher

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    /// v14.63 · el canal del escudo (aviso del consentimiento VPN).
    private var canalEscudo: io.flutter.plugin.common.MethodChannel? = null

    companion object {
        @Volatile private var INSTANCE: MainActivity? = null
        // v2.9.15 FIX: eliminado `val instance` que generaba un getter
        // getInstance() que chocaba con fun getInstance() (JVM signature clash).
        // Ahora solo hay una forma de acceder: getInstance().
        fun getInstance(): MainActivity? = INSTANCE
        // v2.9.33 CORONACIÓN: request code del diálogo RoleManager.ROLE_HOME.
        private const val REQ_HOME_ROLE = 4733
        // v14.60 · §2 LA DESINSTALACIÓN DE VERDAD — request code del
        // flujo OFICIAL de desinstalación (ACTION_DELETE con
        // EXTRA_RETURN_RESULT vía startActivityForResult: el diálogo
        // del sistema se abre AL FRENTE y su resultado vuelve aquí,
        // para refrescar el cajón aunque el OEM no dispare broadcast.
        private const val REQ_DESINSTALAR = 4734
        /// v14.63 · EL ESCUDO DE RED — el consentimiento de la VPN.
        private const val REQ_ESCUDO_VPN = 4735
    }

    // v5.2.0 (LA DEMOLICIÓN): registerPeajeAxeCallback ELIMINADO junto a
    // DopamineFadeService. La contabilidad del peaje que antes llegaba por
    // callback nativo (overlay de expiración del Escudo) ahora la hace
    // PeajeScreen al detectar la alarma (isAlarmFired) — mismo camino para
    // el 100 % de los usuarios, sin accesibilidad de por medio.

    private val SECURE_CHANNEL = "com.fuego.launcher/secure_settings"
    private val SCREEN_EVENTS_CHANNEL = "com.fuego.launcher/screen_events"
    private val AUDIO_CHANNEL = "com.fuego.launcher/audio"
    // v1.5.0: canal del Dopamine Fade (overlay sobre apps externas).
    private val DOPAMINE_CHANNEL = "com.fuego.launcher/dopamine"
    // v1.5.0: canal del Anti-Time Travel (check NTP).
    private val NTP_CHANNEL = "com.fuego.launcher/ntp"
    // v1.5.0: canal de permisos (verificar SYSTEM_ALERT_WINDOW + Accessibility).
    private val PERMISSIONS_CHANNEL = "com.fuego.launcher/permissions"

    // v14.52 · EL SILENCIO QUE RESPETA — el filtro de interrupción que
    // el usuario tenía antes de que el monje callase la casa (para
    // restaurarlo al salir, en vez de forzar ALL).
    private var savedInterruptionFilter: Int? = null

    // v17.9.0 · EL SILENCIO HUÉRFANO, CURADO (auditoría FASE 5):
    // si el proceso muere en plena sesión del monje, la vista web
    // nunca se desmonta y NADIE llama dnd("1") — el DND quedaba
    // encendido para siempre y el filtro original se perdía (la
    // variable de arriba era volátil). HOY el filtro y la bandera
    // viajan a disco: al arrancar de nuevo sin sesión viva, la
    // restauración desarma el silencio huérfano.
    private val dndPrefs by lazy {
        getSharedPreferences("fuego_dnd", MODE_PRIVATE)
    }
    private fun dndSalvarFiltro(filtro: Int) {
        try {
            dndPrefs.edit()
                .putInt("saved_filter", filtro)
                .putBoolean("ours", true)
                .apply()
        } catch (e: Exception) {}
    }
    private fun dndLimpiarMemoria() {
        try {
            dndPrefs.edit().clear().apply()
        } catch (e: Exception) {}
    }
    private fun dndFiltroSalvado(): Int? =
        if (dndPrefs.getBoolean("ours", false))
            dndPrefs.getInt("saved_filter", -1).takeIf { it >= 0 }
        else null
    // v1.5.0: canal de la cola offline (WorkManager trigger).
    private val SYNC_QUEUE_CHANNEL = "com.fuego.launcher/sync_queue"
    // v1.7.0: canal del AlarmManager para expulsión del peaje.
    // v4.1.0: también lleva la alarma NATIVA del PASE MINDFUL
    // (schedulePassAlarm / cancelPassAlarm, requestCode 7779).
    private val PEAJE_ALARM_CHANNEL = "com.fuego.launcher/peaje_alarm"
    // v4.3.0 (FASE BLINDAJE): canal del NOTARIO — auditoría diaria de
    // fugas vía UsageStatsManager (AGREGADOS diarios: sobreviven semanas
    // aunque maten el proceso; los EVENTOS solo duran "unos pocos días"
    // según los docs oficiales — por eso NO usamos queryEvents).
    // El móvil es el único testigo del tiempo real sin uso.
    private val NOTARIO_CHANNEL = "com.fuego.launcher/notario"
    // v1.7.0: canal para reducir brillo de pantalla (Dopamine Fade legal).
    private val BRIGHTNESS_CHANNEL = "com.fuego.launcher/brightness"
    // v6.9.24: el canal del Navegante (nombre EXACTO de v6.9.23 EL RUMBO).
    private val NAVEGANTE_CHANNEL = "com.fuego.launcher/navegante"
    // v10.0.0 (EL NAVEGANTE): el canal de la CASA VIVA — Dart registra
    // la URL del servidor (la carta flotante .85 y el Navegante la leen).
    private val CASA_CHANNEL = "com.fuego.launcher/casa"
    // v2.3.0: canal para vibración nativa con patrón (HapticService).
    private val HAPTIC_CHANNEL = "com.fuego.launcher/haptic"
    // v2.7.4: canal para detección de juegos.
    private val GAMES_CHANNEL = "com.fuego.launcher/games"
    // v6.9.12 (EL CATÁLOGO COMPLETO): canal para detección de
    // distracciones — navegadores (curados + el POR DEFECTO del
    // usuario) y apps que se declaran SOCIAL/VIDEO (DistractorDetector).
    private val DISTRACTORS_CHANNEL = "com.fuego.launcher/distractors"
    // v6.9.12 (LA JUSTICIA DE LA LIGA): canal del LIBRO DEL GUARDIÁN —
    // isAlive / isBatteryExempt / ledgerMinutes / dayCoverage /
    // requestBatteryWhitelist. El Testigo (WitnessService) pregunta
    // por aquí: sin latidos del guardián no hay día testificado.
    private val GUARDIAN_CHANNEL = "com.fuego.launcher/guardian"
    // v4.9.0 (LA ASCENSIÓN): canal para compartir LA SEMANA EN EL
    // FUEGO — RepaintBoundary→PNG→FileProvider→ACTION_SEND (patrón
    // de la casa: cero plugins Flutter, cero peso extra al APK).
    private val SHARE_CHANNEL = "com.fuego.launcher/share"
    // v1.7.0: flag que indica si la alarma del peaje ya disparó.
    @Volatile private var peajeAlarmFired: Boolean = false
    // v4.4.0 (GUARDIA 2.0): petición de pase desde la PUERTA nativa
    // (LockoutActivity en modo wall — motor sin accesibilidad).
    @Volatile private var passWallMinutes: Int = 0
    @Volatile private var passWallPkg: String = ""
    @Volatile private var passWallRequest: Boolean = false

    // v4.7.0 — MOTOR RPE: el usuario resistió en la puerta del muro
    // («VOLVER AL FUEGO · GRATIS»). Flutter lo consume al volver.
    @Volatile private var wallResisted: Boolean = false
    // v6.9.24 (LA LEY ANTIFARMO): el enemigo de la batalla — viaja con
    // WALL_RESISTED para el conteo honesto por paquete.
    @Volatile private var wallResistedPkg: String = ""
    // v1.7.0: PendingIntent de la alarma del peaje.
    private var peajeAlarmIntent: android.app.PendingIntent? = null
    // v4.1.0: alarma nativa del PASE MINDFUL (requestCode 7779, distinta del peaje).
    private var passAlarmIntent: android.app.PendingIntent? = null
    // v1.7.0: AlarmManager.
    private var alarmManager: android.app.AlarmManager? = null

    // Stream sink para enviar eventos a Flutter.
    private var eventSink: EventChannel.EventSink? = null

    // v1.4.0: Dopamine Fade — audio.
    private var savedMusicVolume: Int = -1   // -1 = no capturado aún
    private var audioManager: AudioManager? = null

    // BroadcastReceiver para eventos de pantalla.
    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (eventSink == null) return
            val timestamp = System.currentTimeMillis()
            when (intent?.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    // Pantalla apagada: enviar timestamp.
                    val eventData = hashMapOf(
                        "event" to "screen_off",
                        "timestamp" to timestamp,
                        // v14.54 · doble reloj: elapsedRealtime es
                        // inmune a cambios de hora del usuario (la
                        // ley de la hora no se falsifica adelantando
                        // el reloj).
                        "elapsed" to android.os.SystemClock.elapsedRealtime()
                    )
                    runOnUiThread {
                        eventSink?.success(eventData)
                    }
                }
                Intent.ACTION_SCREEN_ON -> {
                    // v14.54 · LA PANTALLA QUE ENCIENDE SIN
                    // DESBLOQUEAR (un vistazo a la hora): el tramo
                    // cerrado también fue tiempo sin desbloquear —
                    // Dart lo suma al acumulador.
                    val eventData = hashMapOf(
                        "event" to "screen_on",
                        "timestamp" to timestamp,
                        "elapsed" to android.os.SystemClock.elapsedRealtime()
                    )
                    runOnUiThread {
                        eventSink?.success(eventData)
                    }
                }
                Intent.ACTION_USER_PRESENT -> {
                    // Usuario desbloqueó: enviar timestamp.
                    val eventData = hashMapOf(
                        "event" to "user_present",
                        "timestamp" to timestamp,
                        "elapsed" to android.os.SystemClock.elapsedRealtime()
                    )
                    runOnUiThread {
                        eventSink?.success(eventData)
                    }
                }
            }
        }
    }

    // v13.5 · EL TECLADO QUE NO ROMPE — el canal que lleva la altura
    // real del IME a Dart (y de ahí a la casa como --fuego-teclado).
    private var canalTeclado: io.flutter.plugin.common.MethodChannel? = null
    // v14.46 · el canal del VOLVER de la carta (ver arriba).
    private var canalVolver: io.flutter.plugin.common.MethodChannel? = null
    // v14.64 · EL CANAL DEL CAJÓN — la carta-guía (0 pases) trae a la
    // casa al frente pidiendo el cajón abierto: el peaje del cuarto
    // intento nace de ese gesto consciente.
    private var canalCajon: io.flutter.plugin.common.MethodChannel? = null
    // v14.56 · el canal del jardín de apps (des)instalaciones reales.
    private var canalPaquetes: io.flutter.plugin.common.MethodChannel? = null
    private var ultimoIme = -1
    private var ultimoSat = -1

    // ═══ FASE 4 · LA CASA NATIVA ABRE PANTALLAS REALES ═════════════
    // La HomeActivity nativa (el launcher) viaja a las pantallas del
    // motor por SU RUTA: el extra "fuego.ruta" (+ "fuego.app"/"fuego.pkg")
    // llega en el Intent y este canal (fuego/ruta) lo entrega al
    // Navigator de Dart. Si el motor aún no nació, la ruta espera a
    // configureFlutterEngine (cero rutas perdidas).
    private var canalRuta: io.flutter.plugin.common.MethodChannel? = null
    private var rutaPendiente: String? = null
    private var rutaPendienteParams: Map<String, String> = emptyMap()

    // v13.12.0 · EL CIELO LIMPIO — la home del Director sin borde
    // (batería, wifi, reloj: ADIÓS ahí). El resto de pantallas lo
    // mantienen. Y el SAT CONGELADO: al esconder la barra el inset
    // colapsa a 0 — las demás pantallas siguen naciendo bajo su
    // cielo (la altura real capturada), sin un solo salto.
    private var bordeOculto = false
    private var satReal = 0

    /// v14.56 · EL VIGÍA DEL JARDÍN DE APPS — el receptor OFICIAL de
    /// paquetes: cuando Android desinstala (o instala/cambia) de
    /// verdad, la casa lo sabe AL INSTANTE y refresca el cajón. Si
    /// el usuario CANCELÓ el diálogo del sistema, no hay broadcast:
    /// la app SIGUE en el cajón (jamás «parece» desinstalada).
    private val receptorPaquetes = object : android.content.BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            try {
                canalPaquetes?.invokeMethod("cambio", intent.data?.schemeSpecificPart ?: "")
            } catch (_: Exception) {}
        }
    }

    /// FASE 4 · LA RUTA DEL INTENT — la casa nativa pide una pantalla real:
    /// "fuego.ruta" (ajustes · liga · tribu · ranking · peaje · monje ·
    /// forja · rescate · permisos · onboarding) + "fuego.app"/"fuego.pkg"
    /// (los parámetros del peaje: nombre y paquete del enemigo).
    private fun leerRutaDelIntent(intent: Intent?) {
        val ruta = intent?.getStringExtra("fuego.ruta") ?: return
        rutaPendiente = ruta
        val params = mutableMapOf<String, String>()
        intent.getStringExtra("fuego.app")?.let { params["app"] = it }
        intent.getStringExtra("fuego.pkg")?.let { params["pkg"] = it }
        rutaPendienteParams = params
        Log.i("Fuego/Ruta", "la casa nativa pide: $ruta $params")
    }

    /// FASE 4 · LA ENTREGA — el canal vive y la ruta espera: se invoca
    /// "abrir" con {ruta, ...params} y el Navigator de Dart viste la
    /// pantalla REAL. Se limpia tras la entrega (una ruta, un vuelo).
    private fun entregarRutaSiPendiente() {
        val ruta = rutaPendiente ?: return
        val canal = canalRuta ?: return
        try {
            val args = mutableMapOf<String, Any>("ruta" to ruta)
            rutaPendienteParams.forEach { (k, v) -> args[k] = v }
            canal.invokeMethod("abrir", args)
            rutaPendiente = null
            rutaPendienteParams = emptyMap()
        } catch (e: Exception) {
            Log.w("Fuego/Ruta", "la ruta no voló aún: ${e.message}")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // FASE 4 · LA RUTA QUE VIENE DE LA CASA NATIVA: se lee ANTES de
        // que el motor respire (configureFlutterEngine la entregará).
        leerRutaDelIntent(intent)
        // v14.56 · el vigía nace con la actividad (fuente oficial de
        /// verdad del PackageManager — cero sondeos).
        try {
            val f = IntentFilter().apply {
                addAction(Intent.ACTION_PACKAGE_REMOVED)
                addAction(Intent.ACTION_PACKAGE_FULLY_REMOVED)
                addAction(Intent.ACTION_PACKAGE_ADDED)
                addAction(Intent.ACTION_PACKAGE_CHANGED)
                addDataScheme("package")
            }
            if (android.os.Build.VERSION.SDK_INT >= 33) {
                registerReceiver(receptorPaquetes, f,
                    android.content.Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(receptorPaquetes, f)
            }
        } catch (_: Exception) {}
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        // v13.12 · EL BORDE QUE VUELVE — el sistema puede despertar la
        // barra por su cuenta (panel de notificaciones, diálogo): si
        // la casa pidió cielo limpio, se limpia otra vez al volver.
        if (hasFocus && bordeOculto) {
            try {
                androidx.core.view.WindowCompat.getInsetsController(window, window.decorView)
                    .hide(androidx.core.view.WindowInsetsCompat.Type.statusBars())
            } catch (_: Exception) {}
        }
        // v14.56 · LA BARRA DE NAVEGACIÓN, IGUAL — al recuperar el
        // foco, el modo inmersivo se re-afirma (persisTE, no se
        // aplica una sola vez).
        if (hasFocus) ocultarBarraNavegacion()
    }

    /// v14.56 · EL OCULTAMIENTO OFICIAL, CENTRALIZADO —
    /// WindowInsetsController + BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE:
    /// el gesto del sistema sigue trayendo la barra un instante
    /// (accesibilidad respetada), pero la casa recupera su cristal.
    fun ocultarBarraNavegacion() {
        try {
            val decor = window.decorView
            androidx.core.view.WindowCompat.getInsetsController(window, decor).apply {
                systemBarsBehavior =
                    androidx.core.view.WindowInsetsControllerCompat
                        .BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                hide(androidx.core.view.WindowInsetsCompat.Type.navigationBars())
            }
        } catch (_: Exception) {}
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // v13 · LA CASA SIN BOTONES — orden del Director: en el launcher
        // los botones de navegación del sistema SE QUITAN (todo el
        // cristal para la casa; con swipe vuelven un instante).
        // v14.56 · Y PERSISTEN — se ocultan de nuevo en cada aplicación
        // de insets y en cada foco de ventana (Android puede volver a
        // mostrarlas: IME, foco, OEM): el modo inmersivo ya no se
        // aplica una sola vez, VIVE. Gestos del sistema intactos.
        try {
            val decor = window.decorView
            androidx.core.view.WindowCompat.setDecorFitsSystemWindows(window, false)
            ocultarBarraNavegacion()
            decor.setOnApplyWindowInsetsListener { v, ins ->
                // v13.4 · EL CRISTAL DE VERDAD — nada de acolchado: los
                // insets fluyen a Flutter (SafeArea real) y al canon
                // (--fuego-sat). La app se ve detrás del wifi y la batería,
                // como en las demás apps del móvil. Orden del Director.
                v.setPadding(0, 0, 0, 0)
                // v13.5 · LA ALTURA DEL TECLADO, CON SU ANIMACIÓN — con
                // adjustNothing la ventana no se mueve; el IME reporta
                // sus insets aquí (Android 11+ dispara por cada frame de
                // la animación: la casa sube EN SINCRONÍA con el teclado).
                try {
                    val imeH = androidx.core.view.ViewCompat
                        .getRootWindowInsets(v)
                        ?.getInsets(androidx.core.view.WindowInsetsCompat.Type.ime())
                        ?.bottom ?: 0
                    if (imeH != ultimoIme && canalTeclado != null) {
                        ultimoIme = imeH
                        canalTeclado?.invokeMethod("altura", imeH)
                    }
                } catch (_: Exception) {}
                // v13.8.0 · EL CIELO DE VERDAD — la barra de estado
                // (wifi, hora, batería) reporta su altura real: las
                // pantallas nacen debajo, nunca detrás.
                try {
                    val satH = androidx.core.view.ViewCompat
                        .getRootWindowInsets(v)
                        ?.getInsets(androidx.core.view.WindowInsetsCompat.Type.statusBars())
                        ?.top ?: 0
                    // v13.10 · LA CARRERA DEL CIELO — solo cuenta como
                    // enviado cuando el canal EXISTE: antes, el primer
                    // disparo llegaba sin canal, marcaba ultimoSat y el
                    // sat real jamás viajaba a la casa (--fuego-sat = 0,
                    // el cajón escondido tras el reloj).
                    if (satH > 0) satReal = satH
                    // v13.14 · EL SAT DE VERDAD — sin congelar: cuando la
                    // barra se esconde, el cielo viaja a 0 y TODA la
                    // casa sube a su posición de antes (full bleed, como
                    // el Director la ama). La altura real se guarda para
                    // el re-empujón al volver la barra.
                    if (satH != ultimoSat && canalTeclado != null) {
                        ultimoSat = satH
                        canalTeclado?.invokeMethod("sat", satH)
                    }
                    // v14.56 · LA BARRA QUE ASOMA, VUELVE A SU ESCONDITE —
                    // cada aplicación de insets re-afirma el modo inmersivo.
                    try {
                        val navVisible = androidx.core.view.ViewCompat
                            .getRootWindowInsets(v)
                            ?.isVisible(
                                androidx.core.view.WindowInsetsCompat.Type.navigationBars()
                            ) == true
                        if (navVisible) ocultarBarraNavegacion()
                    } catch (_: Exception) {}
                } catch (_: Exception) {}
                ins
            }
            // El canal nace con el motor: la casa escucha desde Dart.
            canalTeclado = io.flutter.plugin.common.MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, "fuego/teclado"
            )
            // v14.56 · EL CANAL DEL JARDÍN — los cambios de paquetes
            // (desinstalaciones e instalaciones REALES) viajan a la
            // casa al instante: el cajón se refresca de verdad.
            canalPaquetes = io.flutter.plugin.common.MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, "fuego/paquetes"
            )
            // v14.46 · EL CANAL DEL VOLVER — la carta encoló su fuego
            // y trajo la casa al frente SIN pausarla: este canal
            // despierta el drenaje al instante (el vuelo del +N
            // nace en el momento, no en el próximo resume).
            canalVolver = io.flutter.plugin.common.MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, "fuego/volver"
            )
            // v14.64 · EL CANAL DEL CAJÓN (la carta-guía → la casa).
            canalCajon = io.flutter.plugin.common.MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, "fuego/cajon"
            )
            // ═══ FASE 4 · EL CANAL DE LAS RUTAS (casa nativa → pantallas):
            // ajustes · liga · tribu · ranking · peaje · monje · forja ·
            // rescate · permisos · onboarding — el Navigator de Dart viste
            // cada una. La ruta pendiente (leída en onCreate, cuando el
            // motor aún no existía) se entrega YA.
            canalRuta = io.flutter.plugin.common.MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, "fuego/ruta"
            )
            entregarRutaSiPendiente()
            // v13.10 · el cielo se reparte AHORA: la primera ronda de
            // insets pudo llegar antes del canal — se re-pide.
            try {
                ultimoSat = -1
                ultimoIme = -1
                decor.requestApplyInsets()
            } catch (_: Exception) {}
        } catch (_: Exception) {}

        // ─── v13.4 · LA GALERÍA DE VERDAD ─────────────────────────────
        // El input file del WebView delega en el embedder: ACTION_GET_CONTENT
        // + onActivityResult con el grant de lectura. La foto motivadora,
        // el escudo de la tribu y el fondo de tarjeta vuelven a subir.
        try { registrarCanalGaleria(flutterEngine) } catch (_: Exception) {}

        // v6.3.0 (AUDITORÍA · PERSISTENCIA DEL MURO): anclar el contexto
        // de app para que FireState persista enemigas/pase con cada
        // escritura (sobrevive a reboots y actualizaciones junto al
        // restore de MuroService.onCreate).
        FireState.attach(this)

        // ─── v10.0.0 (EL NAVEGANTE) · LA CASA VIVA ──────────────────────
        // El servidor de la casa es un singleton global en Dart; cuando
        // arranca, registra aquí su URL. LA CARTA FLOTANTE .85 y el
        // NAVEGANTE cargan sus páginas desde esta dirección.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CASA_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "registerUrl" -> {
                        val u = call.argument<String>("url") ?: ""
                        if (u.isNotEmpty()) {
                            CasaViva.url = u
                            android.util.Log.i("Fuego/Casa", "casa viva servida en $u")
                        }
                        result.success(true)
                    }
                    // Las CATEGORÍAS de Google Play de las apps del
                    // teléfono (ApplicationInfo.category) — el cajón
                    // las usa para vestir cada app con SU mundo.
                    "appCategories" -> {
                        try {
                            val map = HashMap<String, Int>()
                            val pm = packageManager
                            val base = android.content.Intent(
                                android.content.Intent.ACTION_MAIN, null
                            ).addCategory(android.content.Intent.CATEGORY_LAUNCHER)
                            for (ri in pm.queryIntentActivities(base, 0)) {
                                try {
                                    val ai = pm.getApplicationInfo(
                                        ri.activityInfo.packageName, 0
                                    )
                                    if (android.os.Build.VERSION.SDK_INT >= 26) {
                                        map[ri.activityInfo.packageName] = ai.category
                                    }
                                } catch (_: Exception) {}
                            }
                            result.success(map)
                        } catch (e: Exception) {
                            result.error("CAT_ERROR", e.message, null)
                        }
                    }
                    // v13.12.0 · EL CIELO LIMPIO — orden del Director:
                    // en la HOMESCREEN el borde del sistema se esconde;
                    // en todas las demás se muestra. Desliza desde
                    // arriba y la barra vuelve UN INSTANTE (comporta-
                    // miento transitorio ya declarado en el arranque).
                    // ─────────────────────────────────────────────
                    // ─────────────────────────────────────────────
                    // v14.39 · LA NOTIFICACIÓN DEL FUEGO (SIMULACIÓN)
                    // vive YA como EL RITUAL en el lado Dart (punto de
                    // sangre + cinemática + vuelo): este caso nativo
                    // murió con su notificación de Android.
                    // ─────────────────────────────────────────────
"borde" -> {
                        val visible = call.argument<Boolean>("visible") ?: true
                        bordeOculto = !visible
                        try {
                            val ctl = androidx.core.view.WindowCompat
                                .getInsetsController(window, window.decorView)
                            if (visible) ctl.show(
                                androidx.core.view.WindowInsetsCompat.Type.statusBars())
                            else ctl.hide(
                                androidx.core.view.WindowInsetsCompat.Type.statusBars())
                        } catch (_: Exception) {}
                        // al volver la barra, su cielo viaja YA (sin
                        // esperar al insets): ninguna pantalla salta
                        if (visible && canalTeclado != null && satReal > 0) {
                            ultimoSat = satReal
                            canalTeclado?.invokeMethod("sat", satReal)
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // v5.1.0 (ATARDECER DIGITAL): ¿murió el proceso a mitad de un
        // atardecer? El volumen del sistema es estado GLOBAL — si un
        // fade quedó huérfano, devolverlo ANTES de nada. Cero casos
        // de «el móvil quedó mudo» (misma defensa que la era v4.6.0,
        // ahora independiente de accesibilidad).
        AtardecerOverlay.recoverOrphanVolume(this)



        // ─── MethodChannel: escala de grises ───────────────────────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasWriteSecureSettings" -> {
                        result.success(checkSecureSettingsPermission())
                    }
                    "setGrayscale" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        try {
                            val cr = applicationContext.contentResolver
                            if (enabled) {
                                Settings.Secure.putInt(cr, "accessibility_display_daltonizer_enabled", 1)
                                Settings.Secure.putInt(cr, "accessibility_display_daltonizer", 0)
                            } else {
                                Settings.Secure.putInt(cr, "accessibility_display_daltonizer_enabled", 0)
                            }
                            // v14.48 · LA VERDAD LEÍDA — no basta con que
                            // putInt no reviente: se RE-LEE el ajuste y se
                            // devuelve si de verdad vive (0=monocromático).
                            val vive = !enabled || (
                                Settings.Secure.getInt(cr, "accessibility_display_daltonizer_enabled", 0) == 1 &&
                                Settings.Secure.getInt(cr, "accessibility_display_daltonizer", -1) == 0)
                            result.success(vive)
                        } catch (e: SecurityException) {
                            result.error("PERMISSION_DENIED",
                                "WRITE_SECURE_SETTINGS no concedido. Ejecuta:\n" +
                                "adb shell pm grant com.fuego.launcher " +
                                "android.permission.WRITE_SECURE_SETTINGS", null)
                        } catch (e: Exception) {
                            result.error("UNKNOWN_ERROR", e.message, null)
                        }
                    }
                    "setSaturation" -> {
                        val value = call.argument<Double>("value") ?: 1.0
                        try {
                            val cr = applicationContext.contentResolver
                            if (value <= 0.0) {
                                Settings.Secure.putInt(cr, "accessibility_display_daltonizer_enabled", 1)
                                Settings.Secure.putInt(cr, "accessibility_display_daltonizer", 0)
                            } else {
                                Settings.Secure.putInt(cr, "accessibility_display_daltonizer_enabled", 0)
                            }
                            result.success(true)
                        } catch (e: SecurityException) {
                            result.error("PERMISSION_DENIED",
                                "WRITE_SECURE_SETTINGS no concedido.", null)
                        } catch (e: Exception) {
                            result.error("UNKNOWN_ERROR", e.message, null)
                        }
                    }
                    "openColorCorrection" -> {
                        // v14.48 · LA PUERTA DE ANDROID — sin ordenador y
                        // sin permiso: el ajuste de CORRECCIÓN DE COLOR del
                        // sistema, a un toque (grayscale en 3 toques).
                        try {
                            val intent = android.content.Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            applicationContext.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("NO_ABRE", e.message, null)
                        }
                    }
                    "openColorCorrection" -> {
                        // v14.48 · LA PUERTA DE ANDROID — sin ordenador y
                        // sin permiso: el ajuste de CORRECCIÓN DE COLOR del
                        // sistema, a un toque (grayscale en 3 toques).
                        try {
                            val intent = android.content.Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            applicationContext.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("NO_ABRE", e.message, null)
                        }
                    }
                    "openAndroidSettings" -> {
                        try {
                            val intent = android.content.Intent(android.provider.Settings.ACTION_SETTINGS).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            applicationContext.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("UNKNOWN_ERROR", e.message, null)
                        }
                    }
                    "openLauncherSettings" -> {
                        try {
                            val intent = android.content.Intent(android.provider.Settings.ACTION_HOME_SETTINGS).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            applicationContext.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("UNKNOWN_ERROR", e.message, null)
                        }
                    }
                    "openColorCorrectionSettings" -> {
                        try {
                            val intent = android.content.Intent("android.settings.ACCESSIBILITY_DETAILS_SETTINGS").apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            applicationContext.startActivity(intent)
                            result.success(true)
                        } catch (e: android.content.ActivityNotFoundException) {
                            try {
                                val intent = android.content.Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                    addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                applicationContext.startActivity(intent)
                                result.success(true)
                            } catch (e2: Exception) {
                                result.error("UNKNOWN_ERROR", e2.message, null)
                            }
                        } catch (e: Exception) {
                            result.error("UNKNOWN_ERROR", e.message, null)
                        }
                    }
                    "isCameraInForeground" -> {
                        try {
                            val am = getSystemService(ACTIVITY_SERVICE) as android.app.ActivityManager
                            result.success(false)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "openUrlWithChooser" -> {
                        val url = call.argument<String>("url") ?: ""
                        try {
                            val intent = android.content.Intent(android.content.Intent.ACTION_VIEW).apply {
                                data = android.net.Uri.parse(url)
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            val chooser = android.content.Intent.createChooser(intent, "Abrir con").apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            applicationContext.startActivity(chooser)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("UNKNOWN_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: audio (v1.4.0 — Dopamine Fade) ───────
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startFade" -> {
                        // Captura el volumen actual de STREAM_MUSIC.
                        try {
                            val am = audioManager ?: (getSystemService(AUDIO_SERVICE) as AudioManager).also {
                                audioManager = it
                            }
                            savedMusicVolume = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", e.message, null)
                        }
                    }
                    "setFadeProgress" -> {
                        // progress 0.0 = volumen original, 1.0 = silencio.
                        val progress = (call.argument<Double>("progress") ?: 0.0)
                            .coerceIn(0.0, 1.0)
                        try {
                            val am = audioManager ?: (getSystemService(AUDIO_SERVICE) as AudioManager).also {
                                audioManager = it
                            }
                            // Si todavía no se capturó el volumen, capturarlo ahora.
                            if (savedMusicVolume < 0) {
                                savedMusicVolume = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                            }
                            val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                            // El volumen objetivo baja linealmente de savedMusicVolume a 0.
                            val targetVol = (savedMusicVolume * (1.0 - progress)).toInt()
                                .coerceIn(0, maxVol)
                            am.setStreamVolume(
                                AudioManager.STREAM_MUSIC,
                                targetVol,
                                0
                            )
                            result.success(true)
                        } catch (e: SecurityException) {
                            result.error("AUDIO_PERMISSION", e.message, null)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", e.message, null)
                        }
                    }
                    "restore" -> {
                        // Restaurar el volumen original capturado.
                        try {
                            val am = audioManager ?: (getSystemService(AUDIO_SERVICE) as AudioManager).also {
                                audioManager = it
                            }
                            if (savedMusicVolume >= 0) {
                                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                                val restored = savedMusicVolume.coerceAtMost(maxVol)
                                am.setStreamVolume(
                                    AudioManager.STREAM_MUSIC,
                                    restored,
                                    0
                                )
                                savedMusicVolume = -1
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("AUDIO_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: dopamine (v1.5.0 — Overlay sobre apps externas) ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOPAMINE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // v2.8.1: arrancar el guardián como foreground service.
                    // v5.2.0: DopamineFadeService DEMUELTO — «startService»
                    // ahora asegura EL MURO (idempotente: si ya vive, no-op).
                    // Dart lo sigue llamando desde FireService.init() y desde
                    // Ajustes («Reiniciar servicio»): mismo contrato, mejor
                    // dueño. HyperOS ya no tiene nada que desvincular.
                    "startService" -> {
                        try {
                            MuroService.start(this)
                            Log.i("Fuego/MainActivity", "MuroService asegurado (startService v5.2.0)")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("Fuego/MainActivity", "Error arrancando MuroService: ${e.message}")
                            result.error("SERVICE_ERROR", e.message, null)
                        }
                    }
                    "startFade" -> {
                        // v5.1.0 (ATARDECER DIGITAL): el fade YA NO vive
                        // en el AccessibilityService — vivía MUERTO para
                        // los usuarios de GUARDIA 2.0 (instance() == null
                        // sin accesibilidad → la llamada caía al vacío).
                        // Ahora: motor propio, precioso y accesible al
                        // 100 % de los usuarios. El cielo anochece sobre
                        // la app enemiga durante los últimos 30 s del pase.
                        AtardecerOverlay.begin(this, 30, AtardecerOverlay.MODE_FULL)
                        result.success(true)
                    }
                    "setFadeProgress" -> {
                        // v5.1.0: el progreso lo anima el ValueAnimator
                        // nativo del Atardecer (60 fps suaves). El valor
                        // de Dart se acepta por compatibilidad y se ignora
                        // — llamarlo cada segundo causaría saltos visibles
                        // (lección v2.3.0, sigue en pie).
                        result.success(true)
                    }
                    "restore" -> {
                        // Retirar el cielo + devolver el volumen.
                        // v6.8.0: cierre INTELIGENTE — si el velo está en
                        // hold (negro del fundido tras el vencimiento),
                        // el retiro es el fundido de vuelta en casa; si
                        // es una cancelación a mitad de atardecer, el
                        // end() instantáneo de siempre.
                        AtardecerOverlay.smartEnd(this)
                        result.success(true)
                    }
                    "forceExpulsion" -> {
                        // v6.8.0 (EL INTERCEPTOR): expulsión PILOTO-PiP con
                        // candado. El camino de siempre (traer la casa al
                        // frente a secas) dejaba vivo el vídeo flotante de
                        // YouTube y no avisaba al atardecer: ahora TODO pasa
                        // por FuegoPip.expelOnExpiry — velo negro de por
                        // medio, PiP destruido, kill al final. Si la alarma
                        // nativa o la purga del Muro llegaron primero: no-op.
                        try {
                            val candidates = mutableSetOf<String>()
                            val pkg = call.argument<String>("appPackage")
                            if (!pkg.isNullOrEmpty()) candidates.add(pkg)
                            candidates.addAll(FireState.snapshotEnemies())
                            FuegoPip.expelOnExpiry(this, candidates)
                        } catch (e: Exception) {
                            Log.w("Fuego/MainActivity", "forceExpulsion: ${e.message}")
                        }
                        result.success(true)
                    }
                    // v1.9.5 BUG 2: recibir la lista de paquetes bloqueados desde Flutter.
                    // Llamado desde AudioFadeService.setBlockedPackages() en Dart.
                    // v15.9.2 · LA TREGUA: Dart avisa al nativo.
                    "setTregua" -> {
                        FireState.setTregua(call.argument<Boolean>("on") ?: false)
                        result.success(true)
                    }
                    "setBlockedPackages" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        // v5.2.0: sin instance() — el estado es de FireState.
                        FireState.setBlockedPackages(packages.toSet())
                        result.success(true)
                    }
                    // v2.7.0: establecer apps restringidas (pase requerido).
                    "setRestrictedApps" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        // v5.2.0: estado en FireState (antes companion del Escudo).
                        FireState.setRestrictedApps(packages.toSet())
                        result.success(true)
                    }
                    // v2.7.0: establecer apps bloqueadas (no entrar nunca).
                    "setFullyBlockedApps" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        FireState.setFullyBlockedApps(packages.toSet())
                        result.success(true)
                    }
                    // v2.7.0: establecer pase activo.
                    "setActivePass" -> {
                        val pkg = call.argument<String>("package")
                        FireState.setActivePass(pkg)
                        result.success(true)
                    }
                    // v2.7.0: establecer pases disponibles.
                    "setPassesAvailable" -> {
                        // v16.1.2 (adversarial H9): un count nulo ya NO
                        // re-pone el bolsillo a 3 — conserva el vivo.
                        val count = call.argument<Int>("count")
                            ?: FireState.passesAvailable
                        FireState.setPassesAvailable(count)
                        // v6.9.25: espejo hacia el FireState del trasplante
                        // (e1.l.g) — el gate del Navegante real lee de ahí.
                        NaveganteBridge.setPassesAvailable(count)
                        result.success(true)
                    }
                    // v2.7.2: activar/desactivar modo peaje.
                    "setPeajeMode" -> {
                        val active = call.argument<Boolean>("active") ?: false
                        FireState.setPeajeMode(active)
                        result.success(true)
                    }
                    // v2.8.4: PASE UNIVERSAL — activar/desactivar pase para TODAS las apps.
                    "setPassActive" -> {
                        val active = call.argument<Boolean>("active") ?: false
                        // v14.63 · EL ALCANCE — las OPCIONES PERMITIDAS del
                        // pase (la orden del Director): ausente = universal
                        // (el modo histórico) o re-arme del alcance vivo.
                        val allowedApps: List<String>? =
                            call.argument<List<Any>>("allowedApps")
                                ?.mapNotNull { it?.toString() }
                        // v4.1.0: expiración opcional (fin del bug del pase
                        // infinito tras reiniciar con pase a medias).
                        // Number: epoch-ms llega como Long (no cabe en Int32).
                        var expiryMs = (call.argument<Number>("expiryMs")?.toLong()) ?: 0L
                        // v6.9.1 «EL REESCANEO» (EL PASE ZOMBI): si Dart pide
                        // un pase SIN expiración (el viejo canal no la enviaba),
                        // el tope se impone aquí — NUNCA más un pase válido
                        // para siempre ciega al muro. 20 min de margen
                        // sobrado para cualquier pase real (2-15 min); el
                        // Dart correcto siempre manda su expiry real y este
                        // guard jamás entra.
                        if (active && expiryMs <= 0L) {
                            expiryMs = System.currentTimeMillis() + 20 * 60 * 1000L
                            Log.w("Fuego/Muro", "setPassActive SIN expiración — tope de 20 min impuesto (v6.9.1, anti-zombi)")
                        }
                        FireState.setPassActive(
                            active, expiryMs,
                            allowedApps?.toSet()
                        )
                        // v6.9.25: espejo hacia el FireState del trasplante
                        // (e1.l.e) — que el gate VEA el pase que Dart concede.
                        NaveganteBridge.setPassActive(expiryMs, active)
                        result.success(true)
                    }
                    // v16.1.2 · DOPPELPASS: lectura de la VERDAD nativa
                    // del pase (vivo Y no vencido). Dart la consulta antes
                    // de ofrecer la selección de pases: si LA CARTA
                    // concedió en nativo con el proceso Dart muerto, el
                    // cajón debe ABRIR con el pase vivo — no cobrar otro.
                    "isPassActiveNative" -> {
                        result.success(FireState.isPassStillValid())
                    }
                    // v17.7 · LA CUENTA MONOTÓNICA DEL PASE (fin de la
                    // expulsión anticipada): ms que le quedan al pase
                    // según el reloj MONOTÓNICO del nativo. El timer de
                    // Dart lo consulta antes de expirar: si aquí queda
                    // tiempo, su vencimiento de pared era un salto de
                    // reloj — se re-arma con ESTA verdad. -1 = sin pase.
                    "passRemainingMs" -> {
                        val restante = try {
                            FireState.passRemainingMsMonotonic()
                        } catch (_: Exception) { -1L }
                        result.success(restante)
                    }
                    // v16.1.3 (H-04): lectura del modo peaje nativo — si
                    // attach() revivió un peaje FRESCO de disco, Dart ya
                    // no lo apaga al arrancar (el minuto pagado y su
                    // alarma siguen vivos aunque el proceso Dart haya muerto).
                    "isPeajeModeNative" -> {
                        result.success(FireState.isPeajeMode())
                    }
                    // v2.9.8: establecer la frase motivacional del usuario.
                    "setMotivationalPhrase" -> {
                        val phrase = call.argument<String>("phrase") ?: ""
                        FireState.setMotivationalPhrase(phrase)
                        result.success(true)
                    }
                    // v2.7.0: Nativo Primero — conceder pase Y abrir app.
                    // v2.8.4: usa setPassActiveStatic (universal) en vez de
                    // setActivePassStatic (per-app). El pase ahora cubre TODAS
                    // las apps restringidas, no solo la que se abre.
                    // v2.9.8: pasar expiryTimeMs para evitar bug de pase infinito.
                    "grantPassAndOpen" -> {
                        val pkg = call.argument<String>("package") ?: ""
                        // v4.1.0 FIX: sin "duration" (re-entrada con pase activo)
                        // se MANTIENE la expiración del pase en curso. Antes el
                        // default ?: 5 la pisaba con now+5min, desincronizando
                        // el timer de Dart del estado nativo.
                        val durationMinutes = call.argument<Int>("duration")
                        if (pkg.isEmpty()) {
                            result.error("PASS_ERROR", "Package vacío", null)
                            return@setMethodCallHandler
                        }
                        // v16.2.2 · F4.2 (P1-3, alcance del pase): un pase
                        // web:dominio vivo (alcance = 0 apps) NO abre apps
                        // enemigas — las escaleras Dart sólo miraban «pase
                        // activo» y este handler lanzaba sin comprobar el
                        // ALCANCE. El respaldo nativo decide ANTES de tocar
                        // estado o lanzar (la carta del Muro cubre después).
                        try {
                            if (!FireState.lanzamientoPermitido(pkg)) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                        } catch (_: Exception) {}
                        try {
                            // v4.1.0: expiración = now+duración en pase nuevo;
                            // la vigente si es re-entrada (duration==null).
                            val expiryTimeMs = if (durationMinutes != null) {
                                System.currentTimeMillis() + (durationMinutes * 60 * 1000L)
                            } else {
                                val current = FireState.currentPassExpiry()
                                if (current > System.currentTimeMillis()) current
                                else System.currentTimeMillis() + (5 * 60 * 1000L)
                            }
                            // v14.64 · EL PASE, UNIVERSAL OTRA VEZ (la
                            // orden del Director: «ese pase te vale para
                            // TODAS las apps restringidas») — el cajón y
                            // la carta flotante comparten ESTA misma ley:
                            // una sola concesión, una sola verdad. Si había
                            // un pase web:dominio vivo (alcance 0 apps),
                            // se despeja antes: sin herencias.
                            if (durationMinutes != null &&
                                FireState.peekPassActive()
                            ) {
                                try { FireState.setPassActive(false) } catch (_: Exception) {}
                            }
                            FireState.setPassActive(
                                true, expiryTimeMs, null
                            )
                            // v6.9.25: espejo al trasplante (el gate lo verá).
                            NaveganteBridge.setPassActive(expiryTimeMs, true)
                            // Pequeño delay para asegurar que las @Volatile estén publicadas.
                            Thread.sleep(0, 100_000) // 0.1ms
                            val launchIntent = packageManager.getLaunchIntentForPackage(pkg)
                            if (launchIntent != null) {
                                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(launchIntent)
                                Log.i("Fuego/Pass", "Pase universal activo + app abierta: $pkg (v4.1.0, expira en ${(expiryTimeMs - System.currentTimeMillis()) / 60000}min)")
                                result.success(true)
                            } else {
                                FireState.setPassActive(false)
                                result.error("LAUNCH_ERROR", "No se pudo abrir $pkg", null)
                            }
                        } catch (e: Exception) {
                            FireState.setPassActive(false)
                            result.error("PASS_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── v14.63 · MethodChannel: EL ESCUDO DE RED ────────────
        // v17.7 · LA EXCLUSIÓN REAL DE VPN (mandato §9): el servicio
        // VPN (EscudoVpnService) queda FUERA de la primera versión
        // publicable — su código vive en backup_vpn/ para una versión
        // futura y NO se compila. El canal SIGUE respondiendo (sin
        // excepciones por canales inexistentes) con la verdad honesta:
        // el escudo de red no está disponible en esta versión. La
        // gestión de DOMINIOS (DomainRules/EscudoEstado) sigue viva:
        // es el motor de los pases web del Navegante, no la VPN.
        canalEscudo = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fuego/escudo")
        canalEscudo!!.setMethodCallHandler { call, result ->
                when (call.method) {
                    "estado" -> {
                        result.success(mapOf(
                            // v17.7 · sin servicio VPN compilado:
                            // deshabilitado y sin vida — la verdad.
                            "habilitado" to false,
                            "vivo" to false,
                            "preparado" to false,
                            "disponible" to false,
                            "revocadoEn" to EscudoEstado.revocadoEn(this),
                            "dominios" to EscudoEstado.dominios(this).toList(),
                            "concesiones" to EscudoEstado.concesiones(this)
                                .mapKeys { it.key }
                        ))
                    }
                    "activar" -> {
                        // v17.7 · la exclusión honesta: nada se
                        // enciende, nada se promete. La UI lo entiende.
                        result.success("no-disponible")
                    }
                    "pedirPermiso" -> {
                        // v17.7 · sin VpnService no hay consentimiento
                        // que pedir — la UI lo entiende como «no ahora».
                        result.success(false)
                    }
                    "setDominios" -> {
                        val dominios = call.argument<List<Any>>("dominios")
                            ?.mapNotNull { it?.toString() } ?: emptyList()
                        EscudoEstado.setDominios(this, dominios)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── v16.1.1 · CANAL SHARE ÚNICO (cura de la regresión) ────
        // v15.19.3 registró AQUÍ un handler "shareText" y MÁS ABAJO
        // existía ya el "sharePng" (v4.9.0) SOBRE EL MISMO canal: el
        // último setMethodCallHandler GANA y "shareText" quedaba MUERTO
        // — el CTA «COMPARTIR DOPAMINE DETOX PHONE» recibía
        // notImplemented y el catch(_) lo tragaba en silencio.
        // SOLUCIÓN: un SOLO registro con AMBOS métodos (ver bloque
        // «MethodChannel: share» junto al resto de canales).

        // ─── MethodChannel: permisos (v1.5.0 — Permissions Gate) ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasOverlayPermission" -> {
                        result.success(android.provider.Settings.canDrawOverlays(applicationContext))
                    }
                    // ── v13.1.0 (LA CASA NATIVA) · LA CARTA AL MILISEGUNDO ──
                    // El Director: «no va bien el pase flotante como en
                    // la .10». La .10 vivía del Vigía (accesibilidad,
                    // detección 0 ms); sin él, la carta esperaba al sondeo
                    // (1-2 s). PERO: cuando el pase nace de LA PROPIA
                    // CASA (favorita, cajón, búsqueda), el launcher YA
                    // SABE qué app enemiga va a abrir — no hay nada que
                    // esperar. Este canal se lo dice al Muro en el acto:
                    // avistamientoVentana → guardEnemy → LA CARTA nace
                    // mientras la app enemiga todavía abre su ventana.
                    // (Los ataques por RECIENTES siguen en manos del
                    // Faro de 1 s: el techo físico de UsageStats.)
                    "avisarFuegoPendiente" -> {
                        // v14.65 · §7 · EL FUEGO QUE ESPERA: el usuario
                        // desbloqueó con horas completas ganadas pero NO
                        // volvió a la casa (quedó en otra app). Una
                        // notificación IMPORTANCE_LOW — silenciosa, sin
                        // heads-up, sin overlays: Google Play limpio —
                        // le dice que su recompensa vive. Al entrar, el
                        // vuelo la cobra delante de él (y onResume la
                        // cancela). En 13+ sin permiso concedido el
                        // sistema la calla solo (tour tarjeta 9 lo pide).
                        try {
                            val horas = call.argument<Int>("horas") ?: 0
                            val fuego = call.argument<Int>("fuego") ?: 0
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE)
                                    as android.app.NotificationManager
                            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                val ch = android.app.NotificationChannel(
                                    "fuego_espera", "Tu fuego espera",
                                    android.app.NotificationManager.IMPORTANCE_LOW
                                ).apply {
                                    description = "El fuego ganado espera en la casa"
                                    setShowBadge(false)
                                }
                                nm.createNotificationChannel(ch)
                            }
                            val abrir = android.app.PendingIntent.getActivity(
                                this, 4781,
                                Intent(this, MainActivity::class.java),
                                android.app.PendingIntent.FLAG_IMMUTABLE or
                                    android.app.PendingIntent.FLAG_UPDATE_CURRENT
                            )
                            val noti = android.app.Notification.Builder(this, "fuego_espera")
                                .setSmallIcon(android.R.drawable.ic_menu_view)
                                .setContentTitle("TU FUEGO ESPERA")
                                .setContentText(
                                    if (horas > 1) "+$fuego fuego por $horas horas sin móvil — toca para recogerlo"
                                    else "+$fuego fuego por tu hora sin móvil — toca para recogerlo"
                                )
                                .setContentIntent(abrir)
                                .setAutoCancel(true)
                                .setOnlyAlertOnce(true)
                                .build()
                            nm.notify(4781, noti)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "cancelarAvisoFuego" -> {
                        try {
                            val nm = getSystemService(Context.NOTIFICATION_SERVICE)
                                    as android.app.NotificationManager
                            nm.cancel(4781)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "estadoNotificaciones" -> {
                        // v14.65 · LA TARJETA 9 DEL TOUR (§3): la
                        // verdad del permiso — SDK y concesión — para
                        // que el CTA sólo viva donde hay algo que pedir.
                        val granted = if (android.os.Build.VERSION.SDK_INT >= 33) {
                            try {
                                checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                                        android.content.pm.PackageManager.PERMISSION_GRANTED
                            } catch (_: Exception) { true }
                        } else true
                        result.success(mapOf(
                            "sdk" to android.os.Build.VERSION.SDK_INT,
                            "granted" to granted
                        ))
                    }
                    "pedirNotificaciones" -> {
                        // v14.65 · La promesa del CTA: el diálogo del
                        // sistema (una vez; idempotente de facto). En
                        // 12- no hay nada que pedir: la app vive sin él.
                        if (android.os.Build.VERSION.SDK_INT >= 33) {
                            try {
                                val ya = checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) ==
                                        android.content.pm.PackageManager.PERMISSION_GRANTED
                                if (!ya) {
                                    requestPermissions(
                                        arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                                        4711
                                    )
                                }
                                result.success(!ya) // true si nació el diálogo
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }
                    "openAppDetails" -> {
                        // v14.52 · EL CANAL DE LA VERDAD: este handler vivía
                        // en SECURE_CHANNEL pero los botones de la casa
                        // (favoritos y cajón) llaman por PERMISSIONS_CHANNEL
                        // → notImplemented → los botones NO hacían NADA
                        // (denuncia del Director). Mudado al canal correcto.
                        // INFO: pantalla de detalles de la app en Ajustes de
                        // Android (permisos, almacenamiento, notificaciones).
                        val pkg = call.argument<String>("package") ?: ""
                        if (pkg.isEmpty()) {
                            result.error("BAD_ARGS", "package vacío", null)
                        } else {
                            try {
                                val intent = android.content.Intent(
                                    android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    android.net.Uri.fromParts("package", pkg, null)
                                ).apply { addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK) }
                                // contexto de ACTIVIDAD: el diálogo abre AL
                                // FRENTE de la casa, nunca detrás (orden del
                                // Director). applicationContext lo manda al
                                // fondo en algunos OEM (HyperOS).
                                startActivity(intent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("UNKNOWN_ERROR", e.message, null)
                            }
                        }
                    }
                    "uninstallApp" -> {
                        // v14.52 · EL CANAL DE LA VERDAD (ídem openAppDetails).
                        // DESINSTALAR: diálogo nativo de Android; el usuario
                        // confirma. Cero permisos peligrosos, Google Play safe.
                        // v14.54 · LAS APPS DEL SISTEMA NO SE DESINSTALAN:
                        // en vez de un diálogo que no puede terminar bien,
                        // la casa abre SU INFORMACIÓN (la alternativa honesta
                        // — el Director puede desactivarla desde ahí).
                        val pkg = call.argument<String>("package") ?: ""
                        if (pkg.isEmpty()) {
                            result.error("BAD_ARGS", "package vacío", null)
                        } else {
                            try {
                                // v14.60 · §2.1.8 LA APP YA NO EXISTE — si se
                                // desinstaló por otra ruta (Ajustes, otro
                                // launcher, adb), ni diálogo ni error: se
                                // responde "gone" y el refresco (que ya habrá
                                // llegado por el receptor de paquetes) deja
                                // el cajón limpio. Cero choques, cero ruido.
                                try {
                                    packageManager.getApplicationInfo(pkg, 0)
                                } catch (_: android.content.pm.PackageManager.NameNotFoundException) {
                                    result.success("gone")
                                    return@setMethodCallHandler
                                }
                                // v14.58 · P6 · «GENERALMENTE NO FUNCIONA» —
                                // la causa: las apps de sistema ACTUALIZADAS
                                // (YouTube, Gmail, Chrome en la mayoría de
                                // los móviles) tienen FLAG_SYSTEM… y la
                                // v14.54 las mandaba a DETALLES en vez del
                                // diálogo de desinstalación. Android SÍ
                                // permite desinstalar SUS ACTUALIZACIONES
                                // (ACTION_DELETE lo hace bien): sólo las de
                                // sistema PURAS (sin actualización) no se
                                // desinstalan — esas siguen yendo a su
                                // ficha, la salida honesta.
                                val flags = try {
                                    packageManager.getApplicationInfo(pkg, 0).flags
                                } catch (_: Exception) { 0 }
                                val esDelSistema = (flags and
                                    android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0
                                val actualizada = (flags and
                                    android.content.pm.ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0
                                val esDelSistemaPura = esDelSistema && !actualizada
                                val intent = if (esDelSistemaPura) {
                                    android.content.Intent(
                                        android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                        android.net.Uri.fromParts("package", pkg, null)
                                    )
                                } else {
                                    android.content.Intent(
                                        android.content.Intent.ACTION_DELETE,
                                        android.net.Uri.fromParts("package", pkg, null)
                                    ).apply {
                                        // v14.60 · el resultado vuelve:
                                        // RESULT_OK si confirmó, RESULT_FIRST_USER
                                        // si canceló — el cajón se refresca igual
                                        // (cero entradas fantasma por cualquier ruta).
                                        putExtra(
                                            android.content.Intent.EXTRA_RETURN_RESULT, true)
                                    }
                                }
                                if (esDelSistemaPura) {
                                    intent.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                                    startActivity(intent)
                                    result.success("details")
                                } else {
                                    // v14.60 · EL CAMINO CANÓNICO DEL LAUNCHER:
                                    // startActivityForResult desde la actividad —
                                    // el diálogo del sistema abre AL FRENTE y
                                    // Android nos devuelve el veredicto (el
                                    // FLAG_ACTIVITY_NEW_TASK con startActivity
                                    // era ignorado en silencio por algunos OEM
                                    // sin REQUEST_DELETE_PACKAGES; hoy el permiso
                                    // está en el manifest Y el resultado vuelve).
                                    startActivityForResult(intent, REQ_DESINSTALAR)
                                    result.success(true)
                                }
                            } catch (e: Exception) {
                                result.error("UNKNOWN_ERROR", e.message, null)
                            }
                        }
                    }
                    "enemyLaunching" -> {
                        val pkg = call.argument<String>("pkg") ?: ""
                        if (pkg.isNotEmpty()) {
                            try {
                                MuroService.instancia?.avistamientoVentana(pkg)
                            } catch (_: Exception) {}
                        }
                        result.success(true)
                    }
                    // ── v4.8.0 (BLINDAJE TOTAL): supervivencia OEM ──────
                    // Sin la exención de batería, Samsung/MIUI/HyperOS
                    // matan el Muro en reposo (Flint §6.1). Dos métodos:
                    // consulta + diálogo nativo de exención.
                    "hasBatteryExemption" -> {
                        result.success(MuroService.isBatteryExempt(applicationContext))
                    }
                    "requestBatteryExemption" -> {
                        try {
                            val intent = MuroService.batteryExemptionIntent(applicationContext)
                            if (intent != null &&
                                android.os.Build.VERSION.SDK_INT >= 23
                            ) {
                                intent.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(intent)
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } catch (e: Exception) {
                            Log.w("Fuego/Battery", "requestBatteryExemption: ${e.message}")
                            result.success(false)
                        }
                    }
                    // ── v4.8.0: estado del guardián sin accesibilidad ──
                    // (para la pantalla de salud de permisos / diagnóstico).
                    "isMuroRunning" -> {
                        result.success(MuroService.isRunning())
                    }
                    // ── F1 BAUTISMO (v3.1.0) ──────────────────────────────
                    // ¿Es FUEGO el launcher por defecto del sistema?
                    // v2.9.33 — Android 10+: RoleManager.ROLE_HOME (la vía
                    // CANÓNICA — resolveActivity daba falsos positivos en
                    // algunos MIUI/HyperOS y el CTA «CORONAR» podía saltarse
                    // solo). Fallback pre-Q: resolver la actividad HOME.
                    "isDefaultLauncher" -> {
                        try {
                            var isDefault = false
                            if (android.os.Build.VERSION.SDK_INT >= 29) {
                                val rm = getSystemService(android.app.role.RoleManager::class.java)
                                isDefault = rm?.isRoleHeld(android.app.role.RoleManager.ROLE_HOME)
                                    ?: false
                            }
                            if (!isDefault) {
                                val homeIntent = android.content.Intent(android.content.Intent.ACTION_MAIN)
                                    .addCategory(android.content.Intent.CATEGORY_HOME)
                                val def = packageManager.resolveActivity(
                                    homeIntent,
                                    android.content.pm.PackageManager.MATCH_DEFAULT_ONLY
                                )
                                val defPkg = def?.activityInfo?.packageName
                                    ?: packageManager.queryIntentActivities(
                                        homeIntent,
                                        android.content.pm.PackageManager.MATCH_DEFAULT_ONLY
                                    ).firstOrNull()?.activityInfo?.packageName
                                // Si el único candidato es "android" (chooser del sistema),
                                // significa que NO hay default elegido todavía.
                                isDefault = defPkg != null &&
                                    defPkg != "android" &&
                                    defPkg == packageName
                            }
                            result.success(isDefault)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    // ── v2.9.33 CORONACIÓN ────────────────────────────────
                    // Diálogo del SISTEMA para elegir launcher por defecto
                    // (lo que pedía el Director: «en la coronación no sale
                    // para poner directamente DOPAMINE DETOX PHONE —
                    // minimalist phone lo hace, así que se puede»).
                    // Android 10+: RoleManager.createRequestRoleIntent(ROLE_HOME)
                    // → diálogo nativo «Elige tu app de inicio» CON el botón
                    // SIEMPRE (lo mismo que ven los usuarios de minimalist
                    // phone). Fallback: Ajustes → App de inicio.
                    "showHomePicker" -> {
                        try {
                            var opened = false
                            if (android.os.Build.VERSION.SDK_INT >= 29) {
                                try {
                                    val rm = getSystemService(android.app.role.RoleManager::class.java)
                                    if (rm != null &&
                                        rm.isRoleAvailable(android.app.role.RoleManager.ROLE_HOME) &&
                                        !rm.isRoleHeld(android.app.role.RoleManager.ROLE_HOME)) {
                                        val roleIntent =
                                            rm.createRequestRoleIntent(android.app.role.RoleManager.ROLE_HOME)
                                        @Suppress("DEPRECATION")
                                        startActivityForResult(roleIntent, REQ_HOME_ROLE)
                                        opened = true
                                    }
                                } catch (e: Exception) {
                                    Log.w("Fuego/Corona", "RoleManager falló: ${e.message}")
                                }
                            }
                            if (!opened) {
                                // Pre-Android 10, rol no disponible o ya
                                // ostentado: pantalla «App de inicio» de
                                // Ajustes (miUI/HyperOS la resuelve bien).
                                val intent = android.content.Intent(
                                    android.provider.Settings.ACTION_HOME_SETTINGS
                                ).apply {
                                    addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("HOME_PICKER_ERROR", e.message, null)
                        }
                    }
                    // ── F1 BAUTISMO (v3.1.0) ──────────────────────────────
                    // Runtime permission de notificaciones (Android 13+).
                    // En Android 12- es auto-concedido al instalar.
                    "hasRequiredPermissions" -> {
                // v15.19 · S9 · la verdad del sistema: las dos llaves
                // (overlay + acceso de uso) — nada de flags.
                val overlay = android.provider.Settings.canDrawOverlays(applicationContext)
                val usage = try {
                    val pkg = applicationContext.packageName
                    val appOps = applicationContext
                        .getSystemService(Context.APP_OPS_SERVICE) as android.app.AppOpsManager
                    @Suppress("DEPRECATION")
                    val mode = appOps.checkOpNoThrow(
                        android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                        android.os.Process.myUid(), pkg)
                    mode == android.app.AppOpsManager.MODE_ALLOWED
                } catch (_: Exception) { false }
                result.success(overlay && usage)
            }
                    // ── v15.19.3 · §2 · LA VERDAD POR ESCUDO — la vela de
                    // la Liga necesita saber CUÁL falta (el indicador de
                    // escudos pendientes pide nombres, no un booleano).
                    "permisosEscudos" -> {
                        val overlay = android.provider.Settings.canDrawOverlays(applicationContext)
                        val usage = try {
                            val pkg = applicationContext.packageName
                            val appOps = applicationContext
                                .getSystemService(Context.APP_OPS_SERVICE) as android.app.AppOpsManager
                            @Suppress("DEPRECATION")
                            val mode = appOps.checkOpNoThrow(
                                android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                                android.os.Process.myUid(), pkg)
                            mode == android.app.AppOpsManager.MODE_ALLOWED
                        } catch (_: Exception) { false }
                        result.success(
                            hashMapOf<String, Any>("overlay" to overlay, "usage" to usage)
                        )
                    }
            "requestNotificationPermission" -> {
                        try {
                            if (android.os.Build.VERSION.SDK_INT >= 33) {
                                // Activity.requestPermissions (API 23+) — sin dependencia
                                // de androidx.core: MainActivity ES una Activity.
                                requestPermissions(
                                    arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
                                    4701
                                )
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("NOTIF_PERM_ERROR", e.message, null)
                        }
                    }
                    // ── v4.7.0 (R3): LOS AVISOS DEL PACTO ──────────────────
                    // Al aceptar el Pacto (y en cada arranque de la app como
                    // corrección de deriva) se programan EL ENCENDIDO (07:30)
                    // y LA VIGILIA (22:00). «cancelRituals» para el rechazo.
                    "scheduleRituals" -> {
                        try {
                            RitualReceiver.scheduleAll(applicationContext)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("RITUAL_ERROR", e.message, null)
                        }
                    }
                    "cancelRituals" -> {
                        try {
                            RitualReceiver.cancelAll(applicationContext)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("RITUAL_ERROR", e.message, null)
                        }
                    }
                    // ── v3.2.0 BAUTISMO: frase personal — v6.8.0 vive en
                    // FireState y la muestra LA CARTA FLOTANTE (el
                    // espejo de Gollwitzer en el segundo de la tentación).
                    "setLockoutPhrase" -> {
                        try {
                            val phrase = call.argument<String>("phrase")
                            FireState.setMotivationalPhrase(phrase ?: "")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("LOCKOUT_PHRASE_ERROR", e.message, null)
                        }
                    }
                    // ── v9.0.0 «LA CASA LITERAL»: EL SILENCIO (DND) ──────
                    // El contrato del web .85 (La Puerta + Los Horarios):
                    // dndAccess / openDndAccess / dnd. NotificationManager
                    // con ACCESS_NOTIFICATION_POLICY — nada se concede sin
                    // el interruptor del sistema.
                    "dndAccess" -> {
                        try {
                            val nm = getSystemService(android.app.NotificationManager::class.java)
                            result.success(nm != null && nm.isNotificationPolicyAccessGranted)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    // v14.56 · EL PULSO DEL SILENCIO — el monje
                    // pregunta por la verdad: permiso concedido + filtro
                    // de interrupción REAL (1 ALL · 2 PRIORITY · 3 NONE).
                    "dndFilter" -> {
                        try {
                            val nm = getSystemService(android.app.NotificationManager::class.java)
                            val acceso = nm != null && nm.isNotificationPolicyAccessGranted
                            val filtro = if (acceso) (nm?.currentInterruptionFilter ?: 0) else 0
                            result.success(mapOf("access" to acceso, "filter" to filtro))
                        } catch (e: Exception) {
                            result.success(mapOf("access" to false, "filter" to 0))
                        }
                    }
                    // ── v17.9.0 · LA RESTAURACIÓN DEL SILENCIO HUÉRFANO ──
                    // Si el proceso murió en plena sesión del monje, el DND
                    // quedó encendido y nadie lo apagó. Dart llama aquí al
                    // ARRANCAR (siempre que el monje NO siga vivo): si la
                    // bandera en disco dice que el silencio fue nuestro, se
                    // restaura el filtro del usuario y se desarma la marca.
                    "dndRestaurarSiHuerfano" -> {
                        try {
                            val nm = getSystemService(android.app.NotificationManager::class.java)
                            val salvado = dndFiltroSalvado()
                            if (nm == null || salvado == null) {
                                dndLimpiarMemoria()
                                result.success(false)
                            } else if (!nm.isNotificationPolicyAccessGranted) {
                                // sin permiso no se puede restaurar: la bandera
                                // se limpia igualmente (no volverá a intentarlo).
                                dndLimpiarMemoria()
                                result.success(false)
                            } else {
                                dndLimpiarMemoria()
                                savedInterruptionFilter = null
                                // v17.9.1 · setInterruptionFilter() es VOID en
                                // AOSP (no devuelve Boolean): se APLICA y se
                                // CONFIRMA leyendo el filtro REAL que quedó.
                                nm.setInterruptionFilter(salvado)
                                result.success(
                                    nm.currentInterruptionFilter == salvado)
                            }
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "openDndAccess" -> {
                        try {
                            val intent = android.content.Intent(
                                android.provider.Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS
                            ).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "dnd" -> {
                        try {
                            val v = call.argument<String>("v") ?: "0"
                            val nm = getSystemService(android.app.NotificationManager::class.java)
                            if (nm == null || !nm.isNotificationPolicyAccessGranted) {
                                result.success(false)
                            } else {
                                // v14.52 · EL SILENCIO QUE RESPETA: al ENTRAR al
                                // monje (v=0 → PRIORITY) se recuerda el filtro que
                                // el usuario TENÍA; al SALIR (v=1) se RESTAURA ese
                                // filtro en vez de forzar ALL — si el usuario
                                // vivía con su propio DND encendido, la casa no
                                // se lo apaga. PRIORITY deja pasar exactamente lo
                                // que el usuario configuró como prioritario en
                                // Ajustes (llamadas de contactos, repetidas,
                                // alarmas): las emergencias de verdad, nunca
                                // silenciadas por una app.
                                if (v == "0") {
                                    val prev = nm.currentInterruptionFilter
                                    if (prev != android.app.NotificationManager.INTERRUPTION_FILTER_ALL &&
                                        prev != savedInterruptionFilter) {
                                        savedInterruptionFilter = prev
                                    }
                                    // v17.9.0 · el filtro del usuario viaja a
                                    // disco: sobrevive a la muerte del proceso.
                                    val salvado = savedInterruptionFilter
                                        ?: dndFiltroSalvado()
                                    if (salvado != null) {
                                        savedInterruptionFilter = salvado
                                        dndSalvarFiltro(salvado)
                                    } else {
                                        // primera entrada sin filtro previo:
                                        // la bandera igualmente marca el silencio
                                        // como NUESTRO (restaurar = volver a la
                                        // normalidad, jamás atrapado).
                                        try {
                                            dndPrefs.edit()
                                                .putBoolean("ours", true).apply()
                                        } catch (e: Exception) {}
                                    }
                                } else {
                                    // v17.9.0 · al salir, el filtro previo puede
                                    // vivir en disco (el proceso pudo morir en
                                    // plena sesión): la memoria de agua (disco)
                                    // manda si la volátil se perdió.
                                    if (savedInterruptionFilter == null) {
                                        savedInterruptionFilter = dndFiltroSalvado()
                                    }
                                    val saved = savedInterruptionFilter
                                    dndLimpiarMemoria()
                                    if (saved != null &&
                                        saved != android.app.NotificationManager.INTERRUPTION_FILTER_ALL) {
                                        savedInterruptionFilter = null
                                        // v17.9.1 · void → aplicar y afirmar
                                        // sin excepción (si revienta, el catch
                                        // responde false).
                                        nm.setInterruptionFilter(saved)
                                        result.success(true)
                                        return@setMethodCallHandler
                                    }
                                    savedInterruptionFilter = null
                                }
                                // 0 → PRIORITY (todo calla salvo lo prioritario
                                // del usuario) · 1 → ALL (vuelve la voz)
                                val filter = if (v == "1")
                                    android.app.NotificationManager.INTERRUPTION_FILTER_ALL
                                else
                                    android.app.NotificationManager.INTERRUPTION_FILTER_PRIORITY
                                // v17.9.1 · void → aplicar y confirmar true.
                                nm.setInterruptionFilter(filter)
                                result.success(true)
                            }
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "requestOverlayPermission" -> {
                        try {
                            val intent = android.content.Intent(
                                android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                android.net.Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OVERLAY_ERROR", e.message, null)
                        }
                    }
                    // v1.7.5: WRITE_SETTINGS para brillo físico del sistema.
                    "hasWriteSettingsPermission" -> {
                        result.success(android.provider.Settings.System.canWrite(applicationContext))
                    }
                    "requestWriteSettingsPermission" -> {
                        try {
                            val intent = android.content.Intent(
                                android.provider.Settings.ACTION_MANAGE_WRITE_SETTINGS,
                                android.net.Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("WRITE_SETTINGS_ERROR", e.message, null)
                        }
                    }
                    "isAccessibilityEnabled" -> {
                        // v5.2.0: el AccessibilityService fue demolido.
                        // Respuesta honesta y para siempre: false. Dart usa
                        // este valor solo como árbitro VIEJO del testigo —
                        // WitnessService ya testifica con el ACCESO DE USO
                        // (GUARDIA 2.0), así que devolver false no cambia
                        // ninguna puerta real de la liga.
                        result.success(false)
                    }
                    "openAccessibilitySettings" -> {
                        // v5.2.0: ya NO hay servicio de accesibilidad que
                        // encender — abrir Ajustes de accesibilidad sería
                        // mandar al usuario a una lista donde FUEGO ya no
                        // aparece (frustración garantizada). El antiguo
                        // «arma el escudo» (banner SIN ESCUDO de la home,
                        // gate de permisos) ahora arma al ÁRBITRO REAL:
                        // el Acceso de Uso, que testifica la liga y alimenta
                        // a EL MURO. Misma intención, destino correcto.
                        try {
                            val intent = android.content.Intent(
                                android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS
                            ).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ACC_ERROR", e.message, null)
                        }
                    }
                    // v3.3.1 — Info del dispositivo para instrucciones por marca:
                    // devuelve "fabricante|sdk" (ej: "xiaomi|33").
                    "getDeviceInfo" -> {
                        try {
                            val manufacturer =
                                android.os.Build.MANUFACTURER?.lowercase()?.trim() ?: ""
                            val sdk = android.os.Build.VERSION.SDK_INT.toString()
                            result.success("$manufacturer|$sdk")
                        } catch (e: Exception) {
                            result.success("|0")
                        }
                    }
                    // v4.4.1 FIX: el onboarding (_detectBrand) llama
                    // 'getManufacturer', pero desde v3.3.1 solo existía
                    // 'getDeviceInfo' → nombre sin pareja y la detección
                    // de marca caía SIEMPRE a 'default' (tips genéricos en
                    // Xiaomi/Samsung/Huawei). Alias que devuelve SOLO el
                    // fabricante, que es lo que espera Dart.
                    "getManufacturer" -> {
                        try {
                            result.success(
                                android.os.Build.MANUFACTURER?.lowercase()?.trim() ?: ""
                            )
                        } catch (e: Exception) {
                            result.success("")
                        }
                    }
                    // v2.7.1: Acceso de Uso (PACKAGE_USAGE_STATS) — verificar y solicitar.
                    // v2.8.9 FIX: usar unsafeCheckOpNoThrow (API 29+) en vez del deprecated
                    // checkOpNoThrow que devuelve MODE_DEFAULT en Android 13+ incluso
                    // cuando el permiso está concedido (falso negativo).
                    "hasUsageAccess" -> {
                        try {
                            val appOps = getSystemService(android.content.Context.APP_OPS_SERVICE) as? android.app.AppOpsManager
                            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                // API 29+ — usar unsafeCheckOpNoThrow (refleja el estado real).
                                appOps?.unsafeCheckOpNoThrow(
                                    android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                                    android.os.Process.myUid(),
                                    packageName
                                ) ?: android.app.AppOpsManager.MODE_DEFAULT
                            } else {
                                // API <29 — fallback al deprecated.
                                @Suppress("DEPRECATION")
                                appOps?.checkOpNoThrow(
                                    android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                                    android.os.Process.myUid(),
                                    packageName
                                ) ?: android.app.AppOpsManager.MODE_DEFAULT
                            }
                            // v2.8.9: MODE_ALLOWED = concedido. MODE_DEFAULT también cuenta
                            // como concedido en algunos dispositivos si la app tiene el permiso
                            // en el manifest (lo tenemos).
                            val granted = mode == android.app.AppOpsManager.MODE_ALLOWED
                            Log.i("Fuego/Permissions", "hasUsageAccess: mode=$mode granted=$granted")
                            result.success(granted)
                        } catch (e: Exception) {
                            Log.e("Fuego/Permissions", "Error checking usage access: ${e.message}")
                            result.success(false)
                        }
                    }
                    // v2.8.9 FIX: aceptar AMBOS nombres — "requestUsageAccess" (legacy)
                    // y "openUsageAccessSettings" (lo que Flutter llama). Antes solo
                    // existía "requestUsageAccess", pero audio_fade_service.dart llama
                    // "openUsageAccessSettings" → el botón no abría nada.
                    "requestUsageAccess", "openUsageAccessSettings" -> {
                        try {
                            val intent = android.content.Intent(android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("USAGE_ACCESS_ERROR", e.message, null)
                        }
                    }
                    // v2.9.6: abrir Ajustes de PiP de una app específica.
                    // v2.9.7 FIX: ACTION_PICTURE_IN_PICTURE_SETTINGS es API 33+.
                    // minSdk es 24, así que usamos el string directo del action.
                    // Esto funciona en Android 8+ (PiP fue añadido en Android 8.0).
                    "openPipSettings" -> {
                        val pkg = call.argument<String>("package") ?: ""
                        try {
                            // Usar el string directo en vez de la constante
                            // (que solo existe en API 33+).
                            val intent = android.content.Intent("android.settings.action.PICTURE_IN_PICTURE_SETTINGS").apply {
                                data = android.net.Uri.parse("package:$pkg")
                                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("PIP_SETTINGS_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: NTP (v1.5.0 — Anti-Time Travel) ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NTP_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNetworkTimeMillis" -> {
                        // v1.5.5: consulta NTP con java.net.DatagramSocket puro.
                        // NO usamos commons-net (evita dependencias externas).
                        // Protocolo NTP: 48 bytes, los primeros 12 con 0x1B en byte 0.
                        Thread {
                            var ntpTime = -1L
                            // v6.3.0 (AUDITORÍA · FUGA DE SOCKET): el close()
                            // solo corría en el camino de ÉXITO — si send/
                            // receive lanzaba (modo avión, captive portal),
                            // el DatagramSocket quedaba ABIERTO. Fuga de file
                            // descriptors en cada arranque sin red. try/finally.
                            var socket: java.net.DatagramSocket? = null
                            try {
                                socket = java.net.DatagramSocket()
                                socket.soTimeout = 5000
                                val address = java.net.InetAddress.getByName("pool.ntp.org")
                                val buffer = ByteArray(48)
                                buffer[0] = 0x1B.toByte() // LI = 0, Version = 3, Mode = 3 (client)
                                val request = java.net.DatagramPacket(buffer, buffer.size, address, 123)
                                socket.send(request)
                                val response = java.net.DatagramPacket(buffer, buffer.size)
                                socket.receive(response)
                                // El timestamp NTP está en bytes 40-47.
                                // Bytes 40-43: seconds since 1900-01-01 (big-endian).
                                // Bytes 44-47: fraction (ignoramos).
                                val secondsSince1900 = ((buffer[40].toLong() and 0xFF) shl 24) or
                                    ((buffer[41].toLong() and 0xFF) shl 16) or
                                    ((buffer[42].toLong() and 0xFF) shl 8) or
                                    (buffer[43].toLong() and 0xFF)
                                // Convertir a epoch Unix (1970-01-01).
                                // Diferencia: 70 años = 2208988800 segundos.
                                val epochSeconds = secondsSince1900 - 2208988800L
                                ntpTime = epochSeconds * 1000L
                            } catch (e: Exception) {
                                // Silencioso: ntpTime queda -1L.
                            } finally {
                                try { socket?.close() } catch (_: Exception) {}
                            }
                            val finalNtpTime = ntpTime
                            runOnUiThread { result.success(finalNtpTime) }
                        }.start()
                    }
                    "forceExpulsionToHome" -> {
                        // v1.5.0: expulsión forzosa usada por Anti-Time Travel
                        // cuando detecta fraude horario.
                        // v5.2.0: sin Escudo, la expulsión es traer la casa
                        // al frente (el usuario vuelve al fuego YA) — el
                        // anti-fraude ya invalida la sesión por su cuenta.
                        try {
                            val home = Intent(this, MainActivity::class.java).apply {
                                addFlags(
                                    Intent.FLAG_ACTIVITY_NEW_TASK or
                                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                                    Intent.FLAG_ACTIVITY_CLEAR_TOP
                                )
                            }
                            startActivity(home)
                        } catch (e: Exception) {
                            Log.w("Fuego/MainActivity", "forceExpulsionToHome: ${e.message}")
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: sync_queue (v1.5.0 — WorkManager trigger) ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYNC_QUEUE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enqueueSync" -> {
                        // v1.5.0: encolar un WorkManager job para sincronizar
                        // la cola offline con Supabase cuando haya red.
                        // v16.2.1 · F4.1 §17 (honestidad del contrato): sin
                        // WorkManager real (no hay dependencia) este canal
                        // NO puede prometer trabajo en segundo plano — el
                        // `success(true)` de v1.5.0 era un éxito FALSO que
                        // Dart leía como «trabajo programado». Ahora dice la
                        // verdad (false) y la cola vive del reintento por
                        // timer/arranque de Dart, como ya ocurre.
                        // TODO: integrar WorkManager cuando se añada la dependencia.
                        result.success(false)
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: share (v4.9.0 + v15.19.3 — CANAL ÚNICO) ──
        // Recibe los bytes PNG de la tarjeta, los escribe en cache/
        // share/ y abre el chooser del sistema con content:// URI
        // (FileProvider — obligatorio desde API 24). Cero plugins.
        // v16.1.1: AMBOS métodos del canal viven aquí — antes el
        // registro duplicado de v15.19.3 (más arriba) mataba
        // "shareText" al sobre-escribir el handler (el último gana).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHARE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sharePng" -> {
                        try {
                            val bytes = call.argument<ByteArray>("bytes")
                            val fileName = call.argument<String>("fileName")
                                ?: "fuego-semana.png"
                            if (bytes == null || bytes.isEmpty()) {
                                result.error("EMPTY", "PNG vacío", null)
                                return@setMethodCallHandler
                            }
                            val shareDir = java.io.File(cacheDir, "share")
                            if (!shareDir.exists()) shareDir.mkdirs()
                            val outFile = java.io.File(shareDir, fileName)
                            java.io.FileOutputStream(outFile).use { it.write(bytes) }
                            val uri = androidx.core.content.FileProvider.getUriForFile(
                                this, "${packageName}.fileprovider", outFile)
                            val send = Intent(Intent.ACTION_SEND).apply {
                                type = "image/png"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            // v17.7 · LA TREGUA DEL COMPARTIR: todo gesto de
                            // compartir (texto o imagen) arma los 30 s — el
                            // usuario no puede ser bloqueado por el propio
                            // FUEGO a mitad de elegir/_usar el destino.
                            try { FireState.iniciarTreguaShare() } catch (_: Exception) {}
                            startActivity(
                                Intent.createChooser(send, "Compartir mi semana"))
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("Fuego/Share", "sharePng falló: ${e.message}")
                            result.error("SHARE_FAILED", e.message, null)
                        }
                    }
                    // v15.19.3 · §8 · EL COMPARTIR DE LOS 50 (curado):
                    // ACTION_SEND con chooser — nunca pide contactos ni
                    // envía nada solo: el usuario elige.
                    "shareText" -> {
                        try {
                            val texto = call.argument<String>("texto") ?: ""
                            // v17.7 · LA TREGUA DEL COMPARTIR (mandato P0):
                            // 30 s monotónicos desde el gesto — idempotente.
                            try { FireState.iniciarTreguaShare() } catch (_: Exception) {}
                            val send = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, texto)
                                putExtra(Intent.EXTRA_SUBJECT, "Dopamine Detox Phone")
                            }
                            val chooser = Intent.createChooser(send, "Compartir")
                            chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(chooser)
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("Fuego/Share", "shareText falló: ${e.message}")
                            result.error("SHARE_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: peaje_alarm (v1.7.0 — AlarmManager nativo) ──
        // v1.7.0 FIX 2: Timer.periodic de Flutter se congela cuando el launcher
        // pasa a segundo plano. AlarmManager es un servicio del SO que sobrevive
        // a la congelación de procesos. Programa una alarma real a N segundos.
        // Al dispararse, trae MainActivity al frente con FLAG_ACTIVITY_NEW_TASK.
        alarmManager = getSystemService(android.content.Context.ALARM_SERVICE) as? android.app.AlarmManager

        // ── v4.3.0 (FASE BLINDAJE): EL NOTARIO ─────────────────────────
        // Auditoría de fugas: uso de apps enemiga POR FUERA de las puertas
        // oficiales. queryAndAggregateUsageStats devuelve AGREGADOS por app
        // (totalTimeInForeground) — los docs oficiales garantizan que los
        // agregados diarios/semanales sobreviven semanas, a diferencia de
        // los eventos. Es la memoria que delata la fuga aunque nos maten.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTARIO_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // v15.9.4 · RESCATE: la blocklist viaja en el código.
                    "snapshotEnemies" -> {
                        try { result.success(FireState.snapshotEnemies()) }
                        catch (e: Exception) { result.error("ENEMIES", e.message, null) }
                    }
                    "restoreEnemies" -> {
                        try {
                            val pkgs = call.argument<List<String>>("packages") ?: emptyList()
                            FireState.restoreEnemies(pkgs)
                            result.success(true)
                        } catch (e: Exception) { result.error("ENEMIES", e.message, null) }
                    }
                    "hasUsageStatsPermission" -> {
                        try {
                            val appOps = getSystemService(android.content.Context.APP_OPS_SERVICE)
                                    as? android.app.AppOpsManager
                            // v4.3.0: unsafeCheckOpNoThrow exige API 29+;
                            // en API 24-28 usa checkOpNoThrow (deprecated
                            // pero funcional — minSdk del proyecto es 24).
                            val mode = (if (android.os.Build.VERSION.SDK_INT >= 29) {
                                appOps?.unsafeCheckOpNoThrow(
                                    android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                                    android.os.Process.myUid(),
                                    packageName
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                appOps?.checkOpNoThrow(
                                    android.app.AppOpsManager.OPSTR_GET_USAGE_STATS,
                                    android.os.Process.myUid(),
                                    packageName
                                )
                            }) ?: android.app.AppOpsManager.MODE_DEFAULT
                            result.success(mode == android.app.AppOpsManager.MODE_ALLOWED)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "openUsageStatsSettings" -> {
                        try {
                            val intent = android.content.Intent(
                                android.provider.Settings.ACTION_USAGE_ACCESS_SETTINGS
                            ).apply { addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK) }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("USAGE_SETTINGS_ERROR", e.message, null)
                        }
                    }
                    "simularAvisoFuego" -> {
                        // v14.54 · EL TALLER VE LA NOTIFICACIÓN REAL:
                        // EL ENCENDIDO tal cual llegará, al instante.
                        try {
                            RitualReceiver().showSim(applicationContext)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SIM_ERROR", e.message, null)
                        }
                    }
                    "weekUsage" -> {
                        // v14.54 · EL ESPEJO DE VERDAD — el uso REAL
                        // de una semana, clasificado: muro (con pase)
                        // vs normales. Sólo agregados oficiales
                        // (queryAndAggregateUsageStats: sobreviven
                        // semanas, a diferencia de los eventos).
                        try {
                            val startMs = (call.argument<Number>("startMs") ?: 0L).toLong()
                            val endMs = (call.argument<Number>("endMs") ?: 0L).toLong()
                            val walled = (call.argument<List<String>>("walledPackages")
                                ?: emptyList()).toSet()
                            result.success(weekUsageRange(startMs, endMs, walled))
                        } catch (e: Exception) {
                            result.error("WEEK_USAGE_ERROR", e.message, null)
                        }
                    }
                    "auditRange" -> {
                        // args: startMs, endMs (epoch), restrictedPackages, passSeconds.
                        try {
                            val startMs = (call.argument<Number>("startMs") ?: 0L).toLong()
                            val endMs = (call.argument<Number>("endMs") ?: 0L).toLong()
                            val restricted = (call.argument<List<String>>("restrictedPackages")
                                ?: emptyList()).toSet()
                            val passSeconds = (call.argument<Number>("passSeconds") ?: 0).toInt()
                            result.success(auditUsageRange(startMs, endMs, restricted, passSeconds))
                        } catch (e: Exception) {
                            result.error("AUDIT_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PEAJE_ALARM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedulePeajeAlarm" -> {
                        val durationSeconds = (call.argument<Int>("durationSeconds") ?: 60)
                        // v2.3.0 fix H5: recibir el appPackage desde Flutter para
                        // que PeajeAlarmReceiver pueda activar el anti-trampa
                        // sobre la app correcta.
                        val appPackage = call.argument<String>("appPackage") ?: ""
                        try {
                            peajeAlarmFired = false
                            // v16.1.3 (sangre D2 + peaje H-01): ya NO se
                            // resetea bloodExtensionUsed AQUÍ — la puerta
                            // v14.32 re-arma esta alarma tras pagar, y el
                            // reset re-ofrecía la sangre (doble oferta tras
                            // el −5). El reset de un peaje NUEVO lo hace
                            // PeajeScreen.initState (resetBloodExtension).
                            // H-01: el OBJETIVO del peaje se fija AL
                            // PROGRAMAR — el minuto pagado queda protegido
                            // desde el primer segundo y el target del peaje
                            // anterior no queda huérfano.
                            if (appPackage.isNotEmpty() &&
                                !appPackage.startsWith("web:")) {
                                // v16.2.2 · F4.2: objetivos web no son paquetes.
                                try { FireState.setPeajeTargetPackage(appPackage) } catch (_: Exception) {}
                            }
                            // v1.7.5: usar BroadcastReceiver (PeajeAlarmReceiver).
                            // PendingIntent.getActivity. El receiver sobrevive mejor a Doze.
                            val alarmIntent = android.content.Intent(this, PeajeAlarmReceiver::class.java).apply {
                                putExtra("PEAJE_ALARM_FIRED", true)
                                putExtra("APP_PACKAGE", appPackage)
                            }
                            val pendingIntent = android.app.PendingIntent.getBroadcast(
                                this,
                                7777,
                                alarmIntent,
                                android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
                            )
                            peajeAlarmIntent = pendingIntent
                            val triggerAtMillis = android.os.SystemClock.elapsedRealtime() + durationSeconds * 1000L
                            try {
                                alarmManager?.setExactAndAllowWhileIdle(
                                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                    triggerAtMillis,
                                    pendingIntent
                                )
                            } catch (e: SecurityException) {
                                // Fallback: set() no requiere SCHEDULE_EXACT_ALARM.
                                alarmManager?.set(
                                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                    triggerAtMillis,
                                    pendingIntent
                                )
                            }
                            Log.i("Fuego/Peaje", "Alarma (BroadcastReceiver) en ${durationSeconds}s")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e("Fuego/Peaje", "Error alarma: ${e.message}")
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }
                    "scheduleDopamineFade" -> {
                        // v1.7.5 FIX 3: programar Dopamine Fade 30s antes de expirar.
                        val durationSeconds = (call.argument<Int>("durationSeconds") ?: 30)
                        // v6.3.0 (AUDITORÍA · MODO DEL ATARDECER): el modo viaja
                        // con la alarma. Antes el receiver hardcodeaba MODE_HALF
                        // (peaje) → los PASES mindful esperaban el 92 % de noche
                        // del Peak-End y recibían apenas 50 %. Default = HALF para
                        // preservar el comportamiento del peaje (0=FULL, 1=HALF,
                        // mismas constantes que AtardecerOverlay).
                        val fadeMode = (call.argument<Int>("mode")
                            ?: AtardecerOverlay.MODE_HALF)
                        try {
                            val fadeIntent = android.content.Intent(this, DopamineFadeReceiver::class.java)
                                .putExtra("fade_mode", fadeMode)
                            val fadePendingIntent = android.app.PendingIntent.getBroadcast(
                                this,
                                8888,
                                fadeIntent,
                                android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
                            )
                            val triggerAtMillis = android.os.SystemClock.elapsedRealtime() + durationSeconds * 1000L
                            try {
                                alarmManager?.setExactAndAllowWhileIdle(
                                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                    triggerAtMillis,
                                    fadePendingIntent
                                )
                            } catch (e: SecurityException) {
                                alarmManager?.set(
                                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                    triggerAtMillis,
                                    fadePendingIntent
                                )
                            }
                            Log.i("Fuego/Dopamine", "Fade programado en ${durationSeconds}s")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }
                    "cancelDopamineFade" -> {
                        try {
                            val fadeIntent = android.content.Intent(this, DopamineFadeReceiver::class.java)
                            val fadePendingIntent = android.app.PendingIntent.getBroadcast(
                                this,
                                8888,
                                fadeIntent,
                                android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
                            )
                            alarmManager?.cancel(fadePendingIntent)
                            // v5.2.0: retirar el atardecer huérfano + volumen.
                            AtardecerOverlay.end(this)
                            Log.i("Fuego/Dopamine", "Fade cancelado")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }
                    "cancelPeajeAlarm" -> {
                        try {
                            peajeAlarmIntent?.let { alarmManager?.cancel(it) }
                            peajeAlarmFired = false
                            // Cancelar también el fade.
                            val fadeIntent = android.content.Intent(this, DopamineFadeReceiver::class.java)
                            val fadePendingIntent = android.app.PendingIntent.getBroadcast(
                                this,
                                8888,
                                fadeIntent,
                                android.app.PendingIntent.FLAG_IMMUTABLE or android.app.PendingIntent.FLAG_UPDATE_CURRENT
                            )
                            alarmManager?.cancel(fadePendingIntent)
                            AtardecerOverlay.end(this)
                            Log.i("Fuego/Peaje", "Alarma + fade cancelados")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }
                    "isAlarmFired" -> {
                        result.success(peajeAlarmFired)
                    }
                    // v14.64 · EL PROGRAMA DE SANGRE — Dart drena la
                    // decisión del peaje tomada en el overlay nativo
                    // (salir_ya · prorroga_salvado · prorroga_perdida ·
                    // timeout): una sola verdad, quien drena cobra.
                    "consumirPeajeDirecto" -> {
                        val duo = com.fuego.launcher.PeajeDirecto.consumir()
                        result.success(listOf(duo[0], duo[1]))
                    }
                    "consumePeajeExit" -> {
                        val decisiones = try {
                            FireState.drainPeajeExits()
                        } catch (_: Exception) { emptyList() }
                        result.success(decisiones)
                    }
                    // v16.2.0 · §3.E: la reentrada consulta el RESULTADO
                    // persistido de la sangre (sin consumirlo) y lo limpia
                    // tras mostrarlo — ninguna alarma tardía lo repite y
                    // el contador jamás se reinicia.
                    "peekSangreResult" -> {
                        val sp = getSharedPreferences("fuego_fire_state", MODE_PRIVATE)
                        result.success(sp.getString("sangre_result", "") ?: "")
                    }
                    "limpiarSangreResult" -> {
                        getSharedPreferences("fuego_fire_state", MODE_PRIVATE)
                            .edit().remove("sangre_result").apply()
                        result.success(true)
                    }
                    // ── v4.4.0 (GUARDIA 2.0): PUERTA nativa ────────────
                    // Dart pregunta al volver a primer plano; si había
                    // una elección de pase, la consume y la concede.
                    "consumePassWallRequest" -> {
                        if (passWallRequest) {
                            val payload = hashMapOf(
                                "minutes" to passWallMinutes,
                                "package" to passWallPkg
                            )
                            passWallRequest = false
                            passWallMinutes = 0
                            passWallPkg = ""
                            result.success(payload)
                        } else {
                            result.success(null)
                        }
                    }
                    // ── v6.9.13 (LA CONCESIÓN TRANQUILA): la cola de la carta ──
                    // Dart pregunta al despertar (onResume del launcher):
                    // si la carta concedió pases en silencio, la economía
                    // canónica los booka AQUÍ (coste, contadores, notario).
                    // Devuelve "pkg;minutos;expiryEpochMs" por concesión
                    // y VACÍA la cola del disco — quien drena, booka.
                    // v14.41 · LA COLA DEL VOLVER — la carta encoló sus
                    // VOLVERES (web o nativa); Dart los drena al despertar
                    // y la ruleta del alma nace con su vuelo.
                    "drainVolverFuegos" -> {
                        val volvers = try {
                            FireState.drainVolverFuegos()
                        } catch (_: Exception) {
                            emptyList()
                        }
                        if (volvers.isNotEmpty()) {
                            Log.i("Fuego/Volver", "VOLVERES pendientes: ${volvers.size} — la ruleta los espera")
                        }
                        result.success(volvers)
                    }
                    "consumeCardPassGrant" -> {
                        val grants = try {
                            FireState.drainCardPassGrants()
                        } catch (_: Exception) {
                            emptyList()
                        }
                        if (grants.isNotEmpty()) {
                            Log.i("Fuego/Muro", "CONCESIONES TRANQUILAS pendientes: ${grants.size} — a la economía de Dart")
                        }
                        result.success(grants)
                    }
                    // ── v4.7.0 (MOTOR RPE): RESISTENCIA en la puerta ─────
                    // El usuario pulsó «VOLVER AL FUEGO · GRATIS» en el
                    // muro: batalla de fricción GANADA. Dart la consume al
                    // volver a primer plano y paga el +4 con celebración
                    // variable (canon §13). Mismo patrón del pase.
                    // v6.9.24 (LA LEY ANTIFARMO + EL VUELO DEL TOUR): el
                    // método ahora devuelve un MAPA — {resisted: bool,
                    // package: str}: resisted solo es true cuando la LEY
                    // dejó pagar (el slot se consumió en el gesto, en la
                    // carta); el paquete sirve para el conteo honesto de
                    // batallas (Dart cuenta TODAS, paga solo las legales).
                    "consumeWallResisted" -> {
                        val resisted = wallResisted
                        val pkg = wallResistedPkg
                        wallResisted = false
                        wallResistedPkg = ""
                        result.success(hashMapOf(
                            "resisted" to resisted,
                            "package" to pkg
                        ))
                    }
                    // ── v4.1.0: ALARMA NATIVA DEL PASE MINDFUL ──────────────
                    // Réplica del patrón del peaje + expiración atómica.
                    // El timer de Dart se congela en segundo plano; esto NO.
                    "schedulePassAlarm" -> {
                        val durationSeconds = (call.argument<Int>("durationSeconds") ?: 300)
                        val appPackage = call.argument<String>("appPackage") ?: ""
                        try {
                            val alarmIntent = android.content.Intent(this, PassAlarmReceiver::class.java).apply {
                                putExtra("APP_PACKAGE", appPackage)
                            }
                            val pendingIntent = android.app.PendingIntent.getBroadcast(
                                this,
                                7779, // distinto del peaje (7777) y del fade (8888)
                                alarmIntent,
                                android.app.PendingIntent.FLAG_IMMUTABLE or
                                    android.app.PendingIntent.FLAG_UPDATE_CURRENT
                            )
                            passAlarmIntent = pendingIntent
                            val triggerAtMillis =
                                android.os.SystemClock.elapsedRealtime() + durationSeconds * 1000L
                            try {
                                alarmManager?.setExactAndAllowWhileIdle(
                                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                    triggerAtMillis,
                                    pendingIntent
                                )
                            } catch (e: SecurityException) {
                                alarmManager?.set(
                                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                                    triggerAtMillis,
                                    pendingIntent
                                )
                            }
                            Log.i("Fuego/PassAlarm", "Alarma de pase programada: ${durationSeconds}s ($appPackage)")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }
                    "cancelPassAlarm" -> {
                        try {
                            passAlarmIntent?.let { alarmManager?.cancel(it) }
                            Log.i("Fuego/PassAlarm", "Alarma de pase cancelada")
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("ALARM_ERROR", e.message, null)
                        }
                    }
                    // v4.1.0: expiración del pase con candado atómico. La llama
                    // el timer de Dart al llegar a 0; si la alarma nativa ya
                    // expulsó (proceso congelado), consumePassExpiry() devuelve
                    // false y NO se expulsa dos veces.
                    "expirePass" -> {
                        try {
                            // Cancelar la alarma: el pase termina aquí.
                            passAlarmIntent?.let { alarmManager?.cancel(it) }
                            // v6.8.0: la expulsión canónica PiP-aware (velo
                            // negro + FuegoPip), con el MISMO candado que la
                            // alarma y la purga — el ganador expulsa solo.
                            val candidates = mutableSetOf<String>()
                            val pkg = call.argument<String>("appPackage")
                            if (!pkg.isNullOrEmpty()) candidates.add(pkg)
                            candidates.addAll(FireState.snapshotEnemies())
                            val expelled = FuegoPip.expelOnExpiry(this, candidates)
                            Log.i("Fuego/PassAlarm", "expirePass (Dart): expelled=$expelled")
                            result.success(expelled)
                        } catch (e: Exception) {
                            result.error("PASS_EXPIRE_ERROR", e.message, null)
                        }
                    }
                    // v2.9.0: verificar si se usó la Prórroga de Sangre.
                    "isBloodExtensionUsed" -> {
                        result.success(FireState.isBloodExtensionUsed())
                    }
                    // v2.9.0: resetear el flag de Prórroga de Sangre.
                    "resetBloodExtension" -> {
                        FireState.resetBloodExtension()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: brightness (v1.7.0 — Dopamine Fade legal) ──
        // v1.7.0 FIX 3: reducir brillo de pantalla progresivamente.
        // Esto es 100% legal (no requiere SYSTEM_ALERT_WINDOW ni Accessibility).
        // WindowManager.LayoutParams.screenBrightness es una API pública de Android.
        // Solo afecta a esta Activity (no a apps externas), pero combinado con
        // el overlay de Flutter (Container black.withOpacity) da el efecto completo.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BRIGHTNESS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setBrightness" -> {
                        val brightness = (call.argument<Double>("brightness") ?: 1.0)
                            .toFloat().coerceIn(0.0f, 1.0f)
                        try {
                            val params = window.attributes
                            params.screenBrightness = brightness
                            window.attributes = params
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("BRIGHTNESS_ERROR", e.message, null)
                        }
                    }
                    "restoreBrightness" -> {
                        try {
                            val params = window.attributes
                            params.screenBrightness = android.view.WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                            window.attributes = params
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("BRIGHTNESS_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── v6.9.24 · EL NAVEGANTE (portado de v6.9.23 EL RUMBO) ────────
        // El navegador blindado de la casa. Dart pide abrirlo (brújula de
        // la home / búsqueda rápida del swipe arriba); el nativo lo lanza
        // con su tarea propia. `query` opcional: si viene, el Navegante
        // nace con esa búsqueda ya escrita en la barra y disparada.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NAVEGANTE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNavegante" -> {
                        // v15.19.3+ · F1 (vídeo 2, auditoría): la pref
                        // «browser» era un residuo huérfano de la era
                        // v10-v14 (ninguna versión la escribe — grep
                        // exhaustivo) que desviaba TODAS las búsquedas
                        // de la casa al navegador del sistema con
                        // success(true): en el aparato del Director,
                        // Brave. La ley del Director es otra: las
                        // búsquedas de la casa abren EL NAVEGANTE de la
                        // casa; el sistema es SÓLO el respaldo cuando
                        // el canal muere (el fallback de casa_bridge ya
                        // vive para eso). La pref residual se purga.
                        val query = call.argument<String>("query")
                        val url = call.argument<String>("url")
                        try {
                            val prefs = getSharedPreferences(
                                "fuego_navegante", Context.MODE_PRIVATE
                            )
                            if (prefs.contains("browser")) {
                                prefs.edit().remove("browser").apply()
                            }
                            val intent = android.content.Intent(
                                this, NaveganteActivity::class.java
                            ).addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                            if (!query.isNullOrBlank()) {
                                intent.putExtra("fuego_query", query)
                            }
                            if (!url.isNullOrBlank()) {
                                intent.putExtra("fuego_url", url)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("NAVEGANTE_ERROR", e.message, null)
                        }
                    }
                    // v10.0.0: las preferencias del Navegante (motor de
                    // búsqueda, adblock, gate, oscuro forzado) viven en
                    // el nativo — Dart las escribe desde Ajustes .85.
                    "setPref" -> {
                        val k = call.argument<String>("k") ?: ""
                        val v = call.argument<String>("v") ?: ""
                        if (k.isNotEmpty()) {
                            getSharedPreferences("fuego_navegante", Context.MODE_PRIVATE)
                                .edit().putString(k, v).apply()
                        }
                        result.success(true)
                    }
                    // v6.9.25: los minutos pagados en el GATE del Navegante
                    // que la economía canónica aún no ha cobrado. Lee y VACÍA
                    // la lista d0 del trasplante (consumo atómico).
                    "consumeNavegantePays" -> {
                        val minutos = NaveganteBridge.consumePaidMinutes()
                        result.success(minutos)
                    }
                    // v6.9.25: espejo del contador del gate — Dart alimenta
                    // «pases disponibles hoy» igual que en la .23.
                    "setPassesAvailable" -> {
                        val count = call.argument<Int>("count") ?: 3
                        NaveganteBridge.setPassesAvailable(count)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: haptic (v2.3.0 — Vibración nativa con patrón) ──
        // Para intensidad "alta" del HapticService, usamos Vibrator nativo
        // con VibrationEffect.createWaveform para patrones más contundentes.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HAPTIC_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "vibratePattern" -> {
                        try {
                            val patternList = call.argument<List<Int>>("pattern") ?: listOf(0, 50)
                            val pattern = patternList.map { it.toLong() }.toLongArray()
                            val vibrator = getSystemService(VIBRATOR_SERVICE) as? android.os.Vibrator
                            if (vibrator != null && vibrator.hasVibrator()) {
                                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                    val effect = android.os.VibrationEffect.createWaveform(pattern, -1)
                                    vibrator.vibrate(effect)
                                } else {
                                    @Suppress("DEPRECATION")
                                    vibrator.vibrate(pattern, -1)
                                }
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("HAPTIC_ERROR", e.message, null)
                        }
                    }
                    "vibrateOneShot" -> {
                        try {
                            val ms = (call.argument<Int>("milliseconds") ?: 50).toLong()
                            val vibrator = getSystemService(VIBRATOR_SERVICE) as? android.os.Vibrator
                            if (vibrator != null && vibrator.hasVibrator()) {
                                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                    val effect = android.os.VibrationEffect.createOneShot(ms, android.os.VibrationEffect.DEFAULT_AMPLITUDE)
                                    vibrator.vibrate(effect)
                                } else {
                                    @Suppress("DEPRECATION")
                                    vibrator.vibrate(ms)
                                }
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("HAPTIC_ERROR", e.message, null)
                        }
                    }
                    "cancel" -> {
                        try {
                            val vibrator = getSystemService(VIBRATOR_SERVICE) as? android.os.Vibrator
                            vibrator?.cancel()
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("HAPTIC_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: games (v2.7.4 — detección automática de juegos) ──
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GAMES_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listGames" -> {
                        // v6.3.0 (AUDITORÍA · JANK DE ARRANQUE): la detección
                        // de juegos (queryIntentActivities + getApplicationInfo
                        // por app) corría en el HILO PRINCIPAL — 500 ms+ de
                        // congelón en cada arranque con 100+ apps instaladas
                        // (justo mientras se dibuja el primer frame). Ahora
                        // corre en un worker y responde por el callback del
                        // canal (mismo patrón que el NTP de arriba). El
                        // comentario de GameDetector por fin dice la verdad.
                        Thread {
                            try {
                                val games = GameDetector.listInstalledGames(applicationContext)
                                runOnUiThread { result.success(games) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("GAMES_ERROR", e.message, null)
                                }
                            }
                        }.start()
                    }
                    "isGame" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        result.success(GameDetector.isGame(applicationContext, pkg))
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: distractors (v6.9.12 — EL CATÁLOGO COMPLETO) ──
        // Navegadores (curados + el POR DEFECTO del usuario, LA ruta de
        // fuga universal) y apps que se declaran SOCIAL/VIDEO por
        // categoría oficial. Mismo contrato que games: worker aparte
        // ( PackageManager es lento con 100+ apps), respuesta por el
        // callback del canal, fallback vacío en silencio.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DISTRACTORS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listDistractors" -> {
                        Thread {
                            try {
                                val out = LinkedHashSet<String>()
                                out.addAll(
                                    DistractorDetector.listInstalledBrowsers(
                                        applicationContext
                                    )
                                )
                                out.addAll(
                                    DistractorDetector.listInstalledCategoryDistractions(
                                        applicationContext
                                    )
                                )
                                val list = out.toList()
                                Log.i(
                                    "Fuego/Distractors",
                                    "Distracciones instaladas: ${list.size}"
                                )
                                runOnUiThread { result.success(list) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("DISTRACTORS_ERROR", e.message, null)
                                }
                            }
                        }.start()
                    }
                    "isDistractor" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        result.success(
                            DistractorDetector.isBrowser(applicationContext, pkg) ||
                                    DistractorDetector.isCategoryDistraction(
                                        applicationContext, pkg
                                    )
                        )
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── MethodChannel: guardian (v6.9.12 — LA JUSTICIA DE LA LIGA) ──
        // EL LIBRO DEL GUARDIÁN: el Testigo (WitnessService) pregunta por
        // aquí si el guardián vive y cuántos minutos firmó HOY. Sin
        // latidos → día NO testificado → racha congelada + liga cerrada
        // («el que apaga al árbitro con la batería, no juega el
        // partido»). Barato: lecturas de SharedPreferences.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GUARDIAN_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAlive" ->
                        result.success(MuroService.latidoFresco(applicationContext))
                    "isBatteryExempt" ->
                        result.success(MuroService.isBatteryExempt(applicationContext))
                    "ledgerMinutes" -> {
                        // dayKeyMs (época, corte 04:00) opcional — sin
                        // argumento se lee HOY (mismo corte que Dart).
                        val dayKey = (call.arguments as? Number)?.toLong()
                            ?: MuroService.guardianDayKeyMs()
                        result.success(
                            MuroService.minutosGuardian(applicationContext, dayKey)
                        )
                    }
                    "batteryExemptAtBeat" ->
                        result.success(
                            MuroService.bateriaExentaEnLibro(applicationContext)
                        )
                    "requestBatteryWhitelist" -> {
                        // Desde la UI de Dart (foreground): el diálogo
                        // nativo de exención. El one-shot diario lo lleva
                        // onResume; esta es la puerta MANUAL de la UI.
                        val ok = try {
                            val intent = MuroService.batteryExemptionIntent(this)
                            if (intent != null) {
                                startActivity(intent)
                                true
                            } else false
                        } catch (_: Exception) {
                            false
                        }
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }

        // ─── EventChannel: eventos de pantalla ────────────────────
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, SCREEN_EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    val filter = IntentFilter().apply {
                        addAction(Intent.ACTION_SCREEN_OFF)
                        addAction(Intent.ACTION_SCREEN_ON)
                        addAction(Intent.ACTION_USER_PRESENT)
                    }
                    // v2.9.13 FIX: usar try/catch + RECEIVER_NOT_EXPORTED.
                    try {
                        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                            registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
                        } else {
                            @Suppress("UnspecifiedRegisterReceiverFlag")
                            registerReceiver(screenReceiver, filter)
                        }
                    } catch (e: IllegalArgumentException) {
                        Log.w("Fuego/MainActivity", "screenReceiver ya registrado en onListen: ${e.message}")
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    try {
                        unregisterReceiver(screenReceiver)
                    } catch (e: Exception) {
                    }
                }
            })
    }

    // v1.7.0: detectar cuando la alarma del peaje trae la app al frente.
    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        // FASE 4 · la casa nativa volvió a llamar con una ruta nueva: el
        // motor YA vive (onNewIntent solo ocurre con la activity viva).
        leerRutaDelIntent(intent)
        entregarRutaSiPendiente()
        if (intent.getBooleanExtra("PEAJE_ALARM_FIRED", false)) {
            peajeAlarmFired = true
            Log.i("Fuego/Peaje", "Alarma DISPARADA — expulsión forzosa")
        }
        // v4.4.0: PUERTA nativa → Flutter concede el pase canónico.
        if (intent.getBooleanExtra("PASS_WALL_REQUEST", false)) {
            passWallMinutes = intent.getIntExtra("PASS_WALL_MINUTES", 0)
            passWallPkg = intent.getStringExtra("blocked_package") ?: ""
            passWallRequest = passWallMinutes > 0 && passWallPkg.isNotEmpty()
            Log.i("Fuego/Muro", "PUERTA → pase de $passWallMinutes min para $passWallPkg")
        }
        // v4.7.0 (MOTOR RPE): el usuario RESISTIÓ en la puerta del muro.
        if (intent.getBooleanExtra("WALL_RESISTED", false)) {
            wallResisted = true
            wallResistedPkg = intent.getStringExtra("WALL_RESISTED_PKG") ?: ""
            Log.i("Fuego/Muro", "RESISTENCIA → batalla ganada (+4 canónico · ley antifarmeo)")
        }
        // v14.46 · EL VOLVER DE LA CARTA, AL INSTANTE — la app no se
        // pausó (la carta flotaba sobre la casa): el drenaje viaja
        // por SU canal y la ruleta del alma cobra su vuelo ya.
        if (intent.getBooleanExtra("VOLVER_NACE", false)) {
            try { canalVolver?.invokeMethod("nacer", null) } catch (_: Exception) {}
        }
        // v14.64 · LA GUÍA DEL CAJÓN — la carta de 0 pases pidió el
        // cajón: la casa abre su puerta al respirar.
        if (intent.getBooleanExtra("ABRIR_CAJON", false)) {
            try { canalCajon?.invokeMethod("abrir", null) } catch (_: Exception) {}
        }
        setIntent(intent)
    }

    // ═══════════════════════════════════════════════════════════════
    // v13.1.0 (LA CASA NATIVA) · EL BANNER DEL MURO MUERE.
    //
    // El Director: «accesibilidad no se debe pedir, me sale un
    // mensaje de rearmar el muro». El Vigía (AccessibilityService)
    // salió del manifest — Android 13+ lo marca «Ajuste restringido»
    // en APKs fuera de Play y pedirlo era prometer lo imposible.
    // EL MURO NO DESCANSA: MuroService (UsageStats + re-barrido de
    // 30 s) es el guardián eterno, y la carta nace AL INSTANTE en
    // los lanzamientos que nacen de la casa (canal enemyLaunching).
    // ═══════════════════════════════════════════════════════════════

    /// v15.9.1 · push best-effort del peaje directo a Dart (el motor
    /// puede aún no estar listo: el PULL del resume cubre ese caso).
    fun notificarPeajeDirecto() {
        try {
            val eng = flutterEngine ?: return
            io.flutter.plugin.common.MethodChannel(
                eng.dartExecutor.binaryMessenger,
                "com.fuego.launcher/peaje_directo"
            ).invokeMethod("abrir", null)
        } catch (_: Exception) {}
    }

    override fun onResume() {
        super.onResume()
        INSTANCE = this
        // v14.65 · §7 · el usuario volvió a la casa: el aviso del fuego
        // que esperaba se retira (el vuelo está naciendo ya).
        try {
            (getSystemService(Context.NOTIFICATION_SERVICE)
                    as android.app.NotificationManager).cancel(4781)
        } catch (_: Exception) {}
        // v6.9.25 (EL NAVEGANTE DE VERDAD): attach del FireState del
        // TRASPLANTE (classes2.dex — el Navegante real de la .23). Sus
        // estáticos restauran del MISMO disco (fuego_fire_state) que
        // nuestro FireState; sin esto, su gate leería memoria vacía.
        // Barato, idempotente, nunca fatal (NaveganteBridge traga todo).
        try { NaveganteBridge.attach(this) } catch (_: Exception) {}
        // v4.4.0: mantener EL MURO vivo (motor sin accesibilidad).
        MuroService.start(this)
        // v17.7.2 · LA CASA ES EL HOME (auditoría nativa #2 — mandato P0
        // «el launcher bloqueado»): al volver al launcher, TODA carta
        // flotante se retira YA. El único dropper vivo era el
        // EV_RESUMED del propio paquete en el tick del Faro — si el
        // OEM estrangla queryEvents (issue 309104474), la carta quedaba
        // con su dim 0.45 y su zona táctil SOBRE el launcher hasta
        // 15–19 s. El resume de la casa es evidencia de partida
        // GRATUITA: idempotente, sin costo, sin bucle (drop jamás
        // relanza activities).
        try { PaseFlotante.drop() } catch (_: Exception) {}
        try { AtardecerOverlay.cancelReflejo(this) } catch (_: Exception) {}
        // v10.0.0 «EL NAVEGANTE»: precalentar LA CARTA .85 — la casa
        // ya sirve /flotante (CasaViva.url viva desde el bootstrap de
        // Dart); con la WebView ya respirando, la próxima tentación
        // nace en milisegundos, no en una carga de página.
        try { PaseFlotante.precalentar(this) } catch (_: Exception) {}
        // v15.9 · EL PEAJE DIRECTO DEL CUARTO INTENTO — la carta-guía
        // (o el propio Muro con 0 pases) trajo el paquete enemigo: la
        // casa abre PeajeScreen YA (la misma respiración del cajón).
        try {
            val directo = intent?.getStringExtra("PEAJE_DIRECTO")
            if (!directo.isNullOrEmpty()) {
                intent.removeExtra("PEAJE_DIRECTO")
                val label = try {
                    packageManager.getApplicationLabel(
                        packageManager.getApplicationInfo(directo, 0)).toString()
                } catch (_: Exception) { directo }
                PeajeDirecto.abrir(this, directo, label)
            }
        } catch (_: Exception) {}

        // v15.9.1 · LA CORTESÍA DEL PUSH — PeajeDirecto.abrir dejó el
        // paquete pendiente; si el motor ya respira, avisa por el canal
        // (la casa también drena por PULL al respirar: doble vía, cero
        // pérdidas). flutterEngine vive AQUÍ, dentro de la actividad.
        try { notificarPeajeDirecto() } catch (_: Exception) {}
        // v15.0.0 · LA BATERÍA SIN FRICCIÓN (investigación del
        // Director: «¿puede el blindaje vivir SIN el permiso de sin
        // restricciones? genera fricción»). Respuesta honesta:
        //   · Android puro: SÍ — un FGS specialUse con notificación
        //     viva NO es matado por Doze/standby (el muro sondea
        //     SOLO con pantalla encendida: cero coste en reposo), y
        //     la cadena de revivir (cada HOME + watchdog 2,5 min +
        //     boot + MY_PACKAGE_REPLACED) sostiene el guardián sin
        //     NINGÚN permiso extra.
        //   · OEM agresivos (Xiaomi/HyperOS, Samsung, Huawei,
        //     OPPO/vivo): SUS gestores propios matan servicios
        //     aun «optimizado» — y algunos aun exento. La exención
        //     AOSP ayuda, pero pedirle a TODOS el diálogo nativo
        //     TODOS LOS DÍAS era la fricción denunciada.
        // LA NUEVA LEY: el diálogo nativo se pide SOLO con
        // EVIDENCIA (el guardián murió ≥2 veces en 7 días a manos
        // del OEM), en OEM agresivos, como máx. 1 vez/7 días. En
        // Android puro, JAMÁS: el guardián vive sin exención y el
        // usuario no ve un diálogo que no necesita.
        try { MuroService.pedirExencionBateriaConEvidencia(this) } catch (_: Exception) {}
        // v15.0.0 · LA SALUD DE LAS ALARMAS — Android 14+ niega
        // SCHEDULE_EXACT_ALARM por defecto a las apps que apuntan a
        // 34+: la expiración del pase, el atardecer T-30 y el propio
        // watchdog revive caen a set() INEXACTO (lotes de ~15 min en
        // Doze) SIN que nadie lo supiera. Con enemigas armadas y el
        // permiso negado, se ofrece UNA VEZ el ajuste «Alarmas y
        // recordatorios» (Activity del sistema, desde primer plano).
        try { MuroService.pedirAlarmasExactasUnaVez(this) } catch (_: Exception) {}
        // v6.8.0 (EL FUNDIDO): la casa llegó al frente. Si el velo del
        // atardecer está congelado en negro (expulsión de un pase),
        // los ojos se abren: fundido de vuelta — la transición que
        // pidió el Director. Si el engranaje de FuegoPip sigue
        // girando, él avisará al terminar.
        try { AtardecerOverlay.maybeRelease(this) } catch (_: Exception) {}
        // v1.7.0: verificar si la alarma del peaje disparó mientras estábamos en background.
        if (intent?.getBooleanExtra("PEAJE_ALARM_FIRED", false) == true) {
            peajeAlarmFired = true
            Log.i("Fuego/Peaje", "Alarma detectada en onResume")
        }
        // v4.4.0: PUERTA nativa (arranque frío, sin onNewIntent).
        if (intent?.getBooleanExtra("PASS_WALL_REQUEST", false) == true) {
            passWallMinutes = intent.getIntExtra("PASS_WALL_MINUTES", 0)
            passWallPkg = intent.getStringExtra("blocked_package") ?: ""
            passWallRequest = passWallMinutes > 0 && passWallPkg.isNotEmpty()
        }
        // v4.7.0 (MOTOR RPE): resistencia detectada en arranque frío
        // (el proceso pudo morir entre el muro y esta onResume).
        if (intent?.getBooleanExtra("WALL_RESISTED", false) == true) {
            wallResisted = true
            wallResistedPkg = intent.getStringExtra("WALL_RESISTED_PKG") ?: ""
        }
        // v14.64 · LA GUÍA DEL CAJÓN en arranque frío (sin onNewIntent).
        if (intent?.getBooleanExtra("ABRIR_CAJON", false) == true) {
            try { canalCajon?.invokeMethod("abrir", null) } catch (_: Exception) {}
        }
        if (eventSink != null) {
            try {
                // v2.9.13 FIX: verificar si ya está registrado antes de registrar.
                // Antes, se registraba dos veces (onListen + onResume) → crash.
                val filter = IntentFilter().apply {
                    addAction(Intent.ACTION_SCREEN_OFF)
                    addAction(Intent.ACTION_SCREEN_ON)
                    addAction(Intent.ACTION_USER_PRESENT)
                }
                // Usar try/catch para evitar crash si ya está registrado.
                try {
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                        registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
                    } else {
                        @Suppress("UnspecifiedRegisterReceiverFlag")
                        registerReceiver(screenReceiver, filter)
                    }
                } catch (e: IllegalArgumentException) {
                    // Ya registrado — ignorar.
                    Log.w("Fuego/MainActivity", "screenReceiver ya registrado: ${e.message}")
                }
            } catch (e: Exception) {
            }
        }
    }

    override fun onPause() {
        super.onPause()
        try {
            unregisterReceiver(screenReceiver)
        } catch (e: Exception) {
        }
    }

    // v2.9.33 CORONACIÓN — resultado del diálogo RoleManager.ROLE_HOME.
    // No hace falta notificar a Dart: al cerrarse el diálogo la activity
    // pasa por onResume → el WidgetsBindingObserver de la coronación
    // re-comprueba isDefaultLauncher y el CTA pasa a CONTINUAR solo.
    @Deprecated("Deprecated in Java")
    // ─── v13.4 · LA GALERÍA DE VERDAD (canal del WebView) ──────────
    // v17.9.2 · EL PHOTO PICKER DE VERDAD — Google Play rechaza
    // READ_MEDIA_IMAGES para elegir UNA imagen puntual; el permiso
    // ya no se declara. API 33+: selector nativo de fotos de Android
    // (MediaStore.ACTION_PICK_IMAGES — sin permiso, sin chooser).
    // API < 33: el SAF de siempre (ACTION_GET_CONTENT), que tampoco
    // necesita permiso. Fábrica rota de OEM: si el picker nativo no
    // existe, se cae al SAF con el chooser clásico «ELIGE TU FUEGO».
    private var galeriaResult: MethodChannel.Result? = null

    private fun registrarCanalGaleria(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fuego/galeria")
            .setMethodCallHandler { call, result ->
                if (call.method == "abrir") {
                    if (galeriaResult != null) {
                        result.error("ocupado", "la galería ya está abierta", null)
                        return@setMethodCallHandler
                    }
                    galeriaResult = result
                    val intent = if (android.os.Build.VERSION.SDK_INT >= 33) {
                        // Photo Picker nativo: una foto puntual, CERO permisos.
                        android.content.Intent(android.provider.MediaStore.ACTION_PICK_IMAGES).apply {
                            type = "image/*"
                        }
                    } else {
                        // El SAF clásico: tampoco necesita permiso.
                        android.content.Intent(android.content.Intent.ACTION_GET_CONTENT).apply {
                            addCategory(android.content.Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                        }
                    }
                    try {
                        startActivityForResult(intent, 4711)
                    } catch (e: android.content.ActivityNotFoundException) {
                        // OEM sin picker sano → SAF con chooser, mismo 4711:
                        // el resultado nace por la MISMA puerta (onActivityResult).
                        try {
                            val saf = android.content.Intent(android.content.Intent.ACTION_GET_CONTENT).apply {
                                addCategory(android.content.Intent.CATEGORY_OPENABLE)
                                type = "image/*"
                            }
                            startActivityForResult(
                                android.content.Intent.createChooser(saf, "ELIGE TU FUEGO"),
                                4711
                            )
                        } catch (e2: android.content.ActivityNotFoundException) {
                            galeriaResult = null
                            result.error("sin_galeria", "no hay app de galería", null)
                        }
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == 4711) {
            val res = galeriaResult
            galeriaResult = null
            if (res != null) {
                val uri = data?.data
                if (resultCode == android.app.Activity.RESULT_OK && uri != null) {
                    try {
                        // v15.19.3+ · F2a (auditoría): el takePersistableUriPermission
                        // (uri, 0) era un no-op doble (modeFlags 0 no persiste nada
                        // y ACTION_GET_CONTENT no trae el flag persistable) cuya
                        // SecurityException se tragaba en silencio — retirado. La
                        // foto de la casa vive como data:URI en localStorage y no
                        // necesita este grant.
                    } catch (_: SecurityException) {
                    }
                    res.success(uri.toString())
                } else {
                    res.success(null)
                }
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
        // v14.60 · §2 EL VEREDICTO DE LA DESINSTALACIÓN — tanto si el
        // Director CONFIRMÓ (RESULT_OK: Android ya desinstaló y el
        // receptor de paquetes refresca) como si CANCELÓ (RESULT_FIRST_USER:
        // nada cambió), el cajón se reconcilia con la verdad: cero
        // fantasmas, cero estados muertos (algunos OEM no disparan el
        // broadcast PACKAGE_REMOVED cuando el diálogo nació de un
        // startActivityForResult — este es el segundo testigo).
        if (requestCode == REQ_DESINSTALAR) {
            try {
                val ok = resultCode == android.app.Activity.RESULT_OK
                Log.i("Fuego/Cajón",
                    "Diálogo de desinstalación cerrado — confirmado: $ok")
                canalPaquetes?.invokeMethod("cambio", data?.data?.schemeSpecificPart ?: "")
            } catch (_: Exception) {}
        }
        if (requestCode == REQ_ESCUDO_VPN) {
            // v17.7 · LA EXCLUSIÓN REAL DE VPN: sin servicio compilado
            // este consentimiento ya no nace (el canal "pedirPermiso"
            // responde false sin abrir diálogo). Si una intención vieja
            // llegara aquí, la respuesta honesta es «no»: nada se
            // enciende y la UI lo entiende sin excepción alguna.
            try {
                canalEscudo?.invokeMethod("consentimiento", false)
            } catch (_: Exception) {}
        }
        if (requestCode == REQ_HOME_ROLE) {
            try {
                val rm = getSystemService(android.app.role.RoleManager::class.java)
                val held = rm?.isRoleHeld(android.app.role.RoleManager.ROLE_HOME) ?: false
                Log.i("Fuego/Corona", "Diálogo App de inicio cerrado — ¿DOPAMINE DETOX PHONE es el launcher? $held")
            } catch (e: Exception) {
                Log.w("Fuego/Corona", "No se pudo leer el rol HOME: ${e.message}")
            }
        }
    }

    override fun onDestroy() {
        // v14.56 · el vigía del jardín de apps se retira con la casa.
        try { unregisterReceiver(receptorPaquetes) } catch (_: Exception) {}
        // v1.4.0: al destruir la actividad, restaurar el volumen si estaba fadeado.
        try {
            val am = audioManager ?: (getSystemService(AUDIO_SERVICE) as AudioManager).also {
                audioManager = it
            }
            if (savedMusicVolume >= 0) {
                val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                am.setStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    savedMusicVolume.coerceAtMost(maxVol),
                    0
                )
                savedMusicVolume = -1
            }
        } catch (e: Exception) {
        }
        try {
            unregisterReceiver(screenReceiver)
        } catch (e: Exception) {
        }
        eventSink = null
        INSTANCE = null
        super.onDestroy()
    }

    /// Verifica si tenemos permiso para escribir en Settings.Secure.
    private fun checkSecureSettingsPermission(): Boolean {
        return try {
            val cr = applicationContext.contentResolver
            val current = Settings.Secure.getInt(cr, "accessibility_display_daltonizer_enabled", 0)
            Settings.Secure.putInt(cr, "accessibility_display_daltonizer_enabled", current)
            true
        } catch (e: SecurityException) {
            false
        } catch (e: Exception) {
            false
        }
    }

    /**
     * v4.3.0 (FASE BLINDAJE): EL NOTARIO — auditoría de uso en un rango.
     *
     * Lee UsageStatsManager.queryAndAggregateUsageStats(start, end), que
     * devuelve AGREGADOS por app (totalTimeInForeground). Elección técnica
     * deliberada: los docs oficiales de Android indican que los AGREGADOS
     * diarios/semanales sobreviven semanas en el sistema, mientras que los
     * EVENTOS (queryEvents) solo se conservan "unos pocos días". Para una
     * auditoría retroactiva al cierre del día, los agregados son la única
     * memoria fiable.
     *
     * FÓRMULA (canon v3.1):
     *   fugaMs = max(0, enemiga_total − tiempo_en_pases)
     * El tiempo en pases lo lleva Dart (FireService._passSecondsToday) y se
     * pasa como argumento: pases mindful + cuarto intento + prórroga.
     *
     * Sin PACKAGE_USAGE_STATS concedido, Dart ni siquiera llama a esto
     * (hasUsageStatsPermission = false → notario inactivo, degradación
     * honesta: la liga sigue protegida por el testigo de accesibilidad).
     */
    /**
     * v14.54 · EL ESPEJO DE VERDAD — el uso de una semana, en dos
     * cestos: apps del MURO (en FUEGO sólo se usan con pase/peaje)
     * y apps NORMALES. El launcher y el system UI no cuentan: el
     * espejo mira al USUARIO, no a la casa que lo protege.
     *
     * Misma fuente oficial que el notario (agregados por app, que
     * según los docs de Android sobreviven semanas) — sin permiso
     * PACKAGE_USAGE_STATS Dart ni siquiera llama aquí.
     */
    private fun weekUsageRange(
        startMs: Long,
        endMs: Long,
        walledPackages: Set<String>
    ): Map<String, Any> {
        val empty = mapOf("walledMs" to 0L, "normalMs" to 0L)
        if (startMs <= 0 || endMs <= startMs) return empty
        return try {
            val usm = getSystemService(android.content.Context.USAGE_STATS_SERVICE)
                    as? android.app.usage.UsageStatsManager ?: return empty
            val stats = usm.queryAndAggregateUsageStats(startMs, endMs)
            var walledMs = 0L
            var normalMs = 0L
            for ((pkg, st) in stats) {
                val ms = st.totalTimeInForeground
                if (ms <= 0) continue
                when {
                    pkg == packageName -> {}           // la casa no cuenta
                    pkg == "com.android.systemui" -> {} // el sistema tampoco
                    pkg in walledPackages -> walledMs += ms
                    else -> normalMs += ms
                }
            }
            Log.i("Fuego/Espejo",
                "Semana " +
                    java.text.SimpleDateFormat("yyyyMMdd", java.util.Locale.US)
                        .format(java.util.Date(startMs)) +
                    ": muro=${walledMs / 60000}m normales=${normalMs / 60000}m")
            mapOf("walledMs" to walledMs, "normalMs" to normalMs)
        } catch (e: Exception) {
            Log.e("Fuego/Espejo", "Error en weekUsage: ${e.message}")
            empty
        }
    }

    private fun auditUsageRange(
        startMs: Long,
        endMs: Long,
        restrictedPackages: Set<String>,
        passSeconds: Int
    ): Map<String, Any> {
        val empty = mapOf(
            "enemyMs" to 0L,
            "passMs" to 0L,
            "fugaMs" to 0L
        )
        if (startMs <= 0 || endMs <= startMs || restrictedPackages.isEmpty()) return empty
        return try {
            val usm = getSystemService(android.content.Context.USAGE_STATS_SERVICE)
                    as? android.app.usage.UsageStatsManager ?: return empty
            val stats = usm.queryAndAggregateUsageStats(startMs, endMs)
            var enemyMs = 0L
            for ((pkg, s) in stats) {
                if (pkg in restrictedPackages) {
                    enemyMs += s.totalTimeInForeground
                }
            }
            val passMs = passSeconds * 1000L
            val fugaMs = (enemyMs - passMs).coerceAtLeast(0L)
            Log.i("Fuego/Notario",
                "Auditoría ${java.text.SimpleDateFormat("yyyyMMdd", java.util.Locale.US)
                    .format(java.util.Date(startMs))}: " +
                "enemiga=${enemyMs / 1000}s pases=${passMs / 1000}s fuga=${fugaMs / 1000}s " +
                "(${restrictedPackages.size} apps vigiladas)")
            mapOf(
                "enemyMs" to enemyMs,
                "passMs" to passMs,
                "fugaMs" to fugaMs
            )
        } catch (e: Exception) {
            Log.e("Fuego/Notario", "Error en auditoría: ${e.message}")
            empty
        }
    }
}
