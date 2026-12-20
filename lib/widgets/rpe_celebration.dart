// lib/widgets/rpe_celebration.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v4.7.0 — LA CELEBRACIÓN VARIABLE (capa visual del MOTOR RPE).
//
// LA TEORÍA HECHA IMAGEN (canon §13 + Schultz RPE):
//   El +4 de resistir SIEMPRE viaja al fuego — mismo vuelo, misma
//   economía. Lo que cambia es el TEATRO del viaje:
//
//   BASE     (49,9%)  — el gesto discreto de cada día: chip ámbar,
//                       vuelo limpio, onda de luz pequeña. Sin letra.
//                       La contención ES el diseño: si el 50% de las
//                       veces fuera ruidoso, el ruido dejaría de
//                       significar y todo se habituaria.
//   MEDIO    (40,0%)  — la brasa despierta: brote ámbar al partir,
//                       kicker «BRASA VIVA», estela más densa.
//   ALTO     (10,0%)  — el destello blanco ×2: el chip se vuelve
//                       BLANCO (color de llama máxima), onda de
//                       choque doble, 2 pulsos hápticos.
//   LEYENDA  (0,1%)   — EL JACKPOT: lluvia dorada, velo oscuro,
//                       «FUEGO LEYENDA» en Bebas dorado, 3 pulsos.
//                       Uno entre mil resistencias. El día que sale
//                       se recuerda para siempre (regla pico-final).
//
// EL JITTER ES TEATRO: entre la vuelta al home y el estallido pasan
// 80-240 ms de nada. Esa pausa incierta es la rampa de dopamina
// (fase «wanting» de Berridge): el fuego parece DECIDIR cuándo
// celebrar. Un premio instantáneo es un botón; un premio con pausa
// es un ser vivo.
//
// LENGUAJE VISUAL: mismo ADN que el vuelo del +5 de la ceremonia
// (ddp_bonus_flight): chip Bebas → Bézier cuadrática →TourTargets.
// fireNumber → onda de LUZ al impacto. La celebración diaria y la
// ceremonia única hablan el mismo idioma — continuidad de marca.
//
// NUNCA bloquea la pantalla (IgnorePointer): es un fantasma sobre
// el home. El launcher sigue siendo usable durante el espectáculo.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/onboarding/tour_targets.dart';
import '../services/haptic_service.dart';
import '../services/rpe_service.dart';
import '../theme/fuego_tokens.dart';

/// Oro del tier LEYENDA. v6.6.0 (LA BRASA · ORO ÚNICO): antes un
/// FFD866 «exclusivo» — indistinguible del FColors.gold diario
/// (7/255 en verde) y con un comentario que ya no era verdad: el
/// oro de rango VIVE en liga/forja. Un solo oro en la casa; la
/// exclusividad de LEYENDA la da el momento, no el hex.
final _kGold = FColors.gold;

class RpeCelebrationOverlay extends StatefulWidget {
  const RpeCelebrationOverlay({
    super.key,
    required this.outcome,
    required this.onDone,
  });

  final RpeOutcome outcome;
  final VoidCallback onDone;

  @override
  State<RpeCelebrationOverlay> createState() =>
      _RpeCelebrationOverlayState();
}

