/* ════════════════════════════════════════════════════════════════
   FUEGO R86 · LA CASA NATIVA — LA CAPA DEL DIRECTOR
   ────────────────────────────────────────────────────────────────
   Cuatro leyes, todas al servicio de la orden del Director:
     1 · EL GOBERNADOR: la casa respira a 30 fps (no a 60/120 —
        es una casa de calma, no un estadio). Cuando el canon
        nativo vive en pantalla, la casa DESCANSA a 4 fps: ni un
        ciclo robado a la Liga.
     2 · EL PUENTE NATIVO: el canon (liga · tribu · estilo) ya NO
        vive de rehén dentro del iframe de la .85 — la casa pide
        PANTALLA PROPIA y Flutter la abre (WebView dedicada).
     3 · EL TALLER DEL DIRECTOR: en FUNCIONES, las opciones de
        desarrollador — la HORA de la home, el DÍA y el NÚMERO DE
        FUEGO — escritas por la mano del Director. Y FUNCIONAN.
     4 · LA MEMORIA: hora y día persisten en localStorage; el
        reloj de la casa puede mentir cuando el Director lo manda.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r86) return; // idempotente
  window.__r86 = true;

  /* ── 1 · EL GOBERNADOR ─────────────────────────────────────────
     La llama es fuego lento: 30 fps son seda y cuestan la mitad
     (a 120 Hz, un cuarto). El scheduler propio respeta cancelar
     y nunca rompe las cadenas de animación.                        */
  (function () {
    if (!window.requestAnimationFrame) return;
    var NATIVE_RAF = window.requestAnimationFrame.bind(window);
    var seq = 1;
    var pendientes = new Map();   // id → callback
    var latiendo = false;
    var ultimo = -1e9;

    window.__fuegoSuspend = 0;    // Flutter lo enciende desde el nativo

  /* v13.4 · EL OJO DE LA GRACIA: cualquier cambio de clase en el DOM
     (las animaciones viven ahí) abre la ventana de 60 fps. */
  try {
    var __graciaHasta = 0;
    window.__fuegoGracia = 0;
    var __ojo = new MutationObserver(function () {
      var ahora = performance.now();
      if (ahora > __graciaHasta) __graciaHasta = ahora;
      __graciaHasta = Math.max(__graciaHasta, ahora + 1400);
      window.__fuegoGracia = __graciaHasta;
    });
    __ojo.observe(document.documentElement, {
      subtree: true, attributes: true, attributeFilter: ['class']
    });
  } catch (e) {}

    window.requestAnimationFrame = function (cb) {
      var id = seq++;
      pendientes.set(id, cb);
      if (!latiendo) { latiendo = true; latido(); }
      return id;
    };
    window.cancelAnimationFrame = function (id) {
      pendientes.delete(id);
    };

    function latido() {
      NATIVE_RAF(function () {
        /* v13.5 · EL GOBERNADOR LIBRE — orden del Director: los
           swipes y las pantallas del cajón/búsqueda iban a tirones
           porque el gobernador les puso techo de 30fps. Techo
           MUERTO: 60fps siempre en la casa (además, el teclado ya
           no re-organiza nada — adjustNothing nativo). Solo el
           canon abierto en pantalla propia merece el reposo (4fps):
           la casa invisible no paga ciclos. Y de paso muere el
           querySelector por frame del viejo «pesado». */
        /* v17.4.0 · LA CEREMONIA TAMBIÉN RESPIRA — mientras el rodillo
           del +5 vive (__fuegoCeremonia=1, la enciende el proxy nativo
           al esconder el «.n»), la casa baja su motor de 60fps a
           ~12fps: el vuelo se compone ENCIMA de la textura del WebView
           y ambos motores competían por el mismo presupuesto de GPU
           («la animación va a muy pocos fps», la denuncia del dueño).
           La llama sigue viva — sólo respira menos fotogramas durante
           la ceremonia; al soltar la bandera, 60fps al tick siguiente. */
        var gap = window.__fuegoSuspend ? 250 :
            (window.__fuegoCeremonia ? 84 : 16.7);
        var ahora = performance.now();
        if (ahora - ultimo >= gap && pendientes.size) {
          ultimo = ahora;
          var lista = [];
          pendientes.forEach(function (cb) { lista.push(cb); });
          pendientes.clear();
          for (var i = 0; i < lista.length; i++) {
            try { lista[i](ahora); } catch (e) { /* la casa sigue */ }
          }
        }
        if (pendientes.size) { latido(); }
        else { latiendo = false; }
      });
    }
  })();

  /* ── 2 · EL PUENTE DEL CANON NATIVO ──────────────────────────
     El stub del canon (servido por la casa en /canon/) pregunta
     por esta puerta. Flutter contesta subiendo el ack: sin ack
     en 1,5 s, el stub cae al canon de siempre (degradación
     honesta — la casa nunca se queda sin Liga).                   */
  window.__fuegoCanonAck = 0;
  window.__fuegoCanonNativo = function (v) {
    try {
      var CH = window.FuegoFlutter;
      if (!CH || !CH.postMessage) return false;
      CH.postMessage(JSON.stringify({ t: 'canon', view: v || 'liga' }));
      return true;
    } catch (e) { return false; }
  };
  window.__fuegoSuspender = function (on) {
    window.__fuegoSuspend = on ? 1 : 0;
  };
  window.__fuegoCanonCerrar = function () {
    // La .85 ya expone __r84canonNav — su propio canal de vuelta.
    try { window.__r84canonNav && window.__r84canonNav('home'); } catch (e) {}
  };

  /* ── 3 + 4 · EL TALLER Y LA MEMORIA ─────────────────────────── */
  var T_TIME = 'r86.devTime';   // «23:14» — la hora que la home muestra
  var T_DATE = 'r86.devDate';   // «Jueves, 11 de septiembre» — el día
  var STATE_KEY = 'fuego_preview_state_r39';
  var DIAS = ['domingo', 'lunes', 'martes', 'miércoles',
              'jueves', 'viernes', 'sábado'];
  var MESES = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
               'julio', 'agosto', 'septiembre', 'octubre', 'noviembre',
               'diciembre'];

  function lsGet(k) {
    try { var v = localStorage.getItem(k); return v == null ? '' : v; }
    catch (e) { return ''; }
  }
  function lsSet(k, v) {
    try { localStorage.setItem(k, v); } catch (e) {}
  }
  function lsDel(k) {
    try { localStorage.removeItem(k); } catch (e) {}
  }

  function dos(n) { return (n < 10 ? '0' : '') + n; }
  function horaReal() {
    var d = new Date();
    return dos(d.getHours()) + ':' + dos(d.getMinutes());
  }
  function diaReal() {
    var d = new Date();
    var s = DIAS[d.getDay()] + ', ' + d.getDate() + ' de ' + MESES[d.getMonth()];
    return s.charAt(0).toUpperCase() + s.slice(1);
  }

  /// La verdad del Director sobre el reloj de la casa.
  /// LEY DE ORO DEL VELO: SOLO se escribe si el texto actual es
  /// DIFERENTE del deseado — escribir incondicionalmente dispararía
  /// el propio observador (tormenta infinita de microtareas: la
  /// casa helada). Con la guarda, el velo pinta UNA vez y calla.
  function pintarReloj() {
    var t = lsGet(T_TIME).trim();
    var d = lsGet(T_DATE).trim();
    var c = document.querySelector('[data-telar="clock"]');
    if (c && t) {
      var m = t.match(/^(\d{1,2})\D?(\d{2})/);
      var quiere = m ? (dos(+m[1]) + ':' + m[2]) : t;
      if (c.textContent !== quiere) c.textContent = quiere;
    }
    var el2 = document.querySelector('[data-telar="date"]');
    if (el2 && d && el2.textContent !== d) el2.textContent = d;
  }

  /// El botón AHORA/HOY: sin velo, la verdad del app al instante.
  function restaurarReloj() {
    var c = document.querySelector('[data-telar="clock"]');
    if (c) c.textContent = horaReal();
    var el2 = document.querySelector('[data-telar="date"]');
    if (el2) el2.textContent = diaReal();
  }

  /// El app reescribe su reloj cada minuto: el velo del Director
  /// se re-aplica al instante (observador + latido de cortesía).
  function vigilarReloj() {
    try {
      var mo = new MutationObserver(function () {
        /* v14.26 · EL RELOJ EN REPOSO: la casa suspendida (la Liga
           en pantalla propia) no paga pinturas — el usuario no la
           ve. Al volver (__fuegoSuspend=0) todo despierta solo. */
        if (window.__fuegoSuspend) return;
        pintarReloj();
      });
      var ver = function () {
        if (window.__fuegoSuspend) return; // v14.26 · ídem: vigilar, no pagar
        ['[data-telar="clock"]', '[data-telar="date"]'].forEach(function (q) {
          var n = document.querySelector(q);
          if (n && !n.__r86mo) {
            n.__r86mo = 1;
            mo.observe(n, { childList: true, characterData: true, subtree: true });
          }
        });
      };
      ver();
      setInterval(ver, 1500);
      setInterval(function () {
        if (!window.__fuegoSuspend) pintarReloj(); // v14.26 · reposo
      }, 2000);
    } catch (e) { /* sin observador, el latido alcanza */ }
  }

  /* ── las filas del taller, la lengua de la casa ────────────── */
  function el(tag, cls, txt) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (txt != null) n.textContent = txt;
    return n;
  }

  function fila(titulo, ph, valor, onGuardar, onReset, lblNo) {
    var row = el('div', 'r84-row');
    row.appendChild(el('div', 'r84-lbl', titulo));
    var paso = el('div', 'r86-paso');

    var inp = el('input', 'r86-inp');
    inp.type = 'text';
    inp.value = valor;
    inp.placeholder = ph;
    inp.maxLength = 42;
    inp.autocapitalize = 'off';
    inp.autocomplete = 'off';
    inp.spellcheck = false;
    inp.setAttribute('aria-label', titulo);

    var ok = el('button', 'r86-ok', 'GUARDAR');
    ok.type = 'button';
    ok.addEventListener('click', function (ev) {
      ev.stopPropagation();
      onGuardar(inp.value);
      inp.blur();
    });

    var no = el('button', 'r86-no', lblNo || 'AHORA');
    no.type = 'button';
    no.addEventListener('click', function (ev) {
      ev.stopPropagation();
      onReset();
      inp.value = '';
      inp.blur();
    });

    paso.appendChild(inp);
    paso.appendChild(ok);
    paso.appendChild(no);
    row.appendChild(paso);
    return row;
  }

  function buildTaller(inner) {
    if (inner.querySelector('[data-r86="taller"]')) return;
    var b = el('div', 'r84-box');
    b.setAttribute('data-r86', 'taller');
    var bh = el('div', 'r84-bh');
    var ic = el('span', 'r84-ico', '⚙');
    var mid = el('div');
    mid.appendChild(el('div', 'r84-t', 'El taller del Director'));
    mid.appendChild(el('div', 'r84-s',
      'Opciones de desarrollador: la hora y el día que la home ' +
      'muestra, y el número de fuego — escritos a mano. Funcionan.'));
    bh.appendChild(ic); bh.appendChild(mid);
    b.appendChild(bh);

    // LA HORA
    b.appendChild(fila('LA HORA DE LA HOME', '23:14',
      lsGet(T_TIME),
      function (v) { lsSet(T_TIME, v.trim()); pintarReloj(); },
      function () { lsDel(T_TIME); restaurarReloj(); }));

    // EL DÍA
    b.appendChild(fila('EL DÍA DE LA HOME', 'Jueves, 11 de septiembre',
      lsGet(T_DATE),
      function (v) { lsSet(T_DATE, v.trim()); pintarReloj(); },
      function () { lsDel(T_DATE); restaurarReloj(); }, 'HOY'));

    // EL NÚMERO DE FUEGO — el MOTOR lo hace verdad
    var row = el('div', 'r84-row');
    row.appendChild(el('div', 'r84-lbl', 'EL NÚMERO DE FUEGO (0-100)'));
    var paso = el('div', 'r86-paso');
    var inp = el('input', 'r86-inp r86-num');
    inp.type = 'number';
    inp.min = '0'; inp.max = '100';
    inp.placeholder = '50';
    var st = {};
    try { st = JSON.parse(lsGet(STATE_KEY) || '{}') || {}; } catch (e) {}
    var actual = Number(st.intensity);
    inp.value = isFinite(actual) ? String(actual) : '';
    inp.setAttribute('inputmode', 'numeric');
    inp.setAttribute('aria-label', 'El número de fuego');

    var poner = el('button', 'r86-ok', 'PONER');
    poner.type = 'button';
    poner.addEventListener('click', function (ev) {
      ev.stopPropagation();
      var v = Math.round(Number(inp.value));
      if (!isFinite(v)) return;
      v = Math.max(0, Math.min(100, v));
      var CH = window.FuegoFlutter;
      if (CH && CH.postMessage) {
        CH.postMessage(JSON.stringify({ t: 'devFire', v: v }));
      }
      // Vida inmediata: el DOM respira el número YA. La semilla NO se
      // toca a propósito — el push del motor (1,2 s) verá la
      // diferencia y rehidratará la casa con la verdad unificada
      // (persistida en el motor, vista en la nube, pintada aquí).
      var n = document.querySelector('[data-telar="num"] .n');
      if (n) { n.textContent = String(v); n.setAttribute('data-n', String(v)); }
      inp.value = String(v);
      inp.blur();
    });
    paso.appendChild(inp);
    paso.appendChild(poner);
    row.appendChild(paso);
    b.appendChild(row);

    // v14.51 · DOMINGO 23:59 · CIERRA LA SEMANA (canon btnDomingo
    // 7121: «Domingo 23:59 · cierra la semana») — LA CEREMONIA DE
    // CIERRE vive en el app de la liga: este botón la abre con EL
    // RITUAL (la cinemática de la recopilación semanal: cuánto
    // fuego ganaste, tu puesto, tu veredicto). Viaja por el canal
    // del canon (view:'ceremonia') — la liga la viste sola.
    var rowDom = el('div', 'r84-row');
    rowDom.appendChild(el('div', 'r84-lbl', 'LA CEREMONIA DE LA SEMANA'));
    var pasoDom = el('div', 'r86-paso');
    var btnDom = el('button', 'r86-ok', 'DOMINGO 23:59 · CIERRA LA SEMANA');
    btnDom.type = 'button';
    btnDom.style.flex = '1.4';
    btnDom.addEventListener('click', function (ev) {
      ev.stopPropagation();
      try {
        var CH = window.FuegoFlutter;
        if (CH && CH.postMessage) {
          CH.postMessage(JSON.stringify({ t: 'canon', view: 'ceremonia' }));
        }
      } catch (e) {}
    });
    pasoDom.appendChild(btnDom);
    rowDom.appendChild(pasoDom);
    b.appendChild(rowDom);

    var first = inner.querySelector('.st-premium-on');
    if (first && first.parentElement === inner) {
      inner.insertBefore(b, first.nextSibling);
    } else {
      inner.insertBefore(b, inner.firstChild);
    }

    // v14.51.1 · ESCONDER EL TALLER — la salida digna de la puerta
    var rowOff = el('div', 'r84-row');
    var off = el('button', 'r86-ok', 'ESCONDER EL TALLER');
    off.type = 'button';
    off.addEventListener('click', function (ev) {
      ev.stopPropagation();
      try { lsDel(T_TALLER); } catch (e) {}
      var yo = inner.querySelector('[data-r86="taller"]');
      if (yo && yo.parentElement) yo.parentElement.removeChild(yo);
    });
    rowOff.appendChild(off);
    b.appendChild(rowOff);
  }

  /* ── EL VIGILANTE DE LAS PESTAÑAS (como el r84, su ley) ────── */
  /* ── LA PUERTA SECRETA (v14.51.1) ────────────────────────────
     El taller NO vive a la vista en producción: 7 toques en el
     título «FUNCIONES» (ventana de 1,8 s) lo abren para siempre en
     esa instalación; «ESCONDER EL TALLER» lo devuelve a la sombra.
     El banco headless siembra 'fuego_taller_on' en localStorage. */
  var T_TALLER = 'fuego_taller_on';
  var _taps = 0, _tapT = null;
  function abrirPuerta(inner) {
    try { lsSet(T_TALLER, '1'); } catch (e) {}
    buildTaller(inner);
  }
  function puertaSecreta(title, inner) {
    if (title.getAttribute('data-r86-puerta')) return;
    title.setAttribute('data-r86-puerta', '1');
    title.addEventListener('click', function () {
      _taps++;
      if (_tapT) clearTimeout(_tapT);
      _tapT = setTimeout(function () { _taps = 0; }, 1800);
      if (_taps >= 7) { _taps = 0; abrirPuerta(inner); }
    });
  }
  function scan() {
    var title = document.querySelector('.st-bar-title');
    var inner = document.querySelector('.settings-inner');
    if (!title || !inner) return;
    var t = (title.textContent || '').trim();
    if (t === 'FUNCIONES') {
      if (lsGet(T_TALLER) === '1') { buildTaller(inner); return; }
      puertaSecreta(title, inner);
    }
  }
  var pend = false;
  function onMutate() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { scan(); } catch (e) { /* nunca en el camino */ }
    }, 120);
  }

  /// El vigía del DOM: r86 corre en <head> (antes del body — el
  /// gobernador debe montarse primero); el observador se instala
  /// en cuanto el cuerpo existe, con reintentos paciente.
  var vigiaInstalado = false;
  function instalarVigia() {
    if (vigiaInstalado || !document.body) return vigiaInstalado;
    try {
      var mo = new MutationObserver(onMutate);
      mo.observe(document.body, { childList: true, subtree: true });
      vigiaInstalado = true;
    } catch (e) { /* sin vigía, la casa sigue */ }
    return vigiaInstalado;
  }

  /* ── arranque ────────────────────────────────────────────────── */
  pintarReloj();
  vigilarReloj();
  scan();
  if (!instalarVigia()) {
    document.addEventListener('DOMContentLoaded', instalarVigia);
    [0, 50, 200, 600, 1500].forEach(function (t) {
      setTimeout(function () { if (instalarVigia()) { try { scan(); } catch (e) {} } }, t);
    });
  }
  [300, 1200, 3000].forEach(function (t) {
    setTimeout(function () { try { pintarReloj(); scan(); } catch (e) {} }, t);
  });
})();

