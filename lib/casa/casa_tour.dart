// lib/casa/casa_tour.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.31 «EL TOUR DEL FUENTE, SOBRE LA CASA DE VERDAD»
// ────────────────────────────────────────────────────────────────────
// El Director lo pidió letra por letra: «quiero que importes el
// spotlight, el onboarding de Spotlight, las ocho tarjetas tal cual,
// con el mismo código del archivo fuente que te pasé. Lo quiero
// igual, que sea exactamente igual… usando la misma forma de
// iluminar las cosas, mismas tarjetas, mismas flechas, todo.»
//
// Este archivo NO reimplementa nada: el DdpTourOverlay del fuente
// (v6.8.2 EL AMANECER) es quien dibuja TODO — sus 8 tarjetas, sus
// flechas, su dedo viajero, su DESLICE, su spotlight con plumilla.
// Lo único nuevo aquí es la MANO que lo sostiene sobre la casa web
// .85 (que ya no es la home Flutter nativa del fuente):
//
//   · LAS ANCLAS DE VERDAD — el fuente anclaba el spotlight a los
//     GlobalKeys del HomeScreen nativo (TourTargets.clock/fire/
//     fireNumber/photo/phrase/apps). Aquí esas mismas llaves viven
//     en cajas INVISIBLES posicionadas sobre los elementos REALES
//     del DOM de la casa (.home-clock, .home-flame-box,
//     .home-fire-num, .anchor-outer, .anchor-phrase, .home-apps),
//     medidos con getBoundingClientRect: el spotlight ilumina la
//     casa DE VERDAD — nunca miente, en cualquier móvil.
//
//   · LAS PÁGINAS REALES DE VERDAD — los pasos 5·6·7 (LA LISTA DE
//     APPS · LA LIGA · BÚSQUEDA) esperan un swipe. El overlay lo
//     detecta y esta mano ejecuta EL GESTO REAL sobre la casa
//     (PointerEvents sintéticos sobre su zona de gesto): la casa
//     navega con SU vuelo r89 a la página REAL (cajón, Liga
//     nativa, búsqueda), el overlay se apaga mientras el Director
//     la usa, y al VOLVER a la home el tour avanza — la misma
//     coreografía del fuente (páginas reales, no maquetas).
//
//   · EL VUELO DEL +5 — en el bautismo, el DdpBonusFlightOverlay
//     del fuente vuela el +5 al número del fuego ANTES de las
//     tarjetas (mismo overlay, mismo rodillo kBonusOdometer): el
//     número de la casa rueda 45→50 en su sitio, tapado un
//     instante por el proxy de dígitos del fuente (mismo Bebas,
//     mismo glow).
// ════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:webview_flutter/webview_flutter.dart';
import 'package:device_apps/device_apps.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io' show File;
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/onboarding/ddp_bonus_flight.dart';
import '../screens/onboarding/ddp_enemy_screen.dart';
import '../screens/onboarding/ddp_odometer.dart';
import '../screens/onboarding/ddp_tour_overlay.dart';
import '../screens/onboarding/tour_targets.dart';
import '../theme/f_route.dart';
import '../theme/fuego_tokens.dart';

/// Las zonas de la casa medidas al DOM real (px lógicos de pantalla).
class CasaZonas {
  final Rect clock, flame, fireNumber, fireDigit, photo, phrase, apps;

  /// v14.38 · EL NÚMERO DE FUEGO EXACTO — el proxy del rodillo pinta
  /// con el fontSize y el color COMPUTADOS del «.n» real (el Director
  /// puede tener su número a medida): cero «se hace más grande»,
  /// cero «no está en su sitio» — el rodillo ES el número.
  final double nSize;
  final Color nColor;

  /// v14.61 · LA LEY DE COLOR del estado ('mixto' de fábrica) — la
  /// que la casa usa para pintar el «.n». FireLeyColor la necesita
  /// para calcular el color del estado FINAL (§3.4).
  final String nLey;

  const CasaZonas({
    required this.clock,
    required this.flame,
    required this.fireNumber,
    required this.fireDigit,
    required this.photo,
    required this.phrase,
    required this.apps,
    this.nSize = 30,
    this.nColor = FColors.flame,
    this.nLey = 'mixto',
  });

  static bool _ok(Rect? r) => r != null && r.width > 2 && r.height > 2;

  /// Mide las zonas reales de la home de la casa .85. Devuelve null
  /// si la home aún no vive (la casa despierta, React hidratando…).
  static Future<CasaZonas?> medir(WebViewController c) async {
    try {
      final raw = await c.runJavaScriptReturningResult(_kMedir);
      var s = raw.toString();
      if (s.startsWith('"') && s.endsWith('"')) {
        s = s.substring(1, s.length - 1);
      }
      s = s.trim();
      if (s.isEmpty || !s.contains('|')) return null;
      final parts = s.split(',');
      if (parts.length < 7) return null;
      final rects = <Rect?>[];
      for (final p in parts.take(7)) {
        final n = p.split('|');
        if (n.length != 4) {
          rects.add(null);
          continue;
        }
        final x = double.tryParse(n[0]);
        final y = double.tryParse(n[1]);
        final w = double.tryParse(n[2]);
        final h = double.tryParse(n[3]);
        if (x == null || y == null || w == null || h == null || w <= 0) {
          rects.add(null);
        } else {
          rects.add(Rect.fromLTWH(x, y, w, h));
        }
      }
      // v14.38 · el estilo computado del «.n» (fontSize + color) —
      // v14.61 · y la 9ª pieza: la ley de color del estado.
      var nSize = 30.0;
      var nColor = FColors.flame;
      var nLey = 'mixto';
      if (parts.length >= 8) {
        final st = parts[7].split('|');
        if (st.length >= 2) {
          final fs = double.tryParse(st[0]);
          if (fs != null && fs > 4 && fs < 400) nSize = fs;
          final col = _parseColor(st[1]);
          if (col != null) nColor = col;
        }
        if (st.length >= 3 && st[2].isNotEmpty) nLey = st[2];
      }
      final clock = rects[0];
      final flame = rects[1];
      final fireNumber = rects[2];
      final fireDigit = rects[3];
      final photo = rects[4];
      final phrase = rects[5];
      final apps = rects[6];
      if (!_ok(clock) ||
          !_ok(flame) ||
          !_ok(fireNumber) ||
          !_ok(fireDigit) ||
          !_ok(photo) ||
          !_ok(phrase) ||
          !_ok(apps)) {
        return null;
      }
      return CasaZonas(
        clock: clock!,
        flame: flame!,
        fireNumber: fireNumber!,
        fireDigit: fireDigit!,
        photo: photo!,
        phrase: phrase!,
        apps: apps!,
        nSize: nSize,
        nColor: nColor,
        nLey: nLey,
      );
    } catch (_) {
      return null;
    }
  }

  /// «rgb(r, g, b)» / «rgba(r, g, b, a)» → Color (o null).
  static Color? _parseColor(String s) {
    final m =
        RegExp(r'rgba?\(\s*(\d+)\D+(\d+)\D+(\d+)').firstMatch(s);
    if (m == null) return null;
    final r = int.tryParse(m.group(1)!);
    final g = int.tryParse(m.group(2)!);
    final b = int.tryParse(m.group(3)!);
    if (r == null || g == null || b == null) return null;
    return Color.fromARGB(255, r, g, b);
  }

