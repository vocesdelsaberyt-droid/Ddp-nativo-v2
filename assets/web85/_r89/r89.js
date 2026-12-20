/* ════════════════════════════════════════════════════════════════
   FUEGO R89 · v13.9.0 «LA CASA PULIDA»
   ────────────────────────────────────────────────────────────────
   Las leyes de la ronda novena:
     1 · LA CASA SIN TITUBEOS — las leyes de r87/r88 se aplican
         ANTES del primer paint (sin debounce): la home ya no
         recalcula su posición ni su font al abrirse.
     2 · LA FUNDICIÓN DE GLIFOS — iconos originales minimalistas:
         uno por app (si la casa la conoce), familias con su
         glifo, y sigilos geométricos para las desconocidas.
     3 · LOS SWIPES NATIVOS VELOCES — el telar de arrastre murió:
         los gestos de la casa mandan y la transición es .26s.
     4 · LA ATMÓSFERA ENTERA — el fondo de «Atmósfera de tu casa»
         viste también el cajón y la búsqueda rápida.
     5 · EL RIEL AL PIE DE LA PRIMERA APP — el alfabeto nace a la
         altura de la primera app, no a la del buscador.
     6 · LA LIGA AL INSTANTE — el canon se pide en el primer frame.
   Nada corre por frame: solo cuando la casa cambia de verdad.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.__r89) return;
  window.__r89 = 1;

  /* ════════════════════════════════════════════════════════════
     1 · LA CASA SIN TITUBEOS
     Los observadores de r87/r88 debían 120-150 ms: la home se
     pintaba sin sus leyes y luego «saltaba». Este vigía corre en
     la MISMA microtarea del cambio de DOM — antes del paint.
     ════════════════════════════════════════════════════════════ */

  function vivos() { return !document.querySelector('.f-screen.dragging-fire'); }

  /* La gemela estrecha del reloj — espejo exacto de r88 (aplicado
     en el instante, no 120 ms después). */
  function estilos(el) {
    var cs = getComputedStyle(el);
    return {
      fam: cs.fontFamily, wgt: cs.fontWeight,
      fs: parseFloat(el.style.fontSize) || parseFloat(cs.fontSize) || 88,
      ls: cs.letterSpacing === 'normal' ? 0 : (parseFloat(cs.letterSpacing) || 0)
    };
  }
  function mide(parent, txt, st) {
    var d = document.createElement('div');
    d.__t89medidor = 1;
    d.style.cssText = 'position:absolute;visibility:hidden;white-space:nowrap;' +
      'font-family:' + st.fam + ';font-weight:' + st.wgt +
      ';font-size:' + st.fs + 'px;letter-spacing:' + st.ls + 'px';
    d.textContent = txt;
    (parent || document.body).appendChild(d);
    var w = d.getBoundingClientRect().width;
    d.remove();
    return w;
  }
  function adopta(clk) {
    var wrap = clk.__r88w, suelto = null, i, n;
    for (i = 0; i < clk.childNodes.length; i++) {
      n = clk.childNodes[i];
      if (n.nodeType === 3 && (n.textContent || '').trim() && n.parentNode === clk) { suelto = n; break; }
    }
    if (wrap && wrap.parentNode === clk && !suelto) return wrap;
    if (suelto) {
      if (wrap && wrap.parentNode) wrap.parentNode.removeChild(wrap);
      wrap = document.createElement('span');
      wrap.className = 'r88-gemela';
      wrap.style.display = 'inline-block';
      wrap.style.transformOrigin = 'left center';
      clk.insertBefore(wrap, suelto);
      wrap.appendChild(suelto);
      clk.__r88w = wrap;
      return wrap;
    }
    if (wrap && wrap.parentNode === clk) return wrap;
    return null;
  }
  function gemelaSync() {
    var relojes = document.querySelectorAll('.home-clock');
    for (var k = 0; k < relojes.length; k++) {
      var clk = relojes[k], wrap = adopta(clk);
      if (!wrap) continue;
      var txt = (wrap.textContent || '').trim();
      if (!txt) continue;
      /* v15.12.0 · EL GEMELO SERENO — el mismo texto con el mismo
         ancho de columna YA está ajustado: no se re-mide. (El
         re-medir por cada mutación era el "recálculo" visible: un
         div medidor nacía y moría a cada ronda del bucle). */
      if (clk.__t89gemTxt === txt &&
          clk.__t89gemW === (clk.parentElement ? clk.parentElement.clientWidth : 0)) continue;
      clk.__t89gemTxt = txt;
      clk.__t89gemW = clk.parentElement ? clk.parentElement.clientWidth : 0;
      var st = estilos(clk), papi = clk.parentElement || document.body;
      var W = mide(papi, txt, st), cap = W;
      if (txt.charAt(0) === '0' && txt.length > 1) cap = mide(papi, '1' + txt.slice(1), st);
      var over = W - cap;
      if (over > 0.5) {
        var gaps = Math.max(1, txt.length - 1);
        var extra = -(0.6 * over) / gaps;
        var s = cap / (W - 0.6 * over);
        wrap.style.letterSpacing = (st.ls + extra).toFixed(2) + 'px';
        wrap.style.transform = 'scaleX(' + s.toFixed(4) + ')';
      } else { wrap.style.letterSpacing = ''; wrap.style.transform = ''; }
    }
  }

  /* La alianza de los pies + la frontera de la fecha (r87). */
  function alianzaSync() {
    var tops = document.querySelectorAll('.home-top');
    for (var k = 0; k < tops.length; k++) {
      var top = tops[k];
      var fecha = top.querySelector('.home-date');
      var col = top.querySelector('.home-fire-col');
      if (!fecha || !col) continue;
      var pieFecha = fecha.getBoundingClientRect().bottom;
      var base = top.getBoundingClientRect().bottom;
      var b = Math.round(base - pieFecha);
      if (!isFinite(b)) continue;
      if (b < 6) b = 6;
      if (b > 420) b = 420;
      if (top.getAttribute('data-r87b') !== String(b)) {
        top.setAttribute('data-r87b', String(b));
        top.style.setProperty('--r87-fuego-bottom', b + 'px');
      }
      var num = top.querySelector('.home-fire-num');
      if (num) {
        var cap = Math.floor(num.getBoundingClientRect().left - fecha.getBoundingClientRect().left) - 24;
        if (cap > 0 && (window.__r87fechaCap || 0) !== cap) window.__r87fechaCap = cap;
      }
    }
  }

  /* El voto de dos renglones (r88). */
  function votoSync() {
    var frases = document.querySelectorAll('.home-anchor .anchor-phrase');
    for (var k = 0; k < frases.length; k++) {
      var f = frases[k];
      var cs = getComputedStyle(f);
      var base = parseFloat(f.style.fontSize) || parseFloat(cs.fontSize) || 24;
      if (base > 24) base = 24;
      var txt = (f.textContent || '').trim();
      if (!txt) continue;
      var w = f.clientWidth;
      if (w <= 40) continue;
      var lh = 1.14;
      var lineas = function (size) {
        var d = document.createElement('div');
        d.__t89medidor = 1;
        d.style.cssText = 'position:absolute;visibility:hidden;width:' + w +
          'px;white-space:normal;word-break:break-word;font-family:' + cs.fontFamily +
          ';font-weight:' + cs.fontWeight + ';font-size:' + size +
          'px;letter-spacing:' + cs.letterSpacing + ';text-transform:' + cs.textTransform +
          ';line-height:' + (size * lh) + 'px';
        d.textContent = txt;
        document.body.appendChild(d);
        var L = Math.max(1, Math.round(d.getBoundingClientRect().height / (size * lh)));
        d.remove();
        return L;
      };
      var size = 24, n = 0, L = lineas(size);
      while (L > 2 && size > 11 && n < 6) {
        size = Math.max(11, Math.floor(size * 2 / L));
        L = lineas(size);
        n++;
      }
      var ahora = parseFloat(f.style.fontSize) || 0;
      if (size !== ahora) {
        f.style.setProperty('font-size', size + 'px', 'important');
      }
    }
  }

  /* La fecha de talla única — espejo del fit del chunk (eJ),
     aplicado antes del primer paint. */
  function fechaSync() {
    var fechas = document.querySelectorAll('.home-date[data-telar="date"]');
    for (var k = 0; k < fechas.length; k++) {
      var a = fechas[k];
      var parent = a.parentElement;
      if (!parent || parent.clientWidth <= 0) continue;
      var txt = (a.textContent || '').trim();
      if (!txt) continue;
      var cs = getComputedStyle(a);
      var n = parseFloat(cs.fontSize) || 22;
      var d = a.cloneNode(false);
      d.__t89medidor = 1;
      d.textContent = txt;
      d.style.position = 'absolute';
      d.style.visibility = 'hidden';
      d.style.width = 'auto';
      d.style.whiteSpace = 'nowrap';
      d.style.fontSize = n + 'px';
      parent.appendChild(d);
      var r = d.scrollWidth;
      d.remove();
      var t = Math.max(parent.clientWidth, window.__r87fechaCap || 0);
      if (r <= 0 || n <= 0) continue;
      var i = null;
      if (r > t) i = Math.max(11, Math.floor(t / r * n));
      else i = Math.min(n, 15);
      /* v15.16.0 · LA FECHA SE AJUSTA UNA VEZ (orden del Director:
         «si se mueve, que sea una sola vez y quede fija»). La
         decisión queda congelada POR TEXTO: el mismo día jamás
         vuelve a medirse (los ticks del reloj ya no la tocan). */
      var visto = a.getAttribute('data-t89fecha');
      if (visto === txt) continue;
      a.setAttribute('data-t89fecha', txt);
      var cur = parseFloat(a.style.fontSize) || 0;
      if (i && Math.abs(i - cur) >= 1) {
        a.style.transition = 'none';
        a.style.fontSize = i + 'px';
      }
    }
  }

  function leyesSync() {
    if (!vivos()) return;
    try { alianzaSync(); } catch (e) {}
    try { gemelaSync(); } catch (e) {}
    try { fechaSync(); } catch (e) {}
    try { votoSync(); } catch (e) {}
  }

  /* ════════════════════════════════════════════════════════════
     2 · LA FUNDICIÓN DE GLIFOS
     El canon visual del cajón: trazos de 1.6, terminales
     redondos, geometría honesta. Uno por app cuando la casa la
     conoce; familias enteras cuando no; y sigilos geométricos
     —deterministas por nombre— para las desconocidas.
     ════════════════════════════════════════════════════════════ */

  var GL = {
    /* ── mensajería ─────────────────────────────────────────── */
    chat: '<path d="M4 5.5h16v10.5h-9.5L6 19.5v-3.5H4z"/>',
    whatsapp: '<path d="M4 5.5h16v10.5h-9.5L6 19.5v-3.5H4z"/><path d="M8.8 10.6l1.7 1.7 3.4-3.6"/>',
    telegram: '<path d="M21 4L3.5 10.8l5.7 2 2.1 6.2 3.3-4.7 5.1 3.2z"/>',
    signal: '<circle cx="12" cy="12" r="8.2"/><path d="M12 12l4.6-4.6M12 12l-4.6 4.6"/>',
    messenger: '<path d="M4 5.5h16v10.5h-9.5L6 19.5v-3.5H4z"/><path d="M12.6 8.2l-3 3.3h2.2l-1 2.7 3.4-3.5h-2.2z"/>',
    discord: '<rect x="4" y="6.5" width="16" height="11" rx="4"/><circle cx="9.4" cy="12" r="1" fill="currentColor" stroke="none"/><circle cx="14.6" cy="12" r="1" fill="currentColor" stroke="none"/>',
    sms: '<path d="M4 5.5h16v10.5h-9.5L6 19.5v-3.5H4z"/><path d="M8.2 10.7h.1M12 10.7h.1M15.8 10.7h.1"/>',
    /* ── redes ──────────────────────────────────────────────── */
    instagram: '<rect x="4" y="4" width="16" height="16" rx="5"/><circle cx="12" cy="12" r="3.6"/><circle cx="16.6" cy="7.4" r=".9" fill="currentColor" stroke="none"/>',
    facebook: '<rect x="4.5" y="4.5" width="15" height="15" rx="4"/><path d="M13.6 16.6v-3.1a2.4 2.4 0 0 1 2.4-2.4M10.7 13.2h2.9"/>',
    x: '<path d="M6.5 6.5l11 11M17.5 6.5l-11 11"/>',
    threads: '<circle cx="12" cy="12" r="8.2"/><path d="M9.1 10.4c0-1.4 1.4-2.3 2.9-2.3 2.4 0 3.5 1.6 3.5 4.4 0 3-1.7 4.9-4.2 4.9-1.8 0-3.1-1.1-3.1-2.7 0-2.4 2.6-3.7 5.9-3.4"/>',
    reddit: '<circle cx="12" cy="13.8" r="5.6"/><circle cx="9.9" cy="13.3" r=".8" fill="currentColor" stroke="none"/><circle cx="14.1" cy="13.3" r=".8" fill="currentColor" stroke="none"/><path d="M9.4 15.8c1.6 1.1 3.6 1.1 5.2 0M13.5 8.5l.9-2.6 2.3.9"/>',
    pinterest: '<circle cx="12" cy="12" r="8.2"/><path d="M10.3 17.4l1.5-5M13.7 9.7c1.8 0 2.5 2.2 1.6 3.9-.8 1.5-2.7 1.9-3.9.7"/>',
    linkedin: '<rect x="4.5" y="4.5" width="15" height="15" rx="4"/><path d="M8.2 10.4v5.8M8.2 7.7h.1M11.7 16.2v-3.4c0-1.5 1-2.4 2.3-2.4 1.4 0 2.2.9 2.2 2.4v3.4"/>',
    social: '<circle cx="6.5" cy="12" r="2"/><circle cx="17.5" cy="6.5" r="2"/><circle cx="17.5" cy="17.5" r="2"/><path d="M8.3 10.9l7.4-3.3M8.3 13.1l7.4 3.3"/>',
    snapchat: '<path d="M12 4.7c2.7 0 4.1 1.9 4.1 4.5 0 .9.1 1.6.5 2.1.3.4 1 .5 1.5.7-.2.9-1.1 1.2-1.6 1.8.3.8 1.5 1.1 2.3 1.5-.6.9-1.8 1.1-2.8 1.3-.5 1-1.4 1.1-2.3 1.4-.9.4-1.5 1.2-2.6 1.2h-1.9c-1.1 0-1.7-.8-2.6-1.2-.9-.3-1.8-.4-2.3-1.4-1-.2-2.2-.4-2.8-1.3.8-.4 2-.7 2.3-1.5-.5-.6-1.4-.9-1.6-1.8.5-.2 1.2-.3 1.5-.7.4-.5.5-1.2.5-2.1 0-2.6 1.4-4.5 4.1-4.5z"/>',
    /* ── video y música ─────────────────────────────────────── */
    youtube: '<rect x="3.5" y="6.5" width="17" height="11" rx="3.5"/><path d="M10.5 9.8l4.5 2.2-4.5 2.2z"/>',
    ytmusic: '<circle cx="12" cy="12" r="8.2"/><path d="M10.5 9.5l4.8 2.5-4.8 2.5z"/>',
    netflix: '<path d="M7.5 4.5v15M16.5 4.5v15M7.5 4.5l9 15"/>',
    prime: '<path d="M6.5 12.5c3.5 3.6 7.5 3.6 11 0M7 11.5l-.7 3 3-.7"/>',
    disney: '<path d="M4.5 14.5C8 8.5 12.5 6.6 16 7.3M16.5 10.5v5M14 13h5"/>',
    crunchy: '<circle cx="12" cy="12" r="8.2"/><circle cx="14.5" cy="10" r="3"/>',
    vlc: '<path d="M9.7 5.5h4.6L17 17.5H7zM7.5 17.5h9M6.5 19.5h11"/>',
    twitch: '<path d="M6.5 4.5h11v9l-3.5 3.5h-2.5l-2.3 2.3v-2.3H6.5zM10.5 8.3v3.4M14 8.3v3.4"/>',
    spotify: '<circle cx="12" cy="12" r="8.2"/><path d="M8 9.6c2.7-.8 5.4-.6 7.8.7M8.6 12.4c2.2-.6 4.3-.4 6.2.6M9.2 15c1.7-.4 3.3-.3 4.7.4"/>',
    soundcloud: '<path d="M4.5 14.5v-1.5M7 14.5v-4M9.5 14.5V7.8M12 14.5V6.5M14.5 14.5V8M17 14.5v-3"/><path d="M17 14.5h.7a2.6 2.6 0 1 0 0-5.2c-.6 0-1.2.2-1.7.5"/>',
    shazam: '<circle cx="12" cy="12" r="8.2"/><path d="M12 12c.6-1.8 2.4-2.6 4.1-1.9M12 12c-1.8.6-2.6 2.4-1.9 4.1M12 12c1.8-.6 3.6.2 4.3 1.9"/>',
    deezer: '<path d="M4.5 6.5h4M4.5 10.4h6M4.5 14.3h8M4.5 18.2h10M11.5 6.5h4M13.5 10.4h4M15.5 14.3h4M16.5 18.2h3"/>',
    music: '<circle cx="7" cy="17.3" r="2"/><circle cx="16" cy="15.3" r="2"/><path d="M9 17.3V6.5l9-1.8v10.6"/>',
    podcast: '<rect x="9.5" y="4.5" width="5" height="9" rx="2.5"/><path d="M6.5 11.5a5.5 5.5 0 0 0 11 0M12 17v2.5M9 19.5h6"/>',
    video: '<circle cx="12" cy="12" r="8.2"/><path d="M10.5 9.4l4.6 2.6-4.6 2.6z"/>',
    play: '<rect x="4.5" y="5" width="15" height="14" rx="3.5"/><path d="M10.5 9.4l4.4 2.6-4.4 2.6z"/>',
    tiktok: '<path d="M14 4v9.8a3.4 3.4 0 1 1-3.4-3.4c.5 0 1 .1 1.4.3"/><path d="M14 5.6c.4 2 1.9 3.3 4 3.5"/>',
    /* ── navegador y correo ─────────────────────────────────── */
    chrome: '<circle cx="12" cy="12" r="8.2"/><circle cx="12" cy="12" r="3"/><path d="M12 9l3.5-6"/>',
    firefox: '<circle cx="12" cy="12" r="8.2"/><path d="M15.5 8.5c1 1.8.4 3.6-1.2 4.6-2 1.2-4.6.4-4.6-1.6 0-1.4 1.1-2.2 2.3-1.9.9.2 1.3 1.1.7 1.7"/>',
    brave: '<path d="M12 3.5l6 2v6c0 4-3 7-6 8.5-3-1.5-6-4.5-6-8.5v-6z"/><path d="M9.5 10.5l2.5 5 2.5-5"/>',
    edge: '<circle cx="12" cy="12" r="8.2"/><path d="M7.5 13.5c1.5-2.5 3-2.5 4.5 0s3 2.5 4.5 0"/>',
    opera: '<circle cx="12" cy="12" r="8.2"/><ellipse cx="12" cy="12" rx="3.2" ry="5.2"/>',
    safari: '<circle cx="12" cy="12" r="8.2"/><path d="M14.8 9.2l-1.6 4-4 1.6 1.6-4z"/>',
    browser: '<circle cx="12" cy="12" r="8.2"/><path d="M4.3 12h15.4M12 3.8c2.4 2.3 3.6 5 3.6 8.2s-1.2 5.9-3.6 8.2c-2.4-2.3-3.6-5-3.6-8.2s1.2-5.9 3.6-8.2z"/>',
    gmail: '<rect x="4" y="6.5" width="16" height="11" rx="2.5"/><path d="M4.5 8l7.5 5.5L19.5 8"/>',
    outlook: '<rect x="4" y="6.5" width="16" height="11" rx="2.5"/><path d="M4.5 8l7.5 5.5L19.5 8"/><circle cx="17" cy="7" r="2.2"/>',
    mail: '<rect x="4" y="6.5" width="16" height="11" rx="2"/><path d="M4.5 8.5L12 14l7.5-5.5"/>',
    /* ── mapas, clima, viaje ────────────────────────────────── */
    maps: '<path d="M12 3.8c-2.9 0-5.2 2.3-5.2 5.2C6.8 13.7 12 20.5 12 20.5s5.2-6.8 5.2-11.5c0-2.9-2.3-5.2-5.2-5.2z"/><circle cx="12" cy="9" r="2"/>',
    waze: '<circle cx="12" cy="12" r="7"/><circle cx="9.5" cy="11.5" r=".9" fill="currentColor" stroke="none"/><circle cx="14.5" cy="11.5" r=".9" fill="currentColor" stroke="none"/><path d="M9 14.5c1.7 1.3 4.3 1.3 6 0"/>',
    weather: '<circle cx="9" cy="9.5" r="3"/><path d="M12.2 6.9l.5-1.6M14.8 8.5l1.6-.5M6.6 8l-1.6-.5M8 5.6l-.5-1.6"/><path d="M10 17.5h6.5a3.2 3.2 0 1 0-.5-6.4 4.4 4.4 0 0 0-8.3 1 2.9 2.9 0 0 0 .8 5.4z"/>',
    travel: '<path d="M20.5 4.5L3.5 11l6.5 2.2L12 19.5zM10 13.2l10.5-8.7"/>',
    car: '<path d="M4.5 14l1.7-4.6A2.2 2.2 0 0 1 8.3 8h7.4a2.2 2.2 0 0 1 2.1 1.4L19.5 14M4.5 14h15M6 14v2.5M18 14v2.5M7.5 16.5h.1M16.5 16.5h.1"/>',
    transit: '<rect x="6" y="4.5" width="12" height="12" rx="3"/><path d="M6 11h12M9 20l1.5-2M15 20l-1.5-2"/><circle cx="9.5" cy="7.8" r=".9" fill="currentColor" stroke="none"/><circle cx="14.5" cy="7.8" r=".9" fill="currentColor" stroke="none"/>',
    /* ── dinero y trabajo ────────────────────────────────────── */
    banco: '<path d="M4.5 10L12 4.5l7.5 5.5M6 10v7M10 10v7M14 10v7M18 10v7M4.5 19.5h15"/>',
    binance: '<path d="M12 3.9l2.7 2.7L12 9.3 9.3 6.6zM6.6 12l2.7-2.7L12 12l-2.7 2.7zM17.4 12l2.7 2.7-2.7 2.7-2.7-2.7zM12 14.7l2.7 2.7L12 20.1l-2.7-2.7z"/>',
    crypto: '<circle cx="12" cy="12" r="8.2"/><path d="M9.5 8h3.2a1.9 1.9 0 1 1 0 3.8H9.5zM9.5 11.8h3.7a1.9 1.9 0 1 1 0 3.8H9.5zM11 6.5v1.5M11 15.5V17M13 6.5v1.5M13 15.5V17"/>',
    revolut: '<circle cx="12" cy="12" r="8.2"/><path d="M9.5 16.5v-9h3a2.4 2.4 0 0 1 0 4.8H9.5M12 12.3l3 4.2"/>',
    wallet: '<rect x="4.5" y="7" width="15" height="11" rx="3"/><path d="M14.5 12.5h5"/><circle cx="16.5" cy="12.5" r=".9" fill="currentColor" stroke="none"/>',
    bolsa: '<path d="M7 5v14M4.5 9h5v5h-5zM17 5v14M14.5 8h5v5h-5z"/>',
    bizum: '<circle cx="12" cy="12" r="8.2"/><path d="M8.5 12h7M8.5 12l2-2M8.5 12l2 2M15.5 12l-2-2M15.5 12l-2 2"/>',
    amazon: '<path d="M5.5 13c3.6 3.2 9.4 3.2 13 0M6 12.3l-1 3.2 3.3-.6M8 10.5a2.3 2.3 0 0 1 .2-2.3A2.5 2.5 0 0 1 12.4 8M13.8 8.3a2.4 2.4 0 0 1 3.8 1.1M17.8 11.2c.6.4.7 1.3.2 1.9"/>',
    shopping: '<path d="M4.5 11.2V5.5A1.5 1.5 0 0 1 6 4h5.7a2 2 0 0 1 1.4.6l6.3 6.3a2 2 0 0 1 0 2.8l-4.7 4.7a2 2 0 0 1-2.8 0L5.1 12.6a2 2 0 0 1-.6-1.4z"/><circle cx="8.6" cy="8.6" r="1.2"/>',
    cart: '<circle cx="9" cy="18.5" r="1.3"/><circle cx="16" cy="18.5" r="1.3"/><path d="M4 5.5h2l2.3 9.5h9.2l2-7H7"/>',
    bolt: '<path d="M13 5.5L7.5 13h3.4l-1 5.5L15.5 11h-3.4z"/>',
    work: '<rect x="4.5" y="5.5" width="15" height="13" rx="3"/><path d="M9 5.5v-1a1.8 1.8 0 0 1 1.8-1.8h2.4A1.8 1.8 0 0 1 15 4.5v1M4.5 11h15"/>',
    /* ── productividad ──────────────────────────────────────── */
    calendar: '<rect x="4.5" y="6" width="15" height="13.5" rx="2.5"/><path d="M4.5 10h15M8.5 4v3.5M15.5 4v3.5"/>',
    clock: '<circle cx="12" cy="12" r="8.2"/><path d="M12 7.5V12l3 2"/>',
    calculator: '<rect x="6" y="4" width="12" height="16" rx="2.5"/><path d="M8.5 7.5h7M9 12h.1M12 12h.1M15 12h.1M9 15h.1M12 15h.1M15 15h.1"/>',
    notes: '<path d="M6.5 4.5h8l4 4v11h-12z"/><path d="M14.5 4.5v4h4M9 12.5h6M9 15.5h4"/>',
    keep: '<path d="M9.5 18h5M10 20h4M12 4.5a5.5 5.5 0 0 1 3.4 9.8c-.7.6-.9 1.2-.9 2.2h-5c0-1-.2-1.6-.9-2.2A5.5 5.5 0 0 1 12 4.5z"/>',
    tasks: '<path d="M5 7l1.7 1.7L9.5 6M5 15.5l1.7 1.7 2.8-2.7M12.5 7.5h6.5M12.5 15.5h6.5"/>',
    cloud: '<path d="M7.5 17.5a3.8 3.8 0 0 1-.4-7.6 5 5 0 0 1 9.8 1.2 3.2 3.2 0 0 1-.5 6.4z"/><path d="M12 14.5v-4M12 10.5l-1.8 1.8M12 10.5l1.8 1.8"/>',
    files: '<path d="M4.5 7.5a2 2 0 0 1 2-2h4l2 2h5a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-11a2 2 0 0 1-2-2z"/>',
    terminal: '<rect x="4" y="5" width="16" height="14" rx="2.5"/><path d="M7.5 9.5l3 2.5-3 2.5M12.5 15h4"/>',
    translate: '<path d="M4.5 6.5h8M8.5 6.5c0 4-1.5 7-4 9M5.5 10.5c1 2 2.5 3.5 4.5 4.5M13.5 13.5h6M18.5 13.5c0 2.5-1.5 4.5-4 5.5M15 16c.8 1.8 2.2 3 4 3.5"/>',
    contacts: '<rect x="4.5" y="5.5" width="15" height="13" rx="3"/><circle cx="10" cy="10.5" r="1.8"/><path d="M7.5 15.5c.5-1.6 1.4-2.3 2.5-2.3s2 .7 2.5 2.3M14.5 10h3M14.5 13h3"/>',
    /* ── salud y aprendizaje ────────────────────────────────── */
    health: '<path d="M12 18.5S5 14.6 5 9.8A3.8 3.8 0 0 1 12 8a3.8 3.8 0 0 1 7 1.8c0 4.8-7 8.7-7 8.7z"/><path d="M7.5 12h2l1.5-2.5 2 4.5 1.5-2h2"/>',
    fitness: '<path d="M6 9v6M9 10.5v3M15 10.5v3M18 9v6M9 12h6M4 12h2M18 12h2"/>',
    sleep: '<path d="M19 14.5A7.5 7.5 0 0 1 9.5 5 7.5 7.5 0 1 0 19 14.5z"/><path d="M17 5.5l.3.8.8.3-.8.3-.3.8-.3-.8-.8-.3.8-.3z"/>',
    water: '<path d="M12 4.5S6.8 10 6.8 14a5.2 5.2 0 0 0 10.4 0C17.2 10 12 4.5 12 4.5z"/><path d="M9.5 14.5c.8.8 1.7.8 2.5 0s1.7-.8 2.5 0"/>',
    run: '<path d="M8 11l4-6.5L16 11M8 16l4-6.5L16 16"/>',
    learn: '<path d="M3.5 10L12 6l8.5 4-8.5 4z"/><path d="M7 12.5v3.2c1.5 1.2 3 1.8 5 1.8s3.5-.6 5-1.8v-3.2M19.5 11v4.5"/>',
    duolingo: '<circle cx="9" cy="10" r="2.6"/><circle cx="15" cy="10" r="2.6"/><path d="M12 11.5l-1.5 2h3zM7 14.5c1.2 2.5 3 3.5 5 3.5s3.8-1 5-3.5"/>',
    books: '<path d="M5 5.5h5.5a1.8 1.8 0 0 1 1.5.9 1.8 1.8 0 0 1 1.5-.9H19v11h-5.5a1.8 1.8 0 0 0-1.5.9 1.8 1.8 0 0 0-1.5-.9H5z"/><path d="M12 6.4v11.1"/>',
    news: '<rect x="4.5" y="6" width="15" height="12" rx="1.5"/><path d="M4.5 9h15M7.5 11.5h3v3h-3zM12.5 12h4M12.5 14.5h4"/>',
    /* ── fotos, sistema ─────────────────────────────────────── */
    camera: '<path d="M4.5 8.5a2 2 0 0 1 2-2h1.7l1.3-2h5l1.3 2h1.7a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-11a2 2 0 0 1-2-2z"/><circle cx="12" cy="12.5" r="3.4"/>',
    gallery: '<rect x="4" y="5" width="16" height="14" rx="3"/><circle cx="9" cy="10" r="1.4"/><path d="M6 17l4-4 2.5 2.5L16 12l2.5 2.5"/>',
    phone: '<path d="M6.8 4.5l2.7.6 1 3.5-2 1.6a10.5 10.5 0 0 0 5.3 5.3l1.6-2 3.5 1 .6 2.7a1.8 1.8 0 0 1-1.9 2.2A15.5 15.5 0 0 1 4.6 6.4 1.8 1.8 0 0 1 6.8 4.5z"/>',
    settings: '<circle cx="12" cy="12" r="3.2"/><path d="M12 4.2v2.3M12 17.5v2.3M4.2 12h2.3M17.5 12h2.3M6.5 6.5l1.6 1.6M15.9 15.9l1.6 1.6M17.5 6.5l-1.6 1.6M8.1 15.9l-1.6 1.6"/>',
    tools: '<path d="M14.5 6.5a3.8 3.8 0 0 0-5 5L5 16l3 3 4.5-4.5a3.8 3.8 0 0 0 5-5l-2.5 2.5-2-2z"/>',
    game: '<path d="M7.5 8h9a4.5 4.5 0 0 1 4.4 5.4l-.8 3.2a2.2 2.2 0 0 1-3.9.9L14.5 15h-5l-1.7 2.5a2.2 2.2 0 0 1-3.9-.9l-.8-3.2A4.5 4.5 0 0 1 7.5 8z"/><path d="M8.6 11v2M7.6 12h2M15.3 11.4h.1M17.3 12.6h.1"/>',
    vpn: '<path d="M12 4l6.5 2.4v5.1c0 4.3-3.2 7-6.5 8.5-3.3-1.5-6.5-4.2-6.5-8.5V6.4z"/><path d="M9.2 12l2 2 3.6-3.8"/>',
    key: '<circle cx="8.5" cy="12" r="3.5"/><path d="M12 12h8M17 12v3M14.5 12v2.2M20 12v2.2"/>',
    gauge: '<path d="M4.5 16a8.5 8.5 0 1 1 15 0M12 15l3.5-5"/>',
    smarthome: '<path d="M4.5 11.5L12 4.5l7.5 7M6.5 10v9h11v-9M10 19v-5h4v5"/>',
    dating: '<path d="M12 4c2.6 3 4.5 5 4.5 8a4.5 4.5 0 1 1-9 0c0-1.4.5-2.5 1.4-3.7.6.9 1.3 1.4 2.1 1.5C10.8 8 11.2 6 12 4z"/>',
    casa: '<path d="M12 4c2.8 3.4 5 5.7 5 9a5 5 0 1 1-10 0c0-1.5.6-2.8 1.5-4.1.6 1 1.4 1.6 2.4 1.8C10.6 8.6 11 6.3 12 4z"/>',
    delivery: '<path d="M13 5.5L7.5 13h3.4l-1 5.5L15.5 11h-3.4z"/>',
    food: '<path d="M7.5 4.5v5.5a2 2 0 0 0 4 0V4.5M9.5 10v9M15.5 4.5c1.5.6 2 2.4 2 4.5 0 1.6-.6 2.5-2 2.5v7.5"/>',
    uber: '<rect x="5" y="5" width="14" height="14" rx="4"/><circle cx="12" cy="12" r="1.6"/>'
  };

  /* Los sigilos: para las apps que la casa no conoce, un sello
     geométrico DETERMINISTA por nombre — diversidad sin ruido. */
  var SIG = [
    '<circle cx="12" cy="12" r="6.5"/><circle cx="12" cy="5.5" r="1.6" fill="currentColor" stroke="none"/>',
    '<path d="M12 4.5L20 19H4z"/><path d="M12 4.5V19"/>',
    '<path d="M12 4.5L19.5 12 12 19.5 4.5 12z"/><circle cx="12" cy="12" r="1.2" fill="currentColor" stroke="none"/>',
    '<path d="M12 4l7 4v8l-7 4-7-4V8z"/><circle cx="12" cy="12" r="1.4" fill="currentColor" stroke="none"/>',
    '<path d="M4.5 13.5c2-4 4-4 6 0s4 4 6 0"/><circle cx="12" cy="7.5" r="1.2" fill="currentColor" stroke="none"/>',
    '<circle cx="9" cy="9" r="1.2" fill="currentColor" stroke="none"/><circle cx="15" cy="9" r="1.2" fill="currentColor" stroke="none"/><circle cx="9" cy="15" r="1.2" fill="currentColor" stroke="none"/><circle cx="15" cy="15" r="1.2" fill="currentColor" stroke="none"/>',
    '<path d="M12 20a8 8 0 1 1 8-8M12 20a4.5 4.5 0 1 1 4.5-4.5"/>',
    '<path d="M7 4.5h10M7 19.5h10M8 4.5c0 7.5 8 7.5 8 15M16 4.5c0 7.5-8 7.5-8 15"/>',
    '<path d="M12 5v14M5.5 8.5l13 7M18.5 8.5l-13 7"/>',
    '<path d="M18 14.5A7.5 7.5 0 1 1 9.5 6 6 6 0 0 0 18 14.5z"/>',
    '<rect x="5" y="5" width="6" height="6" rx="1.5"/><rect x="13" y="5" width="6" height="6" rx="1.5"/><rect x="5" y="13" width="6" height="6" rx="1.5"/><rect x="13" y="13" width="6" height="6" rx="1.5"/>',
    '<path d="M12 4l1.8 5.2L19 11l-5.2 1.8L12 18l-1.8-5.2L5 11l5.2-1.8z"/>'
  ];

  function norm(s) {
    return String(s || '').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim();
  }
  function hash(s) {
    var h = 0;
    for (var i = 0; i < s.length; i++) h = ((h << 5) - h + s.charCodeAt(i)) | 0;
    return Math.abs(h);
  }

  var EXACT = {
    'whatsapp': 'whatsapp', 'whatsapp business': 'whatsapp', 'telegram': 'telegram',
    'signal': 'signal', 'discord': 'discord', 'messenger': 'messenger',
    'mensajes': 'sms', 'messages': 'sms', 'sms': 'sms', 'textra': 'sms',
    'gmail': 'gmail', 'outlook': 'outlook', 'correo': 'mail', 'mail': 'mail',
    'email': 'mail', 'aquamail': 'mail', 'spark': 'mail', 'protonmail': 'mail',
    'chrome': 'chrome', 'firefox': 'firefox', 'firefox focus': 'firefox',
    'brave': 'brave', 'edge': 'edge', 'opera': 'opera', 'opera mini': 'opera',
    'safari': 'safari', 'navegador': 'browser', 'internet': 'browser',
    'navegante': 'browser', 'duckduckgo': 'browser', 'vivaldi': 'browser',
    'maps': 'maps', 'mapas': 'maps', 'waze': 'waze', 'gps': 'maps',
    'clima': 'weather', 'weather': 'weather', 'accuweather': 'weather',
    'spotify': 'spotify', 'youtube': 'youtube', 'youtube music': 'ytmusic',
    'youtube vr': 'youtube', 'netflix': 'netflix', 'prime video': 'prime',
    'disney+': 'disney', 'hbo': 'play', 'hbo max': 'disney', 'movistar+': 'play',
    'crunchyroll': 'crunchy', 'vlc': 'vlc', 'mx player': 'play',
    'twitch': 'twitch', 'tiktok': 'tiktok', 'snapchat': 'snapchat',
    'instagram': 'instagram', 'threads': 'threads', 'x': 'x', 'twitter': 'x',
    'facebook': 'facebook', 'reddit': 'reddit', 'pinterest': 'pinterest',
    'linkedin': 'linkedin', 'tinder': 'dating', 'bumble': 'dating',
    'hinge': 'dating', 'binance': 'binance', 'coinbase': 'crypto',
    'crypto.com': 'crypto', 'kucoin': 'crypto', 'bybit': 'crypto',
    'revolut': 'revolut', 'paypal': 'wallet', 'bizum': 'bizum',
    'banco': 'banco', 'bank': 'banco', 'caixa': 'banco', 'santander': 'banco',
    'bbva': 'banco', 'sabadell': 'banco', 'ing': 'banco', 'bankinter': 'banco',
    'openbank': 'banco', ' trading 212': 'bolsa', 'trading 212': 'bolsa',
    'etoro': 'bolsa', 'myinvestor': 'bolsa', 'degiro': 'bolsa',
    'amazon': 'amazon', 'amazon shopping': 'amazon', 'aliexpress': 'shopping',
    'temu': 'shopping', 'wallapop': 'shopping', 'mercadolibre': 'cart',
    'ebay': 'cart', 'shein': 'shopping', 'instacart': 'cart',
    'glovo': 'delivery', 'ubereats': 'delivery', 'ubereats:': 'delivery',
    'deliveroo': 'delivery', 'just eat': 'delivery', 'glovoapp': 'delivery',
    'uber': 'uber', 'cabify': 'uber', 'bolt': 'bolt', 'free now': 'uber',
    'duolingo': 'duolingo', 'babbel': 'learn', 'khan academy': 'learn',
    'photomath': 'learn', 'busuu': 'learn', 'memrise': 'learn',
    'notas': 'notes', 'notes': 'notes', 'keep notes': 'keep',
    'notion': 'notes', 'obsidian': 'notes', 'evernote': 'notes',
    'todoist': 'tasks', 'ticktick': 'tasks', 'trello': 'tasks',
    'google tasks': 'tasks', 'any.do': 'tasks', 'microsoft to do': 'tasks',
    'calendar': 'calendar', 'calendario': 'calendar', 'google calendar': 'calendar',
    'agenda': 'calendar', 'reloj': 'clock', 'clock': 'clock',
    'alarma': 'clock', 'despertador': 'clock',
    'calculadora': 'calculator', 'calculator': 'calculator',
    'drive': 'cloud', 'google drive': 'cloud', 'dropbox': 'cloud',
    'onedrive': 'cloud', 'mega': 'cloud', 'box': 'cloud',
    'files': 'files', 'files by google': 'files', 'explorador': 'files',
    'file manager': 'files', 'solid explorer': 'files', 'astro': 'files',
    'translate': 'translate', 'traductor': 'translate', 'google translate': 'translate',
    'camara': 'camera', 'camera': 'camera', 'camara open camera': 'camera',
    'open camera': 'camera', 'candy camera': 'camera', 'prox camera': 'camera',
    'fotos': 'gallery', 'google fotos': 'gallery', 'photos': 'gallery',
    'galeria': 'gallery', 'simple gallery': 'gallery', 'snapseed': 'gallery',
    'lightroom': 'gallery', 'picsart': 'gallery',
    'telefono': 'phone', 'phone': 'phone', 'telefono por google': 'phone',
    'contactos': 'contacts', 'contacts': 'contacts',
    'ajustes': 'settings', 'settings': 'settings', 'configuracion': 'settings',
    'shazam': 'shazam', 'soundcloud': 'soundcloud', 'deezer': 'deezer',
    'tidal': 'music', 'apple music': 'music', 'amazon music': 'music',
    'podcast': 'podcast', 'podcasts': 'podcast', 'spotify podcasts': 'podcast',
    'audible': 'podcast', 'ivoox': 'podcast', 'pocket casts': 'podcast',
    'steam': 'game', 'steam link': 'game', 'xbox': 'game', 'geforce now': 'game',
    'termux': 'terminal', 'juicessh': 'terminal',
    'nordvpn': 'vpn', 'proton vpn': 'vpn', 'vpn': 'vpn',
    'speedtest': 'gauge', 'speed test': 'gauge', 'fastdotcom': 'gauge',
    'bitwarden': 'key', '1password': 'key', 'lastpass': 'key',
    'news': 'news', 'noticias': 'news', 'google news': 'news',
    'flipboard': 'news', 'feedly': 'news', '-pocket': 'news', 'pocket': 'news',
    'libros': 'books', 'google play libros': 'books', 'books': 'books',
    'kindle': 'books', 'moon+ reader': 'books',
    'google': 'browser', 'google play': 'browser', 'play store': 'browser',
    'mi home': 'smarthome', 'xiaomi home': 'smarthome', 'tuya smart': 'smarthome',
    'google home': 'smarthome', 'alexa': 'smarthome',
    'strava': 'run', 'nike run club': 'run', 'adidas running': 'run',
    'google fit': 'health', 'fitbit': 'health', 'samsung health': 'health',
    'health': 'health', 'mi salud': 'health', 'headspace': 'sleep',
    'calm': 'sleep', 'sleep cycle': 'sleep', 'sleep as android': 'sleep',
    'flo': 'health', 'clue': 'health', 'myfitnesspal': 'health',
    'water reminder': 'water', 'waterllama': 'water', 'agua': 'water',
    'liferea': 'news', 'whatsapp beta': 'whatsapp', 'wechat': 'chat',
    'line': 'chat', 'viber': 'chat', 'imo': 'chat', 'textnow': 'sms',
    'google meet': 'video', 'zoom': 'video', 'teams': 'video',
    'microsoft teams': 'video', 'skype': 'video', 'webex': 'video',
    'word': 'notes', 'docs': 'notes', 'google docs': 'notes',
    'excel': 'calculator', 'sheets': 'calculator', 'google sheets': 'calculator',
    'slides': 'play', 'powerpoint': 'play', 'canva': 'gallery',
    'mi mover': 'tools', 'quickshare': 'cloud', 'nearby share': 'cloud',
    'android auto': 'car', 'waze carpool': 'waze', 'moovit': 'transit',
    'citymapper': 'transit', 'metro': 'transit', 'renfe': 'travel',
    'iryo': 'travel', 'skyscanner': 'travel', 'booking': 'travel',
    'airbnb': 'travel', 'expedia': 'travel',
    'mercado pago': 'wallet', 'google wallet': 'wallet', 'apple pay': 'wallet',
    'samsung pay': 'wallet', 'wallet by google': 'wallet',
    'gasbuddy': 'car', 'repsol': 'car', 'cepsa': 'car',
    'temu shopping': 'shopping', 'wish': 'shopping', 'alibaba': 'shopping',
    'avito': 'cart', 'milanuncios': 'cart', 'wallapop compra': 'shopping',
    'jobted': 'work', 'indeed': 'work', 'linkedin job search': 'linkedin',
    'infojobs': 'work', 'glassdoor': 'work'
  };

  var BRANDS = [
    ['whatsapp', 'whatsapp'], ['telegram', 'telegram'], ['messenger', 'messenger'],
    ['instagram', 'instagram'], ['tiktok', 'tiktok'], ['snapchat', 'snapchat'],
    ['facebook', 'facebook'], ['twitter', 'x'], ['linkedin', 'linkedin'],
    ['pinterest', 'pinterest'], ['reddit', 'reddit'], ['threads', 'threads'],
    ['spotify', 'spotify'], ['soundcloud', 'soundcloud'], ['shazam', 'shazam'],
    ['deezer', 'deezer'], ['youtube', 'youtube'], ['netflix', 'netflix'],
    ['prime video', 'prime'], ['disney', 'disney'], ['hbo', 'play'],
    ['crunchyroll', 'crunchy'], ['twitch', 'twitch'], ['vlc', 'vlc'],
    ['chrome', 'chrome'], ['firefox', 'firefox'], ['brave', 'brave'],
    ['edge', 'edge'], ['opera', 'opera'], ['waze', 'waze'], ['maps', 'maps'],
    ['binance', 'binance'], ['coinbase', 'crypto'], ['revolut', 'revolut'],
    ['paypal', 'wallet'], ['bizum', 'bizum'], ['santander', 'banco'],
    ['bbva', 'banco'], ['caixa', 'banco'], ['ing ', 'banco'], ['sabadell', 'banco'],
    ['bankinter', 'banco'], ['openbank', 'banco'], ['etoro', 'bolsa'],
    ['degiro', 'bolsa'], ['trading', 'bolsa'], ['amazon', 'amazon'],
    ['aliexpress', 'shopping'], ['temu', 'shopping'], ['wallapop', 'shopping'],
    ['ebay', 'cart'], ['mercadolibre', 'cart'], ['glovo', 'delivery'],
    ['ubereats', 'delivery'], ['ubereats', 'delivery'], ['deliveroo', 'delivery'],
    ['just eat', 'delivery'], ['uber', 'uber'], ['cabify', 'uber'],
    ['duolingo', 'duolingo'], ['babbel', 'learn'], ['khan', 'learn'],
    ['notion', 'notes'], ['obsidian', 'notes'], ['evernote', 'notes'],
    ['todoist', 'tasks'], ['ticktick', 'tasks'], ['trello', 'tasks'],
    ['keep', 'keep'], ['dropbox', 'cloud'], ['onedrive', 'cloud'],
    ['mega', 'cloud'], ['drive', 'cloud'], ['termux', 'terminal'],
    ['duolingo', 'duolingo'], ['strava', 'run'], ['fitbit', 'health'],
    ['calm', 'sleep']
  ];

  var FAMS = [
    [/juego|juegos|game|gaming|clash|brawl|craft|royale|candy|puzzle|chess|sudoku|ajedrez|solitaire|solitario|emulador|roblox|fortnite|among/i, 'game'],
    [/video|stream|peli|cine|twitch|vimeo|reel|netflix|hbo|disney|prime|crunchy|anime|manga|reproductor|player|teatro|tv/i, 'video'],
    [/music|m\xfasica|musica|audio|radio|mp3|shazam|soundcloud|tidal|deezer|winamp|sonido/i, 'music'],
    [/redes|social|forum|foro|mastodon|bluesky|friend/i, 'social'],
    [/chat|mensaj|messenger|sms|wasap|whats|discord|slack|teams|telegram|signal|conversa/i, 'chat'],
    [/foto|photo|c[aá]mara|camara|camera|galer|gallery|snapseed|lightroom|picsart|collage|editor de im/i, 'camera'],
    [/navegad|browser|explorador web|internet|firefox|safari|navegante/i, 'browser'],
    [/correo|mail|email|gmail|outlook|spark|proton/i, 'mail'],
    [/compra|tienda|shop|store|outlet|wallapop|temu|aliexpress|mercadolibre|moda|zapatos|ropa/i, 'shopping'],
    [/banco|bank|banca|finanz|cripto|crypto|bolsa|trading|dinero|bizum|cajero|fintech|seguros|aseguradora|n26|holm|mycard/i, 'banco'],
    [/nota|agenda|diario|journal|tarea|todo|lista|documento|docs|notion|obsidian|evernote|memo|apunte/i, 'notes'],
    [/nube|archivo|file|gestor|drive|dropbox|onedrive|mega|backup|copia/i, 'cloud'],
    [/mapa|metro|rutas?|gps|waze|uber|cabify|citymapper|moovit|navegaci|bicis?|parking|aparcamiento/i, 'maps'],
    [/clima|weather|meteorol|lluvia|pron[oó]stico|accuweather|nieve|viento/i, 'weather'],
    [/aprend|curso|idioma|clase|estudi|academy|universidad|escolar|examen|matem|ingl[eé]s|franc[eé]s|alem[aá]n/i, 'learn'],
    [/salud|fitness|gym|gimnasio|deporte|sport|correr|carrera|pasos|sue[ñn]o|sleep|meditaci|mente|periodo|ciclo|agua|strava|entrena|peso|dieta|kcal/i, 'health'],
    [/tel[eé]fono|telefono|llamad|marcac|contactos|dialer|phone|agenda telef/i, 'phone'],
    [/reloj|clock|alarm|despertador|cron[oó]metro|temporizador|hora/i, 'clock'],
    [/calendario|calendar|agenda de|eventos|citas/i, 'calendar'],
    [/calculadora|calc|convertidor|unidad/i, 'calculator'],
    [/traductor|translate|idiomas|diccionario/i, 'translate'],
    [/viaje|vuelo|avion|hotel|reserva|booking|airbnb|tren|renfe|avi[oó]n|aerol/i, 'travel'],
    [/comida|restaurante|food|delivery|reparto|pedido|glovo|hambre|receta|cocina/i, 'delivery'],
    [/seguridad|antivirus|vpn|contrase|password|privacidad|protecci/i, 'vpn'],
    [/terminal|consola|ssh|linux|shell|c[oó]digo|code|editor|programaci|dev|python|git/i, 'terminal'],
    [/noticia|news|revista|prensa|peri[oó]dico|art[ií]culo|lectura|lector|rss/i, 'news'],
    [/libro|book|lectura|kindle|ebook|biblioteca/i, 'books'],
    [/podcast|radio|audiolibro|audible|episodio/i, 'podcast'],
    [/casa|hogar|smart|dom[oó]tica|iot|bombilla|termostato|enchufe|aspirador/i, 'smarthome'],
    [/herra|tool|limpieza|scanner|esc[aá]ner|pdf|zip|compresor|utilidad|medidor/i, 'tools'],
    [/trabajo|job|empleo|oficina|word|excel|powerpoint|office|cv|curriculum|freelance/i, 'work']
  ];

  var PKG_EXACT = {
    'com.whatsapp': 'whatsapp', 'com.whatsapp.w4b': 'whatsapp',
    'org.telegram.messenger': 'telegram', 'org.thoughtcrime.securesms': 'signal',
    'com.discord': 'discord', 'com.facebook.orca': 'messenger',
    'com.google.android.gm': 'gmail', 'com.microsoft.office.outlook': 'outlook',
    'com.android.chrome': 'chrome', 'org.mozilla.firefox': 'firefox',
    'com.brave.browser': 'brave', 'com.microsoft.emmx': 'edge',
    'com.opera.browser': 'opera', 'com.instagram.android': 'instagram',
    'com.zhiliaoapp.musically': 'tiktok', 'com.snapchat.android': 'snapchat',
    'com.twitter.android': 'x', 'com.facebook.katana': 'facebook',
    'com.reddit.frontpage': 'reddit', 'com.pinterest': 'pinterest',
    'com.linkedin.android': 'linkedin', 'com.spotify.music': 'spotify',
    'com.google.android.youtube': 'youtube', 'com.google.android.apps.youtube.music': 'ytmusic',
    'com.netflix.mediaclient': 'netflix', 'com.amazon.avod.thirdpartyclient': 'prime',
    'com.disney.disneyplus': 'disney', 'com.crunchyroll.crunchyroid': 'crunchy',
    'com.ubercab': 'uber', 'com.cabify.rider': 'uber', 'com.bolt.consumer': 'bolt',
    'com.google.android.apps.maps': 'maps', 'com.waze': 'waze',
    'com.binance.dev': 'binance', 'com.coinbase.android': 'crypto',
    'com.revolut.revolut': 'revolut', 'com.paypal.android.p2pmobile': 'wallet',
    'com.duolingo': 'duolingo', 'com.shazam.android': 'shazam',
    'com.soundcloud.android': 'soundcloud', 'com.deezer.android.app': 'deezer',
    'com.tencent.mm': 'chat', 'com.valhallaparty.brawlstars': 'game',
    'com.supercell.clashofclans': 'game', 'com.mojang.minecraftpe': 'game',
    'com.roblox.client': 'game', 'com.termux': 'terminal',
    'com.nordvpn.android': 'vpn', 'org.mozilla.firefoxvpn': 'vpn',
    'com.cloudflare.onedotonedotonedotone': 'vpn',
    'com.sec.android.app.sbrowser': 'browser', 'com.android.dialer': 'phone',
    'com.google.android.dialer': 'phone', 'com.google.android.contacts': 'contacts',
    'com.google.android.deskclock': 'clock', 'com.sec.android.app.clockpackage': 'clock',
    'com.android.calendar': 'calendar', 'com.google.android.calendar': 'calendar',
    'com.google.android.calculator': 'calculator', 'com.sec.android.app.popupcalculator': 'calculator',
    'com.google.android.apps.docs': 'notes', 'com.google.android.apps.keep': 'keep',
    'com.google.android.apps.photos': 'gallery', 'com.sec.android.gallery3d': 'gallery',
    'com.google.android.apps.documents': 'files', 'com.google.android.apps.translate': 'translate',
    'com.google.android.gm.lite': 'mail', 'com.google.android.apps.maps.lite': 'maps',
    'com.google.android.apps.bard': 'browser', 'com.android.settings': 'settings',
    'com.miui.securitycenter': 'tools', 'com.miui.home': 'smarthome'
  };

  function pkgGlot(pkg) {
    if (!pkg) return null;
    var p = String(pkg).toLowerCase();
    if (PKG_EXACT[p]) return PKG_EXACT[p];
    for (var i = 0; i < FAMS.length; i++) if (FAMS[i][0].test(p)) return FAMS[i][1];
    if (/^com\.google\.android\./.test(p)) return 'tools';
    if (/^com\.android\./.test(p) || /^com\.sec\./.test(p) || /^com\.samsung\./.test(p)) return 'settings';
    if (/^com\.xiaomi\./.test(p) || /^com\.miui\./.test(p)) return 'settings';
    if (/^com\.huawei\./.test(p)) return 'settings';
    return null;
  }

  var PKG_LABEL = {};
  try {
    if (window.FuegoNative && window.FuegoNative.available() === '1') {
      var apps = JSON.parse(window.FuegoNative.getApps() || '[]');
      for (var ai = 0; ai < apps.length; ai++) {
        var g = pkgGlot(apps[ai] && apps[ai].pkg);
        if (g) PKG_LABEL[norm(apps[ai].label)] = g;
      }
    }
  } catch (e) { /* mejor esfuerzo */ }

  function glifo(label) {
    var t = String(label || '').trim();
    if (!t) return 'casa';
    var low = norm(t);
    if (EXACT[low]) return EXACT[low];
    if (PKG_LABEL[low]) return PKG_LABEL[low];
    for (var i = 0; i < BRANDS.length; i++) {
      if (typeof BRANDS[i][0] === 'string' && low.indexOf(BRANDS[i][0]) > -1) return BRANDS[i][1];
    }
    for (var j = 0; j < FAMS.length; j++) if (FAMS[j][0].test(low)) return FAMS[j][1];
    return 'sigil:' + (SIG.length ? SIG[hash(low) % SIG.length] : SIG[0]);
  }

  function svgDe(clave) {
    var body;
    if (clave.indexOf('sigil:') === 0) body = clave.slice(6);
    else body = GL[clave] || GL.casa;
    return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" ' +
      'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + body + '</svg>';
  }

  var sellados = new WeakSet();
  function sellar() {
    var celdas = document.querySelectorAll('.dr-ico, .dr-ico-real, .r80-fav-ico');
    for (var i = 0; i < celdas.length; i++) {
      (function (cell) {
        if (sellados.has(cell)) return;
        sellados.add(cell);
        try {
          var row = cell.closest('.dr-row, .muro-row, [class*="dr-row"], [class*="muro"], .fav-row');
          var lab = row ? row.querySelector('.label') : null;
          var name = lab ? lab.textContent : '';
          while (cell.firstChild) cell.removeChild(cell.firstChild);
          cell.insertAdjacentHTML('beforeend', svgDe(glifo(name)));
        } catch (e) { /* mejor esfuerzo */ }
      })(celdas[i]);
    }
  }

    /* ════════════════════════════════════════════════════════════
     3 · LOS SWIPES NATIVOS — v13.9.0 «LA CASA VELOZ»
     Orden del Director: la manera más rápida y fluida. El telar
     de arrastre murió (su clon de pantalla costaba un frame por
     gesto): la casa ya nació con swipes nativos instantáneos —
     → cajón · ← liga · ↑ búsqueda · ↓ desde arriba de la lista
     vuelve — y la transición viste a .26s. Seda pura, cero enganches.
     ══════════════════════════════════════════════════════════════ */


  /* ════════════════════════════════════════════════════════════
     4 · LA ATMÓSFERA ENTERA
     El fondo que el Director eligió para su casa viste también
     el cajón y la búsqueda rápida.
     ════════════════════════════════════════════════════════════ */

  function reflejarTema() {
    var b = 'negro';
    try {
      var hw = document.querySelector('.home-wrap');
      var m = hw ? (hw.className.match(/theme-([a-z-]+)/) || null) : null;
      if (m) b = m[1];
      else {
        var st = JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}');
        b = st.homeBg || 'negro';
      }
    } catch (e) {}
    var actual = document.documentElement.getAttribute('data-tema');
    if (actual !== b) document.documentElement.setAttribute('data-tema', b);
  }

  try {
    var _setTema = Storage.prototype.setItem;
    Storage.prototype.setItem = function (k, v) {
      _setTema.call(this, k, v);
      if (k === 'fuego_preview_state_r39') setTimeout(reflejarTema, 40);
    };
  } catch (e) {}

  /* ════════════════════════════════════════════════════════════
     5 · EL RIEL AL PIE DE LA PRIMERA APP
     ════════════════════════════════════════════════════════════ */

  function riel() {
    var dr2 = document.querySelector('.dr2');
    if (!dr2) return;
    var rail = dr2.querySelector('.dr-rail');
    var sc = dr2.querySelector('.dr-scroll');
    if (!rail || !sc) return;
    var fila = sc.querySelector('.dr-row');
    if (!fila) return;
    var r2 = dr2.getBoundingClientRect();
    var rf = fila.getBoundingClientRect();
    var rs = sc.getBoundingClientRect();
    var top = (rf.top - rs.top) + sc.scrollTop + (rs.top - r2.top) - 4;
    if (isFinite(top) && top > 80 && top < (window.innerHeight - 120)) {
      var px = Math.round(top) + 'px';
      if (rail.style.getPropertyValue('--r89-top') !== px) {
        rail.style.setProperty('--r89-top', px);
      }
    }
  }

  /* el cajón nace con alturas estimadas (content-visibility): el riel
     se afirma en varios latidos hasta que la lista respira de verdad */
  function rielFirme() {
    var t = [0, 90, 240, 520, 950];
    for (var i = 0; i < t.length; i++) {
      (function (ms) {
        setTimeout(function () { try { riel(); } catch (e) {} }, ms);
      })(t[i]);
    }
  }

  /* ════════════════════════════════════════════════════════════
     6 · LA LIGA AL INSTANTE — el canon se pide en el primer frame
     ════════════════════════════════════════════════════════════ */

  function canonVigia() {
    var host = document.querySelector('.canon-host');
    if (!host || host.__t89mo) return;
    host.__t89mo = 1;
    try {
      new MutationObserver(function () {
        if (host.style.display !== 'none' && !host.__t89open) {
          host.__t89open = 1;
          try { window.__fuegoCanonNativo && window.__fuegoCanonNativo('liga'); } catch (e) {}
          setTimeout(function () { host.__t89open = 0; }, 900);
        }
      }).observe(host, { attributes: true, attributeFilter: ['style'] });
    } catch (e) {}
  }

  /* ════════════════════════════════════════════════════════════
     EL VIGÍA ÚNICO — una sola MutationObserver para todas las leyes
     ════════════════════════════════════════════════════════════ */

  var MO_SELECTOR = '.home-wrap,.home-clock,.home-date,.home-anchor,.dr2,.dr-ico,.dr-ico-real,.r80-fav-ico,.canon-host,.f-screen';

  function relevante(muts) {
    for (var i = 0; i < muts.length; i++) {
      var m = muts[i];
      if (m.type === 'childList') {
        var nodes = m.addedNodes;
        for (var j = 0; j < nodes.length; j++) {
          var n = nodes[j];
          if (n.nodeType !== 1) continue;
          /* los clones del medidor viven un instante y NO cuentan:
             ya se fueron del DOM cuando el vigía despierta (la ley
             de la medición jamás dispara la ley — adiós al bucle) */
          if (!n.isConnected) continue;
          if (n.__t89medidor) continue;
          if (n.matches && n.matches(MO_SELECTOR)) return true;
          if (n.querySelector && n.querySelector(MO_SELECTOR)) return true;
        }
      } else if (m.type === 'characterData') {
        var p = m.target.parentElement;
        if (p && p.closest && p.closest('.home-clock,.home-date')) return true;
      } else if (m.type === 'attributes') {
        /* solo el ESTILO vivo manda: los cambios de clase son cosa
           de React y de las leyes viejas, no de esta */
        if (m.attributeName !== 'style') continue;
        var t = m.target;
        if (t && t.matches && (t.matches('.home-clock,.home-date,.home-top') ||
            t.matches('.canon-host'))) return true;
      }
    }
    return false;
  }

  /* v15.12.0 · EL GUARD DEL VIGÍA — orden del Director: «la home se
     sigue recalculando (moviéndose)». Causa medida en banco: el
     vigía se dispara con cada tick del reloj Y con sus PROPIAS
     escrituras de style (attributeFilter: style) — el bucle
     leyesSync→style→vigía→leyesSync corría en círculo suave para
     siempre. Ahora lo que escriben las leyes no vuelve a
     despertarlas (bandera __t89enLey con finally). */
  var __t89enLey = false;
  var mo = new MutationObserver(function (muts) {
    if (__t89enLey) return;
    if (!relevante(muts)) return;
    __t89enLey = true;
    try {
      leyesSync();
      sellar();
      riel();
      if (document.querySelector('.dr2') && !document.querySelector('.dr2').__t89riel) {
        document.querySelector('.dr2').__t89riel = 1;
        rielFirme();
      }
      reflejarTema();
      canonVigia();
    } finally { __t89enLey = false; }
  });
  mo.observe(document.body || document.documentElement, {
    childList: true, subtree: true, characterData: true,
    attributes: true, attributeFilter: ['style', 'class']
  });

  /* arranque sereno */
  try { leyesSync(); } catch (e) {}
  try { sellar(); } catch (e) {}
  try { riel(); } catch (e) {}
  try { reflejarTema(); } catch (e) {}
  try { canonVigia(); } catch (e) {}
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', function () {
      try { leyesSync(); sellar(); riel(); reflejarTema(); canonVigia(); } catch (e) {}
    });
  }
  try {
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(function () { try { leyesSync(); } catch (e) {} });
    }
  } catch (e) {}
  window.addEventListener('resize', function () {
    try { leyesSync(); riel(); } catch (e) {}
  }, { passive: true });

  /* el latido de instalación de lo que monta tarde */
  var latidos = [120, 420, 1200, 2600];
  for (var li = 0; li < latidos.length; li++) {
    (function (t) {
      setTimeout(function () {
        try { leyesSync(); sellar(); riel();
              if (document.querySelector('.dr2') && !document.querySelector('.dr2').__t89riel) {
                document.querySelector('.dr2').__t89riel = 1; rielFirme();
              }
              reflejarTema(); canonVigia(); } catch (e) {}
      }, t);
    })(latidos[li]);
  }
  setInterval(function () {
    try { canonVigia(); } catch (e) {}
  }, 2500);
})();

