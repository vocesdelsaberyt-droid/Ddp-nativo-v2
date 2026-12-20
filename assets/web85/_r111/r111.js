/* ════════════════════════════════════════════════════════════════
   FUEGO R111 · LA CASA AL DEDO — v14.47.0
   ────────────────────────────────────────────────────────────────
   1 · LA BÚSQUEDA CIERRA CON EL TECLADO ENCIMA (swipe abajo real,
       inmune a los robos del IME y la lista).
   2 · LA FOTO '/__photo' CALIENTE (pre-decode al arrancar).
   3 · EL MODO BLANCO Y NEGRO de la casa (gancho CSS: .fuego-bn).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r111) return; // idempotente
  window.__r111 = 1;

  /* ══ 1 · LA BÚSQUEDA CIERRA, TECLADO O NO ══════════════════════
     El recognizer del bundle (pointerdown/up en .f-safe.qs2) muere
     cuando el IME o la lista le roban el gesto a medias. El nuestro
     vive en FASE DE CAPTURA (window, antes que nadie) y decide con
     el MISMO canon (dy > 60 px · dy > 1.5·|dx|), incluso si el
     pointer se cancela: en cuanto el arrastre califica, el foco se
     suelta (el teclado cae) y el input recibe el Escape que el
     bundle traduce como «volver a la home». */
  (function () {
    var vivo = null; // {x, y, ly, lx, ya}
    function esBusqueda() {
      try {
        return !!(document.querySelector('.f-safe.qs2') ||
                  document.querySelector('.qs2'));
      } catch (e) { return false; }
    }
    function cerrar() {
      if (vivo) vivo.ya = true;
      try {
        /* primero el foco: el teclado cae YA (el IME no persigue a
           una búsqueda que se marcha). */
        var a = document.activeElement;
        if (a && a.blur) { try { a.blur(); } catch (e) {} }
        /* el Escape del bundle: e("home") — su propia puerta. */
        var inp = document.querySelector('.qs2-capsule input, ' +
            '.f-safe.qs2 input');
        if (inp) {
          inp.dispatchEvent(new KeyboardEvent('keydown',
              { key: 'Escape', bubbles: true, cancelable: true }));
        }
        /* y si el bundle no escuchó (teclado raro), la puerta de
           las vueltas reales del r110 — jamás se queda colgada. */
        setTimeout(function () {
          try {
            if (document.querySelector('.f-safe.qs2, .qs2')) {
              if (window.__fuegoGoHome) window.__fuegoGoHome();
            }
          } catch (e) {}
        }, 130);
      } catch (e) {}
    }
    window.addEventListener('pointerdown', function (ev) {
      if (!esBusqueda()) { vivo = null; return; }
      if (ev.pointerType === 'mouse') return; // el dedo manda
      vivo = { x: ev.clientX, y: ev.clientY,
               lx: ev.clientX, ly: ev.clientY, ya: false };
    }, true);
    window.addEventListener('pointermove', function (ev) {
      if (!vivo || vivo.ya) return;
      vivo.lx = ev.clientX; vivo.ly = ev.clientY;
      var dx = ev.clientX - vivo.x, dy = ev.clientY - vivo.y;
      if (dy > 60 && Math.abs(dy) > 1.5 * Math.abs(dx)) cerrar();
    }, true);
    window.addEventListener('pointerup', function (ev) {
      if (!vivo || vivo.ya) { vivo = null; return; }
      var dx = ev.clientX - vivo.x, dy = ev.clientY - vivo.y;
      vivo = null;
      if (dy > 60 && Math.abs(dy) > 1.5 * Math.abs(dx)) cerrar();
    }, true);
    window.addEventListener('pointercancel', function (ev) {
      if (!vivo || vivo.ya) { vivo = null; return; }
      /* el robo también decide: lo recorrido hasta aquí cuenta. */
      var dx = vivo.lx - vivo.x, dy = vivo.ly - vivo.y;
      var sc = document.querySelector('.qs2-inner');
      var top = true;
      try { top = !sc || sc.scrollTop <= 0; } catch (e) {}
      vivo = null;
      if (top && dy > 44 && dy > 1.2 * Math.abs(dx)) cerrar();
    }, true);
  })();

  /* ══ 2 · LA FOTO DEL MOTOR, CALIENTE ═══════════════════════════
     La ley del telar (v14.47) ya impide pisar la foto de la casa;
     para el PRIMER nacimiento (la casa sin foto propia), la foto
     del motor ('/__photo') se decodifica aquí: cuando la home la
     pida, ya vive en memoria. */
  (function () {
    try {
      var im = new Image();
      im.decoding = 'sync';
      im.src = '/__photo';
    } catch (e) {}
  })();

  /* ══ 3 · EL BLANCO Y NEGRO — AJUSTES · VISUAL ══════════════════
     Tres chips: EL COLOR (off) · SOLO FUEGO (la casa entera en
     grises, sin permiso alguno) · TODO EL MÓVIL (el daltonizer del
     sistema: TODO en blanco y negro, incluso las apps que abras —
     necesita WRITE_SECURE_SETTINGS, un permiso único por ordenador
     cuya caja trae el comando y su botón de copiar). */
  (function () {
    function vestir() {
      try {
        var m = 'off';
        try { m = localStorage.getItem('fuego.bn.modo') || 'off'; } catch (e) {}
        document.documentElement.classList.toggle('fuego-bn', m !== 'off');
      } catch (e) {}
    }
    vestir();
    setInterval(function () { try { vestir(); } catch (e) {} }, 700);
    try {
      var _set = Storage.prototype.setItem;
      Storage.prototype.setItem = function (k, v) {
        _set.call(this, k, v);
        if (k === 'fuego.bn' || k === 'fuego.bn.modo') setTimeout(vestir, 30);
      };
    } catch (e) {}

    function modo() {
      try { return localStorage.getItem('fuego.bn.modo') || 'off'; }
      catch (e) { return 'off'; }
    }
    function globalVivo() {
      try { return localStorage.getItem('fuego.bn.global') === '1'; }
      catch (e) { return false; }
    }
    function elegir(m) {
      try {
        localStorage.setItem('fuego.bn.modo', m);
        localStorage.setItem('fuego.bn', m === 'off' ? '0' : '1');
        if (m === 'global') localStorage.setItem('fuego.bn.global', '1');
      } catch (e) {}
      vestir();
      try {
        if (window.FuegoNative && window.FuegoNative.bn) {
          window.FuegoNative.bn(m);
        }
      } catch (e) {}
      /* el motor responde con la verdad (si el global no pudo ser,
         la caja lo enseña) — mejor esfuerzo, sin bloquear. */
      pintar();
    }

    function pintar() {
      try {
        var cajas = document.querySelectorAll('.st-box');
        var ancla = null;
        for (var i = 0; i < cajas.length; i++) {
          var tt = cajas[i].querySelector('.t');
          if (tt && (tt.textContent || '').indexOf('El tamaño de las apps') === 0) {
            ancla = cajas[i];
            break;
          }
        }
        if (!ancla || !ancla.parentNode) return;
        if (ancla.nextElementSibling &&
            ancla.nextElementSibling.getAttribute('data-r111') === 'bn') {
          return; /* ya vive */
        }
        var m = modo();
        var box = document.createElement('div');
        box.setAttribute('data-r111', 'bn');
        box.className = 'st-box';
        box.innerHTML =
          '<div class="st-bh">' +
          '<span class="st-ico r111-ico-bn"></span>' +
          '<div class="mid">' +
          '<div class="t">Blanco y negro</div>' +
          '<div class="s">La casa, o todo el móvil — el gris apaga el ansia</div>' +
          '</div></div>' +
          '<div class="st-box-row" style="margin-top:10px">' +
          '<div class="mid">' +
          '<div class="r111-chips">' +
          '<button type="button" class="r111-chip" data-m="off">EL COLOR</button>' +
          '<button type="button" class="r111-chip" data-m="app">SOLO FUEGO</button>' +
          '<button type="button" class="r111-chip" data-m="global">TODO EL MÓVIL</button>' +
          '</div></div></div>' +
          '<div class="r111-bn-ayuda" hidden>' +
          '<div class="r111-bn-t">EL PERMISO ÚNICO</div>' +
          '<div class="r111-bn-d">Todo el móvil en blanco y negro usa la corrección de color de Android. Concede el permiso una sola vez, desde un ordenador:</div>' +
          '<div class="r111-bn-cmd" role="button" tabindex="0">adb shell pm grant com.fuego.launcher android.permission.WRITE_SECURE_SETTINGS</div>' +
          '<div class="r111-bn-d2">Conecta el móvil por USB, activa la depuración USB en Ajustes, pega el comando en una terminal del ordenador — y vuelve a tocar TODO EL MÓVIL. Para siempre.</div>' +
          '</div>';
        ancla.parentNode.insertBefore(box, ancla.nextSibling);
        var chips = box.querySelectorAll('.r111-chip');
        function marca() {
          var v = modo();
          for (var j = 0; j < chips.length; j++) {
            chips[j].classList.toggle('on', chips[j].getAttribute('data-m') === v);
          }
          var ayuda = box.querySelector('.r111-bn-ayuda');
          if (ayuda) {
            var quiere = v === 'global';
            var vivo = globalVivo();
            ayuda.hidden = !(quiere && !vivo);
          }
        }
        for (var j = 0; j < chips.length; j++) {
          chips[j].addEventListener('click', function (ev) {
            ev.stopPropagation();
            elegir(this.getAttribute('data-m'));
            marca();
            try {
              if (window.FuegoVibra) window.FuegoVibra(5);
            } catch (e) {}
          });
        }
        var cmd = box.querySelector('.r111-bn-cmd');
        if (cmd) {
          function copiar() {
            try {
              var txt = cmd.textContent || '';
              if (navigator.clipboard && navigator.clipboard.writeText) {
                navigator.clipboard.writeText(txt);
              }
              var viejo = cmd.getAttribute('data-copiado');
              cmd.setAttribute('data-copiado', '1');
              setTimeout(function () {
                cmd.removeAttribute('data-copiado');
                void viejo;
              }, 1400);
            } catch (e) {}
          }
          cmd.addEventListener('click', function (ev) {
            ev.stopPropagation();
            copiar();
          });
        }
        marca();
      } catch (e) {}
    }

    /* el vigía de las pestañas: la caja nace cuando VISUAL respira */
    try { pintar(); } catch (e) {}
    setInterval(function () { try { pintar(); } catch (e) {} }, 900);
    try {
      new MutationObserver(function () { try { pintar(); } catch (e) {} })
        .observe(document.body, { childList: true, subtree: true });
    } catch (e) {}
  })();
})();
