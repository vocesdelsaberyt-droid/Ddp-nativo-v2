/* ═══════════════════════════════════════════════════════════════
   FUEGO R106 · LA NOTIFICACIÓN DEL FUEGO (SIMULACIÓN · TEMPORAL)
   ────────────────────────────────────────────────────────────────
   v14.38 — Petición del Director: una opción en FUNCIONES que
   simula LA NOTIFICACIÓN DEL FUEGO: un ejemplo de cómo sumaría el
   fuego ganado a lo largo del día. Es TEMPORAL y fácil de quitar:

   · Para quitarla: borrar _r106/ de assets/web85, su <script> y
     su <link> de index.html, el caso 'simularFuego' de
     casa_bridge.dart y el método 'simularNotifFuego' de
     MainActivity.kt. Nada más la toca.

   La fila vive al final de AJUSTES · FUNCIONES, marcada · TEMPORAL.
   Al tocarla, la casa habla al motor por el canal del telar
   ({t:'simularFuego'}) y el motor arma EL RITUAL COMPLETO (v14.39):
   el punto rojo sangre nace sobre la llama, la casa vuelve a su
   hogar para verlo nacer, y al tocar la gota: la cinemática épica,
   las brasas volando al número y el rodillo de la máquina de
   premios — «así sumaría tu fuego en el día», visto y sentido.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r106) return; // idempotente
  window.__r106 = 1;

  function enviar() {
    try {
      navigator.vibrate && navigator.vibrate(8);
    } catch (e) {}
    try {
      var ch = window.FuegoFlutter;
      if (ch && ch.postMessage) {
        ch.postMessage(JSON.stringify({ t: 'simularFuego' }));
        return;
      }
    } catch (e) {}
    /* sin motor (preview web): se dice en consola */
    try { console.log('[R106] sin motor nativo — simulación no disponible'); } catch (e) {}
  }

  function pintar() {
    /* v14.59 · LA FILA SE RETIRA — su función (el ritual completo
       de la notificación del fuego) vive AHORA en el botón 3 de
       r118 («Simular El Amanecer», con la notificación real Y el
       ritual cinematográfico). Dos filas para lo mismo confundían
       el cajón del desarrollo; el Director pidió CUATRO botones.
       El caso 'simularFuego' del puente queda intacto. */
    return;
    /* v14.51.1 · tras la puerta secreta del taller (r86): en
       producción la simulación no existe para el usuario final. */
    try {
      if (localStorage.getItem('fuego_taller_on') !== '1') return;
    } catch (e) { return; }
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r106="sim"]')) return;
    var row = document.createElement('div');
    row.setAttribute('data-r106', 'sim');
    row.className = 'st-row f-pressable r106-sim';
    row.title = 'TEMPORAL — simulación de la notificación del fuego';
    row.addEventListener('click', enviar);
    row.innerHTML =
      '<span class="st-ico r106-ico"></span>' +
      '<div class="mid">' +
      '<div class="t">Simular el amanecer</div>' +
      '<div class="s">La notificación del día nuevo: el fuego de ayer, noche y foco, sumándose al tuyo</div>' +
      '</div>' +
      '<span class="arrow r106-tag">PRUEBA</span>';
    inner.appendChild(row);
  }

  /* nace ya, y re-afirma en cada latido y cambio del árbol (la
     técnica serena de las leyes veteranas) */
  try { pintar(); } catch (e) {}
  setInterval(function () { try { pintar(); } catch (e) {} }, 2000);
  try {
    new MutationObserver(function () { try { pintar(); } catch (e) {} })
      .observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
