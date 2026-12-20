// ════════════════════════════════════════════════════════════════════
// FUEGO v10.0.0 «EL NAVEGANTE» · CASA SERVER VIVA
// ────────────────────────────────────────────────────────────────────
// v9.0.0: el sirviente de la casa — sirve el web .85 VERBATIM desde
// 127.0.0.1 y reinjecta semilla + telar en el index.
//
// v10.0.0 · LA CASA SIEMPRE VIVA: el servidor ya NO pertenece a la
// CasaVivaScreen — es un SINGLETON GLOBAL que nace con la app y vive
// mientras viva el proceso. ¿Por qué? Porque LA CARTA FLOTANTE .85
// (la ventana que aparece al entrar por RECIENTES a una app enemiga)
// es una PÁGINA del web .85 — y necesita que la casa esté servida
// ANTES de que la casa esté en pantalla. El motor manda; la casa
// sirve; la carta flota.
//
// Además sirve /flotante con SU semilla (la foto real del Anclaje,
// antes de que el primer chunk corra).
// ════════════════════════════════════════════════════════════════════
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle, MethodChannel;
import 'package:shared_preferences/shared_preferences.dart';

/// El payload de arranque que el servidor inyecta en el index.
typedef BootProvider = Future<Map<String, Object?>> Function();

class CasaServer {
  // ── EL SINGLETON: la casa vive con la app ──
  static CasaServer? _instance;
  static CasaServer get instance => _instance ??= CasaServer._();

  /// El canal que registra la URL viva en el nativo (la carta la lee).
  static const _casaChannel = MethodChannel('com.fuego.launcher/casa');

  /// v14.49 · LA SEMILLA DEL FUEGO — el estado vivo del motor (la
  /// intensidad y el premium) para LA CARTA FLOTANTE: la página
  /// /flotante vive en SU PROPIO WebView con SU localStorage vacío
  /// — sin esta semilla, la línea FUEGO de la carta nacía «—» (guion)
  /// en vez del número real (denuncia del Director). El puente la
  /// refresca en cada push del estado; el servidor la planta en la
  /// página al servirla.
  static Map<String, Object?> fuegoSemilla = {};

  HttpServer? _server;
  String? _photoPath;
  BootProvider? _boot;

  CasaServer._();

  /// v10: el proveedor de arranque se instala al nacer la app.
  void installBoot(BootProvider boot) => _boot = boot;

  /// La foto del Anclaje Visual cambió.
  void setPhoto(String? path) => _photoPath = path;

