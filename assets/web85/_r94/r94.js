/* ════════════════════════════════════════════════════════════════
   FUEGO R94 · EL VELO DE VERDAD
   ────────────────────────────────────────────────────────────────
   v14.10 — La orden del Director: «quiero que te asegures de que
   entre escoger atardecer y el velo negro, que funcione ambas».

   LA CAUSA: la elección (atardecer | negro) vivía atrapada en el
   web — solo la previsualización de Ajustes la obedecía. El velo
   REAL (el que cae sobre la app en el último minuto del pase) es
   NATIVO y nadie le contaba la elección: pintaba siempre el mismo
   cielo.

   LA LEY: cada vez que la casa elige, la elección viaja al
   localStorage COMPARTIDO (fuego.velo — la casa y la carta flotante
   viven el mismo origen 127.0.0.1). La carta, al nacer, la siembra
   en el disco del guardián (FuegoPrefs · velo_style) y el
   AtardecerOverlay la lee al vestir cada velo: las DOS pieles
   funcionan de verdad — el cielo pintado a mano o LA NOCHE SECA.

   v14.11 — La orden del Director: «quita ese texto de abajo que
   dice que ya no es decoración. Eso es totalmente innecesario,
   no aporta nada». La nota de Ajustes se retira — la ley queda
   solo con su trabajo silencioso de siembra.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r94) return; // idempotente
  window.__r94 = 1;

  var K = 'fuego_preview_state_r39';   /* el estado de la casa */
  var VELO = 'fuego.velo';             /* el canal compartido con la carta */

  function estado() {
    try { return JSON.parse(localStorage.getItem(K) || 'null'); } catch (e) { return null; }
  }

  function estilo() {
    var st = estado();
    return st && st.fadeStyle === 'negro' ? 'negro' : 'atardecer';
  }

  /* ── LA SIEMBRA: estado → canal compartido ─────────────────── */
  function sembrar() {
    var v = estilo();
    try {
      if (localStorage.getItem(VELO) !== v) {
        localStorage.setItem(VELO, v);
      }
    } catch (e) {}
  }

  /* al nacer la ley, la primera siembra */
  sembrar();

  /* y en cada persistencia de la casa (encadenado tras el telar) */
  try {
    var _set = Storage.prototype.setItem;
    Storage.prototype.setItem = function (k, v) {
      _set.call(this, k, v);
      if (k === K) { try { sembrar(); } catch (e) {} }
    };
  } catch (e) {}

  /* un latido holgado de respaldo: la elección nunca se pierde
     aunque la casa cargue su estado por otra vía.
     v14.26 · EN REPOSO: la casa invisible (suspendida por la Liga)
     no siembra — la semilla ya vive en el disco compartido. */
  setInterval(function () {
    if (!document.hidden) { try { sembrar(); } catch (e) {} }
  }, 4000);
})();
