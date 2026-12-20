// lib/casa/brasa.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.51 «LA BRASA» · EL VUELO DE TODO FUEGO GANADO
// ────────────────────────────────────────────────────────────────────
// Orden del Director, letra por letra:
//   «quiero que la hagas desde cero y que se vea como el fuego sube
//    (…) optimizada a 60 FPS y fluida (…) sea la misma que la del
//    tour spotlight (…) ahí el fuego sí va hacia el número con una
//    animación. Y no quiero que el número se desplace (…) ahora está
//    borroso el fondo y no se ve como el fuego va hacia el número
//    (…) más minimalista, menos texto, más pro, más dopaminérgico.»
//
// DISEÑO (desde cero — la firma de la casa):
//   · LA CASA NUNCA SE OSCURECE — sin scrim, sin blur, sin velo: la
//     home queda VIVA y NÍTIDA debajo. La dopamina es LUZ que se
//     AÑADE, no un escenario que se apaga.
//   · LOS CHIPS NACEN JUNTO A LA LLAMA — cada ganancia («HORAS SIN
//     MÓVIL · 7 H» + «+4») nace apilada con un pop corto (160 ms,
//     easeOutBack) y espera su turno. Etiqueta monoespaciada
//     diminuta + «+N» Bebas ámbar: lo justo, cero prosa épica.
//   · EL VUELO ES EL DEL TOUR — Bézier cuadrática (la del +5 del
//     bautismo, la que el Director ama), estela de brasas, y ATERRIZA
//     EN EL NÚMERO REAL (medido en vivo del DOM de la casa).
//   · EL NÚMERO NUNCA SE MUEVE — el rodillo (kBonusOdometer) rueda
//     DENTRO del dígito, en su sitio, con su fuente y su color: la
//     cifra sube como un cuentakilómetros de alta gama (easeOutQuint)
//     mientras el marco queda clavado.
//   · 60 FPS — UN controller maestro, UN painter (estela + anillos +
//     aura) tras un RepaintBoundary, chips = texto posicionado (cero
//     shaders por frame), háptica en cada impacto y el «clac» de la
//     moneda (Vibrator nativo) en el último.
//   · TAP = ACELERAR — un toque adelanta el ritmo al momento del
//     cobro: quien quiere su fuego, lo tiene YA.
// ════════════════════════════════════════════════════════════════════

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../screens/onboarding/ddp_odometer.dart';
import '../services/haptic_service.dart';
import '../casa/casa_tour.dart' show esperarNumeroCasa;
import '../theme/fuego_tokens.dart';

/// Una ganancia que vuela: la etiqueta (mini), su valor visible y el
/// fuego que suma. `amount == 0` = epílogo (relato ya cobrado en
/// vivo): se cuenta, NO vuela (v14.41).
class BrasaChipData {
  final String label; // «HORAS SIN MÓVIL»
  final String sub; // «7 h»
  final int amount; // +4
  const BrasaChipData(this.label, this.sub, this.amount);
}

class BrasaFlight extends StatefulWidget {
  /// v14.62 · §C EL COLOR DEL ESTADO FINAL — cuando el ritual sabe
  /// el color que el contador TENDRÁ al cobrar (FireLeyColor), el
  /// «+N» de los chips nace YA de él (la continuidad cromática vive
  /// en TODOS los caminos de pases/desbloqueo, no sólo en el
  /// cinemático). Null = el canon ámbar de siempre.
  final Color? colorFinal;
  /// Las ganancias del ritual.
  final List<BrasaChipData> chips;

  /// El valor ACTUAL del fuego (arranque del rodillo).
  final int fromValue;

  /// Centro REAL del número (medido en vivo: zonas.fireDigit.center).
  final Offset target;

  /// La llama (el ancla del vuelo). Null: origen discreto bajo el
  /// número (premios sueltos).
  final Rect? flame;

  /// El commit: pagar el fuego real (al congelarse el rodillo final).
  final Future<void> Function() onCommit;

  /// Fin del ritual — la casa retira la overlay.
  final VoidCallback onDone;

  /// El WebView de la casa — EL RELEVO INVISIBLE: esperar al «.n»
  /// nuevo antes de soltar el rodillo (el número jamás regresa).
  final WebViewController? casa;

  /// Título diminuto (opcional): «EL FUEGO DEL DÍA».
  final String? titulo;

  /// El pie del relato (opcional): «DÍA 12 DE TU CAMINO · RACHA 4».
  final String? pie;

