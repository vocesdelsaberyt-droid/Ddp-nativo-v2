// lib/casa/amanecer.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.33 «EL AMANECER» · LA COSECHA CONGELADA DE LA NOCHE
// ────────────────────────────────────────────────────────────────────
// El ritual matutino que pidió el Director, letra por letra:
//
//   «cada mañana… sale un punto rojo en el fuego, color sangre, como
//    una notificación para que el usuario pulse. Si pulsa, se abre una
//    pantalla superpuesta… sale frase por frase como una cinemática,
//    como una película muy épica… horas sin móvil… y al lado derecho
//    el fuego ganado… Luego la otra función que sea para ganar fuego…
//    Todo lo que haya hecho el usuario para ganar fuego sale como una
//    recopilación. Y esos números… van viajando hacia el fuego de la
//    home screen de la esquina, el original… Y se suma poco a poco,
//    frase por frase. La frase ya sumada desaparece con una animación
//    épica también como desintegrándose… el fuego de la mañana no
//    tiene que estar ya subido. Tiene que estar congelado y para
//    activarlo tiene que pulsar el fuego con el punto rojo.»
//
// DISEÑO (decisión de dirección — el Director me la delegó):
//   · UN SOLO FUEGO — el de la esquina de la home. El «fuego de la
//     izquierda» se suprime: dos fuegos dividían la dopamina; aquí
//     TODO viaja al fuego verdadero y la casa amanece entera.
//   · LA DOPAMINA ESTÁ EN LA ANTICIPACIÓN (Skinner / Duolingo +1,7 %
//     de retención con celebraciones mejores): el premio vive
//     CONGELADO bajo un punto de sangre que respira. El tap es el
//     deshielo — y la cinemática lo cobra frase a frase.
//   · LA MÁQUINA DE GAMBLING SANA: cada «+N» vuela con estela de
//     brasas al número real (Bézier del vuelo del bautismo) y el
//     rodillo rueda (kBonusOdometer — el mismo tragaperras del +5).
//   · LA DESINTEGRACIÓN: la frase ya cobrada se rompe en brasas que
//     suben y se apagan — la casa queda limpia para la siguiente.
// ════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../screens/onboarding/ddp_odometer.dart';
import '../theme/fuego_tokens.dart';

/// Una línea de la cosecha (la produce FireService.revisarAmanecer).
class AmanecerLinea {
  final String etiqueta; // «HORAS SIN MÓVIL»
  final String valor; // «7 h»
  final int fuego; // +4
  /// v14.41 · EL EPÍLOGO — la línea cuenta lo que AYER ya se cobró
  /// en vivo (batallas, foco, ruleta): se cuenta en la cinemática
  /// (la historia completa del día) pero NO vuela ni suma — pagada
  /// está. La dopamina del amanecer es la NOCHE, lo demás es relato.
  final bool epilogo;
  const AmanecerLinea(this.etiqueta, this.valor, this.fuego,
      {this.epilogo = false});
}

/// La cosecha congelada completa.
class AmanecerCosecha {
  final List<AmanecerLinea> lineas;
  final int total;
  final bool demo; // modo prueba (el toggle de Ajustes)

  /// v14.39 · EL TÍTULO PROPIO — la simulación de LA NOTIFICACIÓN
  /// DEL FUEGO estrena su rótulo («EL FUEGO DEL DÍA»): mismo ritual,
  /// misma épica, su propia voz.
  final String? titulo;

  /// v14.46 · EL PROGRESO DEL CAMINO — «que se vea el progreso que
  /// has hecho desde el día de que comenzaste»: bajo el total de la
  /// llama final, el DÍA N de tu camino y tu racha viva. La
  /// dopamina del recorrido completo, no sólo la de la noche.
  final String? progreso;
  const AmanecerCosecha(this.lineas, this.total,
      {this.demo = false, this.titulo, this.progreso});
}

/// El punto de sangre sobre la llama — la notificación que respira.
class PuntoSangre extends StatefulWidget {
  final VoidCallback onTap;

  /// v14.42 · LA ESQUINA DEL FUEGO — orden del Director: «que salga
  /// sobre una esquina del fuego de la homescreen el puntito rojo».
  /// La gota vive SOBRE la esquina superior derecha de la LLAMA (su
  /// centro clavado al rect medido en vivo), no al centro del
  /// clúster. La casa la calcula con [esquinaDeLaLlama].
  final Alignment alignment;

  const PuntoSangre({
    super.key,
    required this.onTap,
    this.alignment = const Alignment(0.72, -0.18),
  });

