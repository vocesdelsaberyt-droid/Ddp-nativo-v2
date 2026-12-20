// EL TELÉFONO — shell de la pantalla: fondo tier-sol + grano, statusbar,
// island, scrims, tabbar, cambio de vistas. Puerto del CSS 005/006/012.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../engine/quieta.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../engine/flame.dart';
import '../widgets/podium_fire.dart' show bordePodioCubierto, precalentarBordePodio;
import 'ceremonia/ceremonia_view.dart';
import 'estilo2/estilo_view2.dart';
import 'estilo2/firma.dart';
import 'liga_view.dart';
import 'senda/senda_view.dart';
import 'sinescudo/sinescudo_view.dart';
import 'tribu2/tribu_view2.dart';
import '../../theme/fuego_tokens.dart';

/// El fondo del .screen — radial gradients tier-sol + grano de basalto.
class ScreenBackground extends StatelessWidget {
  const ScreenBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: F.bg,
        gradient: RadialGradient(
          center: Alignment(0, -1.12),
          radius: 1.1,
          colors: [FColors.goldAt(0.21), Colors.transparent],
          stops: [0, .72],
        ),
      ),
      child: _SecondRadial(child: _BasaltGrain()),
    );
  }
}

class _SecondRadial extends StatelessWidget {
  final Widget child;
  const _SecondRadial({required this.child});
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(.8, 1.25),
          radius: 1.0,
          colors: [Color(0x1AFFE9B8), Colors.transparent],
          stops: [0, .72],
        ),
      ),
      child: child,
    );
  }
}

/// EL GRANO DEL BASALTO — ruido fractal estático (feTurbulence .9, 2 octavas,
/// tinta ámbar al 7%). Se genera una vez con un shader-like painter.
class _BasaltGrain extends StatelessWidget {
  const _BasaltGrain();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GrainPainter(), size: Size.infinite);
  }
}

class _GrainPainter extends CustomPainter {
  static ui.Image? _cache;
  @override
  void paint(Canvas canvas, Size size) {
    final img = _cache;
    if (img != null) {
      for (double y = 0; y < size.height; y += 140) {
        for (double x = 0; x < size.width; x += 140) {
          canvas.drawImageRect(
            img,
            Rect.fromLTWH(0, 0, 140, 140),
            Rect.fromLTWH(x, y, 140, 140),
            Paint(),
          );
        }
      }
      return;
    }
    _build();
  }

  static void _build() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    final paint = Paint();
    for (int y = 0; y < 140; y++) {
      for (int x = 0; x < 140; x++) {
        final n1 = _rnd(x * 3, y * 7);
        final n2 = _rnd(x * 13 + 5, y * 29 + 11);
        final n = n1 * .65 + n2 * .35;
        final a = (n * .07 * 255).round();
        paint.color = Color.fromARGB(a, 140, 97, 41);
        c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), paint);
      }
    }
    recorder.endRecording().toImage(140, 140).then((img) => _cache = img);
  }

  static double _rnd(int a, int b) {
    int h = a * 374761393 + b * 668265263;
    h = (h ^ (h >> 13)) * 1274126177;
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535;
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class Statusbar extends StatelessWidget {
  const Statusbar({super.key});
  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 52,
      child: Padding(
        padding: const EdgeInsets.only(top: 16, left: 30, right: 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '21:47',
              style: TextStyle(
                fontFamily: F.fontUi,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: .2,
                color: F.cream,
              ),
            ),
            Row(
              children: [
                svg(svgSbSignal, w: 17, h: 11),
                const SizedBox(width: 6),
                svg(svgSbWifi, w: 15, h: 11),
                const SizedBox(width: 6),
                svg(svgSbBattery, w: 24, h: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TabBar2 extends StatelessWidget {
  const TabBar2({super.key});

  /// v1.7 · CACHÉ de iconos teñidos: el dock se reconstruye con cada cambio
  /// de estado y flutter_svg NO cachea strings — el parseo se repetía por
  /// icono y por rebuild. Con el widget idéntico en caché, el framework
  /// SALTA el rebuild del hijo completo.
  static final _iconCache = <String, Widget>{};
  static Widget _icon(String raw, Color color) =>
      _iconCache.putIfAbsent('$raw|$color', () => svg(raw, w: 23, h: 23, color: color));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final view = app.view;
    Widget tab(
      String label,
      String iconSvg,
      AppView v, {
      bool badge = false,
      bool badgeRed = false,
    }) {
      // v37 canon: LA SENDA (sin tribu) VIVE en la pestaña TRIBU —
      // el tab TRIBU sigue encendido mientras el recluta anda la senda
      final active =
          view == v || (v == AppView.tribu && view == AppView.sinTribe);
      final color = active ? F.amber : F.textDim;
      // v1.7 · SIN ColorFiltered (3 saveLayers en GPU viviendo en el dock):
      // el tinte se HORNEA en el SVG (currentColor→hex) — idéntico al
      // filtro srcIn, a coste de un path.
      final icon = _icon(iconSvg, color);
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => app.switchView(v),
          child: Padding(
            padding: const EdgeInsets.only(top: 5, bottom: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      width: 23,
                      height: 23,
                      child: icon,
                    ),
                    if (badge)
                      Positioned(
                        top: -1,
                        right: -6,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: F.amber,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: FColors.emberAt(0.95),
                                blurRadius: 9,
                              ),
                            ],
                          ),
                        ),
                      ),
                    // v4.0 · D35 · LA BADGE ROJA DEL TRONO: respira (badgeBreath
                    // canon 1836-1848) mientras espera en el tab ESTILO.
                    if (badgeRed)
                      Positioned(
                        top: 0,
                        right: -7,
                        child: _BadgeBreath(
                          child: Container(
                            width: 8.5,
                            height: 8.5,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: Alignment(-.28, -.4),
                                colors: [
                                  Color(0xFFFF9B92),
                                  Color(0xFFFF453A),
                                  Color(0xFFC81E14),
                                ],
                                stops: [0, .52, 1],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xF2FF453A),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: F.fontUi,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: active ? F.gold : F.textDim,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // v4.0 · D32: el Positioned lo aporta el HOST (shell/arnés) — el dock
    // es un hijo puro que se MUEVE entre slots con su key, sin competir por
    // parent-data.
    return _TabBarBody(
      tabs: [
          tab('LIGA', svgTabLiga, AppView.liga),
          tab(
            'TRIBU',
            svgTabTribu,
            AppView.tribu,
            badge: true,
          ),
          // v4.0 · D35: la badge roja se enciende al conquistar el #1
          // (app.conquerThrone) y se apaga al entrar en TU ESTILO.
          tab(
            'ESTILO',
            svgTabEstilo,
            AppView.estilo,
            badgeRed: app.estiloBadge,
          ),
        ],
    );
  }
}

/// v4.0 · D35 · badgeBreath: la badge roja late suave (scale 1↔1.12,
/// 1.8s) — el aviso del trono respira hasta que entras a vestirlo.
class _BadgeBreath extends StatefulWidget {
  final Widget child;
  const _BadgeBreath({required this.child});
  @override
  State<_BadgeBreath> createState() => _BadgeBreathState();
}

class _BadgeBreathState extends State<_BadgeBreath>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  }

  late final AnimationController _c;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Transform.scale(
        scale: 1 + .12 * _c.value,
        child: widget.child,
      ),
    );
  }
}

class _TabBarBody extends StatelessWidget {
  final List<Widget> tabs;
  const _TabBarBody({super.key, required this.tabs});
  @override
  Widget build(BuildContext context) {
    // v1.4 · MÁXIMOS FOTOGRAMAS: el blur(22) del dock era un filtro a
    // LO ANCHO sobre las llamas vivas — GPU cada fotograma. El vidrio
    // ahora es el gradiente (más denso donde el blur tapaba).
    return ClipRect(
      child: Container(
          // v4.0 · D03: el padding inferior de 20 levantaba el home indicator
          // 20px de más (y≈819 vs canon 839.5). El indicador ahora vive en el
          // Stack del teléfono, anclado a bottom:7 de la PANTALLA.
          padding: const EdgeInsets.only(top: 7, left: 6, right: 6, bottom: 20), // canon .tabbar 1771: 7px 6px 20px,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x000B0A08),
                Color(0x9C0B0A08),
                Color(0xE60B0A08),
                F.bg,
              ],
              stops: [0, .16, .58, 1],
            ),
          ),
          child: Stack(
            children: [
              // hairline superior
              Positioned(
                top: 0,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          FColors.goldAt(0.3),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(children: tabs),
            ],
          ),
        ),
      );
  }
}

