// lib/widgets/fire_indicator.dart
//
// FireIndicator — Lumina flame (ghost-box fix via oversized canvas)
// v6.7.1 «EL RESPLANDOR»: margen inferior de canvas (Transform.translate
// + translate del painter, compensados) — el glow recupera el tamaño
// que el Director recordaba SIN reabrir el hoyo del corte en OLED que
// v6.5.0 cerró (el alfa 0.0 sigue cayendo dentro del canvas, siempre).
//
// Aesthetic intent (UNCHANGED from the Lumina model you loved):
//   • 3 independent flame tongues (central tall + 2 lateral leaning)
//     with fractal-noise edges (1×/2×/4×/8× sines)
//   • Spark particle system — embers detach from flame edges, ascend,
//     flicker, and fade
//   • 5-stop palette transition (Ember → Warm → Standard → Hot → Plasma)
//   • Vitality modulation: dim + desaturated at low evolution
//     (apagada), bright + saturated at high evolution (viva)
//   • Inner translucent core, ignition spot at the base
//   • Rounded semicircle bottom (emoji-style 🔥)
//   • Transparent background for PNG portability
//
// THE FIX (vs the version that showed a ghost box on OLED):
//   The Canvas of Flutter paints only inside the `size` of the
//   CustomPaint. When the widget is small (e.g. Size(130, 182) after
//   scale: 0.65) and placed near a screen corner, the outer glow and
//   ambient haze — which extend far beyond the flame silhouette — get
//   clipped at the canvas's physical edge. The blur filter then hits
//   that edge and produces a hard rectangular cutoff: a "ghost box"
//   visible on pure-black OLED.
//
//   `clipBehavior: Clip.none` on CustomPaint lets child widgets overflow
//   visually, but the Canvas surface itself is still limited to `size`.
//   So that alone doesn't fix it.
//
//   This rewrite eliminates the ghost box via OVERSIZED CANVAS + OFFSET:
//     1. The CustomPaint is given `size: Size(500, 500)` — a large
//        canvas that the glow can expand into without hitting edges.
//     2. An OverflowBox wraps the CustomPaint so the 500×500 canvas is
//        not constrained by the outer SizedBox (which keeps the layout
//        size the caller expects, e.g. 130×182).
//     3. In `paint()`, the painter receives the ORIGINAL logical size
//        (the visible footprint) and applies `canvas.translate()` so
//        the flame is positioned at the correct spot inside the 500×500
//        canvas — base at 82% of the logical height, horizontally
//        centered. The translate offsets are computed so the flame
//        sits in the bottom-center of the oversized canvas, leaving
//        generous margins on all sides for the glow to fade to zero.
//     4. Multi-stop radial gradients with EXPONENTIALLY DECAYING alpha
//        guarantee the glow reaches true 0.0 alpha well before touching
//        any edge of the 500×500 canvas.
//
// The result: on a pure-black OLED, the flame floats freely with no
// visible rectangle, even when placed in a screen corner.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/fuego_tokens.dart';

/// A realistic, multi-tongue flame indicator with sparks and a
/// ghost-box-free outer glow suitable for pure-black OLED displays.
class FireIndicator extends StatefulWidget {
  const FireIndicator({
    super.key,
    this.evolutionLevel,
    this.size = const Size(200, 280),
    this.backgroundColor = Colors.transparent,
    this.seed = 1337,
    this.forceView,
    this.scale = 1.0,
    this.hideLabel = false,
    this.overrideIntensity,
    this.overrideStreak,
    this.dpr,
  });

  /// Evolution level in [0, 1]. If null, derived from
  /// [overrideIntensity] as `overrideIntensity / 100`.
  final double? evolutionLevel;

  /// Maximum footprint of the indicator (before [scale] is applied).
  /// This is the LOGICAL size — the layout box the parent sees. The
  /// actual canvas used for painting is larger (see [_canvasSize]) so
  /// the outer glow never hits a physical edge.
  final Size size;

  /// Background color. Defaults to fully transparent for PNG portability.
  /// Set to `Colors.black` for a pure-black OLED bunker aesthetic.
  final Color backgroundColor;

  /// Deterministic seed for the spark RNG.
  final int seed;

  // --- Compatibility fields (present in the signature but not used
  // --- by the renderer; kept so callers don't break).
  final String? forceView;
  final double scale;
  final bool hideLabel;
  final int? overrideIntensity;
  final int? overrideStreak;

  /// v1.4.3: device pixel ratio (para renderizado nítido en alta densidad).
  /// Si es null, se usa MediaQuery.of(context).devicePixelRatio en build().
  final double? dpr;

  /// Resolved evolution level: explicit if provided, otherwise
  /// `overrideIntensity / 100` clamped to [0, 1], else 0.
  double get _resolvedEvolution {
    final e = evolutionLevel;
    if (e != null) return e.clamp(0.0, 1.0);
    final oi = overrideIntensity;
    if (oi != null) return (oi / 100.0).clamp(0.0, 1.0);
    return 0.0;
  }

  @override
  State<FireIndicator> createState() => _FireIndicatorState();
}

