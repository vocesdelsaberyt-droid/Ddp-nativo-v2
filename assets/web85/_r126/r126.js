/* ════════════════════════════════════════════════════════════════
   FUEGO · R126 · v16.1 · §4 «PRÓXIMAMENTE» — LA CINEMÁTICA
   ════════════════════════════════════════════════════════════════
   El botón ORO («Tu medida — FUEGO Premium, próximamente») no abría
   nada: r96 lo redujo a silencio (v15.12, la amputación de la
   compra). Hoy la entrada ES la película completa que el encargo
   pide: historia breve y auténtica, meta comunitaria, llamada a
   compartir (INTENT nativo de Android) y acción de cierre. Cero
   presión, cero urgencias falsas — la casa invita.

   LA META (documentación honesta del encargo):
     · 50.000 usuarios — la meta COMUNITARIA de desbloqueo
       (r96 v15.12 la declaraba: «se desbloquea para todos cuando
       la casa llegue a 50.000 usuarios»).
     · La cifra 50 del entitlement_service (Dart) es el UMBRAL
       INTERNO de testing (premiumActivationUsers=50), un residuo
       de laboratorio: NADA se activa solo al alcanzarla. No hay
       contador real de usuarios (la casa es 100 % local, sin
       servidor) — la meta es declarativa y se presenta como lo
       que es: una aspiración comunitaria.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__fuegoR126) return; window.__fuegoR126 = 1;

  var quieto = false;
  try { quieto = matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) {}

  function compartir() {
    try { navigator.vibrate && navigator.vibrate(12); } catch (e) {}
    try {
      var CH = window.FuegoFlutter;
      if (CH && CH.postMessage) {
        CH.postMessage(JSON.stringify({ t: 'share' }));
      }
    } catch (e) {}
  }

  var ACTOS = [
    { k: 'nacer', txt: 'Esto no es una app gigante.' },
    { k: 'nacer', txt: 'Es una casa pequeña con una llama.' },
    { k: 'vida', txt: 'Detrás hay trabajo real: código, noches,' },
    { k: 'vida', txt: 'gafas de diseñar a mano y cero anuncios.' },
    { k: 'sangre', txt: 'Mantenerla cuesta tiempo y herramientas.' },
    { k: 'sangre', txt: 'Nada se vende: hoy la llama es de todos.' },
    { k: 'meta', txt: 'La meta de la casa: 50.000 usuarios.' },
    { k: 'meta', txt: 'Llegados ahí, Premium nacerá — para todos.' },
    { k: 'pedido', txt: 'Compartirla es la forma más simple' },
    { k: 'pedido', txt: 'de ayudar a que más gente la conozca.' }
  ];

  var CSS = [
    '#oro-cine{position:fixed;inset:0;z-index:9990;display:none;',
    'background:radial-gradient(120% 80% at 50% 110%,rgba(255,138,31,.16),rgba(11,11,13,.985) 62%);',
    'color:#EDEDED;font:inherit}',
    '#oro-cine.abierto{display:flex}',
    '#oro-cine .velo{position:absolute;inset:0;backdrop-filter:blur(8px)}',
    '#oro-cine .tarjeta{position:relative;margin:auto;width:min(86vw,420px);',
    'border-radius:26px;padding:34px 26px 22px;',
    'background:linear-gradient(180deg,rgba(28,24,20,.97),rgba(16,15,14,.99));',
    'border:1px solid rgba(255,138,31,.25);box-shadow:0 34px 90px rgba(0,0,0,.6);',
    'text-align:center;overflow:hidden}',
    '#oro-cine .llama{width:64px;height:64px;margin:0 auto 10px;',
    'filter:drop-shadow(0 0 26px rgba(255,138,31,.45))}',
    '#oro-cine h2{margin:2px 0 4px;font-size:21px;letter-spacing:.02em}',
    '#oro-cine .oro{color:#FFD166;letter-spacing:.24em;font-size:10.5px;',
    'text-transform:uppercase;margin-bottom:14px}',
    '#oro-cine .frase{min-height:44px;font-size:15.5px;line-height:1.5;',
    'font-weight:300;color:#C9C4BC;transition:opacity .35s ease}',
    '#oro-cine .barra{width:120px;height:2px;border-radius:2px;margin:12px auto 4px;',
    'background:rgba(255,255,255,.10);overflow:hidden}',
    '#oro-cine .barra i{display:block;height:100%;width:0;',
    'background:linear-gradient(90deg,#FF8A1F,#FFD166);transition:width .4s linear}',
    '#oro-cine .meta{font-size:11px;color:#8A857D;margin-top:2px}',
    '#oro-cine .meta b{color:#FFB53D;font-weight:600}',
    '#oro-cine .actos{margin:18px 0 6px;display:flex;gap:8px;justify-content:center}',
    '#oro-cine .actos i{width:6px;height:6px;border-radius:50%;background:rgba(255,255,255,.14)}',
    '#oro-cine .actos i.viva{background:#FF8A1F;box-shadow:0 0 10px rgba(255,138,31,.8)}',
    '#oro-cine .botones{display:flex;flex-direction:column;gap:10px;margin-top:16px}',
    '#oro-cine .comp{border:none;border-radius:15px;padding:15px 18px;',
    'background:linear-gradient(93deg,#FF8A1F,#FFB53D);color:#160B02;',
    'font-weight:700;font-size:14.5px;letter-spacing:.03em;cursor:pointer;',
    'box-shadow:0 12px 34px rgba(255,138,31,.35)}',
    '#oro-cine .comp:active{transform:scale(.98)}',
    '#oro-cine .seguir{border:1px solid rgba(255,255,255,.14);border-radius:15px;',
    'padding:13px;background:transparent;color:#C9C4BC;font-size:13.5px;cursor:pointer}',
    '@media (prefers-reduced-motion:reduce){#oro-cine .frase{transition:none}}'
  ].join('');

  function llamaSVG() {
    return '<svg class="llama" viewBox="0 0 24 24" aria-hidden="true">' +
      '<path d="M12 2c1 3 2.5 3.5 3.5 4.5A5 5 0 0 1 17 10a5 5 0 1 1-10 0' +
      'c0-.3 0-.6.1-.9a2 2 0 1 0 3.3-2C8 4.5 11 2 12 2Z" fill="#FF8A1F"/>' +
      '<path d="M12 8c.5 1.6 1.4 2 2 2.7A2.9 2.9 0 0 1 14.8 13a2.9 2.9 0 1 1-5.8 0' +
      'c0-1 .6-1.8 1.2-2.3C11 9.9 11.8 9 12 8Z" fill="#FFD166"/>' +
      '</svg>';
  }

  var raiz = null, frase = null, barrita = null, puntos = null, acto = 0, timer = null;

  function pintar() {
    if (raiz) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    document.head.appendChild(st);
    raiz = document.createElement('div');
    raiz.id = 'oro-cine';
    raiz.setAttribute('role', 'dialog');
    raiz.setAttribute('aria-label', 'FUEGO Premium próximamente');
    raiz.innerHTML =
      '<div class="velo"></div>' +
      '<div class="tarjeta">' + llamaSVG() +
      '<h2>FUEGO Premium</h2>' +
      '<div class="oro">Próximamente</div>' +
      '<p class="frase" aria-live="polite"></p>' +
      '<div class="barra"><i></i></div>' +
      '<div class="meta">Meta de la casa · <b>50.000 usuarios</b></div>' +
      '<div class="actos"></div>' +
      '<div class="botones">' +
      '<button class="comp">COMPARTIR DOPAMINE DETOX PHONE</button>' +
      '<button class="seguir">CONTINUAR</button>' +
      '</div></div>';
    document.body.appendChild(raiz);
    frase = raiz.querySelector('.frase');
    barrita = raiz.querySelector('.barra i');
    puntos = [];
    var cont = raiz.querySelector('.actos');
    ACTOS.forEach(function () {
      var i = document.createElement('i');
      cont.appendChild(i);
      puntos.push(i);
    });
    raiz.querySelector('.comp').addEventListener('click', compartir);
    raiz.querySelector('.seguir').addEventListener('click', cerrar);
    raiz.querySelector('.velo').addEventListener('click', cerrar);
  }

  function escena() {
    if (!frase) return;
    if (acto >= ACTOS.length) return;
    var a = ACTOS[acto];
    frase.style.opacity = '0';
    setTimeout(function () {
      frase.textContent = a.txt;
      frase.style.opacity = '1';
    }, quieto ? 0 : 180);
    if (barrita) barrita.style.width =
      Math.round((acto + 1) / ACTOS.length * 100) + '%';
    puntos.forEach(function (p, i) {
      p.className = i <= acto ? 'viva' : '';
    });
    acto++;
    var t = quieto ? 900 : (a.k === 'meta' ? 2000 : 1700);
    timer = setTimeout(escena, t);
  }

  function abrir() {
    pintar();
    raiz.classList.add('abierto');
    acto = 0;
    if (timer) clearTimeout(timer);
    escena();
    try { navigator.vibrate && navigator.vibrate(8); } catch (e) {}
  }

  function cerrar() {
    if (!raiz) return;
    if (timer) clearTimeout(timer);
    raiz.classList.remove('abierto');
  }

  try {
    window.__fuegoOro = { abrir: abrir };
  } catch (e) {}

  try {
    if (location.hash === '#oro') setTimeout(abrir, 400);
    window.addEventListener('hashchange', function () {
      if (location.hash === '#oro') abrir(); else if (raiz) cerrar();
    });
  } catch (e) {}
})();
