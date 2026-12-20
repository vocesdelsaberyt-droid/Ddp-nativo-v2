package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v10.0.0 «EL NAVEGANTE» · CASA VIVA (LA URL)
// ─────────────────────────────────────────────────────────────────────────────
// El lugar donde vive la URL del servidor de la casa (127.0.0.1:<puerto>).
// Dart la registra al arrancar el singleton (CasaServer); LA CARTA
// FLOTANTE .85 y el NAVEGANTE la leen para cargar sus páginas del web
// .85 — la casa sirve a todos sus habitantes.
object CasaViva {
    @Volatile
    var url: String = ""
}
