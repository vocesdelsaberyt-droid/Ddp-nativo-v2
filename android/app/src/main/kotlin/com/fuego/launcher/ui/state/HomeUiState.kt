package com.fuego.launcher.ui.state

import kotlinx.collections.immutable.ImmutableList
import kotlinx.collections.immutable.persistentListOf
import androidx.compose.runtime.Immutable

/**
 * FUEGO · Jerarquía de estado inmutable de la casa (FASE 3).
 *
 * Un único StateFlow expone esta jerarquía; cada lista interna es
 * ImmutableList, de modo que Compose puede saltarse la recomposición de
 * todo lo que no cambió. La regla de la casa se respeta: la UI NUNCA
 * escribe en FireState, solo lee a través de FireStateBridge — y las
 * ESCASAS escrituras de FASE 3 (fijar las CUATRO, renombrar) viajan
 * por FireStateBridge a la bóveda Dart, jamás al motor nativo.
 */
@Immutable
data class HomeUiState(
    val clock: ClockState = ClockState(),
    val fire: FireCounterState = FireCounterState(),
    val anchor: AnchorState = AnchorState(),
    val apps: ImmutableList<AppRowState> = persistentListOf(),
    val dock: ImmutableList<DockItem> = persistentListOf(
        DockItem(DockAction.PHONE, "TELÉFONO"),
        DockItem(DockAction.SETTINGS, "AJUSTES"),
        DockItem(DockAction.CAMERA, "CÁMARA"),
    ),
    /** Hoja modal abierta (nula = cerrada). */
    val sheet: HomeSheet? = null,
    /** Fila con la barra de acciones contextuales abierta. */
    val actionRow: AppRowState? = null,
    /**
     * v18.0.0 · LA SESIÓN DEL MENÚ (el defecto ③ del Redmi): un pulso que
     * nace con CADA apertura de la barra. La línea ámbar del temporizador
     * se aferra a este pulso — reabrir el menú para la MISMA app reinicia
     * su Animatable (la key packageName vieja lo dejaba muerto en 0f:
     * «la línea estática que no se consume»).
     */
    val menuSession: Long = 0L,
    /** EL CAJÓN (FASE 3 · C): su verdad vive aparte, la home no respira con ella. */
    val drawer: DrawerState = DrawerState(),
) {
    val appsEmpty: Boolean get() = apps.isEmpty()
}

/** Reloj: un solo campo de texto por minuto (regla §4.3.1 de la auditoría). */
@Immutable
data class ClockState(
    val hourMinute: String = "",
    val date: String = "",
    val is24h: Boolean = true,
)

/**
 * El número de fuego: intensidad 0..100 leída en tiempo real del núcleo
 * (FireState + la bóveda Dart), con la semilla de la llama y su ley
 * de color. El nombre evita colisionar con el FireState real del núcleo.
 */
@Immutable
data class FireCounterState(
    val value: Int = 45,
    val cap: Int = 100,
    val seed: Int = 7,
    val law: String = "zip",
    /** Evolución 0..1 que respira la llama ((fuego - coste) / cap). */
    val evolution: Float = 0.45f,
    /** Pases mindful disponibles hoy (FireState.passesAvailable). */
    val passesAvailable: Int = 3,
    /** Pase vigente abierto en este momento (FireState.passActive). */
    val passActive: Boolean = false,
)

/** El anclaje visual: foto 4:3 opcional, frase y racha de consistencia. */
@Immutable
data class AnchorState(
    val phrase: String = "",
    val streakDays: Int = 0,
    /** La casa nace con la racha apagada (ley v14.38 de __telar.js). */
    val showStreak: Boolean = false,
    /**
     * La frase SOLO nace si el modo frase está explícitamente activo
     * ('fuego_phrase_rest' = "visible": el velo por defecto la calla).
     */
    val showPhrase: Boolean = false,
    /** Bytes del marco cuando la casa NO tiene foto: dibujo a línea. */
    val hasPhoto: Boolean = false,
    /**
     * FASE 3: la foto del usuario (fuego_photo_path de la bóveda Dart).
     * Ruta vacía → el león de la casa (anchor.png, la ley del original).
     */
    val photoPath: String = "",
)

