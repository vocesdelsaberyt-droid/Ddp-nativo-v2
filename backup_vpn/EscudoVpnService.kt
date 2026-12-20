package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.63 · EL ESCUDO DE RED — EL VPN QUE FILTRA EL DNS DEL SISTEMA.
//
// LA INVESTIGACIÓN (encargo §4, verificada 2026-11): en Android, sin
// root, la vía ESTÁNDAR y más fiable para bloquear DOMINIOS concretos
// en TODOS los navegadores (Chrome incluido, con el navegador entero
// siguiendo vivo para el resto de la web) es un VpnService LOCAL que
// filtra el DNS — exactamente lo que hacen Freedom y los bloqueadores
// de primera línea. Las alternativas honestas y por qué NO bastan:
//   • Chrome managed-config (URLBlocklist): SÓLO Chrome y exige
//     aprovisionar el dispositivo como Device Owner (ADB/fábrica).
//   • DNS privado (DoT): sin API pública para programarlo.
//   • Accesibilidad leyendo URLs de Chrome: frágil por versión y una
//     invasión de privacidad que FUEGO jamás cometería.
//
// EL DISEÑO DE BOLILLO (mínimo, honesto y barato):
//   · El túnel enruta SÓLO la IP de NUESTRO resolvedor (10.111.0.2)
//     y las IPs de los DoH/DoT conocidos (8.8.8.8, 1.1.1.1, …). El
//     RESTO del tráfico NUNCA entra al túnel: cero relay, cero
//     latencia añadida, cero coste de batería por el resto de la red.
//   · El DNS del sistema (que ahora es nuestro 10.111.0.2) se filtra
//     en el túnel: dominio bloqueado → NXDOMAIN instantáneo; dominio
//     libre → se reenvía por un socket PROTEGIDO al resolvedor real
//     de la red y la respuesta vuelve íntegra.
//   · EL HOLDOUT DoH/DoT: Chrome «DNS seguro» hablaría con 8.8.8.8
//     por HTTPS y nos saltaría. Sus IPs conocidas están ENRUTADAS al
//     túnel y ahí se CAEN (TCP 853/443 y UDP 443 hacia ellas): el
//     navegador hace fallback al DNS del sistema — el nuestro. Sin
//     DoH no hay ECH (necesita sus registros HTTPS por DoH): el SNI
//     de la era clásica vuelve a ser visible… y de todos modos el
//     FILTRO es por DNS, que ECH no toca.
//
// LOS LÍMITES HONESTOS (documentados en el informe §7): el Director
// puede apagar la VPN (detectado por onRevoke: aviso inmediato), otra
// VPN no puede convivir (Android permite UNA), un DoH por IP exótica
// no lista puede saltarse el filtro, y un proxy/Tor también. Nada de
// esto se oculta: el escudo es la mejor cáscara posible sin Device
// Owner — y el Device Owner queda documentado como el siguiente
// escalón si el Director lo quiere.
// ─────────────────────────────────────────────────────────────────────────────

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

class EscudoVpnService : VpnService() {

    companion object {
        const val TAG = "Fuego/Escudo"
        const val CHANNEL_ID = "fuego_escudo"
        const val NOTI_ID = 4731
        const val ACTION_START = "com.fuego.launcher.ESCUDO_START"
        const val ACTION_STOP = "com.fuego.launcher.ESCUDO_STOP"

        /// La IP de NUESTRO resolvedor dentro del túnel: el DNS del
        /// sistema apunta aquí y TODO lo que llega al túnel es DNS.
        private const val RESOLVEDOR_IP = "10.111.0.2"
        private const val TUNEL_IP = "10.111.0.1"

        /// EL HOLDOUT — las IPs de los DoH/DoT públicos conocidos:
        /// dentro del túnel, sus puertos 853/443 caen (el navegador
        /// vuelve al DNS del sistema: el nuestro).
        private val HOLDOUT_DOH = listOf(
            "8.8.8.8", "8.8.4.4",          // Google Public DNS
            "1.1.1.1", "1.0.0.1",          // Cloudflare
            "9.9.9.9", "149.112.112.112",  // Quad9
            "208.67.222.222", "208.67.220.220", // OpenDNS
            "94.140.14.14", "94.140.15.15",     // AdGuard DNS
            "185.228.168.9", "185.228.169.9",   // CleanBrowsing
            "76.76.19.19", "76.223.122.150",    // ControlD
            "76.76.2.0", "76.76.10.0"           // FreedomDNS/Firefox
        )

        @Volatile private var vivo = false
        fun estaVivo(): Boolean = vivo

        fun arrancar(ctx: Context) {
            val i = Intent(ctx, EscudoVpnService::class.java).setAction(ACTION_START)
            try {
                ctx.startService(i)
            } catch (e: Exception) {
                // Android 12+ desde background: lo intenta el canal de
                // la UI (foreground) — aquí sólo silencio honesto.
                Log.w(TAG, "arrancar en background denegado: ${e.message}")
            }
        }

        fun parar(ctx: Context) {
            val i = Intent(ctx, EscudoVpnService::class.java).setAction(ACTION_STOP)
            try { ctx.startService(i) } catch (_: Exception) {}
        }
    }

