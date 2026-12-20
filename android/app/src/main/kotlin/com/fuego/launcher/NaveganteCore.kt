package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v11.0.0 «EL NAVEGANTE 3.0 · LA COPIA DE BRAVE» — EL NÚCLEO
// ─────────────────────────────────────────────────────────────────────────────
// AUDITORÍA DE LA v10 (lo que el Director denunció y la evidencia confirmó):
//   · UNA sola página sin pestañas — Brave vive de SUS pestañas.
//   · El escudo bloqueaba MUDO — sin panel, sin contadores (la firma de
//     Brave es EL NÚMERO: cuántos rastreadores cayeron hoy).
//   · Nada de bandeja, ni buscar en página, ni descargas, ni historial
//     de verdad, ni sugerencias al escribir, ni vídeo a pantalla
//     completa, ni menú contextual, ni modo escritorio, ni onboarding.
//   · Botones de TEXTO plano — no los botones del canon .85.
//
// ESTA v11 es LA COPIA DE BRAVE con el alma de la casa:
//   · PESTAÑAS múltiples + bandeja con tarjetas + PRIVADA de verdad.
//   · EL OMNIBOX abajo (como Brave Android), con swipe para cambiar
//     de pestaña y contador del escudo dentro.
//   · EL ESCUDO con estadísticas por sitio y globales (Brave Shields).
//   · LA PUERTA DE DOMINIOS intacta (la ley no se negocia).
//   · Todo vestido al canon .85: Bebas, Sora 300, JetBrains Mono,
//     el velo de brasas, LA ROSA, la llama insignia y LAS ANCLAS (las
//     fotos de la casa) en la página de nueva pestaña.
// ─────────────────────────────────────────────────────────────────────────────

import android.content.Context
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import android.webkit.WebView
import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

// ═════════════════════════════════════════════════════════════════════════════
// NAVEGANTE PREFS — las preferencias del navegador (fuego_navegante).
// Dart las escribe desde el canal «setPref»; LOS AIRES las escriben aquí;
// MainActivity lee «browser» para decidir quién abre la web.
// ═════════════════════════════════════════════════════════════════════════════
object NavegantePrefs {

    const val FILE = "fuego_navegante"

    /** Un motor de búsqueda de la casa — con SU surtidor de sugerencias. */
    data class Motor(
        val id: String, val nombre: String, val letra: String,
        val url: String, val sugiere: String
    )

    /** Los CINCO motores (ids y urls de la .23 EL RUMBO + sugerencias). */
    @JvmField
    val MOTORES = listOf(
        Motor(
            "brave", "Brave Search", "B",
            "https://search.brave.com/search?q=",
            "https://search.brave.com/api/suggest?v=1&q="
        ),
        Motor(
            "google", "Google", "G",
            "https://www.google.com/search?q=",
            "https://www.google.com/complete/search?client=firefox&q="
        ),
        Motor(
            "duckduckgo", "DuckDuckGo", "D",
            "https://duckduckgo.com/?q=",
            "https://duckduckgo.com/ac/?type=list&q="
        ),
        Motor(
            "bing", "Bing", "W",
            "https://www.bing.com/search?q=",
            "https://api.bing.com/osjson.aspx?query="
        ),
        Motor(
            "ecosia", "Ecosia", "E",
            "https://www.ecosia.org/search?q=",
            "https://ac.ecosia.org/autocomplete?type=list&q="
        )
    )

    @JvmStatic fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    @JvmStatic fun motor(prefs: SharedPreferences): Motor {
        val id = prefs.getString("engine", "brave") ?: "brave"
        return MOTORES.firstOrNull { it.id == id } ?: MOTORES[0]
    }

    /** La URL de búsqueda del motor elegido — firma EXACTA que MainActivity llama. */
    @JvmStatic fun urlBusqueda(prefs: SharedPreferences, query: String): String =
        motor(prefs).url + query.replace(" ", "+")

    /** ¿Quién abre la web? La casa (por defecto) o el navegador del sistema. */
    @JvmStatic fun laCasaAbre(prefs: SharedPreferences): Boolean =
        (prefs.getString("browser", "navegante") ?: "navegante") == "navegante"

    // ── LA PUERTA DE DOMINIOS (ley intacta de la v10) ───────────────

    /** v16.2.0 · §5: la web enemiga vive en DomainRules (centralizada,
     *  versionada, con categorías) — una sola fuente de verdad, sin
     *  copias divergentes. Cobertura: los 18 raíces + subdominios por
     *  sufijo. LIMITACIÓN documentada: NO cubre «todo Internet». */
    val WEB_ENEMIGA: Set<String> get() = DomainRules.TODOS

