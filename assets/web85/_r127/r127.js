/* ════════════════════════════════════════════════════════════════
   FUEGO · R127 · v17.7 «LA VOZ JUSTA» — OPERACIÓN BLINDAJE TOTAL
   ─────────────────────────────────────────────────────────────────
   La denuncia del Director: al elegir la tipografía SORA en Ajustes,
   (1) el reloj de la Home aparecía MUCHO más grande, (2) el día se
   volvía NEGRITA sin pedirlo, (3) la jerarquía saltaba y el reloj
   desbordaba su columna sobre la insignia del fuego.

   La auditoría forense (mediciones sobre los TTF reales) encontró
   la cadena completa:
     · MÉTRICAS: a igual px, los dígitos de Sora miden cap-height
       73 % (Rajdhani 64,3 % — Roboto 71,1 %) y «00:00» ocupa ~268 px
       vs ~199 px (+35 %): el reloj «crece» SIN cambiar un solo px de
       CSS. La cura óptica: 86 px en Sora = exactamente la altura
       visual de los 88 px de Roboto (86×0,73 ≈ 88×0,711).
     · PESO DEL DÍA: la ley r89 (v13.9) fuerza w500 !important sobre
       .home-date para font-sora/font-sistema — Sora Medium a 14 px
       en MAYÚSCULAS se LEE como negrita. El diseño vigente (r81) es
       w300; la tabla de voces de Flutter (FVoice) dice sora→w300,
       rajdhani→w500. Aquí se reconcilian.
     · CONGELADOS CRUZADOS: r125 clava el ancho de la columna del
       reloj con la fuente ANTERIOR (guard «ya clavada») y las
       cachés del día (fuego.fechaFS, __r87fechaCache, __r87fechaCap)
       NO llevan la voz en la clave — el tamaño aprendido con una
       fuente se aplicaba a la siguiente.
   LA CURA (todo en esta ley — el bundle NO se toca):
     1 · El día de SORA vuelve al peso del diseño (w300) —
         quirúrgico: sistema/rajdhani conservan su peso vigente
         (r89 es decisión documentada del Director).
     2 · Reloj Sora compensado a la paridad visual (86 px).
     3 · AL CAMBIAR LA VOZ: se liberan los congelados de r125 (el
         interval de 2 s de la propia r125 los re-clava con la
         fuente nueva) y se purgan las cachés del día SIN voz (la
         clave nueva — con voz — vive en la piedra del servidor).
     4 · Un observador de la clase de .home-wrap detecta el cambio
         de voz EN VIVO (React no recarga la página).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r127) return;
  window.__r127 = 1;

  /* ── 1+2 · LA PIEL: peso del día por voz + reloj Sora compensado ── */
  try {
    var css = document.createElement('style');
    css.id = 'r127-voz-justa';
    css.textContent =
      /* el día de SORA vuelve al peso del diseño (w300): Sora Medium
         a 14 px en MAYÚSCULAS se LEE como negrita — era la denuncia.
         sistema y rajdhani NO se tocan: su peso actual es decisión
         documentada del Director (r89 «LA FECHA CON PRESENCIA») y
         comportamiento vigente — la cura es quirúrgica. */
      '.home-wrap.font-sora .home-date{font-weight:300!important}' +
      /* el reloj Sora a paridad visual con los 88 px de Roboto
         (cap 73 % vs 71,1 %: 86×0,73 = 62,8 ≈ 88×0,711 = 62,6) */
      '.home-wrap.font-sora .home-clock{font-size:86px!important}';
    document.head.appendChild(css);
  } catch (e) {}

  /* ── la voz viva de .home-wrap (class font-sora|font-rajdani|...) ── */
  function vozViva() {
    try {
      var w = document.querySelector('.home-wrap');
      if (!w) return '';
      var m = (w.className || '').match(/font-(sora|rajdani|sistema)/);
      return m ? m[1] : '';
    } catch (e) { return '' }
  }

  /* ── 3 · PURGA DE CACHÉS CRUZADAS (las de la voz vieja) ────────── */
  function purgarCachesDia() {
    try {
      /* las claves de la piedra del servidor SIN voz (pre-r127) */
      var borrar = [];
      for (var i = 0; i < localStorage.length; i++) {
        var k = localStorage.key(i);
        if (k && k.indexOf('fuego.fechaFS|') === 0 &&
            k.split('|').length === 3 /* sin voz: formato viejo */) {
          borrar.push(k);
        }
      }
      for (var j = 0; j < borrar.length; j++) {
        try { localStorage.removeItem(borrar[j]) } catch (e) {}
      }
      /* los congeladores del bundle (r87): se reinician */
      try { window.__r87fechaCache = {}; } catch (e) {}
      try { window.__r87fechaCap = {}; } catch (e) {}
    } catch (e) {}
  }

  /* ── liberar los congelados de r125 (los re-clava SU interval) ── */
  /* v17.8.0 · SÓLO LA COLUMNA DEL RELOJ: el número del fuego
     (.home-fire-num) usa SIEMPRE BebasNeue (fijado en el CSS r85:
     '.home-fire-num .n{font-family:BebasNeue}') — la voz elegida
     NO cambia su anchura y liberarlo dejaba la columna re-fluyendo
     hasta el próximo latido de r125 (≤2 s): LA LLAMA SE MOVÍA a la
     derecha en cada cambio de voz (mandato §3 — el fuego quieta).
     El reloj SÍ se libera: su anchura depende de la fuente viva. */
  function liberarR125() {
    try {
      var cols = document.querySelectorAll('.home-wrap .home-clock-col');
      for (var i = 0; i < cols.length; i++) {
        cols[i].__r125w = 0;
        cols[i].style.width = '';
      }
    } catch (e) {}
  }

  /* ── 4 · EL CAMBIO DE VOZ EN VIVO: re-clavar con la fuente nueva ── */
  var vozAnterior = vozViva();
  function alCambiarVoz() {
    var ahora = vozViva();
    if (!ahora || ahora === vozAnterior) return;
    vozAnterior = ahora;
    purgarCachesDia();
    liberarR125();
    /* la r125 re-clava sola en su interval de 2 s; una ayudita
       inmediata cuando la fuente vive (para que el reloj NO baile
       ni un instante con el ancho de la voz vieja). */
    try {
      if (document.fonts && document.fonts.ready) {
        document.fonts.ready.then(function () {
          setTimeout(function () {
            try {
              var tops = document.querySelectorAll('.home-wrap .home-top');
              for (var k = 0; k < tops.length; k++) {
                var col = tops[k].querySelector('.home-clock-col');
                var clock = tops[k].querySelector('.home-clock');
                if (!col || !clock || col.__r125w) continue;
                var cs = getComputedStyle(clock);
                var p = document.createElement('span');
                p.style.cssText =
                  'position:absolute;left:-9999px;top:-9999px;' +
                  'visibility:hidden;pointer-events:none;' +
                  'white-space:nowrap;font-family:' + cs.fontFamily +
                  ';font-size:' + cs.fontSize + ';font-weight:' +
                  cs.fontWeight + ';letter-spacing:' + cs.letterSpacing +
                  ';font-variant-numeric:tabular-nums;';
                p.textContent = '00:00';
                (document.body || document.documentElement).appendChild(p);
                var w = Math.ceil(p.getBoundingClientRect().width);
                p.remove();
                if (w >= 40) {
                  col.__r125w = w;
                  col.style.width = w + 'px';
                  col.style.flex = '0 0 auto';
                }
              }
            } catch (e) {}
          }, 250);
        });
      }
    } catch (e) {}
  }

  /* el ojo: la clase de .home-wrap cambia cuando React aplica la voz */
  try {
    var arranque = function () {
      try {
        var w = document.querySelector('.home-wrap');
        if (!w) return false;
        vozAnterior = vozViva();
        var ojo = new MutationObserver(function () { alCambiarVoz(); });
        ojo.observe(w, { attributes: true, attributeFilter: ['class'] });
        return true;
      } catch (e) { return false }
    };
    if (!arranque()) {
      var reintentos = 0;
      var latido = setInterval(function () {
        if (arranque() || ++reintentos > 20) clearInterval(latido);
      }, 500);
      /* las homes que montan tarde también quedan vigiladas (React
         re-crea .home-wrap: el observador del documento re-engancha) */
      try {
        new MutationObserver(function () {
          var w = document.querySelector('.home-wrap');
          if (w && !w.__r127ojo) {
            w.__r127ojo = 1;
            arranque();
          }
        }).observe(document.documentElement,
          { childList: true, subtree: true });
      } catch (e) {}
    }
  } catch (e) {}
})();
