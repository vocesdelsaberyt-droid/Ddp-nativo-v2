/* ════════════════════════════════════════════════════════════════
   FUEGO R81 · LA APP, DE FÁBRICA — EL GUARDIÁN DEL ENCAJE
   ────────────────────────────────────────────────────────────────
   La casa es un lienzo de 393 px que se ajusta a la pantalla real
   con zoom (texto nítido). Históricamente, la hidratación de React
   borraba las variables escritas en el <html> y el lienzo quedaba
   clavado a 393 px: banda negra, app "como una preview".

   Este guardián hace el encaje INMORTAL y DISCRETO:
     · las variables viven en un <style> PROPIO (id="fuego-encaje")
       que React no gestiona y por tanto jamás toca;
     · se aplica antes de que el <body> exista;
     · se re-aplica en resize / giro / viewport móvil;
     · vigila su propia supervivencia (si el nodo desaparece,
       renace) y una cadena de tiempos cubre re-renderizaciones.
   En móvil y en el APK: la app LLENA la pantalla, siempre.
   ════════════════════════════════════════════════════════════════ */
(function () {
  "use strict";
  var W = 393;                      // el lienzo de la casa
  var ALTO = 852;                   // su alto de referencia
  var ID = "fuego-encaje";
  var hoja = null;

  function hojaPropia() {
    if (hoja && document.getElementById(ID)) return hoja;
    hoja = document.getElementById(ID);
    if (!hoja) {
      hoja = document.createElement("style");
      hoja.id = ID;
      (document.head || document.documentElement).appendChild(hoja);
    }
    return hoja;
  }

  function encaje() {
    var nat = false, mob = false;
    try { nat = !!(window.FuegoNative && window.FuegoNative.available() === "1"); } catch (e) {}
    try { mob = window.matchMedia("(max-width: 900px)").matches; } catch (e) {}
    var c = document.documentElement.classList;
    c.toggle("fp-fit", nat || mob);
    c.toggle("fp-native", nat);
    var w = window.innerWidth, h = window.innerHeight;
    var land = w > h;
    c.toggle("fp-land", land);
    var s;
    if (land) {
      s = Math.min(w / W, h / ALTO);            // apaisado: cabe entera
    } else if (nat || mob) {
      s = w / W;                                 // móvil/APK: ancho exacto
    } else {
      s = Math.min(h / ALTO, 1.30);              // escritorio: a lo alto, serena
    }
    hojaPropia().textContent =
      ":root{--fp-s:" + s + ";--fz:" + s +
      ";--fp-h:" + Math.round(h) + "px" +
      ";--fp-hn:" + (Math.round((h / ALTO) * 10000) / 10000) + "}";
  }

  function vigilar() {
    if (!document.getElementById(ID)) { hoja = null; encaje(); return; }
    if (!document.documentElement.style) return;
    /* v13.15 · LA GUARDIA QUIRÚRGICA — durante años esta ley retiraba
       el atributo style ENTERO del <html> cuando veía el encaje clásico
       (--fp-s) escrito por el script de arranque. Pero en ese mismo
       atributo viven las variables de la app: --fuego-sat (el cielo)
       y --fuego-teclado (el pliegue de la búsqueda). Cada vez que el
       visualViewport se movía (el teclado al abrirse, sobre todo), el
       borrado mataba el cielo y el pliegue: pantallas que no cubrían,
       aire negro arriba, el teclado superpuesto al negro y el buscador
       del cajón midiéndose mal. Ahora solo se retiran, una por una,
       las variables del encaje clásico; las variables vivas de la
       app NUNCA se tocan. */
    var extranjeras = ["--fp-s", "--fz", "--fp-h", "--fp-hn"];
    for (var i = 0; i < extranjeras.length; i++) {
      try { document.documentElement.style.removeProperty(extranjeras[i]); } catch (e) {}
    }
  }

  encaje();

  window.addEventListener("resize", encaje, { passive: true });
  window.addEventListener("orientationchange", encaje);
  if (window.visualViewport) {
    window.visualViewport.addEventListener("resize", encaje);
  }
  document.addEventListener("DOMContentLoaded", vigilar);
  window.addEventListener("load", vigilar);
  window.addEventListener("pageshow", vigilar);

  /* La cadena de red: cubre hidrataciones y re-renderizaciones. */
  [60, 250, 700, 1600, 3200, 6400].forEach(function (t) {
    setTimeout(vigilar, t);
  });

  /* El observador: si el <html> gana un style ajeno, se retira. */
  try {
    new MutationObserver(vigilar).observe(
      document.documentElement,
      { attributes: true, attributeFilter: ["style"] }
    );
  } catch (e) { /* WebView viejo: la cadena de tiempos cubre */ }
})();