/// EL TELÉFONO completo.
/// La vista viva según el estado (compartida por PhoneShell y NativeShell).
Widget shellView(AppState app) {
  switch (app.view) {
    case AppView.liga:
      return const LigaView();
    case AppView.cierre:
      // v14.51 · LA CEREMONIA VIVA — el banner de LA LIGA y el botón
      // del taller del Director («DOMINGO 23:59») fuerzan EL RITUAL.
      return CeremoniaView(forceRitual: app.cerForce);
    case AppView.sinEscudo:
      return const SinEscudoView();
    case AppView.tribu:
      return const TribuView2();
    case AppView.sinTribe:
      return const SendaView();
    case AppView.estilo:
      return const EstiloView2();
  }
}

// ═══ v4.1 · EL SHELL NATIVO (orden del dueño: «ocupa toda la pantalla del
// móvil nativo, con espacio para los botones de navegación, y quita el
// tab de hora de la preview») ═══
// La app YA ES el teléfono: SIN bisel dibujado, SIN statusbar falsa (la
// 21:47 del mockup era «lo que seguía ahí»), SIN isla y SIN home
// indicator. El contenido llena toda la pantalla real; el dock respeta
// el hueco de los botones de navegación del sistema (inset bajo el dock)
// y conserva la coreografía del cede (z1 tras el velo cuando hay hoja).
/// v4.5 · EL MOTOR VIVE EN LA APP REAL: `FlameEngine.start` solo vivía en
/// PhoneShell (el mockup) — en el móvil REAL nadie arrancaba el ticker y
/// TODO el círculo de fuego iba congelado (pira, asientos, caudal). El
/// NativeShell ES la app: él enciende el motor (y lo apaga al morir).
/// En tests (AppState.testMode) el reloj es manual — no lo arrancamos.
class NativeShell extends StatefulWidget {
  /// v4.2 · inset inferior YA en unidades canvas (el _Home lo reescala:
  /// MediaQuery da dp del aparato y el canvas vive escalado por FittedBox).
  /// Null → se lee de MediaQuery (contextos 1:1 como arneses de test).
  final double? bottomInset;
  /// v4.6 · inset superior en unidades canvas (la statusbar real,
  /// transparente sobre la app) — para que las vistas peguen su contenido
  /// lo más arriba que se pueda. Null → MediaQuery.
  final double? topInset;
  const NativeShell({super.key, this.bottomInset, this.topInset});

  @override
  State<NativeShell> createState() => _NativeShellState();
}

