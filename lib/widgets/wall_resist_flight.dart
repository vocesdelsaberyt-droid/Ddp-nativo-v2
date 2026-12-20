// lib/widgets/wall_resist_flight.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v6.9.24 «EL REGRESO DEL NAVEGANTE» — EL VUELO DE LA BATALLA.
//
// Lo que pidió el Director:
//   «si le das a volver a la home te llevas directo... y ganas fuego
//    (la animación no se ve, haz que sea la MISMA que la del tour del
//    onboarding), con la ley antifarmeo».
//
// LA ANIMACIÓN: calcada del vuelo del +5 del bautismo
// (ddp_bonus_flight.dart — el que el Director ya conoce y ama):
//   · El chip «+N» (Bebas naranja, glow doble) vuela del centro
//     inferior al NÚMERO REAL del fuego (TourTargets.fireNumber) con
//     Bézier cuadrática. Estela de brasas que nacen y se apagan.
//   · En el IMPACTO: háptica media. El chip se FUSIONA con el número.
//     Onda de LUZ (no de sombra) + aura radial + anillos expansivos.
//   · El NÚMERO RUELA como cuentakilómetros de alta gama (easeOutQuint
//     — rápido, frena, se CLAVA): reutiliza kBonusOdometer, el MISMO
//     rodillo del bautismo (el _FireNumber del Home ya lo escucha).
//   · COMMIT: landWallResist() — el premio real se paga AQUÍ, justo
//     cuando el rodillo se congela. El relevo es invisible.
//   · La pantalla NUNCA se oscurece; NO bloquea el Home (3 s de luz).
//
// LA LEY que lo escolta: FireState.wallResistCanPay/RegisterPay
// (cooldown 10 min por enemigo + 12 pagos/día) — este vuelo solo
// nace cuando la ley dejó pagar; la salida honrosa es gratis siempre.
// ─────────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/services.dart';

import '../screens/onboarding/ddp_odometer.dart';
import 'vuelo_tour.dart';
import '../services/haptic_service.dart';
import '../casa/casa_tour.dart' show esperarNumeroCasa;
import '../screens/onboarding/tour_targets.dart';
import '../theme/fuego_tokens.dart';

class WallResistFlightOverlay extends StatefulWidget {
  /// El premio que vuela (+4 canónico).
  final int amount;

  /// El valor ACTUAL del fuego (arranque del rodillo).
  final int fromValue;

  /// v14.61 · §3.4 EL COLOR DEL ESTADO FINAL — el color que el
  /// «.n» tendrá al cobrar este premio (FireLeyColor.delTotal):
  /// el chip que vuela nace YA de él (continuidad cromática).
  final Color? colorFinal;

  /// v14.62 · EL ORIGEN DEL VUELO — 'abajo' (la cuna del Tour
  /// Spotlight: nace en el centro-inferior y SUBE al número, la
  /// animación del bautismo) o 'arriba' (RESTAURADA por orden del
  /// Director: «desde arriba que lo has quitado, que funcionaba
  /// muy bien. Que era que iba, que salía desde arriba de la
  /// pantalla hacia el número» — nace en el centro-superior y
  /// DESCIENDE al número). EL MISMO MOTOR en ambos: misma Bézier,
  /// mismo chip, misma estela, mismo rodillo, misma luz.
  final String origen;

  /// El commit: pagar el premio real (lo llama al congelarse el
  /// rodillo — el mismo instante del landWelcomeBonus del bautismo).
  final Future<void> Function() onCommit;

  /// v14.39 · LA CASA — para EL RELEVO INVISIBLE: esperar a que el
  /// «.n» real muestre el número nuevo antes de soltar el rodillo
  /// (la regresión 50→45→50 murió). Null en tests: suelta directo.
  final WebViewController? casa;

  /// El fin del espectáculo (tras la disipación) — el Home retira la
  /// overlay.
  final VoidCallback onDone;

