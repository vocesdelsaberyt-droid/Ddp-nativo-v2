// LAS FILAS — EL SILENCIO del canon: PUESTO · LLAMA · NOMBRE · UN NÚMERO.
// v4.0: LA OLEADA (row-in .32s stagger 22ms · row-out 8ms) sin re-render,
// EL CRUCE EN VIVO (FLIP: las filas viajan a su nuevo sitio), rowRise en TU
// fila, railFlare en LA FRONTERA, RowAnchors (las brasas del ascenso nacen
// de TU fila) y el táctil :active .982.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../data/model.dart';
import '../engine/flame.dart';
import '../engine/rng.dart';
import '../screens/estilo2/firma.dart' show FirmaSig;
import 'podium.dart';
import '../../theme/fuego_tokens.dart';

/// v4.0 · D26 · EL ANCLA DE TU FILA: el teatro del ascenso hace nacer
/// las 26 brasas desde TU fila del tablón (canon embers.burst(x,y,26)).
class RowAnchors {
  static final Map<int, GlobalKey> _gk = {};
  static GlobalKey gk(int rank) => _gk.putIfAbsent(rank, () => GlobalKey(debugLabel: 'row-anchor-$rank'));
  /// v17.4.0 · EL RETIRO DE LAS LLAVES — al desmontarse el tablón (la
  /// Liga se cierra) el mapa estático suelta sus llaves: la próxima
  /// entrada nace con llaves frescas y nadie reclama la clave de un
  /// elemento que aún se apaga (la ventana del «_elements.contains»).
  static void retirar() => _gk.clear();
  /// Centro de la fila EN COORDENADAS DEL STACK DE LA LIGA (global==liga:
  /// la vista llena la pantalla). Null si no está montada.
  static Offset? originOf(int rank) {
    final ctx = _gk[rank]?.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.attached) return null;
    final pos = ro.localToGlobal(Offset(ro.size.width / 2, ro.size.height / 2));
    return pos;
  }
}

/// La curva de la casa (canon cubic-bezier(.22,.9,.32,1)) y su rebote.
const Curve kRowCasa = Cubic(0.22, 0.9, 0.32, 1);
const Curve kRowRebote = Cubic(0.34, 1.56, 0.64, 1);

class RowsZone extends StatefulWidget {
  final LigaState liga;
  final bool ghost;
  const RowsZone({super.key, required this.liga, this.ghost = false});

  @override
  State<RowsZone> createState() => _RowsZoneState();
}

