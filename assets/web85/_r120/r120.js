/* ════════════════════════════════════════════════════════════════
   FUEGO R120 · EL PASE FLOTANTE, A TU GUSTO — v14.58.0
   ────────────────────────────────────────────────────────────────
   Orden del Director (v14.58 · P1): «Quiero que la selección sea
   evidente y que existan dos botones reales, claramente
   diferenciados: Con frase / Sin frase. Los dos botones deben ser
   visibles simultáneamente. Debe quedar perfectamente claro cuál
   está seleccionado. La selección debe tener una respuesta visual
   inmediata… No quiero un selector confuso, una opción escondida
   ni dos textos que parezcan simples etiquetas.»

   La causa de la queja: los botones de la v14.57 eran casi
   invisibles (9,5 px, gris hueso, sin estado claro) y leían su
   verdad de un localStorage que el store de React pisaba (la
   guerra de escritura de fuego_preview_state_r39 — ver el telar
   v14.58: flotanteFrase viaja AHORA con la verdad del motor en
   cada push, así que el campo es de confianza).

   HOY: DOS BOTONES GRANDES, inconfundibles — cada uno con su
   nombre Y su explicación, el elegido encendido (borde fuego,
   fondo tenue, punto indicador), respuesta al toque al instante y
   háptica real (FuegoVibra — el WebView no vibra solo).
   La elección viaja al motor (prefs del launcher), la respeta la
   carta .85 (contrato FuegoFlotante.cardData().fraseViva — la
   misma llave que la carta nativa) y sobrevive a reinicios.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r120) return;
  window.__r120 = 1;

  var K = 'fuego_preview_state_r39';

  function ls() {
    try { return JSON.parse(localStorage.getItem(K) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function lsWrite(s) {
    try { localStorage.setItem(K, JSON.stringify(s)); } catch (e) {}
  }
  /// La verdad del motor manda: el push del engine lleva flotanteFrase
  /// desde v14.58 (ver telar) — el localStorage ya no miente.
  function valor() {
    var v = ls().flotanteFrase;
    return v === 'sin' ? 'sin' : 'con';
  }

  function decir(v) {
    try {
      var ch = window.FuegoFlutter;
      if (ch && ch.postMessage) {
        ch.postMessage(JSON.stringify({ t: 'flotanteFrase', v: v }));
      }
    } catch (e) {}
  }
  /// Háptica DE VERDAD: navigator.vibrate calla en el WebView — el
  /// canal nativo FuegoVibra es el que vibra el móvil (5-8 ms: el
  /// toque, no el estruendo).
  function vib(ms) {
    try {
      if (window.FuegoVibra && window.FuegoVibra.postMessage) {
        window.FuegoVibra.postMessage(String(ms || 6));
      }
    } catch (e) {}
    try { navigator.vibrate && navigator.vibrate(ms || 6); } catch (e) {}
  }

  var CSS = [
    '.r120-opts { display: flex; gap: 10px; margin-top: 10px; }',
    /* DOS BOTONES REALES: grandes, tocables, con nombre y explicación */
    '.r120-opt { flex: 1; display: flex; flex-direction: column; align-items: center; gap: 5px;',
    '  background: none; border: 1px solid #2c2c2c; border-radius: 12px;',
    '  padding: 14px 10px 12px; cursor: pointer; text-align: center;',
    '  transition: border-color .15s ease, background-color .15s ease, color .15s ease;',
    '  -webkit-tap-highlight-color: transparent; }',
    '.r120-opt .r120-n { font-family: Sora, sans-serif; font-size: 12px; font-weight: 600;',
    '  letter-spacing: 2px; color: #8a8a8a; transition: color .15s ease; }',
    '.r120-opt .r120-d { font-family: Sora, sans-serif; font-size: 9.5px; font-weight: 300;',
    '  letter-spacing: .3px; line-height: 1.5; color: #5a5a5a; }',
    '.r120-opt .r120-p { width: 7px; height: 7px; border-radius: 50%;',
    '  background: #2c2c2c; margin-top: 3px; transition: all .15s ease; }',
    /* EL ELEGIDO: encendido e inconfundible */
    '.r120-opt.on { border-color: #ff8a1f; background: #ff8a1f14;',
    '  box-shadow: inset 0 0 22px #ff8a1f0d; }',
    '.r120-opt.on .r120-n { color: #ffb53d; }',
    '.r120-opt.on .r120-d { color: #9a8f7d; }',
    '.r120-opt.on .r120-p { background: #ff8a1f; box-shadow: 0 0 8px #ff8a1f88; }',
    '.r120-opt:active { transform: scale(.97); }',
    '.r120-opt.on:active { transform: scale(.98); }',
    /* La palabra del estado: qué está elegido, también en texto */
    '.r120-estado { margin-top: 9px; font-family: Sora, sans-serif; font-size: 9px;',
    '  letter-spacing: 2.5px; color: #ffb53d99; text-align: center; }'
  ].join('\n');

  var vestido = false;

  function construir(inner) {
    if (inner.querySelector('[data-r120]')) return;
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
    var box = document.createElement('div');
    box.setAttribute('data-r120', '1');
    box.className = 'st-box';
    box.innerHTML =
        '<div class="t">El pase flotante</div>' +
        '<div class="s">TOCA una de las dos cartas: cómo se presenta la ventana del pase sobre tus apps.</div>';
    var seg = document.createElement('div');
    seg.className = 'r120-opts';
    seg.setAttribute('role', 'radiogroup');
    seg.setAttribute('aria-label', 'La frase del pase flotante');

    function boton(val, nombre, desc) {
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'r120-opt';
      b.setAttribute('role', 'radio');
      b.innerHTML =
          '<span class="r120-n">' + nombre + '</span>' +
          '<span class="r120-d">' + desc + '</span>' +
          '<span class="r120-p"></span>';
      return b;
    }
    var bCon = boton('con', 'CON FRASE', 'La carta nueva: tu frase vive bajo el anillo de 15 s');
    var bSin = boton('sin', 'SIN FRASE', 'La carta clásica de las versiones anteriores: solo el anillo');
    seg.appendChild(bCon);
    seg.appendChild(bSin);
    box.appendChild(seg);
    var estado = document.createElement('div');
    estado.className = 'r120-estado';
    box.appendChild(estado);

    function elegir(v) {
      vib(6);
      var s = ls();
      s.flotanteFrase = v;
      lsWrite(s);
      decir(v);
      pintar();
    }
    bCon.addEventListener('click', function () { elegir('con'); });
    bSin.addEventListener('click', function () { elegir('sin'); });

    function pintar() {
      var v = valor();
      bCon.classList.toggle('on', v === 'con');
      bSin.classList.toggle('on', v === 'sin');
      bCon.setAttribute('aria-checked', v === 'con' ? 'true' : 'false');
      bSin.setAttribute('aria-checked', v === 'sin' ? 'true' : 'false');
      var txt = 'ELEGIDA: ' + (v === 'con'
          ? 'CON FRASE — la nueva' : 'SIN FRASE — la clásica');
      if (estado.textContent !== txt) estado.textContent = txt;
    }
    pintar();
    /* El motor puede refrescar la verdad (push del engine): el
       selector se re-afirma sin que el usuario lo toque. */
    box.__r120pintar = pintar;

    /* v14.57 · LA FILA, DONDE SE ENCUENTRA — entre las primeras
       opciones de VISUAL, visible sin scroll. */
    var primerBox = inner.querySelector('.st-box');
    if (primerBox && primerBox.parentNode === inner) {
      inner.insertBefore(box, primerBox);
    } else {
      var primerHijo = inner.firstElementChild;
      if (primerHijo) inner.insertBefore(box, primerHijo);
      else inner.appendChild(box);
    }
    vestido = true;
  }

  function escanear() {
    var inner = document.querySelector('.settings-inner');
    var title = document.querySelector('.st-bar-title');
    if (!inner) return;
    var t = title ? (title.textContent || '').trim() : '';
    if (t !== 'VISUAL') return;
    construir(inner);
    /* EL VIGÍA DEL SITIO — React re-crea sus hijos: si la fila ya
       no está entre las primeras opciones, vuelve a su sitio. */
    var box = inner.querySelector('[data-r120]');
    if (box) {
      var idx = Array.prototype.indexOf.call(inner.children, box);
      if (idx > 3) {
        var ref = inner.querySelector(
            '.st-box:not([data-r120]):not([data-r122]):not([data-r123-vuelo]):not([data-r123-zoom]):not([data-r123-notif])');
        /* v14.58 · LA LEY DEL VIGILÍA PACÍFICO — insertBefore con
           el nodo YA en su sitio dispara IGUAL un registro de
           mutación: el MO del vigilía se disparaba a sí mismo en
           un bucle INFINITO de microtasks (la VISUAL colgaba).
           Sólo se mueve si la posición es de verdad incorrecta. */
        if (ref && box.nextSibling !== ref) {
          inner.insertBefore(box, ref);
        } else if (!ref && box !== inner.firstElementChild) {
          inner.insertBefore(box, inner.firstElementChild);
        }
      }
      /* la verdad del motor pudo cambiar el campo: re-pintar (si
         React no nos recreó, el mismo DOM se actualiza en vivo). */
      try { if (box.__r120pintar) box.__r120pintar(); } catch (e) {}
    }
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
