// android/app/src/main/kotlin/com/fuego/launcher/FireState.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.13 «LA CONCESIÓN TRANQUILA» — EL ESTADO DEL FUEGO
//   (+ la COLA DE LA CARTA: contabilidad diferida de los pases que la
//   carta concede en silencio — v6.9.1 EL REESCANEO, v5.2.0 LA DEMOLICIÓN).
//
// HISTORIA (por qué existe este archivo):
//   Desde v1.5.0 todo el estado compartido del bloqueo (pases, enemigas,
//   peaje, prórroga) vivía en el companion object de DopamineFadeService
//   — el AccessibilityService de la era del «Escudo». Con GUARDIA 2.0
//   (v4.4.0) MuroService empezó a LEER ese companion («una sola fuente
//   de verdad», decía el comentario), y con v5.0.0 el onboarding dejó
//   de pedir accesibilidad: el servicio dejó de instanciarse para toda
//   instalación nueva, pero 2.861 líneas de código muerto seguían
//   viajando en el APK y el Manifest seguía declarando un
//   AccessibilityService que ya nadie activaba.
//
//   v5.2.0: el servicio se DEMUELE. Su companion — lo único vivo que
//   quedaba dentro — emigra aquí como objeto puro. Sin Android, sin
//   ventana, sin permisos: solo estado @Volatile y candados. Cualquier
//   componente (Activity, Service, Receiver, futuro worker) puede
//   leerlo y escribirlo desde cualquier hilo.
//
// REGLA DE LA CASA: este objeto NUNCA toca ventanas, audio ni brillo.
// El que pinta es AtardecerOverlay; el que vigila es MuroService;
// el que decide es FireState.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.Context
import android.util.Log

object FireState {

    private const val TAG = "Fuego/FireState"

    // ── v6.3.0 (AUDITORÍA · MURO CIEGO TRAS REINICIO) ───────────────
    // FireState era 100 % memoria: tras un REBOOT (o la actualización
    // de la app), BootReceiver arrancaba MuroService con las listas
    // VACÍAS y nadie las restauraba hasta que el usuario abría FUEGO
    // a mano → podía abrir TikTok sin ningún bloqueo. Ahora el núcleo
    // del muro (enemigas + pase vigente) se persiste en prefs con cada
    // escritura y se restaura al arrancar el servicio.
    private const val PREFS = "fuego_fire_state"
    private const val K_RESTRICTED = "restricted_apps"
    private const val K_FULLY_BLOCKED = "fully_blocked_apps"
    private const val K_PASS_ACTIVE = "pass_active"
    private const val K_PASS_EXPIRY = "pass_expiry"
    // v14.63 · LA AUTORIDAD — el alcance del pase (universal vs SUS
    // opciones permitidas): la orden del Director («si no se utiliza
    // ninguna opción permitida del pase, expulsar»).
    private const val K_PASS_SCOPE_UNIVERSAL = "pass_scope_universal"
    private const val K_PASS_ALLOWED = "pass_allowed"
    // v16.1.1 · EL BOLSILLO (auditoría H2-pase): pases restantes de
    // hoy — antes NO se persistía y tras la muerte del proceso la
    // carta volvía a ofrecer 3 pases que Dart ya había gastado.
    private const val K_PASSES_AVAILABLE = "passes_available"
    // ── v17.7 · OPERACIÓN BLINDAJE TOTAL · LA CUENTA MONOTÓNICA ──
    // El pase vivía SOLO en reloj de pared (epoch): un salto de NTP
    // o de hora del sistema «vencía» el pase AL INSTANTE y el Muro
    // expulsaba al usuario mientras su cuenta atrás aún mostraba
    // minutos (la expulsión anticipada denunciada por el Director).
    // La alarma 7779 SIEMPRE fue monotónica (elapsedRealtime) — la
    // validez ahora también: dos anclas que mueren con el proceso,
    // y el reloj de pared queda como RESPALDO entre arranques.
    private const val K_PASS_ELAPSED_ANCHOR = "pass_elapsed_anchor"
    private const val K_PASS_ELAPSED_DEADLINE = "pass_elapsed_deadline"
    /// v17.7 · LA TREGUA DEL COMPARTIR (30 s exactos — mandato P0):
    /// identificador de sesión + vencimiento en reloj MONOTÓNICO
    /// (elapsedRealtime, inmune a NTP/hora del sistema) + sello de
    /// pared (sólo para descartar treguas de un arranque anterior).
    private const val K_TREGUA_SHARE_ID = "tregua_share_id"
    private const val K_TREGUA_SHARE_DEADLINE = "tregua_share_deadline"
    private const val K_TREGUA_SHARE_WALL = "tregua_share_wall"

    // v6.9.9 (EL PULSO · LA HUÉRFANA CON MEMORIA): el modo peaje también
    // se persiste — la alarma del fade del peaje reviviendo el proceso
    // (HyperOS) necesita saber que el peaje VIVÍA. Marca de tiempo: solo
    // revive si es fresco (≤ 10 min); un peaje viejo es un cadáver.
    private const val K_PEAJE_ACTIVE = "peaje_active"
    private const val K_PEAJE_AT = "peaje_at"
    private const val PEAJE_FRESH_MS = 600_000L

    // v6.9.13 (LA CONCESIÓN TRANQUILA): la cola de pases concedidos
    // desde LA CARTA (ventana flotante). El Director lo pidió: «al
    // elegir un tiempo, que simplemente se quite la ventana en vez de
    // relanzar la app — me lleva al inicio y pierdo mi progreso».
    // El pase se concede YA en el nativo (sin cambiar de tarea), y la
    // CONTABILIDAD canónica (economía Dart: coste de fuego, pases del
    // día, notario) se agenda AQUÍ para que Dart la book al despertar
    // (onResume). Formato: paquetes separados por '|' y campos por ';'
    // — pkg;minutos;expiryEpochMs — cadenas planas, sin JSON parser
    // (el de org.json no existe en un object puro y las alarmas pueden
    // revivir el proceso en cualquier siglo: cuanto menos dependa, mejor).
    private const val K_CARD_PASS_QUEUE = "card_pass_queue"
    // v14.41 · LA COLA DEL VOLVER — la carta encola su VOLVER aquí y el
    // puente de Dart la drena al volver a la casa (vía nativa: la
    // bandera localStorage dependía de un wrap que podía no existir).
    private const val K_VOLVER_QUEUE = "volver_queue"
    // v14.64 · LA SANGRE: decisiones del peaje tomadas por el overlay
    // nativo (salir_ya · prorroga_salvado · prorroga_perdida · timeout).
    private const val K_PEAJE_EXIT_QUEUE = "peaje_exit_queue"
    private const val CARD_PASS_QUEUE_MAX = 12

    @JvmField @Volatile var appContext: Context? = null

