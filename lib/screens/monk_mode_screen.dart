// lib/screens/monk_mode_screen.dart
// ─────────────────────────────────────
// TEMPORIZADOR DE ENFOQUE PROFUNDO (MODO MONJE)
//
// SILENCIO COGNITIVO:
//   · Pantalla minimalista dominada por la llama (vista activa del usuario).
//   · Respiración extremadamente lenta (8s ciclo).
//   · La llama crece en tamaño y densidad según avance el % completado.
//   · NO hay números corriendo (evita ansiedad por liberación rápida).
//
// CONSULTA OCULTA:
//   · El tiempo restante MM:SS está oculto por defecto.
//   · Un toque sutil lo revela en letras muy pequeñas, se desvanece en 3s.
//
// REGLAS:
//   · Completar = recompensa fija por curva incremental (15→+3, 30→+7,
//     45→+12, 60→+20 · v14.52). Sin multiplicador de Modo Difícil.
//   · Rendirse = Castigo de Estatus Absoluto: fuego 0, racha 0, LB 24h.
//
// Lugar: lib/screens/monk_mode_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/fire_economy.dart';
import '../services/fire_service.dart';
import '../widgets/count_up.dart';
import '../widgets/fire_indicator.dart';
import 'forge_screen.dart';
import '../services/haptic_service.dart';
import '../theme/fuego_tokens.dart';
import '../theme/f_route.dart';

class MonkModeScreen extends StatefulWidget {
  /// Duración del bloque en minutos (15, 30, 45 o 60).
  final int minutes;

  /// Si true, esta sesión es un Pacto de Redención (60 min forzado).
  /// Al completar, perdona el LB freeze y restaura 20% del fuego previo.
  /// Al rendirse, no aplica castigo adicional (el hachazo se mantiene).
  final bool isRedemption;

  /// v15.1.0 (§2 MISIÓN · LOS 7 ESTADOS): si true, el bloque empieza a
  /// correr EN el arranque (entrada directa desde un flujo que YA
  /// decidió: la casa web tras «VOLVER AL FUEGO»). Si false (por
  /// defecto), la pantalla nace en PREPARACIÓN: el usuario ve el
  /// contrato del bloque —duración, recompensa mínima real y
  /// condiciones— en COLOR, y el B/N solo se enciende al pulsar
  /// COMENZAR (estado 4 · bloque activo). Entrar y salir sin
  /// comenzar JAMÁS deja la app en blanco y negro.
  final bool startImmediately;

  const MonkModeScreen({
    super.key,
    required this.minutes,
    this.isRedemption = false,
    this.startImmediately = false,
  });

  @override
  State<MonkModeScreen> createState() => _MonkModeScreenState();
}

