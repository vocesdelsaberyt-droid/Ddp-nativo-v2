// EL PODIO — jerarquía bruta del canon (pd-1 212px · pd-2 162 · pd-3 134,
// placas engastadas 34-a, corona flotante, base del rey, máscaras de bruma).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../data/model.dart';
import '../engine/flame.dart';
import '../engine/rng.dart';
import '../screens/estilo2/firma.dart' show FirmaSig;
import 'podium_fire.dart';
import '../../theme/fuego_tokens.dart';

class Podium extends StatefulWidget {
  final LigaState liga;
  const Podium({super.key, required this.liga});
  @override
  State<Podium> createState() => _PodiumState();
}


/// v4.0 · D10 · LA ENTRADA COREOGRAFIADA (canon 2475-2555): bronce → plata
/// → ORO con overshoot, corona que cae, placas que se engastan y flash final.
/// Controller de 1500ms; a su fin todo queda asentado (transform identidad).
class _PodiumState extends State<Podium> with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();
  }

  late final AnimationController _enter;

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liga = widget.liga;
    final p1 = liga.byRank(1)!, p2 = liga.byRank(2)!, p3 = liga.byRank(3)!;
    // v15.15.0 · EL ESTILO DEL TRONO ES DEL #1 (SQL v6): cómo el
    // campeón quiere que lo vean — SU corona y SU borde viajan en su
    // fila de la BD. Sin estilo (bots/v4): el de la casa, como siempre.
    final p1Style = p1.remoteStyle;
    final p1CrownK = (p1.you ? liga.crown : (p1Style?['crown'] as String?) ?? liga.crown);
    final p1BorderK = (p1.you ? liga.border : (p1Style?['border'] as String?) ?? liga.border);
    final crown = p1CrownK == 'real'
        ? svgCrownNew
        : p1CrownK == 'brasa'
            ? svgCrownBrasa
            : p1CrownK == 'imperial'
                ? svgCrownImperial
                : svgCrownClassic;

    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      // grid 1fr 1.3fr 1fr con gaps de 10 → 10:13:10
      final units = 10 + 13 + 10;
      final avail = w - 20;
      final pd2W = avail * 10 / units;
      final pd1W = avail * 13 / units;
      final pd3W = avail * 10 / units;
      final card1 = Rect.fromLTWH(pd2W + 10, 0, pd1W, 212);
      final card2 = Rect.fromLTWH(0, 212 - 162, pd2W, 162);
      final card3 = Rect.fromLTWH(pd2W + 10 + pd1W + 10, 212 - 134, pd3W, 134);
      return Container(
        // v4.0 · D36: margen del canon (.podium 2222: 6px 2px 14px) — antes
        // 10/0/0: las filas nacían ~20px bajas y caían bajo el cristal de la
        // barra TÚ (el «fantasma» de las filas tras el vidrio).
        // v4.2 · COLAPSO DE MÁRGENES: en el canon el margin-top 6 del
        // .podium COLAPSABA con el margin-bottom 15 del header (gap real
        // 15). Flutter no colapsa → 0 arriba (el 15 del header manda) y
        // el 14 de abajo intacto.
        margin: const EdgeInsets.fromLTRB(2, 0, 2, 14),
        child: SizedBox(
          height: 212,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // EL CAMPO — la llama del campeón pinta el borde del trono.
              // v4.0 · D15: con EL BORDE clásico el trono viste el filete
              // de oro de siempre (canon: fborder solo si NO classic).
              // v4.6 · DOS ESTILOS como el canon 15649: LLAMA (el cajón
              // ardiendo) o ELÉCTRICO (la célula que descarga) — antes
              // el eléctrico salía con el de la llama (denuncia).
              if (p1BorderK != 'classic')
                // v14.49 · LA GEOMETRÍA DEL ZIP — el resplandor del
                // trono EXACTO como el archivo original: bleed 34, el
                // aire de abajo 20 (la llama respira hacia arriba).
                Positioned(
                  left: -34,
                  top: -34,
                  right: -34,
                  bottom: -20,
                  // v14.47 · ESTADO LIMPIO POR ESTILO — el canvas
                  // renace al cambiar clásico/eléctrico/llama: ni un
                  // arco, ni una semilla del estilo anterior
                  // contamina el nuevo.
                  child: PodiumFireCanvas(
                    key: ValueKey('borde-podio-$p1BorderK'),
                    card1: card1,
                    card2: card2,
                    card3: card3,
                    p1Today: p1.today.toDouble(),
                    p1Name: p1.name,
                    bleed: 34,
                    style: p1BorderK,
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // v4.0 · D10: bronce .12s/.58s · plata .28s/.58s · ORO .44s/.78s
                  Expanded(
                      flex: 10,
                      child: _Enter(
                        anim: _enter,
                        delay: 120,
                        duration: 580,
                        fromDy: 34,
                        scaleFrom: .92,
                        curve: Curves.easeOutCubic,
                        child: _Card23(u: p2, h: 162, ring: 66, num: 2, plate: _Metal.plata),
                      )),
                  const SizedBox(width: 10),
                  Expanded(
                      flex: 13,
                      child: _Enter(
                        anim: _enter,
                        delay: 440,
                        duration: 780,
                        fromDy: 46,
                        scaleFrom: .86,
                        // podInGold: 80% translateY(-8) scale(1.02) — el rebote del ORO
                        curve: Curves.easeOutBack,
                        overshoot: true,
                        child: _Card1(u: p1, crown: crown, crownDelay: 560, crownDur: 640, plateDelay: 900, plateDur: 500, anim: _enter),
                      )),
                  const SizedBox(width: 10),
                  Expanded(
                      flex: 10,
                      child: _Enter(
                        anim: _enter,
                        delay: 120,
                        duration: 580,
                        fromDy: 34,
                        scaleFrom: .92,
                        curve: Curves.easeOutCubic,
                        child: _Card23(u: p3, h: 134, ring: 54, num: 3, plate: _Metal.bronce),
                      )),
                ],
              ),
              // v4.1 · LA PESTAÑA DEL TRONO (canon v18.10, CSS 2495-2546):
              // cuando TÚ es el #1, su etiqueta dorada TÚ — la MISMA
              // píldora del .chip-you (degradado oro→ámbar, tinta #241300,
              // 8/900/tracking 2) — asoma POR DETRÁS del borde superior de
              // su tarjeta: la raíz muere BAJO el canto (clip-path
              // inset(-20 -20 1px -20)) y EL CANTO (z8) cruza por delante
              // (z7 < z8). sealDrop la estampa con PESO a 1.12s + el
              // destello de cera (sealFlash) y cantoIn enciende el filo.
              if (p1.you) ...[
                // v4.6 · LA PESTAÑA SUPERPUESTA (encargo: «debe
                // superponerse para verse bien»): todo el cuerpo POR
                // ENCIMA de la línea del canto (-13, +2px de aire bajo
                // el canon) y la píldora un punto más presente (+1px de
                // letra, +hairline de luz) — misma familia chip-you.
                Positioned(
                  top: -13,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: _Enter(
                      anim: _enter,
                      delay: 1120,
                      duration: 500,
                      fromDy: -12,
                      scaleFrom: 1.32,
                      curve: const Cubic(.34, 1.56, .64, 1),
                      child: _ThroneSeal(anim: _enter),
                    ),
                  ),
                ),
                Positioned(
                  top: -1,
                  left: 0,
                  right: 0,
                  child: Center(child: _Canto(anim: _enter)),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

/// v4.0 · D10 · La transición de entrada de una tarjeta del podio
/// (podIn canon 2531-2555: opacity 0→1 + translateY + scale, `both`).
class _Enter extends StatelessWidget {
  final AnimationController anim;
  final int delay;
  final int duration;
  final double fromDy;
  final double scaleFrom;
  final Curve curve;
  final bool overshoot; // 80%: translateY(-8) scale(1.02)
  final Widget child;
  const _Enter({
    required this.anim,
    required this.delay,
    required this.duration,
    required this.fromDy,
    required this.scaleFrom,
    required this.curve,
    this.overshoot = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        final total = anim.duration!.inMicroseconds;
        final t = (anim.value * total);
        final d0 = delay * 1000; // µs
        final dur = duration * 1000;
        double p;
        if (t <= d0) {
          p = 0;
        } else if (t >= d0 + dur) {
          p = 1;
        } else {
          p = curve.transform((t - d0) / dur);
        }
        final opacity = p.clamp(0.0, 1.0);
        double dy;
        double sc;
        // v14.31 · (la tarjeta anima en la capa del _PressScale que
        // la envuelve — ver el RepaintBoundary añadido ahí abajo).
        if (overshoot && p > .8 && p < 1) {
          // podInGold 80%: -8px y 1.02 — el pico del rebote
          final q = (p - .8) / .2;
          dy = ui.lerpDouble(fromDy, -8, q)!;
          sc = ui.lerpDouble(scaleFrom, 1.02, q)!;
        } else {
          dy = ui.lerpDouble(fromDy, 0, p)!;
          sc = ui.lerpDouble(scaleFrom, 1, p)!;
        }
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(scale: sc, child: child),
          ),
        );
      },
    );
  }
}