/* ══════════════════════════════════════════════════════════════
   v13.17 · LA BÚSQUEDA EN SU SITIO — mandato del Director:
   «entre el teclado y la página se queda un recuadro negro; a
   veces baja la pantalla y a veces no». Dos culpables, dos leyes:
   1) EL AMO ÚNICO: en la app, la altura del IME la escribe el
      NATIVO (canal fuego/teclado · v13.17: SALTO a la altura
      aprendida + UNA escritura al asentarse — dos por apertura).
      El motor web calla AQUÍ para no pelear el trono (la v13.16
      leía un visualViewport que en el WebView de la casa no
      respira: su salto jamás volaba y su red de seguridad podía
      desplomar el pliegue).
   2) EL GUARDIÁN DEL PAN: Chromium persigue al input enfocado
      cuando el IME aparece y DESPLAZA el documento («la pantalla
      baja») — bajo el documento se ve la superficie del WebView:
      EL RECTÁNGULO NEGRO. Mientras la búsqueda escribe, el
      documento NUNCA se mueve: scroll≠0 → 0. Barato (una o dos
      veces por apertura) y determinista — baja SIEMPRE igual:
      nunca.                                                          */
(function(){
  try{
    /* ── EL GUARDIÁN DEL PAN (vive SIEMPRE: app y navegador) ───── */
    var escribiendoQS = function(){
      try{
        var s = document.querySelector('.f-safe.qs2');
        if (s && s.dataset.r89tecla === '1') return true;
      }catch(e){}
      try{
        var a = document.activeElement;
        return !!(a && a.closest &&
          a.closest('.qs2-capsule, .qs2-input, input, textarea, [contenteditable]'));
      }catch(e){}
      return false;
    };
    window.addEventListener('scroll', function(){
      try{
        var y = window.scrollY || window.pageYOffset || 0;
        if (y !== 0 && escribiendoQS()) window.scrollTo(0, 0);
      }catch(e){}
    }, {passive:true});

    /* ── EL MODO APP: el nativo escribe — aquí calla ──────────── */
    var EN_APP = false;
    try{ EN_APP = !!(window.FuegoFlutter && window.FuegoFlutter.postMessage); }catch(e){}
    if (EN_APP || !window.visualViewport) return;

    /* ── EL NAVEGADOR (banco/standalone): el salto de la v13.16 ── */
    var SETTLE_MS=90;                  /* el IME calla 90ms → se asentó */
    var last=-1, tmr=0, ultimoH=-1;
    var escribir=function(h){
      if(Math.abs(h-last)<2)return; last=h;
      try{document.documentElement.style.setProperty('--fuego-teclado',h+'px')}catch(e){}
    };
    var asentar=function(){
      var h=Math.max(0,Math.round(window.innerHeight-window.visualViewport.height));
      if(h===ultimoH)return; ultimoH=h;
      escribir(h);                     /* la única escritura exacta */
      if(h>40){try{localStorage.setItem('fuego.teclado',String(h))}catch(e){}}
    };
    var calmado=function(){clearTimeout(tmr);tmr=setTimeout(function(){tmr=0;asentar();},SETTLE_MS);};
    window.visualViewport.addEventListener('resize',calmado);
    document.addEventListener('focusin',function(ev){
      var t=ev.target; if(!t||!t.closest)return;
      if(!t.closest('.qs2-capsule, .qs2-input, input, textarea, [contenteditable]'))return;
      var h=0; try{h=parseInt(localStorage.getItem('fuego.teclado')||'0',10)||0}catch(e){}
      if(h>40)escribir(h);             /* la GPU anima el vuelo */
      setTimeout(function(){
        var v=Math.max(0,Math.round(window.innerHeight-window.visualViewport.height));
        if(Math.abs(v-h)>60)asentar();
      },420);
      calmado();
    },true);
    document.addEventListener('focusout',function(){ultimoH=-1;calmado();},true);
  }catch(e){}
})();
/* ════════════════════════════════════════════════════════════════
   v13.18 · LA LEY DE LAS UNIDADES — el Director reportó (ronda 22)
   «recuadro negro entre el teclado y la pantalla» y «no se calcula
   bien mi teclado». CAUSA RAÍZ (medida en banco): el nativo manda
   la altura del IME en PÍXELES FÍSICOS (WindowInsets es físico;
   825 en un móvil 2.75dpr) pero aquí se consumía como píxeles CSS
   (≈300). El pliegue volaba 2,75× más alto de lo debido → el pie
   de la búsqueda terminaba POR ENCIMA del teclado → el hueco sin
   pintar = EL RECTÁNGULO NEGRO. Y en el cajón, el padding del
   scroll (24px+825) hinchaba su base flex → la píldora .dr-search
   se comprimía a su mínimo (54→23px).

   LA CURA: el nativo sigue mandando físicos (contrato intacto),
   pero las escrituras pasan por ESTAS leyes que traducen a los
   píxeles de DISEÑO de la casa (393): físico ÷ dpr ÷ fp-s. La
   densidad y el encaje los lee el PROPIO documento (nadie los
   conoce mejor). Una sola fuente de verdad para el pliegue, el
   riel, el historial y el cielo.                                        */
