// lib/screens/guard_close_screen.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — EL CIERRE DE GUARDIA · LA JOYA.
//
// PEAK-END RULE (Kahneman & Redelmeier 1993): la memoria de un día
// es la media del pico emocional + el FINAL. No del promedio. Un día
// de 14 horas limpias que muere en scroll noctáneo se recuerda «un
// día malo». El mismo día muriendo en esta ceremonia se recuerda
// «un día de fuego». Nuestro usuario juzga su día por su último
// acto: hagamos que el último acto sea hermoso en vez de un feed.
//
// EL RITUAL (18 s, una sola línea de tiempo, SIN BOTONES):
//   0,0-2,0 s  Negro → título «EL CIERRE DE GUARDIA» + la llama
//              respirando al ritmo del peaje (3,2 s).
//   2,0-7,0 s  El día en números (CountUp): DÍA N, fuego ganado,
//              muros resistidos. Los números SUBEN — el progreso se
//              percibe como movimiento propio (§1.6 count-up).
//   7,0-11,0 s La línea del bautismo: SUS palabras (implementation
//              intention de Gollwitzer, d = 0,65 — la frase que
//              eligió el día que decidió cambiar).
//   11,0-14,0 s La llama se asienta y la frase final:
//              «La guardia pasa a la noche. El fuego sigue.»
//   14,0-16,0 s Fundido a negro → regreso al Home.
//
// v5.15.0 «EL BUCLE» — LA VIGILIA EXPRESS (Arsenal §6.3): tocar ya
// no CORTA el ritual: lo CONCLUYE. El primer toque despliega el
// cierre de 5 s — «cinco segundos de resumen: días de racha,
// batallas ganadas, la frase — que cierran el bucle del día con una
// sensación de completitud que el feed jamás concede» — con el
// sello háptico del cierre. El segundo toque sale AL INSTANTE (la
// puerta siempre abierta: reactancia de Brehm respetada — concluir
// es un honor, retener sería un secuestro). El ritual completo de
// 16 s queda INTACTO para quien se queda: el que quiere vivirlo,
// lo vive.
//
// REGLAS DE HONESTIDAD (economía del canon §13):
//   • Los números son LOS del día (fireGainedToday / walls — jamás
//     inflados: la mentira mata la confianza a largo plazo).
//   • Día vacío (0 fuego, 0 muros): también cierra con belleza —
//     «La noche guarda el silencio. Mañana, la chispa.» Cero vergüenza:
//     el shame loop es churn (Reactancia de Brehm), no retención.
//   • PULL puro: se muestra SOLO si el usuario abre la app en la
//     ventana de LA VIGILIA (22:00-04:00), una vez por noche. Nunca
//     push (INVESTIGACION-NOTIFICACIONES.md — ratificado 3 veces).
//
// Tocar en cualquier punto = CONCLUIR: el ritual no se interrumpe
// — se paga en su versión expresa de 5 s (v5.15.0). Un segundo
// toque sale ya. Se marca como visto SOLO al terminar (express
// incluido): el pico se paga siempre.
//
// Lugar: lib/screens/guard_close_screen.dart
// ─────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/day_frame.dart';
import '../services/haptic_service.dart';
import '../widgets/calm_flame.dart';
import '../widgets/count_up.dart';
import '../theme/fuego_tokens.dart';

/// Datos que el ritual necesita del día que cierra (inyectados por
/// el Home — la pantalla no conoce el Provider: testeable y pura).
class GuardCloseData {
  const GuardCloseData({
    required this.streakDays,
    required this.fireGained,
    required this.wallsResisted,
    required this.focusMinutes,
    required this.dream,
    required this.flameSeed,
    required this.crownColor,
    required this.midColor,
    required this.coreColor,
    required this.emberColor,
  });

  final int streakDays;
  final int fireGained;
  final int wallsResisted;
  final int focusMinutes;
  final String dream;
  final int flameSeed;
  final Color crownColor;
  final Color midColor;
  final Color coreColor;
  final Color emberColor;
}

