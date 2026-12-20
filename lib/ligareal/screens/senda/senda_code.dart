// ═══ LA SENDA · TENGO UN CÓDIGO (scrCode 1:1) ═══
// La caja del código del jefe: PÍDELO AL JEFE · FUEGO-7K2M · el error
// que tiembla · ENTRAR EN LA TRIBU · ¿SIN CÓDIGO? BUSCA TU TRIBU.
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/tokens.dart';
import 'senda_view.dart';
import '../../../theme/fuego_tokens.dart';

const Color _kGold = FColors.gold;

class SendaCode extends StatefulWidget {
  final void Function(String) onToast;
  const SendaCode({super.key, required this.onToast});
  @override
  State<SendaCode> createState() => _SendaCodeState();
}

class _SendaCodeState extends State<SendaCode>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400));
  }

  final _ctrl = TextEditingController();
  late final AnimationController _shake;
  bool _wasErr = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // obGoScr('code') apaga el error anterior (canon)
    if (app.obErr && !_wasErr) {
      _wasErr = true;
      _shake.forward(from: 0);
    } else if (!app.obErr) {
      _wasErr = false;
    }
    return Column(
      children: [
        const SizedBox(height: 14), // ob-bar vacío
        Container(
          // .ob-code{margin:8px 20px 0; padding:24px 18px 20px→104}
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 104),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
                begin: Alignment(-.3, -1), end: Alignment(.4, 1),
                colors: [Color(0x0DFFF4D9), Color(0x05FFF4D9)]),
            border: Border.all(
                color: FColors.goldAt(0.28).withValues(alpha: .28)),
          ),
          child: Column(
              children: [
                const Text('PÍDELO AL JEFE DE TU TRIBU',
                    style: TextStyle(
                        fontFamily: F.fontUi,
                        fontSize: 6.8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.9,
                        color: Color(0xFFC9BEA4))),
                const SizedBox(height: 14),
                // la caja del código (borde DISCONTINUO como el canon)
                AnimatedBuilder(
                  animation: _shake,
                  builder: (_, __) {
                    double dx = 0;
                    if (_shake.isAnimating) {
                      dx = _shake.value < .25
                          ? -5 * (_shake.value / .25)
                          : _shake.value < .75
                              ? -5 + 10 * ((_shake.value - .25) / .5)
                              : 5 * (1 - (_shake.value - .75) / .25);
                    }
                    return Transform.translate(
                      offset: Offset(dx, 0),
                      child: Container(
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color:
                              const Color(0xA618140F).withValues(alpha: .65),
                        ),
                        foregroundDecoration: _DashDeco(
                          color: app.obErr
                              ? const Color(0xA6FF5A3C).withValues(alpha: .65)
                              : FColors.emberAt(0.4).withValues(alpha: .4),
                        ),
                        child: Center(
                          child: TextField(
                            controller: _ctrl,
                            textAlign: TextAlign.center,
                            maxLength: 10,
                            textCapitalization: TextCapitalization.characters,
                            onSubmitted: (_) => _go(app),
                            style: const TextStyle(
                                fontFamily: F.fontNum,
                                fontSize: 20,
                                letterSpacing: 3,
                                color: _kGold),
                            decoration: InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'FUEGO-7K2M',
                              hintStyle: TextStyle(
                                  fontFamily: F.fontNum,
                                  fontSize: 20,
                                  letterSpacing: 2,
                                  color: FColors.emberAt(0.28)),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // el error (display:none ↔ block, como el canon)
                if (app.obErr)
                  const Padding(
                    padding: EdgeInsets.only(top: 9),
                    child: Text('CÓDIGO NO ENCONTRADO',
                        style: TextStyle(
                            fontFamily: F.fontUi,
                            fontSize: 7.4,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: Color(0xFFFF6A55))),
                  ),
                const SizedBox(height: 14),
                // ENTRAR EN LA TRIBU — #obGoCode (margin-top:14 del canon)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Pressable(
                  onTap: () => _go(app),
                  pressed: .95,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 38),
                    margin: const EdgeInsets.symmetric(horizontal: 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, .55, 1],
                          colors: [
                            FColors.gold,
                            Color(0xFFF2A93C),
                            Color(0xFFD98A24)
                          ]),
                      border: Border.all(
                          color: const Color(0x8C7A4A0A).withValues(alpha: .55)),
                      boxShadow: [
                        BoxShadow(
                            color: FColors.mist(0.5), blurRadius: 0, offset: Offset(0, 1)),
                        BoxShadow(
                            color: Color(0x73FF960F),
                            blurRadius: 3,
                            offset: Offset(0, -2)),
                        BoxShadow(
                            color: Color(0x42FF9628),
                            blurRadius: 15,
                            offset: Offset(0, 5)),
                      ],
                    ),
                    child: const Center(
                      child: Text('ENTRAR EN LA TRIBU',
                          style: TextStyle(
                              fontFamily: F.fontData,
                              fontSize: 8.6,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              height: 1,
                              color: Color(0xFF2B1400))),
                    ),
                  ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextButton(
                  onPressed: () => app.obGoScr(ObScr.search),
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  child: const Text('¿SIN CÓDIGO? BUSCA TU TRIBU',
                      style: TextStyle(
                          decoration: TextDecoration.underline,
                          decorationColor: _kGold,
                          decorationThickness: 1,
                          fontFamily: F.fontUi,
                          fontSize: 7.4,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                          color: _kGold)),
                  ),
                ),
              ],
          ),
        ),
      ],
    );
  }

  void _go(AppState app) {
    app.obCodeGo(_ctrl.text);
    // obCodeGo del canon: idx = tcYouIdx() = 7 → EL 10º ASIENTO
    if (app.obCerOn) {
      app.obCerSub = 'EL 10º ASIENTO ES TUYO · MAÑANA HAY LEÑA';
      app.notify();
    }
  }
}

/// el borde discontinuo de la caja del código (1px dashed del canon).
class _DashDeco extends Decoration {
  final Color color;
  const _DashDeco({required this.color});
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) {
    return _DashPainter(color);
  }
}

class _DashPainter extends BoxPainter {
  final Color color;
  _DashPainter(this.color);
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final r = offset & size;
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(12));
    final p = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    // trazo discontinuo siguiendo el rectángulo redondeado
    final path = Path()..addRRect(rr);
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      bool on = true;
      const dash = 4.0, gap = 3.2;
      while (dist < metric.length) {
        final len = on ? dash : gap;
        if (on) {
          canvas.drawPath(metric.extractPath(dist, (dist + len).clamp(0, metric.length)), p);
        }
        dist += len;
        on = !on;
      }
    }
  }
}
