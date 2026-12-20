/* ════════════════════════════════════════════════════════════════
   FUEGO R92 · LAS SUB-PANTALLAS DE AJUSTES, A PANTALLA COMPLETA
   ────────────────────────────────────────────────────────────────
   v14.9.0 — La orden del Director: «arregla que haya márgenes en
   las páginas que no deben haberlo». Las tres sub-pantallas que
   nacen de AJUSTES — EL MURO · LAS CUATRO · LOS HORARIOS — vestían
   la cabecera del cajón (dr-head · «Volver a Ajustes») pero seguían
   naciendo DEBAJO del aire del cielo (el padding de 34px de la
   r89): la costura que la r91 mató en el cajón y los ajustes
   seguía viva aquí, justo al lado.

   LA LEY NUEVA: las sub-pantallas de ajustes (cualquier f-safe sin
   clase propia cuya primera pantalla ES un dr-head) nacen en el
   borde mismo del cristal — y=0, a sangre completa, como el cajón
   y los ajustes desde la r91. Su fondo sube hasta arriba y su
   cabecera respira el cielo como aire INTERNO (calc(--fuego-sat +
   18px)), adaptable a la barra OCULTA SIEMPRE de la r90.

   El resto de la casa (la liga, el monje, la forja, el peaje, la
   búsqueda…) sigue naciendo bajo su cielo, tal cual. Solo las
   hijas de AJUSTES cambian.

   Idempotente, sin bucles: un marcador data- en el contenedor
   (ningún vigía lo escucha) y las leyes del CSS hacen el resto.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r92) return; // idempotente
  window.__r92 = 1;

  /* ── ¿LAS HIJAS? La pantalla viva del contenedor ─────────────────
     Un f-safe SIN clase propia (ni dr2 ni qs2) cuya pantalla ES un
     dr-head: las sub-páginas de AJUSTES (EL MURO · LAS CUATRO · LOS
     HORARIOS). El cajón (.f-safe.dr2) queda fuera: la r91 ya lo
     viste — y nadie más cuenta. */
  function hijas(cont) {
    try {
      var fs = cont.querySelectorAll(':scope > .f-safe');
      for (var i = 0; i < fs.length; i++) {
        var el = fs[i];
        if (el.classList.contains('dr2')) continue;
        if (el.classList.contains('qs2')) continue;
        if (el.querySelector(':scope > .dr-head')) return true;
      }
    } catch (e) {}
    return false;
  }

  /* ── LA LEY: marcar el contenedor cuando LAS HIJAS respiran ────── */
  function ley() {
    try {
      var cont = document.querySelector('.f-anim-fade-up');
      if (!cont) return;
      var quiero = hijas(cont) ? '1' : '';
      if (quiero !== (cont.getAttribute('data-r92') || '')) {
        if (quiero) cont.setAttribute('data-r92', '1');
        else cont.removeAttribute('data-r92');
      }
    } catch (e) { /* nunca en el camino */ }
  }

  /* ── EL VIGÍA (el idioma de la casa) ─────────────────────────────
     El mismo sereno de la r91: observador del árbol + latido
     holgado (700 ms — la casa va fluida) + retries de arranque. */
  var mo = null;
  try {
    mo = new MutationObserver(function () { ley(); });
    mo.observe(document.documentElement,
      { childList: true, subtree: true });
  } catch (e) {}
  ley();
  [60, 160, 420, 1200, 2600].forEach(function (t) {
    setTimeout(function () {
      try {
        if (mo) mo.observe(document.body || document.documentElement,
          { childList: true, subtree: true });
        ley();
      } catch (e) {}
    }, t);
  });
  setInterval(function () { ley(); }, 700);
})();