class _RowsZoneState extends State<RowsZone>
    with TickerProviderStateMixin {
  /// v14.47 · EL SILENCIO DEL VIAJE — mientras un faldón de semana
  /// abre/cierra o el tablón se pliega/despliega, las filas NO
  /// viajan (era el «enjambre raro»: cualquier corrimiento del
  /// layout se leía como un cruce de puestos y _FlyRow animaba 560
  /// ms a todas las de abajo). El viaje sólo existe cuando el ORDEN
  /// cambia de verdad — el rerank de siempre.
  static bool silencioDeLayout = false;
  static Timer? _silencioT;

  /// Un cambio de LAYOUT puro (no de orden): el viaje calla 700 ms.
  static void callarElVuelo() {
    silencioDeLayout = true;
    _silencioT?.cancel();
    _silencioT = Timer(const Duration(milliseconds: 700), () {
      silencioDeLayout = false;
    });
  }

  /// v4.0 · D21 · LA OLEADA: delays de ENTRADA por rank (solo filas nuevas)
  Map<int, int> _entryDelay = {};
  /// espejo de liga.expanded: la liga se MUTA in-place (togglePool), así que
  /// didUpdateWidget no puede comparar old.liga.expanded — mismo objeto.
  bool? _seenExpanded;
  /// filas condenadas durante el pliegue (row-out), hasta 380ms
  Set<int>? _doomed;
  /// v14.48 · EL RELOJ DEL PLIEGUE — el canon retira los nodos a los
  /// 380 ms (setTimeout): el _doomed también muere por reloj, además
  /// de por el fin del fold — jamás un tablón a medias.
  Timer? _doomedT;
  int _prevLast = 8;
  /// v1.8 · la ZONA DE DESCENSO estaba a la vista antes del pliegue
  bool _demoWasVisible = false;
  /// v14.31 · EL CACHE DE LA OLEADA — durante la oleada/pliegue las
  /// filas son DATOS estables (sólo animan sus envolturas): se
  /// cachean por rank y el tablón NO se reconstruye por fotograma.
  /// Al quedar quieto el cache muere: cada build trae filas frescas
  /// (la liga se muta in-place — el pull/AVIVAR jamás ve una añeja).
  final Map<int, Widget> _rowCache = {};
  late final AnimationController _wave;
  late final AnimationController _fold;

  /// v4.3 · LA FLUIDEZ (el «plegar/desplegar va raro» del dueño): los
  /// controllers animaban su reloj interno pero NADA repintaba el zona
  /// por fotograma en el dispositivo — la oleada y el pliegue saltaban a
  /// golpes de rebuild ajeno. Ahora el build escucha AMBOS relojes y se
  /// repinta a 60fps mientras viven (como el rAF del canon 9549).
  late final Listenable _anim = Listenable.merge([_wave, _fold]);

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
_fold = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
    _seenExpanded = widget.liga.expanded;
    // v4.0 · D21: la ventana INICIAL real (canon renderRows): los que ya se
    // ven NO entran en la oleada al desplegar. El 8 por defecto mentía.
    final you = widget.liga.you;
    _prevLast = widget.liga.expanded ? 30 : (you.rank + 2 > 8 ? you.rank + 2 : 8);
    _fold.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted && _doomed != null) {
        setState(() => _doomed = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant RowsZone old) {
    super.didUpdateWidget(old);
    // v14.47 · EL FALDÓN Y EL TABLÓN SON LAYOUT — abrir/cerrar la
    // semana de alguien o plegar/desplegar el tablón corre TODAS las
    // filas de abajo: el viaje calla (sólo el pliegue mueve, nadie
    // «cruza puestos» — el enjambre raro murió).
    if (old.liga.weekOpenRank != widget.liga.weekOpenRank ||
        old.liga.expanded != widget.liga.expanded) {
      callarElVuelo();
    }
    final you = widget.liga.you;
    final last = widget.liga.expanded ? 30 : (you.rank + 2 > 8 ? you.rank + 2 : 8);
    final seenNow = _seenExpanded;
    _seenExpanded = widget.liga.expanded;
    if (widget.liga.expanded && seenNow == false) {
      // ABRE: solo las NUEVAS entran en oleada (stagger i·22 tope 360).
      // Los de siempre ya arden: sus lienzos NO se tocan (canon 9549).
      _entryDelay = {};
      int i = 0;
      for (final u in widget.liga.pool) {
        if (u.rank <= 3 || u.rank <= _prevLast || u.rank > 30) continue;
        _entryDelay[u.rank] = (i * 22 > 360 ? 360 : i * 22);
        i++;
      }
      _doomed = null;
      _demoWasVisible = true;
      _wave.forward(from: 0);
    } else if (!widget.liga.expanded && seenNow == true) {
      // PLEGA: row-out 8ms/fila tope 130; a 380ms se retiran (CERO re-render
      // de las vivas — canon 9570-9587). El _fold mide la ventana completa.
      _demoWasVisible = _prevLast >= 24;
      _doomed = widget.liga.pool.map((u) => u.rank).where((r) => r > last).toSet();
      _entryDelay = {};
      _fold.forward(from: 0);
      // v14.48 · el reloj del canon: los condenados mueren a los 420 ms
      // pase lo que pase (el fold puede ser interrumpido; las VIVAS —
      // 4º..corte — jamás desaparecen con ellos).
      _doomedT?.cancel();
      _doomedT = Timer(const Duration(milliseconds: 420), () {
        if (mounted && _doomed != null) setState(() => _doomed = null);
      });
    }
    _prevLast = last;
  }

  @override
  void dispose() {
    // v17.4.0 · las llaves estáticas se retiran con el tablón.
    RowAnchors.retirar();
    _doomedT?.cancel();
    _wave.dispose();
    _fold.dispose();
    _silencioT?.cancel();
    silencioDeLayout = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = widget.liga;
    final you = liga.you;
    final last = liga.expanded ? 30 : (you.rank + 2 > 8 ? you.rank + 2 : 8);
    final sorted = List.of(liga.pool)..sort((a, b) => a.rank - b.rank);
    // v17.3.0 · LA MISMA LLAVE JAMÁS DOS VECES — si el pool trajera dos
    // entradas con el mismo rango (un merge a medias del pull/AVIVAR, que
    // MUTA la liga in-place), las dos filas construirían con la MISMA
    // GlobalKey estática (RowAnchors.gk(rank)): la segunda ranura reclama
    // la clave mientras la primera aún vive y el framework muere con la
    // familia que el dueño fotografía («_elements.contains(element)»,
    // «RenderFlex was mutated in _RenderLayoutBuilder.performLayout»,
    // «_dependents.isEmpty»). El tablón es VISUAL: cada rango pinta UNA
    // fila (la primera); los datos del estado no se tocan.
    final ranksVistos = <int>{};
    sorted.removeWhere((u) => !ranksVistos.add(u.rank));
    // v4.3 · el repintado vivo de la oleada/pliegue — cada fotograma
    // (el «plegar/desplegar va raro» era esto: nadie escuchaba a los
    // relojes y las filas saltaban a golpes de rebuild ajeno)
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final wT = _wave.value * 800; // ms del reloj de la oleada
        final fT = _fold.value * 620; // ms del reloj del pliegue
        // v14.31 · el cache sólo vive mientras anima (ver arriba).
        if (!_wave.isAnimating && !_fold.isAnimating) _rowCache.clear();
        Widget filaDe(User u) => _rowCache.putIfAbsent(
            u.rank, () => _buildRow(context, app, u, last));
        // v1.8 · LA CASA NUNCA BRINCA: las filas que ENTRAN (oleada) o
        // SALEN (pliegue) viven en UN BLOQUE recortado que crece o se
        // recoge suave — antes seguían ocupando su altura y al terminar
        // el pliegue desaparecían DE GOLPE (~1000px de un salto).
        final List<Widget> steady = [];
        final List<Widget> block = [];
        final bool blockOn = _doomed != null || _entryDelay.isNotEmpty;
        for (final u in sorted) {
          if (u.rank <= 3) continue;
          final doomed = _doomed?.contains(u.rank) ?? false;
          if (u.rank > last && !doomed) continue;
          if (doomed) {
            // v4.0 · rowOut .22s kRowCasaIn (recoge hacia arriba) delay i·8 tope 130
            final di = (_doomed!.toList()..sort()).indexOf(u.rank) * 8;
            final delay = di > 130 ? 130 : di;
            final p = ((fT - delay) / 220).clamp(0.0, 1.0);
            block.add(_ExitRow(
              key: ValueKey('row-${u.rank}-out'),
              progress: p,
              child: _FlyRow(
                key: ValueKey('row-${u.rank}'),
                child: filaDe(u),
              ),
            ));
            continue;
          }
          final inBlock = blockOn && _entryDelay.containsKey(u.rank);
          if (liga.expanded && u.rank == 24) {
            (inBlock ? block : steady).add(const DemoZone());
          } else if (!liga.expanded && _doomed != null && _demoWasVisible && u.rank == 24) {
            // v1.8 · durante el pliegue la ZONA DE DESCENSO se pliega con
            // su manada (antes desaparecía de golpe y la casa brincaba).
            block.add(const DemoZone());
          }
          final ed = _entryDelay[u.rank];
          Widget row = _FlyRow(
            key: ValueKey('row-${u.rank}'),
            child: filaDe(u),
          );
          if (ed != null) {
            final p = ((wT - ed) / 320).clamp(0.0, 1.0);
            row = _EnterRow(
              key: ValueKey('row-${u.rank}-in'),
              progress: kRowCasa.transform(p),
              child: row,
            );
          }
          (inBlock ? block : steady).add(row);
          if (u.rank == 7) {
            steady.add(const PromoLine());
          }
        }
        final hidden = liga.pool.where((u) => u.rank > last).length;
        final children = steady;
        if (block.isNotEmpty) {
          // el bloque: ClipRect + heightFactor — PLEGAR se recoge con
          // easeInOutCubic (620ms), DESPLEGAR crece con easeOutCubic
          // (800ms, la oleada). El botón y lo de abajo resbalan suaves.
          final double h = _doomed != null
              ? 1 - Curves.easeInOutCubic.transform(_fold.value)
              : Curves.easeOutCubic.transform(_wave.value);
          children.add(ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: h.clamp(0.0, 1.0),
              // v14.31 · el bloque plegable en SU capa: el vuelo del
              // heightFactor es composición GPU, cero re-raster.
              child: RepaintBoundary(
                child: Column(
                    mainAxisSize: MainAxisSize.min, children: block),
              ),
            ),
          ));
        }
        if (liga.expanded || hidden > 0) {
      children.add(liga.expanded
          ? _PlegarBtn(onTap: () => app.togglePool())
          : _ExpandBtn(hidden: hidden, seen: app.desplSeen, onTap: () => app.togglePool()));
    }
    return Column(children: children);
      },
    );
  }

  Widget _buildRow(BuildContext context, AppState app, User u, int last) {
    return RowCard(
      key: RowAnchors.gk(u.rank),
      u: u,
      ghost: widget.ghost,
      danger: u.rank >= 24,
      liga: widget.liga,
    );
  }
}