class GuardCloseScreen extends StatefulWidget {
  const GuardCloseScreen({
    super.key,
    required this.data,
    required this.onConcluded,
  });

  /// El día que cierra (números reales — jamás inflados).
  final GuardCloseData data;

  /// Se llama UNA vez al concluir el ritual (skip incluido): marca
  /// la noche como cerrada. El pico se paga siempre.
  final VoidCallback onConcluded;

  @override
  State<GuardCloseScreen> createState() => _GuardCloseScreenState();
}

class _GuardCloseScreenState extends State<GuardCloseScreen>
    with SingleTickerProviderStateMixin {
  /// Línea de tiempo maestra: 16 s (el ritual respira, no corre).
  static const _kRitualMs = 16000;

  /// Marcadores de fase (ms).
  static const _kTitleIn = 300.0;
  static const _kNumbersAt = 2000.0;
  static const _kDreamAt = 7000.0;
  static const _kFinalAt = 11000.0;
  static const _kFadeOutAt = 14000.0;

  late final AnimationController _master;

  /// v5.15.0 «EL BUCLE»: la línea de tiempo de LA VIGILIA EXPRESS
  /// (5 s) — la conclusión compacta cuando el usuario toca.
  late final AnimationController _express;
  bool _inExpress = false;
  bool _hapticDone = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _master = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _kRitualMs),
    )..forward().whenComplete(_finish);
    _express = AnimationController(
      vsync: this,
      duration: DayFrame.expressVigil,
    );

    // La pantalla vive en negro absoluto (modo vigilia).
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  }

  @override
  void dispose() {
    _master.dispose();
    _express.dispose();
    super.dispose();
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onConcluded();
    Navigator.of(context).pop();
  }

  /// v5.15.0 — CONCLUIR, no cancelar. Primer toque (ritual completo
  /// en marcha): se despliega LA VIGILIA EXPRESS de 5 s con el sello
  /// háptico — el bucle del día se cierra con completitud, no con un
  /// corte. Segundo toque (ya en la express): fuera YA. Ambos caminos
  /// marcan la noche como cerrada (el pico se paga siempre).
  void _concludeNow() {
    if (_finished) return;
    if (!_inExpress) {
      _master.stop();
      _inExpress = true;
      // El sello se siente al TOCAR: la conclusión es inmediata al
      // gesto — el resto de los 5 s es solo verla.
      HapticService.sello();
      _express.forward(from: 0).whenComplete(_finish);
      setState(() {});
    } else {
      _express.stop();
      _finish();
    }
  }

  /// Aparición de un elemento en su marcador de tiempo:
  /// fade 600 ms + 8 px de subida (motion canon §4 — easeOutCubic).
  bool _visible(double atMs, double t) => t >= atMs;

  double _phaseT(double atMs, double nowMs) =>
      ((nowMs - atMs) / 600).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final d = widget.data;

    return GestureDetector(
      // UI invisible de conclusión: tocar concluye, no cancela.
      behavior: HitTestBehavior.opaque,
      onTap: _concludeNow,
      // v6.3.0 (AUDITORÍA · BACK EVASIVO): el back del sistema hacía
      // pop SIN marcar guardCloseSeen → la ceremonia de 16 s se
      // re-empujaba en cada resume durante toda la ventana
      // 22:00-04:00 (bucle molesto). El back ahora CONCLUYE como el
      // toque: la noche se cierra y no vuelve a aparecer hoy.
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _concludeNow();
        },
        child: Scaffold(
        backgroundColor: FColors.bg,
        body: AnimatedBuilder(
          animation: _inExpress ? _express : _master,
          builder: (context, _) {
            // v5.15.0: LA VIGILIA EXPRESS — la conclusión de 5 s.
            if (_inExpress) {
              return _ExpressVigil(
                t: _express.value,
                data: d,
              );
            }
            final nowMs = _master.value * _kRitualMs;

            // Opacidad global: entrada 0,8 s / salida 2 s.
            var globalOpacity = 1.0;
            if (nowMs < 800) {
              globalOpacity = Curves.easeOutCubic
                  .transform((nowMs / 800).clamp(0.0, 1.0));
            } else if (nowMs > _kFadeOutAt) {
              globalOpacity = 1.0 -
                  Curves.easeInCubic.transform(
                      ((nowMs - _kFadeOutAt) /
                          (_kRitualMs - _kFadeOutAt))
                          .clamp(0.0, 1.0));
            }

            // Háptica: UN solo impacto suave al revelar el bautismo
            // (el momento íntimo — no el de los números: los números
            // se ven, la frase SE SIENTE).
            if (!_hapticDone && nowMs >= _kDreamAt) {
              _hapticDone = true;
              HapticService.impact();
            }

            return Container(
              color: FColors.bg,
              width: double.infinity,
              height: double.infinity,
              child: Opacity(
                opacity: globalOpacity,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        const Spacer(flex: 3),
                        // ── LA LLAMA RITUAL (siempre presente, respira) ──
                        _FadeRise(
                          visible: _visible(_kTitleIn, nowMs),
                          t: _phaseT(_kTitleIn, nowMs),
                          child: CalmFlame(
                            size: 150,
                            seed: d.flameSeed,
                            crownColor: d.crownColor,
                            midColor: d.midColor,
                            coreColor: d.coreColor,
                            emberColor: d.emberColor,
                            intensity: 0.8,
                          ),
                        ),
                        const SizedBox(height: 28),
                        // ── EL TÍTULO ──
                        _FadeRise(
                          visible: _visible(_kTitleIn, nowMs),
                          t: _phaseT(_kTitleIn, nowMs),
                          child:       Text(
                            'EL CIERRE\nDE GUARDIA',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w300,
                              letterSpacing: 4,
                              height: 1.8,
                              color: FColors.ink2,
                            ),
                          ),
                        ),
                        const Spacer(flex: 2),
                        // ── EL DÍA EN NÚMEROS (peak: lo que construyó) ──
                        if (_visible(_kNumbersAt, nowMs))
                          _DayNumbers(
                            t: _phaseT(_kNumbersAt, nowMs),
                            streakDays: d.streakDays,
                            fireGained: d.fireGained,
                            wallsResisted: d.wallsResisted,
                            focusMinutes: d.focusMinutes,
                          ),
                        const Spacer(flex: 2),
                        // ── LA LÍNEA DEL BAUTISMO (sus palabras) ──
                        if (_visible(_kDreamAt, nowMs))
                          _FadeRise(
                            visible: true,
                            t: _phaseT(_kDreamAt, nowMs),
                            child: _DreamLine(dream: d.dream),
                          ),
                        const Spacer(flex: 3),
                        // ── LA FRASE FINAL (la que se recuerda) ──
                        if (_visible(_kFinalAt, nowMs))
                          _FadeRise(
                            visible: true,
                            t: _phaseT(_kFinalAt, nowMs),
                            child:       Text(
                              'La guardia pasa a la noche.\nEl fuego sigue.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 0.5,
                                height: 1.7,
                                color: FColors.ink,
                              ),
                            ),
                          ),
                        const Spacer(flex: 1),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
        ), // v6.3.0: cierre del PopScope
    );
  }
}

