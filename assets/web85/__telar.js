/* ════════════════════════════════════════════════════════════════
   FUEGO v10.0.0 «EL NAVEGANTE» · EL TELAR
   ────────────────────────────────────────────────────────────────
   La casa visual .85, VERBATIM, sobre el motor real .26/.13.

   El web .85 ya nació para vivir dentro de un shell nativo
   (fp-native, FuegoNative). Este telar cumple su contrato:

     · available · getApps · launch · camera · dial · openUrl
     · dndAccess · openDndAccess · dnd
     · LA SEMILLA: el estado del motor se siembra ANTES de que
       la app arranque (localStorage), con la nube de la Liga.
     · UI → MOTOR: cada persistencia viaja al motor (debounce).
     · MOTOR → UI: __FuegoEnginePush — la verdad rehidrata la casa.
     · LA PUERTA REAL: las dos llaves, verdad y toque del sistema.
     · Deep-links del sistema (__FuegoNav).
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__telar) return; // idempotente
  window.__telar = true;

  var BOOT = window.__FUEGO_BOOT__ || {};
  var K = 'fuego_preview_state_r39';
  var NUBE_KEY = 'fuego.nube.v3719';

  /* ── 0 · utilidades ─────────────────────────────────────────── */

  function lsGet(k) {
    try { return JSON.parse(window.localStorage.getItem(k) || 'null'); } catch (e) { return null; }
  }
  function lsSet(obj) {
    try { window.localStorage.setItem(K, JSON.stringify(obj)); } catch (e) {}
  }

  /* ── 0b · v14.38 · LA RACHA NACE APAGADA — una sola vez por
     instalación (sello en localStorage): el Director la quiere OFF
     por defecto. Quien la quiera, la enciende en AJUSTES · FUNCIONES
     y jamás se le vuelve a tocar. ─────────────────────────────── */
  try {
    if (!localStorage.getItem('fuego.v1438.racha')) {
      localStorage.setItem('fuego.v1438.racha', '1');
      var _rs = lsGet(K);
      if (_rs && _rs.showStreak !== false) {
        _rs.showStreak = false;
        lsSet(_rs);
      }
    }
  } catch (e) {}

  /* ── 1 · LA SEMILLA: el motor manda, antes del primer latido ── */

  try {
    var cur = lsGet(K) || {};
    var st = BOOT.state || {};
    /* v14.41 · LA FOTO NO SE PISA — la app guarda SU foto (data:URI,
       fresca del editor) en este mismo estado; la semilla del motor
       traía '/__photo' y cada arranque la pisaba: el img cambiaba de
       URL, re-decodificaba y PARPADEABA «hasta que ya se queda bien».
       Hoy la semilla sólo siembra la foto si la casa NO tiene ninguna
       (primera vez): la foto de la app es la verdad, el motor la
       respeta. */
    var __tieneFoto = false;
    try {
      __tieneFoto = cur.photoUrl !== undefined &&
          cur.photoUrl !== null;
    } catch (e) {}
    for (var k in st) {
      if (k === 'photoUrl' && __tieneFoto) continue;
      cur[k] = st[k];
    }
    // v14.32 · SIN IMAGEN PRE-PUESTA (orden del Director): quien
    // entra nuevo ve el marco vacío con el gesto minimalista de la
    // casa (la montaña y el sol a línea, como el fuente) y pone SU
    // foto en el tour o después. El stock, jamás impuesto.
    lsSet(cur);
    if (BOOT.nube && BOOT.nube.url) {
      try { window.localStorage.setItem(NUBE_KEY, JSON.stringify(BOOT.nube)); } catch (e) {}
    }
  } catch (e) {}

  /* ── 2 · EL CANAL: todo evento, al motor ────────────────────── */

  var CH = window.FuegoFlutter || null;
  function send(obj) {
    try {
      var s = JSON.stringify(obj);
      if (CH) CH.postMessage(s);
    } catch (e) {}
  }

  window.__FUEGO_DND__ = BOOT.dnd || '0';
  window.__FUEGO_PERMS__ = BOOT.perms || { overlay: '0', usage: '0' };

  /* ── v14.56 · EL RELOJ Y LA FECHA, DE VERDAD ──────────────────
     El SSR llevaba horneada una fecha fija («Jueves, 11 de
     septiembre · 23:14» — la denuncia del Director). El servidor
     sirve ahora marcadores neutros y EL TELAR planta la verdad
     del SISTEMA antes del primer paint — y la mantiene viva. */
  (function () {
    var DIAS = ['domingo', 'lunes', 'martes', 'miércoles', 'jueves',
                'viernes', 'sábado'];
    var MESES = ['enero', 'febrero', 'marzo', 'abril', 'mayo',
                 'junio', 'julio', 'agosto', 'septiembre',
                 'octubre', 'noviembre', 'diciembre'];
    function dos(n) { return (n < 10 ? '0' : '') + n; }
    function pintar() {
      try {
        var d = new Date();
        var hhmm = dos(d.getHours()) + ':' + dos(d.getMinutes());
        var fecha = DIAS[d.getDay()].charAt(0).toUpperCase() +
            DIAS[d.getDay()].slice(1) + ', ' + d.getDate() + ' de ' +
            MESES[d.getMonth()];
        var cls = document.querySelectorAll(
            '[data-telar="clock"]:not([data-telar-viva])');
        for (var i = 0; i < cls.length; i++) {
          if (cls[i].textContent !== hhmm) cls[i].textContent = hhmm;
        }
        var fs = document.querySelectorAll(
            '[data-telar="date"]:not([data-telar-viva])');
        for (var j = 0; j < fs.length; j++) {
          if (fs[j].textContent !== fecha) fs[j].textContent = fecha;
        }
        var st = document.querySelectorAll('.f-status span:first-child');
        for (var k = 0; k < st.length; k++) {
          if (st[k].textContent !== hhmm) st[k].textContent = hhmm;
        }
      } catch (e) {}
    }
    pintar();
    setInterval(pintar, 15000);
  })();

  /* ── 3 · FUEGO NATIVO: el contrato de la .85, cumplido ─────── */

  window.FuegoNative = {
    available: function () { return '1'; },
    // v14.58 · LA LISTA FRESCA — el motor actualiza
    // window.__fuegoAppsJson al detectar instalaciones y
    // desinstalaciones (el cajón renace y la lee); BOOT.apps
    // queda como semilla del arranque.
    getApps: function () {
      return window.__fuegoAppsJson || BOOT.apps || '[]';
    },
    // v14.32 · EL PEAJE DEL CUARTO INTENTO: la casa pide la
    // respiración del fuente (favorita enemiga, 0 pases).
    peaje: function (pkg) { send({ t: 'peaje', pkg: String(pkg || '') }); },
    launch: function (pkg) {
      var st = lsGet(K) || {};
      send({ t: 'launch', pkg: String(pkg), pass: st.passOpen || null });
      return '1';
    },
    camera: function () { send({ t: 'camera' }); return '1'; },
    dial: function () { send({ t: 'dial' }); return '1'; },
    // v13.8.0 «EL VUELO»: tocar el reloj de la home abre la app
    // de reloj DE VERDAD (el motor la encuentra y la abre).
    clock: function () { send({ t: 'clock' }); return '1'; },
    // v10.0.0 «EL NAVEGANTE»: la búsqueda del web .85 entrega su URL
    // (eV del canon: FuegoNative.openUrl) — el navegador de la casa
    // nace con destino y su puerta de dominios decide.
    openUrl: function (u) {
      send({ t: 'openUrl', url: String(u || '') });
      return '1';
    },
    dndAccess: function () { return window.__FUEGO_DND__ || '0'; },
    openDndAccess: function () { send({ t: 'openDnd' }); },
    dnd: function (v) {
      // v14.56 · EL ACCESO YA NO SE PISA — __FUEGO_DND__ es el
      // PERMISO (lo que dndAccess() responde); el COMANDO '0'/'1'
      // no puede hacer creer que el permiso desapareció (ese era
      // el origen del monje abriendo los ajustes del sistema).
      send({ t: 'dnd', v: String(v) });
      return v;
    },
    // v14.56 · EL PULSO DEL SILENCIO — la ley del monje pide la
    // verdad (permiso + filtro real); el motor responde al hook
    // __fuegoDndEstado de la casa.
    dndPulso: function () { send({ t: 'dndPulso' }); },
    // v14.47 · EL BLANCO Y NEGRO — 'off' | 'app' | 'global'. El
    // interruptor de AJUSTES · VISUAL habla por aquí; el motor
    // responde con __fuegoBn (la verdad persistida).
    // v14.48 · LA PUERTA DE ANDROID del blanco y negro.
    bnAbrirAjuste: function () { send({ t: 'bnAbrirAjuste' }); },
    // v14.63 · §4 EL ESCUDO DE RED — la puerta nativa del filtro de
    // dominios (todos los navegadores): Ajustes → El Escudo de Red.
    escudo: function () { send({ t: 'escudo' }); return '1'; },
    bn: function (m) {
      send({ t: 'bn', m: String(m || 'off') });
      return '1';
    },
    // ═══ v14.52 · LA HORA DEL MONJE (la ley r116 habla por aquí) ═══
    // La verdad del pago ANTES de celebrar (tabla nueva + tope/día).
    monkPago: function (mins) {
      send({ t: 'monkPago', mins: String(mins || 60) });
      return '1';
    },
    // El bloque se completó y el usuario vuelve al fuego: el pago
    // se RESERVA — el vuelo de la brasa lo cobra al aterrizar.
    monkDone: function (mins) {
      send({ t: 'monkDone', mins: String(mins || 60) });
      return '1';
    },
    // La rendición de los 60 segundos (castigo canónico del motor).
    monkRendicion: function () {
      send({ t: 'monkRendicion' });
      return '1';
    },
    // v17.6.0 · LA LEY DEL .monk — la vida REAL del voto (montó /
    // murió) llega al motor: el blanco y negro del launcher vive
    // SOLO mientras corre un bloque. La llave del bug del Director
    // (decir «no» al sheet del pase y salir ya no deja grises).
    monkVida: function (v) {
      send({ t: 'monkVida', v: String(v) });
      return '1';
    },
    // v17.6.0 · RETIRO EJECUTADO (v14.58 · P8 · TEMPORAL, tal como
    // estaba declarado): el par monkPagoSim/monkDoneSim muere junto
    // al botón flotante de r116 — la casa no enseña rastros de
    // desarrollo en la hora del monje.
    // ═══ v14.52 · LAS PUERTAS DEL SISTEMA (INFO y DESINSTALAR de
    // verdad — la denuncia del Director). El bundle llama con la
    // ETIQUETA de la app (favoritas y chips la conocen así) o con
    // el paquete (la hoja del cajón web): el puente resuelve.
    appDetails: function (q) {
      send({ t: 'appDetails', q: String(q || '') });
      return '1';
    },
    uninstall: function (q) {
      send({ t: 'uninstall', q: String(q || '') });
      return '1';
    }
  };

  /* ── v14.47 · EL EMPUJE DEL BLANCO Y NEGRO — el motor dice cómo
     vive la casa: 'app' viste la clase fuego-bn (la casa entera en
     grises, la ley CSS del r111); 'global' también la viste (el
     daltonizer pinta el resto del mundo); 'off' la desnuda. */
  window.__fuegoBn = function (modo, globalVivo) {
    try {
      var m = String(modo || 'off');
      localStorage.setItem('fuego.bn', m === 'off' ? '0' : '1');
      localStorage.setItem('fuego.bn.modo', m);
      localStorage.setItem('fuego.bn.global', globalVivo ? '1' : '0');
      document.documentElement.classList.toggle('fuego-bn', m !== 'off');
    } catch (e) {}
  };

  /* ── 3b · v14.26 · EL CAJÓN FRESCO Y HONESTO ──────────────────
     __fuegoApps(json): el motor empuja la lista de apps nueva
     (instalada/desinstalada una app) — se siembra en el BOOT vivo:
     el cajón la leerá la próxima vez que nazca. Sin recargar nada.
     __fuegoNoAbre(nombre): una app que NO abre se DICE — el viejo
     silencio (tocar y no pasar nada) era un misterio hostil. La
     casa habla su lengua: velo breve, sin bloquear, sin asustar. */
  window.__fuegoApps = function (json) {
    try {
      if (!json) return;
      BOOT.apps = String(json);
      window.__fuegoAppsJson = String(json);
      // v14.58 · la revisión que invalida el caché eU del bundle:
      // el cajón renace y VUELVE a leer (sin recargar la casa).
      window.__fuegoAppsRev = (window.__fuegoAppsRev || 0) + 1;
      __diag('apps', 'sembrada:' + (JSON.parse(String(json)) || []).length);
    } catch (e) {}
  };
  var __noAbreT = null;
  window.__fuegoNoAbre = function (nombre, motivo) {
    try {
      var viejo = document.getElementById('__fuego-noabre');
      if (viejo) viejo.remove();
      if (__noAbreT) { clearTimeout(__noAbreT); __noAbreT = null; }
      var d = document.createElement('div');
      d.id = '__fuego-noabre';
      d.setAttribute('role', 'status');
      d.style.cssText = 'position:fixed;left:50%;bottom:96px;transform:translateX(-50%);' +
        'z-index:2147483000;padding:10px 18px;border-radius:2px;pointer-events:none;' +
        'background:rgba(11,11,11,.92);border:1px solid rgba(255,209,102,.22);' +
        'color:#C9C2B4;font-family:Sora,Inter,system-ui,sans-serif;font-size:11px;' +
        'font-weight:300;letter-spacing:1.5px;white-space:nowrap;' +
        'transition:opacity .3s;opacity:0';
      // v14.65 · §8 · CADA TOQUE MUERTO, EXPLICADO — el velo breve
      // dice POR QUÉ (muro, hachazo, pase, no instalada, no responde):
      // jamás un silencio hostil.
      var __por = {
        'no-instalada': ' · YA NO ESTÁ',
        'no-arranca': ' · NO RESPONDE',
        'muro': ' · ESTÁ EN EL MURO',
        'hachazo': ' · HOY NO ABRE (HACHAZO)',
        'necesita-pase': ' · NECESITA UN PASE — TOCA DE NUEVO'
      };
      d.textContent = (String(nombre || 'LA APP').toUpperCase()) + ' NO ABRE' +
        (__por[motivo] || '');
      (document.body || document.documentElement).appendChild(d);
      requestAnimationFrame(function () { d.style.opacity = '1'; });
      __noAbreT = setTimeout(function () {
        try {
          d.style.opacity = '0';
          setTimeout(function () { try { d.remove(); } catch (e) {} }, 350);
        } catch (e) {}
      }, 2200);
    } catch (e) {}
  };

  /* ── 4 · UI → MOTOR: cada persistencia, al motor ───────────── */

  var _setItem = Storage.prototype.setItem;
  var syncT = null;
  var lastPass = null;

  Storage.prototype.setItem = function (k, v) {
    _setItem.call(this, k, v);
    if (k !== K) return;
    if (syncT) clearTimeout(syncT);
    syncT = setTimeout(function () {
      try {
        var st = lsGet(K);
        if (!st) return;
        var pass = st.passOpen || null;
        var born = (pass && !lastPass) ? pass : null;
        lastPass = pass;
        send({ t: 'sync', state: st, passBorn: born });
      } catch (e) {}
    }, 450);
  };

  /* ── 5 · MOTOR → UI: la verdad rehidrata la casa ────────────── */

  window.__FuegoEnginePush = function (json) {
    try {
      var snap = typeof json === 'string' ? JSON.parse(json) : json;
      if (!snap || !snap.ui) return;
      var cur = lsGet(K) || {};
      var ui = snap.ui;
      var changed = false;
      var changedFields = [];

      var campos = [
        'intensity', 'streakDays', 'passesLeft', 'passesTotal', 'passMinutes',
        'rankName', 'rankColor', 'nextRankName', 'nextRankColor',
        'monkUsed', 'socialPase', 'phrase', 'photoUrl', 'favApps',
        /* v14.57 · P10 — el aura de la Forja (o la propia del
           usuario, restaurada al caducar el regalo de 24 h). */
        'auraFenix',
        /* v14.58 · EL PUSH BLANCO DE LA VERDAD — las preferencias
           visuales del motor viajan con cada push: el store de
           React las absorbe y SU persistencia las lleva consigo.
           Así el localStorage compartido (casa ↔ carta flotante)
           JAMÁS resurrecta un valor caduco: la causa raíz de que
           el pase flotante «volviera a la versión antigua». */
        'flotanteFrase',       /* P1/P2 · con o sin frase */
        'recompensaModo',      /* P14 · clásica o cinematográfica */
        'desbloqueoVuelo',     /* P10 · arriba o tour (desde abajo) */
        'fotoZoom',            /* P5.4 · gestos de ampliación on/off */
        'forjaVista',          /* P9 · la Forja ya se descubrió */
        'notifVuelo'           /* v14.59 · el trayecto de la notificación */
      ];
      for (var i = 0; i < campos.length; i++) {
        var f = campos[i];
        if (ui[f] !== undefined && String(cur[f]) !== String(ui[f])) {
          cur[f] = ui[f]; changed = true; changedFields.push(f);
        }
      }

      /* v14.54 · EL ESPEJO DE VERDAD — objetos (se comparan como
         JSON: el merge de strings no distingue dos semanas). La
         casa guarda la última verdad para restaurarla al salir de
         una simulación. */
      var camposEspejo = ['mirrorWeek', 'espejoListo', 'espejoPermiso', 'espejoWeek'];
      for (var ce = 0; ce < camposEspejo.length; ce++) {
        var fe = camposEspejo[ce];
        if (ui[fe] !== undefined) {
          var jn = JSON.stringify(ui[fe]);
          if (JSON.stringify(cur[fe]) !== jn) {
            cur[fe] = ui[fe]; changed = true; changedFields.push(fe);
          }
          if (fe === 'mirrorWeek') {
            try { window.__espejoReal = jn; } catch (e2) {}
          }
        }
      }

      var curHas = !!(cur.passOpen && cur.passOpen.pkg);
      var engHas = !!(ui.passOpen && ui.passOpen.pkg);
      if (curHas !== engHas) {
        cur.passOpen = engHas ? ui.passOpen : null;
        changed = true; changedFields.push('passOpen');
      }

      if (snap.dnd !== undefined && window.__FUEGO_DND__ !== snap.dnd) {
        window.__FUEGO_DND__ = snap.dnd;
      }
      if (snap.perms) {
        window.__FUEGO_PERMS__ = snap.perms;
        pintarPuerta();
      }

      if (changed) {
        lsSet(cur);
        // v13.5 · LA CASA NO SE RECARGA EN PLENO VUELO + v14.26 ·
        // LA CASA QUE NO SE REINICIA: la verdad ya quedó sembrada
        // (lsSet); lo vivo se parchea EN VIVO y sólo lo estructural
        // espera a que la casa respire (la revelación serena).
        __asimilar(ui, changedFields);
      }
    } catch (e) {}
  };

  /* ── v14.26 · LA CASA QUE NO SE REINICIA ─────────────────────
     La vieja «revelación serena» recargaba TODA la casa
     (location.reload) con cada verdad del motor que cambiara un
     campo: el «reinicio espontáneo a Home» que el Director vio
     (letras de la fecha re-animadas, indicador a cero, cajón
     muerto a los 30 s). Hoy los campos VIVOS de la home se
     parchean EN VIVO, en su DOM, sin recargar nada — el mismo
     arte del reloj (r86) y del devFire, ya probado en la casa.
     Sólo los cambios ESTRUCTURALES (favoritas, pase abierto,
     pases) conservan la revelación serena de siempre.

     v14.40 · LA CASA QUE NO PARPADEA — el Director cazó el
     parpadeo del número («50 → parpadeo → negro → 50»): la
     revelación serena RECARGABA la casa entera por cualquier
     campo no parchable (passesLeft, monkUsed, rankName…), aunque
     ese campo NI VIVIERA en la home. La recarga = pantalla en
     negro + la home re-naciendo con sus animaciones = el pop de
     LAS CUATRO, el parpadeo del 50 y el lag de los fuegos. Hoy
     TODO lo que no cambia la ESTRUCTURA de la home sólo se
     SIEMBRA (lsSet — las sub-pantallas lo leen al nacer): la
     serena queda reservada a passOpen (la puerta del pase) y
     favApps (el dock), que SÍ rehacen la home de verdad — y
     NUNCA mientras un vuelo/ritual vive (__fuegoVueloVivo). */
  var __PARCHABLES = ['intensity', 'streakDays', 'phrase', 'photoUrl',
    'passesLeft', 'passesTotal', 'passMinutes', 'monkUsed',
    'socialPase', 'rankName', 'rankColor', 'nextRankName',
    'nextRankColor'];
  /* v14.40 · los que de verdad rehacen la home (recarga serena):
     la puerta del pase abierta/cerrada y las cuatro del dock. */
  /* v15.9.1 · LA CASA QUE NO RENACE — orden del Director: «que
     siempre estén fijas y calculadas de antemano». El reload
     sereno de passOpen/favApps RECARGABA la casa entera al volver
     de una app (el pase cierra → cambio estructural → reload → la
     home re-nace con sus animaciones: «los elementos se mueven
     cada vez que vuelves a la homescreen»). Hoy NADA es
     estructural: la semilla queda escrita (lsSet) y la home la
     absorbe en su store al re-montar; el push parchea lo vivo.
     __revelar() queda vivo como función (red de seguridad) pero
     sin disparadores: la casa jamás se recarga sola. */
  var __ESTRUCTURALES = [];

  function __n(n) { return (n == null || isNaN(n)) ? 0 : Math.max(0, Math.min(100, Math.round(Number(n)))); }

  /// El parcheo en vivo: la verdad del motor, DIRECTA al DOM de la
  /// home. Si la home no está en el DOM (otra pantalla viva), el
  /// parche calla — el estado ya quedó sembrado (lsSet) y la home
  /// lo leerá al volver a nacer.
  function __parchear(ui) {
    var toco = [];
    try {
      /* EL FUEGO: el número, su color y su aura — la misma ley de
         la casa (FUEGO_FLAMA.colorNumero: color, glow y soft). */
      if (ui.intensity !== undefined) {
        var el = document.querySelector('[data-telar="num"] .n');
        if (el) {
          var v = __n(ui.intensity);
          el.textContent = String(v);
          try { el.setAttribute('data-n', String(v)); } catch (e) {}
          try {
            var F = window.FUEGO_FLAMA;
            var st = lsGet(K) || {};
            var c = F && F.colorNumero(v, st.colorLaw || 'zip', st.auraFenix || null);
            if (c && c.color) {
              el.style.color = c.color;
              el.style.textShadow = '0 0 12px ' + (c.glow || '') + ', 0 0 24px ' + (c.soft || '');
            }
          } catch (e) {}
          /* v14.47 · LA LLAMA TAMBIÉN SE ENTERA — la llama de la
             home vive en el estado de React (se hidrata UNA vez al
             nacer): parchear el DOM del número la dejaba vieja para
             siempre («se suma y no cambia el fuego»). El canal
             'fuegoreal' (una tecla sintética dentro del React tree)
             siembra la intensidad REAL en el estado: la llama
             EVOLUCIONA con cada suma, al instante. */
          try {
            if (window.__fuegoVueloVivo) {
              /* v14.62 · §G EL RELEVO DEL STORE — LA CAUSA RAÍZ del
                 «el amanecer suma pero la llama sigue con el 50»:
                 cuando la verdad del motor llegaba EN PLENO VUELO,
                 el DOM se parcheaba (el número decía 70) pero el
                 STORE de React quedaba a la espera (el rodillo
                 manda) — y como el push siguiente ya encontraba la
                 semilla al día, NADIE volvía a empujar: al
                 re-montarse la home (cajón, navegación) el store
                 viejo RESUCITABA el 50. Hoy el valor pendiente
                 viaja con la bandera y se entrega EN CUANTO el
                 vuelo muere (abajo, el vigía del relevo). */
              window.__fuegoSetRealPend = v;
            } else {
              window.__fuegoSetReal = v;
              var ancla = document.querySelector('.home-wrap') ||
                  document.querySelector('.fp-stage') || document.body;
              ancla.dispatchEvent(new KeyboardEvent('keydown',
                  { key: 'fuegoreal', bubbles: true, cancelable: true }));
            }
          } catch (e) {}
          toco.push('intensity');
        }
      }
      /* LA RACHA: los días de consistencia bajo la foto. */
      if (ui.streakDays !== undefined) {
        var sk = document.querySelector('.anchor-streak');
        if (sk) {
          var d = Math.max(0, Math.round(Number(ui.streakDays) || 0));
          sk.textContent = d + (d === 1 ? ' día de consistencia' : ' días de consistencia');
          toco.push('streakDays');
        }
      }
      /* LA FRASE: el alma de la casa, en su sitio. */
      if (ui.phrase !== undefined && String(ui.phrase || '')) {
        var fr = document.querySelector('.anchor-phrase');
        if (fr) { fr.textContent = String(ui.phrase); toco.push('phrase'); }
      }
      /* LA FOTO: la semilla del encuadre (la ley del margen r102
         la corrige a su ritmo, como siempre). */
      if (ui.photoUrl !== undefined && String(ui.photoUrl || '')) {
        /* v14.47 · LA FOTO DE LA CASA MANDA — si la app ya guardó SU
           foto (data:URI, pre-decodificada), el push del motor NO la
           pisa: '/__photo' viaja sin caché (no-store) y cada pisada
           era una re-descarga + re-decode = EL PARPADEO que el
           Director veía al poner la foto. El motor sólo siembra la
           foto cuando la casa NO tiene ninguna. Y jamás se asigna un
           src que ya vive (otra fuente de re-decode). */
        var yaTiene = false;
        try {
          var fst = lsGet(K) || {};
          yaTiene = !!(fst.photoUrl &&
              /^data:image/.test(String(fst.photoUrl)));
        } catch (e) {}
        var im = document.querySelector('.anchor-photo img, .anchor-mat img');
        if (im && !yaTiene) {
          var nuevaSrc = String(ui.photoUrl);
          if ((im.getAttribute('src') || '') !== nuevaSrc) {
            im.src = nuevaSrc;
            toco.push('photoUrl');
          }
        }
      }
    } catch (e) {}
    return toco;
  }

  /* ── v14.41 · EL NÚMERO QUE NO REGRESA ───────────────────────
     La tienda React del bundle hidrata SU estado UNA sola vez (al
     nacer la app); el parche en vivo pinta el DOM, pero al re-montar
     la home (navegación del tour, vuelta de ceremonia o de LAS
     CUATRO) el número re-nacía con la verdad VIEJA — el 50 que
     bajaba a 45 «después». Este vigía compara el número del DOM con
     la semilla (la verdad del motor, escrita por el push) y la
     re-afirma ANTES del paint (MutationObserver corre en microtask:
     la regresión muere sin verse jamás). En ceremonia
     (__fuegoVueloVivo) el vigía calla: el rodillo manda. */
  var __numGuardia = 0;
  /* v15.0.0 · LA SEMILLA CACHEADA — el guardián del número corría
     con CADA mutación del DOM (rAF-gated) y cada 2 s, y en cada
     pasada parseaba la semilla COMPLETA de localStorage (JSON.parse
     por frame en la tormenta de observadores de la casa). Ahora la
     semilla se parsea SOLO cuando el texto crudo cambia: el guardián
     pasa a costar una comparación de strings. */
  var __semCacheRaw = null, __semCacheObj = null;
  function __semillaViva() {
    try {
      var raw = null;
      try { raw = window.localStorage.getItem(K); } catch (e2) {}
      if (raw === __semCacheRaw) return __semCacheObj;
      __semCacheRaw = raw;
      try { __semCacheObj = raw ? JSON.parse(raw) : {}; }
      catch (e3) { __semCacheObj = {}; }
      return __semCacheObj;
    } catch (e) { return {}; }
  }
  function __afirmarNum() {
    try {
      if (window.__fuegoVueloVivo) return;
      var el = document.querySelector('[data-telar="num"] .n');
      if (!el) return;
      var st = __semillaViva();
      var v = __n(st.intensity);
      var actual = parseInt(el.getAttribute('data-n') ||
          (el.textContent || '').trim(), 10);
      if (isNaN(actual) || actual === v) return;
      el.textContent = String(v);
      el.setAttribute('data-n', String(v));
      try {
        var F = window.FUEGO_FLAMA;
        var c = F && F.colorNumero(v, st.colorLaw || 'zip', st.auraFenix || null);
        if (c && c.color) {
          el.style.color = c.color;
          el.style.textShadow = '0 0 12px ' + (c.glow || '') +
              ', 0 0 24px ' + (c.soft || '');
        }
      } catch (e) {}
      /* v14.51 · LA LLAMA TAMBIÉN DESPIERTA — el estado de React
         quedó viejo (la recarga serena no llegó o murió a mitad de
         espera): el número ya dice la verdad del motor pero la
         LLAMA siguió en su nivel antiguo («pone 71 y se representa
         el fuego del 30», denuncia del Director). El canal
         'fuegoreal' siembra la intensidad REAL en el estado de
         React: la llama EVOLUCIONA (color, majestad, escala
         0,78→1,08) al instante, sin recargar la casa. */
      try {
        window.__fuegoSetReal = v;
        var ancla = document.querySelector('.home-wrap') ||
            document.querySelector('.fp-stage') || document.body;
        ancla.dispatchEvent(new KeyboardEvent('keydown',
            { key: 'fuegoreal', bubbles: true, cancelable: true }));
      } catch (e) {}
      __diag('guard-num', actual + '→' + v);
    } catch (e) {}
  }
  (function () {
    try {
      var ojo = new MutationObserver(function () {
        /* una sola afirmación por frame: el guardián no cuesta nada */
        if (__numGuardia) return;
        __numGuardia = 1;
        (window.requestAnimationFrame || function (f) { setTimeout(f, 16); })
            .call(window, function () { __numGuardia = 0; __afirmarNum(); });
      });
      /* childList + characterData (NADA de attributes: las clases de
         las animaciones viven ahí y el ojo no paga su fiesta). */
      ojo.observe(document.body, { childList: true, subtree: true,
        characterData: true });
    } catch (e) {}
    /* y el latido del guardián: la semilla se re-afirma también al
       volver a ver la casa (visibilitychange) y cada 2 s — barato. */
    document.addEventListener('visibilitychange', function () {
      if (document.visibilityState === 'visible') __afirmarNum();
    });
    setInterval(function () { try { __afirmarNum(); } catch (e) {} }, 2000);
  })();

  /* ── v13.5 · LA REVELACIÓN SERENA (sólo cambios estructurales) ──
     La verdad del motor se siembra SIEMPRE al instante (lsSet);
     la recarga que la hace visible se espera a que la casa no esté
     en pleno vuelo: cajón abierto, búsqueda viva o input con foco
     = espera. La casa INVISIBLE (Liga en pantalla, pantalla apagada)
     jamás se recarga a la fuerza: la recarga cae al volver a verse.
     Máx. 30 s VISIBLES (33 intentos de 0,9 s). */
  var __revelarTries = 0;
  function __casaOcupada() {
    try {
      if (document.querySelector('.qs2') || document.querySelector('.dr2')) return true;
      var a = document.activeElement;
      if (a && (a.tagName === 'INPUT' || a.tagName === 'TEXTAREA')) return true;
      if (document.querySelector('.home-wrap.flying')) return true;
      /* v14.40 · EL VUELO ES SAGRADO — el rodillo del proxy o el
         ritual del amanecer viven: la casa JAMÁS se recarga a
         media ceremonia (el número rodando no puede morir en
         negro). El motor nativo enciende esta bandera mientras
         esconde el «.n» (el relevo invisible). */
      if (window.__fuegoVueloVivo) return true;
      /* v14.40 · LA CASA SIN FOTO EDITÁNDOSE — el editor (ENCUADRE/
         FOTO/LAS CUATRO) también es una ceremonia: no se recarga
         debajo del dedo que recorta. */
      if (document.querySelector('.pe-body, .fe-dialog')) return true;
    } catch (e) {}
    return false;
  }
  function __revelar() {
    /* v15.0.0 · LA SERENA INVISIBLE: si la casa está OCULTA (el
       usuario vive dentro de la enemiga con su pase), la
       revelación corre YA, fuera de la vista — la recarga entera
       (51 scripts + hidratación + velo r105) se paga mientras
       nadie mira, y al volver a casa la verdad ya está vestida.
       La vieja espera (1,5 s con el documento oculto) recargaba
       JUSTO AL VOLVER: la casa vieja un instante, velo, y a
       re-nacer — «lenta y tosca», la denuncia. */
    if (document.hidden) { __diag('reload', 'serena-oculta'); try { location.reload(); } catch (e) {} return; }
    if (!__casaOcupada()) { __diag('reload', 'serena'); try { location.reload(); } catch (e) {} return; }
    if (__revelarTries++ > 33) { __diag('reload', 'serena-forzada'); try { location.reload(); } catch (e) {} return; }
    setTimeout(__revelar, 900);
  }

  /// v14.26 · LA ASIMILACIÓN — cada verdad del motor se reparte:
  /// lo vivo se parchea YA; lo estructural pide la serena.
  /// v14.40 · Y el resto (rango, pases, monje…) sólo se SIEMBRA:
  /// la casa ya no se recarga a lo tonto (adiós parpadeo).
  function __asimilar(ui, fields) {
    var vivos = [], estructurales = [], semilla = [];
    for (var i = 0; i < fields.length; i++) {
      var f = fields[i];
      if (__ESTRUCTURALES.indexOf(f) >= 0) estructurales.push(f);
      else if (__PARCHABLES.indexOf(f) >= 0) vivos.push(f);
      else semilla.push(f);
    }
    if (vivos.length) {
      var toco = __parchear(ui);
      __diag('push', vivos.join(',') + '→' + (toco.length ? 'patch:' + toco.join(',') : 'semilla'));
    }
    if (semilla.length) {
      /* la verdad ya quedó escrita en el disco (lsSet): las
         pantallas que la necesiten la leerán al nacer. Sin recarga. */
      __diag('push', semilla.join(',') + '→semilla');
    }
    if (estructurales.length) {
      /* v14.40 · LA RELOAD SÓLO CON LA HOME VIVA — el dock (favApps)
         y la puerta (passOpen) sólo rehacen la home si la home ESTÁ
         montada delante del Director. Si está en un editor (LAS
         CUATRO) o cualquier sub-pantalla, la home ya está desmontada:
         la semilla (lsSet) basta — al volver, la home nace con la
         verdad nueva y NI UN parpadeo (adiós el pop de LAS CUATRO). */
      var homeViva = false;
      try { homeViva = !!document.querySelector('.home-wrap'); } catch (e) {}
      if (!homeViva) {
        __diag('push', estructurales.join(',') + '→semilla(home fuera)');
      } else {
        __diag('push', estructurales.join(',') + '→serena');
        __revelar();
      }
    }
  }

  /// v14.26 · EL DIAGNÓSTICO TEMPORAL — cada verdad y su destino
  /// viajan al motor (anillo persistido en el lado Dart): si la
  /// casa volviera a reiniciarse sola, el porqué queda escrito.
  function __diag(k, v) {
    try { send({ t: 'diag', k: k, v: String(v).slice(0, 120), at: Date.now() }); } catch (e) {}
  }

  /* v14.62 · §G EL VIGÍA DEL RELEVO — cada 400 ms mira si hay una
     verdad pendiente (un push que llegó en pleno vuelo) y el vuelo
     ya murió: la entrega al store de React con SU tecla (la misma
     'fuegoreal' de siempre) y la retira. Barato, idempotente y a
     prueba de cualquier carrera: el número de la esquina JAMÁS
     vuelve atrás tras cobrar. */
  setInterval(function () {
    try {
      if (window.__fuegoSetRealPend != null && !window.__fuegoVueloVivo) {
        var vPend = window.__fuegoSetRealPend;
        window.__fuegoSetRealPend = null;
        window.__fuegoSetReal = vPend;
        var ancla = document.querySelector('.home-wrap') ||
            document.querySelector('.fp-stage') || document.body;
        ancla.dispatchEvent(new KeyboardEvent('keydown',
            { key: 'fuegoreal', bubbles: true, cancelable: true }));
      }
    } catch (e) {}
  }, 400);

  /* ── 6 · LA PUERTA REAL: las dos llaves ────────────────────── */

  function pintarPuerta() {
    var cards = document.querySelectorAll('.key-card');
    if (!cards.length) return;
    var p = window.__FUEGO_PERMS__ || {};
    var granted = [p.overlay === '1', p.usage === '1'];
    cards.forEach(function (card, i) {
      if (i > 1) return;
      if (granted[i]) {
        card.classList.remove('pending');
        card.classList.add('granted');
        var stEl = card.querySelector('.key-state');
        if (stEl) {
          stEl.classList.remove('pending');
          stEl.classList.add('granted');
        }
      }
    });
  }

  function wiringPuerta() {
    var cards = document.querySelectorAll('.key-card');
    cards.forEach(function (card, i) {
      if (card.__telar) return;
      card.__telar = true;
      card.addEventListener('click', function () {
        if (i === 0) send({ t: 'perm', kind: 'overlay' });
        else if (i === 1) send({ t: 'perm', kind: 'usage' });
      }, true);
    });
  }

  /* ── 6b · v14.54 · EL SIMULADOR DEL ESPEJO (taller) ────────────
     El botón del taller pide ver la película SIN esperar una
     semana: se siembran datos de PRUEBA en el estado de la casa
     (sessionStorage 'espejo.sim' — NADA viaja al motor ni
     sobrevive a la salida) y se abre la puerta. Al salir de la
     vista, la verdad del motor se restaura desde __espejoReal. */
  window.__fuegoEspejoSim = function (datos) {
    try {
      var cur = lsGet(K) || {};
      cur.mirrorWeek = datos && datos.mirrorWeek ? datos.mirrorWeek : {
        paseMin: 812, normalMin: 355, monkMin: 115, nightsKept: 6
      };
      cur.espejoListo = true;
      cur.espejoPermiso = true;
      cur.espejoWeek = 'SIMULACIÓN';
      lsSet(cur);
      try { sessionStorage.setItem('espejo.sim', '1'); } catch (e) {}
      window.__fuegoEspejoRestaurarPendiente = true;
      return window.__FuegoNav('espejo');
    } catch (e) { return null; }
  };

  /* La salida de la simulación: la verdad del motor vuelve a su
     sitio (la llama del espejo apunta a la semana REAL otra vez). */
  window.__fuegoEspejoRestaurar = function () {
    try {
      if (!window.__fuegoEspejoRestaurarPendiente) return;
      window.__fuegoEspejoRestaurarPendiente = false;
      try { sessionStorage.removeItem('espejo.sim'); } catch (e) {}
      var real = null;
      try { real = window.__espejoReal ? JSON.parse(window.__espejoReal) : null; } catch (e) {}
      var cur = lsGet(K) || {};
      if (real) { cur.mirrorWeek = real; }
      else { delete cur.mirrorWeek; }
      cur.espejoWeek = real ? 'LA SEMANA REAL' : '';
      lsSet(cur);
    } catch (e) {}
  };

  /* ── 7 · Deep-links del sistema (atajos) ───────────────────── */

  window.__FuegoNav = function (dest) {
    try {
      var mapa = {
        monk: 'Modo Monje', liga: 'La Liga', league: 'La Liga',
        muro: 'El Muro', passes: 'Pases mindful', pases: 'Pases mindful',
        peaje: 'Peaje · respiración', settings: 'Ajustes', ajustes: 'Ajustes',
        /* v14.38 · el tour de la casa abre el editor de LAS CUATRO
           con la misma puerta de los deep-links. */
        favEditor: 'Las cuatro', cuatro: 'Las cuatro',
        /* v14.43 · LA PUERTA DE LA GOTA — el simulador de la
           notificación del fuego vuelve a la home por aquí (la
           doble puerta: primero el mapa, luego el botón del
           panel como respaldo). */
        home: 'Home', casa: 'Home',
        /* v14.54 · EL ESPEJO DE VERDAD — la película del foco se
           abre por su puerta (el botón de LA SEMANA y el taller). */
        espejo: 'El Espejo de la Semana', espejoSemana: 'El Espejo de la Semana'
      };
      var want = mapa[dest];
      if (!want) return;
      var items = Array.prototype.slice.call(document.querySelectorAll('.fp-panel button, .fp-item'));
      for (var i = 0; i < items.length; i++) {
        var t = (items[i].textContent || '').trim();
        if (t === want || t.indexOf(want) === 0) {
          items[i].click();
          return;
        }
      }
    } catch (e) {}
  };

  /* ── v14.64 · LA PUERTA DEL CAJÓN (la orden del Director: con 0
     pases, la carta guía al cajón — y puede LLEVARTE). El cajón
     nace del mismo gesto de siempre de la home (desliza a la
     derecha): aquí ese viaje se inyecta con punteros sintéticos
     SOBRE EL RAÍZ REAL de la home (.f-safe · touch-action none),
     con la misma ley del reconocedor (delta > 60 px, horizontal
     dominante ×1,5). Espera a que la home respire (hasta 2 s) —
     si la casa amanece en otra vista, el usuario ya está en casa
     y el cajón queda a un gesto. */
  window.__FuegoAbrirCajon = function () {
    var tries = 0;
    function swipe() {
      try {
        var home = document.querySelector('.home-wrap');
        var el = document.querySelector('.f-safe');
        if (!el || !home || home.offsetHeight < 100) {
          if (tries++ < 8) return setTimeout(swipe, 250);
          return 'no';
        }
        var r = el.getBoundingClientRect();
        if (r.width < 80 || r.height < 80) {
          if (tries++ < 8) return setTimeout(swipe, 250);
          return 'no';
        }
        var y = Math.max(60, Math.min(r.height - 60, r.height * 0.55));
        var x0 = Math.max(30, r.width * 0.22);
        var x1 = Math.min(r.width - 30, x0 + Math.max(130, r.width * 0.5));
        var base = { bubbles: true, cancelable: true, pointerId: 7,
                     isPrimary: true, pointerType: 'touch',
                     width: 1, height: 1, pressure: 0.5 };
        el.dispatchEvent(new PointerEvent('pointerdown',
          Object.assign({ clientX: x0, clientY: y }, base)));
        setTimeout(function () {
          el.dispatchEvent(new PointerEvent('pointerup',
            Object.assign({ clientX: x1, clientY: y + 2 }, base)));
        }, 70);
        return 'ok';
      } catch (e) { return 'no'; }
    }
    return swipe();
  };

  /* ── 8 · El back del sistema: la casa decide ───────────────── */

  window.__fuegoCanBack = function () {
    try {
      var home = document.querySelector('.home-wrap');
      if (home && home.offsetHeight > 100) return 'home';
      return 'back';
    } catch (e) { return 'back'; }
  };

  window.__fuegoGoHome = function () {
    try {
      var items = Array.prototype.slice.call(document.querySelectorAll('.fp-panel button, .fp-item'));
      for (var i = 0; i < items.length; i++) {
        if ((items[i].textContent || '').trim() === 'Home') {
          items[i].click();
          return 'ok';
        }
      }
    } catch (e) {}
    return 'no';
  };

  /* ── v14.33 · EL OÍDO DEL VOLVER ─────────────────────────────
     La conexión neuronal que pidió el Director: «se da volver al
     fuego en los pases, en los pases flotantes para que refuerce la
     conexión neuronal y así se acostumbre no usar el pase, pero que
     no sea farmeo». Dos oídos:
     · LA HOJA: cualquier botón «VOLVER AL FUEGO» de la casa (la hoja
       de dosis y sus puertas) — delegación de click en captura.
     · LA CARTA: la bandera que la carta flotante sembró en el
       localStorage compartido (su VOLVER vive en el nativo; la casa
       la cobra al despertar).
     El MOTOR decide (tope 3/día) y su vuelo nace con la casa. */
  (function(){
    var ultimoClick = 0;
    document.addEventListener('click', function(ev){
      try{
        /* v17.7.2 · EL PREMIO ES DEL USUARIO, NO DE LA CASA — un
           click PROGRAMÁTICO (isTrusted===false — p.ej. la salida
           automática de la hoja de r128 tras conceder el pase) NO
           dispara la ruleta del alma ni el vuelo: la ruleta premia
           una DECISIÓN del usuario, y la salida automática de una
           hoja ya pagada no es una decisión. */
        if (ev && ev.isTrusted === false) return;
        var t = ev.target;
        var btn = t && t.closest ? t.closest('button, .f-pressable, [role="button"]') : null;
        if(!btn) return;
        var txt = (btn.textContent || '').trim();
        /* v14.40 · EL CANCELAR TAMBIÉN ES VOLVER — orden del
           Director: la suma variable de puntos al pulsar VOLVER
           (pase flotante) y al pulsar CANCELAR (pase normal).
           Cancelar la puerta sin gastar el pase ES la decisión
           más difícil: la misma ruleta del alma la premia. */
        if(txt === 'CANCELAR'){
          /* v14.41 · LA LEY DEL CANCELAR, CAZADA — el DOM real de la
             hoja no tiene ningún contenedor «.passes»: el botón ES
             «.passes-cancel» (y su hermano del ritual, «.pa-cancel»).
             El oído de la v14.40 buscaba un padre inexistente y el
             CANCELAR JAMÁS disparó la ruleta ni el vuelo. Hoy se
             escucha el botón de verdad (closest también se mira a sí
             mismo) — cancelar el pase ES un VOLVER. */
          if(!btn.closest('.passes-cancel, .pa-cancel')) return;
          var ahora = Date.now();
          if(ahora - ultimoClick < 1200) return;
          ultimoClick = ahora;
          send({ t: 'volverFuego', fuente: 'pase-cancelado' });
          return;
        }
        if(txt.indexOf('VOLVER AL FUEGO') < 0) return;
        var ahora2 = Date.now();
        if(ahora2 - ultimoClick < 1200) return;
        ultimoClick = ahora2;
        send({ t: 'volverFuego', fuente: 'hoja' });
      }catch(e){}
    }, true);
  })();
  /* v14.41 · LA CARTA YA COBRA POR VÍA NATIVA — la vieja bandera
     localStorage (fuego.volver.carta) dependía de un wrap de
     FuegoFlotante.resolve inyectado ANTES de que el bundle definiera
     el objeto: el wrap jamás ocurría y el VOLVER de la carta moría
     en silencio. Hoy la carta encola su VOLVER en FireState (como
     las concesiones) y el puente lo drena al despertar. Esta oída
     JS de la carta se retira — el oído de LA HOJA sigue vivo. */

  /* ── 9 · El latido: lo vivo, en cada vuelta ────────────────── */

  var veces = 0;
  function latido() {
    veces++;
    pintarPuerta();
    wiringPuerta();
    if (veces === 1) {
      // El motor sabe que la casa respira: estado fresco, por favor.
      send({ t: 'boot' });
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', function () {
      setTimeout(latido, 350);
      setTimeout(latido, 1400);
    });
  } else {
    setTimeout(latido, 350);
    setTimeout(latido, 1400);
  }
  setInterval(latido, 5000);

  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'visible') {
      latido();
      send({ t: 'resume' });
    }
  });
})();

