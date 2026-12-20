/* ════════════════════════════════════════════════════════════════
   FUEGO R112 · LA FOTO VIVA + LA PUERTA DE ANDROID — v14.48.0
   ────────────────────────────────────────────────────────────────
   1 · LA FOTO, DESDE CERO (v14.48.1 · la lección del banco móvil):
      el parpadeo nacía del <img> recreado por cada re-nacer de la
      home (un frame sin pintar = flash). La capa #fuego-foto-viva
      vive DENTRO de .anchor-photo — hermana del img, DEBAJO — y el
      observador la RE-ADOPTA en la microtask (antes del paint): ni
      un frame sin foto. Dentro del ancla hereda el recorte
      (overflow:hidden + radius), el apilado con hojas y páginas (el
      scrim la atenúa, las páginas la tapan — imposible desde el
      body) y el modo BN. El img real queda invisible sosteniendo el
      layout, el encuadre y la LEY DE COLOR (la capa copia su rect,
      su object-fit y su filter: la foto EXACTA, grayscale incluido).
      La foto nueva se planta sólo cuando ya vive decodificada: la
      anterior sigue pintada — cero hueco negro, cero parpadeo.
   2 · LA PUERTA DE ANDROID DEL BN — el botón «ABRIR EL AJUSTE DE
      ANDROID» en la caja del blanco y negro: corrección de color
      del sistema a un toque (escala de grises sin permiso y sin
      ordenador — 3 toques a mano).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r112) return;
  window.__r112 = 1;

  var K = 'fuego_preview_state_r39';

  /* ── 1 · LA FOTO VIVA ─────────────────────────────────────── */
  /* v14.48.1 · LA ARQUITECTURA CORRECTA (cazado en el banco móvil):
     la capa vive DENTRO de .anchor-photo, hermana del img y DEBAJO
     (DOM order) — así hereda el recorte del padre (overflow:hidden
     + radius 10px), el apilado exacto con hojas (.dr-scrim z20 la
     atenúa, las páginas la tapan) y el modo BN del body. Y sobrevive
     a los re-nacimientos: el observador la RE-ADOPTA en la microtask
     (antes del paint) — ningún frame queda sin foto. */
  var capa = null, ultimaSrc = null, primerPintado = false;

  function srcDeLaFoto() {
    try {
      var st = JSON.parse(localStorage.getItem(K) || '{}');
      return st.photoUrl || null;
    } catch (e) { return null; }
  }

  function urlDe(u) { return 'url("' + u.replace(/"/g, '%22') + '")'; }

  function vestir() {
    var im = document.querySelector('.anchor-photo img, .anchor-mat img');
    if (!im) { if (capa) capa.style.display = 'none'; return; }
    /* v14.52 · LA FOTO VERDAD — el padre del img es .enc-move, que
       LLEVA EL TRANSFORM del encuadre (translate+scale): una capa
       hija suya hereda esa escala y la foto salía a z² («con un
       zoom por la cara», cazado en el banco: rejilla a 376 px donde
       la ley manda 150). El hogar correcto es el ANCESTRO QUE
       RECORTE y NO VIAJE: .anchor-mat (overflow:hidden, radius,
       sin transform). Allí left/top/width/height en diferencia de
       rects de viewport = coordenadas locales exactas: la foto
       pinta EXACTA donde vive el img — WYSIWYG de píxel. */
    var cont = im.closest('.anchor-mat') || im.closest('.anchor-photo') || im.parentElement;
    var src = im.getAttribute('src') || srcDeLaFoto();
    if (!src || !cont) {
      if (capa) capa.style.display = 'none';
      return;
    }
    if (!capa) {
      capa = document.createElement('div');
      capa.id = 'fuego-foto-viva';
    }
    /* la re-adopción: si el re-nacer nos arrancó, volvemos a casa
       ANTES del siguiente paint (el observador dispara en microtask) */
    if (capa.parentElement !== cont) {
      cont.insertBefore(capa, cont.firstChild);
    }
    capa.style.display = 'block';
    if (src !== ultimaSrc) {
      var previa = ultimaSrc;
      ultimaSrc = src;
      var poner = function () {
        capa.style.backgroundImage = urlDe(src);
        primerPintado = true;
      };
      if (previa === null) {
        poner(); /* primer nacimiento: directo */
      } else {
        /* foto NUEVA: se planta cuando ya vive decodificada; mientras
           tanto la ANTERIOR sigue pintada (cero hueco negro). */
        var probe = new Image();
        probe.decoding = 'sync';
        probe.onload = function () { if (ultimaSrc === src) poner(); };
        probe.onerror = function () {};
        probe.src = src;
      }
    }
    /* el encuadre del img real ES la ley (r102/r109 viven en él):
     la capa copia su rect píxel a píxel — relativo al contenedor,
     que es su bloque contenedor (absolute). El rect YA incluye el
     transform del img (centrado/encuadre): JAMÁS se copia encima
     (doblaría el ajuste — la foto media capa fuera, cazado en el
     banco). Nada de transform en la capa: su sitio ES el rect. */
    var r = im.getBoundingClientRect();
    var rc = cont.getBoundingClientRect();
    var cs = getComputedStyle(im);
    capa.style.position = 'absolute';
    capa.style.left = (r.left - rc.left) + 'px';
    capa.style.top = (r.top - rc.top) + 'px';
    capa.style.width = r.width + 'px';
    capa.style.height = r.height + 'px';
    capa.style.backgroundSize = cs.objectFit === 'cover'
        ? 'cover' : (cs.objectFit === 'contain' ? 'contain' : 'auto');
    capa.style.backgroundPosition = cs.objectPosition || 'center';
    capa.style.transform = 'none';
    /* la LEY DE COLOR del bundle (original = grayscale, tinta, brasa…)
       vive en el filter del img: la capa la copia — la foto EXACTA. */
    capa.style.filter = cs.filter === 'none' ? '' : cs.filter;
    capa.style.opacity = primerPintado ? '1' : '0';
    /* el img real: invisible pero vivo (layout + encuadre + ley) */
    if (im.style.visibility !== 'hidden') im.style.visibility = 'hidden';
    im.style.transition = 'none';
    im.style.animation = 'none';
  }

  try { vestir(); } catch (e) {}
  setInterval(function () { try { vestir(); } catch (e) {} }, 400);
  try {
    var obs = new MutationObserver(function () {
      /* SIN setTimeout: la microtask corre ANTES del paint — el
         re-nacer de la home no puede dejar ni un frame sin foto. */
      try { vestir(); } catch (e) {}
      setTimeout(function () { try { vestir(); } catch (e) {} }, 16);
    });
    obs.observe(document.body, { childList: true, subtree: true });
  } catch (e) {}

  /* ══ 3 · v14.56 · EL ZOOM, PEGADO A LA FOTO VIVA ══════════════
     El img real es INVISIBLE (sostiene layout y encuadre) y su
     transform cambia con CADA frame del pellizco y de la doble
     pulsación — pero el observador de arriba sólo mira childList:
     los cambios de style JAMÁS movían la capa y el zoom parecía
     muerto (denuncia del Director). Tres curas, sin tocar la
     matemática del bundle:
       (a) ATRIBUTOS al microtask: style/class en el subárbol
           re-sincronizan la capa ANTES del paint.
       (b) EL LAZO rAF: mientras el dedo vive sobre la foto (y un
           relevo de 650 ms al soltar), la capa sigue al rect
           frame a frame — el pellizco se ve pegado al dedo.
       (c) EL DOBLE TOQUE: dos toques rápidos → 750 ms de lazo,
           suficiente para seguir la transición de 340 ms del
           bundle de punta a punta. */
  var _raf = 0, _fin = null;
  function _paso() {
    _raf = 0;
    try { vestir(); } catch (e) {}
    if (_fin !== null && performance.now() >= _fin) { _fin = null; return; }
    _raf = requestAnimationFrame(_paso);
  }
  function seguir(ms) {
    _fin = ms ? performance.now() + ms : null;
    if (!_raf) _raf = requestAnimationFrame(_paso);
  }
  try {
    var obsAtt = new MutationObserver(function () {
      try { vestir(); } catch (e) {}
    });
    obsAtt.observe(document.body, {
      attributes: true,
      attributeFilter: ['style', 'class'],
      subtree: true
    });
  } catch (e) {}
  (function () {
    var downs = 0, lastUp = 0;
    document.addEventListener('pointerdown', function (e) {
      try {
        var foto = e.target && e.target.closest &&
            e.target.closest('.anchor-photo, .anchor-mat');
        if (!foto) return;
        downs++;
        seguir(null); // el dedo vive: lazo abierto
      } catch (x) {}
    }, true);
    document.addEventListener('pointerup', function () {
      try {
        if (downs <= 0) return;
        downs = Math.max(0, downs - 1);
        var ahora = performance.now();
        if (ahora - lastUp < 300) { // doble toque
          seguir(750);
        } else {
          seguir(650);
        }
        lastUp = ahora;
      } catch (x) {}
    }, true);
    document.addEventListener('pointercancel', function () {
      downs = Math.max(0, downs - 1);
      seguir(650);
    }, true);
  })();
  /* la foto nueva (el editor la planta): se adopta al momento */
  setInterval(function () {
    try {
      var src = srcDeLaFoto();
      if (src && src !== ultimaSrc) vestir();
    } catch (e) {}
  }, 600);

  /* ── 2 · LA PUERTA DE ANDROID DEL BLANCO Y NEGRO ──────────── */
  function puertaBn() {
    try {
      var ayuda = document.querySelector('.r111-bn-ayuda');
      if (!ayuda || ayuda.getAttribute('data-r112')) return;
      ayuda.setAttribute('data-r112', '1');
      var btn = document.createElement('div');
      btn.className = 'r112-bn-abrir';
      btn.setAttribute('role', 'button');
      btn.setAttribute('tabindex', '0');
      btn.textContent = 'ABRIR EL AJUSTE DE ANDROID →';
      btn.addEventListener('click', function (e) {
        e.stopPropagation();
        try {
          if (window.FuegoNative && window.FuegoNative.bnAbrirAjuste) {
            window.FuegoNative.bnAbrirAjuste();
          }
        } catch (x) {}
      });
      var nota = document.createElement('div');
      nota.className = 'r112-bn-nota';
      nota.textContent = 'Sin ordenador: Corrección de color → Escala de grises (3 toques). Con el permiso ADB, FUEGO lo hará solo para siempre.';
      ayuda.appendChild(btn);
      ayuda.appendChild(nota);
    } catch (e) {}
  }
  setInterval(function () { try { puertaBn(); } catch (e) {} }, 800);
})();
