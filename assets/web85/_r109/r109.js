/* ════════════════════════════════════════════════════════════════
   FUEGO R109 · EL SOL CON SU AIRE Y LA FOTO FIRME — v14.41.0
   ────────────────────────────────────────────────────────────────
   Dos órdenes del Director, una ley:

   1 · EL SOL CON SU AIRE — «el icono de imagen que has puesto,
      que cuando no hay imagen sale como una montaña con un sol…
      esa circunferencia que está pegada a las montañas queda mal.
      Quiero que lo separes un poco». El gesto vacío de la HOME
      (el anchor-hint del canon) tiene el sol TOCANDO el pico:
      esta ley lo levanta y lo separa — el sol vive con su propio
      aire, arriba a la derecha, sin tocar la montaña jamás.

   2 · LA FOTO FIRME — «cuando pongas una imagen, que no parpadee».
      Tres defensas: (a) el decodificador CALIENTE — la foto se
      pre-decodifica UNA vez al arrancar la casa (new Image): todo
      re-nacimiento de la home la pinta desde memoria, sin flash
      de descarga; (b) la foto JAMÁS se desvanece — ni transitions
      ni animations sobre las imgs del ancla: cuando la home
      re-nace vestida, la foto ya está puesta; (c) la semilla del
      motor JAMÁS pisa la foto de la app (esa ley vive en el telar).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r109) return; // idempotente
  window.__r109 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';

  /* ── 1 · EL SOL CON SU AIRE ───────────────────────────────────
     El anchor-hint del canon: viewBox 0 0 100 75, pico en (70, 22.5),
     sol pegado en (75, 18.75) r6 — la circunferencia TOCA el pico.
     Nuevo sol: (80, 13.5) r5 — 7,5 unidades de aire limpio. */
  function aire() {
    try {
      var soles = document.querySelectorAll('.anchor-hint circle');
      for (var i = 0; i < soles.length; i++) {
        var s = soles[i];
        s.setAttribute('cx', '80');
        s.setAttribute('cy', '13.5');
        s.setAttribute('r', '5');
      }
    } catch (e) {}
  }
  try { aire(); } catch (e) {}
  /* el vigía sereno: el hint nace con la home (y en cada re-nacer) */
  setInterval(function () { try { aire(); } catch (e) {} }, 1200);
  try {
    var ojoHint = new MutationObserver(function () {
      setTimeout(aire, 20);
    });
    ojoHint.observe(document.body, { childList: true, subtree: true });
  } catch (e) {}

  /* ── 2a · EL DECODIFICADOR CALIENTE ─────────────────────────── */
  (function () {
    try {
      var st = JSON.parse(localStorage.getItem(STATE_KEY) || '{}');
      var u = st.photoUrl;
      if (u && /^data:image/.test(String(u))) {
        var im = new Image();
        im.decoding = 'sync';
        im.src = u; /* el navegador la decodifica YA: todo img que
                       nazca después pinta desde memoria */
      }
    } catch (e) {}
  })();

  /* ── 2b · LA FOTO NACE PUESTA ─────────────────────────────────
     Cuando un img del ancla aparece YA decodificado (complete),
     se le marca al vuelo: sin fundidos, sin esperas — la foto
     está o no está, jamás titila. */
  (function () {
    function firme() {
      try {
        var ims = document.querySelectorAll(
          '.anchor-mat img, .anchor-photo img');
        for (var i = 0; i < ims.length; i++) {
          var im = ims[i];
          if (im.complete && im.naturalWidth) {
            im.style.opacity = '1';
            im.style.transition = 'none';
            im.style.animation = 'none';
          }
        }
      } catch (e) {}
    }
    try { firme(); } catch (e) {}
    setInterval(function () { try { firme(); } catch (e) {} }, 900);
    try {
      var ojoFoto = new MutationObserver(function () {
        setTimeout(firme, 16);
      });
      ojoFoto.observe(document.body, { childList: true, subtree: true });
    } catch (e) {}
  })();
})();