class _MonkModeScreenState extends State<MonkModeScreen>
    with TickerProviderStateMixin {
  Timer? _timer;
  late int _remainingSeconds;
  bool _revealed = false;
  Timer? _revealTimer;
  bool _paused = false;  // Pausa durante la pantalla de rendición.

  // v6.0.3 (Sprint T4) — EL CIERRE DE BLOQUE: los 2,4 s de graduación
  // tras el último segundo. El premio se cuenta (CountUp dorado) y el
  // ESCALÓN SIGUIENTE queda a la vista (gradiente de Kivetz: el
  // esfuerzo terminado abre la puerta del próximo — Zeigarnik
  // invertido: cerramos el bloque con la siguiente meta ENCENDIDA).
  bool _closing = false;

  // v15.1.0 (§2 MISIÓN) — LOS 7 ESTADOS DEL MONJE:
  //   1 · Monje abierto (pantalla de preparación)      → _preparing
  //   2 · Configuración/preparación del bloque          → _preparing
  //   3 · Confirmación de comienzo (botón COMENZAR)     → transición
  //   4 · Bloque iniciado y ACTIVO (B/N + contador)     → !_preparing
  //   5 · Bloque finalizado (_complete/_closing)        → restaura color
  //   6 · Inicio cancelado/revertido (back en prep.)    → pop SIN B/N
  //   7 · Bloque interrumpido (rendición)               → restaura color
  // El filtro monocromático SOLO vive en el estado 4: lo enciende
  // _confirmBegin() y lo apagan _complete()/_surrender().
  bool _preparing = true;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.minutes * 60;

    // v15.1.0 (§2): startImmediately (la casa web ya decidió) arranca
    // el bloque EN el post-frame — comportamiento clásico. En cambio,
    // la entrada normal nace EN PREPARACIÓN (color): ni B/N ni timer
    // hasta que el usuario confirma COMENZAR.
    if (widget.startImmediately) {
      _preparing = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // v17.1.0 · guarda de ciclo de vida: el post-frame puede
        // dispararse con la pantalla ya desmontada (vuelve del
        // segundo plano y muere en el mismo frame) — context.read
        // sobre el State difunto lanzaba «This widget has been
        // unmounted, so the State no longer has a context».
        if (!mounted) return;
        final fire = context.read<FireService>();
        if (widget.isRedemption) {
          fire.onRedemptionPact();
        } else {
          fire.setMonkMode(true);
        }
      });
      _startTimer();
    }
  }

  /// v15.1.0 (§2 · estado 3→4): el usuario confirma. AQUÍ (y solo
  /// aquí) se enciende el B/N y nace el contador: el blanco y negro
  /// aparece exactamente cuando el bloque empieza a correr.
  void _confirmBegin() {
    HapticService.breathTick();
    setState(() => _preparing = false);
    final fire = context.read<FireService>();
    if (widget.isRedemption) {
      fire.onRedemptionPact();
    } else {
      fire.setMonkMode(true);
    }
    _startTimer();
  }

  // Iniciar/reanudar el timer periódico.
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _paused) return;
      // v6.3.0 (AUDITORÍA · EL SEGUNDO FANTASMA): antes, al llegar a 0
      // el timer esperaba al tick SIGUIENTE para completar → el bloque
      // duraba N+1 s y contaminaba el «cierre exacto» que vende la
      // pantalla. Ahora completa EN el segundo que llega a cero.
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        if (mounted) setState(() => _remainingSeconds = 0);
        _complete();
      } else {
        if (mounted) setState(() => _remainingSeconds--);
      }
    });
  }

  void _complete() {
    final fire = context.read<FireService>();
    if (widget.isRedemption) {
      fire.onRedemptionCompleted();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    // v4.7.0 — MOTOR RPE: el bloque completado también celebra con
    // teatro variable (economía ya pagada arriba; el +N del chip es
    // el premio real del bloque: 15→+4 · 30→+10 · 45→+18 · 60→+30).
    fire.onMonkSessionCompleted(widget.minutes);
    fire.celebrateFocusReward(fire.monkRewardFor(widget.minutes));
    if (!mounted) return;
    // v5.14.0 «FORJA-V»: al cerrar el primer bloque de foco del día,
    // LA FORJA llama (Arsenal §6.1: una tirada diaria al alcanzar el
    // objetivo de foco). El pacto de redención NO dispara martillo:
    // el reencendido ya es SU ceremonia (regla de una pieza por
    // momento — no se aplauden dos rituales a la vez).
    if (fire.hammerPendingToday) {
      Navigator.of(context).pushReplacement(
        FadeRoute(builder: (_) => const ForgeScreen()),
      );
      return;
    }
    // v6.0.3 (T4): EL CIERRE DE BLOQUE — graduación de 2,4 s antes de
    // volver: el premio contado y el escalón siguiente visible. Con
    // la forja pendiente no hay cierre: la forja ES el teatro del
    // momento (una ceremonia por momento, regla de casa).
    setState(() => _closing = true);
    Future.delayed(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      Navigator.of(context).pop(true);
    });
  }

  Future<void> _surrender() async {
    // PAUSAR el timer para preservar el tiempo restante exacto.
    setState(() => _paused = true);

    // Pantalla de confirmación obligatoria.
    //
    // v5.7.0 (RETENCIÓN HONESTA) · REESCRITA la voz de la rendición.
    // La auditoría maestra v2 marcó el copy anterior como riesgo ético
    // alto: «Muro de la Vergüenza», «tirando tu segunda oportunidad a
    // la basura» y sobre todo el chantaje social («tus hermanos verán
    // tu llama extinguida» — una comunidad que ya no existe: promesa
    // falsa además de humillante). La evidencia (Marlatt · urge
    // surfing; kasserismo del self-talk compasivo, p. ej. Hutchins et
    // al. 2023) apunta igual: la vergüenza ABANDONA, el coste
    // concreto + la ola que pasa AGUANTA. Mantiene TODA la fuerza
    // persuasiva: el antojo desmontado en biología, el coste real
    // (fuego a cero, racha a cero), la puerta de salida digna y el
    // marco de identidad — sin una gota de castigo moral.
    final message = widget.isRedemption
        ? 'Un momento. Viniste aquí buscando una segunda oportunidad y '
            'ya has aguantado la parte más difícil: empezar. '
            'Si sales ahora, el bloque se pierde y el fuego vuelve a '
            'cero — pero nada de lo que ya resististe se olvida. '
            'La disciplina es incómoda unos minutos; la sensación de '
            'haber terminado dura todo el día. Aguanta. '
            'Ya lo estás demostrando.'
        : 'Vamos a ver. Lo que sientes ahora mismo no es una emergencia '
            'real: es tu cerebro pidiendo un chute rápido de dopamina '
            'porque se ha cansado de esforzarse. Es biología pura, y '
            'las ganas suben… y bajan solas — como una ola. Si sales '
            'ahora, tu fuego se apaga y tu racha vuelve a cero. Nada '
            'de castigos ni dramatismo: solo ese hecho. '
            'Tu sabiduría interior sabe que puedes terminar esta hora '
            'de forma impecable. Respira. No dejes que la ola decida '
            'por ti.';

    final confirmed = await showDialog<bool>(
      context: context,
      // BarrierDismissible: false obliga al usuario a elegir explícitamente.
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: FColors.bg,
        title: Text(
          widget.isRedemption ? 'PACTO DE REDENCIÓN' : 'MODO MONJE',
          style:       TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            letterSpacing: 4,
            color: FColors.ink3,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            message,
            style:       TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w300,
              color: FColors.ink,
              height: 1.7,
              letterSpacing: 0.2,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No rendirme · seguir'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: FColors.ash),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rendirme'),
          ),
        ],
      ),
    );

    // Si el usuario canceló, reanudar la sesión EXACTAMENTE donde se quedó.
    if (confirmed != true) {
      if (mounted) setState(() => _paused = false);
      return;
    }

    // Bug #7 fix: capturar fire antes de await para evitar
    // use_build_context_synchronously.
    if (!mounted) return;
    final fire = context.read<FireService>();
    // BUG FIX: siempre liberar el Modo Monje antes del castigo.
    await fire.setMonkMode(false);
    // Detener timer definitivamente.
    _timer?.cancel();
    _timer = null;
    _revealTimer?.cancel();
    _revealTimer = null;
    if (widget.isRedemption) {
      await fire.onRedemptionCancelled();
    } else {
      await fire.onMonkSurrender();
    }
    if (!mounted) return;
    Navigator.of(context).pop(false);
  }

  void _toggleReveal() {
    if (_revealTimer != null) _revealTimer!.cancel();
    setState(() => _revealed = true);
    _revealTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _revealed = false);
    });
  }

  @override
  void dispose() {
    // Protección estricta contra memory leaks: cancelar TODOS los timers.
    _timer?.cancel();
    _timer = null;
    _revealTimer?.cancel();
    _revealTimer = null;
    super.dispose();
  }

  String _fmt(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final totalSeconds = widget.minutes * 60;
    final progress = _closing ? 1.0 : 1 - (_remainingSeconds / totalSeconds); // 0..1

    // La intensidad mostrada crece con el progreso (de brasa a fuego pleno).
    // Mezcla la intensidad real con un boost por progreso.
    final baseIntensity = fire.intensity;
    // v6.0.3 (T4): en el CIERRE la llama arde a tope — el bloque se
    // pagó completo y la pantalla lo celebra como lo que es.
    final displayIntensity = _closing
        ? 100
        : ((baseIntensity +
                (progress * 30).clamp(0, 30)) // hasta +30 visual al finalizar
            .clamp(0, 100))
            .toInt();

    // v6.6.0 (TESTEO · LA TRAMPA DEL MONJE): el back del sistema a
    // mitad de bloque hacía pop sin liberar el flag de Modo Monje —
    // el usuario volvía al home con «MONJE» activo, CERO temporizador
    // y todas las apps respondiendo «no puedes abrir apps» hasta
    // reiniciar la app. Ahora el back pasa SIEMPRE por el diálogo de
    // rendición — mismo patrón de guard_close y rank_ceremony: la
    // única salida del bloque es una decisión.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // En el cierre del bloque no se interrumpe nada: se sella solo.
        if (_closing) return;
        // v15.1.0 (§2 · estado 6): back durante la PREPARACIÓN = salida
        // limpia: nada empezó (ni B/N ni timer) — se sale sin diálogo
        // y la app sigue en COLOR.
        if (_preparing) {
          Navigator.of(context).pop(false);
          return;
        }
        _surrender();
      },
      child: Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _closing ? null : _toggleReveal,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            color: FColors.bg,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              children: [
                // ─── Header discreto ───────────────────────────────
                Align(
                  alignment: Alignment.topCenter,
                  child: Text(
                    widget.isRedemption ? 'PACTO DE REDENCIÓN' : 'MODO MONJE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 4,
                      color: FColors.ink3,
                    ),
                  ),
                ),
                const Spacer(),

                // ─── v6.0.3 (T4): EL CIERRE DE BLOQUE — el premio ──
                // contado + el escalón siguiente ENCENDIDO. Silencio
                // cognitivo roto SOLO aquí: el bloque ya está pagado,
                // ya no hay ansiedad que proteger.
                if (_closing) ..._closingMoment(),

                // v15.1.0 (§2 · estados 1-3): LA PREPARACIÓN — el
                // contrato del bloque en COLOR. Nada ha empezado: ni
                // B/N, ni timer, ni recompensa comprometida.
                if (_preparing) ..._preparationContract(fire),

                if (!_closing && !_preparing) ...[
                  // ─── Llama respirando lento (centro) ───────────────
                  // Usamos un ValueListenableBuilder manual para boost visual.
                  SizedBox(
                    height: 280,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // La llama con intensidad mezclada (real + progreso).
                        _MonkFlame(
                          viewMode: fire.viewMode,
                          intensity: displayIntensity,
                          progress: progress,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ─── Consulta oculta MM:SS ─────────────────────────
                  AnimatedOpacity(
                    opacity: _revealed ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 500),
                    child: Text(
                      _fmt(_remainingSeconds),
                      style:       TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: FColors.ink3,
                        letterSpacing: 4,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                  if (!_revealed)
                          Text(
                      'toca para ver el tiempo',
                      style: TextStyle(
                        // v6.6.0 (LA BRASA · LEGIBILIDAD): ídem —
                        // hairline era invisible para este texto.
                        fontSize: 9,
                        fontWeight: FontWeight.w400,
                        color: FColors.ink3,
                        letterSpacing: 1,
                      ),
                    ),
                ],

                const Spacer(),

                // ─── Botón discreto de Rendirse ────────────────────
                // (En el cierre NO existe: rendirse a un bloque ya
                // pagado no tiene sentido. En la preparación tampoco:
                // nada ha empezado — el back sale limpio.)
                if (!_closing && !_preparing)
                  // v6.3.0 (AUDITORÍA · ÁREA TÁCTIL EN EL PEOR MOMENTO):
                  // «rendirse» era un texto desnudo de ~11 px — casi
                  // imposible acertar (o esquivar) con el dedo justo en
                  // el momento de la tentación. Área honesta de 48 px.
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _surrender,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 16),
                      child:       Text(
                        'rendirse',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: FColors.ink3,
                          letterSpacing: 2,
                          decoration: TextDecoration.underline,
                          decorationColor: FColors.hairline,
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

  /// v15.1.0 (§2 · estados 1-3) — EL CONTRATO DEL BLOQUE. Todo lo que
  /// el usuario necesita decidir, con los números REALES de la
  /// economía (FireEconomy, nunca hardcode — misión §7.2).
  List<Widget> _preparationContract(FireService fire) {
    final mins = widget.minutes;
    final minReward = fire.monkPagoDe(mins: mins);
    final tabla = FireEconomy.monkRewardFor(mins);
    final cap = FireEconomy.monkDailyFireCap;
    final topeExplicado =
        'El fuego de los bloques tiene un tope de +$cap al día: '
        'hoy ${minReward < tabla ? 'ya te quedan $minReward por cobrar' : 'tienes el día entero por delante'}.';
    return [
      const Spacer(),
      SizedBox(
        height: 240,
        child: _MonkFlame(
          viewMode: fire.viewMode,
          intensity: 22,
          progress: 0,
        ),
      ),
      const SizedBox(height: 24),
      Text(
        widget.isRedemption
            ? 'PACTO DE REDENCIÓN · $mins MIN'
            : 'BLOQUE DE FOCO · $mins MIN',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 4,
          color: FColors.ink3,
        ),
      ),
      const SizedBox(height: 28),
      Text(
        '+$minReward',
        style: TextStyle(
          fontSize: 64,
          fontWeight: FontWeight.w400,
          fontFamily: 'BebasNeue',
          letterSpacing: 2,
          color: FColors.ember,
          height: 1.0,
          shadows: [
            Shadow(
                color: FColors.flameAt(0.4), blurRadius: 24, offset: Offset.zero),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Text(
        minReward < tabla
            ? 'FUEGO MÍNIMO GARANTIZADO (tope de hoy)'
            : 'FUEGO MÍNIMO GARANTIZADO AL COMPLETAR',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w400,
          letterSpacing: 2.5,
          color: FColors.ink2,
        ),
      ),
      const SizedBox(height: 28),
      Text(
        'El bloque cuenta completo aunque el tope ya esté pagado:\n'
        'minutos de foco, racha y rangos siempre suman.\n'
        'Si te rindes antes del final, el bloque no paga:\n'
        'el fuego baja a brasa (1) y la racha vuelve a cero.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w300,
          color: FColors.ink2,
          height: 1.8,
          letterSpacing: 0.3,
        ),
      ),
      const SizedBox(height: 10),
      Text(
        topeExplicado,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w300,
          color: FColors.ink3,
          height: 1.7,
        ),
      ),
      const Spacer(),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _confirmBegin,
        child: Container(
          alignment: Alignment.center,
          padding:
              const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
          decoration: BoxDecoration(
            border: Border.all(color: FColors.flame, width: 1),
            borderRadius: BorderRadius.circular(30),
            color: FColors.flameAt(0.1),
          ),
          child: Text(
            'COMENZAR EL BLOQUE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 3,
              color: FColors.ember,
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pop(false),
        child: Container(
          alignment: Alignment.center,
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Text(
            'aún no · volver',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: FColors.ink3,
              letterSpacing: 2,
              decoration: TextDecoration.underline,
              decorationColor: FColors.hairline,
            ),
          ),
        ),
      ),
    ];
  }

  /// v6.0.3 (T4) — LA GRADUACIÓN DEL BLOQUE: llama plena, el premio
  /// contado (CountUp dorado, 900 ms — el aterrizaje sabroso) y el
  /// ESCALÓN SIGUIENTE con su delta («+6 MÁS»): el gradiente de
  /// Kivetz hecho palabra. En el bloque máximo no hay escalón: hay
  /// identidad — la cima se contempla (A10), no se escalona.
  List<Widget> _closingMoment() {
    final reward = FireEconomy.monkRewardFor(widget.minutes);
    final rung = FireEconomy.monkNextRungFor(widget.minutes);
    return [
      const SizedBox(
        height: 280,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _MonkFlameFull(),
          ],
        ),
      ),
      const SizedBox(height: 24),
      CountUp(
        value: reward,
        duration: const Duration(milliseconds: 900),
        prefix: '+',
        suffix: ' FUEGO',
        style:       TextStyle(
          fontFamily: 'BebasNeue',
          fontSize: 44,
          fontWeight: FontWeight.w400,
          letterSpacing: 3,
          height: 1.0,
          color: FColors.ember,
          shadows: [Shadow(color: FColors.emberAt(0.35), blurRadius: 24)],
        ),
      ),
      const SizedBox(height: 16),
      Text(
        rung != null
            ? 'EL SIGUIENTE ESCALÓN: ${rung.minutes} MIN → +${rung.reward} '
                '· +${rung.delta} MÁS'
            : 'EL BLOQUE MÁXIMO · LA DISCIPLINA YA ES LA RECOMPENSA',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w400,
          letterSpacing: 2,
          height: 1.6,
          color: rung != null ? FColors.ink2 : FColors.gold,
        ),
      ),
    ];
  }
}

