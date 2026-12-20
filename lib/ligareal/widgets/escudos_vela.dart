// lib/ligareal/widgets/escudos_vela.dart
// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v17.4.1 · FASE 5 · LA VELA DE LOS ESCUDOS — la piel del pase flotante.
// ─────────────────────────────────────────────────────────────────────────────
// Misma vela, misma ley: la Liga se ve DETRÁS (velo gris translúcido, su fuego
// respira al fondo); la vela absorbe toda interacción (AbsorbPointer real —
// el test escudos_guard_v1612 lo exige) y ofrece sus dos puertas honestas.
// Lo nuevo es la PIEL: la composición del pase flotante — tarjeta de cristal
// con filete de oro y orlas en las esquinas, sello-candado en medallón con
// halo que respira, chips de permiso con su micro-explicación y píldora de
// estado, CTA dorado con el brillo que barre (el del pase, 3,4 s) y escala
// 0,985 al pulsar (la ley táctil de las filas del oro). Sin urgencias falsas,
// sin culpa: el valor de los escudos, explicado — y ahora, vestido de gala.
//
// v17.4.1 · LAS 10 REGLAS DEL DUEÑO, respetadas:
//  1-3. La vela sólo nace si faltan escudos (el gate vive en LigaScreen:
//       _velaEscudos, releído del SISTEMA por el canal nativo); concedidos,
//       desaparece por completo y la memoria del verificado (v17.2.0) mata
//       el candado fantasma. El halo sólo respira MIENTRAS la vela existe.
//  4.   Al volver de Ajustes, didChangeAppLifecycleState(resumed) releé.
//  5.   ACTIVO / PENDIENTE por escudo: éstos son permisos de Ajustes (no hay
//       denegación permanente de runtime) — honestidad antes que teatro.
//  6.   Cada escudo lleva su micro-explicación EN el chip.
//  7.   Sólo las dos autorizaciones se piden (y la tarjeta lo dice).
//  8.   El bloqueo integral ES el canon v15.19.3 (test adversarial).
//  9.   Fallo de lectura → vela puesta (fail-closed, en LigaScreen).
// 10.   Columna con scroll, tarjeta maxWidth y chips elásticos.
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/tokens.dart' as liga;
import '../../theme/fuego_tokens.dart';

/// La verdad de los escudos (la escriben las pantallas que leen el
/// estado REAL del sistema por el canal nativo — nunca un flag rancio).
class Escudos {
  static bool overlay = true;
  static bool usage = true;
  static bool get completos => overlay && usage;

  /// Los pendientes, en el orden del canon.
  static List<String> get pendientes => [
        if (!overlay) 'EL VELO',
        if (!usage) 'LOS OJOS',
      ];

  static Future<void> releer() async {
    // v16.2.0: la lectura real vive en las pantallas (canal nativo).
  }
}

/// La vela sobre la Liga: bloqueo funcional (AbsorbPointer) con las
/// dos únicas salidas — ACTIVAR MIS ESCUDOS o volver a la casa.
class EscudosVela extends StatefulWidget {
  const EscudosVela({super.key, required this.onActivar, required this.onSalir});

  final VoidCallback onActivar;
  final VoidCallback onSalir;

  @override
  State<EscudosVela> createState() => _EscudosVelaState();
}