  /// El latido de medición — ES5 puro, sin dependencias.
  /// v14.38 · LA FOTO VISIBLE DE VERDAD: se mide el «.anchor-photo»
  /// con marco (fx-*) — el que respira con SU ratio — no la sonda
  /// invisible que vive escondida dentro del «.anchor-outer». Y el
  /// «.n» reporta SU fontSize y SU color computados.
  /// v14.61 · §3.3 EL GEMELO MUERE AQUÍ — cuando el número vive en
  /// posición personalizada (numPos), el bundle pinta un GEMELO
  /// ghost (aria-hidden, reserva de espacio) ANTES del verdadero
  /// en el DOM: `querySelector('.home-fire-num .n')` medía AL
  /// GEMELO y el vuelo aterrizaba en el hueco viejo (LA causa del
  /// «con 100 el número termina en una posición inferior a la
  /// correcta»: el gemelo no viaja con la posición real y su caja
  /// es la del layout original). El propio laboratorio del bundle
  /// usa `.home-fire-num:not(.ghost) .n` — hoy la sonda también.
  /// Y la 9ª pieza: la LEY DE COLOR del estado ('mixto' de
  /// fábrica) — para que FireLeyColor calcule el color del estado
  /// FINAL con la ley que el Director tenga elegida.
  static const _kMedir = r'''(function(){
function r(s){var e=document.querySelector(s);if(!e)return'-';
var b=e.getBoundingClientRect();
return Math.round(b.left)+'|'+Math.round(b.top)+'|'+Math.round(b.width)+'|'+Math.round(b.height);}
var n=document.querySelector('.home-fire-num:not(.ghost) .n'),fs='',col='';
try{if(n){var cs=getComputedStyle(n);fs=String(parseFloat(cs.fontSize)||30);col=cs.color||'rgb(255, 138, 31)';}}catch(e){}
var ley='mixto';
try{var s=JSON.parse(localStorage.getItem('fuego_preview_state_r39')||'{}');if(s&&s.colorLaw)ley=String(s.colorLaw);}catch(e){}
return r('.home-clock')+','+r('.home-flame-box')+','+r('.home-fire-num:not(.ghost)')+','+r('.home-fire-num:not(.ghost) .n')+','+r('.home-anchor .anchor-photo[class*="fx-"]')+','+r('.anchor-phrase')+','+r('.home-apps')+','+fs+'|'+col+'|'+ley;
})()''';
}

/// La caja invisible que carga una llave del fuente sobre una zona
/// real de la casa — el DdpTourOverlay la mide con SU _centerOf y
/// ancla el spotlight al elemento de verdad.
class _Ancla extends StatelessWidget {
  final GlobalKey key0;
  final Rect rect;
  const _Ancla(this.key0, this.rect);

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      key: key0,
      rect: rect,
      child: const IgnorePointer(child: SizedBox.expand()),
    );
  }
}

/// La capa de anclas del fuente sobre la casa (siempre viva: el
/// vuelo del +N también la usa para apuntar al número real).
class CasaAnclas extends StatelessWidget {
  final CasaZonas zonas;
  const CasaAnclas({super.key, required this.zonas});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _Ancla(TourTargets.clock, zonas.clock),
          _Ancla(TourTargets.fire, zonas.flame),
          _Ancla(TourTargets.fireNumber, zonas.fireNumber),
          // v14.39 · EL DÍGITO — el blanco exacto de los vuelos del +N.
          _Ancla(TourTargets.fireDigit, zonas.fireDigit),
          _Ancla(TourTargets.photo, zonas.photo),
          _Ancla(TourTargets.phrase, zonas.phrase),
          _Ancla(TourTargets.apps, zonas.apps),
        ],
      ),
    );
  }
}

/// v14.38 · EL PROXY EXACTO — el rodillo del fuente pinta EN el
/// rect REAL del «.n» (ni un píxel de más, ni uno de menos), con
/// el fontSize y el color COMPUTADOS de la casa, y SIN caja negra:
/// mientras rueda, el «.n» real se esconde por JS (visibility) y el
/// rodillo ocupa SU lugar — al terminar, el número ya pagado de la
/// casa toma el relevo (relevo invisible, como en el fuente). El
/// fuego JAMÁS se tapa ni el número cambia de tamaño o de sitio.
class CasaNumeroProxy extends StatefulWidget {
  final Rect digito;
  final double fontSize;
  final Color color;

  /// El controlador de la casa — oculta y devuelve el «.n» real.
  /// Si es null (tests), el proxy pinta sin tocar el DOM.
  final WebViewController? controller;

  const CasaNumeroProxy({
    super.key,
    required this.digito,
    this.fontSize = 30,
    this.color = FColors.flame,
    this.controller,
  });

  @override
  State<CasaNumeroProxy> createState() => _CasaNumeroProxyState();
}

class _CasaNumeroProxyState extends State<CasaNumeroProxy> {
  bool _oculto = false;

  /// v17.2.0 · EL TECHO DEL CONGELADO — el relevo está diseñado para
  /// durar ≤1,6 s (el techo honrado de esperarNumeroCasa). Si el
  /// rodillo lleva CONGELADO (progress ≥ 1) más de 6 s, algo se rompió
  /// aguas arriba (un commit colgado por un WebView ocupado, un pago
  /// que no volvió): el proxy se libera a sí mismo — el número real
  /// vuelve a mandar y el congelado JAMÁS queda pintado encima del
  /// cajón, la búsqueda o cualquier otra vista de la casa (la
  /// denuncia del dueño: «el 52 se filtra al cajón»).
  Timer? _techoT;

  /// v14.47 · EL ÚLTIMO FOTOGRAMA — al apagarse el rodillo, el proxy
  /// NO se desmonta en el mismo frame en que pide (async) la vuelta
  /// de la vista del «.n»: congela su número final, pixel-perfect,
  /// hasta que la casa CONFIRMA que el número real ya se ve. El
  /// relevo no tiene hueco: el número JAMÁS desaparece un momento.
  DdpOdometerState? _ultimo;
  bool _revelando = false;

  /// v17.4.0 · LOS ESTILOS DEL NÚMERO, HORNEADOS UNA VEZ — crear el
  /// TextStyle (con sus sombras blur) en CADA build del rodillo
  /// obligaba al texto a relayoutarse y a repasar 16 glifos con blur
  /// por fotograma. La talla y el color no cambian durante una rodada:
  /// mismo pixel, cero relayout.
  TextStyle? _congeladoHorneado;
  TextStyle? _rodanteHorneado;
  TextStyle get _estiloCongelado => _congeladoHorneado ??= TextStyle(
        fontFamily: 'BebasNeue',
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w400,
        color: widget.color,
        letterSpacing: 1,
        height: 1.0,
      );
  TextStyle get _estiloRodante => _rodanteHorneado ??= TextStyle(
        fontFamily: 'BebasNeue',
        fontSize: widget.fontSize,
        letterSpacing: 1,
        height: 1,
        color: widget.color,
        shadows: [
          Shadow(
              color: widget.color.withValues(alpha: 0.5), blurRadius: 12),
          Shadow(
              color: widget.color.withValues(alpha: 0.25), blurRadius: 24),
        ],
      );

