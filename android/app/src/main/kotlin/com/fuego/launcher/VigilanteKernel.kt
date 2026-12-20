// android/app/src/main/kotlin/com/fuego/launcher/VigilanteKernel.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.4 «EL VIGILANTE AUTÓNOMO» — EL NÚCLEO PURO DEL VIGÍA.
//
// v6.9.4 (EL QUIRÓFANO: el Director reportó «va a veces, y cuando va,
//   después de tres veces no sale más»): la auditoría + internet
//   destaparon DOS causas raíz que explican el síntoma palabra por
//   palabra:
//   (1) LA CEGUERA DEL REBIND. Cuando el OEM mata el proceso de FUEGO
//       (MIUI/HyperOS: SD-Maid #6197, dontkillmyapp.com), Android
//       REVINCULA al Vigía automáticamente (StackOverflow 26301651)
//       — pero el proceso renace con FireState VACÍO: ni el Muro ni
//       MainActivity corrieron para llamar attach(). El kernel pedía
//       snapshotEnemies() y recibía NADA → TODO enemigo era DEC_NADA
//       → LA CARTA NO SALÍA MÁS hasta abrir FUEGO a mano. Eso es
//       «después de tres veces no sale más»: el OEM mata el proceso
//       tras algunos ciclos de expulsión; «va a veces» = mientras el
//       proceso vive.
//       CURA: VigilanteService.onServiceConnected → FireState.attach()
//       — el Vigía se auto-abastece del disco al revincular.
//   (2) EL MURO MUERTO YA NO ES EXCUSA. Con el Muro muerto, el aviso
//       viejo era «anota y arranca el Muro» — pero Android 12+ PROHÍBE
//       arrancar un FGS desde background (ForegroundServiceStartNot-
//       AllowedException — docs «Restrictions on starting a foreground
//       service from the background» + SO 69223128): el start() fallaba
//       en silencio y la nota pendiente caducaba a los 10 s. Ceguera
//       TOTAL hasta volver a FUEGO a mano.
//       CURA: EL MODO AUTÓNOMO — decidirAutonomo() decide aquí, en el
//       núcleo puro, si el Vigía levanta LA CARTA ÉL SOLO: la carta
//       (PaseFlotante), la noche (AtardecerOverlay) y la expulsión
//       (FuegoPip) son objetos auto-contenidos que NO necesitan al
//       Muro. El Vigía deja de ser un mensajero que depende del
//       destinatario: es un guardián completo.
//
// v6.9.3 — POR QUÉ EXISTE ESTE ARCHIVO (la respuesta al agujero de
//   RECIENTES):
//   El Director reportó por TERCERA vez: «sigo pudiendo entrar desde
//   recientes sin problema — no me sale la ventana flotante». v6.9.2
//   (EL FARO) optimizó hasta el límite físico lo que UsageStats puede
//   dar, y el límite resultó ser el suelo: el issue de Google
//   309104474 documentó que lastTimeUsed DEVUELVE TIEMPOS EQUIVOCADOS
//   al navegar desde el overview de Recientes, y r/AppLocker
//   (StackOverflow 79874087, ene-2026) confirma el caso exacto. NO es
//   un bug nuestro: es el TECHO del canal.
//
//   La investigación v6.9.3 (8 fuentes en tool-results/research_v693/)
//   muestra lo que hacen los líderes que SÍ cierran ese agujero:
//     • AppBlock: «Accessibility... is required for advanced blocking
//       features» — su bloqueo instantáneo ES un AccessibilityService.
//     • one-sec, Stay Focused, los app-lockers: mismo patrón.
//     • StackOverflow 12478826: la propia pantalla de RECIENTES se
//       detecta con TYPE_WINDOW_STATE_CHANGED — el evento de ventana
//       llega al MILISEGUNDO en que la app enemiga revive, VENGA DE
//       DONDE VENGA (launcher, notificación, RECIENTES, split-screen).
//
//   FUEGO ya tuvo este canal (era el «Escudo», demolido en v5.2.0 por
//   higiene de Play Store). Hoy vuelve REINGENIERIZADO y MÍNIMO:
//   no lee contenido de pantalla, no registra toques, no ejecuta
//   gestos — SOLO escucha el nombre del paquete de cada ventana que
//   toma el foco. Es el altavoz del sistema, no una cámara.
//
// REGLA DE LA CASA: este objeto es KOTLIN PURO — cero imports de
// Android — para que el mismo archivo que corre en el móvil corra en
// el banco de pruebas JVM (scripts/vigilante_jvm/): la lógica de
// decisión se testea con las SECUENCIAS REALES del bug, no con una
// copia paralela que puede mentir.
//
//   El kernel CLASIFICA; el que actúa es VigilanteService →
//   MuroService.guardEnemy() (la única superficie de decisión:
//   LA CARTA). Sus debounces (carta arriba, velo corriendo, PiP
//   ocupado) protegen igual que siempre — el vigía no tiene permiso
//   de martillar, solo de avisar AL INSTANTE. Y desde v6.9.4, con el
//   Muro muerto, el kernel DECIDE por su cuenta (decidirAutonomo):
//   mismas leyes, mismo candado, cero dependencia del destinatario.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

