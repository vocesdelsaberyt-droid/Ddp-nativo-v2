/* ════════════════════════════════════════════════════════════════
   FUEGO R110 · EL TOQUE MAESTRO — v14.45.0
   ────────────────────────────────────────────────────────────────
   Seis leyes, todas del Director:

   1 · EL TECLADO DE VERDAD (v14.45): «siempre que swipees hacia el
      cajón de apps se abra el teclado automáticamente, menos en el
      tour spotlight». La ley r99 buscaba el input de la HOJA
      (.dr-sheet) — pero el swipe abre la PÁGINA del cajón (.dr2),
      cuyo buscador vive en .dr2 .dr-search. Hoy el teclado abre con
      la página de verdad (y la hoja sigue con su ley). El tour
      manda: __fuegoTourVivo calla el foco.

   2 · LA FOTO SIN NEGRO (v14.45): «al poner la foto del encuadre
      no sale directamente la home, se ve en negro y luego de un
      tiempo se ve bien». Dos causas, dos curas:
      (a) EL DECODIFICADOR ADELANTE — el editor guarda la foto nueva
          en el estado (localStorage) y React re-nace la home con un
          data:URI VIRGEN que el WebView debe decodificar ANTES de
          pintar (el negro). Hoy el guardián intercepta el guardado
          (Storage.prototype.setItem) y pre-decodifica la foto NUEVA
          en el mismo aliento — cuando la home nace, la foto ya vive
          en memoria y pinta al instante.
      (b) LA FOTO DE ABAJO — defensa doble: mientras un img del ancla
          decodifica, el FONDO del img es la foto ANTERIOR (ya en
          memoria): el recorte nuevo la cubre al estar lista. Jamás
          hay hueco negro.

   3 · LA VIBRACIÓN DE VERDAD (v14.45): «feedback háptico en todo lo
      posible, una app profesional». El WebView de Android NO ejecuta
      navigator.vibrate (la API calla en el embedder): cada vibración
      de la casa moría en silencio. Hoy navigator.vibrate viaja al
      motor nativo por el canal FuegoVibra (Vibrator de verdad) — y
      una ley global da un toque de 5 ms a CADA elemento tocable real
      (isTrusted: los gestos sintéticos del tour no vibran).

   4 · EL TAMAÑO DEL CAJÓN (v14.45): «en ajustes visuales, poder
      cambiar entre cómo se ve ahora y cómo se vería con el tamaño de
      las cuatro apps de la home». La fila vive junto a «El cajón de
      apps»: PALABRA DEL CAJÓN (la de siempre, 14 px) o COMO LAS
      CUATRO (16,5 px — la talla de la home). Se persiste y viste al
      instante.

   5 · LA CASA VUELVE DE VERDAD (v14.45): __fuegoGoHome clickaba un
      botón del panel de laboratorio que en el móvil real está
      OCULTO y sin handler (display:none!important) — la casa JAMÁS
      volvía a su hogar por esa puerta (la notificación del fuego
      simulada nacía sobre los ajustes, o no nacía). Hoy la vuelta
      es de verdad: el botón ATRÁS REAL de la pantalla viva, y si no
      hay, un swipe sintético — la casa siente el gesto y navega.

   6 · EL FUEGO TAMBIÉN VUELVE (v14.45): la fila de simular la
      notificación del fuego pide la vuelta a casa por la puerta
      nueva — el punto de sangre nace sobre la llama de la home,
      donde el Director lo espera.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r110) return; // idempotente
  window.__r110 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';

  function ls() {
    try { return JSON.parse(localStorage.getItem(STATE_KEY) || '{}') || {}; }
    catch (e) { return {}; }
  }

  /* ══ 1 · EL TECLADO DE VERDAD ══════════════════════════════════ */
  (function () {
    var vista = null; // 'pagina' | 'hoja' | null
    function focoCajon() {
      try {
        /* la HOJA manda sobre la página: si el cajón abre su hoja
           de acciones encima, SU buscador es el que vive (la ley
           r99 sigue mandando ahí). Al cerrar la hoja, el foco
           VUELVE al buscador de la página — el teclado no muere. */
        var hoja = document.querySelector('.dr-sheet');
        var pagina = document.querySelector('.dr2');
        var ahora = hoja && hoja.isConnected
          ? 'hoja' : (pagina && pagina.isConnected ? 'pagina' : null);
        if (ahora === vista) return;       // nada nuevo bajo el sol
        vista = ahora;
        if (!ahora) return;
        setTimeout(function () {
          try {
            if (window.__fuegoTourVivo) { vista = null; return; } // el tour manda
            var inp = ahora === 'pagina'
              ? document.querySelector('.dr2 .dr-search input')
              : document.querySelector('.dr-sheet .dr-search input');
            if (inp && document.activeElement !== inp) {
              inp.focus({ preventScroll: true });
            }
          } catch (e) {}
        }, 130);
      } catch (e) {}
    }
    try {
      new MutationObserver(function () { focoCajon(); })
        .observe(document.documentElement, { childList: true, subtree: true });
    } catch (e) {}
    focoCajon();
    /* el caballo de batalla (la receta de las rutas veteranas: el
       observer puede nacer antes que el body y morir en silencio —
       el intervalo NUNCA falla). El state machine (vista) hace el
       resto: sólo enfoca cuando algo NUEVO se abre. */
    setInterval(function () { try { focoCajon(); } catch (e) {} }, 600);
  })();

  /* ══ 2 · LA FOTO SIN NEGRO ═════════════════════════════════════ */
  (function () {
    var ultimaFoto = null;  // la que vive (la más reciente)
    var fotoDeAbajo = null; // la ANTERIOR, ya caliente: la que sostiene
    try {
      var u = ls().photoUrl;
      if (u && /^data:image/.test(String(u))) ultimaFoto = String(u);
    } catch (e) {}

    /* (a) EL DECODIFICADOR ADELANTE — intercepta el guardado del
       estado: foto nueva ⇒ decodificar YA, antes de que React
       re-nazca la home con ella. La vieja queda señalada como la
       FOTO DE ABAJO (ya en memoria): ella sostiene el recorte. */
    try {
      var setOrig = Storage.prototype.setItem;
      Storage.prototype.setItem = function (k, v) {
        try {
          if (k === STATE_KEY && typeof v === 'string') {
            var st = JSON.parse(v);
            var foto = st && st.photoUrl;
            if (foto && /^data:image/.test(String(foto)) &&
                String(foto) !== ultimaFoto) {
              if (ultimaFoto) fotoDeAbajo = ultimaFoto;
              ultimaFoto = String(foto);
              var im = new Image();
              im.decoding = 'sync';
              im.src = ultimaFoto; /* el WebView la decodifica YA */
            }
          }
        } catch (e) {}
        return setOrig.call(this, k, v);
      };
    } catch (e) {}

    /* (b) LA FOTO DE ABAJO — la defensa doble. Para las data:URIs
       el «load» es instantáneo (complete=true) pero el DECODE no:
       el primer paint de una foto sin decodificar es el NEGRO que
       el Director vio. La cura: cada img NUEVO del ancla (o con
       src nuevo) se viste con la foto ANTERIOR de fondo, y el
       fondo se retira cuando decode() —la promesa del decode de
       VERDAD— resuelve. La vieja sostiene el recorte: cero negro,
       cero parpadeo. */
    function vestir() {
      try {
        var ims = document.querySelectorAll(
          '.anchor-mat img, .anchor-photo img');
        for (var i = 0; i < ims.length; i++) {
          var im = ims[i];
          var src = String(im.getAttribute('src') || '');
          if (!/^data:image/.test(src)) continue;
          if (im.__r110Src === src) continue;   // nada nuevo bajo el sol
          im.__r110Src = src;

          /* la contabilidad: la que vivía, sostiene */
          if (src !== ultimaFoto) {
            if (ultimaFoto) fotoDeAbajo = ultimaFoto;
            ultimaFoto = src;
          }
          var base = fotoDeAbajo && fotoDeAbajo !== src
            ? fotoDeAbajo : null;

          /* v14.46 · LA PRIMERA FOTO TAMBIÉN — la defensa de abajo
             sólo cubría a la segunda: la primera nacía en negro
             hasta que el decode despertaba («al poner una foto al
             principio parpadea»). Hoy, mientras decodifica, el ancla
             viste un RESPLANDOR DE BRASA (cálido, intencional — no
             un hueco roto) y la foto ENTRA fundida (140 ms) en
             cuanto el decode REAL resuelve. Lista y siempre bien. */
          if (base) {
            im.style.backgroundSize = 'cover';
            im.style.backgroundPosition = 'center';
            im.style.backgroundRepeat = 'no-repeat';
            im.style.backgroundImage = 'url("' + base + '")';
          } else {
            im.style.backgroundImage =
              'radial-gradient(circle at 50% 38%, #241709 0%, #140c06 62%, #0c0805 100%)';
          }
          im.style.transition = 'opacity .14s ease-out';
          var revelada = false;
          var revelar = function (el) {
            if (revelada) return;
            revelada = true;
            try {
              el.style.backgroundImage = '';
              el.style.opacity = '1';
            } catch (e) {}
          };
          if (!base) {
            /* la primera: escondida hasta el decode — el resplandor
               sostiene el hueco, la foto entra fundida. */
            im.style.opacity = '0';
          }
          var listo = false;
          try {
            if (im.decode) {
              im.decode().then(function () {
                listo = true; revelar(im);
              }, function () {
                listo = true; revelar(im);
              });
            }
          } catch (e) {}
          /* red de seguridad: si la promesa calla, la foto se ve */
          setTimeout(function () {
            if (!listo) revelar(im);
          }, 900);
        }
      } catch (e) {}
    }
    try { vestir(); } catch (e) {}
    setInterval(function () { try { vestir(); } catch (e) {} }, 400);
    try {
      new MutationObserver(function () { setTimeout(vestir, 24); })
        .observe(document.documentElement, { childList: true, subtree: true });
    } catch (e) {}
  })();

  /* ══ 3 · LA VIBRACIÓN DE VERDAD ════════════════════════════════ */
  (function () {
    /* el puente: navigator.vibrate → el Vibrator del teléfono */
    try {
      navigator.vibrate = function (p) {
        try {
          if (window.FuegoVibra && window.FuegoVibra.postMessage) {
            window.FuegoVibra.postMessage(String(
              Array.isArray(p) ? p.join(',') : p));
            return true;
          }
        } catch (e) {}
        return false;
      };
    } catch (e) {}

    /* el toque universal: CADA elemento tocable real vibra 5 ms.
       isTrusted separa el dedo del Director de los gestos
       sintéticos del tour (nada vibra solo). */
    function vibra(ms) {
      try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {}
    }
    try {
      document.addEventListener('pointerdown', function (ev) {
        try {
          if (!ev.isTrusted) return; // el tour y sus swipes: en silencio
          var t = ev.target;
          var el = t && t.closest
            ? t.closest('.f-pressable, button, .st-row, .dr-row, ' +
                '.fav-row, .qs2-row, .dr-chip, [role="button"], ' +
                '.lab-dot, .lab-law-chip')
            : null;
          if (el) vibra(5);
        } catch (e) {}
      }, true);
    } catch (e) {}
  })();

  /* ══ 4 · EL TAMAÑO DEL CAJÓN ═══════════════════════════════════ */
  (function () {
    var K = 'r110.cajon.talla';

    function talla() {
      try { return localStorage.getItem(K) || 'cajon'; } catch (e) { return 'cajon'; }
    }
    function vestirTalla() {
      try {
        var home = talla() === 'home';
        document.documentElement.classList.toggle('r110-talla-home', home);
      } catch (e) {}
    }
    vestirTalla();

    /* v14.46 · EL VESTIDO, FRESCO — React puede borrar la clase del
       <html> al hidratar: el vestido se re-afirma cada 500 ms (antes
       de que el ojo lo note) y en cada latido de pintar. */
    setInterval(function () { try { vestirTalla(); } catch (e) {} }, 500);

    function pintar() {
      try { vestirTalla(); } catch (e) {}
      try {
        /* v14.46 · LA CASA DE LA CAJA ES VISUAL — orden del Director:
           «esa opción… esté en visual, ya que es una cosa visual, no
           en funciones». Vive justo tras «Las cuatro en la home»,
           su familia de verdad (la talla que imita). Si esa caja no
           vive en la pantalla de ahora, la nuestra no nace. */
        var cajas = document.querySelectorAll('.st-box');
        var ancla = null;
        for (var i = 0; i < cajas.length; i++) {
          var tt = cajas[i].querySelector('.t');
          if (tt && (tt.textContent || '').indexOf('Las cuatro en la home') === 0) {
            ancla = cajas[i];
            break;
          }
        }
        if (!ancla || !ancla.parentNode) return;
        if (ancla.nextElementSibling &&
            ancla.nextElementSibling.getAttribute('data-r110') === 'talla') {
          return; /* ya vive en su sitio */
        }

        var box = document.createElement('div');
        box.setAttribute('data-r110', 'talla');
        box.className = 'st-box r110-talla';
        box.innerHTML =
          '<div class="st-bh">' +
          '<span class="st-ico r110-ico-talla"></span>' +
          '<div class="mid">' +
          '<div class="t">El tamaño de las apps</div>' +
          '<div class="s">El original del cajón, o la misma talla de las cuatro de tu home</div>' +
          '</div></div>' +
          '<div class="st-box-row" style="margin-top:10px">' +
          '<div class="mid">' +
          '<div class="r110-chips">' +
          '<button type="button" class="r110-chip f-pressable" data-talla="cajon">' +
          'EL ORIGINAL</button>' +
          '<button type="button" class="r110-chip f-pressable" data-talla="home">' +
          'COMO LAS CUATRO</button>' +
          '</div></div></div>';
        function marca() {
          var v = talla();
          var chips = box.querySelectorAll('.r110-chip');
          for (var j = 0; j < chips.length; j++) {
            chips[j].classList.toggle('on', chips[j].getAttribute('data-talla') === v);
          }
        }
        /* v14.46 · EN CAPTURA — el toque del chip viaja ANTES que
           cualquier handler ajeno del bundle: nadie puede robarle el
           click con un stopPropagation (el «gesto que no hace nada»
           del móvil real, muerto de raíz). */
        box.addEventListener('click', function (ev) {
          try {
            var c = ev.target && ev.target.closest
              ? ev.target.closest('.r110-chip') : null;
            if (!c) return;
            var v = c.getAttribute('data-talla');
            if (v === talla()) return;
            try { localStorage.setItem(K, v); } catch (e) {}
            vestirTalla();
            marca();
            try { navigator.vibrate && navigator.vibrate(8); } catch (e) {}
          } catch (e) {}
        }, true);
        marca();
        ancla.parentNode.insertBefore(box, ancla.nextSibling);
      } catch (e) {}
    }
    try { pintar(); } catch (e) {}
    setInterval(function () { try { pintar(); } catch (e) {} }, 2000);
    try {
      new MutationObserver(function () { try { pintar(); } catch (e) {} })
        .observe(document.documentElement, { childList: true, subtree: true });
    } catch (e) {}
  })();

  /* ══ 5+6 · LA CASA Y SU FUEGO VUELVEN DE VERDAD ══ */
  (function () {
    function enHome() {
      try {
        var h = document.querySelector('.home-wrap');
        return !!(h && h.offsetHeight > 100);
      } catch (e) { return false; }
    }

    /* EL SWIPE DE LA PÁGINA VIVA — la receta exacta del tour nativo
       (PointerEvent + TouchEvent por pares, 16 pasos al ritmo del
       frame con requestAnimationFrame): la página siente el dedo y
       SU nav responde. La dirección es la que CADA página usa para
       volver: el cajón y las hermanas cierran en horizontal; la
       búsqueda, hacia abajo. */
    function swipeVivo() {
      try {
        var pags = document.querySelectorAll(
          '.f-safe.dr2, .f-safe.qs2, .f-safe.ef-film, .f-safe.canon-host');
        var el = null;
        for (var i = 0; i < pags.length; i++) {
          if (pags[i].offsetParent !== null &&
              pags[i].getBoundingClientRect().height > 80) {
            el = pags[i]; break;
          }
        }
        if (!el) el = document.querySelector('.f-safe') || document.body;
        var abajo = el.classList.contains('qs2');
        var r = el.getBoundingClientRect();
        var cx = r.left + r.width / 2, cy = r.top + r.height / 2;
        var dx = abajo ? 0 : 230, dy = abajo ? 280 : 0;
        function ev(type, x, y) {
          try {
            el.dispatchEvent(new PointerEvent(type, {
              pointerId: 11, pointerType: 'touch', isPrimary: true,
              bubbles: true, cancelable: true, composed: true,
              clientX: x, clientY: y, button: 0,
              buttons: type === 'pointerup' ? 0 : 1,
              pressure: type === 'pointerup' ? 0 : 0.5,
              width: 22, height: 22
            }));
          } catch (e) {}
          if (type === 'pointerdown' || type === 'pointerup') {
            var tt = type === 'pointerdown' ? 'touchstart' : 'touchend';
            try {
              var tc = type === 'pointerdown'
                ? [new Touch({ identifier: 11, target: el,
                    clientX: x, clientY: y })] : [];
              el.dispatchEvent(new TouchEvent(tt, {
                bubbles: true, cancelable: true,
                touches: type === 'pointerdown' ? tc : [],
                changedTouches: tc }));
            } catch (e) {}
          }
        }
        ev('pointerdown', cx, cy);
        var pasos = 16, t0 = null;
        function paso(ts) {
          if (t0 === null) t0 = ts;
          var k = Math.min(1, (ts - t0) / (pasos * 16.7));
          var e = k < .5 ? 2 * k * k : 1 - Math.pow(-2 * k + 2, 2) / 2;
          ev('pointermove', cx + dx * e, cy + dy * e);
          if (k < 1) requestAnimationFrame(paso);
          else ev('pointerup', cx + dx, cy + dy);
        }
        requestAnimationFrame(paso);
        return true;
      } catch (e) { return false; }
    }

    /* LOS BOTONES DE VUELTA REALES, por orden de cercanía a la home:
       los que dicen «Volver a la home» primero; después las puertas
       de las hijas (cajón, encuadre, ajustes) que suben un piso. */
    function botonVuelta() {
      var sels = [
        '[aria-label="Volver a la home"]',
        '.dr-back', '.ef-back', '.fl-volver', '.st-bar-back'
      ];
      for (var i = 0; i < sels.length; i++) {
        try {
          var todos = document.querySelectorAll(sels[i]);
          for (var j = 0; j < todos.length; j++) {
            var b = todos[j];
            if (b.isConnected && b.offsetParent !== null) return b;
          }
        } catch (e) {}
      }
      return null;
    }

    /* LA PUERTA NUEVA: la cadena de vueltas reales (una por piso,
       hasta cinco) y, si algún piso no tuviera botón, el swipe de
       SU página. La casa llega a casa de verdad — y con ella, el
       punto de sangre del fuego simulado nace EN la llama de la
       home, donde el Director lo espera. */
    window.__fuegoGoHome = function () {
      try {
        if (enHome()) return 'ok';
        var vivos = 0;
        var eslabon = function () {
          try {
            if (enHome()) return;
            var b = botonVuelta();
            if (b) { b.click(); vivos++; }
            else { swipeVivo(); vivos += 99; }
            if (vivos < 5) setTimeout(eslabon, 150);
          } catch (e) {}
        };
        eslabon();
        return 'ok';
      } catch (e) { return 'no'; }
    };

    /* el mapa de deep-links también aprende la puerta nueva: para
       'home' la vuelta es la de verdad; el resto, su camino. */
    var navViejo = window.__FuegoNav;
    window.__FuegoNav = function (dest) {
      try {
        if (dest === 'home' || dest === 'casa') {
          return window.__fuegoGoHome();
        }
        return navViejo ? navViejo(dest) : null;
      } catch (e) { return null; }
    };
  })();
})();
