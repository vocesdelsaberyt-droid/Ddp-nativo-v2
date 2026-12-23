package com.fuego.launcher.ui.state

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ApplicationInfo
import android.net.Uri
import android.provider.MediaStore
import android.provider.Settings
import android.util.Log
import com.fuego.launcher.DistractorDetector
import com.fuego.launcher.FireState
import com.fuego.launcher.PaseLaw
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import java.util.Calendar
import java.util.Locale

/**
 * FUEGO · El puente entre el nucleo real y la UI de Compose (Tabla 12 #8,
 * §4.4 de la auditoría).
 *
 * Traduce los campos volatiles de FireState y la boveda Dart (SharedPreferences
 * de Flutter) a jerarquias inmutables. La UI solo LEE: la regla de la casa es
 * que el paquete ui jamas escribe en FireState.
 *
 * El numero de fuego vive en la economia Dart (FireService) persistido por
 * FireVault con claves exactas 'fuego_intensidad' / 'fuego_racha_dias' /
 * 'fuego_favoritas' en el fichero SharedPreferences que el plugin de Flutter
 * llama FlutterSharedPreferences (prefijo "flutter."). Se leen EN DIRECTO,
 * sin MethodChannel: es la misma verdad que el motor empuja a la casa web
 * con __FuegoEnginePush.
 *
 * TIPOS DE LA BOVEDA (leccion del primer arranque en dispositivo real):
 * el plugin shared_preferences de Flutter persiste los enteros de Dart
 * como Long de 64 bits (sus marcas de tiempo millisecondsSinceEpoch no
 * caben en un Int), de modo que las lecturas nativas getInt / getString /
 * getStringSet lanzan ClassCastException sobre claves escritas por la
 * casa. TODAS las lecturas de la boveda pasan por lectores tolerantes al
 * tipo real (intOr / stringOr / stringSetOr) y el piloto sigue siendo de
 * SOLO LECTURA: nunca se reescribe el valor coercionado (el motor Flutter
 * es el dueno de la verdad).
 */
object FireStateBridge {

    private const val TAG = "Fuego/Bridge"

    private const val TAG_FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val KEY_INTENSIDAD = "flutter.fuego_intensidad"
    private const val KEY_RACHA = "flutter.fuego_racha_dias"
    private const val KEY_FAVORITAS = "flutter.fuego_favoritas"
    private const val KEY_CUSTOM_LABELS = "flutter.fuego_nombres_personalizados"
    private const val KEY_PHRASE = "flutter.fuego_phrase"
    /** CI: la app PASE que el workflow siembra para la captura 06/07. */
    private const val KEY_CI_PASE = "flutter.fuego_ci_pase"

    /**
     * v17.9.6 · LA MARCA DE LA LISTA (el bug de las CUATRO invisibles,
     * cazado en el Redmi físico): el plugin shared_preferences de Flutter
     * (shared_preferences_android 2.4.23 · strings.dart jsonListPrefix)
     * persiste cada List<String> de Dart como UN STRING con este prefijo
     * base64 («This is the prefix for a list.») + JSON, no como StringSet
     * ni como JSON desnudo:
     *
     *   flutter.fuego_favoritas = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu![\"pkg\",…]"
     *
     * El lector anterior hacía JSONArray(String crudo) → excepción →
     * lista vacía → la home velaba SUS CUATRO para siempre. Y las
     * escrituras nativas en JSON desnudo eran INLEÍBLES para el motor
     * Dart (getStringList exige el prefijo): la sincronía ya es TOTAL en
     * ambas direcciones (ley bidireccional de la Fase 4).
     */
    const val JSON_LIST_PREFIX = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!"

    /** El texto del hueco sin favorita (verbatim de fire_service.dart). */
    const val GHOST_LABEL = "— elegir —"

    /** Las 4 ranuras de favoritas de la casa (fire_service.favoriteLabels). */
    const val FAVORITE_SLOTS = 4

