/* ════════════════════════════════════════════════════════════════
   FUEGO R103 · EL PRECIO DE VERDAD — v14.21.0
   ────────────────────────────────────────────────────────────────
   La hoja de pases del cajón es la de la v14.13 que el Director
   ama — su estética NO se toca. Esta ley solo cambia la
   conversación con dos órdenes nuevas:

     · LOS FUEGOS QUE QUEDAN: el glifo gris junto a cada coste
       MUERE. En su lugar, LA LLAMA DE VERDAD de la home
       (flama.js — el mismo motor) viva al nivel exacto que le
       quedaría al usuario si elige esa dosis: su fuego actual
       menos los puntos restados. La dosis grande se ve cara
       porque SU llama se ve pequeña — el precio de verdad, sin
       una palabra.
     · LA FILA DEL ORO (v15.12.0): TU MEDIDA entre los pases
       — dorada, respirando, con la medalla y la píldora
       «PRÓXIMAMENTE». El premium NO SE COMPRA (orden del
       Director): se desbloquea a los 50.000 usuarios de la
       casa. El rito comercial murió; la fila es promesa
       honesta. Con premium real (algún día) se retira sola.

   La entrega también dice la verdad: la llama que TE QUEDA
   tras pagar, no un glifo.
   Sin siluetas, sin frases, sin bucles por frame: el vigía de
   siempre, aplazado.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r103) return; // idempotente
  window.__r103 = 1;

  var K39 = 'fuego_preview_state_r39';
  var K38 = 'fuego_preview_state_r38';
  var K37 = 'fuego_preview_state_r37';
  var MARCA_PREMIUM = 'fuego.recarga_premium';

  /* ── 0 · utilidades ───────────────────────────────────────── */
  function lsJSON(k) { try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; } }
  function estadoCasa() {
    var ks = [K39, K38, K37];
    for (var i = 0; i < ks.length; i++) {
      var st = lsJSON(ks[i]);
      if (st && (st.intensity != null || st.premium != null)) return st;
    }
    return null;
  }
  function fuego() {
    var st = estadoCasa();
    return st ? Math.max(0, Math.min(100, Math.round(Number(st.intensity) || 0))) : 100;
  }
  function esPremium() { var st = estadoCasa(); return !!(st && st.premium); }
  function leyCasa() { var st = estadoCasa(); return (st && st.colorLaw) || 'zip'; }
  function auraCasa() { var st = estadoCasa(); return (st && st.auraFenix) || null; }

  /* ── 1 · EL FUEGO DE VERDAD (flama.js) ────────────────────── */
  function FLAMA() { return window.FUEGO_FLAMA || null; }
  var llamas = {};    /* id → {inst, coste} — se montan una vez */
  /* React re-renderiza la hoja y borra lo inyectado: una llama
     viva es la que sigue COLGADA del DOM — si no, se re-monta */
  function viva(id) {
    var L = llamas[id];
    return !!(L && L.inst && L.inst.box && L.inst.box.isConnected);
  }
  function montar(id, host, nivel, w, h) {
    var f = FLAMA();
    if (!f || !host) return;
    if (llamas[id]) { try { llamas[id].inst.stop(); } catch (e) {} }
    host.innerHTML = '';
    try {
      llamas[id] = {
        inst: f.montar(host, {
          evolution: Math.max(0, Math.min(1, nivel)),
          width: w, height: h, seed: 7,
          palette: f.paletaDelEstado(estadoCasa() || {}),
          law: leyCasa()
        }),
        coste: null
      };
    } catch (e) { delete llamas[id]; }
  }
  /* el nivel cambió (cobro, recarga): la llama viva se ajusta */
  function ajustar(id, nivel) {
    var L = llamas[id];
    if (!L || !L.inst) return;
    try { L.inst.set(Math.max(0, Math.min(1, nivel))); } catch (e) {}
  }
  function pararLlamas() {
    for (var k in llamas) { try { llamas[k].inst.stop(); } catch (e) {} }
    llamas = {};
  }
  /* LA LEY: el nivel de la llama es el fuego MENOS el coste —
     el precio de verdad, el que el usuario se llevaría a casa */
  function nivelDe(coste) { return Math.max(0, (fuego() - coste) / 100); }

  /* ── 2 · el retiro del glifo gris ─────────────────────────── */
  function retirarGlifo(cur) {
    try {
      var sv = cur.querySelector('svg');
      if (sv) sv.remove();
    } catch (e) {}
  }

  /* ── 3 · LAS DOSIS — la llama que le quedaría ─────────────── */
  function numDe(txt) {
    var m = /[−-]\s*(\d+)/.exec(txt || '');
    return m ? parseInt(m[1], 10) : null;
  }
  function vestirFila(fila, id, w, h) {
    var cur = fila.querySelector('.cur');
    if (!cur) return;
    retirarGlifo(cur);
    var host = fila.querySelector('.r103-vida');
    if (!host) {
      host = document.createElement('span');
      host.className = 'fl-vida r103-vida';
      host.setAttribute('aria-hidden', 'true');
      cur.insertAdjacentElement('afterbegin', host);
    }
    var coste = numDe(cur.textContent);
    if (coste == null) coste = 0;
    if (!viva(id) || llamas[id].coste !== coste) {
      montar(id, host, nivelDe(coste), w, h);
      if (llamas[id]) llamas[id].coste = coste;
    } else {
      ajustar(id, nivelDe(coste));
    }
    /* la verdad dicha en voz baja, para quien la oiga */
    var mins = fila.querySelector('.mins');
    if (mins && !fila.getAttribute('data-r103-ario')) {
      fila.setAttribute('data-r103-ario', '1');
      fila.setAttribute('aria-label',
        (fila.getAttribute('aria-label') || '') +
        ' — te quedaría ' + Math.max(0, fuego() - coste) + ' de fuego');
    }
  }
  function pintarFilas() {
    var filas = document.querySelectorAll('.passes .pass-opt');
    for (var i = 0; i < filas.length; i++) vestirFila(filas[i], 'fila' + i, 22, 30);
    /* el dial a medida de los premium */
    var dial = document.querySelector('.passes .pc-dial');
    if (dial) vestirFila(dial, 'dial', 22, 30);
  }

  /* ── 4 · LA ENTREGA — el fuego que queda, no un glifo ─────── */
  function pintarEntrega() {
    var c = document.querySelector('.pa-entrega-cost');
    if (!c) return;
    retirarGlifo(c);
    var host = c.querySelector('.r103-vida');
    if (!host) {
      host = document.createElement('span');
      host.className = 'fl-vida r103-vida';
      host.setAttribute('aria-hidden', 'true');
      c.insertBefore(host, c.firstChild);
    }
    /* la casa ya cobró: la llama es la que TE QUEDA */
    if (!viva('entrega')) montar('entrega', host, fuego() / 100, 22, 30);
    else ajustar('entrega', fuego() / 100);
  }

  /* ── 5 · LA FILA DEL ORO — TU MEDIDA entre los pases ──────── */
  function svgMedalla(sz) {
    return '<svg width="' + sz + '" height="' + sz + '" viewBox="0 0 24 24" fill="none" aria-hidden="true">' +
      '<circle cx="12" cy="9.4" r="5.1" stroke="currentColor" stroke-width="1.3"/>' +
      '<path d="M12 6.6 L12.9 8.3 L14.8 8.6 L13.4 9.9 L13.7 11.8 L12 10.9 L10.3 11.8 L10.6 9.9 L9.2 8.6 L11.1 8.3 Z" fill="currentColor" opacity=".9"/>' +
      '<path d="M8.4 13.6 L6.4 20 L9.5 18.2 L11.3 21 L12.6 14.2" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round" stroke-linecap="round" fill="none"/>' +
      '<path d="M15.6 13.6 L17.6 20 L14.5 18.2 L12.7 21 L12.1 16.9" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round" stroke-linecap="round" fill="none"/></svg>';
  }
  var ORO_ID = 'r103-oro';
  function injertarOro(hoja) {
    if (esPremium()) return;               /* con premium, el dial real manda */
    if (document.getElementById(ORO_ID)) return;
    var ultimo = hoja.querySelectorAll('.pass-opt');
    var ancla = ultimo.length ? ultimo[ultimo.length - 1] : hoja.querySelector('.pa-ritual');
    if (!ancla) return;
    var b = document.createElement('button');
    b.type = 'button';
    b.id = ORO_ID;
    b.className = 'r103-oro f-pressable';
    b.setAttribute('aria-label', 'Tu medida — FUEGO Premium, disponible próximamente');
    b.innerHTML =
      '<span class="r103-oro-med">' + svgMedalla(18) + '</span>' +
      '<span class="r103-oro-tx"><span class="t">TU MEDIDA</span>' +
      '<span class="s">de 1 a 30 min · al precio justo de tu fuego</span></span>' +
      '<span class="r103-oro-pill">PRÓXIMAMENTE</span>' +
      '<span class="r103-oro-go" aria-hidden="true">›</span>';
    b.addEventListener('click', function () {
      try { navigator.vibrate && navigator.vibrate(10); } catch (e) {}
      try { if (window.__fuegoOro && window.__fuegoOro.abrir) window.__fuegoOro.abrir(); } catch (e) {}
    });
    ancla.insertAdjacentElement('afterend', b);
  }
  function pintarOro() {
    var b = document.getElementById(ORO_ID);
    if (b) b.style.display = esPremium() ? 'none' : '';
  }

  /* ── 6 · LA CORONA CRUZA (recarga premium de la carta) ────── */
  /* al nacer: si la casa arranca con la marca puesta, su
     hidratación YA trae la corona — la marca se recoge en
     silencio (el patrón de la reconciliación del cargo) */
  try {
    if (localStorage.getItem(MARCA_PREMIUM) === '1') {
      localStorage.removeItem(MARCA_PREMIUM);
    }
  } catch (e) {}
  document.addEventListener('visibilitychange', function () {
    try {
      if (document.visibilityState === 'visible' &&
          localStorage.getItem(MARCA_PREMIUM) === '1') {
        localStorage.removeItem(MARCA_PREMIUM);
        location.reload();
      }
    } catch (e) {}
  });

  /* ── 7 · EL VIGÍA (tres vías, como el Abridor) ────────────── */
  var pend = false;
  function velar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try {
        var hoja = document.querySelector('.passes-inner');
        if (!hoja || !hoja.querySelector('.pass-opt, .pc-dial')) {
          pararLlamas();   /* la hoja se cerró: las llamas duermen */
          return;
        }
        /* lo que React desmontó, se recoge: una llama viva es la
           que sigue colgada del DOM */
        for (var k in llamas) {
          if (!viva(k)) { try { llamas[k].inst.stop(); } catch (e2) {} delete llamas[k]; }
        }
        injertarOro(hoja);
        pintarFilas();
        pintarEntrega();
        pintarOro();
      } catch (e) {}
    }, 60);
  }
  try {
    new MutationObserver(velar).observe(
      document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  try { velar(); } catch (e) {}
  try {
    document.addEventListener('DOMContentLoaded', function () { try { velar(); } catch (e) {} });
  } catch (e) {}
  setInterval(function () { try { velar(); } catch (e) {} }, 1500);
})();