class _NativeShellState extends State<NativeShell> with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    if (!AppState.testMode) {
      FlameEngine.I.start(this);
      // v14.51 · EL BORDE PRECARGADO — los sprites de luz del trono
      // nacen ANTES del primer latido: el podio arde por camino
      // rápido (textura) desde el fotograma uno, sin shaders de
      // calentamiento («precargado y no consumir nada»).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        precalentarBordePodio();
      });
    }
  }

  @override
  void dispose() {
    if (!AppState.testMode) FlameEngine.I.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // v14.51 · LA HOJA FRENA EL BORDE — con el perfil o el botín
    // abiertos (pantalla opaca encima del podio) el borde del trono
    // descansa: su luz bajo una hoja es puro derroche de GPU.
    bordePodioCubierto = app.chromeCede;
    // v4.2 · LA GEOMETRÍA DEL DOCK ES LA DEL CANON: .tabbar es hijo del
    // .phone (393×72, left:0 right:0 bottom:0 del TELÉFONO) — sangra 11px
    // por lado y por abajo respecto de la pantalla (371×829). En canvas
    // 371 eso es left:-11 right:-11 bottom:inset-11. Con la barra de
    // navegación OCULTA (v4.6) el inset es 0: el dock pega al borde,
    // TAPANDO la zona de los botones — y sube con ellos al asomar.
    final mq = MediaQuery.of(context);
    final navInset = widget.bottomInset ?? mq.padding.bottom;
    final topInset = widget.topInset ?? mq.padding.top;
    // v1.7 · RepaintBoundary: el dock rasteriza UNA vez y se compone —
    // el scroll de la vista y las llamas ya no lo re-pintan por fotograma.
    final dock = Positioned(
      key: const ValueKey('dock'),
      left: -11,
      right: -11,
      bottom: navInset - 11,
      child: const RepaintBoundary(child: TabBar2()),
    );
    final view = shellView(app);
    return MediaQuery(
      // v4.6 · INSETS EN UNIDADES CANVAS: MediaQuery habla en dp del
      // aparato y el canvas vive escalado por el FittedBox — exponemos
      // los insets YA reescalados (como bottomInset). El banner de LA
      // LIGA lee padding.top y pega lo más arriba que se pueda.
      data: mq.copyWith(
        padding: mq.padding.copyWith(top: topInset, bottom: navInset),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
      const Positioned.fill(key: ValueKey('bg'), child: ScreenBackground()),
      // v4.0 · D32 · EL ORDEN ESTABLE (keys): abrir una hoja JAMÁS reordena
      // ni desmonta la vista — el dock se MUEVE de slot (cede z1 del canon).
      if (app.chromeCede) dock,
      Positioned.fill(
        // v14.44 · LA VISTA NUNCA RENACE — el key dinámico
        // ('view-${app.view}') REMONTABA el árbol entero en cada cambio
        // de pestaña: las tres vistas del dock «desaparecían y
        // reaparecían» (la orden buena, rota desde siempre), el tablón
        // re-corria sus entradas («se pliega y despliega todos los
        // nombres») y cada cambio pagaba el build completo («no va
        // fluido»). Hoy el slot es UNO para toda la familia del dock:
        // el pager decide quién vive (pre-cargadas, como ordenó el
        // Director) y las ceremonias ajenas al dock siguen siendo
        // pantallas propias — su nacimiento es suyo, no un castigo.
        key: const ValueKey('view-viva'),
        // v1.7 · RepaintBoundary: la vista vive en su PROPIA capa — el
        // scroll pinta solo ahí y el fondo, los scrims y el dock se
        // componen ya rasterizados (máxima fluidez sin perder calidad).
        child: RepaintBoundary(child: _TabSwipe(app: app, child: view)),
      ),
      // scrim superior (46px) — el contenido se hunde en la corona (visual,
      // JAMÁS bloquea el dedo)
      const Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 46,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xEB0B0B0B),
                  Color(0x730B0B0B),
                  Colors.transparent,
                ],
                stops: [.08, .55, 1],
              ),
            ),
          ),
        ),
      ),
      // scrim inferior (170px) — el pozo bajo la barra TÚ (visual only)
      const Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        height: 170,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0x2E0B0B0B),
                  Color(0x610B0B0B),
                  Color(0x9F0B0B0B),
                ],
                stops: [0, .36, .68, 1],
              ),
            ),
          ),
        ),
      ),
      // sin hojas: el dock manda (encima de todo, z alto del canon)
      if (!app.chromeCede) dock,
      // v37.20 · LA PRESENTACIÓN — la identidad nace tras la ceremonia
      // (z80 del canon: sobre la vista y sobre el dock)
      if (app.presentaOn) const PresentaOverlay(),
      ]),
    );
  }
}

/// v14.25 · LA PUERTA DE SALIDA DE LA CASA — la mano que sostiene el
/// app (LigaScreen) instala aquí su despedida: swipe → en la
/// pestaña LIGA (la primera del dock) devuelve a la casa del
/// launcher. Orden del Director: «volver a salir si están en la tab
/// liga y haces swipes derecho». Null = nadie sostiene (el app
/// vive solo): el gesto se ignora, como siempre.
void Function()? ligaShellExitHook;

/// v4.6 · SWIPE ENTRE PESTAÑAS (encargo: «poder swipear entre tabs») +
/// viewIn del canon (874: opacity 0→1, translateY 10→0, .34s
/// cubic-bezier(.22,.9,.32,1)). El swipe recorre el orden del dock
/// (LIGA → TRIBU → ESTILO) con las REGLAS DEL CANON switchView: la
/// TRIBU hereda la senda si aún no hay tribu. Los flujos ajenos al
/// dock (cierre, sin escudo) no participan.
/// v14.40 · EL UMBRAL HONESTO — la salida a la casa (swipe ← en la
/// LIGA) exigía 380 px/s: un swipe normal y tranquilo no contaba y
/// el Director lo vivía como «el swipe contrario no funciona».
/// Hoy basta el mismo umbral que gobierna el resto (190 px/s).
///
/// v14.62 · LA VUELTA AL ARBITRAJE DEL CANON — orden del Director:
/// «quiero que los swipes entre los tabs de la liga vayan... y
/// SOLO debería volver a la home screen si swipeas hacia la derecha
/// en el tab de la LIGA». La v14.58 (P4) convirtió CUALQUIER swipe
/// derecho en la puerta a casa y el swipe ENTRE PESTAÑAS murió (de
/// ESTILO no se podía volver a TRIBU, ni de TRIBU a LIGA: «el swipe
/// entre las tabs, o sea liga, tribu y estilo, y no se puede»).
/// Hoy la puerta sólo existe en la pestaña 0 (LIGA), como en la era
/// v14.46–14.57 que el Director recuerda fluida: derecha en LIGA =
/// casa; derecha en TRIBU/ESTILO = una pestaña atrás; izquierda =
/// una pestaña adelante. La Liga JAMÁS queda descentrada: el pager
/// siempre se asienta en SU pestaña.
///
/// EL ARBITRAJE ES PURO Y COMPARTIDO — la decisión vive en
/// [tabSwipeDecidir] (una función sin Estado) y _alUpdate/_soltar
/// la OBEDECEN: el banco la prueba directamente, sin montar el app.
/// v14.62 · EL VEREDICTO DEL SWIPE — el resultado puro del arbitraje.
class TabSwipeVeredicto {
  /// ¿El arrastre es de LA PUERTA A CASA? (sólo nace en la pestaña 0,
  /// la LIGA, y con dirección derecha).
  final bool puerta;

