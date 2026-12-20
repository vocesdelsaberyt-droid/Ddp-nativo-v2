/* ═══════════════════════════════════════════════════════════════
   FUEGO R97 · LA PLACA
   ────────────────────────────────────────────────────────────────
   v14.10.2 — Nació de una pregunta del Director: «¿Qué ha
   pasado?». El móvil corría una casa vieja y nadie podía verlo:
   ninguna pantalla decía su versión. La placa lo cura para
   siempre: al final de AJUSTES, una línea hairline dice LA
   VERDAD — qué versión vive en el móvil. Si la placa dice
   v14.10.2, la casa nueva está viva; si no la ves, la actualización
   no llegó.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r97) return; // idempotente
  window.__r97 = 1;

  var VERSION = 'v14.62.0';
  var APODO = 'LA FUSIÓN PERFECTA';

  function pintar() {
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r97="placa"]')) return;
    var p = document.createElement('div');
    p.setAttribute('data-r97', 'placa');
    p.className = 'r97-placa';
    p.textContent = 'FUEGO · ' + VERSION + ' · ' + APODO;
    inner.appendChild(p);
  }

  /* nace ya, y re-afirma en cada latido y cada cambio del árbol —
     la misma técnica serena de las leyes veteranas (r95/r96) */
  try { pintar(); } catch (e) {}
  setInterval(function () { try { pintar(); } catch (e) {} }, 2000);
  try {
    new MutationObserver(function () { try { pintar(); } catch (e) {} })
      .observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