  const BrasaFlight({
    super.key,
    required this.chips,
    required this.fromValue,
    required this.target,
    required this.onCommit,
    required this.onDone,
    this.flame,
    this.casa,
    this.titulo,
    this.pie,
    this.colorFinal,
  });

  @override
  State<BrasaFlight> createState() => _BrasaFlightState();
}

class _BrasaFlightState extends State<BrasaFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _m;

  /// La línea de tiempo (ms): nace(i) · despega(i) · aterriza(i).
  late final List<double> _nace;
  late final List<double> _despega; // -1 = no vuela (epílogo)
  late final List<double> _aterriza; // -1 = no vuela
  late final double _tCommit; // último aterrizaje + su rodillo
  late final double _tFin;

  final List<_Brasa> _brasas = []; // la estela
  double _lastSpawn = -1;

  bool _committed = false;
  int _impactos = 0; // impactos YA disparados

  // ── La coreografía (ms) ──
  static const _kNace = 350; // el primer chip nace
  static const _kHueco = 460; // entre chips que vuelan
  static const _kPop = 160; // el pop
  static const _kVuelo = 620; // la Bézier del tour
  static const _kRodillo = 360; // el dígito rueda por impacto
  static const _kCierre = 900; // aura final + disipación

  @override
  void initState() {
    super.initState();
    var total = (_kNace + _kVuelo + _kRodillo + _kCierre).toDouble();
    _nace = [];
    _despega = [];
    _aterriza = [];
    var t = _kNace.toDouble();
    var vuelan = 0;
    for (final c in widget.chips) {
      _nace.add(t);
      if (c.amount > 0) {
        _despega.add(t + _kHueco - _kVuelo);
        _aterriza.add(t + _kHueco);
        t += _kHueco;
        vuelan++;
        total = math.max(
            total, t + _kRodillo + _kCierre - (_kHueco - _kVuelo - 0));
      } else {
        _despega.add(-1);
        _aterriza.add(-1);
      }
    }
    // el último aterrizaje + su rodillo = el commit
    final lastAterrizaje =
        _aterriza.lastWhere((x) => x > 0, orElse: () => (_kNace + _kVuelo).toDouble());
    _tCommit = lastAterrizaje + _kRodillo;
    _tFin = lastAterrizaje + _kRodillo + _kCierre;
    _m = AnimationController(
        vsync: this, duration: Duration(milliseconds: _tFin.ceil()));
    _m.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) widget.onDone();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _m.forward();
    });
  }

  @override
  void dispose() {
    kBonusOdometer.value = const DdpOdometerState.off();
    _m.dispose();
    super.dispose();
  }

  // ═══ LA GEOMETRÍA ═══

  /// El origen del chip i: junto a la llama si la hay; si no, discreto
  /// bajo el número. Columna de paso 30 px.
  Offset _origen(int i) {
    final mid = (widget.chips.length - 1) / 2;
    return widget.flame != null
        ? Offset(widget.flame!.center.dx - 96,
            widget.flame!.center.dy + (i - mid) * 30)
        : Offset(widget.target.dx - 118,
            widget.target.dy + 118 + (i - mid) * 30);
  }

  /// LA BÉZIER DEL TOUR (ddp_bonus_flight): cuna → control (arco
  /// elegante) → número. La misma curva que el Director ama.
  Offset _vueloPos(double e, Offset from) {
    final to = widget.target;
    final control = Offset(
      (from.dx + to.dx) / 2 - 46,
      (from.dy + to.dy) / 2 + 26,
    );
    final mt = 1 - e;
    return Offset(
      mt * mt * from.dx + 2 * mt * e * control.dx + e * e * to.dx,
      mt * mt * from.dy + 2 * mt * e * control.dy + e * e * to.dy,
    );
  }

  // ═══ EL RITMO ═══

  void _tocar() {
    // TAP = ACELERAR: salta a un paso del cobro — los chips restantes
    // aterrizan YA y el rodillo corre al total.
    if (_m.value * _tFin < _tCommit - 60) {
      _m.value = (_tCommit - 60) / _tFin;
    }
  }

  /// El rodillo del impacto i: desde → desde+N en _kRodillo ms.
  void _rodarImpacto(int i) {
    final c = widget.chips[i];
    final desde = widget.fromValue +
        widget.chips.sublist(0, i).fold<int>(0, (s, x) => s + x.amount);
    final hasta = math.min(100, desde + c.amount);
    kBonusOdometer.value = DdpOdometerState(desde, hasta, 0.0);
    Future<void>(() async {
      // el rodillo corre en el lienzo del proxy (nada aquí repeinta
      // la casa): 12 ms de aire y la progresión easeOutQuint.
      const paso = 34; // ms por fotograma del rodillo
      for (var t = paso; t <= _kRodillo; t += paso) {
        if (!mounted) return;
        final raw = (t / _kRodillo).clamp(0.0, 1.0);
        final p = 1 - math.pow(1 - raw, 5).toDouble();
        kBonusOdometer.value = DdpOdometerState(desde, hasta, p);
        await Future<void>.delayed(const Duration(milliseconds: paso));
      }
      if (mounted) {
        kBonusOdometer.value = DdpOdometerState(desde, hasta, 1.0);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      // La casa queda VISIBLE; el tap (en cualquier hueco) acelera.
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _tocar,
        child: AnimatedBuilder(
          animation: _m,
          builder: (context, _) => _escena(_m.value * _tFin),
        ),
      ),
    );
  }

  Widget _escena(double ms) {
    final total = widget.chips.fold<int>(0, (s, c) => s + c.amount);
    final nVuelan = widget.chips.where((c) => c.amount > 0).length;
    final children = <Widget>[];

    // ── LOS IMPACTOS: rodillo + háptica (idempotentes) ──
    for (var i = 0; i < widget.chips.length; i++) {
      if (_aterriza[i] < 0) continue;
      if (ms >= _aterriza[i] && _impactos <= i) {
        _impactos = i + 1;
        HapticFeedback.lightImpact();
        if (_impactos == nVuelan) {
          // el último: el «clac» de la moneda (Vibrator nativo)
          HapticFeedback.mediumImpact();
          HapticService.pattern(const [0, 22, 46, 30]).catchError((_) {});
        }
        _rodarImpacto(i);
      }
    }

    // ── EL COMMIT: el rodillo final se clava y el fuego se paga ──
    if (ms >= _tCommit && !_committed) {
      _committed = true;
      // v17.2.0 · EL COMMIT JAMÁS CUELGA EL RODILLO — un pago lento o
      // colgado (un WebView ocupado, un canal que no vuelve) dejaba
      // la overlay viva y el número congelado PARA SIEMPRE encima de
      // cualquier vista de la casa (la denuncia del dueño: «el 52 se
      // filtra al cajón»). Techo de 8 s + finally: el rodillo se
      // apaga SIEMPRE; el relevo honrado sigue mandando cuando todo
      // va bien (el camino normal dura milisegundos).
      Future<void>(() async {
        try {
          await widget.onCommit()
              .timeout(const Duration(seconds: 8));
          await esperarNumeroCasa(
              widget.casa, math.min(100, widget.fromValue + total));
        } catch (_) {
          // el pago seguirá su curso en su servicio; el rodillo no
          // puede quedar rehén del puente.
        } finally {
          kBonusOdometer.value = const DdpOdometerState.off();
        }
      });
    }

    // ── EL TÍTULO (mini, sobre el vuelo) ──
    if (widget.titulo != null && ms < _tCommit + 600) {
      final op = ms < 300
          ? Curves.easeOut.transform(ms / 300)
          : (ms > _tCommit + 200
              ? 1 -
                  Curves.easeIn.transform(
                      ((ms - _tCommit - 200) / 400).clamp(0.0, 1.0))
              : 1.0);
      children.add(Positioned(
        top: widget.target.dy - 208,
        left: 0,
        right: 0,
        child: Center(
          child: Opacity(
            opacity: op.clamp(0.0, 1.0),
            child: Text(widget.titulo!,
                style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 15,
                    letterSpacing: 3.5,
                    color: FColors.pearl,
                    shadows: [
                      const Shadow(color: Color(0xB3E0421B), blurRadius: 12),
                    ])),
          ),
        ),
      ));
    }

    // ── EL PIE (el relato: una línea mini) ──
    if (widget.pie != null && ms > 600) {
      final op = ms < 900
          ? Curves.easeOut.transform((ms - 600) / 300)
          : (ms > _tFin - 500
              ? 1 -
                  Curves.easeIn.transform(
                      ((ms - (_tFin - 500)) / 500).clamp(0.0, 1.0))
              : 1.0);
      children.add(Positioned(
        bottom: 132,
        left: 24,
        right: 24,
        child: Center(
          child: Opacity(
            opacity: op.clamp(0.0, 1.0),
            child: Text(widget.pie!,
                style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 7.5,
                    letterSpacing: 1.6,
                    color: Color(0x99EDEDED))),
          ),
        ),
      ));
    }

    // ── LOS CHIPS: nacer → esperar → volar → fundirse ──
    for (var i = 0; i < widget.chips.length; i++) {
      final c = widget.chips[i];
      if (ms < _nace[i]) continue;
      final from = _origen(i);
      var pos = from;
      var escala = 1.0;
      var op = 1.0;
      final vuelaDesde = _despega[i];
      if (vuelaDesde < 0 || ms < vuelaDesde) {
        // nace (y espera su turno): pop easeOutBack
        final pop = ((ms - _nace[i]) / _kPop).clamp(0.0, 1.0);
        escala = .6 + .4 * Curves.easeOutBack.transform(pop);
        if (vuelaDesde < 0 && ms > _tCommit) {
          // el epílogo se disipa con el final
          op = 1 -
              Curves.easeIn.transform(
                  ((ms - _tCommit) / _kCierre).clamp(0.0, 1.0));
        }
      } else {
        final raw = ((ms - vuelaDesde) / _kVuelo).clamp(0.0, 1.0);
        final e = Curves.easeInOutCubic.transform(raw);
        pos = _vueloPos(e, from);
        escala = 0.9 + 0.45 * e;
        op = e > 0.88
            ? (1 - Curves.easeIn.transform((e - 0.88) / 0.12)).clamp(0.0, 1.0)
            : 1.0;
        // la estela del chip en vuelo
        if (raw < 1 && (_lastSpawn < 0 || raw - _lastSpawn > 0.05)) {
          _lastSpawn = raw;
          _brasas.add(_Brasa(pos, ms));
          if (_brasas.length > 30) _brasas.removeAt(0);
        }
      }
      if (op <= 0.01) continue;
      children.add(Positioned(
        left: pos.dx,
        top: pos.dy,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: Opacity(
            opacity: op,
            child: Transform.scale(
              scale: escala,
              child: _ChipMini(chip: c, colorFinal: widget.colorFinal),
            ),
          ),
        ),
      ));
    }

    // ── LA LUZ: estela + anillos de impacto + aura final (UN painter) ──
    final primerAterrizaje = _aterriza.firstWhere((x) => x > 0,
        orElse: () => (_kNace + _kVuelo).toDouble());
    final lightT = (ms >= primerAterrizaje)
        ? ((ms - primerAterrizaje) / math.max(1, _tFin - primerAterrizaje))
            .clamp(0.0, 1.0)
        : -1.0;
    children.insert(
      0,
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _LuzPainter(
              centro: widget.target,
              brasas: List.of(_brasas),
              impacts: _aterriza.where((x) => x > 0).toList(),
              ms: ms,
              lightT: lightT,
            ),
          ),
        ),
      ),
    );

    return Stack(clipBehavior: Clip.none, children: children);
  }
}