/// v4.0 · D21 · rowIn .32s kRowCasa: opacity 0→1 + translateY 7→0 (`both`).
class _EnterRow extends StatelessWidget {
  final double progress;
  final Widget child;
  const _EnterRow({super.key, required this.progress, required this.child});
  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: progress.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, 7 * (1 - progress)),
        child: child,
      ),
    );
  }
}

/// v4.0 · D21 · rowOut .22s (se recoge hacia arriba y se apaga).
class _ExitRow extends StatelessWidget {
  final double progress;
  final Widget child;
  const _ExitRow({super.key, required this.progress, required this.child});
  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    return Opacity(
      opacity: 1 - p,
      child: Transform.translate(
        offset: Offset(0, -9 * p),
        child: child,
      ),
    );
  }
}

/// v4.0 · D26 · EL CRUCE EN VIVO (playRowsFLIP del canon): cuando el orden
/// cambia (rerank), cada fila VIAJA de su posición vieja a la nueva —
/// delta medido post-frame, animado a cero en 560ms kRowCasa. El elemento
/// NUNCA se desmonta: llama y llamas intactas.
class _FlyRow extends StatefulWidget {
  final Widget child;
  const _FlyRow({super.key, required this.child});
  @override
  State<_FlyRow> createState() => _FlyRowState();
}

