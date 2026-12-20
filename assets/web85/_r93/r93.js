/* ════════════════════════════════════════════════════════════════
   FUEGO R93 · EL CIELO EN SU MEDIDA
   ────────────────────────────────────────────────────────────────
   v14.9.1 — La orden del Director: «en ajustes y el cajón de apps
   SIGUE habiendo un margen superior innecesario». Medido en su
   Xiaomi: el título nacía a ~143px CSS del borde (esperado: ~62).

   LA CAUSA: --fuego-sat viaja a veces en PÍXELES FÍSICOS crudos
   (93 en un móvil 2.75×) — cuando el canal nativo gana la carrera
   antes de que la casa cargue su ley de unidades (r86), nadie
   divide y el aire de las cabeceras se triplica: calc(sat + 18)
   respira 111px en vez de 52. La r91 puso el cielo POR DENTRO;
   esta ley lo pone EN SU MEDIDA.

   LA LEY: ningún cielo real del sistema pasa de 56px CSS. Todo
   valor mayor es un físico contrabandeado: se traduce (÷ dpr) y
   se escribe de vuelta en CSS de verdad. El cero legítimo (barra
   OCULTA SIEMPRE, la r90) pasa intacto; los 34px reales también.

   Idempotente y serena: vigila el estilo del documento (el canal
   nativo re-empuja con cada inset) y un latido holgado de respaldo.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r93) return; // idempotente
  window.__r93 = 1;

  var LIM = 56; /* px CSS: ningún inset de barra real pasa de aquí */

  function norm(k) {
    try {
      var v = parseFloat(
        getComputedStyle(document.documentElement).getPropertyValue(k)
      );
      if (!isFinite(v) || v <= LIM) return;
      var dpr = window.devicePixelRatio || 2.75;
      if (!isFinite(dpr) || dpr < 1) dpr = 2.75;
      document.documentElement.style.setProperty(
        k, (Math.round((v / dpr) * 100) / 100) + 'px'
      );
    } catch (e) { /* nunca en el camino */ }
  }

  function ley() {
    norm('--fuego-sat');
    norm('--fuego-sab');
  }

  ley();
  try {
    new MutationObserver(ley).observe(document.documentElement,
      { attributes: true, attributeFilter: ['style'] });
  } catch (e) {}
  [80, 300, 900, 2200].forEach(function (t) {
    setTimeout(ley, t);
  });
  setInterval(ley, 900);
})();
