// lib/services/liga_viva.dart
// ═══════════════════════════════════════════════════════════════════
// v13.3.0 «LA LIGA A SANGRE PLENA» — EL CANON QUE NUNCA SE APAGA.
//
// El Director habló: «que no tarde en cargar». La Liga ya no nace
// cada vez que se la visita: vive UNA vez por proceso.
//
//   · PRECALENTAMIENTO — 6 s después de que la casa despierte, el
//     canon carga en silencio (WebView sin ventana: sin un solo
//     fotograma robado). Cuando el Director entra, YA ESTÁ.
//   · KEEP-ALIVE — al cerrar la Liga, el controlador NO muere: la
//     próxima entrada es INSTANTÁNEA (el estado vivo intacto).
//   · INSETS DE VERDAD — la app es edge-to-edge; el WebView llena
//     la pantalla ENTERA y el canon recibe por CSS vars
//     (--fuego-sat/--fuego-sab) el aire real de la barra de estado
//     y del gesto: contenido bajo el cielo, nunca debajo del reloj.
//   · RESURRECCIÓN — si el sistema mata la WebView (memoria), la
//     próxima entrada lo nota y el canon RENACE de cero.
//
// v13.16 «LA LIGA NATIVA DE VERDAD» — la LIGA vuelve a ser Flutter
// nativo (el espejo de la v13.14, afinado a 1:1): el canon sirve a
// TRIBU y ESTILO, y JAMÁS enciende su liga HTML. El cielo hereda
// las mejoras de la v13.15: el 0 TAMBIÉN viaja y el marcador
// data-fuego-app retira el suelo de 24px de la ley .content — con
// la barra escondida, las vistas del canon suben full bleed.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:flutter/services.dart';

import '../services/supabase_service.dart';

/// El canon vivo: un solo controlador para toda la sesión.
class LigaViva {
  static WebViewController? _c;
  static bool _lista = false; // ¿el canon ya nació (onPageFinished)?
  static bool _naciendo = false;
  static int _recargas = 0;
  static Timer? _despertar;
  static Completer<void>? _listo;
  static String _vista = 'liga';
  static void Function(String mensaje)? alNavegar; // 'home' → cierra

  // v13.9 · EL SUEÑO CON GUARDIA — el canon JAMÁS se duerme con la
  // Liga en pantalla: la carrera de la 13.8 (el precalentamiento
  // dormía el canon DESPUÉS de que el Director entrara) murió aquí.
  static bool enPantalla = false;

  static bool get lista => _lista;
  static String get vista => _vista;

  /// ¿Vive? (para que la casa decida si abrir pantalla nueva o cambiar vista)
  static bool get vive => _c != null;