class _FlyRowState extends State<_FlyRow> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));
  }

  late final AnimationController _fly;
  Offset _delta = Offset.zero;
  Offset? _last;

  @override
  void didUpdateWidget(covariant _FlyRow old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ro = context.findRenderObject();
      if (ro is RenderBox && ro.attached) {
        final now = ro.localToGlobal(Offset.zero);
        if (_last != null && _last != now) {
          if (_RowsZoneState.silencioDeLayout) {
            // v14.47 · LAYOUT, NO CRUCE — la fila se dejó empujar por
            // un pliegue/despliegue: sólo aprende su nuevo sitio.
            // Nadie viaja: el enjambre murió.
            _delta = Offset.zero;
          } else {
            setState(() {
              _delta = _last! - now;
              _fly.forward(from: 0);
            });
          }
        }
        _last = now;
      }
    });
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fly,
      builder: (_, __) {
        final t = kRowCasa.transform(_fly.value);
        final d = Offset(_delta.dx * (1 - t), _delta.dy * (1 - t));
        if (d == Offset.zero) return widget.child;
        return Transform.translate(offset: d, child: widget.child);
      },
    );
  }
}

/// LA FRONTERA bajo el #7 — ASCIENDEN 7. v4.0 · D26: railFlare (.9s) al
/// ascender — la línea late en dorado cuando la frontera se mueve.
class PromoLine extends StatefulWidget {
  const PromoLine({super.key});

  @override
  State<PromoLine> createState() => _PromoLineState();
}

// v4.3 · TickerProviderStateMixin: DOS relojes (flare + blinkTwice)
class _PromoLineState extends State<PromoLine> with TickerProviderStateMixin {
  /// v4.0 · D26 · EL FLARE: ventana 900→1800ms dentro de un reloj de 1900ms
  /// que arranca en cada subida (rankupSeq). shadow 0→18px→0 (railFlare).
  late final AnimationController _flare;
  int _seq = -1;

  /// v4.3 · EL PARPADEO JUSTO (canon 14716-14730 + .blink2/1036): el chip
  /// late DOS veces al ENTRAR EN PANTALLA (blinkTwice 1.15s linear: 0-24%
  /// on · 25-49% off(.08) · 50-74% on · 75-99% off · 100% on) y luego CALMA
  /// ABSOLUTA. IntersectionObserver ≈ visible por primera vez.
  late final AnimationController _blink;
  bool _blinked = false;

  @override
  void initState() {
    super.initState();
    _flare = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
_blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 1150));
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibleAndBlink());
  }

  /// threshold .4: late cuando ENTRA en el viewport — un solo disparo.
  void _checkVisibleAndBlink() {
    if (!mounted || _blinked) return;
    final ro = context.findRenderObject();
    if (ro is RenderBox && ro.attached && ro.hasSize) {
      final pos = ro.localToGlobal(Offset.zero);
      final screen = MediaQuery.of(context).size;
      final visible = pos.dy < screen.height * .92 && pos.dy + ro.size.height > screen.height * .08;
      if (visible) {
        _blinked = true;
        _blink.forward(from: 0);
        return;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibleAndBlink());
  }

  @override
  void dispose() {
    _flare.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.rankupSeq != _seq) {
      _seq = app.rankupSeq;
      _flare.forward(from: 0);
    }
    final g = app.liga.gateState();
    final near = g.inZone ? (g.you.fire - g.hunter.fire) <= 3 : (g.gk.fire - g.you.fire) <= 3;
    return AnimatedBuilder(
      animation: Listenable.merge([_flare, _blink]),
      builder: (context, _) {
        final ft = _flare.value * 1900;
        // v4.3 · blinkTwice: la opacidad del chip según la fase del parpadeo
        final b = _blink.value;
        final double blinkOn;
        if (!_blink.isAnimating) {
          blinkOn = 1; // calma absoluta (y antes del primer disparo)
        } else if (b < .25) {
          blinkOn = 1;
        } else if (b < .50) {
          blinkOn = .08;
        } else if (b < .75) {
          blinkOn = 1;
        } else if (b < .99) {
          blinkOn = .08;
        } else {
          blinkOn = 1;
        }
        // el flare vive en [900,1800] — arranque rápido, caída suave
        double flare = 0;
        if (ft >= 900 && ft <= 1800) {
          final ph = (ft - 900) / 900;
          flare = 18 * math.sin(math.pi * ph);
        }
        return Padding(
          padding: const EdgeInsets.only(left: 6, right: 6, top: 4, bottom: 10),
          child: Row(
            children: [
              const Expanded(child: _Rail(gold: true)),
              // v4.3 · blinkTwice sobre EL CHIP (canon .blink2 en .promo-chip)
              Opacity(
                opacity: blinkOn,
                child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [
                    F.gold.withAlpha(near ? 40 : 41),
                    F.amber.withAlpha(near ? 20 : 20),
                  ]),
                  border: Border.all(color: near ? FColors.goldAt(0.95) : FColors.goldAt(0.42)),
                  boxShadow: [
                    BoxShadow(color: Color(near ? 0x80FFB53D : 0x29FFB53D), blurRadius: near ? 28 : 16),
                    if (flare > 0.5)
                      BoxShadow(color: FColors.goldAt(0.8), blurRadius: flare, spreadRadius: flare / 9),
                  ],
                ),
                child: Row(
                  children: [
                    svg(svgChevUp, w: 10, h: 10, color: near ? F.cream : F.gold),
                    const SizedBox(width: 6),
                    Text('ASCIENDEN 7',
                        style: TextStyle(
                            fontFamily: F.fontDisplay,
                            fontSize: 11.5,
                            letterSpacing: 2.6,
                            color: near ? F.cream : F.gold)),
                  ],
                ),
              ),
              ),
              const Expanded(child: _Rail(gold: true)),
            ],
          ),
        );
      },
    );
  }
}