    /** v6.3.0: ancla el contexto de app y restaura el núcleo persistido.
     *  Llamar desde MuroService.onCreate() y MainActivity.onCreate(). */
    @JvmStatic fun attach(context: Context) {
        appContext = context.applicationContext
        try {
            val sp = appContext!!.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (restrictedApps.isEmpty()) {
                restrictedApps = sp.getStringSet(K_RESTRICTED, emptySet()) ?: emptySet()
            }
            if (fullyBlockedApps.isEmpty()) {
                fullyBlockedApps = sp.getStringSet(K_FULLY_BLOCKED, emptySet()) ?: emptySet()
            }
            if (!passActive && sp.getBoolean(K_PASS_ACTIVE, false)) {
                val expiry = sp.getLong(K_PASS_EXPIRY, 0L)
                // Solo revive si sigue vigente — un pase vencido durante
                // el reboot muere dignamente aquí.
                // v6.9.1 «EL REESCANEO» (EL PASE ZOMBI): un expiry == 0
                // NUNCA se revive. Era el pase sin tope de la era v2.8.4:
                // si Dart moría a mitad de pase (MIUI mata el launcher en
                // background), nada llamaba nunca a setPassActive(false) —
                // y el MURO quedaba CIEGO PARA SIEMPRE («entro a YouTube
                // desde recientes y puedo estar sin problema»). El reescaneo
                // de cada tick + esta puerta cerrada lo hacen imposible.
                if (expiry != 0L && System.currentTimeMillis() < expiry) {
                    passActive = true
                    passExpiryTime = expiry
                    // v14.63: el alcance revive con el pase (la verdad
                    // entera, no a medias).
                    passScopeUniversal = sp.getBoolean(K_PASS_SCOPE_UNIVERSAL, true)
                    passAllowedPackages = sp.getStringSet(K_PASS_ALLOWED, emptySet()) ?: emptySet()
                    Log.i(TAG, "Pase restaurado de disco (expira en " +
                            "${expiry - System.currentTimeMillis()}ms)")
                } else {
                    // Pase vencido o ZOMBI (sin tope): no revivir — y si el
                    // flag en memoria estaba vivo, purgarlo también.
                    passActive = false
                    passExpiryTime = 0L
                    sp.edit().putBoolean(K_PASS_ACTIVE, false).putLong(K_PASS_EXPIRY, 0L).apply()
                }
            }
            // v6.9.9: ¿vivía un peaje cuando el proceso murió? Solo cuenta
            // si es FRESCO (≤ 10 min) — el peaje dura minutos, no horas.
            if (!inPeajeMode && sp.getBoolean(K_PEAJE_ACTIVE, false)) {
                val at = sp.getLong(K_PEAJE_AT, 0L)
                if (at > 0L && System.currentTimeMillis() - at < PEAJE_FRESH_MS) {
                    inPeajeMode = true
                    Log.i(TAG, "Modo peaje restaurado de disco (hace " +
                            "${System.currentTimeMillis() - at} ms)")
                } else {
                    sp.edit().putBoolean(K_PEAJE_ACTIVE, false).apply()
                }
            }
            // v16.1.1/1.2 · EL BOLSILLO (auditorías H2-pase + adversarial
            // H2): los pases restantes sobreviven a la muerte del proceso
            // (antes renacía en 3 y la carta ofrecía pases gratis) PERO
            // sólo se restaura si Dart NO ha sincronizado ya en este
            // proceso: los re-attach en proceso vivo (recreate de la
            // Activity, servicios que despiertan) ya no pisan la verdad
            // de Dart con el disco rancio.
            if (!passesSyncedByDart) {
                passesAvailable =
                    sp.getInt(K_PASSES_AVAILABLE, 3).coerceAtLeast(0)
            }
            // v16.1.3 (sangre D8): la decisión de la sangre sobrevive al
            // proceso (una oferta por peaje, aunque HyperOS mate y reviva).
            if (sp.contains("blood_extension")) {
                bloodExtensionUsed = sp.getBoolean("blood_extension", false)
            }
            // v17.7 · LA TREGUA DEL COMPARTIR, restaurada con verdad
            // de arranque: elapsedRealtime renace a 0 con el reboot;
            // si el reloj monotónico YA es MENOR que el vencimiento
            // guardado, la tregua pertenece a OTRA vida — muerta (una
            // tregua de 30 s jamás sobrevive un reinicio del sistema).
            try {
                val tid = sp.getInt(K_TREGUA_SHARE_ID, 0)
                val tdl = sp.getLong(K_TREGUA_SHARE_DEADLINE, 0L)
                val twall = sp.getLong(K_TREGUA_SHARE_WALL, 0L)
                if (tid > 0 && tdl > 0L) {
                    val nowElapsed = android.os.SystemClock.elapsedRealtime()
                    val nowWall = System.currentTimeMillis()
                    val arranqueCoherente = nowElapsed >= tdl - 35_000L
                    val vivaPorPared = nowWall - twall < 35_000L
                    if (arranqueCoherente && nowElapsed < tdl && vivaPorPared) {
                        treguaShareId = tid
                        treguaShareDeadlineElapsed = tdl
                        treguaShareStartedWall = twall
                        Log.i(TAG, "TREGUA DEL COMPARTIR restaurada (id $tid, " +
                                "${(tdl - nowElapsed) / 1000} s restantes)")
                    } else {
                        treguaShareId = 0
                        treguaShareDeadlineElapsed = 0L
                        treguaShareStartedWall = 0L
                        sp.edit()
                            .putInt(K_TREGUA_SHARE_ID, 0)
                            .putLong(K_TREGUA_SHARE_DEADLINE, 0L)
                            .putLong(K_TREGUA_SHARE_WALL, 0L).apply()
                    }
                }
            } catch (_: Exception) {}
            // v17.7 · las anclas monotónicas del pase: sólo tienen
            // sentido EN ESTE arranque (después las restaura
            // setPassActive de Dart / la concesión; tras reboot el
            // reloj de pared manda hasta la próxima concesión).
            try {
                val anchor = sp.getLong(K_PASS_ELAPSED_ANCHOR, 0L)
                if (anchor > 0L) {
                    val deadline = sp.getLong(K_PASS_ELAPSED_DEADLINE, 0L)
                    val nowElapsed = android.os.SystemClock.elapsedRealtime()
                    if (deadline > anchor && nowElapsed >= anchor) {
                        // Mismo arranque: las anclas siguen siendo verdad.
                        passElapsedAnchor = anchor
                        passElapsedDeadline = deadline
                    } else {
                        passElapsedAnchor = 0L
                        passElapsedDeadline = 0L
                    }
                }
            } catch (_: Exception) {}
            // v16.2.0 · §5(A): el meta del pase revive con él (web:dominio).
            activePassMeta = sp.getString("pass_meta", "")?.ifEmpty { null }
            // v16.2.0 · §3.F: marca de sangre huérfana (force-stop o
            // reboot mataron la 7778) — la MISMA re-evaluación la cierra
            // al revivir el proceso. Si el latido sigue vivo en este
            // proceso, el vigía manda y esto no toca nada.
            try {
                cerrarSangreSiVencida(appContext!!, forzarSiSinLatido = true)
            } catch (_: Exception) {}
            Log.i(TAG, "Estado restaurado: " +
                    "${restrictedApps.size} restringidas, " +
                    "${fullyBlockedApps.size} bloqueadas, " +
                    "pase=${if (passActive) "activo" else "no"}")
        } catch (e: Exception) {
            Log.w(TAG, "restore falló: ${e.message}")
        }
    }

