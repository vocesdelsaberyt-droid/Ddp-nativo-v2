package com.fuego.launcher

import java.util.Locale

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v16.2.1 · F4.1 §2 — LAS REGLAS DE DOMINIO (catálogo v3, CON DATOS)
// ─────────────────────────────────────────────────────────────────────────────
// UNA sola fuente de verdad para los dominios restringidos de la web.
//
// v16.2.0 declaraba PORN y JUEGOS «preparadas y vacías» — el informe de
// Fase 4 lo reconoció y el Director lo ordenó (F4.1 §2): las categorías
// NO pueden existir vacías y presentarse como implementadas. Este
// catálogo v3 las llena con un CURADO INICIAL de dominios raíz
// conocidos y estables (ver alcance y política en
// CATALOGO-DOMINIOS.md).
//
// HONESTIDAD DEL ALCANCE: la clasificación cubre EXACTAMENTE esta
// lista (raíces) + sus subdominios por sufijo con punto. NO es «todo
// Internet»: una página sin clasificar NO es «permitida» por ello —
// es NEUTRA, y la puerta del Navegante la juzga igual (el pase web
// por dominio manda); el sistema no convierte lo desconocido en
// permitido ni en restringido por regla ambigua.
//
// El espejo Dart vive en lib/services/domain_rules.dart y el test de
// contrato (test/fase4_1_test.dart) exige versión y contenido
// idénticos. La siembra del Escudo de Red es VERSIONADA: el bump a 3
// re-siembra (EscudoEstado.kt: sembrado_v < VERSION).
object DomainRules {

    const val VERSION = 3

    enum class Cat { SOCIAL, PORN, JUEGOS, OTROS }

    private val REGLAS: Map<String, Cat> = mapOf(
        // ── SOCIAL (15 del canon v16.2.0 + 4 altas v16.2.1) ──────────
        "youtube.com" to Cat.SOCIAL, "youtu.be" to Cat.SOCIAL,
        "tiktok.com" to Cat.SOCIAL, "instagram.com" to Cat.SOCIAL,
        "reddit.com" to Cat.SOCIAL, "redd.it" to Cat.SOCIAL,
        "x.com" to Cat.SOCIAL, "twitter.com" to Cat.SOCIAL,
        "facebook.com" to Cat.SOCIAL, "threads.net" to Cat.SOCIAL,
        "threads.com" to Cat.SOCIAL, "twitch.tv" to Cat.SOCIAL,
        "pinterest.com" to Cat.SOCIAL, "pinimg.com" to Cat.SOCIAL,
        "9gag.com" to Cat.SOCIAL,
        "whatsapp.com" to Cat.SOCIAL,   // v16.2.1: web.whatsapp.com y espejo
        "telegram.org" to Cat.SOCIAL,   // v16.2.1: web.telegram.org
        "snapchat.com" to Cat.SOCIAL,   // v16.2.1
        "linkedin.com" to Cat.SOCIAL,   // v16.2.1
        // ── PORN (contenido con restricción de edad; 10 raíces) ──────
        // v16.2.1 · F4.1 §2: categoría con datos REALES (antes vacía).
        // Curado inicial de las raíces más conocidas del segmento; el
        // informe público NO enumera estas direcciones (orden del
        // Director) — sólo cuenta entradas y pruebas.
        "pornhub.com" to Cat.PORN, "xvideos.com" to Cat.PORN,
        "xnxx.com" to Cat.PORN, "xhamster.com" to Cat.PORN,
        "redtube.com" to Cat.PORN, "youporn.com" to Cat.PORN,
        "tube8.com" to Cat.PORN, "onlyfans.com" to Cat.PORN,
        "eporner.com" to Cat.PORN, "spankbang.com" to Cat.PORN,
        // ── JUEGOS (plataformas y portales de videojuegos; 29 raíces) ─
        // v16.2.1 · F4.1 §2: categoría con datos REALES (antes vacía).
        "steamcommunity.com" to Cat.JUEGOS, "steampowered.com" to Cat.JUEGOS,
        "epicgames.com" to Cat.JUEGOS, "roblox.com" to Cat.JUEGOS,
        "minecraft.net" to Cat.JUEGOS, "battle.net" to Cat.JUEGOS,
        "blizzard.com" to Cat.JUEGOS, "riotgames.com" to Cat.JUEGOS,
        "leagueoflegends.com" to Cat.JUEGOS, "poki.com" to Cat.JUEGOS,
        "crazygames.com" to Cat.JUEGOS, "miniclip.com" to Cat.JUEGOS,
        "coolmathgames.com" to Cat.JUEGOS, "coolmath.com" to Cat.JUEGOS,
        "y8.com" to Cat.JUEGOS, "friv.com" to Cat.JUEGOS,
        "agame.com" to Cat.JUEGOS, "addictinggames.com" to Cat.JUEGOS,
        "kongregate.com" to Cat.JUEGOS, "armorgames.com" to Cat.JUEGOS,
        "nitrome.com" to Cat.JUEGOS, "silvergames.com" to Cat.JUEGOS,
        "minijuegos.com" to Cat.JUEGOS, "juegos.com" to Cat.JUEGOS,
        "1001juegos.com" to Cat.JUEGOS, "itch.io" to Cat.JUEGOS,
        "gamejolt.com" to Cat.JUEGOS, "speedrun.com" to Cat.JUEGOS,
        "gameforge.com" to Cat.JUEGOS,
        // ── OTROS (compras del canon .85) ────────────────────────────
        "aliexpress.com" to Cat.OTROS, "amazon.com" to Cat.OTROS,
        "amazon.es" to Cat.OTROS
    )