class _Rail extends StatelessWidget {
  final bool gold;
  const _Rail({required this.gold});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1.5,
      margin: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        gradient: LinearGradient(colors: gold
            ? [Colors.transparent, FColors.goldAt(0.35), Colors.transparent]
            : const [Colors.transparent, Color(0x4DFF5A3C), Colors.transparent]),
      ),
    );
  }
}

/// ZONA DE DESCENSO — divisor en calma bajo el #23 (solo expandido).
class DemoZone extends StatelessWidget {
  const DemoZone({super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, right: 6, top: 6, bottom: 10),
      child: Row(
        children: [
          const Expanded(child: _Rail(gold: false)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x1FFF5A3C), Color(0x0DFF5A3C)]),
              border: Border.all(color: const Color(0x57FF5A3C)),
            ),
            child: Row(
              children: [
                svg(svgChevDownPlain, w: 10, h: 10, color: const Color(0xFFFF8A66)),
                const SizedBox(width: 6),
                const Text('ZONA DE DESCENSO · 7/30',
                    style: TextStyle(
                        fontFamily: F.fontDisplay, fontSize: 10.5, letterSpacing: 2.2, color: Color(0xFFFF8A66))),
              ],
            ),
          ),
          const Expanded(child: _Rail(gold: false)),
        ],
      ),
    );
  }
}

class _ExpandBtn extends StatelessWidget {
  final int hidden;
  final bool seen;
  final VoidCallback onTap;
  const _ExpandBtn({required this.hidden, required this.seen, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('expand-btn'),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(left: 6, right: 6, top: 2, bottom: 30),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FColors.goldAt(0.28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 9),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                          center: Alignment(-.24, -.4), colors: [Color(0xFFFFE9B8), F.amber]),
                      boxShadow: [
                        BoxShadow(color: FColors.emberAt(0.6).withAlpha((0.6 * 255).round()), blurRadius: 9),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (!seen) ...[
              const SizedBox(height: 6),
              const Text('DESPLEGAR',
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.6,
                      color: F.textDim)),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlegarBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _PlegarBtn({required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('plegar-btn'),
      onTap: onTap,
      child: Container(
        height: 34,
        margin: const EdgeInsets.only(left: 6, right: 6, top: 2, bottom: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: FColors.goldAt(0.28)),
        ),
        child: Center(
          child: Text('PLEGAR',
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.4,
                  color: F.textMid)),
        ),
      ),
    );
  }
}

/// UNA FILA del tablón. v4.0: táctil :active .982 (canon 1130-1135) y
/// rowRise en TU fila al ascender (canon 1245-1248: scale 1→1.03→1 .8s).
class RowCard extends StatelessWidget {
  final User u;
  final bool ghost;
  final bool danger;
  final LigaState liga;
  const RowCard({super.key, required this.u, required this.ghost, required this.danger, required this.liga});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final open = liga.weekOpenRank == u.rank;
    final metal = u.rank == 1 ? 1 : u.rank == 2 ? 2 : u.rank == 3 ? 3 : 0;

    final bgYou = LinearGradient(
      begin: const Alignment(-0.87, -0.5),
      end: const Alignment(0.87, 0.5),
      colors: [FColors.emberAt(0.11), const Color(0x0DFFF4D9)],
    );