    private fun persistNow() {
        val ctx = appContext ?: return
        try {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit()
                .putStringSet(K_RESTRICTED, restrictedApps)
                .putStringSet(K_FULLY_BLOCKED, fullyBlockedApps)
                .putBoolean(K_PASS_ACTIVE, passActive)
                .putLong(K_PASS_EXPIRY, passExpiryTime)
                .putBoolean(K_PASS_SCOPE_UNIVERSAL, passScopeUniversal)
                .putStringSet(K_PASS_ALLOWED, passAllowedPackages)
                .putInt(K_PASSES_AVAILABLE, passesAvailable.coerceAtLeast(0))
                .putString("pass_meta", activePassMeta ?: "")
                // v17.7 · las anclas monotónicas del pase y la tregua
                // del compartir también viajan a disco (una muerte de
                // proceso no puede regalar una tregua viva ni vencer
                // un pase que aún respira).
                .putLong(K_PASS_ELAPSED_ANCHOR, passElapsedAnchor)
                .putLong(K_PASS_ELAPSED_DEADLINE, passElapsedDeadline)
                .putInt(K_TREGUA_SHARE_ID, treguaShareId)
                .putLong(K_TREGUA_SHARE_DEADLINE, treguaShareDeadlineElapsed)
                .putLong(K_TREGUA_SHARE_WALL, treguaShareStartedWall)
                // v16.1.3 (sangre D8): la decisión de la sangre también
                // viaja a disco (setBloodExtensionUsed persistía en vano).
                .putBoolean("blood_extension", bloodExtensionUsed)
                .apply()
        } catch (_: Exception) {
            // Sin contexto o disco lleno: el muro sigue en memoria.
        }
    }

    // ── Enemigas ──────────────────────────────────────────────────────

    /** v2.7.0: blacklist ALWAYS-ON — apps que requieren pase para abrirse. */
    @JvmField @Volatile var restrictedApps: Set<String> = emptySet()

    /** v2.7.0: apps bloqueadas para SIEMPRE (ni con pase). */
    @JvmField @Volatile var fullyBlockedApps: Set<String> = emptySet()

    /** v1.9.5: paquetes bloqueados hoy (hachazo) — heredado del peaje. */
    @JvmField @Volatile var blockedPackages: Set<String> = emptySet()

    // v15.9.2 · LA TREGUA: 1h/2 semanas. Cuando está ON, el overlay
    // del muro NO salta para apps restringidas (el banco Dart paga).
    @JvmField @Volatile var treguaActiva: Boolean = false
    @JvmStatic fun setTregua(on: Boolean) { treguaActiva = on }

    /** v2.7.0: app con pase activo (legacy — compat con instalaciones viejas). */
    @JvmField @Volatile var activePassPackage: String? = null

    // ── El pase universal ─────────────────────────────────────────────

    /** v2.8.4: PASE UNIVERSAL — true = TODAS las restringidas permitidas. */
    @JvmField @Volatile var passActive: Boolean = false

    /** v2.9.8: epoch-ms de expiración (0 = sin tope). Mata el «pase infinito». */
    @JvmField @Volatile var passExpiryTime: Long = 0L

    // ── v17.7 · LA CUENTA MONOTÓNICA DEL PASE ───────────────────────
    /// Ancla (elapsedRealtime al ACTIVAR el pase) y vencimiento
    /// monotónico. Autoridad mientras el proceso vive; el reloj de
    /// pared (passExpiryTime) queda como respaldo entre arranques
    /// (tras un reboot, elapsedRealtime renace y las anclas no
    /// valen — isPassStillValid() lo detecta y cambia de reloj).
    @JvmField @Volatile var passElapsedAnchor: Long = 0L
    @JvmField @Volatile var passElapsedDeadline: Long = 0L

    // ── v17.7 · LA TREGUA DEL COMPARTIR (30 s exactos) ─────────────
    /// Sesión viva: id > 0 && reloj monotónico < vencimiento.
    /// Nace SOLO del gesto del usuario (el botón COMPARTIR de la
    /// carta flotante / de la casa). Idempotente: mientras viva, un
    /// nuevo share NO la reinicia (mandato: «no reinicies la tregua
    /// por cada evento repetido del mismo Sharesheet»). La carta
    /// jamás la dispara sola — el pase reaparece por el Muro, no por
    /// otra acción de compartir (el bucle es imposible por diseño).
    @JvmField @Volatile var treguaShareId: Int = 0
    @JvmField @Volatile var treguaShareDeadlineElapsed: Long = 0L
    @JvmField @Volatile var treguaShareStartedWall: Long = 0L

    // ── v14.63 · EL ALCANCE DEL PASE (las opciones permitidas) ────
    /** true = el pase cubre TODAS las restringidas (el modo
     *  histórico). false = cubre SÓLO passAllowedPackages. */
    @JvmField @Volatile var passScopeUniversal: Boolean = true

    /** Las opciones permitidas del pase vivo (vacío + universal=false
     *  = el pase NO cubre ninguna app — el pase de dominio web). */
    @JvmField @Volatile var passAllowedPackages: Set<String> = emptySet()

    /** v2.7.0: pases disponibles hoy (los recarga Dart desde su economía). */
    @JvmField @Volatile var passesAvailable: Int = 3

    /** v2.7.2: modo peaje — no bloquear durante la transición. */
    @JvmField @Volatile var inPeajeMode: Boolean = false

    /** Era accesibilidad: candado del muro de castigo. Se conserva porque
     *  MuroService y LockoutActivity lo consultan para re-armar la puerta. */
    @JvmField @Volatile var lockoutActive: Boolean = false

    // ── Peaje del 4º intento ──────────────────────────────────────────

    /** v16.2.0 · §5(A): el meta del pase vivo — «web:dominio» para los
     *  pases POR DOMINIO del Navegante; null en los universales. */
    @JvmField @Volatile var activePassMeta: String? = null

    /** v2.9.0: Prórroga de Sangre usada hoy (una por peaje). */
    @JvmField @Volatile var bloodExtensionUsed: Boolean = false

    /** v2.9.0: el overlay de expiración ya se mostró (era nativa turbo). */
    @JvmField @Volatile var peajeExpiryOverlayShown: Boolean = false

    /** v2.9.9: paquete del peaje en curso — el anti-trampa lo bloquea tras expulsar. */
    @JvmField @Volatile var peajeTargetPackage: String = ""

    // ── v15.9 · LA ÚLTIMA ENEMIGA VISTA ────────────────────────────
    /// La última app restringida que el usuario tuvo delante (epoch-ms
    /// de CUÁNDO). La escribe MuroService en cada avistamiento; la lee
    /// la expulsión del pase: si el foco actual se lee vacío (OEM
    /// estrangulado tras revivir el proceso), pero el usuario estaba
    /// en la enemiga hace <90 s, la expulsión CORRE (la «muerte
    /// tranquila» jamás regala el minuto extra — orden del Director:
    /// «quiero que al acabarse el pase, se te saque, como siempre»).
    @Volatile var lastEnemySeenPkg: String = ""
    @Volatile var lastEnemySeenAtMs: Long = 0L

    @JvmStatic fun anotarEnemigaVista(pkg: String) {
        // El paquete propio se lee del contexto (FireState es un
        // object — sin `packageName` de Activity).
        val mio = try {
            appContext?.packageName ?: "com.fuego.launcher"
        } catch (_: Exception) { "com.fuego.launcher" }
        if (pkg.isEmpty() || pkg == mio) return
        lastEnemySeenPkg = pkg
        lastEnemySeenAtMs = System.currentTimeMillis()
    }

