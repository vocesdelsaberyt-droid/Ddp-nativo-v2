/* ════════════════════════════════════════════════════════════════
   FUEGO R103 · EL PRECIO DE VERDAD — LA CARTA — v14.21.0
   ────────────────────────────────────────────────────────────────
   La carta de la v14.13, intacta en su rito (el contrato nativo
   manda: cardData · push · resolve · reportHeight · setVelo).
   Esta ley solo cambia la conversación, con dos órdenes del
   Director:

     · LOS FUEGOS QUE QUEDAN: el glifo gris junto a cada coste
       MUERE. En su lugar, LA LLAMA DE VERDAD de la home
       (flama.js — el mismo motor, nítido) viva al nivel exacto
       que le quedaría al usuario: su fuego actual menos la
       dosis. Y la línea FUEGO de la carta estrena la llama viva
       y el número con la LEY DE COLOR de la home — el «antes»
       que hace legible cada «después».
     · LA FILA DEL ORO: la fila premium medio muerta (TU MEDIDA ·
       PREMIUM, inerte) se retira. En su lugar, TU MEDIDA entre
       los pases — dorada, respirando, con la medalla y la
       píldora «7 DÍAS GRATIS». Tocarla: el rito de la corona
       (el pitch en tres actos + la hoja de Google Play + la
       corona), el momento de máxima conversión. Con premium
       activo se retira sola: el dial real manda.

   VOLVER en todo estado. Sin frases, sin siluetas, sin glifos
   grises. Cero bucles por frame: el vigía de siempre.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__cartaVerdad) return; // idempotente
  window.__cartaVerdad = 1;

  /* ── 0 · la piel ──────────────────────────────────────────── */
  var css = document.createElement('style');
  css.id = 'r103-carta-style';
  css.textContent = [
    '@keyframes fl-fade-in{from{opacity:0;transform:translateY(7px)}to{opacity:1;transform:translateY(0)}}',
    '@keyframes r103-oro-aliento{0%,100%{opacity:.45}50%{opacity:1}}',
    '@keyframes r103-oro-brillo{0%,55%,100%{left:-60%}80%{left:120%}}',

    /* la llama que se paga (su sustituto del glifo) */
    '.fl-vida{display:inline-flex;align-items:flex-end;justify-content:center;flex:none}',
    '.fl-casa .fl-fire .fl-vida{width:20px;height:27px;margin-right:2px}',
    '.fl-row .cur .fl-vida{width:22px;height:30px;margin-right:2px}',
    '.fl-picker-cost .fl-vida{width:22px;height:30px;margin-right:1px}',

    /* LA FILA DEL ORO — TU MEDIDA entre los pases, dorada */
    '.fl-oro{position:relative;overflow:hidden;width:100%;display:flex;align-items:center;gap:11px;padding:12px 13px;border-radius:13px;border:.5px solid rgba(255,209,102,.36);background:rgba(255,209,102,.05);text-align:left;cursor:pointer;animation:.3s fl-fade-in}',
    '.fl-oro:after{content:"";position:absolute;inset:0;border-radius:13px;background:radial-gradient(75% 130% at 50% -30%,rgba(255,209,102,.16),rgba(255,209,102,0) 62%);animation:r103-oro-aliento 3.4s ease-in-out infinite;pointer-events:none}',
    '.fl-oro:active{transform:scale(.985)}',
    '.fl-oro-med{flex:none;color:var(--gold,#ffd166);display:flex;filter:drop-shadow(0 0 6px rgba(255,209,102,.45));animation:r103-oro-aliento 3.4s ease-in-out infinite}',
    '.fl-oro-tx{flex:1;min-width:0;display:flex;flex-direction:column;gap:2.5px}',
    '.fl-oro-tx .t{font-size:11.5px;font-weight:600;letter-spacing:1.6px;color:var(--pearl,#e8e4d8);font-family:Sora,sans-serif}',
    '.fl-oro-tx .s{font-family:JetBrainsMono,monospace;font-size:7px;letter-spacing:.8px;color:var(--ink2,#8a8a8a);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
    '.fl-oro-pill{flex:none;position:relative;overflow:hidden;font-family:JetBrainsMono,monospace;font-size:6.5px;font-weight:400;letter-spacing:1.1px;color:#FFD166;background:rgba(255,209,102,.13);border:.5px solid rgba(255,209,102,.42);border-radius:99px;padding:3.5px 7px}',
    '.fl-oro-pill:after{content:"";position:absolute;top:0;bottom:0;left:-60%;width:45%;background:linear-gradient(100deg,rgba(255,255,255,0),rgba(255,236,180,.35),rgba(255,255,255,0));animation:r103-oro-brillo 3.4s ease-in-out infinite}',
    '.fl-oro-go{flex:none;font-size:16px;font-weight:300;color:rgba(255,209,102,.75);line-height:1}',

    /* EL RITO — el velo que cubre la carta */
    '.flc-rito{position:absolute;inset:0;z-index:40;border-radius:inherit;overflow:hidden auto;background:linear-gradient(#161617f7 0%,#0f0f10fb 100%);-webkit-backdrop-filter:blur(4px);backdrop-filter:blur(4px);animation:.3s fl-fade-in}',
    '.fl-back{position:absolute;top:9px;left:9px;width:30px;height:30px;border-radius:9px;background:#ededed0a;border:.5px solid #ededed1f;font-size:17px;font-weight:300;color:var(--ink2,#8a8a8a);display:flex;align-items:center;justify-content:center;z-index:5;cursor:pointer}',
    '.fl-back:active{color:var(--ink,#ededed)}',

    /* EL PITCH — la corona, en tres líneas */
    '.fl-pitch{position:relative;display:flex;flex-direction:column;align-items:center;gap:13px;margin-top:15px;padding:6px 2px 2px;animation:.3s fl-fade-in}',
    '.fl-pitch-kicker{font-family:JetBrainsMono,monospace;font-size:8px;letter-spacing:3px;color:var(--gold,#ffd166)}',
    '.fl-pitch-marca{color:var(--gold,#ffd166);display:flex;filter:drop-shadow(0 0 16px rgba(255,209,102,.5));animation:r103-oro-aliento 3.4s ease-in-out infinite}',
    '.fl-pitch-lineas{display:flex;flex-direction:column;gap:9px;width:100%}',
    '.fl-pitch-lineas .l{display:flex;flex-direction:column;gap:2px;border-left:1px solid rgba(255,209,102,.3);padding-left:11px}',
    '.fl-pitch-lineas .l b{font-size:9.5px;font-weight:600;letter-spacing:1.6px;color:var(--pearl,#e8e4d8)}',
    '.fl-pitch-lineas .l span{font-family:JetBrainsMono,monospace;font-size:7.5px;letter-spacing:.4px;color:var(--ink2,#8a8a8a)}',
    '.fl-cta{width:100%;display:flex;flex-direction:column;align-items:center;gap:5px;padding:12px 0 11px;border-radius:13px;background:linear-gradient(180deg,#FFD166,#FF8A1F);color:#191100;box-shadow:0 10px 30px rgba(255,160,40,.22);cursor:pointer;border:none}',
    '.fl-cta:active{transform:scale(.98)}',
    '.fl-cta .m{font-size:11px;font-weight:700;letter-spacing:2px}',
    '.fl-cta .s{font-family:JetBrainsMono,monospace;font-size:6.5px;letter-spacing:.3px;color:#4a3512;opacity:.85}',

    /* LA HOJA DE GOOGLE PLAY — lo familiar baja el miedo */
    '.fl-play{position:relative;animation:.3s fl-fade-in;margin-top:15px}',
    '.play-sheet{position:relative;background:#1b1b1d;border-radius:16px;padding:15px 14px 13px;box-shadow:0 18px 44px #000000a0}',
    '.play-asa{width:34px;height:4px;border-radius:2px;background:#ededed2e;margin:0 auto 12px}',
    '.play-app{display:flex;gap:11px;align-items:center;padding-bottom:11px;border-bottom:.5px solid #ededed1a}',
    '.play-logo{flex:none;width:34px;height:34px;border-radius:8px;background:#f5f5f5;display:flex;align-items:center;justify-content:center;box-shadow:0 2px 8px #00000050}',
    '.play-tx{display:flex;flex-direction:column;gap:2px;min-width:0}',
    '.play-tx .n{font-size:13px;font-weight:600;color:#f3f3f3;letter-spacing:.2px}',
    '.play-tx .s{font-size:8.5px;color:#9a9a9a}',
    '.play-plan{padding:11px 0;border-bottom:.5px solid #ededed1a;display:flex;flex-direction:column;gap:3px}',
    '.play-plan .t{font-size:10.5px;font-weight:600;color:#e8e8e8}',
    '.play-plan .p{font-size:8.5px;color:#9a9a9a}',
    '.play-plan .p b{color:#e8e8e8;font-weight:600}',
    '.play-pay{display:flex;justify-content:space-between;align-items:center;padding:11px 0 12px;font-size:8.5px;color:#9a9a9a}',
    '.gpay{color:#e8e8e8;font-weight:600}',
    '.gp-tri{display:inline-block;width:0;height:0;border-left:6px solid #34A853;border-top:5px solid transparent;border-bottom:5px solid transparent;margin-right:5px;vertical-align:-1px}',
    '.play-pay .c{color:#8ab4f8;font-size:8.5px}',
    '.play-sub{width:100%;padding:11px 0;border-radius:22px;background:#01875f;color:#fff;font-size:11px;font-weight:600;letter-spacing:.4px;transition:filter .2s;cursor:pointer;border:none}',
    '.play-sub:active{filter:brightness(1.12)}',
    '.play-sub.busy{filter:saturate(.5) brightness(.9)}',
    '.play-legal{margin-top:10px;font-size:7px;line-height:1.55;color:#7a7a7a;text-align:center}',

    /* LA CORONA — y el premio en la mano */
    '.fl-corona{position:relative;display:flex;flex-direction:column;align-items:center;gap:12px;margin-top:15px;padding:8px 2px 4px;animation:.3s fl-fade-in}',
    '.fl-corona-marca{color:var(--gold,#ffd166);display:flex;opacity:.4;transform:scale(.82);transition:all .5s cubic-bezier(.2,.8,.3,1.2);filter:drop-shadow(0 0 18px rgba(255,209,102,.55))}',
    '.fl-corona-marca.viva{opacity:1;transform:scale(1)}',
    '.fl-corona-marca .c1{opacity:.5}',
    '.fl-corona-t{font-size:14px;font-weight:600;color:var(--pearl,#e8e4d8);letter-spacing:.4px}',
    '.fl-corona-s{font-family:JetBrainsMono,monospace;font-size:7.5px;color:var(--ink2,#8a8a8a);letter-spacing:.6px}',
    '.fl-despues{margin-top:2px;background:none;border:none;font-family:JetBrainsMono,monospace;font-size:7.5px;letter-spacing:1.6px;color:var(--ink2,#8a8a8a);cursor:pointer;padding:6px 10px}',
    '.fl-despues:active{color:var(--ink,#ededed)}'
  ].join('\n');
  (document.head || document.documentElement).appendChild(css);

  /* ── 1 · el estado compartido (la casa y la carta: un origen) ── */
  var K39 = 'fuego_preview_state_r39';
  var K38 = 'fuego_preview_state_r38';
  function lsJSON(k) { try { return JSON.parse(localStorage.getItem(k) || 'null'); } catch (e) { return null; } }
  function leerCasa() {
    var ks = [K39, K38];
    for (var i = 0; i < ks.length; i++) {
      var st = lsJSON(ks[i]);
      if (st && (st.intensity != null || st.premium != null)) return st;
    }
    return null;
  }
  function fuego() {
    var st = leerCasa();
    return st ? Math.max(0, Math.min(100, Math.round(Number(st.intensity) || 0))) : 100;
  }
  /* v15.0.0 · esPremium respeta la puerta: mientras el lanzamiento
     duerme, NINGÚN estado premium cuenta (ni uno viejo huérfano de
     una demo anterior escrita en localStorage). */
  function esPremium() {
    if (premiumPronto()) return false;
    var st = leerCasa(); return !!(st && st.premium);
  }
  /* v15.0.0 · LA PUERTA DEL ORO CERRADA — orden del Director:
     Premium NO se abre comercialmente hasta su orden explícita.
     La semilla viaja con premiumLanzamiento:'si'|'no' desde el
     motor Dart (EntitlementService.premiumGateOpen). Sin la
     llave (carta servida de los assets del APK), la puerta se
     entiende CERRADA. La fila sigue VIVA (visible, dorada,
     respirando) pero su píldora dice PRÓXIMAMENTE, el rito de
     la corona NUNCA enseña precios ni la hoja de Play, y
     activarPremium queda neutralizado. */
  /* v15.12.0 · LA PUERTA ES DE FUEGO — orden del Director: el
     premium NO SE PUEDE COMPRAR. Se desbloqueará cuando la casa
     llegue a 50.000 usuarios. Por tanto: pase lo que pase con el
     estado local (llave ausente, localStorage pisado a mano, push
     sin sembrar), la puerta comercial NUNCA abre en esta versión.
     La lógica de lanzamiento queda escrita pero sellada: cuando el
     umbral real exista (recuento de usuarios del servidor), la
     llave volverá a decidir. */
  function premiumPronto() {
    return true; /* SELLADO v15.12.0 — nada se vende, nada se simula */
    var st = leerCasa();
    return !(st && st.premiumLanzamiento === 'si');
  }
  function leyCasa() { var st = leerCasa(); return (st && st.colorLaw) || 'zip'; }
  function auraCasa() { var st = leerCasa(); return (st && st.auraFenix) || null; }
  function a0(p) { try { navigator.vibrate && navigator.vibrate(p); } catch (e) {} }

  /* ── 2 · EL FUEGO DE VERDAD (flama.js — el motor de la home) ── */
  function FLAMA() { return window.FUEGO_FLAMA || null; }
  var llamas = {};
  function viva(id) {
    var L = llamas[id];
    return !!(L && L.inst && L.inst.box && L.inst.box.isConnected);
  }
  function montar(id, host, nivel, w, h) {
    var f = FLAMA();
    if (!f || !host) return;
    if (llamas[id]) { try { llamas[id].inst.stop(); } catch (e) {} }
    host.innerHTML = '';
    try {
      llamas[id] = {
        inst: f.montar(host, {
          evolution: Math.max(0, Math.min(1, nivel)),
          width: w, height: h, seed: 7,
          palette: f.paletaDelEstado(leerCasa() || {}),
          law: leyCasa()
        }),
        coste: null
      };
    } catch (e) { delete llamas[id]; }
  }
  function ajustar(id, nivel) {
    var L = llamas[id];
    if (!L || !L.inst) return;
    try { L.inst.set(Math.max(0, Math.min(1, nivel))); } catch (e) {}
  }
  function nivelDe(coste) { return Math.max(0, (fuego() - coste) / 100); }

  /* ── 3 · LA LÍNEA FUEGO — la llama viva y la ley de color ──── */
  function vestirCasa() {
    var fire = document.querySelector('.fl-casa .fl-fire');
    if (!fire) return;
    var sv = fire.querySelector('svg');
    if (sv) sv.remove();
    var host = fire.querySelector('.fl-vida');
    if (!host) {
      host = document.createElement('span');
      host.className = 'fl-vida';
      host.setAttribute('aria-hidden', 'true');
      fire.insertBefore(host, fire.firstChild);
    }
    if (!viva('casa')) montar('casa', host, fuego() / 100, 20, 27);
    else ajustar('casa', fuego() / 100);
    var n = fire.querySelector('.n');
    if (n) {
      var f = FLAMA();
      if (f) {
        var ley = f.colorNumero(fuego(), leyCasa(), auraCasa()) || {};
        n.style.color = ley.color || '';
        n.style.textShadow = '0 0 12px ' + (ley.glow || 'transparent');
      }
    }
  }

  /* ── 4 · LAS DOSIS — la llama que le quedaría ─────────────── */
  function numDe(txt) {
    var m = /[−-]\s*(\d+)/.exec(txt || '');
    return m ? parseInt(m[1], 10) : null;
  }
  function vestirFila(fila, id) {
    var cur = fila.querySelector('.cur');
    if (!cur) return;
    var sv = cur.querySelector('svg');
    if (sv) sv.remove();
    var host = cur.querySelector('.fl-vida');
    if (!host) {
      host = document.createElement('span');
      host.className = 'fl-vida';
      host.setAttribute('aria-hidden', 'true');
      cur.insertBefore(host, cur.firstChild);
    }
    var coste = numDe(cur.textContent);
    if (coste == null) coste = 0;
    if (!viva(id) || llamas[id].coste !== coste) {
      montar(id, host, nivelDe(coste), 22, 30);
      if (llamas[id]) llamas[id].coste = coste;
    } else {
      ajustar(id, nivelDe(coste));
    }
    if (!fila.getAttribute('data-r103-ario')) {
      fila.setAttribute('data-r103-ario', '1');
      fila.setAttribute('aria-label',
        (fila.getAttribute('aria-label') || '') +
        ' — te quedaría ' + Math.max(0, fuego() - coste) + ' de fuego');
    }
  }
  function vestirFilas() {
    var filas = document.querySelectorAll('.fl-row');
    for (var i = 0; i < filas.length; i++) {
      /* la fila retirada (fl-locked) no respira: nadie la ve */
      if (filas[i].offsetParent === null) continue;
      vestirFila(filas[i], 'fila' + i);
    }
  }
  /* el dial a medida (premium): la llama sigue al minutero */
  function vestirPicker() {
    var c = document.querySelector('.fl-picker-cost');
    if (!c) return;
    var sv = c.querySelector('svg');
    if (sv) sv.remove();
    var host = c.querySelector('.fl-vida');
    if (!host) {
      host = document.createElement('span');
      host.className = 'fl-vida';
      host.setAttribute('aria-hidden', 'true');
      c.insertBefore(host, c.firstChild);
    }
    var coste = numDe(c.textContent);
    if (coste == null) coste = 0;
    if (!viva('dial') || llamas['dial'].coste !== coste) {
      montar('dial', host, nivelDe(coste), 22, 30);
      if (llamas['dial']) llamas['dial'].coste = coste;
    } else {
      ajustar('dial', nivelDe(coste));
    }
  }

  /* ── 5 · LA FILA DEL ORO — TU MEDIDA entre los pases ──────── */
  function svgMedalla(sz) {
    return '<svg width="' + sz + '" height="' + sz + '" viewBox="0 0 24 24" fill="none" aria-hidden="true">' +
      '<circle cx="12" cy="9.4" r="5.1" stroke="currentColor" stroke-width="1.3"/>' +
      '<path d="M12 6.6 L12.9 8.3 L14.8 8.6 L13.4 9.9 L13.7 11.8 L12 10.9 L10.3 11.8 L10.6 9.9 L9.2 8.6 L11.1 8.3 Z" fill="currentColor" opacity=".9"/>' +
      '<path d="M8.4 13.6 L6.4 20 L9.5 18.2 L11.3 21 L12.6 14.2" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round" stroke-linecap="round" fill="none"/>' +
      '<path d="M15.6 13.6 L17.6 20 L14.5 18.2 L12.7 21 L12.1 16.9" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round" stroke-linecap="round" fill="none"/></svg>';
  }
  var ORO_ID = 'r103-oro-carta';
  function laFilaDelOro() {
    /* la fila premium medio muerta, retirada (vive HERMANA de
       .fl-rows — el canon la pinta fuera del grupo) */
    var locked = document.querySelector('.fl-locked');
    if (locked) {
      locked.style.display = 'none';
      var lsv = locked.querySelector('.cur svg');
      if (lsv) lsv.remove();
    }
    var filas = document.querySelector('.fl-rows');
    if (!filas) return;
    var b = document.getElementById(ORO_ID);
    if (esPremium()) {
      if (b) b.remove();      /* con premium, el dial real manda */
      return;
    }
    if (b) return;
    b = document.createElement('button');
    b.type = 'button';
    b.id = ORO_ID;
    b.className = 'fl-oro f-pressable';
    if (premiumPronto()) {
      /* v15.19.3 · §8 · LA PUERTA ABRE: la fila ya no es sorda —
         cuenta el objetivo de los 50.000 (panel pintarCincuenta) con
         compartir nativo. Debounce: el doble toque no re-abre. */
      b.setAttribute('aria-label', 'Tu medida — el objetivo de los 50.000 usuarios');
      b.innerHTML =
        '<span class="fl-oro-med">' + svgMedalla(18) + '</span>' +
        '<span class="fl-oro-tx"><span class="t">TU MEDIDA</span>' +
        '<span class="s">de 1 a 30 min · al precio justo de tu fuego</span></span>' +
        '<span class="fl-oro-pill">PRÓXIMAMENTE</span>' +
        '<span class="fl-oro-go" aria-hidden="true">›</span>';
      b.addEventListener('click', function () {
        var ahora = Date.now();
        if (window.__oroDebounce && ahora - window.__oroDebounce < 900) return;
        window.__oroDebounce = ahora;
        a0(10); abrirRito();
      });
      filas.appendChild(b);
      return;
    }
/* v15.12.0 · la fila del oro ya no tiene variante comercial: sólo PRÓXIMAMENTE. */
    filas.appendChild(b);
  }

  /* ── 6 · EL RITO DE LA CORONA — la película de la carta ───── */
  var rito = null;
  function cerrarRito() {
    if (rito) { try { rito.remove(); } catch (e) {} rito = null; }
  }
  function abrirRito() {
    cerrarRito();
    var card = document.querySelector('.flotante');
    if (!card) return;
    rito = document.createElement('div');
    rito.className = 'flc-rito';
    rito.setAttribute('role', 'dialog');
    rito.setAttribute('aria-label', 'FUEGO Premium — próximamente');
    card.appendChild(rito);
    pintarPronto();
  }
  /* v15.19.3 · §8 · EL PANEL DE LOS 50 — la promesa honesta de
     verdad: Premium se activa al llegar a la comunidad de 50
     usuarios, y cada recomendación sincera acerca. El compartir es
     el mecanismo NATIVO de Android (ACTION_SEND con chooser, por el
     canal de la casa): nunca pide contactos, nunca envía solo. */
  function pintarPronto() {
    if (!rito) return;
    rito.innerHTML = '';
    var w = document.createElement('div');
    w.className = 'fl-pitch';
    var TXT = 'Estoy usando Dopamine Detox Phone, el launcher que me '
      + 'está ayudando a recuperar el control de mi tiempo y a '
      + 'construir hábitos más conscientes. Si tú también buscas '
      + 'eso, míralo: cada recomendación sincera acerca el proyecto '
      + 'a los 50.000 usuarios que activan Premium.';
    w.innerHTML =
      '<button class="fl-back f-pressable" aria-label="Volver">‹</button>' +
      '<div class="fl-pitch-kicker">LA COMUNIDAD DE LA CASA</div>' +
      '<div class="fl-pitch-marca" aria-hidden="true">' + svgMedalla(44) + '</div>' +
      '<div style="font-size:19px;font-weight:600;letter-spacing:1.6px;'
      + 'color:#F2EDE4;text-align:center;margin:2px 0 4px">'
      + 'AYÚDANOS A LLEGAR<br>A LOS 50.000</div>' +
      '<div style="max-width:300px;margin:0 auto;font-size:12.5px;'
      + 'font-weight:300;line-height:1.62;color:#C9C4BA;text-align:center">'
      + 'Dopamine Detox Phone está creciendo gracias a personas que '
      + 'quieren recuperar el control de su tiempo y construir '
      + 'hábitos más conscientes.'
      + '<br><br>Vamos a activar <b style="color:#E8C47A;font-weight:600">'
      + 'Premium cuando seamos 50.000 usuarios</b>: ese objetivo nos '
      + 'permitirá sostener de verdad los servidores, el desarrollo '
      + 'continuo y el mantenimiento del proyecto en España. No '
      + 'queremos prometer lo que aún no podemos sostener — queremos '
      + 'construir algo que pueda durar.'
      + '<br><br>Si te está ayudando, compartirlo con una persona a '
      + 'la que también pueda servirle sería un apoyo enorme. Cada '
      + 'recomendación sincera nos acerca un poco más a los 50.000.'
      + '<br><br><span style="color:#8A8A8A">Gracias por formar parte '
      + 'del proyecto.</span></div>' +
      '<button class="fl-cta f-pressable" type="button" id="fl-cta-50">'
      + '<span class="m">COMPARTIR DOPAMINE DETOX PHONE</span>'
      + '<span class="s">a la persona que tú elijas · Android nativo</span></button>' +
      '<button type="button" id="fl-seguir-50" style="display:block;'
      + 'margin:10px auto 0;background:none;border:none;color:#9A958B;'
      + 'font-size:11.5px;letter-spacing:1.6px;font-family:inherit;'
      + 'cursor:pointer">CONTINUAR</button>';
    w.querySelector('.fl-back').addEventListener('click', function () { a0(6); cerrarRito(); });
    w.querySelector('#fl-seguir-50').addEventListener('click', function () { a0(6); cerrarRito(); });
    w.querySelector('#fl-cta-50').addEventListener('click', function () {
      var ahora = Date.now();
      if (window.__shareDebounce && ahora - window.__shareDebounce < 1200) return;
      window.__shareDebounce = ahora;
      a0(10);
      try {
        var CH = window.FuegoFlutter || null;
        if (CH) { CH.postMessage(JSON.stringify({ t: 'shareText', texto: TXT })); return; }
      } catch (e) {}
      /* v15.19.3 · AUD-2 — la carta también vive en la WebView
         nativa del pase flotante (donde el canal de la casa no
         existe): su puente FuegoFlotante sabe compartir igual. */
      try {
        var PF = window.FuegoFlotante || null;
        if (PF && PF.shareText) { PF.shareText(TXT); return; }
      } catch (e3) {}
      /* sin canal (banco/navegador puro): copiar al portapapeles es
         la salida honesta — nunca un botón mudo. */
      try {
        navigator.clipboard.writeText(TXT);
        var aviso = document.createElement('div');
        aviso.textContent = 'Copiado — pégalo donde quieras';
        aviso.style.cssText = 'position:absolute;left:50%;bottom:18px;'
          + 'transform:translateX(-50%);background:#17140E;color:#E8C47A;'
          + 'font-size:11px;letter-spacing:1px;padding:8px 14px;'
          + 'border-radius:10px;z-index:9';
        w.appendChild(aviso);
        setTimeout(function () { try { aviso.remove(); } catch (e2) {} }, 2200);
      } catch (e2) {}
    });
    rito.appendChild(w);
  }
  /* v15.12.0 · AMPUTADO · function pintarTeaser — el flujo de compra simulado murió por orden del Director: el premium no se compra, se desbloquea a 50.000 usuarios. */
  /* v15.12.0 · AMPUTADO · function pintarPlay — el flujo de compra simulado murió por orden del Director: el premium no se compra, se desbloquea a 50.000 usuarios. */
  /* v15.12.0 · AMPUTADO · function pintarCorona — el flujo de compra simulado murió por orden del Director: el premium no se compra, se desbloquea a 50.000 usuarios. */
  function activarPremium() {
    /* v15.12.0 · MUERTO por orden del Director. El premium no se
       compra ni se simula: se desbloquea colectivamente a los
       50.000 usuarios de la casa. Esta función ya no escribe nada. */
    return;
  }

  /* ── 7 · EL VIGÍA (React re-renderiza: la llama sigue viva) ── */
  var pend = false;
  function velar() {
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try {
        if (!document.querySelector('.fl-rows')) return;  /* sin filas, nada */
        for (var k in llamas) {
          if (!viva(k)) { try { llamas[k].inst.stop(); } catch (e2) {} delete llamas[k]; }
        }
        vestirCasa();
        vestirFilas();
        vestirPicker();
        laFilaDelOro();
      } catch (e) {}
    }, 60);
  }
  try {
    new MutationObserver(velar).observe(
      document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  try { velar(); } catch (e) {}
  try {
    document.addEventListener('DOMContentLoaded', function () { try { velar(); } catch (e) {} });
  } catch (e) {}
  /* v14.26 · LA CARTA EN REPOSO (auditoría): la WebView de la carta
     queda CACHEADA oculta tras cerrar (PaseFlotante la conserva
     viva entre tentaciones) — su latido de 1,2 s NO corre sin
     testigos: sólo vela cuando la carta se VE. Al volver a nacer,
     todo despierta solo. Cero CPU quemada en la sombra. */
  setInterval(function () {
    if (!document.hidden) { try { velar(); } catch (e) {} }
  }, 1200);
})();
