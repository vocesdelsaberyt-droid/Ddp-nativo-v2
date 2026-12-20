package com.fuego.launcher

import android.content.Context

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v10.0.0 «EL NAVEGANTE» · LA CONCESIÓN TRANQUILA (compartida)
// ─────────────────────────────────────────────────────────────────────────────
// La MISMA ley que la carta flotante (v6.9.13), extraída para que
// LA CARTA .85 y EL GATE DEL NAVEGANTE la ejecuten byte a byte:
//
//   1) EL PASE VIVE YA — el Muro y el Vigía deponen las armas.
//   2) EL BOLSILLO HONESTO — la próxima puerta no ofrece lo gastado.
//   3) LAS ALARMAS — expulsión al vencer + atardecer T-30.
//   4) LA CONTABILIDAD DIFERIDA — la economía canónica (Dart) la
//      booka al despertar (enqueueCardPassGrant → drain → book).
//
// Nadie relanza nada: el usuario sigue EXACTAMENTE donde estaba.
// ─────────────────────────────────────────────────────────────────────────────
object ConcesionTranquila {

    const val TAG = "Fuego/Concesion"

    /**
     * Concede un pase de [minutes] minutos para [pkg] (app o dominio
     * del Navegante: "web:instagram.com"). Todo nativo, todo en
     * silencio. Devuelve el expiry (ms epoch) o 0 si falló.
     */
    fun conceder(context: Context, pkg: String, minutes: Int): Long {
        return try {
            val ctx = context.applicationContext
            // v17.7 · EL BOLSILLO EN EL GESTO (auditoría H2/TOCTOU): la
            // carta validó el bolsillo al NACER; entre ese instante y el
            // toque puede pasar de todo (otra concesión, el gasto del
            // último pase en la hoja Dart, un rollover). Sin pase vivo
            // que cubra y con bolsillo agotado, la concesión se RECHAZA
            // — jamás sobreventa (r22: sin lectura no se inventan pases).
            val paseVivoQueCubre = try {
                FireState.isPassValidAndAuthorizedFor(pkg)
            } catch (_: Exception) { false }
            if (!paseVivoQueCubre) {
                val bolsillo = try { FireState.getPassesAvailable() } catch (_: Exception) { 0 }
                if (bolsillo <= 0) {
                    android.util.Log.w(
                        TAG,
                        "concesión RECHAZADA: bolsillo vacío en el instante del " +
                                "toque ($pkg) — la carta nació con pases que ya se gastaron"
                    )
                    return 0L
                }
            }
            val expiry = System.currentTimeMillis() + minutes * 60_000L
            // v14.64 · EL PASE, UNIVERSAL OTRA VEZ (la orden del
            // Director: «si usas un pase, ese pase te vale para TODAS
            // las apps restringidas, independientemente de para cuál
            // nació»). Un pase de APP abre TODAS las restringidas;
            // un pase de DOMINIO web:... no abre ninguna app — su
            // dominio lo abre el Escudo de Red y la puerta del
            // Navegante.
            val alcance: Set<String> = when {
                pkg.startsWith("web:") -> emptySet() // dominio: 0 apps
                else -> emptySet()                   // app: UNIVERSAL
            }
            val alcanceUniversal = !pkg.startsWith("web:")
            // v14.63 · LA SINCRONÍA CON EL ESCUDO — un pase web:dominio
            // también abre SU dominio en el escudo de red (todos los
            // navegadores) mientras viva: la misma concesión, un solo
            // candado.
            if (pkg.startsWith("web:")) {
                try {
                    EscudoEstado.concederDominio(
                        ctx, pkg.removePrefix("web:"), expiry
                    )
                } catch (_: Exception) {}
            }
            // 1) EL PASE VIVE YA — con SU alcance. Un pase de APP nace
            //    UNIVERSAL sin herencias: si había un pase web:dominio
            //    vivo (alcance 0 apps), se despeja ANTES — la ley nueva
            //    no admite que un pase de app herede el alcance viejo.
            if (alcanceUniversal && FireState.peekPassActive()) {
                try { FireState.setPassActive(false) } catch (_: Exception) {}
            }
            FireState.setPassActive(
                true, expiry,
                if (alcanceUniversal) null else alcance,
                // v16.2.0 · §5(A) DEFINITIVA: el meta del pase — el gate
                // web concede «web:dominio» (alcance POR DOMINIO, nunca
                // universal); los pases de app siguen universales.
                if (alcanceUniversal) null else pkg
            )
            // 2) EL BOLSILLO HONESTO.
            FireState.setPassesAvailable(
                (FireState.getPassesAvailable() - 1).coerceAtLeast(0)
            )
            // 3) LAS ALARMAS NATIVAS: expulsión al vencer (7779) +
            //    atardecer T-30 con el modo FULL de los pases (8888).
            armarAlarmaPase(ctx, minutes * 60L, pkg)
            val fadeDelay = minutes * 60L - 30L
            if (fadeDelay > 5L) {
                armarAtardecer(ctx, fadeDelay, 0)
            }
            // 4) LA CONTABILIDAD DIFERIDA.
            FireState.enqueueCardPassGrant(pkg, minutes, expiry)
            android.util.Log.i(
                TAG,
                "CONCESIÓN TRANQUILA: pase de $minutes min para $pkg " +
                        "(expira ${minutes * 60L}s · contabilidad encolada)"
            )
            expiry
        } catch (e: Exception) {
            android.util.Log.w(TAG, "concesión tranquila falló: ${e.message}")
            0L
        }
    }