enum _Metal { plata, bronce }

class _Card23 extends StatelessWidget {
  final User u;
  final double h;
  final double ring;
  final int num;
  final _Metal plate;
  const _Card23({required this.u, required this.h, required this.ring, required this.num, required this.plate});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final isPlata = plate == _Metal.plata;
    final nameColor = isPlata ? const Color(0xFFE9EDF2) : const Color(0xFFEAD3AF);
    final fireColor = isPlata ? const Color(0xFFF5F8FB) : const Color(0xFFF9F1E0);
    return _PressScale(
      onTap: () => app.openProfile(u.rank),
      child: Container(
        height: h,
        // canon .pd-card: padding 12px 7px 10px
        padding: const EdgeInsets.fromLTRB(7, 12, 7, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: const Alignment(0, -1),
            end: const Alignment(1, .7),
            colors: isPlata
                ? const [Color(0x1FC7CCD4), Color(0x05C7CCD4)]
                : const [Color(0x1FC98A4B), Color(0x05C98A4B)],
          ),
          border: Border.all(
              color: isPlata ? const Color(0x33C7CCD4) : const Color(0x38C98A4B), width: 1),
          boxShadow: [
            BoxShadow(
              color: FColors.scrim(0.42),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // v1.7 · EL LIENZO ANCLADO A LA TARJETA (canon medido en vivo:
            // .pd-2/.pd-3 .pd-av NO lleva filter → el containing block del
            // canvas ES LA TARJETA: top 41%/43% de 162/134 → el lienzo nace
            // a −28.8/−20.9px del canto, centrado, y la placa (z3) lo cruza
            // por delante como en el HTML. v4.8 lo bajaba 11/5px con un
            // seatTop=26 falso (el offset real de la columna: 37.25/31).
            // v1.8 · LA MÁSCARA YA NO AMPUTA (encargo: «el fuego de segundo
            // y de tercero se cortan por abajo — haz que se vean enteros»).
            // El canon calibró el fundido a 55→62/52→59 para que NI LA
            // BRUMA tocara la cifra… pero el cuerpo de la llama termina al
            // 63.5-64.6% del lienzo: el fundido se comía la BASE REDONDA
            // entera (la llama moría disuelta ANTES de su base — «cortada
            // por abajo»). Ahora el cuerpo se ve ENTERO y el fundido es
            // CORTO (63→68, la misma familia del #1): la base redonda
            // queda nítida y la bruma muere en ~8px, sin cola fantasma.
            Positioned(
              top: h * (isPlata ? .41 : .43) - (ring * 2.9).roundToDouble() / 2 - 12,
              left: 0,
              right: 0,
              height: (ring * 2.9).roundToDouble(),
              child: IgnorePointer(
                // OverflowBox: el lienzo conserva SU tamaño (S×S) y desborda
                // centrado — con Center a secas, las constraints del
                // Positioned (el ancho interno de la tarjeta, ~79px)
                // APRISIONABAN el lienzo y su centro caía fuera.
                child: OverflowBox(
                  alignment: Alignment.center,
                  maxWidth: (ring * 2.9).roundToDouble(),
                  maxHeight: (ring * 2.9).roundToDouble(),
                  child: _CardFlame(
                    u: u,
                    ring: ring,
                    maskFrom: .63,
                    maskTo: .68,
                  ),
                ),
              ),
            ),
            // fillet metálico del canto
            Positioned(
              top: 0,
              left: 10,
              right: 10,
              child: Container(
                height: 2.5,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                  gradient: LinearGradient(colors: isPlata
                      ? const [Colors.transparent, Color(0x738E97A3), Color(0xFFF4F6F8), Color(0x738E97A3), Colors.transparent]
                      : const [Colors.transparent, Color(0x8C8A5426), Color(0xFFF0C08A), Color(0x8C8A5426), Colors.transparent]),
                  boxShadow: isPlata
                      ? const [BoxShadow(color: Color(0x33C7CCD4), blurRadius: 3, offset: Offset(0, 1))]
                      : const [BoxShadow(color: Color(0x3DC98A4B), blurRadius: 3, offset: Offset(0, 1))],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // v1.7 · el HUECO del avatar: solo sostiene el layout
                  // (el lienzo vive en el Stack de la tarjeta, anclado al canto)
                  SizedBox(width: isPlata ? 66.0 : 54.0, height: isPlata ? 66.0 : 54.0),
                  const SizedBox(height: 2),
                  Text('${u.fire}',
                      style: TextStyle(
                          fontFamily: F.fontNum,
                          fontSize: isPlata ? 19.5 : 16,
                          letterSpacing: 1,
                          color: fireColor,
                          height: 1,
                          shadows: [
                            Shadow(color: const Color(0x9E180A00).withAlpha((0.62 * 255).round()), offset: const Offset(0, 1), blurRadius: 2),
                            Shadow(color: isPlata ? const Color(0x4DC7CCD4) : const Color(0x4DC98A4B), blurRadius: 12),
                          ])),
                  // v4.1 · EL NOMBRE CENTRADO DE VERDAD (canon .pd-name:
                  // justify-content:center gap 5) — el GRUPO entero
                  // [medalla][nombre][sello][TÚ] se centra como uno; el
                  // Flexible(Center()) suelto empujaba los iconos al borde
                  // derecho y el nombre «se iba a los lados» (el #2 y el #3
                  // de la denuncia del dueño).
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (u.premium) svg(svgCoin, w: 17, h: 19.6),
                      if (u.premium) const SizedBox(width: 5),
                      Flexible(
                        child: Text(u.you ? app.youName : u.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: F.fontData,
                                fontSize: isPlata ? 12 : 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .2,
                                color: nameColor,
                                shadows: [
                                  Shadow(color: FColors.scrim(0.5), offset: Offset(0, 1), blurRadius: 2),
                                ])),
                      ),
                      if (u.weeksWon >= 3) ...[
                        const SizedBox(width: 5),
                        const TickVe(size: 13.5),
                      ],
                      if (u.you) ...[
                        const SizedBox(width: 5),
                        const ChipYou(),
                        // v37.20 · EL SELLO junto al nombre
                        const SizedBox(width: 4),
                        FirmaSig(firma: app.firmaStyle),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  // la marca del herrero
                  Container(
                    width: 24,
                    height: 2,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1),
                      gradient: LinearGradient(colors: isPlata
                          ? const [Colors.transparent, Color(0xF2D8E0E8), Colors.transparent]
                          : const [Colors.transparent, Color(0xE6F0C08A), Colors.transparent]),
                      boxShadow: isPlata
                          ? const [BoxShadow(color: Color(0x59C7CCD4), blurRadius: 6)]
                          : const [BoxShadow(color: Color(0x4DC98A4B), blurRadius: 5)],
                    ),
                  ),
                ],
              ),
            ),
            // v4.8 · LA PLACA ENGASTADA POR DELANTE (canon z3 > canvas z1 —
            // QA v18.4: «0.0% de llama dentro de ambas placas»): la llama
            // sube ahora hasta −29px de la tarjeta y su punta PISA la zona
            // de la placa — el metal la corta, como en el HTML.
            Positioned(
              top: -10,
              child: _Plate(num: num, plata: isPlata),
            ),
          ],
        ),
      ),
    );
  }
}