    /**
     * v17.9.11 · LOS DEFAULTS DEL CANON (AppCatalog.defaultRestrictedApps de
     * lib/services/app_catalog.dart, verbatim): las apps que la casa sabe que
     * piden pase aunque el motor Dart aún no haya sincronizado su lista. La
     * unión con FireState.restrictedApps es la verdad del cajón: el sello
     * PASE nace en el primer día, no cuando el motor despierta.
     *
     * v17.9.12 · LA LISTA VIVE EN PaseLaw (el defecto ④ del Redmi: la
     * ley completa del sello — juegos/redes/tiendas/navegadores del nativo,
     * con los vetos de música, Telegram y Reddit — es UNA sola verdad,
     * pura y probada; el puente solo añade el Context).
     */
    private val DEFAULT_RESTRICTED_APPS: Set<String>
        get() = PaseLaw.DEFAULT_RESTRICTED_APPS

    /** Preferencias propias del piloto (orden de la lista): NUNCA fuego_fire_state. */
    private const val PILOT_PREFS = "fuego_home_pilot"
    private const val KEY_PILOT_ORDER = "order"

    /** Semilla de la llama de la home (la misma que la casa: 7). */
    const val FLAME_SEED = 7

    /** Intensidad inicial de la casa cuando la boveda aun no existe. */
    const val DEFAULT_INTENSITY = 45

    // ── La frase del anclaje: el campo REAL de FireState (Tabla 5) ─────────
    /** motivationalPhrase: String = FRASE_CASA, setMotivationalPhrase(phrase). */
    fun anchorPhrase(context: Context): String {
        val native = FireState.motivationalPhrase
        if (!native.isNullOrBlank() && native != FireState.FRASE_CASA) return native
        val dart = flutterPrefs(context)?.stringOr(KEY_PHRASE)
        return when {
            !dart.isNullOrBlank() -> dart
            !native.isNullOrBlank() -> native
            else -> FireState.FRASE_CASA
        }
    }

    /** El numero de fuego, en tiempo real: boveda Dart con espejo nativo. */
    fun fireCounter(context: Context): FireCounterState {
        val prefs = flutterPrefs(context)
        val value = (prefs?.intOr(KEY_INTENSIDAD, DEFAULT_INTENSITY) ?: DEFAULT_INTENSITY)
            .coerceIn(0, 100)
        val evolution = (value / 100f).coerceIn(0f, 1f)
        return FireCounterState(
            value = value,
            cap = 100,
            seed = FLAME_SEED,
            law = "zip",
            evolution = evolution,
            passesAvailable = FireState.getPassesAvailable(),
            passActive = FireState.passActive,
        )
    }

    /** La racha de consistencia: 'fuego_racha_dias' de la boveda Dart. */
    fun anchor(context: Context): AnchorState {
        val streak = (flutterPrefs(context)?.intOr(KEY_RACHA, 0) ?: 0).coerceAtLeast(0)
        return AnchorState(
            phrase = anchorPhrase(context),
            streakDays = streak,
            // Ley v14.38 de __telar.js: la racha nace APAGADA; solo se enciende
            // en AJUSTES - FUNCIONES. En el piloto se muestra cuando hay dias
            // reales registrados (con 0 dias no hay nada que enseñar).
            showStreak = streak > 0,
            hasPhoto = false,
        )
    }

    /** Reloj del sistema con la ley del telar: HH:mm 24h + fecha de la casa. */
    fun clockSnapshot(context: Context): ClockState {
        val cal = Calendar.getInstance()
        val hh = two(cal.get(Calendar.HOUR_OF_DAY)) // v17.9.3 · errata del doble OF curada
        val mm = two(cal.get(Calendar.MINUTE))
        // La fecha VERBATIM del telar (__telar.js v14.56) y del bundle
        // (formatDateES): «Lunes, 15 de diciembre» — solo la PRIMERA letra
        // en mayúscula, el mes en minúscula. La casa real jamás la pinta
        // en mayúsculas (verdad medida sobre el original renderizado).
        val dia = DIAS[cal.get(Calendar.DAY_OF_WEEK) - Calendar.SUNDAY]
        val date = buildString {
            append(dia.replaceFirstChar { it.uppercase(Locale.ROOT) })
            append(", ")
            append(cal.get(Calendar.DAY_OF_MONTH))
            append(" de ")
            append(MESES[cal.get(Calendar.MONTH)])
        }
        return ClockState(
            hourMinute = "$hh:$mm",
            date = date,
            is24h = android.text.format.DateFormat.is24HourFormat(context),
        )
    }