  /// ¿Al soltar, el gesto tiene intención suficiente para ABRIR la
  /// casa? (fling suave · arrastre claro · arrastre medio con
  /// intención — los umbrales honestos de la v14.48).
  final bool abre;

  /// La pestaña destino del pager al soltar (-1 = sin cruce: la
  /// página vuelve a SU pestaña, siempre centrada).
  final int destino;

  const TabSwipeVeredicto(this.puerta, this.abre, this.destino);
}

/// v14.62 · EL ARBITRAJE PURO — la decisión de un swipe entre las
/// pestañas del dock (LIGA · TRIBU/SENDA · ESTILO), SIN Estado y SIN
/// árbol: la misma ley que obedecen _alUpdate y _soltar, extraída
/// para que su banco la pruebe directamente.
///
/// LA LEY (orden del Director, v14.62):
///   · Derecha en la pestaña LIGA (0) → la PUERTA a casa (elástica
///     bajo el dedo; al soltar con intención, A CASA).
///   · Derecha en TRIBU (1) o ESTILO (2) → el pager viaja UNA
///     PESTAÑA ATRÁS (el swipe entre tabs vive en ambos sentidos).
///   · Izquierda en cualquier pestaña → una pestaña adelante (en la
///     última, el tope elástico del fin del dock).
///   · Fuera del dock (tab -1) → nada: su navegación es suya.
///
/// Los umbrales son los históricos del proyecto: cruce con 30 % del
/// lienzo o 260 px/s; la puerta abre con 140 px/s, 22 % del lienzo o
/// un arrastre medio con intención — nada nuevo, la ley que el dedo
/// del Director ya conoce.
TabSwipeVeredicto tabSwipeDecidir({
  required int tab,
  required double dx,
  required double v,
  required double w,
}) {
  final enDock = tab >= 0 && tab <= 2;
  // LA PUERTA — sólo en la LIGA, sólo hacia la derecha.
  if (enDock && tab == 0 && dx > 0) {
    final abre = v > 140 || dx > w * 0.22 || (dx > 56 && v > 30);
    return TabSwipeVeredicto(true, abre, -1);
  }
  if (!enDock) return const TabSwipeVeredicto(false, false, -1);
  // EL PAGER — la dirección la marca la velocidad si la hay, y si
  // no, el propio arrastre (el arrastre deliberado de la v14.47).
  final avanza = v < -40 ? true : (v > 40 ? false : dx < 0);
  final nx = avanza ? tab + 1 : tab - 1;
  final cruza = nx >= 0 && nx <= 2 && (dx.abs() > w * 0.30 || v.abs() > 260);
  return TabSwipeVeredicto(false, false, cruza ? nx : -1);
}

class _TabSwipe extends StatefulWidget {
  final AppState app;
  final Widget child;
  const _TabSwipe({required this.app, required this.child});
  @override
  State<_TabSwipe> createState() => _TabSwipeState();
}

class _TabSwipeState extends State<_TabSwipe> {
  static const _family = [AppView.liga, AppView.tribu, AppView.estilo];

  int _ix(AppView v) =>
      v == AppView.liga ? 0 : ((v == AppView.tribu || v == AppView.sinTribe) ? 1 : 2);

  bool _inFamily(AppView v) =>
      v == AppView.liga || v == AppView.tribu || v == AppView.sinTribe || v == AppView.estilo;

  /// v14.46 · EL ARRASTRE VIVO — el pager VIAJA con el dedo (px,
  /// negativo = hacia la pestaña siguiente) y la PUERTA A CASA cede
  /// en la primera pestaña (px elásticos, siempre ≥ 0).
  final ValueNotifier<double?> _drag = ValueNotifier<double?>(null);
  final ValueNotifier<double> _salida = ValueNotifier<double>(0);
  double _dx = 0;
  /// v14.47 · el ancho vivo (el cancel también necesita decidir con
  /// la geometría de verdad, sin esperar un End que jamás llega).
  double _w = 371.0;
  /// v14.48 · el cierre animado de la puerta elástica.
  Timer? _puertaT;
  /// v14.49 · EL FRENO Y SU SUELTA — el dedo viaja: la casa entera
  /// contiene la respiración (LigaQuieta). Al soltar, la página se
  /// asienta (180 ms) y la vida VUELVA (230 ms: asiento + aire).
  Timer? _frenoT;

  /// el freno del gesto: congelar YA y cancelar la suelta pendiente.
  void _frenar() {
    _frenoT?.cancel();
    LigaQuieta.frenar();
  }

  /// la suelta del freno: cuando la página ya se asentó.
  void _soltarFreno() {
    _frenoT?.cancel();
    _frenoT = Timer(const Duration(milliseconds: 230), () {
      LigaQuieta.soltar();
      // el motor podría haber perdido el último latido congelado:
      // nada que hacer — el ticker sigue vivo y el próximo frame
      // notifica con el reloj real (sin salto).
    });
  }

