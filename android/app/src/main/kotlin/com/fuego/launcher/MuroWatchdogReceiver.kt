// android/app/src/main/kotlin/com/fuego/launcher/MuroWatchdogReceiver.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.4 «EL VIGILANTE AUTÓNOMO» — EL GUARDIÁN DEL GUARDIÁN.
//
// POR QUÉ EXISTE (v6.7.0, el agujero de RECIENTES, parte 3):
//   El Director: «la app no me saca de las apps restringidas cuando
//   accedo desde recientes sin pase, puedo estar ahí el tiempo que
//   quiera». Además de la detección y de la contención, faltaba la
//   boca más simple del agujero: ¿y si el OEM simplemente MATÓ al
//   muro? MIUI/HyperOS congelan o matan procesos de servicios en
//   primer plano (incluso con batería sin restricciones). Un muro
//   muerto no detecta nada — y el usuario solo lo nota cuando entra
//   por la puerta trasera (recientes).
//
// v6.9.4 (LA EXENCIÓN QUE EL INEXACTO NO TENÍA): el watchdog viejo
//   llamaba MuroService.start() directamente desde su alarma INEXACTA
//   — pero en Android 12+ arrancar un foreground service desde
//   background está PROHIBIDO salvo exención, y una alarma inexacta
//   NO concede ninguna (docs «Restrictions on starting a foreground
//   service from the background»). El start() fallaba en silencio y
//   el muro seguía muerto: el watchdog ladraba, pero no mordía.
//
//   La vía documentada (SO 71657416, docs FGS): una ALARMA EXACTA
//   (setExactAndAllowWhileIdle) pone a la app en la lista temporal
//   permitida y el arranque del FGS queda EXENTO. FUEGO ya declara
//   SCHEDULE_EXACT_ALARM y el Director concede «Alarmas y
//   recordatorios» (las alarmas del pase lo necesitan): la misma
//   llave abre esta puerta.
//
//   FLUJO NUEVO: cada 10 min (inexacta, sin despertar el móvil) el
//   watchdog PULSA. Si el muro vive → nada. Si está muerto → agenda
//   una alarma EXACTA a +2 s en modo REVIVE_DIRECTO: ese disparo
//   llega con la exención y el muro renace de verdad. Si la alarma
//   exacta no está permitida (SecurityException), caemos al arranque
//   directo de siempre — best effort, como antes, pero ya cubierto
//   por la GUARDIA AUTÓNOMA del Vigía (v6.9.4: ni un muro muerto
//   deja de levantar la carta).
//
//   Sin despertar el móvil (ELAPSED_REALTIME, no _WAKEUP): la alarma
//   se dispara cuando el sistema esté despierto — justo cuando el
//   usuario puede estar usando el móvil. Coste: ~0 en reposo.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.util.Log

class MuroWatchdogReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        // v17.8.0 · LA TERCERA RED DEL ANCLA (mandato §2 · auditoría
        // nativa R3): si un doble fallo de WindowManager dejó una
        // «ventana zombi» de la carta (updateViewLayout Y removeView
        // fallaron — p.ej. desde background en un OEM agresivo), esa
        // ventana interactiva con dim 0.45 quedaba sobre el launcher
        // hasta la muerte del proceso. Cada latido del watchdog pasa
        // LA ESCOBA: recogerZombi() sólo retira una carta que lleva
        // >25 s arriba (una legítima jamás pasa de ~20 s) — seguro
        // llamarlo SIEMPRE, sin importar quién esté en pantalla.
        try {
            PaseFlotante.recogerZombi()
        } catch (_: Exception) {}
        // v15.7: el modo EXACTO es de disparo único — al recibirlo
        // (venga del latido o del revive), re-armar el siguiente según
        // el estado del mundo (enemigas → exacto; paz → inexacto).
        try { schedule(context) } catch (_: Exception) {}
        val directo = intent?.getBooleanExtra(EXTRA_REVIVE, false) ?: false
        if (directo) {
            // EL DISPARO EXACTO: llega con la exención de la lista
            // temporal permitida — aquí el arranque del FGS está
            // PERMITIDO aunque la app esté en background.
            if (!MuroService.isRunning()) {
                Log.w("Fuego/Watchdog", "Revive directo (alarma exacta) — muro renaciendo")
                MuroService.start(context)
            }
            return
        }
        // v15.7 «LA CIUDADELA» · EL TESTIGO ANTI-ZOMBI: «el muro
        // vive» ya no basta. El bugreport enseña al proceso congelado
        // con el FGS vivo (isRunning=true) 18 pulsos seguidos «en
        // orden» mientras DuraSpeed lo hibernaba 7 minutos. Ahora el
        // pulso exige FIRMA FRESCA de tick: proceso vivo + firma
        // vieja = ZOMBIE (congelado: sin tick, sin carta, sin muro).
        if (MuroService.isAliveAndKicking()) {
            Log.i("Fuego/Watchdog", "El muro late — todo en orden")
            return
        }
        if (MuroService.isRunning()) {
            // ZOMBIE: el proceso existe pero el cajero está congelado.
            // (La firma de la muerte la hace el flujo común de abajo
            // — una sola entrada en el libro por evento.)
            Log.w("Fuego/Watchdog",
                "ZOMBIE detectado: proceso vivo pero SIN TICKS — congelado")
        }
        // v15.0.0 · LA EVIDENCIA SE FIRMA — el guardián murió: la
        // muerte queda anotada en el libro (anotarMuerteGuardian).
        // Es la prueba con la que la nueva ley de batería decide si
        // el usuario necesita oír del permiso (sólo con muertes
        // REALES, nunca por sospecha). Cero fricción sin evidencia.
        try { MuroService.anotarMuerteGuardian(context) } catch (_: Exception) {}
        // Muerto: agenda la revivificación EXACTA (la exención que el
        // inexacto no tiene). Sin permiso de alarma exacta → directo.
        Log.w("Fuego/Watchdog", "El muro murió — alarma EXACTA de revivificación (+2 s)")
        try {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = PendingIntent.getBroadcast(
                context,
                RC_REVIVE,
                Intent(context, MuroWatchdogReceiver::class.java)
                    .putExtra(EXTRA_REVIVE, true),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val en = SystemClock.elapsedRealtime() + REVIVE_DELAY_MS
            // No _WAKEUP: no despertamos el móvil (regla de la casa) —
            // la exactitud basta para la exención del FGS.
            am.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME, en, pi)
        } catch (e: Exception) {
            // SCHEDULE_EXACT_ALARM revocado o OEM raro: arranque directo
            // (best effort — la Guardia Autónoma del Vigía cubre el hueco).
            Log.w("Fuego/Watchdog", "Alarma exacta imposible (${e.message}) — arranque directo")
            MuroService.start(context)
        }
    }

    companion object {
        private const val INTERVAL_MS = 150_000L // v15.0.0 · 2,5 min — sin despertar el móvil (ELAPSED_REALTIME), sólo actúa con el dispositivo despierto: coste ~0 en reposo, vigilancia al doble cuando importa
        private const val EXTRA_REVIVE = "REVIVE_DIRECTO"
        private const val RC_REVIVE = 4213           // ≠ peaje 7777 / pase 7779 / fade 8888
        private const val REVIVE_DELAY_MS = 2_000L   // +2 s: el disparo exacto

        /// ¿Hay ameniga activa? (enemigas armadas) — lo consulta el
        /// schedule para elegir el modo del latido. Inline y barato.
        private fun amenazaActiva(context: Context): Boolean {
            return try {
                FireState.snapshotEnemies().isNotEmpty()
            } catch (_: Exception) {
                false
            }
        }

        /// Programa (o re-programa, idempotente) la alarma watchdog.
        /// Se llama desde MuroService.onCreate() y BootReceiver.
        /// v15.7: bajo amenaza (enemigas armadas) el latido es EXACTO
        /// (setExactAndAllowWhileIdle): el ahorro de batería demora
        /// las alarmas inexactas indefinidamente — la evidencia del
        /// bugreport son pulsos espaciados 7 min bajo Battery Saver.
        /// Sin amenaza: inexacta de siempre (cero coste en paz).
        fun schedule(context: Context) {
            try {
                val am = context.getSystemService(Context.ALARM_SERVICE)
                        as AlarmManager
                val pi = PendingIntent.getBroadcast(
                    context,
                    0,
                    Intent(context, MuroWatchdogReceiver::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT
                            or PendingIntent.FLAG_IMMUTABLE
                )
                val exacta = try { amenazaActiva(context) } catch (_: Exception) { false }
                if (exacta) {
                    // EXACTA auto-reprogramada: cada disparo agenda el
                    // siguiente (setExactAndAllowWhileIdle no tiene
                    // modo repeating). +INTERVAL_MS: cadencia normal.
                    am.setExactAndAllowWhileIdle(
                        AlarmManager.ELAPSED_REALTIME,
                        SystemClock.elapsedRealtime() + INTERVAL_MS,
                        pi
                    )
                    Log.i("Fuego/Watchdog",
                        "Latido EXACTO armado (+${INTERVAL_MS / 1000} s) — amenaza activa")
                } else {
                    am.setInexactRepeating(
                        AlarmManager.ELAPSED_REALTIME,
                        SystemClock.elapsedRealtime() + INTERVAL_MS,
                        INTERVAL_MS,
                        pi
                    )
                    Log.i("Fuego/Watchdog", "Alarma watchdog programada cada 10 min")
                }
            } catch (e: Exception) {
                Log.w("Fuego/Watchdog", "No se pudo programar: ${e.message}")
            }
        }
    }
}
