/* ════════════════════════════════════════════════════════════════
   FUEGO R105 · LA CASA NACE VESTIDA — v14.29.0
   ────────────────────────────────────────────────────────────────
   La orden del Director: la home nacía «como estaba al principio»
   (el estado mock del HTML servido: hora 23:14, fecha de septiembre,
   foto 100%×100% aplastada, frase sin votar), daba UN TIRÓN y se
   recalculaba (la hidratación aplica los datos reales del usuario y
   las leyes re-miden: el telar pone la hora de verdad, r87 ancla la
   columna del fuego, r88 vota la frase a dos renglones) — y AHÍ
   quedaba bien, en la versión final, la que más le gusta.
   La ley: la home vive oculta (opacity 0 — SIN CLS: ocupa su sitio
   y nada se mueve) hasta que su geometría SE ASIENTE (dos huellas
   idénticas seguidas tras el DOMContentLoaded). Entonces se revela
   con un fade de 160 ms, YA VESTIDA — como la versión final, desde
   su primer fotograma. Tope: 1100 ms — la casa jamás queda rehén.
   Todos los elementos: hora, fecha, llama+número, foto per-eje,
   frase votada, racha, apps y dock — TODO nace asentado.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r105) return; // idempotente
  window.__r105 = 1;

  var REVELA_MAX = 1100, ASIENTO_MIN = 260, MUESTRA = 60;
  var t0 = 0, revelado = false, guardado0 = '';

  function clase(on) {
    var html = document.documentElement;
    html.classList.toggle('nace-vestida', on);
    html.classList.toggle('vestida-lista', !on ? html.classList.contains('vestida-lista') : true);
  }

  /* la HUELLA de la home: TODO lo que la hidratación y las leyes
     recalculan — mientras cambie, aún no está vestida */
  function huella() {
    var g = function (sel, prop) {
      try {
        var el = document.querySelector(sel);
        if (!el) return '';
        if (prop === 'rect') { var r = el.getBoundingClientRect(); return Math.round(r.width) + 'x' + Math.round(r.height) + '@' + Math.round(r.top); }
        if (prop === 'style') return (el.style && el.style.fontSize) || '' + (el.style && el.style.transform) || '';
        return String(el[prop] || '');
      } catch (e) { return ''; }
    };
    var mv = document.querySelector('.home-anchor .enc-move');
    var img = document.querySelector('.home-anchor .enc-move > img');
    return [
      g('.home-clock', 'textContent'), g('.home-clock', 'rect'),
      g('.home-date', 'textContent'), g('.home-date', 'rect'),
      g('.anchor-phrase', 'style') + g('.anchor-phrase', 'rect'),
      g('.anchor-streak', 'textContent'),
      (mv && mv.style ? mv.style.transform : '') + (img ? (img.style.width || '') + (img.style.height || '') : ''),
      g('.home-apps', 'rect'), document.querySelectorAll('.home-apps .fav-row').length
    ].join('|');
  }

  function revelar() {
    if (revelado) return;
    revelado = true;
    try { clase(true); } catch (e) {}
    /* a los 600 ms se recoge el velo: su trabajo ya está hecho */
    setTimeout(function () {
      try {
        var html = document.documentElement;
        html.classList.remove('nace-vestida');
      } catch (e) {}
    }, 600);
  }

  function iniciar() {
    if (revelado) return;
    if (!document.querySelector('.home-wrap')) { revelar(); return; }
    t0 = Date.now(); guardado0 = '';
    var veces = 0;
    (function muestreo() {
      if (revelado) return;
      veces++;
      var h = huella();
      var listo = (veces > 2 && h === guardado0 && Date.now() - t0 >= ASIENTO_MIN);
      if (listo || Date.now() - t0 >= REVELA_MAX) { revelar(); return; }
      guardado0 = h;
      setTimeout(muestreo, MUESTRA);
    })();
  }

  /* el velo se pone ANTES del primer paint posible */
  try {
    var html = document.documentElement;
    if (!html.classList.contains('vestida-lista')) html.classList.add('nace-vestida');
  } catch (e) {}

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', function () { setTimeout(iniciar, 40); });
  } else {
    setTimeout(iniciar, 40);
  }
  /* red de seguridad: jamás rehén */
  setTimeout(function () { if (!revelado) revelar(); }, REVELA_MAX + 250);
})();