/**
 * Una fila de la lista de favoritas (ghost: packageName vacío, la
 * ranura "— elegir —" de fire_service.favoriteLabels).
 */
@Immutable
data class AppRowState(
    val packageName: String,
    val label: String,
    /** Mundo del icono (ley r80: 49 mundos, catFor). */
    val category: String = "casa",
    /** La ranura (0..3) de la que nace en la home. */
    val slot: Int = -1,
) {
    /** La ranura sin favorita: "— elegir —" (fire_service.favoriteLabels). */
    val ghost: Boolean get() = packageName.isEmpty()
}

/** Acción fija del dock inferior (las tres puertas de la casa). */
@Immutable
enum class DockAction { PHONE, SETTINGS, CAMERA }

@Immutable
data class DockItem(
    val action: DockAction,
    val label: String,
)

/** Contenido de la hoja modal abierta. */
@Immutable
sealed interface HomeSheet {
    /** Detalle del fuego: intensidad, ley, racha y frase (piloto). */
    data object FireDetails : HomeSheet
}

// ═════════════════════════════════════════════════════════════════════════
// EL CAJÓN DE APPS (FASE 3 · C) — estado y eventos
// ═════════════════════════════════════════════════════════════════════════

/** El estado de una app del cajón ante la casa (la ley de sellos del web85). */
@Immutable
enum class DrawerAppState { NORMAL, TOLL, BLOCKED }

/**
 * Una app del cajón. [label] ya respira el nombre personalizado de la
 * casa (fuego_nombres_personalizados) cuando existe; [realLabel] es la
 * etiqueta del sistema (para "quitar nombre").
 */
@Immutable
data class DrawerApp(
    val packageName: String,
    val label: String,
    val realLabel: String,
    val state: DrawerAppState = DrawerAppState.NORMAL,
    /** El mundo r80 de su glifo (catFor, verbatim). */
    val category: String = "casa",
)

/** La verdad viva del cajón. */
@Immutable
/**
 * v18.0.0 · LAS FASES DEL RITUAL DEL PASE (r85 verbatim: idle → trigger →
 * breath, y la entrega como recibo sobre la hoja). JAMÁS la concesión
 * seca: el aliento ES el precio de verdad del original.
 */
enum class PassStep { Idle, Trigger, Breath, Entrega }

/**
 * v17.9.14 · LA LEY DEL PASO TRAS LA DOSIS (ajuste ③): el canon vive
 * `askTrigger:!1` (offset 32425 del bundle r85) — sin el ajuste, la dosis
 * cae DIRECTO al aliento (foto ancla + 15 s); con él, pasa por el trigger
 * de los motivos. Función PURA: el banco JVM la custodia.
 */
fun pasoTrasDosis(pedirMotivo: Boolean): PassStep =
    if (pedirMotivo) PassStep.Trigger else PassStep.Breath

/**
 * Una dosis de la ley eE del bundle r85: [{mins:2,cost:2},{mins:5,cost:5},
 * {mins:10,cost:12},{mins:15,cost:20}] — VERBATIM.
 */
data class PassDosis(val mins: Int, val cost: Int) {
    companion object {
        val DOSIS = listOf(PassDosis(2, 2), PassDosis(5, 5), PassDosis(10, 12), PassDosis(15, 20))
    }
}