  /// v14.42 · LA ESQUINA — la alineación cuyo CENTRO de gota cae
  /// EXACTO sobre la esquina superior derecha de la llama (rect
  /// medido), en las coordenadas del clúster que contiene el hit
  /// (llama + número + aire). Pura geometría reversible — la prueba
  /// forense la clava con un rect conocido y la caja de 22.
  ///
  /// Align: top-left hijo = (total−caja)/2·(a+1) ⇒ centro hijo =
  /// (total−caja)/2·(a+1) + caja/2 = objetivo ⇒
  /// a = 2·(objetivo−caja/2)/(total−caja) − 1. Degenerado
  /// (caja≈clúster): a la esquina, flush.
  static Alignment esquinaDeLaLlama({
    required Rect llama,
    required Rect cluster,
    double caja = 22,
  }) {
    double eje(double objetivo, double total) {
      final span = total - caja;
      if (span.abs() < 1) return 1.0; // caja ≈ clúster: flush
      final a = 2 * (objetivo - caja / 2) / span - 1;
      return a.clamp(-3.0, 3.0);
    }
    return Alignment(
      eje(llama.right - cluster.left, cluster.width),
      eje(llama.top - cluster.top, cluster.height),
    );
  }

  /// v14.49 · LA BASE — orden del Director: «quiero que el puntito
  /// rojo esté JUSTO en el fuego, ya sea en su base o en un lado de
  /// la base». v14.51 · SOBRE LA LLAMA DE VERDAD: la geometría del
  /// motor (flama.js, ventana justa) dibuja el CUERPO de la llama
  /// ocupando la caja entera, pero la SILUETA visible es más estrecha
  /// (el halo lateral es aire): la esquina derecha de la caja (v14.49,
  /// right−10) caía en el VACÍO — «el puntito rojo no está sobre el
  /// fuego». La gota vive ahora PEGADA a la base de la silueta: su
  /// centro cae al 71 % del ancho (el borde del lecho de brasas, la
  /// parte más ancha del fuego) y a un 5,5 % sobre su suelo.
  static Alignment baseDeLaLlama({
    required Rect llama,
    required Rect cluster,
    double caja = 22,
  }) {
    double eje(double objetivo, double total) {
      final span = total - caja;
      if (span.abs() < 1) return 1.0; // caja ≈ clúster: flush
      final a = 2 * (objetivo - caja / 2) / span - 1;
      return a.clamp(-3.0, 3.0);
    }
    // x: el borde del lecho de brasas (silueta visible, no el halo);
    // y: la base misma, apenas sobre el suelo del cuerpo.
    return Alignment(
      eje(llama.center.dx + llama.width * 0.21 - cluster.left, cluster.width),
      eje(llama.bottom - llama.height * 0.055 - cluster.top, cluster.height),
    );
  }

  @override
  State<PuntoSangre> createState() => _PuntoSangreState();
}

