/* ════════════════════════════════════════════════════════════════
   FUEGO R83 · LA CASA RESPIRA — LA CAPA DE CONDUCTA
   ────────────────────────────────────────────────────────────────
   Un solo oficio, y barato (la lección de r82 aprendida: NADA de
   observar atributos de estilo en el árbol entero — cada escritura
   propia re-disparaba el observer y robaba frames a la llama):
   MEDIR la banda y encenderla.
     · --r83-h / --r83-firew / --r83-numh, medidas del box REAL
       (offsetHeight/offsetWidth: px de layout, inmunes al escala-
       do de la vista previa) → alimentan la min-height del cabezal
       y la calle del día.
     · .r83-band en .home-top (solo si hay llama) → la divisoria,
       el número y el fuego bajan juntos; sin llama, la casa de
       PRIMERA no hereda banda ajena.
   Los ojos: ResizeObserver sobre el box de la llama (dispara SOLO
   si cambia de tamaño de verdad — presets, racha oculta…) y un
   MutationObserver childList (estructural: páginas, cajones). Si
   React reescribe la clase de .home-top, un vigía dedicado la
   devuelve. Nada de bucles: todo con guardas de valor.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r83) return; // idempotente
  window.__r83 = true;

  /* mide un elemento contra un ancestro en px de layout */
  function layoutTop(el, ancestor) {
    var y = 0;
    while (el && el !== ancestor) { y += el.offsetTop; el = el.offsetParent; }
    return y;
  }

  /* EL SASTRE DEL DÍA: su calle se estrecha cuando la llama crece
     (el col del reloj obedece a --r83-firew). Si el día desborda,
     se encoge en vivo — nunca por debajo de 11 px. Enganchado al
     mismo latido que mide la banda: el instante exacto en que la
     calle cambia. (El sastre de r82 vivía de scans periódicos que
     llegaban tarde; este respira con el ResizeObserver.)          */
  function sastreDia() {
    var dias = document.querySelectorAll('.home-date.one-line');
    for (var i = 0; i < dias.length; i++) {
      var el = dias[i];
      var col = el.parentElement;
      if (!col) continue;
      var t = col.clientWidth;
      if (t <= 0) continue;
      var sw = el.scrollWidth;
      if (sw > t + 1) {
        var fs = parseFloat(getComputedStyle(el).fontSize) || 18;
        var nuevo = Math.max(11, Math.floor(fs * t / sw));
        if (el.style.fontSize !== nuevo + 'px') el.style.fontSize = nuevo + 'px';
      }
    }
  }

  var ro = null;        // ResizeObserver de los box de llama
  var classWatchers = []; // vigías de clase en cada .home-top

  function measure() {
    var tops = document.querySelectorAll('.home-top');
    for (var i = 0; i < tops.length; i++) {
      var top = tops[i];
      var col = top.querySelector('.home-fire-col');
      var box = col ? col.querySelector('.home-flame-box') : null;
      if (!box) { top.classList.remove('r83-band'); continue; }
      var num = col.querySelector('.home-fire-num');
      var h = box.offsetHeight;
      var w = box.offsetWidth;
      var nh = (num && num.offsetParent) ? num.offsetHeight : 0; /* racha oculta → 0 */
      if (!h || h < 10) h = 165;   /* LA PERFECTA mientras arranca */
      if (!w || w < 10) w = 121;
      if (!top.classList.contains('r83-band')) top.classList.add('r83-band');
      var st = top.style;
      if (st.getPropertyValue('--r83-h') !== h + 'px') st.setProperty('--r83-h', h + 'px');
      if (st.getPropertyValue('--r83-firew') !== w + 'px') st.setProperty('--r83-firew', w + 'px');
      if (st.getPropertyValue('--r83-numh') !== nh + 'px') st.setProperty('--r83-numh', nh + 'px');
    }
    sastreDia(); /* la calle estrechó: el día se viste del ancho que hay */
  }

  /* re-engancha los ojos a los boxes vivos (la home va y viene) */
  function rewire() {
    try {
      if (ro) ro.disconnect();
      else ro = new ResizeObserver(function () { schedule(); });
      var boxes = document.querySelectorAll('.home-flame-box');
      for (var i = 0; i < boxes.length; i++) ro.observe(boxes[i]);
      for (var j = 0; j < classWatchers.length; j++) classWatchers[j].disconnect();
      classWatchers = [];
      var tops = document.querySelectorAll('.home-top');
      for (var k = 0; k < tops.length; k++) {
        var cw = new MutationObserver(function () { schedule(); });
        cw.observe(tops[k], { attributes: true, attributeFilter: ['class'] });
        classWatchers.push(cw);
      }
    } catch (e) { /* la casa sigue */ }
  }

  var pend = false;
  function schedule() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { measure(); rewire(); } catch (e) { /* nunca en el camino */ }
    }, 150);
  }

  function install() {
    var root = document.body || document.documentElement;
    if (!root || !root.nodeType) return false;
    try {
      var mo = new MutationObserver(schedule); /* SOLO estructura: nada de estilos */
      mo.observe(root, { childList: true, subtree: true });
    } catch (e) { /* sin vigía, la casa sigue con sus timers */ }
    measure(); rewire();
    return true;
  }

  if (!install()) {
    document.addEventListener('DOMContentLoaded', function () { install(); });
  }
  /* arranque + red de seguridad contra re-hidrataciones tardías */
  [120, 400, 1200, 2600].forEach(function (t) {
    setTimeout(function () { try { measure(); sastreDia(); } catch (e) {} }, t);
  });
})();