/**
 * Núcleo de decisión del Vigilante. Puro, determinista (el reloj se
 * inyecta), sin Android. Devuelve UNA decisión por evento de ventana.
 */
object VigilanteKernel {

    // ── Decisiones ────────────────────────────────────────────────────
    const val DEC_NADA = 0    // ventana neutra: solo actualiza el mapa mental
    const val DEC_GUARDIA = 1 // ventana ENEMIGA: avisar al Muro YA
    const val DEC_CASA = 2    // ventana de FUEGO: el usuario volvió a casa
    const val DEC_ECO = 3     // eco del mismo paquete <ECO_MS: ignorar
    const val DEC_RUIDO = 4   // systemui/IME/sistema: ni mapa mental

    /// Eco del mismo paquete: las ventanas parpadean (diálogos, foco,
    /// teclado) — un GUARDIA por ráfaga basta; guardEnemy re-verifica.
    const val ECO_MS = 400L

    /// Frescura del avistamiento pendiente cuando el Muro estaba muerto
    /// (el Vigía lo arranca y deja la nota; el primer tick la lee).
    const val PENDIENTE_MS = 10_000L

    // ── v6.9.4: EL MODO AUTÓNOMO (Muro muerto) ─────────────────────
    /// Decisiones del guardián autónomo — cuando el Muro está muerto
    /// y el Vigía decide por su cuenta, con las MISMAS leyes que
    /// MuroService.guardEnemy().
    const val AUTON_SILENCIO = 13 // candado vivo: no se toca nada
    const val AUTON_MOSTRAR = 14  // sin pase: LA CARTA de pases — él solo
    const val AUTON_AVISO = 15   // bloqueo total: carta-aviso + expulsión
    /// v14.63 · LA AUTORIDAD — pase vivo que NO cubre esta app: la
    /// orden nueva del Director («expulsar automáticamente»).
    const val AUTON_EXPULSA_NO_CUBRE = 16

    /// Debounce del modo autónomo — el espejo del WALL_DEBOUNCE_MS del
    /// Muro (4 s): la carta no se martilla, el encuentro en curso manda.
    const val AUTON_DEBOUNCE_MS = 4000L

    /// Ventanas del PROPIO sistema que no dicen nada del usuario:
    /// Recientes en sí (SystemUI), el paquete raíz «android», y los
    /// teclados (el IME recibe el foco al escribir — NO es «irse» de
    /// la app que lo aloja). Nótese que la pantalla de Recientes se
    /// FILTRA aquí deliberadamente: no es un ataque, es el pasillo;
    /// el ataque es la ventana enemiga que la SIGUE.
    private val RUIDO_EXACTO = setOf(
        "android",
        "com.android.systemui",
        "com.miui.system",
        "com.huawei.systemmanager",
        "com.samsung.android.app.smartcapture"
    )

