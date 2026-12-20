/* ════════════════════════════════════════════════════════════════
   FUEGO R116 · LA LEY DEL MONJE — v14.54.0 «LA REVERENCIA»
   ────────────────────────────────────────────────────────────────
   ÓRDENES DEL DIRECTOR (bloque complementario, letra por letra):
     · «recupera el monje exactamente como se veía en la versión
       14.44» — LA HORA vestida con la GEOMETRÍA EXACTA de la 14.44,
       medida sobre su bundle: rosario de cuentas de 9 px gap 9 ·
       tiempo 13 px ls 4 op .3 · hint «toca para ver el tiempo»
       8.5 px ls 1 · rendirse al fondo con su hairline de 1 px
       (l/r 40 · b 14) · la llama centrada CON su columna de tiempo
       (la columna del bundle VIVE en el flujo, sin tinta). El
       espejo de flujo se AUTO-CALIBRA midiendo el .monk real en
       cada montura: la geometría de la 14.44 en cualquier pantalla.
     · «no recuperes el antiguo círculo de la ola» — la ola murió.
     · «mantén pulsado 60 segundos… indicación clara y elegante…
       si suelta, se cancela» — la palabra calla, la cuenta late,
       el hairline se llena de brasa, el rosario descansa y el copy
       anti-antojo sube por etapas. Soltar = la ola bajó sola.
     · «rediseña completamente la presentación de los pases… más
       inmersiva» — LA PUERTA ya no son cartas planas: es LA VELA.
       La llama REAL del monje vive detrás, velada por una noche
       con un agujero de luz y una nube que la atenúa. El riel de
       bloques (15·30·45·60) descansa bajo la llama — sin cajas ni
       bordes: la familia del rosario y de las fichas de los pases.
       Al elegir: las chispas suben, el +N vuela a la llama, la
       nube se disipa y la llama SE REVELA — y de ese revelado nace
       la hora. El DND del sistema ya cuida la puerta (el bundle lo
       enciende al montar el monje).
     · «el monje se elige ANTES de entrar» — el riel ES la elección.
     · «la economía baja» — la tabla 15→+3 · 30→+7 · 45→+12 ·
       60→+20 con tope +60/día vive; el cierre dice la VERDAD.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r116) return; // idempotente
  window.__r116 = 1;

  /* ══ v14.56 · EL PERMISO, EXPLICADO (no a lo bruto) ══════════
     El bundle, al montar el monje sin permiso, abría los AJUSTES
     DEL SISTEMA sin decir nada (denuncia del Director: «me lleva
     a una pantalla de ajustes o modos del teléfono que no entiendo»).
     Hoy el permiso se PIDE con su explicación dentro de la casa:
     qué hace, qué pasa sin él — y la hora vive igual. */
  var _openDndOrig = null;
  function abrirPermisoSistema() {
    try { if (_openDndOrig) _openDndOrig(); } catch (e) {}
  }
  function permisoVelo() {
    var viejo = document.querySelector('.r116-permiso');
    if (viejo) viejo.remove();
    var v = el('div', 'r116-permiso');
    var luna = el('div', 'luna');
    luna.innerHTML = '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#ffb53d" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>';
    v.appendChild(luna);
    v.appendChild(el('div', 'k', 'EL SILENCIO DEL MONJE'));
    v.appendChild(el('div', 't', 'UN PERMISO, UNA VEZ'));
    v.appendChild(el('div', 's',
        'Para <b>silenciar las notificaciones</b> durante la hora, ' +
        'FUEGO necesita el permiso <b>«No molestar»</b> de Android.<br><br>' +
        '<b>Cómo se concede (una sola vez):</b><br>' +
        '1 · Se abre la pantalla <b>«Acceso a No molestar»</b> del sistema ' +
        '(en tu móvil puede llamarse <b>«Modos»</b>).<br>' +
        '2 · En la lista de apps, busca <b>FUEGO</b> (está ordenada por ' +
        'nombre; pasa el dedo si hace falta).<br>' +
        '3 · Toca el <b>interruptor de FUEGO</b> y vuelve aquí: la llama ' +
        'de la luna se encenderá sola.<br><br>' +
        'Sin el permiso, <b>la hora vive igual</b> — pero el móvil seguirá ' +
        'sonando. FUEGO no va a fingir un silencio que no hay.'));
    var btn = el('button', 'r116-btn', 'ABRIR LA PANTALLA DEL PERMISO');
    btn.addEventListener('click', function () {
      vib(8);
      v.remove();
      abrirPermisoSistema();
    });
    v.appendChild(btn);
    var no = el('button', 'r118-salir', 'SEGUIR SIN PERMISO');
    no.style.fontFamily = 'Sora, sans-serif';
    no.style.fontSize = '10px';
    no.style.letterSpacing = '3px';
    no.style.color = '#4a4a4a';
    no.style.background = 'none';
    no.style.border = 'none';
    no.style.padding = '12px 20px';
    no.addEventListener('click', function () { v.remove(); });
    v.appendChild(no);
    document.body.appendChild(v);
  }
  try {
    if (window.FuegoNative && typeof window.FuegoNative.openDndAccess === 'function') {
      _openDndOrig = window.FuegoNative.openDndAccess.bind(window.FuegoNative);
      window.FuegoNative.openDndAccess = function () {
        if (document.querySelector('.monk')) { permisoVelo(); return; }
        _openDndOrig();
      };
    }
  } catch (e) {}

  /* ══ v14.57 · LA LEY POSEE EL SILENCIO ═════════════════════════
     El bundle monta el monje con dnd("1") (ALL = voz) y lo
     desmonta con dnd("0") (PRIORITY = silencio): la polaridad
     INVERTIDA dejaría el móvil SILENCIADO al SALIR del monje y
     mudo de silencio DURANTE la hora. Desde hoy la ley intercepta
     esas llamadas (callan) y gobierna el ciclo ella misma:
     silencio AL ENCENDER la hora, voz al cerrarla. */
  var _dndOrig = null;
  try {
    if (window.FuegoNative && typeof window.FuegoNative.dnd === 'function') {
      _dndOrig = window.FuegoNative.dnd.bind(window.FuegoNative);
      window.FuegoNative.dnd = function () { return '1'; };
    }
  } catch (e) {}
  function silencioOn() {
    try { if (_dndOrig) _dndOrig('0'); } catch (e) {}
  }
  function silencioOff() {
    try { if (_dndOrig) _dndOrig('1'); } catch (e) {}
  }

  /* ══ v14.56 · EL SILENCIO HONESTO ════════════════════════════
     El indicador (con su luna, como la 14.44) refleja el estado
     REAL: el motor empuja __fuegoDndEstado({a, f}) con el permiso
     y el filtro de interrupción de verdad. Silenciado → la 14.44
     («NOTIFICACIONES SILENCIADAS»); sin permiso o sin filtro →
     la verdad («ACTIVAS») y la puerta del permiso. NUNCA simula. */
  var _dndUltimoAcceso = null;
  var _dndNodo = null;
  function lunaSvg() {
    return '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>';
  }
  function pintarDndHonesto(acceso, silenciado) {
    try {
      var html = document.documentElement;
      var reactOn = false;
      try {
        reactOn = !!document.querySelector('.monk-dnd.on');
      } catch (e) {}
      if (!montado || !document.querySelector('.monk')) {
        if (_dndNodo) { _dndNodo.remove(); _dndNodo = null; }
        html.classList.remove('r116-oculta-dnd');
        return;
      }
      if (silenciado && reactOn) {
        // la 14.44 pura: el indicador del bundle dice la verdad.
        html.classList.remove('r116-oculta-dnd');
        if (_dndNodo) { _dndNodo.remove(); _dndNodo = null; }
        return;
      }
      // el bundle calla (o diría una mentira): la ley dice la verdad.
      if (silenciado && !reactOn) html.classList.remove('r116-oculta-dnd');
      if (!silenciado && reactOn) html.classList.add('r116-oculta-dnd');
      if (!_dndNodo) {
        _dndNodo = el('div', 'r116-dnd');
        _dndNodo.setAttribute('aria-live', 'polite');
        montado.appendChild(_dndNodo);
      }
      _dndNodo.innerHTML = '';
      var t = el('div', 't');
      t.innerHTML = lunaSvg() + (silenciado
          ? ' NOTIFICACIONES SILENCIADAS'
          : ' NOTIFICACIONES ACTIVAS');
      _dndNodo.appendChild(t);
      if (silenciado) {
        _dndNodo.appendChild(el('div', 's',
            'el mundo puede esperar — esta hora es tuya'));
      } else {
        _dndNodo.appendChild(el('div', 's',
            acceso
              ? 'el silencio se enciende con tu bloque'
              : 'sin el permiso «No molestar» la hora vive igual — pero el móvil seguirá sonando'));
        if (!acceso) {
          var puerta = el('button', 'puerta', 'CONCEDER EL PERMISO');
          puerta.addEventListener('click', function () {
            vib(8);
            permisoVelo();
          });
          _dndNodo.appendChild(puerta);
        }
      }
    } catch (e) {}
  }
  window.__fuegoDndEstado = function (e) {
    try {
      var acceso = String(e && e.a) === '1';
      var filtro = Number(e && e.f);
      var silenciado = acceso && (filtro === 2 || filtro === 3);
      // el acceso fresco también vive en el telar (el bundle
      // pregunta dndAccess al montar el monje: que lea la VERDAD).
      try { window.__FUEGO_DND__ = acceso ? '1' : '0'; } catch (x) {}
      // si el permiso LLEGÓ a mitad de sesión y la hora vive, el
      // silencio se enciende UNA vez (el efecto del bundle no
      // re-corre al volver de la pantalla del sistema).
      if (acceso && _dndUltimoAcceso === false &&
          hora && !hora.cerrado) {
        silencioOn();
        silenciado = true;
      }
      _dndUltimoAcceso = acceso;
      pintarDndHonesto(acceso, silenciado);
    } catch (e2) {}
  };
  function pedirDndPulso() {
    try {
      if (window.FuegoNative && FuegoNative.dndPulso) FuegoNative.dndPulso();
    } catch (e) {}
  }
  // el pulso: al montar el monje, al volver de la pantalla del
  // sistema y cada 2,5 s mientras la hora vive (barato: una visita).
  setInterval(function () {
    try {
      if (montado && document.querySelector('.monk')) pedirDndPulso();
    } catch (e) {}
  }, 2500);
  document.addEventListener('visibilitychange', function () {
    setTimeout(function () {
      try {
        if (montado && document.querySelector('.monk')) pedirDndPulso();
      } catch (e) {}
    }, 250);
  });

  /* ── LA ECONOMÍA v14.52 (una sola verdad con el motor) ─────── */
  var TABLA = { 15: 3, 30: 7, 45: 12, 60: 20 };

  /* v14.58 · P8 · TEMPORAL · el vestido del botón de simulación */
  function vestirSimBtn() {
    try {
      var st = document.getElementById('r116-sim-css');
      if (!st) {
        st = document.createElement('style');
        st.id = 'r116-sim-css';
        st.textContent = [
          '.r116-btn-sec { opacity: .72; margin-bottom: 10px; }',
          /* v14.61 · §6 LA JERARQUÍA DEL MÍNIMO — la palabra MÍNIMO
             en mayúsculas NARANJA con protagonismo, los importes
             REALES de TABLA (calculados, no inventados) y la Forja
             claramente separada como la parte VARIABLE. */
          '.r116-min { display: flex; flex-direction: column;',
          '  align-items: center; gap: 5px; text-align: center;',
          '  width: min(88vw, 342px); padding-top: 10px; }',
          '.r116-min .k { font-family: Sora, sans-serif; font-weight: 300;',
          '  font-size: 9px; letter-spacing: 2.6px; color: #b9a98c; }',
          '.r116-min .k b { font-family: BebasNeue, Sora, sans-serif;',
          '  font-weight: 400; font-size: 19px; letter-spacing: 3.2px;',
          '  color: #ff8a1f; text-shadow: 0 0 14px #ff8a1f66;',
          '  margin-right: 7px; vertical-align: -1px; }',
          '.r116-min .n { font-family: BebasNeue, Sora, sans-serif;',
          '  font-size: 14px; letter-spacing: 2.4px; color: #ffb53d;',
          '  text-shadow: 0 0 10px #ffb53d33; }',
          '.r116-min .n span { font-family: Sora, sans-serif;',
          '  font-size: 8.5px; letter-spacing: 2px; color: #b9a98c;',
          '  font-weight: 300; margin-left: 6px; vertical-align: 1px; }',
          '.r116-min .f { font-family: Sora, sans-serif; font-size: 8.5px;',
          '  letter-spacing: 2.2px; color: #8a7a5f;',
          '  border-top: 1px solid #ffffff12; padding-top: 6px;',
          '  width: 84%; }',
          '.r116-min .f b { color: #ffb53d; font-weight: 600; }'
        ].join('\n');
        (document.head || document.documentElement).appendChild(st);
      }
    } catch (e) {}
  }
  vestirSimBtn();
  var DURACIONES = [15, 30, 45, 60];

  /* ── EL ESTADO DE LA HORA (sobrevive al reload: sessionStorage) ── */
  var K_HORA = '__r116Hora'; // {ini, mins}
  function horaViva() {
    try {
      var h = JSON.parse(sessionStorage.getItem(K_HORA) || 'null');
      if (h && h.ini && h.mins) return h;
    } catch (e) {}
    return null;
  }
  function horaGuardar(h) {
    try { sessionStorage.setItem(K_HORA, JSON.stringify(h)); } catch (e) {}
  }
  function horaMatar() {
    try { sessionStorage.removeItem(K_HORA); } catch (e) {}
  }

  /* ── UTILIDADES ────────────────────────────────────────────── */
  function el(tag, cls, html) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (html != null) e.innerHTML = html;
    return e;
  }
  function irHome() {
    // La salida canónica de la casa: el Escape que el bundle ya
    // escucha (su handler navega a home y desmonta el monje).
    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
    /* v14.57 · EL RESPALDO — si el Escape sintético no desmontó
       al monje (rutas de dispositivo real: IME vivo, foco comido),
       la puerta profunda de la casa lo trae a casa IGUAL. Dos
       reintentos escalonados; el tercero es el vigilía de siempre
       (el MutationObserver recoge la ley cuando .monk muera). */
    setTimeout(function () {
      try {
        if (document.querySelector('.monk') &&
            window.__fuegoGoHome) window.__fuegoGoHome();
      } catch (e) {}
    }, 350);
    setTimeout(function () {
      try {
        if (document.querySelector('.monk') &&
            window.__FuegoNav) window.__FuegoNav('home');
      } catch (e) {}
    }, 800);
  }
  function fmt(sec) {
    sec = Math.max(0, Math.round(sec));
    var m = String(Math.floor(sec / 60)).padStart(2, '0');
    var s = String(sec % 60).padStart(2, '0');
    return m + ':' + s;
  }
  function vib(p) { try { navigator.vibrate && navigator.vibrate(p); } catch (e) {} }

  /* ── EL CSS DE LA LEY ──────────────────────────────────────── */
  var CSS = [
    // Lo del bundle que esta ley viste con lo suyo (la columna de
    // tiempo VIVE en el flujo — sin tinta — para que la llama
    // centre EXACTAMENTE como en la 14.44; su texto pinta la ley):
    '.monk-time-col { display: flex !important; }',
    '.monk .monk-time, .monk .monk-time-hint { visibility: hidden !important; }',
    '.monk .monk-rosary, .monk .monk-surrender { display: none !important; }',
    // v17.6.0 · RETIRO SIM: sin botón de preview que proteger, la
    // regla queda limpia — los botones del bundle mueren todos.
    '.monk ~ div > button { display: none !important; }',
    // El texto de pases en la llama del cierre: muere (orden).
    '.forge-hint { display: none !important; }',
    '.r116 * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }',
    /* v14.57 · P8 · LA LLAMA ES EL ÚNICO COLOR — ni el blanco y
       negro de la casa (fuego-bn) ni ningún velo futuro la visten
       de gris: durante el monje, el color vive SOLO en ella (la
       evidencia: el gris acorta la sesión, el color ancla el
       objetivo — Holte/Ferraro 2020, Dekker/Baumgartner 2023). */
    '.monk .monk-center > div:first-child { filter: none !important; }',
    'html.fuego-bn .monk .monk-center > div:first-child { filter: none !important; }',
    /* el cromo del monje, monocrómo de verdad (la ley lo viste) */
    'html.r116-hora-viva .monk .monk-header { filter: grayscale(1); transition: filter .9s ease; }',
    /* P9C · EL CRECIMIENTO — la llama crece con la hora (suave) */
    '.monk .monk-center > div:first-child { transform-origin: 50% 100%; }',
    '.r116-opt .g { font-family: Sora, sans-serif; font-size: 6px; letter-spacing: 1.8px; color: #6a6a6a; border-top: .5px solid #1c1c1c; padding-top: 4px; margin-top: 2px; width: 100%; text-align: center; }',

    /* ═══ LA PUERTA · LA VELA ═════════════════════════════════ */
    '.r116-veil { position: fixed; inset: 0; z-index: 60; }',
    '.r116-veil > .r116-cima, .r116-veil > .r116-riel, .r116-veil > .r116-aun { animation: r116fade .32s ease both; }',
    '.r116-noche { position: absolute; inset: 0; background: #050505; -webkit-mask-image: radial-gradient(circle at var(--hx, 50%) var(--hy, 46%), transparent 0 138px, #000 232px); mask-image: radial-gradient(circle at var(--hx, 50%) var(--hy, 46%), transparent 0 138px, #000 232px); transition: opacity .55s ease .28s; }',
    '.r116-luz { position: absolute; inset: 0; background: radial-gradient(circle at var(--hx, 50%) var(--hy, 46%), rgba(5,5,5,.56) 0 84px, rgba(5,5,5,.28) 148px, rgba(5,5,5,0) 224px); transition: opacity .72s ease; }',
    '.r116-veil > .r116-cima { position: absolute; z-index: 2; left: 0; right: 0; top: 92px; display: flex; flex-direction: column; align-items: center; gap: 14px; transition: opacity .25s ease; }',
    '.r116-kicker { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 4px; color: #6a6a6a; font-weight: 400; }',
    '.r116-una { font-family: Sora, sans-serif; font-size: 11px; color: #5a5a5a; letter-spacing: .4px; font-weight: 300; text-align: center; line-height: 1.7; padding: 0 40px; }',
    /* el riel de bloques — la familia del rosario y de las fichas */
    '.r116-riel { position: absolute; z-index: 2; left: 50%; transform: translateX(-50%); top: calc(var(--hy, 46%) + var(--fh, 150px) + 2px); display: flex; width: min(88vw, 342px); padding-top: 11px; transition: opacity .25s ease; }',
    '.r116-opt { flex: 1; display: flex; flex-direction: column; align-items: center; gap: 7px; padding: 15px 0 12px; cursor: pointer; position: relative; transition: transform .18s ease; }',
    '.r116-opt + .r116-opt { border-left: .5px solid #1c1c1c; }',
    '.r116-opt .n { font-family: Bebas Neue, Sora, sans-serif; font-size: 36px; color: #f4f4f4; line-height: 1; letter-spacing: 1px; transition: color .25s, text-shadow .25s; }',
    '.r116-opt .m { font-family: Sora, sans-serif; font-size: 8.5px; letter-spacing: 2.5px; color: #6a6a6a; }',
    '.r116-opt .p { font-family: Sora, sans-serif; font-size: 11px; color: #ffb53d; letter-spacing: 1px; font-weight: 600; transition: text-shadow .25s; }',
    '.r116-opt:active { transform: scale(.96); }',
    '.r116-opt:active .n { color: #ffb53d; }',
    '.r116-opt:active .p { text-shadow: 0 0 12px #ffb53daa; }',
    '.r116-opt.max .n { color: #ffb53d; text-shadow: 0 0 22px #ffb53d44; }',
    '.r116-opt .corona { position: absolute; top: -4px; left: 50%; transform: translateX(-50%); font-family: Sora, sans-serif; font-size: 6.5px; letter-spacing: 1.5px; color: #ffb53d; background: #050505; padding: 2px 6px; border: .5px solid #ff8a1f2e; border-radius: 5px; white-space: nowrap; }',
    '.r116-aun { position: absolute; z-index: 2; bottom: 30px; left: 0; right: 0; display: block; margin: 0 auto; font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 3px; color: #4a4a4a; background: none; border: none; padding: 12px 20px; cursor: pointer; transition: opacity .25s ease; }',
    /* la ignición */
    '.r116-veil.enciende > .r116-cima, .r116-veil.enciende > .r116-riel, .r116-veil.enciende > .r116-aun { opacity: 0; pointer-events: none; }',
    '.r116-veil.enciende > .r116-luz { opacity: 0; }',
    '.r116-veil.enciende > .r116-noche { opacity: 0; }',
    '.r116-chispa { position: absolute; z-index: 3; width: 3px; height: 3px; border-radius: 50%; background: #ffb53d; box-shadow: 0 0 7px #ffb53dbb; pointer-events: none; animation: r116chispa .78s cubic-bezier(.32,.6,.4,1) forwards; }',
    '@keyframes r116chispa { 0% { opacity: 0; transform: translate(0,0) scale(1.15); } 12% { opacity: 1; } 100% { opacity: 0; transform: translate(var(--dx), var(--dy)) scale(.35); } }',
    '.r116-premio { position: absolute; z-index: 3; font-family: Sora, sans-serif; font-size: 13.5px; font-weight: 600; color: #ffc76a; letter-spacing: 1px; text-shadow: 0 1px 4px #000, 0 0 3px #000, 0 0 16px #ffb53dcc; pointer-events: none; animation: r116premio .92s cubic-bezier(.3,.55,.35,1) .05s forwards; }',
    '@keyframes r116premio { 0% { opacity: 0; transform: translate(0,0); } 15% { opacity: 1; } 100% { opacity: 0; transform: translate(var(--dx), var(--dy)) scale(1.25); } }',

    /* ═══ LA HORA · LAS CLASES 14.44 DE VERDAD ════════════════
       El overlay construye LOS MISMOS NODOS del bundle (la CSS
       original — intacta desde la 14.44 — los viste): posición y
       composición del fuego, columna de tiempo, rosario .bead y
       rendirse con su hairline. Sólo el lienzo y el foco de los
       60 segundos son de la ley. */
    '.r116-hora { position: absolute; inset: 0; z-index: 40; pointer-events: none; display: flex; flex-direction: column; animation: r116fade .28s ease both; }',
    '.r116-hora .r116-flama { visibility: hidden; }', // sostiene el sitio de la llama real
    '.r116-hora .monk-surrender { pointer-events: auto; }',
    '.r116-hora .monk-progress { position: relative; }',
    '.r116-hora.hold .r116-foco { opacity: 1; }',
    '.r116-hora.hold .monk-rosary { opacity: .13; }',
    '.r116-hora.hold .monk-surrender .surr-t { opacity: 0; }',
    '.r116-hora .monk-surrender.armed .surr-t { color: #ff6a4d; }',
    '.r116-hora .r116-foco { position: absolute; left: 0; right: 0; top: -4px; display: flex; flex-direction: column; align-items: center; gap: 7px; opacity: 0; transition: opacity .35s; pointer-events: none; }',
    '.r116-hora .r116-foco .cuenta { font-family: Sora, sans-serif; font-size: 13px; letter-spacing: 4px; color: #ff8a1f; height: 15px; line-height: 15px; }',
    '.r116-hora .r116-foco .copy { font-family: Sora, sans-serif; font-size: 10.5px; color: #7a7a7a; letter-spacing: .3px; line-height: 1.6; text-align: center; max-width: 300px; min-height: 34px; padding: 0 18px; font-weight: 300; }',
    /* ═══ v14.56 · EL SILENCIO HONESTO (indicador + permiso) ═══ */
    '.r116-dnd { position: absolute; top: 52px; left: 0; right: 0; z-index: 45; display: flex; flex-direction: column; align-items: center; gap: 6px; font-family: Sora, sans-serif; opacity: 1; transform: none; pointer-events: auto; animation: r116fade .8s ease both; }',
    '.r116-dnd .t { display: flex; align-items: center; gap: 7px; font-size: 10px; letter-spacing: 3px; color: var(--ink3, #8a8a8a); font-weight: 400; }',
    '.r116-dnd .t svg { display: block; }',
    '.r116-dnd .s { font-size: 9px; letter-spacing: 1px; color: var(--ink3, #6a6a6a); opacity: .75; font-weight: 300; text-align: center; max-width: 300px; line-height: 1.7; }',
    '.r116-dnd .puerta { margin-top: 2px; font-size: 9px; letter-spacing: 2.5px; color: #ffb53d; border: .5px solid #ff8a1f44; border-radius: 999px; padding: 7px 16px; background: none; cursor: pointer; }',
    '.r116-dnd .puerta:active { background: #ff8a1f14; }',
    'html.r116-oculta-dnd .monk-dnd { opacity: 0 !important; }',
    '.r116-permiso { position: fixed; inset: 0; z-index: 75; background: #050505f2; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 18px; padding: 34px; animation: r116fade .3s ease both; }',
    '.r116-permiso .luna { width: 46px; height: 46px; border-radius: 50%; border: .5px solid #2a2a2a; display: flex; align-items: center; justify-content: center; background: radial-gradient(circle at 50% 38%, #ff8a1f14, transparent 70%); }',
    '.r116-permiso .k { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 5px; color: #6a6a6a; }',
    '.r116-permiso .t { font-family: Sora, sans-serif; font-size: 15px; letter-spacing: 3px; color: #f4f4f4; font-weight: 300; text-align: center; }',
    '.r116-permiso .s { font-family: Sora, sans-serif; font-size: 11.5px; color: #8a8a8a; letter-spacing: .3px; line-height: 1.8; text-align: center; max-width: 310px; font-weight: 300; }',
    '.r116-permiso .s b { color: #d4d4d4; font-weight: 600; }',

    /* ═══ EL CIERRE (la verdad del pago) ══════════════════════ */
    '.r116-cierre { position: fixed; inset: 0; z-index: 70; background: #050505; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 20px; padding: 30px; animation: r116fade .6s ease both; }',
    '.r116-cierre .k { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 5px; color: #6a6a6a; }',
    '.r116-cierre .n { font-family: Bebas Neue, Sora, sans-serif; font-size: 44px; color: #ffb53d; line-height: 1; text-shadow: 0 0 24px #ffb53d59; letter-spacing: 3px; }',
    '.r116-cierre .n small { font-size: 16px; color: #8a6a3a; letter-spacing: 4px; }',
    '.r116-cierre .escalón { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 1.6px; color: #7a7a7a; text-align: center; line-height: 1.8; }',
    '.r116-cierre .escalón b { color: #b9b9b9; font-weight: 600; }',
    '.r116-cierre .tope { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 1.4px; color: #8a8a8a; text-align: center; line-height: 1.8; max-width: 300px; }',
    '.r116-btn { font-family: Sora, sans-serif; font-size: 11px; letter-spacing: 3px; color: #ffb53d; background: none; border: .5px solid #ff8a1f55; border-radius: 999px; padding: 13px 30px; cursor: pointer; margin-top: 8px; }',
    '.r116-btn:active { background: #ff8a1f14; }',
    '@keyframes r116fade { from { opacity: 0; } to { opacity: 1; } }'
  ].join('\n');

  /* ── LOS COPY POR ETAPAS DE LOS 60 SEGUNDOS ────────────────── */
  var COPY_OLA = 'Lo que sientes no es una emergencia: es una ola de dopamina. Sube… y baja sola.';
  var COPY_COSTE = 'Si te rindes ahora: el fuego cae a 1 y la racha vuelve a cero. Ese es todo el drama.';
  var COPY_IDENTIDAD = 'Ya aguantaste lo más difícil. Termina esta hora como quien cumple su palabra.';

  /* ── LA LEY ────────────────────────────────────────────────── */
  var montado = null; // el .f-safe del monje del bundle
  var capa = null;    // la capa .r116 de esta ley
  var hora = null;    // {ini, mins, cerrado}
  var rendicion = null; // estado de la salida de 60 s
  var tFlash = null;  // el aviso de la ola bajada

  /* v17.6.0 · LA VIDA DICHA — lo último que la ley contó al motor
     sobre el voto. La guarda evita repetir la orden en cada mutación
     del DOM (el observer dispara MUCHO) y el arranque sin .monk dice
     '0' una sola vez: un bloque muerto con el proceso (reinició el
     móvil a mitad de hora) ya no deja el launcher en grises para
     siempre — y si el bundle reanuda el voto, su montaje dice '1'. */
  var vidaDicha = null;
  function decirVida(v) {
    if (vidaDicha === v) return;
    vidaDicha = v;
    try { if (window.FuegoNative && FuegoNative.monkVida) FuegoNative.monkVida(v); } catch (e) {}
  }

  function vestir(fsafe) {
    montado = fsafe;
    // v17.6.0 · LA VIDA REAL DEL VOTO — el .monk montó: el motor
    // viste el blanco y negro del launcher (sólo mientras el
    // bloque corra de verdad).
    decirVida('1');
    if (capa && capa.isConnected) return;
    capa = el('div', 'r116');
    var st = el('style'); st.textContent = CSS; capa.appendChild(st);
    document.body.appendChild(capa);
    if (!horaViva()) puerta(); else horaArrancar(horaViva());
  }

  function desvestir() {
    // El monje se desmontó (Escape / navegación): la ley se recoge.
    if (_dndNodo) { try { _dndNodo.remove(); } catch (e) {} _dndNodo = null; }
    try {
      var pv = document.querySelector('.r116-permiso');
      if (pv) pv.remove();
      document.documentElement.classList.remove('r116-oculta-dnd');
    } catch (e) {}
    if (capa) { try { capa.remove(); } catch (e) {} capa = null; }
    if (rendicion) { rendicion = null; }
    if (tFlash) { clearTimeout(tFlash); tFlash = null; }
    var horaVieja = montado ? montado.querySelector('.r116-hora') : null;
    if (horaVieja) { try { horaVieja.remove(); } catch (e) {} }
    montado = null;
    // v17.6.0 · el voto murió (Escape, «no» al sheet, navegación):
    // el gris del launcher muere con él — sin esperarlo todo a
    // monkDone (que a veces nunca llega: ahí estaba el bug).
    decirVida('0');
    try { document.documentElement.classList.remove('r116-hora-viva'); } catch (e) {}
    if (hora && !hora.cerrado) { // abortada: la voz vuelve SIEMPRE
      silencioOff();
      horaMatar(); hora = null;
    }
  }

  /* ── LA LLAMA REAL: su caja y su centro (auto-calibración) ─── */
  function cajaLlama() {
    try {
      var centro = montado ? montado.querySelector('.monk-center') : null;
      if (!centro) return null;
      var flama = centro.firstElementChild; // el wrapper de la respiración
      if (!flama) return null;
      var r = flama.getBoundingClientRect();
      if (r.height < 40) return null;
      return { cx: r.left + r.width / 2, cy: r.top + r.height / 2, w: r.width, h: r.height };
    } catch (e) { return null; }
  }

  /* ── 1 · LA PUERTA · LA VELA ───────────────────────────────── */
  function puerta() {
    var veil = el('div', 'r116-veil');
    veil.appendChild(el('div', 'r116-noche'));
    veil.appendChild(el('div', 'r116-luz'));

    var cima = el('div', 'r116-cima');
    cima.appendChild(el('div', 'r116-kicker', 'EL MONJE TE ESPERA'));
    cima.appendChild(el('div', 'r116-una',
        'Elige tu bloque. Después, la puerta no existe.'));
    veil.appendChild(cima);

    // El riel: los bloques, la familia del rosario — sin cajas.
    var riel = el('div', 'r116-riel');
    DURACIONES.forEach(function (m) {
      var o = el('div', 'r116-opt' + (m === 60 ? ' max' : ''));
      o.innerHTML =
          (m === 60 ? '<span class="corona">EL MÁXIMO</span>' : '') +
          '<div class="n">' + m + '</div>' +
          '<div class="m">MIN</div>' +
          '<div class="p">+' + TABLA[m] + '</div>' +
          '<div class="g">GARANTIZADO</div>';
      // v14.55 · accesibilidad: el bloque del riel es un botón de
      // verdad para el lector de pantalla (rol, foco y su verdad).
      o.setAttribute('role', 'button');
      o.setAttribute('tabindex', '0');
      o.setAttribute('aria-label',
          'Monje ' + m + ' minutos, paga ' + TABLA[m] + ' fuego');
      o.addEventListener('keydown', function (ev) {
        if (ev.key === 'Enter' || ev.key === ' ') {
          ev.preventDefault(); encender(m, o);
        }
      });
      o.addEventListener('click', function () { encender(m, o); });
      riel.appendChild(o);
    });
    /* v14.61 · §6 LA PALABRA MÍNIMO, CON SU TRONO — orden del
       Director: «La palabra MÍNIMO debe tener especial protagonismo.
       Texto en mayúsculas. Tipografía naranja. Jerarquía visual
       destacada». Los importes SALEN DE TABLA (la lógica real del
       motor: +3/+7/+12/+20 según el bloque — nada inventado) y la
       Forja queda claramente separada como la recompensa VARIABLE
       que puede sumarse al cierre. */
    var importes = DURACIONES.map(function (m) {
      return '+' + TABLA[m];
    }).join(' · ');
    var variable = el('div', 'r116-min');
    variable.innerHTML =
        '<div class="k"><b>MÍNIMO</b>GARANTIZADO EN CADA BLOQUE</div>' +
        '<div class="n">' + importes + '<span>FUEGO, SEGÚN TU BLOQUE</span></div>' +
        '<div class="f"><b>LA FORJA PUEDE SUMAR MÁS</b> — variable, al cierre</div>';
    veil.appendChild(riel);
    veil.appendChild(variable);

    var aun = el('button', 'r116-aun', 'AÚN NO');
    aun.addEventListener('click', function () { vib(8); irHome(); });
    veil.appendChild(aun);

    capa.appendChild(veil);
    calibrar(veil);
    // La casa puede tardar un latido en asentar la llama: un solo
    // relevo sereno (el rAF ya midió el primer asiento).
    requestAnimationFrame(function () { if (veil.isConnected) calibrar(veil); });
    setTimeout(function () { if (veil.isConnected) calibrar(veil); }, 300);
  }

  /// La noche se agujerea DONDE está la llama real; el riel,
  /// justo debajo de ella.
  function calibrar(veil) {
    var c = cajaLlama();
    if (!c) return;
    veil.style.setProperty('--hx', Math.round(c.cx) + 'px');
    veil.style.setProperty('--hy', Math.round(c.cy) + 'px');
    veil.style.setProperty('--fh', Math.round(c.h / 2) + 'px');
  }

  /* ── LA IGNICIÓN — el bloque se enciende y la hora nace ────── */
  function encender(m, opt) {
    vib(8);
    var veil = opt.closest('.r116-veil');
    if (!veil || veil.classList.contains('enciende')) return;
    var c = cajaLlama() || { cx: innerWidth / 2, cy: innerHeight * .45 };

    // Las chispas: del bloque elegido a la llama.
    var r = opt.getBoundingClientRect();
    var ox = r.left + r.width / 2, oy = r.top + 14;
    var volando = [];
    for (var i = 0; i < 14; i++) {
      var s = el('span', 'r116-chispa');
      s.style.left = ox + 'px';
      s.style.top = oy + 'px';
      var jitter = (i % 5 - 2) * 9 + (i * 37 % 11 - 5);
      s.style.setProperty('--dx', Math.round(c.cx - ox + jitter) + 'px');
      s.style.setProperty('--dy', Math.round(c.cy - oy - 26 - (i % 4) * 16) + 'px');
      s.style.animationDelay = (i * 22) + 'ms';
      veil.appendChild(s);
      volando.push(s);
    }
    // El +N vuela a la llama.
    var premio = el('span', 'r116-premio', '+' + TABLA[m]);
    premio.style.left = ox + 'px';
    premio.style.top = (oy + 44) + 'px';
    premio.style.setProperty('--dx', Math.round(c.cx - ox) + 'px');
    premio.style.setProperty('--dy', Math.round(c.cy - oy - 78) + 'px');
    veil.appendChild(premio);
    volando.push(premio);

    veil.classList.add('enciende'); // la nube se disipa, la noche se va
    setTimeout(function () {
      // Lo que aún vuela termina su viaje SOBRE la hora ya nacida.
      for (var k = 0; k < volando.length; k++) {
        if (volando[k].isConnected) capa.appendChild(volando[k]);
      }
      if (!capa) return;
      horaArrancar({ ini: Date.now(), mins: m });
    }, 420);
  }

  /* ── 2 · LA HORA · LAS CLASES 14.44 DE VERDAD ──────────────── */
  function horaArrancar(h) {
    hora = h; hora.cerrado = false;
    horaGuardar(h);
    // La puerta se retira entera.
    var v = capa ? capa.querySelector('.r116-veil') : null;
    if (v) v.remove();

    // v14.56 · LA COMPOSICIÓN 14.44 — el overlay construye LOS
    // MISMOS NODOS del bundle (monk-center con su gap de 26, la
    // columna de tiempo con su gap de 9, el rosario .bead de 9px
    // gap 9, y el rendirse con su hairline l/r 40 · b 14): la CSS
    // ORIGINAL de la casa (idéntica a la 14.44) los viste. La
    // llama que se ve es la REAL del bundle, bajo el hueco del
    // espejo. Sólo el texto y la lógica son de la ley: duración
    // elegida, cuentas = mins/5 y los 60 s de verificación.
    var horaCapa = el('div', 'r116-hora');
    var centro = el('div', 'monk-center');
    var flama = el('div', 'r116-flama');
    var tcol = el('div', 'monk-time-col');
    var time = el('div', 'monk-time', '··:··');
    time.setAttribute('aria-live', 'polite');
    var hint = el('div', 'monk-time-hint', 'toca para ver el tiempo');
    tcol.appendChild(time); tcol.appendChild(hint);
    centro.appendChild(flama); centro.appendChild(tcol);
    horaCapa.appendChild(centro);

    // La zona del rosario — y su doble (el foco de la rendición).
    var zona = el('div', 'monk-progress');
    var ros = el('div', 'monk-rosary');
    var total = h.mins * 60;
    var cuentas = Math.max(1, Math.round(h.mins / 5));
    ros.setAttribute('role', 'img');
    ros.setAttribute('aria-label',
        cuentas + ' brasas · 5 minutos cada una');
    ros.title = 'Cada brasa son 5 minutos servidos de la hora';
    for (var i = 0; i < cuentas; i++) ros.appendChild(el('span', 'bead'));
    var foco = el('div', 'r116-foco');
    var cuenta = el('div', 'cuenta', '&nbsp;');
    cuenta.setAttribute('aria-live', 'polite');
    var copy = el('div', 'copy', '&nbsp;');
    foco.appendChild(cuenta); foco.appendChild(copy);
    zona.appendChild(ros); zona.appendChild(foco);
    horaCapa.appendChild(zona);

    // La salida de la 14.44: la palabra, su hairline y su brasa.
    var salir = el('div', 'monk-surrender');
    salir.setAttribute('role', 'button');
    salir.setAttribute('tabindex', '0');
    salir.setAttribute('aria-label',
        'Rendirse: mantén pulsado 60 segundos; soltar lo cancela');
    var palabra = el('span', 'surr-t', 'rendirse');
    var track = el('span', 'surr-track');
    var fill = el('span', 'surr-fill');
    track.appendChild(fill);
    var teach = null; // la lección de la 14.44, tras un toque corto
    salir.appendChild(palabra); salir.appendChild(track);
    horaCapa.appendChild(salir);

    // El espejo se calibra con el .monk REAL (padding y llama).
    function espejar() {
      try {
        var m = montado ? montado.querySelector('.monk') : null;
        if (!m) return;
        var cs = getComputedStyle(m);
        horaCapa.style.padding = cs.padding;
        var mc = m.querySelector('.monk-center');
        var fl = mc ? mc.firstElementChild : null;
        if (fl) {
          flama.style.width = fl.offsetWidth + 'px';
          flama.style.height = fl.offsetHeight + 'px';
        }
      } catch (e) {}
    }



    if (montado) montado.appendChild(horaCapa);
    else if (capa) capa.appendChild(horaCapa);
    espejar();
    requestAnimationFrame(espejar);
    setTimeout(espejar, 300); // un solo relevo sereno

    /* v14.57 · P9C · LA LLAMA CRECE CON LA HORA — el progreso se
       VE en el único objeto con color: nace a su tamaño y crece
       hasta un 22 % más al completar (goal gradient de Kivetz:
       el esfuerzo se acelera al ver la meta cerca). Suave: la
       transición de 1 s pule cada latido de 250 ms. */
    var flamaReal = null;
    try {
      var mc = montado ? montado.querySelector('.monk .monk-center') : null;
      flamaReal = mc ? mc.firstElementChild : null;
      if (flamaReal) {
        flamaReal.style.transition = 'transform 1s linear';
        flamaReal.style.transform = 'scale(1)';
      }
    } catch (e) {}
    try { document.documentElement.classList.add('r116-hora-viva'); } catch (e) {}
    function crecer(prog) {
      try {
        if (flamaReal) {
          flamaReal.style.transform =
              'scale(' + (1 + 0.22 * Math.max(0, Math.min(1, prog))).toFixed(4) + ')';
        }
      } catch (e) {}
    }

    // El tiempo oculto: tocar la llama (el .monk del bundle) lo revela.
    var revelada = false, tRevelar = null;
    function revelar() {
      revelada = true;
      time.classList.add('on'); hint.classList.add('off');
      if (tRevelar) clearTimeout(tRevelar);
      tRevelar = setTimeout(function () {
        revelada = false;
        time.classList.remove('on'); hint.classList.remove('off');
      }, 3000);
    }
    var monkBox = montado ? montado.querySelector('.monk') : null;
    if (monkBox) monkBox.addEventListener('click', revelar);

    // LA SALIDA DE LOS 60 SEGUNDOS (orden del Director: mantener
    // 60 s y cancelar si se suelta — sobre el botón 14.44).
    var HOLD = 60;
    function leccion() { // la lección de la 14.44, al toque corto
      if (rendicion) return;
      if (!teach) {
        teach = el('span', 'surr-teach on', 'mantén pulsado');
        salir.appendChild(teach);
      } else {
        teach.classList.add('on');
      }
    }
    function iniciarRendicion(ev) {
      if (rendicion) return;
      try { ev && ev.preventDefault && ev.preventDefault(); } catch (e) {}
      try { ev && ev.pointerId != null && salir.setPointerCapture(ev.pointerId); } catch (e) {}
      if (tFlash) { clearTimeout(tFlash); tFlash = null; }
      if (teach) teach.classList.remove('on');
      rendicion = { ini: Date.now(), raf: 0 };
      horaCapa.classList.add('hold');
      salir.classList.add('armed');
      palabra.textContent = 'mantén…';
      (function paso() {
        if (!rendicion) return;
        var t = (Date.now() - rendicion.ini) / 1000;
        var restante = Math.max(0, HOLD - t);
        fill.style.width = Math.min(100, (t / HOLD) * 100) + '%';
        cuenta.textContent = t < 1 ? 'MANTÉN · ' + HOLD + ' S' : Math.ceil(restante) + ' S';
        copy.innerHTML = t < 18 ? COPY_OLA : (t < 38 ? COPY_COSTE : COPY_IDENTIDAD);
        if (t >= HOLD) { ejecutarRendicion(); return; }
        rendicion.raf = requestAnimationFrame(paso);
      })();
    }
    function soltarRendicion() {
      if (!rendicion) return;
      cancelAnimationFrame(rendicion.raf);
      rendicion = null;
      salir.classList.remove('armed');
      fill.style.width = '0%';
      palabra.textContent = 'rendirse';
      // La ola bajó sola: el aviso respira un instante y todo vuelve.
      cuenta.textContent = 'la ola bajó sola';
      copy.innerHTML = 'sigue en tu hora — el tiempo nunca se pausa';
      leccion();
      tFlash = setTimeout(function () {
        tFlash = null;
        horaCapa.classList.remove('hold');
        cuenta.innerHTML = '&nbsp;'; copy.innerHTML = '&nbsp;';
      }, 1700);
    }
    // Si la pantalla se apaga o la casa se esconde, la pulsación
    // muere (nadie sostiene un botón sin mirar).
    function oculto() { if (document.hidden) soltarRendicion(); }
    document.addEventListener('visibilitychange', oculto);

    salir.addEventListener('pointerdown', iniciarRendicion);
    salir.addEventListener('pointerup', soltarRendicion);
    salir.addEventListener('pointercancel', soltarRendicion);
    salir.addEventListener('keydown', function (ev) {
      if (ev.key !== 'Enter' && ev.key !== ' ') return;
      ev.preventDefault();
      if (!rendicion) iniciarRendicion(ev);
    });
    salir.addEventListener('keyup', function (ev) {
      if (ev.key !== 'Enter' && ev.key !== ' ') return;
      soltarRendicion();
    });
    try {
      salir.addEventListener('contextmenu', function (e) { e.preventDefault(); });
    } catch (e) {}

    // EL LATIDO de la hora (las cuentas .bead de la 14.44).
    var cuentasLit = -1;
    function latido() {
      if (!hora || hora.cerrado) return;
      var t = (Date.now() - hora.ini) / 1000;
      var restante = total - t;
      crecer(t / total); // P9C · la llama crece con el progreso real
      if (revelada) time.textContent = fmt(restante);
      var lit = Math.min(cuentas, Math.floor(t / (total / cuentas)));
      if (lit !== cuentasLit) {
        cuentasLit = lit;
        var is = ros.querySelectorAll('.bead');
        for (var j = 0; j < is.length; j++) is[j].classList.toggle('lit', j < lit);
      }
      if (restante <= 0) { cierre(); return; }
      setTimeout(latido, 250);
    }
    latido();
  }



  /* ── 3 · EL CIERRE (la verdad del pago) ────────────────────── */
  function cierre() {
    if (!hora || hora.cerrado) return;
    hora.cerrado = true;
    var mins = hora.mins;
    horaMatar();
    silencioOff(); // v14.57 · la voz vuelve con el cierre
    try { document.documentElement.classList.remove('r116-hora-viva'); } catch (e) {}
    vib([0, 40, 80, 40]);

    // La verdad antes de la fiesta: preguntar al motor (tabla + tope
    // + forja — v14.57: el mínimo garantizado y la variable juntas).
    window.__fuegoMonkVerdad = function (v) {
      window.__fuegoMonkVerdad = null;
      pintarCierre(mins, v || { paga: TABLA[mins] || 0, tabla: TABLA[mins] || 0, tope: false, forja: null });
    };
    try {
      if (window.FuegoNative && FuegoNative.monkPago) FuegoNative.monkPago(mins);
      setTimeout(function () {
        if (window.__fuegoMonkVerdad) { // el motor calló (banco/mocks)
          window.__fuegoMonkVerdad({ paga: TABLA[mins] || 0, tabla: TABLA[mins] || 0, tope: false, forja: null });
        }
      }, 900);
    } catch (e) {
      pintarCierre(mins, { paga: TABLA[mins] || 0, tabla: TABLA[mins] || 0, tope: false, forja: null });
    }
  }

  function pintarCierre(mins, v, sim) {
    var pago = Number(v.paga) || 0;
    var tope = v.tope === true || v.tope === 'true';
    var siguiente = DURACIONES[DURACIONES.indexOf(mins) + 1];

    var c = el('div', 'r116-cierre');
    c.appendChild(el('div', 'k', sim ? 'HORA CUMPLIDA · SIMULACIÓN' : 'HORA CUMPLIDA'));
    if (pago > 0) {
      var n = el('div', 'n', '+' + pago + ' <small>FUEGO</small>');
      c.appendChild(n);
      if (siguiente) {
        c.appendChild(el('div', 'escalón',
            'EL SIGUIENTE ESCALÓN: <b>' + siguiente + ' MIN → +' + TABLA[siguiente] +
            '</b> · +' + (TABLA[siguiente] - TABLA[mins]) + ' MÁS'));
      } else {
        c.appendChild(el('div', 'escalón',
            '<b>EL BLOQUE MÁXIMO</b> · LA DISCIPLINA YA ES LA RECOMPENSA'));
      }
      /* v14.57 · P9B · LA FORJA EN EL CIERRE — el mínimo ya está
         prometido y pagado; la variable se REVELA aquí (la tirada
         del día: común +2..+6 · raro la llama viste su aspecto
         24 h · pluma la que revive brasas frías). */
      var fj = v && v.forja;
      if (fj && typeof fj === 'object') {
        if (fj.prize === 'comun') {
          c.appendChild(el('div', 'escalón',
              'LA FORJA HA MARTILLADO: <b>+' + (Number(fj.gain) || 0) +
              ' FUEGO MÁS</b> · ya sumados al contador'));
        } else if (fj.prize === 'raro') {
          var nombre = fj.cosmetic === 'rescoldoFenix'
              ? 'RESCOLDO DEL FÉNIX' : 'AURA DEL FÉNIX';
          c.appendChild(el('div', 'escalón',
              'LA FORJA TE VISTE: <b>' + nombre + '</b> · tu llama lo ' +
              'lleva puesto durante 24 horas, gratis'));
        } else if (fj.prize === 'pluma') {
          c.appendChild(el('div', 'escalón',
              'LA FORJA TE DA LA <b>PLUMA DE FÉNIX</b> · revivirá una ' +
              'brasa caducada cuando la necesites'));
        }
        if (fj.prize === 'comun' && fj.downgraded === true) {
          c.appendChild(el('div', 'tope',
              '(Ya llevabas una pluma: la forja no paga humo — tomó el raro.)'));
        }
      }
    } else {
      c.appendChild(el('div', 'n', '<small>HOY YA DISTE TODO</small>'));
      c.appendChild(el('div', 'tope',
          'El bloque cuenta (minutos, racha, forja) pero el fuego del monje ' +
          'ya pagó su tope de hoy. Mañana a las 04:00, la casa vuelve a pagar.'));
    }
    if (tope && pago > 0) {
      c.appendChild(el('div', 'tope',
          'El tope del día (+60) recortó parte del premio de la tabla.'));
    }
    var btn = el('button', 'r116-btn', 'VOLVER AL FUEGO');
    btn.addEventListener('click', function () {
      vib(10);
      try {
        if (window.FuegoNative && FuegoNative.monkDone) FuegoNative.monkDone(mins);
      } catch (e) {}
      c.remove();
      irHome(); // el vuelo del +N sobre el número lo trae el motor
    });
    c.appendChild(btn);
    capa.appendChild(c);
  }

  /* ── 4 · LA RENDICIÓN EJECUTADA ────────────────────────────── */
  function ejecutarRendicion() {
    rendicion = null;
    horaMatar();
    hora = null;
    silencioOff(); // v14.57 · la voz vuelve (rendirse también sale)
    try { document.documentElement.classList.remove('r116-hora-viva'); } catch (e) {}
    vib([0, 60, 60, 120]);
    try {
      if (window.FuegoNative && FuegoNative.monkRendicion) FuegoNative.monkRendicion();
    } catch (e) {}
    var c = el('div', 'r116-cierre');
    c.appendChild(el('div', 'k', 'TE RENDISTE'));
    c.appendChild(el('div', 'n', '1 <small>FUEGO</small>'));
    c.appendChild(el('div', 'tope',
        'La llama queda en 1 y la racha vuelve a cero. Sin drama: es un hecho.<br>' +
        'La próxima hora te espera cuando la llames.'));
    var btn = el('button', 'r116-btn', 'VOLVER AL FUEGO');
    btn.addEventListener('click', function () { c.remove(); irHome(); });
    c.appendChild(btn);
    capa.appendChild(c);
  }

  /* ── EL BACK DEL SISTEMA: dentro de la hora, la puerta no existe
     (orden del Director: «que no salga de la pantalla salvo
     rindiéndose»). En la PUERTA (antes de elegir) el back sigue
     vivo: quien aún no entró, puede irse. */
  var _canBackOrig = window.__fuegoCanBack;
  window.__fuegoCanBack = function () {
    if (hora && !hora.cerrado) return 'home'; // = quedarse
    try { return _canBackOrig ? _canBackOrig() : 'back'; } catch (e) { return 'back'; }
  };

  /* ── 5 · EL VIGÍA: el monje del bundle monta/desmonta ──────── */
  function escanear() {
    var m = document.querySelector('.monk');
    if (m) {
      var fs = m.closest('.f-safe') || m.parentElement;
      if (fs && fs !== montado) { vestir(fs); pedirDndPulso(); }
    } else if (montado && !document.querySelector('.monk')) {
      desvestir();
      pintarDndHonesto(false, false); // recoge el indicador
    } else if (!m && !horaViva()) {
      /* v14.57 · P7 · EL AUTOSANEO — sin monje y sin hora, NADA de
         esta ley puede vivir en el DOM: la casa amanece a color
         pase lo que pase (proceso muerto, reload a mitad, IME,
         permiso cancelado, back, swipe — todos los caminos). */
      try {
        var huérfanos = document.querySelectorAll(
            '.r116-veil, .r116-hora, .r116-cierre, .r116-permiso, .r116-dnd');
        var limpiar = false;
        for (var i = 0; i < huérfanos.length; i++) {
          huérfanos[i].remove(); limpiar = true;
        }
        if (limpiar) {
          document.documentElement.classList.remove('r116-oculta-dnd');
          document.documentElement.classList.remove('r116-hora-viva');
          montado = null;
          // v17.6.0 · huérfanos: el voto murió — el gris muere con él.
          decirVida('0');
          if (capa) { try { capa.remove(); } catch (e) {} capa = null; }
        }
      } catch (e) {}
    }
  }
  /* v14.57 · P7 · al volver de la pantalla del sistema (permiso
     concedido O cancelado): si el monje murió mientras fuera, la
     ley se recoge al instante — ningún velo sobrevive a la casa. */
  document.addEventListener('visibilitychange', function () {
    setTimeout(function () {
      try { escanear(); } catch (e) {}
    }, 250);
  });
  new MutationObserver(function () { escanear(); if (!montado) decirVida('0'); })
      .observe(document.documentElement, { childList: true, subtree: true });

  // «EL FUEGO PAGA TUS PASES» — cinturón: si el cierre del bundle
  // llegara a pintarse (carrera de los 60 min), sus hints de pases
  // mueren igual (orden del Director: fuera el texto de pases).
  new MutationObserver(function () {
    var hs = document.querySelectorAll('.forge-hint, .monk-close .forge-hint');
    for (var i = 0; i < hs.length; i++) {
      var t = (hs[i].textContent || '').trim();
      if (t.indexOf('PASES') >= 0) hs[i].style.display = 'none';
    }
  }).observe(document.documentElement, { childList: true, subtree: true, characterData: true });

  escanear();
  // v17.6.0 · el arranque dice la verdad: sin voto montado, el gris
  // del launcher muere (bloque perdido con el proceso incluido).
  if (!montado) decirVida('0');
})();