  /// v10: la foto, leída del motor (para cuando el boot no corrió aún).
  Future<void> refreshPhotoFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final p = prefs.getString('fuego_photo_path') ?? '';
      _photoPath = p.isEmpty ? null : p;
    } catch (_) {}
  }

  int get port => _server?.port ?? 0;
  bool get isRunning => _server != null;

  /// La URL de la casa.
  String get url => 'http://127.0.0.1:$port/';

  /// Arranca el servidor (idempotente). Registra el puerto en el
  /// nativo para que LA CARTA FLOTANTE .85 pueda cargar /flotante.
  Future<void> start() async {
    if (_server != null) return;
    _server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      0, // puerto efímero: sin colisiones
    );
    _server!.listen(_handleRequest, onError: (_) {});
    // La carta y el navegador necesitan la URL viva en el mundo nativo.
    try {
      await _casaChannel.invokeMethod('registerUrl', {'url': url});
    } catch (_) {}
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  // ──────────────────────────────────────────────────────────────
  // EL MAPA: cada ruta del web .85, servida tal cual nació.
  // ──────────────────────────────────────────────────────────────

  Future<void> _handleRequest(HttpRequest req) async {
    try {
      final res = req.response;
      var path = req.uri.path;
      // v15.12.0 · EL READER DEL NAVEGANTE — el modo «Lectura» de
      // BRASAS pide el texto limpio de la web aquí (POST /api/reader).
      // Antes TODOS los POST morían en 405 y el reader decía «Página
      // ilegible» en cada web: el navegador quedaba cojo. Ahora la
      // casa lo sirve (fetch + extracción honesta, sin dependencias).
      if (req.method == 'POST' && path == '/api/reader') {
        await _serveReader(req, res);
        return;
      }
      if (req.method != 'GET' && req.method != 'HEAD') {
        res.statusCode = HttpStatus.methodNotAllowed;
        await res.close();
        return;
      }
      if (path == '/') path = '/index.html';

      // La foto real del Anclaje Visual: bytes del motor.
      if (path == '/__photo') {
        await _servePhoto(res);
        return;
      }

      // LA CARTA FLOTANTE .85 — su página, con la foto sembrada.
      if (path == '/flotante' || path == '/flotante/') {
        await _serveFlotante(res);
        return;
      }

      // ────────────────────────────────────────────────────────────
      // v14.64.0 «EL REGRESO DE BRASAS» · EL NAVEGANTE NACE DE LA
      // CASA (otra vez — la línea v14.25+ lo perdió con el cambio
      // de linaje y el móvil quedó con el Navegante 4.0 de la v12).
      //
      // BRASAS (el navegador v14) vive DENTRO del APK como export
      // estático y se sirve por aquí — la búsqueda rápida del
      // launcher abre http://127.0.0.1:<puerto>/brasas/?q=…
      // CERO dependencias externas: sin red, sin preview, sin 404.
      // ────────────────────────────────────────────────────────────
      if (path == '/brasas' || path == '/brasas/') {
        await _serveBrasasIndex(res, req);
        return;
      }
      if (path.startsWith('/brasas/')) {
        await _serveBrasasAsset(res, req, path);
        return;
      }
      // v15.19.2 · P0 · LA CASA TIENE PRIORIDAD EN LA RAÍZ.
      // La v15.19.1 secuestró TODOS los /_next/* hacia BRASAS y con
      // ello MATÓ A LA CASA: el web .85 TAMBIÉN es un export Next y
      // carga SUS chunks (9e5a…r85.js, CSS, media) desde /_next/
      // estáticos de raíz — la home amaneció desparramada, sin swipe
      // y con la foto rota (la denuncia de las 08:15). La ley de la
      // casa: la RAÍZ es de la .85 (su bundle nació para servirse
      // en /); BRASAS vive BAJO /brasas/ (su basePath); el fallback
      // hacia BRASAS queda SOLO para un bundle que olvide su basePath
      // (la defensa de v15.19.1, ahora BIEN ordenada: primero la
      // casa, después el huésped).
      if (path.startsWith('/_next/static/') ||
          path == '/navegante.svg' || path == '/logo.svg') {
        final casa = await _loadAsset('assets/web85$path');
        if (casa != null) {
          res.statusCode = HttpStatus.ok;
          res.headers.contentType = ContentType.parse(_mime(path));
          res.headers.set('Cache-Control', 'public, max-age=3600');
          res.contentLength = casa.length;
          if (req.method != 'HEAD') res.add(casa);
          await res.close();
          return;
        }
        await _serveBrasasAsset(res, req, '/brasas$path');
        return;
      }

      // v14.4 · EL FAVICON SIN 404: el index de BRASAS pide /brasas.svg
      // (favicon y logo, ruta absoluta del basePath) — el export lo
      // lleva en su raíz (assets/brasas/brasas.svg). Sin esta línea,
      // cada carga del navegador pagaba un 404 silencioso.
      if (path == '/brasas.svg' || path == '/brasas/logo.svg' ||
          path == '/brasas/navegante.svg') {
        await _serveBrasasAsset(res, req, '/brasas/${path.split('/').last}');
        return;
      }

      // Protección contra traversal: solo rutas limpias dentro del web.
      final clean = path.split('/').where((s) => s.isNotEmpty).toList();
      if (clean.any((s) => s.contains('..'))) {
        res.statusCode = HttpStatus.forbidden;
        await res.close();
        return;
      }

      // ────────────────────────────────────────────────────────────
      // v13.1.0 «LA CASA NATIVA» · EL CANON YA NO VIVE DE REHÉN.
      //
      // Hasta hoy la .85 montaba el canon ENTERO (17.500 líneas
      // con sus animaciones) en un iframe OCULTO que cargaba AL
      // ARRANQUE de la app — la casa nacía arrastrando la Liga a
      // cuestas y por eso TODO iba lento («la liga y la tribu va
      // todo lento, las animaciones lento, y todo»). Ahora la casa
      // sirve un STUB: cuando el usuario pide la Liga, el stub
      // avisa al nativo (FuegoFlutter → 'canon') y Flutter abre el
      // canon en su PROPIA WebView dedicada — a pantalla completa,
      // sin la .85 debajo comiendo ciclos. Si el nativo no
      // responde en 1,6 s (?__real=1), se sirve el canon de siempre:
      // la casa NUNCA se queda sin Liga.
      // ────────────────────────────────────────────────────────────
      if (path.startsWith('/canon/')) {
        final esReal = (req.uri.query ?? '').contains('__real=1');
        if (!esReal && path.endsWith('.html')) {
          await _serveCanonStub(res);
          return;
        }
        // El fallback (o los estáticos del canon): tal cual.
      }

      if (path == '/index.html') {
        await _serveIndex(res);
        return;
      }

      // Todo lo demás: el asset .85 verbatim.
      final data = await _loadAsset('assets/web85$path');
      if (data == null) {
        // v17.4.0 · LOS 404 DE VERDAD — el fallback a anchor.png existe por
        // la foto del tour (v15.19.3 F2b), pero servía PNG con 200 TAMBIÉN
        // a los .js/.css ausentes: un asset sin declarar en pubspec fallaba
        // EN SILENCIO (así murió el botón del oro: _r126 nunca viajó y el
        // <script> recibió una imagen). El código ausente grita ahora 404.
        final esCodigo = path.endsWith('.js') || path.endsWith('.css') ||
            path.endsWith('.mjs') || path.endsWith('.json');
        if (esCodigo) {
          res.statusCode = HttpStatus.notFound;
          await res.close();
          return;
        }


        // v15.19.3+ · F2b (auditoría): la foto del tour/ancla vive en el

        // CACHÉ de image_picker y el OS puede purgarla — el 404 dejaba

        // la foto ROTA tras una limpieza. Ahora cae al asset por defecto

        // (la foto principal de la casa vive en data:URI de localStorage

        // y sobrevive a todo; esto sólo afecta al flujo tour/ancla).

        try {

          final bytes = await rootBundle.load('assets/arte/anchor.png');

          res.headers.contentType = ContentType.binary;

          res.add(bytes.buffer.asUint8List());

          await res.close();

        } catch (_) {

          res.statusCode = HttpStatus.notFound;

          await res.close();

        }
        return;
      }
      res.statusCode = HttpStatus.ok;
      res.headers.contentType = ContentType.parse(_mime(path));
      res.headers.set('Cache-Control', 'public, max-age=3600');
      res.contentLength = data.length;
      if (req.method != 'HEAD') res.add(data);
      await res.close();
    } catch (_) {
      try {
        await req.response.close();
      } catch (_) {}
    }
  }

  // ──────────────────────────────────────────────────────────────
  // EL STUB DEL CANON — la puerta que pide pantalla propia.
  //──────────────────────────────────────────────────────────────
  Future<void> _serveCanonStub(HttpResponse res) async {
    const html = '''<!doctype html>
<html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover, user-scalable=no">
<title>FUEGO · La Liga</title>
<style>html,body{margin:0;height:100%;background:#050505;overflow:hidden}
.screen-view{position:fixed;inset:0;display:block}</style></head>
<body>
<div class="screen-view active" id="v" data-view="liga"></div>
<script>
(function(){
  var VISTA = 'liga';
  var serie = null;          // la serie de avisos viva
  var ultimoAviso = 0;
  var abrioEnEsteEpisodio = false;   // el nativo ya abrió esta vez

  function visible(){
    var b = document.body;
    if (!b) return false;
    try { if (b.getBoundingClientRect().height > 1) return true; } catch (e) {}
    try { if (b.offsetParent !== null) return true; } catch (e) {}
    return false;
  }
  function ack(){
    try { return window.parent.__fuegoCanonAck || 0; } catch (e) { return -1; }
  }
  function aviso(){
    try {
      var f = window.parent.__fuegoCanonNativo;
      if (typeof f === 'function') return !!f(VISTA);
    } catch (e) {}
    return false;
  }
  window.switchView = function(v){
    try { v = String(v || 'liga'); } catch (e) { v = 'liga'; }
    VISTA = v;
    var el = document.getElementById('v');
    if (el) el.setAttribute('data-view', v);
    serie = null;            // nueva petición, nueva serie
    ultimoAviso = 0;
    abrioEnEsteEpisodio = false;
    tick();
  };
  function tick(){
    if (!visible()) {
      // Se escondió: el episodio termina — la próxima vez que se
      // vea, se vuelve a pedir (el nativo pudo cerrarse mientras
      // tanto).
      serie = null;
      abrioEnEsteEpisodio = false;
      return;
    }
    if (abrioEnEsteEpisodio) return;   // ya abrió — paz
    var ahora = Date.now(), a = ack();
    if (serie) {
      if (a > serie.ackBase) {         // el nativo abrió
        serie = null;
        abrioEnEsteEpisodio = true;
        return;
      }
      if (ahora - serie.t0 > 1600) {   // nadie vino
        window.__fuegoReal = 1;
        location.replace('/canon/fuego-v37.20.html?__real=1&v='
          + encodeURIComponent(VISTA));
        return;
      }
      if (ahora - serie.tUlt > 450) { serie.tUlt = ahora; aviso(); }
      return;
    }
    if (ahora - ultimoAviso > 600) {
      ultimoAviso = ahora;
      serie = { ackBase: a, t0: ahora, tUlt: ahora };
      aviso();
    }
  }
  setInterval(tick, 150);
  try {
    new IntersectionObserver(function (ents){
      if (ents && ents[0] && ents[0].isIntersecting) tick();
    }).observe(document.body);
  } catch (e) {}
  tick();
})();
</script></body></html>''';
    final body = utf8.encode(html);
    res.statusCode = HttpStatus.ok;
    res.headers.contentType = ContentType.parse('text/html; charset=utf-8');
    res.headers.set('Cache-Control', 'no-store');
    res.contentLength = body.length;
    res.add(body);
    await res.close();
  }

  Future<void> _serveIndex(HttpResponse res) async {
    final html = await rootBundle.loadString('assets/web85/index.html');
    final boot = await _boot?.call() ?? <String, Object?>{};
    final telar = await rootBundle.loadString('assets/web85/__telar.js');

    final bootJson = jsonEncode(boot); // {"state":{...},"apps":"[...]"}
    // ────────────────────────────────────────────────────────────────
    // v13.0.1 · EL ALIENTO III — EL PULSO + EL CAJÓN.
    //
    // EL ALIENTO II (v13) mató los 17 backdrop-filter compuestos, la
    // corona de doble sombra y las animaciones durante el teclado. El
    // Director pidió AHORA la optimización EXTREMA total. Lo que faltaba:
    //
    // EL PULSO (el script, PRIMERO en <head>): el script de arranque de
    // la .85 escucha window.resize + visualViewport.resize y recalcula
    // TODO (clases + 4 variables CSS) en CADA evento. Al abrir el
    // teclado Android dispara 20-60 eventos en 300ms → 20-60 recálculos
    // completos del DOM Next.js. EL PULSO envuelve esos listeners con un
    // mínimo de 110ms entre latidos: la geometría llega (2-3 cálculos),
    // el tropel muere. La pausa «fuego-teclado» del II MURIÓ en la
    // v13.2.0 por mandato del Director («las animaciones funcionen
    // como de normal» con el teclado); EL PULSO protege el REÁLISEO.
    //
    // EL CAJÓN: sus filas ganan content-visibility:auto (el paint de
    // las apps fuera de pantalla deja de pagarse en cada frame de
    // scroll del cajón) y overscroll-behavior:contain (sin cadena).
    // ────────────────────────────────────────────────────────────────
    const pulso = '''
<script id="fuego-pulso">(function(){
  if(window.__fuegoPulso) return; window.__fuegoPulso = 1;
  var TH = 110;
  var orig = EventTarget.prototype.addEventListener;
  EventTarget.prototype.addEventListener = function(type, fn, opts){
    var esResize = (type === 'resize');
    var esVV = false;
    try{ esVV = !!(window.visualViewport && this === window.visualViewport); }catch(e){}
    if(esResize && (this === window || esVV) && typeof fn === 'function'){
      var last = 0, pend = null;
      var fire = function(e){ last = Date.now(); pend = null; try{ fn(e); }catch(ex){} };
      var wrapped = function(e){
        if(pend !== null) return;
        var now = Date.now(), gap = now - last;
        if(gap >= TH){ fire(e); return; }
        pend = e; setTimeout(function(){ fire(pend); }, TH - gap + 2);
      };
      return orig.call(this, type, wrapped, opts);
    }
    return orig.call(this, type, fn, opts);
  };
})();</script>''';
    const aliento = '''
<style id="fuego-aliento">
@keyframes espejo-dot-pulse{0%,to{transform:scale(1);opacity:.85}50%{transform:scale(1.35);opacity:1}}
@keyframes espejo-cta-glow{0%,to{opacity:.92}50%{opacity:1}}
@keyframes espejo-ember-breathe{0%,to{opacity:.8}50%{opacity:1}}
.wb-callout-dot,.espejo-week .dot.lit.last{box-shadow:0 0 10px #ffb53da6}
.espejo-cta{box-shadow:0 0 14px #ff8a1f2a,inset 0 0 8px #ff8a1f0f}
.monk-tip,.forge-dev,.dev-strip,.dr-scrim,.pr-wrap,.dr-bubble,.qs2-handoff,
.st-tabbar,.home-quiet-chip,.lc.lg-header,.lc.week-pop,.lc.sticky,.lc.tabbar,
.lc.rankup-veil,.lc.rankup-card,.lc.toast,.lc.pd-card,.lc.sh2-veil{
backdrop-filter:none!important;-webkit-backdrop-filter:none!important;
background:rgba(9,9,9,.97)!important}
.lc .crown{filter:drop-shadow(0 2px 5px #0009)!important;will-change:transform}
.lc .podium{contain:layout style paint}
.lc .week-pop li,.lc .lb-champions .row,.lc ol li,.lc ul li{
content-visibility:auto;contain-intrinsic-size:auto 48px}
/* — v13.0.1 · EL CAJÓN A 60fps: lo que no se ve, no se paga ————— */
/* v15.0.0 · LA FILA DE SU TALLA: 64 px de intrinsic ≠ fila real
   (~53 px) → el ancla de scroll corregía EN PLENO FLING (el
   aterrizaje brusco del riel). La talla honesta: 53 px, la MISMA
   que dibuja el cajón. */
.dr-scroll .dr-row{content-visibility:auto;contain-intrinsic-size:auto 53px}
.dr-scroll{overscroll-behavior-y:contain}
</style>
''';
    // ────────────────────────────────────────────────────────────
    // v15.19.2 · §8 · LA HOME DE PIEDRA (orden del Director: «que
    // siempre estén fijas y calculadas de antemano»). Medido en el
    // banco del repro: al volver a la home pasaban DOS cosas durante
    // ~600 ms — la FOTO nacía a ratio 4:3 (269 px) y crecía a su
    // ratio real (447 px), y el contenedor .f-anim-fade-up re-coría
    // su f-fade-up (0,6 s de subida+fade): el bloque entero se
    // desplazaba ~7 px. Dos clavos, familia del telar (sin tocar el
    // bundle compilado):
    //   1 · EL ASPECTO APRENDIDO — el ratio NATURAL de la foto (la
    //       ley del encuadre r44: «la holgura se calcula POR EJE con
    //       el aspect natural») se aprende del img vivo UNA vez y se
    //       clava por CSS: la foto nace ASSENTADA en cada montaje.
    //   2 · LA ENTRADA CLAVADA — cuando la home nace, su fade-up
    //       muere ANTES del primer paint (el observador corre en
    //       microtask). Al IRSE la home, el clavo se retira: las
    //       demás vistas (cajón, búsqueda) conservan SU entrada.
    //       La home aparece como un launcher de verdad: fija.
    // ────────────────────────────────────────────────────────────
    const piedra = '''
<script id="fuego-piedra">(function(){
  if (window.__fuegoPiedra) return; window.__fuegoPiedra = 1;
  try {
    function aplicar(r){
      if (!r) return;
      var s = document.getElementById('fuego-aspecto');
      if (!s){ s = document.createElement('style'); s.id = 'fuego-aspecto';
        (document.head || document.documentElement).appendChild(s); }
      s.textContent = '.anchor-photo img,.anchor-mat img{aspect-ratio:'
        + r + ' !important}';
    }
    try { aplicar(window.localStorage.getItem('fuego.photoAspect')); } catch (e) {}
    document.addEventListener('load', function(ev){
      try {
        var t = ev.target;
        if (!t || t.tagName !== 'IMG') return;
        if (!(t.closest('.anchor-photo') || t.closest('.anchor-mat'))) return;
        if (!t.naturalWidth) return;
        var r = (t.naturalWidth / t.naturalHeight).toFixed(4);
        if (r !== window.localStorage.getItem('fuego.photoAspect')){
          window.localStorage.setItem('fuego.photoAspect', r);
          aplicar(r);
        }
      } catch (e) {}
    }, true);
  } catch (e) {}
  try {
    var css = document.createElement('style');
    css.id = 'fuego-piedra-css';
    css.textContent = 'html.fuego-piedra .f-anim-fade-up{animation:none!important}';
    (document.head || document.documentElement).appendChild(css);
    function clavar(){
      try { document.documentElement.classList.add('fuego-piedra'); } catch (e) {}
    }
    function soltar(){
      try { document.documentElement.classList.remove('fuego-piedra'); } catch (e) {}
    }
    if (document.querySelector('.home-wrap')) clavar();
    var ojo = new MutationObserver(function(muts){
      for (var i = 0; i < muts.length; i++){
        var an = muts[i].addedNodes, rn = muts[i].removedNodes;
        for (var j = 0; j < an.length; j++){
          var n = an[j];
          if (n.nodeType !== 1) continue;
          if ((n.classList && n.classList.contains('home-wrap')) ||
              (n.querySelector && n.querySelector('.home-wrap'))) { clavar(); return; }
        }
        for (var k = 0; k < rn.length; k++){
          var m = rn[k];
          if (m.nodeType !== 1) continue;
          if ((m.classList && m.classList.contains('home-wrap')) ||
              (m.querySelector && m.querySelector('.home-wrap'))) { soltar(); return; }
        }
      }
    });
    ojo.observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  // ────────────────────────────────────────────────────────────
  // v15.19.3 · TERCER CLAVO · EL DÍA CLAVADO. El componente del
  // día re-mide su fontSize en cada montaje y cada medida salía
  // distinta (banco: 22→20→17px) — la fila entera saltaba 3-8px en
  // cada vuelta del cajón (día, llama, número y la foto debajo).
  // La piedra aprende el tamaño ASSENTADO y lo clava con
  // !important al nacer la home; la adaptación vive en la clave
  // (texto del día + ancho del viewport).
  // ────────────────────────────────────────────────────────────
  try {
    function diaEl(){ return document.querySelector('.home-wrap .home-date'); }
    function vozDia(){
      // v17.7 · LA VOZ EN LA CLAVE (cura Sora — auditoría tipográfica):
      // el tamaño aprendido del día depende de la tipografía (Sora
      // mide +20 % que Rajdhani al mismo px). Sin la voz en la clave,
      // el día clavaba el tamaño aprendido con la fuente ANTERIOR y
      // saltaba/temblaba al cambiar de voz.
      try {
        var w = document.querySelector('.home-wrap');
        if (!w) return 'x';
        var m = (w.className || '').match(/font-(sora|rajdani|sistema)/);
        return m ? m[1] : 'sora';
      } catch (e) { return 'x' }
    }
    function claveDia(){
      var el = diaEl(); if (!el) return null;
      var t = (el.textContent || '').trim();
      if (!t) return null;
      return 'fuego.fechaFS|' + vozDia() + '|' + window.innerWidth + '|' + t;
    }
    function clavarDia(){
      var el = diaEl(); if (!el) return;
      var k = claveDia(); if (!k) return;
      var v = null;
      try { v = window.localStorage.getItem(k); } catch (e) {}
      if (v) {
        var n = parseFloat(v);
        if (!n || n < 11 || n > 15) {
          try { window.localStorage.removeItem(k); } catch (e) {}
          return;
        }
        el.style.setProperty('font-size', v, 'important');
      }
    }
    function aprenderDia(){
      var el = diaEl(); if (!el) return;
      var k = claveDia(); if (!k) return;
      var ya = null;
      try { ya = window.localStorage.getItem(k); } catch (e) {}
      if (ya) return; // ya hay verdad clavada para hoy y este ancho
      var m1 = getComputedStyle(el).fontSize;
      setTimeout(function(){
        try {
          var el2 = diaEl(); if (!el2) return;
          var m2 = getComputedStyle(el2).fontSize;
          var n2 = parseFloat(m2) || 0;
          if (m1 === m2) {
            if (n2 >= 11 && n2 <= 15) {
              try { window.localStorage.setItem(k, m2); } catch (e) {}
              el2.style.setProperty('font-size', m2, 'important');
            }
          } else {
            // aún se acomodaba: una muestra más, ya en reposo
            setTimeout(function(){
              try {
                var el3 = diaEl(); if (!el3) return;
                var m3 = getComputedStyle(el3).fontSize;
                if (m2 === m3) {
                  try { window.localStorage.setItem(k, m3); } catch (e) {}
                  el3.style.setProperty('font-size', m3, 'important');
                }
              } catch (e) {}
            }, 600);
          }
        } catch (e) {}
      }, 900);
    }
    function naceDia(muts){
      for (var i = 0; i < muts.length; i++){
        var an = muts[i].addedNodes;
        for (var j = 0; j < an.length; j++){
          var n = an[j];
          if (n.nodeType !== 1) continue;
          if ((n.classList && n.classList.contains('home-date')) ||
              (n.querySelector && n.querySelector('.home-date'))) {
            clavarDia(); aprenderDia(); return;
          }
        }
      }
    }
    if (document.querySelector('.home-wrap .home-date')) { clavarDia(); aprenderDia(); }
    var ojoDia = new MutationObserver(naceDia);
    ojoDia.observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();</script>
<script id="fuego-agarre">
(function(){
  function esAgarre(el, sheet){
    try {
      var r = sheet.getBoundingClientRect();
      var y = (el.getBoundingClientRect && el.getBoundingClientRect().top) || 0;
      return (y - r.top) < Math.max(52, r.height * 0.13);
    } catch (e) { return false; }
  }
  function vigilar(sheet){
    if (sheet.__fuegoAgarre) return; sheet.__fuegoAgarre = 1;
    sheet.addEventListener('pointerdown', function(ev){
      var t = ev.target;
      if (!t || !t.closest) return;
      if (esAgarre(t, sheet)) return;
      ev.stopPropagation();
    }, true);
  }
  function escan(){
    try {
      var hojas = document.querySelectorAll(
        '[class*="nv-safe-bottom"][class*="rounded-t-"]');
      for (var i = 0; i < hojas.length; i++) vigilar(hojas[i]);
    } catch (e) {}
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', function(){ escan(); });
  } else { escan(); }
  try {
    var ojo = new MutationObserver(escan);
    ojo.observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();
</script>''';
    final inject =
        '$pulso<script>window.__FUEGO_BOOT__ = $bootJson;</script><script>$telar</script>$piedra$aliento';

    // replaceFirstMapped: el reemplazo va por función — ni un «$» del
    // JSON (frases, claves) puede deformar la semilla.
    final rewritten = html.replaceFirstMapped(
      RegExp(r'<head>'),
      (m) => '<head>$inject',
    );

    final body = utf8.encode(rewritten);
    res.statusCode = HttpStatus.ok;
    res.headers.contentType = ContentType.parse('text/html; charset=utf-8');
    res.headers.set('Cache-Control', 'no-store');
    res.contentLength = body.length;
    res.add(body);
    await res.close();
  }

  // ──────────────────────────────────────────────────────────────
  // LA CARTA FLOTANTE .85 — verbatim, con la foto sembrada ANTES
  // de que su componente corra (la página lee localStorage para el
  // aro — aquí decide SU foto, la del motor).
  //
  // v10.0.0 «EL NAVEGANTE» · MODO CARTA: la página nació como ruta
  // del web completo (fondo negro, carta a 88 px del borde); en la
  // VENTANA FLOTANTE del nativo, la carta ES la página. La única
  // cirugía permitida (la MISMA ley del telar: solo en <head>): un
  // velo de estilos que despoja el fondo, suelta la carta de su
  // posición absoluta y deja que fluya — la .85 mide su propia
  // altura y la reporta (FuegoFlotante.reportHeight). Ni un píxel
  // de la carta se toca: ella se dibuja a sí misma.
  // ──────────────────────────────────────────────────────────────

  Future<void> _serveFlotante(HttpResponse res) async {
    final html = await rootBundle.loadString('assets/web85/flotante/index.html');
    await refreshPhotoFromPrefs();
    // v14.32 · sin foto: cadena vacía (la carta pinta su marco
    // neutro) — jamás el stock impuesto.
    final photo = (_photoPath == null || _photoPath!.isEmpty)
        ? ''
        : '/__photo';
    // v14.49 · LA SEMILLA COMPLETA — foto + FUEGO DE VERDAD: la
    // carta lee el estado de esta llave (su WebView nace sin nada);
    // con la intensidad aquí, la línea FUEGO muestra EL NÚMERO REAL
    // y las dosis saben si alcanzan. El premium viaja también.
    // v14.56 · LA ELECCIÓN DEL PASE FLOTANTE — 'sin' = la carta de
    // las versiones anteriores (sin frase bajo el anillo).
    final prefs = await SharedPreferences.getInstance();
    final flotanteFrase =
        prefs.getString('fuego.flotante.frase') == 'sin' ? 'sin' : 'con';
    final sem = <String, Object?>{
      'photoUrl': photo,
      'flotanteFrase': flotanteFrase,
      ...CasaServer.fuegoSemilla,
    };
    final semJson = jsonEncode(sem);
    final inject = '<script>try{localStorage.setItem('
        "'fuego_preview_state_r39',"
        "'$semJson');}catch(e){}</script>'"
        // v14.41 · EL VOLVER DE LA CARTA, POR VÍA NATIVA — el viejo
        // wrap de la bandera localStorage se retira (se inyectaba
        // antes de que FuegoFlotante existiera: el wrap moría y el
        // VOLVER nunca cobraba). La carta encola en FireState y el
        // puente drena al despertar: la ruleta SIEMPRE nace.
        '<style id="__fuego_carta">'
        // El modo carta: el cuerpo transparente (la ventana ya vela
        // al enemigo con su dim), la casa sin altura, la carta estática.
        'html,body{background:transparent!important;margin:0!important;'
        'padding:0!important;overflow:hidden!important;height:auto!important}'
        '.fl-house{background:transparent!important;min-height:0!important;'
        'height:auto!important;width:100%!important;overflow:visible!important}'
        '.flotante{position:static!important;top:0!important;left:0!important;'
        'right:0!important;margin:0!important;width:auto!important;'
        'box-shadow:0 18px 46px #000000c7,0 2px 10px #00000080!important}'
        '[role="region"],.fixed{display:none!important}'
        '</style>'
        // v14.55 · LA FRASE BAJO EL ANILLO — orden del Director: el
        // texto real de la Home, debajo de la respiración de 15 s,
        // desnudo (sin comillas) y con la gramática de la carta
        // (hairline sereno + Sora light). Fuentes: el contrato
        // cardData().phrase (el motor, fresco) o la semilla dream.
        '<style id="__fl_frase_css">'
        '#__fl_frase{margin:13px auto 1px;padding:0 30px;'
        'font-family:Sora,"Segoe UI",system-ui,sans-serif;'
        'font-weight:300;font-size:12.5px;line-height:1.55;'
        'letter-spacing:.4px;color:#b9b2a6;text-align:center}'
        '#__fl_frase:before{content:"";display:block;width:34px;'
        'height:1px;background:#ededed1a;margin:0 auto 9px}'
        '</style>'
        '<script id="__fl_frase_js">(function(){'
        'function fuente(){'
        'try{var cd=window.FuegoFlotante&&window.FuegoFlotante.cardData'
        '&&window.FuegoFlotante.cardData();'
        'if(cd){var p=(JSON.parse(cd).phrase||"").toString().trim();'
        'if(p)return p}}catch(e){}'
        'try{var d=JSON.parse(localStorage.getItem("fuego_preview_state_r39")||"{}").dream;'
        'if(d&&(d=""+d).trim())return d.trim()}catch(e){}'
        'return null}'
        'function pintar(){'
        'try{'
        // v14.58 · P2 · LA VERDAD EN EL CONTRATO — el motor manda:
        // cardData().fraseViva (fresco en cada latido, la MISMA
        // llave que la carta nativa) decide; el localStorage es
        // sólo respaldo (la semilla del arranque frío). Así la
        // carta JAMÁS resucita la versión antigua: ni el caché del
        // WebView ni el store de React pueden pisar la verdad.
        'var off=false,dicho=false;'
        'try{var cd=window.FuegoFlotante&&window.FuegoFlotante.cardData&&window.FuegoFlotante.cardData();'
        'if(cd){var fv=(JSON.parse(cd).fraseViva||"").toString();'
        'if(fv){off=fv==="sin";dicho=true}}}catch(e){}'
        // v14.58 · EL CONTRATO MANDA — el localStorage sólo decide si
        // el contrato NO dijo nada (arranque frío sin puente): sin el
        // «dicho», un 'sin' viejo del storage resucitaba SOBRE la
        // palabra fresca del contrato (cazado por el banco T9c: la
        // carta quedaba sin frase aunque el contrato dijera 'con').
        'if(!dicho){try{off=JSON.parse(localStorage.getItem("fuego_preview_state_r39")||"{}").flotanteFrase==="sin"}catch(e){}}'
        'if(off){var vieja=document.getElementById("__fl_frase");'
        'if(vieja)vieja.remove();return}'
        'var fila=document.querySelector(".fl-ring-row");'
        'if(!fila)return;'
        'var p=fuente();'
        'var v=document.getElementById("__fl_frase");'
        'if(!p){if(v)v.remove();return}'
        'if(v&&v.getAttribute("data-p")===p)return;'
        'if(v)v.remove();'
        'var el=document.createElement("div");'
        'el.id="__fl_frase";el.setAttribute("data-p",p);'
        'el.textContent=p;'
        'fila.insertAdjacentElement("afterend",el);'
        '}catch(e){}}'
        'function arrancar(){'
        'if(document.querySelector(".fl-ring-row")){pintar();'
        'try{new MutationObserver(pintar).observe(document.body,'
        '{childList:true,subtree:true})}catch(e){}}'
        'else setTimeout(arrancar,80)}'
        'arrancar();'
        'setInterval(pintar,1500);'
        '})();</script>';

    final rewritten = html.replaceFirstMapped(
      RegExp(r'<head>'),
      (m) => '<head>$inject',
    );
    final body = utf8.encode(rewritten);
    res.statusCode = HttpStatus.ok;
    res.headers.contentType = ContentType.parse('text/html; charset=utf-8');
    res.headers.set('Cache-Control', 'no-store');
    res.contentLength = body.length;
    res.add(body);
    await res.close();
  }

  // ──────────────────────────────────────────────────────────────
  // v14.64.0 · BRASAS EN CASA — el navegador servido desde el APK
  // (canon v14.6/14.8, intacto: el index sin caché para que las
  // actualizaciones apliquen ya; los estáticos con hash
  // (_next/static/**) con caché larga).
  // ──────────────────────────────────────────────────────────────

  Future<void> _serveBrasasIndex(HttpResponse res, HttpRequest req) async {
    final data = await _loadAsset('assets/brasas/index.html');
    if (data == null) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }
    res.statusCode = HttpStatus.ok;
    res.headers.contentType = ContentType.parse('text/html; charset=utf-8');
    res.headers.set('Cache-Control', 'no-store');
    res.contentLength = data.length;
    if (req.method != 'HEAD') res.add(data);
    await res.close();
  }

  Future<void> _serveBrasasAsset(
      HttpResponse res, HttpRequest req, String path) async {
    var rel = path.substring('/brasas/'.length);
    if (rel.isEmpty) rel = 'index.html';

    // Traversal: nada de salirse de la casa.
    final clean = rel.split('/').where((s) => s.isNotEmpty).toList();
    if (clean.isEmpty || clean.any((s) => s.contains('..'))) {
      res.statusCode = HttpStatus.forbidden;
      await res.close();
      return;
    }

    // Directorio → su index (Next export con trailingSlash).
    final data = await _loadAsset('assets/brasas/$rel') ??
        await _loadAsset('assets/brasas/$rel/index.html');
    if (data == null) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }
    final largo = rel.startsWith('_next/static/');
    res.statusCode = HttpStatus.ok;
    res.headers.contentType = ContentType.parse(_mime(path));
    res.headers.set(
        'Cache-Control', largo ? 'public, max-age=604800' : 'no-store');
    res.contentLength = data.length;
    if (req.method != 'HEAD') res.add(data);
    await res.close();
  }

  /// v15.12.0 · POST /api/reader {url} → {ok,title,html,publishedTime,
  /// domain,url}. EL READER DE BRASAS. Contrato exacto del bundle
  /// (fetch en el componente ol): title + html LIMPIO (texto e
  /// imágenes, sin anuncios ni ruido), publishedTime opcional.
  /// Fetch directo con UA de escritorio, 15 s de techo, HTML
  /// reescrito a lo esencial: párrafos, títulos, imágenes y enlaces
  /// con su src absolutizado. Cero dependencias externas.
  Future<void> _serveReader(HttpRequest req, HttpResponse res) async {
    try {
      final body = await utf8.decoder.bind(req).join();
      final Map<String, dynamic> json = body.isEmpty
          ? <String, dynamic>{}
          : (jsonDecode(body) as Map).cast<String, dynamic>();
      final url = (json['url'] ?? '') as String;
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        res.headers.contentType = ContentType.json;
        res.write('{"ok":false,"error":"URL no válida"}');
        await res.close();
        return;
      }
      final uri = Uri.tryParse(url);
      if (uri == null) throw const FormatException();

      final hc = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      var libro = '';
      try {
        final r = await hc.getUrl(uri)
          ..headers.set('User-Agent',
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
              '(KHTML, like Gecko) Chrome/124.0 Safari/537.36');
        libro = await utf8.decoder.bind((await r.close()).cast<List<int>>()).join();
      } finally {
        hc.close();
      }

      // ── extracción honesta ──
      var title = uri.host.replaceAll('www.', '');
      final mTitle = RegExp(
              r'<title[^>]*>([^<]{1,300})</title>',
              caseSensitive: false)
          .firstMatch(libro);
      if (mTitle != null) title = _desEnt(mTitle.group(1)!);

      // fuera scripts, estilos, navs, footers, forms, svg y comentarios
      var limpio = libro
          .replaceAll(RegExp(r'(?is)<!--.*?-->'), ' ')
          .replaceAll(RegExp(r'(?is)<(script|style|noscript|template|svg|iframe|form|nav|aside|footer|header)[^>]*>.*?</\1>'), ' ')
          .replaceAll(RegExp(r'(?is)<(script|style|noscript)[^>]*/>'), ' ');
      // el cuerpo: el mayor bloque de <(article|main|body)>
      var cuerpo = limpio;
      for (final tag in ['article', 'main', 'body']) {
        final m = RegExp('(?is)<$tag[^>]*>(.*)</$tag>').firstMatch(limpio);
        if (m != null && m.group(1)!.length > cuerpo.length ~/ 2) {
          cuerpo = m.group(1)!;
          break;
        }
      }
      // solo contenido con alma: párrafos, títulos, figuras, listas
      final frag = StringBuffer();
      for (final m in RegExp(
              r'(?is)<(p|h1|h2|h3|h4|li|figure|blockquote|img)[^>]*>(.*?)(?=<(?:p|h1|h2|h3|h4|li|figure|blockquote)[\s>]|$)')
          .allMatches(cuerpo)) {
        final tag = m.group(1)!.toLowerCase();
        final contenido = m.group(0) ?? '';
        if (tag == 'img') {
          final src = RegExp('(?is)src=["\\\']?([^"\\\'\\s>]+)')
              .firstMatch(contenido)?.group(1);
          if (src != null && !src.startsWith('data:')) {
            Uri? abs;
            try { abs = uri.resolve(src); } catch (_) {}
            if (abs != null) {
              frag.write('<p><img src="$abs" style="max-width:100%;'
                  'height:auto;border-radius:12px"/></p>');
            }
          }
          continue;
        }
        var bloque = contenido
            .replaceAll(RegExp(r'(?is)<(script|style|button|svg|form)[^>]*>.*?</\1>'), '')
            .replaceAll(RegExp(r'(?is)<[^>]+>'), ' ')
            .replaceAll(RegExp(r'\s{2,}'), ' ')
            .trim();
        bloque = _desEnt(bloque);
        if (bloque.length < 25) continue; // migas, botones, basura
        if (tag == 'blockquote') {
          frag.write('<blockquote style="border-left:3px solid '
              '#ff8a1f;padding-left:12px;margin:14px 0;opacity:.9">'
              '$bloque</blockquote>');
        } else if (tag.startsWith('h')) {
          frag.write('<$tag style="margin:18px 0 8px;font-weight:600">'
              '$bloque</$tag>');
        } else {
          frag.write('<p style="margin:12px 0;line-height:1.75">$bloque</p>');
        }
      }
      var html = frag.toString();
      if (html.isEmpty) html =
          '<p style="opacity:.6">La página no tiene texto legible.</p>';

      final meta = RegExp(
              '(?is)<meta[^>]+property=["\\\']article:published_time["\\\'][^>]+content=["\\\']([^"\\\']+)')
          .firstMatch(libro)
          ?.group(1) ??
          RegExp(
              '(?is)<meta[^>]+content=["\\\']([^"\\\']+)["\\\'][^>]+property=["\\\']article:published_time["\\\']')
              .firstMatch(libro)
              ?.group(1) ??
          '';

      res.headers.contentType = ContentType.json;
      res.headers.set('Access-Control-Allow-Origin', '*');
      res.write(jsonEncode({
        'ok': true,
        'title': title,
        'html': html,
        'publishedTime': meta,
        'domain': uri.host,
        'url': url,
      }));
      await res.close();
    } catch (e) {
      try {
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode(
            {'ok': false, 'error': 'No se pudo leer la página'}));
        await res.close();
      } catch (_) {}
    }
  }

  /// entidades HTML básicas → texto (el reader las recibe ya limpias).
  static String _desEnt(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&mdash;', '—')
      .replaceAll('&ndash;', '–')
      .replaceAll('&hellip;', '…')
      .replaceAllMapped(RegExp(r'&#(\d+);'),
          (m) => String.fromCharCode(int.parse(m.group(1)!)));

  Future<void> _servePhoto(HttpResponse res) async {
    await refreshPhotoFromPrefs();
    final p = _photoPath;
    if (p == null) {
      // Sin foto: la del canon .85 (anchor) para no romper el marco.
      final data = await _loadAsset('assets/web85/img/anchor.png');
      if (data == null) {
        res.statusCode = HttpStatus.notFound;
        await res.close();
        return;
      }
      res.statusCode = HttpStatus.ok;
      res.headers.contentType = ContentType.parse('image/png');
      res.headers.set('Cache-Control', 'no-store');
      res.contentLength = data.length;
      res.add(data);
      await res.close();
      return;
    }
    final f = File(p);
    if (!await f.exists()) {
      res.statusCode = HttpStatus.notFound;
      await res.close();
      return;
    }
    final bytes = await f.readAsBytes();
    res.statusCode = HttpStatus.ok;
    res.headers.contentType = ContentType.parse('image/jpeg');
    res.headers.set('Cache-Control', 'no-store');
    res.contentLength = bytes.length;
    res.add(bytes);
    await res.close();
  }

  Future<Uint8List?> _loadAsset(String key) async {
    try {
      final data = await rootBundle.load(key);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static String _mime(String path) {
    final ext = path.split('.').last.toLowerCase();
    switch (ext) {
      case 'html':
        return 'text/html; charset=utf-8';
      case 'css':
        return 'text/css; charset=utf-8';
      case 'js':
      case 'mjs':
        return 'application/javascript; charset=utf-8';
      case 'json':
        return 'application/json; charset=utf-8';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'svg':
        return 'image/svg+xml';
      case 'woff2':
        return 'font/woff2';
      case 'woff':
        return 'font/woff';
      case 'ttf':
        return 'font/ttf';
      case 'otf':
        return 'font/otf';
      case 'txt':
        return 'text/plain; charset=utf-8';
      case 'ico':
        return 'image/x-icon';
      default:
        return 'application/octet-stream';
    }
  }
}
