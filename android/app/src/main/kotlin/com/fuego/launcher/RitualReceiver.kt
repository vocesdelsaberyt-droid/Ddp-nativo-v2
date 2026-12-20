// android/app/src/main/kotlin/com/fuego/launcher/RitualReceiver.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.7.0 — LOS AVISOS DEL PACTO (R3): notificaciones reales.
//
// El Pacto promete 3 avisos. Hasta v4.6.0 eran PROMESA (la pantalla
// del pacto pedía el permiso y guardaba dos flags que nadie leía):
// cero notificaciones llegaban. Este motor las hace reales.
//
//   07:30 · EL ENCENDIDO  — «Día N. El fuego espera.» + la FRASE del
//                           bautismo (sus palabras, no las nuestras:
//                           auto-persuasión — la prueba máxima es la
//                           que uno se da a sí mismo).
//   22:00 · LA VIGILIA    — «El día se cierra en 60 minutos.» La
//                           ventana de protección del sueño (la
//                           literatura de sueño y pantallas es uná-
//                           nime: la hora previa a dormir es la de
//                           mayor coste cognitivo del scroll).
//   SOLO SI · LA TRIBU    — NO se programa: llega con el servidor de
//                           S4 cuando alguien del círculo echa leña.
//                           Programarla a diario sería presionar con
//                           una promesa que no se cumple (canon: «so-
//                           lamente si le necesitan»).
//
// POR QUÉ NATIVO (y no flutter_local_notifications):
//   · El patrón ya existe en la casa (PeajeAlarmReceiver,
//     PassAlarmReceiver): AlarmManager exacto + re-programación
//     diaria + supervivencia al boot. Probado en el HyperOS del
//     Director, donde el motor de Dart se congela.
//   · Cero dependencias nuevas (≈2 MB ahorrados para el Data Safety
//     y el tamaño de la APK).
//
// POR QUÉ SUAVE (la investigación del Director lo ordenó):
//   Canal IMPORTANCE_DEFAULT sin sonido: un ritual no es un ping.
//   Duolingo usa sonidos y rachas-amenaza; nosotros usamos identi-
//   dad («Día N») y la propia frase del usuario. La presión social
//   (ranking, comparación) NO aparece en ningún aviso: una app de
//   detox que presiona con dopamina notificacional traiciona su
//   promesa central y fabrica su propio churn.
//
// Auto-reprogramación: cada disparo programa el del día siguiente
// (setExactAndAllowWhileIdle con RTC_WAKEUP + fallback a setWindow
// sin SCHEDULE_EXACT_ALARM). BootReceiver re-ancla ambos tras reiniciar.

package com.fuego.launcher

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import java.util.Calendar

class RitualReceiver : BroadcastReceiver() {