  void _armarTecho(DdpOdometerState odo) {
    if (odo.active && odo.progress >= 1) {
      _techoT ??= Timer(const Duration(seconds: 6), () {
        // el techo honrado del congelado: liberar el relevo SIEMPRE.
        kBonusOdometer.value = const DdpOdometerState.off();
      });
    } else {
      _techoT?.cancel();
      _techoT = null;
    }
  }

  Future<void> _ocultarReal(bool ocultar) async {
    final c = widget.controller;
    if (c == null) return;
    if (_oculto == ocultar) return;
    _oculto = ocultar;
    try {
      // v14.40 · LA BANDERA DEL VUELO VIVO — mientras el rodillo
      // esconde el «.n» de la casa, el telar JAMÁS recarga (la
      // ceremonia es sagrada: el número rodando no puede morir en
      // negro a mitad de revelación). Al soltar, la bandera se apaga.
      await c.runJavaScript(
          "try{window.__fuegoVueloVivo=${ocultar ? '1' : '0'};"
          "window.__fuegoCeremonia=${ocultar ? '1' : '0'};}catch(e){}");
      // v17.1.0 · EL SELECTOR HONESTO — «:not(.ghost)»: las sondas de
      // zonas y de espera ya lo usan; si algún día el bundle vuelve a
      // pintar un gemelo antes del verdadero, querySelector devolvería
      // el PRIMERO (el gemelo) y la visibilidad se aplicaría al
      // número equivocado — el real seguiría visible bajo el rodillo
      // (la superposición 45/50).
      await c.runJavaScript(
          "try{var n=document.querySelector('.home-fire-num:not(.ghost) .n');"
          "if(n)n.style.visibility='${ocultar ? 'hidden' : ''}'}catch(e){}");
    } catch (_) {}
  }

  /// v14.47 · EL RELEVO SIN HUECO — pide la vuelta del «.n» real Y
  /// ESPERA su confirmación antes de retirar el proxy congelado.
  Future<void> _revelarReal() async {
    if (_revelando) return;
    _revelando = true;
    try {
      await _ocultarReal(false);
    } catch (_) {}
    _revelando = false;
    if (mounted) setState(() {}); // ahora sí: el relevo se completa
  }

