// android/app/src/main/kotlin/com/fuego/launcher/PassAlarmReceiver.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.1.0 — Alarma nativa de expiración del PASE MINDFUL.
// v5.2.0 (LA DEMOLICIÓN) — reescrita sin AccessibilityService.
// v6.8.0 (EL INTERCEPTOR) — reescrita sobre FuegoPip: la expulsión
// ahora es PILOTO-PiP (el vídeo flotante de YouTube MUERE al vencer
// el pase — el bug de dos rondas del Director) y corre detrás del
// velo NEGRO del fundido (AtardecerOverlay.beginHold): el usuario ve
// la noche cerrarse y abrirse en la casa, jamás la maquinaria.
//
// Por qué existe (bug reportado por el Director: "al expirar el pase
// no me saca automáticamente"): la expulsión del pase la disparaba un
// Timer.periodic de DART, y Dart se congela cuando el launcher pasa a
// segundo plano. Esta alarma sobrevive a la congelación.
//
// CAMINO v6.8.0 (canónico, compartido con la purga del Muro, el timer
// de Dart y el camino de gracia):
//   • Candado atómico (FireState.consumePassExpiry = RECLAMACIÓN):
//     SOLO UNO de los cuatro caminos ejecuta la expulsión.
//   • FuegoPip.expelOnExpiry: velo negro + cubrir casa (sin
//     auto-PiP por NO_USER_ACTION) + expandir los PiP vivos + matar.
//   • El atardecer de los últimos 30 s ya corrió por su cuenta
//     (DopamineFadeReceiver): el final del pase se siente, no se
//     anuncia. Y su FUNDIDO de los últimos 5 s terminó en negro.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.util.Log

class PassAlarmReceiver : BroadcastReceiver() {

    companion object {
        private const val REQUEST_CODE = 7779 // distinto del peaje (7777) y del fade (8888)

        /**
         * v6.9.13 (LA CONCESIÓN TRANQUILA): la carta de pases también
         * arma SU expiración desde el nativo — mismo canon que el canal
         * schedulePassAlarm de MainActivity (misma llave, mismo reloj
         * ELAPSED_WAKEUP, mismo setExactAndAllowWhileIdle con fallback
         * set() si el OEM niega la exacta). Identidad compartida por
         * requestCode + componente: el cancel del canal y este schedule
         * tocan el MISMO PendingIntent del sistema (los extras no
         * cuentan en la identidad).
         */
        fun schedule(context: Context, durationSeconds: Long, appPackage: String) {
            try {
                val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                    ?: return
                val alarmIntent = Intent(context, PassAlarmReceiver::class.java).apply {
                    putExtra("APP_PACKAGE", appPackage)
                }
                val pi = PendingIntent.getBroadcast(
                    context, REQUEST_CODE, alarmIntent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                val triggerAt = SystemClock.elapsedRealtime() + durationSeconds * 1000L
                try {
                    am.setExactAndAllowWhileIdle(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
                } catch (e: SecurityException) {
                    am.set(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
                }
                Log.i("Fuego/PassAlarm", "Alarma de pase programada (carta): ${durationSeconds}s ($appPackage)")
            } catch (e: Exception) {
                Log.w("Fuego/PassAlarm", "schedule falló: ${e.message}")
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        val appPackage = intent.getStringExtra("APP_PACKAGE") ?: ""
        Log.i("Fuego/PassAlarm", "Alarma de pase DISPARADA (v6.8.0) pkg=$appPackage")

        // v6.9.4 (LA EXPULSIÓN BLINDADA — «comprueba si está bien echar
        // al usuario»): si el OEM mató el proceso y la ALARMA lo revivió
        // (las alarmas viven en el sistema y sobreviven a la muerte del
        // proceso — por eso existen), el proceso renace con FireState
        // VACÍO: sin attach(), snapshotEnemies() devolvía NADA y la
        // expulsión perdía a TODOS los candidatos extra (los PiP vivos
        // de otras enemigas). El estado se restaura del disco AQUÍ:
        // enemigas + pase (vencido — el attach no lo revive: v6.9.1).
        try { FireState.attach(context) } catch (_: Exception) {}

        // Para que EL MURO sepa a quién asediar si sobrevive en PiP.
        // v16.2.1 · F4.1 (defecto A-5): los pases WEB traen
        // «web:host» como objetivo — setPeajeTargetPackage("web:x")
        // PISABA el target de un peaje de host vivo (la puerta H-05
        // comparaba hostCanonico("web:x")=="web", que NUNCA matchea) y
        // contaminaba blockedPackages con seudopaquetes. Un pase web
        // no arma asedio de paquete: su capa la vela el VIGÍA DEL
        // PASE WEB de NaveganteActivity.
        if (appPackage.isNotEmpty() && !appPackage.startsWith("web:")) {
            FireState.setPeajeTargetPackage(appPackage)
        }

        // v6.8.0: candidatos = el objetivo explícito (si lo hay) MÁS
        // todas las enemigas — el pase es UNIVERSAL y cualquier PiP
        // enemigo vivo a la hora de la expulsión debe caer. FuegoPip
        // consulta la firma PiP por cada uno antes de tocarlos: los
        // muertos no se reviven, los de a pie solo se cubren.
        val candidates = mutableSetOf<String>()
        // v16.2.1 · F4.1: los objetivos web («web:host») no son
        // paquetes — no entran a la lista de expulsión.
        if (appPackage.isNotEmpty() && !appPackage.startsWith("web:")) {
            candidates.add(appPackage)
        }
        try {
            candidates.addAll(FireState.snapshotEnemies())
        } catch (_: Exception) {
        }

        // La expulsión completa — con candado: si el timer de Dart o la
        // purga del Muro llegaron primero, esta es un no-op limpio.
        if (FuegoPip.expelOnExpiry(context, candidates)) {
            Log.i("Fuego/PassAlarm", "Expulsión NATIVA PiP-aware ejecutada (detrás del velo negro)")
        } else {
            Log.i("Fuego/PassAlarm", "Expiración ya reclamada — no-op")
        }
    }
}
