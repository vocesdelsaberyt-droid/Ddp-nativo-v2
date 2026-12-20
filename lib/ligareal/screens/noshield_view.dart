// VISTA 03 · SIN ESCUDO — el fuego descansa (modo hoguera)
import 'package:flutter/material.dart';

import '../core/tokens.dart';
import '../widgets/duel_card.dart';

class NoShieldView extends StatelessWidget {
  const NoShieldView({super.key});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 64, bottom: 258),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 30),
            const Text('HOGUERA · SIN ESCUDO',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: F.textLow)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: F.glass,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: F.glassBorder)),
              child: const Column(children: [
                Text('MODO HOGUERA — TU FUEGO DESCANSA',
                    style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: F.cream)),
                SizedBox(height: 8),
                Text('El Escudo enciende tu fuego en la liga. Esta semana espera tu señal.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: F.fontData, fontSize: 10.5, color: F.textMid)),
              ]),
            ),
            const SizedBox(height: 16),
            const TierMap(),
          ],
        ),
      ),
    );
  }
}
