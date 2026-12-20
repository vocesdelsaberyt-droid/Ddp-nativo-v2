// android/app/src/main/kotlin/com/fuego/launcher/VigilanteService.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v6.9.4 «EL VIGILANTE AUTÓNOMO» — EL OÍDO DEL SISTEMA.
//
// v6.9.12 (LA CARTA AL INSTANTE — la guardia autónoma recibe la misma
//   cirugía del Muro, pedido expreso del Director): el modo autónomo
//   ya NO pone el sol (beginReflejo) ni vibra fuerte (vibrarAviso
//   retirado) — la carta nace DIRECTA con su fade de 140 ms y SU
//   vibración sutil única, ambas en PaseFlotante.show. El resto de la
//   guardia: INTACTO (mismos candados del kernel, mismo sin-teatro).
//
// QUÉ ES: un AccessibilityService que escucha UNA sola cosa — qué
// paquete toma el foco de ventana (TYPE_WINDOW_STATE_CHANGED). Es el
// mecanismo que usan los blockers premium (AppBlock: «accessibility
// is required for advanced blocking», ver research_v693/) y la
// ÚNICA vía documentada con latencia de milisegundos que NO miente
// al entrar desde RECIENTES (issue Google 309104474: lastTimeUsed
// devuelve tiempos equivocados en esa navegación — el techo del Faro).
//
// QUÉ NO ES (higiene, y mejora sobre la era del viejo «Escudo»):
//   • NO lee contenido de pantalla (canRetrieveWindowContent=false).
//   • NO registra toques ni gestos (solo typeWindowStateChanged).
//   • NO ejecuta acciones (performGesture: jamás).
//   Solo ve NOMBRES de paquetes de ventanas, como el altavoz de una
//   estación de tren: anuncia llegadas, no abre maletas.
//
// ARQUITECTURA (el vigía AVISA, el Muro DECIDE):
//   ventana enemiga → kernel clasifica → GUARDIA →
//   MuroService.avistamientoVentana(pkg) → guardEnemy() → LA CARTA.
//   La decisión sigue siendo UNA sola superficie (PaseFlotante) con
//   TODOS sus candados (carta arriba, velo corriendo, PiP ocupado):
//   el vigía no puede martillar, solo adelantar el aviso de 1-2 s
//   (Faro, UsageStats) a ~0 ms (aquí).
//
//   Red secundaria VIVA: si el usuario no activa el Vigía (o el OEM
//   lo mata), el Faro v6.9.2 sigue velando solo — degradación
//   honesta, nunca apagón. El Muro barre cada 30 s el estado del
//   Vigía y lo enseña en su notificación permanente + un aviso si
//   duerme con enemigas en la lista.
//
//   SI EL MURO ESTÁ MUERTO cuando el vigía ve al enemigo: deja el
//   avistamiento ANOTADO (VigilanteKernel.tomarPendiente) y arranca
//   el Muro — su primer tick consume la nota. El watchdog de 10 min
//   y el BootReceiver cubren el resto.
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.util.Log
import android.view.accessibility.AccessibilityEvent

class VigilanteService : AccessibilityService() {

    companion object {
        const val TAG = "Fuego/Vigilante"

        /// Instancia viva (para el Muro: aviso directo, cero IPC).
        @Volatile var instancia: VigilanteService? = null
            private set

        /// ¿El usuario activó el Vigía en Ajustes → Accesibilidad?
        /// Fuente de verdad: Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES.
        /// Acepta la forma completa (pkg/pkg.VigilanteService) y la corta
        /// (pkg/.VigilanteService) — los OEM escriben ambas.
        fun estaActivo(context: Context): Boolean {
            return try {
                val raw = android.provider.Settings.Secure.getString(
                    context.contentResolver,
                    android.provider.Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
                ) ?: return false
                if (raw.isEmpty()) return false
                for (token in raw.split(':')) {
                    val t = token.trim()
                    if (!t.startsWith("com.fuego.launcher/")) continue
                    val comp = t.removePrefix("com.fuego.launcher/")
                    if (comp == "com.fuego.launcher.VigilanteService" ||
                        comp == ".VigilanteService"
                    ) return true
                }
                false
            } catch (_: Exception) {
                false
            }
        }
    }

