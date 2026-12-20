// lib/screens/rank_ceremony_screen.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — LA CEREMONIA DE RANGO.
//
// El cruce de umbral (INICIADO→GUARDIÁN→GUERRERO→COMANDANTE→
// VETERANO→MAESTRO→LEYENDA) dispara EL pico emocional del juego.
//
// NEUROCIENCIA:
//   • RPE PROGRAMADO (Schultz 2016 + motor v4.7.0): el ascenso es
//     100 % esperado (la cuenta atrás lo avisó) pero la PRESENTACIÓN
//     es el teatro que lo convierte en evento. Pico programado +
//     presentación ceremonial = la fórmula Duolingo aplicada a la
//     disciplina (económica y honesta: el rango no se regala).
//   • IDENTIDAD (Clear — identity-based habits): el nombre se
//     GRITA (tipografía protagonista) y se FECHA para siempre
//     («GUERRERO DESDE 12/03»). El sello es inmutable: la racha
//     puede morir, el ascenso JAMÁS se borra — nada de lo ganado
//     en identidad se confiscable (Loss Aversion invertida).
//   • PEAK-END + PERSISTENCIA: la ceremonia queda ENCOLADA y
//     persistida (RankService._pendingCeremony). Si el proceso
//     muere tras el ascenso y antes del teatro, el pico se paga
//     igual en el siguiente arranque.
//
// EL TEATRO (7 s, una línea de tiempo, tap = concluir):
//   0,0-1,0 s  Negro. Anticipación (el jitter del motor RPE nos
//              enseñó: el silencio antes del golpe ES el golpe).
//   1,0-2,0 s  EL NOMBRE SE REVELA: blur(12)→0 + scale(0,94)→1,
//              easeOutExpo 700 ms (motion canon §4). Háptica 5/5.
//   2,0-3,5 s  La llama ritual del color del rango crece detrás.
//   3,5-5,0 s  La línea ceremonial (una frase — imágenes, no
//              párrafos) + EL SELLO «DESDE DD/MM».
//   5,0-7,0 s  Fundido. El rango ya vive en la Home para siempre.
//   LEYENDA: lluvia dorada (la única del producto junto a la
//   celebración LEYENDA del motor RPE — escasez estética §3.6).
//   v6.0.4 (Sprint T5 · matriz Coronación): LA LÍNEA DE BEM
//   (auto-percepción, 1972) — «Usted no ganó puntos: demostró
//   quién es.» — antecede a la línea del rango: el ascenso no se
//   cuenta como puntuación sino como EVIDENCIA DE IDENTIDAD (el
//   usuario concluye «soy el tipo que logra esto» — Clear), en
//   registro USTED ceremonial.
//
// Lugar: lib/screens/rank_ceremony_screen.dart
// ─────────────────────────────────────────────────────────────────────

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../services/haptic_service.dart';
import '../widgets/calm_flame.dart';
import '../theme/fuego_tokens.dart';

/// Lo que la ceremonia necesita (inyectado — pantalla pura).
class RankCeremonyData {
  const RankCeremonyData({
    required this.rankName,
    required this.rankLine,
    required this.rankColor,
    required this.sealDate,
    required this.isLegend,
    required this.flameSeed,
    required this.crownColor,
    required this.midColor,
    required this.coreColor,
    required this.emberColor,
  });

  final String rankName;
  final String rankLine;
  final Color rankColor;
  final String sealDate; // «DD/MM» — perpetuo
  final bool isLegend;
  final int flameSeed;
  final Color crownColor;
  final Color midColor;
  final Color coreColor;
  final Color emberColor;
}

class RankCeremonyScreen extends StatefulWidget {
  const RankCeremonyScreen({
    super.key,
    required this.data,
    required this.onConcluded,
  });

  final RankCeremonyData data;
  final VoidCallback onConcluded;

  @override
  State<RankCeremonyScreen> createState() => _RankCeremonyScreenState();
}

