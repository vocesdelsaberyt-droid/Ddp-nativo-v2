/* ════════════════════════════════════════════════════════════════
   FUEGO R119 · EL ACTO FINAL DEL ESPEJO — v14.56.0
   ────────────────────────────────────────────────────────────────
   Orden del Director: «REDISEÑO DE "PARA QUÉ SE PUEDE MEJORAR" —
   revisa su propósito, jerarquía, composición, claridad y utilidad:
   que el usuario comprenda QUÉ puede mejorar, POR QUÉ le interesa
   y CÓMO hacerlo». Este acto final de la película del Espejo es LA
   superficie de la casa con ese propósito — hoy se reestructura:
     · TU SEMANA QUE EMPIEZA (el marco, con la verdad de tu semana)
     · EL GIRO — el QUÉ mejorar, ELEGIDO de tus datos reales
       (poco monje → 15 min al día · mucho feed con pase → un pase
       menos · semana sólida → sostener las noches)
     · LA MATEMÁTICA A LA VISTA — el POR QUÉ (la fórmula, siempre)
     · EL SI-ENTONCES y EL CTA — el CÓMO (el botón original de la
       casa, su MISMO clic: cero funciones nuevas que romper).
   La escena sigue siendo la del bundle (su entrada, su compás):
   sólo su CONTENIDO respira la jerarquía nueva.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r119) return;
  window.__r119 = 1;

  var K = 'fuego_preview_state_r39';

  function ls() {
    try { return JSON.parse(localStorage.getItem(K) || '{}') || {}; }
    catch (e) { return {}; }
  }
  function h(m) { return Math.floor(m / 60) + ' H ' + String(m % 60).padStart(2, '0'); }

  /* ── EL GIRO, ELEGIDO DE TU SEMANA REAL ────────────────────── */
  function tuGiro() {
    var st = ls();
    var mw = st.mirrorWeek || {};
    var monk = Number(mw.monkMin) || 0;
    var pase = Number(mw.paseMin) || 0;
    var noches = Number(mw.nightsKept) || 0;
    if (monk < 105) {
      return {
        t: '15 MINUTOS DE MONJE AL DÍA',
        dato: monk > 0
            ? 'Tu semana te dijo: ' + h(monk) + ' de monje — la escalera '
              + 'de bloques (15·30·45·60) está esperándote.'
            : 'Tu semana aún no conoce el silencio: la escalera de '
              + 'bloques (15·30·45·60) está esperándote.',
        mat: '15 min × 365 ÷ 60 = <b>91 HORAS</b> DE FOCO AL AÑO',
        giro: 'EN LIBROS (÷ 7,5 h): <b>UNO AL MES</b>'
      };
    }
    if (pase > 300) {
      var ahorro = Math.round(pase / 7 * 52 / 60);
      return {
        t: 'UN PASE MENOS AL DÍA',
        dato: 'Tu semana te dijo: ' + h(pase) + ' dentro de apps con '
            + 'pase — el feed te las pidió, no tú.',
        mat: '1 pase menos al día × 52 semanas ≈ <b>' + ahorro
            + ' HORAS</b> QUE VUELVEN A TU AÑO',
        giro: 'CADA PASE RESISTIDO, ADEMÁS, PAGA FUEGO'
      };
    }
    var faltan = Math.max(0, 7 - noches);
    return {
      t: faltan > 0 ? 'SOSTÉN LAS NOCHES GUARDADAS' : 'LA SEMANA PERFECTA, VIVA',
      dato: noches > 0
          ? 'Llevas ' + noches + ' de 7 noches guardadas esta semana.'
          : 'La semana empieza sin noches guardadas — cada una cuenta.',
      mat: faltan > 0
          ? 'TE FALTAN <b>' + faltan + '</b> NOCHE' + (faltan > 1 ? 'S' : '')
              + ' PARA LA SEMANA PERFECTA'
          : 'SIETE NOCHES FIRMADAS: LA BRASA DE RESERVA ES TUYA',
      giro: 'EL MONJE TE GUARDA LA NOCHE · Y LA RACHA, EL FUEGO'
    };
  }

  var CSS = [
    '.r119-final * { box-sizing: border-box; }',
    '.r119-caja { display: flex; flex-direction: column; align-items: center; gap: 13px; padding: 4px 6px 0; text-align: center; }',
    '.r119-k { font-family: Sora, sans-serif; font-size: 9.5px; letter-spacing: 5px; color: #6a6a6a; font-weight: 400; }',
    '.r119-t { font-family: Bebas Neue, Sora, sans-serif; font-size: 30px; color: #f4f4f4; line-height: 1.05; letter-spacing: 1.5px; text-shadow: 0 0 22px rgba(255,138,31,.22); max-width: 320px; }',
    '.r119-dato { font-family: Sora, sans-serif; font-size: 10.5px; color: #7a7a7a; letter-spacing: .3px; line-height: 1.75; font-weight: 300; max-width: 310px; }',
    '.r119-hair { width: 34px; height: 1px; background: #ededed1a; }',
    '.r119-mat { font-family: Sora, sans-serif; font-size: 11px; color: #9a9a9a; letter-spacing: .6px; line-height: 1.7; max-width: 320px; }',
    '.r119-mat b { color: #ffb53d; font-weight: 600; letter-spacing: 1px; }',
    '.r119-giro { font-family: Sora, sans-serif; font-size: 10px; color: #8a8a8a; letter-spacing: 2px; font-weight: 400; }'
  ].join('\\n');

  function vestir() {
    var st = document.createElement('style');
    st.textContent = CSS;
    (document.head || document.documentElement).appendChild(st);
  }
  vestir();

  var vestida = null;

  function pintar() {
    try {
      var cta = document.querySelector('.ef-cta');
      if (!cta) { vestida = null; return; }
      var ken = cta.closest('.ef-ken') || cta.parentElement;
      if (!ken) return;
      if (vestida === ken && ken.querySelector('.r119-caja')) return;
      vestida = ken;
      // La caja nueva: QUÉ · POR QUÉ — antes del si-entonces y el CTA.
      var g = tuGiro();
      var caja = document.createElement('div');
      caja.className = 'r119-caja';
      caja.innerHTML =
          '<div class="r119-k">TU SEMANA QUE EMPIEZA</div>' +
          '<div class="r119-t">' + g.t + '</div>' +
          '<div class="r119-dato">' + g.dato + '</div>' +
          '<div class="r119-hair"></div>' +
          '<div class="r119-mat">' + g.mat + '</div>' +
          '<div class="r119-giro">' + g.giro + '</div>';
      var si = ken.querySelector('.ef-if');
      if (si) {
        si.style.marginTop = '4px';
        ken.insertBefore(caja, si);
      } else {
        var ref = ken.querySelector('.ef-cta');
        ken.insertBefore(caja, ref || null);
      }
      // El titular viejo de la escena calla (la caja nueva lo dice
      // con la verdad de TU semana); TODO lo demás (si-entonces,
      // CTA, frase, fuentes) sigue siendo el de la casa.
      var clean = ken.querySelector('.ef-clean');
      if (clean) clean.style.display = 'none';
    } catch (e) {}
  }

  var pend = false;
  function alCambiar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { pintar(); } catch (e) {}
    }, 120);
  }
  try {
    new MutationObserver(alCambiar).observe(
        document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  try { pintar(); } catch (e) {}
})();