(function () {
  try {
    function fpS() {
      try {
        var s = parseFloat(getComputedStyle(document.documentElement)
          .getPropertyValue('--fp-s'));
        if (isFinite(s) && s > 0.05 && s < 20) return s;
      } catch (e) {}
      try {
        var w = window.innerWidth || 393;
        return Math.max(0.05, Math.min(20, w / 393));
      } catch (e) { return 1; }
    }
    function aLocal(fisico) {
      var dpr = window.devicePixelRatio || 1;
      var s = fpS();
      return Math.max(0, fisico / dpr / s);
    }
    /* El teclado: recibe PÍXELES FÍSICOS del canal nativo y escribe
       --fuego-teclado en píxeles de diseño. Devuelve el valor para
       que el nativo sepa a dónde voló (y aprenda en físico, como
       siempre). */
    window.__fuegoTeclado = function (fisico) {
      var v = 0;
      try { v = Math.max(0, Number(fisico) || 0); } catch (e) { v = 0; }
      var local = v <= 0 ? 0 : aLocal(v);
      var px = (Math.round(local * 100) / 100) + 'px';
      try {
        document.documentElement.style.setProperty('--fuego-teclado', px);
      } catch (e) {}
      return px;
    };
    /* El cielo: recibe PÍXELES CSS (los lógicos de Flutter, ya
       divididos por densidad en el nativo) y los traduce a diseño. */
    window.__fuegoSat = function (css) {
      var v = 0;
      try { v = Math.max(0, Number(css) || 0); } catch (e) { v = 0; }
      var local = v <= 0 ? 0 : (v / fpS());
      var px = (Math.round(local * 100) / 100) + 'px';
      try {
        document.documentElement.style.setProperty('--fuego-sat', px);
      } catch (e) {}
      return px;
    };
  } catch (e) {}
})();
/* fin v13.18 — la ley de las unidades */
