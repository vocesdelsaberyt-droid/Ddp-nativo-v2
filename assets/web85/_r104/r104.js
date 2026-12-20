/* ════════════════════════════════════════════════════════════════
   FUEGO R104 · EL ENCUADRE DE LAS REDES — v14.29.0
   ────────────────────────────────────────────────────────────────
   La orden del Director: al meter una imagen se veía «cortada al
   size del encuadre» — como si dibujara un margen negro por
   encima de la foto y no saliera entera para recortarla. Causa
   raíz (banco móvil, 393×852): entre el cambio de src y el onLoad
   que fija el aspect, la foto se pintaba UNOS FOTOGRAMAS con el
   tamaño per-eje VIEJO (1:1 si no había aspect) — APLASTADA al
   marco: eso es lo que el ojo lee como «ya viene recortada».
   La ley hoy (el recorte de perfil de las redes sociales):
     1 · LA FOTO NACE VESTIDA — desde el cambio de src (o desde un
         tamaño que no es el SUYO) hasta que su tamaño per-eje
         corresponde a SU PROPIO aspect natural, la foto vive oculta
         (visibility:hidden): aparece YA en su proporción de verdad.
     2 · LA CUBIERTA JAMÁS SE PIERDE — al revelar, si un estado
         legado dejara la foto sin cubrir la ventana, se engríe al
         cover y se centra (la ley del margen de r102 sigue de red).
     3 · SIN REHÉS — tope de 1400 ms por foto: la ley nunca esconde
         una foto para siempre.
   Cero trabajo en reposo: vigías aplazados como la casa manda.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r104) return; // idempotente
  window.__r104 = 1;

  var TURNO = 1400; // ms máx de velo por foto

  function marcoDe(img) {
    try { return img.closest('.pe-crop-frame') || img.closest('.anchor-mat'); }
    catch (e) { return null; }
  }
  /* el cover per-eje esperado para ESTA foto (el mismo Y del chunk) */
  function perEjeEsperado(img) {
    var f = marcoDe(img);
    if (!f || !img.naturalWidth || !img.naturalHeight) return null;
    var fr = f.getBoundingClientRect();
    if (fr.width < 2 || fr.height < 2) return null;
    var fa = fr.width / fr.height, pa = img.naturalWidth / img.naturalHeight;
    return [Math.max(1, pa / fa), Math.max(1, fa / pa)];
  }
  /* ¿el tamaño actual de la foto es el SUYO (±1.6%)? */
  function vestida(img) {
    var esp = perEjeEsperado(img);
    if (!esp) return false;
    var w = parseFloat(img.style.width) || 100;
    var h = parseFloat(img.style.height) || 100;
    return Math.abs(w - esp[0] * 100) <= 1.6 && Math.abs(h - esp[1] * 100) <= 1.6;
  }
  function cubreVentana(img) {
    var f = marcoDe(img);
    if (!f) return true;
    var ir = img.getBoundingClientRect(), fr = f.getBoundingClientRect();
    return ir.left <= fr.left + .75 && ir.right >= fr.right - .75 &&
           ir.top <= fr.top + .75 && ir.bottom >= fr.bottom - .75;
  }
  /* cover + centrar, aquí y ahora: la ventana siempre cubierta */
  function engrandecer(img) {
    var mv = img.closest('.enc-move');
    if (mv) {
      mv.style.transition = 'none';
      mv.style.transform = 'translate(0%, 0%) scale(1)';
    }
  }
  function revelar(img) {
    if (img.__r104vel === 0) {
      img.__r104vel = 1;
      img.style.visibility = '';
    }
    /* el primer fotograma VISIBLE ya cumple la ley: sin huecos */
    if (img.__r104vel === 1 && !cubreVentana(img)) engrandecer(img);
  }
  function velar(img) {
    img.__r104vel = 0;
    img.style.visibility = 'hidden';
    clearTimeout(img.__r104t);
    img.__r104t = setTimeout(function () { revelar(img); }, TURNO);
  }
  function alCambiarSrc(img) {
    velar(img);
    (function listo() {
      if (img.__r104vel === 1) return;
      if (img.complete && img.naturalWidth > 0 && vestida(img)) { revelar(img); return; }
      requestAnimationFrame(listo);
    })();
  }
  function escanear() {
    var imgs = document.querySelectorAll('.enc-move > img');
    for (var i = 0; i < imgs.length; i++) {
      (function (img) {
        if (!img.getAttribute('src')) return;
        var s = img.getAttribute('src');
        if (img.__r104src === undefined) img.__r104src = s;
        if (s !== img.__r104src) {          /* foto NUEVA: nace vestida */
          img.__r104src = s;
          alCambiarSrc(img);
          return;
        }
        if (img.__r104vel === 0) return;    /* ya bajo velo: su lazo vive */
        /* foto presente con un tamaño que NO es el suyo → velarla
           hasta su re-render (cubre el caso de nodo reemplazado) */
        if (img.complete && img.naturalWidth > 0 && !vestida(img) &&
            getComputedStyle(img).visibility !== 'hidden') {
          velar(img);
          (function listo() {
            if (img.__r104vel === 1) return;
            if (img.complete && img.naturalWidth > 0 && vestida(img)) { revelar(img); return; }
            requestAnimationFrame(listo);
          })();
        }
      })(imgs[i]);
    }
  }

  /* el vigía barato (el patrón de la casa) */
  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () { pend = false; try { escanear(); } catch (e) {} }, 120);
  }
  try {
    new MutationObserver(alCambiar).observe(document.documentElement, { childList: true, subtree: true, attributes: true, attributeFilter: ['src', 'style'] });
  } catch (e) {}
  escanear();
  [200, 900, 2500].forEach(function (t) {
    setTimeout(function () { try { escanear(); } catch (e) {} }, t);
  });
})();