    // ── Catalogo de apps: PackageManager + queryIntentActivities ───────────
    /**
     * Consulta las apps instaladas (la MISMA consulta nativa que usa
     * device_apps en Flutter, sin pasar por el MethodChannel). Corre en
     * Dispatchers.IO y devuelve la lista con etiquetas resueltas y su mundo
     * de icono (ley de iconos v2 de r80.js).
     */
    // La sobrecarga con ResolveInfoFlags exige API 33 y el piloto mantiene
    // minSdk 24: se usa la binaria clasica (vigente en 36) con supresion
    // explicita para compilar sin warnings bajo compileSdk 36.
    @Suppress("DEPRECATION")
    suspend fun queryLaunchableApps(context: Context): List<AppRowState> =
        withContext(Dispatchers.IO) {
            val pm = context.packageManager
            val launcherIntent = Intent(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_LAUNCHER)
            val resolved = pm.queryIntentActivities(launcherIntent, 0)
            val own = context.packageName
            resolved.asSequence()
                .map { it to (it.loadLabel(pm)?.toString().orEmpty().trim()) }
                .filter { it.second.isNotEmpty() }
                .filter { it.first.activityInfo?.applicationInfo?.packageName != own }
                .map { (info, label) ->
                    val pkg = info.activityInfo?.applicationInfo?.packageName.orEmpty()
                    AppRowState(
                        packageName = pkg,
                        label = label,
                        category = categoryFor(label, pkg),
                    )
                }
                .filter { it.packageName.isNotEmpty() }
                .sortedBy { it.label.lowercase(Locale.ROOT) }
                .toList()
        }

    /** Las 4 favoritas de la boveda Dart (fire_favoritas: lista de paquetes). */
    fun favoritePackages(context: Context): List<String> {
        val prefs = flutterPrefs(context) ?: return emptyList()
        // v17.9.6: lector tolerante a los tres vestidos de la lista (ver
        // stringListOr): el prefijo del plugin + JSON, JSON desnudo o
        // StringSet legado. El orden viaja intacto dentro del JSON.
        return prefs.stringListOr(KEY_FAVORITAS).orEmpty()
    }

    /**
     * Los nombres personalizados de la casa (fuego_nombres_personalizados,
     * la TEXTURA TACTIL v5.6.0): ['pkg|label', ...] en la boveda Dart.
     * La ranura sin nombre o con app desinstalada no entra (fire_service
     * devuelve el nombre real: su home, sus nombres).
     */
    fun customLabels(context: Context): Map<String, String> {
        val prefs = flutterPrefs(context) ?: return emptyMap()
        val entries = prefs.stringListOr(KEY_CUSTOM_LABELS).orEmpty()
        val map = HashMap<String, String>(entries.size)
        for (entry in entries) {
            val sep = entry.indexOf('|')
            if (sep > 0) {
                val pkg = entry.substring(0, sep).trim()
                val label = entry.substring(sep + 1).trim()
                if (pkg.isNotEmpty() && label.isNotEmpty()) map[pkg] = label
            }
        }
        return map
    }

    /** Orden persistido por el piloto (arrastre de filas): fichero propio. */
    fun pilotOrder(context: Context): List<String> {
        val prefs = context.getSharedPreferences(PILOT_PREFS, Context.MODE_PRIVATE)
        val json = prefs.getString(KEY_PILOT_ORDER, null) ?: return emptyList()
        return runCatching {
            val array = JSONArray(json)
            (0 until array.length()).mapNotNull { i -> array.optString(i).takeIf { it.isNotBlank() } }
        }.getOrDefault(emptyList())
    }