    // ─── Ciclo de vida ────────────────────────────────────────────────
    override fun onServiceConnected() {
        super.onServiceConnected()
        instancia = this
        // v6.9.4 (LA CEGUERA DEL REBIND — el bug del «no sale más»):
        // cuando el OEM mata el proceso, Android REVINCULA al Vigía
        // automáticamente (SO 26301651)… y el proceso renace con
        // FireState VACÍO: nadie llamó attach() (ni el Muro ni
        // MainActivity corrieron). Hasta v6.9.3, ese Vigía revinculado
        // clasificaba a TODO enemigo como DEC_NADA — ciego total hasta
        // que el usuario abriera FUEGO a mano. El Vigía ahora se
        // AUTO-ABASTECE del disco: enemigas + pase vigente, aquí mismo.
        try { FireState.attach(this) } catch (_: Exception) {}
        Log.i(TAG, "VIGILANTE conectado — estado restaurado del disco; el oído abierto")
        // El Muro enterará en su próximo barrido (30 s) o ya leyó el
        // estado; aquí no lo despertamos: si está vivo, no hace falta.
    }

    override fun onUnbind(intent: Intent?): Boolean {
        // El usuario lo apagó (o el sistema lo desató): el Faro queda
        // como único canal — degradación honesta, jamás apagón.
        Log.w(TAG, "VIGILANTE desatado — el Faro queda de guardia")
        instancia = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        instancia = null
        super.onDestroy()
    }

    override fun onInterrupt() {
        // Nada que interrumpir: no ejecutamos nada.
    }