data class DrawerState(
    /** El catálogo completo, ordenado con Collator es (localeCompare "es"). */
    val apps: ImmutableList<DrawerApp> = persistentListOf(),
    /** El texto del buscador (debounce de 70 ms como el original). */
    val query: String = "",
    /** Cargando el catálogo (el primer latido de Dispatchers.IO). */
    val loading: Boolean = true,
    /** La app con la hoja de acciones abierta (long-press, dr-sheet). */
    val sheetApp: DrawerApp? = null,
    /** Modo elegir: la ranura de la home que pidió la app (-1 = nadie). */
    val pickerSlot: Int = -1,
    /**
     * v17.9.12 · LA HOJA DE PASES NUEVA (el defecto ⑤ del Redmi): la app
     * con sello PASE que abrió LA HOJA NATIVA (la de la v17.7.2 del web85:
     * tokens circulares + 4 dosis + TU MEDIDA/PRÓXIMAMENTE). Nula = cerrada.
     * JAMÁS la hoja vieja del motor ni el peaje: la puerta del sello es
     * ESTA hoja, composición nativa 1:1.
     */
    val passesApp: DrawerApp? = null,
    /**
     * v18.0.0 · EL RITUAL DEL PASE: tras elegir la dosis la hoja respira
     * SU flujo — trigger («¿QUÉ TE TRAJO AQUÍ?») → breath (foto ancla +
     * aliento de 15 s) → entrega (el recibo «N MIN») → la app nace.
     */
    val passStep: PassStep = PassStep.Idle,
    /** La dosis que el dedo eligió (la ley eE: 2→2 · 5→5 · 10→12 · 15→20). */
    val passDosis: PassDosis? = null,
    /** El trigger elegido (OMITIR → null — el canon lo guarda igual). */
    val passTrigger: String? = null,
    /**
     * v17.9.14 · LA LEY askTrigger:!1 del canon (offset 32425 del bundle):
     * la selección de motivos vive DESACTIVADA por defecto — la dosis pasa
     * DIRECTO al aliento. El ajuste activable del futuro (persistido en
     * SharedPreferences por FireStateBridge).
     */
    val pedirMotivoEnPase: Boolean = false,
    /**
     * v17.9.14 · EL FUEGO REAL DEL RECIBO, congelado al nacer la entrega:
     * passFuegoAntes es el fuego que el usuario tenía antes del gasto
     * (ej. 45) y passFuegoDespues el que le queda (ej. 45 − coste).
     * −1 = no congelado (la entrega aún no nació).
     */
    val passFuegoAntes: Int = -1,
    val passFuegoDespues: Int = -1,
) {
    /** ¿Esta app ya vive en una de las CUATRO de la home? */
    fun isPinned(pkg: String, favorites: List<String>): Boolean = pkg in favorites
}

/** Eventos que la vista emite hacia el ViewModel. */
sealed interface HomeUiEvent {
    // ── La home ──────────────────────────────────────────────────────────
    data class OpenApp(val app: AppRowState) : HomeUiEvent
    data class OpenAppDetails(val app: AppRowState) : HomeUiEvent
    data class DockActivated(val action: DockAction) : HomeUiEvent
    data object OpenClockApp : HomeUiEvent
    data object OpenFireSheet : HomeUiEvent
    data object DismissSheet : HomeUiEvent
    data class MoveApp(val from: Int, val to: Int) : HomeUiEvent
    data class OpenActionBar(val app: AppRowState) : HomeUiEvent
    data object CloseActionBar : HomeUiEvent

    // ── LA FRASE ANCLA (r85/r88: tocar la frase la edita) ─────────────
    /** Guardar la frase del ancla en la bóveda Dart (fuego_phrase). */
    data class SavePhrase(val phrase: String) : HomeUiEvent

    // ── EL MENÚ CONTEXTUAL DE LAS CUATRO (menú real del original) ──────
    /** INFO: la ficha de la app en Ajustes del sistema. */
    data class AppInfo(val app: AppRowState) : HomeUiEvent
    /** DESINSTALAR: Android pide la confirmación (ACTION_DELETE). */
    data class UninstallApp(val app: AppRowState) : HomeUiEvent
    /** NOMBRE: renombrar la app EN TU HOME (alias privado, techo 18). */
    data class RenameHomeApp(val app: AppRowState, val label: String) : HomeUiEvent
    /** BLOQUEAR: la app sale de la home al instante y entra al muro. */
    data class BlockApp(val app: AppRowState) : HomeUiEvent