    /** Persiste el orden del piloto sin tocar ni FireState ni la boveda Dart. */
    fun savePilotOrder(context: Context, packages: List<String>) {
        val prefs = context.getSharedPreferences(PILOT_PREFS, Context.MODE_PRIVATE)
        val array = JSONArray()
        packages.forEach { array.put(it) }
        prefs.edit().putString(KEY_PILOT_ORDER, array.toString()).apply()
    }

    // ═══════════════════════════════════════════════════════════════════════
    // v17.9.14 · EL AJUSTE DEL RITUAL (ajuste ③ del Redmi): la ley del canon
    // `askTrigger:!1` (offset 32425 del bundle r85) — la selección de motivos
    // («¿QUÉ TE TRAJO AQUÍ?») vive DESACTIVADA por defecto. El flag respira
    // en SUS preferencias (fichero propio, nunca el de la casa) y queda
    // preparado para el selector de AJUSTES del futuro.
    // ═══════════════════════════════════════════════════════════════════════
    private const val RITUAL_PREFS = "fuego_ritual_pases"
    private const val KEY_PEDIR_MOTIVO = "pedir_motivo_en_pase"

    /** ¿El pase pregunta el motivo? El canon: NO (flujo directo al aliento). */
    fun pedirMotivoEnPase(context: Context): Boolean =
        context.getSharedPreferences(RITUAL_PREFS, Context.MODE_PRIVATE)
            .getBoolean(KEY_PEDIR_MOTIVO, false)

    /** Activa/desactiva la pregunta de motivos (ajuste del futuro). */
    fun guardarPedirMotivoEnPase(context: Context, pedir: Boolean) {
        context.getSharedPreferences(RITUAL_PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_PEDIR_MOTIVO, pedir).apply()
    }

    // ═══════════════════════════════════════════════════════════════════════
    // EL CAJÓN Y LAS CUATRO (FASE 3 · C) — escrituras a la bóveda Dart con
    // el MISMO formato del motor (setStringList de Flutter = JSON String),
    // lecturas del muro y del peaje, y el catálogo con Collator es-ES.
    // ═══════════════════════════════════════════════════════════════════════

    /** 'fuego_lista_negra': las apps en el MURO (fire_vault.kBlacklistKey). */
    private const val KEY_WALL = "flutter.fuego_lista_negra"

    /** 'fuego_phrase_rest': velo | visible (el aire de la frase del ancla). */
    private const val KEY_PHRASE_REST = "flutter.fuego_phrase_rest"

    /** 'fuego_photo_path': la foto del ancla elegida de la galería. */
    private const val KEY_PHOTO_PATH = "flutter.fuego_photo_path"

    /** Las apps del MURO (la lista negra de la boveda Dart). */
    fun walledPackages(context: Context): Set<String> {
        val prefs = flutterPrefs(context) ?: return emptySet()
        return prefs.stringListOr(KEY_WALL).orEmpty().toSet()
    }

    /** ¿La frase del ancla respira (phrase_rest = "visible")? */
    fun phraseVisible(context: Context): Boolean =
        flutterPrefs(context)?.stringOr(KEY_PHRASE_REST)?.let { it == "visible" } ?: false

    /** La ruta de la foto del ancla (vacía = el marco a línea de la casa). */
    fun anchorPhotoPath(context: Context): String =
        flutterPrefs(context)?.stringOr(KEY_PHOTO_PATH)?.orEmpty() ?: ""

    /**
     * FIJA las CUATRO de la home en la bóveda Dart, con el formato EXACTO
     * del motor (setStringList → String JSON, orden preservado). El mundo
     * Flutter y la casa web leen esta MISMA llave: la sincronización es
     * total (orden del Director: FASE 3).
     */
    fun saveFavoritePackages(context: Context, packages: List<String>) {
        val prefs = flutterPrefs(context) ?: return
        val array = JSONArray()
        packages.take(FAVORITE_SLOTS).forEach { array.put(it) }
        // LA MARCA DE LA LISTA (v17.9.6): el MISMO formato del motor Dart
        // (setStringList → prefijo + JSON). El motor Flutter lee esta llave
        // con getStringList: sin el prefijo, su lectura moría en TypeError.
        prefs.edit().putString(KEY_FAVORITAS, JSON_LIST_PREFIX + array.toString()).apply()
    }

