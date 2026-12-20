/* ═══════════════════════════════════════════════════════════════
   FUEGO R113 · LA CASA INVIOLABLE — v14.49.0
   ────────────────────────────────────────────────────────────────
   Dos órdenes del Director, una sola ley:
   1 · «SE ME SELECCIONA EL NÚMERO» — al pulsar el fuego, Android
      abría el menú de selección de texto sobre el número. En la
      casa NADIE selecciona: es un lanzador, no un documento. La
      CSS (r113.css) mata la selección en toda la home; los campos
      de verdad (búsqueda, frases) siguen suyos.
   2 · «SOLO CON DARLE UNA VEZ AL FUEGO SE ABRA LO DEL MONJE» — el
      número bajo la llama también ES el fuego: tocarlo toca la
      llama (el un-toque-al-monje del bundle r85 v14.49). Quien
      apunte al número, entra al monje igual.
   Cero bucles por frame: un solo oyente vivo, como la casa manda.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r113) return; // idempotente
  window.__r113 = 1;

  /* ── EL NÚMERO TAMBIÉN ES EL FUEGO ───────────────────────────
     Tocar .home-fire-num = tocar la llama (el click del flame-box
     ya abre EL MONJE con un solo toque — ley v14.49 del bundle). */
  document.addEventListener('click', function (e) {
    try {
      var t = e.target;
      if (!t || !t.closest) return;
      var enFuego = t.closest('.home-fire-num, .home-flame-box');
      if (!enFuego) return;
      var llama = document.querySelector('.home-flame-box');
      if (!llama || enFuego === llama) return;
      // el número redirige su toque a la llama (un solo corazón).
      llama.click();
    } catch (err) {}
  }, true);

  /* ── EL LARGO TOQUE NO DESPIERTA AL SISTEMA ───────────────────
     Algunos WebView pintan su propio menú de selección al mantener
     la llama: lo matamos en la cuna (nada de copy/paste en casa). */
  document.addEventListener('contextmenu', function (e) {
    try {
      var t = e.target;
      if (!t || !t.closest) return;
      if (t.closest('.home-wrap, .home-flame-box, .home-fire-num')) {
        e.preventDefault();
      }
    } catch (err) {}
  }, true);
})();