    companion object {
        const val EXTRA_RITUAL = "RITUAL"
        const val RITUAL_MORNING = "morning" // EL ENCENDIDO 07:30
        const val RITUAL_NIGHT = "night"    // LA VIGILIA 22:00

        const val CHANNEL_ID = "fuego_rituales"
        private const val REQ_MORNING = 7301
        private const val REQ_NIGHT = 7302

        const val MORNING_HOUR = 7
        const val MORNING_MINUTE = 30
        const val NIGHT_HOUR = 22
        const val NIGHT_MINUTE = 0

        // ── Programación ─────────────────────────────────────────────

        /** Programa el aviso del ritual para HOY (si aún no pasó) o
         *  mañana. Idempotente: re-programar no duplica (mismo
         *  requestCode + FLAG_UPDATE_CURRENT). */
        fun schedule(context: Context, ritual: String) {
            val (hour, minute, reqCode) = when (ritual) {
                RITUAL_MORNING -> Triple(MORNING_HOUR, MORNING_MINUTE, REQ_MORNING)
                RITUAL_NIGHT -> Triple(NIGHT_HOUR, NIGHT_MINUTE, REQ_NIGHT)
                else -> return
            }

            val trigger = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }

            val intent = Intent(context, RitualReceiver::class.java).apply {
                putExtra(EXTRA_RITUAL, ritual)
            }
            val pending = PendingIntent.getBroadcast(
                context, reqCode, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )

            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            try {
                am.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, trigger.timeInMillis, pending
                )
            } catch (e: SecurityException) {
                // Android 12+ sin SCHEDULE_EXACT_ALARM concedido:
                // ventana de 15 min (suficiente para un ritual diario).
                am.setWindow(
                    AlarmManager.RTC_WAKEUP,
                    trigger.timeInMillis,
                    15 * 60 * 1000L,
                    pending
                )
            } catch (e: Exception) {
                Log.w("Fuego/Ritual", "No se pudo programar $ritual: ${e.message}")
                return
            }
            Log.i("Fuego/Ritual", "$ritual programado para ${trigger.time}")
        }

        /** Programa ambos rituales que el Pacto tenga activos.
         *  Se llama: al aceptar el pacto, en cada arranque de la app
         *  (corrección de deriva) y tras el boot. */
        fun scheduleAll(context: Context) {
            val prefs = context.getSharedPreferences(
                "FlutterSharedPreferences", Context.MODE_PRIVATE
            )
            val pactAccepted = prefs.getBoolean("flutter.ddp_pact_accepted", false)
            if (!pactAccepted) {
                // Sin pacto no hay avisos (el permiso sin promesa es spam).
                cancelAll(context)
                return
            }
            if (prefs.getBoolean("flutter.ddp_notify_morning", true)) {
                schedule(context, RITUAL_MORNING)
            }
            if (prefs.getBoolean("flutter.ddp_notify_night", true)) {
                schedule(context, RITUAL_NIGHT)
            }
        }

        /** Cancela los dos avisos (pacto rechazado / ajustes). */
        fun cancelAll(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (reqCode in intArrayOf(REQ_MORNING, REQ_NIGHT)) {
                val intent = Intent(context, RitualReceiver::class.java)
                val pending = PendingIntent.getBroadcast(
                    context, reqCode, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                am.cancel(pending)
            }
            Log.i("Fuego/Ritual", "Avisos del pacto cancelados")
        }
    }

    /// v14.54 · EL TALLER PUEDE VERLA — dispara EL ENCENDIDO tal
    /// cual llegaría a las 07:30, con los datos reales del disco
    /// (o un ejemplo honesto si aún no hay día cerrado). No
    /// programa nada, no toca la cadena: SÓLO la muestra.
    fun showSim(context: Context) {
        try { show(context, RITUAL_MORNING) } catch (e: Exception) {
            Log.e("Fuego/Ritual", "showSim: ${e.message}")
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val ritual = intent.getStringExtra(EXTRA_RITUAL) ?: return
        Log.i("Fuego/Ritual", "Aviso del pacto disparado: $ritual")

        // 1) La notificación de HOY.
        try {
            show(context, ritual)
        } catch (e: Exception) {
            Log.e("Fuego/Ritual", "Error mostrando $ritual: ${e.message}")
        }

        // 2) Re-programar para mañana (la cadena no se rompe nunca).
        schedule(context, ritual)
    }

    // ── La notificación ──────────────────────────────────────────────

    private fun show(context: Context, ritual: String) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE)
            as NotificationManager

        // Canal: DEFAULT sin sonido propio — un ritual, no un ping.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Los avisos del pacto",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "EL ENCENDIDO (07:30) y LA VIGILIA (22:00). " +
                    "Dos momentos al día, ni uno más."
                enableVibration(false)
                setSound(null, null)
            }
            nm.createNotificationChannel(channel)
        }

        val prefs = context.getSharedPreferences(
            "FlutterSharedPreferences", Context.MODE_PRIVATE
        )
        val streak = prefs.getInt("flutter.fuego_racha_dias", 0)
        val phrase = prefs.getString("flutter.fuego_phrase", null)
        // v14.54 · LA NOTIFICACIÓN QUE DICE LA VERDAD (orden del
        // Director): el fuego GANADO viaja en el aviso — el de ayer
        // congelado por el cierre del día (EL ENCENDIDO), el de hoy
        // vivo del disco (LA VIGILIA). Sin motor de Dart despierto.
        val fuegoAyer = prefs.getInt("flutter.fuego_ayer", -1)
        val fuegoHoy = prefs.getInt("flutter.fuego_hoy", -1)

        // El copy del Pacto, con la cosecha real.
        val (title, body) = when (ritual) {
            RITUAL_MORNING -> {
                val dayTitle = when {
                    streak > 0 && fuegoAyer > 0 ->
                        "Día $streak. Ayer ganaste $fuegoAyer fuego."
                    streak > 0 -> "Día $streak. El fuego espera."
                    fuegoAyer > 0 -> "Ayer ganaste $fuegoAyer fuego."
                    else -> "El fuego espera."
                }
                // v14.56 · sin personalización, la frase de la casa
                // (la misma de los pases — una sola verdad).
                Pair(
                    dayTitle,
                    if (!phrase.isNullOrBlank()) "\u201C$phrase\u201D" else
                        "\u201C${FireState.FRASE_CASA}\u201D"
                )
            }
            RITUAL_NIGHT -> {
                val cosecha = if (fuegoHoy > 0)
                    "El día se cierra en 60 minutos. Hoy: $fuegoHoy fuego."
                else
                    "El día se cierra en 60 minutos."
                Pair(
                    "LA VIGILIA",
                    if (!phrase.isNullOrBlank())
                        "$cosecha\n\u201C$phrase\u201D"
                    else
                        "$cosecha Protégete el sueño."
                )
            }
            else -> return
        }

        // Tocar la notificación → volver a casa (al fuego).
        val openIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
        }
        val contentPi = PendingIntent.getActivity(
            context, 7300, openIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            android.app.Notification.Builder(context, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(context)
        }.apply {
            setSmallIcon(android.R.drawable.ic_menu_today) // «Día N»: el ritual diario
            setContentTitle(title)
            setContentText(body)
            setStyle(android.app.Notification.BigTextStyle().bigText(body))
            setContentIntent(contentPi)
            setAutoCancel(true)
            setOnlyAlertOnce(true)
        }

        nm.notify(if (ritual == RITUAL_MORNING) REQ_MORNING else REQ_NIGHT, builder.build())
    }
}
