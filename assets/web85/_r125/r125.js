/* ════════════════════════════════════════════════════════════════
   FUEGO R125 · LA CASA QUIETA — v15.0.0 (Release Candidate)
   ────────────────────────────────────────────────────────────────
   La denuncia del Director: «la home recalcula constantemente los
   tamaños y las posiciones — el día especialmente; el contador, la
   hora y la foto se recolocan». La auditoría v15 encontró la
   tormenta completa:

     · El reloj usa dígitos PROPORCIONALES (r87 retiró el tnum
       porque «ensanchaba») → «12:19» y «12:20» miden distinto →
       CADA MINUTO la columna del reloj cambia de ancho → la fecha
       re-encaja (tres escritores de fontSize compitiendo) → la
       alianza de los pies (r87) re-mide → LA LLAMA Y EL NÚMERO
       SE MUEVEN. Ese es el temblor de la home.
     · La columna del fuego es width:auto → el contador 9→10→100
       re-centra la columna, mueve la llama y cambia la frontera
       de la fecha (__r87fechaCap) → el día vuelve a encajar.

   LA CURA — congelar lo que no debe moverse:
     1 · EL RELOJ, ANCHO CONSTANTE: dígitos tabulares (todos del
         mismo ancho — «HH:MM» siempre mide lo mismo) y la columna
         del reloj clavada al ancho del peor caso («00:00»),
         medido con SU MISMA fuente. La hora cambia de texto,
         JAMÁS de ancho ni de posición. El -2.5px de
         letter-spacing se conserva (la estética no se toca).
     2 · LA COLUMNA DEL FUEGO, ANCLA FIJA: el ancho del número
         se clava al peor caso («100/100», clon medido con sus
         estilos reales). El contador crece HACIA DENTRO de un
         ancho fijo: la llama, el número y la frontera de la
         fecha dejan de moverse para siempre.
     3 · EL VELADOR DEL GOBERNADOR (r86): si la suspensión de
         animación (__fuegoSuspend) queda enganchada por un
         camino que murió antes de despertar la casa, un fusible
         de 45 s la libera — la casa jamás se queda a 4 fps.

   NADA se mide por frame: sólo al nacer la casa, al cargar la
   fuente y al girar/redimensionar. Las animaciones intencionadas
   (la llama viva, el halo que respira, el destello) quedan
   INTACTAS — esta ley no toca el color, ni el glow, ni la
   escala de la llama: sólo su ANCLA.
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r125) return;
  window.__r125 = 1;

  /* ── la piel: dígitos tabulares en el reloj ─────────────────── */
  try {
    var css = document.createElement('style');
    css.id = 'r125-casa-quieta';
    css.textContent =
      '.home-wrap .home-clock{font-variant-numeric:tabular-nums;' +
      'font-feature-settings:"tnum" 1!important;-moz-font-feature-settings:"tnum" 1!important}';
    document.head.appendChild(css);
  } catch (e) {}

  /* ── medir con la MISMA voz del elemento ────────────────────── */
  function anchoProbe(el, texto) {
    try {
      var cs = getComputedStyle(el);
      var p = document.createElement('span');
      p.style.cssText =
        'position:absolute;left:-9999px;top:-9999px;visibility:hidden;' +
        'pointer-events:none;white-space:nowrap;' +
        'font-family:' + cs.fontFamily + ';font-size:' + cs.fontSize + ';' +
        'font-weight:' + cs.fontWeight + ';letter-spacing:' + cs.letterSpacing + ';' +
        'font-variant-numeric:tabular-nums;';
      p.textContent = texto;
      (document.body || document.documentElement).appendChild(p);
      var w = Math.ceil(p.getBoundingClientRect().width);
      p.remove();
      return w;
    } catch (e) { return 0; }
  }

  /* ── 1 · LA COLUMNA DEL RELOJ ───────────────────────────────── */
  function congelarReloj(top) {
    var col = top.querySelector('.home-clock-col');
    var clock = top.querySelector('.home-clock');
    if (!col || !clock) return;
    if (col.__r125w) return;                    /* ya clavada */
    var fs = parseFloat(getComputedStyle(clock).fontSize || '0');
    if (!(fs > 20)) return;                     /* sanity: la casa mide 88px */
    var w = anchoProbe(clock, '00:00');         /* el peor caso tabular */
    if (w < 40) return;
    col.__r125w = w;
    col.style.width = w + 'px';
    col.style.flex = '0 0 auto';
  }

  /* ── 2 · EL NÚMERO DEL FUEGO (y con él, la columna) ─────────── */
  function congelarNumero(top) {
    var num = top.querySelector('.home-fire-num');
    if (!num || num.__r125w) return;
    var n = num.querySelector('.n');
    if (!n) return;
    var clon = num.cloneNode(true);
    clon.style.cssText =
      'position:absolute;left:-9999px;top:-9999px;visibility:hidden;' +
      'pointer-events:none;white-space:nowrap;width:auto!important;';
    var nClon = clon.querySelector('.n');
    if (nClon) nClon.textContent = '100';       /* el peor caso del día */
    (document.body || document.documentElement).appendChild(clon);
    var w = Math.ceil(clon.getBoundingClientRect().width) + 2;
    clon.remove();
    if (w < 24) return;
    num.__r125w = w;
    num.style.width = w + 'px';
    num.style.flex = '0 0 auto';
    try { num.style.justifyContent = 'center'; } catch (e) {}
  }

  function congelar() {
    try {
      var tops = document.querySelectorAll('.home-wrap .home-top');
      for (var k = 0; k < tops.length; k++) {
        congelarReloj(tops[k]);
        congelarNumero(tops[k]);
      }
    } catch (e) {}
  }

  function soltar() {
    try {
      var cols = document.querySelectorAll('.home-wrap .home-clock-col');
      for (var i = 0; i < cols.length; i++) { cols[i].__r125w = 0; cols[i].style.width = ''; }
      var nums = document.querySelectorAll('.home-wrap .home-fire-num');
      for (var j = 0; j < nums.length; j++) { nums[j].__r125w = 0; nums[j].style.width = ''; }
    } catch (e) {}
  }

  /* ── girar/redimensionar: liberar y re-clavar ───────────────── */
  var resizePend = null;
  try {
    window.addEventListener('resize', function () {
      if (resizePend) return;
      resizePend = setTimeout(function () {
        resizePend = null;
        soltar();
        congelar();
      }, 350);
    }, { passive: true });
    if (window.visualViewport) {
      window.visualViewport.addEventListener('resize', function () { congelar(); }, { passive: true });
    }
  } catch (e) {}

  /* arranque sereno: al nacer, cuando la fuente vive, y un vigía
     barato para las casas que montan tarde (2 s, sin trabajo si ya
     está clavado — sólo dos property reads). */
  try { congelar(); } catch (e) {}
  try {
    document.addEventListener('DOMContentLoaded', function () { congelar(); });
  } catch (e) {}
  try {
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(function () { soltar(); congelar(); });
    }
  } catch (e) {}
  var latidos = [300, 1200, 3000, 6000];
  for (var i = 0; i < latidos.length; i++) {
    (function (t) { setTimeout(function () { congelar(); }, t); })(latidos[i]);
  }
  setInterval(congelar, 2000);

  /* ── 3 · EL VELADOR DEL GOBERNADOR (r86) ────────────────────── */
  /* __fuegoSuspender(1) baja la casa a 4 fps mientras la LIGA vive
     encima. Si el camino que la encendió muere antes de despertar
     (excepción, push fallido), la casa queda congelada para
     siempre. Fusible: 45 s de suspensión continua con la casa
     VISIBLE = suspensión huérfana → se libera. */
  try {
    var suspenderOriginal = window.__fuegoSuspender || null;
    var suspendidaDesde = 0;
    window.__fuegoSuspender = function (on) {
      try {
        if (suspenderOriginal) suspenderOriginal(on);
      } catch (e) {
        try { window.__fuegoSuspend = on ? 1 : 0; } catch (e2) {}
      }
      suspendidaDesde = on ? Date.now() : 0;
    };
    setInterval(function () {
      try {
        if (window.__fuegoSuspend &&
            suspendidaDesde > 0 &&
            Date.now() - suspendidaDesde > 45000 &&
            !document.hidden) {
          suspendidaDesde = 0;
          window.__fuegoSuspend = 0;          /* el fusible libera */
          try { if (suspenderOriginal) suspenderOriginal(0); } catch (e) {}
        }
      } catch (e) {}
    }, 5000);
    document.addEventListener('visibilitychange', function () {
      try {
        if (document.visibilityState === 'visible' && window.__fuegoSuspend) {
          suspendidaDesde = Date.now();       /* visible: reinicia el fusible */
        }
      } catch (e) {}
    });
  } catch (e) {}
})();