    private fun esRuido(pkg: String): Boolean {
        if (pkg in RUIDO_EXACTO) return true
        // Teclados: el foco del IME no es una app en primer plano.
        if (pkg.contains("inputmethod") || pkg.endsWith(".ime")) return true
        return false
    }

    // ── Memoria de ventanas (la usa el servicio real y el banco JVM) ──
    @Volatile var ultimoPkg: String = ""
        private set
    @Volatile var ultimoEnMs: Long = 0L
        private set

    /// Avistamiento pendiente para un Muro muerto: paquete + reloj.
    @Volatile private var pendientePkg: String = ""
    @Volatile private var pendienteEnMs: Long = 0L

    /// Debounce del modo autónomo: último paquete juzgado y cuándo.
    /// Solo lo refresca una DECISIÓN tomada (MOSTRAR/AVISO) — nunca un
    /// silencio de candado: cuando el candado cae, el avistamiento
    /// siguiente puede levantar la carta (semántica del Muro).
    @Volatile private var autonLastPkg: String = ""
    @Volatile private var autonLastAt: Long = 0L

    /**
     * CLASIFICA un evento de ventana (TYPE_WINDOW_STATE_CHANGED).
     *
     * @param pkg paquete de la ventana que TOMÓ el foco
     * @param propio paquete de FUEGO («com.fuego.launcher»)
     * @param enemigos FireState.snapshotEnemies() — la lista del usuario
     * @param ahoraMs reloj INYECTADO (elapsedRealtime en el móvil; un
     *        reloj simulado en el banco de pruebas)
     */
    fun clasificar(pkg: String, propio: String, enemigos: Set<String>, ahoraMs: Long): Int {
        if (pkg.isEmpty()) return DEC_NADA
        // Eco: mismo paquete en ráfaga — se consume, no avisa.
        if (pkg == ultimoPkg && ahoraMs - ultimoEnMs in 0 until ECO_MS) {
            return DEC_ECO
        }
        ultimoPkg = pkg
        ultimoEnMs = ahoraMs
        if (esRuido(pkg)) return DEC_RUIDO
        if (pkg == propio) return DEC_CASA
        if (pkg in enemigos) return DEC_GUARDIA
        return DEC_NADA
    }

    /// El Muro puede estar muerto (OEM lo congeló): el avistamiento se
    /// deja anotado y el primer tick del Muro renacido lo consume.
    fun anotarPendiente(pkg: String, ahoraMs: Long) {
        pendientePkg = pkg
        pendienteEnMs = ahoraMs
    }

    /// Toma (y borra) el avistamiento pendiente si sigue fresco.
    fun tomarPendiente(ahoraMs: Long, frescuraMs: Long = PENDIENTE_MS): String {
        val p = pendientePkg
        if (p.isEmpty()) return ""
        if (ahoraMs - pendienteEnMs > frescuraMs) {
            pendientePkg = ""
            return ""
        }
        pendientePkg = ""
        return p
    }

    /// ¿Hay aviso pendiente sin consumir? (introspección / QA).
    fun hayPendiente(): Boolean = pendientePkg.isNotEmpty()