class _Plate extends StatefulWidget {
  final int num;
  final bool plata;
  const _Plate({required this.num, required this.plata});
  @override
  State<_Plate> createState() => _PlateState();
}

/// v4.0 · D12 · LA PLACA CON SU BARRIDO ESPECULAR (p2Sweep 6.8s ease-in-out
/// 2.2s infinite, highlight blanco 47%, α.55 — canon 2276-2286).
class _PlateState extends State<_Plate>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 6800))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plata = widget.plata;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          height: plata ? 21 : 19,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(7),
            gradient: LinearGradient(
              begin: const Alignment(0, -1),
              end: const Alignment(0, 1),
              colors: plata
                  ? const [Color(0xFFFDFEFF), Color(0xFFF4F6F8), Color(0xFFC7CCD4), Color(0xFF8E97A3)]
                  : const [Color(0xFFF8DCB2), Color(0xFFF0C08A), Color(0xFFC98A4B), Color(0xFF8A5426)],
            ),
            border: Border.all(color: plata ? const Color(0xE64A525E) : const Color(0xF25F3A18)),
            boxShadow: [
              BoxShadow(color: FColors.scrim(0.55), blurRadius: 12, offset: Offset(0, 5)),
              BoxShadow(color: FColors.scrim(0.35), blurRadius: 0, offset: Offset(0, 1)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Rivet(plata: plata),
              const SizedBox(width: 6),
              Text('${widget.num}',
                  style: TextStyle(
                      fontFamily: F.fontNum,
                      fontSize: plata ? 14 : 13,
                      color: plata ? const Color(0xFF232A33) : const Color(0xFF2E1A08),
                      letterSpacing: .5,
                      height: 1,
                      shadows: [
                        Shadow(color: Colors.white.withAlpha(128), offset: const Offset(0, 1), blurRadius: 0)
                      ])),
              const SizedBox(width: 6),
              _Rivet(plata: plata),
            ],
          ),
        ),
        // el filo de luz que cruza la placa cada 6.8s
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, __) {
                  // dwell 2.2s (32.35%) → barrido 4.6s: 1.3 → -1.3
                  final p = _c.value;
                  double pos;
                  if (p < .3235) {
                    pos = 1.3;
                  } else {
                    final q = Curves.easeInOut.transform((p - .3235) / .6765);
                    pos = 1.3 - 2.6 * q;
                  }
                  return Opacity(
                    opacity: .55,
                    child: Transform.translate(
                      offset: Offset(pos * 40, 0),
                      child: Center(
                        child: Container(
                          width: 14,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment(-.71, -.71), // 100deg
                              end: Alignment(.71, .71),
                              colors: [Colors.transparent, FColors.mist(0.7), Colors.transparent],
                              stops: [0, .47, 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Rivet extends StatelessWidget {
  final bool plata;
  const _Rivet({required this.plata});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3.5,
      height: 3.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.4, -.4),
          colors: plata
              ? const [Colors.white, Color(0xFFAEB6BF), Color(0xFF666E79)]
              : const [Color(0xFFFFFEAC), Color(0xFFD19A5E), Color(0xFF754520)], // v4.8 · 8 dígitos
        ),
      ),
    );
  }
}

class _Card1 extends StatelessWidget {
  final User u;
  final String crown;
  // v4.0 · D10: la corona cae (crownDrop .64s delay .56s) y la BASE entra
  // con el ORO; los tiempos los aporta el controller del podio.
  final int crownDelay;
  final int crownDur;
  final AnimationController anim;
  const _Card1({
    required this.u,
    required this.crown,
    required this.crownDelay,
    required this.crownDur,
    required this.plateDelay,
    required this.plateDur,
    required this.anim,
  });
  final int plateDelay;
  final int plateDur;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    // v4.0 · D15 · EL BORDE viste el trono (canon 2325-2332): clásico = el
    // filete de oro de siempre; llama/eléctrico = fborder (el filo ARDE y el
    // filete se atenúa a un hilo de respaldo: .16 → .22 en b-flame).
    final borderOnFire = liga.border != 'classic';
    final bFlame = liga.border == 'flame';
    final crownBorderColor = !borderOnFire
        ? FColors.goldAt(0.55)
        : (bFlame ? FColors.goldAt(0.22) : FColors.goldAt(0.16));
    return _PressScale(
      onTap: () => app.openProfile(u.rank),
      child: Container(
        key: const ValueKey('trono-tarjeta-1'),
        height: 212,
        padding: const EdgeInsets.only(top: 26, bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment(0, -1),
            end: Alignment(0, 1),
            colors: [FColors.emberAt(0.3), FColors.flameAt(0.12), FColors.flameAt(0.02)],
            stops: [0, .48, 1],
          ),
          border: Border.all(color: crownBorderColor),
          // v14.50 · LA SOMBRA DEL ZIP (canon .pd-1 2328): clásico
          // 0 0 44px rgba(255,181,61,.26) · fborder 0 0 46px .24 —
          // el resplandor EXTERIOR del trono, tal cual el archivo.
          boxShadow: borderOnFire
              ? [
                  BoxShadow(color: FColors.emberAt(0.24), blurRadius: 46),
                  BoxShadow(color: FColors.scrim(0.5), blurRadius: 46, offset: Offset(0, 18)),
                ]
              : [
                  BoxShadow(color: FColors.emberAt(0.26), blurRadius: 44),
                  BoxShadow(color: FColors.scrim(0.5), blurRadius: 46, offset: Offset(0, 18)),
                ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // v14.53 · EL ACABADO DE LA 14.44, RESTAURADO — orden del
            // Director con el zip de referencia en la mano: «en la
            // tarjeta del primer clasificado aparece una línea debajo
            // del borde superior que no debería estar ahí; en la 14.44
            // no aparecía». Eran dos aderezos de v14.51 (el baño
            // radial + el hilo interior de 1 px): en el navegador un
            // inset-shadow se funde con el borde y se lee como engaste;
            // en Flutter era una LÍNEA dura debajo del filete. Los dos
            // mueren: la tarjeta vuelve al acabado exacto de la 14.44
            // (degradado lineal dorado + filete de oro + su doble
            // sombra) — la estética que el Director aprobó.
            // barrido especular del oro
            const Positioned.fill(child: _GoldSweep()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Column(
                children: [
                  // v4.1 · EL RESPLANDOR DEL CAMPEÓN (canon .pd-1 .pd-av:
                  // drop-shadow(0 0 16px rgba(255,181,61,.45))) — un GLOW
                  // suave que funde el conjunto avatar+llama con el trono.
                  // v4.0 lo hizo como caja circular dura (se leía como un
                  // «círculo dorado sólido» tapando la llama): ahora es luz.
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(clipBehavior: Clip.none, children: [
                      // el glow DESBORDA (drop-shadow 16px): -12 en cada lado
                      Positioned(
                        left: -12,
                        top: -12,
                        width: 108,
                        height: 108,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [FColors.emberAt(0.4), FColors.emberAt(0.18), Colors.transparent],
                                stops: [0, .46, .78],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // v1.7 · LA POSICIÓN DE SIEMPRE (canon medido en
                      // vivo: .pd-1 .pd-av lleva filter:drop-shadow → ES el
                      // containing block del canvas → top 56.2% del AVATAR.
                      // v4.8 lo había bajado 41px leyendo el canon al revés.
                      _PodiumFlame(u: u, ring: 84, avSize: 84, topPct: .562, maskTo: .68, maskFrom: .63, pod1: true),
                    ]),
                  ),
                  const SizedBox(height: 2),
                  Text('${u.fire}',
                      style: TextStyle(
                          fontFamily: F.fontNum,
                          fontSize: 21,
                          letterSpacing: 1,
                          height: 1,
                          color: Color(0xFFFFFCF4),
                          shadows: [
                            Shadow(color: Color(0x9E180A00), offset: Offset(0, 1), blurRadius: 2),
                            Shadow(color: FColors.goldAt(0.34), blurRadius: 15),
                            Shadow(color: FColors.flameAt(0.2), blurRadius: 42),
                          ])),
                  // v4.1 · EL NOMBRE CENTRADO DE VERDAD (canon .pd-name
                  // 2358-2360): el GRUPO entero [medalla][nombre][sello]
                  // se centra con justify-content:center y gap 5 — el
                  // Flexible suelto empujaba el sello al borde y el nombre
                  // «se iba a los lados» (denuncia del dueño). El #1 NO
                  // lleva chip TÚ: cuando TÚ reina, su etiqueta es LA
                  // PESTAÑA DEL TRONO sobre la tarjeta (canon v18.10).
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (u.premium) svg(svgCoin, w: 17, h: 19.6),
                      if (u.premium) const SizedBox(width: 5),
                      Flexible(
                        child: Text(u.you ? app.youName : u.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontFamily: F.fontData,
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .6,
                                color: F.gold,
                                shadows: [
                                  Shadow(color: FColors.goldAt(0.8), blurRadius: 16),
                                  Shadow(color: FColors.scrim(0.55), offset: Offset(0, 2), blurRadius: 6),
                                ])),
                      ),
                      if (u.weeksWon >= 3) ...[
                        const SizedBox(width: 5),
                        const TickVe(size: 13.5),
                      ],
                      if (u.you) ...[
                        const SizedBox(width: 5),
                        FirmaSig(firma: app.firmaStyle),
                      ],
                    ],
                  ),
                  // LA BASE DEL REY — lecho + gema + reflejo
                  SizedBox(
                    width: 104,
                    height: 9,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 3,
                          child: Container(
                            height: 2.5,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(1.25),
                              gradient: LinearGradient(colors: [
                                Colors.transparent,
                                FColors.goldAt(0.42),
                                F.gold,
                                Color(0xFFFFF0C9),
                                F.gold,
                                FColors.goldAt(0.42),
                                Colors.transparent
                              ], stops: [0, .1, .28, .5, .72, .9, 1]),
                              boxShadow: [
                                BoxShadow(color: FColors.flameAt(0.5), blurRadius: 7, offset: Offset(0, 1)),
                                BoxShadow(color: FColors.emberAt(0.3), blurRadius: 14),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: -.8,
                          left: 48,
                          child: ClipPath(
                            clipper: _DiamondClip(),
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [Color(0xFFFFF6DE), F.gold, Color(0xFFE8941F)],
                                    stops: [0.08, .52, .96]),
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
            // v4.0 · D08 · LA CORONA DELANTE DEL FUEGO: en el canon la corona
            // vive en .pd-av con z4 SOBRE el canvas z1 (2351-2357) — pinta
            // DESPUÉS de la columna para quedar por delante de la llama.
            // Y v4.0 · D10: cae con crownDrop (.64s easeOutBack delay .56s).
            Positioned(
              top: -21,
              child: _CrownFloat(crown: crown, delay: crownDelay, duration: crownDur, anim: anim),
            ),
          ],
        ),
      ),
    );
  }
}

/// v4.0 · D11 · EL BARRIDO DE ORO ANIMADO DE VERDAD (canon 2557-2563:
/// goldSweep 5.4s ease-in-out infinite; 0%,58%{130%} → 100%{-130%}):
/// quieto en 1.3 hasta el 58% de cada ciclo de 5.4s, luego cruza a -1.3.
class _GoldSweep extends StatefulWidget {
  const _GoldSweep();
  @override
  State<_GoldSweep> createState() => _GoldSweepState();
}

class _GoldSweepState extends State<_GoldSweep>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 5400))..repeat();
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return IgnorePointer(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(children: [
            AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final p = _c.value;
                double pos;
                if (p <= .58) {
                  pos = 1.3;
                } else {
                  final q = Curves.easeInOut.transform((p - .58) / .42);
                  pos = 1.3 - 2.6 * q;
                }
                // el haz de luz: 115deg, ancho ~50% del trono, translúcido
                return Opacity(
                  opacity: .35,
                  child: Transform.translate(
                    offset: Offset(pos * w, 0),
                    child: Center(
                      child: Container(
                        width: w * .5,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-.91, -.44), // 115deg
                            end: Alignment(.91, .44),
                            colors: [Colors.transparent, Color(0x26FFE9B8), Colors.transparent],
                            stops: [0.38, 0.5, 0.62],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ]),
        ),
      );
    });
  }
}