    Widget card = Container(
      margin: const EdgeInsets.only(bottom: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: u.you ? null : (ghost ? const Color(0x9E0D0D10) : F.glass),
        gradient: u.you ? bgYou : null,
        border: u.you
            ? Border.all(color: FColors.emberAt(0.55))
            : Border.all(color: danger ? const Color(0x33FF5A3C) : Colors.transparent),
        boxShadow: u.you
            ? [
                BoxShadow(color: FColors.emberAt(0.13), blurRadius: 26),
              ]
            : null,
      ),
      child: Column(
        children: [
          // .rw-main — la fila de siempre
          SizedBox(
            height: 58,
            child: Padding(
              padding: const EdgeInsets.only(left: 11, right: 14),
              child: Row(
                children: [
                  // .rk — el puesto
                  SizedBox(
                    width: 32,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3.5),
                          child: Text('#',
                              style: TextStyle(
                                  fontFamily: F.fontNum,
                                  fontSize: 11,
                                  color: u.you ? F.gold : (danger ? CX.dangerRk : F.textLow),
                                  height: 1)),
                        ),
                        Flexible(
                          // v4.0: los puestos de 2 cifras caben sin overflow
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${u.rank}',
                            style: TextStyle(
                                fontFamily: F.fontNum,
                                fontSize: (u.you ? 20 : metal > 0 ? 19 : 18).toDouble(),
                                letterSpacing: .6,
                                height: 1,
                                color: u.you
                                    ? F.gold
                                    : metal == 1
                                        ? F.gold
                                        : metal == 2
                                            ? F.plataB
                                            : metal == 3
                                                ? F.bronceB
                                                : F.textLow,
                                shadows: u.you
                                    ? [Shadow(color: FColors.goldAt(0.55), blurRadius: 14)]
                                    : metal == 1
                                        ? [Shadow(color: FColors.goldAt(0.5), blurRadius: 12)]
                                        : null)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // .av — el avatar-llama con aro de progreso
                  AvFlame(u: u),
                  const SizedBox(width: 12),
                  // .who — nombre + chips
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // v15.15.0 · LA MEDALLA ES SUYA (SQL v6): la
                              // fila enseña la medalla que ESE jugador
                              // eligió enseñar (su estilo viaja en la BD);
                              // TÚ sigues mandando en TU fila (liga.medal).
                              if (u.premium &&
                                  !((u.you && !liga.medal) ||
                                      (!u.you &&
                                          u.remoteStyle?['medal'] == false))) ...[
                                svg(svgCoin, w: 17, h: 19.6),
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(u.you ? AppScope.of(context).youName : u.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontFamily: F.fontData,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: .15,
                                        color: u.you
                                            ? const Color(0xFFFFE9B8)
                                            : u.premium
                                                ? const Color(0xFFFFDF9E)
                                                : F.textHi)),
                              ),
                              // v15.15.0 · EL SELLO TAMBIÉN (SQL v6): cada
                              // jugador decide si su ✓ se ve — SU estilo.
                              if (u.weeksWon >= 3 &&
                                  !((u.you && !liga.tick) ||
                                      (!u.you &&
                                          u.remoteStyle?['tick'] == false))) ...[
                                const SizedBox(width: 6),
                                const TickVe(size: 13),
                                // v17.6.0 · EL SELLO CUENTA — las semanas
                                // ganadas de verdad (BD) junto al ✓.
                                Text('×${u.weeksWon}',
                                    style: TextStyle(
                                        fontFamily: F.fontData,
                                        fontSize: 6.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: .6,
                                        color: F.textLow)),
                              ],
                              if (u.you) ...[
                                const SizedBox(width: 6),
                                const ChipYou(),
                                // v37.20 · EL SELLO junto al nombre
                                const SizedBox(width: 5),
                                FirmaSig(
                                    firma: AppScope.of(context).firmaStyle),
                              ],
                              if (!u.you && liga.duelRival == u.name && !ghost) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    color: const Color(0xFFFF5A3C).withAlpha(26),
                                    border: Border.all(color: const Color(0x66FF5A3C)),
                                  ),
                                  child: const Text('RIVAL',
                                      style: TextStyle(
                                          fontFamily: F.fontData,
                                          fontSize: 6.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.2,
                                          color: F.risk)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // .fire — EL NÚMERO + chevron de la semana
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => app.setWeekOpen(u.rank),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('${u.fire}',
                            style: TextStyle(
                                fontFamily: F.fontNum,
                                fontSize: (u.rank <= 7 ? (u.you ? 24 : 23) : (u.you ? 22 : 21)).toDouble(),
                                letterSpacing: .4,
                                height: 1,
                                color: u.rank <= 7
                                    ? (u.you ? const Color(0xFFFFE9B8) : const Color(0xFFFFDF9E))
                                    : (u.you ? const Color(0xFFFFE9B8) : F.textHi),
                                shadows: u.rank <= 7
                                    ? [Shadow(color: FColors.emberAt(0.3), blurRadius: u.you ? 16 : 14)]
                                    : null)),
                        // v14.40 · EL CHEVRON GIRA CON SEDA — antes el
                        // triángulo saltaba de golpe al desplegar; hoy
                        // su giro acompaña al faldón (la misma curva).
                        AnimatedRotation(
                          turns: open ? .5 : 0,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          child: svg(svgChevDownSmall,
                              w: 9, h: 9, color: open ? F.gold : F.amber),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // .ws-body — el faldón de la semana
          // v14.47 · EL PLIEGUE Y EL DESPLIEGUE, UNA SOLA ANIMACIÓN —
          // abrir: el faldón se desestaca (420 ms easeOutCubic) y su
          // contenido prende (300 ms con asiento). Cerrar: el
          // contenido se apaga (200 ms) mientras el faldón se recoge
          // (340 ms easeInCubic) — un pliegue de verdad, intuitivo y
          // estético. (El AnimatedSize viejo mataba el contenido en
          // UN frame y luego encogía la caja vacía: «cosas raras».)
          _FaldonSemana(
            open: open,
            child: WeekCells(u: u, liga: liga, inset: true),
          ),
        ],
      ),
    );

    // v4.0 · D26 · rowRise: TU fila late al ascender (1→1.03→1, .8s kRowRebote
    // dentro de una ventana que arranca a los 900ms de la coreografía).
    if (u.you) {
      card = _RiseOnSeq(seq: app.rankupSeq, child: card);
    }
    return _RowPress(
      onTap: () {
        if (!ghost) app.openProfile(u.rank);
      },
      child: card,
    );
  }
}

/// v4.0 · D26 · rowRise (canon 1245-1248): scale 1→1.03→1 en la fila TÚ.
/// La ventana vive a 900-1700ms del reloj interno (1900ms total).
///
/// v14.47 · _FaldonSemana — EL PLIEGUE/DESPLEGUE de la semana, una
/// sola animación coherente en ambos sentidos:
///   · ABRIR   → _c.forward(): la altura crece (easeOutCubic 420 ms)
///               y el contenido prende (fade 300 ms, 6 px de asiento).
///   · CERRAR  → _c.reverse(): el contenido se apaga pronto (fade
///               200 ms) mientras la caja se recoge (easeInCubic
///               340 ms) — plegar es plegar, sin cadáveres.
/// El truco es Align(heightFactor): la caja mide la fracción animada
/// de la altura NATURAL del contenido (sin medir nada a mano) y
/// ClipRect recorta el desborde. El contenido SIGUE MONTADO mientras
/// se pliega (cero rebuilds, cero re-entradas: nada «se reinicia»).
class _FaldonSemana extends StatefulWidget {
  final bool open;
  final Widget child;
  const _FaldonSemana({required this.open, required this.child});
  @override
  State<_FaldonSemana> createState() => _FaldonSemanaState();
}

class _FaldonSemanaState extends State<_FaldonSemana>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));
    // nace ya en su estado (sin teatro): el que llega abierto está
    // abierto, el que llega cerrado está cerrado.
    _c.value = widget.open ? 1 : 0;
  }

  @override
  void didUpdateWidget(covariant _FaldonSemana old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) {
      widget.open ? _c.forward() : _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final v = _c.value;
        if (v <= 0.001) {
          // plegado del todo: la fila respira su altura de siempre.
          return const SizedBox(width: double.infinity, height: 0);
        }
        // LA ALTURA — abrir despega suave (easeOutCubic), cerrar
        // recoge decidido (easeInCubic): un pliegue que se siente.
        final hFrac = widget.open
            ? Curves.easeOutCubic.transform(v)
            : Curves.easeInCubic.transform(v);
        // EL ALMA — prende al abrir (300 ms de la vida del 420), se
        // apaga pronto al plegar (200 ms): nunca un frame muerto.
        final fade = widget.open
            ? ((v - .18) / .82).clamp(0.0, 1.0)
            : (v / .6).clamp(0.0, 1.0);
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: hFrac.clamp(0.001, 1.0),
            child: Opacity(
              opacity: fade,
              child: Transform.translate(
                offset: Offset(0, -6 * (1 - fade)),
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RiseOnSeq extends StatefulWidget {
  final int seq;
  final Widget child;
  const _RiseOnSeq({required this.seq, required this.child});
  @override
  State<_RiseOnSeq> createState() => _RiseOnSeqState();
}

class _RiseOnSeqState extends State<_RiseOnSeq> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  }

  late final AnimationController _c;

  @override
  void didUpdateWidget(covariant _RiseOnSeq old) {
    super.didUpdateWidget(old);
    if (old.seq != widget.seq) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value * 1900;
        double sc = 1;
        if (t >= 900 && t <= 1700) {
          final ph = (t - 900) / 800;
          sc = 1 + .03 * math.sin(math.pi * ph);
        }
        if ((sc - 1).abs() < 1e-6) return widget.child;
        return Transform.scale(scale: sc, child: widget.child);
      },
    );
  }
}

