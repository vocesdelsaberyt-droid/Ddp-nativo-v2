// lib/widgets/count_up.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.8.0 — COUNT-UP: el número que SUBE.
//
// NEUROCIENCIA (juice de videojuego · “number go up”):
// Un número que aparece de golpe es un dato. Un número que CUENTA
// hacia arriba es una recompensa VISIBLE — el progreso se percibe
// como movimiento propio (efeito de “logro en marcha”). Es el mismo
// truco de los contadores de Duolingo/Strava: la animación dura lo
// justo (600-900 ms) para que el cerebro registre CRECIMIENTO sin
// irritar a la 3ª vez (respeto al ritmo de re-comprensión).
//
// Curva: Curves.easeOutCubic — despegue rápido, aterrizaje suave
// (la desaceleración final es lo que hace “sabroso” el aterrizaje
// del número; linear se siente robótico).
//
// Sin librerías: 1 widget, cero dependencias, ~100 líneas.
// ─────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

class CountUp extends StatefulWidget {
  /// Valor objetivo (int). Al cambiar, anima desde el valor anterior.
  final int value;

  /// Estilo del número.
  final TextStyle style;

  /// Duración de la animación (default 800 ms — el punto dulce).
  final Duration duration;

  /// Prefijo/sufijo opcionales (p. ej. '%' o '#').
  final String prefix;
  final String suffix;

  const CountUp({
    super.key,
    required this.value,
    required this.style,
    this.duration = const Duration(milliseconds: 800),
    this.prefix = '',
    this.suffix = '',
  });

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _anim;
  int _from = 0;

  @override
  void initState() {
    super.initState();
    _from = 0;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _anim = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    // Primera aparición: cuenta desde 0 SIEMPRE (momento de gloria).
    _controller.forward();
  }

  @override
  void didUpdateWidget(CountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = oldWidget.value;
      _controller.duration = widget.duration;
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final current =
            (_from + (widget.value - _from) * _anim.value).round();
        return Text(
          '${widget.prefix}$current${widget.suffix}',
          style: widget.style,
        );
      },
    );
  }
}