/// El chip: etiqueta mini (mono) · «+N» Bebas ámbar con doble glow.
class _ChipMini extends StatelessWidget {
  final BrasaChipData chip;

  /// v14.62 · §C el color del estado final (o null = el canon).
  final Color? colorFinal;
  const _ChipMini({required this.chip, this.colorFinal});

  @override
  Widget build(BuildContext context) {
    // v14.52 · NÚMERO SÓLO (orden del Director: «quita el texto que
    // sale en el fuego que ganas al volver en los pases» — y la
    // hora viva igual: el fuego brilla solo): sin etiqueta no hay
    // línea mini, no hay « · » huérfano — sólo el +N con su estela.
    final conTexto =
        (chip.label.isNotEmpty) || (chip.sub.isNotEmpty);
    // v14.62 · §C — el triple resplandor del canon, derivado del
    // color de llegada cuando se conoce (la MISMA estructura del
    // ChipPlusX del motor: honda · viva · blanca).
    final base = colorFinal ?? FColors.ember;
    final honda = Color.lerp(base, Colors.black, 0.38)!;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (conTexto) ...[
        Text('${chip.label} · ${chip.sub}',
            style: const TextStyle(
                fontFamily: 'JetBrainsMono',
                fontSize: 6.5,
                letterSpacing: 1.1,
                color: Color(0xCCF4E9D0))),
        const SizedBox(height: 3),
      ],
      Text('+${chip.amount}',
          style: TextStyle(
            fontFamily: 'BebasNeue',
            fontSize: 26,
            letterSpacing: 1,
            color: Color.lerp(base, Colors.white, 0.18)!,
            shadows: colorFinal == null
                ? [
                    Shadow(color: Color(0xE6E0421B), blurRadius: 14),
                    Shadow(color: FColors.flameAt(0.5), blurRadius: 30),
                    Shadow(color: FColors.mist(0.4), blurRadius: 8),
                  ]
                : [
                    Shadow(
                        color: honda.withValues(alpha: 0.9), blurRadius: 14),
                    Shadow(
                        color: base.withValues(alpha: 0.5), blurRadius: 30),
                    Shadow(color: FColors.mist(0.4), blurRadius: 8),
                  ],
          )),
    ]);
  }
}

