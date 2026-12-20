package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.63 «LA AUTORIDAD» — EL VEREDICTO ÚNICO DE LAS RESTRICCIONES.
//
// LA CAUSA RAÍZ QUE ESTE ARCHIVO CURA: la decisión de «¿esta app puede
// usarse AHORA?» vivía REPLICADA en cuatro caminos (guardEnemy del
// Muro, decidirAutonomo del Vigía, el reflejo, el asedio PiP), cada
// uno con su propia lectura del pase — y el pase era UNIVERSAL
// (v2.8.4): con un pase de YouTube vivo, TikTok quedaba abierto.
// La orden del Director es explícita: «Debe reconocer cuándo una
// aplicación está autorizada por un pase. Si no se utiliza ninguna
// opción permitida del pase, debe expulsar automáticamente al
// usuario de la aplicación restringida».
//
// LA ARQUITECTURA: UNA sola función pura juzga. Todos los caminos le
// obedecen. Sin Android, sin reloj propio (se inyecta), sin Estado —
// para que el banco JVM la pruebe con las SECUENCIAS REALES (la
// doctrina de VigilanteKernel, extendida a todo el sistema).
// ─────────────────────────────────────────────────────────────────────────────

/**
 * La autoridad de las restricciones de FUEGO. Pura y determinista:
 * dado un paquete y una fotografía del mundo, UN veredicto.
 */
object Autoridad {

    // ── Los veredictos ───────────────────────────────────────────────
    /** La app es libre (no restringida, pagada por peaje o cubierta
     *  por las opciones permitidas de su pase). */
    const val PERMITIDO = 0

    /** App restringida SIN pase: LA CARTA de pases (la única
     *  superficie de decisión — la ley de la v6.8.0). */
    const val PIDE_PASE = 1

    /** Bloqueo TOTAL (lista del usuario): sin puerta, sin pases —
     *  aviso flotante + expulsión dura. */
    const val EXPULSA_TOTAL = 2

    /** v14.63 · Hay pase vivo pero NO cubre esta app (la orden
     *  nueva): aviso + expulsión — «expulsar automáticamente». */
    const val EXPULSA_NO_CUBIERTO = 3

    /** El paquete es de FUEGO mismo o no dice nada (ruido). */
    const val IGNORA = 4

    /**
     * EL JUICIO — una sola ley para todos los caminos.
     *
     * @param pkg el paquete juzgado
     * @param propio el paquete de FUEGO («com.fuego.launcher»)
     * @param enemigos FireState.snapshotEnemies() (restringidas +
     *        bloqueadas totales + hacheadas hoy)
     * @param fullyBlocked FireState.fullyBlockedApps (la lista del
     *        usuario: ni con pase)
     * @param peajeVivo ¿el minuto pagado del peaje está vivo?
     * @param peajePkg el paquete del peaje en curso
     * @param passValid ¿hay pase VIVO? (isPassStillValid ya purgó zombis)
     * @param passAutoriza ¿el pase vivo CUBRE a pkg?
     *        (FireState.isPassAuthorizedFor)
     */
    fun juzgar(
        pkg: String,
        propio: String,
        enemigos: Set<String>,
        fullyBlocked: Set<String>,
        peajeVivo: Boolean,
        peajePkg: String,
        passValid: Boolean,
        passAutoriza: Boolean,
        tregua: Boolean = false
    ): Int {
        if (pkg.isEmpty() || pkg == propio) return IGNORA
        if (pkg !in enemigos) return PERMITIDO
        if (pkg in fullyBlocked) return EXPULSA_TOTAL
        // v16.1.3 (auditoría H-06): LA TREGUA manda también en nativo —
        // durante la tregua las restringidas abren sin pase ni peaje
        // (mismo orden de decisión que el cajón Dart). Antes la
        // Autoridad no la conocía: entrada por Recientes en tregua =
        // carta + posible peaje injusto.
        if (tregua) return PERMITIDO
        // El minuto pagado del peaje respira (su alarma lo expulsa a
        // su hora — la ley del 4º intento).
        if (peajeVivo && pkg == peajePkg) return PERMITIDO
        // Pase vivo que CUBRE esta app: libre.
        if (passValid && passAutoriza) return PERMITIDO
        // v14.63 · Pase vivo que NO la cubre: expulsión (la orden nueva).
        if (passValid && !passAutoriza) return EXPULSA_NO_CUBIERTO
        // Sin pase: la carta.
        return PIDE_PASE
    }

    /// Reset de introspección (banco de pruebas).
    fun reiniciar() {
        // Sin estado hoy — el banco lo pide por simetría con el kernel.
    }
}
