// VISTA 02 · CEREMONIA DE CIERRE (stub Fase 1a — se porta a fondo en 1b)
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../core/tokens.dart';
import '../core/svgs.dart';
import '../data/model.dart';

class CierreView extends StatelessWidget {
  const CierreView({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    final you = liga.you;
    return SingleChildScrollView(
        padding: const EdgeInsets.only(top: 42, bottom: 112),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 30),
              Text('Tu semana · Viva',
                  style: const TextStyle(fontFamily: F.fontData, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 2, color: F.amber)),
              const SizedBox(height: 6),
              const Text('EL LUNES SE CONGELA',
                  style: TextStyle(fontFamily: F.fontDisplay, fontSize: 31, letterSpacing: 3.2, height: 1, color: F.cream)),
              const SizedBox(height: 24),
              const Text('LA CEREMONIA SE PREPARA',
                  style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 2.4, color: F.textLow)),
              const SizedBox(height: 6),
              Text(weekChipLabel(),
                  style: const TextStyle(fontFamily: F.fontNum, fontSize: 42, letterSpacing: 1, color: F.gold)),
              const SizedBox(height: 4),
              const Text('LUNES 04:00 · EL FOLIO SE BLANQUEA',
                  style: TextStyle(fontFamily: F.fontData, fontSize: 7.4, fontWeight: FontWeight.w700, letterSpacing: 2, color: F.textLow)),
              const SizedBox(height: 28),
              Text('SI LA SEMANA CERRARA HOY',
                  style: TextStyle(fontFamily: F.fontDisplay, fontSize: 11.5, letterSpacing: 2.6, color: F.gold)),
              const SizedBox(height: 10),
              svg(svgFlame24x28, w: 54, h: 63),
              const SizedBox(height: 8),
              Text(you.rank <= 7 ? 'ASCIENDES' : 'NO ASCIENDES',
                  style: TextStyle(fontFamily: F.fontDisplay, fontSize: 25, letterSpacing: 2.4, color: you.rank <= 7 ? F.win : F.gold)),
              const SizedBox(height: 4),
              const Text('TODAVÍA PUEDE CAMBIAR — ARDE',
                  style: TextStyle(fontFamily: F.fontData, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 2, color: F.textMid)),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _mini('${you.fire}', 'Tu fuego de la semana', gold: false),
                  _mini('#${you.rank}', 'Puesto hoy', gold: false),
                  _mini('487—451', 'La guerra', gold: true),
                ],
              ),
              const SizedBox(height: 22),
              const Text.rich(TextSpan(text: 'EL PODIO PAGA ', style: TextStyle(fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: F.textLow), children: [
                TextSpan(text: '+10 · +7 · +5', style: TextStyle(color: F.amber, fontWeight: FontWeight.w800)),
                TextSpan(text: ' A CADA MIEMBRO'),
              ])),
          ],
        ),
      ),
    );
  }

  Widget _mini(String v, String l, {required bool gold}) => Column(children: [
        Text(v, style: TextStyle(fontFamily: F.fontNum, fontSize: 21, color: gold ? F.gold : F.cream)),
        const SizedBox(height: 3),
        Text(l, style: const TextStyle(fontFamily: F.fontData, fontSize: 7.4, fontWeight: FontWeight.w600, letterSpacing: 1, color: F.textLow)),
      ]);
}

String weekChipLabel() {
  final now = fakeMin() + 3 * 1440;
  final rem = (7 * 1440 + 240 - now).clamp(0, 1 << 30).toDouble();
  final d = (rem / 1440).floor(), h = ((rem % 1440) / 60).floor();
  return d > 0 ? '$d DÍAS $h H' : (h > 0 ? '$h H' : 'ÚLTIMAS HORAS');
}
