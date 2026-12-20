/* ════════════════════════════════════════════════════════════════
   FUEGO R87 · las leyes vivas (v13.6.0, revisadas en v13.7.0)
   ────────────────────────────────────────────────────────────────
   Quedan vivas:
     1 · LA ALIANZA DE LOS PIES: mide el día REAL y ancla la columna
         del fuego para que el pie del NÚMERO bese el pie del DÍA.
         La llama baja con él la misma distancia (columna rígida).
     2 · LA FRONTERA DE LA FECHA: exporta __r87fechaCap (el número
         del fuego menos 24 de aire) — el chunk decide la talla del
         día dentro de esa frontera REAL.
   Murieron en v13.7 (orden del Director: la talla y la posición de
   la .5 son sagradas):
     · LA FRONTERA DEL RELOJ — encogía la hora (88→74). El fix de
       Sora vive ahora en r88: LA GEMELA ESTRECHA (misma talla,
       mismo borde que cuando empieza por 1).
     · EL ENCAJE INLINE DE LA FECHA — la probe del peor día. El día
       mide ahora el día REAL (el chunk, con el clon tipado).
   Nada corre por frame: solo cuando la casa cambia de verdad.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r87) return;
  window.__r87 = 1;

  function vivos() {
    /* en pleno arrastre del telar, la mano del Director manda */
    return !document.querySelector('.f-screen.dragging-fire');
  }

  /* ── 1 · LA ALIANZA DE LOS PIES · v14.56 ASIENTADA ─────────── */
  /* Sólo se aceptan medidas de una casa QUIETA (ningún transform
     de swipe al vuelo en los ancestros de la home) y ESTABLE (dos
     medidas idénticas separadas 130 ms): los valores transitorios
     del re-nacer JAMÁS se aplican — el asiento no salta. */
  function quieto(top) {
    try {
      var n = top, cs;
      for (var i = 0; i < 8 && n && n !== document.body; i++) {
        cs = getComputedStyle(n);
        if (cs.transform && cs.transform !== 'none') return false;
        if (cs.visibility === 'hidden') return false;
        n = n.parentElement;
      }
    } catch (e) {}
    return true;
  }

  function _medirAlianza(top) {
    var fecha = top.querySelector('.home-date');
    if (!fecha) return null;
    var pieFecha = fecha.getBoundingClientRect().bottom;
    var base = top.getBoundingClientRect().bottom;
    var b = Math.round(base - pieFecha);
    if (!isFinite(b)) return null;
    if (b < 6) b = 6;
    if (b > 420) b = 420;
    return b;
  }

  function _aplicarAlianza(top, b) {
    if (top.getAttribute('data-r87b') !== String(b)) {
      top.setAttribute('data-r87b', String(b));
      top.style.setProperty('--r87-fuego-bottom', b + 'px');
    }
  }

  function alianza() {
    var tops = document.querySelectorAll('.home-top');
    for (var k = 0; k < tops.length; k++) {
      var top = tops[k];
      if (!top.querySelector('.home-fire-col')) continue;
      if (!quieto(top)) { _reprogramar(top); continue; }
      var b = _medirAlianza(top);
      if (b === null) continue;
      var previo = top.getAttribute('data-r87b');
      if (previo === String(b)) continue; // ya asentado
      // ¿estable? dos medidas idénticas, separadas 130 ms.
      (function (t, valor) {
        var vueltas = 0;
        (function comprobar() {
          if (!t.isConnected) return;
          var otra = _medirAlianza(t);
          if (otra === valor) { _aplicarAlianza(t, valor); return; }
          if (++vueltas > 12) return; // techo: la casa manda
          _reprogramar(t);
        })();
      })(top, b);
    }
  }

  function _reprogramar(top) {
    if (top.__r87t) return;
    top.__r87t = setTimeout(function () {
      top.__r87t = null;
      try { alianza(); } catch (e) {}
    }, 140);
  }

  /* ── 2 · LA FRONTERA DE LA FECHA (v13.7: solo el número) ────── */
  /* la fecha puede respirar hasta el NÚMERO del fuego (menos 24
     de aire). El chunk decide la talla del día REAL dentro de esa
     frontera — la versión grande, todos los días. */
  function fechaCap() {
    var fechas = document.querySelectorAll('.home-date');
    for (var k = 0; k < fechas.length; k++) {
      var f = fechas[k];
      var top = f.closest ? f.closest('.home-top') : null;
      var num = top ? top.querySelector('.home-fire-num') : null;
      if (!num || !top || !quieto(top)) continue;
      var cap = Math.floor(num.getBoundingClientRect().left -
                            f.getBoundingClientRect().left) - 24;
      if (cap > 0 && (window.__r87fechaCap || 0) !== cap) {
        window.__r87fechaCap = cap;
      }
    }
  }

  function leyes() {
    if (!vivos()) return;
    try { alianza(); } catch (e) {}
    try { fechaCap(); } catch (e) {}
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
  /* v14.56 · al terminar cada transición de la casa (la vuelta
     del swipe), la ley re-mide con la casa ya quieta. */
  try {
    document.addEventListener('transitionend', function () {
      setTimeout(function () { try { leyes(); } catch (e) {} }, 60);
    }, true);
  } catch (e) {}
  try {
    if (window.visualViewport) {
      window.visualViewport.addEventListener('resize', function () { try { leyes(); } catch (e) {} });
    }
  } catch (e) {}

  /* los vigías: solo cuando la casa cambia de verdad */
  try {
    var ro = new ResizeObserver(function () { try { alianza(); fechaCap(); } catch (e) {} });
    var instalado = function () {
      var tops = document.querySelectorAll('.home-top');
      for (var k = 0; k < tops.length; k++) {
        var t = tops[k];
        if (!t.__r87ro) { t.__r87ro = 1; ro.observe(t); }
        var f = t.querySelector('.home-date');
        if (f && !f.__r87ro) { f.__r87ro = 1; ro.observe(f); }
        var nm = t.querySelector('.home-fire-num');
        if (nm && !nm.__r87ro) { nm.__r87ro = 1; ro.observe(nm); }
      }
    };
    instalado();
    setInterval(instalado, 2000);   /* las pantallas que montan tarde, también */
    var pend = false;
    var moDom = new MutationObserver(function () {
      if (pend) return;
      pend = true;
      setTimeout(function () { pend = false; try { instalado(); leyes(); } catch (e) {} }, 150);
    });
    moDom.observe(document.body || document.documentElement, { childList: true, subtree: true });
  } catch (e) { /* sin vigías, el latido alcanza */ }

  var latidos = [300, 1200, 3000];
  for (var i = 0; i < latidos.length; i++) {
    (function (t) { setTimeout(function () { try { leyes(); } catch (e) {} }, t); })(latidos[i]);
  }
})();
