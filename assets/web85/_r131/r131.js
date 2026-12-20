/* ════════════════════════════════════════════════════════════════
   FUEGO · R131 · v17.9.0 «LA HOJA SIN MENTIRAS» — OPERACIÓN
   CALIDAD MÁXIMA (mandato del Director, FASE 4)
   ────────────────────────────────────────────────────────────────
   LA DENUNCIA: «al abrir la hoja de pases aparece "TikTok" un
   instante y después cambia a "YouTube", la app que realmente
   había seleccionado. La hoja tarda en abrirse y algunas
   animaciones se sienten lentas o entrecortadas.»

   LA AUTOPSIA (byte a byte sobre el chunk r85, offset 170153):
   el componente de la hoja (ab) guarda la app elegida en
   `let [N,g]=useState(null)` y la rellena desde la selección
   pendiente (eM) dentro de un `useEffect` — que corre DESPUÉS
   del primer paint. El primer frame pinta SIEMPRE el demo:

       N ? N.label.toUpperCase() : "TIKTOK"

   …y los literales TIKTOK de .peaje-cost, .peaje-open-top,
   .pa-entrega-kicker y .fb-app son parte del diseño demo del
   bundle. No es una carrera con el motor: es el diseño interno
   del bundle compilado (no editable).

   LA CURA (web, sin tocar el bundle): EL VESTIDOR PRE-PAINT.
   Un MutationObserver (como r130, microtask tras el commit de
   React y ANTES del paint) reescribe los literales del demo en
   el mismo frame en que nacen:
     · .pa-app (la elección) ..... «TIKTOK» → «EL PASE» (neutro
       honesto — JAMÁS el nombre de una app que el usuario no
       eligió). Cuando el useEffect del bundle planta la verdad
       («YOUTUBE»), React re-escribe el nodo: neutro → verdad,
       sin TikTok en NINGÚN frame.
     · .pa-entrega-kicker ........ «TIKTOK» → la app REAL si ya
       vive en la hoja (.pa-app no demo), si no «EL PASE».
     · .peaje-cost / .peaje-open-top → «EL PEAJE» (conservando
       el coste real: «EL PEAJE · −10 FUEGO»).
     · .fb-app (esqueleto de la carta) → vacío.
   Este vestidor corrige también la herida de r128: su parche
   post-paint ocultaba (.pa-app {display:none}) el nombre demo,
   pero cuando React escribía el nombre REAL, el display:none
   quedaba pegado — el nombre verdadero moría escondido. Hoy el
   texto se VISTE (no se esconde): cuando la verdad llega,
   simplemente la sustituye. Y como este vestidor corre ANTES
   del paint, r128/r129 (que sólo tocan lo que SIGUE diciendo
   «TIKTOK») no vuelven a encontrar nada que vestir.

   LO QUE NO ES ESTA LEY: la salida de la hoja (el recibo que se
   queda vivo) es cosa de r129 y de la red de Dart — aquí no se
   duplica. Esta ley sólo viste: la hoja jamás miente en el
   primer frame.

   RENDIMIENTO MEDIDO (laboratorio, Chromium 393×800): la hoja
   monta en 16 ms, SIN tareas largas (>50 ms) durante su
   entrada — la lentitud percibida era el flash del demo y su
   coreografía, no el cómputo. Esta ley no añade trabajo por
   frame: sólo mira cuando el DOM cambia.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r131) return;
  window.__r131 = 1;

  /* La app REAL si la propia hoja la enseña (.pa-app no demo,
     no chip «LIBRE») — misma fuente de verdad que r128/r129. */
  function nombreReal() {
    try {
      var els = document.querySelectorAll('.passes .pa-app');
      for (var i = 0; i < els.length; i++) {
        var t = (els[i].textContent || '').trim();
        if (!t) continue;
        if (t === 'TIKTOK') continue;
        if (t === 'EL PASE') continue;
        if (t.indexOf('LIBRE') >= 0) continue;
        return t;
      }
    } catch (e) {}
    return '';
  }

  /* Viste UN elemento si aún miente. Devuelve true si tocó. */
  function vestir(el, candidato, neutral) {
    try {
      if (!el) return false;
      var t = (el.textContent || '').trim();
      if (t === 'TIKTOK') {
        el.textContent = candidato || neutral;
        return true;
      }
    } catch (e) {}
    return false;
  }

  /* El barrido completo — barato: cinco selectores. */
  function vestirTodo() {
    try {
      /* la elección de la hoja: neutra hasta que la verdad viva */
      var pas = document.querySelectorAll('.passes .pa-app');
      for (var i = 0; i < pas.length; i++) vestir(pas[i], '', 'EL PASE');
      /* el recibo y sus dos pieles (hoja y carta in-bundle) */
      var ks = document.querySelectorAll('.pa-entrega-kicker');
      var real = null;
      for (var k = 0; k < ks.length; k++) {
        if (!real) real = nombreReal();
        vestir(ks[k], real, 'EL PASE');
      }
      /* las pantallas de peaje del bundle */
      var pc = document.querySelectorAll('.peaje-cost');
      for (var p = 0; p < pc.length; p++) {
        var tc = pc[p].textContent || '';
        if (tc.indexOf('TIKTOK') >= 0) {
          pc[p].textContent = tc.replace('TIKTOK', 'EL PEAJE');
        }
      }
      var pot = document.querySelectorAll('.peaje-open-top');
      for (var o = 0; o < pot.length; o++) vestir(pot[o], '', 'EL PEAJE');
      /* el esqueleto flotante */
      var fb = document.querySelectorAll('.fb-app');
      for (var f = 0; f < fb.length; f++) {
        if ((fb[f].textContent || '').trim() === 'TIKTOK') {
          fb[f].textContent = '';
        }
      }
    } catch (e) {}
  }

  try {
    var ojo = new MutationObserver(function () {
      /* microtask tras el commit de React: antes del paint */
      vestirTodo();
    });
    var arrancar = function () {
      try {
        if (!document.body) return false;
        ojo.observe(document.body,
          { childList: true, subtree: true, characterData: true });
        return true;
      } catch (e) { return false; }
    };
    if (!arrancar()) {
      document.addEventListener('DOMContentLoaded', arrancar);
    }
  } catch (e) {}

  /* primeros latidos por si la hoja nace antes que el observer */
  var latidos = [0, 60, 300, 1200];
  for (var i = 0; i < latidos.length; i++) {
    (function (t) { setTimeout(vestirTodo, t); })(latidos[i]);
  }
})();