    /**
     * El renombre de la casa (fuego_nombres_personalizados): 'pkg|label'
     * en JSON, techo de 18 caracteres como el motor (setCustomLabel).
     * Label vacío = restaurar el nombre real.
     */
    fun saveCustomLabel(context: Context, pkg: String, label: String) {
        val prefs = flutterPrefs(context) ?: return
        val current = customLabels(context).toMutableMap()
        val clean = label.trim()
        if (clean.isEmpty()) current.remove(pkg) else current[pkg] = clean.take(18)
        val array = JSONArray()
        for ((k, v) in current) array.put("$k|$v")
        // La marca de la lista (v17.9.6): el mismo vestido del motor Dart.
        prefs.edit().putString(KEY_CUSTOM_LABELS, JSON_LIST_PREFIX + array.toString()).apply()
    }

    /**
     * v17.9.8 · LA FRASE ANCLA SE EDITA EN LA HOME (mandato FASE 1.4):
     * la casa escribe la MISMA llave 'fuego_phrase' que lee el motor
     * Flutter (SharedPreferences plain string — sin prefijo de lista).
     * Vacía = la casa vuelve a su frase canon ("NO APAGARÉ…").
     */
    fun savePhrase(context: Context, phrase: String) {
        val prefs = flutterPrefs(context) ?: return
        prefs.edit().putString(KEY_PHRASE, phrase.trim()).apply()
    }

    /**
     * v17.9.8 · BLOQUEAR desde la home: el paquete entra a la lista
     * negra de la bóveda Dart (fuego_lista_negra) con el MISMO formato
     * del motor (setStringList → prefijo + JSON). Idempotente.
     */
    fun addPackageToWall(context: Context, pkg: String) {
        val prefs = flutterPrefs(context) ?: return
        val current = walledPackages(context).toMutableSet()
        if (!current.add(pkg)) return
        val array = JSONArray()
        current.forEach { array.put(it) }
        prefs.edit().putString(KEY_WALL, JSON_LIST_PREFIX + array.toString()).apply()
    }

    /** La puerta de la desinstalación (ACTION_DELETE: Android confirma). */
    fun uninstallIntent(pkg: String): Intent =
        Intent(Intent.ACTION_DELETE, Uri.parse("package:$pkg"))