    @JvmStatic fun esWebEnemiga(host: String): Boolean = matchDominio(host, WEB_ENEMIGA)

    /** ¿El host cae dentro de un dominio de la lista? (sufijo exacto
     *  con canonización IDN/punycode — v16.2.0 §5: los homógrafos
     *  unicode y las variantes xn-- ya no esquivan la regla). */
    @JvmStatic fun matchDominio(host: String, lista: Set<String>): Boolean {
        val h0 = DomainRules.hostCanonico(host) ?: return false
        // v16.2.2 · F4.2 (P1-2): la dobla de homógrafos ESTÁ CABLEADA a la
        // puerta — en v16.2.1 vivía sólo en categoriaDe (código muerto) y
        // «уoutube.com» (punycode xn--) pasaba como NEUTRO. Un host con
        // xn-- o no-ASCII se des-pliega y se dobla ANTES de comparar.
        // Coherente para TODO matchDominio: puerta, concesión web y
        // bloqueadas (el pase de youtube.com y su homógrafo son el mismo
        // dominio a efectos de la ley).
        val h = if (h0.contains("xn--") || h0.any { it.code > 127 }) {
            try {
                DomainRules.doblarConfusables(java.net.IDN.toUnicode(h0))
            } catch (_: Exception) { h0 }
        } else h0
        for (d in lista) {
            val dc = DomainRules.hostCanonico(d) ?: continue
            if (h == dc || h.endsWith(".$dc")) return true
        }
        return false
    }

    /** La allowlist del Director («es mi trabajo» — paso directo, cero fricción). */
    @JvmStatic fun permitidos(prefs: SharedPreferences): Set<String> =
        (prefs.getString("allow", "") ?: "")
            .split(',')
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter { it.isNotEmpty() }
            .toSet()

    @JvmStatic fun esPermitido(prefs: SharedPreferences, host: String): Boolean =
        matchDominio(host, permitidos(prefs))

    /** La lista de webs BLOQUEADAS (la puerta sin puerta — vacía por defecto). */
    @JvmStatic fun bloqueadas(prefs: SharedPreferences): Set<String> =
        (prefs.getString("blocked", "") ?: "")
            .split(',')
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter { it.isNotEmpty() }
            .toSet()

    @JvmStatic fun permitirSiempre(prefs: SharedPreferences, host: String) {
        val h = host.lowercase(Locale.ROOT).trim()
        if (h.isEmpty() || matchDominio(h, permitidos(prefs))) return
        val actual = prefs.getString("allow", "") ?: ""
        val nueva = if (actual.isEmpty()) h else "$actual,$h"
        prefs.edit().putString("allow", nueva).apply()
    }

    // ── EL ESCUDO POR SITIO (Brave Shields: apagar el escudo en un sitio) ──

    @JvmStatic fun sitiosApagados(prefs: SharedPreferences): Set<String> =
        (prefs.getString("sitios_off", "") ?: "")
            .split(',')
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter { it.isNotEmpty() }
            .toSet()

    @JvmStatic fun escudoDelSitio(prefs: SharedPreferences, host: String): Boolean =
        !matchDominio(host.lowercase(Locale.ROOT), sitiosApagados(prefs))

    @JvmStatic fun apagarEscudoSitio(prefs: SharedPreferences, host: String) {
        val h = host.lowercase(Locale.ROOT).trim()
        val actuales = sitiosApagados(prefs).toMutableSet()
        if (actuales.add(h)) prefs.edit().putString("sitios_off", actuales.joinToString(",")).apply()
    }

    @JvmStatic fun encenderEscudoSitio(prefs: SharedPreferences, host: String) {
        val h = host.lowercase(Locale.ROOT).trim()
        val actuales = sitiosApagados(prefs).toMutableSet()
        // apaga el dominio Y sus padres guardados que lo cubran
        val quedan = actuales.filterNot { h == it || h.endsWith(".$it") || it.endsWith(".$h") }
        prefs.edit().putString("sitios_off", quedan.joinToString(",")).apply()
    }

    // ── EL JAVASCRIPT POR SITIO (escudo avanzado, como Brave) ───────

    @JvmStatic fun sitiosJsApagados(prefs: SharedPreferences): Set<String> =
        (prefs.getString("sitios_js", "") ?: "")
            .split(',')
            .map { it.trim().lowercase(Locale.ROOT) }
            .filter { it.isNotEmpty() }
            .toSet()

