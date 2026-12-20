// android/app/src/main/kotlin/com/fuego/launcher/BootReceiver.kt
// ─────────────────────────────────────────────────────────────────
// FUEGO — Receiver que arranca el guardián tras reiniciar el dispositivo.
//
// v6.9.10 (EL FARO QUE HABLA · P0 CURADA — LA MUERTE TRAS ACTUALIZAR):
//   El Director instala cada build ENCIMA de la anterior (así se
//   entrega: misma firma, update in-place). Al reemplazar el paquete,
//   Android MATA el proceso y sus servicios — y aunque los sticky
//   suelen renacer, los OEM (HyperOS) lo saltan a menudo. Sin
//   MY_PACKAGE_REPLACED en este receiver, el Muro quedaba MUERTO
//   tras cada actualización hasta que el usuario abriera FUEGO a
//   mano: la última build instalada «no funcionaba» simplemente
//   porque el guardián nunca despertó. Ahora la instalación misma
//   lo despierta — misma liturgia que tras el reboot.
//
// v5.2.0 (LA DEMOLICIÓN): DopamineFadeService (el Escudo de la era
// accesibilidad) fue demolido — ya NO se arranca al boot. El único
// guardián es EL MURO (MuroService), que no necesita accesibilidad.
//
// v4.6.0: ELIMINADO el parche de «restaurar brillo si quedó bajo».
// Ese código existía porque DopamineFadeService escribía
// Settings.System.SCREEN_BRIGHTNESS durante el fade y, si el proceso
// moría a medias, el móvil quedaba oscurecido PARA SIEMPRE (bug del
// Director: «oscurecimiento ya fuera de la app»). La escritura se
// extirpó de raíz: ya no hay nada que reparar.

package com.fuego.launcher

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val esBoot = intent.action == Intent.ACTION_BOOT_COMPLETED ||
                intent.action == Intent.ACTION_LOCKED_BOOT_COMPLETED
        // v6.9.10: la APK se actualizó (instalación ENCIMA) — el
        // proceso y sus servicios murieron con la vieja. Revivir.
        val esReemplazo = intent.action == Intent.ACTION_MY_PACKAGE_REPLACED
        if (esBoot || esReemplazo) {
            Log.i(
                "Fuego/Boot",
                if (esReemplazo) "APK reemplazada — despertando guardianes"
                else "Boot completado — arrancando guardianes"
            )

            // v2.9.14 FIX: NO arrancar el servicio si el usuario no ha
            // completado onboarding. Antes, se arrancaba SIEMPRE, creando
            // una notificación fantasma "BÚNKER ESTOICO" que confundía a
            // usuarios nuevos y podía causar rechazo en Play Store.
            //
            // v4.7.0 BUG CAZADO: esta comprobación leía
            // «flutter.fuego_onboarding_completed», pero Dart escribe
            // «onboarding_completed» (ddp_pact_screen) → el chequeo daba
            // SIEMPRE false y TRAS CADA REINICIO los guardianes (Escudo +
            // EL MURO) NO arrancaban hasta que el usuario abriera FUEGO
            // a mano. Clave corregida (con fallback a la vieja por si
            // una instalación antigua la hubiera escrito).
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val onboardingCompleted =
                prefs.getBoolean("flutter.onboarding_completed", false) ||
                prefs.getBoolean("flutter.fuego_onboarding_completed", false)

            if (onboardingCompleted) {
                // v5.2.0: EL MURO es el único guardián — arranca al boot
                // sin excepciones ni copilotos fantasma.
                Log.i("Fuego/Boot", "Onboarding completado — arrancando EL MURO")
                MuroService.start(context)
                // v6.7.0 (EL AGUJERO DE RECIENTES · WATCHDOG): las alarmas
                // NO sobreviven al reboot — re-programar la que revive al
                // muro si el OEM lo mata (10 min, inexacta, sin despertar
                // al móvil). El guardián del guardián.
                MuroWatchdogReceiver.schedule(context)
                // v4.7.0 (R3): re-anclar LOS AVISOS DEL PACTO tras el
                // reinicio (las alarmas exactas NO sobreviven al boot).
                RitualReceiver.scheduleAll(context)
                // v14.63 · EL ESCUDO DE RED — retirado de la primera
                // versión publicable (v17.7 · mandato §9 · LA EXCLUSIÓN
                // REAL DE VPN): el servicio vive en backup_vpn/ para
                // una versión futura y NADA lo arranca aquí. Su código
                // de renacimiento viaja con él — ver README-RECUPERACION.
            } else {
                Log.i("Fuego/Boot", "Onboarding NO completado — no arrancando servicio")
            }
        }
    }
}