    /**
     * EL CATÁLOGO DEL CAJÓN: las apps lanzables (sin la casa), ordenadas
     * con la MISMA ley del bundle (label.localeCompare("es", base) —
     * Collator PRIMARIO de es-ES), con el nombre personalizado cuando la
     * casa lo guardó y el estado del muro/peaje del núcleo real.
     *
     * v17.9.12 · LA LEY DEL SELLO PASE (PaseLaw — el defecto ④ del Redmi):
     * el estado nace de UNA sola verdad, en este orden:
     *   1. MURO/BLOQUEO total (FireState + bóveda) → BLOQUEADA.
     *   2. MANUAL del usuario (FireState.restrictedApps + semilla CI)
     *      → PASE SIEMPRE (el usuario manda sobre los vetos).
     *   3. PROTEGIDAS (Gmail/Telegram, ley v15.9.1) → sin sello.
     *   4. AUTO (PaseLaw.requierePaseAuto): juegos, redes, tiendas,
     *      vídeo y navegadores — categorías oficiales + heurística r80
     *      + curadas del nativo — con los vetos de música/audio y Reddit.
     */
    @Suppress("DEPRECATION")
    suspend fun queryDrawerApps(context: Context): List<DrawerApp> =
        withContext(Dispatchers.IO) {
            val pm = context.packageManager
            val launcherIntent = Intent(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_LAUNCHER)
            val own = context.packageName
            val collator = java.text.Collator.getInstance(Locale("es"))
                .apply { strength = java.text.Collator.PRIMARY }
            val custom = customLabels(context)
            val walled = walledPackages(context)
            // v17.9.11 · EL SELLO PASE NACE DE LA VERDAD DEL MOTOR Y DE LA
            // LEY DEL CANON: las restringidas del núcleo + los defaults de
            // PaseLaw (la misma lista del Drawer del web85). Sin esto, una
            // instalación nueva (motor Dart aún no sincronizado) mostraba
            // un cajón sin PASE — el bug del Director.
            val ciPase = flutterPrefs(context)?.stringListOr(KEY_CI_PASE).orEmpty()
            val tollManual = (FireState.restrictedApps + ciPase).toSet()
            val blockedFull = runCatching { FireState.fullyBlockedApps }.getOrDefault(emptySet())
            // v17.9.12 · EL NAVEGADOR POR DEFECTO del usuario (la puerta
            // trasera universal) — el mismo cálculo de DistractorDetector
            // que el canal listDistractors le devuelve al motor Dart.
            val navegadorDefecto = DistractorDetector.defaultBrowser(context)
            pm.queryIntentActivities(launcherIntent, 0).asSequence()
                .map { it to (it.loadLabel(pm)?.toString().orEmpty().trim()) }
                .filter { it.second.isNotEmpty() }
                .filter { it.first.activityInfo?.applicationInfo?.packageName != own }
                .map { (info, label) ->
                    val pkg = info.activityInfo?.applicationInfo?.packageName.orEmpty()
                    val customName = custom[pkg]
                    val category = info.activityInfo?.applicationInfo?.category
                        ?: ApplicationInfo.CATEGORY_UNDEFINED
                    val state = when {
                        pkg in walled || pkg in blockedFull -> DrawerAppState.BLOCKED
                        pkg in tollManual -> DrawerAppState.TOLL
                        PaseLaw.esProtegida(pkg, label) -> DrawerAppState.NORMAL
                        PaseLaw.requierePaseAuto(
                            pkg,
                            customName ?: label,
                            category,
                            esNavegadorPorDefecto = pkg == navegadorDefecto,
                        ) -> DrawerAppState.TOLL
                        else -> DrawerAppState.NORMAL
                    }
                    DrawerApp(
                        packageName = pkg,
                        label = customName ?: label,
                        realLabel = label,
                        state = state,
                        category = categoryFor(customName ?: label, pkg),
                    )
                }
                .filter { it.packageName.isNotEmpty() }
                // v17.9.5 · CI-FIX · UNA APP, UN PAQUETE, UNA FILA (verdad
                // cazada por el monkey real del ciclo 14): un paquete puede
                // exponer VARIAS actividades launcher (el emulador API 34:
                // «com.google.android.googlequicksearchbox» respira dos veces)
                // y la identidad del cajón ES el paquete (pared, desinstalar
                // y renombrar viven por pkg, como el original): la fila
                // duplicada mataba el LazyColumn con «Key was already used»
                // → crash real en el evento 115. El primero manda (el que
                // el PackageManager resuelve como principal del paquete).
                .distinctBy { it.packageName }
                .sortedWith(compareBy(collator) { it.label })
                .toList()
        }

    // ── Las puertas del sistema (contrato FuegoNative de __telar.js) ───────
    /** launch: MAIN + LAUNCHER con componente resuelto. */
    fun launchIntent(context: Context, app: AppRowState): Intent? =
        context.packageManager.getLaunchIntentForPackage(app.packageName)

    /** dial: el marcador telefonico nativo. */
    fun dialIntent(): Intent = Intent(Intent.ACTION_DIAL)