    @JvmStatic fun jsApagadoDelSitio(prefs: SharedPreferences, host: String): Boolean =
        matchDominio(host.lowercase(Locale.ROOT), sitiosJsApagados(prefs))

    @JvmStatic fun apagarJsSitio(prefs: SharedPreferences, host: String) {
        val h = host.lowercase(Locale.ROOT).trim()
        val actuales = sitiosJsApagados(prefs).toMutableSet()
        if (actuales.add(h)) prefs.edit().putString("sitios_js", actuales.joinToString(",")).apply()
    }

    @JvmStatic fun encenderJsSitio(prefs: SharedPreferences, host: String) {
        val h = host.lowercase(Locale.ROOT).trim()
        val actuales = sitiosJsApagados(prefs).toMutableSet()
        val quedan = actuales.filterNot { h == it || h.endsWith(".$it") || it.endsWith(".$h") }
        prefs.edit().putString("sitios_js", quedan.joinToString(",")).apply()
    }

    // ── LAS ESTADÍSTICAS DEL ESCUDO (la firma de Brave: EL NÚMERO) ──

    @JvmStatic fun escudoTotal(prefs: SharedPreferences): Long =
        prefs.getLong("escudo_total", 0L)

    @JvmStatic fun escudoHoy(prefs: SharedPreferences): Int {
        val hoy = hoyTxt()
        if (prefs.getString("escudo_fecha", "") != hoy) return 0
        return prefs.getInt("escudo_dia", 0)
    }

    /** Suma n bloqueos al total vitalicio y al contador del día. */
    @JvmStatic fun sumarEscudo(prefs: SharedPreferences, n: Int) {
        val hoy = hoyTxt()
        val e = prefs.edit()
        e.putLong("escudo_total", escudoTotal(prefs) + n)
        if (prefs.getString("escudo_fecha", "") == hoy) {
            e.putInt("escudo_dia", prefs.getInt("escudo_dia", 0) + n)
        } else {
            e.putString("escudo_fecha", hoy)
            e.putInt("escudo_dia", n)
        }
        e.apply()
    }

    @JvmStatic private fun hoyTxt(): String {
        val cal = java.util.Calendar.getInstance()
        return "%04d-%02d-%02d".format(
            cal.get(java.util.Calendar.YEAR),
            cal.get(java.util.Calendar.MONTH) + 1,
            cal.get(java.util.Calendar.DAY_OF_MONTH)
        )
    }

    // ── MARCADORES v2 (url + título) — migra los de la v10 ──────────

    data class Marca(val url: String, val titulo: String)

    @JvmStatic fun marcas(prefs: SharedPreferences): MutableList<Marca> {
        val v2 = prefs.getString("bookmarks_v2", null)
        if (v2 != null) {
            return v2.split('\n')
                .map { it.split('\u0001') }
                .filter { it.isNotEmpty() && it[0].startsWith("http") }
                .map { Marca(it[0], if (it.size > 1) it[1] else textoBreve(it[0])) }
                .toMutableList()
        }
        // migración: la v10 guardaba urls crudas separadas por saltos.
        val viejas = (prefs.getString("bookmarks", "") ?: "")
            .split('\n').map { it.trim() }.filter { it.startsWith("http") }
        return viejas.map { Marca(it, textoBreve(it)) }.toMutableList()
    }

    @JvmStatic fun guardarMarcas(prefs: SharedPreferences, lista: List<Marca>) {
        prefs.edit().putString(
            "bookmarks_v2",
            lista.joinToString("\n") { "${it.url}\u0001${it.titulo}" }
        ).apply()
    }

    @JvmStatic fun anyadirMarca(prefs: SharedPreferences, url: String, titulo: String): Boolean {
        val lista = marcas(prefs)
        if (lista.any { it.url == url }) return false
        lista.add(0, Marca(url, titulo))
        guardarMarcas(prefs, lista)
        return true
    }

    @JvmStatic fun quitarMarca(prefs: SharedPreferences, url: String) {
        guardarMarcas(prefs, marcas(prefs).filterNot { it.url == url })
    }

    @JvmStatic fun esMarca(prefs: SharedPreferences, url: String): Boolean =
        marcas(prefs).any { it.url == url }

