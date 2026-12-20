/* ════════════════════════════════════════════════════════════════
   FUEGO R99 · LA CASA QUE RESPONDE — v14.13.0
   ────────────────────────────────────────────────────────────────
   Tres leyes:
     1 · EL TECLADO QUE ABRE LA PUERTA (v14.41): al entrar al
        cajón, el buscador se enfoca solo — salvo en el tour
        spotlight (la bandera __fuegoTourVivo manda).
     2 · LA BÚSQUEDA QUE PERDONA: una errata ya no es un muro.
        Exacto > prefijo > contiene > errata (≤1, o ≤2 en nombres
        largos). Orden alfabético como árbitro final. Sin texto
        extra: los resultados hablan solos.
     3 · EL RIEL VIVO: (soporte) el bundle ya mide fresco en cada
        movimiento; aquí solo velamos porque el cajón respire.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r99) return; // idempotente
  window.__r99 = 1;

  /* ── 2 · LA BÚSQUEDA QUE PERDONA ──────────────────────────────
     Contrato (lo llama el bundle): __fuzzyApps(lista, texto, norm)
     → lista ordenada por relevancia. norm = normalizador de la
     casa (minúsculas, sin acentos).                                        */
  function levAcotado(a, b, tope) {
    var m = a.length, n = b.length;
    if (Math.abs(m - n) > tope) return tope + 1;
    if (m === 0) return n;
    if (n === 0) return m;
    var prev = [], cur = [], i, j;
    for (j = 0; j <= n; j++) prev[j] = j;
    for (i = 1; i <= m; i++) {
      cur[0] = i;
      for (j = 1; j <= n; j++) {
        cur[j] = Math.min(prev[j] + 1, cur[j - 1] + 1,
                          prev[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
      }
      var mn = cur[0];
      for (j = 1; j <= n; j++) if (cur[j] < mn) mn = cur[j];
      if (mn > tope) return tope + 1;
      var t = prev; prev = cur; cur = t;
    }
    return prev[n];
  }

  /* v14.56 · LA CACHE DE ETIQUETAS — normalizar (minúsculas +
     NFD + sin acentos) CADA etiqueta en CADA pulsación era puro
     derroche en el hilo: con 200 apps eran ~200 regex por tecla.
     La etiqueta normalizada se calcula UNA vez y vive aquí (la
     lista del cajón apenas cambia: al cambiar, la clave nueva
     simplemente nace). */
  var _normCache = {};
  function normDe(label, norm) {
    var k = label + '\u0000' + (norm ? 'n' : 'r');
    var v = _normCache[k];
    if (v === undefined) {
      v = norm ? norm(String(label || '')) : String(label || '');
      _normCache[k] = v;
    }
    return v;
  }

  window.__fuzzyApps = function (lista, texto, norm) {
    try {
      var q = norm(String(texto || ''));
      if (!q) return lista;
      var out = [];
      for (var i = 0; i < lista.length; i++) {
        var it = lista[i];
        var lb = normDe(it.label || '', norm);
        var sc = null;
        if (lb === q) sc = 0;
        else if (lb.indexOf(q) === 0) sc = 1;
        else if (lb.indexOf(q) !== -1) sc = 2;
        else {
          var tope = q.length >= 7 ? 2 : 1;
          var d = levAcotado(q, lb, tope);
          if (d <= tope) sc = 10 + d;
        }
        if (sc !== null) out.push([sc, it]);
      }
      out.sort(function (a, b) {
        return a[0] - b[0] ||
          String(a[1].label).localeCompare(String(b[1].label), 'es');
      });
      var res = [];
      for (var k = 0; k < out.length; k++) res.push(out[k][1]);
      return res;
    } catch (e) {
      return lista;
    }
  };

  /* ── 1 · EL TECLADO QUE ABRE LA PUERTA (v14.41, RESUCITADA) ──
     Orden nueva del Director: «cuando abres el cajón de apps,
     automáticamente se te abra el teclado, menos en el tour
     spotlight». El buscador del cajón se enfoca solo al entrar —
     el teclado ya sube mientras la hoja sube. La EXCEPCIÓN: mientras
     el TOUR SPOTLIGHT vive (window.__fuegoTourVivo, bandera que el
     anfitrión nativo enciende), el foco calla — el tour manda y su
     swipe sintético no debe pelear con el IME. */
  (function () {
    var yaVisto = null;
    function focoCajon() {
      try {
        if (window.__fuegoTourVivo) return;        // el tour manda
        var hoja = document.querySelector('.dr-sheet');
        if (!hoja || !hoja.isConnected) { yaVisto = null; return; }
        if (yaVisto === hoja) return;              // una vez por hoja
        yaVisto = hoja;
        setTimeout(function () {
          try {
            if (window.__fuegoTourVivo) return;
            var hoja2 = document.querySelector('.dr-sheet');
            if (hoja2 !== hoja || !hoja.isConnected) return;
            var inp = hoja.querySelector('.dr-search input');
            if (inp && document.activeElement !== inp) inp.focus();
          } catch (e) {}
        }, 140);
      } catch (e) {}
    }
    try {
      var ojo = new MutationObserver(function () { focoCajon(); });
      ojo.observe(document.body, { childList: true, subtree: true });
    } catch (e) {}
    focoCajon();
  })();

  /* ── 3 · (retirado) content-visibility en las filas: las alturas
     estimadas engañaban al aterrizaje del riel — el scroll exacto
     vale más que el ahorro. La casa ya respira con su riel firme. */
})();
