/* ════════════════════════════════════════════════════════════════
   FUEGO R102 · LA CASA DE SIEMPRE — v14.20.0
   ────────────────────────────────────────────────────────────────
   La base es la v14.13 que el Director ama: NADA de su estética se
   toca. Esta ley solo ordena, guarda y completa:
     1 · EL ORDEN QUE SE ENTIENDE — VISUAL y FUNCIONES en su sitio
         (orden psicológico, flex order: cero cambio visual).
     2 · LAS PUERTAS DE ADRIEL — 7 toques al nombre del creador
         abren las puertas del desarrollo (y un Premium simulado
         para verlo todo). Fuera de ahí, la casa queda limpia.
     3 · LO MUERTO, MUERTO — «Personalizar la casa» sale del
         altar PARA SIEMPRE.
     4 · EL MONJE A SU HORA — su recordatorio ya funciona de
         verdad: a su hora, la casa se cierra sola (una vez al día).
     5 · LA SANGRE FRÍA con LA LEY DEL MARGEN — el encuadre,
         medido píxel a píxel: la ventana JAMÁS sale del margen
         de la foto; y si un estado legado la dejara menor que
         la ventana, la geometría la engría hasta cubrirla.
   Cero bucles por frame: vigías aplazados, como la casa manda.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r102) return; // idempotente
  window.__r102 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';
  var DEV_KEY = 'r102.dev';
  var MONK_KEY = 'r102.monje';

  function ls() {
    try { return JSON.parse(localStorage.getItem(STATE_KEY) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function lsWrite(s) {
    try { localStorage.setItem(STATE_KEY, JSON.stringify(s)); } catch (e) {}
  }
  function vibrate(p) {
    try { if (navigator.vibrate) navigator.vibrate(p); } catch (e) {}
  }

  /* ── 0 · LAS PUERTAS: el cuerpo lo sabe ANTES que nada ──────── */
  function devOn() {
    try { return localStorage.getItem(DEV_KEY) === '1'; } catch (e) { return false; }
  }
  function applyDevClass() {
    document.documentElement.classList.toggle('r102-dev', devOn());
  }
  applyDevClass();

  /* ── 1 · EL ORDEN QUE SE ENTIENDE ──────────────────────────────
     flex order sobre .settings-inner (que ya es flex column): el
     altar se ve IGUAL, solo que cada cosa vive donde debe.
     VISUAL  = espejo de la home: llama → aire → voz → foto →
               frase → racha → las cuatro → detalles → dock →
               velo → barra del sistema.
     FUNCIONES = el ritual (monje) → la economía (pases) → los
               muros → las herramientas → el peligro, al final. */
  var ORDEN_VISUAL = {
    'Color llama': 1, 'Atmósfera de tu casa': 2, 'Las fuentes': 3,
    'Esquinas de la foto': 4, 'Tu frase motivadora': 5,
    'Racha de consistencia': 6, 'Las cuatro en la home': 7,
    'Los detalles de tu casa': 8, 'El dock de abajo': 9,
    'El velo del pase': 10, 'La barra de estado': 11
  };
  var ORDEN_FUNCIONES = {
    'Recordatorio del monje': 1, 'Las redes sociales piden pase': 2,
    'Quitar la espera de pases': 3, 'Tu pase a medida': 4,
    'Motivo del pase': 5, 'Vibración del peaje': 6, 'Los horarios': 7,
    'Lista negra': 8, 'El gesto del zoom': 9, 'Historial de la Rosa': 10,
    'Las cuatro apps': 11, 'El cajón de apps': 12, 'La forja': 13,
    'Restaurar la casa': 14
  };

  function tituloDe(el) {
    var t = el.querySelector('.t') || el.querySelector('.r84-t');
    if (!t) return '';
    /* solo el texto propio: los candados (« PREMIUM») viven en spans
       hermanos y NO son parte del título */
    var txt = '';
    for (var i = 0; i < t.childNodes.length; i++) {
      if (t.childNodes[i].nodeType === 3) txt += t.childNodes[i].nodeValue;
    }
    return txt.trim();
  }

  function ordenarAltar() {
    var title = document.querySelector('.st-bar-title');
    var inner = document.querySelector('.settings-inner');
    if (!title || !inner) return;
    var t = (title.textContent || '').trim();
    var mapa = t === 'VISUAL' ? ORDEN_VISUAL : t === 'FUNCIONES' ? ORDEN_FUNCIONES : null;
    if (!mapa) return;
    var kids = inner.children;
    for (var i = 0; i < kids.length; i++) {
      var el = kids[i];
      if (el.hasAttribute('data-r97')) { el.style.order = '90'; continue; }
      if (el.classList.contains('st-premium-on')) { el.style.order = '0'; continue; }
      if (el.hasAttribute('data-r86')) { el.style.order = '-2'; continue; }
      if (el.getAttribute('data-r84') === 'fire') { el.style.order = '-1'; continue; }
      var tit = tituloDe(el);
      el.style.order = (tit && mapa[tit]) ? String(mapa[tit]) : '60';
    }
  }

  /* ── 2 · LAS PUERTAS DE ADRIEL ───────────────────────────────── */
  var toastEl = null, toastTimer = 0;
  function toast(html) {
    try {
      if (!toastEl || !toastEl.isConnected) {
        toastEl = document.createElement('div');
        toastEl.className = 'r102-toast';
        document.body.appendChild(toastEl);
      }
      toastEl.innerHTML = html;
      toastEl.classList.add('show');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(function () { toastEl.classList.remove('show'); }, 2600);
    } catch (e) {}
  }

  var toques = 0, toqueTimer = 0;
  function abrirPuertas() {
    try { localStorage.setItem(DEV_KEY, '1'); } catch (e) {}
    applyDevClass();
    vibrate([0, 30, 60, 30]);
    construirPanel();
  }
  function cerrarPuertas() {
    try { localStorage.setItem(DEV_KEY, '0'); } catch (e) {}
    applyDevClass();
    var p = document.querySelector('.r102-panel');
    if (p && p.parentNode) p.parentNode.removeChild(p);
    vibrate(18);
  }

  function puertaAdriel() {
    var name = document.querySelector('.about-name');
    if (!name || name.__r102puerta) return;
    name.__r102puerta = 1;
    name.addEventListener('click', function () {
      toques++;
      clearTimeout(toqueTimer);
      toqueTimer = setTimeout(function () { toques = 0; }, 2200);
      if (devOn()) return;
      /* v14.65 · §5 — SIETE TOQUES SILENCIOSOS (orden del Director:
         «no aparece ningún toast, ningún aviso de progreso, no se
         muestra cuántos toques faltan»). La ventana de 2,2 s sigue
         viva: la protección contra activaciones accidentales intacta. */
      if (toques >= 7) { toques = 0; abrirPuertas(); return; }
    });
  }

  /* el panel del director — vive en la pantalla del creador */
  function filaSwitch(titulo, getOn, onFlip, nota) {
    var row = document.createElement('div');
    row.className = 'r102-prow';
    var mid = document.createElement('div');
    mid.className = 'r102-pmid';
    var t = document.createElement('div');
    t.className = 'r102-pt';
    t.textContent = titulo;
    mid.appendChild(t);
    if (nota) {
      var n = document.createElement('div');
      n.className = 'r102-pn';
      n.textContent = nota;
      mid.appendChild(n);
    }
    var sw = document.createElement('button');
    sw.type = 'button';
    sw.className = 'st-switch r102-sw';
    sw.setAttribute('role', 'switch');
    var knob = document.createElement('span');
    knob.className = 'knob';
    sw.appendChild(knob);
    function pinta() {
      var on = getOn();
      sw.classList.toggle('on', !!on);
      sw.setAttribute('aria-checked', on ? 'true' : 'false');
    }
    sw.addEventListener('click', function (ev) {
      ev.stopPropagation();
      onFlip();
      pinta();
    });
    pinta();
    row.appendChild(mid);
    row.appendChild(sw);
    return row;
  }

  function recarga(mensaje) {
    toast(mensaje);
    setTimeout(function () { try { location.reload(); } catch (e) {} }, 650);
  }

  function construirPanel() {
    var inner = document.querySelector('.about-inner');
    if (!inner) return;
    if (inner.querySelector('.r102-panel')) return;
    if (!devOn()) return;
    var p = document.createElement('div');
    p.className = 'r102-panel';
    var h = document.createElement('div');
    h.className = 'r102-ph';
    h.textContent = 'LAS PUERTAS DEL DIRECTOR';
    p.appendChild(h);
    p.appendChild(filaSwitch('PREMIUM SIMULADO',
      function () { return !!ls().premium; },
      function () {
        var s = ls(); s.premium = !s.premium; lsWrite(s);
        recarga(s.premium ? 'PREMIUM · ON' : 'PREMIUM · OFF');
      },
      'Ver la casa como la ve un premium'));
    var cajon = document.createElement('button');
    cajon.type = 'button';
    cajon.className = 'r102-prow r102-pbtn';
    var cm = document.createElement('div');
    cm.className = 'r102-pmid';
    var ct = document.createElement('div');
    ct.className = 'r102-pt';
    ct.textContent = 'AJUSTES DE DESARROLLO';
    cm.appendChild(ct);
    var cn = document.createElement('div');
    cn.className = 'r102-pn';
    cn.textContent = 'El cajón entero, sin filtro';
    cm.appendChild(cn);
    cajon.appendChild(cm);
    var flecha = document.createElement('span');
    flecha.className = 'r102-flecha';
    flecha.textContent = '→';
    cajon.appendChild(flecha);
    cajon.addEventListener('click', function (ev) {
      ev.stopPropagation();
      /* por la UI REAL: volver al altar y abrir la puerta del cajón */
      var atras = document.querySelector('.drawer-back') || document.querySelector('.st-bar-back');
      if (atras) { try { atras.click(); } catch (e) {} }
      setTimeout(function () {
        var btn = document.querySelector('.es-dev');
        if (btn) { try { btn.click(); } catch (e) {} }
      }, 620);
    });
    p.appendChild(cajon);
    var cerrar = document.createElement('button');
    cerrar.type = 'button';
    cerrar.className = 'r102-cerrar';
    cerrar.textContent = 'CERRAR LAS PUERTAS';
    cerrar.addEventListener('click', function (ev) {
      ev.stopPropagation();
      cerrarPuertas();
    });
    p.appendChild(cerrar);
    inner.appendChild(p);
  }

  /* ── 4 · EL MONJE A SU HORA ──────────────────────────────────── */
  function hoy() {
    var d = new Date();
    return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
  }
  function enVentana(hhmm) {
    var m = /^(\d{1,2}):(\d{2})$/.exec(String(hhmm || ''));
    if (!m) return false;
    var ahora = new Date();
    var mins = ahora.getHours() * 60 + ahora.getMinutes();
    var inicio = parseInt(m[1], 10) * 60 + parseInt(m[2], 10);
    var fin = inicio + 59;
    return mins >= inicio && mins <= fin;
  }
  function enHomeSerena() {
    if (!document.querySelector('.home-anchor')) return false;
    if (document.querySelector('.photo-editor, .fe-dialog, .st-drawer')) return false;
    return true;
  }
  function vigilarMonje() {
    try {
      var s = ls();
      if (!s.monkHour) return;
      if (localStorage.getItem(MONK_KEY) === hoy()) return;
      if (!enVentana(s.monkHour)) return;
      if (!enHomeSerena()) return;
      var llama = document.querySelector('.home-flame-box');
      if (!llama) return;
      try { localStorage.setItem(MONK_KEY, hoy()); } catch (e) {}
      vibrate([0, 40, 80, 40]);
      /* EL GESTO DE LA CASA: mantener la llama 720 ms — el monje
         llega por la puerta real, no por un atajo interno */
      var r = llama.getBoundingClientRect();
      var x = r.left + r.width / 2, y = r.top + r.height / 2;
      try {
        llama.dispatchEvent(new PointerEvent('pointerdown', { pointerId: 9, clientX: x, clientY: y, bubbles: true, pointerType: 'touch', isPrimary: true, pressure: .5 }));
        setTimeout(function () {
          try { llama.dispatchEvent(new PointerEvent('pointerup', { pointerId: 9, clientX: x, clientY: y, bubbles: true, pointerType: 'touch' })); } catch (e) {}
        }, 720);
      } catch (e) {}
    } catch (e) {}
  }
  setInterval(vigilarMonje, 20000);
  document.addEventListener('visibilitychange', function () {
    if (!document.hidden) setTimeout(vigilarMonje, 400);
  });


  /* ── 5 · LA SANGRE FRÍA con LA LEY DEL MARGEN ──────────────── */
  var escribiendo = false;
  function leerTransform(el) {
    var t = (el.style && el.style.transform) || '';
    var m = /translate\((-?[\d.]+)%,\s*(-?[\d.]+)%\)\s*scale\(([\d.]+)\)/.exec(t);
    if (!m) return null;
    return { fx: parseFloat(m[1]), fy: parseFloat(m[2]), z: parseFloat(m[3]), raw: t };
  }
  function corregir(mover) {
    return; /* v14.51 · MUERTA: el estado manda, no los píxeles del vuelo */
    if (escribiendo) return;
    /* v14.28 · LA VENTANA ES EL PADRE (causa raíz de «se puede seguir
       metiendo margen fuera de la foto»). La ley medía la foto contra
       la PROPIA caja del encuadre — pero esa caja viaja CON el
       transform: al arrastrarla fuera, foto y caja se mueven JUNTAS y
       la comparación nunca ve el hueco (la ley era CIEGA al escape).
       La ventana real — la que ve el ojo — es el PADRE sin transformar
       (.pe-crop-frame / .anchor-mat): contra ella se mide ahora. */
    var vent = mover.parentElement;
    var wr = (vent && vent.getBoundingClientRect)
        ? vent.getBoundingClientRect()
        : mover.getBoundingClientRect();
    if (wr.width < 2 || wr.height < 2) wr = mover.getBoundingClientRect();
    var img = mover.querySelector('img');
    if (!img || wr.width < 2 || wr.height < 2) return;
    if (!(img.naturalWidth > 0)) return;
    /* v14.39 · LA LEY ESPERA LA FOTO — mientras la nueva imagen
       decodifica (complete=false) la ley calla: el parpadeo nacía
       de pelear contra React con la geometría a medio mudar. La
       ley solo corrige sobre fotos ya asentadas. */
    if (!img.complete) return;
    var tf = leerTransform(mover);
    if (!tf) return;
    var ir = img.getBoundingClientRect();
    /* v14.20 · LA LEY DEL MARGEN: si la foto fuera MENOR que la
       ventana (estado legado envenenado, zoom < 1 de una casa
       vieja), la geometría la ENGRÍE hasta cubrirla y la centra.
       El encuadre jamás sale del margen de la foto elegida. */
    var huecoX = (wr.width - ir.width) > 1.5;
    var huecoY = (wr.height - ir.height) > 1.5;
    if (huecoX || huecoY) {
      var f = Math.max(wr.width / Math.max(ir.width, .5),
                       wr.height / Math.max(ir.height, .5));
      var nz = Math.max(1, +((tf.z * f).toFixed(3)));
      escribiendo = true;
      mover.style.transform = 'translate(0%, 0%) scale(' + nz + ')';
      requestAnimationFrame(function () { escribiendo = false; });
      return;
    }
    var dx = 0, dy = 0;
    if (ir.left - wr.left > 0.75) dx -= (ir.left - wr.left);
    else if ((wr.right - ir.right) > 0.75) dx += (wr.right - ir.right);
    if (ir.top - wr.top > 0.75) dy -= (ir.top - wr.top);
    else if ((wr.bottom - ir.bottom) > 0.75) dy += (wr.bottom - ir.bottom);
    if (Math.abs(dx) < 0.5 && Math.abs(dy) < 0.5) return;
    var nfx = tf.fx + (dx / wr.width) * 100;
    var nfy = tf.fy + (dy / wr.height) * 100;
    escribiendo = true;
    mover.style.transform = 'translate(' + nfx + '%, ' + nfy + '%) scale(' + tf.z + ')';
    requestAnimationFrame(function () { escribiendo = false; });
  }
  function modoEncuadreCasa() {
    var s = ls();
    var modo = s.photoMode || ((Number(s.photoZoom) <= 0 || s.photoZoom === undefined) ? 'entera' : 'encuadre');
    return modo === 'encuadre';
  }
  function sangreFria() {
    try {
      var modoSeg = document.querySelector('.pe2-modos');
      if (modoSeg && modoSeg.classList.contains('m-encuadre')) {
        var ed = document.querySelector('.pe-crop-frame .enc-move');
        if (ed) corregir(ed);
      }
      var home = document.querySelector('.anchor-mat .enc-move');
      if (home && modoEncuadreCasa()) corregir(home);
    } catch (e) {}
  }
  setInterval(sangreFria, 700);

  /* ── v14.26 · EL CLAMP AL SOLTAR (auditoría foto): la ley del
     margen corrige cada 700 ms — el hueco peor era ver el borde
     descubierto un instante tras soltar el encuadre. Ahora el
     dedo al soltar pide la corrección YA (el interval queda como
     red de seguridad, como siempre). ─────────────────────────── */
  document.addEventListener('pointerup', function () {
    setTimeout(function () { try { sangreFria(); } catch (e) {} }, 30);
  }, true);
  document.addEventListener('pointercancel', function () {
    setTimeout(function () { try { sangreFria(); } catch (e) {} }, 30);
  }, true);

  /* ── v14.28 · EL MARGEN VIVO (queja del Director: «al encuadrar
     puedes seguir metiendo margen fuera de la foto, lo cual no se
     debería poder hacer»). La ley corregía cada 700ms y al soltar —
     pero DURANTE el arrastre/pellizco el transform seguía al dedo
     libremente y la foto dejaba huecos a su alrededor. Ahora la ley
     vive CON el gesto: mientras hay dedos sobre el encuadre, un lazo
     rAF corrige el transform DESPUÉS de que la app lo escriba (mismo
     fotograma) — la foto se queda pegada a su margen en TODO
     momento, arrastrando o pellizcando. El lazo sigue vivo 160ms
     tras el último dedo (la app puede re-escribir al soltar) y luego
     muere: cero trabajo en reposo. ───────────────────────────── */
  var dedosEncuadre = 0;
  var lazoVivo = false;
  function esZonaEncuadre(t) {
    try {
      return !!(t && t.closest && t.closest('.enc-move, .pe-crop-frame, .anchor-mat'));
    } catch (e) { return false; }
  }
  document.addEventListener('pointerdown', function (e) {
    if (!esZonaEncuadre(e.target)) return;
    dedosEncuadre++;
    if (!lazoVivo) { lazoVivo = true; pasoVivo(); }
  }, true);
  function pasoVivo() {
    if (!lazoVivo) return;
    try { sangreFria(); } catch (e) {}
    requestAnimationFrame(pasoVivo);
  }
  document.addEventListener('pointerup', function () {
    if (dedosEncuadre > 0) dedosEncuadre--;
    /* gracia de 160ms: la app puede re-escribir el transform al
       soltar (settle) — el lazo sigue velando un instante más */
    setTimeout(function () {
      if (dedosEncuadre <= 0) {
        try { sangreFria(); } catch (e) {}
        lazoVivo = false;
      }
    }, 160);
  }, true);
  document.addEventListener('pointercancel', function () {
    if (dedosEncuadre > 0) dedosEncuadre--;
    setTimeout(function () {
      if (dedosEncuadre <= 0) {
        try { sangreFria(); } catch (e) {}
        lazoVivo = false;
      }
    }, 160);
  }, true);

  /* ── el vigía barato ─────────────────────────────────────────── */
  var pend = false;
  function escanear() {
    applyDevClass();   /* la hidratación puede pisar el <html>: se re-afirma, como fp-fit */
    puertaAdriel();
    construirPanel();
    ordenarAltar();
    sangreFria();
  }
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { escanear(); } catch (e) {}
    }, 120);
  }
  try {
    new MutationObserver(alCambiar).observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  escanear();
  [300, 1200, 3000, 6000].forEach(function (t) {
    setTimeout(function () { try { applyDevClass(); escanear(); } catch (e) {} }, t);
  });
})();
