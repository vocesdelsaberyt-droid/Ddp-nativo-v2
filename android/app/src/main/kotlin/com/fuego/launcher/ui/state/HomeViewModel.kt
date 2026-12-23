package com.fuego.launcher.ui.state

import android.app.Application
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.util.Log
import androidx.core.content.ContextCompat
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.fuego.launcher.ConcesionTranquila
import com.fuego.launcher.FireState
import kotlinx.collections.immutable.ImmutableList
import kotlinx.collections.immutable.toPersistentList
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.text.Collator
import java.util.Locale

/**
 * FUEGO · ViewModel de la casa (FASE 3).
 *
 * Un único StateFlow<HomeUiState> expuesto con collectAsStateWithLifecycle.
 * El reloj hace tick cada segundo pero SOLO emite cuando cambia el minuto
 * (regla §4.3.1: la pantalla no se recompone al tick). El fuego se relee en
 * cada tick (lectura volátil barísima) y solo emite al cambiar. El catálogo
 * de apps corre en Dispatchers.IO con cache en memoria de proceso y se
 * REFRESCA en vivo con los broadcasts del sistema (PACKAGE_ADDED /
 * REMOVED / CHANGED — el cajón renace, la ley v14.58 del original).
 *
 * EL CAJÓN (FASE 3 · C): búsqueda instantánea con el debounce de 70 ms del
 * original, hoja de acciones (dr-sheet) con FIJAR/QUITAR en la home
 * (persistida en la MISMA llave 'fuego_favoritas' de la bóveda Dart —
 * sincronía total con el motor Flutter), INFO, DESINSTALAR y NOMBRE
 * (el renombre de 18 caracteres de la casa).
 */
class HomeViewModel(application: Application) : AndroidViewModel(application) {

    private val appContext: Application get() = getApplication()

    private val _uiState = MutableStateFlow(HomeUiState())
    val uiState: StateFlow<HomeUiState> = _uiState.asStateFlow()

    private var ticker: Job? = null
    private var receiver: BroadcastReceiver? = null

    init {
        // El núcleo de verdad se une al piloto (idempotente: attach es la
        // misma llamada que hace MainActivity — aquí SOLO se lee).
        runCatching { FireState.attach(appContext) }
        // La primera verdad: reloj, fuego, anclaje y catálogo.
        _uiState.update { it.copy(clock = FireStateBridge.clockSnapshot(appContext)) }
        refreshFire()
        refreshApps()
        refreshDrawer()
        // v17.9.14 · LA LEY askTrigger:!1 del canon: el ajuste del ritual
        // (¿el pase pregunta el motivo?) vive en SUS preferencias — false
        // por defecto (la dosis cae DIRECTO al aliento).
        _uiState.update {
            it.copy(drawer = it.drawer.copy(
                pedirMotivoEnPase = FireStateBridge.pedirMotivoEnPase(appContext),
            ))
        }
    }

    /** El ciclo de vida manda: el ticker vive solo con la pantalla viva. */
    fun onActive() {
        if (ticker?.isActive == true) return
        ticker = viewModelScope.launch {
            while (true) {
                delay(1000L)
                tick()
            }
        }
        // La casa relee la verdad al volver a verse (ley del guardián del
        // número de __telar.js: la verdad se reafirma en cada retorno).
        tick()
        refreshApps()
        refreshDrawer()
        registerPackageReceiver()
    }

    fun onIdle() {
        ticker?.cancel()
        ticker = null
        unregisterPackageReceiver()
    }

    private fun tick() {
        val clock = FireStateBridge.clockSnapshot(appContext)
        _uiState.update { state ->
            if (state.clock.hourMinute == clock.hourMinute && state.clock.date == clock.date) {
                state
            } else {
                state.copy(clock = clock)
            }
        }
        refreshFire()
    }