    /**
     * FASE 4 · LA PUERTA A LAS PANTALLAS REALES: la casa nativa abre las
     * pantallas del motor Flutter (MainActivity) por SU RUTA — el extra
     * "fuego.ruta" viaja con el Intent y MainActivity lo reenvía por el
     * canal 'fuego/ruta' al Navigator de Dart. Cero maquetas: Ajustes,
     * Liga, Tribu, Ranking, Peaje, Monje, Forja, Rescate, Permisos y
     * Onboarding son LOS de verdad (settings_screen.dart, liga_screen…).
     *
     * El paquete es el MISMO proceso: la puerta usa el componente
     * explícito (renaming applicationId-friendly) y NEW_TASK para que
     * la pila de pantallas viva sobre la casa (BACK vuelve al launcher).
     */
    fun appRouteIntent(context: Context, route: String, params: Map<String, String> = emptyMap()): Intent =
        Intent().apply {
            component = android.content.ComponentName(
                context,
                "com.fuego.launcher.MainActivity",
            )
            putExtra(EXTRA_RUTA, route)
            params.forEach { (k, v) -> putExtra("fuego.$k", v) }
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

    /** La llave del extra que viaja de la casa nativa al motor Flutter. */
    const val EXTRA_RUTA = "fuego.ruta"

    /** settings: los ajustes del sistema. */
    fun settingsIntent(): Intent = Intent(Settings.ACTION_SETTINGS)

    /** camera: la camara nativa en modo foto (MediaStore still image). */
    fun cameraIntent(): Intent = Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA)

    /** appDetails: la ficha de la app (la puerta del cajon de la casa). */
    fun appDetailsIntent(pkg: String): Intent =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$pkg"))

    /** clock: la app de reloj de verdad (ley v13.8.0 del reloj de la home). */
    // Misma ley que queryLaunchableApps: resolveActivity(Intent, Int) vive
    // deprecado desde API 33 pero es la unica forma portable a minSdk 24.
    @Suppress("DEPRECATION")
    fun clockAppIntent(context: Context): Intent? {
        val pm = context.packageManager
        CLOCK_PACKAGES.forEach { pkg ->
            val intent = pm.getLaunchIntentForPackage(pkg)
            if (intent != null) return intent
        }
        val showAlarms = Intent("android.intent.action.SHOW_ALARMS")
        return pm.resolveActivity(showAlarms, 0)?.let {
            Intent(showAlarms).apply { component = ComponentName(it.activityInfo.packageName, it.activityInfo.name) }
        }
    }

    // ── Drenaje de las tres colas (§4.4): SEMBRADO para la Fase 3 ──────────
    /**
     * Las colas de contabilidad diferida del nucleo (drainVolverFuegos,
     * drainCardPassGrants, drainPeajeExits) pertenecen al HOST que las
     * procesa. El piloto es de SOLO LECTURA para garantizar la regresion
     * cero de la app Flutter (criterio de aceptacion §5.2): quien drena
     * primero se lleva los eventos, y el Flutter de la casa sigue vivo en
     * paralelo. Estas funciones se activan cuando Compose sea el host.
     */
    fun drainVolverFuegos(): List<String> = FireState.drainVolverFuegos()

    fun drainCardPassGrants(): List<String> = FireState.drainCardPassGrants()

    fun drainPeajeExits(): List<String> = FireState.drainPeajeExits()

    // ── Utilidades privadas ────────────────────────────────────────────────
    private fun flutterPrefs(context: Context): android.content.SharedPreferences? =
        runCatching {
            context.getSharedPreferences(TAG_FLUTTER_PREFS, Context.MODE_PRIVATE)
        }.getOrNull()

    // ── Lecturas a prueba de tipos de la boveda Dart ──────────────────────
    // SharedPreferencesImpl.getInt / getString / getStringSet lanzan
    // ClassCastException cuando el tipo guardado no coincide con el pedido:
    // el plugin de Flutter escribe los Int de Dart como Long, y un StringSet
    // legado hace explotar getString. Se lee por el mapa completo y se
    // coerciona el tipo REAL: cero excepciones en la via caliente (el mapa
    // de SharedPreferences ya vive en memoria tras la primera carga).