    private var tunel: ParcelFileDescriptor? = null
    private var hiloLector: Thread? = null
    private val corriendo = AtomicBoolean(false)
    private val escrituraLock = Any()
    private lateinit var pool: ExecutorService

    /// El resolvedor upstream de la red real (protegido al enviar).
    @Volatile private var upstream: InetAddress = InetAddress.getByName("8.8.8.8")

    // ── Ciclo de vida ─────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        crearCanal()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                pararTodo()
                return START_NOT_STICKY
            }
            else -> {
                // START (o re-arranque sticky del sistema).
                if (corriendo.get()) return START_STICKY
                if (!EscudoEstado.habilitado(this)) {
                    pararTodo()
                    return START_NOT_STICKY
                }
                // ¿El Director ya concedió la VPN? Si no, no podemos
                // establish — la UI lo guía (prepare() necesita Activity).
                if (prepare(this) != null) {
                    Log.w(TAG, "VPN sin consentimiento — el escudo espera a la UI")
                    EscudoEstado.setHabilitado(this, false)
                    pararTodo()
                    return START_NOT_STICKY
                }
                levantarForeground()
                if (!abrirTunel()) {
                    pararTodo()
                    return START_NOT_STICKY
                }
                corriendo.set(true)
                vivo = true
                refrescarUpstream()
                pool = Executors.newFixedThreadPool(3) { r ->
                    Thread(r, "fuego-escudo-dns").apply { isDaemon = true }
                }
                hiloLector = Thread({ leerTunel() }, "fuego-escudo-tunel").apply {
                    isDaemon = true
                    start()
                }
                Log.i(TAG, "ESCUDO ARRIBA — el DNS del sistema filtra ${EscudoEstado.dominios(this).size} dominio(s)")
                return START_STICKY
            }
        }
    }

    override fun onDestroy() {
        pararTodo()
        super.onDestroy()
    }

    /// El Director apagó la VPN desde el sistema (ajustes rápidos):
    /// aviso honesto — el escudo NO miente sobre su propia muerte.
    override fun onRevoke() {
        Log.w(TAG, "VPN REVOCADA por el usuario — el escudo desciende")
        EscudoEstado.anotarRevocacion(this)
        EscudoEstado.setHabilitado(this, false)
        anotarAviso("EL ESCUDO DESCENDIDO — activa la VPN de FUEGO para volver a filtrar las webs bloqueadas")
        pararTodo()
        super.onRevoke()
    }

    private fun pararTodo() {
        corriendo.set(false)
        vivo = false
        try { hiloLector?.interrupt() } catch (_: Exception) {}
        try { pool?.shutdownNow() } catch (_: Exception) {}
        try { tunel?.close() } catch (_: Exception) {}
        tunel = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    // ── El túnel ──────────────────────────────────────────────────

    private fun abrirTunel(): Boolean {
        return try {
            val b = Builder()
                .setSession("FUEGO · Escudo de Red")
                .addAddress(TUNEL_IP, 32)
                .addDnsServer(RESOLVEDOR_IP)   // el DNS del sistema = nosotros
                .addRoute(RESOLVEDOR_IP, 32)   // SOLO nuestro resolvedor…
                .setMtu(1500)
                .setBlocking(true)
            for (ip in HOLDOUT_DOH) b.addRoute(ip, 32) // …y el holdout DoH/DoT
            tunel = b.establish()
            tunel != null
        } catch (e: Exception) {
            Log.w(TAG, "establish falló: ${e.message}")
            false
        }
    }

    /// El resolvedor REAL de la red (para reenviar lo permitido).
    private fun refrescarUpstream() {
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val lp = cm.getLinkProperties(cm.activeNetwork)
            val dns = lp?.dnsServers?.firstOrNull { !it.isLoopbackAddress }
            if (dns != null) {
                upstream = dns
                Log.i(TAG, "upstream = $dns")
            }
        } catch (_: Exception) {}
    }

    /// EL BUCLE — cada paquete del túnel es DNS hacia nuestro
    /// resolvedor (o un intento DoH hacia el holdout: cae solo).
    private fun leerTunel() {
        val fd = tunel?.fileDescriptor ?: return
        val entrada = FileInputStream(fd)
        val salida = FileOutputStream(fd)
        val buf = ByteArray(4096)
        while (corriendo.get()) {
            try {
                val n = entrada.read(buf)
                if (n <= 0) continue
                val paquete = buf.copyOf(n)
                val udp = EscudoDns.parsearUdp(paquete) ?: continue // TCP/DoH: muere solo
                if (udp.dstPuerto != 53) continue
                val consulta = udp.payload
                if (consulta.size < 17) continue
                val ipRes = ipDe(RESOLVEDOR_IP) ?: continue
                if (!udp.dstIp.contentEquals(ipRes)) continue
                pool.execute { responder(consulta, udp, salida) }
            } catch (e: InterruptedException) {
                break
            } catch (e: Exception) {
                if (corriendo.get()) Log.w(TAG, "lectura: ${e.message}")
            }
        }
    }

    /// EL FILTRO — una consulta, un veredicto: NXDOMAIN instantáneo o
    /// la respuesta REAL del resolvedor de la red (socket protegido:
    /// no vuelve a entrar al túnel).
    private fun responder(consulta: ByteArray, udp: EscudoDns.Paquete, salida: FileOutputStream) {
        val host = EscudoDns.qnameDe(consulta) ?: run {
            // Consulta ilegible: PASA (el escudo jamás rompe la red).
            reenviar(consulta, udp, salida)
            return
        }
        val ahora = System.currentTimeMillis()
        val autorizado = EscudoReglas.autoriza(
            host,
            EscudoEstado.dominios(this),
            EscudoEstado.concesiones(this),
            ahora
        )
        if (!autorizado) {
            Log.i(TAG, "BLOQUEADO: $host")
            val nx = EscudoDns.forjarNx(consulta) ?: return
            val dstIp = udp.srcIp
            val paqueteResp = EscudoDns.paqueteUdp(
                ipDe(RESOLVEDOR_IP) ?: return, dstIp,
                53, udp.srcPuerto, nx
            ) ?: return
            escribir(salida, paqueteResp)
            return
        }
        reenviar(consulta, udp, salida)
    }

    private fun reenviar(consulta: ByteArray, udp: EscudoDns.Paquete, salida: FileOutputStream) {
        var socket: DatagramSocket? = null
        try {
            socket = DatagramSocket()
            protect(socket) // FUERA del túnel: directo a la red real
            socket.soTimeout = 2500
            val destino = java.net.InetSocketAddress(upstream, 53)
            val enviar = DatagramPacket(consulta, consulta.size, destino)
            socket.send(enviar)
            val respBuf = ByteArray(4096)
            val resp = DatagramPacket(respBuf, respBuf.size)
            socket.receive(resp)
            val payload = respBuf.copyOf(resp.length)
            val paqueteResp = EscudoDns.paqueteUdp(
                ipDe(RESOLVEDOR_IP) ?: return, udp.srcIp,
                53, udp.srcPuerto, payload
            ) ?: return
            escribir(salida, paqueteResp)
        } catch (e: Exception) {
            // Timeout/red caída: la consulta muere sola en el cliente
            // (como cualquier DNS perdido) — el escudo no inventa.
            if (corriendo.get()) Log.w(TAG, "reenvío falló: ${e.message}")
        } finally {
            try { socket?.close() } catch (_: Exception) {}
        }
    }

    private fun escribir(salida: FileOutputStream, paquete: ByteArray) {
        try {
            synchronized(escrituraLock) { salida.write(paquete) }
        } catch (_: Exception) {}
    }

    private fun ipDe(ip: String): ByteArray? = try {
        InetAddress.getByName(ip).address
    } catch (_: Exception) { null }

    // ── La notificación ───────────────────────────────────────────

    private fun crearCanal() {
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID, "Escudo de Red",
                    NotificationManager.IMPORTANCE_MIN
                ).apply {
                    description = "El filtro de dominios de FUEGO (todos los navegadores)"
                    setShowBadge(false)
                }
            )
        } catch (_: Exception) {}
    }

    private fun levantarForeground() {
        try {
            val abrir = PendingIntent.getActivity(
                this, 0, Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val n = Notification.Builder(this, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_menu_view)
                .setContentTitle("el escudo vela por ti")
                .setContentText("Filtrando las webs bloqueadas en todos los navegadores")
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(abrir)
                .build()
            startForeground(NOTI_ID, n)
        } catch (_: Exception) {}
    }

    private fun anotarAviso(texto: String) {
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val abrir = PendingIntent.getActivity(
                this, 1, Intent(this, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val n = Notification.Builder(this, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setContentTitle("FUEGO · El escudo")
                .setContentText(texto)
                .setStyle(Notification.BigTextStyle().bigText(texto))
                .setContentIntent(abrir)
                .setAutoCancel(true)
                .build()
            nm.notify(NOTI_ID + 1, n)
        } catch (_: Exception) {}
    }
}