  @override
  void dispose() {
    // El rodillo murió rodando: el número real vuelve a ver.
    _techoT?.cancel();
    _ocultarReal(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DdpOdometerState>(
      valueListenable: kBonusOdometer,
      builder: (context, odo, _) {
        if (!odo.active) {
          if (_oculto && !_revelando) {
            // v14.47 · EL PROXY CONGELADO — el rodillo terminó: el
            // número final SIGUE pintado (la misma talla, el mismo
            // sitio) mientras la casa devuelve la vista al «.n».
            // Cuando la vista vuelve, el relevo es invisible.
            _revelarReal();
            final u = _ultimo;
            if (u != null) {
              // v14.62 · mismo anclado a la derecha del rodillo: el
              // congelado ocupa el MISMO sitio que la última rodada
              // — el relevo no tiene hueco ni salto.
              return Positioned.fromRect(
                rect: widget.digito,
                child: Align(
                  alignment: Alignment.centerRight,
                  // v17.2.0 · scaleDown: las métricas del Bebas de
                  // Flutter y las del «.n» medido en el web difieren
                  // sub-píxel (0,913 px: la franja «RIGHT OVERFLOWED»
                  // que el dueño cazó). Con FittedBox(scaleDown) el
                  // rodillo JAMÁS desborda su caja: idéntico cuando
                  // cabe (escala 1) y un 0,08 % más pequeño si no.
                  child: RepaintBoundary(
                    // v17.4.0 · el congelado en SU capa: su repintado
                    // nunca sube hasta la raíz de la ruta.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${u.to}', style: _estiloCongelado),
                    ),
                  ),
                ),
              );
            }
          }
          return const SizedBox.shrink();
        }
        _ultimo = odo; // el congelado de turno
        _armarTecho(odo); // v17.2.0 · el techo del congelado vigila
        _ocultarReal(true);
        // v14.62 · DOS ÓRDENES DEL DIRECTOR, AQUÍ CUMPLIDAS:
        //   · «el número de fuego NUNCA se desplaza» — el rodillo se
        //     ancla al BORDE DERECHO de su caja (el número real
        //     crece hacia la izquierda: al ganar una cifra, la
        //     columna nueva nace a la izquierda y el relevo queda
        //     pixel-perfect, sin el salto de anchura de antes);
        //   · «el efecto ese de rebote» — el REBOTE DE FUSIÓN del
        //     canon (fusionBounceOf: 1 → 1.065 → 1 en los primeros
        //     ticks del rodillo, ~190 ms) vive por fin en la casa:
        //     la v14.58 lo dejó en el Home nativo que ya no se pinta.
        final bounce = fusionBounceOf(odo);
        return Positioned.fromRect(
          rect: widget.digito,
          child: Align(
            alignment: Alignment.centerRight,
            child: RepaintBoundary(
              // v17.4.0 · EL RODILLO EN SU CAPA — antes cada fotograma de
              // la rodada repintaba la pantalla ENTERA de la casa (el «+5
              // a pocos FPS» del dueño): el repintado subía hasta la raíz
              // de la ruta, encima de la textura del WebView. Ahora la
              // rodada sólo re-rasteriza el rect del dígito.
              child: Transform.scale(
                scale: 1 + bounce,
                // v17.2.0 · scaleDown (misma ley que el congelado): el
                // Row de columnas del rodillo JAMÁS desborda el rect
                // del dígito — fin de la franja de 0,913 px.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DdpOdometerDigits(
                    from: odo.from,
                    to: odo.to,
                    progress: odo.progress,
                    style: _estiloRodante,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// v14.39 · EL RELEVO INVISIBLE DE VERDAD — espera a que la casa
/// muestre el número nuevo ANTES de soltar el rodillo del proxy.
/// Así el número JAMÁS regresa (el «sube a 50, vuelve a 45 medio
/// segundo y vuelve a 50» murió): cuando el proxy se apaga, el
/// «.n» real ya dice la verdad nueva. Techo honrado: si la casa
/// tarda más de 1,6 s, se suelta igual (jamás se queda colgado).
/// v14.62 · EL GEMELO TAMBIÉN MUERE AQUÍ — con la posición del
/// número personalizada, el bundle pinta un gemelo ghost ANTES del
/// verdadero: la sonda pregunta al gemelo y la espera puede leer
/// el número equivocado (la lección de la sonda de zonas v14.61,
/// ahora también aquí: `:not(.ghost)`, como el laboratorio).
Future<void> esperarNumeroCasa(WebViewController? c, int valor,
    {Duration timeout = const Duration(milliseconds: 1600)}) async {
  if (c == null) return;
  final codigo = "(function(){try{var n=document.querySelector("
      "'.home-fire-num:not(.ghost) .n');return n?String(n.textContent||'')"
      ".trim():''}catch(e){return ''}})()";
  final t0 = DateTime.now();
  while (DateTime.now().difference(t0) < timeout) {
    try {
      var r = await c.runJavaScriptReturningResult(codigo);
      var s = r.toString();
      if (s.startsWith('"') && s.endsWith('"')) {
        s = s.substring(1, s.length - 1);
      }
      if (int.tryParse(s.trim()) == valor) return;
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 90));
  }
}

/// El modo del tour: el BAUTISMO (viene del onboarding: el +5 vuela
/// antes de las tarjetas y, al acabar, siguen EL ENEMIGO y EL PACTO
/// — el orden del fuente) o el REPASO (la primera apertura tras una
/// actualización: el Director ya tiene casa — las 8 tarjetas sobre
/// su casa vestida, una sola vez, y a vivir).
enum CasaTourModo { bautismo, repaso }

class CasaTourHost extends StatefulWidget {
  final WebViewController controller;

  /// El modo (ver [CasaTourModo]).
  final CasaTourModo modo;

  /// v14.32 · LA LEY DEL DUEÑO ÚNICO: las anclas (TourTargets) viven
  /// SOLO en la CasaVivaScreen — si este host montara las suyas, las
  /// GlobalKeys estáticas existirían en DOS árboles a la vez y el
  /// framework moriría («Multiple widgets used the same key») justo
  /// cuando el tour nace: la pantalla blanca que el Director cazó.
  /// Cada vez que el host mide (al nacer y tras cada página real),
  /// entrega las zonas al dueño para que ÉL monte las anclas.
  final ValueChanged<CasaZonas>? onZonas;

  /// En modo repaso: al terminar, sellar el flag de visto.
  /// En modo bautismo se ignora (la continuación la empuja el host).
  ///
  /// v14.39 · EL COMPROMISO DEL RELEVO — la casa dueña provee el pago
  /// del +5 con su verdad empujada y su «.n» confirmado: el rodillo
  /// del vuelo no se apaga hasta que el número real ya dice 50.
  final Future<void> Function()? pagarBienvenido;

  /// v14.43 · EL TOUR SE APAGA DE VERDAD — la denuncia del Director:
  /// «le doy a simular notificación de fuego y no va, ni sale ni
  /// punto rojo». La causa raíz: al terminar el tour de repaso, el
  /// `_tourModo` de la casa dueña quedaba vivo PARA SIEMPRE en esa
  /// sesión… y la gota del amanecer exige `_tourModo == null` para
  /// nacer. El tour terminó, pero su sombra mataba cada amanecer
  /// (el real y el simulado) hasta el próximo arranque. Hoy el host
  /// avisa a su dueña y la sombra muere con el tour.
  final VoidCallback? onTerminado;

  const CasaTourHost({
    super.key,
    required this.controller,
    required this.modo,
    this.onZonas,
    this.pagarBienvenido,
    this.onTerminado,
  });

  @override
  State<CasaTourHost> createState() => _CasaTourHostState();
}

class _CasaTourHostState extends State<CasaTourHost> {
  /// v14.65 · ¿La tarjeta 9 ofrece su CTA? (Android 13+ sin permiso)
  bool _mostrarCtaNotif = false;
  CasaZonas? _zonas;
  bool _vueloBonusActivo = false;
  bool _tourActivo = false;
  bool _paginaRealAbierta = false;
  /// v14.39 · EL GESTO EN CURSO — la tarjeta NO se funde cuando el
  /// tour ejecuta su swipe: se funde SOLO cuando la página real ya
  /// cubrió la home (la denuncia: «desaparece un segundo antes de
  /// hacer el swipe y no»). El dedo del tour arrastra la casa CON
  /// la tarjeta viva encima — como el zip original.
  bool _gestoEnCurso = false;
  bool _terminado = false;
  Timer? _poll;
  int _intentos = 0;

  @override
  void initState() {
    super.initState();
    _medirConPaciencia();
    _cargarEstadoNotificaciones();
  }

  /// v14.65 · LA TARJETA 9 — ¿hay algo que pedir? Android 13+ sin el
  /// permiso concedido. En 12- la app vive sin él: la tarjeta enseña
  /// el concepto y el CTA no nace (nada que encender).
  Future<void> _cargarEstadoNotificaciones() async {
    try {
      final res = await const MethodChannel(
              'com.fuego.launcher/permissions')
          .invokeMethod('estadoNotificaciones');
      final sdk = (res['sdk'] as num?)?.toInt() ?? 0;
      final granted = res['granted'] == true;
      if (mounted) {
        setState(() => _mostrarCtaNotif = sdk >= 33 && !granted);
      }
    } catch (_) {
      if (mounted) setState(() => _mostrarCtaNotif = false);
    }
  }

  /// La promesa del CTA: pedir el permiso REAL y contar la verdad.
  Future<bool> _encenderNotificaciones() async {
    try {
      return await const MethodChannel(
              'com.fuego.launcher/permissions')
          .invokeMethod('pedirNotificaciones') == true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// La casa despierta a su ritmo (React hidratando, el velo de
  /// r105 asentando): medir hasta que la home viva de verdad.
  /// v17.8.0 · Y VIVA QUIETA (mandato §5 — «spotlight demasiado
  /// arriba, Home mal representada»): aceptar la PRIMERA medida
  /// válida clavaba el spotlight sobre una home que aún asentaba
  /// (fuentes cargando, el congelado del ancho del número sin
  /// aplicar — su latido tardaba hasta 2 s) — el foco nacía donde
  /// el fuego AÚN NO estaba y el tour entero heredaba esa medida
  /// vieja (el host no re-mide mientras vive). HOY la medida se
  /// acepta sólo cuando DOS lecturas separadas 250 ms devuelven la
  /// MISMA geometría (la misma ley del asentamiento que ya usa
  /// r87 con el día): la home confirmada quieta — el spotlight abre
  /// sobre el fuego REAL. El techo sube a 6 s (la casa puede
  /// tardar) y los intentos ya no se pierden: si la 1ª medida no
  /// asienta, se usa la última válida como candidata de la 2ª.
  Future<void> _medirConPaciencia() async {
    CasaZonas? candidata;
    var estable = false;
    while (mounted && _intentos < 24 && !estable) {
      _intentos++;
      final z = await CasaZonas.medir(widget.controller);
      if (z != null) {
        if (candidata != null && _mismaGeometria(candidata, z)) {
          // DOS lecturas iguales: la home está quieta de verdad.
          estable = true;
        } else {
          candidata = z;
          if (!mounted) return;
          await Future<void>.delayed(const Duration(milliseconds: 250));
          continue;
        }
        if (!mounted) return;
        // v14.32 · primero el dueño monta las anclas (un aire antes
        // de que el vuelo del +5 o el spotlight las midan).
        widget.onZonas?.call(z);
        if (!mounted) return;
        await Future<void>.delayed(const Duration(milliseconds: 120));
        if (!mounted) return;
        setState(() => _zonas = z);
        if (widget.modo == CasaTourModo.bautismo) {
          // El +5 vuela ANTES de las tarjetas (el fuente:
          // welcomeBonusPending → vuelo → tour).
          // v17.1.0 · EL NÚMERO SE PRE-OCULTA ANTES DEL VUELO — el
          // rodillo nace a los 1,32 s del vuelo (t=0.44) y hasta
          // entonces el «.n» real seguía VISIBLE: el ocultamiento es
          // un viaje asíncrono al WebView (decenas de ms con la casa
          // cargando) y durante esa ventana el rodillo pintaba 46, 47,
          // 48… ENCIMA del 45 quieto — la superposición que el
          // Director cazó. Ocultando al ARMAR el vuelo, el JS tiene
          // más de un segundo de margen: cuando el rodillo nace, el
          // número real ya no está. (Idempotente: el proxy del número
          // repite el mismo ocultamiento sin efecto.)
          _js("try{var n=document.querySelector("
              "'.home-fire-num:not(.ghost) .n');"
              "if(n)n.style.visibility='hidden';"
              "window.__fuegoVueloVivo=1;}catch(e){}");
          setState(() => _vueloBonusActivo = true);
        } else {
          setState(() => _tourActivo = true);
          _decirTourVivo(true);
        }
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    // v17.8.0 · LA CASA NO ASENTÓ (o murió): si hay una candidata
    // válida se usa (mejor una medida tardía que ninguna); si no,
    // el +5 vuela al proxy estático y el tour se despide honradamente
    // — el flujo sigue sin él.
    if (!mounted) return;
    if (candidata != null) {
      widget.onZonas?.call(candidata);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      setState(() => _zonas = candidata);
      if (widget.modo == CasaTourModo.bautismo) {
        _js("try{var n=document.querySelector("
            "'.home-fire-num:not(.ghost) .n');"
            "if(n)n.style.visibility='hidden';"
            "window.__fuegoVueloVivo=1;}catch(e){}");
        setState(() => _vueloBonusActivo = true);
      } else {
        setState(() => _tourActivo = true);
        _decirTourVivo(true);
      }
      return;
    }
    if (widget.modo == CasaTourModo.bautismo) {
      // v17.1.0 · misma pre-ocultación del «.n» (ver arriba): el
      // rodillo del vuelo de respaldo también necesita el hueco.
      _js("try{var n=document.querySelector("
          "'.home-fire-num:not(.ghost) .n');"
          "if(n)n.style.visibility='hidden';"
          "window.__fuegoVueloVivo=1;}catch(e){}");
      setState(() => _vueloBonusActivo = true);
      return;
    }
    _terminar(sinTour: true);
  }

  /// v17.8.0 · ¿Dos lecturas de la casa devuelven la MISMA
  /// geometría? Compara las cuatro cajas que anclan el tour y el
  /// vuelo (reloj, llama, número y dígito) con una tolerancia de
  /// 1 px (el renderer redondea a enteros — getBoundingClientRect ya
  /// devuelve fracciones que la sonda redondea).
  bool _mismaGeometria(CasaZonas a, CasaZonas b) {
    bool eq(Rect x, Rect y) =>
        (x.left - y.left).abs() <= 1 &&
        (x.top - y.top).abs() <= 1 &&
        (x.width - y.width).abs() <= 1 &&
        (x.height - y.height).abs() <= 1;
    return eq(a.clock, b.clock) &&
        eq(a.flame, b.flame) &&
        eq(a.fireNumber, b.fireNumber) &&
        eq(a.fireDigit, b.fireDigit);
  }

  // ── El JS de la casa (medir / navegar / preguntar) ──────────────

  Future<dynamic> _js(String code) async {
    try {
      return await widget.controller.runJavaScriptReturningResult(code);
    } catch (_) {
      return null;
    }
  }

  static String _b(String? r) =>
      (r?.toString() ?? '').replaceAll('"', '').trim();

  /// ¿La casa está en su home? (el telar del fuente: 'home' | 'back')
  Future<bool> _enHome() async {
    final r = await _js(
        "try{window.__fuegoCanBack?window.__fuegoCanBack():'no'}catch(e){'no'}");
    return _b(r) == 'home';
  }

  /// EL GESTO REAL sobre la casa: PointerEvents sintéticos en su
  /// zona de gesto — la casa navega con SU vuelo (r89), que se vea
  /// que es la misma app. dir: 'right' (cajón) | 'left' (liga) |
  /// 'up' (búsqueda).
  ///
  /// v14.38 · DEL TIRÓN — 16 pasos de 16 ms (el ritmo del frame):
  /// la casa persigue el dedo con SU vuelo de siempre, sin tirones.
  Future<void> _swipeSintetico(String dir) async {
    await _js('''
(function(dir){
var el=document.querySelector('.home-wrap')||document.querySelector('.f-safe')||document.body;
var r=el.getBoundingClientRect();
var cx=r.left+r.width/2,cy=r.top+r.height/2;
var dx=dir==='left'?-230:dir==='right'?230:0;
var dy=dir==='up'?-280:0;
function ev(type,x,y){
try{el.dispatchEvent(new PointerEvent(type,{pointerId:7,pointerType:'touch',isPrimary:true,
bubbles:true,cancelable:true,composed:true,clientX:x,clientY:y,button:0,
buttons:type==='pointerup'?0:1,pressure:type==='pointerup'?0:0.5,width:22,height:22}));}catch(e){}
if(type==='pointerdown'||type==='pointerup'){
var tt=type==='pointerdown'?'touchstart':'touchend';
try{var tc=type==='pointerdown'?[new Touch({identifier:7,target:el,clientX:x,clientY:y})]:[];
var tg=type==='pointerdown'?tc:[];
el.dispatchEvent(new TouchEvent(tt,{bubbles:true,cancelable:true,touches:tg,changedTouches:tc}));}catch(e){}}
}
ev('pointerdown',cx,cy);
/* v14.39 · EL GESTO AL RITMO DEL FRAME — requestAnimationFrame en
   vez de setInterval: cada paso cae en el vsync del WebView (16
   ms de verdad, sin los tirones del temporizador). El casa sigue
   el dedo como seda y la transición .26s hace el resto. */
var steps=16,i=0,t0=null;
function paso(ts){
if(t0===null)t0=ts;
var t=Math.min(1,(ts-t0)/(steps*16.7));
var e=t<.5?2*t*t:1-Math.pow(-2*t+2,2)/2;
ev('pointermove',cx+dx*e,cy+dy*e);
if(t<1){requestAnimationFrame(paso);}
else{ev('pointerup',cx+dx,cy+dy);}
}
requestAnimationFrame(paso);
})('$dir')
''');
  }

  /// Long-press sintético sobre un elemento de la casa (la foto que
  /// abre su selector real, la zona de apps que se revela como
  /// siempre). La casa decide qué pasa — es SU ley.
  Future<void> _longPressSintetico(String selector) async {
    await _js('''
(function(sel){
var el=document.querySelector(sel);if(!el)return;
var r=el.getBoundingClientRect();
var x=r.left+r.width/2,y=r.top+r.height/2;
function ev(type,p){
try{el.dispatchEvent(new PointerEvent(type,{pointerId:9,pointerType:'touch',isPrimary:true,
bubbles:true,cancelable:true,composed:true,clientX:x,clientY:y,button:0,
buttons:type==='pointerup'?0:1,pressure:p,width:22,height:22}));}catch(e){}}
ev('pointerdown',0.5);
setTimeout(function(){ev('pointerup',0);},700);
})('$selector')
''');
  }

  /// Click en un botón del panel de la casa (la misma técnica del
  /// __fuegoGoHome del telar): abre la pantalla REAL que pide el
  /// paso («Las cuatro» del CTA ELEGIR MIS 4 APPS).
  Future<bool> _abrirPaginaDelPanel(String texto) async {
    final r = await _js('''
(function(txt){
var items=document.querySelectorAll('.fp-panel button, .fp-item');
for(var i=0;i<items.length;i++){
if((items[i].textContent||'').trim()===txt){items[i].click();return 'ok';}
}
return 'no';
})('$texto')
''');
    return _b(r) == 'ok';
  }

  /// v14.38 · LA PUERTA DE VERDAD DE LAS CUATRO — el deep-link del
  /// telar (__FuegoNav('favEditor')) es el camino limpio: la casa
  /// abre su editor por SU propia puerta, sin depender de que el
  /// botón del panel viva en el DOM. Respaldo: el click del panel.
  Future<bool> _abrirPorNav(String dest) async {
    final r = await _js(
        "try{if(window.__FuegoNav){window.__FuegoNav('$dest');return 'ok'}}catch(e){}return 'no'");
    if (_b(r) != 'ok') return false;
    // La puerta respondió: darle un aire a la casa para que viaje.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return true;
  }

  /// v14.38 · RE-MEDIR TRAS EL VUELTO — la casa respiró (la foto
  /// nueva con SU ratio, la zona de apps revelada): las anclas se
  /// vuelven a plantar sobre la verdad nueva, no sobre la vieja.
  Future<void> _remedirZonas() async {
    final z = await CasaZonas.medir(widget.controller);
    if (z != null && mounted) {
      widget.onZonas?.call(z);
      setState(() => _zonas = z);
    }
  }

  /// v14.39 · LA PARTIDA — espera a que la casa DEJE su home (la
  /// transición .26 s en marcha, máx 2,5 s). Devuelve true si la
  /// casa se fue de verdad.
  Future<bool> _esperarPartida() async {
    // v14.43 · EL RITMO DEL FRAME — 120 ms por sondeo (antes 350):
    // la partida se confirma al instante, sin aire muerto.
    for (var i = 0; i < 16; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return false;
      if (!await _enHome()) return true;
    }
    return false;
  }

  /// v14.39 · EL REGRESO — espera a que la casa VUELVA a su home
  /// (el tiempo que el Director quiera estar en la Liga o el cajón:
  /// la poll es gratis) y le da un aire para que asiente.
  Future<void> _esperarRegreso() async {
    while (mounted && await _enHome() != true) {
      await Future<void>.delayed(const Duration(milliseconds: 140));
    }
    // v14.43 · el aire justo para que la home asiente (antes 450).
    await Future<void>.delayed(const Duration(milliseconds: 180));
  }

  /// La vuelta de siempre (partida ya consumada) — compatibilidad
  /// con los pasos que ya esperaron su partida por su cuenta.
  Future<void> _esperarVueltaHome() async => _esperarRegreso();

  // ── La coreografía del tour (callbacks del overlay del fuente) ──

  Future<void> _abrirPaginaReal(String key) async {
    if (!mounted) return;
    // v14.39 · LA TARJETA NO SE FUNDE ANTES DEL SWIPE — primero el
    // gesto (con la tarjeta VIVA y los toques sueltos), y la
    // fundición (180 ms) llega SOLO cuando la página real ya se
    // llevó la home. El Director ve el swipe con su tarjeta puesta.
    setState(() => _gestoEnCurso = true);
    // v14.43 · EL GESTO VIVO MANDA — si el drag del Director acaba
    // de viajar a la casa (su fling ya vuela), NO se re-sintetiza
    // nada: la página ya está siguiendo su dedo. El swipe sintético
    // es el RESPALDO de siempre (avance con SIGUIENTE o fling
    // floja que la casa no contó).
    final vivo = _dragVivoActivo;
    _dragVivoActivo = false;
    if (!vivo) {
      switch (key) {
        case 'drawer':
          await _swipeSintetico('right');
          break;
        case 'leaderboard':
          await _swipeSintetico('left');
          break;
        case 'search':
          await _swipeSintetico('up');
          break;
      }
    } else {
      // v14.44 · CERO DELAY — la fling viva acaba de soltarse: un solo
      // latido (80 ms) y a sondear la partida (antes 240: la casa ya
      // está siguiendo el dedo, no hay que esperarla).
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    // La transición (.26 s) está en marcha: la partida se confirma
    // y AHÍ (y sólo ahí) la tarjeta se funde. Si el gesto vivo no
    // llegó a contar (fling floja), el respaldo sintético dispara.
    var seFue = await _esperarPartida();
    if (!seFue && vivo) {
      switch (key) {
        case 'drawer':
          await _swipeSintetico('right');
          break;
        case 'leaderboard':
          await _swipeSintetico('left');
          break;
        case 'search':
          await _swipeSintetico('up');
          break;
      }
      seFue = await _esperarPartida();
    }
    if (!mounted) return;
    setState(() => _paginaRealAbierta = true);
    await _esperarRegreso();
    // Re-medir por si la casa respiró (la llama, el foto-marco).
    await _remedirZonas();
    if (mounted) {
      setState(() {
        _paginaRealAbierta = false;
        _gestoEnCurso = false;
      });
    }
  }

  /// v14.56 · LA FOTO AL TOQUE — el selector NORMAL de imágenes de
  /// Android (orden del Director): ImagePicker abre la galería del
  /// sistema; la foto se copia a un archivo PERMANENTE de la app,
  /// se guarda en prefs y la casa la muestra al instante (tecla
  /// sintética «fuegofoto» + URL fresca /__photo?v=mtime). El tour
  /// se queda EN EL MISMO PASO: sólo re-mide las zonas (la foto
  /// nueva puede cambiar su ratio). Cancelar no cuesta nada.
  Future<void> _fotoTap() async {
    if (!mounted) return;
    setState(() => _gestoEnCurso = true);
    try {
      final xFile = await ImagePicker()
          .pickImage(source: ImageSource.gallery, maxWidth: 1440);
      if (xFile == null) return; // canceló: el mismo paso, sin drama
      if (!mounted) return;
      // El MISMO patrón del ancla visual: la ruta del picker queda
      // guardada en prefs (la carta flotante y el servidor la leen).
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fuego_photo_path', xFile.path);
      await prefs.remove('fuego_photo_offset_x');
      await prefs.remove('fuego_photo_offset_y');
      await prefs.remove('fuego_photo_scale');
      // La foto nueva, fresca en la casa (rompe-caché por mtime).
      final v = await File(xFile.path).lastModified();
      final url = '/__photo?v=${v.millisecondsSinceEpoch}';
      await _js(
          "window.__fuegoFoto='" + url + "';"
          "window.dispatchEvent(new KeyboardEvent('keydown',"
          "{key:'fuegofoto'}));");
      // La foto pudo cambiar de ratio: las zonas se re-miden.
      await _remedirZonas();
    } catch (_) {
      // sin foto, sin drama: el paso sigue esperando.
    } finally {
      if (mounted) {
        setState(() => _gestoEnCurso = false);
      }
    }
  }

  // v14.58 · P12 · _fotoLongPress retirado: el long-press del tour
  // es ahora EL SELECTOR de Android (mismo gesto que el toque, sin
  // avanzar tarjeta). El editor de fotografía vive en la home
  // (pulsación prolongada sobre la foto — ley r121). El camino
  // viejo (editor web ABIERTO BAJO el tour + avance a los 250 ms)
  // era el doble fallo denunciado: interfaces mezcladas y tarjeta
  // que se movía al elegir foto.

  /// v14.39 · ¿Sigue abierta la pantalla de LAS CUATRO? — el ítem
  /// activo del panel de la casa lo dice (es hija de AJUSTES: al
  /// salir, el activo vuelve a ser «Ajustes» o la home).
  Future<bool> _editorCuatroAbierto() async {
    final r = await _js("""
(function(){
try{
  var on=document.querySelector('.fp-panel button.on, .fp-item.on');
  var t=on?(on.textContent||'').trim():'';
  return t.indexOf('Las cuatro')===0?'si':'no';
}catch(e){return 'no'}
})()
""");
    return _b(r) == 'si';
  }

  void _elegirApps() async {
    if (!mounted) return;
    // v14.38 · LA PUERTA DE VERDAD — primero el deep-link del telar
    // (favEditor), con el botón del panel como respaldo, y el gesto
    // sobre la zona de apps como último recurso. El editor de LAS
    // CUATRO se abre SIEMPRE que exista la casa.
    // v14.39 · y la tarjeta VIVE hasta que el editor cubre la home.
    setState(() => _gestoEnCurso = true);
    var abrio = await _abrirPorNav('favEditor');
    if (!abrio) abrio = await _abrirPaginaDelPanel('Las cuatro');
    if (!abrio) {
      await _longPressSintetico('.home-apps');
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    await _esperarPartida();
    if (!mounted) return;
    setState(() => _paginaRealAbierta = true);
    // v14.39 · LA VUELTA DIRECTA AL TOUR — la pantalla de LAS CUATRO
    // es hija de AJUSTES: al salir, la casa caía al altar y el tour
    // se quedaba esperando en silencio (la tarjeta fundida, parece-
    // ba muerto). Ahora el tour VELA el editor: en cuanto se cierra,
    // la casa vuelve a su hogar SOLA y la tarjeta resucita en su
    // paso — «no salgas a ajustes… ya directamente al Tour Spotlight
    // otra vez». El Director puede vivir el editor lo que quiera
    // (hasta ~30 s de vela; luego el poll descansa y la vuelta a
    // casa sigue en cuanto vuelva).
    for (var i = 0; i < 85; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      if (!await _editorCuatroAbierto()) break;
    }
    if (mounted && !await _enHome()) {
      await _js(
          "try{window.__fuegoGoHome&&window.__fuegoGoHome()}catch(e){}");
      for (var i = 0; i < 14; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!mounted) return;
        if (await _enHome()) break;
      }
    }
    await _esperarRegreso();
    // v14.38 · las cuatro elegidas pueden revelar/reordenar la zona:
    // las anclas se re-miden tras el vuelto.
    await _remedirZonas();
    if (!mounted) return;
    setState(() {
      _paginaRealAbierta = false;
      _gestoEnCurso = false;
    });
  }

  // ════════════════════════════════════════════════════════════
  // v14.43 · EL GESTO VIVO — la cura de los swipes del Director:
  // «los swipes van lentos, tiene mucho delay». Su drag viaja EN
  // VIVO a la casa (PointerEvents sintéticos 1:1): la página SIGUE
  // SU DEDO con la transición de siempre, cero delay, con la
  // tarjeta del tour viva encima. El swipe sintético ciego queda
  // como RESPALDO (fling floja o avance con SIGUIENTE).
  // ════════════════════════════════════════════════════════════
  static const _kLiveDrag = r'''
(function(fase, dx, dy, vx, vy){
var el=document.querySelector('.home-wrap')||document.querySelector('.f-safe')||document.body;
var r=el.getBoundingClientRect();
var cx=r.left+r.width/2, cy=r.top+r.height/2;
function ev(type,x,y){
try{el.dispatchEvent(new PointerEvent(type,{pointerId:7,pointerType:'touch',isPrimary:true,
bubbles:true,cancelable:true,composed:true,clientX:x,clientY:y,button:0,
buttons:type==='pointerup'?0:1,pressure:type==='pointerup'?0:0.5,width:22,height:22}));}catch(e){}
if(type==='pointerdown'||type==='pointerup'){
var tt=type==='pointerdown'?'touchstart':'touchend';
try{var tc=type==='pointerdown'?[new Touch({identifier:7,target:el,clientX:x,clientY:y})]:[];
var tg=type==='pointerdown'?tc:[];
el.dispatchEvent(new TouchEvent(tt,{bubbles:true,cancelable:true,touches:tg,changedTouches:tc}));}catch(e){}
}
}
if(fase==='start'){window.__fDragX=cx;window.__fDragY=cy;ev('pointerdown',cx,cy);return;}
if(fase==='move'){ev('pointermove',cx+dx,cy+dy);return;}
/* end · la fling corta (3 pasos de 16 ms con SU velocidad) y el
   up: la casa siente el lanzamiento de verdad */
var fx=(window.__fDragX||cx)+dx, fy=(window.__fDragY||cy)+dy;
for(var i=1;i<=3;i++){
(function(i){setTimeout(function(){
var kx=fx+vx*0.016*i, ky=fy+vy*0.016*i;
ev('pointermove',kx,ky);
if(i===3){setTimeout(function(){ev('pointerup',kx,ky);},16);}
},16*(i-1));})(i);
}
})''';

  bool _dragVivoActivo = false;
  // v15.0.0 · LA COALESCENCIA DEL ARRASTRE — cada pointer-move (hasta
  // 120 Hz) cruzaba el puente con un runJavaScript propio: el canal
  // metod satura, el WebView procesa una cola creciente y el spot
  // «se siente tosco». Ahora un movimiento < 1 px desde el último
  // envío NO cruza (el mismo truco del pager de la LIGA): el anillo
  // de fuego sigue al dedo a 60 fps con ~la mitad del tráfico.
  double _lastDragDx = 0, _lastDragDy = 0;

  void _liveDrag(String fase, double dx, double dy, double vx, double vy) {
    if (fase == 'start') _dragVivoActivo = true;
    if (fase == 'move' &&
        (dx - _lastDragDx).abs() < 1 &&
        (dy - _lastDragDy).abs() < 1) {
      return; // coalescido: el WebView ya sabe dónde está el dedo
    }
    _lastDragDx = dx;
    _lastDragDy = dy;
    try {
      final args =
          "'$fase',${dx.toStringAsFixed(1)},${dy.toStringAsFixed(1)},"
          "${vx.toStringAsFixed(1)},${vy.toStringAsFixed(1)}";
      widget.controller.runJavaScript('$_kLiveDrag($args)');
    } catch (_) {}
  }

  // ════════════════════════════════════════════════════════════
  // v14.44 · EL VELO DE LA FRASE, VIGILADO — orden del Director:
  // «cuando en el spotlight esté la tarjeta de SU FRASE, que la
  // frase SE VEA; haz lo mismo que en la de elegir mis cuatro apps».
  // La revelación es la de siempre (opacidad 1 con SU transición de
  // .6 s — la frase se enciende EN su sitio, dentro del agujero del
  // spotlight: sin reflow, la casa no brinca)… y hoy vive un
  // CENTINELA: si la casa se re-viste (React re-renderiza y la frase
  // nace de nuevo tras su velo), el centinela la vuelve a encender
  // mientras el paso viva. Al salir del paso, el velo vuelve a su
  // canon — y el centinela se retira con él.
  // ════════════════════════════════════════════════════════════
  static const _kVeloFrase = r"""
(function(f){
try{
  window.__fuegoVeloFrase = f;
  var p = document.querySelector('.anchor-phrase');
  if (f) {
    if (p) { p.style.opacity='1'; p.style.pointerEvents='auto'; }
    if (!window.__fuegoVeloOjo) {
      window.__fuegoVeloOjo = new MutationObserver(function(){
        try{
          if (!window.__fuegoVeloFrase) return;
          var q = document.querySelector('.anchor-phrase');
          if (q && q.style.opacity !== '1') {
            q.style.opacity='1'; q.style.pointerEvents='auto';
          }
        }catch(e){}
      });
      window.__fuegoVeloOjo.observe(document.documentElement,
        { childList: true, subtree: true,
          attributes: true, attributeFilter: ['style', 'class'] });
    }
  } else {
    if (window.__fuegoVeloOjo) {
      try { window.__fuegoVeloOjo.disconnect(); } catch (e) {}
      window.__fuegoVeloOjo = null;
    }
    if (p) { p.style.opacity=''; p.style.pointerEvents=''; }
  }
}catch(e){}
})""";

  void _veloFrase(bool fuera) {
    try {
      widget.controller
          .runJavaScript('$_kVeloFrase(${fuera ? 'true' : 'false'})');
    } catch (_) {}
  }

  void _pasoCambio(int paso) {
    // SU FRASE es el paso 3 de 8 (índice 2): el velo se quita SÓLO
    // ahí; en cualquier otro paso (y al terminar), el velo vuelve.
    _veloFrase(paso == 2);
  }

  Future<bool> _abrirReloj() async {
    const relojes = [
      'com.android.deskclock',
      'com.android.deskclock.miui',
      'com.sec.android.app.clockpackage',
      'com.coloros.alarmclock',
      'com.oneplus.clock',
    ];
    for (final pkg in relojes) {
      try {
        if (await DeviceApps.openApp(pkg) == true) return true;
      } catch (_) {}
    }
    return false;
  }

  void _revelarApps() {
    _longPressSintetico('.home-apps');
  }

  Future<void> _selladoRepaso() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tour.v1431.visto', true);
    } catch (_) {}
  }

  /// v14.41 · LA BANDERA DEL TOUR VIVO — mientras el tour vive, la
  /// casa lo sabe (window.__fuegoTourVivo): el teclado del cajón no
  /// roba el foco a sus swipes sintéticos (orden del Director:
  /// «el teclado se abre solo en el cajón, MENOS en el tour»).
  void _decirTourVivo(bool vivo) {
    final c = widget.controller;
    try {
      c.runJavaScript(
          "try{window.__fuegoTourVivo=${vivo ? '1' : '0'};}catch(e){}");
    } catch (_) {}
  }

  void _terminar({bool sinTour = false}) {
    if (_terminado) return;
    _terminado = true;
    _poll?.cancel();
    // v14.43 · el velo de la frase vuelve a su canon al morir el
    // tour (en la casa descansa tras él).
    _veloFrase(false);
    if (!mounted) return;
    if (widget.modo == CasaTourModo.repaso) {
      _selladoRepaso();
      _decirTourVivo(false);
      setState(() => _tourActivo = false);
      // v14.43 · la sombra del tour muere AQUÍ: la casa dueña
      // recupera su `_tourModo = null` y el punto de sangre puede
      // nacer sobre la llama (el amanecer real Y el simulado).
      widget.onTerminado?.call();
      return;
    }
    // BAUTISMO — el orden del fuente: tour → EL ENEMIGO → EL PACTO.
    try {
      SharedPreferences.getInstance().then((prefs) async {
        await prefs.setString('ddp_onboarding_phase', 'enemy');
      });
    } catch (_) {}
    Navigator.of(context).push(
      FadeRoute(builder: (_) => const DdpEnemyScreen()),
    );
    _decirTourVivo(false);
    setState(() => _tourActivo = false);
  }

  // ── El lienzo: la casa debajo, las anclas y el overlay encima ──

  @override
  Widget build(BuildContext context) {
    final zonas = _zonas;
    if (zonas == null) return const SizedBox.shrink();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // EL VUELO DEL +5 (sólo bautismo): sin spotlight, la casa
        // visible — el chip vuela al número y al aterrizar arranca
        // el tour. El overlay del fuente, tal cual.
        if (_vueloBonusActivo)
          DdpBonusFlightOverlay(
            pagarYConfirmar: widget.pagarBienvenido,
            onDone: () {
              if (!mounted) return;
              setState(() {
                _vueloBonusActivo = false;
                _tourActivo = true;
              });
              _decirTourVivo(true);
            },
          ),
        // v14.38 · LA PRIMERA TARJETA NACE CON SU ANIMACIÓN — el
        // overlay del fuente se MONTA cuando el tour arranca (no
        // antes): su entrada premium (opacity + rise + scale,
        // 550 ms) corre VISIBLE, como en el zip del tour original.
        // Antes vivía escondido bajo una Visibility desde el vuelo
        // del +5 y su animación corría a ciegas — la tarjeta
        // «aparecía ya puesta».
        //
        // Mientras el Director vive una página REAL (cajón, Liga,
        // LAS CUATRO…), el overlay NO muere: se FUNDE (180 ms) y
        // suelta los toques — al volver, funde de vuelta y sigue
        // en SU paso. Y su PopScope no roba el atrás: la página
        // abierta lo usa para volver a la home.
        if (_tourActivo)
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            // v14.39 · la tarjeta VIVE durante el gesto del swipe:
            // sólo la página real (ya abierta) la funde.
            opacity: _paginaRealAbierta ? 0.0 : 1.0,
            child: IgnorePointer(
              ignoring: _paginaRealAbierta || _gestoEnCurso,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DdpTourOverlay(
                    onRevealApps: _revelarApps,
                    onClockTap: _abrirReloj,
                    // v14.58 · P12 · el long-press TAMBIÉN es el selector de
      // Android (mismo gesto que el toque): el editor vive en la
      // home (pulsación prolongada sobre la foto — ley r121).
      onPhotoLongPress: _fotoTap,
                    onPhotoTap: _fotoTap,
                    onPickApps: _elegirApps,
                    // v14.65 · LA TARJETA 9 (§3): su CTA enciende las
                    // notificaciones de verdad — y sólo vive donde hay
                    // algo que pedir (Android 13+ sin conceder).
                    onNotificaciones: _encenderNotificaciones,
                    mostrarCtaNotificaciones: _mostrarCtaNotif,
                    openRealPage: _abrirPaginaReal,
                    absorbBack: !_paginaRealAbierta,
                    onFinished: () => _terminar(),
                    // v14.43 · EL GESTO VIVO — el drag del Director
                    // viaja en vivo a la casa (cero delay) y el
                    // velo de la frase se quita en SU paso.
                    onLiveDrag: _liveDrag,
                    onStepChanged: _pasoCambio,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
