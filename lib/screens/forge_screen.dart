// lib/screens/forge_screen.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v5.14.0 «FORJA-V» — LA FORJA: EL MARTILLO DIARIO.
//
// FUENTE: El Arsenal Oscuro v1.0, §6.1 y Tabla 7 del capítulo 7:
// «La forja está caliente. Un golpe, un resultado: nadie — ni
// usted — sabe lo que saldrá.»
//
// EL RITUAL (una tirada por día, al cerrar el primer bloque de
// foco — la pantalla del monje navega aquí al completarse):
//   • UN toque = UN golpe de martillo. Sin botones extra, sin
//     confirmaciones: la anticipación no se entrevista.
//   • El golpe cae (háptica pesada + chispas) y el resultado se
//     revela: común (+2..+6 fuego), raro (cosmético de 24 h) o
//     ultra-raro (PLUMA DE FÉNIX — la recompensa-historia).
//
// TRANSPARENCIA (el candado de la casa): las probabilidades van
// ESCRITAS en la pantalla — 70/25/5, sin dinero, generador
// auditable. «La transparencia es la última arma y la más
// incómoda» (Arsenal §9). Google Play exige publicar las odds de
// las cajas de premios: aquí no hay caja que abrir — se publican
// igual. El test del titular lo pasa por construcción.
//
// Lugar: lib/screens/forge_screen.dart
// ─────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/fire_service.dart';
import '../services/fire_forge.dart';
import '../services/haptic_service.dart';
import '../widgets/count_up.dart';
import '../theme/fuego_tokens.dart';

class ForgeScreen extends StatefulWidget {
  const ForgeScreen({super.key});

  @override
  State<ForgeScreen> createState() => _ForgeScreenState();
}

