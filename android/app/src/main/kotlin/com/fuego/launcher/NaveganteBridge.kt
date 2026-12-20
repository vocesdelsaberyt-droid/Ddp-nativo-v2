package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v6.9.25 «EL NAVEGANTE DE VERDAD» — EL PUENTE DEL TRASPLANTE
// ─────────────────────────────────────────────────────────────────────────────
// El NaveganteActivity de la v6.9.23 (EL RUMBO) ya no es una copia
// re-escrita: es SU CÓDIGO COMPILADO ORIGINAL, inyectado como
// classes2.dex dentro de esta misma APK (trasplante binario).
//
// Por qué este puente existe: el trasplante vive con SUS nombres
// internos de la .23 (R8 renombró sus clases: «e1.l» = el FireState
// de la .23, «e1.l.g» = pases disponibles hoy…). Nuestro Kotlin no
// puede referenciar esos símbolos en tiempo de compilación (no hay
// fuente), pero SÍ en tiempo de ejecución por reflexión. Este objeto
// es el único punto de contacto permitido.
//
// Contratos que cubre (verificados contra el dexdump de la .23):
//   · e1.l.a(Context)        → attach: restaura enemigas/pase del disco
//                              (fuego_fire_state — MISMO archivo y claves
//                              que nuestro FireState: el puente de datos
//                              es el propio disco).
//   · e1.l.g (int)           → pases disponibles hoy (lo alimenta el
//                              canal «setPassesAvailable» de Dart, igual
//                              que en la .23).
//   · e1.l.e(long, boolean)  → setPassActive del trasplante (para que el
//                              GATE vea los pases que concede Dart).
//   · NaveganteActivity.d0   → lista estática de minutos pagados en el
//                              gate (la economía canónica la consume vía
//                              «consumeNavegantePays»).
//   · NaveganteActivity.e0   → instancia viva (¿está el Navegante en
//                              pantalla? — se usa para diagnoóstico).
//
// LEY DEL PUENTE: toda llamada se traga sus errores. El Navegante
// trasplantado NUNCA puede tumbar al Muro ni a la app por un reflejo
// fallido — el espejismo inverso del v6.9.10: nada de fallos mudos,
// pero nada de fallos contagiosos. Cada llamada deja rastro en logcat
// bajo «Fuego/NaveganteBridge».
object NaveganteBridge {
    private const val TAG = "Fuego/NaveganteBridge"

    // Nombres REALES de smali dentro de classes2.dex (la .23).
    private const val FIRE_STATE_23 = "e1.l"          // C0358l/FireState de la .23
    private const val NAVEGANTE_23 = "com.fuego.launcher.NaveganteActivity"

    /** ¿Está el trasplante presente? (sanidad en boot / QA estático). */
    @JvmStatic
    val presente: Boolean
        get() = try {
            Class.forName(NAVEGANTE_23, false, javaClass.classLoader)
            true
        } catch (_: Throwable) {
            false
        }

    /**
     * attach() del FireState del trasplante — restaurar enemigas y pase
     * del disco a SUS estáticos. El gate («ESTO PIDE PASE») lee de ahí.
     * Se llama al abrir la app (MainActivity.onResume) y antes de abrir
     * el Navegante: barato e idempotente.
     */
    @JvmStatic
    fun attach(context: android.content.Context) {
        try {
            val cls = Class.forName(FIRE_STATE_23)
            val m = cls.getMethod("a", android.content.Context::class.java)
            m.invoke(null, context.applicationContext)
            android.util.Log.i(TAG, "attach del trasplante OK (e1.l.a)")
        } catch (t: Throwable) {
            android.util.Log.w(TAG, "attach del trasplante falló (no fatal): ${t.message}")
        }
    }

    /**
     * «Pases disponibles hoy» — el contador que decide si el gate
     * muestra los botones de pago o «SIN PASES HOY». En la .23 lo
     * alimentaba el canal setPassesAvailable de Dart; aquí lo espeja
     * nuestro manejador del mismo canal.
     */
    @JvmStatic
    fun setPassesAvailable(count: Int) {
        // v15.9 · UNA SOLA VERDAD — el trasplante .23 (e1.l) ya no
        // vive en esta fuente: su espejo por reflexión fallaba EN
        // SILENCIO en cada llamada (la causa raíz del contador
        // desincronizado del gate). La única verdad es FireState.
        try {
            FireState.setPassesAvailable(count)
            android.util.Log.i(TAG, "pases disponibles = $count (FireState, única verdad)")
        } catch (t: Throwable) {
            android.util.Log.w(TAG, "setPassesAvailable falló (no fatal): ${t.message}")
        }
    }

    /**
     * setPassActive del trasplante (e1.l.e) — para que el gate VEA los
     * pases que concede Dart (concesión tranquila, re-entrada…). El
     * puente de datos real es el disco (mismo prefs), pero sus ESTÁTICOS
     * solo se enteran por aquí.
     */
    @JvmStatic
    fun setPassActive(expiryMs: Long, active: Boolean) {
        // v15.9 · UNA SOLA VERDAD — ídem: sin trasplante que espejar,
        // el pase vive en FireState (y su persistNow ya guarda el
        // alcance universal de esta fuente).
        try {
            FireState.setPassActive(active, expiryMs)
            android.util.Log.i(TAG, "setPassActive (FireState, única verdad): active=$active expira=$expiryMs")
        } catch (t: Throwable) {
            android.util.Log.w(TAG, "setPassActive falló (no fatal): ${t.message}")
        }
    }

    /**
     * Los minutos pagados en el gate del Navegante que la economía
     * canónica TODAVÍA no ha cobrado. Lee la lista estática d0 del
     * trasplante y LA VACÍA atómicamente (consumo de una sola vez —
     * mismo patrón que consumeWallResisted).
     */
    @JvmStatic
    @Suppress("UNCHECKED_CAST")
    fun consumePaidMinutes(): List<Int> {
        return try {
            val cls = Class.forName(NAVEGANTE_23)
            val f = cls.getDeclaredField("d0")
            f.isAccessible = true
            val lista = f.get(null) as? ArrayList<Any?> ?: return emptyList()
            synchronized(lista) {
                if (lista.isEmpty()) return emptyList()
                val minutos = lista.mapNotNull { (it as? Number)?.toInt() }
                lista.clear()
                android.util.Log.i(TAG, "consumidos ${minutos.size} pagos del gate: $minutos")
                minutos
            }
        } catch (t: Throwable) {
            android.util.Log.w(TAG, "consumePaidMinutes falló (no fatal): ${t.message}")
            emptyList()
        }
    }
}
