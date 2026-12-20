/* ════════════════════════════════════════════════════════════════
   FUEGO R90 · EL CIELO A TU GUSTO
   ────────────────────────────────────────────────────────────────
   v13.13.0 — La orden del Director: «quiero que añadas la opción
   en visual de poder tener en la barra de la hora, batería y tal
   en todas las pantallas, menos en la home screen, tal y como
   está ahora. Pero simplemente es una opción de poder mantenerlo
   en las demás pantallas que no son la home screen o poder
   ocultarlo para siempre. Y quiero que la pantalla se adapte».

   LA LEY: una fila nueva en AJUSTES · VISUAL — LA BARRA DE
   ESTADO, con dos posiciones:
     · EN LAS DEMÁS — como está hoy: solo la home vive sin borde
       (tal y como el Director la ama); el resto lo conserva.
     · OCULTA SIEMPRE — toda la casa respira limpia; quien quiera
       ver la batería, desliza desde arriba y la ve un instante.

   La elección viaja al motor nativo por el canal del telar
   ({t:'barra'}) y se persiste en localStorage + SharedPreferences:
   la casa la respeta al instante y al arrancar. Cero bucles: el
   mismo vigía aplazado de las demás capas.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r90) return; // idempotente
  window.__r90 = true;

  var KEY = 'fuego.barra';

  function valorActual() {
    try { return localStorage.getItem(KEY) === 'oculta' ? 'oculta' : 'siempre'; }
    catch (e) { return 'siempre'; }
  }

  function elegir(v) {
    try { localStorage.setItem(KEY, v); } catch (e) {}
    try {
      if (window.FuegoFlutter && window.FuegoFlutter.postMessage) {
        window.FuegoFlutter.postMessage(
          JSON.stringify({ t: 'barra', valor: v }));
      }
    } catch (e) {}
    /* la ley del borde de la r89 re-afirma su verdad con el nuevo
       cielo: el motor nativo re-aplica al instante */
    try {
      if (typeof window.__r89afirmaBorde === 'function') window.__r89afirmaBorde();
    } catch (e) {}
  }

  /* ── LA CONSTRUCCIÓN DE LA FILA (el idioma de la casa) ──────── */
  function el(tag, cls, txt) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (txt != null) n.textContent = txt;
    return n;
  }

  function construir(inner) {
    if (inner.querySelector('[data-r90="barra"]')) return;

    var b = el('div', 'r84-box');
    b.setAttribute('data-r90', 'barra');
    var bh = el('div', 'r84-bh');
    var ic = el('span', 'r84-ico');
    ic.textContent = '⌁';
    var mid = el('div');
    mid.appendChild(el('div', 'r84-t', 'La barra de estado'));
    mid.appendChild(el('div', 'r84-s',
      'La home, siempre limpia; el resto, tú decides.'));
    bh.appendChild(ic); bh.appendChild(mid);
    b.appendChild(bh);

    var row = el('div', 'r84-row');
    row.appendChild(el('div', 'r84-lbl', 'EL BORDE DEL SISTEMA'));
    var seg = el('div', 'r84-seg');

    function boton(etiqueta, valor) {
      var btn = el('button', null, etiqueta);
      btn.type = 'button';
      btn.addEventListener('click', function (ev) {
        ev.stopPropagation();
        elegir(valor);
        pintar();
      });
      seg.appendChild(btn);
      return btn;
    }
    var bSiempre = boton('EN LAS DEMÁS', 'siempre');
    var bOculta = boton('OCULTA SIEMPRE', 'oculta');

    row.appendChild(seg);
    b.appendChild(row);
    /* al principio de la pestaña (tras el banner premium y la caja
       de detalles de la r84): junto a sus hermanas interruptoras */
    var ancla = inner.querySelector('.st-premium-on');
    if (ancla && ancla.parentElement === inner) {
      inner.insertBefore(b, ancla.nextSibling);
    } else {
      var r84vis = inner.querySelector('[data-r84="vis"]');
      if (r84vis && r84vis.parentElement === inner) {
        inner.insertBefore(b, r84vis.nextSibling);
      } else {
        inner.insertBefore(b, inner.firstChild);
      }
    }

    function pintar() {
      var v = valorActual();
      var on = v === 'oculta' ? bOculta : bSiempre;
      var off = v === 'oculta' ? bSiempre : bOculta;
      on.classList.add('on');
      off.classList.remove('on');
    }
    pintar();
  }

  /* ── EL VIGILANTE DE LAS PESTAÑAS (aplazado, como la casa manda) ── */
  function escanear() {
    var inner = document.querySelector('.settings-inner');
    var title = document.querySelector('.st-bar-title');
    if (!inner) return;
    var t = title ? (title.textContent || '').trim() : '';
    if (t !== 'VISUAL') return;
    construir(inner);
  }

  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { escanear(); } catch (e) { /* nunca en el camino */ }
    }, 140);
  }

  try {
    new MutationObserver(alCambiar).observe(
      document.documentElement,
      { childList: true, subtree: true }
    );
  } catch (e) {}
  try { escanear(); } catch (e) {}
})();
