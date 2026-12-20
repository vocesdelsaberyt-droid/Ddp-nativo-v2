/* ════════════════════════════════════════════════════════════════
   FUEGO R108 · EL PASE LIMPIO Y LA CALMA — v14.43.0
   ────────────────────────────────────────────────────────────────
   Dos órdenes del Director, una sola ley:

   1 · EL PASE NORMAL LIMPIO — «quita los textos pequeños bajo la
      medida ("cambia la opción", "el aliento sale de nuevo") y así
      sube el botón cancelar, que está tapado por los bordes».
      La ley de la dosis (TOCA OTRA DOSIS PARA CAMBIARLA · EL
      ALIENTO NACE DE NUEVO) calla para siempre y el CANCELAR sube
      a respirar donde el dedo lo alcanza.

   2 · LA CALMA AL VOLVER — la home no re-anima su nacimiento
      cuando el Director vuelve de una sub-pantalla (LAS CUATRO,
      EL MURO, AJUSTES…): la casa ya estaba vestida; volver no es
      nacer. Un aire de calma (700 ms) apaga las animaciones de
      entrada del reencuentro.

   v14.43 · LA FRASE SALE DE LA BÚSQUEDA — orden nueva del
   Director: «has puesto que la frase se vea en la búsqueda rápida,
   lo cual no quiero». La frase YA NO vive dentro de la búsqueda:
   en la home descansa tras su velo (su canon) y en el tour se
   revela en SU paso (la casa dueña lo ordena desde el nativo).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r108) return; // idempotente
  window.__r108 = 1;

  /* ── 3 · LA CALMA AL VOLVER ────────────────────────────────────
     Cuando la casa vuelve a su home desde una sub-pantalla, un
     aire de calma apaga las animaciones de entrada: volver no es
     nacer. Se detecta el intercambio de pantallas del contenedor
     (.f-safe hijas) y se vela el reencuentro. */
  var calmaTimer = null;
  function velarReencuentro() {
    try {
      var root = document.documentElement;
      root.classList.add('r108-calma');
      if (calmaTimer) clearTimeout(calmaTimer);
      calmaTimer = setTimeout(function () {
        try { root.classList.remove('r108-calma'); } catch (e) {}
      }, 700);
    } catch (e) {}
  }

  /* v14.43 · la frase YA NO vive en la búsqueda (orden del
     Director): el vigía sólo barre cualquier resto viejo que
     pudiera quedar montado de una casa anterior. */
  function paso() {
    try {
      var restos = document.querySelectorAll('[data-r108="frase"]');
      for (var i = 0; i < restos.length; i++) restos[i].remove();
    } catch (e) {}
  }

  /* el vigía sereno de las leyes veteranas */
  try { paso(); } catch (e) {}
  setInterval(function () { try { paso(); } catch (e) {} }, 700);

  /* el ojo del reencuentro: cuando una pantalla del contenedor se
     va y la home nace, la calma vela */
  try {
    var ultimaPantalla = '';
    var ojo = new MutationObserver(function () {
      setTimeout(function () {
        try {
          var cont = document.querySelector('.f-stack, .app, #__next, body > div');
          var home = document.querySelector('.home-wrap');
          var ahora = home ? 'home' : 'otra';
          if (ultimaPantalla === 'otra' && ahora === 'home') {
            velarReencuentro();
          }
          ultimaPantalla = ahora;
        } catch (e) {}
      }, 40);
    });
    ojo.observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
