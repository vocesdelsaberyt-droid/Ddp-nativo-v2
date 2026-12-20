// lib/screens/fire_discovery_screen.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v15.1.0 (§7 MISIÓN) · EL DESCUBRIMIENTO DEL FUEGO.
//
// La pantalla que explicaba el sistema económico de la casa NO
// existía: el usuario descubría el fuego por ósmosis. Esta pantalla
// responde, en orden, lo que la misión pidió:
//   1 · QUÉ es el fuego      → la llama que mide tu disciplina.
//   2 · PARA QUÉ sirve       → paga los pases (la única moneda).
//   3 · CÓMO se consigue     → bloques de foco + días limpios.
//   4 · QUÉ acciones pagan   → tabla REAL por duración (FireEconomy,
//                              jamás hardcode — «no inventes X»).
//   5 · El MÍNIMO garantizado por bloque Monje, con las condiciones.
//   6 · Qué lo apaga         → fuga y hachazo, con sus números.
//   7 · Cómo se progresa     → racha, rangos, brasas.
//
// Diseño: la voz de la casa (Sora/Bebas, fondo tinta, susurros en
// lugar de gritos). Psicología TRANSPARENTE (misión §7.3): progreso
// visible, recompensas comprensibles, sin promesas que el sistema no
// entregue — los números son los de FireEconomy, la única verdad.
// ─────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import '../services/fire_economy.dart';
import '../theme/fuego_tokens.dart';
import '../theme/f_route.dart';
import 'monk_mode_screen.dart';

class FireDiscoveryScreen extends StatelessWidget {
  const FireDiscoveryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rewards = FireEconomy.monkBlockRewards;
    final cap = FireEconomy.monkDailyFireCap;
    final passes = FireEconomy.passCosts;
    final passEntries = passes.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'EL FUEGO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 4,
                        color: FColors.ink3,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close,
                        size: 20, color: FColors.ink3),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BigIdea(),
                    const SizedBox(height: 28),
                    _SectionTitle('PARA QUÉ SIRVE'),
                    _Body(
                      'El fuego es la única moneda de la casa. Cada pase '
                      'para abrir una app restringida se paga con fuego:\n\n'
                      '${passEntries.map((e) => '· ${e.key} min → ${e.value} de fuego').join('\n')}',
                    ),
                    const SizedBox(height: 24),
                    _SectionTitle('CÓMO SE GANA'),
                    _Body(
                      'El fuego no se compra: se cultiva. Cada bloque de '
                      'foco completo —la hora del monje— paga una '
                      'recompensa MÍNIMA GARANTIZADA, según su duración:',
                    ),
                    const SizedBox(height: 12),
                    ..._rewardRows(rewards),
                    const SizedBox(height: 14),
                    _Whisper(
                      'Mínimo garantizado al completar el bloque. El tope '
                      'del día es +$cap: superado el tope, el bloque sigue '
                      'contando (minutos, racha y rangos) aunque no pague '
                      'más fuego. Rendirse antes del final no paga nada: '
                      'el fuego baja a brasa y la racha vuelve a cero.',
                    ),
                    const SizedBox(height: 24),
                    _SectionTitle('CADA DÍA LIMPIO'),
                    _Body(
                      'Mantener la racha suma un +5 al amanecer (el fuego '
                      'que aguantó la noche). Perder un día se perdona UNA '
                      'vez; dos días seguidos apagan la llama — pero queda '
                      'una brasa: el ${_brasaPct()} % del fuego espera '
                      '48 h a que vuelvas con un bloque de foco.',
                    ),
                    const SizedBox(height: 24),
                    _SectionTitle('QUÉ LO APAGA'),
                    _Body(
                      'Abrir una app restringida fuera del pase dispara el '
                      'hachazo: el fuego cae un 50 % y el leaderboard se '
                      'congela ${FireEconomy.axeLeaderboardFreezeHours} h. '
                      'Es la única forma de perder fuego — el resto del '
                      'sistema solo lo suma.',
                    ),
                    const SizedBox(height: 24),
                    _SectionTitle('CÓMO SE PROGRESA'),
                    _Body(
                      'La racha mide tus días limpios; cada rango (BRASA, '
                      'ASCUA… FUEGO ETERNO) se gana con días de disciplina '
                      'y se exhibe bajo el reloj. El número de la esquina '
                      '(0–100) es la intensidad de TU llama: el termómetro '
                      'de tu camino, no el de nadie más.',
                    ),
                    const SizedBox(height: 32),
                    _StartBlockButton(),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// El % de brasa que se guarda al romper la racha (canon de
  /// FireEconomy: 25 % — leído de la constante, no inventado aquí).
  static int _brasaPct() => (FireEconomy.brasaKeepRatio * 100).round();

  static List<Widget> _rewardRows(Map<int, int> rewards) {
    final entries = rewards.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return [
      for (final e in entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(
                  '${e.key} min',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: FColors.ink2,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'mínimo +${e.value} de fuego',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: FColors.ember,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];
  }
}

// ─── Las piezas tipográficas de la casa ──────────────────────────

class _BigIdea extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'LA LLAMA QUE MIDE TU DISCIPLINA',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w400,
            fontFamily: 'BebasNeue',
            letterSpacing: 1.5,
            height: 1.1,
            color: FColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'El fuego es tu progreso hecho número. Nace contigo, crece con '
          'cada hora de foco y cada día limpio, y se gasta solo cuando '
          'TÚ decides abrir una app restringida. Nada más lo toca.',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: FColors.ink2,
            height: 1.7,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          letterSpacing: 3,
          color: FColors.ink3,
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final String text;
  const _Body(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w300,
        color: FColors.ink2,
        height: 1.8,
        letterSpacing: 0.3,
      ),
    );
  }
}

class _Whisper extends StatelessWidget {
  final String text;
  const _Whisper(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w300,
        color: FColors.ink3,
        height: 1.7,
      ),
    );
  }
}

class _StartBlockButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).push(
          FadeRoute(
            builder: (_) => const MonkModeScreen(minutes: 15),
          ),
        );
      },
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.flame, width: 1),
          borderRadius: BorderRadius.circular(30),
          color: FColors.flameAt(0.1),
        ),
        child: Text(
          'EMPEZAR MI PRIMER BLOQUE · 15 MIN · MÍNIMO +3',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 2.5,
            color: FColors.ember,
          ),
        ),
      ),
    );
  }
}