class _CrownFloat extends StatefulWidget {
  final String crown;
  // v4.0 · D10: cae al entrar (crownDrop .64s easeOutBack delay .56s)
  final int delay;
  final int duration;
  final AnimationController? anim;
  const _CrownFloat({required this.crown, this.delay = 0, this.duration = 640, this.anim});
  @override
  State<_CrownFloat> createState() => _CrownFloatState();
}

class _CrownFloatState extends State<_CrownFloat>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
  }

  late final AnimationController _c;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_c, widget.anim ?? const AlwaysStoppedAnimation(0)]),
      builder: (_, __) {
        // v4.0 · D10: fase de caída (translateY 30→0 + opacity) sobre el flotado
        double drop = 0;
        double dropOp = 1;
        final a = widget.anim;
        if (a != null && a.duration != null) {
          final total = a.duration!.inMicroseconds;
          final t = a.value * total;
          final d0 = widget.delay * 1000;
          final dur = widget.duration * 1000;
          double p;
          if (t <= d0) {
            p = 0;
          } else if (t >= d0 + dur) {
            p = 1;
          } else {
            p = Curves.easeOutBack.transform((t - d0) / dur);
          }
          drop = 30 * (1 - p);
          dropOp = p.clamp(0.0, 1.0);
        }
        return Opacity(
          opacity: dropOp,
          child: Transform.translate(
            offset: Offset(0, -3 * _c.value - drop),
            child: SizedBox(
              width: 38,
              height: 26,
              child: svg(widget.crown),
            ),
          ),
        );
      },
    );
  }
}