/* ════════════════════════════════════════════════════════════════
   v13.10 · DOS LEYES MÁS (ronda 14) — en IIFE propio, sin tocar
   el telar de arriba: el cielo de verdad y la foto a su talla.
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';

  /* ── LA LEY DEL CIELO ──────────────────────────────────────────
     Mandato del Director: TODAS las pantallas nacen debajo del reloj,
     menos la home y la búsqueda rápida (esas quedan como están, tras
     el cielo, transparentes). El borde de arriba se SIMULA: el aire
     queda del color de la app. El :has() del CSS no siempre vive en
     el WebView — esta clase sí. */
  function cielo() {
    try {
      /* v13.15 · EL CIELO QUE SE AUTOCURA — el motor nativo escribe
         --fuego-sat en el <html> del WebView. Si cualquier cosa lo
         retirara (un borrado del atributo style, una rehidratación
         agresiva), las pantallas caerían al suelo de 34px y el aire
         de arriba quedaba negro — sobre todo con la barra escondida.
         La ley recuerda el último cielo que vio y lo devuelve al
         instante si desaparece: ni un frame con el aire perdido. */
      try {
        var st = document.documentElement.style;
        var v = st.getPropertyValue('--fuego-sat');
        if (v) {
          window.__r89sat = v;
        } else if (window.__r89sat) {
          st.setProperty('--fuego-sat', window.__r89sat);
        }
      } catch (e2) {}
      var anchor = document.querySelector('.f-anim-fade-up');
      if (!anchor) return;
      var nativo = document.documentElement.classList.contains('fp-native');
      if (!nativo) { if (anchor.dataset.r89cielo) delete anchor.dataset.r89cielo; return; }
      var safe = anchor.querySelector(':scope > .f-safe') || anchor.firstElementChild;
      if (!safe) return;
      var hijo = safe.firstElementChild;
      var clases = ((hijo && hijo.className) || '') + ' ' + (safe.className || '');
      var exenta = /(^|\s)(home-wrap|qs2)(\s|$)/.test(clases);
      /* data- y no class: ningún vigía lo escucha — cero bucles */
      var quiero = !exenta;
      if (quiero !== (anchor.dataset.r89cielo === '1')) anchor.dataset.r89cielo = quiero ? '1' : '';
    } catch (e) {}
  }

  /* ── LA LEY DE LA TALLA ────────────────────────────────────────
     La foto motivadora ya no vive presa del 4:3: el marco adopta el
     aspecto REAL de la foto (entre 0.46 y 2.35), así una 9:16 se ve
     ENTERA — sin recorte automático ni márgenes negros. El marco
     sigue cabiendo en el espacio de la home (el tope por altura se
     recalcula con el aspecto). El editor de encuadre hereda el ratio
     del marco vivo — «FOTO ENTERA» pasa a ser la verdad. */
  function talla() {
    /* v14.11.3 · IGUAL QUE LA CASA — esta ley ha muerto: el marco
       ya NO adopta el aspecto de la foto. El marco de la casa (4:3,
       o el área entera en GRANDE) es el mismo para FOTO ENTERA y
       para el ENCUADRE: la foto se adapta al marco, jamás al revés.
       Esta ley solo limpia restos que versiones viejas dejaran. */
    try {
      var marco = document.querySelector('.home-anchor .anchor-photo');
      if (marco && marco.style.aspectRatio) marco.style.aspectRatio = '';
      if (marco && marco.style.width) marco.style.width = '';
    } catch (e) {}
  }

  /* ── LA LEY DE LA TECLA (v13.11) ──────────────────────────────
     La búsqueda rápida se pliega sobre el teclado SIN depender del
     :has() del WebView (que no siempre vive): cuando la rosa está
     escribiendo o el buscador tiene el foco, la ley marca la pantalla
     (data-r89tecla) y su contenedor (que se pinta del color del tema:
     el hueco del pliegue nunca enseña el negro del cuerpo). */
  function tecla() {
    try {
      var safe = document.querySelector('.f-safe.qs2');
      if (!safe) return;
      var t = safe.querySelector('.qs2-inner.typing, .qs2-capsule.focused');
      var quiero = !!t;
      if (quiero !== (safe.dataset.r89tecla === '1')) safe.dataset.r89tecla = quiero ? '1' : '';
      var ancla = safe.parentElement;
      if (ancla && quiero !== (ancla.dataset.r89tecla === '1')) {
        ancla.dataset.r89tecla = quiero ? '1' : '';
      }
    } catch (e) {}
  }

  /* ── LA LEY DEL BORDE (v13.12) ───────────────────────────────
     Mandato del Director: en la HOMESCREEN el borde del sistema
     (batería, wifi, reloj) DESAPARECE — la casa queda tal cual la
     ama, solo que más limpia. En TODAS las demás pantallas el borde
     se mantiene. La ley mira la pantalla viva y le cuenta la verdad
     al motor nativo por el canal del telar: quien quiera ver la
     batería, desliza desde arriba (la barra vuelve un instante,
     como la de navegación). */
  function borde() {
    try {
      if (!document.documentElement.classList.contains('fp-native')) return;
      if (!window.FuegoFlutter || !window.FuegoFlutter.postMessage) return;
      var canon = document.querySelector('.canon-host');
      var canonOn = !!(canon && canon.style && canon.style.display !== 'none');
      var enHome = !canonOn;
      if (enHome) {
        var anchor = document.querySelector('.f-anim-fade-up');
        var clases = '';
        if (anchor) {
          var safe = anchor.querySelector(':scope > .f-safe');
          if (safe) {
            var hijo = safe.firstElementChild;
            clases = ((hijo && hijo.className) || '') + ' ' + (safe.className || '');
          }
        }
        enHome = /(^|\s)home-wrap(\s|$)/.test(clases);
      }
      var oculto = enHome;
      if (window.__r89borde !== oculto) {
        window.__r89borde = oculto;
        window.FuegoFlutter.postMessage(
          JSON.stringify({ t: 'borde', oculto: oculto }));
      }
    } catch (e) {}
  }

  /* v13.13 · EL CIELO A TU GUSTO — la r90 (LA BARRA DE ESTADO en
     AJUSTES · VISUAL) llama a esta puerta cuando el Director cambia
     la elección: la ley re-afirma su verdad al instante y el motor
     nativo re-aplica el cielo con el nuevo deseo. */
  try {
    window.__r89afirmaBorde = function () {
      try {
        window.__r89borde = null;
        borde();
      } catch (e) {}
    };
  } catch (e) {}

  function leyes14() { try { cielo(); talla(); tecla(); borde(); } catch (e) {} }

  /* el vigía de esta ronda: React remonta pantallas donde no se le
     espera — en vez de perseguir nodos, un latido sereno (cada 380 ms,
     dos querySelectors y un toggle: nada) MÁS un observador de clases
     en el body entero. La ley nunca se queda ciega. */
  function vigilar() {
    var body = document.body || document.documentElement;
    if (body) mo.observe(body, { childList: true, subtree: true, attributes: true, attributeFilter: ['class'] });
  }
  var mo = new MutationObserver(function () { leyes14(); });
  vigilar();
  leyes14();
  [120, 420, 1200, 2600].forEach(function (t) {
    setTimeout(function () { vigilar(); leyes14(); }, t);
  });
  setInterval(function () { leyes14(); }, 380);
  /* las fotos que cargan tarde también piden su talla */
  document.addEventListener('load', function (ev) {
    try {
      if (ev.target && ev.target.tagName === 'IMG') talla();
    } catch (e) {}
  }, true);
  window.addEventListener('resize', function () { leyes14(); }, { passive: true });
})();

