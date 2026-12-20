/* ════════════════════════════════════════════════════════════════
   FUEGO R91 · LOS DOS A PANTALLA COMPLETA
   ────────────────────────────────────────────────────────────────
   v14.8.0 — La orden del Director: «el cajón y los ajustes se
   reproducen a PANTALLA COMPLETA ARRIBA». Hasta ahora ambas
   pantallas nacían DEBAJO del aire del cielo (padding de 34px del
   contenedor, la ley r89): una franja plana encima que no era la
   pantalla — con atmósfera o tema degradado se veía la costura.

   LA LEY NUEVA: el cajón (dr2) y los ajustes (settings) nacen en
   el borde mismo del cristal — y=0, a sangre completa, como la
   home. Su fondo, su atmósfera y su color SUBEN HASTA ARRIBA: la
   barra del sistema (wifi, hora, batería) flota SOBRE la pantalla
   de verdad. Las cabeceras (APPS · AJUSTES) reciben el cielo como
   aire INTERNO: el título y el volver siguen naciendo bajo los
   iconos del sistema — nunca debajo de ellos. Y cuando el Director
   tiene la barra OCULTA SIEMPRE (la r90), el aire interno baja a
   cero solo (--fuego-sat viaja a 0): la pantalla se adapta.

   El resto de la casa (la liga, el monje, la forja, el peaje…)
   sigue naciendo bajo su cielo, tal cual la r89 lo manda. Solo
   LOS DOS cambian — nada más se toca.

   Idempotente, sin bucles: un marcador data- en el contenedor
   (ningún vigía lo escucha) y las leyes del CSS hacen el resto.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r91) return; // idempotente
  window.__r91 = 1;

  /* ── ¿LOS DOS? La pantalla viva del contenedor ──────────────────
     El cajón vive en .f-safe.dr2 (la pantalla ES el safe); los
     ajustes, en .f-safe > .settings. Nada más cuenta. */
  function vivos(cont) {
    try {
      if (cont.querySelector(':scope > .f-safe.dr2')) return true;
      if (cont.querySelector(':scope > .f-safe > .settings')) return true;
    } catch (e) {}
    return false;
  }

  /* ── LA LEY: marcar el contenedor cuando LOS DOS respiran ─────── */
  function ley() {
    try {
      var cont = document.querySelector('.f-anim-fade-up');
      if (!cont) return;
      var quiero = vivos(cont) ? '1' : '';
      if (quiero !== (cont.getAttribute('data-r91') || '')) {
        if (quiero) cont.setAttribute('data-r91', '1');
        else cont.removeAttribute('data-r91');
      }
    } catch (e) { /* nunca en el camino */ }
  }

  /* ── EL VIGÍA DE LA CASA (el idioma de siempre) ─────────────────
     React remonta pantallas donde no se le espera: un observador
     sereno del body entero MÁS el latido de la casa (380 ms, un
     querySelector y un toggle: nada) MÁS los retries de arranque. */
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
  setInterval(function () { ley(); }, 380);
})();