class _FireIndicatorState extends State<FireIndicator>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  late final _SparkSystem _sparks;

  /// The oversized canvas used for painting. 500×500 gives ample
  /// margin around even the largest flame (which is ~200×280 at scale
  /// 1.0) for the glow to fade to zero alpha without hitting an edge.
  ///
  /// 500 is a fixed constant chosen to comfortably contain:
  ///   - The flame body (≤ 280px tall at scale 1.0)
  ///   - The glow rect (extends ~baseWidth × 4.5 ≈ 360px around the flame)
  ///   - The blur sigma (32px) bleeding past the glow rect
  /// Total worst case ≈ 280 + 720 + 64 ≈ 1064 → would need 1064×1064
  /// for the absolute largest case. But the glow's alpha reaches 0.0
  /// at 50% of its gradient radius, so the visible glow is much
  /// smaller than the worst-case rect. 500×500 is sufficient for all
  /// practical scales (≤ 1.0) and keeps memory/compositing cost low.
  static const _canvasSize = Size(500, 500);

  /// v6.7.1 «EL RESPLANDOR» — px de canvas que el glow gana por DEBAJO
  /// de la llama. El tope de v6.5.0 (fadeDist × 1,9) nació con CERO
  /// aire bajo la caja lógica (canvas pegado al borde inferior del
  /// widget) y volvió «íntimo» el resplandor: el Director lo notó
  /// («siento que no brilla tanto y es más chico»). Este margen NO
  /// mueve la llama: el Transform.translate del build baja el canvas
  /// los mismos px que el painter sube la caja lógica — la llama queda
  /// clavada en su sitio de siempre y el glow respira hacia abajo.
  /// Corset: nunca más de la mitad del aire libre bajo la caja, para
  /// que el glow superior (que trepa por encima de la llama) conserve
  /// su headroom y muera en alfa 0,0 antes de tocar cualquier borde.
  static double _glowBottomMarginFor(Size logical) {
    final air = math.max(0.0, _canvasSize.height - logical.height);
    return math.min(110.0, air * 0.5);
  }

  @override
  void initState() {
    super.initState();
    // v1.4.7: optimización de rendimiento.
    // - Duración 2500ms (más lenta = menos CPU, pero aún fluida al ojo).
    // - 12 chispas máximo (en vez de 24) para reducir carga de CPU.
    // - El AnimationController tiene su propio RepaintBoundary automático
    //   cuando se usa con ListenableBuilder en vez de AnimatedBuilder.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    // v15.8 · PERF · «EL FUEGO DUERME FUERA DE CASA»: la llama ya NO
    // arde eternamente. Se pausa cuando la APP no está en primer plano
    // (resumed) — antes pintaba a 60 fps con el móvil en el bolsillo o
    // con otra app delante: batería quemada y jank gratis para NADIE.
    WidgetsBinding.instance.addObserver(this);
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _controller.repeat();
    }
    _sparks = _SparkSystem(seed: widget.seed, maxCount: 12);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      if (_controller.isAnimating) _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The layout size the parent sees — applies [scale] to [widget.size].
    final layoutSize = Size(
      widget.size.width * widget.scale,
      widget.size.height * widget.scale,
    );

    // v6.7.1 «EL RESPLANDOR»: margen inferior de canvas (ver
    // _glowBottomMarginFor).
    final glowMargin = _glowBottomMarginFor(layoutSize);

    // v1.4.4: NO multiplicar por dpr aquí. Flutter ya renderiza el CustomPaint
    // al devicePixelRatio del dispositivo automáticamente (igual que el canvas HTML
    // de la preview web con dpr). Aplicar Transform.scale(dpr) hacía el fuego
    // GIGANTE en pantallas retina (3x más grande de lo esperado).

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return SizedBox.fromSize(
            size: layoutSize,
            child: ColoredBox(
              color: widget.backgroundColor,
              child: OverflowBox(
                minWidth: _canvasSize.width,
                maxWidth: _canvasSize.width,
                minHeight: _canvasSize.height,
                maxHeight: _canvasSize.height,
                alignment: Alignment.bottomCenter,
                child: Transform.translate(
                  // v6.7.1: baja el canvas `glowMargin` px (solo pintura —
                  // el layout no se toca) mientras el painter sube la caja
                  // lógica los mismos px: la llama queda CLAVADA en su
                  // sitio de siempre y el glow gana espacio real abajo.
                  offset: Offset(0, glowMargin),
                  child: CustomPaint(
                    size: _canvasSize,
                    painter: _FlamePainter(
                      t: _controller.value,
                      evolution: widget._resolvedEvolution,
                      sparks: _sparks,
                      logicalSize: layoutSize,
                      // v4.9.0: LA LLAMA GENERATIVA — la semilla ya alimentaba
                      // las chispas; ahora también firma la FORMA (altura,
                      // ondulación, esbeltez): dos usuarios jamás ven la
                      // misma llama (identidad visual propia — Clear).
                      seed: widget.seed,
                      glowMargin: glowMargin,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Palette
// ---------------------------------------------------------------------------

class _FlamePalette {
  const _FlamePalette({
    required this.core,
    required this.innerHot,
    required this.mid,
    required this.outer,
    required this.haze,
    required this.halo,
    required this.glow,
    required this.spark,
  });

  final Color core;
  final Color innerHot;
  final Color mid;
  final Color outer;
  final Color haze;
  final Color halo;
  final Color glow;
  final Color spark;

  // --- Five canonical evolution stops -------------------------------------
  static const _ember = _FlamePalette(
    core: Color(0xFFFFE9B0),
    innerHot: Color(0xFFFF9A3D),
    mid: Color(0xFFE0421B),
    outer: Color(0xFF7A1604),
    haze: Color(0x40E0421B),
    halo: Color(0x66E0421B),
    glow: Color(0x2CE0421B),
    spark: Color(0xFFFFB050),
  );

  static const _warm = _FlamePalette(
    core: Color(0xFFFFF4D6),
    innerHot: Color(0xFFFFC24A),
    mid: Color(0xFFFF6A1A),
    outer: Color(0xFF8C1A06),
    haze: Color(0x55FF6A1A),
    halo: Color(0x88FF6A1A),
    glow: Color(0x40FF6A1A),
    spark: Color(0xFFFFC860),
  );

  static final _standard = _FlamePalette(
    core: Color(0xFFFFFFFF),
    innerHot: Color(0xFFFFE27A),
    mid: FColors.flame,
    outer: Color(0xFFB21E0A),
    haze: FColors.flameSoft,
    halo: FColors.flameAt(0.6),
    glow: FColors.flameAt(0.33),
    spark: Color(0xFFFFE080),
  );

  static final _hot = _FlamePalette(
    core: Color(0xFFFFFFFF),
    innerHot: Color(0xFFFFF1B0),
    mid: FColors.ember,
    outer: Color(0xFFE0421B),
    haze: FColors.emberAt(0.47),
    halo: FColors.emberAt(0.67),
    glow: FColors.emberAt(0.4),
    spark: Color(0xFFFFF0A0),
  );

  static const _plasma = _FlamePalette(
    core: Color(0xFFFFFFFF),
    innerHot: Color(0xFFD6F0FF),
    mid: Color(0xFF7AC8FF),
    outer: Color(0xFF2E6BFF),
    haze: Color(0x777AC8FF),
    halo: Color(0xAA7AC8FF),
    glow: Color(0x667AC8FF),
    spark: Color(0xFFDCEEFF),
  );

  static final _stops = <_FlamePalette>[
    _ember,
    _warm,
    _standard,
    _hot,
    _plasma,
  ];

  factory _FlamePalette.at(double evolution) {
    // Original: lerp lineal entre 5 stops (como lo hizo la IA artista).
    // evolution 0.0→EMBER, 0.25→WARM, 0.5→STANDARD, 0.75→HOT, 1.0→PLASMA.
    final e = evolution.clamp(0.0, 1.0);
    final scaled = e * (_stops.length - 1);
    final i = scaled.floor().clamp(0, _stops.length - 2);
    final t = scaled - i;
    return _stops[i]._lerp(_stops[i + 1], t);
  }

  _FlamePalette _lerp(_FlamePalette other, double t) {
    return _FlamePalette(
      core: Color.lerp(core, other.core, t)!,
      innerHot: Color.lerp(innerHot, other.innerHot, t)!,
      mid: Color.lerp(mid, other.mid, t)!,
      outer: Color.lerp(outer, other.outer, t)!,
      haze: Color.lerp(haze, other.haze, t)!,
      halo: Color.lerp(halo, other.halo, t)!,
      glow: Color.lerp(glow, other.glow, t)!,
      spark: Color.lerp(spark, other.spark, t)!,
    );
  }

  /// Apply a "vitality" transformation to a color:
  ///   - desaturate toward gray when vitality is low (apagada)
  ///   - boost saturation and brightness when vitality is high (viva)
  /// Apagada: saturation ×0.35, lightness ×0.65.
  /// Viva:    saturation ×1.15, lightness ×1.08.
  _FlamePalette withVitality(double vitality) {
    final satMul = 0.35 + 0.80 * vitality;
    final lightMul = 0.65 + 0.43 * vitality;

    Color mod(Color c) {
      final hsl = HSLColor.fromColor(c);
      return hsl
          .withSaturation((hsl.saturation * satMul).clamp(0.0, 1.0))
          .withLightness((hsl.lightness * lightMul).clamp(0.0, 1.0))
          .toColor();
    }

    Color modAlpha(Color c) {
      final hsl = HSLColor.fromColor(c);
      return hsl
          .withSaturation((hsl.saturation * satMul).clamp(0.0, 1.0))
          .withLightness((hsl.lightness * lightMul).clamp(0.0, 1.0))
          .withAlpha(c.a * (0.5 + 0.5 * vitality))
          .toColor();
    }

    return _FlamePalette(
      core: mod(core),
      innerHot: mod(innerHot),
      mid: mod(mid),
      outer: mod(outer),
      haze: modAlpha(haze),
      halo: modAlpha(halo),
      glow: modAlpha(glow),
      spark: mod(spark),
    );
  }
}

// ---------------------------------------------------------------------------
// Spark system — embers that detach from the flame edges
// ---------------------------------------------------------------------------

class _Spark {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double flickerPhase = 0;
  double r = 1;
  double life = 0;
  double maxLife = 1;
  Color color = const Color(0xFFFFD24A);
}

class _SparkSystem {
  _SparkSystem({required this.seed, required this.maxCount});

  final int seed;
  final int maxCount;
  final List<_Spark> _sparks = <_Spark>[];
  late final math.Random _rng = math.Random(seed);

  void spawn({
    required double x,
    required double y,
    required Color color,
    required double baseHeight,
    required double baseWidth,
  }) {
    if (_sparks.length >= maxCount) {
      _sparks.sort((a, b) => a.life.compareTo(b.life));
      _sparks.removeAt(0);
    }
    final s = _Spark();
    s.x = x;
    s.y = y;
    s.vy = -(baseHeight * (0.12 + _rng.nextDouble() * 0.14));
    final dir = x.sign == 0
        ? (_rng.nextDouble() < 0.5 ? -1.0 : 1.0)
        : x.sign.toDouble();
    s.vx = dir * baseWidth * (0.015 + _rng.nextDouble() * 0.04);
    s.flickerPhase = _rng.nextDouble() * math.pi * 2;
    s.r = baseWidth * (0.008 + _rng.nextDouble() * 0.014);
    s.life = 1.0;
    s.maxLife = 1.6 + _rng.nextDouble() * 1.4;
    s.color = color;
    _sparks.add(s);
  }

  void tick(double dt) {
    for (final s in _sparks) {
      s.life -= dt / s.maxLife;
      if (s.life <= 0) continue;
      s.y += s.vy * dt;
      final turb = 1.0 + (-s.vy / 40).clamp(0.0, 2.5);
      s.x += s.vx * dt * turb;
      s.vy *= (1.0 - dt * 0.18);
    }
    _sparks.removeWhere((s) => s.life <= 0);
  }

  int get aliveCount => _sparks.length;
  List<_Spark> get sparks => _sparks;
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _FlamePainter extends CustomPainter {
  _FlamePainter({
    required this.t,
    required this.evolution,
    required this.sparks,
    required this.logicalSize,
    required this.seed,
    required this.glowMargin,
  });

  final double t;
  final double evolution;
  final _SparkSystem sparks;

  /// v6.7.1 «EL RESPLANDOR» — px de aire extra bajo la caja lógica
  /// (ver _FireIndicatorState._glowBottomMarginFor). El painter sube
  /// la caja lógica este margen dentro del canvas; el widget baja el
  /// canvas lo mismo — la llama no se mueve, el glow respira.
  final double glowMargin;

  /// v4.9.0 — semilla generativa: firma la FORMA de la llama (altura,
  /// esbeltez, energía del vaivén). Determinista: la misma semilla
  /// pinta la misma llama en el Home, en las ceremonias y en la liga.
  final int seed;

  /// The visible footprint the caller expects (e.g. 130×182 after scale).
  /// The painter uses this for all scaling calculations so the flame
  /// looks identical to the non-oversized version. The actual canvas
  /// surface is 500×500; the painter translates the coordinate system
  /// so the flame is positioned correctly inside that larger surface.
  final Size logicalSize;

  static final math.Random _spawnRng = math.Random(7331);

  @override
  void paint(Canvas canvas, Size size) {
    // ---------------------------------------------------------------------
    // OVERSIZED CANVAS + OFFSET
    // ---------------------------------------------------------------------
    // `size` here is the actual canvas surface (500×500). We translate
    // the coordinate system so the flame is positioned with:
    //   - Its base at 82% of the LOGICAL height (the visible footprint)
    //   - Horizontally centered in the LOGICAL width
    //   - And the logical box itself sits at the bottom-center of the
    //     500×500 canvas (matching the OverflowBox alignment).
    //
    // Translate math:
    //   - offsetX = (canvasWidth - logicalWidth) / 2
    //     → centers the logical box horizontally in the 500px canvas
    //   - offsetY = canvasHeight - logicalHeight
    //     → places the logical box at the bottom of the 500px canvas
    //       (matches `alignment: Alignment.bottomCenter` in OverflowBox)
    //
    // After this translate, all subsequent drawing uses the LOGICAL
    // coordinate system — the flame formulas don't need to change.
    final offsetX = (size.width - logicalSize.width) / 2;
    // v6.7.1: la caja lógica sube `glowMargin` px dentro del canvas —
    // el Transform.translate del widget devuelve el canvas a su sitio:
    // la llama, clavada; el glow, con aire de sobra por debajo.
    final offsetY = size.height - logicalSize.height - glowMargin;
    canvas.save();
    canvas.translate(offsetX, offsetY);

    // From here on, we paint in the LOGICAL coordinate system. The
    // `size` variable still refers to the canvas (500×500), so we use
    // `logicalSize` for all flame-scaling math.
    final logical = logicalSize;

    // --- Vitality ------------------------------------------------------
    double smoothstep(double edge0, double edge1, double x) {
      final tt = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
      return tt * tt * (3 - 2 * tt);
    }

    final vitality = smoothstep(0.05, 0.95, evolution);
    final palette = _FlamePalette.at(evolution).withVitality(vitality);

    // --- Proportional scaling (tight range, aspect-ratio-locked) ------
    // Range: 28% → 72% of logical height. Width derived from height for
    // a constant tall-and-narrow aspect ratio (1.6 — reads as flame).
    //
    // v4.9.0 — LA LLAMA GENERATIVA: la semilla modula la silueta dentro
    // de un corset ESTRECHO (±8 % alto, ±10 % esbeltez, ±20 % vaivén):
    // dos llamas se distinguen al mirarlas JUNTAS, pero ninguna rompe
    // el canon estético del producto (la identidad no es caos).
    final pSeed = seed.abs();
    final seedH = 0.92 + ((pSeed % 17) / 17.0) * 0.16; // 0,92–1,08
    final seedSlim = 0.90 + ((pSeed ~/ 17) % 13) / 13.0 * 0.20; // 0,90–1,10
    final seedMotion = 0.80 + ((pSeed ~/ 29) % 11) / 11.0 * 0.40; // 0,80–1,20

    final heightFactor = (0.28 + 0.44 * vitality) * seedH;
    final baseHeight = logical.height * heightFactor;
    final baseWidth = baseHeight / (1.6 * seedSlim);

    final cx = logical.width / 2;
    final baseY = logical.height * 0.82;

    // --- Motion energy scales with vitality ---------------------------
    final motionSpeed = (0.6 + 0.7 * vitality) * seedMotion;
    final motionAmp = (0.7 + 0.5 * vitality) * seedMotion;
    final tMotion = t * motionSpeed;

    // --- Tick sparks ---------------------------------------------------
    const dtSeconds = 0.0166;
    sparks.tick(dtSeconds);

    // =====================================================================
    // OUTER GLOW + HAZE — painted in the LOGICAL coordinate system but
    // the glow rects extend well beyond the logical box. Because the
    // canvas is 500×500 and the logical box sits at the bottom-center,
    // there's generous space above and to the sides for the glow to
    // fade to zero alpha before hitting any canvas edge.
    // =====================================================================

    // --- Layer 0: outer glow (far bloom) -------------------------------
    // The glow rect extends ~2× the canvas dimension (logical + margin)
    // in each direction. Since we're translated into the logical coord
    // system, the glow rect can extend to negative coordinates and
    // beyond logical.width/height — that's fine, the actual canvas is
    // 500×500 and the glow fits comfortably.
    final glowCenter = Offset(cx, baseY - baseHeight * 0.40);
    // v6.5.0 (EL FUEGO, UNA LUZ · SIN CORTE BAJO LA LLAMA): el glow
    // debe morir en alfa 0.0 ANTES de tocar el borde inferior del
    // canvas. El translate coloca el borde lógico del widget EXACTO
    // en el borde del canvas (cero margen inferior): con el radio
    // antiguo (2× la dimensión máxima) el degradado llegaba CORTADO
    // a ese borde — un escalón ámbar horizontal bajo la llama, en
    // pleno negro OLED, sin nada que lo justificara (el «segundo
    // glow» que el Director vio en la esquina). La distancia del
    // centro del
    // glow al borde inferior es 0.18×H + 0.40×h: el radio se limita
    // a 1.9× esa distancia (5% de margen de seguridad) para que el
    // fade a 0.5R SIEMPRE caiga dentro del canvas. El glow se vuelve
    // íntimo (abraza la llama) en vez de sangrar hasta el corte.
    // v6.7.1 «EL RESPLANDOR»: el margen inferior se suma a la distancia
    // de fade — el glow vuelve a ser GRANDE (el resplandor que el
    // Director recordaba: en la home pasa de ~57 px visibles a ~162)
    // con la MISMA garantía de v6.5.0: alfa 0,0 dentro del canvas,
    // jamás un escalón ámbar bajo la llama.
    final glowFadeDist =
        0.18 * logical.height + 0.40 * baseHeight + glowMargin;
    final glowRadius = math.min(
      math.max(logical.width, logical.height) * 2.0,
      glowFadeDist * 1.9,
    );
    final glowRect = Rect.fromCenter(
      center: glowCenter,
      width: glowRadius * 2,
      height: glowRadius * 2,
    );
    // v1.4.8 / DDP v6.8.4 — OPTIMIZACIÓN DE RENDIMIENTO (fuego 60fps):
    // El pintor anterior aplicaba MaskFilter.blur a DOS rects gigantes
    // (glow 1020×1020 y haze 765×765), 3 halos y 12 chispas EN CADA
    // FRAME → el fuego iba a pocos fps («se sentía como un gif»).
    // Los gradientes radiales YA se desvanecen a alpha 0 por sí solos:
    // el blur era visualmente redundante. Se elimina de las capas
    // grandes (glow/haze/halo/spot/chispas) y se conservan SOLO en los
    // cuerpos de las lenguas (paths pequeños, σ≤3 — el look suave que
    // firma a la llama). Además, las lenguas laterales ya no usan
    // saveLayer: su alpha se multiplica dentro del gradiente.
    final glowAlpha = palette.glow.a;
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.5, // gradient reaches 0.0 alpha at 0.5R of the rect
        colors: [
          palette.glow,
          palette.glow.withValues(alpha: glowAlpha * 0.5),
          palette.glow.withValues(alpha: glowAlpha * 0.2),
          palette.glow.withValues(alpha: glowAlpha * 0.07),
          palette.glow.withValues(alpha: glowAlpha * 0.02),
          palette.glow.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.10, 0.20, 0.30, 0.38, 0.5],
      ).createShader(glowRect);
    canvas.drawRect(glowRect, glowPaint);

    // --- Layer 1: background haze (soft flame behind, for depth) ------
    final hazeCenter = Offset(cx, baseY - baseHeight * 0.35);
    // v6.5.0 (SIN CORTE): mismo tope para la bruma — fade completo
    // dentro del canvas, jamás un escalón bajo la llama. v6.7.1: con
    // el margen inferior de EL RESPLANDOR, la bruma también crece.
    final hazeFadeDist =
        0.18 * logical.height + 0.35 * baseHeight + glowMargin;
    final hazeRadius = math.min(
      math.max(logical.width, logical.height) * 1.5,
      hazeFadeDist * 1.9,
    );
    final hazeRect = Rect.fromCenter(
      center: hazeCenter,
      width: hazeRadius * 2,
      height: hazeRadius * 2,
    );
    final hazeAlpha = palette.haze.a;
    final hazePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(0.0, 0.4),
        radius: 0.5,
        colors: [
          palette.haze,
          palette.haze.withValues(alpha: hazeAlpha * 0.5),
          palette.haze.withValues(alpha: hazeAlpha * 0.2),
          palette.haze.withValues(alpha: hazeAlpha * 0.07),
          palette.haze.withValues(alpha: hazeAlpha * 0.02),
          palette.haze.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.13, 0.26, 0.36, 0.42, 0.5],
      ).createShader(hazeRect);
    canvas.drawRect(hazeRect, hazePaint);

    // --- Flame color sampler at normalized height u ∈ [0, 1] ----------
    Color flameColorAt(double u) {
      final c = u.clamp(0.0, 1.0);
      if (c < 0.25) {
        return Color.lerp(palette.core, palette.innerHot, c / 0.25)!;
      } else if (c < 0.6) {
        return Color.lerp(palette.innerHot, palette.mid, (c - 0.25) / 0.35)!;
      } else {
        return Color.lerp(palette.mid, palette.outer, (c - 0.6) / 0.4)!;
      }
    }

    // --- Flame path generator (fractal-noise edges + rounded bottom) --
    Path buildFlame({
      required double centerX,
      required double widthFactor,
      required double heightFactor,
      required double phaseOffset,
      required double leanX,
      required double amplitudeBase,
    }) {
      final w = baseWidth * widthFactor;
      final h = baseHeight * heightFactor;
      final tipX = centerX + leanX;
      final tipY = baseY - h;

      const stations = 12;
      final left = <Offset>[];
      final right = <Offset>[];

      for (var i = 0; i < stations; i++) {
        final u = i / (stations - 1);
        final belly = 1.0 + 0.15 * math.sin(u * math.pi);
        var envelope = math.pow(1 - u, 1.4) * belly;
        if (u > 0.92) {
          envelope *= (1 - u) / 0.08;
        }
        final halfWidth = w * 0.5 * envelope;

        // Fractal noise: sum of sines at 1×/2×/4×/8× frequencies.
        final amp = amplitudeBase * motionAmp;
        final noiseAmp = amp * (0.3 + 0.7 * u);
        final phase = tMotion * math.pi * 2 + phaseOffset;
        final noiseL = (math.sin(phase + u * 6.0) * 0.5 +
                math.sin(phase * 2.1 + u * 13.0) * 0.28 +
                math.sin(phase * 4.3 + u * 27.0) * 0.14 +
                math.sin(phase * 8.7 + u * 53.0) * 0.07) *
            noiseAmp;
        final noiseR = (math.sin(phase + 1.7 + u * 6.0) * 0.5 +
                math.sin(phase * 2.1 + 1.7 + u * 13.0) * 0.28 +
                math.sin(phase * 4.3 + 1.7 + u * 27.0) * 0.14 +
                math.sin(phase * 8.7 + 1.7 + u * 53.0) * 0.07) *
            noiseAmp;

        final leanAtU = (tipX - centerX) * u * u;
        final xCenter = centerX + leanAtU;

        final yWobble = math.sin(tMotion * math.pi * 2 + u * 3.1 + phaseOffset) * h * 0.015;
        final y = baseY - u * h + yWobble;

        left.add(Offset(xCenter - halfWidth + noiseL, y));
        right.add(Offset(xCenter + halfWidth + noiseR, y));
      }

      final path = Path();
      path.moveTo(left[0].dx, left[0].dy);
      for (var i = 0; i < stations - 1; i++) {
        final p0 = left[i];
        final p1 = left[i + 1];
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
      // Sharp tip.
      final tipFlickerX =
          math.sin(tMotion * math.pi * 2 + phaseOffset + 1.4) * amplitudeBase * 0.5 * motionAmp;
      path.quadraticBezierTo(
        left[stations - 1].dx,
        left[stations - 1].dy,
        tipX + tipFlickerX,
        tipY,
      );
      for (var i = stations - 1; i >= 1; i--) {
        final p0 = right[i];
        final p1 = right[i - 1];
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
      // --- ROUNDED BOTTOM (emoji-style) -------------------------------
      // Cubic-bezier semicircle from right[0] to left[0]. The curve IS
      // the base of the flame — like the 🔥 emoji.
      final halfWidth0 = (right[0].dx - left[0].dx).abs() / 2;
      final bottomDepth = halfWidth0 * 0.7;
      path.cubicTo(
        right[0].dx,
        right[0].dy + bottomDepth,
        left[0].dx,
        left[0].dy + bottomDepth,
        left[0].dx,
        left[0].dy,
      );
      path.close();
      return path;
    }

    // --- Three flame tongues -------------------------------------------
    // MORPHOLOGY varies with vitality: at low ev, only the central
    // tongue is visible (alpha 1.0) and the laterals are nearly
    // invisible (alpha 0.1). At high ev, all three are full.
    final lateralAlpha = 0.10 + 0.90 * vitality;
    final leanScale = 0.5 + 0.5 * vitality;

    final centerPath = buildFlame(
      centerX: cx,
      widthFactor: 0.85,
      heightFactor: 1.0,
      phaseOffset: 0.0,
      leanX: 0.0,
      amplitudeBase: baseWidth * 0.10,
    );
    final leftPath = buildFlame(
      centerX: cx - baseWidth * 0.20 * leanScale,
      widthFactor: 0.55,
      heightFactor: 0.72,
      phaseOffset: 1.1,
      leanX: -baseWidth * 0.20 * leanScale,
      amplitudeBase: baseWidth * 0.08,
    );
    final rightPath = buildFlame(
      centerX: cx + baseWidth * 0.20 * leanScale,
      widthFactor: 0.55,
      heightFactor: 0.68,
      phaseOffset: 2.3,
      leanX: baseWidth * 0.22 * leanScale,
      amplitudeBase: baseWidth * 0.08,
    );

    // --- Layer 2: halos (under the tongues) ----------------------------
    void paintHalo(Path path, double alphaMul) {
      if (alphaMul < 0.02) return;
      final bounds = path.getBounds();
      final haloCenter = bounds.center;
      final haloR = math.max(bounds.width, bounds.height) * 1.5;
      final haloRect = Rect.fromCenter(
        center: haloCenter,
        width: haloR * 2,
        height: haloR * 2,
      );
      final haloA = palette.halo.a * alphaMul;
      final haloPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.5,
          colors: [
            palette.halo.withValues(alpha: haloA),
            palette.halo.withValues(alpha: haloA * 0.5),
            palette.halo.withValues(alpha: haloA * 0.2),
            palette.halo.withValues(alpha: haloA * 0.07),
            palette.halo.withValues(alpha: haloA * 0.02),
            palette.halo.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.13, 0.26, 0.36, 0.42, 0.5],
        ).createShader(haloRect);
      canvas.drawRect(haloRect, haloPaint);
    }

    paintHalo(centerPath, 1.0);
    paintHalo(leftPath, lateralAlpha);
    paintHalo(rightPath, lateralAlpha);

    // --- Layer 3: tongue bodies ----------------------------------------
    // v6.8.5 — NITIDEZ (el Director: «el fuego no puede ser más nítido?
    // lo veo borroso, tanto en la homescreen como en el onboarding»).
    // Antes cada lengua se pintaba UNA sola vez con MaskFilter.blur
    // σ≈3 sobre TODO el cuerpo → el contorno entero quedaba blando.
    // Ahora son DOS pasadas: AURA suave (σ original, la firma pintada
    // a mano) + CUERPO crocante (σ 0.7 ≈ antialias puro) encima → el
    // silueteo se lee nítido en OLED y el halo suave sobrevive
    // alrededor. Cero saveLayer: misma algebra de alpha que antes.
    void paintTongue(Path path, LinearGradient gradient, double blur, double alphaMul) {
      if (alphaMul < 0.02) return;
      final rect = path.getBounds();
      LinearGradient g = gradient;
      if (alphaMul < 0.99) {
        g = LinearGradient(
          begin: gradient.begin,
          end: gradient.end,
          colors: gradient.colors
              .map((c) => c.withValues(alpha: c.a * alphaMul))
              .toList(),
          stops: gradient.stops,
        );
      }
      // Pasada 1 — AURA (σ de firma ≈3): halo suave que sobresale del
      // contorno y funde la llama con su glow.
      final auraPaint = Paint()
        ..shader = g.createShader(rect)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      canvas.drawPath(path, auraPaint);
      // Pasada 2 — CUERPO crocante (σ 0.7): el borde silueteado que el
      // ojo lee como «nítido».
      final bodyPaint = Paint()
        ..shader = g.createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7);
      canvas.drawPath(path, bodyPaint);
    }

    // Left lateral
    paintTongue(
      leftPath,
      LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          palette.mid,
          palette.innerHot,
          palette.outer.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ),
      3.0,
      lateralAlpha,
    );
    // Right lateral
    paintTongue(
      rightPath,
      LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          palette.mid,
          palette.innerHot,
          palette.outer.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ),
      3.0,
      lateralAlpha,
    );
    // Central (brightest, on top) — top del gradiente algo más alto
    // (v6.8.5: la llama pierde menos definición en la punta).
    paintTongue(
      centerPath,
      LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          palette.outer,
          palette.mid,
          palette.innerHot,
          palette.innerHot.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.42, 0.85, 1.0],
      ),
      2.5,
      1.0,
    );

    // --- Layer 4: inner translucent core (central tongue) --------------
    final corePath = buildFlame(
      centerX: cx,
      widthFactor: 0.32,
      heightFactor: 0.62,
      phaseOffset: 0.4,
      leanX: 0.0,
      amplitudeBase: baseWidth * 0.04,
    );
    final coreRect = corePath.getBounds();
    final corePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.7),
        radius: 1.0,
        colors: [
          palette.core,
          palette.innerHot.withValues(alpha: 0.85),
          palette.innerHot.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(coreRect)
      // v6.8.5: σ 1.5 → 1.0 — núcleo algo más definido.
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0);
    canvas.drawPath(corePath, corePaint);

    // --- Layer 5: ignition spot at the base ----------------------------
    final spotRect = Rect.fromCenter(
      center: Offset(cx, baseY - baseHeight * 0.02),
      width: baseWidth * 0.5,
      height: baseHeight * 0.08,
    );
    final spotPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.5,
        colors: [
          palette.core,
          palette.innerHot.withValues(alpha: 0.6),
          palette.innerHot.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(spotRect);
    canvas.drawOval(spotRect, spotPaint);

    // --- DETACH SPARKS FROM FLAME EDGES --------------------------------
    final spawnRate = 3.0 + 21.0 * vitality; // sparks/sec
    final spawnProb = spawnRate * dtSeconds;
    if (sparks.aliveCount < sparks.maxCount &&
        _spawnRng.nextDouble() < spawnProb) {
      final roll = _spawnRng.nextDouble();
      late final double widthFactorLocal;
      late final double heightFactorLocal;
      late final double leanXLocal;
      if (roll < 0.6) {
        widthFactorLocal = 0.85;
        heightFactorLocal = 1.0;
        leanXLocal = 0.0;
      } else if (roll < 0.8) {
        widthFactorLocal = 0.55;
        heightFactorLocal = 0.72;
        leanXLocal = -baseWidth * 0.20 * leanScale;
      } else {
        widthFactorLocal = 0.55;
        heightFactorLocal = 0.68;
        leanXLocal = baseWidth * 0.22 * leanScale;
      }
      final u = 0.15 + _spawnRng.nextDouble() * 0.80;
      final side = _spawnRng.nextDouble() < 0.5 ? -1.0 : 1.0;
      final leanAtU = leanXLocal * u * u;
      final centerXAtU = cx + leanAtU;
      final belly = 1.0 + 0.15 * math.sin(u * math.pi);
      final envelope = math.pow(1 - u, 1.4) * belly * (u > 0.92 ? (1 - u) / 0.08 : 1.0);
      final halfWidth = baseWidth * widthFactorLocal * 0.5 * envelope;
      final detachX = centerXAtU + side * halfWidth;
      final detachY = baseY - u * baseHeight * heightFactorLocal;
      sparks.spawn(
        x: detachX,
        y: detachY,
        color: flameColorAt(u),
        baseHeight: baseHeight,
        baseWidth: baseWidth,
      );
    }

    // --- DRAW SPARKS ---------------------------------------------------
    final sparkAlphaMul = 0.45 + 0.55 * vitality;
    final sparkSizeMul = 0.7 + 0.5 * vitality;
    for (final s in sparks.sparks) {
      if (s.life <= 0) continue;
      final flicker = 0.55 + 0.45 * math.sin(t * math.pi * 2 * 7 + s.flickerPhase);
      final lifeFade = (s.life < 0.1)
          ? s.life / 0.1
          : (s.life > 0.75 ? (1.0 - s.life) / 0.25 : 1.0);
      final alpha = flicker * lifeFade * 0.9 * sparkAlphaMul;
      final r = s.r * sparkSizeMul;
      final sparkRect = Rect.fromCenter(
        center: Offset(s.x, s.y),
        width: r * 4,
        height: r * 4,
      );
      final sparkPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.5,
          colors: [
            s.color.withValues(alpha: alpha),
            s.color.withValues(alpha: alpha * 0.4),
            s.color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.4, 1.0],
        ).createShader(sparkRect);
      canvas.drawOval(sparkRect, sparkPaint);
    }

    // Restore the canvas translate.
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FlamePainter old) =>
      t != old.t ||
      evolution != old.evolution ||
      seed != old.seed ||
      logicalSize != old.logicalSize ||
      glowMargin != old.glowMargin;
}
