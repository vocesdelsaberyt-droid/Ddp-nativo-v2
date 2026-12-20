import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math' as math;
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import 'senda_arma.dart';
import 'senda_code.dart';
import 'senda_overlays.dart';
import 'senda_scene.dart' show ellipticalRadial;
import 'senda_search.dart';
import 'senda_track.dart';
import '../../../theme/fuego_tokens.dart';

// ── colores del canon (ob-*/arm-*) ──
const Color _kAmber = FColors.ember;
const Color _kCream = Color(0xFFFFF3D9);

/// El botón que late al toque (scale .97 como el :active del canon).
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double pressed;
  const Pressable({super.key, required this.child, required this.onTap, this.pressed = .97});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.pressed : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// EL CTA de la senda (v37.13: Sora 600 · naranja fundido · esquinas 2px).
class ObCta extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget? icon;
  const ObCta({super.key, required this.label, required this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: const LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFFFF9A2F), Color(0xFFE6741A)]),
          boxShadow: [
            BoxShadow(
                color: FColors.flameAt(0.5).withValues(alpha: .5),
                blurRadius: 36, offset: const Offset(0, 16), spreadRadius: -12),
            BoxShadow(
                color: const Color(0x76E0421B).withValues(alpha: .46),
                blurRadius: 16, offset: const Offset(0, 6), spreadRadius: -6),
            BoxShadow(
                color: FColors.flameAt(0.5).withValues(alpha: .5),
                blurRadius: 60, offset: Offset.zero, spreadRadius: -20),
          ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: 9)],
              Text(label,
                  style: const TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 3.5,
                      color: Color(0xFF0B0B0B))),
            ],
          ),
        ),
      ),
    );
  }
}

/// El rombo oscuro que abre los CTAs de forja.
const String _kDiamondSvg =
    '<svg width="12" height="12" viewBox="0 0 24 24"><path d="M12 2.5l7 5.8-7 13.2-7-13.2 7-5.8z" fill="#241300"/></svg>';

Widget diamondIcon() => svg(_kDiamondSvg, w: 12, h: 12);

/// el kicker de la senda — Sora 500 · ámbar con aura.
class ObKick extends StatelessWidget {
  final String text;
  const ObKick(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    return Text(text,
        textAlign: TextAlign.center,
        style: TextStyle(
            fontFamily: F.fontData,
            fontSize: 9,
            fontWeight: FontWeight.w500,
            letterSpacing: 3.5,
            color: _kAmber,
            shadows: [
              Shadow(color: FColors.flameAt(0.42), blurRadius: 14),
              Shadow(color: FColors.emberAt(0.3), blurRadius: 4),
            ]));
  }
}

// ═══════════════════ LA VISTA ═══════════════════
class SendaView extends StatefulWidget {
  const SendaView({super.key});

  @override
  State<SendaView> createState() => _SendaViewState();
}

class _SendaViewState extends State<SendaView> {
  // el vuelo del leño (dispara la animación en la escena)
  int _flight = 0;
  int? _holdStep; // mantiene el paso 0 mientras el leño vuela
  // el toast propio de la senda
  String _toastMsg = '';
  bool _toastOn = false;

  // el draft de la armería (NO persiste: sólo al FORJAR — canon TB)
  String _shape = 'clasico';
  String _sym = 'rayo';
  String? _tint; // null = LA CASA
  String? _div; // null = LISO
  String? _filo; // null = LA CASA
  String? _timbre; // null = NADA
  final _armName = TextEditingController();

  // v17.6.0 · EL DRAFT VIVE (orden del Director): lo que el usuario
  // elige en la armería — escudo, símbolo, tinte, filo, timbre y
  // nombre — se guarda al momento y renace al volver. Nadie pierde
  // su escudo por no ser (todavía) EL DORADO.
  static const _kDraft = 'fuego.senda.draft';
  Timer? _draftT;
  void _guardarDraft() {
    _draftT?.cancel();
    _draftT = Timer(const Duration(milliseconds: 600), _guardarDraftInmediato);
  }

