/* ════════════════════════════════════════════════════════════════
   FUEGO R96 v3 · EL ORO SELLADO (v15.12.0)
   ────────────────────────────────────────────────────────────────
   ORDEN DEL DIRECTOR (v15.12.0): el premium NO SE PUEDE COMPRAR.
   Se desbloquea para todos cuando la casa llegue a 50.000
   usuarios. La película de compra (ritos, Play simulado,
   suscripciones) quedó AMPUTADA por completo. Este módulo ahora
   solo expone __fuegoOro como silencio: quien lo llame no abre
   nada. La honestidad es el producto.

   LA INVESTIGACIÓN (lo que la evidencia dice que convierte):
     · LOS PAYWALLS MULTI-ESCENA convirtieron 37 % mejor que los de
       una sola página (Superwall, 40 M+ aperturas: 12,41 % vs
       9,07 %). El rito es un viaje en actos, no un muro de texto.
     · EL EFECTO DOTACIÓN (Kahneman/Thaler): lo que ya posees pesa
       ~2× más que lo que podrías ganar. ACTO 1: SU racha, SU fuego,
       SU foto. El protagonista es el usuario, nunca la app.
     · CONSISTENCIA (Cialdini): quien cuidó su fuego 12 días ya se
       comportó como premium. El rito solo lo corona: «esto lo
       hiciste tú».
     · MUESTRA, NO CUENTES: cada beneficio se VE vivo (el dial que
       gira, la frase que baja, el cielo que viste) — cero cartas
       de texto. Una sola línea por escena, como subtítulos.
     · ANCLAJE honesto: el anual en euros por SEMANA (0,58 €) al
       lado del mensual — el ahorro se VE sin trucos.
     · RIESGO CERO invertido: 7 días de regalo, cancela en un toque,
       nada sale del móvil (la casa es 100 % local — es VERDAD).
     · REACTANCIA (Brehm): la presión mata la conversión en
       productos de identidad. Cero urgencias falsas, cero
       contadores, cero testimonios inventados. La salida «aún no»
       respira. La casa no suplica: la casa invita.
     · LA HOJA DE PAGO DE GOOGLE PLAY (simulación fiel): pagar es el
       momento de MÁXIMO miedo. La bandeja de Play es la interfaz
       de pago más familiar del planeta Android — reproducirla baja
       la fricción cognitiva a casi cero. Familiar = confiable.

   LA TÉCNICA (heredada y curada): la película vieja (.pc-wrap) se
   esconde y este rito toma su lugar — los BOTONES REALES siguen
   mandando (planes, CTA, restaurar). Solo cambia la conversación.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r96) return; // idempotente
  window.__r96 = 1;

  var K = 'fuego_preview_state_r39';
  var T_ACTO1 = 2700;   /* ms por escena del acto 1 */
  var T_ACTO2 = 3400;   /* ms por escena del acto 2 */

  /* v15.12.0 · EL RITO COMERCIAL MURIÓ — orden del Director: el
   premium NO se compra (ni simulado): se desbloquea colectivamente
   cuando la casa llegue a 50.000 usuarios. __fuegoOro ya no existe;
   quien lo llame recibe silencio. */
