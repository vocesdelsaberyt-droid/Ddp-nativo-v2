/* ═══════════════════════════════════════════════════════════════
   FUEGO R114 · LA CASA ECONOMIZADA + EL ENCUADRE FIEL — v14.49.0
   ────────────────────────────────────────────────────────────────
   Dos leyes del Director, una sola patched law:

   1 · «OPTIMIZA TODO, ECONOMIZA AL MÁXIMO» — mientras una PÁGINA
      opaca cubre la casa (el cajón .dr2, la búsqueda .qs2, los
      AJUSTES .settings, el editor de foto .photo-editor, LA OFERTA
      premium .pc-wrap y el diálogo de planes .pr-wrap), la llama
      de la home DESCANSA (4 fps, el gobernador de r86): el 100 %
      del fotograma es de la página. La llama es INVISIBLE bajo
      páginas opacas — pintarla a 30 fps era puro derroche («los
      ajustes van lentos», «el poner la foto va lento», «la
      pantalla de premium va lenta»).

   2 · «EL ENCUADRE, COMO EL USUARIO LO RECORTÓ» — la causa raíz de
      «no está como lo has puesto en la preview · márgenes en negro
      · se hace más zoom del que se ha puesto»: el ESCENARIO de
      AJUSTES (st-photo-stage) recortaba con un marco 4:3 FIJO
      mientras la ventana REAL de la home respira con su estilo
      (grande · margenes · polaroid) — y el clamp del bundle usa
      4/3 ahí: la preview MENTÍA. HOY:
      (a) la home ESCRIBE su verdad (el aspect real de su ventana,
          medido en vivo) en r114.verdad;
      (b) el escenario la VISTE: mismo aspect, margen escalado,
          foto y transform clampados a la ventana REAL;
      (c) tras guardar una foto, la home re-afirma SU transform con
          el clamp CORRECTO (aspect nuevo + ventana real): ni un
          márgen negro, ni el zoom mentiroso — la ley de sangre
          fría de r102 ya no tiene nada que «corregir» (ella
          cubría a ciegas: centro + cover = el zoom robado).

   Cero bucles caros: vigías aplazados como la casa manda.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r114) return; // idempotente
  window.__r114 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';
  var VERDAD_KEY = 'r114.verdad';

  function ls() {
    try { return JSON.parse(localStorage.getItem(STATE_KEY) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function verdad() {
    try { return JSON.parse(localStorage.getItem(VERDAD_KEY) || 'null'); }
    catch (e) { return null; }
  }

  /* ── 1 · LA ECONOMÍA — la llama duerme bajo páginas opacas ── */
  (function () {
    var mia = false;
    function viva(el) {
      try {
        var r = el.getBoundingClientRect();
        return r.height > 40 && r.width > 40;
      } catch (e) { return false; }
    }
    function paginaCubre() {
      try {
        var els = document.querySelectorAll(
          '.photo-editor, .dr2, .qs2, .f-safe.settings, .settings, .pc-wrap, .pr-wrap');
        for (var i = 0; i < els.length; i++) {
          if (viva(els[i])) return true;
        }
      } catch (e) {}
      return false;
    }
    function tick() {
      try {
        var cubre = paginaCubre();
        if (cubre && !window.__fuegoSuspend) {
          window.__fuegoSuspend = 1; mia = true;
        } else if (!cubre && mia) {
          window.__fuegoSuspend = 0; mia = false;
        }
      } catch (e) {}
    }
    setInterval(tick, 400);
    var pend = false;
    try {
      new MutationObserver(function () {
        if (pend) return;
        pend = true;
        setTimeout(function () { pend = false; tick(); }, 60);
      }).observe(document.documentElement, { childList: true, subtree: true });
    } catch (e) {}
    tick();
  })();

  /* ── 2 · EL ENCUADRE FIEL — RETIRADO EN v14.52 ─────────────
     La verdad del encuadre vive ahora en el bundle (peFR): la
     sonda mide la ventana real y viste home, editor y espejo con
     UNA matemática. Vestirla desde aquí (DOM sobre React) hacía
     que el marco pelease con el dedo. Sin cinturón: ley única. */
})();