/// Una brasa de la estela.
class _Brasa {
  final Offset pos;
  final double bornMs;
  final double driftX;
  final double driftY;
  final double size;
  _Brasa(this.pos, this.bornMs)
      : driftX = (DateTime.now().microsecondsSinceEpoch % 17 - 8) / 8.0,
        driftY = -(0.5 + (DateTime.now().microsecondsSinceEpoch % 13) / 13.0),
        size = 2.2 + (DateTime.now().microsecondsSinceEpoch % 21) / 10.5;
}

/// LA LUZ — estela de brasas + anillos de impacto + aura del final.
/// Un solo painter tras un RepaintBoundary: la casa no se repinta
/// jamás por su culpa (composición pura, 60 fps).
class _LuzPainter extends CustomPainter {
  final Offset centro;
  final List<_Brasa> brasas;
  final List<double> impacts;
  final double ms;
  final double lightT;

  _LuzPainter({
    required this.centro,
    required this.brasas,
    required this.impacts,
    required this.ms,
    required this.lightT,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // ── la estela ──
    for (final b in brasas) {
      final life = ((ms - b.bornMs) / 620.0).clamp(0.0, 1.0);
      if (life >= 1.0) continue;
      final alpha = (1 - life) * (1 - life) * 0.9;
      final c = Offset(
        b.pos.dx + b.driftX * 10 * life,
        b.pos.dy + b.driftY * 16 * life,
      );
      final r = b.size * (1 - 0.45 * life);
      final rect = Rect.fromCircle(center: c, radius: r * 3.2);
      final p = Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFD24A).withValues(alpha: alpha),
          FColors.flame.withValues(alpha: alpha * 0.45),
          Colors.transparent,
        ], stops: const [
          0.0,
          0.42,
          1.0
        ]).createShader(rect);
      canvas.drawOval(rect, p);
    }

    // ── los anillos de impacto (uno por chip, al aterrizar) ──
    for (final tA in impacts) {
      final d = (ms - tA) / 700.0;
      if (d < 0 || d >= 1) continue;
      final ft = Curves.easeOutCubic.transform(d);
      final ringR = 26 + 96 * ft;
      final a = (1 - ft) * (1 - ft) * 0.66;
      if (a > 0.01) {
        canvas.drawCircle(
          centro,
          ringR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 * (1 - ft) + 0.7
            ..color = FColors.ember.withValues(alpha: a),
        );
      }
    }

    if (lightT < 0) return;

    // ── el aura final: envuelve el número, respira y se disuelve ──
    if (lightT < 0.85) {
      final auraT = (lightT / 0.85).clamp(0.0, 1.0);
      final intensity = (lightT < 0.15)
          ? Curves.easeOut.transform(lightT / 0.15)
          : (1 -
              Curves.easeIn.transform(
                  ((lightT - 0.15) / 0.70).clamp(0.0, 1.0)));
      final auraR = 74 + 30 * auraT;
      final auraAlpha = 0.5 * intensity;
      if (auraAlpha > 0.01) {
        final rect = Rect.fromCircle(center: centro, radius: auraR * 2.2);
        final p = Paint()
          ..shader = RadialGradient(colors: [
            FColors.ember.withValues(alpha: auraAlpha),
            FColors.flame.withValues(alpha: auraAlpha * 0.42),
            FColors.flame.withValues(alpha: auraAlpha * 0.14),
            Colors.transparent,
          ], stops: const [
            0.0,
            0.32,
            0.62,
            1.0
          ]).createShader(rect);
        canvas.drawOval(rect, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LuzPainter old) =>
      old.ms != ms || old.lightT != lightT;
}