    private fun refreshFire() {
        val fire = FireStateBridge.fireCounter(appContext)
        _uiState.update { state ->
            if (state.fire == fire) state else state.copy(fire = fire)
        }
        val anchor = FireStateBridge.anchor(appContext).let { a ->
            // La frase respira solo si el velo se abrió en AJUSTES
            // (fuego_phrase_rest = "visible"; el default la calla) y la
            // foto del ancla viaja con su ruta (la ley /__photo).
            a.copy(
                showPhrase = FireStateBridge.phraseVisible(appContext),
                photoPath = FireStateBridge.anchorPhotoPath(appContext),
            )
        }
        _uiState.update { state ->
            if (state.anchor == anchor) state else state.copy(anchor = anchor)
        }
    }

    private fun refreshApps() {
        viewModelScope.launch {
            // LA LEY DE LA CASA (auditoría visual 1:1 + cura v17.9.6 del
            // Redmi físico): la home SIEMPRE viste SUS CUATRO — la zona de
            // apps jamás nace vacía. Tres capas de verdad:
            //   1. Las favoritas de la bóveda Dart (fuego_favoritas).
            //   2. HUECOS dentro de una lista viva → ghosts «— elegir —»
            //      (el original: favoriteLabels pinta las 4 ranuras).
            //   3. BÓVEDA VACÍA → FALLBACK LIMPIO con las 4 primeras apps
            //      REALES instaladas (la orden del Director: la revelación
            //      muestra apps de verdad, jamás un hueco negro muerto).
            val favorites = FireStateBridge.favoritePackages(appContext)
            val rows = if (favorites.any { it.isNotEmpty() }) {
                val installed = AppCatalogCache.apps(appContext)
                    .associateBy { it.packageName }
                val customLabels = FireStateBridge.customLabels(appContext)
                val slots = (0 until FireStateBridge.FAVORITE_SLOTS).map { i ->
                    val pkg = favorites.getOrNull(i).orEmpty()
                    val app = installed[pkg]
                    when {
                        app == null -> AppRowState(
                            packageName = "",
                            label = FireStateBridge.GHOST_LABEL,
                            slot = i,
                        )
                        else -> AppRowState(
                            packageName = pkg,
                            label = customLabels[pkg] ?: app.label,
                            category = app.category,
                            slot = i,
                        )
                    }
                }
                // El orden del piloto (arrastre persistido) manda sobre las
                // ranuras; los ghosts respiran al final de la verdad viva.
                val order = FireStateBridge.pilotOrder(appContext)
                if (order.isEmpty()) {
                    slots
                } else {
                    val slotIndex = slots.withIndex().associate { (i, r) -> r to i }
                    slots.sortedBy { row ->
                        val position = order.indexOf(row.packageName)
                        if (position >= 0) position else order.size + (slotIndex[row] ?: 0)
                    }
                }
            } else {
                // EL FALLBACK DEL DIRECTOR: las 4 primeras apps reales del
                // teléfono (catálogo vivo, orden de la casa), sin inventar
                // paquetes. La revelación respira vida desde el primer día.
                AppCatalogCache.apps(appContext)
                    .filter { it.packageName.isNotEmpty() }
                    .take(FireStateBridge.FAVORITE_SLOTS)
                    .mapIndexed { i, app -> app.copy(slot = i) }
            }
            _uiState.update { state ->
                if (state.apps == rows) state else state.copy(apps = rows.toPersistentList())
            }
        }
    }

    // ═══════════════════════════════════════════════════════════════════
    // EL CAJÓN: catálogo vivo + broadcasts del sistema
    // ═══════════════════════════════════════════════════════════════════

    private fun refreshDrawer() {
        viewModelScope.launch {
            val apps = DrawerCatalogCache.apps(appContext)
            _uiState.update { state ->
                state.copy(drawer = state.drawer.copy(
                    apps = apps,
                    loading = false,
                ))
            }
            refreshApps()
        }
    }