    // ── FASE 4 · INTEGRACIÓN TOTAL ────────────────────────────────────────
    /**
     * La casa nativa abre una PANTALLA REAL del motor Flutter por su ruta
     * (ajustes · liga · tribu · ranking · peaje · monje · forja · rescate ·
     * permisos · onboarding): MainActivity la recibe por el extra
     * "fuego.ruta" y el Navigator de Dart la viste. Cero maquetas.
     */
    @Immutable
    data class OpenRoute(
        val route: String,
        val params: Map<String, String> = emptyMap(),
    ) : HomeUiEvent

    // ── EL CAJÓN (FASE 3 · C) ────────────────────────────────────────────
    /** El buscador respira (debounce del original: 70 ms). */
    data class DrawerQuery(val query: String) : HomeUiEvent
    /** Toque corto: abre la app, limpia el buscador y vuelve a la home. */
    data class OpenDrawerApp(val app: DrawerApp) : HomeUiEvent
    /**
     * v17.9.12 · LA HOJA DE PASES NUEVA: la app con sello PASE pide su
     * dosis (2/5/10/15 min) — la concesión TRANQUILA del nativo (el bolsillo
     * honesto, las alarmas, la contabilidad diferida) y la app nace.
     */
    data class GrantPass(val app: DrawerApp, val minutes: Int) : HomeUiEvent
    /**
     * v18.0.0 · EL RITUAL DEL PASE (r85 1:1): la dosis elegida abre el
     * paso TRIGGER («¿QUÉ TE TRAJO AQUÍ?» + las 5 fichas + OMITIR) — la
     * concesión nace SOLO tras el aliento completo.
     */
    data class PassDoseChosen(val app: DrawerApp, val dosis: PassDosis) : HomeUiEvent
    /** La ficha del trigger (o OMITIR → null): nace el ALIENTO. */
    data class PassTriggerChosen(val trigger: String?) : HomeUiEvent
    /** El aliento respiró completo (15 s): nace el recibo de la entrega. */
    data object PassBreathDone : HomeUiEvent
    /**
     * v17.9.14 · LA ANIMACIÓN DEL RECIBO COMPLETÓ (el fuego real contó
     * 45 → 25 y la llama auténtica se encogió en GPU): la concesión
     * TRANQUILA nace y la app destino abre AL INSTANTE — sin esperas muertas.
     */
    data object PassEntregaDone : HomeUiEvent
    /** «PASE SIN GASTAR» — cancelar el ritual (el bolsillo jamás se toca). */
    data object PassRitualCancel : HomeUiEvent
    /** CANCELAR de la hoja de pases (o ATRÁS del sistema sobre ella). */
    data object ClosePassesSheet : HomeUiEvent
    /** Long-press: la hoja de acciones de la app (dr-sheet). */
    data class OpenDrawerSheet(val app: DrawerApp) : HomeUiEvent
    data object DismissDrawerSheet : HomeUiEvent
    /** FIJAR EN LA HOME (chip ámbar) — la ranura la elige la casa. */
    data class PinApp(val app: DrawerApp) : HomeUiEvent
    /** QUITAR DE LA HOME: la ranura que la vestía vuelve a su ghost. */
    data class UnpinApp(val app: DrawerApp) : HomeUiEvent
    /** INFO: la ficha de la app en el sistema. */
    data class DrawerAppInfo(val app: DrawerApp) : HomeUiEvent
    /** DESINSTALAR: Android pide la confirmación (ACTION_DELETE). */
    data class DrawerAppUninstall(val app: DrawerApp) : HomeUiEvent
    /** NOMBRE: el renombre de la casa (techo de 18, como el motor). */
    data class RenameApp(val app: DrawerApp, val label: String) : HomeUiEvent
    /** El ghost de la home pide elegir: el cajón nace en modo picker. */
    data class PickForSlot(val slot: Int) : HomeUiEvent
    /** Modo elegir: la app elegida viste la ranura que llamó. */
    data class AssignFavorite(val app: DrawerApp, val slot: Int) : HomeUiEvent
    /** Volver a la home desde el cajón (swipe / back / volver). */
    data object GoHome : HomeUiEvent
}
