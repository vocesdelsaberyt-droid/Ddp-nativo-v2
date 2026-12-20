/* ════════════════════════════════════════════════════════════════
   FUEGO R117 · EL DESCUBRIMIENTO DEL FUEGO — v14.53.0
   ────────────────────────────────────────────────────────────────
   Orden del Director: la primera vez que un usuario entra, el fuego
   debe invitar a pulsarlo — «no quiero que parezca un tutorial
   barato: natural, premium y visualmente atractivo». Al pulsarlo,
   una explicación interactiva enseña DOS cosas:
     1 · La próxima vez, TOCAR EL FUEGO abre EL MONJE.
     2 · El fuego SE CONSIGUE Y CRECE con las acciones y el progreso
         de la casa (horas lejos del móvil, bloques de foco, racha).
   Después, el indicador muere para siempre (persistido). Cerrar a
   medias NO cuenta: vuelve la próxima vez hasta completarse.

   EL DISEÑO (la mejor comprensión con el menor texto):
   · EL HALO — un anillo de brasa que respira sobre la llama real
     (2,8 s, 1 px, alfa máx .55) + la palabra «TÓCALO» microscópica
     debajo. Nada más: el fuego ES el cartel.
   · LA EXPLICACIÓN — un velo oscuro con UN AGUJERO DE LUZ sobre la
     llama REAL del usuario (su propio fuego, protagonista) y DOS
     pasos de dos líneas: TÓCALO → EL MONJE · Y CRECE → contigo.
     Al final, ENTENDIDO. Dos toques, cero párrafos.
   · QUIÉN LO VEVE — sólo la primera vez de verdad: quien ya tiene
     un fuego crecido (intensity > 20) es un veterano de la casa y
     no necesita que le enseñen la puerta (se marca en silencio).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r117) return; // idempotente
  window.__r117 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';
  var K_VISTO = 'r117.visto';

  function ls() {
    try { return JSON.parse(localStorage.getItem(STATE_KEY) || '{}') || {}; }
    catch (e) { return {}; }
  }
  var K_SIM = 'r117.sim'; // v14.56 · el taller repite la experiencia
  function esSim() {
    try { return sessionStorage.getItem(K_SIM) === '1'; } catch (e) { return false; }
  }
  function visto() {
    if (esSim()) return false; // el taller manda: la experiencia revive
    try { return localStorage.getItem(K_VISTO) === '1'; } catch (e) { return true; }
  }
  function marcar() {
    try { localStorage.setItem(K_VISTO, '1'); } catch (e) {}
  }
  function vibrar(ms) {
    try { navigator.vibrate && navigator.vibrate(ms); } catch (e) {}
  }

  /* ── EL CSS DE LA LEY ──────────────────────────────────────── */
  var CSS = [
    '.r117 * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }',
    // EL HALO — respira sobre la llama VISIBLE, la sigue a donde viva.
    // (La caja de la llama es un lienzo desbordado: el fuego pintado
    // vive en su franja central-baja — el halo se abraza a ELLA.)
    '.r117-halo { position: absolute; top: 34px; bottom: 12px; left: -10px; right: -10px;',
    '  border-radius: 50%;',
    '  border: 1px solid rgba(255,181,61,.55); pointer-events: auto; cursor: pointer;',
    '  animation: r117respira 2.8s ease-in-out infinite; z-index: 5; }',
    '.r117-halo::after { content: ""; position: absolute; inset: 6px; border-radius: 50%;',
    '  border: .5px solid rgba(255,209,102,.22); }',
    '.r117-palabra { position: absolute; bottom: 13px; left: 50%;',
    '  transform: translateX(-50%); font-family: Sora, sans-serif; font-size: 9px;',
    '  letter-spacing: 3px; color: #a08a68; white-space: nowrap; pointer-events: none;',
    '  background: rgba(5,5,5,.72); padding: 3px 9px; border-radius: 999px;',
    '  border: .5px solid rgba(255,181,61,.18);',
    '  animation: r117palabra 2.8s ease-in-out infinite; }',
    '@keyframes r117respira {',
    '  0%, 100% { opacity: 0; transform: scale(.96); }',
    '  50% { opacity: 1; transform: scale(1.045); } }',
    '@keyframes r117palabra {',
    '  0%, 100% { opacity: .25; } 50% { opacity: .9; } }',
    // LA EXPLICACIÓN — el velo con el agujero de luz.
    '.r117-velo { position: fixed; inset: 0; z-index: 65; animation: r117fade .45s ease both; }',
    '.r117-tarjeta { position: absolute; left: 0; right: 0; bottom: 15%;',
    '  display: flex; flex-direction: column; align-items: center; gap: 14px;',
    '  padding: 0 34px; text-align: center; }',
    '.r117-kicker { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 5px;',
    '  color: #6a6a6a; font-weight: 400; }',
    '.r117-titulo { font-family: Bebas Neue, Sora, sans-serif; font-size: 44px;',
    '  color: #f4f4f4; line-height: 1; letter-spacing: 2px;',
    '  text-shadow: 0 0 22px rgba(255,138,31,.25); }',
    '.r117-cuerpo { font-family: Sora, sans-serif; font-size: 12.5px; color: #9a9a9a;',
    '  letter-spacing: .4px; line-height: 1.85; font-weight: 300; max-width: 300px;',
    '  transition: opacity .3s ease, transform .3s ease; }',
    '.r117-cuerpo b { color: #ffb53d; font-weight: 600; }',
    '.r117-cuerpo.fuera { opacity: 0; transform: translateY(6px); }',
    '.r117-puntos { display: flex; gap: 7px; }',
    '.r117-puntos i { width: 7px; height: 7px; border-radius: 50%;',
    '  border: .5px solid #3a3a3a; transition: all .45s; }',
    '.r117-puntos i.on { background: #ff8a1f; border-color: #ffb53d;',
    '  box-shadow: 0 0 8px #ff8a1faa; }',
    '.r117-btn { font-family: Sora, sans-serif; font-size: 11px; letter-spacing: 3px;',
    '  color: #ffb53d; background: none; border: .5px solid #ff8a1f55;',
    '  border-radius: 999px; padding: 13px 30px; cursor: pointer; margin-top: 10px; }',
    '.r117-btn:active { background: #ff8a1f14; }',
    '@keyframes r117fade { from { opacity: 0; } to { opacity: 1; } }'
  ].join('\n');

  var capa = null;      // el div .r117 que lo viste todo
  var halo = null;      // el anillo + la palabra (hijo de la llama)
  var velo = null;      // la explicación abierta
  var _escapa = null;   // el oído del Escape mientras la explicación vive
  var paso = 0;

  /* EL CSS VIVE DESDE EL PRIMER LATIDO — el anillo nace VESTIDO:
     si su ley llegara con la explicación, montaría desnudo (estático,
     sin halo ni palabra) y su toque caería donde no debe. */
  try {
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
  } catch (e) {}

  function serena() {
    if (document.hidden) return false;
    // v14.65 · §3 — LA BANDERA DEL BAUTISMO: mientras el tour (o EL
    // ENEMIGO o EL PACTO) vive, la casa aún no es del usuario: la
    // invitación calla. El motor la quita al aterrizar y llama a
    // __fuegoDescubrimiento.escanear(): el halo nace SOLO.
    if (document.documentElement.classList.contains('fuego-tour-vivo')) {
      return false;
    }
    if (!document.querySelector('.home-anchor')) return false;
    if (document.querySelector('.photo-editor, .fe-dialog, .st-drawer, .monk, .r116-veil, .r116-cierre, .r117-velo')) return false;
    return true;
  }

  /* ── 1 · EL HALO ───────────────────────────────────────────── */
  function ponerHalo() {
    quitarHalo();
    var llama = document.querySelector('.home-flame-box');
    if (!llama) return;
    halo = document.createElement('div');
    halo.className = 'r117-halo';
    var palabra = document.createElement('div');
    palabra.className = 'r117-palabra';
    palabra.textContent = 'TÓCALO';
    halo.appendChild(palabra);
    /* El toque NACE y MUERE aquí: stopPropagation en burbuja para que
       el onClick del bundle (que abre el monje) JAMÁS lo vea — el
       primer toque del usuario es para APRENDER, no para entrar. */
    halo.addEventListener('click', function (e) {
      e.stopPropagation();
      e.preventDefault();
      abrirVelacion();
    });
    llama.appendChild(halo);
  }
  function quitarHalo() {
    if (halo) { try { halo.remove(); } catch (e) {} halo = null; }
  }

  /* ── 2 · LA EXPLICACIÓN ────────────────────────────────────── */
  /* v14.56 · LA PRIMERA EXPERIENCIA, REESCRITA — orden del
     Director: explicaciones concretas, útiles y comprensibles;
     nada de palabrería motivacional. Cuatro pasos: qué es el
     fuego y para qué · el monje (qué hace, qué significa entrar,
     cómo funciona) · cómo se gana (con la ley de la hora: +1 por
     hora completa sin desbloquear) · cómo se refleja en el
     contador. La frase del usuario YA NO vive aquí (si no
     corresponde a este paso, fuera — su sitio es la home y los
     pases). */
  var PASOS = [
    { t: 'TU FUEGO',
      c: 'El número bajo la llama es tu fuego:<br>' +
         'la cuenta del tiempo que le has devuelto a tu vida.<br>' +
         '<b>Es la moneda de la casa</b>: con él pagas tus pases.' },
    { t: 'EL MONJE',
      c: 'Tocar la llama abre <b>EL MONJE</b>: el móvil silencia<br>' +
         'las notificaciones mientras dura el bloque que elijas<br>' +
         '(15, 30, 45 o 60 minutos). Sales solo tú,<br>' +
         'manteniendo «rendirse» pulsado 60 segundos.' },
    { t: 'CÓMO SE GANA',
      c: 'Tres caminos, nada más:<br>' +
         '<b>+1 fuego por cada hora completa</b> sin desbloquear el móvil.<br>' +
         'Bloques del monje terminados: 15 min <b>+3</b> · 30 <b>+7</b> · 45 <b>+12</b> · 60 <b>+20</b>.<br>' +
         'Y <b>+5</b> por cada nuevo día de racha.' },
    { t: 'EL CONTADOR',
      c: 'Al volver a desbloquear el móvil, la recompensa<br>' +
         '<b>vuela hasta el contador y el número sube</b> delante de ti.<br>' +
         'Cada mañana, EL ENCENDIDO te dice cuánto fuego<br>' +
         'ganó tu día de ayer.' }
  ];

  function abrirVelacion() {
    if (velo) return;
    vibrar(8);
    quitarHalo();
    var llama = document.querySelector('.home-flame-box');
    var r = llama ? llama.getBoundingClientRect() : null;
    velo = document.createElement('div');
    velo.className = 'r117-velo';
    /* EL AGUJERO DE LUZ — el velo se oscurece TODO MENOS la llama
       REAL del usuario: su propio fuego es el protagonista. Pluma
       suave de 70 px para que el borde no sea un círculo recortado. */
    if (r && r.width > 4) {
      var cx = r.left + r.width / 2, cy = r.top + r.height / 2;
      var rad = Math.max(r.width, r.height) / 2 + 26;
      velo.style.background =
        'radial-gradient(circle at ' + cx + 'px ' + cy + 'px, ' +
        'transparent 0 ' + rad + 'px, rgba(5,5,5,.965) ' + (rad + 70) + 'px)';
    } else {
      velo.style.background = 'rgba(5,5,5,.965)';
    }
    var tarjeta = document.createElement('div');
    tarjeta.className = 'r117-tarjeta';
    var k = document.createElement('div');
    k.className = 'r117-kicker'; k.textContent = 'TU FUEGO';
    var t = document.createElement('div');
    t.className = 'r117-titulo'; t.textContent = PASOS[0].t;
    var c = document.createElement('div');
    c.className = 'r117-cuerpo'; c.innerHTML = PASOS[0].c;
    var puntos = document.createElement('div');
    puntos.className = 'r117-puntos';
    for (var i = 0; i < PASOS.length; i++) puntos.appendChild(document.createElement('i'));
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'r117-btn';
    btn.textContent = 'ENTENDIDO';
    // v14.55 · accesibilidad: la salida del tutorial, anunciada.
    btn.setAttribute('aria-label', 'Entendido: cerrar la explicación del fuego');
    btn.style.display = 'none';
    btn.addEventListener('click', function (e) {
      e.stopPropagation();
      terminar();
    });
    tarjeta.appendChild(k); tarjeta.appendChild(t);
    tarjeta.appendChild(c); tarjeta.appendChild(puntos);
    tarjeta.appendChild(btn);
    velo.appendChild(tarjeta);
    paso = 0;
    pintarPuntos(puntos);
    /* TOCAR en cualquier parte = paso siguiente (el final es el
       botón: la comprensión se CONFIRMA, no se tropieza). */
    velo.addEventListener('click', function () {
      if (paso < PASOS.length - 1) siguiente(t, c, puntos, btn);
    });
    /* EL ESCAPE DE LA CASA (la señal canónica que escuchan las
       páginas): cerrar a medias NO completa el descubrimiento —
       la ley no engaña: volverá la próxima vez. */
    _escapa = function (ev) {
      if (ev && ev.key !== 'Escape') return;
      cerrarVelo();
      setTimeout(function () { try { escanear(); } catch (e) {} }, 350);
    };
    window.addEventListener('keydown', _escapa, true);
    document.body.appendChild(velo);
  }

  function pintarPuntos(puntos) {
    var is = puntos.querySelectorAll('i');
    for (var j = 0; j < is.length; j++) is[j].classList.toggle('on', j <= paso);
  }
  function siguiente(t, c, puntos, btn) {
    vibrar(6);
    paso++;
    c.classList.add('fuera');
    setTimeout(function () {
      t.textContent = PASOS[paso].t;
      c.innerHTML = PASOS[paso].c;
      c.classList.remove('fuera');
      pintarPuntos(puntos);
      if (paso === PASOS.length - 1) btn.style.display = '';
    }, 300);
  }
  function cerrarVelo() {
    if (_escapa) { window.removeEventListener('keydown', _escapa, true); _escapa = null; }
    if (velo) { try { velo.remove(); } catch (e) {} velo = null; }
  }
  function terminar() {
    /* La explicación se COMPLETÓ: el descubrimiento vive una sola
       vez en la vida de esta casa. En SIMULACIÓN (taller) la
       bandera real queda intacta y el modo se apaga solo. */
    if (esSim()) {
      try { sessionStorage.removeItem(K_SIM); } catch (e) {}
    } else {
      marcar();
    }
    vibrar(10);
    cerrarVelo();
    quitarHalo();
  }

  /* ── 3 · EL VELA (la ley mira, no roba) ────────────────────── */
  function escanear() {
    // v14.54 · EL HALO QUE SOBREVIVE A LA HIDRATACIÓN — si React
    // rehidrató la casa y reemplazó el nodo de la llama, el halo
    // murió con él (desconectado) aunque la variable viva: se
    // detecta y se renace. Sin esto, la primera carrera de
    // carga/hidratación decidía a suerte si la invitación existía.
    if (halo && !halo.isConnected) halo = null;
    if (visto()) { quitarHalo(); return; }
    if (velo) return; // la explicación vive: nadie la molesta
    if (serena()) {
      if (!halo) ponerHalo();
    } else {
      quitarHalo();
    }
  }
  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () { pend = false; try { escanear(); pintarFilaAyuda(); } catch (e) {} }, 140);
  }
  new MutationObserver(alCambiar)
      .observe(document.documentElement, { childList: true, subtree: true });
  document.addEventListener('visibilitychange', function () {
    setTimeout(function () { try { escanear(); } catch (e) {} }, 200);
  });

  /* ── 4 · v14.65 · LA REGLA DEL VETERANO MURIÓ ───────────────── */
  /* El bautismo regala su +5 (45→50): «intensity > 20» marcaba el
     descubrimiento como VISTO en silencio para TODO recién bautizado
     — la invitación jamás nacía. La unicidad es ahora SOLO r117.visto:
     una vez en la vida de la casa, persistida en localStorage. */

  /// v14.54 · LA VUELTA — desde AJUSTES, el usuario puede revivir
  /// el descubrimiento (orden del Director: «salvo que el usuario
  /// decida volver a consultarla desde algún apartado de ayuda»).
  /// Fila visible para el usuario final (NO es taller).
  /* v14.65 · §4 — ¿LOS AJUSTES DE DESARROLLADOR VIVEN? La puerta
     de Adriel (r102.dev, 7 toques) o el toggle del panel (state.
     devMode). Sin ellos, la fila «El descubrimiento del fuego» NO
     existe: el descubrimiento nace solo tras el tour (§3) y repetirlo
     es cosa de quien desarrolla. */
  function devFuego() {
    try { if (localStorage.getItem('r102.dev') === '1') return true; } catch (e) {}
    try {
      var st = JSON.parse(localStorage.getItem(STATE_KEY) || '{}');
      if (st && st.devMode === true) return true;
    } catch (e) {}
    return false;
  }

  function pintarFilaAyuda() {
    if (!devFuego()) return; // §4: sin desarrollador, sin botón
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r117="ayuda"]')) return;
    var row = document.createElement('div');
    row.setAttribute('data-r117', 'ayuda');
    row.className = 'st-row f-pressable r117-ayuda';
    row.title = 'Volver a ver la explicación del fuego';
    row.addEventListener('click', function () {
      try { navigator.vibrate && navigator.vibrate(8); } catch (e) {}
      try { localStorage.removeItem(K_VISTO); } catch (e) {}
      /* la salida canónica de la casa: el halo nacerá al volver a
         la home serena (el escáner lo vela). */
      try {
        window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
      } catch (e) {}
    });
    row.innerHTML =
      '<span class="st-ico r117-ico"></span>' +
      '<div class="mid">' +
      '<div class="t">El descubrimiento del fuego</div>' +
      '<div class="s">Volver a ver qué es el fuego y cómo crece — dos toques, medio minuto</div>' +
      '</div>' +
      '<span class="arrow"></span>';
    inner.appendChild(row);
  }
  try {
    var _stAyuda = document.createElement('style');
    _stAyuda.textContent =
      '.r117-ico { background: radial-gradient(circle at 50% 42%, #ff8a1f44 0 6px, #1c1c1c 6.5px); border-radius: 50%; }';
    (document.head || document.documentElement).appendChild(_stAyuda);
  } catch (e) {}

  /* v14.65 · §3 — EL GANCHO DEL MOTOR: el puente de la casa quita
     la bandera del bautismo y llama AQUÍ: la invitación nace en el
     mismo aliento del aterrizaje (nunca un frame tarde). */
  window.__fuegoDescubrimiento = {
    escanear: function () { try { escanear(); } catch (e) {} },
    pintarFila: function () { try { pintarFilaAyuda(); } catch (e) {} }
  };

  escanear();
  try { pintarFilaAyuda(); } catch (e) {}
  [400, 1600, 4000].forEach(function (t) {
    setTimeout(function () { try { escanear(); pintarFilaAyuda(); } catch (e) {} }, t);
  });
})();
