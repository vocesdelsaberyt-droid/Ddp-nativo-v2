// lib/screens/onboarding/ddp_ceremony_screen.dart
// ─────────────────────────────────────────────────────────────────
// DDP v6.8.5 — CEREMONIA: FUEGO ENCENDIDO.
// EL FUEGO REAL DEL LAUNCHER (lib/widgets/fire_indicator.dart) — el
// mismo FireIndicator del Home — crece de evolución 0→100 en 1.7s:
// brasa → templado → estándar → caliente → plasma. Con sus chispas,
// su flicker y su glow originales. Sin sustitutos de la preview.
//
//   · FIX CONGELAMIENTO: revelado escalonado por UMBRALES (4 setState
//     en total, no uno por frame) → fluido.
//   · v6.8.5 — EL +5 YA NO VUELA AQUÍ: viaja al FUEGO DE LA ESQUINA del
//     Home justo después (DdpBonusFlightOverlay: pantalla en oscuro,
//     spotlight sobre el fuego, +5 con estela, 45→50 con flourish y
//     SOLO DESPUÉS salen las tarjetas y flechas del tour — lo pidió el
//     Director). CONTINUAR simplemente entrega el testigo.
//   · v6.8.5 — REANUDACIÓN: si la activity se recrea en la ceremonia,
//     `resume: true` la muestra YA completa (fuego encendido + textos
//     visibles, sin repetir el ascenso desde cero).
//   · Al ENTRAR en la ceremonia: FireService.ensureWelcomeBase() sella
//     la base 45 (nunca pisa el fuego de un usuario avanzado).
//   · v6.0.0 (Sprint T1) — LA CEREMONIA SUBE ANTES DE LA CORONACIÓN:
//     el aha emocional llega en el minuto 1, sin diálogos del sistema
//     delante (Fogg: cada paso previo al aha cuesta usuarios medidos).
//     El CTA pasa de CONTINUAR a HACERLO OFICIAL: el permiso ya no es
//     un trámite — es el COMPROMISO público que sigue al pico
//     emocional (Cialdini: coherencia con el acto recién celebrado).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/fire_service.dart';
import '../../widgets/fire_indicator.dart';
import 'ddp_widgets.dart';
import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';

class DdpCeremonyScreen extends StatefulWidget {
  final Future<void> Function() onContinue;

  /// v6.8.5 — true cuando se REANUDA tras una recreación de la
  /// activity (fase persistida 'ceremony'): se muestra ya completa.
  final bool resume;

  const DdpCeremonyScreen({
    super.key,
    required this.onContinue,
    this.resume = false,
  });

  @override
  State<DdpCeremonyScreen> createState() => _DdpCeremonyScreenState();
}