/// v4.0 · D13 · EL TÁCTIL DEL PODIO (.pd-card:active scale .965, transición
/// .2s cubic-bezier(.34,1.56,.64,1) — canon 2233-2236). Igual en las filas
/// (rows.dart, .982) y la X de la hoja (.9).
class _PressScale extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  final double pressedScale;
  const _PressScale({required this.onTap, required this.child, this.pressedScale = .965});
  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _DiamondClip extends CustomClipper<ui.Path> {
  @override
  ui.Path getClip(Size size) {
    final p = ui.Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper old) => false;
}

/// La llama del #1: hueco del avatar (avSize) con el canvas ABSOLUTO
/// centrado — como el canon (position:absolute), desborda el hueco sin
/// romper el layout. Máscara de bruma inferior.
/// v1.7 · EL CANON MEDIDO EN VIVO (agent-browser, offsetParent): .pd-1
/// .pd-av lleva filter:drop-shadow(0 0 16px …) → un filter CONVIERTE al
/// elemento en containing block de sus hijos absolutos → el canvas del #1
/// se ancla AL AVATAR (top 56.2% de 84px = 47.2, medido: usado 47.1956px).
/// Es LA POSICIÓN DE SIEMPRE: la llama corona el trono por encima del
/// canto de la tarjeta. v4.8 la bajó 41px anclándola a la tarjeta (una
/// lectura al revés del canon: eso solo aplica a #2/#3, sin filter).
class _PodiumFlame extends StatelessWidget {
  final User u;
  final double ring;
  final double avSize;
  /// porcentaje sobre la ALTURA DEL AVATAR (canon: .562)
  final double topPct;
  final double maskTo; // fin de la máscara de bruma (pd-1 .68)
  final double maskFrom; // inicio del fundido (canon: pd-1 63%)
  final bool pod1;
  const _PodiumFlame({required this.u, required this.ring, required this.avSize, required this.topPct, required this.maskTo, this.maskFrom = 0, this.pod1 = false});