    // ── v11 (LA COPIA DE BRAVE): las alarmas de la concesión, inlinedas ──
    // R8 fundió PassAlarmReceiver.schedule y DopamineFadeReceiver.schedule
    // en sus callers; en la build quirúrgica replicamos SUS PendingIntents
    // EXACTOS (mismo requestCode + componente): el cancel del canal Dart
    // y estas alarmas tocan el MISMO slot del sistema. Idéntico canon.
    private fun armarAlarmaPase(context: Context, durationSeconds: Long, appPackage: String) {
        try {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? android.app.AlarmManager
                ?: return
            val alarmIntent = android.content.Intent(context, PassAlarmReceiver::class.java)
                .apply { putExtra("APP_PACKAGE", appPackage) }
            val pi = android.app.PendingIntent.getBroadcast(
                context, 7779, alarmIntent,
                android.app.PendingIntent.FLAG_IMMUTABLE or
                    android.app.PendingIntent.FLAG_UPDATE_CURRENT
            )
            val triggerAt = android.os.SystemClock.elapsedRealtime() + durationSeconds * 1000L
            try {
                am.setExactAndAllowWhileIdle(
                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            } catch (_: SecurityException) {
                am.set(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            }
        } catch (_: Exception) {}
    }

    private fun armarAtardecer(context: Context, delaySeconds: Long, mode: Int) {
        try {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? android.app.AlarmManager
                ?: return
            val fadeIntent = android.content.Intent(context, DopamineFadeReceiver::class.java)
                .putExtra("fade_mode", mode)
            val pi = android.app.PendingIntent.getBroadcast(
                context, 8888, fadeIntent,
                android.app.PendingIntent.FLAG_IMMUTABLE or
                    android.app.PendingIntent.FLAG_UPDATE_CURRENT
            )
            val triggerAt = android.os.SystemClock.elapsedRealtime() + delaySeconds * 1000L
            try {
                am.setExactAndAllowWhileIdle(
                    android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            } catch (_: SecurityException) {
                am.set(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
            }
        } catch (_: Exception) {}
    }

    /// ¿Hay un pase universal vivo ahora mismo?
    fun paseVivo(): Boolean = try {
        FireState.peekPassActive()
    } catch (_: Exception) {
        false
    }

    /// v15.18 · D2 · ¿El pase vivo es de APP (universal — cubre la web)?
    fun paseUniversal(): Boolean = try {
        FireState.peekPassActive() && FireState.passScopeUniversal
    } catch (_: Exception) { false }

    /// v16.2.0 · §5(A) DEFINITIVA — ¿El pase alcanza a ESTE host?
    /// Un pase de APP (universal) abre la web entera; un pase
    /// web:dominio SOLO su dominio (subdominios incluidos, vía
    /// matchDominio con canon IDN). Un pase de youtube.com NO abre
    /// tiktok.com ni ninguna app enemiga.
    fun alcanza(host: String): Boolean {
        return try {
            if (!FireState.peekPassActive()) false
            else if (FireState.passScopeUniversal) true
            else {
                val m = FireState.activePassMeta ?: return false
                m.startsWith("web:") && NavegantePrefs.matchDominio(
                    host, setOf(m.removePrefix("web:")))
            }
        } catch (_: Exception) { false }
    }

    /// v15.18 · D2 · dominio del último pase web concedido.
    @Volatile private var _ultimoDominioWeb: String? = null
    fun recordarDominioWeb(host: String?) { _ultimoDominioWeb = host }
}
