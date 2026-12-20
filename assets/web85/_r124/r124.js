/* ════════════════════════════════════════════════════════════════
   FUEGO R124 · EL ESCUDO DE RED — v14.63.0
   ──────────────────────────────────────────────────────────────
   La puerta de AJUSTES → FUNCIONES → EL ESCUDO DE RED: una fila
   nueva que abre la pantalla NATIVA del filtro de dominios (todos
   los navegadores — Chrome incluido). La fila se CLONA de una
   hermana («Lista negra»): hereda el estilo vivo del panel sin
   inventar CSS. React puede re-pintar cuando quiera: el interval
   la re-planta (idempotente por marca, como todas las puertas).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r124) return;
  window.__r124 = 1;

  var TITULO = 'El Escudo de Red';
  var SUBTITULO = 'Bloquea webs concretas en todos los navegadores.';
  var MARCA = 'data-r124';

  function hermanaDe() {
    var rows = document.querySelectorAll('.settings-inner .st-row');
    for (var i = 0; i < rows.length; i++) {
      var t = (rows[i].textContent || '');
      if (t.indexOf('Lista negra') >= 0 || t.indexOf('Los horarios') >= 0) {
        return rows[i];
      }
    }
    return null;
  }

  function plantar() {
    try {
      var viva = document.querySelector('[' + MARCA + ']');
      if (viva && viva.parentNode) return;
      var hermana = hermanaDe();
      if (!hermana) return;
      var panel = hermana.parentNode;
      if (!panel) return;
      var fila = hermana.cloneNode(true);
      fila.setAttribute(MARCA, '1');
      fila.removeAttribute('id');
      // El mismo lugar del baile (las filas viven por order de flex).
      try { fila.style.order = hermana.style.order; } catch (e) {}
      // El texto propio (el clon trae los nodos de la hermana).
      var t = fila.querySelector('.t');
      var s = fila.querySelector('.s');
      if (t) t.textContent = TITULO; else fila.textContent = TITULO;
      if (s) s.textContent = SUBTITULO;
      // La puerta nativa — el clon nace SIN los oyentes de React:
      // sólo la nuestra.
      fila.addEventListener('click', function (e) {
        e.stopPropagation();
        e.preventDefault();
        try {
          if (window.FuegoNative && window.FuegoNative.escudo) {
            window.FuegoNative.escudo();
          }
        } catch (x) {}
      });
      panel.insertBefore(fila, hermana.nextSibling);
    } catch (e) {}
  }

  // React pinta (y re-pinta) el panel cuando quiere. La PRIMERA
  // plantada espera a que la casa viva (la hidratación de React ya
  // terminó: plantar DENTRO de su reconciliación la asusta); si
  // React retira la fila, el interval la re-planta (como el r112).
  var arranques = 0;
  setInterval(function () {
    arranques++;
    if (arranques < 3) return; // ~2,7 s de respeto a la hidratación
    try { plantar(); } catch (e) {}
  }, 900);
})();