  /// El controlador — lo crea (y carga el canon) si hace falta.
  static Future<WebViewController> asegurar() async {
    if (_c != null) return _c!;
    if (_naciendo) {
      await _listo?.future;
      return _c!;
    }
    _naciendo = true;
    _listo = Completer<void>();

    final c = WebViewController.fromPlatformCreationParams(
      const PlatformWebViewControllerCreationParams(),
    );
    c
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // El canon es #0B0B0B: nace negro, sin borrón blanco.
      ..setBackgroundColor(const Color(0xFF0B0B0D))
      ..addJavaScriptChannel(
        'FuegoLiga',
        onMessageReceived: (m) {
          if (m.message == 'home') alNavegar?.call('home');
          // v13.16 · LA LIGA NATIVA DE VERDAD: el botón LIGA del
          // canon (y el swipe de vuelta) ya no enciende su HTML — le
          // cuenta al nativo y el espejo Flutter toma el relevo.
          if (m.message == 'nativa') alNavegar?.call('nativa');
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _nacio(c),
          // EL DESPERTAR VIGILANTE: si el recurso del canon revienta,
          // se reintenta (máx. 2) — la Liga no se queda negra en silencio.
          onWebResourceError: (e) {
            final url = (e.url ?? '');
            final esCanon =
                url.contains('fuego-v37.20.html') || url.isEmpty;
            if (esCanon && _recargas < 2 && !_lista) {
              _recargas++;
              Timer(const Duration(milliseconds: 600), () {
                try {
                  c.reload();
                } catch (_) {
                  _matar();
                }
              });
            }
          },
          onNavigationRequest: (req) =>
              req.url.startsWith('https://appassets.androidplatform.net/')
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent,
        ),
      );
    _c = c;

    // EL DESPERTAR VIGILANTE (watchdog): 9 s sin nacer → recarga.
    _despertar?.cancel();
    _despertar = Timer(const Duration(seconds: 9), () {
      if (!_lista && _recargas < 2) {
        _recargas++;
        try {
          c.reload();
        } catch (_) {
          _matar();
        }
      }
    });

    // v13.4 · LA GALERÍA TAMBIÉN EN LA LIGA — el escudo de la tribu y
    // el fondo de tarjeta del canon usan input file: mismo puente.
    if (c.platform is AndroidWebViewController) {
      (c.platform as AndroidWebViewController)
          .setOnShowFileSelector((_) async {
        try {
          final canal = const MethodChannel('fuego/galeria');
          final uri = await canal.invokeMethod<String>('abrir');
          if (uri == null || uri.isEmpty) return <String>[];
          return <String>[uri];
        } catch (_) {
          return <String>[];
        }
      });
    }

    await c.loadFlutterAsset('assets/canon/fuego-v37.20.html');
    _naciendo = false;
    return c;
  }

  /// El precalentamiento: cargar el canon en silencio, sin ventana
  /// — y dejarlo DORMIDO (coste cero mientras nadie lo mira).
  static Future<void> precalentar() async {
    try {
      await asegurar();
      await cuandoLista();
      await dormir();
    } catch (_) {
      _matar(); // silencio total: la casa no se entera
    }
  }

  /// v13.8.0 · EL SUEÑO DEL CANON — cero ciclos cuando nadie
  /// mira. La Liga ya no frena la casa desde las sombras.
  static Future<void> dormir() async {
    if (enPantalla) return; // alguien la está mirando
    final c = _c;
    if (c == null) return;
    try {
      await c.runJavaScript('try{window.FUEGO_RT&&FUEGO_RT.dormir()}catch(e){}');
    } catch (_) {}
  }

  /// El canon despierta al instante, intacto, donde estaba.
  static Future<void> despertar() async {
    final c = _c;
    if (c == null) return;
    // v13.16 · EL CIELO SIEMPRE (herencia v13.15) — el sat real se
    // re-empuja con cada apertura (idempotente, sin carreras). EL
    // CERO TAMBIÉN VIAJA: escondida la barra (VISUAL · OCULTA
    // SIEMPRE), el canon sube a su posición de antes — full bleed.
    try {
      final vista = WidgetsBinding.instance.platformDispatcher.views.first;
      final top = vista.padding.top;
      await c.runJavaScript(
        '(function(){try{'
        'document.documentElement.style.setProperty('
        '"--fuego-sat","${top.toStringAsFixed(1)}px");'
        'document.documentElement.setAttribute("data-fuego-app","1")'
        '}catch(e){}})();',
      );
    } catch (_) {}
    try {
      await c.runJavaScript('try{window.FUEGO_RT&&FUEGO_RT.despertar()}catch(e){}');
    } catch (_) {}
  }