    /** Todos los dominios restringidos. Los subdominios explícitos del
     *  canon (m., music., old., mobile., web.) quedan cubiertos por el
     *  sufijo con punto de matchDominio. */
    val TODOS: Set<String> = REGLAS.keys

    /** ¿Cuántas raíces tiene cada categoría? (diagnóstico/QA + test). */
    fun conteoPorCategoria(): Map<Cat, Int> {
        val out = HashMap<Cat, Int>()
        for (c in Cat.values()) out[c] = 0
        for (v in REGLAS.values) out[v] = (out[v] ?: 0) + 1
        return out
    }

    /** Clasifica un host YA canonizado. Límites REALES: igualdad o
     *  sufijo con punto (youtube.com.evil.com y notyoutube.com NO
     *  matchean — jamás búsqueda de texto dentro de la URL).
     *  v16.2.1: si el host trae punycode (xn--) o no-ASCII, se
     *  des-pliega y se DOBLA contra homógrafos antes de rendirse. */
    fun categoriaDe(hostCanonico: String): Cat? {
        REGLAS.entries.firstOrNull {
            hostCanonico == it.key || hostCanonico.endsWith(".${it.key}")
        }?.let { return it.value }
        if (hostCanonico.contains("xn--") || hostCanonico.any { it.code > 127 }) {
            val doblado = try {
                doblarConfusables(java.net.IDN.toUnicode(hostCanonico))
            } catch (_: Exception) {
                doblarConfusables(hostCanonico)
            }
            return REGLAS.entries.firstOrNull {
                doblado == it.key || doblado.endsWith(".${it.key}")
            }?.value
        }
        return null
    }

    /** v16.2.0 §5 normalización: minúsculas, sin path/consulta/
     *  credenciales/puerto, sin punto final, IDN→punycode (xn--).
     *  Devuelve null si el host no sobrevive la higiene. La comparación
     *  de dominios usa LÍMITES REALES (igualdad o sufijo con punto),
     *  nunca búsquedas de texto dentro de la URL. */
    fun hostCanonico(h: String?): String? = try {
        var s = (h ?: return null).trim().lowercase(Locale.ROOT)
        // v17.0.0 · F5/P1: paridad con hostCanonicoDart — el esquema
        // '://' se elimina antes de la primera barra (los URL de
        // intent-data llegan enteros; antes devolvía 'https').
        val iScheme = s.indexOf("://")
        if (iScheme >= 0) s = s.substring(iScheme + 3)
        s = s.substringBefore('/').substringBefore('?').substringBefore('#')
        s = s.substringBefore('@').substringBefore(':')
        while (s.endsWith(".")) s = s.dropLast(1)
        if (s.isEmpty()) null else java.net.IDN.toASCII(s)
    } catch (_: IllegalArgumentException) {
        null
    } catch (_: Exception) {
        null
    }

    // ── v16.2.1 · F4.1 §2 — PROTECCIÓN CONTRA HOMÓGRAFOS ───────────
    // Un dominio restringido escrito con glifos cirílicos/griegos
    // «parecidos» (уoutube.com) o con caracteres de ancho completo
    // (ｙｏｕｔｕｂｅ.com) NO debe escapar de la clasificación. La dobla
    // mapea los homóglifos más usados y el bloque latino de ancho
    // completo (U+FF01–U+FF5E) a ASCII básico. LIMITACIÓN honesta: NO
    // es la tabla Unicode completa de confusables (documentada en
    // CATALOGO-DOMINIOS.md); el espejo Dart aplica la MISMA tabla para
    // que los tests compartan el contrato.
    private val CONFUSABLES: Map<Char, Char> = mapOf(
        // cirílico (los sustitutos clásicos del latino)
        'а' to 'a', 'е' to 'e', 'о' to 'o', 'р' to 'p', 'с' to 'c',
        'у' to 'y', 'х' to 'x', 'і' to 'i', 'ѕ' to 's', 'ԁ' to 'd',
        'һ' to 'h', 'ј' to 'j', 'қ' to 'k', 'ӏ' to 'l', 'м' to 'm',
        'т' to 't', 'в' to 'b', 'н' to 'h', 'к' to 'k',
        // griego
        'α' to 'a', 'ο' to 'o', 'ι' to 'i', 'κ' to 'k', 'ρ' to 'p',
        'τ' to 't', 'υ' to 'u', 'ν' to 'v', 'ω' to 'w'
    )

    /** Dobla un host (posiblemente Unicode) a su esqueleto ASCII. */
    fun doblarConfusables(host: String): String {
        val sb = StringBuilder(host.length)
        for (ch in host) {
            val c = when {
                ch.code in 0xFF01..0xFF5E -> (ch.code - 0xFEE0).toChar()
                else -> CONFUSABLES[ch] ?: ch
            }
            if (c.code < 128) sb.append(c)
        }
        return sb.toString().lowercase(Locale.ROOT)
    }
}