    /** v2.9.8 → v14.54: la frase del usuario (la de SU Home) — la lee la carta flotante. */
    @JvmField @Volatile var motivationalPhrase: String = FRASE_CASA

    // ══════════════════════════════════════════════════════════════════
    //  API pública (misma forma que el viejo companion: los callers solo
    //  cambian «DopamineFadeService.xxxStatic» por «FireState.xxx»)
    // ══════════════════════════════════════════════════════════════════

    @JvmStatic fun setRestrictedApps(packages: Set<String>) {
        restrictedApps = packages
        persistNow()
        Log.i(TAG, "Apps restringidas: ${packages.size}")
    }

    @JvmStatic fun setFullyBlockedApps(packages: Set<String>) {
        fullyBlockedApps = packages
        persistNow()
        Log.i(TAG, "Apps bloqueadas: ${packages.size}")
    }

    @JvmStatic fun setActivePass(pkg: String?) {
        activePassPackage = pkg
        Log.i(TAG, "Pase activo: $pkg")
    }

    /** v16.1.2 · ¿Dart ya sincronizó el bolsillo en ESTE proceso?
     *  Evita que un re-attach (recreate de la Activity, re-onCreate de
     *  MuroService/Vigilante/receivers) pise el valor VIVO de Dart con
     *  el rancio del disco (auditoría adversarial H2). */
    @JvmStatic @Volatile private var passesSyncedByDart = false

    @JvmStatic fun setPassesAvailable(count: Int) {
        passesAvailable = count.coerceAtLeast(0)
        // v16.1.2 (adversarial H1): persistir AQUÍ. Antes NINGÚN
        // escritor del bolsillo tocaba disco y el valor sólo se grababa
        // de rebote desde setPassActive — con el valor PRE-concesión
        // (los concedentes llaman setPassActive ANTES de decrementar),
        // rancio +1 justo al gastar un pase.
        passesSyncedByDart = true
        persistNow()
        Log.i(TAG, "Pases disponibles: $count")
    }

    /** v4.5.0: lectura para LA PUERTA DEL MURO — con 0 pases no se
     *  ofrecen botones que van a fallar (caso límite §19.3, cerrado). */
    @JvmStatic fun getPassesAvailable(): Int = passesAvailable

    // ── v6.9.24 (LA LEY ANTIFARMO) · la ley de la batalla de fricción ─
    //
    // EL AGUJERO: entrar a una enemiga → carta → «VOLVER AL FUEGO» →
    // +4 → repetir. Diez segundos por ciclo: 1.440 fuego/hora de
    // «disciplina» falsa. La economía del muro pagaba batallas que
    // no existían.
    //
    // LA LEY (tres candados, todos NATIVOS — la carta los lee para
    // pintar la verdad y Dart los respeta para pagar):
    //   1. COOLDOWN POR ENEMIGO: el mismo paquete no paga dos batallas
    //      en menos de 10 minutos (resistir lo MISMO dos veces en un
    //      minuto no es mérito: es bucle).
    //   2. TECHO DIARIO: el día paga como mucho 12 batallas de fricción
    //      (12 × +4 = 48 fuego — comparable al resto de fuentes). La
    //      salida honrosa SIGUE siendo gratis e inmediata: solo deja
    //      de PAGAR.
    //   3. CONSUMO ATÓMICO EN EL GESTO: el slot se consume al TOCAR
    //      «VOLVER» (no al pagar en Dart) — el doble toque no cobra
    //      dos veces, y un proceso muerto a medias no reabre el slot
    //      (el sesgo favorece a la casa: es una ley ANTIFARMEO).
    // El conteo de MUROS (para el cierre de guardia) lo lleva Dart y
    // cuenta TODAS las batallas, pagadas o no — la resistencia fue
    // real aunque la ley ya no la premie.

    private const val RESIST_COOLDOWN_MS = 10 * 60_000L
    private const val RESIST_DAILY_CAP = 12
    private const val K_RESIST_PAY_MAP = "resist_pay_map"
    private const val K_RESIST_PAY_COUNT = "resist_pay_count"
    private const val K_RESIST_PAY_DAY = "resist_pay_day"

    /** ¿Toca pagar esta batalla? (la carta lo lee para el botón). */

    /// v11 (LA COPIA DE BRAVE): el día de vigilia (04:00) en ms de época.
    /// Es el MISMO corte de MuroService.guardianDayKeyMs (canon v4.3.0):
    /// en la build quirúrgica R8 lo fundió en una clase sintética, así que
    /// la lógica vive aquí inlineda — byte-equivalente al original.
    @JvmStatic fun guardianDayKeyMsLocal(nowWall: Long): Long {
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

    @JvmStatic fun wallResistCanPay(pkg: String): Boolean {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return false
            val now = System.currentTimeMillis()
            // El día de vigilia de la casa también corta a las 04:00.
            val day = "${guardianDayKeyMsLocal(now)}"
            val savedDay = sp.getString(K_RESIST_PAY_DAY, "") ?: ""
            if (savedDay != day) {
                // Día nuevo: el contador nace limpio.
                return true
            }
            val count = sp.getInt(K_RESIST_PAY_COUNT, 0)
            if (count >= RESIST_DAILY_CAP) return false
            val map = sp.getString(K_RESIST_PAY_MAP, "") ?: ""
            if (pkg.isNotEmpty() && map.isNotEmpty()) {
                for (entry in map.split('|')) {
                    val parts = entry.split(';')
                    if (parts.size == 2 && parts[0] == pkg) {
                        val last = parts[1].toLongOrNull() ?: 0L
                        if (now - last < RESIST_COOLDOWN_MS) return false
                    }
                }
            }
            return true
        } catch (_: Exception) {
            return false
        }
    }

