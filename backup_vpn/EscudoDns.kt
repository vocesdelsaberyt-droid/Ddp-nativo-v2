package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.63 · EL ESCUDO DE RED — EL DNS PURO (bytes de verdad).
//
// Todo el manejo de paquetes del escudo, SIN Android: la lectura del
// QNAME de una consulta, la forja de la respuesta NXDOMAIN y la
// construcción del paquete IPv4+UDP de vuelta. El banco JVM los
// prueba con BYTES REALES (consultas DNS sintéticas legítimas byte a
// byte) — la misma doctrina de VigilanteKernel, ahora para la red.
// ─────────────────────────────────────────────────────────────────────────────

/**
 * El motor DNS del Escudo de Red: parsear consultas, forjar
 * respuestas y construir los paquetes de vuelta.
 */
object EscudoDns {

    // ── La consulta ────────────────────────────────────────────────

    /**
     * El QNAME de una consulta DNS (bytes 12+). Devuelve el dominio en
     * minúsculas (sin punto final) o null si no es una consulta
     * legible (comprimida, truncada o absurda — el escudo NO bloquea
     * lo que no entiende: deja pasar, jamás rompe la red).
     */
    fun qnameDe(consulta: ByteArray): String? {
        if (consulta.size < 17) return null // header(12) + 1(0x00) + type(2) + class(2) mínimo
        var i = 12
        val sb = StringBuilder()
        var etiquetas = 0
        while (true) {
            if (i >= consulta.size) return null
            val len = consulta[i].toInt() and 0xFF
            if (len == 0) {
                i++
                break
            }
            // Compresión (0xC0): no existe en una consulta nueva — raro.
            if (len and 0xC0 != 0) return null
            if (len > 63) return null
            if (i + 1 + len >= consulta.size) return null
            if (sb.isNotEmpty()) sb.append('.')
            for (k in 1..len) {
                val c = consulta[i + k].toInt() and 0xFF
                if (c < 0x21 || c > 0x7E) return null // sólo texto plano
                sb.append(c.toChar())
            }
            etiquetas++
            if (etiquetas > 16) return null
            i += 1 + len
        }
        if (sb.isEmpty()) return null
        if (i + 4 > consulta.size) return null // sin QTYPE/QCLASS: rota
        return sb.toString().lowercase()
    }

    // ── La respuesta ───────────────────────────────────────────────

    /**
     * La respuesta NXDOMAIN de una consulta: mismo ID, mismo
     * question, RCODE=3 (ese nombre NO EXISTE). El navegador muestra
     * su error al instante — sin timeout, sin espera.
     * Devuelve null si la consulta no era legible.
     */
    fun forjarNx(consulta: ByteArray): ByteArray? {
        if (qnameDe(consulta) == null) return null
        val out = ByteArray(consulta.size)
        out[0] = consulta[0]
        out[1] = consulta[1]
        // flags: QR=1 · op=0 · AA=0 · TC=0 · RD=1 · RA=1 · Z=0 · RCODE=3
        out[2] = 0x81.toByte()
        out[3] = 0x83.toByte()
        // QDCOUNT: el de la consulta (casi siempre 1); AN/NS/AR = 0.
        out[4] = consulta[4]
        out[5] = consulta[5]
        out[6] = 0; out[7] = 0; out[8] = 0; out[9] = 0
        out[10] = 0; out[11] = 0
        // El question section, TAL CUAL (qname + qtype + qclass).
        System.arraycopy(consulta, 12, out, 12, consulta.size - 12)
        return out
    }

    // ── El paquete IPv4+UDP de vuelta ──────────────────────────────