class _RankCeremonyScreenState extends State<RankCeremonyScreen>
    with SingleTickerProviderStateMixin {
  static const _kCeremonyMs = 7000;
  static const _kRevealAt = 1000.0;
  static const _kFlameAt = 2000.0;
  static const _kSealAt = 3500.0;
  static const _kFadeOutAt = 5200.0;

  late final AnimationController _master;
  bool _hapticDone = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _master = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _kCeremonyMs),
    )..forward().whenComplete(_finish);
  }

  @override
  void dispose() {
    _master.dispose();
    super.dispose();
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onConcluded();
    Navigator.of(context).pop();
  }

  void _skip() {
    if (_finished) return;
    _master.stop();
    _finish();
  }

  double _phaseT(double atMs, double nowMs, double durMs) =>
      ((nowMs - atMs) / durMs).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final d = widget.data;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      // v6.3.0 (AUDITORÍA · BACK EVASIVO): el back del sistema saltaba
      // _finish()/onConcluded() → la ceremonia de ascenso quedaba
      // re-encolada y reaparecía en cada arranque. El back ahora
      // CONSUME el pico como el toque (el pico se paga siempre).
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _skip();
        },
        child: Scaffold(
        backgroundColor: FColors.bg,
        body: AnimatedBuilder(
          animation: _master,
          builder: (context, _) {
            final nowMs = _master.value * _kCeremonyMs;

            // Háptica de máxima gloria en el revelado (nivel 5 del
            // canon: solo picos — resistir LEYENDA, cierre, ascenso).
            if (!_hapticDone && nowMs >= _kRevealAt) {
              _hapticDone = true;
              HapticService.pattern(d.isLegend
                  ? [0, 70, 90, 70, 120, 70, 90, 220]
                  : [0, 60, 100, 60, 160]);
            }

            var globalOpacity = 1.0;
            if (nowMs > _kFadeOutAt) {
              globalOpacity = 1.0 -
                  Curves.easeInCubic.transform(
                      ((nowMs - _kFadeOutAt) /
                          (_kCeremonyMs - _kFadeOutAt))
                          .clamp(0.0, 1.0));
            }

            return Container(
              color: FColors.bg,
              width: double.infinity,
              height: double.infinity,
              child: Opacity(
                opacity: globalOpacity,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // ── LA LLAMA DEL RANGO (detrás del nombre) ──
                    if (nowMs >= _kFlameAt)
                      Opacity(
                        opacity: Curves.easeOutCubic
                            .transform(_phaseT(_kFlameAt, nowMs, 1200)),
                        child: CalmFlame(
                          size: 260,
                          seed: d.flameSeed,
                          crownColor: d.crownColor,
                          midColor: d.midColor,
                          coreColor: d.coreColor,
                          emberColor: d.emberColor,
                          intensity: 1.0,
                        ),
                      ),

                    // ── EL NOMBRE QUE SE REVELA ──
                    if (nowMs >= _kRevealAt)
                      _RevealName(
                        t: _phaseT(_kRevealAt, nowMs, 700),
                        name: d.rankName,
                        color: d.rankColor,
                      ),

                    // ── LÍNEA + SELLO (abajo, el asiento) ──
                    Positioned(
                      bottom: MediaQuery.sizeOf(context).height * 0.20,
                      left: 32,
                      right: 32,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // ── v6.0.4 (T5): LA LÍNEA DE BEM ──
                          // Auto-percepción (Bem 1972): el usuario
                          // NO lee «ganaste puntos» (logro externo)
                          // sino «demostraste quién eres» (identidad).
                          // El registro es USTED ceremonial — la
                          // ceremonia habla al usuario de usted.
                          if (nowMs >= _kSealAt - 900)
                            Opacity(
                              opacity: Curves.easeOutCubic.transform(
                                  _phaseT(_kSealAt - 900, nowMs, 800)),
                              child: Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  'Usted no ganó puntos:\ndemostró quién es.',
                                  textAlign: TextAlign.center,
                                  style:       TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    height: 1.7,
                                    letterSpacing: 1.2,
                                    color: FColors.ink2,
                                  ),
                                ),
                              ),
                            ),
                          if (nowMs >= _kSealAt - 600)
                            Opacity(
                              opacity: Curves.easeOutCubic.transform(
                                  _phaseT(_kSealAt - 600, nowMs, 800)),
                              child: Padding(
                                padding:
                                    const EdgeInsets.only(bottom: 16),
                                child: Text(
                                  d.rankLine,
                                  textAlign: TextAlign.center,
                                  style:       TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w300,
                                    height: 1.8,
                                    letterSpacing: 0.3,
                                    color: FColors.ink2,
                                  ),
                                ),
                              ),
                            ),
                          if (nowMs >= _kSealAt)
                            Opacity(
                              opacity: Curves.easeOutCubic
                                  .transform(_phaseT(_kSealAt, nowMs, 800)),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 9),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: d.rankColor
                                        .withValues(alpha: 0.45),
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text(
                                  '${d.rankName} · DESDE ${d.sealDate}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w400,
                                    letterSpacing: 2,
                                    color:
                                        d.rankColor.withValues(alpha: 0.9),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // ── LA LLUVIA DORADA (SOLO LEYENDA) ──
                    if (d.isLegend && nowMs >= _kRevealAt)
                      IgnorePointer(
                        child: _GoldenRain(
                          progress: _master.value,
                          color: d.rankColor,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
        ), // v6.3.0: cierre del PopScope
    );
  }
}

/// El revelado del nombre: blur(12)→0 + scale 0,94→1, easeOutExpo.
/// El desenfoque se anima vía ImageFilter (GPU, 700 ms — barato).
class _RevealName extends StatelessWidget {
  const _RevealName({
    required this.t,
    required this.name,
    required this.color,
  });

  final double t; // 0..1
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final e = Curves.easeOutExpo.transform(t);
    final sigma = 12.0 * (1 - e);
    final scale = 0.94 + 0.06 * e;

    return Transform.scale(
      scale: scale,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: TileMode.decal,
        ),
        child: Text(
          name,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w600,
            letterSpacing: 8,
            color: color.withValues(alpha: 0.4 + 0.6 * e),
            shadows: [
              Shadow(
                color: color.withValues(alpha: 0.35 * e),
                blurRadius: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// LLUVIA DORADA — solo para LEYENDA (la segunda y última del
/// producto: resistir-muro-LEYENDA es la otra). Partículas que caen
/// con desaceleración y parpadeo, 100 % pintadas (sin física real:
/// el teatro NO necesita coste).
class _GoldenRain extends StatelessWidget {
  const _GoldenRain({required this.progress, required this.color});

  final double progress; // 0..1 de la ceremonia
  final Color color;

  static const _kCount = 42;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GoldenRainPainter(progress: progress, color: color),
      size: Size.infinite,
    );
  }
}

class _GoldenRainPainter extends CustomPainter {
  _GoldenRainPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  /// Generador determinista: la misma lluvia en cada frame (semilla
  /// fija) — las gotas SUBEN de posición con el progreso global.
  static double _rand(int i, int salt) =>
      ((math.sin(i * 127.1 + salt * 311.7) * 43758.5453) % 1.0).abs();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final t = progress;

    for (var i = 0; i < _GoldenRain._kCount; i++) {
      final x = _rand(i, 1); // 0..1 horizontal
      final speed = 0.35 + _rand(i, 2) * 0.5; // caída variable
      final delay = _rand(i, 3); // despegue escalonado
      final sizePt = 1.2 + _rand(i, 4) * 2.2;

      // Vida de la gota: despega tras su delay.
      final life = ((t * 1.6) - delay * 0.5).clamp(0.0, 1.4);
      if (life <= 0 || life >= 1.0) continue;
      final y = -0.05 + life * speed * 1.1; // cae de arriba
      if (y > 1.05) continue;

      // Parpadeo suave al caer.
      final twinkle = 0.45 + 0.55 * math.sin(life * math.pi);
      paint.color = color.withValues(alpha: twinkle * 0.8 * (1 - life));

      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        sizePt * (size.width / 420),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GoldenRainPainter old) => old.progress != progress;
}