class _EscudosVelaState extends State<EscudosVela>
    with TickerProviderStateMixin {
  late final AnimationController _in;
  late final AnimationController _halo;
  late final AnimationController _barrido;
  bool _porQue = false;
  bool _haloDecidido = false;

  @override
  void initState() {
    super.initState();
    _in = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _halo = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    // v17.4.1 · EL BRILLO DEL PASE — la banda de luz que cruza el CTA
    // cada 3,4 s (la del pase del oro: reposa, barre, reposa). Nace
    // con la vela y muere con ella.
    _barrido = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    _in.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_haloDecidido) return;
    _haloDecidido = true;
    // El teatro respira… salvo que el sistema pida calma.
    final calmado = MediaQuery.of(context).disableAnimations;
    if (!calmado) {
      _halo.repeat(reverse: true);
      _barrido.repeat();
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _halo.dispose();
    _barrido.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final calmado = MediaQuery.of(context).disableAnimations;
    final curve = CurvedAnimation(parent: _in, curve: Curves.easeOutCubic);
    return Positioned.fill(
      child: Semantics(
        // v16.2.2 · F4.2 (P0-1, revert del fix v16.2.1): el texto
        // COMPLETO vive aquí; el parcial del typewriter va en su
        // propio ExcludeSemantics y los botones respiran.
        container: true,
        label: 'La Liga necesita tus escudos. Los escudos son las dos '
            'autorizaciones que hacen posible la competición: mostrar el '
            'tablero sobre cualquier pantalla y medir el uso real. Botón '
            'principal: activar mis escudos.',
        child: AnimatedBuilder(
          animation: _in,
          builder: (context, _) => Opacity(
            opacity: curve.value,
            child: Stack(
              children: [
                // EL VELO — gris translúcido: la Liga sigue viéndose.
                AbsorbPointer(
                  absorbing: true,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                        sigmaX: calmado ? 2.4 : 3.2, sigmaY: calmado ? 2.4 : 3.2),
                    child: Container(color: const Color(0x660A0B0D)),
                  ),
                ),
                SafeArea(
                  child: Stack(
                    children: [
                      Positioned(
                        top: 8,
                        left: 6,
                        child: IconButton(
                          tooltip: 'Volver a la casa',
                          onPressed: widget.onSalir,
                          icon: const Icon(Icons.arrow_back_ios_new,
                              size: 18, color: Color(0xFF9A958B)),
                        ),
                      ),
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 34, vertical: 24),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            // v17.4.1 · LA CARTA ENTRA COMO EL PASE: escala
                            // 0,94→1 y asciende 12 px, con el velo fundiendo
                            // (misma curva, 260 ms — la entrada del canon).
                            child: Transform.translate(
                              offset: Offset(0, 12 * (1 - curve.value)),
                              child: Transform.scale(
                                scale: 0.94 + 0.06 * curve.value,
                                child: _CartaPase(
                                  calmado: calmado,
                                  halo: calmado
                                      ? const AlwaysStoppedAnimation(0.5)
                                      : _halo.view,
                                  barrido: _barrido,
                                  porQue: _porQue,
                                  onPorQue: () =>
                                      setState(() => _porQue = !_porQue),
                                  onActivar: widget.onActivar,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// LA CARTA DEL PASE — cristal oscuro con filete de oro, aliento radial
/// que respira en lo alto, orlas en las esquinas (la firma del pase
/// flotante) y el contenido del canon dentro, en su orden exacto.
class _CartaPase extends StatelessWidget {
  const _CartaPase({
    required this.calmado,
    required this.halo,
    required this.barrido,
    required this.porQue,
    required this.onPorQue,
    required this.onActivar,
  });

  final bool calmado;
  final Animation<double> halo;
  final Animation<double> barrido;
  final bool porQue;
  final VoidCallback onPorQue;
  final VoidCallback onActivar;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      // v17.4.1 · SU PROPIA CAPA: el aliento y el brillo repintan la
      // carta, no el velo ni la Liga detrás (la lección del +5).
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // EL CUERPO — cristal casi opaco para leer sobre el blur.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xF20B0C0E),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: liga.F.glassBorderStrong, width: .8),
                ),
              ),
            ),
            // EL ALIENTO — el resplandor radial del pase (75%×130% desde
            // arriba), respirando con el halo del candado.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: halo,
                  builder: (context, _) => CustomPaint(
                    painter: _AlientoPintor(aliento: halo.value),
                  ),
                ),
              ),
            ),
            // LAS ORLAS — las esquinas firmadas del pase flotante.
            const Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _OrlasPintor())),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  RepaintBoundary(
                    child: _Sello(
                      halo: calmado
                          ? const AlwaysStoppedAnimation(0.5)
                          : halo,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _Titulo(),
                  const SizedBox(height: 12),
                  const Text(
                    'La competición respira cuando sus protecciones velan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      letterSpacing: 1.6,
                      color: Color(0xFFB8934A),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _FilaEscudos(),
                  const SizedBox(height: 10),
                  // v17.4.1 · LA HONESTIDAD VESTIDA — la promesa del
                  // pase: sólo dos autorizaciones, nada más se pide.
                  const Text(
                    'SÓLO ESTAS DOS AUTORIZACIONES · NADA MÁS SE PIDE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: liga.F.fontMono,
                      fontSize: 7,
                      letterSpacing: 1.2,
                      height: 1.5,
                      color: Color(0xFF8A857B),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _AbrirOro(
                    calmado: calmado,
                    barrido: barrido,
                    onActivar: onActivar,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: onPorQue,
                    child: const Text(
                      '¿POR QUÉ LOS NECESITAMOS?',
                      style: TextStyle(
                        fontSize: 11.5,
                        letterSpacing: 1.4,
                        color: Color(0xFF9A958B),
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: Duration(milliseconds: calmado ? 0 : 240),
                    crossFadeState: porQue
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox(
                        width: double.infinity, height: 0),
                    secondChild: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: FColors.mist(0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: const Color(0x1FE8C47A)),
                      ),
                      child: const Text(
                        'Los escudos son las dos llaves que hacen '
                        'posible la Liga: EL VELO dibuja el tablero '
                        'sobre cualquier pantalla, y LOS OJOS leen '
                        'tu uso real para puntuar con justicia. '
                        'Sin ellos la competición no puede ni '
                        'mostrarse ni medirse — por eso está '
                        'protegida, no castigada.',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.55,
                          color: Color(0xFFB5B0A6),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El título con escritura progresiva — rápido (26 ms/char) y JAMÁS
/// retrasa el CTA (visible desde el frame 0). El texto completo vive en
/// el Semantics del árbol; con movimiento reducido se muestra entero.
class _Titulo extends StatefulWidget {
  const _Titulo();

  @override
  State<_Titulo> createState() => _TituloState();
}

class _TituloState extends State<_Titulo> {
  static const _texto = 'LA LIGA NECESITA\nTUS ESCUDOS';
  int _n = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 26), (t) {
      if (!mounted) return t.cancel();
      if (_n >= _texto.length) return t.cancel();
      setState(() => _n++);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = MediaQuery.of(context).disableAnimations
        ? _texto
        : _texto.substring(0, _n);
    // v16.2.2 · F4.2 (P0-1): fuera del árbol semántico — el texto
    // completo vive en el Semantics de la vela; el parcial del
    // typewriter no se anuncia dos veces Y los botones siguen ahí.
    return ExcludeSemantics(
      child: Text(
        visible.isEmpty ? ' ' : visible,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: liga.F.fontDisplay,
          fontSize: 25,
          height: 1.22,
          letterSpacing: 2.6,
          color: const Color(0xFFF2EDE4),
        ),
      ),
    );
  }
}

/// Los DOS escudos como filas del pase: cada uno con su micro-explicación
/// (la regla 6 del dueño) y su píldora de estado — progreso visible, sin
/// culpas. Elásticos: la carta se adapta y las filas también.
class _FilaEscudos extends StatelessWidget {
  const _FilaEscudos();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: _EscudoChip(
            etiqueta: 'EL VELO',
            micro: 'el tablero sobre cualquier pantalla',
            activo: Escudos.overlay,
            icono: Icons.visibility_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _EscudoChip(
            etiqueta: 'LOS OJOS',
            micro: 'tu uso real, puntuado con justicia',
            activo: Escudos.usage,
            icono: Icons.remove_red_eye_outlined,
          ),
        ),
      ],
    );
  }
}

class _EscudoChip extends StatelessWidget {
  const _EscudoChip({
    required this.etiqueta,
    required this.micro,
    required this.activo,
    required this.icono,
  });

  final String etiqueta;
  final String micro;
  final bool activo;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final borde = activo ? liga.F.gold : const Color(0x33E8C47A);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      decoration: BoxDecoration(
        color: activo ? const Color(0x1CE8C47A) : FColors.mist(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borde, width: .7),
      ),
      child: Column(
        children: [
          Icon(icono,
              size: 18,
              color: activo ? liga.F.gold : const Color(0xFF7A756B)),
          const SizedBox(height: 6),
          Text(
            etiqueta,
            style: TextStyle(
              fontFamily: liga.F.fontMono,
              fontSize: 9.5,
              letterSpacing: 1.6,
              color: activo ? const Color(0xFFE8C47A) : const Color(0xFF8A857B),
            ),
          ),
          const SizedBox(height: 4),
          // v17.4.1 · LA MICRO-EXPLICACIÓN — cada llave dice PARA QUÉ
          // sirve, en su propia fila (regla 6): cero dudas antes de
          // abrir la puerta de Ajustes.
          Text(
            micro,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 7.5,
              letterSpacing: .4,
              height: 1.45,
              color: Color(0xFF8A857B),
            ),
          ),
          const SizedBox(height: 6),
          // LA PÍLDORA — el estado como el pase: ACTIVO vive en oro
          // (con su brillo quieto); PENDIENTE, en el ámbar honesto.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: activo ? const Color(0x21FFD166) : const Color(0x19E8654A),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: activo
                      ? const Color(0x6AFFD166)
                      : const Color(0x33E8654A),
                  width: .6),
            ),
            child: Text(
              activo ? 'ACTIVO' : 'PENDIENTE',
              style: TextStyle(
                fontFamily: liga.F.fontMono,
                fontSize: 8.5,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
                color: activo ? liga.F.gold : const Color(0xFFE8654A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// EL CTA DEL ORO — el cuerpo del botón de siempre con la piel del
/// pase: degradado dorado vertical, filete, el BRILLO que barre cada
/// 3,4 s y la escala 0,985 al pulsar (la ley táctil de las filas del
/// oro). Semántica de botón explícita para TalkBack.
class _AbrirOro extends StatefulWidget {
  const _AbrirOro({
    required this.calmado,
    required this.barrido,
    required this.onActivar,
  });

  final bool calmado;
  final Animation<double> barrido;
  final VoidCallback onActivar;

  @override
  State<_AbrirOro> createState() => _AbrirOroState();
}

class _AbrirOroState extends State<_AbrirOro> {
  bool _prensado = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'ACTIVAR MIS ESCUDOS',
      onTap: widget.onActivar,
      child: GestureDetector(
        onTap: widget.onActivar,
        onTapDown: (_) => setState(() => _prensado = true),
        onTapUp: (_) => setState(() => _prensado = false),
        onTapCancel: () => setState(() => _prensado = false),
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _prensado ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  // EL CUERPO — el degradado del oro, de coronilla a base.
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFFFD166), Color(0xFFE8A54A)],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _BotonCuerpoPintor()),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 15),
                    child: Center(
                      child: Text(
                        'ACTIVAR MIS ESCUDOS',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: Color(0xFF17140E),
                        ),
                      ),
                    ),
                  ),
                  // EL BRILLO — la banda de luz del pase (reposa 55%,
                  // barre 25%, reposa): sólo si el sistema permite
                  // movimiento.
                  if (!widget.calmado)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: widget.barrido,
                          builder: (context, _) => CustomPaint(
                            painter: _BrilloPintor(t: widget.barrido.value),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// EL SELLO — el candado del canon en su medallón: el halo que respira
/// (el de siempre), un anillo fino que lo abraza y el cuerpo con
/// degradado de oro. Misma geometría, más joya.
class _Sello extends StatelessWidget {
  const _Sello({required this.halo});

  final Animation<double> halo;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: halo,
      builder: (context, _) => CustomPaint(
        size: const Size(116, 124),
        painter: _SelloPintor(halo: halo.value),
      ),
    );
  }
}

class _SelloPintor extends CustomPainter {
  _SelloPintor({required this.halo});

  final double halo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // El halo que respira: la luz del sello vive (el de siempre).
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Color.lerp(const Color(0x05E8A54A), const Color(0x38E8A54A), halo)!,
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), haloPaint);
    // EL ANILLO — el medallón que abraza al candado (filete fino,
    // respira con el halo: la carta entera alienta junta).
    final anillo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9
      ..color = Color.lerp(
          const Color(0x2AE8C47A), const Color(0x55E8C47A), halo)!;
    canvas.drawCircle(Offset(w * 0.5, h * 0.52), w * 0.47, anillo);
    // El arco.
    final arco = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFFFFD166), const Color(0xFFE8A54A)],
      ).createShader(Rect.fromLTWH(w * 0.24, h * 0.06, w * 0.52, h * 0.42));
    final rArco = Rect.fromLTWH(w * 0.26, h * 0.08, w * 0.48, h * 0.38);
    canvas.drawArc(rArco, 3.14159, 3.14159, false, arco);
    // El cuerpo — degradado del oro, de coronilla a base.
    final cuerpo = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFFFFD166), const Color(0xFFE8A54A)],
      ).createShader(
          Rect.fromLTWH(w * 0.16, h * 0.44, w * 0.68, h * 0.46));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.16, h * 0.44, w * 0.68, h * 0.46),
        const Radius.circular(10),
      ),
      cuerpo,
    );
    // El brillo de la coronilla — la línea de luz del metal pulido.
    final brillo = Paint()
      ..strokeWidth = 1.2
      ..color = const Color(0x66FFF6D8);
    canvas.drawLine(Offset(w * 0.24, h * 0.50), Offset(w * 0.76, h * 0.50),
        brillo);
    // La cerradura.
    final cerradura = Paint()..color = const Color(0xFF17140E);
    canvas.drawCircle(Offset(w * 0.5, h * 0.63), 4.2, cerradura);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.77), width: 7, height: 12),
        const Radius.circular(3),
      ),
      cerradura,
    );
  }

  @override
  bool shouldRepaint(_SelloPintor old) => old.halo != halo;
}