/// El día en números — cada línea entra escalonada 350 ms.
class _DayNumbers extends StatelessWidget {
  const _DayNumbers({
    required this.t,
    required this.streakDays,
    required this.fireGained,
    required this.wallsResisted,
    required this.focusMinutes,
  });

  final double t; // 0..1 progreso de aparición del bloque
  final int streakDays;
  final int fireGained;
  final int wallsResisted;
  final int focusMinutes;

  @override
  Widget build(BuildContext context) {
    final hasNumbers = fireGained > 0 || wallsResisted > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // DÍA N (si hay racha).
        if (streakDays > 0)
          _StaggeredLine(
            delay: 0.0,
            parentT: t,
            child: CountUp(
              value: streakDays,
              duration: const Duration(milliseconds: 900),
              style:       TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w200,
                letterSpacing: -1,
                color: FColors.ink,
              ),
            ),
          ),
        if (streakDays > 0)
          _StaggeredLine(
            delay: 0.1,
            parentT: t,
            child:       Text(
              'DÍA DE RACHA',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w400,
                letterSpacing: 3,
                color: FColors.ink2,
              ),
            ),
          ),
        const SizedBox(height: 26),
        if (hasNumbers) ...[
          // Fuego ganado hoy.
          _StaggeredLine(
            delay: 0.25,
            parentT: t,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                CountUp(
                  value: fireGained,
                  duration: const Duration(milliseconds: 900),
                  prefix: '+',
                  style:       TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    color: FColors.ember,
                  ),
                ),
                const SizedBox(width: 8),
                      Text(
                  'FUEGO GANADO',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 2,
                    color: FColors.ink2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Muros resistidos hoy (solo si existió batalla).
          if (wallsResisted > 0)
            _StaggeredLine(
              delay: 0.45,
              parentT: t,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  CountUp(
                    value: wallsResisted,
                    duration: const Duration(milliseconds: 900),
                    style:       TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w300,
                      color: FColors.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                        Text(
                    'MUROS RESISTIDOS',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 2,
                      color: FColors.ink2,
                    ),
                  ),
                ],
              ),
            ),
          // Minutos de foco (solo si hubo bloque).
          if (focusMinutes > 0) ...[
            const SizedBox(height: 14),
            _StaggeredLine(
              delay: 0.6,
              parentT: t,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  CountUp(
                    value: focusMinutes,
                    duration: const Duration(milliseconds: 900),
                    style:       TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w300,
                      color: FColors.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                        Text(
                    'MINUTOS RECONQUISTADOS',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 2,
                      color: FColors.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ] else
          // Día vacío: cierra con belleza, CERO vergüenza (el shame
          // loop es churn — Brehm 1966; la puerta de vuelta abierta
          // es la decisión de retención nº 1).
          _StaggeredLine(
            delay: 0.25,
            parentT: t,
            child:       Text(
              'La noche guarda el silencio.\nMañana, la chispa.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w300,
                height: 1.8,
                letterSpacing: 0.3,
                color: FColors.ink2,
              ),
            ),
          ),
      ],
    );
  }
}

