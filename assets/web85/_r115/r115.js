/* ════════════════════════════════════════════════════════════════
   FUEGO R115 · LA LEY ÚNICA DEL ENCUADRE — v14.52.0
   ────────────────────────────────────────────────────────────────
   Orden del Director: «al poner una foto en el encuadre, la foto
   que se muestra en la home screen no es la misma que has
   establecido — o sale con un zoom por la cara o de distinta
   forma. Arréglalo desde cero.»

   LA CAUSA RAÍZ (tres escritores, tres verdades):
     · El bundle medía la ventana con getBoundingClientRect() del
       .enc-move — su rect VIAJA con el transform: el aspect de la
       «ventana» cambiaba al zoomear y el cover/clamp se movía con
       él (parche v14.51 del bundle: offsetWidth/offsetHeight =
       LAYOUT, inmune al transform).
     · La «sangre fría» de r102 re-corria el recorte con píxeles
       del vuelo (el zoom robado) — MUERTA en v14.51.
     · Esta ley es el CINTURÓN: UNA matemática (la Y/Z del estado,
       con la ventana layout y el aspect natural), aplicada a la
       home y al marco del editor. Si el DOM dice otra cosa (un
       re-render a medio hidratar, un estado legado envenenado),
       se re-escribe con la verdad. Sin bucles caros: vigía
       aplazado + intervalo sereno, y calla cuando todo casa.

   v14.52 · LA VENTANA DE VERDAD (la denuncia del banco): el
   bundle vestía la home con la ventana de la home (offsets
   redondeados: 361/311) pero el EDITOR con la SUYA propia (la del
   marco, 297/255) — dos aspectos, dos recortes: lo que editabas
   no era exactamente lo que la casa vestía (≈3 px de fuente).
   HOY hay UNA sola verdad de ventana: EL MAT de la home (rect
   exacto, estático, jamás viaja con el transform). El editor
   viste con la ventana DE LA CASA (la foto vivirá allí); el
   espejo de AJUSTES viste con la suya (su mat, misma ley). La
   condena del gesto queda: la ley JAMÁS toca el transform de una
   edición viva — pero el FIT (el tamaño del img, que no es del
   usuario sino de la ventana) se endereza SIEMPRE, even sucio:
   es la única manera de que lo que ves al pulsar LISTO sea lo
   que la casa vestirá.

   LA MATEMÁTICA (idéntica al bundle, una sola fuente de verdad):
     fit = [max(1, pa/wa), max(1, wa/pa)]     (cover %)
     holgura por eje = |1 - fit·z| / 2        (clamp ±)
     transform = translate(fx·100%, fy·100%) scale(z)
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r115) return; // idempotente
  window.__r115 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';

  function ls() {
    try { return JSON.parse(localStorage.getItem(STATE_KEY) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function lsWrite(s) {
    try { localStorage.setItem(STATE_KEY, JSON.stringify(s)); } catch (e) {}
  }

  function modoDe(s) {
    return s.photoMode ||
      ((Number(s.photoZoom) <= 0 || s.photoZoom === undefined)
        ? 'entera' : 'encuadre');
  }

  /* ── LA VENTANA DE VERDAD — el MAT: estático, recorta, y su
     rect es EXACTO (los offsets redondean; el rect del mat no
     viaja porque el transform vive en el .enc-move hijo). ── */
  function ventanaDeMat(el) {
    if (!el) return null;
    var mat = el.closest ? (el.closest('.anchor-mat') || el.parentElement) : el;
    try {
      var r = mat.getBoundingClientRect();
      if (r.width > 8 && r.height > 8) return { w: r.width, h: r.height };
    } catch (e) {}
    var w = el.offsetWidth || 0, h = el.offsetHeight || 0;
    return (w > 8 && h > 8) ? { w: w, h: h } : null;
  }

  var winHome = null; // LA ventana de la casa (la foto vivirá allí)

  function cover(pa, wa) {
    return [Math.max(1, pa / wa), Math.max(1, wa / pa)];
  }
  function clamp(off, fit, z) {
    var h1 = Math.abs(1 - fit[0] * z) / 2;
    var h2 = Math.abs(1 - fit[1] * z) / 2;
    return {
      fx: Math.max(-h1, Math.min(h1, Number(off.fx) || 0)),
      fy: Math.max(-h2, Math.min(h2, Number(off.fy) || 0))
    };
  }

  function leerTransform(el) {
    var t = (el.style && el.style.transform) || '';
    var m = /translate\((-?[\d.]+)%,\s*(-?[\d.]+)%\)\s*scale\(([\d.]+)\)/.exec(t);
    if (!m) return null;
    return { fx: parseFloat(m[1]) / 100, fy: parseFloat(m[2]) / 100, z: parseFloat(m[3]) };
  }

  /* ── LA VERDADERA APLICACIÓN — una sola para todos ─────────── */
  function aplicar(mv, img, win, st, forzar) {
    var z = Math.max(1, Number(st.photoZoom) > 0 ? Number(st.photoZoom) : 1);
    var off = st.photoOffset || { fx: 0, fy: 0 };
    var pa = (img.naturalWidth > 0 && img.naturalHeight > 0)
      ? img.naturalWidth / img.naturalHeight : 0;
    if (!pa) return false;
    var wa = win.w / win.h;
    var fit = cover(pa, wa);
    var c = clamp(off, fit, z);
    var tf = 'translate(' + (100 * c.fx).toFixed(3) + '%, ' +
              (100 * c.fy).toFixed(3) + '%) scale(' + z.toFixed(4) + ')';
    var wPx = (100 * fit[0]).toFixed(3) + '%';
    var hPx = (100 * fit[1]).toFixed(3) + '%';
    var actual = leerTransform(mv);
    var mismo = !forzar && actual &&
        Math.abs(actual.fx - c.fx) < 0.002 &&
        Math.abs(actual.fy - c.fy) < 0.002 &&
        Math.abs(actual.z - z) < 0.004 &&
        (img.style.width || '') === wPx &&
        (img.style.height || '') === hPx;
    if (mismo) return false;
    img.style.width = wPx;
    img.style.height = hPx;
    mv.style.transform = tf;
    return true;
  }

  /* El FIT solo (sin tocar el transform): para una edición viva —
     el tamaño del img es de la VENTANA, no del usuario. */
  function aplicarFit(mv, img, win) {
    var pa = (img.naturalWidth > 0 && img.naturalHeight > 0)
      ? img.naturalWidth / img.naturalHeight : 0;
    if (!pa) return false;
    var fit = cover(pa, win.w / win.h);
    var wPx = (100 * fit[0]).toFixed(3) + '%';
    var hPx = (100 * fit[1]).toFixed(3) + '%';
    if ((img.style.width || '') === wPx && (img.style.height || '') === hPx)
      return false;
    img.style.width = wPx;
    img.style.height = hPx;
    return true;
  }

  /* ── EL LEGADO ENVENENADO — zoom < 1 en ENCUADRE (estados de
     casas viejas): la geometría lo engría a ciegas y el recorte
     nacía mentiroso. Hoy el estado se cura UNA vez: zoom 1,
     centrado. (En ENTERA zoom<=0 es «sin dato»: se respeta.) ── */
  var legadoCurado = false;
  function curarLegado() {
    if (legadoCurado) return;
    var s = ls();
    if (modoDe(s) !== 'encuadre') { legadoCurado = true; return; }
    var z = Number(s.photoZoom);
    if (z > 0 && z < 1) {
      s.photoZoom = 1;
      s.photoOffset = { fx: 0, fy: 0 };
      lsWrite(s);
    }
    legadoCurado = true;
  }

  /* ── LA HOME — el cinturón de la casa (y la verdad que el
     editor heredará: LA VENTANA DE LA CASA) ──────────────────── */
  function vestirHome() {
    try {
      var s = ls();
      if (modoDe(s) !== 'encuadre') return;
      var anchor = document.querySelector('.home-anchor');
      if (!anchor) return;
      var mat = anchor.querySelector('.anchor-mat');
      var mv = anchor.querySelector('.anchor-mat .enc-move');
      var img = mv ? mv.querySelector('img') : null;
      if (!mv || !img) return;
      if (!img.complete || !(img.naturalWidth > 0)) return;
      var win = ventanaDeMat(mat || mv);
      if (!win) return;
      winHome = win; // LA única verdad de ventana
      aplicar(mv, img, win, s, false);
    } catch (e) {}
  }

  /* ── LOS DEMÁS ANCLARES (el espejo de AJUSTES y cualquier
     mini-casa): cada uno con SU mat, la misma ley ────────────── */
  function vestirEspejos() {
    try {
      var s = ls();
      if (modoDe(s) !== 'encuadre') return;
      var mats = document.querySelectorAll('.anchor-mat');
      for (var i = 0; i < mats.length; i++) {
        var mat = mats[i];
        if (mat.closest('.home-anchor')) continue; // la home ya vestida
        var mv = mat.querySelector('.enc-move');
        var img = mv ? mv.querySelector('img') : null;
        if (!mv || !img) continue;
        if (!img.complete || !(img.naturalWidth > 0)) continue;
        var win = ventanaDeMat(mat);
        if (!win) continue;
        aplicar(mv, img, win, s, false);
      }
    } catch (e) {}
  }

  /* ── EL EDITOR EN REPOSO — tras soltar y al abrir: el marco
     viste el MISMO recorte que vestirá la casa (WYSIWYG de
     verdad). Durante el gesto el bundle manda (su clamp es la
     misma matemática); esta ley sólo reafirma al asentarse.

     v14.52 · LA LEY YA NO LUCHA CON EL GESTO (la denuncia del
     Director: «el zoom no funciona al encuadrar»): el vigía
     re-escribía el recorte VIEJO del disco cada 130-500 ms
     mientras el usuario pellizcaba — el zoom vivo volvía solo al
     valor anterior (el combate que se veía como «zoom muerto»).
     HOY la ley conoce TRES verdades del editor:
       1. GESTO VIVO (puntero/rueda < 700 ms): calla siempre.
       2. EDITOR SUCIO (el DOM difiere del disco fuera de gesto):
          el usuario ya editó sin pulsar LISTO — su VISTA manda
          (el transform es suyo); pero el FIT es de la VENTANA:
          se endereza con la ventana de la CASA (winHome) para
          que lo que vea al pulsar LISTO sea lo que la casa
          vestirá. El transform queda intocado hasta el cierre.
       3. REPOSO de verdad (DOM == disco, o editor recién abierto):
          la ley viste el WYSIWYG completo con la ventana de la
          casa: transform Y fit. ── */
  var gestoHasta = 0;
  var editorSucio = false;
  function marcarGesto() { gestoHasta = Date.now() + 700; }
  try {
    document.addEventListener('pointerdown', marcarGesto, true);
    document.addEventListener('pointermove', function (e) {
      // sólo movimientos con el dedo puesto (los hover no cuentan)
      if (e.buttons || (e.pointerType === 'touch' && e.pressure > 0)) {
        marcarGesto();
      }
    }, true);
    document.addEventListener('wheel', marcarGesto, true);
  } catch (e) {}

  function vestirEditor() {
    try {
      var marco = document.querySelector('.photo-editor .pe-crop-frame');
      if (!marco) {
        editorSucio = false; // el editor cerró: verdad nueva en disco
        return;
      }
      if (Date.now() < gestoHasta) return; // el gesto vivo manda
      var mv = marco.querySelector('.enc-move');
      var img = mv ? mv.querySelector('img') : null;
      if (!mv || !img) return;
      if (!img.complete || !(img.naturalWidth > 0)) return;
      // LA VENTANA DE LA CASA — el marco del editor abre con el
      // aspecto de la home (FR84), pero su medida propia (offsets
      // redondeados del marco: 297/255) no es la verdad. La foto
      // vivirá en la VENTANA DE LA CASA: ella manda. Si la casa
      // aún no se midió (arranque directo al editor), el marco.
      var win = winHome || ventanaDeMat(marco);
      if (!win) return;
      if (editorSucio) {
        // edición viva: el transform es del usuario — el FIT es de
        // la ventana. Se endereza y se calla.
        aplicarFit(mv, img, win);
        return;
      }
      var st = ls();
      var z = Math.max(1, Number(st.photoZoom) > 0 ? Number(st.photoZoom) : 1);
      var actual = leerTransform(mv);
      if (actual && (Math.abs(actual.z - z) > 0.004 ||
          Math.abs(actual.fx - (st.photoOffset ? st.photoOffset.fx : 0)) > 0.002 ||
          Math.abs(actual.fy - (st.photoOffset ? st.photoOffset.fy : 0)) > 0.002)) {
        editorSucio = true;
        aplicarFit(mv, img, win); // la ventana se endereza igual
        return;
      }
      aplicar(mv, img, win, st, false);
    } catch (e) {}
  }

  function vestir() {
    curarLegado();
    vestirHome();
    vestirEspejos();
    vestirEditor();
  }

  try { vestir(); } catch (e) {}
  /* v15.0.0 (LA CASA QUIETA): el latido de 500 ms medía la foto
     DOS VECES POR SEGUNDO para siempre — getBoundingClientRect
     forzado + escritura de estilo en cada pasada (la causa
     silenciosa del «la home recalcula constantemente»). El
     MutationObserver de abajo (con su debounce de 130 ms) ya vela
     TODO cambio real del DOM; este latido lento queda sólo como
     red de seguridad para lo que un OEM trucado no reporte. */
  setInterval(function () { try { vestir(); } catch (e) {} }, 5000);
  try {
    var pend = false;
    new MutationObserver(function () {
      if (pend) return;
      pend = true;
      setTimeout(function () {
        pend = false;
        try { vestir(); } catch (e) {}
      }, 130);
    }).observe(document.documentElement, { childList: true, subtree: true, attributes: true, attributeFilter: ['style', 'src'] });
  } catch (e) {}
  document.addEventListener('pointerup', function () {
    setTimeout(function () { try { vestir(); } catch (e) {} }, 240);
  }, true);
})();