/// Wrapper que muestra la llama con respiración extremadamente lenta (8s).
class _MonkFlame extends StatefulWidget {
  final String viewMode;
  final int intensity;
  final double progress;

  const _MonkFlame({
    required this.viewMode,
    required this.intensity,
    required this.progress,
  });

  @override
  State<_MonkFlame> createState() => _MonkFlameState();
}

class _MonkFlameState extends State<_MonkFlame>
    with SingleTickerProviderStateMixin {
  late AnimationController _slowBreathe;

  @override
  void initState() {
    super.initState();
    _slowBreathe = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8), // respiración extremadamente lenta
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _slowBreathe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slowBreathe,
      builder: (_, __) {
        // Escala base + crecimiento por progreso + respiración lenta.
        final progressScale = 0.7 + widget.progress * 0.6; // 0.7→1.3
        final breath = 1.0 + _slowBreathe.value * 0.04; // ±4%
        return Transform.scale(
          scale: progressScale * breath,
          child: FireIndicator(
            evolutionLevel: (widget.intensity / 100).clamp(0.0, 1.0),
            forceView: widget.viewMode,
            scale: 1.5,
            hideLabel: true,
          ),
        );
      },
    );
  }
}

/// v6.0.3 (T4) — la llama del CIERRE: intensidad PLENA, escala
/// máxima (el bloque se pagó entero) y la misma respiración lenta
/// de la ceremonia (la graduación no se apura: se saborea).
class _MonkFlameFull extends StatefulWidget {
  const _MonkFlameFull();

  @override
  State<_MonkFlameFull> createState() => _MonkFlameFullState();
}

class _MonkFlameFullState extends State<_MonkFlameFull>
    with SingleTickerProviderStateMixin {
  late AnimationController _slowBreathe;

  @override
  void initState() {
    super.initState();
    _slowBreathe = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _slowBreathe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slowBreathe,
      builder: (_, __) {
        final breath = 1.0 + _slowBreathe.value * 0.04; // ±4%
        return Transform.scale(
          scale: 1.3 * breath, // la escala del bloque al 100 %
          child: const FireIndicator(
            evolutionLevel: 1.0,
            scale: 1.5,
            hideLabel: true,
          ),
        );
      },
    );
  }
}