    /** Int tolerante: acepta Long (la ley del plugin de Flutter), Float,
     *  Double y String numerico; default si la clave no existe. */
    private fun SharedPreferences.intOr(key: String, def: Int): Int {
        val raw = runCatching { all?.get(key) }.getOrNull() ?: return def
        val value = when (raw) {
            is Int -> raw
            is Number -> raw.toInt()
            is String -> raw.toIntOrNull()
            else -> null
        } ?: return def
        if (raw !is Int) logForeignTypeOnce(key, raw.javaClass.simpleName)
        return value
    }

    /** String tolerante: null si la clave no existe o guarda otro tipo. */
    private fun SharedPreferences.stringOr(key: String): String? =
        runCatching { getString(key, null) }.getOrElse {
            logForeignTypeOnce(key, "no-String (${it.javaClass.simpleName})")
            null
        }

    /** StringSet tolerante: null si la clave no existe o guarda otro tipo. */
    private fun SharedPreferences.stringSetOr(key: String): Set<String>? =
        runCatching { getStringSet(key, null) }.getOrElse {
            logForeignTypeOnce(key, "no-StringSet (${it.javaClass.simpleName})")
            null
        }

    /**
     * Lector tolerante de List<String> de la bóveda Dart (v17.9.6):
     * acepta los TRES formatos que la casa ha vivido —
     *   1. "VGhpcy…!" + JSON (el plugin shared_preferences 2.x vivo),
     *   2. JSON desnudo      (escrituras nativas históricas),
     *   3. StringSet legado  (el plugin de la era 0.5).
     */
    private fun SharedPreferences.stringListOr(key: String): List<String>? {
        val raw = stringOr(key) ?: return stringSetOr(key)?.toList()
        val json = if (raw.startsWith(JSON_LIST_PREFIX)) {
            raw.substring(JSON_LIST_PREFIX.length)
        } else {
            raw
        }
        return runCatching {
            val array = JSONArray(json)
            (0 until array.length()).mapNotNull { i ->
                array.optString(i).takeIf { it.isNotBlank() }
            }
        }.getOrNull()
    }

    /** Un solo apunte por proceso: la anomalia queda visible para QA sin
     *  ensuciar el logcat en cada tick de un segundo. */
    @Volatile
    private var loggedForeignType = false

    private fun logForeignTypeOnce(key: String, detail: String) {
        if (loggedForeignType) return
        loggedForeignType = true
        Log.i(
            TAG,
            "boveda Dart: '$key' persistida como $detail; " +
                "lectura tolerante activa (el piloto solo lee)",
        )
    }

    private fun two(n: Int): String = if (n < 10) "0$n" else n.toString()

    /** DIAS/MESES verbatim de __telar.js (v14.56: la fecha de verdad). */
    private val DIAS = arrayOf(
        "domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado",
    )
    private val MESES = arrayOf(
        "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
        "agosto", "septiembre", "octubre", "noviembre", "diciembre",
    )

    /** Paquetes de reloj del <queries> del manifest (el tap del reloj). */
    private val CLOCK_PACKAGES = listOf(
        "com.android.deskclock",
        "com.android.deskclock.miui",
        "com.sec.android.app.clockpackage",
        "com.coloros.alarmclock",
        "com.oneplus.clock",
        "com.huawei.deskclock",
        "com.sonyericsson.organizer",
        "com.lge.clock",
        "com.asus.deskclock",
        "com.mediatek.alarmclock",
    )

    // ── LA LEY DE ICONOS (FASE 3): VERBATIM de r80.js ──────────────────────
    // La tabla exacta del original (49 mundos, 504 entradas: PKG_EXACT +
    // EXACT + BRANDS + FAMS) vive en FuegoGlyphLaw (ui/components),
    // generada byte a byte desde _r80/r80.js y validada contra el DOM
    // renderizado (54/54 filas). El puente SOLO delega: una sola verdad.
    fun categoryFor(label: String, pkg: String): String =
        com.fuego.launcher.ui.components.FuegoGlyphLaw.catFor(label, pkg)

}