    // ── HISTORIAL v3 (url + instante) — y el contrato v2 intacto ────
    // session_urls_v2 se sigue escribiendo como SIEMPRE (la .23 y su
    // puente lo leen); historial_v3 añade el instante para LA HOJA.

    data class Visita(val url: String, val t: Long)

    @JvmStatic fun visitas(prefs: SharedPreferences): MutableList<Visita> =
        (prefs.getString("historial_v3", "") ?: "")
            .split('\n')
            .filter { it.contains('\u0001') }
            .map { val p = it.split('\u0001'); Visita(p[0], p[1].toLongOrNull() ?: 0L) }
            .toMutableList()

    @JvmStatic fun apuntarVisita(prefs: SharedPreferences, url: String, titulo: String) {
        if (!url.startsWith("http")) return
        val ahora = System.currentTimeMillis()
        // v3 con instante
        val v3 = visitas(prefs).filterNot { it.url == url }.toMutableList()
        v3.add(0, Visita(url, ahora))
        val max = 200
        while (v3.size > max) v3.removeAt(v3.size - 1)
        prefs.edit().putString(
            "historial_v3",
            v3.joinToString("\n") { "${it.url}\u0001${it.t}" }
        ).apply()
        // el título vivo del sitio (para sugerencias y bandeja)
        val titulos = (prefs.getString("titulos_v1", "") ?: "")
            .split('\n')
            .filter { it.contains('\u0001') }
            .filterNot { it.startsWith(url + "\u0001") }
            .toMutableList()
        val t = if (titulo.isNotBlank()) titulo else textoBreve(url)
        titulos.add(0, "$url\u0001$t")
        while (titulos.size > max) titulos.removeAt(titulos.size - 1)
        prefs.edit().putString("titulos_v1", titulos.joinToString("\n")).apply()
        // EL CONTRATO (session_urls_v2, la llave EXACTA de la .23)
        val v2 = (prefs.getString("session_urls_v2", "") ?: "")
            .split('\n').map { it.trim() }.filter { it.isNotEmpty() }
            .toMutableList()
        v2.remove(url)
        v2.add(0, url)
        while (v2.size > 24) v2.removeAt(v2.size - 1)
        prefs.edit().putString("session_urls_v2", v2.joinToString("\n")).apply()
    }

    /** El título vivo guardado de una url (o su breve). */
    @JvmStatic fun tituloDe(prefs: SharedPreferences, url: String): String {
        val linea = (prefs.getString("titulos_v1", "") ?: "")
            .split('\n').firstOrNull { it.startsWith(url + "\u0001") } ?: return textoBreve(url)
        return linea.substringAfter('\u0001').ifBlank { textoBreve(url) }
    }

    @JvmStatic fun limpiarHistorial(prefs: SharedPreferences) {
        prefs.edit()
            .putString("historial_v3", "")
            .putString("session_urls_v2", "")
            .putString("titulos_v1", "")
            .apply()
    }

    // ── LA SESIÓN DE PESTAÑAS (restaurar al renacer) ────────────────
    // v12 · con SUS GRUPOS: "url§grupo" — las manadas renacen juntas.

    @JvmStatic fun guardarSesion(prefs: SharedPreferences, urls: List<String>) {
        prefs.edit().putString("sesion_v1", urls.joinToString("\n")).apply()
    }

    @JvmStatic fun leerSesion(prefs: SharedPreferences): List<String> =
        (prefs.getString("sesion_v1", "") ?: "")
            .split('\n').map { it.trim().substringBefore('§') }
            .filter { it.startsWith("http") }

    /** v12 · la sesión con SUS GRUPOS: (url, grupo). */
    @JvmStatic fun leerSesionConGrupos(prefs: SharedPreferences): List<Pair<String, String?>> =
        (prefs.getString("sesion_v1", "") ?: "")
            .split('\n').map { it.trim() }
            .filter { it.startsWith("http") }
            .map { l ->
                val i = l.indexOf('§')
                if (i > 0) l.substring(0, i) to l.substring(i + 1) else l to null
            }

    /** v12 · EL TEXTO: el tamaño de la letra de las páginas (70–160). */
    @JvmStatic fun zoom(prefs: SharedPreferences): Int {
        val crudo = (prefs.getString("zoom", "100") ?: "100").toIntOrNull() ?: 100
        val saneado = prefs.getBoolean("zoom_v16_saneado", false)
        if (!saneado && crudo != 100) {
            try {
                prefs.edit().putString("zoom", "100")
                    .putBoolean("zoom_v16_saneado", true).apply()
                return 100
            } catch (_: Exception) { }
        }
        return crudo.coerceIn(70, 160)
    }