  @override
  Widget build(BuildContext context) {
    final S = (ring * 2.9).roundToDouble();
    // fundido canónico: pd-1 63→68
    final mFrom = maskFrom > 0 ? maskFrom : (maskTo - .05);
    return SizedBox(
      width: avSize,
      height: avSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: (avSize - S) / 2,
            top: avSize * topPct - S / 2,
            width: S,
            height: S,
            child: _flameBody(u, ring, S, mFrom, maskTo, pod1),
          ),
        ],
      ),
    );
  }
}

/// v1.7 · La llama de #2/#3 ANCLADA A LA TARJETA (canon: .pd-2/.pd-3
/// .pd-av SIN filter → el containing block es LA TARJETA; top 41%/43%
/// de su altura). Se monta desde el Stack de la tarjeta con Positioned.
class _CardFlame extends StatelessWidget {
  final User u;
  final double ring;
  final double maskFrom;
  final double maskTo;
  const _CardFlame({required this.u, required this.ring, required this.maskFrom, required this.maskTo});

  @override
  Widget build(BuildContext context) {
    final S = (ring * 2.9).roundToDouble();
    return _flameBody(u, ring, S, maskFrom, maskTo, false);
  }
}

/// El cuerpo del lienzo con su máscara de bruma (compartido por los tres).
Widget _flameBody(User u, double ring, double S, double mFrom, double maskTo, bool pod1) {
  return ShaderMask(
    shaderCallback: (b) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [Colors.black, Colors.transparent],
      stops: [mFrom, maskTo],
    ).createShader(b),
    blendMode: BlendMode.dstIn,
    child: SizedBox(
      width: S,
      height: S,
      child: FlameView(
        spec: FlameSpec(
          ring: ring,
          seed: seedHash(u.name),
          ev: evoToday(u.today.toDouble()),
          pod1: pod1,
        ),
      ),
    ),
  );
}