  @override
  void dispose() {
    _puertaT?.cancel();
    _frenoT?.cancel();
    LigaQuieta.soltar(); // jamás dejamos la casa congelada al salir
    _drag.dispose();
    _salida.dispose();
    super.dispose();
  }

  void _alUpdate(DragUpdateDetails d, double w) {
    _dx += d.delta.dx;
    if (!_inFamily(widget.app.view)) return;
    // v14.49 · LA COALESCENCIA — el HyperOS del Director informa el
    // dedo a 120 Hz: cada update era un rebuild del pager. Hoy sólo
    // notificamos cuando el viaje REAL desde la última notificación
    // pasa de 1 px (el ojo no ve más): la mitad de los rebuilds en
    // el móvil del Director, seda igual.
    if (_drag.value != null && (_dx - _drag.value!).abs() < 1.0) return;
    final cur = _ix(widget.app.view);
    // v14.62 · EL ARBITRAJE PURO MANDA (ver tabSwipeDecidir): la
    // puerta a casa sólo nace en la pestaña LIGA; en TRIBU/ESTILO el
    // pager viaja TAMBIÉN hacia la derecha — el swipe entre tabs
    // vuelve a existir en ambos sentidos.
    if (tabSwipeDecidir(tab: cur, dx: _dx, v: 0, w: w).puerta) {
      // LA PUERTA A CASA — la liga cede con tope elástico: se siente
      // viva bajo el dedo, sin descubrir el vacío.
      _drag.value = null;
      _salida.value = 64 * (1 - 1 / (1 + _dx / 110));
    } else {
      // v14.62 · LA PUERTA SE CIERRA CON SEDA — si el dedo venía de
      // la puerta y cambia de idea (o viaja entre pestañas), el
      // regreso es animado (150 ms easeOutCubic), no un latigazo de
      // un frame: «que vaya fluido», también al cambiar de opinión.
      if (_salida.value > .5) {
        _cerrarPuerta();
      } else {
        _salida.value = 0;
      }
      _drag.value = _dx.clamp(-w * 1.2, w * 1.2);
    }
  }

  void _alEnd(DragEndDetails d, double w) {
    _w = w;
    _soltar(d.primaryVelocity ?? 0);
    _soltarFreno();
  }

  /// v14.47 · EL GESTO ROBADO, CURADO — cuando un hijo o el sistema
  /// se queda con el gesto a medias (onHorizontalDragCancel), TODO
  /// vuelve a su sitio YA: la página viajada se asienta en su
  /// pestaña y la puerta elástica se cierra. La .46 no escuchaba
  /// este aviso y el pager VIVÍA descentrado («se queda por la
  /// mitad», «se sale de la pantalla») hasta el próximo gesto
  /// completo. Hoy ningún robo deja herida.
  void _alCancel() {
    _soltar(0);
    _soltarFreno();
  }



  /// v14.48 · LA PUERTA SE CIERRA ANIMADA — antes el regreso de la
  /// puerta elástica era un SALTO de un frame (dx>0 soltado sin abrir:
  /// 40px de golpe): eso se leía como «no va fluido». Hoy vuelve en
  /// 150 ms de easeOutCubic — seda, no latigazo.
  void _cerrarPuerta() {
    _puertaT?.cancel();
    final desde = _salida.value;
    if (desde <= .5) { _salida.value = 0; return; }
    final t0 = DateTime.now();
    _puertaT = Timer.periodic(const Duration(milliseconds: 12), (t) {
      final k = DateTime.now().difference(t0).inMilliseconds / 150;
      if (k >= 1) { _salida.value = 0; t.cancel(); return; }
      final e = 1 - (1 - k) * (1 - k) * (1 - k); // easeOutCubic
      _salida.value = desde * (1 - e);
    });
  }