    /**
     * Construye el paquete IPv4+UDP completo para responder al que
     * consultó: srcIp:srcPort (nuestro resolvedor) → dstIp:dstPort
     * (el que preguntó), con payload = la respuesta DNS.
     * El checksum UDP queda en 0 (legal en IPv4) y el de IP se
     * calcula bien — el kernel del móvil lo exige.
     */
    fun paqueteUdp(
        srcIp: ByteArray,
        dstIp: ByteArray,
        srcPort: Int,
        dstPort: Int,
        payload: ByteArray
    ): ByteArray? {
        if (srcIp.size != 4 || dstIp.size != 4) return null
        if (payload.size > 1400) return null // no debería pasar con DNS
        val total = 20 + 8 + payload.size
        val p = ByteArray(total)
        // ── IPv4 ──
        p[0] = 0x45 // versión 4 · IHL 5 (20 bytes)
        p[1] = 0x00 // DSCP/ECN
        p[2] = ((total shr 8) and 0xFF).toByte()
        p[3] = (total and 0xFF).toByte()
        p[4] = 0x00; p[5] = 0x00 // identificación
        p[6] = 0x00; p[7] = 0x00 // flags/fragmento
        p[8] = 64.toByte() // TTL
        p[9] = 17.toByte() // protocolo: UDP
        p[10] = 0x00; p[11] = 0x00 // checksum (abajo)
        System.arraycopy(srcIp, 0, p, 12, 4)
        System.arraycopy(dstIp, 0, p, 16, 4)
        val cs = suma16(p, 0, 20)
        p[10] = ((cs shr 8) and 0xFF).toByte()
        p[11] = (cs and 0xFF).toByte()
        // ── UDP ──
        val o = 20
        p[o] = ((srcPort shr 8) and 0xFF).toByte()
        p[o + 1] = (srcPort and 0xFF).toByte()
        p[o + 2] = ((dstPort shr 8) and 0xFF).toByte()
        p[o + 3] = (dstPort and 0xFF).toByte()
        val ulen = 8 + payload.size
        p[o + 4] = ((ulen shr 8) and 0xFF).toByte()
        p[o + 5] = (ulen and 0xFF).toByte()
        p[o + 6] = 0x00; p[o + 7] = 0x00 // checksum 0: legal en IPv4
        System.arraycopy(payload, 0, p, o + 8, payload.size)
        return p
    }

    /// La suma de verificación IPv4 (complemento a uno de la suma de
    /// palabras de 16 bits, con acarreo).
    fun suma16(b: ByteArray, desde: Int, longitud: Int): Int {
        var suma = 0L
        var i = desde
        var fin = desde + longitud
        while (i < fin - 1) {
            suma += ((b[i].toInt() and 0xFF) shl 8) or (b[i + 1].toInt() and 0xFF)
            i += 2
        }
        if (i < fin) suma += (b[i].toInt() and 0xFF) shl 8
        while (suma shr 16 != 0L) suma = (suma and 0xFFFF) + (suma shr 16)
        return (suma.toInt()).inv() and 0xFFFF
    }

    // ── La lectura del paquete entrante ────────────────────────────

    /** Lo que el escudo ve en un paquete del túnel. */
    class Paquete(
        val srcIp: ByteArray,
        val dstIp: ByteArray,
        val srcPuerto: Int,
        val dstPuerto: Int,
        val protocolo: Int,
        val payload: ByteArray
    )

    /**
     * Parsea un paquete IPv4 del túnel: sólo IPv4 + UDP con payload
     * DNS-size. Todo lo demás (TCP, fragmentos, IPv6) devuelve null —
     * el escudo de DNS no lo necesita: el holdout de DoH/DoT CAE por
     * destino, sin parsear.
     */
    fun parsearUdp(paquete: ByteArray): Paquete? {
        if (paquete.size < 28) return null
        val version = (paquete[0].toInt() shr 4) and 0xF
        if (version != 4) return null
        val ihl = (paquete[0].toInt() and 0xF) * 4
        if (ihl < 20 || paquete.size < ihl + 8) return null
        // Fragmentos (offset != 0 o MF): fuera de nuestro contrato.
        val flagsFrag = ((paquete[6].toInt() and 0xFF) shl 8) or (paquete[7].toInt() and 0xFF)
        if (flagsFrag and 0x3FFF != 0) return null
        val protocolo = paquete[9].toInt() and 0xFF
        if (protocolo != 17) return null // no-UDP: null
        val total = ((paquete[2].toInt() and 0xFF) shl 8) or (paquete[3].toInt() and 0xFF)
        if (total < ihl + 8 || total > paquete.size) return null
        val srcIp = paquete.copyOfRange(12, 16)
        val dstIp = paquete.copyOfRange(16, 20)
        val o = ihl
        val srcPuerto = ((paquete[o].toInt() and 0xFF) shl 8) or (paquete[o + 1].toInt() and 0xFF)
        val dstPuerto = ((paquete[o + 2].toInt() and 0xFF) shl 8) or (paquete[o + 3].toInt() and 0xFF)
        val ulen = ((paquete[o + 4].toInt() and 0xFF) shl 8) or (paquete[o + 5].toInt() and 0xFF)
        val payloadLen = ulen - 8
        if (payloadLen < 0 || o + 8 + payloadLen > paquete.size) return null
        val payload = paquete.copyOfRange(o + 8, o + 8 + payloadLen)
        return Paquete(srcIp, dstIp, srcPuerto, dstPuerto, protocolo, payload)
    }
}
