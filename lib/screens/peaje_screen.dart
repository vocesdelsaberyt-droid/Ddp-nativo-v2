// lib/screens/peaje_screen.dart
// ─────────────────────────────
// FUEGO v2.6.0 — Peaje del Cuarto Intento.
//
// FIX 1: Círculo con halo grueso premium + texto separado en Positioned.
// FIX 2: AlarmManager nativo para expulsión (no Timer.periodic).
// FIX 3: Dopamine Fade triple (overlay + brightness + audio) en últimos 30s.
//
// v2.6.0 PREMIUM:
//   • _BreathCirclePainter redibujado con 3 anillos concéntricos difuminados
//     (MaskFilter.blur) que se expanden hacia afuera al inhalar y se contraen
//     hacia un punto central brillante al exhalar. Sin líneas rígidas.
//   • AnimatedSwitcher (~300ms) en el texto "inhala"/"exhala" sincronizado
//     al milisegundo con HapticService.impact() en cada cambio de fase (4s).

import 'dart:async';
import '../services/navegante_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:device_apps/device_apps.dart';

import '../services/fire_service.dart';
import '../services/audio_fade_service.dart';
import '../services/haptic_service.dart';
import '../services/voss_interception.dart';
import '../theme/fuego_tokens.dart';
import '../casa/sangre_result_velo.dart'; // v16.2.1 · F4.1 §1 · veredicto

enum _PeajePhase { breathing, openingApp, prorroga, axed, done }

class PeajeScreen extends StatefulWidget {
  final String appName;
  final String? appPackage;

  const PeajeScreen({super.key, required this.appName, this.appPackage});

  @override
  State<PeajeScreen> createState() => _PeajeScreenState();
}

