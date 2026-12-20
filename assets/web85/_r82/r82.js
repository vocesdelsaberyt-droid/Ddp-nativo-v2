/* ════════════════════════════════════════════════════════════════
   FUEGO R82 · LA CASA, EN SU SITIO — LA CAPA DE CONDUCTA
   ────────────────────────────────────────────────────────────────
   Tres oficios, todos baratos (nada de bucles caros):
     1 · LA GEOMETRÍA DE LA ESQUINA: --r82-h sigue al lienzo de
         la llama (los presets que la escalan, escalan la insignia).
     2 · LA MAT MANDA: el radio de la mat de la foto se copia a
         la foto — una sola fuente de verdad, visible desde
         AJUSTES → VISUAL → LAS ESQUINAS.
     3 · LA FOTO ABRE REDONDEADA (como la última versión): si el
         Director nunca tocó sus esquinas, la casa las viste con
         ALMA (10 px); si eligió las suyas, se respetan.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r82) return; // idempotente
  window.__r82 = true;

  /* ── 3 · LA FOTO ABRE REDONDEADA (una vez) ─────────────────── */
  try {
    if (!localStorage.getItem('r82.boot')) {
      localStorage.setItem('r82.boot', String(Date.now()));
      var s = JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}');
      if (s && typeof s === 'object') {
        var ps = (s.photoStyle && typeof s.photoStyle === 'object')
          ? s.photoStyle : null;
        if (!ps) { ps = {}; s.photoStyle = ps; }
        /* solo si nadie eligió nunca: la «clasica» de fábrica */
        if ((ps.radius === 'clasica' || ps.radius == null) &&
            ps.radiusCustom == null) {
          ps.radius = 'alma';
          localStorage.setItem('fuego_preview_state_r39', JSON.stringify(s));
          /* sin reload: el sync mat→foto la pinta en vivo */
        }
      }
    }
  } catch (e) { /* mejor esfuerzo */ }

  /* ── 1 · LA GEOMETRÍA DE LA ESQUINA ─────────────────────────── */
  function syncFire() {
    var cols = document.querySelectorAll('.home-fire-col');
    for (var i = 0; i < cols.length; i++) {
      var box = cols[i].querySelector('.home-flame-box');
      if (!box) continue;
      var h = box.offsetHeight;
      if (h > 10 && cols[i].getAttribute('data-r82h') !== String(h)) {
        cols[i].setAttribute('data-r82h', String(h));
        cols[i].style.setProperty('--r82-h', h + 'px');
      }
    }
  }

  /* ── 2 · LA MAT MANDA EN LA FOTO ────────────────────────────── */
  function syncPhoto() {
    var fotos = document.querySelectorAll('.anchor-photo');
    for (var i = 0; i < fotos.length; i++) {
      var mat = fotos[i].querySelector('.anchor-mat');
      if (!mat) continue;
      var r = mat.style && mat.style.borderRadius;
      if (r && fotos[i].style.borderRadius !== r) {
        fotos[i].style.borderRadius = r;
      }
    }
  }

  /* ── 2b · EL SASTRE DEL DÍA ────────────────────────────────────
     La insignia del fuego posee su calle (la columna del reloj se
     acota en el css). Si el día —que puede llegar con tamaño propio
     del estado— desborda esa calle, se encoge en vivo hasta caber.
     Nunca por debajo de 11 px: es un susurro, no un gritito.      */
  function syncDate() {
    var dias = document.querySelectorAll('.home-date.one-line');
    for (var i = 0; i < dias.length; i++) {
      var el = dias[i];
      var col = el.parentElement;
      if (!col) continue;
      var t = col.clientWidth;
      if (t <= 0) continue;
      var sw = el.scrollWidth;
      if (sw > t + 1) {
        var fs = parseFloat(getComputedStyle(el).fontSize) || 22;
        var nuevo = Math.max(11, Math.floor(fs * t / sw));
        if (el.style.fontSize !== nuevo + 'px') {
          el.style.fontSize = nuevo + 'px';
        }
      }
    }
  }

  /* ── 4 · LAS ESQUINAS DE LA FOTO — en AJUSTES → VISUAL ────────
     La casa siempre tuvo la puerta (photoStyle.radius: RECTO ·
     SUTIL · CLÁSICA · SUAVE · ALMA · PLENA), pero este build no
     la enseña en ningún sitio. Aquí está, en su idioma: un interruptor
     de la casa. ENCENDIDO = redondeadas (ALMA, 10 px — como la
     última versión); APAGADO = corte recto. La foto obedece en
     cuanto la casa re-arranca (menos de un parpadeo).             */
  var cornersBusy = false;

  function cornersOn() {
    try {
      var s = JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}');
      var ps = s.photoStyle || {};
      return ps.radius !== 'recto';
    } catch (e) { return true; }
  }

  function setCorners(on) {
    if (cornersBusy) return;
    cornersBusy = true;
    try {
      var s = JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}');
      if (!s.photoStyle || typeof s.photoStyle !== 'object') s.photoStyle = {};
      s.photoStyle.radius = on ? 'alma' : 'recto';
      s.photoStyle.radiusCustom = null;
      localStorage.setItem('fuego_preview_state_r39', JSON.stringify(s));
    } catch (e) { cornersBusy = false; return; }
    /* la casa re-arranca vestida — el estado lo escribe la casa */
    location.reload();
  }

  function buildCornersRow() {
    var tit = null;
    try { tit = document.querySelector('.st-bar-title'); } catch (e) { return; }
    if (!tit || (tit.textContent || '').trim() !== 'VISUAL') return;
    var inner = tit.closest('.settings');
    inner = inner ? inner.querySelector('.settings-inner') : null;
    if (!inner || inner.querySelector('.r82-corners')) return;
    /* el modelo: una fila-interruptor de la casa (la racha) */
    var modelo = null;
    var filas = inner.querySelectorAll('.st-box-row');
    for (var i = 0; i < filas.length; i++) {
      if (filas[i].querySelector('.st-switch')) { modelo = filas[i]; break; }
    }
    if (!modelo) return;
    var row = modelo.cloneNode(true);
    row.classList.add('r82-corners');
    row.removeAttribute('id');
    row.setAttribute('aria-label', 'Esquinas de la foto');
    var t = row.querySelector('.t');
    if (t) t.textContent = 'Esquinas de la foto';
    var sEl = row.querySelector('.s');
    if (!sEl && t && t.parentElement) {
      sEl = document.createElement('div');
      sEl.className = 's';
      t.parentElement.appendChild(sEl);
    }
    if (sEl) sEl.textContent = 'Redondeadas o a corte recto';
    var ico = row.querySelector('.ms');
    if (ico) ico.textContent = String.fromCharCode(0xE85B); /* aspect_ratio */
    var sw = row.querySelector('.st-switch');
    if (!sw) return;
    sw.setAttribute('aria-label', 'Esquinas de la foto redondeadas');
    var paint = function () {
      var on = cornersOn();
      sw.classList.toggle('on', on);
      sw.setAttribute('aria-checked', on ? 'true' : 'false');
    };
    paint();
    row.addEventListener('click', function (ev) {
      ev.stopPropagation();
      ev.preventDefault();
      setCorners(!cornersOn());
    });
    /* la fila vive junto a la foto del hogar: tras la atmósfera */
    var boxes = inner.querySelectorAll('.st-box');
    var destino = null;
    for (var j = 0; j < boxes.length; j++) {
      var bt = boxes[j].querySelector('.t');
      if (bt && /frase motivadora/i.test(bt.textContent || '')) { destino = boxes[j]; break; }
    }
    if (destino && destino.parentNode) destino.parentNode.insertBefore(row, destino);
    else inner.appendChild(row);
  }

  function scan() { syncFire(); syncPhoto(); syncDate(); buildCornersRow(); }

  /* el vigilante barato: diferido y con guardas — como la casa manda.
     (nace robusto: si el cuerpo aún no existe — cabeza del documento—,
     espera al DOMContentLoaded: la red de tiempos cubre mientras tanto) */
  var pend = false;
  function onMutate() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { scan(); } catch (e) { /* nunca en el camino */ }
    }, 120);
  }
  function installObserver() {
    try {
      var mo = new MutationObserver(onMutate);
      var root = document.body || document.documentElement;
      if (!root || !root.nodeType) return false;
      mo.observe(root, {
        childList: true, subtree: true,
        attributes: false /* r83: sin tormenta de estilos — solo estructura */
      });
      return true;
    } catch (e) { return false; }
  }
  if (!installObserver()) {
    document.addEventListener('DOMContentLoaded', installObserver);
  }

  /* arranque + red de seguridad contra re-hidrataciones */
  scan();
  [200, 700, 1800].forEach(function (t) { setTimeout(scan, t); });
})();