/// EL ALIENTO DE LA CARTA — el resplandor radial del pase (75%×130%
/// desde arriba), respirando con el halo: la carta vive entera.
class _AlientoPintor extends CustomPainter {
  _AlientoPintor({required this.aliento});

  final double aliento;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -1.1),
        radius: 1.0,
        colors: [
          Color.lerp(const Color(0x0AFFD166), const Color(0x1CFFD166),
              aliento)!,
          const Color(0x00FFD166),
        ],
        stops: const [0.0, 0.72],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), p);
  }

  @override
  bool shouldRepaint(_AlientoPintor old) => old.aliento != aliento;
}

/// LAS ORLAS — las cuatro esquinas firmadas del pase flotante: filetes
/// en L que respiran con el halo de la carta.
class _OrlasPintor extends CustomPainter {
  const _OrlasPintor();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0x59E8C47A);
    const l = 16.0;
    const m = 10.0;
    // Cada esquina: dos trazos en L.
    canvas.drawLine(const Offset(m, m + l), const Offset(m, m), p);
    canvas.drawLine(const Offset(m, m), const Offset(m + l, m), p);
    canvas.drawLine(Offset(size.width - m - l, m), Offset(size.width - m, m), p);
    canvas.drawLine(Offset(size.width - m, m), Offset(size.width - m, m + l), p);
    // v17.5.1 · FIX COMPILACIÓN: size es runtime — los const de
    // estas dos esquinas (las de abajo) no eran expresiones constantes.
    canvas.drawLine(Offset(m, size.height - m - l), Offset(m, size.height - m), p);
    canvas.drawLine(Offset(m, size.height - m), Offset(m + l, size.height - m), p);
    canvas.drawLine(Offset(size.width - m - l, size.height - m),
        Offset(size.width - m, size.height - m), p);
    canvas.drawLine(Offset(size.width - m, size.height - m),
        Offset(size.width - m, size.height - m - l), p);
  }

  @override
  bool shouldRepaint(_OrlasPintor old) => false;
}

