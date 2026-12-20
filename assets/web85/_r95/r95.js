/* ════════════════════════════════════════════════════════════════
   FUEGO R95 · LA FRASE EN SU SITIO
   ────────────────────────────────────────────────────────────────
   v14.10 — La orden del Director: conservar el revelado de la
   frase que SUBE (el de siempre, la r87: nace 12 px abajo y se
   alza a su sitio mientras prende) y AÑADIR el revelado QUIETA:
   la frase aparece EN SU SITIO y solo hace fade — ni un píxel de
   viaje. El Director elige en AJUSTES.

   LA LEY: una fila nueva pegada a «Aparición de la frase» (su
   misma caja, su mismo idioma) — EL REVELADO:
     · ALZA   — la frase nace abajo y sube a su sitio (la r87)
     · QUIETA — la frase nace en su sitio y prende sin moverse
   La elección viaja al localStorage (fuego.frase.revelado) y la
   casa la viste al instante: la clase frase-quieta retira el
   viaje y deja solo la luz.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r95) return; // idempotente
  window.__r95 = 1;

  var KEY = 'fuego.frase.revelado';   /* 'alza' (default) | 'quieta' */

  function valorActual() {
    try { return localStorage.getItem(KEY) === 'quieta' ? 'quieta' : 'alza'; }
    catch (e) { return 'alza'; }
  }

  function aplicar() {
    var html = document.documentElement;
    if (valorActual() === 'quieta') html.classList.add('frase-quieta');
    else html.classList.remove('frase-quieta');
  }

  function elegir(v) {
    try { localStorage.setItem(KEY, v); } catch (e) {}
    aplicar();
  }

  aplicar();

  /* ── EL VOTO PERIODISTA: la hidratación de la casa puede pisar
     las clases del html — la ley re-afirma su verdad cada 2 s
     (la técnica serena de las leyes veteranas; SIN observador de
     atributos: el ping-pong classList⇄observer ahoga al motor) ── */
  setInterval(function () { try { aplicar(); } catch (e) {} }, 2000);

  /* ── LA FILA EN AJUSTES (el idioma de la casa, pegada a la
        «Aparición de la frase») ───────────────────────────────── */
  function el(tag, cls, txt) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (txt != null) n.textContent = txt;
    return n;
  }

  function construir(inner) {
    if (inner.querySelector('[data-r95="revelado"]')) return;
    /* el ancla: el radiogroup de la aparición de la frase */
    var segs = inner.querySelectorAll('.st-seg[role="radiogroup"]');
    var ancla = null;
    for (var i = 0; i < segs.length; i++) {
      var t = segs[i].getAttribute('aria-label') || '';
      if (t.indexOf('parici') >= 0 && t.toLowerCase().indexOf('frase') >= 0) {
        ancla = segs[i]; break;
      }
    }
    if (!ancla) return;

    var row = el('div', 'r84-row');
    row.setAttribute('data-r95', 'revelado');
    row.style.marginTop = '12px';
    row.appendChild(el('div', 'r84-lbl', 'EL REVELADO'));

    var seg = el('div', 'r84-seg');
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'El revelado de la frase');

    function boton(etiqueta, valor, titulo) {
      var btn = el('button', null, etiqueta);
      btn.type = 'button';
      btn.setAttribute('role', 'radio');
      if (titulo) btn.title = titulo;
      btn.addEventListener('click', function (ev) {
        ev.stopPropagation();
        elegir(valor);
        pintar();
      });
      seg.appendChild(btn);
      return btn;
    }
    var bAlza = boton('ALZA', 'alza',
      'La frase nace 12 px abajo y se alza a su sitio mientras prende (el de siempre)');
    var bQuieta = boton('QUIETA', 'quieta',
      'La frase aparece en su sitio y solo hace fade — ni un píxel de viaje');

    row.appendChild(seg);
    ancla.parentElement.appendChild(row);

    function pintar() {
      var v = valorActual();
      var on = v === 'quieta' ? bQuieta : bAlza;
      var off = v === 'quieta' ? bAlza : bQuieta;
      on.classList.add('on');
      on.setAttribute('aria-checked', 'true');
      off.classList.remove('on');
      off.setAttribute('aria-checked', 'false');
    }
    pintar();
  }

  function escanear() {
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    construir(inner);
  }

  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { escanear(); } catch (e) {}
    }, 140);
  }

  try {
    new MutationObserver(alCambiar).observe(
      document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  try { escanear(); } catch (e) {}
})();
