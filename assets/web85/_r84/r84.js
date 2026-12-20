/* ════════════════════════════════════════════════════════════════
   FUEGO R84 · LA CASA ENTERA — LA CAPA DE CONDUCTA
   ────────────────────────────────────────────────────────────────
   El velo fino: interruptores en AJUSTES y las leyes de la piel.
     · VISUAL · LOS DETALLES DE LA CASA: iconos en LAS 4 (la misma
       llave de ley r77 — el ajuste sobrevive) y las LETRAS del día
       y la racha (mayúsculas o minúsculas).
     · FUNCIONES · EL FUEGO A TU MANO: −5 / +5 por el teclado de
       la casa (las teclas C y V, que la app ya entiende) — el
       número de la home cambia EN VIVO, con el toast de la casa.
   Cero bucles caros: un observador aplazado, como la casa manda.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r84) return; // idempotente
  window.__r84 = true;

  var STATE_KEY = 'fuego_preview_state_r39';
  var CAPS_KEY = 'r84.caps';
  var ICONS_KEY = 'r77.homeIcons';   /* la llave de ley: sobrevive */

  function readState() {
    try { return JSON.parse(localStorage.getItem(STATE_KEY) || '{}') || {}; }
    catch (e) { return {}; }
  }

  /* ── LAS MAYÚSCULAS DEL DÍA Y LA RACHA ──────────────────────── */
  function capsOn() {
    try { return localStorage.getItem(CAPS_KEY) !== '0'; } catch (e) { return true; }
  }
  function applyCaps() {
    document.documentElement.classList.toggle('r84-minus', !capsOn());
  }

  /* ── LOS ICONOS EN LAS 4 (llave de ley r77) ─────────────────── */
  function iconsOn() {
    try { return localStorage.getItem(ICONS_KEY) !== '0'; } catch (e) { return true; }
  }
  function applyIcons() {
    document.documentElement.classList.toggle('r80-no-home-icons', !iconsOn());
  }

  /* ── EL FUEGO: por el teclado de la casa (C y V) ──────────────
     La app ya entiende esas teclas «en cualquier pantalla»: suben
     o bajan 5, con su toast y su estado vivo. Nuestro botón solo
     las pulsa por el Director.                                    */
  function fireValue() {
    var v = Number(readState().intensity);
    return isFinite(v) ? v : 0;
  }
  function fireKey(k) {
    try {
      window.dispatchEvent(new KeyboardEvent('keydown', {
        key: k, bubbles: true, cancelable: true
      }));
    } catch (e) { /* mejor esfuerzo */ }
  }

  /* ── LA CONSTRUCCIÓN DE LAS FILAS ───────────────────────────── */
  function el(tag, cls, txt) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (txt != null) n.textContent = txt;
    return n;
  }

  function box(ico, title, sub, mark) {
    var b = el('div', 'r84-box');
    b.setAttribute('data-r84', mark);
    var bh = el('div', 'r84-bh');
    var ic = el('span', 'r84-ico');
    ic.textContent = ico;
    var mid = el('div');
    mid.appendChild(el('div', 'r84-t', title));
    if (sub) mid.appendChild(el('div', 'r84-s', sub));
    bh.appendChild(ic); bh.appendChild(mid);
    b.appendChild(bh);
    return b;
  }

  function segRow(label, opts, getOn, onPick) {
    var row = el('div', 'r84-row');
    row.appendChild(el('div', 'r84-lbl', label));
    var seg = el('div', 'r84-seg');
    for (var i = 0; i < opts.length; i++) {
      (function (o) {
        var b = el('button', null, o.label);
        b.type = 'button';
        b.addEventListener('click', function (ev) {
          ev.stopPropagation();
          onPick(o.value);
          paint();
        });
        seg.appendChild(b);
        o._btn = b;
      })(opts[i]);
    }
    row.appendChild(seg);
    function paint() {
      var on = getOn();
      for (var i = 0; i < opts.length; i++) {
        opts[i]._btn.classList.toggle('on', opts[i].value === on);
      }
    }
    paint();
    row._paint = paint;
    return row;
  }

  /* VISUAL · LOS DETALLES DE LA CASA */
  function buildVisual(inner) {
    if (inner.querySelector('[data-r84="vis"]')) return;
    var b = box('⌂', 'Los detalles de tu casa',
      'Los ajustes finos de la home.', 'vis');

    b.appendChild(segRow('ICONOS EN LAS 4',
      [{ label: 'Con glifos', value: 1 }, { label: 'Solo palabra', value: 0 }],
      function () { return iconsOn() ? 1 : 0; },
      function (v) {
        try { localStorage.setItem(ICONS_KEY, v ? '1' : '0'); } catch (e) {}
        applyIcons();
      }));

    b.appendChild(segRow('LETRAS · DÍA Y RACHA',
      [{ label: 'MAYÚSCULAS', value: 1 }, { label: 'minúsculas', value: 0 }],
      function () { return capsOn() ? 1 : 0; },
      function (v) {
        try { localStorage.setItem(CAPS_KEY, v ? '1' : '0'); } catch (e) {}
        applyCaps();
      }));

    /* al principio de la pestaña (tras el banner premium si vive) */
    var first = inner.querySelector('.st-premium-on');
    if (first && first.parentElement === inner) {
      inner.insertBefore(b, first.nextSibling);
    } else {
      inner.insertBefore(b, inner.firstChild);
    }
  }

  /* FUNCIONES · EL FUEGO A TU MANO */
  function buildFunciones(inner) {
    if (inner.querySelector('[data-r84="fire"]')) return;
    var b = box('◆', 'El fuego, a tu mano',
      'Súmale o quítale cinco — el número de tu home responde al instante.', 'fire');

    var row = el('div', 'r84-row');
    row.appendChild(el('div', 'r84-lbl', 'LA INTENSIDAD'));
    var step = el('div', 'r84-step');

    var menos = el('button', null, '−5');
    menos.type = 'button';
    menos.setAttribute('aria-label', 'Quitarle cinco al fuego');
    menos.addEventListener('click', function (ev) {
      ev.stopPropagation();
      fireKey('v');
      setTimeout(paint, 90);
    });

    var val = el('span', 'r84-val');

    var mas = el('button', null, '+5');
    mas.type = 'button';
    mas.setAttribute('aria-label', 'Sumarle cinco al fuego');
    mas.addEventListener('click', function (ev) {
      ev.stopPropagation();
      fireKey('c');
      setTimeout(paint, 90);
    });

    var fl = el('span', 'r84-flame', '◆');
    step.appendChild(menos);
    step.appendChild(val);
    step.appendChild(mas);
    step.appendChild(fl);
    row.appendChild(step);
    b.appendChild(row);

    function paint() {
      var v = fireValue();
      val.textContent = '';
      val.appendChild(document.createTextNode(String(v)));
      var i = el('i', null, '/100');
      val.appendChild(i);
      menos.style.opacity = v <= 0 ? .35 : '';
      mas.style.opacity = v >= 100 ? .35 : '';
    }
    paint();
    row._paint = paint;

    var first = inner.querySelector('.st-premium-on');
    if (first && first.parentElement === inner) {
      inner.insertBefore(b, first.nextSibling);
    } else {
      inner.insertBefore(b, inner.firstChild);
    }
  }

  /* ── EL VIGILANTE DE LAS PESTAÑAS ───────────────────────────── */
  function scan() {
    var title = document.querySelector('.st-bar-title');
    var inner = document.querySelector('.settings-inner');
    if (!title || !inner) return;
    var t = (title.textContent || '').trim();
    if (t === 'VISUAL') buildVisual(inner);
    else if (t === 'FUNCIONES') buildFunciones(inner);
  }

  var pend = false;
  function onMutate() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { scan(); } catch (e) { /* nunca en el camino */ }
    }, 120);
  }

  /* arranque */
  applyCaps();
  applyIcons();
  scan();
  try {
    var mo = new MutationObserver(onMutate);
    mo.observe(document.body, { childList: true, subtree: true });
  } catch (e) { /* sin vigía, la casa sigue */ }
  [200, 800, 2000].forEach(function (t) {
    setTimeout(function () { try { scan(); } catch (e) {} }, t);
  });
})();
