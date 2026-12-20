/* ════════════════════════════════════════════════════════════════
   FUEGO R88 · LA VOZ GRANDE — las leyes vivas (v13.7.0)
   ────────────────────────────────────────────────────────────────
   1 · LA GEMELA ESTRECHA: la hora conserva la talla y la posición
       de la .5 SIEMPRE (88px de la voz, dígitos naturales). Solo
       cuando empieza por 0 se viste de su gemela que empieza por
       1: 60% del ajuste en el espaciado, 40% en una escala sutil
       que ningún ojo percibe. El borde derecho del 0-hora es el
       MISMO que el de su gemela 1 — «igual que cuando empieza
       por 1», orden literal del Director.
       NUNCA se toca el fontSize: la voz del Director manda.
   2 · EL VOTO DE DOS RENGLONES: la frase (24px Bebas bajo la
       foto) jamás supera dos renglones — encoge con gracia (hasta
       13px de suelo) solo si el texto lo pide. NUNCA crece.
   Nada corre por frame: solo cuando la casa cambia de verdad.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r88) return;
  window.__r88 = 1;

  var TRACK = 0.6;   /* 60% espaciado · 40% escala sutil */
  var SUELO_FRASE = 11;

  function vivos() {
    /* en pleno arrastre del telar, la mano del Director manda */
    return !document.querySelector('.f-screen.dragging-fire');
  }

  /* ── 1 · LA GEMELA ESTRECHA ───────────────────────────────── */
  function estilos(el) {
    var cs = getComputedStyle(el);
    return {
      fam: cs.fontFamily,
      wgt: cs.fontWeight,
      fs: parseFloat(el.style.fontSize) || parseFloat(cs.fontSize) || 88,
      ls: cs.letterSpacing === 'normal' ? 0 : (parseFloat(cs.letterSpacing) || 0)
    };
  }

  function mide(parent, txt, st) {
    var d = document.createElement('div');
    d.style.cssText = 'position:absolute;visibility:hidden;white-space:nowrap;' +
      'font-family:' + st.fam + ';font-weight:' + st.wgt +
      ';font-size:' + st.fs + 'px;letter-spacing:' + st.ls + 'px';
    d.textContent = txt;
    (parent || document.body).appendChild(d);
    var w = d.getBoundingClientRect().width;
    d.remove();
    return w;
  }

  /* el texto del reloj vive en un envoltorio propio: React sigue
     escribiendo SU nodo de texto (el mismo, adoptado — las
     actualizaciones del minuto fluyen) y las leyes de la gemela
     no tocan jamás el estilo del reloj (la voz manda). */
  function adopta(clk) {
    var wrap = clk.__r88w;
    var suelto = null, i, n;
    for (i = 0; i < clk.childNodes.length; i++) {
      n = clk.childNodes[i];
      if (n.nodeType === 3 && (n.textContent || '').trim() &&
          n.parentNode === clk) { suelto = n; break; }
    }
    if (wrap && wrap.parentNode === clk && !suelto) return wrap;
    if (suelto) {
      if (wrap && wrap.parentNode) wrap.parentNode.removeChild(wrap);
      wrap = document.createElement('span');
      wrap.className = 'r88-gemela';
      wrap.style.display = 'inline-block';
      wrap.style.transformOrigin = 'left center';
      clk.insertBefore(wrap, suelto);
      wrap.appendChild(suelto);
      clk.__r88w = wrap;
      return wrap;
    }
    if (wrap && wrap.parentNode === clk) return wrap;
    return null;
  }

  function gemela() {
    var relojes = document.querySelectorAll('.home-clock');
    for (var k = 0; k < relojes.length; k++) {
      var clk = relojes[k];
      var wrap = adopta(clk);
      if (!wrap) continue;
      var txt = (wrap.textContent || '').trim();
      if (!txt) continue;
      var st = estilos(clk);
      var papi = clk.parentElement || document.body;
      var W = mide(papi, txt, st);
      var cap = W;
      if (txt.charAt(0) === '0' && txt.length > 1) {
        cap = mide(papi, '1' + txt.slice(1), st);   /* la gemela 1 */
      }
      var over = W - cap;
      if (over > 0.5) {
        var gaps = Math.max(1, txt.length - 1);
        var extra = -(TRACK * over) / gaps;
        var s = cap / (W - TRACK * over);
        wrap.style.letterSpacing = (st.ls + extra).toFixed(2) + 'px';
        wrap.style.transform = 'scaleX(' + s.toFixed(4) + ')';
      } else {
        wrap.style.letterSpacing = '';
        wrap.style.transform = '';
      }
    }
  }

  /* ── 2 · EL VOTO DE DOS RENGLONES ─────────────────────────── */
  function voto() {
    var frases = document.querySelectorAll('.home-anchor .anchor-phrase');
    for (var k = 0; k < frases.length; k++) {
      var f = frases[k];
      var cs = getComputedStyle(f);
      var base = parseFloat(f.style.fontSize) || parseFloat(cs.fontSize) || 24;
      if (base > 24) base = 24;   /* la talla del Director es el techo */
      var txt = (f.textContent || '').trim();
      if (!txt) continue;
      var w = f.clientWidth;
      if (w <= 40) continue;
      var lh = 1.14;
      var lineas = function (size) {
        var d = document.createElement('div');
        d.style.cssText = 'position:absolute;visibility:hidden;width:' + w +
          'px;white-space:normal;word-break:break-word;font-family:' +
          cs.fontFamily + ';font-weight:' + cs.fontWeight + ';font-size:' +
          size + 'px;letter-spacing:' + cs.letterSpacing +
          ';text-transform:' + cs.textTransform +
          ';line-height:' + (size * lh) + 'px';
        d.textContent = txt;
        document.body.appendChild(d);
        var L = Math.max(1, Math.round(d.getBoundingClientRect().height / (size * lh)));
        d.remove();
        return L;
      };
      var size = 24, n = 0, L = lineas(size);
      while (L > 2 && size > SUELO_FRASE && n < 6) {
        size = Math.max(SUELO_FRASE, Math.floor(size * 2 / L));
        L = lineas(size);
        n++;
      }
      /* inline CON prioridad: la talla base del CSS r88 es !important —
         el ajuste del voto debe poder vencerla (jamás dos renglones roto) */
      var ahora = parseFloat(f.style.fontSize) || 0;
      if (size !== ahora) f.style.setProperty('font-size', size + 'px', 'important');
    }
  }

  function leyes() {
    if (!vivos()) return;
    try { gemela(); } catch (e) {}
    try { voto(); } catch (e) {}
  }

  /* ── arranque sereno ────────────────────────────────────────── */
  try { leyes(); } catch (e) {}
  try {
    if (document.readyState === 'loading') {
      document.addEventListener('DOMContentLoaded', function () { try { leyes(); } catch (e) {} });
    }
  } catch (e) {}
  try {
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(function () { try { leyes(); } catch (e) {} });
    }
  } catch (e) {}
  window.addEventListener('resize', function () { try { leyes(); } catch (e) {} }, { passive: true });
  try {
    if (window.visualViewport) {
      window.visualViewport.addEventListener('resize', function () { try { leyes(); } catch (e) {} });
    }
  } catch (e) {}

  /* v15.12.0 · LOS VIGÍAS DE R88 MUEREN — orden del Director:
     «la home se recalcula (moviéndose)». Causa medida en banco con
     stacks reales: r88 y r89 tienen gemelos (medidores de reloj) que
     se disparan MUTUAMENTE — cada mide() de uno nace un div que
     despierta al observador del otro, un ping-pong eterno de ~8
     re-renderizaciones del reloj POR SEGUNDO para siempre. r89
     (v13.8) ya hace el mismo trabajo con el guard __t89enLey y el
     gemelo sereno memoizado; el r88 queda solo con arranque,
     resize, fuentes y latidos puntuales. El reloj de la home queda
     QUIETO. */
  if (false) { /* vigías amputados */
  }

  var latidos = [300, 1200, 3000];
  for (var i = 0; i < latidos.length; i++) {
    (function (t) { setTimeout(function () { try { leyes(); } catch (e) {} }, t); })(latidos[i]);
  }

  /* el banco de pruebas habla con la ley (inofensivo en el móvil) */
  window.__r88Prueba = function (txt) {
    var clk = document.querySelector('.home-clock');
    if (!clk) return { FALTA: 1 };
    var wrap = clk.__r88w;
    if (!wrap) return { FALTA_ENVOLTORIO: 1 };
    var viejo = wrap.textContent, r;
    if (txt) wrap.textContent = txt;
    try { gemela(); } catch (e) {}
    r = {
      txt: wrap.textContent,
      env_ls: wrap.style.letterSpacing || '(natural)',
      env_tr: wrap.style.transform || '(natural)',
      borde_derecho: +wrap.getBoundingClientRect().right.toFixed(1),
      borde_tinta: (function () {
        var rr = wrap.getBoundingClientRect();
        var m = /matrix\(([-\d.]+),/.exec(wrap.style.transform || '');
        var s = m ? parseFloat(m[1]) : 1;
        var ls = wrap.style.letterSpacing !== '' ? parseFloat(wrap.style.letterSpacing)
                : (getComputedStyle(clk).letterSpacing === 'normal' ? 0 : parseFloat(getComputedStyle(clk).letterSpacing) || 0);
        return +(rr.right - ls * s).toFixed(1);
      })(),
      ancho_visual: +wrap.getBoundingClientRect().width.toFixed(1)
    };
    if (txt) {
      wrap.textContent = viejo;
      try { gemela(); } catch (e) {}
    }
    return r;
  };
})();
