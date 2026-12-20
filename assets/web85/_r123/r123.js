/* ════════════════════════════════════════════════════════════════
   FUEGO R123 · LA CONSOLIDACIÓN — v14.58.0
   ────────────────────────────────────────────────────────────────
   Cuatro órdenes del Director en una ley (el patrón de la casa):

   1 · P10 · EL VUELO DEL DESBLOQUEO, A TU GUSTO (VISUAL) — dos
       botones reales: DESDE ARRIBA (la animación actual: el fuego
       nace arriba y desciende al contador) o TOUR SPOTLIGHT
       (exactamente la del bautismo: nace ABAJO en el centro y
       sube al número — el MISMO widget WallResistFlight del tour,
       no una imitación). Aplica a la recompensa por desbloquear
       el móvil (horas sin móvil), no a los pases.

   2 · P5.4 · LA AMPLIACIÓN DE LA FOTOGRAFÍA (FUNCIONES) — dos
       botones reales: ACTIVADOS / DESACTIVADOS para el pellizco
       (zoom temporal) y el doble toque (ampliación persistente)
       de la foto de la home. La ley r121 la lee en cada gesto.

   3 · P9 · LA FORJA, SIN SPOILER — la Forja se descubre con el
       primer bloque pagado del día (el martillo del cierre).
       Hasta entonces, NADA la adelanta: la fila «La forja» de
       FUNCIONES no nace y las notas de los selectores de llama
       que la citan callan. El flag forjaVista viaja con la
       verdad del motor (buildBoot/buildPush).

   4 · P11 · LA FECHA QUE NO SALTA — al volver a la home, React
       la RE-MONTA (key=stage) y el componente de la fecha pinta
       primero su tamaño CSS (22 px) para encogerse después de
       medir: el «28 de noviembre» cambiaba de tamaño ante los
       ojos. Esta ley cachea el ajuste final (por texto+ancho) y
       lo planta ANTES del primer paint (MutationObserver corre
       en microtask): la fecha nace ya en su tamaño de siempre.
       Ídem con la hora (r88 la afina con letterSpacing/scaleX).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r123) return; // idempotente
  window.__r123 = 1;

  var K = 'fuego_preview_state_r39';

  function ls() {
    try { return JSON.parse(localStorage.getItem(K) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function lsWrite(s) {
    try { localStorage.setItem(K, JSON.stringify(s)); } catch (e) {}
  }
  function decir(t, v) {
    try {
      var ch = window.FuegoFlutter;
      if (ch && ch.postMessage) {
        ch.postMessage(JSON.stringify({ t: t, v: v }));
      }
    } catch (e) {}
  }
  function vib(ms) {
    try {
      if (window.FuegoVibra && window.FuegoVibra.postMessage) {
        window.FuegoVibra.postMessage(String(ms || 6));
      }
    } catch (e) {}
    try { navigator.vibrate && navigator.vibrate(ms || 6); } catch (e) {}
  }

  /* ══ EL DISEÑO DE LOS SELECTORES (la lección r120 v14.58) ══ */
  var CSS = [
    '.r123-opts { display: flex; gap: 10px; margin-top: 10px; }',
    '.r123-opt { flex: 1; display: flex; flex-direction: column; align-items: center; gap: 5px;',
    '  background: none; border: 1px solid #2c2c2c; border-radius: 12px;',
    '  padding: 14px 10px 12px; cursor: pointer; text-align: center;',
    '  transition: border-color .15s ease, background-color .15s ease, color .15s ease;',
    '  -webkit-tap-highlight-color: transparent; }',
    '.r123-opt .r123-n { font-family: Sora, sans-serif; font-size: 12px; font-weight: 600;',
    '  letter-spacing: 2px; color: #8a8a8a; transition: color .15s ease; }',
    '.r123-opt .r123-d { font-family: Sora, sans-serif; font-size: 9.5px; font-weight: 300;',
    '  letter-spacing: .3px; line-height: 1.5; color: #5a5a5a; }',
    '.r123-opt .r123-p { width: 7px; height: 7px; border-radius: 50%;',
    '  background: #2c2c2c; margin-top: 3px; transition: all .15s ease; }',
    '.r123-opt.on { border-color: #ff8a1f; background: #ff8a1f14;',
    '  box-shadow: inset 0 0 22px #ff8a1f0d; }',
    '.r123-opt.on .r123-n { color: #ffb53d; }',
    '.r123-opt.on .r123-d { color: #9a8f7d; }',
    '.r123-opt.on .r123-p { background: #ff8a1f; box-shadow: 0 0 8px #ff8a1f88; }',
    '.r123-opt:active { transform: scale(.97); }',
    '.r123-estado { margin-top: 9px; font-family: Sora, sans-serif; font-size: 9px;',
    '  letter-spacing: 2.5px; color: #ffb53d99; text-align: center; }',
    '.r123-opt.sola { flex: 1; }'
  ].join('\n');

  function caja(inner, dataAttr, titulo, sub) {
    var box = document.createElement('div');
    box.setAttribute(dataAttr, '1');
    box.className = 'st-box';
    box.innerHTML = '<div class="t">' + titulo + '</div>' +
        '<div class="s">' + sub + '</div>';
    return box;
  }
  function boton(cls, nombre, desc) {
    var b = document.createElement('button');
    b.type = 'button';
    b.className = cls;
    b.setAttribute('role', 'radio');
    b.innerHTML =
        '<span class="r123-n">' + nombre + '</span>' +
        '<span class="r123-d">' + desc + '</span>' +
        '<span class="r123-p"></span>';
    return b;
  }
  function estadoTxt(box, txt) {
    var e = box.querySelector('.r123-estado');
    if (e) e.textContent = txt;
  }

  /* ══ 1 · P10 · EL VUELO DEL DESBLOQUEO (VISUAL) ══════════════ */
  function vueloValor() {
    var v = ls().desbloqueoVuelo;
    return v === 'tour' ? 'tour' : 'arriba';
  }
  function construirVuelo(inner) {
    if (inner.querySelector('[data-r123-vuelo]')) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
    var box = caja(inner, 'data-r123-vuelo',
        'Animación de la recompensa por desbloquear',
        'Cuando desbloqueas el móvil tras horas sin usarlo, el fuego vuela al contador. TOCA el viaje que prefieres.');
    var seg = document.createElement('div');
    seg.className = 'r123-opts';
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'Animación de la recompensa por desbloquear el móvil');
    var bArriba = boton('r123-opt', 'DESDE ARRIBA', 'El número nace arriba de la pantalla y desciende hasta el fuego de tu casa');
    var bTour = boton('r123-opt', 'TOUR SPOTLIGHT', 'La del bautismo: nace abajo en el centro y sube hasta el contador');
    seg.appendChild(bArriba);
    seg.appendChild(bTour);
    box.appendChild(seg);
    var est = document.createElement('div');
    est.className = 'r123-estado';
    box.appendChild(est);
    function elegir(v) {
      vib(6);
      var s = ls();
      s.desbloqueoVuelo = v;
      lsWrite(s);
      decir('desbloqueoVuelo', v);
      pintar();
    }
    bArriba.addEventListener('click', function () { elegir('arriba'); });
    bTour.addEventListener('click', function () { elegir('tour'); });
    function pintar() {
      var v = vueloValor();
      bArriba.classList.toggle('on', v === 'arriba');
      bTour.classList.toggle('on', v === 'tour');
      bArriba.setAttribute('aria-checked', v === 'arriba' ? 'true' : 'false');
      bTour.setAttribute('aria-checked', v === 'tour' ? 'true' : 'false');
      /* IDEMPOTENTE (la lección del cuelgue): el textContent genera
         un registro de mutación AUNQUE el texto no cambie — sólo se
         escribe si de verdad cambia (patrón r118-marca). */
      var txt = 'ELEGIDA: ' + (v === 'arriba'
          ? 'DESDE ARRIBA — desde arriba de la pantalla' : 'TOUR SPOTLIGHT — desde abajo');
      if (est.textContent !== txt) est.textContent = txt;
    }
    pintar();
    box.__r123pintar = pintar;
    /* tras la fila de la recompensa (r122), en las primeras opciones */
    var ref = inner.querySelector('[data-r122]') ||
        inner.querySelector('[data-r120]');
    if (ref && ref.parentNode === inner) {
      inner.insertBefore(box, ref.nextSibling);
    } else {
      var primerBox = inner.querySelector('.st-box');
      if (primerBox && primerBox.parentNode === inner) {
        inner.insertBefore(box, primerBox);
      } else {
        inner.appendChild(box);
      }
    }
  }

  /* ══ v14.59→14.62 · LA NOTIFICACIÓN DEL FUEGO, A TU GUSTO ════
     OPCIÓN A · DESDE SU LUGAR ('sitio') — orden del Director: «el
     fuego vaya como desde su lugar, desde donde está puesto el
     número hasta el número de fuego de la esquina, pero sin el
     icono de la llama ese que has dibujado»: directo de su fila
     al contador, el +X del motor, SIN llama.
     OPCIÓN B · TOUR SPOTLIGHT ('tour') — baja a la cuna del +5 del
     bautismo y sube por SU Bézier al contador: «va desde donde
     está escrito hacia abajo y luego vuelve hacia arriba».
     SOLO la notificación del fuego: el desbloqueo y el volver
     comparten SU selector; el monje vive su ritual propio. */
  function notifValor() {
    /* v14.62 · 'sitio' (DESDE SU LUGAR, directo de su fila — el
       valor legado 'arriba' migra aquí) o 'tour'. Por defecto,
       'sitio': la preferencia subrayada del Director. */
    var v = ls().notifVuelo;
    return v === 'tour' ? 'tour' : 'sitio';
  }
  function construirNotif(inner) {
    if (inner.querySelector('[data-r123-notif]')) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
    var box = caja(inner, 'data-r123-notif',
        'La notificación del fuego (El Amanecer)',
        'Cómo viaja cada recompensa de la lista hasta el contador de tu casa. TOCA el viaje. (El desbloqueo, el monje y los pases tienen sus propios ajustes.)');
    var seg = document.createElement('div');
    seg.className = 'r123-opts';
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'Animación de la notificación del fuego');
    var bSitio = boton('r123-opt', 'DESDE SU LUGAR', 'Directo: vuela de su fila hasta el contador, sin llama');
    var bTour = boton('r123-opt', 'TOUR SPOTLIGHT', 'Desde abajo: baja a la cuna del bautismo y sube al contador');
    seg.appendChild(bSitio);
    seg.appendChild(bTour);
    box.appendChild(seg);
    var est = document.createElement('div');
    est.className = 'r123-estado';
    box.appendChild(est);
    function elegir(v) {
      vib(6);
      var s = ls();
      s.notifVuelo = v;
      lsWrite(s);
      decir('notifVuelo', v);
      pintar();
    }
    bSitio.addEventListener('click', function () { elegir('sitio'); });
    bTour.addEventListener('click', function () { elegir('tour'); });
    function pintar() {
      var v = notifValor();
      bSitio.classList.toggle('on', v === 'sitio');
      bTour.classList.toggle('on', v === 'tour');
      bSitio.setAttribute('aria-checked', v === 'sitio' ? 'true' : 'false');
      bTour.setAttribute('aria-checked', v === 'tour' ? 'true' : 'false');
      var txt = 'ELEGIDO: ' + (v === 'tour'
          ? 'TOUR SPOTLIGHT — desde abajo' : 'DESDE SU LUGAR — directo de su fila');
      if (est.textContent !== txt) est.textContent = txt;
    }
    pintar();
    box.__r123pintarNotif = pintar;
    /* junto al selector del desbloqueo (la familia de VISUAL) */
    var ref = inner.querySelector('[data-r123-vuelo]') ||
        inner.querySelector('[data-r122]') ||
        inner.querySelector('[data-r120]');
    if (ref && ref.parentNode === inner) {
      inner.insertBefore(box, ref.nextSibling);
    } else {
      var primerBox = inner.querySelector('.st-box');
      if (primerBox && primerBox.parentNode === inner) {
        inner.insertBefore(box, primerBox);
      } else {
        inner.appendChild(box);
      }
    }
  }

  /* ══ 2 · P5.4 · LA AMPLIACIÓN DE LA FOTO (FUNCIONES) ═════════ */
  function zoomValor() {
    var v = ls().fotoZoom;
    return v === 'off' ? 'off' : 'on';
  }
  function construirZoom(inner) {
    if (inner.querySelector('[data-r123-zoom]')) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
    var box = caja(inner, 'data-r123-zoom',
        'Ampliación de la fotografía',
        'El pellizco (zoom temporal que vuelve al soltar) y el doble toque (ampliación que se queda, con arrastre a un dedo) sobre la foto de tu casa. TOCA para activarlos o desactivarlos.');
    var seg = document.createElement('div');
    seg.className = 'r123-opts';
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'Gestos de ampliación de la fotografía');
    var bOn = boton('r123-opt', 'ACTIVADOS', 'Pellizco y doble toque vivos en la foto de la home');
    var bOff = boton('r123-opt', 'DESACTIVADOS', 'La foto queda fija: los gestos son de la casa');
    seg.appendChild(bOn);
    seg.appendChild(bOff);
    box.appendChild(seg);
    var est = document.createElement('div');
    est.className = 'r123-estado';
    box.appendChild(est);
    function elegir(v) {
      vib(6);
      var s = ls();
      s.fotoZoom = v;
      lsWrite(s);
      decir('fotoZoomPref', v);
      pintar();
    }
    bOn.addEventListener('click', function () { elegir('on'); });
    bOff.addEventListener('click', function () { elegir('off'); });
    function pintar() {
      var v = zoomValor();
      bOn.classList.toggle('on', v === 'on');
      bOff.classList.toggle('on', v === 'off');
      bOn.setAttribute('aria-checked', v === 'on' ? 'true' : 'false');
      bOff.setAttribute('aria-checked', v === 'off' ? 'true' : 'false');
      var txt = 'GESTOS: ' + (v === 'on' ? 'ACTIVADOS' : 'DESACTIVADOS');
      if (est.textContent !== txt) est.textContent = txt;
    }
    pintar();
    box.__r123pintar = pintar;
    /* entre las primeras opciones de FUNCIONES (tras el buscador
       si vive, como las simulaciones del taller) */
    var find = inner.querySelector('.st-find');
    if (find && find.nextSibling) {
      inner.insertBefore(box, find.nextSibling);
      return;
    }
    var primero = inner.firstElementChild;
    if (primero) inner.insertBefore(box, primero);
    else inner.appendChild(box);
  }

  /* ══ 3 · P9 · LA FORJA, SIN SPOILER ══════════════════════════ */
  /* La Forja se revela con el primer bloque pagado (forjaVista
     viaja con la verdad del motor). Hasta entonces: la fila de
     FUNCIONES no nace y las notas que la citan callan. */
  function forjaVista() {
    return ls().forjaVista === true;
  }
  function velarForja() {
    if (forjaVista()) return;
    /* (a) la fila de FUNCIONES «La forja» */
    var inner = document.querySelector('.settings-inner');
    if (inner) {
      var rows = inner.querySelectorAll('.st-row');
      for (var i = 0; i < rows.length; i++) {
        var t = rows[i].querySelector('.t');
        if (t && (t.textContent || '').trim().toLowerCase() === 'la forja') {
          if (rows[i].getAttribute('data-r123-velada') !== '1') {
            rows[i].setAttribute('data-r123-velada', '1');
            rows[i].style.display = 'none';
          }
        }
      }
    }
    /* (b) las notas de los selectores de llama que la citan (el
       bundle las pinta con .s / .note: se apagan hasta el
       descubrimiento — sin sustituir su texto por otro que revele
       lo mismo, que también estaba prohibido). */
    var notas = document.querySelectorAll('.lab-law-chips .s, .st-box .s, .st-row .s');
    for (var j = 0; j < notas.length; j++) {
      var n = notas[j];
      var txt = (n.textContent || '');
      if (txt.toLowerCase().indexOf('forja') >= 0) {
        if (n.getAttribute('data-r123-velada') !== '1') {
          n.setAttribute('data-r123-velada', '1');
          n.setAttribute('data-r123-html', n.innerHTML);
          n.style.display = 'none';
        }
      }
    }
    /* (c) el copy premium «ganarlo en la forja (24 h) o…» */
    var premiums = document.querySelectorAll('.s, .st-sub, .pe-note');
    for (var k = 0; k < premiums.length; k++) {
      var p = premiums[k];
      var pt = (p.textContent || '');
      if (pt.toLowerCase().indexOf('ganarlo en la forja') >= 0) {
        if (p.getAttribute('data-r123-velada') !== '1') {
          p.setAttribute('data-r123-velada', '1');
          p.style.display = 'none';
        }
      }
    }
  }
  function desvelarForja() {
    /* el descubrimió llegó (forjaVista): todo lo velado respira */
    var veladas = document.querySelectorAll('[data-r123-velada]');
    for (var i = 0; i < veladas.length; i++) {
      var el = veladas[i];
      el.style.display = '';
      el.removeAttribute('data-r123-velada');
    }
  }

  /* ══ 4 · P11 · LA FECHA (Y LA HORA) QUE NO SALTA ═════════════ */
  var K_FIT = 'fuego.r123.fit';
  function fitLeer() {
    try { return JSON.parse(localStorage.getItem(K_FIT) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function fitEscribir(o) {
    try { localStorage.setItem(K_FIT, JSON.stringify(o)); } catch (e) {}
  }
  function claveFit(texto) {
    /* la clave vive con el texto y el ancho del lienzo: rota la
       pantalla o cambia el día → clave nueva (medición nueva). */
    return (texto || '').trim() + '@' + Math.round(window.innerWidth || 0);
  }
  function plantarFecha(el) {
    try {
      if (!el || el.getAttribute('data-r123-fit') === '1') return;
      el.setAttribute('data-r123-fit', '1');
      var fits = fitLeer();
      var c = fits[claveFit(el.textContent)];
      if (c && c.fs) {
        var fsSano = Math.min(parseFloat(c.fs) || 12, 15);
        if (fsSano >= 11) el.style.fontSize = fsSano + 'px';
      }
    } catch (e) {}
  }
  function plantarHora(el) {
    try {
      if (!el || el.getAttribute('data-r123-fit') === '1') return;
      el.setAttribute('data-r123-fit', '1');
      var fits = fitLeer();
      var c = fits['h:' + claveFit(el.textContent)];
      if (!c || !c.css) return;
      /* v14.61 · §8 EL AJUSTE VIVE EN EL ENVOLTORIO — r88 aplica su
         letterSpacing/scaleX al span interno (.r88-gemela), NO al
         reloj: la v14.58 plantaba el css en el reloj mismo y el
         envoltorio nacía SIN él → el reloj saltaba igual al volver
         a la home. Hoy la siembra crea/adopta el envoltorio (el
         mismo que r88 usará) y planta AHÍ el ajuste cacheado —
         antes del primer paint, letra por letra como la fecha. */
      var wrap = el.querySelector(':scope > .r88-gemela') || el.__r88w;
      if (!wrap) {
        var suelto = null;
        for (var i = 0; i < el.childNodes.length; i++) {
          var n = el.childNodes[i];
          if (n.nodeType === 3 && (n.textContent || '').trim() &&
              n.parentNode === el) { suelto = n; break; }
        }
        if (!suelto) return; /* sin texto aún: r88 lo hará a su hora */
        wrap = document.createElement('span');
        wrap.className = 'r88-gemela';
        wrap.style.display = 'inline-block';
        wrap.style.transformOrigin = 'left center';
        el.insertBefore(wrap, suelto);
        wrap.appendChild(suelto);
        el.__r88w = wrap;
      }
      wrap.style.cssText = wrap.style.cssText + ';' + c.css +
          'display:inline-block;transform-origin:left center;';
    } catch (e) {}
  }
  function cosecharAjustes() {
    try {
      var d = document.querySelector('.home-date');
      var h = document.querySelector('.home-time, .home-clock, .home-hora');
      if (!d && !h) return;
      var fits = fitLeer();
      var cambio = false;
      if (d) {
        var fs = parseFloat((d.style.fontSize || ''));
        if (fs > 0 && (d.getAttribute('data-r123-visto') !== d.textContent)) {
          d.setAttribute('data-r123-visto', d.textContent);
          if (fs >= 11 && fs <= 15) {
            fits[claveFit(d.textContent)] = { fs: fs };
          } else {
            try { delete fits[claveFit(d.textContent)]; } catch (e) {}
          }
          cambio = true;
        }
      }
      if (h && h.style) {
        /* v14.61 · §8 LA COSECHA TAMBIÉN VIVE EN EL ENVOLTORIO —
           el ajuste real de r88 está en el span .r88-gemela: la
           v14.58 miraba el reloj (siempre vacío) y NUNCA aprendía
           — la caché de la hora nacía muerta y el reloj saltaba
           en cada re-montaje de la home. Hoy se cosecha del sitio
           de verdad. */
        var w88 = (h.querySelector && h.querySelector(':scope > .r88-gemela')) || h.__r88w;
        var hSt = w88 && w88.style ? w88.style : h.style;
        if (hSt && (hSt.letterSpacing || hSt.transform)) {
          var css = '';
          if (hSt.letterSpacing) css += 'letter-spacing:' + hSt.letterSpacing + ';';
          if (hSt.transform) css += 'transform:' + hSt.transform + ';';
          if (h.getAttribute('data-r123-visto') !== h.textContent) {
            h.setAttribute('data-r123-visto', h.textContent);
            fits['h:' + claveFit(h.textContent)] = { css: css };
            cambio = true;
          }
        }
      }
      if (cambio) fitEscribir(fits);
    } catch (e) {}
  }
  /* el nacimiento fresco: plantar ANTES del paint (microtask) */
  /* v14.61 · §8 LA GUARDA DE HIDRATACIÓN — el PRIMER nacimiento del
     reloj en cada carga es el de la hidratación de React: crear el
     envoltorio ahí rompería el match (React error #418, el de
     siempre). Sólo los RE-NACIMIENTOS (volver a la home: el caso
     real del salto) se siembran — y siempre que exista un ajuste
     cacheado que plantar. */
  var primerNacimientoReloj = true;
  var obsNacer;
  try {
    obsNacer = new MutationObserver(function () {
      try {
        var d = document.querySelector('.home-date');
        if (d) plantarFecha(d);
        var h = document.querySelector('.home-time, .home-clock, .home-hora');
        if (h) {
          if (primerNacimientoReloj) {
            primerNacimientoReloj = false; /* la hidratación es suya */
          } else {
            plantarHora(h);
          }
        }
      } catch (e) {}
    });
    obsNacer.observe(document.body, { childList: true, subtree: true });
  } catch (e) {}
  /* la cosecha (aprendizaje del ajuste final) late con calma */
  setInterval(function () { try { cosecharAjustes(); } catch (e) {} }, 900);
  /* el atributo style de la fecha también dispara la cosecha ya:
     el componente aplica su ajuste en un frame — lo atrapamos. */
  try {
    new MutationObserver(function () {
      try { cosecharAjustes(); } catch (e) {}
    }).observe(document.body, { attributes: true, attributeFilter: ['style'], subtree: true });
  } catch (e) {}

  /* ══ EL LATIDO ══════════════════════════════════════════════ */
  function escanearVisual() {
    var inner = document.querySelector('.settings-inner');
    var title = document.querySelector('.st-bar-title');
    if (!inner) return;
    var t = title ? (title.textContent || '').trim() : '';
    if (t === 'VISUAL') {
      construirVuelo(inner);
      try { construirNotif(inner); } catch (e) {}
      var box = inner.querySelector('[data-r123-vuelo]');
      if (box) {
        var idx = Array.prototype.indexOf.call(inner.children, box);
        if (idx > 4) {
          var ref = inner.querySelector('[data-r122]') ||
              inner.querySelector('[data-r120]');
          /* v14.58 · LA LEY DEL VIGILÍA PACÍFICO — insertBefore con
             el nodo ya en su sitio dispara igualmente una mutación
             y el propio MO se dispara a sí mismo PARA SIEMPRE (la
             causa del cuelgue de VISUAL, cazado en el banco). Sólo
             se mueve si de verdad no está tras su ancla. */
          if (ref && box.previousElementSibling !== ref) {
            inner.insertBefore(box, ref.nextSibling);
          }
        }
        try { if (box.__r123pintar) box.__r123pintar(); } catch (e) {}
      }
    }
  }
  function escanearFunciones() {
    var inner = document.querySelector('.settings-inner');
    var title = document.querySelector('.st-bar-title');
    if (!inner) return;
    var t = title ? (title.textContent || '').trim() : '';
    if (t !== 'FUNCIONES') return;
    construirZoom(inner);
    var box = inner.querySelector('[data-r123-zoom]');
    if (box) {
      try { if (box.__r123pintar) box.__r123pintar(); } catch (e) {}
    }
  }
  function latido() {
    try { escanearVisual(); } catch (e) { try { window.__r123err = 'visual:' + e; } catch (x) {} }
    try { escanearFunciones(); } catch (e) { try { window.__r123err = 'func:' + e; } catch (x) {} }
    try { forjaVista() ? desvelarForja() : velarForja(); } catch (e) { try { window.__r123err = 'forja:' + e; } catch (x) {} }
  }
  try { latido(); } catch (e) {}
  setInterval(latido, 1200);
  /* sonda de depuración (banco) — la convención de r121 */
  window.__r123sonda = function () {
    return {
      vuelo: !!document.querySelector('[data-r123-vuelo]'),
      notif: !!document.querySelector('[data-r123-notif]'),
      zoom: !!document.querySelector('[data-r123-zoom]'),
      titulo: (document.querySelector('.st-bar-title')||{}).textContent || null,
      err: window.__r123err || null
    };
  };
  /* LA TÉCNICA SERENA (obligatoria desde el cuelgue del banco): el
     latido por mutación viaja CON DEBOUNCE — un MO directo a
     latido() multiplicaba cada mutación en bucle de microtasks. */
  var _pend = false;
  function _alCambiar() {
    if (_pend) return;
    _pend = true;
    setTimeout(function () {
      _pend = false;
      try { latido(); } catch (e) {}
    }, 140);
  }
  try {
    new MutationObserver(_alCambiar)
        .observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
