package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.63 · EL ESCUDO DE RED — EL ESTADO PERSISTIDO.
//
// Enabled · dominios bloqueados · concesiones vivas (los pases
// web:dominio). Todo en un SharedPreferences propio: el servicio lo
// lee EN VIVO (cada consulta), la UI lo escribe — sin bridges por
// en medio que puedan mentir.
// ─────────────────────────────────────────────────────────────────────────────

import android.content.Context
import android.content.SharedPreferences

object EscudoEstado {
    private const val PREFS = "fuego_escudo"
    private const val K_ENABLED = "escudo_enabled"
    private const val K_DOMINIOS = "escudo_dominios"
    private const val K_CONCESIONES = "escudo_concesiones"
    private const val K_SEMBRADO = "escudo_sembrado"
    private const val K_REVOCADO_EN = "escudo_revocado_en"

    fun prefs(ctx: Context): SharedPreferences =
        ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun habilitado(ctx: Context): Boolean = prefs(ctx).getBoolean(K_ENABLED, false)

    fun setHabilitado(ctx: Context, on: Boolean) {
        prefs(ctx).edit().putBoolean(K_ENABLED, on).apply()
    }

    /// La primera vez que se enciende: SIEMBRA la lista del canon (las
    /// webs enemigas de la puerta de dominios del Navegante) — el
    /// Director empieza con lo que yadeclaró enemigo, y edita a gusto.
    fun dominios(ctx: Context): Set<String> {
        val sp = prefs(ctx)
        // v16.2.0 · §5: siembra VERSIONADA — el canon puede crecer (o
        // ganar categorías) sin dejar semillas rancias en disco: cada
        // bump de DomainRules.VERSION re-siembra la lista del canon.
        if (sp.getInt("sembrado_v", 0) < DomainRules.VERSION) {
            val semilla = NavegantePrefs.WEB_ENEMIGA
                .map { EscudoReglas.normalizar(it) }
                .filter { it.isNotEmpty() }
                .toSortedSet()
            sp.edit()
                .putBoolean(K_SEMBRADO, true)
                .putInt("sembrado_v", DomainRules.VERSION)
                .putString(K_DOMINIOS, semilla.joinToString(","))
                .apply()
            return semilla
        }
        val raw = sp.getString(K_DOMINIOS, "") ?: ""
        return raw.split(',')
            .map { EscudoReglas.normalizar(it) }
            .filter { it.isNotEmpty() }
            .toSortedSet()
    }

    fun setDominios(ctx: Context, dominios: Collection<String>) {
        val limpio = dominios.map { EscudoReglas.normalizar(it) }
            .filter { it.isNotEmpty() }
            .toSortedSet()
        prefs(ctx).edit().putString(K_DOMINIOS, limpio.joinToString(",")).apply()
    }

    /// dominio → expiryMs (los pases web:dominio vivos).
    fun concesiones(ctx: Context): Map<String, Long> {
        val raw = prefs(ctx).getString(K_CONCESIONES, "") ?: ""
        if (raw.isEmpty()) return emptyMap()
        val out = HashMap<String, Long>()
        for (par in raw.split('|')) {
            val partes = par.split(';')
            if (partes.size == 2) {
                val hasta = partes[1].toLongOrNull() ?: continue
                if (hasta > System.currentTimeMillis()) {
                    out[EscudoReglas.normalizar(partes[0])] = hasta
                }
            }
        }
        return out
    }

    /// La concesión de un pase web:dominio (el Navegante y la carta
    /// web la llaman al pagar).
    fun concederDominio(ctx: Context, dominio: String, hastaMs: Long) {
        val d = EscudoReglas.normalizar(dominio)
        if (d.isEmpty()) return
        val sp = prefs(ctx)
        val vivas = concesiones(ctx).toMutableMap()
        vivas[d] = hastaMs
        escribirConcesiones(sp, vivas)
    }

    fun revocadoEn(ctx: Context): Long = prefs(ctx).getLong(K_REVOCADO_EN, 0L)

    fun anotarRevocacion(ctx: Context) {
        prefs(ctx).edit().putLong(K_REVOCADO_EN, System.currentTimeMillis()).apply()
    }

    private fun escribirConcesiones(sp: SharedPreferences, mapa: Map<String, Long>) {
        val ahora = System.currentTimeMillis()
        val vivos = mapa.filterValues { it > ahora }
        val raw = vivos.entries.joinToString("|") { "${it.key};${it.value}" }
        sp.edit().putString(K_CONCESIONES, raw).apply()
    }
}