  /// El desenlace común de soltar (o de que roben el gesto): sin
  /// velocidad decidida, la página vuelve a su sitio.
  void _soltar(double v) {
    final w = _w;
    final enFamilia = _inFamily(widget.app.view);
    final cur = enFamilia ? _ix(widget.app.view) : -1;
    final dx = _dx;
    _dx = 0;
    _salida.value = 0;
    // v14.62 · EL ARBITRAJE PURO AL SOLTAR — la puerta sólo abre
    // desde la pestaña LIGA (orden del Director); en las demás, el
    // pager decide su cruce con la MISMA ley de siempre.
    final veredicto = tabSwipeDecidir(tab: cur, dx: dx, v: v, w: w);
    if (veredicto.puerta) {
      // v14.46 · LA SALIDA, AL TOQUE — fling fácil O arrastre claro:
      // la casa aparece YA (el gesto se decide con el dedo, no con
      // el cronómetro de un atleta).
      // v14.48 · LA SALIDA, MÁS FÁCIL TODAVÍA — la denuncia «el swipe
      // derecho no me lleva a la home» tenía dos raíces: el umbral
      // atlético (200 px/s) y la puerta que moría sin animación (se
      // leía como gesto muerto). Hoy: fling suave (140) O arrastre
      // claro (22 %) O arrastre medio con intención — y la PUERTA
      // vuelve animada aunque no abra.
      _drag.value = null; // el pager vuelve a su sitio
      _cerrarPuerta();    // ...y la puerta también, con seda
      if (veredicto.abre) ligaShellExitHook?.call();
      return;
    }
    if (!enFamilia) {
      _drag.value = null;
      return;
    }
    // ¿cruzó? distancia o velocidad — lo que el dedo dijo.
    // v14.47 · EL ARRASTRE DELIBERADO — sin velocidad decidida (el
    // dedo soltó quieto tras arrastrar claro), la DIRECCIÓN la marca
    // el propio arrastre (dx): antes un dx de -300 con v=0 nacía como
    // «hacia la derecha» y el cruce moría. Hoy un arrastre lento pero
    // claro cruza igual.
    // v14.48 · EL CRUCE, AL TOQUE — 30 % del lienzo o 260 px/s
    // bastan (antes 34 % / 380: el swipe tranquilo moría sin cruzar
    // y se sentía «con delay, que no responde»).
    _drag.value = null; // sin cruzar: el pager vuelve a su sitio
    if (veredicto.destino >= 0) {
      widget.app.switchView(_family[veredicto.destino]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enFamilia = _inFamily(widget.app.view);
    return LayoutBuilder(builder: (context, cns) {
      final w = cns.maxWidth <= 0 ? 371.0 : cns.maxWidth;
      return GestureDetector(
        // opaque: el swipe vive en toda la vista, también en los huecos
        // muertos — los reconocedores propios de los hijos ganan siempre
        // su arena (la senda y sus arrastres no se roban).
        behavior: HitTestBehavior.opaque,
        // v14.47 · EL ARRASTRE NACE LIMPIO — ni un arrastre viejo
        // (muerto a medias por un robo) contamina el gesto nuevo.
        onHorizontalDragStart: (_) {
          _dx = 0;
          _drag.value = null;
          _cerrarPuerta();
          // v14.49 · EL DEDO VIAJA: la liga contiene la respiración
          // (borde, llamas, arcos congelados en su capa) — el swipe
          // se lleva el fotograma ENTERO. Seda pura.
          _frenar();
        },
        onHorizontalDragUpdate: (d) => _alUpdate(d, w),
        onHorizontalDragEnd: (d) => _alEnd(d, w),
        // v14.47 · EL CANCEL ES UNA SUELTA — el gesto robado (un
        // hijo con arrastre propio, el sistema) JAMÁS deja la página
        // a medias: todo vuelve a su sitio al instante.
        onHorizontalDragCancel: _alCancel,
        // v14.40 · EL PAGER VIVO — en la familia del dock, las tres
        // vistas viven PRE-CARGADAS (orden del Director: «no deben
        // desaparecer ni reaparecer con pop-up»); fuera de ella, los
        // flujos conservan su viewIn de siempre.
        child: enFamilia
            ? _PagerVivo(
                app: widget.app,
                ix: _ix(widget.app.view),
                drag: _drag,
                salida: _salida,
                w: w,
              )
            : _ViewIn(child: widget.child),
      );
    });
  }
}

/// v14.46 · EL PAGER VIVO DE VERDAD — la página que sigue al dedo.
/// ────────────────────────────────────────────────────────────────
/// Orden del Director: «los swipes entre la liga… sin delay y súper
/// fluidos». La v14.44 animaba DESPUÉS de soltar (260 ms de teatro
/// que nacían tarde); hoy la vista VIAJA bajo el dedo — Transform de
/// capas YA rasterizadas (RepaintBoundary por slot): cero repaint,
/// puro compositor, 60 fps en el móvil más humilde. Al soltar, la
/// página se ASIENTA (180 ms easeOutCubic) donde el dedo decidió.
///   1 · NACE EN SU SITIO — sin arrastre, la posición ES la pestaña:
///      jamás «en vuelo» sin vuelo (la muerte de la .40, muerta).
///   2 · EL DEDO MANDA — la posición sigue el arrastre en vivo; la
///      decisión (cruzar o volver) se toma con distancia o velocidad.
///   3 · LA SOMBRA NO LATE — cada slot vive en SU capa
///      (RepaintBoundary) y sus relojes se APAGAN al ausentarse
///      (TickerMode): cero coste, máximo fps. Y los hijos son
///      INMUTABLES: cada vista se construye UNA vez.
class _PagerVivo extends StatefulWidget {
  final AppState app;
  final int ix;
  final ValueListenable<double?> drag;
  final ValueListenable<double> salida;
  final double w;
  const _PagerVivo({
    required this.app,
    required this.ix,
    required this.drag,
    required this.salida,
    required this.w,
  });

  @override
  State<_PagerVivo> createState() => _PagerVivoState();
}

class _PagerVivoState extends State<_PagerVivo>
    with SingleTickerProviderStateMixin {
  /// el asentamiento (180 ms — seda, no teatro).
  late final AnimationController _c;

  /// la posición viva, en «páginas» (0=LIGA · 1=TRIBU · 2=ESTILO).
  double _pos = 0;
  Tween<double> _tween = Tween(begin: 0, end: 0);

  /// las visitas: la vista nace la primera vez que se la visita.
  late final List<bool> _visitado;

  /// LOS HIJOS INMUTABLES — [clave, widget] por slot: la misma
  /// instancia vuelve en cada build (el subtree se SALTA: cero
  /// rebuilds ajenos por notify). La senda puede convertirse en tribu
  /// (se unió): su clave cambia y el slot 1 renace — el mismo viaje.
  final List<List<Object>?> _hijos = [null, null, null];

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 180));
    _pos = widget.ix.toDouble();
    _visitado = [widget.ix == 0, widget.ix == 1, widget.ix == 2];
    _c.addListener(() {
      if (!_c.isAnimating) return;
      setState(() {
        _pos = _tween.transform(Curves.easeOutCubic.transform(_c.value));
      });
    });
    // EL DEDO MANDA: la posición sigue el arrastre en vivo.
    widget.drag.addListener(_sigueDedo);
    // v14.48 · EL CENTINELA DE RELOJ — cada 600 ms re-afirma el centro
    // aunque NADIE avise (el didUpdateWidget sólo escucha rebuilds del
    // padre: un cambio de estado que no tocara el árbol dejaba la página
    // viajada para siempre — la última herida del «se descentra»).
    _ojo = Timer.periodic(const Duration(milliseconds: 600), (_) {
      if (mounted) _afirmarCentro();
    });
    // v14.54 · LA PROMESA FINAL — al terminar cualquier asentamiento,
    // la posición ES la pestaña… o se corrige con el mismo asentar de
    // seda (jamás un salto): el cinturón que hace imposible el «quedó
    // a medio milímetro».
    _c.addStatusListener((st) {
      if (st != AnimationStatus.completed) return;
      if (!mounted) return;
      if (widget.drag.value != null) return; // el dedo manda
      if ((_pos - widget.ix.toDouble()).abs() > .001) {
        _asentarA(widget.ix.toDouble());
      }
    });
  }

  void _sigueDedo() {
    final d = widget.drag.value;
    // v14.48 · PRE-CALIENTA AL VECINO — en cuanto el dedo se mueve, el
    // slot destino ya está visitado (nace y rasteriza durante el slop,
    // no a mitad del gesto).
    if (d != null && d.abs() > 2) {
      final hacia = d < 0 ? widget.ix + 1 : widget.ix - 1;
      if (hacia >= 0 && hacia <= 2) _visitado[hacia] = true;
    }
    if (d == null) {
      // el dedo soltó sin cruzar: la página vuelve a su sitio (sólo
      // si de verdad se había movido — ni un setState de gratis).
      if ((_pos - widget.ix).abs() > .001) {
        _asentarA(widget.ix.toDouble());
      }
      return;
    }
    _c.stop();
    // arrastre a la IZQUIERDA (d<0) = avanzar (pos sube).
    var p = widget.ix - d / widget.w;
    // tope elástico en la última pestaña (no descubre el vacío:
    // respira contra un muelle suave).
    if (p > 2) p = 2 + (p - 2) * .22;
    if (p < 0) p = 0;
    // el vecino que asoma, nace (pre-cargado a la primera visita).
    final hacia = p > widget.ix ? widget.ix + 1 : widget.ix - 1;
    if (hacia >= 0 && hacia <= 2) _visitado[hacia] = true;
    setState(() => _pos = p.clamp(0.0, 2.4));
  }

  @override
  void didUpdateWidget(covariant _PagerVivo old) {
    super.didUpdateWidget(old);
    if (widget.ix != old.ix) {
      _visitado[widget.ix] = true;
      _hijos[widget.ix] = null; // nace (o renace) al visitarse
      _asentarA(widget.ix.toDouble());
      return;
    }
    // v14.47 · EL CENTINELA DEL CENTRO — cualquier aviso del estado
    // (elegir ELÉCTRICO o LLAMA en ESTILO, un pull, una batalla…)
    // re-afirma el centro: sin dedo y sin animación en marcha, la
    // posición viva ES la pestaña. Si algo la movió, se asienta en
    // 180 ms — «que siempre vaya bien los swipes», en todos los
    // casos, de verdad.
    _afirmarCentro();
  }

  /// v14.47 · la garantía — pos == pestaña cuando nada anima.
  void _afirmarCentro() {
    if (widget.drag.value != null) return; // el dedo manda
    if (_c.isAnimating) return;            // el asentamiento manda
    if ((_pos - widget.ix).abs() > .001) {
      _asentarA(widget.ix.toDouble());
    }
  }

  Timer? _ojo;

  @override
  void dispose() {
    _ojo?.cancel();
    widget.drag.removeListener(_sigueDedo);
    _c.dispose();
    super.dispose();
  }

  /// EL ASENTAMIENTO — la página llega a su sitio en 180 ms.
  /// v14.54 · LA PROMESA FINAL: al terminar la animación, la
  /// posición ES la pestaña — o se corrige en secreto (nunca un
  /// salto visible: el mismo asentamiento de seda). El cinturón
  /// que hace imposible el «quedó a medio milímetro».
  void _asentarA(double objetivo) {
    _tween = Tween(begin: _pos, end: objetivo);
    _c.forward(from: 0);
  }

  Widget _vista(int i) {
    if (!_visitado[i]) return const SizedBox.expand();
    final tribu = widget.app.ntJoined || widget.app.obDemo;
    final clave = i == 1 ? (tribu ? 'tribu' : 'senda') : 'v$i';
    final vivo = _hijos[i];
    if (vivo != null && vivo[0] == clave) return vivo[1] as Widget;
    final Widget w = switch (i) {
      0 => const LigaView(),
      1 => (tribu ? const TribuView2() : const SendaView()),
      _ => const EstiloView2(),
    };
    _hijos[i] = [clave, w];
    return w;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: widget.salida,
      builder: (context, sale, _) => Transform.translate(
        // LA PUERTA A CASA — la liga CEDE bajo el dedo (viva, con
        // tope) y vuelve a su sitio al soltar sin abrir.
        offset: Offset(sale, 0),
        child: RepaintBoundary(
          child: Stack(clipBehavior: Clip.none, children: [
            for (var i = 0; i < 3; i++)
              _SlotVivo(
                dx: (i - _pos) * widget.w,
                // v14.48 · EL VECINO YA ESTÁ PINTADO — antes el vecino
                // nacía (Offstage→visible + TickerMode on) EN MEDIO del
                // arrastre: su primera rasterización y sus relojes
                // despertaban con el dedo en marcha = EL TIRÓN de cada
                // swipe. Hoy, una vez visitado, el slot vive pintado en
                // su capa (la traslación es composición pura) y sus
                // relojes laten en la vecindad: el swipe es hielo.
                visible: ((i - _pos).abs() < 1.9),
                vivo: ((i - _pos).abs() < 1.25),
                child: _vista(i),
              ),
          ]),
        ),
      ),
    );
  }
}

