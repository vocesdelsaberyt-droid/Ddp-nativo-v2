/* ════════════════════════════════════════════════════════════════
   FUEGO R118 · EL ESPEJO DE VERDAD + EL TALLER — v14.58.0
   ────────────────────────────────────────────────────────────────
   v14.54: El espejo — la película con datos REALES (o el velo
   honesto) + la fila del taller con datos de prueba aislados.

   v14.58 · P7 (orden del Director: «las simulaciones siguen
   teniendo errores… cada botón debe ejecutar el flujo completo
   que representa»):
     · SIMULAR EL AVISO DEL FUEGO — antes lanzaba SOLO la
       notificación nativa (sin punto rojo, sin ritual, sin
       contador: «no funciona correctamente»). HOY el botón
       ejecuta LA SECUENCIA COMPLETA: la notificación real de
       Android (tal cual llegue a las 07:30) Y el ritual in-app
       (punto rojo sobre la llama → cosecha del día de ejemplo →
       animación de recompensa → el contador rueda) — con datos
       de demostración AISLADOS: a los 90 s la verdad vuelve,
       nada se guarda.
     · SIMULAR HORAS SIN MÓVIL — antes ARMABA la recompensa y
       exigía apagar el móvil y desbloquear de verdad («al
       principio llegó a funcionar, pero posteriormente dejó de
       aparecer»: el teatro vencía a los 30 min en silencio).
       HOY los cuatro botones (+1/+2/+3/+5 — las modalidades
       reales de la ley de la hora) reproducen el flujo YA: el
       vuelo nace al instante, el contador rueda y a los 90 s la
       verdad vuelve. Repetible, aislado, sin pasos extra.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r118) return; // idempotente
  window.__r118 = 1;

  function el(tag, cls, html) {
    var e = document.createElement(tag);
    if (cls) e.className = cls;
    if (html != null) e.innerHTML = html;
    return e;
  }
  function lsGet(k) {
    try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; }
  }
  function simActivo() {
    try { return sessionStorage.getItem('espejo.sim') === '1'; } catch (e) { return false; }
  }
  function vib(ms) {
    try {
      if (window.FuegoVibra && window.FuegoVibra.postMessage) {
        window.FuegoVibra.postMessage(String(ms || 8));
        return;
      }
    } catch (e) {}
    try { navigator.vibrate && navigator.vibrate(ms || 8); } catch (e) {}
  }

  /// v14.59 · LA PUERTA UNIFICADA DE VERDAD — la causa raíz de
  /// «han desaparecido los cuatro botones»: el Director abre el
  /// desarrollo con SIETE TOQUES EN «Adri» (las Puertas de Adriel
  /// de r102, sobre el nombre del creador), que escriben la llave
  /// 'r102.dev' — y esta puerta sólo conocía OTRAS dos (el taller
  /// de r86 y el devMode del bundle). Con esa llave ausente, las
  /// cuatro filas JAMÁS nacían. Hoy las TRES llaves abren (y la de
  /// Adri es LA canónica: «El acceso debe seguir activándose
  /// mediante siete pulsaciones sobre el texto “Adri”»).
  function puertaAbierta() {
    try {
      if (localStorage.getItem('r102.dev') === '1') return true;
    } catch (e) {}
    try {
      if (localStorage.getItem('fuego_taller_on') === '1') return true;
    } catch (e) {}
    try {
      var s = JSON.parse(
          localStorage.getItem('fuego_preview_state_r39') || '{}');
      if (s && s.devMode === true) return true;
    } catch (e) {}
    return false;
  }

  /// v14.59 · LA COLOCACIÓN Y EL ORDEN — en AJUSTES · DESARROLLO
  /// (la sección «AJUSTES DE DESARROLLO →» de la casa) las cuatro
  /// simulaciones nacen AL PRINCIPIO (justo tras el buscador, antes
  /// que cualquier otra opción) y EN EL ORDEN DEL DIRECTOR:
  /// 1 El Espejo · 2 primera experiencia · 3 El Amanecer · 4 horas
  /// sin desbloquear. Cada fila nueva se inserta TRAS la última de
  /// la familia (antes la inserción individual las invertía).
  function colocar(inner, node) {
    var title = document.querySelector('.st-bar-title');
    var t = title ? (title.textContent || '').trim() : '';
    if (t.indexOf('DESARROLLO') >= 0) {
      /* la última fila de la familia (querySelectorAll: el orden
         del DOM, no el del tag — :last-of-type era por ETIQUETA y
         invertía la lista) */
      var familia = inner.querySelectorAll('[data-r118]');
      var hermana = familia.length ? familia[familia.length - 1] : null;
      if (hermana && hermana.parentNode === inner) {
        inner.insertBefore(node, hermana.nextSibling);
        return;
      }
      var find = inner.querySelector('.st-find');
      if (find && find.nextSibling) {
        inner.insertBefore(node, find.nextSibling);
        return;
      }
      var primero = inner.firstElementChild;
      if (primero) { inner.insertBefore(node, primero); return; }
    }
    inner.appendChild(node);
  }

  var CSS = [
    '.r118 * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }',
    /* EL VELO HONESTO — cubre la película, respira con la casa */
    '.r118-velo { position: fixed; inset: 0; z-index: 80; background: #050505; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 22px; padding: 34px; animation: r118fade .5s ease both; }',
    '.r118-velo .glifo { width: 46px; height: 46px; border-radius: 50%; border: .5px solid #2a2a2a; display: flex; align-items: center; justify-content: center; font-family: Sora, sans-serif; font-size: 15px; color: #6a6a6a; background: radial-gradient(circle at 50% 38%, #ff8a1f14, transparent 70%); }',
    '.r118-velo .k { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 5px; color: #6a6a6a; }',
    '.r118-velo .t { font-family: Sora, sans-serif; font-size: 15px; letter-spacing: 4px; color: #f4f4f4; font-weight: 300; }',
    '.r118-velo .s { font-family: Sora, sans-serif; font-size: 11px; color: #5a5a5a; letter-spacing: .4px; font-weight: 300; text-align: center; line-height: 1.75; max-width: 300px; }',
    '.r118-velo .semana { font-family: Sora, sans-serif; font-size: 9.5px; letter-spacing: 2px; color: #4a4a4a; }',
    '.r118-btn { font-family: Sora, sans-serif; font-size: 11px; letter-spacing: 3px; color: #ffb53d; background: none; border: .5px solid #ff8a1f55; border-radius: 999px; padding: 13px 30px; cursor: pointer; margin-top: 6px; }',
    '.r118-btn:active { background: #ff8a1f14; }',
    '.r118-salir { font-family: Sora, sans-serif; font-size: 10px; letter-spacing: 3px; color: #4a4a4a; background: none; border: none; padding: 12px 20px; cursor: pointer; }',
    '@keyframes r118fade { from { opacity: 0; } to { opacity: 1; } }',
    /* LA MARCA DE LA SEMANA — la línea de la verdad bajo el filme */
    '.r118-marca { position: fixed; left: 0; right: 0; bottom: 14px; z-index: 79; text-align: center; font-family: Sora, sans-serif; font-size: 8.5px; letter-spacing: 2.5px; color: #3f3f3f; pointer-events: none; }',
    '.r118-marca b { color: #ffb53d66; font-weight: 600; }',
    /* v14.58 · LAS HORAS DE PRUEBA — cuatro botones GRANDES e
       inequívocos (2×2): cada uno su borde, su nombre y su
       promesa. Nada de una tira que parece un solo control. */
    '.r118-horas { padding: 4px 0 10px; }',
    '.r118-h-t { font-family: Sora, sans-serif; font-size: 12px; color: #d4d4d4; letter-spacing: .3px; padding: 10px 16px 2px; }',
    '.r118-h-s { font-family: Sora, sans-serif; font-size: 10px; color: #5a5a5a; letter-spacing: .2px; line-height: 1.6; padding: 0 16px 10px; }',
    '.r118-h-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 9px; padding: 0 16px; }',
    '.r118-h-btn { display: flex; flex-direction: column; align-items: center; gap: 3px;',
    '  font-family: Sora, sans-serif; background: none; border: 1px solid #ff8a1f44; border-radius: 12px;',
    '  padding: 13px 8px 11px; cursor: pointer; }',
    '.r118-h-btn .n { font-size: 19px; font-weight: 600; color: #ffb53d; letter-spacing: 1px; }',
    '.r118-h-btn .d { font-size: 8.5px; font-weight: 300; color: #6f6f6f; letter-spacing: .4px; line-height: 1.45; text-align: center; }',
    '.r118-h-btn:active { background: #ff8a1f1c; transform: scale(.96); border-color: #ff8a1f; }',
    '.r118-h-estado { padding: 10px 16px 4px; font-family: Sora, sans-serif; font-size: 10px; color: #ffb53d; letter-spacing: .3px; line-height: 1.7; text-align: center; }',
    '.r118-h-estado b { font-weight: 600; letter-spacing: 1.2px; }',
    /* LA FILA DEL TALLER (mismo vestido que r106) */
    '.r118-ico { background: radial-gradient(circle at 50% 42%, #ff8a1f55 0 6px, #1c1c1c 6.5px); border-radius: 50%; }',
    '.r118-tag { color: #ffb53d; font-size: 8px; letter-spacing: 1.5px; border: .5px solid #ff8a1f44; border-radius: 5px; padding: 2px 7px; }',
    /* v14.62 · §F EL FUEGO DE LA ESQUINA, A MANO — el stepper ±5 */
    '.r118-t-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 9px; padding: 0 16px 4px; }',
    '.r118-t-btn { display: flex; flex-direction: column; align-items: center; gap: 3px;',
    '  font-family: Sora, sans-serif; background: none; border: 1px solid #ff8a1f44; border-radius: 12px;',
    '  padding: 12px 8px 10px; cursor: pointer; }',
    '.r118-t-btn .n { font-size: 21px; font-weight: 600; color: #ffb53d; letter-spacing: 1px; }',
    '.r118-t-btn .d { font-size: 8.5px; font-weight: 300; color: #6f6f6f; letter-spacing: .4px; line-height: 1.45; text-align: center; }',
    '.r118-t-btn:active { background: #ff8a1f1c; transform: scale(.96); border-color: #ff8a1f; }'
  ].join('\n');

  var capa = null;

  function vestir() {
    if (capa && capa.isConnected) return;
    capa = el('div', 'r118');
    var st = el('style'); st.textContent = CSS; capa.appendChild(st);
    document.body.appendChild(capa);
  }

  function estado() {
    var s = lsGet('fuego_preview_state_r39') || {};
    return {
      listo: s.espejoListo === true,
      permiso: s.espejoPermiso === true,
      week: s.espejoWeek || ''
    };
  }

  /// EL VELO HONESTO — sólo cuando la película NO puede decir la
  /// verdad. Con datos reales, el espejo corre desnudo (su gloria).
  function velo() {
    vestir();
    var e = estado();
    var v = el('div', 'r118-velo');
    v.appendChild(el('div', 'glifo', '◉'));
    v.appendChild(el('div', 'k', 'EL ESPEJO DE LA SEMANA'));
    if (!e.permiso) {
      v.appendChild(el('div', 't', 'NECESITA TU PERMISO'));
      v.appendChild(el('div', 's',
          'El espejo muestra tu semana de verdad: cuánto te guardó ' +
          'el monje y cuánto pidieron tus apps.<br><br>' +
          'Con el acceso de uso lo ves tal cual es — sin él, no ' +
          'vamos a inventarte un número.'));
      var btn = el('button', 'r118-btn', 'DAR ACCESO DE USO');
      btn.addEventListener('click', function () {
        vib(8);
        try {
          var ch = window.FuegoFlutter;
          if (ch && ch.postMessage) {
            ch.postMessage(JSON.stringify({ t: 'abrirPermisosUso' }));
          }
        } catch (ex) {}
      });
      v.appendChild(btn);
    } else {
      v.appendChild(el('div', 't', 'TU SEMANA AÚN NO CIERRA'));
      v.appendChild(el('div', 's',
          'El espejo abre cuando vivas tu primera semana completa ' +
          'con FUEGO: lunes a domingo.<br><br>' +
          'Cada sesión del monje y cada noche limpia ya están ' +
          'siendo escritas — la película las espera.'));
    }
    var salir = el('button', 'r118-salir', 'VOLVER');
    salir.addEventListener('click', function () {
      try {
        window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
      } catch (ex) {}
    });
    v.appendChild(salir);
    capa.appendChild(v);
  }

  /// LA MARCA — la línea de la verdad bajo el filme.
  function marca() {
    vestir();
    var texto = null;
    if (simActivo()) {
      texto = '<b>SIMULACIÓN</b> · datos de prueba — la verdad vuelve al salir';
    } else {
      var e = estado();
      if (e.week && e.week !== 'LA SEMANA REAL') {
        texto = e.week + ' · <b>DATOS REALES</b>';
      } else if (e.week === 'LA SEMANA REAL') {
        texto = '<b>DATOS REALES</b>';
      }
    }
    var vieja = capa.querySelector('.r118-marca');
    if (!texto) {
      if (vieja) vieja.remove();
      return;
    }
    if (vieja && vieja.getAttribute('data-r118') === texto) return;
    if (vieja) vieja.remove();
    var m = el('div', 'r118-marca', texto);
    m.setAttribute('data-r118', texto);
    capa.appendChild(m);
  }

  /// EL VIGÍA: el filme monta/desmonta.
  function escanear() {
    if (capa && !capa.isConnected) capa = null;
    var film = document.querySelector('.ef-film');
    if (film) {
      var e = estado();
      if (!e.listo && !simActivo()) {
        if (!capa || !capa.querySelector('.r118-velo')) velo();
      } else {
        marca();
      }
    } else {
      if (capa) {
        var v = capa.querySelector('.r118-velo');
        if (v) v.remove();
        var m = capa.querySelector('.r118-marca');
        if (m) m.remove();
      }
      try {
        if (window.__fuegoEspejoRestaurarPendiente &&
            window.__fuegoEspejoRestaurar) {
          window.__fuegoEspejoRestaurar();
        }
      } catch (ex) {}
    }
  }

  /* ── LA FILA DEL TALLER — «Simular El espejo» ────────────────── */
  function pintarFila() {
    try {
      if (!puertaAbierta()) return;
    } catch (e) { return; }
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r118="sim"]')) return;
    var row = document.createElement('div');
    row.setAttribute('data-r118', 'sim');
    row.className = 'st-row f-pressable r118-sim';
    row.title = 'SIMULACIÓN — El espejo con datos de prueba (aislados)'; row.setAttribute('aria-label', 'SIMULACIÓN — El espejo con datos de prueba (aislados)');
    row.addEventListener('click', function () {
      vib(8);
      try {
        var ch = window.FuegoFlutter;
        if (ch && ch.postMessage) {
          ch.postMessage(JSON.stringify({ t: 'simEspejo' }));
          return;
        }
      } catch (e) {}
      /* sin motor (preview web): la simulación local del telar */
      try {
        if (window.__fuegoEspejoSim) window.__fuegoEspejoSim(null);
      } catch (e) {}
    });
    row.innerHTML =
      '<span class="st-ico r118-ico"></span>' +
      '<div class="mid">' +
      '<div class="t">Simular El espejo</div>' +
      '<div class="s">La película de la semana con datos de prueba — aislados, sin tocar tu verdad</div>' +
      '</div>' +
      '<span class="arrow r118-tag">PRUEBA</span>';
    colocar(inner, row);
  }

  /// v14.58 · P7.2 · LAS HORAS DE PRUEBA — al INSTANTE: el botón
  /// +N reproduce el flujo de desbloqueo YA (vuelo + rodillo +
  /// contador), con datos de demostración aislados (la verdad
  /// vuelve a los 90 s; nada llega al disco ni a la nube). Las
  /// modalidades son las REALES de la ley de la hora: +1 fuego
  /// por hora completa — 1, 2, 3 o 5 horas.
  function pintarFilaHoras() {
    try {
      if (!puertaAbierta()) return;
    } catch (e) { return; }
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r118="horas"]')) return;
    var caja = document.createElement('div');
    caja.setAttribute('data-r118', 'horas');
    caja.className = 'r118-horas';
    caja.innerHTML = '<div class="r118-h-t">Simular horas sin desbloquear el móvil</div>' +
      '<div class="r118-h-s">Elige las horas sin desbloquear el móvil: el vuelo al contador nace AL INSTANTE, tal cual lo verás al desbloquear. <b>DEMO</b> — a los 90 s la verdad vuelve, nada se guarda.</div>' +
      '<div class="r118-h-grid"></div>' +
      '<div class="r118-h-estado" data-r118-estado hidden></div>';
    var grid = caja.querySelector('.r118-h-grid');
    var estadoEl = caja.querySelector('[data-r118-estado]');
    [1, 2, 3, 5].forEach(function (n) {
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'r118-h-btn';
      b.innerHTML = '<span class="n">+' + n + '</span>' +
        '<span class="d">' + (n === 1
          ? '1 hora sin desbloquear<br>· +1 fuego'
          : n + ' horas sin desbloquear<br>· +' + n + ' fuego') + '</span>';
      b.title = 'Simular la recompensa por ' + n + ' hora' + (n > 1 ? 's' : '') + ' sin desbloquear el móvil';
      b.setAttribute('aria-label', 'Simular ' + n + ' hora' + (n > 1 ? 's' : '') + ' sin desbloquear el móvil: +' + n + ' fuego');
      b.addEventListener('click', function () {
        vib(10);
        try {
          var ch = window.FuegoFlutter;
          if (ch && ch.postMessage) {
            ch.postMessage(JSON.stringify({ t: 'simHorasVuelo', n: n }));
          }
        } catch (e) {}
        if (estadoEl) {
          estadoEl.hidden = false;
          estadoEl.innerHTML =
            '<b>DEMO · +' + n + ' FUEGO EN CAMINO</b><br>' +
            'El vuelo nace en la home — el contador rueda y a los 90 s la verdad vuelve.';
          setTimeout(function () { if (estadoEl) estadoEl.hidden = true; }, 2600);
        }
      });
      grid.appendChild(b);
    });
    colocar(inner, caja);
  }

  /// v14.56 · LA FILA CUARTA — «Simular la primera experiencia
  /// del fuego»: la experiencia EXACTA del usuario nuevo cuando
  /// termina TODO el Tour Spotlight (r117), aislada (sessionStorage).
  function pintarFilaFuego() {
    try {
      if (!puertaAbierta()) return;
    } catch (e) { return; }
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r118="fuego"]')) return;
    var row = document.createElement('div');
    row.setAttribute('data-r118', 'fuego');
    row.className = 'st-row f-pressable r118-fuego';
    row.title = 'SIMULACIÓN — la primera experiencia del fuego, tal cual la vive un usuario nuevo';
    row.setAttribute('aria-label', row.title);
    row.addEventListener('click', function () {
      vib(8);
      try { sessionStorage.setItem('r117.sim', '1'); } catch (e) {}
      /* volver a la home: el halo TÓCALO nacerá sobre la llama. */
      try {
        window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
      } catch (e) {}
    });
    row.innerHTML =
      '<span class="st-ico r118-ico"></span>' +
      '<div class="mid">' +
      '<div class="t">Simular la primera experiencia del fuego</div>' +
      '<div class="s">La del usuario nuevo al terminar el Tour: qué es, el monje y cómo se gana — aislada de la tuya</div>' +
      '</div>' +
      '<span class="arrow r118-tag">TOUR</span>';
    colocar(inner, row);
  }

  /// v14.58 · P7.1 · «SIMULAR EL AVISO DEL FUEGO» — LA SECUENCIA
  /// COMPLETA, de verdad: (1) la notificación real de Android tal
  /// cual llegará a las 07:30 (EL ENCENDIDO), y (2) el ritual
  /// in-app con el punto rojo sobre la llama → la cosecha del día
  /// de ejemplo → la animación de recompensa → el contador rueda.
  /// Datos de DEMOSTRACIÓN aislados: a los 90 s la verdad vuelve.
  /// (Antes: sólo la notificación nativa — sin punto, sin ritual,
  /// sin contador: ése era el fallo denunciado.)
  function pintarFilaAviso() {
    try {
      if (!puertaAbierta()) return;
    } catch (e) { return; }
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r118="aviso"]')) return;
    var row = document.createElement('div');
    row.setAttribute('data-r118', 'aviso');
    row.className = 'st-row f-pressable r118-aviso';
    row.title = 'SIMULACIÓN — la notificación matutina del fuego y su ritual cinematográfico completos, con datos de demostración';
    row.setAttribute('aria-label', row.title);
    row.addEventListener('click', function () {
      vib(8);
      try {
        var ch = window.FuegoFlutter;
        if (ch && ch.postMessage) ch.postMessage(JSON.stringify({ t: 'simAvisoFuego' }));
      } catch (e) {}
    });
    row.innerHTML =
      '<span class="st-ico r118-ico"></span>' +
      '<div class="mid">' +
      '<div class="t">Simular El Amanecer</div>' +
      '<div class="s">LA SECUENCIA COMPLETA: la notificación real de la mañana + el punto rojo, la cosecha del día y el contador rodando — demo aislada</div>' +
      '</div>' +
      '<span class="arrow r118-tag">RITUAL</span>';
    colocar(inner, row);
  }

  /// v14.62 · §F EL FUEGO DE LA ESQUINA, A MANO — el botón de test
  /// del Director: «quiero que haya un botón de subir o bajar el
  /// fuego de la esquina para poder testearlo». ±5 al contador,
  /// AL INSTANTE (el número de la casa respira el valor nuevo),
  /// con teatro aislado: a los 90 s la verdad vuelve, nada se
  /// guarda ni sube a la nube. Para probar el color del 100, el
  /// rodillo de tres cifras y la fusión, en cualquier valor.
  function pintarFilaFuegoTest() {
    try {
      if (!puertaAbierta()) return;
    } catch (e) { return; }
    var inner = document.querySelector('.settings-inner');
    if (!inner) return;
    if (inner.querySelector('[data-r118="fuegotest"]')) return;
    var caja = document.createElement('div');
    caja.setAttribute('data-r118', 'fuegotest');
    caja.className = 'r118-horas';
    caja.innerHTML = '<div class="r118-h-t">El fuego de la esquina · a mano</div>' +
      '<div class="r118-h-s">Sube o baja el contador para probar las animaciones en cualquier valor (el color del 100, el rodillo de tres cifras, la fusión). <b>DEMO</b> — a los 90 s la verdad vuelve.</div>' +
      '<div class="r118-t-grid"></div>';
    var grid = caja.querySelector('.r118-t-grid');
    [[-5, '−5', 'bajar el fuego<br>de la esquina'], [5, '+5', 'subir el fuego<br>de la esquina']].forEach(function (op) {
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'r118-t-btn';
      b.innerHTML = '<span class="n">' + op[1] + '</span>' +
        '<span class="d">' + op[2] + '</span>';
      b.title = (op[0] < 0 ? 'Bajar' : 'Subir') + ' el fuego de la esquina 5 puntos (prueba)';
      b.setAttribute('aria-label', b.title);
      b.addEventListener('click', function () {
        vib(10);
        try {
          var ch = window.FuegoFlutter;
          if (ch && ch.postMessage) {
            ch.postMessage(JSON.stringify({ t: 'devFireTest', v: op[0] }));
          }
        } catch (e) {}
      });
      grid.appendChild(b);
    });
    colocar(inner, caja);
  }

  /* LAS CUATRO FILAS, CABLEADAS DE VERDAD — nacen juntas y se
     re-afirman en cada latido (la técnica serena). */
  function latido() {
    try { escanear(); } catch (e) {}
    // v14.59 · EL ORDEN DEL DIRECTOR, literal: 1 Espejo · 2 primera
    // experiencia · 3 El Amanecer (aviso) · 4 horas sin desbloquear.
    try { pintarFila(); } catch (e) {}
    try { pintarFilaFuego(); } catch (e) {}
    try { pintarFilaAviso(); } catch (e) {}
    try { pintarFilaHoras(); } catch (e) {}
    try { pintarFilaFuegoTest(); } catch (e) {}
  }
  try { latido(); } catch (e) {}
  setInterval(latido, 1200);
  try {
    new MutationObserver(function () { try { latido(); } catch (e) {} })
      .observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
