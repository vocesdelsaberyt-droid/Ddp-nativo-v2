/* ════════════════════════════════════════════════════════════════
   FUEGO R80 · LA CASA, ELIGE — sobre LA .73 DEL DIRECTOR.
   La .73 compilada queda intacta: esto solo viste.
     · LA HOME .73 PURA: la línea divisoria ENCIMA de la foto.
     · LA LEY DE ICONOS v2 (49 mundos, de R78, se conserva).
     · EL CANON A SANGRE (de R77/R78, se conserva).
     · LAS PUERTAS DEL DIRECTOR en Ajustes → DESARROLLO.
     · NUEVO · PERSONALIZAR LA CASA (FUNCIONES): el vestidor —
       LA PREDETERMINADA + los presets de la casa, vestidos por
       la UI REAL de la app. Y EL CÓDIGO para llevarla a otro
       móvil. El editor a pulso de R79 murió entero.
   Cero bucles caros: un observador aplazado, como la casa manda.
   ════════════════════════════════════════════════════════════════ */
(function () {


  'use strict';
  if (window.__r80) return; // idempotente
  window.__r80 = true;

  /* ── 0 · EL AJUSTE SEGURO (de R76/R77, probado) ───────────────── */
  try {
    var fitCheck = function () {
      var nat = false;
      try { nat = !!(window.FuegoNative && window.FuegoNative.available() === '1'); } catch (eN) {}
      var mob = false;
      try { mob = window.matchMedia('(max-width: 900px)').matches; } catch (eM) {}
      var dc = document.documentElement.classList;
      if (nat || mob) dc.add('fp-fit');
      if (nat) dc.add('fp-native');
    };
    fitCheck();
    window.addEventListener('resize', fitCheck);
    setTimeout(fitCheck, 350);
  } catch (e) { /* mejor esfuerzo */ }

  /* ── 1 · LOS 49 MUNDOS — trazos de la casa (24×24 · 1.7 · round) */
  var P = {
    phone: '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6A19.79 19.79 0 0 1 2.12 4.18 2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92z"/>',
    chat: '<path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/>',
    social: '<circle cx="12" cy="12" r="4"/><path d="M16 8v5a3 3 0 0 0 6 0v-1a10 10 0 1 0-3.92 7.94"/>',
    camera: '<path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"/><circle cx="12" cy="13" r="4"/>',
    image: '<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="M21 15l-5-5L5 21"/>',
    video: '<path d="m22 8-6 4 6 4V8z"/><rect x="1" y="5" width="15" height="14" rx="2"/>',
    music: '<path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/>',
    podcast: '<circle cx="12" cy="12" r="2"/><path d="M16.24 7.76a6 6 0 0 1 0 8.49M7.76 16.25a6 6 0 0 1 0-8.49M19.07 4.93a10 10 0 0 1 0 14.14M4.93 19.07a10 10 0 0 1 0-14.14"/>',
    radio: '<path d="M4.9 19.1C1 15.2 1 8.8 4.9 4.9"/><path d="M7.8 16.2c-2.3-2.3-2.3-6.1 0-8.5"/><circle cx="12" cy="12" r="2"/><path d="M16.2 7.7c2.3 2.3 2.3 6.1 0 8.5"/><path d="M19.1 4.9C23 8.8 23 15.2 19.1 19.1"/>',
    browser: '<circle cx="12" cy="12" r="10"/><path d="M2 12h20"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/>',
    mail: '<rect x="2" y="4" width="20" height="16" rx="2"/><path d="m22 7-10 5L2 7"/>',
    map: '<path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/>',
    weather: '<circle cx="9" cy="8" r="3"/><path d="M9 2.5v1.4M3.9 8H2.5M4.8 3.8l1 1M13.2 3.8l-1 1"/><path d="M8 19a4.3 4.3 0 0 1-.5-8.6 5.4 5.4 0 0 1 10.6 1.3A3.5 3.5 0 0 1 17.8 19z"/>',
    calendar: '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
    clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
    alarm: '<path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/>',
    calculator: '<rect x="4" y="2" width="16" height="20" rx="2"/><path d="M8 6h8"/><path d="M8 10h.01M12 10h.01M16 10h.01M8 14h.01M12 14h.01M16 14h.01M8 18h.01M12 18h.01M16 18h.01"/>',
    note: '<path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"/>',
    folder: '<path d="M22 19a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h5l2 3h9a2 2 0 0 1 2 2z"/>',
    cloud: '<path d="M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z"/>',
    shopping: '<path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><path d="M3 6h18"/><path d="M16 10a4 4 0 0 1-8 0"/>',
    game: '<rect x="2" y="6" width="20" height="12" rx="4"/><path d="M6 11h4M8 9v4"/><path d="M15 11h.01M18 9h.01"/>',
    bank: '<path d="M3 21h18M5 18V9M9.5 18V9M14.5 18V9M19 18V9"/><path d="M2 10h20L12 3 2 10z"/>',
    money: '<rect x="1" y="4" width="22" height="16" rx="2"/><path d="M1 10h22"/>',
    wallet: '<path d="M21 12V7H5a2 2 0 0 1 0-4h14v4"/><path d="M3 5v14a2 2 0 0 0 2 2h16v-5"/><path d="M18 12a2 2 0 0 0 0 4h4v-4z"/>',
    crypto: '<path d="M12 2 20 6.7v10.6L12 22 4 17.3V6.7L12 2z"/><path d="M7 14l2.2-2.8 2.2 2.8 2.6-3.7"/>',
    food: '<path d="M3 2v7c0 1.1.9 2 2 2h4a2 2 0 0 0 2-2V2"/><path d="M7 2v20"/><path d="M21 15V2a5 5 0 0 0-5 5v6c0 1.1.9 2 2 2h3zm0 0v7"/>',
    car: '<path d="M5 17H3c-.6 0-1-.4-1-1v-3c0-.9.7-1.7 1.5-1.9L6 10.5s1.3-1.9 2.2-2.8c.5-.5 1.1-.7 1.8-.7h7c.6 0 1.2.2 1.6.7.7.8 1.4 2.3 1.4 2.3l2 1.1c.9.5 1 1 1 2v3c0 .6-.4 1-1 1h-2"/><circle cx="7.5" cy="17.5" r="2"/><circle cx="16.5" cy="17.5" r="2"/><path d="M9.5 17.5h5"/>',
    plane: '<path d="M22 2 11 13"/><path d="M22 2 15 22l-4-9-9-4 20-7z"/>',
    health: '<path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.6l-1-1a5.5 5.5 0 0 0-7.8 7.8l1 1L12 21.2l7.8-7.8 1-1a5.5 5.5 0 0 0 0-7.8z"/>',
    fitness: '<path d="M22 12h-4l-3 9L9 3l-3 9H2"/>',
    learn: '<path d="M22 10 12 5 2 10l10 5 10-5z"/><path d="M6 12.5V16c0 1.7 2.7 3 6 3s6-1.3 6-3v-3.5"/><path d="M22 10v6"/>',
    book: '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20"/><path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z"/>',
    news: '<path d="M4 22h16a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2H8a2 2 0 0 0-2 2v16a2 2 0 0 1-2 2Zm0 0a2 2 0 0 1-2-2v-9c0-1.1.9-2 2-2h2"/><path d="M18 14h-8"/><path d="M15 18h-5"/><path d="M10 6h8v4h-8V6Z"/>',
    work: '<rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/>',
    tools: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
    settings: '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3"/><path d="M1 14h6M9 8h6M17 16h6"/>',
    shield: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
    vpn: '<path d="m21 2-2 2m-7.61 7.61a5.5 5.5 0 1 1-7.778 7.778 5.5 5.5 0 0 1 7.777-7.777zm0 0L15.5 7.5m0 0 3 3L22 7l-3-3m-3.5 3.5L19 4"/>',
    download: '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><path d="m7 10 5 5 5-5"/><path d="M12 15V3"/>',
    translate: '<path d="m5 8 6 6"/><path d="m4 14 6-6 2-3"/><path d="M2 5h12"/><path d="M7 2h1"/><path d="m22 22-5-10-5 10"/><path d="M14 18h6"/>',
    battery: '<rect x="2" y="7" width="16" height="10" rx="2"/><path d="M22 11v2"/><path d="M6 11v2M10 11v2M14 11v2"/>',
    smarthome: '<path d="M3 11l9-8 9 8"/><path d="M5 10v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V10"/><path d="M9.5 15.5a3.4 3.4 0 0 1 5 0"/><path d="M12 18.5h.01"/>',
    dating: '<path d="M12 20.3 5.4 13.7a4.1 4.1 0 0 1 5.8-5.8l.8.8.8-.8a4.1 4.1 0 0 1 5.8 5.8z"/><path d="M18.5 2.5v4M16.5 4.5h4"/>',
    contacts: '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
    recorder: '<path d="M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><path d="M12 19v3"/>',
    terminal: '<path d="m4 17 6-6-6-6"/><path d="M12 19h8"/>',
    scan: '<path d="M3 7V5a2 2 0 0 1 2-2h2M17 3h2a2 2 0 0 1 2 2v2M21 17v2a2 2 0 0 1-2 2h-2M7 21H5a2 2 0 0 1-2-2v-2"/><path d="M7 7h.01M7 12h.01M7 17h.01M12 7h.01M12 12h.01M12 17h.01M17 7h.01M17 12h.01M17 17h.01"/>',
    casa: '<path d="M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z"/>'
  };

  function svgIcon(cat) {
    var s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    s.setAttribute('viewBox', '0 0 24 24');
    s.setAttribute('fill', 'none');
    s.setAttribute('stroke', 'currentColor');
    s.setAttribute('stroke-width', '1.7');
    s.setAttribute('stroke-linecap', 'round');
    s.setAttribute('stroke-linejoin', 'round');
    s.setAttribute('aria-hidden', 'true');
    try { s.innerHTML = P[cat] || P.casa; } catch (e) { /* imposible */ }
    return s;
  }

  /* ── 2 · LA DETECCIÓN — primero el package REAL (si hay puente),
     después el nombre; y si el mundo no se conoce: la llama de
     la casa. NUNCA una letra.                                        */
  var EXACT = {
    whatsapp: 'chat', telegram: 'chat', signal: 'chat', discord: 'chat',
    messenger: 'chat', skype: 'chat', sms: 'chat', mensajes: 'chat',
    gmail: 'mail', outlook: 'mail', correo: 'mail', mail: 'mail',
    chrome: 'browser', firefox: 'browser', brave: 'browser', edge: 'browser',
    opera: 'browser', navegador: 'browser', internet: 'browser',
    maps: 'map', mapas: 'map', waze: 'map', gps: 'map',
    spotify: 'music', shazam: 'music', soundcloud: 'music', deezer: 'music',
    'youtube music': 'music', música: 'music',
    youtube: 'video', netflix: 'video', 'prime video': 'video',
    disney: 'video', hbo: 'video', crunchyroll: 'video', vlc: 'video',
    twitch: 'video', tiktok: 'video', 'mx player': 'video',
    instagram: 'social', facebook: 'social', threads: 'social',
    x: 'social', twitter: 'social', snapchat: 'social', reddit: 'social',
    pinterest: 'social', linkedin: 'work', mastodon: 'social',
    tinder: 'dating', bumble: 'dating', hinge: 'dating',
    duolingo: 'learn', babbel: 'learn', 'khan academy': 'learn',
    wallapop: 'shopping', amazon: 'shopping', aliexpress: 'shopping',
    shein: 'shopping', temu: 'shopping', ebay: 'shopping',
    'mercadolibre': 'shopping',
    glovo: 'food', 'uber eats': 'food', 'just eat': 'food',
    deliveroo: 'food', 'gloves': 'food',
    uber: 'car', cabify: 'car', bolt: 'car', free2move: 'car',
    renfe: 'car', skyscanner: 'plane', vueling: 'plane', ryanair: 'plane',
    strava: 'fitness', fitbit: 'fitness', 'google fit': 'fitness',
    kindle: 'book', libros: 'book', books: 'book',
    notion: 'note', obsidian: 'note', evernote: 'note', todoist: 'note',
    drive: 'cloud', dropbox: 'cloud', mega: 'cloud', onedrive: 'cloud',
    'play store': 'download', 'f-droid': 'download', aurora: 'download',
    termux: 'terminal', authenticator: 'shield', Authy: 'shield',
    traductor: 'translate', translate: 'translate',
    paypal: 'money', bizum: 'money', revolut: 'money', n26: 'money',
    binance: 'crypto', coinbase: 'crypto', kraken: 'crypto',
    calculadora: 'calculator', calendario: 'calendar', agenda: 'calendar',
    reloj: 'clock', clock: 'clock', despertador: 'alarm', alarma: 'alarm',
    clima: 'weather', weather: 'weather', tiempo: 'weather',
    cámara: 'camera', camera: 'camera', foto: 'image', fotos: 'image',
    galería: 'image', galeria: 'image', photos: 'image',
    teléfono: 'phone', telefono: 'phone', phone: 'phone',
    contactos: 'contacts', agenda2: 'contacts',
    archivos: 'folder', files: 'folder', 'file manager': 'folder',
    descargas: 'download', downloads: 'download',
    ajustes: 'settings', settings: 'settings', seguridad: 'shield',
    grabadora: 'recorder', escáner: 'scan', escaner: 'scan',
    wallet: 'wallet', 'google wallet': 'wallet',
    'home assistant': 'smarthome', oficina: 'work', office: 'work',
    word: 'work', excel: 'work', powerpoint: 'work', teams: 'work',
    zoom: 'work', meet: 'work', notas: 'note', notes: 'note',
    podcast: 'podcast', audible: 'podcast',
    steam: 'game', epic: 'game', roblox: 'game', minecraft: 'game',
    'clash of clans': 'game', 'brawl stars': 'game', 'free fire': 'game',
    'candy crush': 'game', pubg: 'game', fortnite: 'game'
  };

  /* marcas por trozo (labels del mundo real) */
  var BRANDS = [
    ['whatsapp', 'chat'], ['telegram', 'chat'], ['discord', 'chat'],
    ['messenger', 'chat'], ['signal', 'chat'], ['line(', 'chat'],
    ['gmail', 'mail'], ['outlook', 'mail'], ['correo', 'mail'],
    ['chrome', 'browser'], ['firefox', 'browser'], ['brave', 'browser'],
    ['edge', 'browser'], ['navegad', 'browser'], ['explorador', 'browser'],
    ['maps', 'map'], ['waze', 'map'], ['mapa', 'map'],
    ['spotify', 'music'], ['shazam', 'music'], ['deezer', 'music'],
    ['soundcloud', 'music'], ['winamp', 'music'], ['apple music', 'music'],
    ['youtube', 'video'], ['netflix', 'video'], ['twitch', 'video'],
    ['prime video', 'video'], ['disney', 'video'], ['hbo', 'video'],
    ['crunchy', 'video'], ['anime', 'video'], ['vlc', 'video'],
    ['instagram', 'social'], ['facebook', 'social'], ['threads', 'social'],
    ['tiktok', 'video'], ['snapchat', 'social'], ['reddit', 'social'],
    ['pinterest', 'social'], ['twitter', 'social'],
    ['tinder', 'dating'], ['bumble', 'dating'], ['hinge', 'dating'],
    ['duolingo', 'learn'], ['babbel', 'learn'], ['academy', 'learn'],
    ['wallapop', 'shopping'], ['amazon', 'shopping'], ['aliexpress', 'shopping'],
    ['shein', 'shopping'], ['temu', 'shopping'], ['ebay', 'shopping'],
    ['mercado', 'shopping'], ['tienda', 'shopping'],
    ['glovo', 'food'], ['uber eats', 'food'], ['just eat', 'food'],
    ['deliveroo', 'food'], ['restaur', 'food'], ['receta', 'food'],
    ['uber', 'car'], ['cabify', 'car'], ['bolt', 'car'], ['renfe', 'car'],
    ['skyscanner', 'plane'], ['vueling', 'plane'], ['ryanair', 'plane'],
    ['flight', 'plane'], ['vuelo', 'plane'],
    ['strava', 'fitness'], ['fitbit', 'fitness'], ['gym', 'fitness'],
    ['kindle', 'book'], ['libro', 'book'], ['lectura', 'book'],
    ['news', 'news'], ['noticia', 'news'], ['prensa', 'news'], ['press', 'news'],
    ['notion', 'note'], ['obsidian', 'note'], ['evernote', 'note'],
    ['todoist', 'note'], ['keep', 'note'],
    ['drive', 'cloud'], ['dropbox', 'cloud'], ['onedrive', 'cloud'],
    ['mega', 'cloud'],
    ['play store', 'download'], ['f-droid', 'download'], ['aurora', 'download'],
    ['termux', 'terminal'], ['putty', 'terminal'],
    ['authenticator', 'shield'], ['1password', 'shield'],
    ['lastpass', 'shield'], ['bitwarden', 'shield'],
    ['traduct', 'translate'], ['translator', 'translate'],
    ['paypal', 'money'], ['bizum', 'money'], ['revolut', 'money'],
    ['wallet', 'wallet'],
    ['binance', 'crypto'], ['coinbase', 'crypto'], ['kraken', 'crypto'],
    ['crypto', 'crypto'], ['trading', 'crypto'], ['bolsa', 'crypto'],
    ['santander', 'bank'], ['bbva', 'bank'], ['caixa', 'bank'],
    ['ing ', 'bank'], ['unicaja', 'bank'], ['bankinter', 'bank'],
    ['sabadell', 'bank'], ['kutxa', 'bank'], ['abanca', 'bank'],
    ['banco', 'bank'], ['bank', 'bank'], ['cajero', 'bank'],
    ['steam', 'game'], ['epic', 'game'], ['roblox', 'game'],
    ['minecraft', 'game'], ['clash', 'game'], ['brawl', 'game'],
    ['candy', 'game'], ['pubg', 'game'], ['fortnite', 'game'],
    ['free fire', 'game'], ['among', 'game'], ['puzzle', 'game'],
    ['ajedrez', 'game'], ['chess', 'game'], ['solitario', 'game'],
    ['juego', 'game'], ['game', 'game'], ['gaming', 'game'],
    ['office', 'work'], ['word', 'work'], ['excel', 'work'],
    ['powerpoint', 'work'], ['teams', 'work'], ['zoom', 'work'],
    ['meet', 'work'], ['linkedin', 'work'], ['trabajo', 'work'],
    ['clima', 'weather'], ['weather', 'weather'], ['meteorol', 'weather'],
    ['accu', 'weather'], ['lluvia', 'weather'],
    ['calculadora', 'calculator'], ['calculator', 'calculator'],
    ['calendario', 'calendar'], ['calendar', 'calendar'], ['agenda', 'calendar'],
    ['despertador', 'alarm'], ['alarma', 'alarm'], ['alarm', 'alarm'],
    ['reloj', 'clock'], ['clock', 'clock'], ['timer', 'clock'],
    ['cronómetro', 'clock'], ['cronometro', 'clock'],
    ['cámara', 'camera'], ['camara', 'camera'], ['camera', 'camera'],
    ['foto', 'image'], ['photo', 'image'], ['galer', 'image'],
    ['snapseed', 'image'], ['lightroom', 'image'], ['picsart', 'image'],
    ['teléfono', 'phone'], ['telefono', 'phone'], ['phone', 'phone'],
    ['llamad', 'phone'], ['dialer', 'phone'], ['marcac', 'phone'],
    ['contacto', 'contacts'], ['contacts', 'contacts'],
    ['archivo', 'folder'], ['file', 'folder'], ['explorar', 'folder'],
    ['descarga', 'download'], ['download', 'download'], ['torrent', 'download'],
    ['ajustes', 'settings'], ['settings', 'settings'], ['config', 'settings'],
    ['grabadora', 'recorder'], ['recorder', 'recorder'], ['voice', 'recorder'],
    ['escáner', 'scan'], ['escaner', 'scan'], ['scanner', 'scan'],
    ['qr', 'scan'], ['código de barras', 'scan'],
    ['antivirus', 'shield'], ['seguridad', 'shield'], ['vpn', 'vpn'],
    ['bater', 'battery'], ['battery', 'battery'], ['limpiador', 'battery'],
    ['clean', 'battery'], ['booster', 'battery'], ['optimiz', 'battery'],
    ['home assistant', 'smarthome'], ['alexa', 'smarthome'],
    ['tuya', 'smarthome'], ['smart life', 'smarthome'], ['domótica', 'smarthome'],
    ['notas', 'note'], ['notes', 'note'], ['nota', 'note'], ['diario', 'note'],
    ['journal', 'note'], ['tarea', 'note'], ['todo', 'note'],
    ['podcast', 'podcast'], ['audible', 'podcast'], ['ivoir', 'podcast'],
    ['salud', 'health'], ['health', 'health'], ['sueño', 'health'],
    ['sleep', 'health'], ['meditac', 'health'], ['mente', 'health'],
    ['periodo', 'health'], ['agua', 'health'], ['peso', 'health'],
    ['idioma', 'learn'], ['curso', 'learn'], ['clase', 'learn'],
    ['estudi', 'learn'], ['universidad', 'learn'], ['aprend', 'learn'],
    ['smart home', 'smarthome'], ['domotica', 'smarthome']
  ];

  /* familias por expresión (respaldo para lo no reconocido) */
  var FAMS = [
    [/juego|juegos|game|gaming|clash|brawl|craft|royale|candy|puzzle|chess|sudoku|ajedrez|solitaire|solitario|emulador|roms?/i, 'game'],
    [/video|stream|peli|cine|twitch|vimeo|reel|netflix|hbo|disney|prime|crunchy|anime|manga/i, 'video'],
    [/music|música|musica|audio|radio|mp3|shazam|soundcloud|tidal|deezer|winamp|spotify/i, 'music'],
    [/redes|social|facebook|insta|threads|reddit|pinterest|snap|mastodon|bluesky|tiktok|twitter/i, 'social'],
    [/chat|mensaj|messenger|sms|wasap|whats|discord|slack|teams|telegram|signal/i, 'chat'],
    [/foto|photo|cámara|camara|camera|galer|gallery|snapseed|lightroom|picsart|editor/i, 'image'],
    [/navegad|browser|chrome|firefox|edge|opera|brave|safari|tor\b/i, 'browser'],
    [/correo|mail|email|gmail|outlook|spark|proton/i, 'mail'],
    [/compra|tienda|shop|store|amazon|ebay|wallapop|temu|aliexpress|mercadolibre|shein/i, 'shopping'],
    [/banco|bank|banca|finanz|crypto|bolsa|trading|dinero|bizum|cajero|binance|coinbase|revolut|n26|fintech/i, 'bank'],
    [/nota|agenda|diario|journal|tarea|todo|lista|documento|docs|notion|obsidian|evernote|todoist/i, 'note'],
    [/nube|archivo|file|gestor|drive|dropbox|onedrive|mega|zip|rar/i, 'cloud'],
    [/mapa|metro|rutas?|gps|waze|uber|cabify|citymapper|navegaci/i, 'map'],
    [/clima|weather|meteorol|lluvia|pronóstico|accuweather/i, 'weather'],
    [/aprend|curso|idioma|clase|estudi|academy|universidad|duolingo|khan|babbel|traduc/i, 'learn'],
    [/salud|fitness|gym|gimnasio|deporte|sport|correr|carrera|pasos|sueño|sleep|meditaci|mente|periodo|agua|strava|peso/i, 'health'],
    [/teléfono|telefono|llamad|marcac|contactos|dialer|phone|contacts/i, 'phone'],
    [/trabaj|work|office|word|excel|powerpoint|slack|zoom|meet|teams|linked/i, 'work'],
    [/coche|auto|car|taxi|bus|tren|train|vuelo|flight|renfe|uber|bolt\b/i, 'car'],
    [/comida|food|restaur|receta|recipe|uber\s?eats|glovo|justeat|deliveroo|mercado|super/i, 'food'],
    [/libro|book|lectura|read|kindle|lecteur|press|noticia|news|periódico|periodico/i, 'news'],
    [/descarga|download|torrent|utorrent|adm\b/i, 'download'],
    [/seguridad|antivirus|vpn|contrase|password|authenticator|shield|guardia|lock/i, 'shield'],
    [/reloj|clock|alarma|timer|cronómetro|cronometro|hour/i, 'clock'],
    [/calculadora|calc|conversor|unidades/i, 'calculator'],
    [/bater|battery|ahorro|clean|limpiador|booster|optimiz/i, 'battery'],
    [/esc[aá]ner|scanner|qr|c[oó]digo de barras/i, 'scan'],
    [/grabadora|recorder|voice memo/i, 'recorder'],
    [/terminal|shell|console|root|linux/i, 'terminal'],
    [/smart|dom[oó]tic|alexa|google home|home assistant/i, 'smarthome']
  ];

  /* packages reales del teléfono → mundo (detección fuerte) */
  var PKG_EXACT = {
    'com.whatsapp': 'chat', 'com.whatsapp.w4b': 'chat',
    'com.facebook.orca': 'chat', 'com.facebook.katana': 'social',
    'com.facebook.lite': 'social', 'com.instagram.android': 'social',
    'com.zhiliaoapp.musically': 'video', 'com.google.android.youtube': 'video',
    'com.google.android.apps.youtube.music': 'music',
    'com.spotify.music': 'music', 'com.deezer.android.zion': 'music',
    'com.tencent.mm': 'chat', 'org.telegram.messenger': 'chat',
    'org.thoughtcrime.securesms': 'chat', 'com.discord': 'chat',
    'com.Slack': 'work', 'com.netflix.mediaclient': 'video',
    'com.amazon.avod.thirdpartyclient': 'video',
    'com.google.android.gm': 'mail', 'com.microsoft.office.outlook': 'mail',
    'com.android.chrome': 'browser', 'com.google.android.chrome': 'browser',
    'org.mozilla.firefox': 'browser', 'com.brave.browser': 'browser',
    'com.opera.browser': 'browser', 'com.microsoft.emmx': 'browser',
    'com.google.android.googlequicksearchbox': 'browser',
    'com.google.android.apps.maps': 'map', 'com.waze': 'map',
    'com.ubercab': 'car', 'comcabify': 'car', 'eu.bolt.market': 'shopping',
    'com.booking': 'plane', 'com.skyscanner.android.main': 'plane',
    'com.google.android.apps.photos': 'image',
    'com.google.android.apps.docs': 'cloud',
    'com.google.android.apps.docs.editors.docs': 'work',
    'com.google.android.deskclock': 'clock', 'com.sec.android.app.clockpackage': 'clock',
    'com.google.android.calendar': 'calendar',
    'com.android.dialer': 'phone', 'com.google.android.dialer': 'phone',
    'com.samsung.android.dialer': 'phone',
    'com.android.mms': 'chat', 'com.google.android.apps.messaging': 'chat',
    'com.android.settings': 'settings', 'com.android.camera': 'camera',
    'com.google.android.GoogleCamera': 'camera',
    'com.sec.android.app.sbrowser': 'browser',
    'com.android.contacts': 'contacts',
    'com.android.providers.downloads.ui': 'download',
    'com.android.vending': 'download', 'org.fdroid.fdroid': 'download',
    'com.termux': 'terminal', 'com.aitype.android': 'note',
    'com.google.android.apps.translate': 'translate',
    'com.google.android.tts': 'recorder',
    'com.google.android.apps.fitness': 'fitness',
    'com.google.android.apps.wallet': 'wallet',
    'com.google.android.gm.lite': 'mail',
    'com.paypal.android.p2pmobile': 'money',
    'com.revolut.revolut': 'money',
    'com.binance.dev': 'crypto', 'com.coinbase.android': 'crypto',
    'com.tencent.mobileqq': 'chat', 'com.valhallaparty.brawlstars': 'game',
    'com.supercell.clashofclans': 'game', 'com.mojang.minecraftpe': 'game',
    'com.roblox.client': 'game', 'com.steampowered.app.steam': 'game'
  };

  var PKG_CAT = {}; /* label(normalizado) → mundo, vía package real */

  function pkgCat(pkg) {
    if (!pkg) return null;
    var p = String(pkg).toLowerCase();
    if (PKG_EXACT[p]) return PKG_EXACT[p];
    for (var i = 0; i < FAMS.length; i++) if (FAMS[i][0].test(p)) return FAMS[i][1];
    if (/^com\.google\.android\./.test(p)) return 'tools';
    if (/^com\.android\./.test(p)) return 'settings';
    if (/^com\.sec\./.test(p) || /^com\.samsung\./.test(p)) return 'settings';
    if (/^com\.xiaomi\./.test(p) || /^com\.miui\./.test(p)) return 'settings';
    if (/^com\.huawei\./.test(p)) return 'settings';
    return null;
  }

  function loadNativeCats() {
    try {
      if (window.FuegoNative && window.FuegoNative.available() === '1') {
        var apps = JSON.parse(window.FuegoNative.getApps() || '[]');
        for (var i = 0; i < apps.length; i++) {
          var c = pkgCat(apps[i] && apps[i].pkg);
          if (c) PKG_CAT[String(apps[i].label || '').trim().toLowerCase()] = c;
        }
      }
    } catch (e) { /* mejor esfuerzo */ }
  }

  function catFor(label) {
    var t = String(label || '').trim();
    if (!t) return 'casa';
    var low = t.toLowerCase();
    if (PKG_CAT[low]) return PKG_CAT[low];
    if (EXACT[low]) return EXACT[low];
    var cap = low.charAt(0).toUpperCase() + low.slice(1);
    if (EXACT[cap]) return EXACT[cap];
    for (var i = 0; i < BRANDS.length; i++) {
      if (low.indexOf(BRANDS[i][0]) > -1) return BRANDS[i][1];
    }
    for (var j = 0; j < FAMS.length; j++) {
      if (FAMS[j][0].test(low)) return FAMS[j][1];
    }
    return 'casa'; /* la llama de la casa: nunca una letra */
  }



  /* ── 0c · LA CASA ABRE LIMPIA (una vez) ─────────────────────────
     El layout del velo anterior se entierra (la casa se viste con sus
     presets nativos), la tira DEV se calla y, si el Director
     guardó un preset «prueba 2», la casa ABRE VISTIÉNDOLO.       */
  var SNAP_KEYS = ['firePos', 'numPos', 'clockPos', 'datePos',
                   'clockSize', 'dateSize', 'flameScale', 'numSize',
                   'clockFont', 'voicePresetId'];
  try {
    if (!localStorage.getItem('r80.boot')) {
      localStorage.setItem('r80.boot', String(Date.now()));
      localStorage.removeItem('fuego.layout.v1');
      localStorage.removeItem('r79.editPending');
      var s80 = JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}');
      var reload80 = false;
      if (s80.devMode === true) { s80.devMode = false; reload80 = true; }
      var ps80 = Array.isArray(s80.layoutPresets) ? s80.layoutPresets : [];
      var p2 = null;
      for (var i80 = 0; i80 < ps80.length; i80++) {
        if (/prueba\s*2/i.test(String(ps80[i80].name || ''))) { p2 = ps80[i80]; break; }
      }
      if (p2 && p2.snap && typeof p2.snap === 'object') {
        var igual = true;
        for (var c80 = 0; c80 < SNAP_KEYS.length; c80++) {
          var k80 = SNAP_KEYS[c80];
          var a80 = (k80 in s80) ? s80[k80] : null;
          var b80 = (k80 in p2.snap) ? p2.snap[k80] : null;
          if (JSON.stringify(a80 === undefined ? null : a80) !==
              JSON.stringify(b80 === undefined ? null : b80)) { igual = false; break; }
        }
        if (!igual) {
          for (var d80 = 0; d80 < SNAP_KEYS.length; d80++) {
            var e80 = SNAP_KEYS[d80];
            if (e80 in p2.snap) s80[e80] = p2.snap[e80];
          }
          reload80 = true;
        }
      }
      if (reload80) {
        localStorage.setItem('fuego_preview_state_r39', JSON.stringify(s80));
        location.reload();
      }
    }
  } catch (eM80) { /* mejor esfuerzo */ }

  /* ── 9 · PERSONALIZAR LA CASA — el vestidor ─────────────────────
     Ajustes → FUNCIONES → «Personalizar la casa»: LA PREDETERMINADA
     + los presets de la casa (los tuyos y los de ley). Se viste
     por la UI REAL de la app — cero estados internos tocados.     */
  var LAW_SNAP = { firePos: null, numPos: null, clockPos: null, datePos: null,
                   clockSize: 88, dateSize: 22, flameScale: 1, numSize: 34,
                   clockFont: 'sistema', voicePresetId: null };

  function vibrate80(p) {
    try { if (navigator.vibrate) navigator.vibrate(p); } catch (e) {}
  }
  function readState80() {
    try { return JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}') || {}; }
    catch (e) { return {}; }
  }
  function snapWorn(s, snap) {
    if (!snap || typeof snap !== 'object') return false;
    for (var i = 0; i < SNAP_KEYS.length; i++) {
      var k = SNAP_KEYS[i];
      var a = (k in s) ? s[k] : null;
      var b = (k in snap) ? snap[k] : null;
      if (JSON.stringify(a === undefined ? null : a) !==
          JSON.stringify(b === undefined ? null : b)) return false;
    }
    return true;
  }
  function metaPreset(snap) {
    var movidas = 0;
    var posis = ['firePos', 'numPos', 'clockPos', 'datePos'];
    for (var i = 0; i < posis.length; i++) {
      if (snap && snap[posis[i]] != null) movidas++;
    }
    var f = (snap && snap.clockFont) ? String(snap.clockFont) : 'sistema';
    return f.toUpperCase() + ' · ' + (movidas ? movidas + ' pieza' + (movidas > 1 ? 's' : '') + ' movidas' : 'posiciones de ley');
  }

  /* la espera paciente: sondea hasta que la casa responde */
  function paso80(probe, done, ms) {
    var t0 = Date.now();
    (function tick() {
      var ok = false;
      try { ok = !!probe(); } catch (e) { ok = false; }
      if (ok) { done(true); return; }
      if (Date.now() - t0 > (ms || 2500)) { done(false); return; }
      setTimeout(tick, 80);
    })();
  }

  /* la danza: FUNCIONES → AJUSTES → CAJÓN → preset → HOME.
     Todo por botones REALES de la app — el estado lo escribe React. */
  var danzaBusy = false;
  function danzaVestir(target) {
    if (danzaBusy) return;
    danzaBusy = true;
    var fail80 = function (msg) {
      danzaBusy = false;
      closePicker();
      toast(msg || 'la puerta no abri\u00f3 \u2014 vuelve a probarlo');
    };
    /* 1 · FUNCIONES → AJUSTES */
    paso80(function () {
      var b = document.querySelector('.st-bar-back');
      if (b) { b.click(); return true; }
      return false;
    }, function (ok1) {
      if (!ok1) return fail80('no pude volver a AJUSTES');
      /* 2 · AJUSTES → EL CAJÓN */
      paso80(function () {
        var d = document.querySelector('.es-dev');
        if (d) { d.click(); return true; }
        return false;
      }, function (ok2) {
        if (!ok2) return fail80('el caj\u00f3n no abri\u00f3');
        /* 3 · el botón del preset, dentro del cajón */
        paso80(function () {
          var tit = document.querySelector('.st-bar-title');
          if (!tit || (tit.textContent || '').trim() !== 'AJUSTES \u00b7 DESARROLLO') return false;
          var bots = document.querySelectorAll('.st-preset');
          if (!bots.length) return false;
          var el = null;
          if (target.law) {
            el = document.querySelector('.st-preset.law');
          } else {
            for (var i = 0; i < bots.length; i++) {
              if (bots[i].classList.contains('law')) continue;
              if ((bots[i].textContent || '').indexOf(target.name) !== -1) { el = bots[i]; break; }
            }
          }
          if (!el) return false;
          el.click();
          return true;
        }, function (ok3) {
          if (!ok3) return fail80('no encontr\u00e9 ese preset en el caj\u00f3n');
          /* 4 · CAJÓN → AJUSTES → HOME (ver la casa vestida) */
          setTimeout(function () {
            paso80(function () {
              var b = document.querySelector('.st-bar-back');
              if (b) { b.click(); return true; }
              return false;
            }, function (ok4) {
              setTimeout(function () {
                paso80(function () {
                  var b = document.querySelector('.st-bar-back');
                  if (b) { b.click(); return true; }
                  return false;
                }, function (ok5) {
                  danzaBusy = false;
                  closePicker();
                  vibrate80([14, 40, 14]);
                  /* el toast lo pone la casa: \u00abnombre\u00bb \u2014 tu casa ya la luce */
                }, 2500);
              }, 450);
            }, 2500);
          }, 450);
        }, 4000);
      }, 2500);
    }, 2500);
  }

  /* el vestidor */
  var pickerEl = null;
  function closePicker() {
    if (pickerEl && pickerEl.parentNode) pickerEl.parentNode.removeChild(pickerEl);
    pickerEl = null;
  }
  function filaPreset(o) {
    var b = document.createElement('button');
    b.type = 'button';
    b.className = 'r80-pr' + (o.on ? ' on' : '');
    var izq = document.createElement('div');
    izq.className = 'r80-pl';
    var n = document.createElement('span');
    n.className = 'r80-pn';
    n.textContent = o.nombre;
    var m = document.createElement('span');
    m.className = 'r80-pm';
    m.textContent = o.meta;
    izq.appendChild(n);
    izq.appendChild(m);
    b.appendChild(izq);
    if (o.on) {
      var c = document.createElement('span');
      c.className = 'r80-pc';
      c.textContent = 'VESTIDA';
      b.appendChild(c);
    }
    b.addEventListener('click', function (ev) {
      ev.stopPropagation();
      ev.preventDefault();
      if (danzaBusy) return;
      if (o.law) danzaVestir({ law: true });
      else danzaVestir({ name: o.nombre });
    });
    return b;
  }
  function mkMb80(txt, fn, ghost) {
    var b = document.createElement('button');
    b.className = 'r80-mb' + (ghost ? ' ghost' : '');
    b.type = 'button';
    b.textContent = txt;
    b.addEventListener('click', function (ev) {
      ev.stopPropagation();
      fn();
    });
    return b;
  }
  function openPicker() {
    closePicker();
    var s = readState80();
    var ps = Array.isArray(s.layoutPresets) ? s.layoutPresets : [];
    var coronado = null;
    for (var i = 0; i < ps.length; i++) {
      if (ps[i] && ps[i].id === s.defaultPresetId) { coronado = ps[i]; break; }
    }
    pickerEl = document.createElement('div');
    pickerEl.className = 'r80-modal';
    var box = document.createElement('div');
    box.className = 'r80-mbox';
    var h = document.createElement('div');
    h.className = 'r80-mh';
    h.textContent = 'PERSONALIZAR LA CASA';
    var sub = document.createElement('div');
    sub.className = 'r80-msub';
    sub.textContent = 'elige c\u00f3mo luce tu home \u2014 vive igual en cualquier m\u00f3vil';
    box.appendChild(h);
    box.appendChild(sub);
    /* LA PREDETERMINADA (la ley, o el coronado si la casa tiene 👑) */
    box.appendChild(filaPreset({
      law: true,
      nombre: 'LA PREDETERMINADA',
      meta: coronado ? 'abre con «' + coronado.name + '» — el coronado' : 'la ley de la casa, pieza por pieza',
      on: coronado ? snapWorn(s, coronado.snap) : snapWorn(s, LAW_SNAP)
    }));
    /* los presets de la casa */
    for (var j = 0; j < ps.length; j++) {
      var p = ps[j];
      if (!p || !p.name) continue;
      box.appendChild(filaPreset({
        nombre: p.name,
        meta: metaPreset(p.snap),
        on: snapWorn(s, p.snap)
      }));
    }
    if (!ps.length) {
      var hint = document.createElement('div');
      hint.className = 'r80-hint';
      hint.textContent = 'todav\u00eda no hay presets tuyos \u2014 se crean en Testeo \u00b7 el laboratorio, con nombre';
      box.appendChild(hint);
    }
    var row = document.createElement('div');
    row.className = 'r80-mrow';
    row.appendChild(mkMb80('LLEVAR A OTRO M\u00d3VIL', codeModal80, true));
    row.appendChild(mkMb80('CERRAR', closePicker, true));
    box.appendChild(row);
    pickerEl.appendChild(box);
    pickerEl.addEventListener('click', function (ev) {
      if (ev.target === pickerEl) closePicker();
    });
    document.body.appendChild(pickerEl);
    vibrate80(10);
  }

  /* el código de tu casa — llevarla a otro móvil */
  var codeEl = null;
  function closeCode() {
    if (codeEl && codeEl.parentNode) codeEl.parentNode.removeChild(codeEl);
    codeEl = null;
  }
  function codeModal80() {
    closeCode();
    closePicker();
    var s = readState80();
    var snap = {};
    for (var i = 0; i < SNAP_KEYS.length; i++) {
      var k = SNAP_KEYS[i];
      snap[k] = (k in s) ? s[k] : null;
    }
    codeEl = document.createElement('div');
    codeEl.className = 'r80-modal';
    var box = document.createElement('div');
    box.className = 'r80-mbox';
    var h = document.createElement('div');
    h.className = 'r80-mh';
    h.textContent = 'EL C\u00d3DIGO DE TU CASA';
    var sub = document.createElement('div');
    sub.className = 'r80-msub';
    sub.textContent = 'c\u00f3pialo y p\u00e9galo en el FUEGO del otro m\u00f3vil';
    var ta = document.createElement('textarea');
    ta.className = 'r80-mta';
    ta.spellcheck = false;
    try {
      ta.value = 'FUEGO80.' + btoa(unescape(encodeURIComponent(JSON.stringify(snap))));
    } catch (e) { ta.value = ''; }
    var row = document.createElement('div');
    row.className = 'r80-mrow';
    row.appendChild(mkMb80('COPIAR', function () {
      ta.select();
      var ok = false;
      try { ok = document.execCommand('copy'); } catch (e) {}
      if (!ok && navigator.clipboard) {
        try { navigator.clipboard.writeText(ta.value); ok = true; } catch (e) {}
      }
      toast(ok ? '<b>C\u00d3DIGO COPIADO</b>' : 'sel\u00e9ccionalo y c\u00f3pialo a mano');
    }));
    row.appendChild(mkMb80('APLICAR', function () {
      var v = ta.value.trim();
      var pref = null;
      if (v.indexOf('FUEGO80.') === 0) pref = 'FUEGO80.';
      else if (v.indexOf('FUEGO79.') === 0) pref = 'FUEGO79.';
      if (!pref) { toast('ese c\u00f3digo no es de esta casa'); return; }
      var traida = null;
      try {
        traida = JSON.parse(decodeURIComponent(escape(atob(v.substring(pref.length)))));
      } catch (e) { traida = null; }
      if (!traida || typeof traida !== 'object') { toast('el c\u00f3digo lleg\u00f3 roto \u2014 rev\u00edsalo'); return; }
      var validas = 0;
      for (var c = 0; c < SNAP_KEYS.length; c++) {
        var kk = SNAP_KEYS[c];
        if (kk in traida) {
          var vv = traida[kk];
          var okT = vv === null || typeof vv === 'string' || typeof vv === 'number';
          if (!okT) { toast('el c\u00f3digo lleg\u00f3 roto \u2014 rev\u00edsalo'); return; }
          validas++;
        }
      }
      if (validas < 3) { toast('el c\u00f3digo lleg\u00f3 incompleto \u2014 rev\u00edsalo'); return; }
      try {
        var s2 = readState80();
        for (var d = 0; d < SNAP_KEYS.length; d++) {
          var kd = SNAP_KEYS[d];
          if (kd in traida) s2[kd] = traida[kd];
        }
        var ps2 = Array.isArray(s2.layoutPresets) ? s2.layoutPresets : [];
        var limpias = [];
        for (var q = 0; q < ps2.length; q++) {
          if (ps2[q] && ps2[q].id !== 'r80-traida') limpias.push(ps2[q]);
        }
        limpias.push({ id: 'r80-traida', name: 'LA TRA\u00cdDA', ts: Date.now(), snap: traida });
        s2.layoutPresets = limpias;
        localStorage.setItem('fuego_preview_state_r39', JSON.stringify(s2));
        location.reload();
      } catch (e) { toast('no pude vestirla \u2014 vuelve a probarlo'); }
    }));
    row.appendChild(mkMb80('CERRAR', closeCode, true));
    box.appendChild(h);
    box.appendChild(sub);
    box.appendChild(ta);
    box.appendChild(row);
    codeEl.appendChild(box);
    codeEl.addEventListener('click', function (ev) {
      if (ev.target === codeEl) closeCode();
    });
    document.body.appendChild(codeEl);
  }

  /* la fila del vestidor en FUNCIONES — clon de una fila de ley */
  function casaTouch() {
    var tit = null;
    try { tit = document.querySelector('.st-bar-title'); } catch (e) { return; }
    if (!tit || (tit.textContent || '').trim() !== 'FUNCIONES') return;
    var screen = (tit.closest && tit.parentElement) ? tit.closest('.settings') : null;
    var inner = screen ? screen.querySelector('.settings-inner') : null;
    if (!inner || inner.querySelector('.r80-casa')) return;
    var filas = inner.querySelectorAll('.st-box-row');
    if (!filas.length) return;
    var modelo = null, destino = null;
    for (var i = 0; i < filas.length; i++) {
      var t = filas[i].querySelector('.t');
      var txt = t ? (t.textContent || '') : '';
      if (txt.indexOf('Restaurar la casa') === 0) { modelo = modelo || filas[i]; destino = filas[i]; }
      if (!modelo && filas[i].classList.contains('st-box-go')) modelo = filas[i];
    }
    if (!modelo) return;
    var row = modelo.cloneNode(true);
    row.classList.add('r80-casa');
    row.setAttribute('aria-label', 'Personalizar la casa');
    row.removeAttribute('id');
    var lock = row.querySelector('.st-lock-hint');
    if (lock && lock.parentNode) lock.parentNode.removeChild(lock);
    var t2 = row.querySelector('.t');
    if (t2) t2.textContent = 'Personalizar la casa';
    var s2 = row.querySelector('.s');
    if (s2) s2.textContent = 'Elige la disposici\u00f3n de tu home \u2014 presets de la casa';
    row.addEventListener('click', function (ev) {
      ev.stopPropagation();
      ev.preventDefault();
      openPicker();
    });
    if (destino && destino.parentNode) destino.parentNode.insertBefore(row, destino);
    else inner.appendChild(row);
  }

  /* ── 4 · LAS 4 DE LA HOME     (si el Director quiere iconos) ───────── */
  var HOME_ICONS_KEY = 'r77.homeIcons'; /* misma llave: el ajuste sobrevive */
  function homeIconsOn() {
    try { return localStorage.getItem(HOME_ICONS_KEY) !== '0'; } catch (e) { return true; }
  }
  function applyHomeIconsClass() {
    document.documentElement.classList.toggle('r80-no-home-icons', !homeIconsOn());
  }

  var faved = new WeakSet();
  function decorateFavs() {
    if (!homeIconsOn()) return;
    var rows = document.querySelectorAll('.fav-row');
    for (var i = 0; i < rows.length; i++) {
      (function (row) {
        if (faved.has(row)) return;
        var lab = row.querySelector('.label');
        if (!lab) return;
        faved.add(row);
        var old = row.querySelector('.r80-fav-ico');
        if (old) old.parentNode.removeChild(old);
        var ms = row.querySelector('.ms');
        if (ms) ms.parentNode.removeChild(ms);
        var ico = document.createElement('span');
        ico.className = 'r80-fav-ico';
        ico.appendChild(svgIcon(catFor(lab.textContent)));
        row.insertBefore(ico, row.firstChild);
      })(rows[i]);
    }
  }

  /* ── 5 · EL CAJÓN ENTERO, UNA SOLA LEY ───────────────────────────
     Toda celda de icono (nativa o del canon) viste el trazo de su
     mundo: misma talla, mismo color, mismo estilo.                  */
  var sealed = new WeakSet();
  function sealDrawer() {
    var list = document.querySelectorAll('.dr-ico, .dr-ico-real');
    for (var i = 0; i < list.length; i++) {
      (function (cell) {
        if (sealed.has(cell)) return;
        sealed.add(cell);
        var row = null;
        try { row = cell.closest('.dr-row, .muro-row, [class*="dr-row"], [class*="muro"]'); } catch (e) {}
        var lab = row ? row.querySelector('.label') : null;
        var name = lab ? lab.textContent : '';
        while (cell.firstChild) cell.removeChild(cell.firstChild);
        cell.appendChild(svgIcon(catFor(name)));
      })(list[i]);
    }
  }

  /* ── 6 · EL TECLADO NACE CONTIGO (de R76/R77, probado) ────────── */
  /* v14.39 · EL TECLADO QUE RESPETA — el cajón (y el muro) ya NO
     roban el foco al nacer: el IME no sube con el swipe lateral
     (orden del Director). Sólo la BÚSQUEDA DEL SPOTLIGHT (qs2),
     que nace de un gesto ARRIBA explícito, conserva su autofocus. */
  var FOCUS_SEL = '.qs2-capsule input';
  var focused = new WeakSet();
  function autoFocus() {
    var list = document.querySelectorAll(FOCUS_SEL);
    for (var i = 0; i < list.length; i++) {
      (function (inp) {
        if (focused.has(inp) || inp === document.activeElement) return;
        focused.add(inp);
        setTimeout(function () {
          if (!inp.isConnected) return;
          var r = inp.getBoundingClientRect();
          if (r.width === 0 || r.height === 0) return;
          try {
            inp.focus({ preventScroll: true });
            if (typeof inp.setSelectionRange === 'function' && inp.type !== 'number') {
              var n = (inp.value || '').length;
              inp.setSelectionRange(n, n);
            }
          } catch (e) { /* mejor esfuerzo */ }
        }, 60);
      })(list[i]);
    }
  }

  /* ── 7 · LAS PUERTAS DEL DIRECTOR — con voz propia ─────────────── */
  var toastEl = null, toastTimer = 0;
  function toast(html) {
    try {
      if (!toastEl || !toastEl.isConnected) {
        toastEl = document.createElement('div');
        toastEl.className = 'r80-toast';
        document.body.appendChild(toastEl);
      }
      toastEl.innerHTML = html;
      toastEl.classList.add('show');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(function () {
        toastEl.classList.remove('show');
      }, 3200);
    } catch (e) { /* mejor esfuerzo */ }
  }

  function makeRow(labelTxt, getVal, onClick) {
    var b = document.createElement('button');
    b.className = 'r80-row';
    var l = document.createElement('span');
    l.className = 'lbl';
    l.textContent = labelTxt;
    var v = document.createElement('span');
    v.className = 'val';
    b.appendChild(l);
    b.appendChild(v);
    b.addEventListener('click', function (ev) {
      ev.stopPropagation();
      onClick();
      paintRows();
    });
    b._paint = function () {
      var st = getVal();
      v.textContent = st.text;
      v.classList.toggle('on', !!st.on);
    };
    return b;
  }

  function devOn() {
    try {
      var st = JSON.parse(localStorage.getItem('fuego_preview_state_r39') || '{}');
      if (typeof st.devMode === 'boolean') return st.devMode;
    } catch (e) {}
    return !!document.querySelector('.dev-strip');
  }

  function devRow() {
    return { on: devOn(), text: devOn() ? 'ENCENDIDO' : 'APAGADO' };
  }

  function toggleDev() {
    var ver = document.querySelector('.es-footer .ver');
    if (!ver) {
      toast('LA PUERTA NO ESTÁ AQUÍ — abre <b>AJUSTES</b> primero');
      return;
    }
    var was = devOn();
    var n = 0;
    var step = function () {
      var el = document.querySelector('.es-footer .ver');
      if (!el) return;
      try { el.click(); } catch (e) { /* mejor esfuerzo */ }
      n++;
      if (n < 8) {
        setTimeout(step, 70);
      } else {
        setTimeout(function () {
          var now = devOn();
          paintRows();
          if (now) {
            toast('<b>MODO DESARROLLADOR · ENCENDIDO</b><br>la tira DEV vive en la HOME, arriba del todo');
          } else {
            toast('<b>MODO DESARROLLADOR · APAGADO</b>');
          }
        }, 260);
      }
    };
    step();
  }

  /* el cajón del desarrollo del canon — su puerta era un susurro
     de 7px que el Director no podía ver: ahora vive AQUÍ, visible */
  function openDevCajon() {
    var btn = document.querySelector('.es-dev');
    if (!btn) {
      toast('EL CAJÓN NO ESTÁ AQUÍ — abre <b>AJUSTES</b> primero');
      return;
    }
    try { btn.click(); } catch (e) { /* mejor esfuerzo */ }
  }

  function iconsRow() {
    return { on: homeIconsOn(), text: homeIconsOn() ? 'CON GLIFOS' : 'SOLO PALABRA' };
  }
  function toggleIcons() {
    try { localStorage.setItem(HOME_ICONS_KEY, homeIconsOn() ? '0' : '1'); } catch (e) {}
    applyHomeIconsClass();
  }

  function buildDev() {
    /* v14.65 · LA PUERTA OCULTA DE VERDAD (orden del Director: «no
       debe aparecer ese botón… no debe mostrarse como opción
       disponible»): la sección DESARROLLO sólo vive para quien YA
       abrió las Puertas de Adriel (7 toques silenciosos) o encendió
       el toggle del panel. Para el usuario final: ni sección, ni
       interruptor, ni rastro. */
    var on = devOn();
    var viva = document.querySelector('.r80-dev');
    if (!on) {
      if (viva && viva.parentNode) viva.parentNode.removeChild(viva);
      return;
    }
    if (viva) return;
    var foot = document.querySelector('.es-footer');
    if (!foot) return;
    var wrap = document.createElement('div');
    wrap.className = 'r80-dev';
    var title = document.createElement('div');
    title.className = 'r80-dev-title';
    title.textContent = 'DESARROLLO — LAS PUERTAS DEL DIRECTOR';
    wrap.appendChild(title);
    wrap.appendChild(makeRow('MODO DESARROLLADOR', devRow, toggleDev));
    wrap.appendChild(makeRow('AJUSTES DE DESARROLLO', function () {
      return { on: false, text: 'EL CAJÓN →' };
    }, openDevCajon));
    wrap.appendChild(makeRow('ICONOS EN LA HOME', iconsRow, toggleIcons));
    var hint = document.createElement('div');
    hint.className = 'r80-hint';
    hint.textContent = 'el cajón lo guarda todo: simulador, racha, premium, listas · la tira DEV vive en la HOME';
    wrap.appendChild(hint);
    foot.parentElement.insertBefore(wrap, foot.nextSibling);
  }

  function paintRows() {
    var rows = document.querySelectorAll('.r80-row');
    for (var i = 0; i < rows.length; i++) if (rows[i]._paint) rows[i]._paint();
  }

  /* ── 8 · EL VIGILANTE BARATO ────────────────────────────────────── */
  function scan() {
    decorateFavs();
    sealDrawer();
    casaTouch();
  }
  function scanHeavy() {
    buildDev();
    paintRows();
    autoFocus();
    applyHomeIconsClass(); /* idempotente: sobrevive a la hidratación */
  }
  var pend = false;
  function onMutate() {
    try { scan(); } catch (e) { /* nunca en el camino */ }
    if (pend) return;
    pend = true;
    setTimeout(function () {
      pend = false;
      try { scanHeavy(); } catch (e) {}
    }, 150);
  }

  loadNativeCats();
  applyHomeIconsClass();
  var mo = new MutationObserver(onMutate);
  mo.observe(document.body, { childList: true, subtree: true });

  /* arranque */
  scan();
  scanHeavy();
  /* el estado dev puede cambiar por la puerta de la versión:
     repintamos sus etiquetas al volver a Ajustes */
  setInterval(function () {
    if (document.querySelector('.r80-row')) paintRows();
  }, 1200);
})();