    /** Consume el slot de pago EN EL GESTO (atómico). */
    @JvmStatic fun wallResistRegisterPay(pkg: String) {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE) ?: return
            val now = System.currentTimeMillis()
            val day = "${guardianDayKeyMsLocal(now)}"
            val savedDay = sp.getString(K_RESIST_PAY_DAY, "") ?: ""
            val count = if (savedDay == day) sp.getInt(K_RESIST_PAY_COUNT, 0) else 0
            // El mapa pkg→último pago (poda: solo hoy).
            val entries = ArrayList<String>()
            if (savedDay == day) {
                val raw = sp.getString(K_RESIST_PAY_MAP, "") ?: ""
                for (e in raw.split('|')) {
                    val parts = e.split(';')
                    if (parts.size == 2 && parts[0] != pkg) entries.add(e)
                }
            }
            if (pkg.isNotEmpty()) entries.add("$pkg;$now")
            sp.edit()
                .putString(K_RESIST_PAY_DAY, day)
                .putInt(K_RESIST_PAY_COUNT, count + 1)
                .putString(K_RESIST_PAY_MAP, entries.joinToString("|"))
                .apply()
            Log.i(TAG, "LEY ANTIFARMO: batalla pagada ($pkg · ${count + 1}/$RESIST_DAILY_CAP del día)")
        } catch (_: Exception) {}
    }

    // ── v6.9.13 (LA CONCESIÓN TRANQUILA) · la cola de la carta ──────

    /**
     * Agenda la contabilidad de un pase concedido desde LA CARTA: Dart
     * la consumirá al despertar (MainActivity.onResume → canal
     * consumeCardPassGrant). Mientras tanto, el pase YA vive aquí
     * (setPassActive corrió en el mismo instante del toque) y sus
     * alarmas nativas ya están armadas — la economía es lo único
     * diferido, jamás la protección.
     *
     * Doble función del decremento local de passesAvailable: que la
     * PRÓXIMA carta no ofrezca (dos veces) lo mismo que ya se gastó.
     * Dart re-reconciliará el número canónico al book ( él manda).
     */
    @JvmStatic fun enqueueCardPassGrant(pkg: String, minutes: Int, expiryEpochMs: Long) {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return
            val current = sp.getString(K_CARD_PASS_QUEUE, "") ?: ""
            val queue = current.split('|').filter { it.isNotEmpty() }.toMutableList()
            queue.add("$pkg;$minutes;$expiryEpochMs")
            // Techo: un usuario con un día MUY malo no puede dejar una
            // cola infinita (y 12 concesiones sin despertar a Dart ya
            // es ciencia ficción — el expiry del pase lo devuelve a casa).
            while (queue.size > CARD_PASS_QUEUE_MAX) queue.removeAt(0)
            sp.edit().putString(K_CARD_PASS_QUEUE, queue.joinToString("|")).apply()
            Log.i(TAG, "Contabilidad de carta encolada: pase de $minutes min para $pkg (cola: ${queue.size})")
        } catch (e: Exception) {
            Log.w(TAG, "enqueueCardPassGrant falló: ${e.message}")
        }
    }

    /**
     * v14.41 · EL VOLVER DE LA CARTA, ENCOLADO — la carta flotante
     * (web o nativa) toca VOLVER: se encola aquí, atómico, ANTES de
     * lanzar la casa. Dart lo drena al despertar y la ruleta del
     * alma nace con su vuelo. Techo de 6: nadie vuelve 6 veces sin
     * pasar por la casa (y el tope del motor es 3/día igualmente).
     */
    @JvmStatic fun enqueueVolverFuego(pkg: String) {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return
            val current = sp.getString(K_VOLVER_QUEUE, "") ?: ""
            val queue = current.split('|').filter { it.isNotEmpty() }.toMutableList()
            queue.add("$pkg;${System.currentTimeMillis()}")
            while (queue.size > 6) queue.removeAt(0)
            sp.edit().putString(K_VOLVER_QUEUE, queue.joinToString("|")).apply()
            Log.i(TAG, "VOLVER encolado ($pkg) — la casa lo cobrará al despertar")
        } catch (e: Exception) {
            Log.w(TAG, "enqueueVolverFuego falló: ${e.message}")
        }
    }

    /**
     * v14.41 · Dart drena los VOLVERES pendientes: "pkg;timestamp"
     * por toque de VOLVER. Atómico: quien drena, cobra.
     */
    @JvmStatic fun drainVolverFuegos(): List<String> {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return emptyList()
            val current = sp.getString(K_VOLVER_QUEUE, "") ?: ""
            if (current.isEmpty()) return emptyList()
            val queue = current.split('|').filter { it.isNotEmpty() }
            if (queue.isNotEmpty()) {
                sp.edit().putString(K_VOLVER_QUEUE, "").commit() /* v17.7: síncrono */
            }
            return queue
        } catch (e: Exception) {
            Log.w(TAG, "drainVolverFuegos falló: ${e.message}")
            return emptyList()
        }
    }

    /**
     * Dart vacía la cola al despertar: devuelve las concesiones
     * pendientes en "pkg;minutos;expiryEpochMs" y las borra del disco.
     * Una sola llamada, una sola verdad: quien drena, booka.
     */
    @JvmStatic fun drainCardPassGrants(): List<String> {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return emptyList()
            val current = sp.getString(K_CARD_PASS_QUEUE, "") ?: ""
            if (current.isEmpty()) return emptyList()
            val queue = current.split('|').filter { it.isNotEmpty() }
            if (queue.isNotEmpty()) {
                // v17.7 (auditoría L7/L9): commit() síncrono — un kill
                // inmediato tras el drain ya no puede revivir la cola en
                // disco (doble book) ni perder la entrega.
                sp.edit().putString(K_CARD_PASS_QUEUE, "").commit()
            }
            return queue
        } catch (e: Exception) {
            Log.w(TAG, "drainCardPassGrants falló: ${e.message}")
            return emptyList()
        }
    }

    // ── v14.64 · EL PROGRAMA DE SANGRE — decisiones encoladas ────────

    /**
     * v14.64 · Encola la decisión del peaje tomada en el overlay de la
     * SANGRE (o su silencio). La casa la drena al despertar y paga la
     * contabilidad EXACTA (PeajeScreen o drenarColasNativas): una sola
     * verdad, quien drena cobra — el patrón de las colas de siempre.
     * Formato: "exitType;pkg;timestamp".
     */
    @JvmStatic fun enqueuePeajeExit(exitType: String, pkg: String) {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return
            val current = sp.getString(K_PEAJE_EXIT_QUEUE, "") ?: ""
            val queue = current.split('|').filter { it.isNotEmpty() }.toMutableList()
            queue.add("$exitType;$pkg;${System.currentTimeMillis()}")
            while (queue.size > 4) queue.removeAt(0)
            sp.edit().putString(K_PEAJE_EXIT_QUEUE, queue.joinToString("|")).apply()
            Log.i(TAG, "SANGRE: decisión de peaje encolada ($exitType · $pkg)")
        } catch (e: Exception) {
            Log.w(TAG, "enqueuePeajeExit falló: ${e.message}")
        }
    }

    /** v16.2.2 · F4.2 (P0-3): el VEREDICTO de la sangre reemplaza las
     *  decisiones pendientes de ESE paquete — la cola podía traer un
     *  «timeout» viejo de un peaje anterior nunca drenado y el guard
     *  de 10 min de Dart cobraba al PRIMERO (la vela contaba al último:
     *  texto y cuenta se contradecían). El veredicto es la verdad más
     *  reciente del paquete: manda. */
    @JvmStatic fun reemplazarPeajeExit(exitType: String, pkg: String) {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return
            val current = sp.getString(K_PEAJE_EXIT_QUEUE, "") ?: ""
            val queue = current.split('|')
                .filter { it.isNotEmpty() && !it.endsWith(";$pkg;${it.substringAfterLast(';')}") }
                .toMutableList()
            // purga robusta: compara el CAMPO del paquete (formato exit;pkg;ts)
            val purgada = queue.filter { entry ->
                val campos = entry.split(';')
                campos.size < 2 || campos[1] != pkg
            }.toMutableList()
            purgada.add("$exitType;$pkg;${System.currentTimeMillis()}")
            while (purgada.size > 4) purgada.removeAt(0)
            sp.edit().putString(K_PEAJE_EXIT_QUEUE, purgada.joinToString("|")).apply()
            Log.i(TAG, "SANGRE: veredicto encolado con purga ($exitType · $pkg)")
        } catch (e: Exception) {
            Log.w(TAG, "reemplazarPeajeExit falló: ${e.message}")
        }
    }

    /** Dart (o PeajeScreen vía canal) drena las decisiones pendientes. */
    @JvmStatic fun drainPeajeExits(): List<String> {
        try {
            val sp = appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?: return emptyList()
            val current = sp.getString(K_PEAJE_EXIT_QUEUE, "") ?: ""
            if (current.isEmpty()) return emptyList()
            val queue = current.split('|').filter { it.isNotEmpty() }
            if (queue.isNotEmpty()) {
                sp.edit().putString(K_PEAJE_EXIT_QUEUE, "").commit() /* v17.7: síncrono */
            }
            return queue
        } catch (e: Exception) {
            Log.w(TAG, "drainPeajeExits falló: ${e.message}")
            return emptyList()
        }
    }

    @JvmStatic fun setPeajeMode(active: Boolean) {
        inPeajeMode = active
        // v6.9.9: persistir la marca (con hora) — la alarma del fade del
        // peaje revive el proceso con FireState vacío en HyperOS y el
        // guard de la huérfana necesita saber que el peaje VIVÍA.
        try {
            appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)?.edit()
                ?.putBoolean(K_PEAJE_ACTIVE, active)
                ?.putLong(K_PEAJE_AT, System.currentTimeMillis())
                ?.apply()
        } catch (_: Exception) {
        }
        Log.i(TAG, "Modo peaje: $active")
    }

    @JvmStatic fun setBlockedPackages(packages: Set<String>) {
        blockedPackages = packages
        Log.i(TAG, "Paquetes bloqueados: ${packages.size}")
    }

    /**
     * v2.8.4 / v2.9.8: activar el PASE UNIVERSAL con expiración.
     *
     * v5.2.0: los llamados a startPipKillPolling()/stopPipKillPolling()
     * del viejo servicio desaparecen con él — el PiP bajo pase lo cubre
     * MuroService con tres redes propias: la firma PAUSED-sin-STOP
     * (sospechoso PiP), USER_TOUCH sobre enemiga y la PURGA del
     * vencimiento (mata a todo enemigo —vídeo flotante incluido— que
     * estuvo vivo durante el pase). Un solo motor, cero accesibilidad.
     */
    /// v10.0.0 (EL NAVEGANTE): lectura pura del pase vivo — el GATE
    /// del navegador pregunta antes de poner su puerta; nadie cambia
    /// NI UN LATIDO con leerlo. Vencido = muerto (la verdad manda).
    /// v17.7: la lectura respeta la AUTORIDAD MONOTÓNICA (un salto de
    /// reloj de pared no «vence» un pase que aún respira — el GATE
    /// no se cierra por un NTP travieso).
    @JvmStatic fun peekPassActive(): Boolean {
        if (!passActive) return false
        if (passExpiryTime == 0L) return false
        val nowElapsed = android.os.SystemClock.elapsedRealtime()
        if (passElapsedDeadline > passElapsedAnchor && passElapsedAnchor > 0L &&
            nowElapsed >= passElapsedAnchor
        ) {
            return nowElapsed <= passElapsedDeadline + 400L
        }
        return passExpiryTime > System.currentTimeMillis()
    }

    @JvmStatic fun setPassActive(
        active: Boolean,
        expiryTimeMs: Long = 0L,
        allowedApps: Set<String>? = null,
                          meta: String? = null
    ) {
        val rearme = active && passActive
        passActive = active
        passExpiryTime = expiryTimeMs
        // v17.7 · LA CUENTA MONOTÓNICA — al ACTIVAR (o re-armar con un
        // vencimiento NUEVO), las anclas nacen del reloj monotónico:
        // la validez deja de morir por un salto de NTP. Al re-armar
        // con el MISMO vencimiento (el book de Dart re-arma el reloj
        // con el expiry canónico), las anclas se REBASAN desde el
        // vencimiento de pared — así un rearme jamás alarga el pase
        // y un salto de reloj no puede acortarlo.
        if (active && expiryTimeMs > 0L) {
            val nowElapsed = android.os.SystemClock.elapsedRealtime()
            val ahoraWall = System.currentTimeMillis()
            val restanteWall = expiryTimeMs - ahoraWall
            if (!rearme || passElapsedDeadline <= nowElapsed ||
                Math.abs(restanteWall - (passElapsedDeadline - nowElapsed)) > 2_000L
            ) {
                passElapsedAnchor = nowElapsed
                passElapsedDeadline = nowElapsed +
                        restanteWall.coerceAtLeast(0L)
            }
        } else if (!active) {
            passElapsedAnchor = 0L
            passElapsedDeadline = 0L
        }
        // v14.63 · EL ALCANCE — la orden del Director: un pase cubre SUS
        // opciones permitidas. allowedApps != null → alcance EXACTO (un
        // set vacío = pase de dominio web: no cubre ninguna app). null en
        // un re-arme (el book de Dart) → el alcance vivo SE CONSERVA;
        // null en un pase nuevo → universal (el modo histórico).
        if (active) {
            if (allowedApps != null) {
                passScopeUniversal = false
                passAllowedPackages = allowedApps
            } else if (!rearme) {
                passScopeUniversal = true
                passAllowedPackages = emptySet()
            }
        } else {
            passScopeUniversal = true
            passAllowedPackages = emptySet()
        }
        activePassPackage = if (active) "__universal__" else null
        // v16.2.0 · §5(A): el meta del pase (web:dominio) viaja con él.
        activePassMeta = if (active) meta else null
        // v6.8.0: un pase NUEVO desarma la reclamación de expiración —
        // el próximo vencimiento volverá a tener su camino ganador.
        if (active) {
            synchronized(passExpiryLock) { passExpiryClaimed = false }
        }
        persistNow()
        Log.i(TAG, "Pase activo: $active (expira en ${expiryTimeMs}ms, " +
                "alcance=${if (passScopeUniversal) "universal" else passAllowedPackages.joinToString(",")})")
    }

    // ── v14.63 · LA AUTORIDAD — ¿el pase cubre ESTA app? ────────────
    /** ¿El pase vivo autoriza a [pkg]? Sin reloj (los callers ya
     *  validaron con isPassStillValid — o usan la combinada). */
    @JvmStatic fun isPassAuthorizedFor(pkg: String): Boolean {
        if (!passActive) return false
        if (passScopeUniversal) return true
        return pkg in passAllowedPackages
    }

    /** La combinada segura: pase VIVO (zombis purgados) Y autorizado
     *  para [pkg] — LA pregunta que todos los caminos deben hacer. */
    @JvmStatic fun isPassValidAndAuthorizedFor(pkg: String): Boolean {
        val valido = isPassStillValid()
        if (!valido) return false
        val autorizado = isPassAuthorizedFor(pkg)
        if (!autorizado) {
            Log.i(TAG, "Pase vivo que NO cubre a $pkg " +
                    "(alcance=${if (passScopeUniversal) "universal" else passAllowedPackages.joinToString(",")})")
        }
        return autorizado
    }

    /** v16.2.1 · F4.1 §3 — RESPALDO NATIVO DEL LANZAMIENTO (rutas
     *  controladas). ¿ESTE paquete puede abrirse AHORA? true = sí (no
     *  es enemiga, o hay tregua/peaje en curso, o un pase vivo lo
     *  CUBRE); false = la puerta debe decidir ANTES de lanzarlo.
     *
     *  Lo consulta el plugin de apps (device_apps) POR REFLEXIÓN
     *  (módulo Gradle aparte: no puede importar las clases del app en
     *  tiempo de compilación, pero en el APK comparten classloader).
     *  Es un RESPALDO de las escaleras de Dart (cajón/casa/peaje), no
     *  su sustituto: se dispara sólo si una superficie Dart olvidó su
     *  escalera — y es indulgente por diseño (tregua/peaje/pase
     *  respiran). @JvmStatic para la reflexión del plugin. */
    @JvmStatic fun lanzamientoPermitido(pkg: String): Boolean = try {
        when {
            pkg.isEmpty() -> true
            pkg !in snapshotEnemies() -> true
            treguaActiva -> true
            inPeajeMode -> true
            else -> isPassValidAndAuthorizedFor(pkg)
        }
    } catch (_: Exception) { true }

    // ── v4.1.0 → v6.8.0: expiración atómica del pase ─────────────
    // Cuatro caminos pueden llegar a la vez al mismo vencimiento:
    // la alarma nativa (PassAlarmReceiver), el timer de Dart
    // (forceExpulsion), la PURGA del Muro y el camino de gracia. Este
    // candado garantiza que SOLO UNO ejecuta la expulsión completa
    // (con su engranaje PiP de FuegoPip); los demás ven false.
    //
    // v6.8.0 (EL INTERCEPTOR): el candado ya NO depende de passActive
    // — isPassStillValid() lo resetea ANTES de que la purga lo reclame,
    // y el timer de Dart llama a setPassActive(false) por su cuenta.
    // Ahora es una RECLAMACIÓN pura: se desarma al ACTIVAR un pase
    // nuevo (setPassActive(true)) y se arma una vez por vencimiento.

    @JvmField val passExpiryLock = Any()

    /** v6.8.0: true SOLO la primera vez que se reclama el vencimiento. */
    @JvmField @Volatile var passExpiryClaimed: Boolean = false

    /** Devuelve true SOLO la primera vez que el pase aparece vencido. */
    @JvmStatic fun consumePassExpiry(): Boolean {
        synchronized(passExpiryLock) {
            if (passExpiryClaimed) return false
            passExpiryClaimed = true
        }
        passActive = false
        activePassPackage = null
        lockoutActive = false
        persistNow()
        Log.i(TAG, "Expiración del pase RECLAMADA (v6.8.0, atómica entre caminos)")
        return true
    }

    /** epoch-ms de expiración del pase activo (0 si no hay). */
    @JvmStatic fun currentPassExpiry(): Long = if (passActive) passExpiryTime else 0L

    // ── v4.4.0: el idioma del MURO ────────────────────────────────────

    /** Unión de enemigas (restringidas + bloqueadas + hacheadas hoy) —
     *  lo que EL MURO vigila.
     *
     *  v6.3.0 (AUDITORÍA · TERCERA RED MUERTA): blockedPackages se
     *  escribía desde tres sitios (hachazos de hoy + peaje en curso)
     *  pero NUNCA se leía — los comentarios de PeajeAlarmReceiver y
     *  PassAlarmReceiver prometían «EL MURO sabe a quién bloquear
     *  tras la expulsión» y era humo. Ahora la tercera red existe de
     *  verdad: lo hacheado hoy también es enemiga vigilada. */
    // v15.9.4 · RESCATE: la blocklist viaja en el código — el importador
    // la planta ANTES que el resto del estado (la casa despierta con muro).
    @JvmStatic fun restoreEnemies(packages: List<String>) {
        // La blocklist restaurada vuela a las 3 fuentes del muro:
        // restringidas (peaje) — las hacheadas hoy van aparte.
        restrictedApps = LinkedHashSet(packages)
        persistNow()
    }
    @JvmStatic fun snapshotEnemies(): LinkedHashSet<String> {
        val out = LinkedHashSet<String>()
        out.addAll(restrictedApps)
        out.addAll(fullyBlockedApps)
        out.addAll(blockedPackages)
        return out
    }

    /** ¿Hay un pase MARCADO activo (aunque esté vencido)? Distinto de «no había pase». */
    @JvmStatic fun passActiveNow(): Boolean = passActive

    /** ¿Está en la lista de BLOQUEO TOTAL (ni con pase)? */
    @JvmStatic fun isFullyBlockedPkg(pkg: String): Boolean = pkg in fullyBlockedApps

    /**
     * v2.9.8: ¿el pase sigue vivo? Si estaba marcado pero el reloj ya
     * pasó, fuerza el reset aquí mismo (nadie más debe parchearlo).
     *
     * v6.9.1 «EL REESCANEO» (EL PASE ZOMBI — el bug de los bugs): expiry
     * == 0 YA NO es «sin tope = válido». Era la puerta trasera por la que
     * un pase concedido sin expiración (Dart llamaba setPassActive(true)
     * SIN expiryMs) vivía PARA SIEMPRE: isPassStillValid() devolvía true
     * sin mirar el reloj, maybeEnforceExpiry() retornaba en `expiry <= 0`
     * y el muro no levantaba la carta jamás. Ahora un pase sin tope está
     * VENCIDO por definición: se resetea aquí y el siguiente reescaneo
     * (≤1 s) expulsa al enemigo que quedara vivo.
     */

    // ── v11 (LA COPIA DE BRAVE): las firmas del DEX v10 ──────────────
    // La build v10 quedó con los parámetros de estos dos en orden INVERSO
    // al de la fuente (artefacto de compilación incremental): los callers
    // vivos del dex llaman (J Z) y (J String I). Estas sobrecargas delegan
    // en las canónicas — todos respiran.
    @JvmStatic fun setPassActive(expiryTimeMs: Long, active: Boolean) {
        setPassActive(active, expiryTimeMs)
    }

    @JvmStatic fun enqueueCardPassGrant(expiryEpochMs: Long, pkg: String, minutes: Int) {
        enqueueCardPassGrant(pkg, minutes, expiryEpochMs)
    }

    @JvmStatic fun isPassStillValid(): Boolean {
        if (!passActive) return false
        if (passExpiryTime == 0L) {
            // v6.9.1: pase ZOMBI (sin tope) — considerado vencido YA.
            Log.w(TAG, "Pase sin expiración (zombi) — vencido por definición (v6.9.1) → reset")
            passActive = false
            activePassPackage = null
            lockoutActive = false
            passElapsedAnchor = 0L
            passElapsedDeadline = 0L
            persistNow()
            return false
        }
        // v17.7 · LA AUTORIDAD MONOTÓNICA: mientras las anclas de ESTE
        // arranque sean coherentes, el reloj que manda es el que NO
        // salta (elapsedRealtime). El reloj de pared queda como
        // respaldo (reboot / anclas perdidas). Con esto, un salto de
        // NTP/hora del sistema JAMÁS expulsa antes de tiempo ni
        // regala minutos: el pase dura EXACTAMENTE lo concedido.
        val nowElapsed = android.os.SystemClock.elapsedRealtime()
        if (passElapsedDeadline > passElapsedAnchor &&
            nowElapsed >= passElapsedAnchor && passElapsedAnchor > 0L
        ) {
            if (nowElapsed <= passElapsedDeadline + 400L) return true
            Log.w(TAG, "Pase vencido (reloj monotónico: " +
                    "${(nowElapsed - passElapsedDeadline)}ms tarde) → reset")
            passActive = false
            activePassPackage = null
            lockoutActive = false
            passElapsedAnchor = 0L
            passElapsedDeadline = 0L
            persistNow()
            return false
        }
        val now = System.currentTimeMillis()
        if (now > passExpiryTime) {
            Log.w(TAG, "Pase marcado activo pero venció hace ${now - passExpiryTime}ms → reset")
            passActive = false
            activePassPackage = null
            lockoutActive = false
            passElapsedAnchor = 0L
            passElapsedDeadline = 0L
            persistNow()
            return false
        }
        return true
    }

    // ── v17.7 · LA TREGUA DEL COMPARTIR (30 s exactos) ──────────────

    /// La duración CANÓNICA de la tregua: 30 segundos, ni uno más.
    /// (Mandato P0: «una tregua real de 30 segundos, no un bucle
    /// infinito de compartir y volver a mostrar el pase».)
    const val TREGUA_SHARE_MS = 30_000L

    /**
     * Nace SOLO del gesto de compartir del usuario. Idempotente:
     * si una tregua vive, devuelve SU id — un share repetido del
     * mismo Sharesheet NO la reinicia (la cuenta es una sola).
     * Devuelve el id de la sesión (0 si algo falla — el compartir
     * sigue adelante igual; la tregua es protección, no candado).
     */
    @JvmStatic fun iniciarTreguaShare(): Int {
        try {
            if (treguaShareActiva()) return treguaShareId
            val nowElapsed = android.os.SystemClock.elapsedRealtime()
            treguaShareId += 1
            if (treguaShareId <= 0) treguaShareId = 1   // overflow: renace
            treguaShareDeadlineElapsed = nowElapsed + TREGUA_SHARE_MS
            treguaShareStartedWall = System.currentTimeMillis()
            try { persistNow() } catch (_: Exception) {}
            Log.i(TAG, "TREGUA DEL COMPARTIR armada (id $treguaShareId · " +
                    "30 s monotónicos)")
            return treguaShareId
        } catch (_: Exception) {
            return 0
        }
    }

    /**
     * ¿Vive la tregua del compartir? Reloj monotónico (inmune a
     * NTP) + coherencia de arranque + techo de pared (35 s) — una
     * tregua de OTRA vida (reboot) está muerta por definición.
     */
    @JvmStatic fun treguaShareActiva(): Boolean {
        if (treguaShareId <= 0 || treguaShareDeadlineElapsed <= 0L) return false
        val nowElapsed = android.os.SystemClock.elapsedRealtime()
        // Arranque coherente: el reloj actual no puede ser MENOR que
        // el instante en que la tregua nació (deadline - 30 s) — eso
        // es un reboot con una tregua de otra vida: muerta.
        val nacioEn = treguaShareDeadlineElapsed - TREGUA_SHARE_MS
        if (nowElapsed < treguaShareDeadlineElapsed && nowElapsed >= nacioEn) {
            val nowWall = System.currentTimeMillis()
            return nowWall - treguaShareStartedWall < TREGUA_SHARE_MS + 5_000L
        }
        return false
    }

    /** v17.7 · Ms monotónicos que le quedan al pase (-1 si no vive).
     *  El canal passRemainingMs de Dart consulta ESTO: es la verdad
     *  del reloj que no salta (elapsedRealtime), con el reloj de
     *  pared como respaldo cuando no hay anclas (reboot). */
    @JvmStatic fun passRemainingMsMonotonic(): Long {
        if (!isPassStillValid()) return -1L
        val ahoraMono = android.os.SystemClock.elapsedRealtime()
        if (passElapsedDeadline > passElapsedAnchor && passElapsedAnchor > 0L &&
            ahoraMono >= passElapsedAnchor
        ) {
            return (passElapsedDeadline - ahoraMono).coerceAtLeast(0L)
        }
        // Sin anclas de este arranque: la verdad de pared (reboot).
        val restante = passExpiryTime - System.currentTimeMillis()
        return if (restante >= 0L) restante else 0L
    }

    /** Ms monotónicos que quedan de la tregua (0 si no vive). */
    @JvmStatic fun treguaShareRemainingMs(): Long {
        if (!treguaShareActiva()) return 0L
        return (treguaShareDeadlineElapsed -
                android.os.SystemClock.elapsedRealtime()).coerceAtLeast(0L)
    }

    // ── Prórroga de Sangre ────────────────────────────────────────────

    @JvmStatic fun resetBloodExtension() {
        bloodExtensionUsed = false
        peajeExpiryOverlayShown = false
        // v16.2.0 · §3: el resultado de la sangre muere con el peaje
        // nuevo — sin velos ni ofertas duplicadas.
        try {
            appContext?.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                ?.edit()?.remove("sangre_result")?.apply()
        } catch (_: Exception) {}
    }

    @JvmStatic fun isBloodExtensionUsed(): Boolean = bloodExtensionUsed

    /** v14.64 · EL PROGRAMA DE SANGRE marca su decisión: la puerta de
     *  prórroga de la casa (v14.32) no ofrece nada después. */
    @JvmStatic fun setBloodExtensionUsed() {
        bloodExtensionUsed = true
        try { persistNow() } catch (_: Exception) {}
    }

    /**
     * v2.9.14: el paquete del peaje se AÑADE al set existente
     * (nunca lo sobreescribe — eso borraba bloqueos vivos).
     */
    @JvmStatic fun setPeajeTargetPackage(pkg: String) {
        peajeTargetPackage = pkg
        if (pkg.isNotEmpty()) {
            blockedPackages = blockedPackages + pkg
        }
        Log.i(TAG, "Peaje target: $pkg (bloqueados=${blockedPackages.size})")
    }

    @JvmStatic fun getPeajeTargetPackage(): String = peajeTargetPackage

    // ── Misc ──────────────────────────────────────────────────────────

    @JvmStatic fun setMotivationalPhrase(phrase: String) {
        // v14.54 · LA VOZ DE LA CASA — sin frase propia, la frase
        // predeterminada de la Home (orden del Director). «DALE
        // LEÑA» muere: era un lema interno leyéndose como frase
        // del usuario.
        motivationalPhrase = phrase.ifEmpty { FRASE_CASA }
        Log.i(TAG, "Frase motivacional: $motivationalPhrase")
    }

    @JvmStatic fun getMotivationalPhrase(): String = motivationalPhrase

    /** v14.54 · la frase predeterminada de la casa — UNA sola voz
     *  (la misma que verá el pase, el peaje y el tutorial). */
    const val FRASE_CASA = "No apagaré mi fuego interior por una distracción."

    /** Era accesibilidad (LockoutActivity al volver al fuego). Hoy solo
     *  libera el candado del muro — el guardián real es MuroService. */
    @JvmStatic fun deactivateLockToHome() {
        lockoutActive = false
    }

    /** ¿El muro de castigo está armado? (Introspección / futura UI.) */
    @JvmStatic fun isLockoutActive(): Boolean = lockoutActive

    /** ¿Modo peaje (transición)? */
    @JvmStatic fun isPeajeMode(): Boolean = inPeajeMode
}