/// EL SELLO AZUL — 3+ semanas como #1.
class TickVe extends StatelessWidget {
  final double size;
  const TickVe({super.key, this.size = 13});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-.32, -.44),
          colors: [Color(0xFF7BC8F8), Color(0xFF2196F3), Color(0xFF0C6BCB)],
          stops: [0, .48, 1],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x8C051A38), blurRadius: 3, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x6B2196F3), blurRadius: 7),
        ],
      ),
      child: Center(child: svg(svgTickVe, w: size * .58, h: size * .58)),
    );
  }
}

class ChipYou extends StatelessWidget {
  const ChipYou({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [F.gold, F.amber]),
        boxShadow: [BoxShadow(color: FColors.emberAt(0.35), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: const Text('TÚ',
          style: TextStyle(
              fontFamily: F.fontData, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2, color: CX.chipYouInk)),
    );
  }
}

// ═══ v4.1 · LA PESTAÑA DEL TRONO (canon .pd-seal, CSS 2504-2546) ═══
// La etiqueta TÚ del #1: la MISMA píldora del .chip-you (mismo degradado
// oro→ámbar, misma tinta #241300, 8/900/tracking 2), raíz muerta BAJO
// la línea (clip-path inset(-20 -20 1px -20): el filo dorado del canto
// la cubre — jamás sobre el cristal, jamás transparente) y el golpe de
// la entrada (sealFlash .7s a 1.3s, destello de cera).
class _ThroneSeal extends StatelessWidget {
  final AnimationController anim;
  const _ThroneSeal({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Stack(clipBehavior: Clip.none, children: [
      // la píldora — con su raíz bajo el canto
      ClipPath(
        clipper: const _SealRootClip(),
        child: Container(
          // v4.6 · +1px de cuerpo y de aire: la cima se lee de un vistazo.
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(999)),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [F.gold, F.amber]),
            // 0 -1px 4px rgba(0,0,0,.45) · 0 0 10px rgba(255,181,61,.30)
            boxShadow: [
              BoxShadow(color: FColors.scrim(0.45), blurRadius: 4, offset: Offset(0, -1)),
              BoxShadow(color: FColors.emberAt(0.3), blurRadius: 10),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(children: [
              // inset 0 1px 0 rgba(255,250,235,.9) — el filo de luz interior
              Positioned(top: 0, left: 0, right: 0, child: Container(height: 1, color: const Color(0xE6FFFAEB))),
              const Text('TÚ',
                  style: TextStyle(
                      fontFamily: F.fontData, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2, color: CX.chipYouInk)),
            ]),
          ),
        ),
      ),
      // ::after — sealFlash: el destello de cera que muere rápido
      Positioned(left: -6, right: -6, top: -7, bottom: -7, child: _SealFlash(anim: anim)),
    ]);
  }
}