class _PuntoSangreState extends State<PuntoSangre>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _Haptica.medium();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final t = Curves.easeInOutSine.transform(_pulse.value);
          final scale = 1.0 + 0.38 * t;
          // v14.42 · LA ESQUINA — la caja de 22 (antes 54): la gota
          // es una insignia sobre la esquina, no un panel al centro.
          return Align(
            alignment: widget.alignment,
            child: SizedBox(
              width: 22,
              height: 22,
              child: Center(
                child: Container(
                  width: 15 * scale,
                  height: 15 * scale,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFC41420),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC41420)
                            .withValues(alpha: 0.55 + 0.25 * t),
                        blurRadius: 10 + 14 * t,
                        spreadRadius: 1 + 2 * t,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// La háptica del ritual (wrapper fino — jamás revienta).
class _Haptica {
  static void medium() =>
      HapticFeedback.mediumImpact().catchError((Object _) {});
  static void heavy() =>
      HapticFeedback.heavyImpact().catchError((Object _) {});
}

/// ════════════════════════════════════════════════════════════════════
/// LA CINEMÁTICA — las fases:
///   vela  → el título épico se escribe.
///   frases → línea a línea: etiqueta tecleada · valor contado · +N.
///   vuelo  → cada +N vuela al número, el rodillo rueda, la frase
///            se desintegra en brasas.
///   llama  → el aura final + el total + «TOCAR PARA SEGUIR».
/// ════════════════════════════════════════════════════════════════════
class AmanecerCinematic extends StatefulWidget {
  /// La cosecha congelada (las líneas y su fuego).
  final AmanecerCosecha cosecha;

  /// El valor ACTUAL del fuego (arranque del rodillo).
  final int fuegoActual;

  /// Centro del NÚMERO de la casa (a donde rueda el rodillo).
  final Offset destinoNumero;

  /// v14.48 · Centro de la LLAMA (a donde VUELA el número: el fuego
  /// lo recibe — orden del Director: «que realmente el fuego viaje
  /// hacia el número... desde donde está el número original hacia el
  /// número del fuego, de forma exacta»). El chip parte de la línea
  /// y ATERRIZA EN LA LLAMA; el rodillo rueda en el número.
  final Offset destinoFlama;

  /// El commit: pagar la cosecha real (al congelarse el rodillo final).
  final Future<void> Function() onCobrar;

  /// Fin del ritual — la casa retira la overlay.
  final VoidCallback onDone;

  const AmanecerCinematic({
    super.key,
    required this.cosecha,
    required this.fuegoActual,
    required this.destinoNumero,
    required this.destinoFlama,
    required this.onCobrar,
    required this.onDone,
  });

  @override
  State<AmanecerCinematic> createState() => _AmanecerCinematicState();
}

class _AmanecerCinematicState extends State<AmanecerCinematic>
    with TickerProviderStateMixin {
  int _fase = 0; // 0 vela · 1 frases · 2 vuelo · 3 llama
  int _linea = 0; // línea visible / en vuelo
  int _cobradas = 0; // líneas ya sumadas al rodillo

  // El tecleo del título.
  final ValueNotifier<String> _titulo = ValueNotifier('');
  Timer? _typeT;

  // El vuelo de la línea actual.
  late final AnimationController _vuelo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  // La respiración del aura final.
  late final AnimationController _aura = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);


  /// v14.48 · LA ONDA DE LUZ del aterrizaje (700 ms, como el tour).
  late final AnimationController _flare = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  bool _cobrado = false;
  bool _finListo = false;
  bool _aterrizoEsta = false;
  Timer? _rodarT;

  @override
  void initState() {
    super.initState();
    _tecrearTitulo();
    // Fase frases tras la vela (2,4 s).
    Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _fase = 1);
    });
    // EL ATERRIZAJE al 62 % del vuelo: el chip llega y el rodillo
    // arranca (la coreografía del vuelo del bautismo).
    _vuelo.addListener(() {
      if (_vuelo.value >= 0.62 && !_aterrizoEsta && mounted) {
        _aterrizoEsta = true;
        _aterrizarLinea();
      }
    });
  }

  @override
  void dispose() {
    _typeT?.cancel();
    _rodarT?.cancel();
    _vuelo.dispose();
    _flare.dispose();
    _aura.dispose();
    kBonusOdometer.value = const DdpOdometerState.off();
    _titulo.dispose();
    super.dispose();
  }

  /// v14.39 · EL RÓTULO DEL RITUAL — su título propio si lo trae;
  /// si no, la voz de siempre.
  void _tecrearTitulo() {
    final t = widget.cosecha.titulo ??
        (widget.cosecha.demo ? 'EL AMANECER · PRUEBA' : 'EL AMANECER');
    _teclear(t);
  }

  void _teclear(String texto) {
    var i = 0;
    _typeT?.cancel();
    _typeT = Timer.periodic(const Duration(milliseconds: 62), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      i++;
      _titulo.value = texto.substring(0, math.min(i, texto.length));
      if (i >= texto.length) t.cancel();
    });
  }

  // ¿Se permiten todas las frases ya? (tap = acelerar)
  void _tap() {
    if (_fase == 1 && _linea < widget.cosecha.lineas.length - 1) {
      setState(() => _linea++);
      return;
    }
    if (_fase == 1) {
      _empezarVuelo();
      return;
    }
    if (_fase == 3 && _finListo) {
      widget.onDone();
    }
  }

  void _empezarVuelo() {
    setState(() {
      _fase = 2;
      _linea = 0;
    });
    _lanzarLinea();
  }

  Future<void> _lanzarLinea() async {
    if (!mounted) return;
    if (_linea >= widget.cosecha.lineas.length) {
      _finalDelRitual();
      return;
    }
    // v14.41 · LOS EPÍLOGOS NO VUELAN — lo ya cobrado en vivo no
    // vuelve a sumar (pagada está): la línea pasa de largo, sin
    // chip, sin rodillo — sólo su historia quedó contada.
    if (widget.cosecha.lineas[_linea].epilogo) {
      setState(() => _linea++);
      _lanzarLinea();
      return;
    }
    _aterrizoEsta = false;
    _vuelo.forward(from: 0);
  }

  /// El aterrizaje de la línea actual: rodillo rueda +N, la frase
  /// se desintegra, y a los 600 ms parte la siguiente.
  Future<void> _aterrizarLinea() async {
    if (!mounted) return;
    _Haptica.medium();
    // v14.48 · LA ONDA — el chip besa la llama y la luz se abre desde
    // el fuego (el mismo latido del impacto del tour).
    _flare.forward(from: 0);
    // v14.48 · LA ONDA — el chip besa la llama y la luz se abre desde
    // el fuego (el mismo latido del impacto del tour).
    _flare.forward(from: 0);
    final lin = widget.cosecha.lineas[_linea];
    final desde = widget.fuegoActual + _cobradas;
    _cobradas += lin.fuego;
    final hasta = math.min(100, widget.fuegoActual + _cobradas);
    // El rodillo rueda (el proxy de la casa tapa el número real).
    kBonusOdometer.value = DdpOdometerState(desde, hasta, 0);
    await _rodar(desde, hasta);
    if (!mounted) return;
    if (_linea == widget.cosecha.lineas.length - 1) {
      // La última: el cobro real viaja con el clavado del rodillo.
      if (!_cobrado) {
        _cobrado = true;
        unawaited(widget.onCobrar());
      }
    }
    // v14.41 · seguro del epílogo: si la última línea era un
    // epílogo (no aterrizó por aquí), el final del ritual cobra.
    // Desintegración de la frase + aire → la siguiente.
    await Future<void>.delayed(const Duration(milliseconds: 620));
    if (!mounted) return;
    setState(() => _linea++);
    _lanzarLinea();
  }

  /// La curva del rodillo (easeOutQuint — la del tragaperras), con
  /// timer cancelable: si el ritual muere a media rodada, NADA queda
  /// pendiendo (el rodillo se apaga limpio).
  Future<void> _rodar(int desde, int hasta) async {
    const dur = Duration(milliseconds: 900);
    final t0 = DateTime.now();
    while (mounted) {
      final t = DateTime.now().difference(t0).inMilliseconds / dur.inMilliseconds;
      if (t >= 1) break;
      final eased = 1 - math.pow(1 - t, 5).toDouble();
      kBonusOdometer.value =
          DdpOdometerState(desde, hasta, eased.clamp(0.0, 1.0));
      final completer = Completer<void>();
      _rodarT?.cancel();
      _rodarT = Timer(const Duration(milliseconds: 16), completer.complete);
      await completer.future;
    }
    if (mounted) kBonusOdometer.value = DdpOdometerState(desde, hasta, 1);
  }

  Future<void> _finalDelRitual() async {
    if (!mounted) return;
    // v14.41 · EL COBRO JAMÁS SE PIERDE — aunque todas las líneas
    // fueran epílogos, el ritual cobra lo congelado al final.
    if (!_cobrado) {
      _cobrado = true;
      unawaited(widget.onCobrar());
    }
    _Haptica.heavy();
    setState(() => _fase = 3);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) setState(() => _finListo = true);
  }

  // ── EL LIENZO ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // SIN Positioned: quien la monta la posicione (la casa la vive
    // en un Positioned.fill) — un Positioned aquí competiría con el
    // de su anfitrión (ParentData duplicado).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: Stack(
        children: [
            // EL VELO — la casa respira detrás, oscurecida.
            Positioned.fill(
              child: Container(color: const Color(0xEE050505)),
            ),
            // v14.48 · EL RESPLANDOR YA NO BORRONA — la denuncia:
            // «la animación no se ve porque está borroso, hay una
            // especie de resplandor». El aura gigante (radio ~280 con
            // alfa .4) lavaba toda la pantalla durante el vuelo. Hoy:
            // una brasa pequeña y tenue SOLO en la vela y las frases
            // — durante el VUELO el cielo queda LIMPIO (el número se
            // ve nítido de punta a punta) y al ATERRIZAR nace la ONDA
            // DE LUZ del tour (la misma firma del spotlight).
            if (_fase == 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _AuraPainter(
                      centro: widget.destinoFlama,
                      respira: _aura,
                      intensidad: 0.30,
                    ),
                  ),
                ),
              ),
            // LA ONDA DE LUZ del impacto (la firma del tour, calcada).
            if (_fase == 2)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _flare,
                    builder: (context, _) => CustomPaint(
                      painter: _FlarePainter(
                        centro: widget.destinoFlama,
                        t: _flare.value,
                      ),
                    ),
                  ),
                ),
              ),
            // EL TÍTULO (tecado) — v14.47 · SÓLO en la vela y las
            // frases. Al empezar el VUELO el cielo se LIMPIA (el
            // blur 26 del título ponía todo borroso justo cuando el
            // número viajaba y se sumaba — orden del Director): la
            // suma se ve directa, el número normal, el fuego limpio.
            if (_fase <= 1)
              Positioned(
                top: 108,
                left: 24,
                right: 24,
                child: Column(
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: _titulo,
                      builder: (context, t, _) => Text(
                        t,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 21,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 7,
                          color: Color(0xFFF3E9D2),
                          shadows: [
                            Shadow(
                                color: FColors.flameAt(0.28), blurRadius: 10),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'LA COSECHA DE LA NOCHE',
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 4,
                        color: Color(0x99C9C2B4),
                      ),
                    ),
                  ],
                ),
              ),
            // LAS FRASES (fase 1) — una a una, épicas.
            if (_fase == 1) _buildFrases(),
            // EL VUELO (fase 2) — las líneas vivas + el chip viajero.
            if (_fase == 2) _buildVuelo(),
            // LA LLAMA (fase 3) — el cierre.
            if (_fase == 3) _buildLlama(),
            // La señal de vida (el dedo puede acelerar).
            if (_fase == 1 || (_fase == 3 && _finListo))
              Positioned(
                bottom: 46,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(
                    _fase == 1 ? 'TOCA PARA CONTINUAR' : 'TOCAR PARA SEGUIR',
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 9,
                      letterSpacing: 3.5,
                      color: Color(0x59C9C2B4),
                    ),
                  ),
                ),
              ),
          ],
      ),
    );
  }

  Widget _buildFrases() {
    final lin = widget.cosecha.lineas[_linea];
    return Positioned.fill(
      child: Center(
        child: _FraseEntrante(
          key: ValueKey('frase-$_linea'),
          linea: lin,
        ),
      ),
    );
  }

  Widget _buildVuelo() {
    final lineas = widget.cosecha.lineas;
    return Stack(
      children: [
        // Las frases ya cobradas SE DESINTEGRAN; la actual espera su
        // chip; las que faltan, en su sitio.
        for (var i = 0; i < lineas.length; i++)
          Positioned(
            top: 268.0 + i * 64,
            left: 28,
            right: 28,
            child: _FraseEnVuelo(
              key: ValueKey('vuelo-$i'),
              linea: lineas[i],
              estado: i < _linea
                  ? _FraseEstado.desintegrandose
                  : i == _linea
                      ? _FraseEstado.volando
                      : _FraseEstado.esperando,
            ),
          ),
        // El chip de verdad (posición animada por el painter).
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _vuelo,
              builder: (context, _) {
                final v = _vuelo.value;
                if (v <= 0.02) return const SizedBox.shrink();
                // v14.47 · EL NÚMERO REAL VIAJA — antes el pintor
                // dibujaba un «+» solitario (¡el número nunca voló!):
                // hoy viaja «+N» con la talla y el doble glow del
                // tragaperras del tour — el vuelo del spotlight.
                final pendientes = widget.cosecha.lineas
                    .where((l) => !l.epilogo)
                    .toList();
                final idx = pendientes.isEmpty
                    ? 0
                    : _linea.clamp(0, pendientes.length - 1);
                // v14.48 · EL ORIGEN EXACTO — el chip nace donde vive
                // el número de la línea (su borde derecho, medido del
                // layout vivo: left:28/right:28 → el número pega al
                // margen derecho) y vuela a LA LLAMA. Nada de coordenadas
                // a ciegas: «de forma exacta», como pidió el Director.
                return CustomPaint(
                  painter: _ChipViajeroPainter(
                    progreso: v,
                    origen: Offset(
                        MediaQuery.sizeOf(context).width - 46,
                        268.0 + _linea * 64 + 18),
                    destino: widget.destinoFlama,
                    monto: pendientes.isEmpty ? 0 : pendientes[idx].fuego,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLlama() {
    final total = widget.cosecha.total;
    return Positioned.fill(
      child: Center(
        child: FadeTransition(
          opacity: _aura,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TU FUEGO AMANECE MÁS FUERTE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 17,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 3,
                  color: Color(0xFFF3E9D2),
                  shadows: [
                    Shadow(color: FColors.flameAt(0.5), blurRadius: 22),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '+$total',
                style: TextStyle(
                  fontFamily: 'BebasNeue',
                  fontSize: 58,
                  height: 1,
                  letterSpacing: 2,
                  color: FColors.flame,
                  shadows: [
                    Shadow(color: Color(0xB3E0421B), blurRadius: 18),
                    Shadow(color: FColors.flameAt(0.5), blurRadius: 34),
                    Shadow(color: FColors.mist(0.4), blurRadius: 8),
                  ],
                ),
              ),
              // v14.46 · EL PROGRESO DEL CAMINO — «que se vea el
              // progreso que has hecho desde el día de que
              // comenzaste»: el día N de tu camino, bajo el total.
              if ((widget.cosecha.progreso ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  widget.cosecha.progreso!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 2.6,
                    color: Color(0xFFC9C2B4),
                    shadows: [
                      Shadow(color: FColors.flameAt(0.25), blurRadius: 14),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// La animación de una frase que ENTRA (fase 1): etiqueta tecleada,
/// valor contado y +N con punch — la entrada épica.
class _FraseEntrante extends StatefulWidget {
  final AmanecerLinea linea;
  const _FraseEntrante({super.key, required this.linea});

  @override
  State<_FraseEntrante> createState() => _FraseEntranteState();
}

class _FraseEntranteState extends State<_FraseEntrante>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<String> _etiqueta = ValueNotifier('');
  double _valor = 0;
  late final AnimationController _punch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void initState() {
    super.initState();
    final lin = widget.linea;
    var i = 0;
    Timer.periodic(const Duration(milliseconds: 34), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      i++;
      _etiqueta.value =
          lin.etiqueta.substring(0, math.min(i, lin.etiqueta.length));
      if (i >= lin.etiqueta.length) t.cancel();
    });
    // El valor cuenta y el +N golpea.
    _punch.forward(from: 0);
    final t0 = DateTime.now();
    Timer.periodic(const Duration(milliseconds: 30), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final e = DateTime.now().difference(t0).inMilliseconds / 700;
      if (e >= 1) {
        _valor = 1;
        t.cancel();
      } else {
        _valor = 1 - math.pow(1 - e, 3).toDouble();
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _etiqueta.dispose();
    _punch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lin = widget.linea;
    final numero = int.tryParse(
            lin.valor.replaceAll(RegExp(r'[^0-9]'), '')) ??
        0;
    final valorMostrado = (numero * _valor).round();
    final sufijo = lin.valor.contains('h') ? ' h' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF5161616), Color(0xFA0B0B0B)],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: FColors.mist(0.2), width: 0.5),
        boxShadow: [
          BoxShadow(color: FColors.scrim(0.6), blurRadius: 40, offset: Offset(0, 8)),
          BoxShadow(color: FColors.flameAt(0.15), blurRadius: 60, spreadRadius: -20),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<String>(
            valueListenable: _etiqueta,
            builder: (context, e, _) => Text(
              e,
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 23,
                fontWeight: FontWeight.w300,
                letterSpacing: 1.5,
                color: Color(0xFFF3E9D2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$valorMostrado$sufijo',
                style: const TextStyle(
                  fontFamily: 'BebasNeue',
                  fontSize: 44,
                  height: 1,
                  letterSpacing: 1,
                  color: Color(0xFFF3E9D2),
                ),
              ),
              const SizedBox(width: 18),
              ScaleTransition(
                scale: Tween(begin: 0.4, end: 1.0)
                    .animate(CurvedAnimation(parent: _punch, curve: Curves.easeOutBack)),
                child: Text(
                  '+${lin.fuego}',
                  style: TextStyle(
                    fontFamily: 'BebasNeue',
                    fontSize: 34,
                    height: 1,
                    color: FColors.flame,
                    shadows: [
                      Shadow(color: FColors.flameAt(0.5), blurRadius: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _FraseEstado { esperando, volando, desintegrandose }

/// Una frase durante el vuelo: quieta (esperando), iluminada (la que
/// vuela) o DESINTEGRÁNDOSE en brasas (la ya cobrada).
class _FraseEnVuelo extends StatefulWidget {
  final AmanecerLinea linea;
  final _FraseEstado estado;
  const _FraseEnVuelo(
      {super.key, required this.linea, required this.estado});

  @override
  State<_FraseEnVuelo> createState() => _FraseEnVueloState();
}

class _FraseEnVueloState extends State<_FraseEnVuelo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dis = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );

  @override
  void didUpdateWidget(covariant _FraseEnVuelo old) {
    super.didUpdateWidget(old);
    if (widget.estado == _FraseEstado.desintegrandose &&
        old.estado != _FraseEstado.desintegrandose) {
      _dis.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _dis.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lin = widget.linea;
    final iluminada = widget.estado == _FraseEstado.volando;
    return AnimatedBuilder(
      animation: _dis,
      builder: (context, _) {
        final d = _dis.value;
        final op = widget.estado == _FraseEstado.desintegrandose
            ? (1 - d).clamp(0.0, 1.0)
            : widget.estado == _FraseEstado.esperando
                ? 0.55
                : 1.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // La frase (sube y se apaga al desintegrarse).
            Opacity(
              opacity: op,
              child: Transform.translate(
                offset: Offset(0, -18 * d),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        lin.etiqueta,
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 13,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 1.8,
                          color: iluminada
                              ? const Color(0xFFF3E9D2)
                              : const Color(0xFFC9C2B4),
                        ),
                      ),
                    ),
                    Text(
                      lin.valor,
                      style: TextStyle(
                        fontFamily: 'BebasNeue',
                        fontSize: 20,
                        color: iluminada
                            ? const Color(0xFFF3E9D2)
                            : const Color(0xFFC9C2B4),
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (lin.epilogo)
                      Text(
                        'YA COBRADO',
                        style: TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: 13,
                          letterSpacing: 1.8,
                          color: iluminada
                              ? const Color(0x99C9C2B4)
                              : const Color(0x66C9C2B4),
                        ),
                      )
                    else
                      Text(
                        '+${lin.fuego}',
                        style: TextStyle(
                          fontFamily: 'BebasNeue',
                          fontSize: 22,
                          color: iluminada
                              ? FColors.flame
                              : FColors.flameAt(0.7),
                        shadows: iluminada
                            ? [
                                Shadow(
                                    color: FColors.flameAt(0.5),
                                    blurRadius: 16),
                              ]
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // LAS BRASAS de la desintegración.
            if (widget.estado == _FraseEstado.desintegrandose)
              Positioned.fill(
                child: CustomPaint(
                  painter: _BrasasPainter(progreso: d),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// El pintor del chip viajero: Bézier cuadrática + estela de brasas
/// (la firma del vuelo del bautismo, calcada).
class _ChipViajeroPainter extends CustomPainter {
  final double progreso;
  final Offset origen;
  final Offset destino;

  /// v14.47 · EL NÚMERO QUE VIAJA — el monto real de la línea
  /// («+4»), no un signo suelto: el Director quiere ver EL NÚMERO
  /// volar hacia su fuego, como el «+5» del tour.
  final int monto;

  _ChipViajeroPainter({
    required this.progreso,
    required this.origen,
    required this.destino,
    this.monto = 0,
  });

  static const _tImpacto = 0.62;

  Offset _pos(double e) {
    final control = Offset(
      (origen.dx + destino.dx) / 2 - 36,
      (origen.dy + destino.dy) / 2 + 30,
    );
    final mt = 1 - e;
    return Offset(
      mt * mt * origen.dx + 2 * mt * e * control.dx + e * e * destino.dx,
      mt * mt * origen.dy + 2 * mt * e * control.dy + e * e * destino.dy,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progreso >= _tImpacto) return; // ya aterrizó: manda el rodillo
    final e = Curves.easeInOutCubic
        .transform((progreso / _tImpacto).clamp(0.0, 1.0));
    // La estela.
    for (var i = 0; i < 10; i++) {
      final ee = (e - i * 0.028).clamp(0.0, 1.0);
      if (ee <= 0) continue;
      final p = _pos(ee);
      final alpha = (1 - i / 10) * 0.5 * (1 - progreso / _tImpacto);
      final rect = Rect.fromCircle(center: p, radius: 6 - i * 0.4);
      final paint = Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFD24A).withValues(alpha: alpha),
          FColors.flame.withValues(alpha: alpha * 0.4),
          Colors.transparent,
        ]).createShader(rect);
      canvas.drawOval(rect, paint);
    }
    // v14.47 · EL NÚMERO, NO EL SIGNO — «+N» con la talla del tour
    // (28), su blanco caliente al despegar y el doble glow que lo
    // funde con la llama al llegar: un número REAL viajando.
    // v14.48 · EL REBOTE DE LA LLEGADA — el último 20 % del vuelo
    // aprieta con easeOutBack (la firma «tragaperras» que el Director
    // reconoce del tour): el número llega y SE CLAVA con un latio.
    final eB = e > .8
        ? .8 + (Curves.easeOutBack.transform((e - .8) / .2)) * .2
        : e;
    final p = _pos(eB.clamp(0.0, 1.0));
    final tp = TextPainter(
      text: TextSpan(
        text: '+$monto',
        style: TextStyle(
          fontFamily: 'BebasNeue',
          fontSize: 28,
          letterSpacing: 1,
          color: Color.lerp(
              FColors.ember, const Color(0xFFFFFFFF), .18 * e),
          shadows: [
            Shadow(
                color: const Color(0xE6E0421B)
                    .withValues(alpha: .5 + .5 * e),
                blurRadius: 14),
            Shadow(
                color: FColors.flameAt(0.5)
                    .withValues(alpha: .5 + .5 * e),
                blurRadius: 28 + 10 * e),
            Shadow(
                color: FColors.mist(0.4).withValues(alpha: .6 * e),
                blurRadius: 8),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final scale = .92 + .38 * e;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(scale);
    canvas.translate(-tp.width / 2, -tp.height / 2);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChipViajeroPainter old) =>
      old.progreso != progreso;
}

/// Las brasas de la desintegración: puntitos que nacen de la línea y
/// suben apagándose.
class _BrasasPainter extends CustomPainter {
  final double progreso;
  _BrasasPainter({required this.progreso});

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final x = rnd.nextDouble() * size.width;
      final born = rnd.nextDouble() * 0.5;
      final t = ((progreso - born) / 0.5).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final y = size.height / 2 - t * (34 + rnd.nextDouble() * 30);
      final alpha = (1 - t) * (1 - t) * 0.85;
      final r = (2.6 - 1.6 * t) * (0.6 + rnd.nextDouble() * 0.8);
      final rect = Rect.fromCircle(center: Offset(x, y), radius: r * 3);
      final paint = Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFD24A).withValues(alpha: alpha),
          FColors.flame.withValues(alpha: alpha * 0.45),
          Colors.transparent,
        ]).createShader(rect);
      canvas.drawOval(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BrasasPainter old) =>
      old.progreso != progreso;
}

/// v14.48 · LA ONDA DE LUZ DEL IMPACTO — el gemelo del _LightPainter
/// del tour: un aro cálido que nace en la llama y se disuelve. Es la
/// firma del spotlight, puesta al servicio del amanecer.
class _FlarePainter extends CustomPainter {
  final Offset centro;
  final double t;
  _FlarePainter({required this.centro, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final abre = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
    final r = 18 + 76 * abre;
    final alfa = (1 - t) * (1 - t) * 0.55;
    final rect = Rect.fromCircle(center: centro, radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * (1 - t) + .6
      ..shader = RadialGradient(colors: [
        FColors.gold.withValues(alpha: alfa),
        FColors.flame.withValues(alpha: alfa * .5),
        Colors.transparent,
      ], stops: const [0, .62, 1]).createShader(rect);
    canvas.drawOval(rect, paint);
    final rect2 = Rect.fromCircle(center: centro, radius: r * .55);
    final paint2 = Paint()
      ..shader = RadialGradient(colors: [
        FColors.gold.withValues(alpha: alfa * .8),
        FColors.flame.withValues(alpha: alfa * .35),
        Colors.transparent,
      ], stops: const [0, .5, 1]).createShader(rect2);
    canvas.drawOval(rect2, paint2);
  }

  @override
  bool shouldRepaint(covariant _FlarePainter old) => old.t != t;
}


/// El aura que respira sobre el fuego de la esquina durante todo el
/// ritual — la promesa de lo que viene.
class _AuraPainter extends CustomPainter {
  final Offset centro;
  final Animation<double> respira;
  final double intensidad;

  _AuraPainter({
    required this.centro,
    required this.respira,
    required this.intensidad,
  }) : super(repaint: respira);

  @override
  void paint(Canvas canvas, Size size) {
    final t = respira.value;
    final i = (intensidad * (0.75 + 0.25 * t)).clamp(0.0, 1.0);
    // v14.48 · LA BRASA, NO LA NIEBLA — 58 px de radio (antes ~280):
    // un calor puntual sobre la llama, no un velo sobre la pantalla.
    final r = 46 + 12 * t;
    final rect = Rect.fromCircle(center: centro, radius: r);
    final paint = Paint()
      ..shader = RadialGradient(colors: [
        FColors.flame.withValues(alpha: 0.26 * i),
        const Color(0xFFE0421B).withValues(alpha: 0.10 * i),
        Colors.transparent,
      ], stops: const [
        0.0,
        0.4,
        1.0
      ]).createShader(rect);
    canvas.drawOval(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _AuraPainter old) =>
      old.intensidad != intensidad;
}

