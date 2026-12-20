/* ════════════════════════════════════════════════════════════════
   FUEGO R121 · LA MANO DE ORO — v14.58.0
   ────────────────────────────────────────────────────────────────
   Órdenes del Director (v14.58 · P5, letra por letra):

   5.1 · EL ENCUADRE ES SAGRADO — «al hacer pinch-to-zoom, la
        imagen se sale de los márgenes del recorte original. Eso
        no debe suceder». CAUSA RAÍZ de la v14.57: el clamp
        trataba la traslación del img como píxeles de VENTANA,
        pero el img vive DENTRO de .enc-move — que LLEVA EL
        TRANSFORM DEL ENCUADRE (scale z del editor): cada px local
        del img son z px de pantalla, y además el rango válido no
        es simétrico alrededor de 0 (el encuadre desplaza el
        centro de la foto). RESULTADO: el margen permitido era
        erróneo (z× demasiado grande) y la foto podía enseñar
        zonas FUERA del recorte guardado.
        LA LEY NUEVA mide el RECT DE REPOSO (img con transform
        identidad, encuadre incluido) y la escala k del ancestro
        (rect.width / offsetWidth): toda la matemática vive en
        píxeles de ventana, el clamp exige que el img escalado
        CUBRA el contenedor que recorta (la LEY DEL MARGEN de la
        14.44/r102, devuelta a su sitio pero bien contada) y sólo
        al final se divide por k para escribir el transform.

   5.2 · PELLIZCO = AMPLIACIÓN TEMPORAL — escala fluida con el
        foco en el punto medio del gesto; la foto JAMÁS sale del
        encuadre; al levantar los dedos vuelve suave (340 ms
        easeOutCubic) a su escala y posición originales.

   5.3 · DOBLE TOQUE = AMPLIACIÓN PERSISTENTE — primer doble
        toque: amplía (2,2× centrado en el punto tocado) y SE
        QUEDA; con un dedo se desplaza (limitado por el margen del
        encuadre); segundo doble toque: vuelve a la posición y
        escala originales. Nunca se mezclan los dos estados.

   5.4 · EL INTERRUPTOR — AJUSTES · FUNCIONES decide si estos
        gestos viven (fotoZoom: 'on'|'off' — la verdad del motor
        viaja en el push; a 'off' la ley es transparente).

   v14.61 · §2 LA FLUIDEZ DE LA MANO DE ORO (orden maestra nueva):
     a) touch-action: none en la foto mientras los gestos viven —
        sin ella, el WebView puede APROPIARSE del multitáctil y
        cancelar los punteros a mitad de pellizco (LA causa del
        «los dedos no responden»: el gesto nacía muerto).
     b) setPointerCapture — los eventos ya no se pierden aunque el
        dedo salga de la foto: la posición de los dedos JAMÁS se
        pierde.
     c) LA VUELTA, CUANDO SE VAN TODOS — antes, al levantar el
        PRIMER dedo del pellizco arrancaba el regreso mientras el
        segundo dedo paneaba: el tween pisaba el pan cada frame y
        la foto TEMBLABA. Hoy: un dedo restante sigue paneando y
        el pellizco sólo devuelve la foto cuando el ÚLTIMO dedo
        se va (la especificación: «cuando se termina el pellizco»).
     d) EL REPOSO JAMÁS MUERO — si al armar el pellizco el reposo
        no se pudo medir, se re-mide AQUÍ (identidad forzosa); si
        aun así no hay foto, el gesto se limpia y calla — nunca
        nace muerto ni deja punteros huérfanos.
     e) animando de VERDAD — el tween activo bloquea el pan: nada
        compite con la seda; un dedo nuevo CANCELA el tween y
        toma el mando (el usuario manda, no la cola).
     f) EL PELLIZCO SOBRE EL ZOOM PERSISTENTE LO RESPETA — la
        naturaleza del zoom (temporal por pellizco · persistente
        por doble toque) se decide al ARMAR el gesto, no en cada
        movimiento: pellizcar una foto ampliada por doble toque
        la AJUSTA y la deja amplificada (su identidad intacta).

   P13 · LA PULSACIÓN PROLONGADA — EL BUNDLE YA LA TIENE: su
        useLongPress (500 ms, cancela con 8 px) abre el editor.
        v14.59 retiró el «despertador» sintético de la v14.58
        (re-armaba el temporizador del bundle y lo mataba con su
        up: el editor dejó de abrirse CON r121 — cazado en el
        banco). La ley es transparente al long-press.

   5A · BÚSQUEDA — swipe abajo SIEMPRE a home (intacto de 14.57).
   5B · LIGA — swipe derecha a home en el canon web (intacto).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r121) return; // idempotente
  window.__r121 = 1;

  var STATE_KEY = 'fuego_preview_state_r39';

  function vib(p) {
    try {
      if (window.FuegoVibra && window.FuegoVibra.postMessage) {
        window.FuegoVibra.postMessage(String(p));
        return;
      }
    } catch (e) {}
    try { navigator.vibrate && navigator.vibrate(p); } catch (e) {}
  }
  function navHome() {
    try { window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' })); } catch (e) {}
    setTimeout(function () {
      try { if (window.__fuegoGoHome) window.__fuegoGoHome(); } catch (e) {}
    }, 260);
  }
  /// P5.4 · el interruptor de FUNCIONES — la verdad del motor
  /// (viaja en el push desde v14.58): 'off' = la ley calla.
  function gestosVivos() {
    try {
      var s = JSON.parse(localStorage.getItem(STATE_KEY) || '{}');
      return s.fotoZoom !== 'off';
    } catch (e) { return true; }
  }

  /* ══ 1 · EL ZOOM DE LA FOTOGRAFÍA (matemática nueva) ════════ */

  var MAX_ZOOM = 3.2;
  var DBL_ZOOM = 2.2;

  var foto = null;       // .anchor-photo / .anchor-mat vivo
  var img = null;        // el img dentro de .enc-move
  var cont = null;       // el contenedor que recorta (overflow hidden)

  var scale = 1, tx = 0, ty = 0;      // estado vivo (tx/ty en px LOCALES del img)
  var animando = false;
  /* v14.59 · EL ORIGEN DEL ZOOM — orden 7.2 vs 7.3: el pellizco es
     una ampliación TEMPORAL (vuelve al soltar los dedos); el doble
     toque es PERSISTENTE (sólo el segundo doble toque lo devuelve).
     El pan explora la zona ampliada en AMBOS casos, pero al soltar
     el dedo el zoom del pellizco regresa… y el del doble toque SE
     QUEDA donde el usuario lo dejó. */
  var zoomPorPinch = false;

  /* EL RECT DE REPOSO — medido con el transform del img en
     identidad (el encuadre vive en .enc-move, el ancestro): es la
     única geometría de la que nace toda la ley. */
  var rest = null;       // {left, top, w, h} en px de VENTANA
  var kAnc = 1;          // escala del ancestro (.enc-move): ventana/local
  /* v14.58 · LA BASE DEL CSS — el bundle centra el img con un
     transform de HOJA DE ESTILO (translate(-50%,-50%), la sonda lo
     midió: matrix(1,0,0,1,-180.5,-240.7)). La v14.57 escribía el
     transform inline SIN ella y la foto SALTABA (+w/2,+h/2) al
     primer gesto: la ley la captura en el reposo y la lleva
     delante de la suya — la matemática del clamp queda EXACTA. */
  var baseTx = 0, baseTy = 0;
  function tomarBase() {
    try {
      var t = getComputedStyle(img).transform;
      /* v14.59 · LA CURA DEL SALTO — el computed style devuelve
         'matrix(1, 0, 0, 1, -180.5, -240.664)' CON ESPACIOS tras
         las comas: la regex antigua no los admitía, NUNCA casaba y
         la base nacía en (0,0) — cada gesto desplazaba la foto
         media imagen (EL bug del «el zoom sigue sin funcionar»,
         cazado en el banco con el pellizco de reducción). Hoy se
         normaliza el espacio y la matriz se lee como es. */
      var tn = String(t).replace(/\s+/g, '');
      var m = /matrix\(([-\d.eE+]+),([-\d.eE+]+),([-\d.eE+]+),([-\d.eE+]+),([-\d.eE+]+),([-\d.eE+]+)\)/.exec(tn);
      if (m) { baseTx = parseFloat(m[5]) || 0; baseTy = parseFloat(m[6]) || 0; }
      else { baseTx = 0; baseTy = 0; }
    } catch (e) { baseTx = 0; baseTy = 0; }
  }

  // el estado del gesto
  var punteros = {};     // id → {x, y}
  var pinch0 = null;     // {m0x, m0y, s0, tx0, ty0, a0x, a0y}
  var pan0 = null;       // {x, y, tx, ty}
  var ultimoTap = 0;
  var tapPos = null;

  var _imgVivo = null; // el elemento que la ley conoce

  /// v14.61 · EL VESTIDO DEL TOUCH-ACTION — la foto reclama SU
  /// multitáctil mientras los gestos viven ('none' = el WebView
  /// JAMÁS se apropia del pellizco para su viewport); a 'off' el
  /// estilo se retira y el navegador recupera su palabra.
  function vestirTouchAction() {
    try {
      if (foto) foto.style.touchAction = gestosVivos() ? 'none' : '';
    } catch (e) {}
  }

  function buscarFoto() {
    if (foto && foto.isConnected && img && img.isConnected &&
        img === _imgVivo) return true;
    /* v14.59 · EL RE-NACIMIENTO DE LA FOTO — React re-monta la home
       al navegar: el img NUEVO nace en su reposo de CSS. Sin esta
       ley, el estado del zoom (scale/tx/ty del elemento MUERTO)
       contaminaba al nuevo: el siguiente gesto saltaba o dejaba ver
       zonas fuera del recorte (LA causa del «sigue sin funcionar»).
       Hoy: reposo medido de verdad + base capturada + el zoom
       persistente RE-APLICADO — sin un frame de parpadeo (todo en
       el mismo tick: estilo escrito, medido y re-escrito antes del
       paint). */
    var nuevoImg = null, nuevoMat = null;
    var cand = document.querySelectorAll('.anchor-photo, .anchor-mat');
    for (var c = 0; c < cand.length; c++) {
      var f = cand[c];
      var i = f.querySelector('img');
      if (!i) continue;
      if (f.offsetWidth < 8 || f.offsetHeight < 8) continue;
      nuevoImg = i; nuevoMat = f;
      break;
    }
    if (!nuevoImg) { foto = null; img = null; rest = null; return false; }
    var renacio = img !== nuevoImg;
    /* v14.61 · RE-NACIMIENTO A MITAD DE GESTO — el img nuevo no
       conoce los punteros del muerto (su captura murió con él):
       el gesto se disuelve LIMPIO aquí (mapa vacío, sin pellizco
       ni pan colgando) y la foto renace en su verdad (reposo
       medido + zoom persistente re-aplicado). Sin esto, los ids
       viejos envenenaban el mapa y TODO toque posterior nacía
       como «dos dedos» hasta el fin de los tiempos. */
    if (renacio && Object.keys(punteros).length > 0) {
      punteros = {}; pinch0 = null; pan0 = null;
      try { if (_tween) cancelAnimationFrame(_tween); _tween = 0; } catch (e) {}
      animando = false;
    }
    foto = nuevoMat; img = nuevoImg; cont = nuevoMat; _imgVivo = nuevoImg;
    if (!foto.__r121) {
      foto.__r121 = 1;
      foto.addEventListener('pointerdown', onDown, true);
      foto.addEventListener('pointermove', onMove, true);
      foto.addEventListener('pointerup', onUp, true);
      foto.addEventListener('pointercancel', onUp, true);
    }
    vestirTouchAction();
    if (renacio) {
      resincronizar();
    }
    return true;
  }

  /// v14.59 · LA RE-SINCRONIZACIÓN — tras un re-nacimiento (o al
  /// conocer la foto por primera vez): medir el REPOSO REAL con el
  /// transform de la ley retirado (sólo existe el CSS del bundle),
  /// capturar SU base (el centrado translate(-50%,-50%)) y, si había
  /// un zoom persistente (doble toque), RE-APLICARLO encima: la
  /// foto sigue ampliada donde estaba, la matemática vuelve a ser
  /// exacta y el segundo doble toque la devuelve a SU encuadre.
  function resincronizar() {
    if (!img || !cont) return;
    try {
      var previa = img.style.transform;
      img.style.transition = 'none';
      img.style.transform = '';
      var r = img.getBoundingClientRect();
      if (r.width > 4) {
        rest = { left: r.left, top: r.top, w: r.width, h: r.height };
        kAnc = Math.max(0.05, r.width / Math.max(1, img.offsetWidth));
        tomarBase();
      } else {
        img.style.transform = previa;
        rest = null;
        return;
      }
      if (scale > 1.001) {
        /* había un zoom persistente: se restaura SOBRE el reposo
           recién medido — el estado de la ley vuelve a ser verdad */
        clamp();
        aplicar();
      } else {
        scale = 1; tx = 0; ty = 0;
        img.style.transform = '';
      }
    } catch (e) {
      rest = null;
    }
  }

  /// Medir el reposo: SOLO con el transform del img en identidad.
  /// Si la ley nace a mitad de un zoom (re-mount con la foto ya
  /// ampliada por doble toque), el reposo se deduce dividiendo.
  function tomarRest() {
    if (!img || !cont) return;
    if (scale <= 1.001) {
      var r = img.getBoundingClientRect();
      if (r.width > 4) {
        rest = { left: r.left, top: r.top, w: r.width, h: r.height };
        kAnc = Math.max(0.05, r.width / Math.max(1, img.offsetWidth));
        tomarBase();
      }
    }
    /* v14.59 · con scale > 1 el reposo NO se toca: lo midió
       resincronizar() al re-nacer la foto (la deducción antigua
       ignoraba la base del CSS y era la puerta de los saltos). Si
       por cualquier causa faltara, la próxima vuelta al reposo
       (animarA→scale 1) lo re-mide. */
  }
  /// El reposo caduca si la foto (o su encuadre) cambió de verdad.
  function reposoVivo() {
    if (!rest || !img) return false;
    return true;
  }

  var capaViva = null; // #fuego-foto-viva: la foto que el usuario VE

  function buscarCapa() {
    if (capaViva && capaViva.isConnected) return capaViva;
    capaViva = document.querySelector('#fuego-foto-viva');
    return capaViva;
  }

  /// LA CAPA, PEGADA AL ZOOM — la foto visible copia el rect del
  /// img frame a frame (la misma matemática de r112).
  function vestirCapa() {
    try {
      var c = buscarCapa();
      if (!c || !img || !cont) return;
      var r = img.getBoundingClientRect();
      var rc = cont.getBoundingClientRect();
      var cs = getComputedStyle(img);
      c.style.position = 'absolute';
      c.style.left = (r.left - rc.left) + 'px';
      c.style.top = (r.top - rc.top) + 'px';
      c.style.width = r.width + 'px';
      c.style.height = r.height + 'px';
      c.style.backgroundSize = cs.objectFit === 'cover'
          ? 'cover' : (cs.objectFit === 'contain' ? 'contain' : 'auto');
      c.style.backgroundPosition = cs.objectPosition || 'center';
      c.style.transform = 'none';
    } catch (e) {}
  }

  function aplicar() {
    if (!img) return;
    /* r112 viste el img con transition:none (su ley) — la suavidad
       la pone ESTA ley con su propio tween (rAF): nadie se pisa. */
    img.style.transition = 'none';
    /* LA BASE DEL BUNDLE (translate(-50%,-50%) del CSS) viaja
       DELANTE: sin ella, el img saltaba media foto a la derecha y
       media abajo en cuanto la ley escribía su transform. */
    img.style.transform =
        'translate(' + baseTx.toFixed(2) + 'px,' + baseTy.toFixed(2) + 'px) ' +
        'translate(' + tx.toFixed(2) + 'px,' + ty.toFixed(2) + 'px) scale(' + scale.toFixed(4) + ')';
    img.style.willChange = 'transform';
    vestirCapa(); // el zoom se VE: la capa sigue al img, frame a frame
  }

  /// EL TWEEN DE LA LEY — el gesto directo pinta directo; los
  /// cambios de estado viajan con esta curva suave (340 ms).
  var _tween = 0;
  /// v14.61 · LA MUERTE LIMPIA DEL TWEEN — cancelar el rAF Y la
  /// bandera animando (que por fin significa algo: el pan no
  /// compite con la seda).
  function matarTween() {
    if (_tween) { try { cancelAnimationFrame(_tween); } catch (e) {} }
    _tween = 0;
    animando = false;
  }
  function animarA(nS, nX, nY, ms) {
    if (_tween) cancelAnimationFrame(_tween);
    animando = true; // v14.61 · el tween VIVE: nadie lo pisa
    var s0 = scale, x0 = tx, y0 = ty;
    var t0 = performance.now();
    var dura = ms || 340;
    function paso(ahora) {
      var t = Math.min(1, (ahora - t0) / dura);
      var e = 1 - Math.pow(1 - t, 3); // easeOutCubic
      scale = s0 + (nS - s0) * e;
      tx = x0 + (nX - x0) * e;
      ty = y0 + (nY - y0) * e;
      /* v14.58 · EL TWEEN VIVE DENTRO DEL MARGEN — la interpola-
         ción lineal entre un estado acantonado y el reposo puede
         cruzar zonas que NO cubren el recorte (cazado en el banco:
         scale 1.05 con la traslación a medias). El clamp en cada
         frame lo hace imposible: la foto jamás descubre el borde,
         ni siquiera durante el regreso. */
      clamp();
      aplicar();
      if (t < 1) {
        _tween = requestAnimationFrame(paso);
      } else {
        _tween = 0;
        animando = false; // v14.61 · la seda terminó: el pan vuelve
        if (scale <= 1.001 && img) {
          img.style.willChange = '';
          /* v14.58 · de vuelta al reposo de VERDAD: transform VACÍO —
             el CSS del bundle (su centrado translate(-50%,-50%)) vuelve
             a mandar y la ley queda 100% transparente. (Antes: un
             identity inline que mataba el centrado del CSS.) */
          img.style.transform = '';
          rest = null;
          tomarRest();
        }
      }
    }
    _tween = requestAnimationFrame(paso);
  }

  /* ══ EL CLAMP DE LA LEY DEL MARGEN (v14.58, bien contada) ══
     El img escalado (box = reposo·scale, desplazado k·t) debe
     CUBRIR el contenedor que recorta: sus bordes JAMÁS quedan
     por dentro del recorte → nunca se ven zonas exteriores al
     encuadre guardado ni huecos. Todo en px de VENTANA; el
     resultado se divide por k al escribir el transform local. */
  function clamp() {
    if (scale <= 1.001) { tx = 0; ty = 0; return; }
    if (!rest || !cont) return;
    var cr = cont.getBoundingClientRect();
    var cx = rest.left + rest.w / 2, cy = rest.top + rest.h / 2;
    var halfW = rest.w * scale / 2, halfH = rest.h * scale / 2;
    /* desplazamiento EN VENTANA (k·t) */
    var dx = kAnc * tx, dy = kAnc * ty;
    /* límites para CUBRIR el recorte (eje a eje) */
    var dMinX = cr.right - cx - halfW, dMaxX = cr.left - cx + halfW;
    var dMinY = cr.bottom - cy - halfH, dMaxY = cr.top - cy + halfH;
    if (dMaxX >= dMinX) {
      dx = Math.max(dMinX, Math.min(dMaxX, dx));
    } else {
      dx = (dMinX + dMaxX) / 2; /* foto más estrecha que el recorte
        en este eje: centrada, sin fondo descubierto */
    }
    if (dMaxY >= dMinY) {
      dy = Math.max(dMinY, Math.min(dMaxY, dy));
    } else {
      dy = (dMinY + dMaxY) / 2;
    }
    tx = dx / kAnc;
    ty = dy / kAnc;
  }

  /* v14.60 · LA LIMPIEZA DETRÁS DE LA LEY — cuando la ley se
     queda un evento (stopPropagation), el bundle NO ve ese evento.
     Sus dos limpiezas morían con él:
       · e_ (su onPointerUp/onPointerCancel): borra el puntero de SU
         mapa ep — sin ella, el puntero queda FANTASMA y TODO toque
         posterior nace como «dos dedos»: el long-press (que exige
         un solo puntero) NO volvía a abrir el editor jamás (el bug
         real tras cualquier doble toque o pellizco).
       · eT.handlers.onPointerUp: el cancelador de SU temporizador
         de 500 ms — sin ella, el temporizador de un down ya muerto
         SOBREVIVÍA y abría el editor medio segundo después.
     La cura: un POINTERCANCEL sintético con el mismo pointerId — el
     bundle lo mapea a e_ (su limpiador oficial), que hace ambas
     limpiezas. Sin clicks falsos, sin estados ajenos: sólo su
     limpieza, que es justo lo que la ley le robó. */
  function limpiarBundle(ev) {
    try {
      var tgt = ev.target || foto;
      if (tgt && tgt.dispatchEvent) {
        var c = new PointerEvent('pointercancel', {
          bubbles: true, cancelable: true, composed: true,
          pointerId: ev.pointerId, pointerType: ev.pointerType || 'touch',
          isPrimary: true, clientX: ev.clientX || 0,
          clientY: ev.clientY || 0, button: 0, buttons: 0 });
        /* v14.61 · LA MARCA DE LA LIMPIEZA — este cancel es para el
           BUNDLE (su mapa ep + su temporizador), NO para esta ley:
           sin la marca, el capturador de la propia ley lo oía como
           un dedo que se va y MATABA el pellizco al nacer (LA
           causa raíz del «el pellizco no responde» desde la
           v14.60: limpiarBundle nació en esa versión y nadie probó
           el pellizco con dos dedos después). Hoy la ley ignora
           SUS PROPIAS limpiezas — sólo el bundle las ve. */
        try { c.__r121limpia = true; } catch (e2) {}
        tgt.dispatchEvent(c);
      }
    } catch (e) {}
  }

  function volverAOrigen() {
    /* la vuelta suave al origen: el tween lleva la foto a SU
       sitio (escala y posición del encuadre guardado) sin saltos. */
    animarA(1, 0, 0, 340);
  }


  function onDown(ev) {
    if (!buscarFoto()) return;
    /* v14.61 · LA CAPTURA — el dedo pertenece a la foto desde su
       nacimiento: aunque viaje fuera de sus bordes, SUS eventos
       siguen llegando (la posición de los dedos jamás se pierde).
       try/catch: si el dedo ya se fue, la casa sigue. */
    try {
      if (foto.setPointerCapture) foto.setPointerCapture(ev.pointerId);
    } catch (e) {}
    punteros[ev.pointerId] = { x: ev.clientX, y: ev.clientY };
    var n = Object.keys(punteros).length;

    if (n === 1) {
      if (!reposoVivo()) rest = null;
      tomarRest();
      if (scale > 1.05) {
        /* v14.61 · EL USUARIO MANDA — un dedo nuevo CANCELA la
           seda en marcha y toma el mando desde el estado ACTUAL
           (antes, con animando muerto, el pan peleaba contra el
           tween y la foto temblaba). */
        if (animando) matarTween();
        // PAN con un dedo (solo con zoom vivo): la foto es del dedo.
        // v14.58 · MOVIO: un toque quieto NO es pan — si no, el
        // segundo doble toque (la vuelta del zoom persistente)
        // jamás llegaba: cada tap ampliado nacía como pan y moría
        // en su rama. El dedo tiene que viajar para ser pan.
        pan0 = { x: ev.clientX, y: ev.clientY, tx: tx, ty: ty, movio: false };
        /* v14.60 · §7.2 EL DOWN YA NO SE ROBA — el bundle necesita
           verlo para armar SU pulsación prolongada: mantener quieto
           abre el editor A CUALQUIER ESCALA (orden del Director:
           «el editor se abre exclusivamente al mantener pulsada la
           fotografía» — y el pan exige VIAJAR, no quietud). Si el
           dedo viaja, el pan manda y la limpieza de abajo apaga el
           temporizador ajeno: pan y editor nunca compiten. */
      } else {
        /* a escala 1 el toque es TODO del bundle: su long-press
           (500 ms) abre el editor y su swipe navega — la ley calla */
      }
    } else if (n === 2) {
      var pts = Object.keys(punteros).map(function (k) { return punteros[k]; });
      tomarRest();
      /* v14.61 · EL REPOSO JAMÁS MUERO — si la medida rutinaria no
         pudo (foto a medio montar, transición a medias), se mide
         AHORA con el transform de la ley retirado (identidad
         forzosa, como el re-nacimiento). Si ni así existe foto,
         el gesto se disuelve LIMPIO: nunca nace muerto. */
      if (!rest) { try { resincronizar(); } catch (e) {} }
      if (!rest) {
        punteros = {}; pinch0 = null; pan0 = null;
        try { ev.stopPropagation(); } catch (e) {}
        limpiarBundle(ev);
        return;
      }
      var m0x = (pts[0].x + pts[1].x) / 2, m0y = (pts[0].y + pts[1].y) / 2;
      var cx = rest.left + rest.w / 2, cy = rest.top + rest.h / 2;
      /* el punto del CONTENIDO que vive bajo el punto medio al
         empezar (en unidades del rect de reposo) — el foco del
         pellizco nace donde los dedos están y se queda con ellos */
      var a0x = (m0x - (cx + kAnc * tx)) / (kAnc * Math.max(0.01, scale));
      var a0y = (m0y - (cy + kAnc * ty)) / (kAnc * Math.max(0.01, scale));
      /* v14.61 · LA NATURALEZA SE DECIDE AL ARMAR — el pellizco
         nacido en el reposo es TEMPORAL (vuelve al irse los
         dedos); el pellizco sobre un zoom persistente (doble
         toque) lo AJUSTA y respeta su naturaleza. Antes la
         bandera se armaba en cada movimiento y un ajuste sobre
         la ampliación persistente la MATABA al soltar. */
      var temporal = scale <= 1.05;
      pinch0 = { m0x: m0x, m0y: m0y, s0: scale, a0x: a0x, a0y: a0y,
                 dist0: Math.max(1, Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y)),
                 temporal: temporal };
      zoomPorPinch = temporal;
      pan0 = null;
      if (animando) matarTween();
      try { ev.stopPropagation(); } catch (e) {}
      /* v14.60 · el bundle vio el down del PRIMER dedo (su timer de
         editor armado); el segundo dedo nunca lo verá. La limpieza
         apaga ese timer: el editor JAMÁS nace de un pellizco. */
      limpiarBundle(ev);
    }
  }

  function onMove(ev) {
    if (!(ev.pointerId in punteros)) return;
    punteros[ev.pointerId] = { x: ev.clientX, y: ev.clientY };
    var n = Object.keys(punteros).length;

    if (n >= 2 && pinch0 && rest) {
      if (!gestosVivos()) return; // 5.4 · interruptor: la ley calla
      var pts = Object.keys(punteros).map(function (k) { return punteros[k]; });
      var dist = Math.max(1, Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y));
      var ns = Math.max(1, Math.min(MAX_ZOOM, pinch0.s0 * (dist / pinch0.dist0)));
      var mx = (pts[0].x + pts[1].x) / 2, my = (pts[0].y + pts[1].y) / 2;
      /* el contenido bajo el punto medio SIGUE bajo el punto
         medio (foco vivo, matemática en px de ventana) */
      var cx = rest.left + rest.w / 2, cy = rest.top + rest.h / 2;
      var ntx = (mx - cx - kAnc * ns * pinch0.a0x) / kAnc;
      var nty = (my - cy - kAnc * ns * pinch0.a0y) / kAnc;
      scale = ns; tx = ntx; ty = nty;
      clamp();
      aplicar();
      try { ev.stopPropagation(); } catch (e) {}
    } else if (n === 1 && pan0 && scale > 1.05) {
      /* el desplazamiento del dedo (ventana) → unidades locales */
      if (Math.hypot(ev.clientX - pan0.x, ev.clientY - pan0.y) > 9) {
        if (!pan0.movio) limpiarBundle(ev); // v14.60 · el pan mata el timer del editor
        pan0.movio = true;
      }
      tx = pan0.tx + (ev.clientX - pan0.x) / kAnc;
      ty = pan0.ty + (ev.clientY - pan0.y) / kAnc;
      clamp();
      aplicar();
      try { ev.stopPropagation(); } catch (e) {}
    }
  }

  function onUp(ev) {
    /* v14.61 · LA LEY NO OYE SUS PROPIAS LIMPIEZAS — el cancel
       sintético de limpiarBundle es para el bundle; si la ley lo
       oyera, cada pellizco moriría al nacer (la regresión de la
       v14.60, cazada hoy por el banco con dos dedos de verdad). */
    if (ev && ev.__r121limpia) return;
    var eraPinch = pinch0 != null;
    var habiaDos = Object.keys(punteros).length >= 2;
    var eraTemporal = eraPinch && pinch0.temporal !== false;
    if (!(ev.pointerId in punteros)) { return; }
    delete punteros[ev.pointerId];
    var n = Object.keys(punteros).length;

    if (habiaDos && n === 1) {
      /* v14.61 · LA VUELTA, CUANDO SE VAN TODOS — queda un dedo
         del pellizco: sigue paneando la foto ampliada y NADA
         arranca el regreso todavía (antes el tween peleaba con
         el pan aquí y la foto TEMBLABA). El pellizco termina
         cuando el ÚLTIMO dedo se va — la especificación letra
         por letra: «cuando se termina el pellizco, la fotografía
         vuelve a su escala y posición originales». */
      pinch0 = null;
      try { ev.stopPropagation(); } catch (e) {}
      limpiarBundle(ev); // v14.60 · sin puntero fantasma ni timer vivo
      var restante = punteros[Object.keys(punteros)[0]];
      /* movio: true — este dedo ya pertenece al pellizco: su
         salida JAMÁS cuenta como toque (el doble toque no nace
         de las cenizas de un pellizco). */
      pan0 = { x: restante.x, y: restante.y, tx: tx, ty: ty, movio: true };
      return;
    }
    if (habiaDos && n === 0) {
      // el pellizco TERMINÓ de verdad: todos los dedos se fueron
      pinch0 = null;
      pan0 = null;
      try { ev.stopPropagation(); } catch (e) {}
      limpiarBundle(ev); // v14.60 · sin puntero fantasma ni timer vivo
      if (scale > 1.001 && eraTemporal) {
        vib(4);
        zoomPorPinch = false;
        volverAOrigen(); // la seda del regreso — ya sin nadie que la pise
      }
      return;
    }
    if (n === 0) {
      /* v14.58 · el tap quieto (incluso ampliado) NO es pan: el
         doble toque sigue vivo a cualquier escala — el segundo
         doble toque vuelve al encuadre guardado, como manda la
         orden del Director. */
      var fuePan = pan0 != null && pan0.movio === true;
      pan0 = null;
      if (fuePan) {
        try { ev.stopPropagation(); } catch (e) {}
        limpiarBundle(ev); // v14.60 · sin puntero fantasma ni timer vivo
        /* v14.59 · SÓLO el pellizco regresa al soltar (7.2: temporal);
           el zoom del doble toque PERMANECE donde el pan lo dejó
           (7.3/7.4: persistente, explorable sin perder el control). */
        if (scale > 1.001 && zoomPorPinch) volverAOrigen();
        return;
      }
      // ¿doble toque? (toques limpios, sin pellizco)
      if (animando) matarTween(); // v14.61 · el toque manda sobre la seda
      var ahora = Date.now();
      var d = tapPos
          ? Math.hypot(ev.clientX - tapPos.x, ev.clientY - tapPos.y) : 999;
      if (ahora - ultimoTap < 320 && d < 42) {
        ultimoTap = 0; tapPos = null;
        try { ev.stopPropagation(); } catch (e) {}
        /* v14.60 · §7.1 EL DOBLE TOQUE JAMÁS ABRE EL EDITOR — y
           §7 general: la ley, cuando se queda un evento con
           stopPropagation, limpia DETRÁS de sí (limpiarBundle). */
        limpiarBundle(ev);
        if (!gestosVivos()) return; // 5.4 · interruptor OFF: nada
        vib(6);
        if (scale > 1.05) {
          /* segundo doble toque: la ampliación persistente muere y
             la foto vuelve a SU encuadre guardado */
          zoomPorPinch = false;
          volverAOrigen();
        } else {
          // ampliar centrado en el punto tocado — Y QUEDARSE
          if (!reposoVivo()) rest = null;
          tomarRest();
          if (rest) {
            var cx = rest.left + rest.w / 2, cy = rest.top + rest.h / 2;
            var ax = (ev.clientX - cx) / kAnc;
            var ay = (ev.clientY - cy) / kAnc;
            var nS = Math.min(MAX_ZOOM, DBL_ZOOM);
            var nX = -(nS - 1) * ax; // el punto tocado queda bajo el dedo
            var nY = -(nS - 1) * ay;
            zoomPorPinch = false; // el doble toque es PERSISTENTE
            /* el destino nace ya DENTRO del margen del encuadre
               (mismos límites del clamp: la ampliación jamás enseña
               zonas fuera del recorte guardado) */
            var s0 = scale, x0 = tx, y0 = ty;
            scale = nS; tx = nX; ty = nY;
            clamp();
            var dx = tx, dy2 = ty;
            scale = s0; tx = x0; ty = y0;
            animarA(nS, dx, dy2, 300);
          }
        }
        return;
      }
      ultimoTap = ahora;
      tapPos = { x: ev.clientX, y: ev.clientY };
    }
  }

  // la foto puede nacer en cualquier momento (la casa re-monta):
  // el latido la re-encuentra Y la resincroniza si es nueva
  function latidoFoto() {
    try { buscarFoto(); } catch (e) {}
    /* v14.61 · el vestido del touch-action también respira: el
       interruptor de AJUSTES · FUNCIONES se aplica EN VIVO (sin
       esperar un re-nacimiento de la foto). */
    try { vestirTouchAction(); } catch (e) {}
  }

  /* ══ 5A · LA BÚSQUEDA: SWIPE ABAJO, SIEMPRE ══════════════════ */

  var qs = { vivo: false, x0: 0, y0: 0, t0: 0, dismiss: false };

  function qsInner() {
    return document.querySelector('.qs2 .qs2-inner') ||
        document.querySelector('.qs2-inner');
  }

  function qsCerrar() {
    if (qs.dismiss) return;
    qs.dismiss = true;
    vib(6);
    try {
      var a = document.activeElement;
      if (a && a.blur) a.blur(); // el teclado cae PRIMERO
    } catch (e) {}
    setTimeout(navHome, 40);
    setTimeout(function () { qs.dismiss = false; }, 900);
  }

  document.addEventListener('touchstart', function (ev) {
    if (!document.querySelector('.qs2')) { qs.vivo = false; return; }
    qs.vivo = true;
    var t = ev.changedTouches[0];
    if (!t) return;
    qs.x0 = t.clientX; qs.y0 = t.clientY; qs.t0 = Date.now();
    qs.dismiss = false;
  }, { capture: true, passive: true });

  document.addEventListener('touchmove', function (ev) {
    if (!qs.vivo) return;
    var t = ev.changedTouches[0];
    if (!t) return;
    var dx = t.clientX - qs.x0, dy = t.clientY - qs.y0;
    var inner = qsInner();
    var arriba = !inner || inner.scrollTop <= 0;
    if (arriba && dy > 64 && dy > 1.2 * Math.abs(dx)) {
      qsCerrar();
    }
  }, { capture: true, passive: true });

  document.addEventListener('touchend', function (ev) {
    if (!qs.vivo) return;
    qs.vivo = false;
    var t = ev.changedTouches[0];
    if (!t) return;
    var dx = t.clientX - qs.x0, dy = t.clientY - qs.y0;
    var dt = Date.now() - qs.t0;
    var inner = qsInner();
    var arriba = !inner || inner.scrollTop <= 0;
    if (!qs.dismiss && arriba && dy > 48 && dy > 1.15 * Math.abs(dx) && dt < 1600) {
      qsCerrar();
    }
  }, { capture: true, passive: true });

  document.addEventListener('touchcancel', function (ev) {
    if (!qs.vivo) return;
    var t = ev.changedTouches[0];
    if (!t) return;
    var dx = t.clientX - qs.x0, dy = t.clientY - qs.y0;
    var inner = qsInner();
    var arriba = !inner || inner.scrollTop <= 0;
    if (!qs.dismiss && arriba && dy > 48 && dy > 1.15 * Math.abs(dx)) {
      qsCerrar();
    }
  }, { capture: true, passive: true });

  /* ══ 5B · LA LIGA: SWIPE DERECHA, SIEMPRE ════════════════════ */
  /* (El camino del canon WEB — el fallback. La Liga NATIVA vive
     en Flutter: su arbitraje definitive es el _TabSwipe de
     shell.dart v14.58 — swipe derecha = casa desde CUALQUIER
     pestaña, el pager sólo viaja a la izquierda.) */

  var ligaArmada = null; // el contentDocument ya escuchado

  function armarLiga() {
    var host = document.querySelector('.canon-host');
    if (!host) return;
    var cs = getComputedStyle(host);
    if (cs.display === 'none') return;
    var fr = host.querySelector('iframe');
    if (!fr) return;
    var d = null;
    try { d = fr.contentDocument; } catch (e) { return; }
    if (!d || d === ligaArmada) return;
    ligaArmada = d;

    var L = { x0: 0, y0: 0, t0: 0, ok: false };

    function scrollHorizontalVivo(t) {
      var n = t && t.target;
      var hops = 0;
      while (n && n !== d.body && hops < 12) {
        if (n.scrollWidth > n.clientWidth + 4 && n.scrollLeft > 0) return true;
        n = n.parentElement; hops++;
      }
      return false;
    }

    d.addEventListener('touchstart', function (ev) {
      var t = ev.changedTouches[0];
      if (!t) return;
      L.x0 = t.clientX; L.y0 = t.clientY; L.t0 = Date.now();
      L.ok = !scrollHorizontalVivo(t);
    }, { capture: true, passive: true });

    function fin(t) {
      if (!L.ok) return;
      var dx = t.clientX - L.x0, dy = t.clientY - L.y0;
      var dt = Date.now() - L.t0;
      if (dx > 48 && dx > 1.15 * Math.abs(dy) && dt < 1000) {
        vib(6);
        try {
          var nav = window.parent && window.parent.__r84canonNav;
          if (nav) nav('home');
        } catch (e) {}
      }
    }
    d.addEventListener('touchend', function (ev) {
      var t = ev.changedTouches[0];
      if (t) fin(t);
    }, { capture: true, passive: true });
    d.addEventListener('touchcancel', function (ev) {
      var t = ev.changedTouches[0];
      if (t) fin(t);
    }, { capture: true, passive: true });
  }

  /* ══ EL LATIDO DE LA LEY ════════════════════════════════════ */
  function latido() {
    try { latidoFoto(); } catch (e) { try { window.__r121err = String(e); } catch (x) {} }
    try { armarLiga(); } catch (e) {}
  }
  /* sonda de depuración (banco): la geometría de la ley, viva */
  window.__r121sonda = function () {
    return {
      foto: !!(foto && foto.isConnected),
      marcado: !!(foto && foto.__r121),
      rest: rest ? { w: Math.round(rest.w), h: Math.round(rest.h) } : null,
      k: +kAnc.toFixed(3),
      scale: +scale.toFixed(3),
      /* v14.61 · el vestido vivo, a la vista del banco */
      ta: foto ? (foto.style.touchAction || '') : ''
    };
  };
  latido();
  setInterval(latido, 900);
  try {
    new MutationObserver(function () { try { latido(); } catch (e) {} })
        .observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