class _RpeCelebrationOverlayState extends State<RpeCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final int _delayMs;
  late final int _burstMs;
  late final int _flightMs;
  late final int _impactMs;
  static const _fadeMs = 200;

  late final int _totalMs;
  late final AnimationController _master;

  Offset? _numberCenter;
  late Offset _burstCenter;

  // Estela de brasas del vuelo (misma técnica del +5 ceremonial).
  final List<_Ember> _embers = [];
  final math.Random _emberRng = math.Random(7);
  double _lastSpawnT = -1;

  // Lluvia dorada del LEYENDA (nace una vez, determinista).
  List<_GoldDrop>? _goldRain;

  bool _hapticFired = false;

  // ── Hooks de test ──
  @visibleForTesting
  double get debugMasterValue => _master.value;
  @visibleForTesting
  bool get debugMeasured => _numberCenter != null;

  @override
  void initState() {
    super.initState();
    final d = widget.outcome.tier.durationMs;
    _delayMs = widget.outcome.delayMs;
    _burstMs = (d * 0.25).round();
    _flightMs = (d * 0.45).round();
    _impactMs = (d * 0.30).round();
    _totalMs = _delayMs + d + _fadeMs;

    _master = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _totalMs),
    );

    _master.addListener(_onTick);
    _master.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onDone();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measure();
      _master.forward();
    });
  }

  void _measure() {
    final size = MediaQuery.sizeOf(context);
    // Centro-bajo de partida (misma cuna que el +5 ceremonial).
    _burstCenter = Offset(size.width / 2, size.height * 0.62);
    // v15.8 «EL BLANCO VIVO»: el DÍGITO es el blanco exacto (el bloque
    // «45/100» entero caía a la derecha del número — la vieja queja del
    // Director). Fallback al bloque si el dígito aún no existe.
    final numCtx = TourTargets.fireDigit.currentContext ??
        TourTargets.fireNumber.currentContext;
    // v17.8.0 · CAST SEGURO (auditoría adversarial nº8 · mandato §8):
    // `as RenderBox?` SOBRE un RenderObject que no es caja (el
    // desmonte del tour deja RenderObjects de transición) lanza
    // TypeError DENTRO del paint — pantalla roja. El `is` no lanza:
    // en el peor caso el blanco cae al fallback de siempre.
    final ro = numCtx?.findRenderObject();
    final numBox = ro is RenderBox ? ro : null;
    if (numBox != null && numBox.attached && numBox.size.width > 0) {
      final tl = numBox.localToGlobal(Offset.zero);
      _numberCenter = Offset(
        tl.dx + numBox.size.width / 2,
        tl.dy + numBox.size.height / 2,
      );
    } else {
      _numberCenter ??= Offset(size.width - 78, 86 + 95);
    }
  }

  /// Reloj del espectáculo: háptica en el ESTALLIDO (no antes —
  /// el jitter también calla al tacto) y estela durante el vuelo.
  void _onTick() {
    final t = _master.value * _totalMs;

    // Háptica de estallido: UNA vez, al terminar el jitter.
    if (!_hapticFired && t >= _delayMs) {
      _hapticFired = true;
      _fireHaptic();
    }

    // Estela: solo durante el vuelo.
    if (t >= _delayMs + _burstMs && t < _delayMs + _burstMs + _flightMs) {
      final flightT =
          (t - _delayMs - _burstMs) / _flightMs.clamp(1, _flightMs);
      if (_lastSpawnT < 0 || flightT - _lastSpawnT > 0.07) {
        _lastSpawnT = flightT;
        _spawnEmber(flightT);
      }
    }
    // v15.8 «EL BLANCO VIVO»: re-medición en cada frame — el destino
    // converge siempre al dígito real aunque el layout respire.
    _measure();
    setState(() {}); // el painter lee el progreso
  }

  Future<void> _fireHaptic() async {
    final p = widget.outcome.tier.hapticPattern;
    if (p != null) {
      await HapticService.pattern(p);
    } else {
      await HapticService.impact();
    }
  }

  void _spawnEmber(double flightT) {
    final pos = _flightPos(flightT);
    final tier = widget.outcome.tier;
    _embers.add(_Ember(
      pos: pos,
      vx: (_emberRng.nextDouble() - 0.5) * 26,
      vy: -14 - _emberRng.nextDouble() * 22,
      life: 1,
      size: (tier == RpeTier.leyenda ? 2.6 : 1.8) +
          _emberRng.nextDouble() * 1.6,
      color: tier == RpeTier.leyenda
          ? _kGold
          : (tier == RpeTier.alto
              ? Colors.white
              : FColors.ember),
    ));
    if (_embers.length > 26) _embers.removeRange(0, _embers.length - 26);
  }

  /// Bézier cuadrática: cuna → control (arco hacia arriba) → fuego.
  Offset _flightPos(double t) {
    final target = _numberCenter!;
    final ctrl = Offset(
      _burstCenter.dx + (target.dx - _burstCenter.dx) * 0.25,
      _burstCenter.dy - 110,
    );
    final u = 1 - t;
    return Offset(
      u * u * _burstCenter.dx + 2 * u * t * ctrl.dx + t * t * target.dx,
      u * u * _burstCenter.dy + 2 * u * t * ctrl.dy + t * t * target.dy,
    );
  }

  @override
  void dispose() {
    _master.removeListener(_onTick);
    _master.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tier = widget.outcome.tier;
    // v15.8 · PERF: boundary de pintura — el painter fullscreen de la
    // celebración se aísla del resto del árbol (como wall_resist y
    // ddp_bonus ya hacen; este se había quedado sin él).
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
        animation: _master,
        builder: (context, _) {
          final tMs = _master.value * _totalMs;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Velo oscuro: SOLO el LEYENDA oscurece el mundo
              // (el jackpot se merece un escenario propio).
              if (tier == RpeTier.leyenda)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _VeilPainter(
                      progress: _veilProgress(tMs),
                    ),
                  ),
                ),

              // Lluvia dorada del LEYENDA.
              if (tier == RpeTier.leyenda)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _GoldRainPainter(
                      drops: _goldRainOf(),
                      progress: _master.value,
                    ),
                  ),
                ),

              // Destello blanco ×2 del ALTO.
              if (tier == RpeTier.alto)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WhiteFlashPainter(
                      progress: _burstProgress(tMs),
                    ),
                  ),
                ),

              // Ondas + estela + chip + texto.
              Positioned.fill(
                child: CustomPaint(
                  foregroundPainter: _RpePainter(
                    burstProgress: _burstProgress(tMs),
                    flightProgress: _flightProgress(tMs),
                    impactProgress: _impactProgress(tMs),
                    fadeProgress: _fadeProgress(tMs),
                    burstCenter: _burstCenter,
                    flightPos: _flightProgress(tMs) >= 0
                        ? _flightPos(
                            _flightProgress(tMs).clamp(0.0, 1.0))
                        : _burstCenter,
                    embers: _embers,
                    tier: tier,
                    amount: widget.outcome.amount,
                  ),
                  child: _buildTexts(tMs),
                ),
              ),
            ],
          );
        },
        ),
      ),
    );
  }

  double _phaseP(double tMs, int startMs, int lenMs) {
    if (lenMs <= 0) return 1;
    return ((tMs - startMs) / lenMs).clamp(0.0, 1.0);
  }

  double _burstProgress(double tMs) => _phaseP(tMs, _delayMs, _burstMs);
  double _flightProgress(double tMs) =>
      _phaseP(tMs, _delayMs + _burstMs, _flightMs);
  double _impactProgress(double tMs) =>
      _phaseP(tMs, _delayMs + _burstMs + _flightMs, _impactMs);
  double _fadeProgress(double tMs) => _phaseP(
      tMs, _delayMs + _burstMs + _flightMs + _impactMs, _fadeMs);
  double _veilProgress(double tMs) =>
      math.min(_burstProgress(tMs), 1 - _fadeProgress(tMs) * 0.4);

  /// Textos del tier (kicker + headline LEYENDA) — aparecen con el
  /// estallido y funden con el fade final.
  Widget? _buildTexts(double tMs) {
    if (tMs < _delayMs) return const SizedBox.shrink();
    final tier = widget.outcome.tier;
    final appear = Curves.easeOutCubic
        .transform(_burstProgress(tMs).clamp(0.0, 1.0));
    final vanish = 1 - _fadeProgress(tMs);
    final opacity = appear * vanish;
    if (opacity <= 0) return const SizedBox.shrink();

    if (tier == RpeTier.leyenda) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 120),
            Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: 0.94 + 0.06 * appear,
                child: Column(
                  children: [
                    Text(
                      'UNO ENTRE MIL',
                      style: TextStyle(
   fontFamily: 'Sora',
   fontSize: 10,
   fontWeight: FontWeight.w600,
   letterSpacing: 4,
   color: _kGold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'FUEGO LEYENDA',
                      style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 44,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 6,
                        color: _kGold,
                        shadows: [
                          Shadow(
                              color: FColors.goldAt(0.4), blurRadius: 26),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'El cielo te vio resistir.',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 13,
                        fontWeight: FontWeight.w300,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 0.2,
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (tier == RpeTier.alto || tier == RpeTier.medio) {
      final kicker = tier == RpeTier.alto ? 'FUEGO ALTO' : 'BRASA VIVA';
      return Align(
        alignment: Alignment(0, -0.08),
        child: Opacity(
          opacity: opacity,
          child: Text(
            kicker,
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 4,
              color: tier == RpeTier.alto
                  ? Colors.white
                  : FColors.ember,
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink(); // BASE: silencio tipográfico.
  }

  List<_GoldDrop> _goldRainOf() {
    return _goldRain ??= _buildGoldRain();
  }

  List<_GoldDrop> _buildGoldRain() {
    final rng = math.Random(21);
    final size = MediaQuery.sizeOf(context);
    return List.generate(34, (_) {
      final wobblePhase = rng.nextDouble() * math.pi * 2;
      return _GoldDrop(
        x: rng.nextDouble() * size.width,
        y0: -rng.nextDouble() * size.height,
        speed: 120 + rng.nextDouble() * 200, // px/s equivalent
        len: 8 + rng.nextDouble() * 16,
        wobblePhase: wobblePhase,
        wobbleAmp: 6 + rng.nextDouble() * 10,
        alpha: 0.35 + rng.nextDouble() * 0.5,
      );
    });
  }
}

// ── Modelos de partículas ──────────────────────────────────────────

class _Ember {
  _Ember({
    required this.pos,
    required this.vx,
    required this.vy,
    required this.life,
    required this.size,
    required this.color,
  });
  final Offset pos;
  final double vx;
  final double vy;
  double life; // 1 → 0
  final double size;
  final Color color;
}

class _GoldDrop {
  _GoldDrop({
    required this.x,
    required this.y0,
    required this.speed,
    required this.len,
    required this.wobblePhase,
    required this.wobbleAmp,
    required this.alpha,
  });
  final double x;
  final double y0;
  final double speed;
  final double len;
  final double wobblePhase;
  final double wobbleAmp;
  final double alpha;
}

// ── Painters ───────────────────────────────────────────────────────

/// Velo del LEYENDA: negro 0..0.62 — el mundo se retira un instante.
class _VeilPainter extends CustomPainter {
  _VeilPainter({required this.progress});
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.62 * progress);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_VeilPainter old) => old.progress != progress;
}

/// Destello blanco del ALTO: 2 pulsos (0→pico→valle→pico→0).
class _WhiteFlashPainter extends CustomPainter {
  _WhiteFlashPainter({required this.progress});
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    // Doble pulso: dos gaussianas centradas en 0.28 y 0.66.
    double gauss(double c, double w) =>
        math.exp(-math.pow((progress - c) / w, 2));
    final a = 0.16 * gauss(0.28, 0.16) + 0.20 * gauss(0.66, 0.16);
    if (a < 0.01) return;
    final paint = Paint()..color = Colors.white.withValues(alpha: a);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_WhiteFlashPainter old) => old.progress != progress;
}

class _GoldRainPainter extends CustomPainter {
  _GoldRainPainter({required this.drops, required this.progress});
  final List<_GoldDrop> drops;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    // La lluvia vive desde el estallido (≈delay/total) hasta el fin.
    final t = math.max(0.0, (progress - 0.05)) * 1.9; // segundos aprox
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (final d in drops) {
      final y = d.y0 + d.speed * t;
      if (y > size.height + 30) continue;
      final x = d.x + math.sin(t * 2 + d.wobblePhase) * d.wobbleAmp;
      paint.color = _kGold.withValues(alpha: d.alpha * 0.9);
      paint.strokeWidth = 1.6;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 1.2, y + d.len),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GoldRainPainter old) => old.progress != progress;
}

/// El pintor principal: brote, ondas de choque, chip +N en vuelo,
/// estela de brasas y onda de luz del impacto.
class _RpePainter extends CustomPainter {
  _RpePainter({
    required this.burstProgress,
    required this.flightProgress,
    required this.impactProgress,
    required this.fadeProgress,
    required this.burstCenter,
    required this.flightPos,
    required this.embers,
    required this.tier,
    required this.amount,
  });

  final double burstProgress;
  final double flightProgress;
  final double impactProgress;
  final double fadeProgress;
  final Offset burstCenter;
  final Offset flightPos;
  final List<_Ember> embers;
  final RpeTier tier;
  final int amount;

  Color get _chipColor => switch (tier) {
        RpeTier.base => FColors.ember,
        RpeTier.medio => FColors.ember,
        RpeTier.alto => Colors.white,
        RpeTier.leyenda => _kGold,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final vanish = 1 - fadeProgress;

    // 1) BROTE: anillo(s) expansivos desde la cuna al partir.
    if (burstProgress > 0 && burstProgress < 1) {
      final ringR = 14 + 90 * Curves.easeOutCubic.transform(burstProgress);
      final ringA = (1 - burstProgress) * vanish;
      if (ringA > 0) {
        _ring(canvas, burstCenter, ringR, ringA * 0.7, 2.2, _chipColor);
        if (tier == RpeTier.alto || tier == RpeTier.leyenda) {
          // Onda de choque doble (eco a 0.6 de fase).
          final ring2R = 14 + 90 * Curves.easeOutCubic
              .transform(math.max(0, burstProgress - 0.35));
          final ring2A =
              (1 - math.max(0, burstProgress - 0.35) / 0.65) * vanish;
          if (ring2A > 0) {
            _ring(canvas, burstCenter, ring2R, ring2A * 0.45, 1.4,
                _chipColor);
          }
        }
      }
    }

    // 2) ESTELA: brasas nacidas en vuelo, vida decreciente.
    if (embers.isNotEmpty) {
      final paint = Paint()..style = PaintingStyle.fill;
      for (final e in embers) {
        e.life -= 0.035; // decae por frame de animación
        if (e.life <= 0) continue;
        final pos = Offset(
          e.pos.dx + e.vx * (1 - e.life) * 2.2,
          e.pos.dy + e.vy * (1 - e.life) * 2.2,
        );
        paint.color = e.color.withValues(alpha: e.life * 0.85 * vanish);
        canvas.drawCircle(pos, e.size * e.life, paint);
      }
    }

    // 3) CHIP «+N»: nace en el brote (easeOutBack) y vuela.
    if (flightProgress >= 0 && vanish > 0) {
      final chipT = Curves.easeInOutCubic
          .transform(flightProgress.clamp(0.0, 1.0));
      final pos = Offset.lerp(burstCenter, flightPos, chipT)!;
      final pop = burstProgress < 1
          ? Curves.easeOutBack.transform(burstProgress)
          : 1.0;
      final scale = (tier == RpeTier.leyenda ? 1.35 : 1.0) *
          pop *
          (1 - 0.25 * flightProgress.clamp(0.0, 1.0));
      final alpha = vanish * (flightProgress >= 1 ? 0.0 : 1.0);

      if (alpha > 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: '+$amount',
            style: TextStyle(
              fontFamily: 'BebasNeue',
              fontSize: 27 * scale,
              fontWeight: FontWeight.w400,
              letterSpacing: 1.5,
              color: _chipColor.withValues(alpha: alpha),
              shadows: [
                Shadow(
                  color: _chipColor.withValues(alpha: alpha * 0.55),
                  blurRadius: 18,
                ),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // 4) IMPACTO: onda de LUZ desde el número del fuego (v6.8.9).
    if (impactProgress > 0 && impactProgress < 1) {
      final target = flightPos;
      final w = Curves.easeOutQuart.transform(impactProgress);
      final radius = 10 + 110 * w;
      final a = (1 - impactProgress) * 0.85;
      final wavePaint = Paint()
        ..shader = RadialGradient(
          colors: [
            _chipColor.withValues(alpha: a * 0.55),
            _chipColor.withValues(alpha: 0),
          ],
          stops: const [0.55, 1.0],
        ).createShader(Rect.fromCircle(center: target, radius: radius));
      canvas.drawCircle(target, radius, wavePaint);
      // Anillo fino del impacto.
      _ring(canvas, target, radius * 0.9, a * 0.5, 1.6, _chipColor);
    }
  }

  void _ring(Canvas canvas, Offset c, double r, double alpha,
      double width, Color color) {
    if (alpha <= 0 || r <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color.withValues(alpha: alpha);
    canvas.drawCircle(c, r, paint);
  }

  @override
  bool shouldRepaint(_RpePainter old) => true;
}