/// La línea del bautismo (sus palabras, la razón).
class _DreamLine extends StatelessWidget {
  const _DreamLine({required this.dream});

  final String dream;

  @override
  Widget build(BuildContext context) {
    if (dream.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(
        '«$dream»',
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style:       TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          fontStyle: FontStyle.italic,
          height: 1.8,
          letterSpacing: 0.3,
          color: FColors.ink2,
        ),
      ),
    );
  }
}

/// v5.15.0 «EL BUCLE» — LA VIGILIA EXPRESS (Arsenal §6.3).
///
/// El cierre de 5 s del bucle del día: días de racha, batallas
/// ganadas, la frase — y la sensación de completitud que el feed
/// jamás concede. Es la versión compacta del CIERRE DE GUARDIA que
/// se despliega al tocar: mismos datos, mismos números reales
/// (jamás inflados), misma honestidad — comprimida en un sello.
///
/// Línea de tiempo (t = 0..1 sobre 5 s):
///   0,00-0,14  la llama se asienta
///   0,06-0,20  «LA VIGILIA» (el rito se nombra)
///   0,14-0,28  el resumen: racha + batallas
///   0,24-0,38  la frase del bautismo
///   0,40-0,54  el cierre: «El día queda cerrado.»
///   0,78-1,00  fundido a negro (el bucle se cierra en silencio)
class _ExpressVigil extends StatelessWidget {
  const _ExpressVigil({required this.t, required this.data});