    /**
     * v14.58 «EL CAJÓN FRESCO»: el sistema cuenta lo que instaló o
     * desinstaló y el cajón lo renace. Receiver clásico de PACKAGE_*:
     * protected system broadcasts (exentos del flag RECEIVER_* de API 34,
     * pero se declara NOT_EXPORTED por higiene vía ContextCompat).
     */
    private fun registerPackageReceiver() {
        if (receiver != null) return
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addAction(Intent.ACTION_PACKAGE_CHANGED)
            addDataScheme("package")
        }
        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent?) {
                DrawerCatalogCache.invalidate()
                refreshDrawer()
            }
        }
        runCatching {
            ContextCompat.registerReceiver(
                appContext, receiver!!, filter, ContextCompat.RECEIVER_NOT_EXPORTED,
            )
        }.onFailure { Log.w(TAG, "cajón: receiver no vive (${it.message})") }
    }

    private fun unregisterPackageReceiver() {
        receiver?.let { runCatching { appContext.unregisterReceiver(it) } }
        receiver = null
    }

    /** Reordena la lista tras un arrastre y persiste el orden del piloto. */
    fun moveApp(from: Int, to: Int) {
        if (from == to) return
        val current = _uiState.value.apps
        if (from !in current.indices || to !in current.indices) return
        val moved = current.toMutableList().apply {
            add(to, removeAt(from))
        }
        _uiState.update { it.copy(apps = moved.toPersistentList()) }
        FireStateBridge.savePilotOrder(appContext, moved.map { it.packageName }.filter { it.isNotEmpty() })
    }

    /** Un solo punto de entrada para todos los eventos de la vista. */
    fun onEvent(event: HomeUiEvent) {
        when (event) {
            // ── La home ──────────────────────────────────────────────────
            // v17.9.8 · APERTURA INSTANTÁNEA: el Intent nace en el hilo
            // principal, SIN corrutina ni espera de canal (el dedo suelta
            // y la app ya vuela — FLAG_ACTIVITY_NEW_TASK en start()).
            is HomeUiEvent.OpenApp -> {
                FireStateBridge.launchIntent(appContext, event.app)?.let { start(it) }
                    ?: Log.w(TAG, "no se resuelve ${event.app.packageName}")
            }

            is HomeUiEvent.OpenAppDetails -> start(FireStateBridge.appDetailsIntent(event.app.packageName))

            is HomeUiEvent.DockActivated -> {
                // FASE 4: AJUSTES abre LOS AJUSTES DE LA APP (la ruta real del
                // motor Flutter con su selector de foto/frase del ancla), no
                // los del sistema — la orden del Director. TELÉFONO y CÁMARA
                // siguen siendo las puertas nativas de siempre.
                val intent = when (event.action) {
                    DockAction.PHONE -> FireStateBridge.dialIntent()
                    DockAction.SETTINGS ->
                        FireStateBridge.appRouteIntent(appContext, ROUTE_AJUSTES)
                    DockAction.CAMERA -> FireStateBridge.cameraIntent()
                }
                start(intent)
            }

            HomeUiEvent.OpenClockApp -> {
                FireStateBridge.clockAppIntent(appContext)?.let { start(it) }
                    ?: Log.w(TAG, "sin app de reloj visible")
            }

            HomeUiEvent.OpenFireSheet -> _uiState.update {
                if (it.sheet == null) it.copy(sheet = HomeSheet.FireDetails) else it
            }

            HomeUiEvent.DismissSheet -> _uiState.update { it.copy(sheet = null) }

            is HomeUiEvent.MoveApp -> moveApp(event.from, event.to)

            is HomeUiEvent.OpenActionBar -> _uiState.update {
                // Tocar la misma fila de nuevo cierra el menú (el gesto natural).
                if (it.actionRow == event.app) it.copy(actionRow = null)
                // v18.0.0 · cada apertura nace SU sesión: la línea ámbar del
                // temporizador respira desde 1f aunque la app sea la misma
                // (el defecto ③ del Redmi: la línea estática que no se consume).
                else it.copy(actionRow = event.app, menuSession = it.menuSession + 1)
            }

            HomeUiEvent.CloseActionBar -> _uiState.update { it.copy(actionRow = null) }

            // ── LA FRASE ANCLA (FASE 1.4) ───────────────────────────────
            is HomeUiEvent.SavePhrase -> {
                FireStateBridge.savePhrase(appContext, event.phrase)
                // La UI respira al instante: el ancla relee la bóveda.
                refreshFire()
            }

            // ── EL MENÚ CONTEXTUAL REAL DE LAS CUATRO ───────────────────
            is HomeUiEvent.AppInfo -> start(FireStateBridge.appDetailsIntent(event.app.packageName))

            is HomeUiEvent.UninstallApp -> {
                _uiState.update { it.copy(actionRow = null) }
                start(FireStateBridge.uninstallIntent(event.app.packageName))
            }

            is HomeUiEvent.RenameHomeApp -> {
                FireStateBridge.saveCustomLabel(appContext, event.app.packageName, event.label)
                _uiState.update { it.copy(actionRow = null) }
                refreshApps()
                refreshDrawer()
            }

            is HomeUiEvent.BlockApp -> blockFromHome(event.app)

            // ── EL CAJÓN ─────────────────────────────────────────────────
            is HomeUiEvent.DrawerQuery -> _uiState.update {
                it.copy(drawer = it.drawer.copy(query = event.query))
            }

            is HomeUiEvent.OpenDrawerApp -> {
                // v17.9.12 · EL DEFECTO ⑤ DEL REDMI: el sello PASE (TOLL)
                // abre LA HOJA DE PASES NUEVA DEL ORIGINAL (la v17.7.2 del
                // web85: tokens circulares + 4 dosis + TU MEDIDA con su
                // «Próximamente») — composición NATIVA 1:1 sobre el cajón.
                // Jamás la hoja vieja del motor, jamás el peaje, jamás una
                // pantalla vacía: la puerta del sello ES esta hoja.
                if (event.app.state == DrawerAppState.TOLL) {
                    _uiState.update {
                        it.copy(drawer = it.drawer.copy(
                            query = "",
                            pickerSlot = -1,
                            sheetApp = null,
                            passesApp = event.app,
                        ))
                    }
                    return
                }
                // La app nace; el buscador se limpia y la casa vuelve a su
                // página 0 (el pager escucha el estado, como manda el orden).
                // (La BLOQUEADA no llega aquí por el gesto del cajón — su
                // fila vibra — pero la ley del peaje queda blindada.)
                if (event.app.state == DrawerAppState.BLOCKED) {
                    start(
                        FireStateBridge.appRouteIntent(
                            appContext,
                            drawerRouteFor(DrawerAppState.BLOCKED) ?: "peaje",
                            mapOf(
                                "app" to event.app.realLabel,
                                "pkg" to event.app.packageName,
                            ),
                        )
                    )
                    return
                }
                _uiState.update {
                    it.copy(drawer = it.drawer.copy(
                        query = "",
                        pickerSlot = -1,
                        sheetApp = null,
                    ))
                }
                // v17.9.8 · SIN CORRUTINA: el PackageManager se pregunta en
                // el hilo de UI (una llamada cacheada, microsegundos) y el
                // Intent despega con FLAG_ACTIVITY_NEW_TASK en el mismo frame.
                val intent = appContext.packageManager
                    .getLaunchIntentForPackage(event.app.packageName)
                intent?.let { start(it) }
                    ?: Log.w(TAG, "cajón: ${event.app.packageName} no abre")
            }

            // v17.9.12 · LA CONCESIÓN TRANQUILA DE LA HOJA NUEVA: la dosis
            // (2/5/10/15 min) nace YA (el bolsillo honesto, las alarmas y
            // la contabilidad diferida de ConcesionTranquila — el MISMO
            // camino que la carta flotante v6.9.13), la hoja muere y la
            // app enemiga respira.
            is HomeUiEvent.GrantPass -> {
                val expiry = ConcesionTranquila.conceder(
                    appContext,
                    event.app.packageName,
                    event.minutes,
                )
                _uiState.update {
                    it.copy(drawer = it.drawer.copy(
                        query = "",
                        pickerSlot = -1,
                        sheetApp = null,
                        passesApp = null,
                        // v18.0.0 · el ritual muere con la hoja (fases a Idle).
                        passStep = PassStep.Idle,
                        passDosis = null,
                        passTrigger = null,
                    ))
                }
                if (expiry > 0L) {
                    val intent = appContext.packageManager
                        .getLaunchIntentForPackage(event.app.packageName)
                    intent?.let { start(it) }
                    refreshFire()
                } else {
                    Log.w(TAG, "pase RECHAZADO (${event.app.packageName}, ${event.minutes} min): bolsillo vacío")
                }
            }

            // ── v18.0.0 · EL RITUAL DEL PASE (r85 1:1) ───────────────
            // dosis → trigger («¿QUÉ TE TRAJO AQUÍ?» · 5 fichas · OMITIR)
            // → breath (foto ancla + aliento 15 s) → entrega (recibo 2,4 s)
            // → la concesión TRANQUILA nace y la app enemiga respira.
            is HomeUiEvent.PassDoseChosen -> _uiState.update {
                it.copy(drawer = it.drawer.copy(
                    passesApp = event.app,
                    passDosis = event.dosis,
                    // v17.9.14 (ajuste 3): la ley `askTrigger:!1` del canon
                    // (offset 32425 del bundle r85) — el paso TRIGGER solo
                    // respira con el ajuste pedirMotivoEnPase; por defecto
                    // la dosis cae DIRECTO al aliento (foto ancla + 15 s).
                    passStep = pasoTrasDosis(it.drawer.pedirMotivoEnPase),
                ))
            }

            is HomeUiEvent.PassTriggerChosen -> _uiState.update {
                it.copy(drawer = it.drawer.copy(
                    passTrigger = event.trigger,
                    passStep = PassStep.Breath,
                ))
            }

            HomeUiEvent.PassBreathDone -> {
                val st = _uiState.value
                val dosis = st.drawer.passDosis
                val app = st.drawer.passesApp
                if (st.drawer.passStep == PassStep.Breath && dosis != null && app != null) {
                    // v17.9.14 · EL FUEGO REAL SE CONGELA AQUÍ: el recibo
                    // respira la verdad del bolsillo (ej. 45 → 25 tras el
                    // coste). El bolsillo AÚN NO SE TOCA — la entrega pinta
                    // la cuenta y la concesión nace cuando la animación
                    // COMPLETA (PassEntregaDone) — cancelar a mitad de camino
                    // muere sin gastar (el bolsillo jamás se toca dos veces).
                    _uiState.update {
                        it.copy(drawer = it.drawer.copy(
                            passStep = PassStep.Entrega,
                            passFuegoAntes = st.fire.value,
                            passFuegoDespues = (st.fire.value - dosis.cost).coerceAtLeast(0),
                        ))
                    }
                }
            }

            // v17.9.14 (ajuste 5): la animación del recibo (el fuego real
            // contando 45 → 25 y la llama auténtica encogiéndose en GPU)
            // COMPLETÓ — la app destino nace AL INSTANTE (sin esperas
            // muertas): la espera fija de 2,4 s del r128 muere. Si el dedo
            // canceló mientras la animación vivía, el estado ya no es
            // Entrega y el bolsillo jamás se toca.
            HomeUiEvent.PassEntregaDone -> {
                val now = _uiState.value
                val dosis = now.drawer.passDosis
                val app = now.drawer.passesApp
                if (now.drawer.passStep == PassStep.Entrega && dosis != null && app != null) {
                    onEvent(HomeUiEvent.GrantPass(app, dosis.mins))
                }
            }

            HomeUiEvent.PassRitualCancel -> _uiState.update {
                it.copy(drawer = it.drawer.copy(
                    passStep = PassStep.Idle,
                    passDosis = null,
                    passTrigger = null,
                    passesApp = null,
                ))
            }

            HomeUiEvent.ClosePassesSheet -> _uiState.update {
                it.copy(drawer = it.drawer.copy(
                    passesApp = null,
                    passStep = PassStep.Idle,
                    passDosis = null,
                    passTrigger = null,
                ))
            }

            is HomeUiEvent.OpenDrawerSheet -> _uiState.update {
                if (it.drawer.sheetApp == event.app) it
                else it.copy(drawer = it.drawer.copy(sheetApp = event.app))
            }

            HomeUiEvent.DismissDrawerSheet -> _uiState.update {
                it.copy(drawer = it.drawer.copy(sheetApp = null))
            }

            is HomeUiEvent.PinApp -> pinApp(event.app, firstFreeSlot())

            is HomeUiEvent.UnpinApp -> unpinApp(event.app)

            is HomeUiEvent.DrawerAppInfo -> start(FireStateBridge.appDetailsIntent(event.app.packageName))

            is HomeUiEvent.DrawerAppUninstall -> {
                // El cajón se limpia: la hoja muere y la casa respira.
                _uiState.update { it.copy(drawer = it.drawer.copy(sheetApp = null)) }
                start(FireStateBridge.uninstallIntent(event.app.packageName))
            }

            is HomeUiEvent.RenameApp -> {
                FireStateBridge.saveCustomLabel(appContext, event.app.packageName, event.label)
                _uiState.update { it.copy(drawer = it.drawer.copy(sheetApp = null)) }
                refreshApps()
                refreshDrawer()
            }

            is HomeUiEvent.PickForSlot -> _uiState.update {
                it.copy(drawer = it.drawer.copy(
                    pickerSlot = event.slot,
                    query = "",
                    sheetApp = null,
                ))
            }

            is HomeUiEvent.AssignFavorite -> pinApp(event.app, event.slot)

            HomeUiEvent.GoHome -> _uiState.update {
                it.copy(drawer = it.drawer.copy(query = "", pickerSlot = -1))
            }

            // ── FASE 4 · LA PUERTA A LAS PANTALLAS REALES ─────────────
            is HomeUiEvent.OpenRoute -> start(
                FireStateBridge.appRouteIntent(appContext, event.route, event.params)
            )
        }
    }

    /**
     * v17.9.8 · BLOQUEAR DESDE LA HOME (el menú real del original): la app
     * sale de la CUATRO al instante (su ranura vuelve al ghost) y entra al
     * muro de la bóveda Dart. La limpieza del alias sigue al bloqueo.
     */
    private fun blockFromHome(app: AppRowState) {
        if (app.ghost || app.packageName.isEmpty()) return
        FireStateBridge.addPackageToWall(appContext, app.packageName)
        if (FireStateBridge.customLabels(appContext).containsKey(app.packageName)) {
            FireStateBridge.saveCustomLabel(appContext, app.packageName, "")
        }
        val favorites = FireStateBridge.favoritePackages(appContext).toMutableList()
        while (favorites.size < FireStateBridge.FAVORITE_SLOTS) favorites.add("")
        if (app.slot in favorites.indices) favorites[app.slot] = ""
        favorites.removeAll { it == app.packageName }
        while (favorites.size < FireStateBridge.FAVORITE_SLOTS) favorites.add("")
        FireStateBridge.saveFavoritePackages(appContext, favorites.take(FireStateBridge.FAVORITE_SLOTS))
        _uiState.update { it.copy(actionRow = null) }
        refreshApps()
        refreshDrawer()
    }

    /** La primera ranura libre de las CUATRO (-1 si todas viven). */
    private fun firstFreeSlot(): Int {
        val favorites = FireStateBridge.favoritePackages(appContext)
        for (i in 0 until FireStateBridge.FAVORITE_SLOTS) {
            if (favorites.getOrNull(i).isNullOrEmpty()) return i
        }
        return -1
    }

    /**
     * FIJAR: la app viste la ranura libre (o la primera si la casa está
     * llena: la ley del original es sustituir la más antigua) y la verdad
     * viaja a la bóveda Dart — la MISMA llave que lee el motor Flutter.
     */
    private fun pinApp(app: DrawerApp, slot: Int) {
        if (app.state == DrawerAppState.BLOCKED) return  // el muro no se fija
        val favorites = FireStateBridge.favoritePackages(appContext).toMutableList()
        while (favorites.size < FireStateBridge.FAVORITE_SLOTS) favorites.add("")
        val target = if (slot in 0 until FireStateBridge.FAVORITE_SLOTS) slot else {
            val free = favorites.indexOfFirst { it.isEmpty() }
            if (free >= 0) free else 0
        }
        // La app no puede vivir dos veces: su ranura vieja se vacía.
        favorites.removeAll { it == app.packageName }
        while (favorites.size < FireStateBridge.FAVORITE_SLOTS) favorites.add("")
        favorites[target] = app.packageName
        FireStateBridge.saveFavoritePackages(appContext, favorites.take(FireStateBridge.FAVORITE_SLOTS))
        _uiState.update {
            it.copy(drawer = it.drawer.copy(sheetApp = null, pickerSlot = -1))
        }
        refreshApps()
    }

    /** QUITAR: la ranura vuelve a su ghost, la bóveda lo aprende. */
    private fun unpinApp(app: DrawerApp) {
        val favorites = FireStateBridge.favoritePackages(appContext)
            .filter { it != app.packageName }
        FireStateBridge.saveFavoritePackages(appContext, favorites)
        _uiState.update { it.copy(drawer = it.drawer.copy(sheetApp = null)) }
        refreshApps()
    }

    private fun start(intent: Intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        runCatching { appContext.startActivity(intent) }
            .onFailure { Log.w(TAG, "la puerta no abrió: ${it.message}") }
    }

    private companion object {
        const val TAG = "Fuego/HomeVM"

        /** FASE 4 · las rutas del motor Flutter que la casa nativa abre. */
        const val ROUTE_AJUSTES = "ajustes"
        const val ROUTE_PEAJE = "peaje"
    }
}