  /// El canon nació: los injertos base (una sola vez por vida).
  static Future<void> _nacio(WebViewController c) async {
    if (_lista) return;
    _lista = true;
    _despertar?.cancel();
    try {
      // 0 · LOS INSETS DE VERDAD — la pantalla entera, el contenido
      //     en su sitio (el aire real del teléfono, en la piel del canon).
      //     v13.16 · EL MARCADOR DE LA APP (herencia v13.15): el 0 del
      //     cielo es 0 de verdad — data-fuego-app retira el suelo de
      //     24px de la ley .content del canon (full bleed con la barra
      //     escondida).
      final vista = WidgetsBinding.instance.platformDispatcher.views.first;
      final top = vista.padding.top; // px lógicos = px CSS
      final bot = vista.padding.bottom;
      await c.runJavaScript(
        '(function(){try{'
        'var r=document.documentElement.style;'
        'r.setProperty("--fuego-sat","${top.toStringAsFixed(1)}px");'
        'r.setProperty("--fuego-sab","${bot.toStringAsFixed(1)}px");'
        'document.documentElement.setAttribute("data-fuego-app","1")'
        '}catch(e){}})();',
      );
      // 1 · LA NUBE VIVA — el cfg del proyecto del Director, si forjado.
      if (SupabaseService.isConfigured) {
        final me = await _miNombre();
        await c.runJavaScript('''
(function(){
  try{
    var cfg = {};
    try{ cfg = JSON.parse(localStorage.getItem('fuego.nube.v3719') || '{}'); }catch(e){}
    cfg.url = ${_jsString(SupabaseService.kSupabaseUrl)};
    cfg.key = ${_jsString(SupabaseService.kSupabaseAnonKey)};
    cfg.me = ${_jsString(me)};
    if(cfg.on !== true){ cfg.on = true; }
    localStorage.setItem('fuego.nube.v3719', JSON.stringify(cfg));
    try{
      if(typeof NUBE !== 'undefined' && NUBE && NUBE.load){ NUBE.load(); }
      if(typeof NUBE !== 'undefined' && NUBE && NUBE.cfg){ NUBE.cfg.me = ${_jsString(me)}; }
      try{ localStorage.setItem('tb2.meName', ${_jsString(me)}); }catch(e){}
      if(typeof applyMeName === 'function'){ applyMeName(${_jsString(me)}, true); }
    }catch(e){}
  }catch(e){}
})();
''');
      }
      // 2 · LOS GESTOS — el __r85sw de la .88: swipe → casa o pestaña.
      await c.runJavaScript(_kGestos);
      // 2b · v13.16 · EL INJERTO DEL EMBEBIDO: las pestañas son
      //     NATIVAS — la barra del canon se retira y su contenido
      //     respira con el aire que le deja la barra de la casa.
      await c.runJavaScript(_kInjerto);
      // La vista con la que el canon quedó por última vez — JAMÁS
      // 'liga': esa puerta es del espejo nativo (el canon nace en
      // 'estilo', la vista sin motores de fuego).
      await c.runJavaScript(
          "try{switchView('${_vista == 'tribu' || _vista == 'estilo' ? _vista : 'estilo'}')}catch(e){}");
    } catch (_) {
      // La casa sigue en pie aunque un injerto no prenda.
    }
    if (!(_listo?.isCompleted ?? true)) _listo!.complete();
  }

  /// Cambia la vista del canon vivo ('tribu' · 'estilo' — la liga
  /// es NATIVA desde la v13.13: su puerta ya no vive aquí).
  static Future<bool> ir(String view) async {
    final v = switch (view) {
      'tribu' => 'tribu',
      'estilo' => 'estilo',
      _ => 'estilo',
    };
    _vista = v;
    final c = _c;
    if (c == null) return false;
    try {
      await c.runJavaScript("try{switchView('$v')}catch(e){}");
      return true;
    } catch (_) {
      _matar(); // murió: la próxima entrada lo revive de cero
      return false;
    }
  }

  /// Si el canon murió (OOM, sistema), se olvida — la próxima
  /// entrada lo renace. Nunca un canon zombi.
  static void _matar() {
    _despertar?.cancel();
    _c = null;
    _lista = false;
    _naciendo = false;
    if (!(_listo?.isCompleted ?? true)) {
      _listo!.complete(); // desbloquea esperas
    }
    _listo = null;
  }