/* ════════════════════════════════════════════════════════════════
   FUEGO v17.5.0 · P2 · LA BOTONERA HONESTA
   ────────────────────────────────────────────────────────────────
   Tres botones del bundle compilado (r85.js, congelado byte a byte
   desde v17.1.0) nacieron sin pulso — sin onClick alguno:
     · MÁS TARDE  (la carta de la racha: «el día limpio siguiente
       también la recoge») — debe retirar la carta.
     · CERRAR     (el peaje del enemigo: «CIERRA AHORA · LA RACHA
       VIVE») — debe bajar el peaje.
     · COMPARTIR  (el resumen de la semana) — debe llevar tu verdad
       al sistema (puente de siempre → ACTION_SEND).
   El telar les da comportamiento REAL desde FUERA, sin tocar el
   bundle: delegación de eventos en fase de captura (los botones
   renacen con cada render de React; el listener vive UNA vez).
   Guardas triples: texto exacto + clase exacta — ningún otro
   COMPARTIR del canon se toca.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__botonera) return; // idempotente
  window.__botonera = true;

  function alPuente(msg) {
    try {
      if (window.FuegoFlutter && window.FuegoFlutter.postMessage) {
        window.FuegoFlutter.postMessage(JSON.stringify(msg));
        return true;
      }
    } catch (e) {}
    return false;
  }

  function retirarFicha(btn) {
    try {
      var ficha = btn.closest('.f-safe');
      if (ficha) { ficha.style.display = 'none'; return true; }
    } catch (e) {}
    return false;
  }

  function relatoDeSemana() {
    try {
      var casi = document.querySelector('.week-casi-pips');
      if (casi) {
        var ar = (casi.getAttribute('aria-label') || '').trim();
        if (ar) {
          return 'Mi semana en Dopamine Detox Phone (FUEGO): ' +
            ar.charAt(0).toLowerCase() + ar.slice(1) +
            '. — un launcher honesto, 100% local, sin anuncios.';
        }
      }
    } catch (e) {}
    return null; // el respaldo fijo del puente
  }

  document.addEventListener('click', function (ev) {
    var b = ev.target && ev.target.closest ? ev.target.closest('button') : null;
    if (!b) return;
    var txt = (b.textContent || '').trim();
    if (txt === 'MÁS TARDE' && b.classList.contains('f-text-btn')) {
      ev.preventDefault(); ev.stopPropagation();
      if (retirarFicha(b)) {
        try { navigator.vibrate && navigator.vibrate(8); } catch (e) {}
      }
      return;
    }
    if (txt === 'CERRAR' && b.classList.contains('f-outline-btn')) {
      ev.preventDefault(); ev.stopPropagation();
      if (retirarFicha(b)) {
        try { navigator.vibrate && navigator.vibrate(8); } catch (e) {}
      }
      return;
    }
    if (txt === 'COMPARTIR' && b.classList.contains('week-share')) {
      ev.preventDefault(); ev.stopPropagation();
      try { navigator.vibrate && navigator.vibrate(12); } catch (e) {}
      var relato = relatoDeSemana();
      alPuente(relato ? { t: 'share', texto: relato } : { t: 'share' });
      return;
    }
  }, true); // captura: por delante de React
})();