/// clip-path: inset(-20px -20px 1px -20px) — la raíz muere BAJO la línea.
class _SealRootClip extends CustomClipper<Path> {
  const _SealRootClip();
  @override
  Path getClip(Size size) => Path()..addRect(Rect.fromLTRB(-20, -20, size.width + 20, size.height - 1));
  @override
  bool shouldReclip(_SealRootClip oldClipper) => false;
}

/// @keyframes sealFlash — 0% o0 · 30% o1 · 100% o0 (a 1.3s, .7s).
class _SealFlash extends StatelessWidget {
  final AnimationController anim;
  const _SealFlash({required this.anim});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        final total = anim.duration!.inMicroseconds;
        final t = anim.value * total;
        const d0 = 1300 * 1000.0, dur = 700 * 1000.0;
        double o = 0;
        if (t > d0) {
          final p = ((t - d0) / dur).clamp(0.0, 1.0);
          o = p < .3 ? p / .3 : (1 - p) / .7;
        }
        return Opacity(
          opacity: o.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              gradient: const RadialGradient(radius: .9, colors: [Color(0x99FFE9B8), Colors.transparent], stops: [0, .72]),
            ),
          ),
        );
      },
    );
  }
}

// ═══ v4.1 · EL CANTO (canon .pd-canto, CSS 2523-2533) ═══
// El filo de luz del borde superior de la tarjeta del #1 cruzando POR
// DELANTE de la pestaña: hilo de oro de 64×3 fundido en el borde.
class _Canto extends StatelessWidget {
  final AnimationController anim;
  const _Canto({required this.anim});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        final total = anim.duration!.inMicroseconds;
        final t = anim.value * total;
        const d0 = 1160 * 1000.0, dur = 400 * 1000.0;
        final p = t <= d0 ? 0.0 : (t >= d0 + dur ? 1.0 : Curves.easeOut.transform((t - d0) / dur));
        return Opacity(
          opacity: p,
          child: Container(
            width: 64,
            height: 3,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(2)),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Colors.transparent, FColors.goldAt(0.5), Color(0xFFFFE9B8), FColors.goldAt(0.5), Colors.transparent],
                stops: [0, .22, .5, .78, 1],
              ),
              boxShadow: [BoxShadow(color: FColors.goldAt(0.45), blurRadius: 6)],
            ),
          ),
        );
      },
    );
  }
}