    // ── EL REGISTRO DE DESCARGAS (nuestras, con estado vivo) ────────

    data class Descarga(val id: Long, val titulo: String, val url: String, val t: Long)

    @JvmStatic fun apuntarDescarga(prefs: SharedPreferences, id: Long, titulo: String, url: String) {
        val lista = descargas(prefs)
        // purga de las viejas (máximo 30)
        val nuevas = (lista + Descarga(id, titulo, url, System.currentTimeMillis()))
            .distinctBy { it.id }
            .take(30)
        prefs.edit().putString(
            "descargas_v1",
            nuevas.joinToString("\n") { "${it.id}\u0001${it.titulo}\u0001${it.url}\u0001${it.t}" }
        ).apply()
    }

    @JvmStatic fun descargas(prefs: SharedPreferences): MutableList<Descarga> =
        (prefs.getString("descargas_v1", "") ?: "")
            .split('\n')
            .filter { it.count { c -> c == '\u0001' } >= 3 }
            .map {
                val p = it.split('\u0001')
                Descarga(
                    p[0].toLongOrNull() ?: 0L,
                    p[1], p[2],
                    p.getOrNull(3)?.toLongOrNull() ?: 0L
                )
            }
            .toMutableList()

    // ── EL BREVE (la firma corta de una url) ────────────────────────

    @JvmStatic fun textoBreve(url: String): String {
        var t = url.removePrefix("https://").removePrefix("http://")
        if (t.startsWith("www.")) t = t.substring(4)
        return t.take(48)
    }
}

// ═════════════════════════════════════════════════════════════════════════════
// EL ESCUDO — los +80.000 dominios empaquetados + las decisiones.
// ═════════════════════════════════════════════════════════════════════════════
object Escudo {

    @Volatile
    private var hosts: HashSet<String>? = null

    /** ¿El escudo global está encendido? (preferencia de siempre) */
    fun activo(prefs: SharedPreferences): Boolean =
        prefs.getString("adblock", "1") == "1"

    /**
     * ¿ESTE host cae? Carga perezosa de la lista (una sola vez por
     * proceso, en su propio hilo — como la v10). Si el escudo del
     * SITIO está apagado, el host respira (Brave Shields por sitio).
     */
    fun bloquea(context: Context, prefs: SharedPreferences, host: String): Boolean {
        if (!activo(prefs)) return false
        if (!NavegantePrefs.escudoDelSitio(prefs, host)) return false
        val h = host.lowercase(Locale.ROOT)
        if (h.isEmpty()) return false
        val e = hosts
        if (e != null) return h in e
        cargar(context.applicationContext)
        return false
    }

    @Synchronized
    private fun cargar(context: Context) {
        if (hosts != null) return
        try {
            val set = HashSet<String>(90_000)
            context.assets.open("adblock_hosts.txt").use { ins ->
                BufferedReader(InputStreamReader(ins)).use { r ->
                    var linea = r.readLine()
                    while (linea != null) {
                        val l = linea.trim().lowercase(Locale.ROOT)
                        if (l.isNotEmpty()) set.add(l)
                        linea = r.readLine()
                    }
                }
            }
            hosts = set
        } catch (_: Exception) {
            hosts = HashSet()
        }
    }

    /**
     * v15.0.0 · EL PRECALENTADO DEL ESCUDO — la carga perezosa vivía
     * en el hilo de la PRIMERA petición web (shouldInterceptRequest):
     * 90.000 dominios parseándose mientras el usuario ya había
     * tocado un enlace (200-500 ms de parón). El Navegante la llama
     * en segundo plano al nacer: cuando el primer clic llegue, el
     * escudo YA está armado. Idempotente y jamás fatal.
     */
    fun precalentar(context: Context) {
        try {
            if (hosts != null) return
            Thread({
                try { cargar(context.applicationContext) } catch (_: Exception) {}
            }).start()
        } catch (_: Exception) {}
    }
}

// ═════════════════════════════════════════════════════════════════════════════
// LAS SUGERENCIAS — el surtidor del motor, en su hilo, con timeout corto.
// Best-effort: si la web calla, la casa sigue (historial + marcadores).
// ═════════════════════════════════════════════════════════════════════════════
object Sugerencias {

    private val main = Handler(Looper.getMainLooper())

