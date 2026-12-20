// lib/widgets/rank_progress.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — LA CUENTA ATRÁS DE RANGO.
//
// GOAL GRADIENT (Kivetz, Urminsky & Zheng 2006): el esfuerzo acelera
// con la cercanía percibida a la meta. Hasta v4.8.0 el usuario NO
// sabía que le faltaban 3 días para un umbral. Esta línea de 2 px
// bajo el número del fuego convierte la distancia en VISIBLE.
//
// TRES ESTADOS (micro-copy canónica):
//   • Racha 0        → «HOY: LA CHISPA» (la barra vacía respira —
//                      endowed progress: el primer peldaño está a
//                      UN gesto, no a una eternidad).
//   • En marcha      → «{N} DÍAS PARA {RANGO}» + barra que se llena.
//   • ≥90 %          → «EL ASALTO FINAL» + la barra LATE (pulso de
//                      1,2 s — urgencia elegante, §4 del motion canon:
//                      2 px de amplitud, nada de discos giratorios).
//   • LEYENDA        → sello dorado «LEYENDA · DESDE {DD/MM}» — no
//                      hay barra: no queda nada por llenar. La
//                      identidad se contempla, no se mide.
//
// La barra NUNCA se llena del todo hasta el día exacto: ver el 92 %
// tres días seguidos es el motor, ver el 100 % falso es la mentira
// que mata la confianza (economía honesta del canon §13).
//
// Lugar: lib/widgets/rank_progress.dart
// ─────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import '../services/rank_service.dart';
import '../theme/fuego_tokens.dart';

class RankProgress extends StatefulWidget {
  const RankProgress({
    super.key,
    required this.streakDays,
    this.width = 110,
  });

  final int streakDays;

  /// Ancho de la barra (igual al ancho de la columna del fuego).
  final double width;

  @override
  State<RankProgress> createState() => _RankProgressState();
}

class _RankProgressState extends State<RankProgress>
    with SingleTickerProviderStateMixin {
  /// El latido del asalto final (solo anima en el estado ≥90 %).
  late final AnimationController _pulse;
  late final Animation<double> _pulseValue;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseValue = CurvedAnimation(parent: _pulse, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final streak = widget.streakDays;
    final rank = RankService.rankFor(streak);
    final next = RankService.nextRankFor(streak);
    final progress = RankService.progressToNext(streak);
    final finalAssault = RankService.isFinalAssault(streak);
    final days = RankService.daysToNext(streak);

    // El latido solo corre cuando hay asalto final (cero coste
    // batería el 90 % del tiempo: el ticker muere si no late).
    final shouldPulse =
        finalAssault && next != null && progress < 1.0;
    if (shouldPulse && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!shouldPulse && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }

    // ── Micro-copy del estado ──
    final String label;
    final Color accent;
    if (streak < 1) {
      label = 'HOY: LA CHISPA';
      accent = FColors.ink2;
    } else if (next == null) {
      // LEYENDA: el sello perpetuo (o el nombre a secas si aún no
      // hay sello cargado — la escalera funciona igual).
      final seal = RankService.instance.sealDateFor(rank!.name);
      label = seal != null
          ? '${rank.name} · DESDE ${RankService.sealShortFormat(seal)}'
          : rank.name;
      accent = Color(rank.colorValue);
    } else if (finalAssault) {
      label = 'EL ASALTO FINAL';
      accent = Color(next.colorValue);
    } else {
      label = '$days DÍA${days == 1 ? '' : 'S'} PARA ${next.name}';
      accent = Color(next.colorValue).withValues(alpha: 0.85);
    }

    return SizedBox(
      width: widget.width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // La barra: 2 px, hueco 0xFF2A2A2A, llenado del acento.
          AnimatedBuilder(
            animation: _pulseValue,
            builder: (context, _) {
              final lift =
                  0.85 + 0.15 * _pulseValue.value; // amplitud ±8 %
              return SizedBox(
                height: 3,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    // Hueco.
                    Container(
                      height: 2,
                      decoration: BoxDecoration(
                        color: FColors.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    // Llenado (late en el asalto final).
                    FractionallySizedBox(
                      widthFactor: (streak < 1 ? 0.0 : progress) *
                          (shouldPulse ? lift : 1.0),
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: shouldPulse
                              ? [
                                  BoxShadow(
                                    color: accent
                                        .withValues(alpha: 0.35),
                                    blurRadius: 4,
                                    spreadRadius: 0,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 5),
          // El micro-copy (mismas reglas tipográficas de los chips:
          // 8 px, tracking 1.2 — la casa habla bajito).
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w400,
              letterSpacing: 1.2,
              color: streak < 1
                  ? FColors.ink2
                  : accent.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}
