// ═══ EL BOTÍN — la hoja de recompensa del duelo ganado (v18.7) ═══
// v4.0 · D33 · HOJA CANON COMPLETA (5446-5530 + markup 7971-7987):
// bottom-sheet full-width que SUBE (.44s kCuCasa 103%→0), chispas que caen
// (boFall), línea de oro del borde, veredicto DORADO Bebas 34px con boPop
// + boLand, loot con boSweep 2.9s, llama boFlame 2.6s con drop-shadow,
// número Anton 47px #FFFCF4 con tickup, y el CTA forjado (52/r2).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../engine/flame.dart';
import '../engine/rng.dart';
import '../widgets/duel_card.dart' show CtaForjado, kDuelCasa;
import '../../theme/fuego_tokens.dart';

class BotinSheet extends StatefulWidget {
  const BotinSheet({super.key});
  @override
  State<BotinSheet> createState() => _BotinSheetState();
}

class _BotinSheetState extends State<BotinSheet>
    with TickerProviderStateMixin { // v4.0: tres relojes (subida+vida)
  int _count = 0;
  int _tick = 0; // v4.0: cuenta +1 cada 270ms sin Future.doWhile

  /// la hoja sube .44s kCuCasa (canon translateY 103%→0)
  late final AnimationController _up;

  /// boPop del veredicto (.5s delay .18s) — dentro del mismo reloj
  /// la llama respira (boFlame 2.6s) y el loot barre (boSweep 2.9s)
  late final AnimationController _life;

  @override
  void initState() {
    super.initState();
    _up = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  )..forward();
_life = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();
    if (AppState.testMode) return; // el conteo lo maneja pump() en tests
    // cuenta +1 cada 270ms hasta +5 (empieza a los 640ms)
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 270));
      if (!mounted) return false;
      setState(() {
        _tick++;
        _count = _tick.clamp(0, 5);
      });
      return _tick < 6; // 640ms de arranque ≈ 2-3 ticks + 5
    });
  }

  @override
  void dispose() {
    _up.dispose();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    final rival = liga.rival;
    return AnimatedBuilder(
      animation: Listenable.merge([_up, _life]),
      builder: (context, _) {
        final up = kDuelCasa.transform(_up.value);
        final life = _life.value;
        return Stack(
          children: [
            // LA VELO
            Positioned.fill(
              child: GestureDetector(
                onTap: () => app.collectBotin(),
                child: Container(color: const Color(0xB00B0806)),
              ),
            ),
            // LA HOJA — sube desde abajo (103% → 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Transform.translate(
                offset: Offset(0, (1 - up) * 877), // 103% de ~852
                child: Opacity(
                  opacity: up.clamp(0.0, 1.0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFC141109), Color(0xFC0F0D0A)],
                      ),
                      border: Border(
                        top: BorderSide(color: FColors.goldAt(0.55), width: 1),
                      ),
                      boxShadow: [
                        BoxShadow(color: FColors.scrim(0.9), blurRadius: 50, offset: Offset(0, -18)),
                        BoxShadow(color: FColors.emberAt(0.18), blurRadius: 40, offset: Offset(0, -2)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // EL VEREDICTO — dorado, Bebas 34px, boPop (delay .18s)
                        Transform.scale(
                          scale: .7 + .3 * ((up * 440 - 180).clamp(0, 260) / 260).clamp(0.0, 1.0),
                          child: Text('VICTORIA',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: F.fontDisplay,
                                  fontSize: 34,
                                  letterSpacing: 3,
                                  height: 1,
                                  color: F.gold,
                                  shadows: [
                                    Shadow(color: FColors.goldAt(0.5), blurRadius: 28),
                                  ])),
                        ),
                        const SizedBox(height: 6),
                        Text('TÚ ${liga.you.today} — ${rival?.today ?? 0} ${rival?.name.toUpperCase() ?? 'RIVAL'}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: F.fontData, fontSize: 10, fontWeight: FontWeight.w700, color: F.textMid)),
                        const SizedBox(height: 16),
                        // LA LLAMA del botín — boFlame 2.6s + drop-shadow 18px
                        // v4.8 · FittedBox contain: el lienzo natural (3.7×20=74) se
                        // ESCALA a la caja 52×62 como el max-width del CSS — antes la caja
                        // lo FORZABA a 52 y el motor pintaba con coordenadas de 74: llama
                        // desplazada a la derecha y recortada (la lección del escenario).
                        SizedBox(
                          width: 52,
                          height: 62,
                          child: Container(
                            decoration: BoxDecoration(
                              boxShadow: [BoxShadow(color: FColors.flameAt(0.4), blurRadius: 18)],
                            ),
                            child: Transform.translate(
                              offset: Offset(0, -2 * (1 - life)),
                              child: Transform.scale(
                                scale: 1 + .045 * life,
                                child: FittedBox(
                                  fit: BoxFit.contain,
                                  child: SizedBox(
                                    width: (20 * 3.7).roundToDouble(),
                                    height: (20 * 3.7).roundToDouble(),
                                    child: FlameView(
                                      spec: FlameSpec(
                                        ring: 20,
                                        seed: seedHash('botin'),
                                        ev: .9,
                                        duel: true,
                                        mini: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // EL BOTÍN — número Anton 47px #FFFCF4 con tickup
                        Text('+$_count',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: F.fontNum,
                                fontSize: 47,
                                height: 1,
                                color: Color(0xFFFFFCF4),
                                shadows: [Shadow(color: FColors.goldAt(0.5), blurRadius: 26)])),
                        const SizedBox(height: 2),
                        const Text('FUEGOS',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2.4, color: F.textLow)),
                        const SizedBox(height: 12),
                        const Text('CAEN DIRECTO A TU SEMANA · SIN APUESTAS NI MULTIPLICADORES',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontFamily: F.fontData, fontSize: 6.6, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: F.textDim)),
                        const SizedBox(height: 16),
                        // EL CTA — forjado (52/r2); con rombo, la píldora
                        CtaForjado(
                          label: 'RECOGER EL BOTÍN',
                          onTap: () => app.collectBotin(),
                          rombo: liga.duelKnot == 'rombo',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // LAS CHISPAS QUE CAEN (boFall) — 8, del borde superior de la hoja
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _BoFallPainter(progress: up, life: life),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// v4.0 · D33 · chispas ámbar que caen por delante de la hoja (boFall
/// linear infinite): 8 chispas con fases desfasadas, caída 0→-120px.
class _BoFallPainter extends CustomPainter {
  final double progress;
  final double life;
  _BoFallPainter({required this.progress, required this.life});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress < .4) return; // aún sube la hoja
    final rnd = List<double>.generate(24, (i) {
      int h = (i + 13) * 374761393;
      h = (h ^ (h >> 13)) * 1274126177;
      return ((h ^ (h >> 16)) & 0xFFFF) / 65535;
    });
    for (int i = 0; i < 8; i++) {
      final phase = (life * 2 + rnd[16 + i]) % 1.0; // cae ~1.3s
      final y = size.height * .52 + phase * 120 - 40;
      final x = 30 + rnd[i] * (size.width - 60);
      final a = (1 - phase) * .85;
      if (a <= .03) continue;
      final p = Paint()
        ..color = Color.fromRGBO(255, 170, 60, a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8);
      canvas.drawCircle(Offset(x + math.sin(phase * 6 + i) * 6, y), 1.5 + 1.2 * (1 - phase), p);
    }
  }

  @override
  bool shouldRepaint(_BoFallPainter old) => old.life != life || old.progress != progress;
}