    /**
     * v6.9.4 — LA DECISIÓN DEL GUARDIÁN AUTÓNOMO (Muro muerto).
     *
     * El Vigía ya no depende del Muro para levantar la carta: la carta
     * (PaseFlotante), la noche (AtardecerOverlay) y la expulsión
     * (FuegoPip) son objetos auto-contenidos. Esta función replica
     * las LEYES de MuroService.guardEnemy() en Kotlin puro para que
     * el banco JVM las pruebe con las secuencias reales:
     *
     *   • REGLA DE ESCENARIO (v6.8.1): si el engranaje de FuegoPip gira
     *     o un velo (atardecer/noche) cubre la pantalla → SILENCIO. El
     *     escenario tiene dueño; el autónomo no martilla.
     *   • LA CARTA YA ESTÁ ARRIBA: su cuenta manda → SILENCIO.
     *   • PASE VÁLIDO: el enemigo está pagado → SILENCIO (el vencimiento
     *     lo vigilan la alarma nativa, el timer de Dart y el tick del
     *     Muro cuando viva; isPassStillValid() ya purgó al vencido
     *     antes de llegar aquí — aquí no hay zombis).
     *   • DEBOUNCE por paquete (4 s — el espejo del WALL_DEBOUNCE_MS):
     *     un encuentro en curso no se re-juzga. Los silencios de
     *     candado NO refrescan el reloj: cuando el candado cae, el
     *     avistamiento siguiente puede levantar la carta.
     *   • BLOQUEO TOTAL: carta-aviso + expulsión dura (la ley de siempre).
     *   • Resto: LA CARTA DE PASES — el Vigía solo.
     *
     * @param pkg paquete de la ventana ENEMIGA que tomó el foco
     * @param propio paquete de FUEGO («com.fuego.launcher»)
     * @param passValid FireState.isPassStillValid() — ya reseteó al
     *        vencido ANTES de llamarse: aquí solo existen «vigente» y
     *        «no hay pase» (el zombi murió en la puerta)
     * @param passAutoriza FireState.isPassAuthorizedFor(pkg) — ¿el pase
     *        vivo CUBRE a esta app? (v14.63: la orden del Director)
     * @param fullyBlocked FireState.isFullyBlockedPkg(pkg)
     * @param engranajeBusy FuegoPip.isBusy()
     * @param veloVivo AtardecerOverlay.isRunning()
     * @param cartaUp PaseFlotante.isUp()
     * @param ahoraMs reloj INYECTADO (elapsedRealtime en el móvil;
     *        reloj simulado en el banco de pruebas)
     */
    fun decidirAutonomo(
        pkg: String,
        propio: String,
        passValid: Boolean,
        passAutoriza: Boolean,
        fullyBlocked: Boolean,
        engranajeBusy: Boolean,
        veloVivo: Boolean,
        cartaUp: Boolean,
        ahoraMs: Long
    ): Int {
        if (pkg.isEmpty() || pkg == propio) return AUTON_SILENCIO
        // REGLA DE ESCENARIO — los mismos candados de guardEnemy().
        if (engranajeBusy || veloVivo || cartaUp) return AUTON_SILENCIO
        // Pase vivo que CUBRE al enemigo: está pagado — el autónomo
        // no expulsa (la purga del vencimiento lo vela).
        if (passValid && passAutoriza) return AUTON_SILENCIO
        // Debounce por paquete (no refrescado por silencios de candado).
        if (pkg == autonLastPkg &&
            ahoraMs - autonLastAt in 0 until AUTON_DEBOUNCE_MS
        ) {
            return AUTON_SILENCIO
        }
        autonLastPkg = pkg
        autonLastAt = ahoraMs
        // v14.63 · LA AUTORIDAD — pase vivo que NO cubre: expulsión
        // (la orden nueva: «si no se utiliza ninguna opción permitida
        // del pase, debe expulsar automáticamente»).
        if (passValid && !passAutoriza) return AUTON_EXPULSA_NO_CUBRE
        return if (fullyBlocked) AUTON_AVISO else AUTON_MOSTRAR
    }

    /// Reset total (lo usa el banco de pruebas entre escenarios).
    fun reiniciar() {
        ultimoPkg = ""
        ultimoEnMs = 0L
        pendientePkg = ""
        pendienteEnMs = 0L
        autonLastPkg = ""
        autonLastAt = 0L
    }
}
