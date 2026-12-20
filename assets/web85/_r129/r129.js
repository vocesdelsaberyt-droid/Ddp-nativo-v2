/* ════════════════════════════════════════════════════════════════
   FUEGO · R129 · v17.8.0 «LA SALIDA QUE EXISTE» — OPERACIÓN RESCATE
   TOTAL (mandato del Director)
   ─────────────────────────────────────────────────────────────────
   LA DENUNCIA (persiste en el teléfono tras v17.7.2):
   «Abro YouTube con pase de 2 min, sale la pantalla "TikTok · 2
   min", y al volver al launcher SIGUE ESA PANTALLA BLOQUEÁNDOLO
   TODO» + «el fuego de Home se desplaza a la derecha».

   LA AUTOPSIA DE LA CURA FALLIDA (r128, v17.7.2):
   r128 intentaba cerrar la hoja de dosis buscando el recibo con
   '.passes .pa-entrega' — pero en el bundle REAL (verificado por
   análisis estructural del chunk r85, offsets 169194-174035) el
   recibo NO es descendiente de .passes: es su HERMANO:
       .f-safe (position:relative)
        ├─ .passes > .passes-inner > (…pa-head, dial, pass-opt,
        │   pa-ritual, .pa-cancel / .passes-cancel «CANCELAR»)
        └─ [x&&j] .pa-entrega  ← EL RECIBO (kicker «TIKTOK»
            hardcoded + «N MIN» + «−cost»)
   El selector de r128 NUNCA matchea → su salida programada JAMÁS
   corrió → la hoja con el recibo (.pa-entrega es
   position:absolute;inset:0;z-index:30 SIN ningún botón) se traga
   TODOS los toques del launcher PARA SIEMPRE. El parche del nombre
   (kicker vestido) sí corría: por eso el día quedó bien pero el
   bloqueo y el nombre del recibo seguían vivos según la build.

   LA CURA (todo en esta ley — el bundle NO se toca):
     1 · LA SALIDA QUE EXISTE: se detecta el recibo de la HOJA
         (cualquier .pa-entrega que NO viva dentro de .flotante-bg
         — el de la carta in-bundle ya sale solo) y a los 2,4 s la
         casa vuelve a Home por SU propio camino: el botón CANCELAR
         real del bundle (.pa-cancel / .passes-cancel, que SÍ son
         descendientes de .passes) y, si no existiera, el deep-link
         __FuegoNav('home') + __fuegoGoHome de respaldo. El toast
         «PASE SIN GASTAR» se calla en la ventana de la salida.
     2 · EL NOMBRE EN EL RECIBO: el kicker del recibo se viste con
         la app REAL (la que la propia hoja enseña en .pa-app) en
         el instante en que el recibo nace — jamás «TIKTOK».
     3 · EL FUEGO CLAVADO YA (no en 2 s): el congelado del ancho
         del número (r125, peor caso «100») sólo se aplicaba al
         montar la casa y cada 2 s — cada re-mount de la home
         (volver de YouTube, reconstruir) dejaba el número SIN
         congelar hasta el próximo latido y la columna re-fluía:
         la llama se desplazaba. Aquí un observador re-clava el
         ancho EN EL MOMENTO en que .home-fire-num nace o su texto
         cambia — la columna del fuego deja de moverse.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r129) return;
  window.__r129 = 1;

  /* ── 1 · LA SALIDA QUE EXISTE ─────────────────────────────────── */

  var salidaPendiente = null;
  var silencioHasta = 0;   /* ventana donde el toast del bundle miente */

  /* ¿El recibo de la HOJA? (no el de la carta in-bundle, que ya
     sale sola a sus 1,7 s por SU propia cuenta). */
  function reciboHoja() {
    try {
      var rs = document.querySelectorAll('.pa-entrega');
      for (var i = 0; i < rs.length; i++) {
        var enCarta = false;
        try { enCarta = !!rs[i].closest('.flotante-bg'); } catch (e0) {}
        if (!enCarta) return rs[i];
      }
    } catch (e) {}
    return null;
  }

  /* La app REAL: la que la propia hoja enseña en .pa-app (primera
     .pa-app no vacía que no sea el demo «TIKTOK» ni el chip «LIBRE»
     — misma fuente de verdad que r128). */
  function nombreReal() {
    try {
      var els = document.querySelectorAll('.passes .pa-app');
      for (var i = 0; i < els.length; i++) {
        var t = (els[i].textContent || '').trim();
        if (!t) continue;
        if (t === 'TIKTOK') continue;
        if (t.indexOf('LIBRE') >= 0) continue;
        return t;
      }
    } catch (e) {}
    return '';
  }

  function vestirKicker(entrega) {
    try {
      if (!entrega) return;
      var k = entrega.querySelector('.pa-entrega-kicker');
      if (!k) return;
      var t = (k.textContent || '').trim();
      if (t === 'TIKTOK') {
        /* el nombre real si existe; si no, neutro honesto — JAMÁS
           el nombre de otra aplicación. */
        k.textContent = nombreReal() || 'EL PASE';
      }
    } catch (e) {}
  }

  function programarSalida() {
    if (salidaPendiente) return;
    salidaPendiente = setTimeout(function () {
      salidaPendiente = null;
      try {
        /* ¿sigue viva la hoja con su recibo? (el usuario pudo
           salir solo — o Dart ya devolvió la casa a su hogar) */
        if (!reciboHoja()) return;
        /* El CANCELAR del bundle, sus DOS pieles (ambas dentro de
           .passes — verificadas en el chunk): .pa-cancel (fase
           holding, emite el toast mentiroso) y .passes-cancel
           (fase idle, sale limpio). Ambas llaman nav('home'). */
        var btn = document.querySelector('.passes .pa-cancel') ||
            document.querySelector('.passes .passes-cancel');
        if (btn) {
          silencioHasta = Date.now() + 1600;
          btn.click();
          return;
        }
        /* Respaldo: si el bundle cambiara sus pieles, el deep-link
           del telar + la cadena real de botones de la casa. */
        silencioHasta = Date.now() + 1600;
        var f1 = null;
        try { f1 = window.__FuegoNav ? window.__FuegoNav('home') : null; } catch (e1) {}
        if (f1 !== 'ok') {
          try { if (window.__fuegoGoHome) window.__fuegoGoHome(); } catch (e2) {}
        }
      } catch (e) {}
    }, 2400);
  }

  /* El toast «PASE SIN GASTAR» miente (el pase SÍ corrió en el
     motor): se calla dentro de la ventana de la salida. */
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

  /* ── 3 · EL FUEGO CLAVADO YA ──────────────────────────────────── */
  /* Mismo contrato que r125 (peor caso «100», clon medido con los
     estilos reales), pero aplicado EN EL MOMENTO del cambio — no
     dentro del interval de 2 s. Cubre: re-mount de la home (volver
     de una app enemiga, reconstrucciones de React) y cambios del
     propio texto del número. El reloj (.home-clock-col) también se
     re-clava al nacer — el interval de r125 sigue siendo el fondo. */
  function congelarNumeroAhora() {
    try {
      var tops = document.querySelectorAll('.home-wrap .home-top');
      for (var k = 0; k < tops.length; k++) {
        var top = tops[k];
        /* el número del fuego */
        var num = top.querySelector('.home-fire-num');
        if (num && !num.__r125w) {
          var n = num.querySelector('.n');
          if (n) {
            var clon = num.cloneNode(true);
            clon.style.cssText =
              'position:absolute;left:-9999px;top:-9999px;' +
              'visibility:hidden;pointer-events:none;white-space:nowrap;' +
              'width:auto!important;';
            var nClon = clon.querySelector('.n');
            if (nClon) nClon.textContent = '100';
            (document.body || document.documentElement).appendChild(clon);
            var w = Math.ceil(clon.getBoundingClientRect().width) + 2;
            clon.remove();
            if (w >= 24) {
              num.__r125w = w;
              num.style.width = w + 'px';
              num.style.flex = '0 0 auto';
              try { num.style.justifyContent = 'center'; } catch (e) {}
            }
          }
        }
        /* la columna del reloj (peor caso «00:00», tabular) */
        var col = top.querySelector('.home-clock-col');
        var clock = top.querySelector('.home-clock');
        if (col && clock && !col.__r125w) {
          var cs;
          try { cs = getComputedStyle(clock); } catch (e1) { cs = null; }
          if (cs) {
            var fs = parseFloat(cs.fontSize || '0');
            if (fs > 20) {
              var p = document.createElement('span');
              p.style.cssText =
                'position:absolute;left:-9999px;top:-9999px;' +
                'visibility:hidden;pointer-events:none;white-space:nowrap;' +
                'font-family:' + cs.fontFamily + ';font-size:' + cs.fontSize +
                ';font-weight:' + cs.fontWeight + ';letter-spacing:' +
                cs.letterSpacing + ';font-variant-numeric:tabular-nums;';
              p.textContent = '00:00';
              (document.body || document.documentElement).appendChild(p);
              var wc = Math.ceil(p.getBoundingClientRect().width);
              p.remove();
              if (wc >= 40) {
                col.__r125w = wc;
                col.style.width = wc + 'px';
                col.style.flex = '0 0 auto';
              }
            }
          }
        }
      }
    } catch (e) {}
  }

  /* ── EL LATIDO: un observador, barato, sin bucles por frame ──── */
  var pend = null;
  function latido() {
    congelarNumeroAhora();
    var entrega = reciboHoja();
    if (entrega) {
      vestirKicker(entrega);
      programarSalida();
    }
    callarMentira();
  }

  try {
    var ojo = new MutationObserver(function () {
      if (pend) return;
      pend = setTimeout(function () { pend = null; latido(); }, 90);
    });
    var arrancar = function () {
      try {
        if (!document.body) return false;
        ojo.observe(document.body, { childList: true, subtree: true, characterData: true });
        return true;
      } catch (e) { return false; }
    };
    if (!arrancar()) {
      var reintentos = 0;
      var lat = setInterval(function () {
        if (arrancar() || ++reintentos > 40) { clearInterval(lat); latido(); }
      }, 250);
    }
    /* los primeros latidos: la casa puede montar tarde */
    var beats = [60, 300, 900, 2000, 4000];
    for (var i = 0; i < beats.length; i++) {
      (function (t) { setTimeout(latido, t); })(beats[i]);
    }
  } catch (e) {}

  /* La salida también se reintenta al volver a la casa (el WebView
     pudo congelarse con el recibo arriba y el temporizador de la
     salida murió con él): al ser visible otra vez, si la hoja sigue
     viva con su recibo, se sale YA — sin esperar a nadie. */
  try {
    document.addEventListener('visibilitychange', function () {
      try {
        if (document.visibilityState === 'visible' && reciboHoja()) {
          programarSalida();
          latido();
        }
      } catch (e) {}
    });
  } catch (e) {}
})();