    // ─── EL OÍDO: cada ventana que toma el foco ──────────────────────
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg.isEmpty()) return

        val ahora = SystemClock.elapsedRealtime()
        val decision = VigilanteKernel.clasificar(
            pkg, packageName, FireState.snapshotEnemies(), ahora
        )

        when (decision) {
            VigilanteKernel.DEC_GUARDIA -> {
                // Ventana ENEMIGA tomando el foco — venga del launcher,
                // de una notificación o de RECIENTES: mismo evento, mismo
                // milisegundo. El aviso viaja DIRECTO al Muro si vive.
                val muro = MuroService.instancia
                if (muro != null) {
                    muro.avistamientoVentana(pkg)
                } else {
                    // v6.9.4 (EL MODO AUTÓNOMO): el Muro está muerto y el
                    // aviso YA NO depende de él. La vieja cura («anota y
                    // arranca el Muro») moría en Android 12+: arrancar un
                    // FGS desde background está PROHIBIDO (Foreground-
                    // ServiceStartNotAllowedException, tragada en
                    // silencio) y la nota caducaba a los 10 s = ceguera
                    // total. Ahora el VigÍA DECIDE ÉL SOLO: la carta
                    // (PaseFlotante), la noche (AtardecerOverlay) y la
                    // expulsión (FuegoPip) son auto-contenidos — el
                    // kernel replica las leyes de guardEnemy() y el Vigía
                    // ejecuta. El Muro renacerá solo: al resolver la carta
                    // SIEMPRE vuelve a FUEGO (pase → MainActivity; noche
                    // → casa), y en casa el arranque del FGS está PERMITIDO.
                    VigilanteKernel.anotarPendiente(pkg, ahora)
                    Log.w(TAG, "Muro muerto — GUARDIA AUTÓNOMA sobre $pkg")
                    val passValid = try {
                        FireState.isPassStillValid()
                    } catch (_: Exception) { false }
                    // v14.63 · LA AUTORIDAD — ¿el pase vivo CUBRE a esta
                    // app? (la orden del Director: la opción permitida).
                    val passAutoriza = if (passValid) {
                        try { FireState.isPassAuthorizedFor(pkg) }
                        catch (_: Exception) { false }
                    } else false
                    val autonomo = VigilanteKernel.decidirAutonomo(
                        pkg = pkg,
                        propio = packageName,
                        passValid = passValid,
                        passAutoriza = passAutoriza,
                        fullyBlocked = try {
                            FireState.isFullyBlockedPkg(pkg)
                        } catch (_: Exception) { false },
                        engranajeBusy = try {
                            FuegoPip.isBusy()
                        } catch (_: Exception) { false },
                        veloVivo = try {
                            AtardecerOverlay.isRunning()
                        } catch (_: Exception) { false },
                        cartaUp = try {
                            PaseFlotante.isUp()
                        } catch (_: Exception) { false },
                        ahoraMs = ahora
                    )
                    when (autonomo) {
                        VigilanteKernel.AUTON_MOSTRAR -> {
                            // v6.9.10 (EL TEATRO CAÍDO — la misma cura del
                            // Muro, compartida): sin permiso de overlay la
                            // carta NO puede nacer y este camino entero era
                            // silencio. Sin teatro: EXPULSIÓN DURA + aviso
                            // de salud.
                            if (!MuroService.saludOverlay(this)) {
                                MuroService.reaccionSinTeatro(this, pkg)
                            } else {
                                // v6.9.12 (LA CARTA AL INSTANTE — la misma
                                // cirugía del Muro): sin ocaso, sin
                                // vibrarAviso — la carta nace AHORA con su
                                // fade de 140 ms y SU vibración sutil única
                                // (viven en PaseFlotante.show). La entrega
                                // re-verifica el mundo (un candado vivo
                                // jamás calla al guardián; el kernel ya
                                // comprobó pase/candados hace un latido).
                                try {
                                    if (FireState.isPassStillValid() &&
                                        FireState.isPassAuthorizedFor(pkg)
                                    ) {
                                        // El kernel ya lo filtró, pero el
                                        // mundo pudo girar — no se toca nada.
                                    } else if (PaseFlotante.isUp() ||
                                        FuegoPip.isBusy()
                                    ) {
                                        // Candado a última hora: el Vigía
                                        // NO martilla — el próximo
                                        // avistamiento re-intenta.
                                    } else {
                                        PaseFlotante.show(
                                            this, pkg, PaseFlotante.MODE_PASSES
                                        )
                                    }
                                } catch (_: Exception) {
                                    PaseFlotante.show(
                                        this, pkg, PaseFlotante.MODE_PASSES
                                    )
                                }
                            }
                        }
                        VigilanteKernel.AUTON_EXPULSA_NO_CUBRE -> {
                            // v14.63 · pase vivo que NO cubre esta app:
                            // aviso + expulsión (la orden nueva). Sin
                            // teatro: expulsión dura + aviso de salud.
                            if (!MuroService.saludOverlay(this)) {
                                MuroService.reaccionSinTeatro(this, pkg)
                            } else {
                                PaseFlotante.show(this, pkg, PaseFlotante.MODE_NO_CUBRE)
                                FuegoPip.expel(this, listOf(pkg), kill = true)
                            }
                        }
                        VigilanteKernel.AUTON_AVISO -> {
                            // v6.9.12: sin vibrarAviso — la carta-aviso
                            // trae SU vibración sutil única.
                            if (!MuroService.saludOverlay(this)) {
                                // Sin teatro tampoco hay carta-aviso: expulsión
                                // dura + aviso de salud (misma boca).
                                MuroService.reaccionSinTeatro(this, pkg)
                            } else {
                                PaseFlotante.show(this, pkg, PaseFlotante.MODE_MESSAGE)
                                FuegoPip.expel(this, listOf(pkg), kill = true)
                            }
                        }
                        VigilanteKernel.AUTON_SILENCIO -> {
                            // Candado vivo (engranaje/velo/carta/pase o
                            // debounce): el escenario tiene dueño.
                        }
                    }
                    // Best-effort: revivir al Muro AHORA. Si Android 12+
                    // lo prohíbe (estamos en background), el error es
                    // ESPERADO y no rompe nada: la guardia autónoma ya
                    // está puesta y el watchdog de alarma exacta (v6.9.4)
                    // traerá al Muro con la exención documentada.
                    if (!MuroService.isRunning()) {
                        try { MuroService.start(this) } catch (_: Exception) {}
                    }
                }
            }
            VigilanteKernel.DEC_CASA -> {
                // El usuario volvió a FUEGO: la CARTA muere al instante
                // (ley v6.8.1, sin esperar al RESUMED de UsageStats).
                val muro = MuroService.instancia
                if (muro != null) {
                    muro.avistamientoVentana(packageName)
                } else {
                    // v6.9.8: el reflejo del Muro muerto también muere —
                    // casa = encuentro cerrado, sin carta sobre el hogar.
                    try { AtardecerOverlay.cancelReflejo(this) } catch (_: Exception) {}
                    // v6.9.4: en CASA el launcher está VISIBLE — arrancar
                    // el FGS está PERMITIDO aquí (exención por app con
                    // ventana visible). El Muro renace de verdad.
                    if (!MuroService.isRunning()) {
                        try { MuroService.start(this) } catch (_: Exception) {}
                    }
                }
            }
            VigilanteKernel.DEC_NADA -> {
                // Ventana neutra: alimenta el mapa mental del primer
                // plano (el reloj de frescura del Faro deja de especular).
                MuroService.instancia?.avistamientoVentana(pkg)
            }
            VigilanteKernel.DEC_ECO, VigilanteKernel.DEC_RUIDO -> {
                // Ráfaga del mismo paquete o ruido del sistema: silencio.
            }
        }
    }

    // v6.9.12: vibrarAviso() RETIRADO — la háptica de la carta vive en
    // PaseFlotante.show (UNA vibración sutil de 24 ms, por carta, venga
    // del canal que venga). El doble golpe 400/150/400 queda solo para
    // las expulsiones SIN carta (reaccionSinTeatro, vencimiento nativo).
}