class _ForgeScreenState extends State<ForgeScreen>
    with SingleTickerProviderStateMixin {
  /// 0 = esperando el golpe · 1 = golpeando · 2 = resultado.
  int _phase = 0;
  ForgeResult? _result;

  late final AnimationController _strike;

  @override
  void initState() {
    super.initState();
    _strike = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _strike.addListener(() {
      if (_strike.isCompleted && mounted && _phase == 1) {
        setState(() => _phase = 2);
      }
    });
  }

  @override
  void dispose() {
    _strike.dispose();
    super.dispose();
  }

  Future<void> _golpear() async {
    if (_phase != 0) return;
    final fire = context.read<FireService>();
    // La tirada se sella ANTES de la animación: lo que cae, cae.
    final result = await fire.strikeHammer();
    if (!mounted) return;
    if (result == null) {
      // Guard de seguridad: el martillo ya golpeó hoy (p. ej. la
      // pantalla se reabrió). Mostrar el estado sin gastar nada.
      setState(() => _phase = 2);
      return;
    }
    setState(() {
      _result = result;
      _phase = 1;
    });
    // Háptica pesada: el golpe SE SIENTE en la muñeca.
    HapticService.axe();
    _strike.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Column(
            children: [
              const Spacer(flex: 2),
              if (_phase == 0) ..._espera(),
              if (_phase == 1) ..._golpe(),
              if (_phase == 2) ..._resultado(fire),
              const Spacer(flex: 2),
              // TRANSPARENCIA: la tabla publicada (Arsenal §9 —
              // «la transparencia es la última arma»). Sin caja
              // que abrir: las odds se enseñan ANTES de golpear.
              Text(
                '${FireForge.comunPercent} % fuego · '
                '${FireForge.raroPercent} % cosmético de 24 h · '
                '${FireForge.plumaPercent} % pluma — sin dinero, '
                'generador auditable',
                textAlign: TextAlign.center,
                style:       TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink3,
                  height: 1.6,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FASE 0: la forja espera ──────────────────────────────────────
  List<Widget> _espera() {
    return [
            Icon(
        Icons.hardware,
        color: FColors.ink2,
        size: 30,
      ),
      const SizedBox(height: 24),
            Text(
        'LA FORJA',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          letterSpacing: 6,
          color: FColors.ink,
        ),
      ),
      const SizedBox(height: 20),
            Text(
        'La forja está caliente.\n'
        'Un golpe, un resultado:\n'
        'nadie — ni usted — sabe lo que saldrá.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          color: FColors.ink2,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 40),
      GestureDetector(
        onTap: _golpear,
        child: Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: FColors.ember.withOpacity(0.35),
              width: 1,
            ),
          ),
          child:       Center(
            child: Text(
              'GOLPEAR',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                letterSpacing: 4,
                color: FColors.ember,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
            Text(
        'una tirada al día · la forja llama al cerrar el foco',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w400,
          color: FColors.ink3,
          letterSpacing: 1,
        ),
      ),
      // v6.3.0 (AUDITORÍA · SALIDA INVISIBLE): tras pushReplacement
      // desde el monje, esta pantalla no tenía NINGUNA salida visible
      // — solo el gesto del sistema (y en algunos launchers, ni eso).
      // La puerta abierta explícita, mismo patrón de la redención.
      const SizedBox(height: 28),
      TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child:       Text(
          'Volver sin golpear · la tirada sigue ahí',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: FColors.ink3,
            letterSpacing: 0.5,
          ),
        ),
      ),
    ];
  }

  // ─── FASE 1: el golpe cae ──────────────────────────────────────────
  List<Widget> _golpe() {
    return [
      AnimatedBuilder(
        animation: _strike,
        builder: (_, __) {
          // El martillo sube (0→0.4) y cae con fuerza (0.4→0.7);
          // la chispa estalla al impacto (0.7→1).
          final t = _strike.value;
          final raising = t < 0.4;
          final impact = t >= 0.68 && t < 0.85;
          final angle = raising
              ? -t / 0.4 * 0.9 // se alza hasta 51 grados
              : (t < 0.68
                  ? -0.9 + (t - 0.4) / 0.28 * 0.9 // cae
                  : 0.0);
          final spark = impact ? (t - 0.68) / 0.17 : (t >= 0.85 ? 1.0 : 0.0);
          return SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // La chispa del impacto.
                if (spark > 0)
                  Container(
                    width: 40 + spark * 140,
                    height: 40 + spark * 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: FColors.ember
                            .withOpacity((1 - spark) * 0.6),
                        width: 1.5,
                      ),
                    ),
                  ),
                // El yunque (la base de la forja).
                Container(
                  width: 120,
                  height: 14,
                  margin: const EdgeInsets.only(top: 70),
                  decoration: BoxDecoration(
                    color: FColors.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // El martillo.
                Transform.translate(
                  offset: const Offset(0, -10),
                  child: Transform.rotate(
                    angle: angle,
                    alignment: const Alignment(0.8, 0.9),
                    child:       Icon(
                      Icons.hardware,
                      color: FColors.ink,
                      size: 54,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      const SizedBox(height: 24),
            Text(
        '…',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w200,
          color: FColors.ink3,
          letterSpacing: 6,
        ),
      ),
    ];
  }

  // ─── FASE 2: el resultado ──────────────────────────────────────────
  List<Widget> _resultado(FireService fire) {
    final r = _result;
    // Guard: pantalla reabierta sin tirada (el martillo ya golpeó).
    if (r == null) {
      return [
              Icon(Icons.hardware, color: FColors.ink3, size: 30),
        const SizedBox(height: 20),
              Text(
          'LA FORJA YA GOLPEÓ HOY',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            letterSpacing: 4,
            color: FColors.ink2,
          ),
        ),
        const SizedBox(height: 14),
              Text(
          'Una tirada al día. La forja volverá a llamarte\n'
          'cuando cierres el primer bloque de foco de mañana.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: FColors.ink3,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 30),
        _volver(),
      ];
    }

    switch (r.prize) {
      case ForgePrize.comun:
        return [
          const SizedBox(height: 8),
          CountUp(
            value: r.fireGain,
            prefix: '+',
            duration: const Duration(milliseconds: 900),
            style:       TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w200,
              letterSpacing: -2,
              color: FColors.ember,
            ),
          ),
          const SizedBox(height: 10),
                Text(
            'DE FUEGO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 4,
              color: FColors.ink2,
            ),
          ),
          const SizedBox(height: 22),
                Text(
            'El salario honesto: la forja paga\n'
            'y mañana vuelve a llamar.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: FColors.ink2,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 30),
          _volver(),
        ];

      case ForgePrize.raro:
        return [
          Icon(
            r.cosmeticId == 'rescoldoFenix'
                ? Icons.local_fire_department
                : Icons.auto_awesome,
            color: FColors.ember,
            size: 34,
          ),
          const SizedBox(height: 22),
                Text(
            'PREMIO RARO',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 4,
              color: FColors.ink2,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${FireForge.cosmetics[r.cosmeticId] ?? r.cosmeticId}\n'
            '— durante 24 horas, tu llama lo lleva puesto.',
            textAlign: TextAlign.center,
            style:       TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              color: FColors.ink,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 14),
                Text(
            'El estatus visible y efímero: la escasez\n'
            'la pone el tiempo, no el precio.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: FColors.ink3,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 30),
          _volver(),
        ];

      case ForgePrize.pluma:
        return [
                Icon(
            Icons.auto_awesome,
            color: FColors.gold,
            size: 40,
          ),
          const SizedBox(height: 22),
                Text(
            'PLUMA DE FÉNIX',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              letterSpacing: 4,
              color: FColors.gold,
            ),
          ),
          const SizedBox(height: 18),
                Text(
            'La recompensa-historia: la que se cuenta\n'
            'y la que se recuerda. Guarda esta pluma —\n'
            'el día que tus brasas se enfríen, una sola\n'
            'vez, las devuelve a la ventana de 48 horas.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: FColors.ink,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 14),
                Text(
            'Solo puede llevarse una. Si la forja la canta\n'
            'otra vez, pagará el premio raro en su lugar.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: FColors.ink3,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 30),
          _volver(),
        ];
    }
  }

  Widget _volver() {
    return GestureDetector(
      onTap: () => Navigator.of(context).maybePop(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.ink, width: 0.5),
        ),
        child:       Text(
          'VOLVER AL FUEGO',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: FColors.ink,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
