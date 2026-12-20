/* ════════════════════════════════════════════════════════════════
   FUEGO · R128 · v17.7.2 «EL CIERRE DEL PASE» — OPERACIÓN CIERRE
   DEFINITIVO (mandato del Director)
   ─────────────────────────────────────────────────────────────────
   LA DENUNCIA (prueba física del Director en su teléfono):
   «Abro una app restringida (YouTube) con pase de 2 min, sale una
   pantalla que dice "TikTok — 2 min", y al volver al launcher esa
   pantalla sigue ahí BLOQUEÁNDOLO TODO.»

   LA AUTOPSIA (forense sobre el bundle real, sin tocarlo):
   P0-A · LA HOJA QUE NUNCA VOLVÍA. En la hoja de dosis (vista
         "passes", componente ab del bundle r85), al conceder el
         pase el bundle ejecuta:
             eq(N.pkg) || (toast, nav('home'))
         …si la app SÍ abre (eq==true), NADIE llama nav('home'):
         la hoja con su recibo queda viva PARA SIEMPRE sobre la
         casa. El launcher ES esa hoja al volver: bloqueado.
   P0-B · SIETE LITERALES «TIKTOK». El recibo de la hoja
         (pa-entrega-kicker ×2), el nombre de la app (pa-app), las
         pantallas de peaje (peaje-cost, peaje-open-top), el
         esqueleto flotante (fb-app) y el kicker de la carta
         in-bundle (fl-kicker) muestran «TIKTOK» HARDCODEADO —
         el nombre demo del diseño, nunca la app real.
   P1   · EL DÍA QUE ENCOGÍA. El día (.home-date) medía su texto
         contra una cota GLOBAL (window.__r87fechaCap = el ancho
         de la columna del reloj) y encogía su fuente para caber:
         cada texto distinto (cada día) y cada re-medida cambiaba
         su tamaño — el día «se movía».

   LA CURA (todo en esta ley — el bundle NO se toca):
     1 · LA SALIDA HONESTA: cuando aparece el recibo (pa-entrega)
         de la hoja de dosis, la casa vuelve sola a Home 2,4 s
         después (lo que la hoja ya hace si la app NO abre) — por
         el camino PROPIO del bundle (el botón CANCELAR), y se
         calla el toast mentiroso «PASE SIN GASTAR» (el pase SÍ se
         gastó: el fuego ya corrió en el motor).
     2 · EL NOMBRE DE VERDAD: el recibo dice la app REAL (la que
         la propia hoja muestra en .pa-app); los «TIKTOK» restantes
         se visten con nombres neutros honestos («EL PASE», «EL
         PEAJE», «LA TENTACIÓN») — jamás el nombre de una app que
         el usuario no eligió.
     3 · EL DÍA ANCLADO: la cota global queda sellada como
         ilimitada (getter que siempre devuelve ∞): el encaje
         nunca vuelve a dispararse, el día conserva SU tamaño
         (el del diseño o el que el usuario eligió), su peso, su
         alineación y su altura de línea — anclado para siempre.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r128) return;
  window.__r128 = 1;

  /* ── 3 · EL DÍA ANCLADO ──────────────────────────────────────── */
  try {
    /* La cota del encaje, sellada a fondo ilimitado: eJ la lee con
       `window.__r87fechaCap = window.__r87fechaCap || clientWidth`
       y su ResizeObserver la re-escribe con el ancho real — el
       getter devuelve SIEMPRE ∞ (las escrituras caen en el vacío):
       r>t jamás, encogimiento jamás, tamaño de SIEMPRE. */
    Object.defineProperty(window, '__r87fechaCap', {
      configurable: true,
      get: function () { return 999999; },
      set: function () { }
    });
  } catch (e) {}

  /* Caja del día quieta: altura de línea fija y una sola línea —
     el texto cambia (es un día distinto), su caja no baila. */
  try {
    var cssDia = document.createElement('style');
    cssDia.id = 'r128-dia-anclado';
    cssDia.textContent =
      '.home-wrap .home-date{line-height:1.32!important}' +
      '.home-wrap .home-date.one-line{white-space:nowrap!important}';
    document.head.appendChild(cssDia);
  } catch (e) {}

  /* ── 2 · EL NOMBRE DE VERDAD ──────────────────────────────────── */
  /* La app real está en la propia hoja: .pa-app (la primera) dice
     el objetivo elegido (N.label en mayúsculas). El chip "LIBRE"
     (segunda .pa-app) y el literal TIKTOK no sirven de fuente. */
  function nombreReal() {
    try {
      var els = document.querySelectorAll('.passes .pa-app');
      for (var i = 0; i < els.length; i++) {
        var t = (els[i].textContent || '').trim();
        if (!t) continue;
        if (t === 'TIKTOK') continue;            /* el demo */
        if (t.indexOf('LIBRE') >= 0) continue;   /* el chip del pase */
        return t;                                /* la elegida */
      }
    } catch (e) {}
    return '';
  }

  /* Parchea UN elemento si aún miente. Devuelve true si tocó. */
  function vestir(el, candidato, neutral) {
    try {
      if (!el) return false;
      var t = (el.textContent || '').trim();
      if (t !== 'TIKTOK') return false;
      el.textContent = candidato || neutral;
      return true;
    } catch (e) { return false; }
  }

  function parcharNombres() {
    try {
      var real = nombreReal();
      /* el recibo de la hoja (ab) y el de la carta in-bundle (ag) */
      var k = document.querySelectorAll('.pa-entrega-kicker');
      for (var i = 0; i < k.length; i++) {
        vestir(k[i], real, 'EL PASE');
      }
      /* el nombre de la app en la hoja: sin objetivo elegido no se
         dice NINGÚN nombre (deep-link a «Pases mindful») */
      var pa = document.querySelectorAll('.passes .pa-app');
      for (var j = 0; j < pa.length; j++) {
        var t = (pa[j].textContent || '').trim();
        if (t === 'TIKTOK') { pa[j].style.display = 'none'; }
      }
      /* las pantallas de peaje del bundle: nombre neutro honesto */
      var pc = document.querySelectorAll('.peaje-cost');
      for (var a = 0; a < pc.length; a++) {
        var tc = pc[a].textContent || '';
        if (tc.indexOf('TIKTOK') >= 0) {
          /* conserva el coste real: «TIKTOK · −10 FUEGO» → «EL PEAJE · −10 FUEGO» */
          pc[a].textContent = tc.replace('TIKTOK', 'EL PEAJE');
        }
      }
      var pot = document.querySelectorAll('.peaje-open-top');
      for (var b = 0; b < pot.length; b++) {
        vestir(pot[b], '', 'EL PEAJE');
      }
      /* el esqueleto flotante y el kicker de la carta in-bundle */
      var fb = document.querySelectorAll('.fb-app');
      for (var c = 0; c < fb.length; c++) fb[c].textContent = '';
      var fk = document.querySelectorAll('.fl-kicker');
      for (var d = 0; d < fk.length; d++) {
        vestir(fk[d], real, 'LA TENTACIÓN');
      }
    } catch (e) {}
  }

  /* ── 1 · LA SALIDA HONESTA ────────────────────────────────────── */
  /* Aparece el recibo de la hoja de dosis (dentro de .passes, NO
     el de la carta in-bundle .flotante-bg que ya sale sola) →
     la casa vuelve a Home a los 2,4 s por SU propio camino. */
  var salidaPendiente = null;
  var silencioHasta = 0; /* ventana donde el toast miente */

  function programarSalida(entrega) {
    if (salidaPendiente) return;
    salidaPendiente = setTimeout(function () {
      salidaPendiente = null;
      try {
        /* ¿sigue viva la hoja con su recibo? (el usuario pudo salir ya) */
        if (!document.querySelector('.passes .pa-entrega')) return;
        /* el CANCELAR del bundle tiene DOS pieles: .pa-cancel (fase
           activa — emite el toast mentiroso) y .passes-cancel (fase
           idle, p.ej. sin puerta de respiración — sale limpio).
           Ambas llaman nav('home'). */
        var btn = document.querySelector('.passes .pa-cancel') ||
            document.querySelector('.passes .passes-cancel');
        if (!btn) return;
        /* CANCELAR: el camino PROPIO del bundle — k() limpia la
           dosis, nav('home') vuelve a casa. El toast que emite
           («PASE SIN GASTAR») es mentira: el pase SÍ corrió — se
           calla en la ventana de silencio. */
        silencioHasta = Date.now() + 1600;
        btn.click();
      } catch (e) {}
    }, 2400);
    /* el propio recibo ya no necesita nombre falso */
    try {
      var k = entrega.querySelector('.pa-entrega-kicker');
      if (k) vestir(k, nombreReal(), 'EL PASE');
    } catch (e) {}
  }

  /* El toast mentiroso: se calla (se retira del DOM) si cae dentro
     de la ventana de silencio de la salida programada. */
  function callarMentira() {
    try {
      if (Date.now() > silencioHasta) return;
      var sn = document.querySelectorAll('.f-snackbar');
      for (var i = 0; i < sn.length; i++) {
        var t = (sn[i].textContent || '').trim();
        if (t.indexOf('PASE SIN GASTAR') >= 0) {
          try { sn[i].remove(); } catch (e) { sn[i].style.display = 'none'; }
        }
      }
    } catch (e) {}
  }

  /* ── EL LATIDO: un solo observador, barato, sin bucles ──────── */
  function latido() {
    parcharNombres();
    callarMentira();
    try {
      var entrega = document.querySelector('.passes .pa-entrega');
      if (entrega) programarSalida(entrega);
    } catch (e) {}
  }

  var pend = null;
  try {
    var ojo = new MutationObserver(function () {
      if (pend) return;
      pend = setTimeout(function () { pend = null; latido(); }, 200);
    });
    var arrancar = function () {
      try {
        if (!document.body) return false;
        ojo.observe(document.body, { childList: true, subtree: true });
        return true;
      } catch (e) { return false; }
    };
    if (!arrancar()) {
      var reintentos = 0;
      var lat = setInterval(function () {
        if (arrancar() || ++reintentos > 30) { clearInterval(lat); latido(); }
      }, 300);
    }
    /* los primeros latidos: la casa puede montar tarde */
    var beats = [60, 400, 1200, 3000];
    for (var i = 0; i < beats.length; i++) {
      (function (t) { setTimeout(latido, t); })(beats[i]);
    }
  } catch (e) {}
})();