window.__fuegoOro = { abrir: function () {} };


  function estado() {
    try { return JSON.parse(localStorage.getItem(K) || 'null'); } catch (e) { return null; }
  }

  function el(tag, cls, txt) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (txt != null) n.textContent = txt;
    return n;
  }

  /* ── LOS CABLES REALES (los botones ocultos de la película) ── */
  function cable(sel) {
    try { return document.querySelector('.pc-wrap ' + sel); } catch (e) { return null; }
  }
  function pulsar(node) {
    if (node) { try { node.click(); } catch (e) {} }
  }
  function avanzarPelicula() {
    var stage = cable('.pc-stage');
    if (!stage) return;
    for (var i = 0; i < 3; i++) pulsar(stage);
  }

  /* ── EL RITO ─────────────────────────────────────────────── */
  var montada = null;
  var timers = [];
  var actorTimers = [];

  function limpiarTimers() {
    for (var i = 0; i < timers.length; i++) { try { clearTimeout(timers[i]); } catch (e) {} }
    for (var j = 0; j < actorTimers.length; j++) { try { clearTimeout(actorTimers[j]); } catch (e) {} }
    timers = []; actorTimers = [];
  }

  /* v15.12.0 · function construir AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ══ ACTO 1 · LA BRASA ERES TÚ (dotación + identidad) ═══════ */
  /* v15.12.0 · function actoLaBrasa AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ══ ACTO 2 · LO QUE SE ABRE (mostrar, no contar) ══════════ */
  /* v15.12.0 · function actoLaVision AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ── las escenas vivas del acto 2 ─────────────────────────── */
  /* v15.12.0 · function pintarDial AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* v15.12.0 · function pintarFrase AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* v15.12.0 · function pintarCielo AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* v15.12.0 · function pintarMemoria AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  function pintarRecta(sc) {
    var n = el('div', 'v-recta-n', '90');
    var glow = el('div', 'v-recta-glow');
    sc.appendChild(glow);
    sc.appendChild(n);
    var i = 90;
    var t = setInterval(function () {
      i++;
      if (i > 100) { clearInterval(t); return; }
      n.textContent = String(i);
      var f = (i - 90) / 10;
      n.style.color = 'rgb(255, ' + Math.round(138 + 100 * f) + ', ' + Math.round(31 + 180 * f) + ')';
      n.style.textShadow = '0 0 ' + Math.round(10 + 26 * f) + 'px rgba(255,' + Math.round(138 + 60 * f) + ',31,' + (0.35 + 0.5 * f).toFixed(2) + ')';
      glow.style.opacity = String(0.25 + 0.65 * f);
    }, 230);
    actorTimers.push(t);
  }

  /* ══ ACTO 3 · LA OFERTA (anclaje honesto + riesgo cero) ═════ */
  /* v15.12.0 · function actoLaOferta AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ══ ACTO 4 · LA HOJA DE GOOGLE PLAY (simulación fiel) ══════ */
  /* v15.12.0 · function actoPlay AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ══ ACTO 5 · LA CORONA (el \u00e9xito) ═══════════════════════ */
  /* v15.12.0 · function actoExito AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ══ YA ERES PREMIUM: la salida serena ══════════════════════ */
  /* v15.12.0 · function actoYaTuya AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  /* ── contar (n\u00fameros que suben: el coraz\u00f3n late) ── */
  /* v15.12.0 · function contar AMPUTADA — la película de compra del premium murió: no se compra, se desbloquea a 50.000. */

  function salir() {
    limpiarTimers();
    if (!montada) return;
    var m = montada;
    montada = null;
    m.classList.remove('viva');
    setTimeout(function () { try { m.remove(); } catch (e) {} }, 260);
    pulsar(cable('.pc-close'));
    /* v14.14: si la corona se encendi\u00f3 sin cables, la casa se
       recarga para rehidratar la verdad con premium activo */
    if (recargarAlSalir) {
      recargarAlSalir = false;
      setTimeout(function () { try { location.reload(); } catch (e) {} }, 300);
    }
  }

  /* ── EL VIG\u00cdA QUE NACE VIVO (tres v\u00edas, como el Abridor) ── */
  function velar() {
    var pc = document.querySelector('.pc-wrap');
    if (pc && !pc.__r96velada) {
      pc.__r96velada = true;
      pc.style.display = 'none';
      avanzarPelicula();
      if (!montada) construir();
    } else if (!pc && montada && !document.contains(montada)) {
      montada = null;
    }
  }

  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { velar(); } catch (e) {}
    }, 60);
  }

  try {
    new MutationObserver(alCambiar).observe(
      document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  try { velar(); } catch (e) {}
  try {
    document.addEventListener('DOMContentLoaded', function () {
      try { velar(); } catch (e) {}
    });
  } catch (e) {}
  setInterval(function () { try { velar(); } catch (e) {} }, 1200);
})();