  /// Espera a que el canon esté listo (para levantar el velo).
  static Future<void> cuandoLista() async {
    if (_lista) return;
    await asegurar();
    if (_lista) return;
    await _listo?.future.timeout(const Duration(seconds: 10),
        onTimeout: () {});
  }

  /// El nombre del jugador — el que ya vive en la casa.
  static Future<String> _miNombre() async {
    try {
      final name = await SupabaseService.getUsername();
      final clean = name.trim();
      if (clean.isNotEmpty) {
        return clean.length > 24
            ? clean.substring(0, 24).toUpperCase()
            : clean.toUpperCase();
      }
    } catch (_) {}
    return 'TÚ';
  }

  /// Escapa un string Dart a literal JS seguro.
  static String _jsString(String s) {
    final esc = s
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'")
        .replaceAll('\n', r'\n')
        .replaceAll('\r', '');
    return "'$esc'";
  }

  // LOS GESTOS — v13.16 «LA LIGA NATIVA DE VERDAD» (los de la
  // v13.13, restaurados): la liga no vive en el canon. En TRIBU, el
  // swipe derecho vuelve a la LIGA NATIVA (le cuenta al nativo por
  // el canal); el izquierdo pasa a ESTILO. En ESTILO, el swipe
  // derecho vuelve a TRIBU. El swipe que sale de la liga nativa lo
  // gestionan sus propios gestos (a la casa).
  static const _kGestos = '''
(function(){
  if (window.__r98sw) return; window.__r98sw = 1;
  var x0 = 0, y0 = 0, t0 = 0;
  function vista(){
    var a = document.querySelector('.screen-view.active');
    if (!a) return 'tribu';
    var v = a.getAttribute('data-view') || 'tribu';
    if (v === 'sin-tribu') return 'tribu';
    if (v === 'liga' || v === 'cierre' || v === 'sin-escudo') return 'tribu';
    return v;
  }
  document.addEventListener('touchstart', function(e){
    var t = e.changedTouches[0]; if (!t) return;
    x0 = t.clientX; y0 = t.clientY; t0 = Date.now();
  }, {passive:true});
  document.addEventListener('touchend', function(e){
    var t = e.changedTouches[0]; if (!t) return;
    var dx = t.clientX - x0, dy = t.clientY - y0, dt = Date.now() - t0;
    if (dt > 780 || Math.abs(dx) < 48 || Math.abs(dx) < 1.4 * Math.abs(dy)) return;
    var v = vista();
    if (dx > 0){
      if (v === 'tribu'){ try { FuegoLiga.postMessage('nativa'); } catch(z){} }
      else { try { switchView('tribu'); } catch(z){} }
    } else {
      if (v === 'tribu'){ try { switchView('estilo'); } catch(z){} }
    }
  }, {passive:true});
})();
''';

  // v13.16 · EL INJERTO DEL EMBEBIDO — la barra de pestañas es
  // NATIVA: la del canon se retira (nadie la echa de menos: la
  // nativa habla el mismo lenguaje, a la velocidad del GPU). El
  // botón LIGA del canon, si algún día despierta, le cuenta al
  // nativo en vez de encender su HTML.
  static const _kInjerto = '''
(function(){
  if (window.__r13embed) return; window.__r13embed = 1;
  try {
    var css = document.createElement('style');
    css.textContent = '#tabBar{display:none !important}';
    document.head.appendChild(css);
  } catch(e){}
  try {
    document.addEventListener('click', function(e){
      try {
        var b = e.target && e.target.closest
          ? e.target.closest('#tabBar .tab-btn[data-view="liga"]')
          : null;
        if (b && window.FuegoLiga){
          e.stopImmediatePropagation(); e.preventDefault();
          FuegoLiga.postMessage('nativa');
        }
      } catch(z){}
    }, true);
  } catch(e){}
})();
''';
}