class _DdpCeremonyScreenState extends State<DdpCeremonyScreen>
    with TickerProviderStateMixin {
  /// Ascenso del fuego real: evolución 0→100 (1700ms — prende rápido y
  /// se decelera rumbo al plasma). easeOutCubic.
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  bool _navigating = false;

  // ── Revelado escalonado por UMBRALES (setState solo al cruzar) ──
  bool _showKicker = false;
  bool _showTitle = false;
  bool _showBody = false;
  bool _showBtn = false;

  @override
  void initState() {
    super.initState();
    // Sellar la base 45 al entrar (post-frame: evita usar context
    // antes del primer build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FireService>().ensureWelcomeBase();
    });
    if (widget.resume) {
      // Reanudación: ceremonia YA completa (sin re-animar).
      _rise.value = 1;
      _showKicker = _showTitle = _showBody = _showBtn = true;
    } else {
      // Revelado escalonado: setState SOLO cuando se cruza un umbral.
      // v6.8.10 — body DELAYED (lo pidió el Director: «que el texto de
      // debajo de FUEGO ENCENDIDO salga un poquito después, que tenga
      // un poco más de retraso, porque ahora sale muy temprano y creo
      // que desvía la atención; lo suficiente para que se lea FUEGO
      // ENCENDIDO»). Era 0.80 → ahora 0.93: ~330ms más de respiro para
      // que el título se pose antes de que el cuerpo entre.
      _rise.forward();
      _rise.addListener(() {
        final t = _rise.value;
        if (t > 0.45 && !_showKicker) _flip(() => _showKicker = true);
        if (t > 0.60 && !_showTitle) _flip(() => _showTitle = true);
        if (t > 0.93 && !_showBody) _flip(() => _showBody = true);
        if (t > 0.98 && !_showBtn) _flip(() => _showBtn = true);
      });
    }
  }

  void _flip(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════
  // CONTINUAR — entrega el testigo: el Home monta el vuelo del +5 al
  // FUEGO DE LA ESQUINA (scrim + spotlight + estela + 45→50) y solo
  // después arranca el tour de 7 pasos.
  // ═════════════════════════════════════════════════════════════════

  Future<void> _launch() async {
    if (_navigating) return;
    setState(() => _navigating = true);
    await widget.onContinue();
  }

  // ═════════════════════════════════════════════════════════════════
  // BUILD — el fuego se anima en su propio RepaintBoundary; los textos
  // aparecen por umbrales (setState solo al cruzar) → pantalla fluida.
  // ═════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('ceremony'),
      padding: const EdgeInsets.symmetric(horizontal: 44),
      child: Column(
        children: [
          const Spacer(flex: 3),
          // ── EL FUEGO REAL — FireIndicator del launcher, 0→100 ──
          // Crece sutil (0.94→1) mientras asciende la evolución.
          // RepaintBoundary: solo repinta el fuego, no los textos.
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _rise,
              builder: (context, _) {
                final e = 1 - math.pow(1 - _rise.value, 3).toDouble();
                return Transform.scale(
                  scale: 0.94 + 0.06 * e,
                  child: SizedBox(
                    width: 198,
                    height: 255,
                    child: FireIndicator(
                      evolutionLevel: e.clamp(0.0, 1.0),
                      size: const Size(220, 300),
                      scale: 0.85,
                      backgroundColor: Colors.transparent,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          // ── DÍA 1 DE 7 ──
          AnimatedOpacity(
            duration: const Duration(milliseconds: 400),
            opacity: _showKicker ? 1 : 0,
            child:       Text(
              'DÍA 1 DE 7',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 4,
                color: DdpColors.fireBright,
                shadows: [Shadow(color: FColors.flameAt(0.3), blurRadius: 14)],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // ── FUEGO ENCENDIDO ──
          AnimatedOpacity(
            duration: const Duration(milliseconds: 400),
            opacity: _showTitle ? 1 : 0,
            child: Text(
              'FUEGO\nENCENDIDO',
              textAlign: TextAlign.center,
              style: DdpType.ceremonyTitle,
            ),
          ),
          const SizedBox(height: 22),
          // ── Cuerpo ──
          AnimatedOpacity(
            duration: const Duration(milliseconds: 400),
            opacity: _showBody ? 1 : 0,
            child:       SizedBox(
              width: 300,
              child: Text(
                // v6.0.0 — el cuerpo mira ya a la coronación: el fuego
                // está encendido; hacerlo oficial es el siguiente gesto.
                'Su fuego ya arde. Ahora hágalo oficial: que su móvil '
                'entero trabaje para este fuego y no contra él.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 16,
                  fontWeight: FontWeight.w300,
                  height: 1.7,
                  letterSpacing: 0.2,
                  color: DdpColors.muted,
                ),
              ),
            ),
          ),
          const Spacer(flex: 2),
          // ── HACERLO OFICIAL (v6.0.0 — el puente de compromiso hacia
          //    la coronación; reacción premium al toque: DdpButton
          //    v6.8.5 escala 0.97 + glow avivado + háptica) ──
          AnimatedOpacity(
            duration: const Duration(milliseconds: 400),
            opacity: _showBtn ? 1 : 0,
            child: SizedBox(
              width: 210,
              child: DdpButton(
                label: 'HACERLO OFICIAL',
                onTap: _launch,
                letterSpacing: 3,
                fire: true,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
