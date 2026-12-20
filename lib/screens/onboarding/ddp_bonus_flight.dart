// lib/screens/onboarding/ddp_bonus_flight.dart
// ─────────────────────────────────────────────────────────────────
// DDP v6.8.9 — EL VUELO DEL +5 AL NÚMERO DEL FUEGO (sin spotlight).
//
// Lo que pidió el Director, ajustado a su última palabra:
//   «cuando el +5 vaya al fuego NO debería haber spotlight, el fuego
//    y el número deben brillar por sí solos. Y no me gusta el efecto;
//    haz uno muy guapo y profesional. Quiero lo mejor que concluya tu
//    investigación. Lo que SÍ quiero es que sea fluido.»
//
// DISEÑO FINAL v6.8.9 — TRANSMUTACIÓN SIN OSCURECER:
//   · La pantalla NUNCA se oscurece. El Home sigue VISIBLE de fondo.
//     No hay scrim, no hay spotlight, no hay «agujero» radial.
//   · El chip «+5» (Bebas 27 naranja, glow doble) vuela del centro
//     inferior al NÚMERO REAL del fuego (TourTargets.fireNumber) con
//     Bézier cuadrática. Deja una estela de brasas que nacen y se
//     apagan — la única firma visual del vuelo.
//   · En el IMPACTO: háptica media. El chip FUSIONA con el número.
//     El fuego y el número brillan por sí solos: una onda de LUZ
//     (no de sombra) expande desde el número, el glow del Text se
//     dispara durante 0.4s y luego se asienta. El número rueda
//     45→50 con curva easeOutQuint (cuentakilómetros de alta gama).
//   · COMMIT: landWelcomeBonus (45→50 real). kBonusOdometer se apaga
//     y el número estático (ya 50) toma el relevo — relevo invisible.
//   · DISIPAR: la onda de luz se desvanece, las brasas mueren.
//     Arranca el tour.
//
// Por qué este diseño: elDirector pidió explícitamente SIN spotlight.
// La luz propia del fuego y el número — su glow natural amplificado
// durante el impacto — sustituye al agujero radial. El movimiento del
// +5 se transmuta en el movimiento del número (igual que v6.8.7):
// una sola continuidad visual, sin dos capas compitiendo.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/fire_service.dart';
import '../../widgets/vuelo_tour.dart';
import 'ddp_odometer.dart';
import 'ddp_widgets.dart' show ddpHaptic;
import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';

class DdpBonusFlightOverlay extends StatefulWidget {
  /// Al terminar la secuencia: arranca el tour.
  final VoidCallback onDone;

  /// v14.39 · EL COMPROMISO DEL RELEVO — si la casa lo provee, el
  /// commit es: pagar + empujar la verdad + ESPERAR a que el «.n»
  /// real muestre el número nuevo… y sólo entonces soltar el
  /// rodillo del proxy. El número jamás regresa (50→45→50 murió).
  final Future<void> Function()? pagarYConfirmar;

  const DdpBonusFlightOverlay(
      {super.key, required this.onDone, this.pagarYConfirmar});

  @override
  State<DdpBonusFlightOverlay> createState() => _DdpBonusFlightOverlayState();
}