/// El slot fijo del pager: estructura ESTABLE (mismo hijo en el
/// mismo sitio para siempre) + presencia bajo demanda.
/// v14.46 · visible = pinta en su capa (Transform del compositor,
/// CERO repaint por fotograma); ausente = viva sin pintar y SIN
/// TICKERS (nada late en la sombra: cero coste, máximo fps).
class _SlotVivo extends StatelessWidget {
  final double dx;
  final bool visible;
  final bool vivo;
  final Widget child;
  const _SlotVivo({
    required this.dx,
    required this.visible,
    required this.vivo,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final cuerpo = TickerMode(
      enabled: vivo,
      child: RepaintBoundary(child: child),
    );
    // v17.1.0 · LA ESTRUCTURA ES SIEMPRE LA MISMA (un solo tipo de
    // widget en el mismo hueco del Stack). Antes el slot alternaba
    // Offstage ↔ Transform.translate al cruzar el umbral «visible»
    // (|i - pos| < 1.9) DURANTE el swipe: cada cruce DESMONTABA la
    // vista entera y reinstaba otra en el mismo frame — con las
    // GlobalKeys estáticas de la Liga (RowAnchors, una por rango) el
    // árbol reclamaba la misma clave mientras su elemento anterior
    // aún se desactivaba y el framework moría con la aserción
    // '_elements.contains(element)' (la pantalla roja del Liga).
    // Hoy el slot vive SIEMPRE en Transform.translate (el viaje del
    // swipe sigue siendo composición pura) y Offstage sólo cambia su
    // bandera: nada se desmonta al cruzar umbrales, el scroll, las
    // animaciones y las claves de cada vista sobreviven al viaje.
    return Positioned.fill(
      child: Transform.translate(
        offset: Offset(dx, 0),
        child: Offstage(offstage: !visible, child: cuerpo),
      ),
    );
  }
}

/// v4.6 · viewIn (canon 874-876): .34s kCuCasa — la vista nace 10px
/// abajo y se asienta. Se re-monta con la vista (key del Positioned).
class _ViewIn extends StatefulWidget {
  final Widget child;
  const _ViewIn({required this.child});
  @override
  State<_ViewIn> createState() => _ViewInState();
}

class _ViewInState extends State<_ViewIn>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 340))..forward();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // v14.31 · LA VISTA EN CAPA PROPIA: el nacimiento (340 ms de
    // opacity+translate) vive en la GPU — el contenido de la vista
    // JAMÁS se re-rasteriza por el vuelo. Mismo pixel, otro motor.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = kCuCasa.transform(_c.value);
          return Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 10 * (1 - t)),
              child: widget.child,
            ),
          );
        },
      ),
    );
  }
}

