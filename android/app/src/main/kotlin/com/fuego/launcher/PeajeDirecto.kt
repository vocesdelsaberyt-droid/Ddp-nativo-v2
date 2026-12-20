package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────
// FUEGO v15.9 · EL PEAJE DIRECTO DEL CUARTO INTENTO
// La carta-guía (o el Muro con el bolsillo vacío) trae el paquete
// enemigo hasta aquí: la casa debe abrir PeajeScreen con la app YA
// elegida (la MISMA respiración de 45 s del cajón — orden del
// Director: «llevarlo directamente a la pantalla de respiración del
// peaje de cuarto intento»). El Intent despierta MainActivity y su
// onResume dispara `abrir`; la app Flutter escucha el canal
// `com.fuego.launcher/peaje_directo` (registrado en
// casa_viva_screen junto al del cajón) y empuja PeajeScreen.
// ─────────────────────────────────────────────────────────────────────

import android.content.Context
import android.content.Intent

object PeajeDirecto {
    private const val CHANNEL = "com.fuego.launcher/peaje_directo"

    /** `true` si había un peaje directo pendiente (consumo atómico). */
    @Volatile private var pendientePkg: String = ""
    @Volatile private var pendienteLabel: String = ""

    fun abrir(context: Context, pkg: String, label: String) {
        if (pkg.isEmpty()) return
        pendientePkg = pkg
        pendienteLabel = label
        // El consumidor (casa_viva_screen) pregunta al respirar y al
        // recibir 'abrir' por el canal — ambas vías drenan lo mismo.
        // v15.9.1 · flutterEngine es protected en FlutterActivity: no se
        // toca desde fuera. Basta el PULL — la casa drena al respirar
        // (canal peaje_alarm 'consumirPeajeDirecto'); este push queda
        // como cortesía best-effort por el canal propio de MainActivity.
        try {
            (context as? MainActivity)?.notificarPeajeDirecto()
        } catch (_: Exception) {}
    }

    /** Lee y VACÍA el peaje pendiente (llamado desde Dart). */
    @JvmStatic
    fun consumir(): Array<String> {
        val r = arrayOf(pendientePkg, pendienteLabel)
        pendientePkg = ""
        pendienteLabel = ""
        return r
    }
}
