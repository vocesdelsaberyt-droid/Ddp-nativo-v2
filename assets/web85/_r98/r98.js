/* ════════════════════════════════════════════════════════════════
   FUEGO R98 · LA RECONCILIACIÓN DEL CARGO
   ────────────────────────────────────────────────────────────────
   v14.11 — La carta flotante ahora cobra de verdad sus pases
   (intensity-cost, passesLeft-1) en el estado compartido de la
   casa. Pero la casa vive en un WebView que puede seguir montado
   en memoria con su estado React AÑEJO: si el usuario vuelve del
   pase y la casa parchea cualquier cosa, sobreescribiría el cargo.

   LA LEY: cuando la carta cobra, siembra el marcador
   «fuego.recarga_cargo». Cuando la casa vuelve a ser VISIBLE:
     · si el marcador vive → se limpia y la casa SE RECARGA,
       rehidratando la verdad cargada.
   La recarga ocurre justo tras la expulsión del pase — el velo
   negro (1200 ms de negro + 1000 ms de fundido) la cubre por
   completo: el usuario solo ve el viaje, nunca la maquinaria.
   En arranque en frío el marcador se limpia en silencio: la
   hidratación inicial ya contiene el cargo.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r98) return; // idempotente
  window.__r98 = 1;

  var MARCA = 'fuego.recarga_cargo';

  function marca() {
    try { return localStorage.getItem(MARCA) === '1'; } catch (e) { return false; }
  }
  function limpiar() {
    try { localStorage.removeItem(MARCA); } catch (e) {}
  }

  /* arranque: si la casa nace con la marca puesta, su hidratación
     inicial YA trae el cargo — la marca se recoge en silencio */
  if (marca()) { limpiar(); }

  /* el regreso: visible + marca → recargar la verdad */
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'visible' && marca()) {
      limpiar();
      try { location.reload(); } catch (e) {}
    }
  });
})();
