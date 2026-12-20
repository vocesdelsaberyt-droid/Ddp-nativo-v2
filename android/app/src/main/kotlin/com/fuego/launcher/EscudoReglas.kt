package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.63 «LA AUTORIDAD» · EL ESCUDO DE RED — LAS REGLAS PURAS.
//
// La investigación del encargo (§4) concluyó: el mecanismo estándar
// en Android SIN root para bloquear DOMINIOS concretos en TODOS los
// navegadores (Chrome incluido, «Permitir seguir utilizando Chrome
// para el resto de páginas») es un VpnService LOCAL que filtra el
// DNS del sistema — como hacen Freedom y los bloqueadores de primera
// línea. Este objeto es la LEY del filtro: qué dominio cae, qué
// dominio respira y qué concesión (pase web:dominio) lo abre — puro,
// sin Android, para su banco JVM.
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Las reglas del Escudo de Red: dominios bloqueados + concesiones
 * vivas (los pases web:dominio del Navegante, honrados también aquí).
 */
object EscudoReglas {

    /// Normaliza un dominio escrito por el Director: minúsculas, sin
    /// puntos colgantes ni esquemas, sin puertos ni barras.
    fun normalizar(dominio: String): String {
        var d = dominio.trim().lowercase()
        d = d.removePrefix("https://").removePrefix("http://")
        d = d.substringBefore('/')
        d = d.substringBefore(':')
        while (d.endsWith(".")) d = d.dropLast(1)
        return d
    }

    /// ¿El host cae dentro de un dominio de la lista? (sufijo exacto —
    /// la misma ley de NaveganteCore.matchDominio: cubre subdominios).
    fun match(host: String, dominios: Set<String>): Boolean {
        if (host.isEmpty() || dominios.isEmpty()) return false
        val h = host.lowercase().trim { it == '.' }
        for (d in dominios) {
            if (h == d || h.endsWith(".$d")) return true
        }
        return false
    }

    /**
     * ¿Este host puede pasar AHORA?
     *   · No listado → LIBRE (Chrome entero sigue vivo).
     *   · Listado con concesión viva (un pase web:dominio) → LIBRE.
     *   · Listado sin concesión → BLOQUEADO (NXDOMAIN).
     *
     * @param host el nombre consultado (ya en minúsculas o no — se
     *        normaliza aquí)
     * @param dominios la lista bloqueada (ya normalizada)
     * @param concesiones dominio-concedido → expiryMs (epoch)
     * @param ahoraMs el reloj (inyectado: el banco lo simula)
     */
    fun autoriza(
        host: String,
        dominios: Set<String>,
        concesiones: Map<String, Long>,
        ahoraMs: Long
    ): Boolean {
        val h = normalizar(host)
        if (h.isEmpty()) return true
        if (!match(h, dominios)) return true
        // Busca la concesión VIVA más cercana (la del propio dominio o
        // la de un padre que lo cubra: un pase de youtube.com abre
        // m.youtube.com).
        for ((concedido, hasta) in concesiones) {
            if (hasta > ahoraMs && (h == concedido || h.endsWith(".$concedido"))) {
                return true
            }
        }
        return false
    }

    /// Depura las concesiones muertas (higiene del mapa).
    fun depurarConcesiones(
        concesiones: Map<String, Long>,
        ahoraMs: Long
    ): Map<String, Long> = concesiones.filterValues { it > ahoraMs }
}