/// v4.0 · D22 · .row:active scale .982 (transition .16s).
class _RowPress extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  const _RowPress({required this.onTap, required this.child});
  @override
  State<_RowPress> createState() => _RowPressState();
}

class _RowPressState extends State<_RowPress> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .982 : 1,
        duration: const Duration(milliseconds: 160),
        curve: kRowRebote,
        child: widget.child,
      ),
    );
  }
}

/// El avatar-llama de la fila: halo + aro de progreso semanal + llama mini.
class AvFlame extends StatelessWidget {
  final User u;
  const AvFlame({super.key, required this.u});
  @override
  Widget build(BuildContext context) {
    final ring = rowRing(u.today.toDouble());
    final S = (ring * 3.15).roundToDouble() * 1.14; // el lienzo ×1.14 (canon scale)
    final lumina = u.today >= 90;
    final pct = (u.fire.clamp(0, 700)) / 700.0;
    final col = flameRingColor(u.today.toDouble());
    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // halo de brasa detrás
          Positioned(
            left: -21,
            top: -21,
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: lumina
                      ? const [Color(0x617AC8FF), Color(0x242E6BFF), Colors.transparent]
                      : const [Color(0x4DFF9628), Color(0x1AFF781E), Colors.transparent],
                  stops: const [0, .46, .70],
                ),
              ),
            ),
          ),
          // aro de progreso (rotado -90º)
          SizedBox(
            width: 46,
            height: 46,
            child: CustomPaint(painter: _RingPainter(pct: pct, col: col)),
          ),
          // la llama (encima del aro, desborda ×1.14 como el canon)
          Positioned(
            key: ValueKey('av-seed-${u.you ? 'you' : u.name}'),
            left: (46 - S) / 2,
            top: (46 - S) / 2,
            width: S,
            height: S,
            child: FlameView(
              spec: FlameSpec(
                ring: ring,
                // v37.20 · TU LLAMA NACE DE TU NOMBRE (renacer al forjar)
                seed: seedHash(u.you ? AppScope.of(context).youName : u.name),
                ev: evoToday(u.today.toDouble()),
                mini: true,
                scale: 1.14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double pct;
  final Color col;
  _RingPainter({required this.pct, required this.col});
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    const r = 22.0;
    // viewBox 48×48, r=22, stroke 2.3 — escala a 46px
    final scale = size.width / 48.0;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * scale
      ..color = col.withAlpha((0.17 * 255).round());
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3 * scale
      ..strokeCap = StrokeCap.round
      ..color = col;
    final R = r * scale;
    canvas.drawCircle(c, R, track);
    canvas.drawArc(Rect.fromCircle(center: c, radius: R), -3.14159265 / 2, 2 * 3.141592653589793 * pct, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.pct != pct || old.col != col;
}

/// Las celdas de la semana (faldón de fila o popover de cabecera).
class WeekCells extends StatelessWidget {
  final User u;
  final LigaState liga;
  final bool inset;
  const WeekCells({super.key, required this.u, required this.liga, this.inset = false});

  @override
  Widget build(BuildContext context) {
    final days = userWeek(u, liga.week, liga.todayIdx, liga.frozen);
    const letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    final ti = liga.todayIdx;
    Widget cell(int i) {
      final frozen = i < ti;
      final today = i == ti;
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 3),
          decoration: today
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  color: FColors.emberAt(0.12),
                  border: Border.all(color: FColors.emberAt(0.45)),
                )
              : null,
          child: Column(
            children: [
              Text(letters[i],
                  style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                      color: today
                          ? F.amber
                          : frozen
                              ? F.textLow
                              : const Color(0xFF3A382F))),
              const SizedBox(height: 2),
              Text(today ? '${u.today}' : (frozen ? '${days[i]}' : '·'),
                  style: TextStyle(
                      fontFamily: F.fontNum,
                      fontSize: today ? 11 : (frozen ? 11 : 8),
                      height: 1,
                      color: today
                          ? F.gold
                          : frozen
                              ? const Color(0xFFCFC8BA)
                              : const Color(0xFF2E2C25),
                      shadows: today ? [Shadow(color: FColors.goldAt(0.6), blurRadius: 10)] : null)),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: inset ? const EdgeInsets.symmetric(horizontal: 10) : EdgeInsets.zero,
      padding: inset ? const EdgeInsets.fromLTRB(4, 7, 4, 9) : EdgeInsets.zero,
      decoration: inset
          ? BoxDecoration(
              border: Border(top: BorderSide(color: FColors.emberAt(0.18))),
            )
          : null,
      child: Row(
        children: [for (int i = 0; i < 7; i++) ...[if (i > 0) const SizedBox(width: 4), cell(i)]],
      ),
    );
  }
}