/// EL CUERPO DEL BOTÓN — el filete interior y la luz de la coronilla
/// (la piel del pase sobre el degradado dorado).
class _BotonCuerpoPintor extends CustomPainter {
  const _BotonCuerpoPintor();

  @override
  void paint(Canvas canvas, Size size) {
    // La luz de la coronilla — la mitad superior un punto más clara.
    final luz = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0x33FFF6D8), const Color(0x00FFF6D8)],
        stops: const [0.0, 0.55],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), luz);
  }

  @override
  bool shouldRepaint(_BotonCuerpoPintor old) => false;
}

/// EL BRILLO QUE BARRE — la banda de luz del pase: reposa (0→55%), cruza
/// en diagonal (55→80%), descansa hasta el próximo ciclo (la coreografía
/// literal del r103-oro-pill, 3,4 s por ciclo).
class _BrilloPintor extends CustomPainter {
  _BrilloPintor({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t < 0.55 || t > 0.80) return;
    final fr = ((t - 0.55) / 0.25).clamp(0.0, 1.0);
    // La posición en % del ancho: entra por -60% y sale por 120%.
    final pos = -0.60 + fr * 1.80;
    final x = pos * size.width;
    final banda = size.width * 0.45;
    final p = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: const [
          Color(0x00FFECB4),
          Color(0x54FFECB4),
          Color(0x00FFECB4),
        ],
      ).createShader(Rect.fromLTWH(x, 0, banda, size.height));
    canvas.save();
    canvas.translate(x + banda / 2, size.height / 2);
    canvas.rotate(-0.28);
    canvas.translate(-(x + banda / 2), -size.height / 2);
    canvas.drawRect(Rect.fromLTWH(x, -size.height, banda, size.height * 3), p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrilloPintor old) => old.t != t;
}