  const WallResistFlightOverlay({
    super.key,
    required this.amount,
    required this.fromValue,
    required this.onCommit,
    required this.onDone,
    this.casa,
    this.colorFinal,
    this.origen = 'abajo',
  });

  @override
  State<WallResistFlightOverlay> createState() =>
      _WallResistFlightOverlayState();
}

class _WallResistFlightOverlayState extends State<WallResistFlightOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _master = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3000),
  );

  Offset? _numberCenter;

  final List<BrasaTour> _embers = [];
  double _lastSpawn = -1;

  bool _landed = false;
  bool _committed = false;

  // Constantes de fase (fracción del master 0..1) — IGUALES al tour.
  static const _tFlyStart = 0.06;
  static const _tFlyEnd = 0.44;
  static const _tRollStart = 0.44;
  static const _tRollEnd = 0.80;

  @override
  void initState() {
    super.initState();
    // v14.46 · LA CEREMONIA ES SAGRADA DESDE EL DESPEGUE — la
    // bandera del vuelo vivo se enciende YA (no sólo al rodar el
    // número): el telar jamás recarga la casa mientras el chip
    // vuela (la revelación serena lo respeta de pe a pa).
    _decirVueloVivo(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _measure();
      _master.forward();
    });
    // v15.8 «EL BLANCO VIVO»: el destino se re-mide en CADA frame del
    // vuelo. Aunque el layout respire (revelado de apps, línea de
    // vida), la curva SIEMPRE converge al dígito real — el chip nunca
    // más aterriza «al lado» del número.
    _master.addListener(() {
      if (mounted) _measure();
    });
    _master.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        // El Home retira la overlay (el premio ya aterrizó en el commit
        // del rodillo — esto solo cierra el telón de luz).
        widget.onDone();
      }
    });
  }

  @override
  void dispose() {
    // Seguridad: si nos desmontan a medias, apagar el rodillo.
    kBonusOdometer.value = const DdpOdometerState.off();
    _decirVueloVivo(false);
    _master.dispose();
    super.dispose();
  }

  /// v14.46 · la bandera del telar — barata y a prueba de todo.
  void _decirVueloVivo(bool vivo) {
    final c = widget.casa;
    if (c == null) return;
    try {
      c.runJavaScript(
          "try{window.__fuegoVueloVivo=${vivo ? '1' : '0'}}catch(e){}");
    } catch (_) {}
  }

  void _measure() {
    // El NÚMERO es el destino del chip (igual que el tour: «al número
    // del fuego de abajo del fuego, no al fuego en sí»).
    // v14.39 · EL DÍGITO DE VERDAD — el bloque entero «45/100» cae a
    // la derecha; el dígito es el blanco exacto (denuncia del Director).
    final numCtx = TourTargets.fireDigit.currentContext ??
        TourTargets.fireNumber.currentContext;
    final numBox = numCtx?.findRenderObject() as RenderBox?;
    final size = MediaQuery.sizeOf(context);
    if (numBox != null && numBox.attached && numBox.size.width > 0) {
      final ntl = numBox.localToGlobal(Offset.zero);
      _numberCenter = Offset(
          ntl.dx + numBox.size.width / 2, ntl.dy + numBox.size.height / 2);
    } else {
      _numberCenter = Offset(size.width - 78, 86 + 95);
    }
  }

  /// v14.60 · EL MOTOR COMPARTIDO — la fórmula vive en vuelo_tour.dart
  /// (tourBezier, extraída LITERAL de aquí y del tour): origen →
  /// control (arco elegante) → número. Este overlay la USA, ya no la
  /// copia.
  /// v14.62 · EL ORIGEN, A TU GUSTO — 'abajo' = la cuna del tour
  /// (centro-inferior, 118 px sobre el suelo: el bautismo);
  /// 'arriba' = ARRIBA de la pantalla (centro-superior, 64 px bajo
  /// el cielo: la animación que el Director amaba y la v14.58 le
  /// quitó — RESTAURADA). La curva es LA MISMA: sólo cambia donde
  /// el chip nace.
  Offset _flightPos(double e, Size size) {
    final from = widget.origen == 'arriba'
        ? Offset(size.width / 2, 64)
        : tourCuna(size);
    return tourBezier(from, _numberCenter!, e);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // El Home queda VISIBLE y USABLE: es luz, no un bloqueo (el
      // fantasma de la casa — la ceremonia del resistir no secuestra).
      child: IgnorePointer(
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
    final to = widget.fromValue + widget.amount;

    // ── IMPACTO: háptica + encender el rodillo UNA vez ──
    // v14.46 · EL MÓVIL VIBRA AL SUMARSE (orden del Director): el
    // patrón nativo del Vibrator (22ms·pausa·30ms — el «clac-clac»
    // de la moneda cayendo) junto al háptico del sistema — se SIENTE
    // que el fuego entró.
    if (t >= _tRollStart && !_landed) {
      _landed = true;
      HapticFeedback.mediumImpact();
      HapticService.pattern(const [0, 22, 46, 30]).catchError((_) {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        kBonusOdometer.value =
            DdpOdometerState(widget.fromValue, to, 0.0);
      });
    }

    // ── Avanzar el rodillo (easeOutQuint: rápido → frena → CLAVA) ──
    if (rolling) {
      final raw =
          ((t - _tRollStart) / (_tRollEnd - _tRollStart)).clamp(0.0, 1.0);
      final eased = 1 - math.pow(1 - raw, 5).toDouble();
      final progress = eased.clamp(0.0, 1.0);
      final cur = kBonusOdometer.value;
      if (cur.progress != progress) {
        final next = DdpOdometerState(widget.fromValue, to, progress);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          kBonusOdometer.value = next;
        });
      }
    }

    // ── COMMIT: pagar el premio UNA vez (al congelarse el rodillo) ──
    if (t >= _tRollEnd && !_committed) {
      _committed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // v14.39 · EL RELEVO INVISIBLE DE VERDAD — primero el pago y
        // la verdad en la casa, LUEGO la espera del «.n» nuevo, y
        // sólo al final se apaga el rodillo: el número jamás regresa.
        // v17.2.0 · mismo blindaje que BrasaFlight (techo 8 s +
        // finally): un commit colgado jamás congela el número.
        try {
          await widget.onCommit()
              .timeout(const Duration(seconds: 8));
          await esperarNumeroCasa(widget.casa,
              (widget.fromValue + widget.amount).clamp(0, 100));
        } catch (_) {
        } finally {
          kBonusOdometer.value = const DdpOdometerState.off();
        }
      });
    }

    // ── Estela de brasas mientras vuela ──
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

    // ── Onda de LUZ tras el impacto ──
    final lightT = (t >= _tRollStart)
        ? ((t - _tRollStart) / (1.0 - _tRollStart)).clamp(0.0, 1.0)
        : -1.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (lightT >= 0 || _embers.isNotEmpty)
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: LuzImpactoPainter(
                  lightCenter:
                      _numberCenter ?? Offset(size.width - 78, 180),
                  embers: _embers,
                  t: t,
                  lightT: lightT,
                ),
              ),
            ),
          ),
        // ── CHIP «+N» EN VUELO (se funde con el número al llegar) ──
        if (flying)
          Builder(builder: (context) {
            final raw = (t - _tFlyStart) / (_tFlyEnd - _tFlyStart);
            final e = Curves.easeInOutCubic.transform(raw.clamp(0.0, 1.0));
            final pos = _flightPos(e, size);
            final scale = 0.9 + 0.45 * e;
            final glow = 0.55 + 0.45 * e;
            // Último 12%: el chip se TRANSMUTA en el rodillo.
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
                    child: ChipPlusX(
                        glow: glow,
                        amount: widget.amount,
                        color: widget.colorFinal),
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
// vuelo_tour.dart (ChipPlusX · BrasaTour · LuzImpactoPainter): UN solo
// motor para el tour, la resistencia, la notificación y El Amanecer.
// ════════════════════════════════════════════════════════════════════