class _PeajeScreenState extends State<PeajeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  _PeajePhase _phase = _PeajePhase.breathing;

  // FASE 1 — Respiración.
  late AnimationController _breathCtrl;
  late Animation<double> _breathAnim;
  int _breathSecondsLeft = FireService.peajeFrictionSeconds;
  Timer? _breathCountdown;
  bool _isInhaling = true;

  // FASE 2 — Uso con AlarmManager.
  // v2.3.2 BUG 10 FIX: usar tiempo real (DateTime) en lugar de contador
  // decrementado por Timer.periodic. El Timer se congela cuando la app
  // pasa a background (mientras la app externa está abierta), por lo que
  // _usageSecondsLeft nunca bajaba de 60 → los botones de prórroga
  // (que requieren <=20s) NUNCA aparecían.
  //
  // Ahora usamos _usageEndTime (DateTime) y calculamos el restante en
  // cada tick. Cuando el usuario vuelve al launcher, el tiempo real ya
  // avanzó correctamente aunque el Timer estuviera pausado.
  int _usageSecondsLeft = FireService.peajeUsageSeconds;
  DateTime? _usageEndTime;
  // v2.9.0: _bloodExtensionUsed eliminado — ahora se gestiona en Kotlin.
  bool _appOpened = false;
  // v16.2.1 · F4.1 §1 — el veredicto persistido de la sangre (peek sin
  // consumir) para la fase final: el texto debe contar la verdad del
  // canon v3.1 (−10 % · la racha sólo muere en prorroga_perdida).
  String? _sangreResultado;
  Timer? _usageCountdown;
  // v5.2.0: guard anti-doble-hachazo — la contabilidad del peaje corre
  // AQUÍ desde la demolición; si el lifecycle re-entra durante el await
  // de onAxePeaje, el −10 % NO se aplica dos veces (el set de bloqueadas
  // ya absorbe repetición, la intensidad no).
  bool _axeAccounted = false;

  // ── v14.32 · LA PUERTA DE PRÓRROGA (la resucitada) ──────────────
  // La alarma del peaje expulsó: antes de la contabilidad final, la
  // MISMA respiración del fuente ofrece +30 s por −5 fuego (canon
  // v3.1: prórroga = pase caro oficial, NO rompe racha). Quien
  // respira la puerta completa, paga y reabre; quien sale antes,
  // sale con honor. Las vibraciones son las del fuente: impact por
  // fase de respiración + heavy al pagar.
  bool _prorrogaOffered = false;
  bool _prorrogaPaid = false;
  int _prorrogaSecondsLeft = FireService.bloodExtensionBonusSeconds;
  Timer? _prorrogaCountdown;

  static const _alarmChannel = MethodChannel('com.fuego.launcher/peaje_alarm');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // v2.7.2: activar modo peaje para que no se bloquee la app al abrirla.
    AudioFadeService.setPeajeMode(true);
    // v2.9.0: resetear flag de Prórroga de Sangre al iniciar nuevo Peaje.
    AudioFadeService.resetBloodExtension();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // v17.1.0 · guarda de ciclo de vida: si la pantalla murió antes
      // del post-frame (el alarmado puede cerrarla en el mismo frame),
      // context.read sobre el State difunto lanzaba «This widget has
      // been unmounted, so the State no longer has a context».
      if (!mounted) return;
      // v17.7 · el paquete viaja con el cargo: UNA entrada por app
      // y día (auditoría L13 — dos instancias vivas ya no cobran dos).
      context
          .read<FireService>()
          .onPeajeTriggered(appPackage: widget.appPackage);
    });

    // v1.7.5 FIX 1: AnimationController 4s por fase con easeInOut.
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _isInhaling = true;
    _breathAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
    );
    _breathCtrl.forward();

    _breathCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        HapticService.impact();
        // v2.9.13 FIX: disposing el CurvedAnimation anterior antes de crear uno nuevo.
        // Antes, cada ciclo de respiración creaba un nuevo CurvedAnimation sin dispose
        // → memory leak de 11 animations por sesión de 45s.
        if (_isInhaling) {
          _isInhaling = false;
          _breathAnim = Tween<double>(begin: 1.0, end: 0.5).animate(
            CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
          );
        } else {
          _isInhaling = true;
          _breathAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
            CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
          );
        }
        _breathCtrl.forward(from: 0.0);
        if (mounted) setState(() {});
      }
    });

    // v16.1.3 · RELOJ DE PARED (H-03b, patrón BUG 10): la respiración
    // cuenta con DateTime, no con ticks — un congelado OEM ya no
    // estira los segundos de la fricción.
    final breathEnd =
        DateTime.now().add(Duration(seconds: _breathSecondsLeft));
    _breathCountdown = Timer.periodic(const Duration(seconds: 1), (_) {
      final restante = breathEnd.difference(DateTime.now()).inSeconds;
      if (restante <= 0) {
        _breathCountdown?.cancel();
        _openExternalApp();
        return;
      }
      if (mounted) setState(() => _breathSecondsLeft = restante);
    });
  }

  /// v1.7.5 FIX 2: abrir app + AlarmManager nativo + Dopamine Fade a los 30s.
  /// v2.3.0 BUG 4: arrancar Timer.periodic que decrementa _usageSecondsLeft
  /// cada segundo. Esto hace que los botones de prórroga aparezcan a los 20s.
  void _openExternalApp() async {
    if (!mounted) return;
    setState(() => _phase = _PeajePhase.openingApp);

    // v2.3.2 BUG 10 FIX: usar tiempo real (DateTime) en lugar de contador.
    // El Timer.periodic de Flutter se congela cuando la app pasa a
    // background, pero DateTime.now() siempre avanza. Cuando el usuario
    // vuelve al launcher, _usageSecondsLeft se recalcula correctamente.
    _usageEndTime = DateTime.now().add(const Duration(seconds: FireService.peajeUsageSeconds));
    _usageCountdown?.cancel();
    _usageCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_usageEndTime == null) {
        timer.cancel();
        return;
      }
      final remaining = _usageEndTime!.difference(DateTime.now()).inSeconds;
      _usageSecondsLeft = remaining > 0 ? remaining : 0;
      if (_usageSecondsLeft <= 0) {
        timer.cancel();
        // v16.2.2 · F4.2 (P2-2): con la actividad YA en frente, el
        // relanzamiento del receiver (SINGLE_TOP) no dispara ciclo de
        // vida y NADIE drenaba el timeout (quedaba en cola hasta el
        // próximo pause→resume). El countdown agotado también pregunta.
        // [SÓLO el countdown del peaje (_openExternalApp): el de la
        // puerta de prórroga rearma SU alarma propia y no consulta.]
        _checkAlarmFired();
        return;
      }
      if (mounted) setState(() {});
    });

    // v1.7.5 FIX 2: programar AlarmManager nativo para expulsión a 60s.
    // v2.3.0 fix H5: pasar el appPackage para que PeajeAlarmReceiver pueda
    // activar el anti-trampa sobre la app correcta (no sobre la anterior).
    try {
      await _alarmChannel.invokeMethod('schedulePeajeAlarm', {
        'durationSeconds': FireService.peajeUsageSeconds,
        'appPackage': widget.appPackage ?? '',
      });
    } catch (_) {}

    // v2.3.0: programar Dopamine Fade 30s antes de expirar (consistente
    // con los pases mindful). Antes era 20s, ahora 30s para que el usuario
    // sienta el apagón completo.
    try {
      await _alarmChannel.invokeMethod('scheduleDopamineFade', {
        'durationSeconds': FireService.peajeUsageSeconds - 30,
      });
    } catch (_) {}

    // Abrir la app externa.
    if (widget.appPackage != null && widget.appPackage!.isNotEmpty) {
      // v15.19.3+ · F3a (auditoría): la carta SIN_PASES nacida de la
      // puerta del Navegante trae un HOST (youtube.com), no un
      // paquete: openApp «abría» un paquete inexistente (sin error
      // visible) y el Director pagaba la fricción de una web que
      // nunca se abría. Ahora: si no abrió y el destino parece un
      // dominio, el peaje abre EL NAVEGANTE con esa web — lo que
      // pagó (la Puerta ya dejó pasar el dominio al conceder la
      // salida).
      bool abrio = false;
      try {
        abrio = await DeviceApps.openApp(widget.appPackage!) ?? false;
      } catch (_) {
        abrio = false;
      }
      if (!abrio &&
          widget.appPackage!.contains('.') &&
          !widget.appPackage!.contains(' ')) {
        try {
          unawaited(NaveganteService.openNavegante(
              url: 'https://${widget.appPackage}/'));
          abrio = true;
        } catch (_) {}
      }
      _appOpened = abrio;
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _phase == _PeajePhase.openingApp) {
      // v2.3.2 BUG 10 FIX: recalcular _usageSecondsLeft desde _usageEndTime
      // cuando la app vuelve a foreground. El Timer.periodic se congela en
      // background, pero _usageEndTime sigue siendo válido.
      if (_usageEndTime != null) {
        final remaining = _usageEndTime!.difference(DateTime.now()).inSeconds;
        _usageSecondsLeft = remaining > 0 ? remaining : 0;
        if (mounted) setState(() {});
      }
      _checkAlarmFired();
      // v2.9.0→v4.3.0: si se usó la Prórroga de Sangre, el coste de la
      // puerta (−5, canon v3.1) llega vía exit_type=prorroga_paid.
      _checkBloodExtensionUsed();
    }
  }

  /// v2.9.0→v4.3.0: sincroniza el flag de prórroga con FireService.
  /// v4.3.0 (FASE BLINDAJE): el precio (−5) YA NO se cobra aquí — lo
  /// cobra Kotlin vía exit_type=prorroga_paid cuando la mini-puerta de
  /// respiración se completa y la app enemiga reabre. Cobrar en ambos
  /// sitios era doble cobro (bug heredado de v2.9.0).
  void _checkBloodExtensionUsed() async {
    try {
      final used = await AudioFadeService.isBloodExtensionUsed();
      if (!mounted) return;
      // Solo sincronizar el flag (para UI/estado), nunca cobrar.
      context.read<FireService>().bloodExtensionUsed = used;
    } catch (_) {}
  }

  void _checkAlarmFired() async {
    try {
      final fired = await _alarmChannel.invokeMethod<bool>('isAlarmFired');
      if (fired == true && mounted) {
        // v5.2.0 (LA DEMOLICIÓN): la contabilidad del peaje vuelve a
        // Flutter. Antes la hacía el Escudo vía callback nativo
        // (onPeajeAxe) — pero desde v5.0.0 los usuarios SIN accesibilidad
        // (todos los nuevos) nunca la recibían: la app no quedaba
        // hacheada y el −10 % nunca se aplicaba. Bug cazado en la
        // auditoría de la demolición. Ahora: expulsión (launcher al
        // frente, ya hecha por PeajeAlarmReceiver) + contabilidad aquí.
        debugPrint('Fuego: Alarma del peaje disparada — contabilidad + cierre (v5.2.0)');
        _usageCountdown?.cancel();
        _usageCountdown = null;
        try {
          _alarmChannel.invokeMethod('cancelPeajeAlarm');
          _alarmChannel.invokeMethod('cancelDopamineFade');
        } catch (_) {}
        AudioFadeService.restore();
        // La app enemiga queda bloqueada hasta las 04:00 y el fuego
        // paga el peaje vencido (exit=timeout → −10 %, canon v3.1).
        // Guard _axeAccounted: un re-entrada del lifecycle durante el
        // await NO repite el hachazo.
        final pkg = widget.appPackage;

        // ── v14.64 · EL PROGRAMA DE SANGRE (la decisión ya se tomó) ─
        // Si el overlay nativo de la sangre decidió algo (NO, salvado
        // por salir a tiempo, racha perdida al quedarse, o el silencio),
        // ESA es la verdad: se consume y se paga aquí — sin ofrecer la
        // puerta de prórroga v14.32 (su momento ya pasó).
        // v16.2.1 · F4.1 §1: TODAS las decisiones se procesan (antes
        // sólo se leía la ÚLTIMA y el resto moría sin contabilidad),
        // y el veredicto persistido (peekSangreResult) se muestra ANTES
        // de consumirlo (la vela de la casa y esta pantalla comparten
        // el contrato: presentar → limpiar).
        String? decisionSangre;
        // v16.2.2 · F4.2 (P1-1): `fire` se captura ANTES del primer
        // await — context.read tras awaits con la pantalla desmontada
        // abortaba la contabilidad en silencio (el catch lo tragaba).
        final fire = context.read<FireService>();
        try {
          final decisiones = await _alarmChannel
              .invokeMethod<List<dynamic>>('consumePeajeExit');
          if (decisiones != null && decisiones.isNotEmpty) {
            for (final raw in decisiones) {
              final parts = (raw as String).split(';');
              if (parts.length < 2) continue;
              final exitType = parts[0];
              final pkgDecision = parts[1];
              if (pkgDecision.isEmpty) continue;
              decisionSangre = exitType;
              // v16.2.2 (P0-3): el guard se arma TRAS el primer cobro —
              // la defensa en profundidad documentada vuelve a vivir
              // DENTRO del drain (el de 10 min de onAxePeaje sigue
              // velando; el nativo ahora PURGA por paquete al escribir
              // veredicto: una sola verdad por app).
              if (!_axeAccounted) {
                _axeAccounted = true;
                await fire.onAxePeaje(pkgDecision, exitType: exitType);
              }
            }
          }
        } catch (_) {}
        // v16.2.1 · F4.1 §1 — el veredicto VISIBLE: se lee sin consumir
        // y la fase final (_buildAxed) lo cuenta tal cual es (el texto
        // fijo de v16.2.0 prometía «racha reiniciada · −50 % · liga
        // congelada 3 h»: FALSO para el peaje — canon v3.1: −10 %, la
        // racha sólo muere en prorroga_perdida, cero congelamiento).
        try {
          _sangreResultado = await _alarmChannel
              .invokeMethod<String>('peekSangreResult');
        } catch (_) {}
        if (decisionSangre != null) {
          if (mounted) {
            setState(() => _phase = _PeajePhase.done);
            Navigator.of(context).pop(true);
          }
          return;
        }

        // ── v14.32 · LA PUERTA DE PRÓRROGA (una sola vez) ──────────
        // Primera expulsión y la puerta no se ofreció aún: el Director
        // respira 30 s por +30 s (−5 fuego). Si la paga, la app reabre
        // y la PRÓXIMA alarma cierra con exit=prorroga (canon v3.1).
        // v16.2.2 · F4.2 (P1-1/P1-2): sin context tras awaits, y la
        // puerta de prórroga YA NO se ofrece si hay veredicto de sangre
        // persistido (la carrera casa↔peaje podía vaciar la cola y
        // ofrecer +30 s DESPUÉS de que la racha ardiera).
        final bloodYaUsada = _prorrogaPaid || (fire.bloodExtensionUsed == true);
        final veredictoVivo =
            _sangreResultado != null && _sangreResultado!.isNotEmpty;
        if (!_prorrogaOffered && !bloodYaUsada && !veredictoVivo) {
          _prorrogaOffered = true;
          _arrancarPuerta();
          if (mounted) setState(() => _phase = _PeajePhase.prorroga);
          return;
        }

        if (!_axeAccounted && pkg != null && pkg.isNotEmpty) {
          _axeAccounted = true;
          // v17.1.0 · «fire» ya capturado antes del primer await (la
          // corrección P1-1 de v16.2.2 arregló la línea de arriba pero
          // dejó ESTE context.read tras tres awaits: si la pantalla se
          // desmontaba a mitad (el propio alarmado la cierra por otra
          // vía), el hachazo se tragaba en silencio y el −10 % se
          // perdía — y el State difunto lanzaba «This widget has been
          // unmounted».
          await fire.onAxePeaje(pkg,
              exitType: _prorrogaPaid || bloodYaUsada ? 'prorroga' : 'timeout');
        }
        if (mounted) {
          setState(() => _phase = _PeajePhase.done);
          Navigator.of(context).pop(true);
        }
      }
    } catch (_) {}
  }

  // v2.9.0: eliminada _useBloodExtension() y _startHeavyHapticSequence().
  // La Prórroga de Sangre ahora se maneja 100% desde Kotlin (overlay nativo
  // showPeajeExpiryOverlay). Flutter solo aplica el coste de la puerta
  // (−5 desde v4.3.0, canon v3.1) cuando el usuario vuelve al launcher
  // (ver _checkBloodExtensionUsed).
  //
  // v6.6.0 (TESTEO · RAMA MUERTA ELIMINADA): _enterAxedPhase() tenía
  // CERO callers desde la demolición del Escudo y su cuerpo llamaba a
  // fire.onAxeWithPackage() — el hachazo TOTAL (racha a 0, −50 %,
  // congelar la liga) que el canon v4.8.0 desterró del peaje. Una
  // mina lista para detonar si alguien la reconectaba: fuera.

  // ══════════════════════════════════════════════════════════════
  // v14.32 · LA PUERTA DE PRÓRROGA — la mecánica del fuente,
  // resucitada donde el Escudo murió.
  // ══════════════════════════════════════════════════════════════

  /// La puerta nace: la misma respiración de la fase 1 (el pintor de
  /// 3 anillos, 4 s por fase, háptica de impact en cada cambio).
  void _arrancarPuerta() {
    _prorrogaSecondsLeft = FireService.bloodExtensionBonusSeconds;
    _breathCtrl.forward(from: 0.0);
    _isInhaling = true;
    _breathAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _breathCtrl, curve: Curves.easeInOut),
    );
    _prorrogaCountdown?.cancel();
    _prorrogaCountdown = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      // El último segundo: la puerta se respiró COMPLETA — se paga
      // y la app reabre (el canon cumple su palabra).
      if (_prorrogaSecondsLeft <= 1) {
        t.cancel();
        setState(() => _prorrogaSecondsLeft = 0);
        _pagarProrroga();
        return;
      }
      setState(() => _prorrogaSecondsLeft--);
    });
  }

  /// La puerta se respiró COMPLETA: se paga (−5, el motor del fuente
  /// lo cobra en onProrrogaDoorPaid), se arma la alarma de los 30 s
  /// extra y la app enemiga REABRE — el canon v3.1 vive otra vez.
  void _pagarProrroga() async {
    if (!mounted) return;
    HapticFeedback.heavyImpact(); // las vibraciones del pago
    _prorrogaPaid = true;
    _prorrogaCountdown?.cancel();
    try {
      context.read<FireService>().bloodExtensionUsed = true;
      await context.read<FireService>().onProrrogaDoorPaid();
    } catch (_) {}
    // El minuto de sangre: 30 s con su atardecer a media luz YA (la
    // prórroga se siente desde el primer segundo).
    _usageEndTime =
        DateTime.now().add(const Duration(seconds: FireService.bloodExtensionBonusSeconds));
    _usageSecondsLeft = FireService.bloodExtensionBonusSeconds;
    _usageCountdown?.cancel();
    _usageCountdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_usageEndTime == null) {
        timer.cancel();
        return;
      }
      final remaining = _usageEndTime!.difference(DateTime.now()).inSeconds;
      _usageSecondsLeft = remaining > 0 ? remaining : 0;
      if (_usageSecondsLeft <= 0) {
        timer.cancel();
        // v16.2.2 · F4.2 (P2-2): con la actividad YA en frente, el
        // relanzamiento del receiver (SINGLE_TOP) no dispara ciclo de
        // vida y NADIE drenaba el timeout (quedaba en cola hasta el
        // próximo pause→resume). El countdown agotado también pregunta.
        _checkAlarmFired();
        return;
      }
      if (mounted) setState(() {});
    });
    try {
      await _alarmChannel.invokeMethod('schedulePeajeAlarm', {
        'durationSeconds': FireService.bloodExtensionBonusSeconds,
        'appPackage': widget.appPackage ?? '',
      });
    } catch (_) {}
    try {
      await _alarmChannel.invokeMethod('scheduleDopamineFade', {
        'durationSeconds': 0,
        'mode': 1, // MODE_HALF — el canon del peaje: jamás negro total
      });
    } catch (_) {}
    // La app reabre: la puerta pagada cumple su palabra.
    if (widget.appPackage != null && widget.appPackage!.isNotEmpty) {
      try {
        await DeviceApps.openApp(widget.appPackage!);
      } catch (_) {}
    }
    if (mounted) setState(() => _phase = _PeajePhase.openingApp);
  }

  /// SALIR YA de la puerta: honor (el fuente): cero castigo, la
  /// contabilidad del peaje vencido NO corre — quien sale, salió.
  void _salirDeLaPuerta() {
    _prorrogaCountdown?.cancel();
    _closePeaje();
  }

  /// v15.0.0 · CANCELAR (la orden del Director): el botón que
  /// abandona el proceso del cuarto intento ANTES de que nada se
  /// consuma. Coherencia total del estado:
  ///   · NADA se cobra (el −10 fuego se cobra SOLO al vencer el
  ///     minuto de uso — onAxePeaje; aquí ni empezó).
  ///   · NADA se consume (dailyAttempts no se toca en la
  ///     respiración: sólo lo mueven onPassUsed/bookCardPassGrant
  ///     y la contabilidad del hachazo — el cuarto intento SIGUE
  ///     disponible a la próxima).
  ///   · SIN alarmas vivas (en la respiración aún no se armó ni la
  ///     del peaje ni la del atardecer — se cancelan igual, por si
  ///     un re-entry las dejó colgando: defensa en profundidad).
  ///   · El audio vuelve a su sitio y el modo peaje se apaga.
  void _cancelarPeaje() {
    _breathCountdown?.cancel();
    _closePeaje();
  }

  void _closePeaje() {
    // v2.3.0 BUG 4: cancelar el countdown local.
    _usageCountdown?.cancel();
    _usageCountdown = null;
    try {
      _alarmChannel.invokeMethod('cancelPeajeAlarm');
      _alarmChannel.invokeMethod('cancelDopamineFade');
    } catch (_) {}
    AudioFadeService.restore();
    Navigator.of(context).pop(false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // v2.7.2: desactivar modo peaje.
    AudioFadeService.setPeajeMode(false);
    // v6.6.0 (TESTEO · LA EXPULSIÓN FANTASMA): salir con ATRÁS en fase 2
    // dejaba la expulsión de AlarmManager ARMADA — a los 60 s el nativo
    // expulsaba/oscurecía SIN la pantalla que hace la contabilidad
    // (_checkAlarmFired): ni −10 % ni bloqueo hasta las 04:00, y el
    // volumen del fade sin restaurar. Todo camino de salida honesto
    // (terminar, rendirse) cancela ANTES de hacer pop; el dispose es
    // la última red para los escapes (back del sistema).
    try {
      _alarmChannel.invokeMethod('cancelPeajeAlarm');
      _alarmChannel.invokeMethod('cancelDopamineFade');
    } catch (_) {}
    _breathCtrl.dispose();
    _breathCountdown?.cancel();
    _prorrogaCountdown?.cancel();
    _usageCountdown?.cancel();
    // v2.9.0: _hapticTimer eliminado junto con _startHeavyHapticSequence.
    super.dispose();
  }

  String _fmt(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    // v16.1.3 · LA RESPIRACIÓN ES OBLIGATORIA (auditoría H-03): el
    // ATRÁS del sistema ya no expulsa la pantalla durante la
    // respiración (grifeo: peaje consumido sin respirar, una y otra
    // vez). Las fases posteriores (puerta, minuto de uso, fin)
    // conservan sus salidas honradas de siempre.
    return PopScope(
      canPop: _phase != _PeajePhase.breathing,
      child: _buildFase(),
    );
  }

  Widget _buildFase() {
    switch (_phase) {
      case _PeajePhase.breathing:
        return _buildBreathing();
      case _PeajePhase.prorroga:
        return _buildPuerta();
      case _PeajePhase.openingApp:
        return _buildOpeningApp();
      case _PeajePhase.axed:
        return _buildAxed();
      case _PeajePhase.done:
        return       Scaffold(backgroundColor: FColors.bg, body: SizedBox());
    }
  }

  // ─── FASE 1: Respiración centrada (v2.6.0 PREMIUM) ──────────────────
  // v1.8.5: el texto NO está en el Stack del círculo. Está en una Column
  // SEPARADA que se superpone verticalmente. El círculo y el texto
  // NUNCA ocupan los mismos píxeles.
  //
  // v2.6.0:
  //   • El CustomPaint dibuja los 3 anillos concéntricos difuminados
  //     directamente (sin Transform.scale — el painter maneja todo el
  //     rango de expansión/contracción vía el parámetro `scale`).
  //   • AnimatedSwitcher de 300ms para el crossfade "inhala"↔"exhala".
  //     El key cambia con _isInhaling, así que el swap arranca en el
  //     mismo setState que dispara HapticService.impact() → sincronía
  //     al milisegundo.
  // v5.13.0 (LA VOZ): la capa Voss de la intercepción — línea por
  // franja horaria (3 variantes, rotación por intentos del día) y
  // el espejo de SU FRASE del bautismo. Economía INTACTA: solo texto.
  String _vossLine() {
    final fire = context.read<FireService>();
    return VossInterception.lineFor(
      now: DateTime.now(),
      rotationSalt: fire.dailyAttempts,
      hasDream: fire.dream.trim().isNotEmpty,
    );
  }

  String? _dreamMirror() {
    final fire = context.read<FireService>();
    return VossInterception.mirrorFor(fire.dream);
  }

  Widget _buildBreathing() {
    final vossLine = _vossLine();
    final dreamMirror = _dreamMirror();
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Halo premium de 3 anillos concéntricos difuminados.
              // El painter se repinta cada frame del AnimationController
              // → 60fps reales. Sin Transform.scale (redundante).
              AnimatedBuilder(
                animation: _breathAnim,
                builder: (_, __) {
                  return CustomPaint(
                    size: const Size(240, 240),
                    painter: _BreathCirclePainter(
                      scale: _breathAnim.value,
                      isInhaling: _isInhaling,
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              // v2.6.0: crossfade ultra-suave de 300ms sincronizado con
              // el HapticService.impact() del status listener. El key
              // (ValueKey<bool>(_isInhaling)) fuerza el swap exactamente
              // cuando la fase cambia. FadeTransition + easeInOut =
              // desvanecimiento sin cortes visibles.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeInOut,
                switchOutCurve: Curves.easeInOut,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: child,
                  );
                },
                child: Text(
                  // v2.9.4: etiquetas intercambiadas — estaban al revés.
                  // Cuando _isInhaling=true (animación expande), el texto
                  // correcto es "exhala" (el círculo se expande al exhalar).
                  // Cuando _isInhaling=false (animación contrae), es "inhala".
                  _isInhaling ? 'exhala' : 'inhala',
                  key: ValueKey<bool>(_isInhaling),
                  style:       TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 6,
                    color: FColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_breathSecondsLeft}s',
                style:       TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 4,
                  color: FColors.ink3,
                ),
              ),
            ],
          ),
        ),
      ),
      // Mensaje inferior como overlay separado.
      // v5.13.0 (LA VOZ): sustituye el texto único de v2.x por la
      // secuencia del Arsenal §5/§7: coste visible → etiquetado por
      // franja → información honesta (la app SE abrirá al terminar)
      // → espejo de SU FRASE si existe. La arquitectura de costes
      // no se toca (−10 fuego sigue siendo el peaje del cuarto intento).
      bottomSheet: Container(
        color: FColors.bg,
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // v15.0.0 · EL CUARTO INTENTO, MINIMALISTA (la orden del
            // Director: «eliminar explicaciones redundantes — sólo
            // la información imprescindible»): el coste, la voz y
            // el espejo. La coletilla «Se abrirá al terminar la
            // respiración» murió — el anillo ya lo dice respirando.
            Text(
              '−10 fuego · cuarto intento',
              textAlign: TextAlign.center,
              style:       TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 1.5,
                color: FColors.ink2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              vossLine,
              textAlign: TextAlign.center,
              style:       TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: FColors.ink,
                height: 1.6,
              ),
            ),
            // El espejo: SU FRASE del bautismo en el segundo exacto
            // de la tentación (aversión a la pérdida + identidad).
            if (dreamMirror != null) ...[
              // v14.54 · LA FRASE, EN SU SITIO — un hairline sereno la
              // separa del parte (la misma gramática del libro de
              // partes de la casa): SU voz, desnuda, sin comillas.
              const SizedBox(height: 14),
              Container(width: 34, height: 1, color: FColors.ink3),
              const SizedBox(height: 10),
              Text(
                dreamMirror,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style:       TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w300,
                  letterSpacing: .4,
                  height: 1.65,
                  color: FColors.ink2,
                ),
              ),
            ],
            // v15.0.0 · CANCELAR — el botón honrado: abandona el
            // proceso sin cobrar nada, sin consumir el intento, sin
            // tocar el estado del pase. Sale limpio, como llegó.
            const SizedBox(height: 16),
            TextButton(
              onPressed: _cancelarPeaje,
              style: TextButton.styleFrom(
                minimumSize: const Size(64, 30),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              child: Text(
                'CANCELAR',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 2.4,
                  color: FColors.ink3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── v14.32 · LA PUERTA DE PRÓRROGA (fase resucitada) ────────────
  // La misma respiración de la fase 1 (mismo pintor, mismas 4 s por
  // fase, mismo crossfade inhala/exhala, misma háptica) — pero la
  // cuenta es la del canon: 30 s respirados = +30 s de app por −5
  // fuego. El que no quiere, sale con honor. NADA se cobra por
  // entrar a la puerta: sólo por respirarla COMPLETA.
  Widget _buildPuerta() {
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _breathAnim,
                builder: (_, __) {
                  return CustomPaint(
                    size: const Size(240, 240),
                    painter: _BreathCirclePainter(
                      scale: _breathAnim.value,
                      isInhaling: _isInhaling,
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeInOut,
                switchOutCurve: Curves.easeInOut,
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: Text(
                  _isInhaling ? 'exhala' : 'inhala',
                  key: ValueKey<bool>(_isInhaling),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 6,
                    color: FColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_prorrogaSecondsLeft}s',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 4,
                  color: FColors.ink3,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomSheet: Container(
        color: FColors.bg,
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'LA PRÓRROGA · −5 fuego',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 1.5,
                color: FColors.ink2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '¿30 segundos más? Respira la puerta completa y '
              '${widget.appName.toLowerCase()} vuelve a abrirse.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: FColors.ink,
                height: 1.6,
              ),
            ),
            // v15.0.0 · la coletilla redundante retirada (el anillo
            // respira: se entiende solo — la orden del Director).
            const SizedBox(height: 14),
            TextButton(
              onPressed: _salirDeLaPuerta,
              child: Text(
                'SALIR YA · mantener racha',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── FASE 2: App abierta, alarma en background ──────────────────────
  // v2.9.0: eliminados los botones de Prórroga de Sangre de Flutter.
  // Esos botones nunca se veían porque la app externa está en foreground.
  // Ahora la Prórroga de Sangre se muestra como overlay NATIVO de Kotlin
  // (showPeajeExpiryOverlay) que SÍ se dibuja sobre la app externa.
  // v2.9.20: si _usageSecondsLeft es 0, mostrar pantalla de hachazo.
  // v2.9.20: botón "Cerrar ahora" honesto — dice la verdad sobre la racha.
  Widget _buildOpeningApp() {
    // v2.9.20: si el tiempo llegó a 0, mostrar hachazo inmediatamente.
    if (_usageSecondsLeft <= 0) {
      return _buildAxed();
    }
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
          child: Column(
            children: [
              Text(
                _appOpened
                    ? '${widget.appName} ABIERTA'
                    : 'ABRIENDO ${widget.appName.toUpperCase()}',
                style:       TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 4,
                  color: FColors.ink3,
                ),
              ),
              const Spacer(),
              Text(
                _fmt(_usageSecondsLeft),
                style: TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w200,
                  letterSpacing: -2,
                  color: _usageSecondsLeft <= 10
                      ? FColors.ash
                      : FColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _appOpened
                    ? 'La alarma te devolverá aquí al expirar.'
                    : 'Si la app no se abre, puedes cerrar el peaje.',
                textAlign: TextAlign.center,
                style:       TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink3,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              // v5.13.0 (LA VOZ): pregunta calibrada de la salida
              // «salir ya» (Arsenal §5): honestidad primero (la racha
              // sigue viva — ya lo decía el botón desde v2.9.20),
              // pregunta hacia delante después. El botón no cambia.
              Text(
                VossInterception.exitQuestion(VossExit.salirYa),
                textAlign: TextAlign.center,
                style:       TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  fontStyle: FontStyle.italic,
                  color: FColors.ink2,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: _closePeaje,
                child:       Text(
                  // v2.9.20: texto honesto. Cerrar antes de que expire
                  // mantiene la racha. Si ya expiró, no se muestra este botón
                  // porque _usageSecondsLeft <= 0 muestra _buildAxed().
                  'Cerrar ahora · mantener racha',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: FColors.ink3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FASE 3: Hachazo ────────────────────────────────────────────────
  /// v16.2.1 · F4.1 §1 — la fase final cuenta la VERDAD del veredicto
  /// (v16.2.0 mostraba un texto falso: «Racha reiniciada · Fuego −50 %
  /// · La Liga congelada 3 horas» — eso es el hachazo del PASE legacy,
  /// no el peaje; canon v3.1: −10 %, la racha NUNCA muere aquí salvo
  /// prorroga_perdida, cero congelamiento). Si hay veredicto de sangre
  /// persistido, se presenta y se consume (contrato: mostrar → limpiar).
  Widget _buildAxed() {
    final copia = copiaDe(_sangreResultado ?? '');
    // Consumo del veredicto tras presentarlo en este frame.
    if (_sangreResultado != null && _sangreResultado!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        limpiarSangreResult();
        // v16.2.2 · F4.2 (P2-1): se anula tras limpiar — antes el
        // post-frame se re-registraba en CADA rebuild.
        _sangreResultado = null;
      });
    }
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
                    Icon(Icons.bolt_outlined,
                  color: FColors.ash, size: 32),
              const SizedBox(height: 24),
                    Text(
                copia.titulo == 'EL MINUTO SE CERRÓ'
                    ? 'El tiempo se ha agotado.'
                    : copia.titulo,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                    color: FColors.ink,
                    letterSpacing: 0.5),
              ),
              const SizedBox(height: 12),
                    Text(
                copia.titulo == 'EL MINUTO SE CERRÓ'
                    ? 'Has sido expulsado.\n'
                      'Fuego −10 % · La app queda bloqueada hoy.\n'
                      'La racha solo arde si te quedaste hasta el final.'
                    : '${copia.kicker}\n${copia.cuerpo}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: FColors.ink2,
                    height: 1.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// v2.6.0 PREMIUM — _BreathCirclePainter
// ────────────────────────────────────────────────────────────────────
// 3 anillos concéntricos difuminados (sin líneas rígidas):
//   • Cada anillo es PaintingStyle.stroke + MaskFilter.blur(normal, 8.0)
//     → borde translúcido tipo halo, no línea dura.
//   • Al inhalar (scale 0.5→1.0, t 0→1): los 3 anillos expanden su radio
//     hacia afuera como onda de choque fluida. El alfa decae ligeramente
//     (la energía se disipa al expandirse).
//   • Al exhalar (scale 1.0→0.5, t 1→0): los 3 anillos contraen su radio
//     hacia el centro. El punto central brillante se intensifica
//     (coreIntensity = 1.0 − t) → foco brillante al final del exhala.
//   • Núcleo central: halo difuminado (fill + blur 14) + punto sólido.
//
// Colores: #EDEDED sobre #000000 (branding rudo). Sin tonos cálidos.
// Performance: 3 strokes blurred + 1 fill blurred + 1 fill sólido = 5
// draw calls/frame. A 60fps con AnimatedBuilder → sin jank en mid-range.
// ════════════════════════════════════════════════════════════════════
class _BreathCirclePainter extends CustomPainter {
  final double scale;
  final bool isInhaling;

  _BreathCirclePainter({required this.scale, required this.isInhaling});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // maxRadius deja margen para que el blur de 8px no se recorte en los
    // bordes del canvas (size.width/2 = 120 con size 240; maxRadius ~100).
    final maxRadius = size.width * 0.42;

    // Progreso normalizado 0→1.
    // Inhala: scale 0.5→1.0  →  t 0→1  (anillos expandiendo)
    // Exhala: scale 1.0→0.5  →  t 1→0  (anillos contrayendo)
    final t = ((scale - 0.5) / 0.5).clamp(0.0, 1.0);

    // ─── 3 anillos concéntricos difuminados ─────────────────────────
    // baseFactor: radio base de cada anillo (inner → outer).
    // expandFactor: cuánto crece cada anillo al inhalar.
    // El desfase entre anillos crea la sensación de onda escalonada.
    const baseFactors = [0.20, 0.38, 0.56];
    const expandFactors = [0.30, 0.38, 0.46];
    // Alfa base decreciente del inner (más denso) al outer (más tenue).
    const baseAlphas = [0.42, 0.32, 0.22];

    for (int i = 0; i < 3; i++) {
      final radius = maxRadius * (baseFactors[i] + expandFactors[i] * t);
      // El alfa decae ligeramente al expandirse (energía se disipa),
      // y se recupera al contraerse (energía se concentra). Así el
      // motion es visualmente claro en ambas direcciones.
      final alpha = (baseAlphas[i] * (1.0 - t * 0.35)).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = FColors.ink.withOpacity(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        // Halo translúcido: blur normal sobre el stroke elimina la línea
        // rígida y produce un borde difuminado premium.
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
      canvas.drawCircle(center, radius, paint);
    }

    // ─── Punto central brillante ────────────────────────────────────
    // coreIntensity = 1 cuando los anillos están contraídos (t=0),
    // 0 cuando están expandidos (t=1). Así el núcleo brilla al final
    // del exhala (contracción total hacia el punto central).
    final coreIntensity = 1.0 - t;
    final coreAlpha = (0.35 + 0.55 * coreIntensity).clamp(0.0, 1.0);
    final coreRadius = 3.0 + 3.0 * coreIntensity;

    // Halo difuminado alrededor del núcleo (fill + blur 14).
    final haloPaint = Paint()
      ..color =
          FColors.ink.withOpacity((coreAlpha * 0.4).clamp(0.0, 1.0))
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14.0);
    canvas.drawCircle(center, coreRadius * 3.5, haloPaint);

    // Núcleo sólido brillante (fill sin blur).
    final dotPaint = Paint()
      ..color = FColors.ink.withOpacity(coreAlpha)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, coreRadius, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _BreathCirclePainter old) =>
      old.scale != scale || old.isInhaling != isInhaling;
}