  Future<void> _guardarDraftInmediato() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kDraft, jsonEncode({
        'shape': _shape,
        'sym': _sym,
        'tint': _tint,
        'div': _div,
        'filo': _filo,
        'timbre': _timbre,
        'name': _armName.text,
      }));
    } catch (_) {}
  }

  Future<void> _cargarDraft() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_kDraft);
      if (raw == null || raw.isEmpty) return;
      final d = jsonDecode(raw);
      if (d is! Map) return;
      setState(() {
        _shape = (d['shape'] as String?) ?? _shape;
        _sym = (d['sym'] as String?) ?? _sym;
        _tint = d['tint'] as String?;
        _div = d['div'] as String?;
        _filo = d['filo'] as String?;
        _timbre = d['timbre'] as String?;
      });
      final n = (d['name'] as String?) ?? '';
      if (n.isNotEmpty) _armName.text = n;
    } catch (_) {}
  }

  @override
  void dispose() {
    _toastT?.cancel();
    _holdT?.cancel();
    // v17.6.0 · el draft se guarda al salir (por si el último cambio
    // no llegó a pasar por el debounce).
    _draftT?.cancel();
    _guardarDraftInmediato();
    _armName.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // v17.6.0 · el draft renace — y cada cambio se guarda al momento.
    _cargarDraft();
    _armName.addListener(_guardarDraft);
    // obBoot del canon: toda llegada a la senda aterriza DIRECTO en el
    // PASO 1 (si nadie lo hizo ya — el redirect de la tab lo llama)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = AppScope.of(context);
      if (app.obScr == ObScr.cover && !app.ntJoined) app.obEnter();
    });
  }

  /// v14.50 · el toast y el vuelo del leño, EN CASA — Timers
  /// propios cancelados al morir (nada de relojes huérfanos).
  Timer? _toastT;
  Timer? _holdT;

  void obToast(String msg) {
    setState(() {
      _toastMsg = msg;
      _toastOn = true;
    });
    _toastT?.cancel();
    _toastT = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _toastOn = false);
    });
  }

  void _onCta1() {
    final app = AppScope.of(context);
    if (!app.obFed) {
      // EL LEÑO VUELA — la escena arde y después el camino se abre
      setState(() {
        _flight++;
        _holdStep = 0;
      });
      app.obFeedFire();
      obToast('AVIVAS NUESTRO FUEGO');
      _holdT?.cancel();
      _holdT = Timer(const Duration(milliseconds: 640), () {
        if (mounted) setState(() => _holdStep = null);
      });
    } else {
      app.obFeedFire(); // SEGUIR EL CAMINO
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final scr = app.obScr;
        final step = app.obStep;
        final visualStep = _holdStep ?? step;
        return Stack(
          children: [
            // #viewNoTribe::before — el aura de la senda
            const Positioned.fill(child: _SendaBackground()),
            Column(
              children: [
                _obTop(scr, step, app),
                Expanded(
                  child: Stack(
                    children: [
                      // LA PISTA · 2 pasos
                      Positioned.fill(
                        child: Offstage(
                          offstage: scr != ObScr.track,
                          child: SendaTrack(
                            step: visualStep,
                            fed: app.obFed,
                            flight: _flight,
                            onCta1: _onCta1,
                          ),
                        ),
                      ),
                      // BUSCAR TRIBU
                      Positioned.fill(
                        child: Offstage(
                          offstage: scr != ObScr.search,
                          child: SendaSearch(onToast: obToast),
                        ),
                      ),
                      // TENGO UN CÓDIGO
                      Positioned.fill(
                        child: Offstage(
                          offstage: scr != ObScr.code,
                          child: SendaCode(onToast: obToast),
                        ),
                      ),
                      // LA ARMERÍA
                      Positioned.fill(
                        child: Offstage(
                          offstage: scr != ObScr.arma,
                          child: SendaArma(
                            shape: _shape,
                            sym: _sym,
                            tint: _tint,
                            div: _div,
                            filo: _filo,
                            timbre: _timbre,
                            nameCtrl: _armName,
                            onToast: obToast,
                            onDraft: (
                              String shape,
                              String sym,
                              String? tint,
                              String? div,
                              String? filo,
                              String? timbre,
                            ) {
                              setState(() {
                                _shape = shape;
                                _sym = sym;
                                _tint = tint;
                                _div = div;
                                _filo = filo;
                                _timbre = timbre;
                              });
                              // v17.6.0 · el draft vive: se guarda al
                              // momento, sin esperar a la forja.
                              _guardarDraft();
                            },
                          ),
                        ),
                      ),
                      // el grano del cuerpo (ob-grain vive DENTRO de ob-body,
                      // z9: sobre el contenido, BAJO los overlays z70/120/140)
                      const Positioned.fill(
                          child: IgnorePointer(child: _SendaGrain())),
                    ],
                  ),
                ),
              ],
            ),
            // el toast propio de la senda
            _toast(),
            // LA LLAVE premium
            if (app.obKeyOpen)
              KeyOverlay(
                draft: (
                  shape: _shape,
                  sym: _sym,
                  tint: _tint,
                  div: _div,
                  filo: _filo,
                  timbre: _timbre
                ),
                name: _armName.text.trim().toUpperCase(),
                onToast: obToast,
              ),
            // LA BIENVENIDA que arde
            if (app.obCerOn)
              CerOverlay(
                draft: (
                  shape: _shape,
                  sym: _sym,
                  tint: _tint,
                  div: _div,
                  filo: _filo,
                  timbre: _timbre
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _toast() {
    return AnimatedOpacity(
      opacity: _toastOn ? 1 : 0,
      duration: const Duration(milliseconds: 300),
      child: AnimatedSlide(
        offset: _toastOn ? Offset.zero : const Offset(0, 16 / 40),
        duration: const Duration(milliseconds: 300),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 96, left: 36, right: 36),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xF7282014), Color(0xF714100B)]),
                border: Border.all(color: FColors.goldAt(0.42).withValues(alpha: .42)),
                boxShadow: [
                  BoxShadow(
                      color: FColors.scrim(0.6), blurRadius: 38, offset: Offset(0, 14)),
                  BoxShadow(
                      color: FColors.flameAt(0.12).withValues(alpha: .12),
                      blurRadius: 26),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: Alignment(-.35, -.35),
                        colors: [Color(0xFFFFF3D9), FColors.ember, FColors.flameAt(0.0)],
                        stops: [0, .6, 1],
                      ),
                      boxShadow: [
                        BoxShadow(color: FColors.emberAt(0.9), blurRadius: 8)
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(_toastMsg,
                        style: const TextStyle(
                            fontFamily: F.fontData,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            height: 1.55,
                            color: _kCream)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // LA CORONA de la vista
  Widget _obTop(ObScr scr, int step, AppState app) {
    final showBack = scr == ObScr.track ? step > 0 : true;
    final showSkip = scr == ObScr.track && step < 1;
    final maxStep = math.max(app.obMax, step);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 58, 16, 8),
      constraints: const BoxConstraints(minHeight: 76),
      child: Row(
        children: [
          // back — el ala izquierda vive siempre (grid 1fr·auto·1fr)
          SizedBox(
            width: 34,
            height: 34,
            child: Visibility(
              visible: showBack,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Pressable(
                onTap: () {
                  if (scr == ObScr.track) {
                    app.goStep(math.max(0, step - 1));
                  } else {
                    app.obGoScr(ObScr.track);
                    app.goStep(1);
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0x0DFFF4D9).withValues(alpha: .05),
                    border: Border.all(color: FColors.emberAt(0.25).withValues(alpha: .25)),
                  ),
                  child: const Center(
                    child: _BackChevron(),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: scr == ObScr.track
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < 2; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          _Seg(
                            on: i <= maxStep,
                            now: i == step,
                            onTap: () {
                              if (i <= maxStep) app.goStep(i);
                            },
                          ),
                        ],
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          // SALTAR › — el ala derecha. VERDAD DEL CANON: el ob-skip es
          // NO-POSICIONADO y el velo opaco #viewNoTribe::before lo pinta
          // DEBAJO (medido: 0px brillantes en las capturas canon 20/21 —
          // «sin él, Chromium NO PINTA el botón», la misma lección del
          // v37.4 back). El hit-test del navegador SÍ lo oye: invisible
          // pero VIVO, igual que la casa manda.
          SizedBox(
            width: 52,
            height: 28,
            child: showSkip
                ? Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => app.goStep(1),
                      child: const SizedBox(width: 67, height: 23),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// el chevron de vuelta (svg 15×15 stroke 2.4 del canon).
class _BackChevron extends StatelessWidget {
  const _BackChevron();
  @override
  Widget build(BuildContext context) {
    return svg(svgBack, w: 15, h: 15, color: _kAmber);
  }
}

class _Seg extends StatelessWidget {
  final bool on, now;
  final VoidCallback onTap;
  const _Seg({required this.on, required this.now, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 44,
        height: 23,
        child: Center(
          child: _SegPaint(on: on, now: now),
        ),
      ),
    );
  }
}

class _SegPaint extends StatefulWidget {
  final bool on, now;
  const _SegPaint({required this.on, required this.now});
  @override
  State<_SegPaint> createState() => _SegPaintState();
}

class _SegPaintState extends State<_SegPaint>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2100))
    ..repeat(reverse: true);
  }

  late final AnimationController _breath;
  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on) {
      return Container(
        width: 34,
        height: 3,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          color: const Color(0x1CFFF4D9).withValues(alpha: .11),
          border: Border.all(
              width: 1, color: const Color(0x17FFF4D9).withValues(alpha: .09)),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _breath,
      builder: (_, __) {
        final glow = widget.now ? .7 + .2 * _breath.value : .38;
        return Container(
          width: 34,
          height: 3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            gradient: widget.now
                ? const LinearGradient(
                    colors: [Color(0xFFFFE9B8), FColors.ember])
                : const LinearGradient(
                    colors: [FColors.gold, FColors.flame]),
            boxShadow: [
              BoxShadow(
                  color: FColors.ember.withValues(alpha: glow),
                  blurRadius: widget.now ? 12 : 8),
            ],
          ),
        );
      },
    );
  }
}

/// #viewNoTribe::before — las tres auroras radiales de la senda.
class _SendaBackground extends StatelessWidget {
  const _SendaBackground();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _SendaBgPainter(), size: Size.infinite);
  }
}

class _SendaBgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // CSS background: layer1, layer2, layer3 → la PRIMERA es la de ARRIBA:
    // se pinta al revés (base oscura primero · aura ámbar · aura naranja).
    // (el orden directo enterraba los glows bajo la base opaca — la senda
    // perdía TODO el calor de su atmósfera)

    // radial-gradient(100% 70% at 50% 46%, #14110C → #0C0B09 → #080807)
    // — la base opaca, abajo del todo
    ellipticalRadial(canvas, rect, Offset(size.width * .5, size.height * .46),
        size.width * 1.0, size.height * .7, [
          const Color(0xFF14110C),
          const Color(0xFF0C0B09),
          const Color(0xFF080807)
        ], const [0, .68, 1]);
    // radial-gradient(80% 40% at 50% 6%, …) — el aliento ámbar
    ellipticalRadial(canvas, rect, Offset(size.width * .5, size.height * .06),
        size.width * .8, size.height * .4,
        [FColors.emberAt(0.08), Colors.transparent], const [0, .6]);
    // radial-gradient(160% 100% at 50% -20%, …) — el fuego arde fuera de
    // encuadre y baña la interfaz (esencia premium DDP), ARRIBA de todo
    ellipticalRadial(canvas, rect, Offset(size.width * .5, -size.height * .2),
        size.width * 1.6, size.height * 1.0, [
          FColors.flameAt(0.16),
          FColors.flameAt(0.06),
          Colors.transparent
        ], const [0, .25, .55]);
  }

  @override
  bool shouldRepaint(covariant _SendaBgPainter old) => false;
}

/// ob-grain — el grano blanco (3%) de la senda, opacidad .55.
class _SendaGrain extends StatefulWidget {
  const _SendaGrain();
  @override
  State<_SendaGrain> createState() => _SendaGrainState();
}

class _SendaGrainState extends State<_SendaGrain> {
  ui.Image? _cache;
  @override
  void initState() {
    super.initState();
    _build();
  }

  void _build() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    final paint = Paint();
    for (int y = 0; y < 200; y++) {
      for (int x = 0; x < 200; x++) {
        final n1 = _rnd(x * 3, y * 7);
        final n2 = _rnd(x * 13 + 5, y * 29 + 11);
        final n = n1 * .65 + n2 * .35;
        final a = (n * .03 * 255).round();
        paint.color = Color.fromARGB(a, 255, 255, 255);
        c.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), paint);
      }
    }
    recorder.endRecording().toImage(200, 200).then((img) {
      if (mounted) setState(() => _cache = img);
    });
  }

  static double _rnd(int a, int b) {
    int h = a * 374761393 + b * 668265263;
    h = (h ^ (h >> 13)) * 1274126177;
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535;
  }

  @override
  Widget build(BuildContext context) {
    final img = _cache;
    if (img == null) return const SizedBox.shrink();
    return Opacity(
      opacity: .55,
      child: CustomPaint(
        size: Size.infinite,
        painter: _GrainTilePainter(img),
      ),
    );
  }
}

class _GrainTilePainter extends CustomPainter {
  final ui.Image img;
  _GrainTilePainter(this.img);
  @override
  void paint(Canvas canvas, Size size) {
    for (double y = 0; y < size.height; y += 200) {
      for (double x = 0; x < size.width; x += 200) {
        canvas.drawImageRect(
            img,
            Rect.fromLTWH(0, 0, 200, 200),
            Rect.fromLTWH(x, y, 200, 200),
            Paint());
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GrainTilePainter old) => false;
}
