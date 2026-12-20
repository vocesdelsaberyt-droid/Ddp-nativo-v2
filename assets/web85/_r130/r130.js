/* ════════════════════════════════════════════════════════════════
   FUEGO · R130 · v17.9.0 «EL DÍA, UNA SOLA VOZ» — OPERACIÓN
   CALIDAD MÁXIMA (mandato del Director)
   ────────────────────────────────────────────────────────────────
   LA AUTOPSIA COMPLETA (medida en laboratorio real, Chromium
   393×800, sonda de píxeles — reproducida IDÉNTICA en v17.7.2 y
   v17.8.0, así que no es una regresión nueva: es una vieja herida):
     · SEIS escritores peleaban por el día:
         1 · el formato del bundle: «Jueves, 10 diciembre» — SIN
            «de» (formatDateES del chunk r85).
         2 · el telar (pintar): «Jueves, 10 de diciembre» — pero
            sólo cada 15 s. El «de» APARECE Y DESAPARECE (la
            denuncia literal del Director).
         3 · r82 «el sastre»: encoge ITERATIVAMENTE (relee su
            propia talla: 22→18→15→…).
         4 · r89 «la fecha con presencia»: en cada texto nuevo,
            i = min(actual, 15) — ENCOTRE CABIENDO. El tick del
            «de» (texto nuevo para su guarda) disparaba el salto
            18→15 px (medido: t+15,2 s exacto).
         5 · r123 «P11»: siembra tallas aprendidas (tope 15 px).
         6 · la piedra v15.19.3: clava lo que ve (lo aprendido de
            los otros cuatro).
       Y el pie del día cambiaba → la alianza de los pies (r87)
       re-anclaba la columna del fuego → LA LLAMA SALTABA 3,9 px
       (medido: flame top −24,3 → −28,2).

   LA CURA — una sola autoridad, los viejos sastres desarmados POR
   SUS PROPIAS GUARDAS (ninguna ley vieja se edita, el bundle no
   se toca):
     1 · EL TEXTO NACE CON «DE» — siempre, en el microtask tras el
         commit de React y ANTES del paint: el ojo jamás ve el
         formato sin «de». La tabla es la del telar (canon).
     2 · LA TALLA ES UNA — determinista e idempotente:
         talla = clamp(floor(22 × (columna − 6) / ancho@22px),
         11, 22), calculada SIEMPRE desde la talla de DISEÑO (22).
         Misma voz + mismo texto + misma columna = misma talla,
         hoy, al reconstruir, al recibir fuego, al volver de la
         hoja, en cualquier orden. El margen de 6 px garantiza
         que r82 (que sólo actúa si el texto DESBORDA) jamás
         dispare: su condición queda falsa PARA SIEMPRE.
     3 · r89 DESARMADO: su guarda es data-t89fecha (una talla por
         texto). Esta ley planta esa guarda con el TEXTO CANÓNICO
         antes de escribir el texto: cuando r89 despierte por el
         nacimiento, verá su guarda ya satisfecha y callará.
     4 · r123 DESARMADO: su guarda es data-r123-fit. Plantada al
         nacer: su sembrador verá «ya sembré» y callará.
     5 · LA PIEDRA, EN PAZ: aprende la talla asentada — que ahora
         es SIEMPRE la misma. Dos verdades idénticas ya no son
         guerra.
     6 · LA ALIANZA, QUIETA: el pie del día deja de moverse → r87
         no re-ancla → la llama y su número dejan de saltar.

   Nada corre por frame: sólo al nacer el día y cuando su mundo
   cambia de verdad (medianoche, voz, rotación — casos legítimos
   en que el día TIENE que re-medirse una vez).
   ═══════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r130) return;
  window.__r130 = 1;

  var TALLA_DISENO = 22;  /* la talla del diseño de la casa */
  var TALLA_MIN = 11;     /* «un susurro, no un gritito» (r82) */
  var MARGEN = 6;         /* aire anti-ping-pong contra el sastre */
  var CORRECCIONES = 0;  /* techo de salud: alto para un día entero,
                             bajo para un bucle loco — y renace con
                             cada sesión visible de la casa */

  /* ── la tabla del telar: la MISMA verdad, sin re-inventarla ── */
  var DIAS = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves',
              'viernes', 'sábado'];
  var MESES = ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
               'julio', 'agosto', 'septiembre', 'octubre',
               'noviembre', 'diciembre'];

  /* «Jueves, 10 diciembre» → «Jueves, 10 de diciembre».
     Devuelve el texto corregido, o null si ya es canónico. */
  function conDe(texto) {
    var t = (texto || '').replace(/\s+/g, ' ').trim();
    if (!t) return null;
    /* ¿ya es canónico? — día, N de mes (con sanidad de calendario) */
    var m = t.match(/^([^,]{3,12}),\s*(\d{1,2})\s+de\s+([^\s]+)$/);
    if (m) {
      var dia = m[1].toLowerCase(), mes = m[3].toLowerCase();
      if (DIAS.indexOf(dia) >= 0 && MESES.indexOf(mes) >= 0) return null;
    }
    /* el formato del bundle: «X mes» sin «de» → insertarlo */
    m = t.match(/^([^,]{3,12}),\s*(\d{1,2})\s+([^\s]+)$/);
    if (!m) return null;
    var dia2 = m[1].toLowerCase(), mes2 = m[3].toLowerCase();
    if (DIAS.indexOf(dia2) < 0 || MESES.indexOf(mes2) < 0) return null;
    return m[1] + ', ' + m[2] + ' de ' + m[3];
  }

  /* ── la sonda (mide fuera de pantalla, con la voz del día) ─── */
  function medir(el, texto, fs) {
    try {
      var cs = getComputedStyle(el);
      var p = document.createElement('span');
      p.style.cssText =
        'position:absolute;left:-9999px;top:-9999px;visibility:hidden;' +
        'pointer-events:none;white-space:nowrap;' +
        'font-family:' + cs.fontFamily + ';font-size:' + fs + 'px;' +
        'font-weight:' + cs.fontWeight + ';letter-spacing:' +
        cs.letterSpacing + ';';
      p.textContent = texto;
      (document.body || document.documentElement).appendChild(p);
      var w = Math.ceil(p.getBoundingClientRect().width);
      p.remove();
      return w;
    } catch (e) { return 0; }
  }

  /* ── la talla determinista: SIEMPRE desde la talla de diseño ── */
  var cacheTalla = {};
  function talla(el, texto, col) {
    var anchoCol = col.clientWidth;
    if (anchoCol <= 40) return null;
    var voz = 'x';
    try {
      var cs = getComputedStyle(el);
      voz = cs.fontFamily.replace(/["']/g, '').split(',')[0].trim() +
          '/' + cs.fontWeight;
    } catch (e) {}
    var clave = voz + '|' + window.innerWidth + '|' + texto + '|' +
        anchoCol;
    if (cacheTalla[clave] !== undefined) return cacheTalla[clave];
    var w = medir(el, texto, TALLA_DISENO);
    if (w <= 10) return null;
    var t = Math.floor(TALLA_DISENO * (anchoCol - MARGEN) / w);
    if (t > TALLA_DISENO) t = TALLA_DISENO;
    if (t < TALLA_MIN) t = TALLA_MIN;
    cacheTalla[clave] = t;
    return t;
  }

  /* ── LA LEY, APLICADA A UN DÍA ────────────────────────────────
     El ORDEN es la cura: primero las guardas de los viejos
     sastres (r89/r123) con el texto canónico, DESPUÉS el texto,
     al final la talla. Cuando los viejos despierten por sus
     propios observadores, su trabajo ya estará hecho y callarán. */
  function juzgar(el, col) {
    if (!el || !el.isConnected) return;
    var canon = null;
    var corregido = conDe(el.textContent);
    if (corregido) {
      canon = corregido;
    } else {
      canon = (el.textContent || '').replace(/\s+/g, ' ').trim();
    }
    if (!canon) return;

    /* 1 · las guardas de los sastres viejos, con la verdad nueva */
    try {
      if (el.getAttribute('data-t89fecha') !== canon) {
        el.setAttribute('data-t89fecha', canon);
      }
      if (!el.hasAttribute('data-r123-fit')) {
        el.setAttribute('data-r123-fit', '1');
      }
    } catch (e) {}

    /* 2 · el texto, con «de» — antes del paint */
    if (corregido && CORRECCIONES < 4000) {
      el.textContent = corregido;
      CORRECCIONES++;
    }

    /* 3 · la talla, única y determinista */
    var t = talla(el, canon, col);
    if (t && el.getAttribute('data-r130') !== String(t)) {
      el.setAttribute('data-r130', String(t));
      try { el.style.transition = 'none'; } catch (e) {}
      el.style.setProperty('font-size', t + 'px', 'important');
    }
  }

  /* ── el nacimiento y la vida del día ──────────────────────── */
  function barrer() {
    try {
      var cols = document.querySelectorAll('.home-wrap .home-clock-col');
      for (var i = 0; i < cols.length; i++) {
        var fechas = cols[i].querySelectorAll('.home-date');
        for (var j = 0; j < fechas.length; j++) {
          juzgar(fechas[j], cols[i]);
        }
      }
    } catch (e) {}
  }

  try {
    var ojo = new MutationObserver(function () {
      /* microtask tras el commit de React: antes del paint */
      barrer();
    });
    var arrancar = function () {
      try {
        if (!document.body) return false;
        ojo.observe(document.body,
          { childList: true, subtree: true, characterData: true });
        return true;
      } catch (e) { return false; }
    };
    if (!arrancar()) {
      document.addEventListener('DOMContentLoaded', arrancar);
    }
  } catch (e) {}

  /* primeros latidos (la casa puede montar tarde) */
  var latidos = [0, 120, 400, 1200, 3000];
  for (var i = 0; i < latidos.length; i++) {
    (function (t) { setTimeout(barrer, t); })(latidos[i]);
  }

  /* LA FUENTE VIVA — si el primer ajuste nació con la fuente de
     respaldo (la webfont aún cargando), sus medidas quedaron
     viejas en la caché. Cuando la fuente real despierta, la
     memoria se purga y el día se re-mide UNA vez con la verdad. */
  try {
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(function () {
        cacheTalla = {};
        barrer();
      }).catch(function () {});
    }
  } catch (e) {}

  /* rotación / ventana: la ley re-mide (la cache vive por ancho) */
  window.addEventListener('resize', function () {
    barrer();
  }, { passive: true });

  /* cada sesión visible renace el techo de salud: un día entero de
     pushes no agota la ley; un bucle loco (bundle futuro roto) sí se
     frena solo. */
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'visible') CORRECCIONES = 0;
  });
})();