  /// Progreso 0..1 sobre los 5 s de la express.
  final double t;

  final GuardCloseData data;

  /// Tramo normalizado: cuánto de [start..end] lleva recorrido t.
  static double _seg(double t, double start, double end) =>
      ((t - start) / (end - start)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final d = data;
    final hasNumbers = d.fireGained > 0 || d.wallsResisted > 0;

    // La salida: el último quinto se funde a negro.
    final fadeOut = 1.0 - Curves.easeInCubic.transform(_seg(t, 0.78, 1.0));

    Widget rise(double start, double end, Widget child) {
      final e = Curves.easeOutCubic.transform(_seg(t, start, end));
      if (e <= 0) return const SizedBox.shrink();
      return Opacity(
        opacity: e * fadeOut,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - e)),
          child: child,
        ),
      );
    }

    return Container(
      color: FColors.bg,
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(flex: 3),
              // ── LA LLAMA (se asienta: el día ya está hecho) ──
              rise(
                0.00,
                0.14,
                CalmFlame(
                  size: 90,
                  seed: d.flameSeed,
                  crownColor: d.crownColor,
                  midColor: d.midColor,
                  coreColor: d.coreColor,
                  emberColor: d.emberColor,
                  intensity: 0.7,
                ),
              ),
              const SizedBox(height: 22),
              // ── EL NOMBRE DEL RITO ──
              rise(
                0.06,
                0.20,
                      Text(
                  'LA VIGILIA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 4,
                    height: 1.8,
                    color: FColors.ink2,
                  ),
                ),
              ),
              const Spacer(flex: 2),
              // ── EL RESUMEN: racha + batallas (los números del día) ──
              rise(
                0.14,
                0.28,
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (d.streakDays > 0) ...[
                      Text(
                        'DÍA ${d.streakDays} DE RACHA',
                        style:       TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 3,
                          color: FColors.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (hasNumbers)
                      Text(
                        '+${d.fireGained} FUEGO · ${d.wallsResisted} MUROS',
                        style:       TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 2,
                          color: FColors.ink2,
                        ),
                      )
                    else
                      // Día vacío: la misma puerta abierta del rito
                      // completo (cero vergüenza — Brehm).
                            Text(
                        'La noche guarda el silencio.',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1,
                          color: FColors.ink2,
                        ),
                      ),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              // ── LA FRASE (sus palabras) ──
              if (d.dream.trim().isNotEmpty)
                rise(0.24, 0.38, _DreamLine(dream: d.dream)),
              const Spacer(flex: 3),
              // ── EL CIERRE (el bucle queda sellado) ──
              rise(
                0.40,
                0.54,
                      Text(
                  'El día queda cerrado.\nEl fuego sigue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.5,
                    height: 1.7,
                    color: FColors.ink,
                  ),
                ),
              ),
              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aparición: fade + 8 px de subida (motion canon §4).
class _FadeRise extends StatelessWidget {
  const _FadeRise({
    required this.visible,
    required this.t,
    required this.child,
  });

  final bool visible;
  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final e = Curves.easeOutCubic.transform(t);
    return Opacity(
      opacity: e,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - e)),
        child: child,
      ),
    );
  }
}

/// Línea escalonada dentro de un bloque (delay 0..1).
class _StaggeredLine extends StatelessWidget {
  const _StaggeredLine({
    required this.delay,
    required this.parentT,
    required this.child,
  });

  final double delay;
  final double parentT;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = ((parentT - delay) / (1 - delay)).clamp(0.0, 1.0);
    if (t <= 0) return const SizedBox.shrink();
    final e = Curves.easeOutCubic.transform(t);
    return Opacity(
      opacity: e,
      child: Transform.translate(
        offset: Offset(0, 8 * (1 - e)),
        child: child,
      ),
    );
  }
}