class _DdpBonusFlightOverlayState extends State<DdpBonusFlightOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _master = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  // ── Geometría medida UNA vez al montar ──
  Offset? _numberCenter; // destino del chip +5 (número X/100)

  // ── Estela de brasas ──
  final List<BrasaTour> _embers = [];
  double _lastSpawn = -1;

  bool _landed = false;
  bool _committed = false;

  // ── Hooks de test ──
  @visibleForTesting
  double get debugMasterValue => _master.value;
  @visibleForTesting
  bool get debugMeasured => _numberCenter != null;

  // Constantes de fase (fracción del master 0..1).
  static const _tFlyStart = 0.06;
  static const _tFlyEnd = 0.44;
  static const _tRollStart = 0.44;
  static const _tRollEnd = 0.80;
  static const _tFadeStart = 0.80;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measure();
      _master.forward();
    });
    // v17.4.0 · UN SOLO OIDO PARA TODO EL TICK — medir (v15.8: el chip
    // siempre aterriza en el dígito real) Y avanzar el rodillo viven
    // aquí, en fase de animación: el rodillo ya no nace en build ni
    // espera al post-frame (un fotograma menos de retraso y cero
    // clausuras desperdiciadas por tick — el canon del rodillo).
    _master.addListener(_onTick);
    _master.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    // v17.1.0 · SEGURIDAD DE RELEVO (espejo de WallResistFlight): si
    // nos desmontan a media rodada, el rodillo se APAGA aquí. Sin
    // esto, kBonusOdometer quedaba ACTIVO para siempre y el proxy del
    // número de la casa seguía pintando el valor congelado SOBRE toda
    // la interfaz (cajón, búsqueda, cualquier vista de la casa): el
    // «50» que el Director veía colgado donde no debía. Apagando, el
    // proxy libera su relevo y el «.n» real vuelve a mandar.
    kBonusOdometer.value = const DdpOdometerState.off();
    _master.dispose();
    super.dispose();
  }

  void _measure() {
    // El NÚMERO es el destino del chip +5 (lo pidió el Director:
    // «al número del fuego de abajo del fuego, no al fuego en sí»).
    // v14.39 · EL DÍGITO DE VERDAD — el bloque fireNumber abraza el
    // «45/100» entero y su centro caía a la derecha del número (el
    // vuelo «se iba un poco a la derecha»). El dígito «.n» es el
    // blanco exacto, como el zip del tour original.
    final numCtx = TourTargets.fireDigit.currentContext ??
        TourTargets.fireNumber.currentContext;
    final numBox = numCtx?.findRenderObject() as RenderBox?;
    final size = MediaQuery.sizeOf(context);
    if (numBox != null && numBox.attached && numBox.size.width > 0) {
      final ntl = numBox.localToGlobal(Offset.zero);
      _numberCenter = Offset(
          ntl.dx + numBox.size.width / 2, ntl.dy + numBox.size.height / 2);
    } else {
      // Fallback: esquina superior derecha (zona del fuego del Home).
      _numberCenter = Offset(size.width - 78, 86 + 95);
    }
  }


  /// v17.4.0 · EL TICK DE LA CEREMONIA — impacto, rodada y commit viven
  /// en la fase de animación (antes nacían en build y viajaban por
  /// post-frame: un fotograma de retraso y dos subárboles ensuciados
  /// por tick). El rodillo se escribe DIRECTO: ValueNotifier ya compara
  /// con == (v17.4.0) y los duplicados son no-op.
  void _onTick() {
    if (!mounted) return;
    _measure();
    final t = _master.value;
    if (t >= _tRollStart && !_landed) {
      _landed = true;
      ddpHaptic(HapticFeedback.mediumImpact());
      kBonusOdometer.value = const DdpOdometerState(45, 50, 0.0);
    }
    if (t >= _tRollStart && t < _tRollEnd) {
      // easeOutQuint: arranque rápido, frenada PROGRESIVA y suave hasta
      // clavarse en 50 — la curva del canon (cuentakilómetros premium).
      final raw = ((t - _tRollStart) / (_tRollEnd - _tRollStart))
          .clamp(0.0, 1.0);
      final eased = 1 - math.pow(1 - raw, 5).toDouble();
      final next = DdpOdometerState(45, 50, eased.clamp(0.0, 1.0));
      if (kBonusOdometer.value != next) kBonusOdometer.value = next;
    }
    if (t >= _tRollEnd && !_committed) {
      _committed = true;
      _commit();
    }
  }

  /// v14.39 · EL RELEVO INVISIBLE DE VERDAD: pagar, empujar la verdad a
  /// la casa y dejar el rodillo clavado en 50 hasta que el número real
  /// ya dice 50 — cero regresión, cero parpadeo. v17.2.0: techo 8 s +
  /// finally (un pago colgado jamás congela el número).
  Future<void> _commit() async {
    if (widget.pagarYConfirmar != null) {
      try {
        await widget.pagarYConfirmar!().timeout(const Duration(seconds: 8));
      } catch (_) {
        // el bautismo no muere por un puente lento: el pago idempotente
        // se completa en frío al siguiente arranque.
      } finally {
        kBonusOdometer.value = const DdpOdometerState.off();
      }
      return;
    }
    kBonusOdometer.value = const DdpOdometerState.off();
    if (!mounted) return;
    context.read<FireService>().landWelcomeBonus();
  }

  // ═════════════════════════════════════════════════════════════════
  // CURVA DEL VUELO — v14.60 · EL MOTOR COMPARTIDO. La fórmula vive
  // en vuelo_tour.dart (tourBezier, extraída LITERAL de aquí) y este
  // overlay — el dueño original — ahora la USA: el tour es el motor,
  // no su propia copia. Cuna → número, control −46/+26, letra igual.
  // ═════════════════════════════════════════════════════════════════

  Offset _flightPos(double e, Size size) =>
      tourBezier(tourCuna(size), _numberCenter!, e);

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // AbsorbPointer: el usuario no toca nada durante los 3s.
      // Pero NO oscurecemos nada: el Home queda VISIBLE de fondo.
      child: AbsorbPointer(
        child: AnimatedBuilder(
            animation: _master,
            builder: (context, _) {
              final t = _master.value;
              return _buildScene(t);
            },
          ),
      ),
    );
  }

  Widget _buildScene(double t) {
    final size = MediaQuery.sizeOf(context);
    final flying = t >= _tFlyStart && t < _tFlyEnd;
    final rolling = t >= _tRollStart && t < _tRollEnd;

    // ── Estela: spawn de brasas mientras vuela ──
    if (flying) {
      final e = ((t - _tFlyStart) / (_tFlyEnd - _tFlyStart)).clamp(0.0, 1.0);
      if (_lastSpawn < 0 || e - _lastSpawn > 0.028) {
        _lastSpawn = e;
        final pos = _flightPos(
            Curves.easeInOutCubic.transform(e).clamp(0.0, 1.0), size);
        _embers.add(BrasaTour(pos, t));
        if (_embers.length > 26) _embers.removeAt(0);
      }
    }

    // ── Onda de LUZ (no de sombra) tras el impacto ──
    // El fuego y el número brillan por sí solos: una onda expansiva
    // de luz naranja-ámbar emana del número, sin oscurecer nada.
    // Solo se dibuja DURANTE y DESPUÉS del rodillo.
    final lightT = (t >= _tRollStart)
        ? ((t - _tRollStart) / (1.0 - _tRollStart)).clamp(0.0, 1.0)
        : -1.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // ── ONDA DE LUZ + ESTELA (un painter, SIN scrim) ──
        // No hay scrim: el Home queda VISIBLE. Solo la onda de luz y
        // la estela de brasas se pintan encima.
        if (lightT >= 0 || _embers.isNotEmpty)
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: LuzImpactoPainter(
                  lightCenter: _numberCenter ?? Offset(size.width - 78, 180),
                  embers: _embers,
                  t: t,
                  lightT: lightT,
                ),
              ),
            ),
          ),
        // ── CHIP «+5» EN VUELO (desaparece al impactar) ──
        if (flying)
          Builder(builder: (context) {
            final raw = (t - _tFlyStart) / (_tFlyEnd - _tFlyStart);
            final e = Curves.easeInOutCubic.transform(raw.clamp(0.0, 1.0));
            final pos = _flightPos(e, size);
            final scale = 0.9 + 0.45 * e;
            // Brillo creciente rumbo al número.
            final glow = 0.55 + 0.45 * e;
            // Último 12% del vuelo: el chip se desvanece — se TRANSMUTA
            // en el rodillo (no «choca», se funde con el número).
            final fade = e > 0.88
                ? (1 - Curves.easeIn.transform((e - 0.88) / 0.12))
                    .clamp(0.0, 1.0)
                : 1.0;
            return Positioned(
              left: pos.dx,
              top: pos.dy,
              child: FractionalTranslation(
                translation: const Offset(-0.5, -0.5),
                child: Opacity(
                  opacity: fade,
                  child: Transform.scale(
                    scale: scale,
                    // v17.4.0 · el chip en SU capa: el vuelo repinta su
                    // rectángulo, no la pantalla de la casa.
                    child: RepaintBoundary(
                      child: ChipPlusX(glow: glow, amount: 5),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// v14.60 · EL CHIP, LA ESTELA Y LA LUZ VIVEN EN EL MOTOR —
// vuelo_tour.dart (ChipPlusX · BrasaTour · LuzImpactoPainter). Este
// overlay ya no guarda copias: usa las de verdad, y con ellas la
// notificación del fuego y El Amanecer comparten SU MISMO vuelo.
// ════════════════════════════════════════════════════════════════════