class PhoneShell extends StatefulWidget {
  const PhoneShell({super.key});
  @override
  State<PhoneShell> createState() => _PhoneShellState();
}

class _PhoneShellState extends State<PhoneShell> with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    FlameEngine.I.start(this);
  }

  @override
  void dispose() {
    FlameEngine.I.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final view = shellView(app);
    // v4.2 · EL TELÉFONO DEL CANON ES 393×851 TOTAL: el marco de 11px
    // deja una PANTALLA de 371×829 (la que mide .theScreen) — antes el
    // 415×873 dibujaba una pantalla interior de 393×851 que NO existe en
    // el canon. Solo presentación/mockup: la APP real usa NativeShell.
    return Container(
      width: 393,
      height: 851,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(54),
        gradient: const LinearGradient(
          begin: Alignment(-.42, -.94), // 160°
          end: Alignment(.42, .94),
          colors: [
            Color(0xFF2A2A2A),
            Color(0xFF131313),
            Color(0xFF0B0B0B),
            Color(0xFF262626),
          ],
          stops: [0, .30, .60, 1],
        ),
        border: Border.all(color: FColors.goldAt(0.08), width: 1),
        boxShadow: [
          // 0 0 0 1px ámbar al 8% + 0 40px 120px negro .75 + aura cálida
          BoxShadow(color: FColors.scrim(0.75), blurRadius: 120, offset: Offset(0, 40)),
          BoxShadow(color: FColors.flameAt(0.06), blurRadius: 90),
        ],
      ),
      padding: const EdgeInsets.all(11),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(44),
        child: Stack(
          children: [
            const Positioned.fill(key: ValueKey('bg'), child: ScreenBackground()),
            // v4.0 · D32 · EL ORDEN ESTABLE: antes, abrir una hoja REORDENABA
            // este Stack sin keys — Flutter desmontaba la vista entera (scroll
            // a 0, llamas re-instanciadas) y «la liga volvía al inicio».
            // Ahora TODOS los hijos llevan key: el dock se MUEVE de slot
            // (cede z1 del canon) sin desmontar NADA — la liga sigue viva
            // detrás del velo, como el canon (.tabbar.cede z1 · .sheet-on z2).
            if (app.chromeCede)
              const Positioned(key: ValueKey('dock'), left: -11, right: -11, bottom: -11, child: RepaintBoundary(child: TabBar2())),
            Positioned.fill(
              key: ValueKey('view-${app.view}'),
              child: RepaintBoundary(child: view),
            ),
            // scrim superior (46px) — el contenido se hunde bajo la statusbar
            // (puramente visual: JAMÁS bloquea el dedo)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 46,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xEB0B0B0B),
                        Color(0x730B0B0B),
                        Colors.transparent,
                      ],
                      stops: [.08, .55, 1],
                    ),
                  ),
                ),
              ),
            ),
            // scrim inferior (170px) — el pozo bajo la barra TÚ (visual,
            // JAMÁS bloquea: LOS AJUSTES DEL JEFE viven en esta zona)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 170,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Color(0x2E0B0B0B),
                        Color(0x610B0B0B),
                        Color(0x9F0B0B0B),
                      ],
                      stops: [0, .36, .68, 1],
                    ),
                  ),
                ),
              ),
            ),
            const Statusbar(),
            // island
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 116,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: FColors.mist(0.03),
                        blurRadius: 0,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // sin hojas: el dock manda (encima de todo, z alto del canon)
            if (!app.chromeCede)
              const Positioned(key: ValueKey('dock'), left: -11, right: -11, bottom: -11, child: RepaintBoundary(child: TabBar2())),
            // v4.0 · D03 · HOME INDICATOR anclado al TELÉFONO (bottom:7 de la
            // PANTALLA → y 839.5..844, canon 1849-1853). Con una hoja abierta
            // cede con el dock (z1: tras el velo de la hoja).
            if (!app.chromeCede)
              Positioned(
                key: const ValueKey('home-ind'),
                bottom: 7,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 128,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: Color(0x4DFFF4D9),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