    /** Pide sugerencias del motor para q; entrega en el hilo principal. */
    fun pedir(
        motor: NavegantePrefs.Motor,
        q: String,
        alLlegar: (List<String>) -> Unit
    ) {
        if (q.isBlank()) return
        Thread {
            val frases = try {
                val crudo = descargar(motor.sugiere + java.net.URLEncoder.encode(q, "UTF-8"))
                if (crudo != null) parsear(crudo) else emptyList()
            } catch (_: Exception) {
                emptyList()
            }
            main.post { alLlegar(frases.take(6)) }
        }.apply { isDaemon = true }.start()
    }

    private fun descargar(url: String): String? {
        var con: HttpURLConnection? = null
        return try {
            con = (URL(url).openConnection() as HttpURLConnection).apply {
                connectTimeout = 2500
                readTimeout = 2500
                requestMethod = "GET"
                setRequestProperty("User-Agent", "Mozilla/5.0 (Linux; Android 14) FuegoNavegante/11")
                setRequestProperty("Accept", "application/json,text/plain,*/*")
            }
            if (con.responseCode !in 200..299) return null
            con.inputStream.use { r ->
                BufferedReader(InputStreamReader(r)).use { br ->
                    val sb = StringBuilder()
                    var l = br.readLine()
                    while (l != null) {
                        sb.append(l)
                        if (sb.length > 200_000) break
                        l = br.readLine()
                    }
                    sb.toString()
                }
            }
        } catch (_: Exception) {
            null
        } finally {
            try { con?.disconnect() } catch (_: Exception) {}
        }
    }

    /** Tolerante con todos los dialectos: [q,[…]], {suggestions:[…]}, […]. */
    private fun parsear(crudo: String): List<String> {
        val s = crudo.trim()
        if (!s.startsWith("[") && !s.startsWith("{")) return emptyList()
        return try {
            val out = ArrayList<String>()
            if (s.startsWith("{")) {
                val o = JSONObject(s)
                val arr = o.optJSONArray("suggestions")
                    ?: o.optJSONArray("results")
                    ?: return emptyList()
                for (i in 0 until arr.length()) {
                    val it = arr.opt(i) ?: continue
                    when (it) {
                        is String -> if (it.isNotBlank()) out.add(it)
                        is JSONObject -> {
                            val t = it.optString("phrase").ifBlank { it.optString("s") }
                            if (t.isNotBlank()) out.add(t)
                        }
                    }
                }
            } else {
                val arr = org.json.JSONArray(s)
                when (arr.length()) {
                    0 -> return emptyList()
                    1 -> {
                        // lista plana de strings
                        val arr0 = arr.optJSONArray(0)
                        if (arr0 == null) {
                            val u = arr.opt(0)
                            if (u is String && u.isNotBlank()) out.add(u)
                        } else {
                            for (i in 0 until arr0.length()) {
                                val v = arr0.opt(i)
                                if (v is String && v.isNotBlank()) out.add(v)
                            }
                        }
                    }
                    else -> {
                        val uno = arr.opt(1)
                        if (uno is org.json.JSONArray) {
                            for (i in 0 until uno.length()) {
                                val v = uno.opt(i)
                                when (v) {
                                    is String -> if (v.isNotBlank()) out.add(v)
                                    is org.json.JSONObject -> {
                                        val t = v.optString("phrase").ifBlank { v.optString("s") }
                                        if (t.isNotBlank()) out.add(t)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            out
        } catch (_: Exception) {
            emptyList()
        }
    }
}

// ═════════════════════════════════════════════════════════════════════════════
// LA PESTAÑA — la unidad de la copia de Brave: su propia WebView, su
// título, su escudo, su modo escritorio. La casa (NTP) también es
// pestaña: respira mientras no navegue.
// ═════════════════════════════════════════════════════════════════════════════
class Pestaña(val id: Long, val privada: Boolean) {

    var url: String = ""
    var titulo: String = ""
    var esCasa: Boolean = true
    var escritorio: Boolean = false

    /** v12 · LA MANADA: el grupo de esta pestaña (null = suelta). */
    var grupo: String? = null

    /** La WebView de ESTA pestaña (la actividad la viste al abrir). */
    var web: WebView? = null

    // EL ESCUDO de esta pestaña (los contadores de Brave Shields)
    var bloqueos: Int = 0
    var https: Int = 0
    var huella: Int = 0

    fun breve(): String =
        if (esCasa) "LA CASA"
        else if (url.startsWith("http")) NavegantePrefs.textoBreve(url)
        else titulo.ifBlank { "LA CASA" }
}
