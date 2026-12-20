// android/app/src/main/kotlin/com/fuego/launcher/DopamineFadeReceiver.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v2.3.0 — Receiver que se dispara 30s antes de la expulsión.
// v5.1.0 (ATARDECER DIGITAL): ahora apunta al motor nuevo.
//
// v6.9.9 (EL PULSO RESTAURADO — LA HUÉRFANA CON MEMORIA): el guard
//   de v6.9.8 mataba el fade LEGÍTIMO — exactamente el reporte del
//   Director («no va el atardecer overlay o dopamine fade»). Causa:
//   HyperOS mata el proceso del launcher a mitad de pase (krackeddevs
//   8-2026: «HyperOS kills the entire app process in background»);
//   la ALARMA del fade lo REVIVE, pero el proceso renace con FireState
//   VACÍO (nadie llamó attach: ni Muro ni MainActivity corrieron) →
//   isPassStillValid() = false → el guard llamaba «huérfana» a la
//   alarma MÁS LEGÍTIMA de todas y el sol jamás caía. Cura: attach()
//   DEL DISCO ANTES del guard (mismo patrón blindado de
//   PassAlarmReceiver v6.9.4) — el pase vigente se restaura, el
//   vencido NO (isPassStillValid revive solo lo que sigue vivo) y el
//   peaje se restaura si es fresco. La huérfana REAL (pase ya muerto,
//   cancelación de Dart que nunca llegó) sigue en silencio — el
//   «Berkeley se reproduce solo» de 6.9.7 NO vuelve.
//
// v6.9.8 (EL REFLEJO ESTABLE): LA ALARMA HUÉRFANA no puede caer el
//   sol. El Director lo vivió: «luego se reproduce el aterrizaje
//   OTRA VEZ sin haber abierto una app con pase». Causa: el proceso
//   muere a mitad de pase (MIUI mata al launcher en background), la
//   cancelación de Dart nunca llega, y la alarma del fade queda viva
//   en el AlarmManager — cuando dispara, el cielo cae SOBRE NADA.
//   Cura: el sol SOLO cae dentro de un pase vigente (o un peaje
//   vivo). Huérfana = silencio: la expulsión ya corrió por otro
//   camino (alarma de pase / purga del Muro / timer de Dart).
//
// ANTES: arrancaba DopamineFadeService (FGS) para que el Accessibility
// pintara el velo → si el usuario no tenía accesibilidad (toda
// instalación nueva desde v5.0.0), el veil NUNCA aparecía.
//
// AHORA: llama a AtardecerOverlay directamente — el proceso ya vive
// (MuroService es foreground-service permanente), y la ventana del
// atardecer muere con él. Sin FGS extra, sin accesibilidad, sin
// restricciones de ForegroundServiceLaunchException (Android 12+).
//
// Modo HALF (50 % máx): el peaje necesita que el usuario VEA para
// emergencias — canon v4.3.0: nunca negro total en el peaje.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class DopamineFadeReceiver : BroadcastReceiver() {

    companion object {
        private const val REQUEST_CODE = 8888

        /**
         * v6.9.13 (LA CONCESIÓN TRANQUILA): la carta de pases arma su
         * atardecer T-30 desde el nativo — mismo canon que el canal
         * scheduleDopamineFade de MainActivity (llave 8888, reloj
         * ELAPSED_WAKEUP, exacta con fallback set()). Misma identidad
         * de PendingIntent: el cancel del canal y este schedule son el
         * MISMO gesto para el sistema.
         */
        fun schedule(context: Context, delaySeconds: Long, mode: Int) {
            try {
                val am = context.getSystemService(Context.ALARM_SERVICE)
                        as? android.app.AlarmManager ?: return
                val fadeIntent = Intent(context, DopamineFadeReceiver::class.java)
                    .putExtra("fade_mode", mode)
                val pi = android.app.PendingIntent.getBroadcast(
                    context, REQUEST_CODE, fadeIntent,
                    android.app.PendingIntent.FLAG_IMMUTABLE or
                        android.app.PendingIntent.FLAG_UPDATE_CURRENT
                )
                val triggerAt =
                    android.os.SystemClock.elapsedRealtime() + delaySeconds * 1000L
                try {
                    am.setExactAndAllowWhileIdle(
                        android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
                } catch (e: SecurityException) {
                    am.set(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
                }
                android.util.Log.i(
                    "Fuego/Atardecer",
                    "Atardecer de carta programado: T-${delaySeconds}s (modo $mode)")
            } catch (e: Exception) {
                android.util.Log.w("Fuego/Atardecer", "schedule falló: ${e.message}")
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        // v6.9.9 (LA HUÉRFANA CON MEMORIA): si la ALARMA revivió el
        // proceso (HyperOS lo mata a mitad de pase — el patrón
        // documentado), el FireState renace VACÍO. Restaurarlo del
        // disco ANTES del guard: el pase VIGENTE revive, el vencido
        // NO, el peaje fresco sí. Sin esto, el guard llamaba
        // «huérfana» a la alarma legítima y el sol NO caía jamás.
        try { FireState.attach(context) } catch (_: Exception) {}
        // v6.9.8 (LA ALARMA HUÉRFANA): sin pase vigente ni peaje vivo,
        // esta alarma es un cadáver del AlarmManager — el sol NO cae
        // sobre nada (ver cabecera). Es exactamente el bug del
        // «atardecer que se reproduce solo, sin pase».
        val paseVivo = try { FireState.isPassStillValid() } catch (_: Exception) { false }
        val peajeVivo = try { FireState.isPeajeMode() } catch (_: Exception) { false }
        if (!paseVivo && !peajeVivo) {
            Log.w(
                "Fuego/Atardecer",
                "Alarma del atardecer HUÉRFANA (sin pase ni peaje) — el sol NO cae (v6.9.8)"
            )
            return
        }
        // v6.3.0 (AUDITORÍA · MODO DEL ATARDECER): el modo llega con la
        // alarma (extra «fade_mode»). Pase mindful = MODE_FULL (92 % de
        // noche — el Peak-End diseñado); peaje/prórroga = MODE_HALF
        // (50 % máx: hay que VER para las emergencias). Default HALF
        // para alarmas viejas sin extra (compatibilidad).
        val mode = intent.getIntExtra(
            "fade_mode",
            AtardecerOverlay.MODE_HALF
        )
        val modeLabel = if (mode == AtardecerOverlay.MODE_FULL) "FULL 92%" else "HALF 50%"
        Log.i("Fuego/Atardecer", "Alarma del atardecer: comienza ($modeLabel)")
        // v5.1.0: motor nuevo — mismo umbral visual de la era v2.9.11,
        // pero accesible para el 100 % de los usuarios.
        AtardecerOverlay.begin(context, 30, mode)
    }
}