/**
 * v17.9.12 · LA PUERTA DEL CAJÓN (verdad pura, medible en el banco):
 *  - TOLL (sello PASE) → null: LA HOJA DE PASES NUEVA NATIVA respira sobre
 *    el cajón (drawer.passesApp) — jamás el peaje ni la hoja vieja del
 *    motor (el defecto ⑤ del Redmi).
 *  - BLOCKED → `peaje`: el peaje del 4º intento (la app tras el muro).
 *  - NORMAL → null: la app se lanza con su Intent.
 */
internal fun drawerRouteFor(state: DrawerAppState): String? = when (state) {
    DrawerAppState.TOLL -> null
    DrawerAppState.BLOCKED -> "peaje"
    DrawerAppState.NORMAL -> null
}

/**
 * Cache en memoria de proceso para el catálogo de apps: la consulta a
 * PackageManager corre en IO una vez y su resultado sobrevive a rotaciones
 * y recreaciones de la actividad (respuesta instantánea, §4.4 de la
 * auditoría). La revalidación nace de los broadcasts PACKAGE_*.
 */
internal object AppCatalogCache {

    @Volatile
    private var cached: List<AppRowState>? = null

    suspend fun apps(context: Context): ImmutableList<AppRowState> {
        cached?.let { return it.toPersistentList() }
        val loaded = FireStateBridge.queryLaunchableApps(context)
        cached = loaded
        return loaded.toPersistentList()
    }
}

/**
 * El catálogo del CAJÓN (con nombres personalizados y estados del muro),
 * ordenado con el Collator es-ES de la casa (el mismo localeCompare del
 * bundle: «sensitivity base» = fuerza PRIMARIA).
 */
internal object DrawerCatalogCache {

    @Volatile
    private var cached: ImmutableList<DrawerApp>? = null

    fun invalidate() {
        cached = null
    }

    suspend fun apps(context: Context): ImmutableList<DrawerApp> {
        cached?.let { return it }
        val collator = Collator.getInstance(Locale("es"))
            .apply { strength = Collator.PRIMARY }
        val loaded = FireStateBridge.queryDrawerApps(context)
            .sortedWith(compareBy(collator) { it.label })
        val list = loaded.toPersistentList()
        cached = list
        return list
    }
}
