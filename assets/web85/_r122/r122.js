/* ════════════════════════════════════════════════════════════════
   FUEGO R122 · LA RECOMPENSA, A TU GUSTO — v14.58.0
   ────────────────────────────────────────────────────────────────
   Orden del Director (v14.57, diseño renovado en v14.58 · P1):
   conservar la presentación actual de las recompensas y AÑADIR
   otra alternativa, seleccionable en Ajustes visuales — con DOS
   BOTONES REALES como el resto de selectores de la casa (la
   lección de r120 v14.58: botones grandes, con nombre y
   explicación, el elegido encendido y háptica de verdad).
     · CLÁSICA — la brasa que vuela al número (la de la 14.56).
     · CINEMÁTICA — la lista de motivos: cada fila con su frase a
       la izquierda y su llama y cantidad a la derecha; las llamas
       viajan UNA A UNA desde SU fila hasta el contador de fuego.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r122) return;
  window.__r122 = 1;

  var K = 'fuego_preview_state_r39';

  function ls() {
    try { return JSON.parse(localStorage.getItem(K) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function lsWrite(s) {
    try { localStorage.setItem(K, JSON.stringify(s)); } catch (e) {}
  }
  function valor() {
    var v = ls().recompensaModo;
    return v === 'cinematica' ? 'cinematica' : 'clasica';
  }

  function decir(v) {
    try {
      var ch = window.FuegoFlutter;
      if (ch && ch.postMessage) {
        ch.postMessage(JSON.stringify({ t: 'recompensaModo', v: v }));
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

  var CSS = [
    '.r122-opts { display: flex; gap: 10px; margin-top: 10px; }',
    '.r122-opt { flex: 1; display: flex; flex-direction: column; align-items: center; gap: 5px;',
    '  background: none; border: 1px solid #2c2c2c; border-radius: 12px;',
    '  padding: 14px 10px 12px; cursor: pointer; text-align: center;',
    '  transition: border-color .15s ease, background-color .15s ease, color .15s ease;',
    '  -webkit-tap-highlight-color: transparent; }',
    '.r122-opt .r122-n { font-family: Sora, sans-serif; font-size: 12px; font-weight: 600;',
    '  letter-spacing: 2px; color: #8a8a8a; transition: color .15s ease; }',
    '.r122-opt .r122-d { font-family: Sora, sans-serif; font-size: 9.5px; font-weight: 300;',
    '  letter-spacing: .3px; line-height: 1.5; color: #5a5a5a; }',
    '.r122-opt .r122-p { width: 7px; height: 7px; border-radius: 50%;',
    '  background: #2c2c2c; margin-top: 3px; transition: all .15s ease; }',
    '.r122-opt.on { border-color: #ff8a1f; background: #ff8a1f14;',
    '  box-shadow: inset 0 0 22px #ff8a1f0d; }',
    '.r122-opt.on .r122-n { color: #ffb53d; }',
    '.r122-opt.on .r122-d { color: #9a8f7d; }',
    '.r122-opt.on .r122-p { background: #ff8a1f; box-shadow: 0 0 8px #ff8a1f88; }',
    '.r122-opt:active { transform: scale(.97); }',
    '.r122-estado { margin-top: 9px; font-family: Sora, sans-serif; font-size: 9px;',
    '  letter-spacing: 2.5px; color: #ffb53d99; text-align: center; }'
  ].join('\n');

  function construir(inner) {
    if (inner.querySelector('[data-r122]')) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
    var box = document.createElement('div');
    box.setAttribute('data-r122', '1');
    box.className = 'st-box';
    box.innerHTML =
        '<div class="t">Presentación de la recompensa</div>' +
        '<div class="s">Cómo se presenta el fuego del MONJE, el DESBLOQUEO y la RESISTENCIA. (La notificación del fuego y el desbloqueo tienen SUS propios ajustes arriba.)</div>';
    var seg = document.createElement('div');
    seg.className = 'r122-opts';
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'La presentación de la recompensa');

    function boton(nombre, desc) {
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'r122-opt';
      b.setAttribute('role', 'radio');
      b.innerHTML =
          '<span class="r122-n">' + nombre + '</span>' +
          '<span class="r122-d">' + desc + '</span>' +
          '<span class="r122-p"></span>';
      return b;
    }
    var bClasica = boton('CLÁSICA', 'La brasa que vuela al número — la de siempre');
    var bCine = boton('CINEMÁTICA', 'La lista de motivos: cada llama viaja de su fila al contador');
    seg.appendChild(bClasica);
    seg.appendChild(bCine);
    box.appendChild(seg);
    var estado = document.createElement('div');
    estado.className = 'r122-estado';
    box.appendChild(estado);

    function elegir(v) {
      vib(6);
      var s = ls();
      s.recompensaModo = v;
      lsWrite(s);
      decir(v);
      pintar();
    }
    bClasica.addEventListener('click', function () { elegir('clasica'); });
    bCine.addEventListener('click', function () { elegir('cinematica'); });
    function pintar() {
      var v = valor();
      bClasica.classList.toggle('on', v === 'clasica');
      bCine.classList.toggle('on', v === 'cinematica');
      bClasica.setAttribute('aria-checked', v === 'clasica' ? 'true' : 'false');
      bCine.setAttribute('aria-checked', v === 'cinematica' ? 'true' : 'false');
      var txt = 'ELEGIDA: ' + (v === 'clasica'
          ? 'CLÁSICA — la brasa al número' : 'CINEMÁTICA — la cosecha fila a fila');
      if (estado.textContent !== txt) estado.textContent = txt;
    }
    pintar();
    box.__r122pintar = pintar;

    // ENTRE LAS PRIMERAS opciones: tras la fila del pase (r120).
    var otra = inner.querySelector('[data-r120]');
    if (otra && otra.parentNode === inner) {
      inner.insertBefore(box, otra.nextSibling);
      return;
    }
    var primerBox = inner.querySelector('.st-box');
    if (primerBox && primerBox.parentNode === inner) {
      inner.insertBefore(box, primerBox);
    } else {
      var primero = inner.firstElementChild;
      if (primero) inner.insertBefore(box, primero);
      else inner.appendChild(box);
    }
  }

  function escanear() {
    var inner = document.querySelector('.settings-inner');
    var title = document.querySelector('.st-bar-title');
    if (!inner) return;
    var t = title ? (title.textContent || '').trim() : '';
    if (t !== 'VISUAL') return;
    construir(inner);
    /* EL VIGÍA DEL SITIO — pegada a la fila del pase flotante. */
    var box = inner.querySelector('[data-r122]');
    var otra = inner.querySelector('[data-r120]');
    if (box && otra) {
      if (box.previousElementSibling !== otra) {
        inner.insertBefore(box, otra.nextSibling);
      }
    } else if (box) {
      var idx = Array.prototype.indexOf.call(inner.children, box);
      if (idx > 3) {
        var ref = inner.querySelector(
            '.st-box:not([data-r120]):not([data-r122]):not([data-r123-vuelo]):not([data-r123-zoom]):not([data-r123-notif])');
        if (ref) inner.insertBefore(box, ref);
      }
    }
    try { if (box && box.__r122pintar) box.__r122pintar(); } catch (e) {}
  }

  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { escanear(); } catch (e) {}
    }, 140);
  }
  try {
    new MutationObserver(alCambiar).observe(
        document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  try { escanear(); } catch (e) {}
})();
