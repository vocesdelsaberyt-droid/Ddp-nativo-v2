// ═══ EL PERFIL v2 · LA HOJA DE FUEGO (sh2-) — 6 bloques ═══
// B1 EL ALTAR · B2 EL LEGADO · B3 LA SEMANA · B4 EL CUENTO (9 estados)
// B5 LA ACCIÓN · B6 EL ECO. Puerto de openProfile2/renderTale del canon.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../screens/monk_mode_screen.dart';
import '../../theme/f_route.dart';
import '../app_state.dart';
import '../core/svgs.dart';
import '../core/tokens.dart';
import '../data/model.dart';
import '../engine/flame.dart';
import '../engine/rng.dart';
import '../screens/estilo2/firma.dart' show FirmaSig;
import '../widgets/rows.dart' show WeekCells;
import '../widgets/duel_card.dart' show CtaForjado;
import '../../theme/fuego_tokens.dart';

/// v4.0 · D29/D30 · LA HOJA QUE SUBE (canon 4879-4891: translateY 105%→0
/// .42s kCuCasa) con velo que hace fade .3s — y al cerrar, la DESPEDIDA:
/// la llama se va con sh2bye .5s (28%: scale 1.1 brightness 1.9; 100%: op0
/// scale .7 translateY 14) ANTES de retirar la hoja.
class ProfileSheet extends StatefulWidget {
  final int rank;
  const ProfileSheet({super.key, required this.rank});

  @override
  State<ProfileSheet> createState() => _ProfileSheetState();
}

// v4.6 · TickerProviderStateMixin: ahora hay DOS tickers (la hoja y el
// muelle del arrastre) — SingleTicker solo permite uno.
class _ProfileSheetState extends State<ProfileSheet>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _sheet = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..forward();
    _snap = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 200));
  }

  /// 0→1 abre la hoja; 1→0 la recoge con la despedida
  late final AnimationController _sheet;
  bool _closing = false;

  // v4.6 · EL ARRASTRE VIVO: cuánto ha bajado la hoja con el dedo.
  // Al soltar por debajo (o con velocidad) se despide CON la distancia
  // ya recorrida — la reversa le suma el arrastre: jamás salta.
  double _dragY = 0;
  double _drag0 = 0;
  late final AnimationController _snap;

  void _close(AppState app) {
    if (_closing) return;
    _closing = true;
    setState(() {});
    _sheet.reverse().whenComplete(() => app.closeProfile());
  }

  @override
  void dispose() {
    _snap.dispose();
    _sheet.dispose();
    super.dispose();
  }

  // v4.6 · LA LÓGICA DEL ARRASTRE — compartida por el borde de la hoja,
  // el VELO y EL GRABBER (la barrita de arriba: en la hoja, el scroll
  // se come los arrastres verticales del contenido; el grabber vive
  // MÁS PROFUNDO que el scroll y gana su arena).
  void _dragUpdate(DragUpdateDetails d) {
    if (_closing) return;
    setState(() => _dragY = math.max(0, _dragY + d.delta.dy));
  }

  void _dragEnd(DragEndDetails d, AppState app) {
    if (_closing) return;
    final v = d.primaryVelocity ?? 0;
    if (_dragY > 90 || v > 700) {
      _close(app); // se despide con lo recorrido (sin salto)
      return;
    }
    _drag0 = _dragY;
    _snap.forward(from: 0); // vuelve a su sitio (200ms)
    setState(() => _dragY = 0);
  }

  void _dragCancel() {
    if (_closing) return;
    _drag0 = _dragY;
    _snap.forward(from: 0);
    setState(() => _dragY = 0);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final liga = app.liga;
    final u = liga.byRank(widget.rank);
    if (u == null) return const SizedBox.shrink();

    return Stack(
      children: [
        // LA VELO — el tablón sigue vivo detrás (fade .3s con la hoja)
        Positioned.fill(
          child: GestureDetector(
            onTap: () => _close(app),
            // v4.6 · el velo también despide con un arrastre hacia abajo
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 300) _close(app);
            },
            child: AnimatedBuilder(
              animation: _sheet,
              builder: (_, __) => Opacity(
                // canon: transition opacity .3s — el velo entra en el primer 60%
                // v1.4 · EL VELO SIN BLUR: el backdrop-filter a pantalla
                // entera sobre las llamas VIVAS estrangulaba el móvil al
                // abrir la hoja («va muy lento») — v37.20 también lo mata
                // (backdrop-filter:none !important). El color .6 queda.
                opacity: (_sheet.value * 1.67).clamp(0.0, 1.0),
                child: Container(color: const Color(0x99050403)),
              ),
            ),
          ),
        ),
        // LA HOJA — sube desde abajo (105% → 0 en .42s del ventanal de 500ms)
        // v4.6 · ARRASTRABLE · v1.5 · EL BORDE MANDA: el GestureDetector
        // del cuerpo entero era un MUERTO (el scroll de dentro siempre
        // ganaba la arena) — el tirador es el borde de 46px del Stack.
        Positioned(
          left: 8,
          right: 8,
          bottom: 0,
          child: AnimatedBuilder(
            animation: Listenable.merge([_sheet, _snap]),
            builder: (_, __) {
              final p = Cubic(0.22, 0.9, 0.32, 1).transform(
                  (_sheet.value * 500 / 420).clamp(0.0, 1.0));
              // el arrastre: vivo durante el drag; muelle al volver;
              // congelado (sumado) durante la despedida.
              final dy = _snap.isAnimating
                  ? _drag0 * (1 - _snap.value)
                  : (_closing ? _dragY * _sheet.value.clamp(0.0, 1.0) : _dragY);
              return Transform.translate(
                offset: Offset(0, (1 - p) * 500 + dy), // 105% de 476 + dedo
                child: Opacity(opacity: p.clamp(0.0, 1.0), child: _sheetBody(context, app, u)),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sheetBody(BuildContext context, AppState app, User u) {
    final liga = app.liga;
    final you = liga.you;
    final g = liga.gateState();
    final rk = legacyRankFor(u.legacy);
    final nx = legacyNextFor(u.legacy);
    final plasma = u.today >= 90;
    final dd = (u.today) - (u.yday);
    final pct = math.max((legacyProgress(u.legacy) * 100).round(), 2);
    return Container(
            // v4.8 · LA HOJA SE SUBE ENTERA: el contenido mide 473.5px (sonda)
            // y el techo de 452 lo dejaba 21.5px escroleables — «queda raro».
            // El canon NO escrolea (QA: scrollHeight==clientHeight): techo 476.
            constraints: const BoxConstraints(maxHeight: 476),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFC18140F), Color(0xFC0F0D0A)],
              ),
              border: Border.all(color: FColors.emberAt(0.3)),
              boxShadow: [
                BoxShadow(
                  color: FColors.scrim(0.55),
                  blurRadius: 50,
                  offset: Offset(0, -18),
                ),
                BoxShadow(
                  color: FColors.emberAt(0.1),
                  blurRadius: 24,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Stack(
              children: [
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // grabber — v4.0 · D28: caja de 18px (canon .sh2-grab
                      // 4895-4896) con la barrita centrada: el hero baja a
                      // su sitio y la X deja de comerse al #puesto.
                      // v1.5 · el TIRADOR es EL BORDE entero (46px
                      // translúcidos sobre la hoja, al final del Stack):
                      // 18px no bastaban para el dedo real.
                      SizedBox(
                        height: 18,
                        child: Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: FColors.goldAt(0.35),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 0),
                      // ═══ B1 · EL ALTAR ═══ — v4.0 · D28: el hero respira en
                      // minHeight:106 (canon .sh2-hero 4906): el #N baja a su
                      // sitio y la X (y22..48) libra 9px de aire sobre él.
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 106),
                        child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _AltarAv(u: u, farewell: _closing),
                          const SizedBox(width: 12),
                          // .sh2-id{flex:1} — el canon mide ~146px: los tags
                          // (TÚ · RIVAL · PLASMA) saltan a SEGUNDA LÍNEA bajo el
                          // nombre, nunca al lado del checkmark
                          Expanded(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 148),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // sh2-nm
                                  Wrap(
                                    spacing: 7,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (u.premium)
                                        svg(svgCoin, w: 17, h: 19.6),
                                      Text(
                                        u.you ? app.youName : u.name.toUpperCase(),
                                        style: TextStyle(
                                          fontFamily: F.fontDisplay,
                                          fontSize: 24,
                                          letterSpacing: .6,
                                          height: 1,
                                          color: u.premium ? F.gold : F.textHi,
                                          shadows: u.premium
                                              ? [
                                                  Shadow(
                                                    color: FColors.goldAt(0.35),
                                                    blurRadius: 14,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                      ),
                                      if (u.weeksWon >= 3 &&
                                          !(u.you && !liga.tick)) ...[
                                        const _TickVeSmall(),
                                        // v17.6.0 · EL SELLO CUENTA —
                                        // semanas ganadas de verdad.
                                        Text('×${u.weeksWon}',
                                            style: TextStyle(
                                                fontFamily: F.fontData,
                                                fontSize: 6,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: .6,
                                                color: F.textLow)),
                                      ],
                                      if (u.you) ...[
                                        const _Sh2TagYou(),
                                        // v37.20 · EL SELLO junto al nombre
                                        FirmaSig(firma: app.firmaStyle),
                                      ],
                                      if (!u.you && liga.duelRival == u.name)
                                        const _Sh2TagRival(),
                                      if (plasma) const _Sh2TagPlasma(),
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  // a2-title — v4.0: el título encoge (FittedBox) para no desbordar
                                  Row(
                                    children: [
                                      if (nx == null)
                                        svg(svgCrownSmall, w: 10, h: 8),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            rk.name,
                                            style: TextStyle(
                                              fontFamily: F.fontData,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 3.4,
                                              height: 1,
                                              color: _hex(rk.hex),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Container(
                                        width: 20,
                                        height: 2,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            1,
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              _hex(rk.hex),
                                              _hex(rk.hex).withAlpha(0),
                                            ],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: FColors.emberAt(0.45),
                                              blurRadius: 7,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  // a2-streak — v4.0: Flexible para que jamás
                                  // desborde la columna de 148 (se encoge con FittedBox)
                                  Row(
                                    children: [
                                      svg(svgSpark, w: 7, h: 7),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: u.streak >= 1
                                                  ? '${u.streak}'
                                                  : '',
                                              style: const TextStyle(
                                                color: F.gold,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 8.5,
                                              ),
                                            ),
                                            TextSpan(
                                              text: u.streak >= 2
                                                  ? ' DÍAS ARDIENDO'
                                                  : (u.streak == 1
                                                        ? ' DÍA ARDIENDO'
                                                        : 'HOY SE ENCIENDE'),
                                              style: const TextStyle(
                                                color: F.amber,
                                              ),
                                            ),
                                          ],
                                        ), // FittedBox del streak
                                      ), // Flexible del streak
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ), // Column del .sh2-id
                            ), // ConstrainedBox 148px
                          ),
                          // sh2-pos + a2-delta — v5 · CANON: el #N y el
                          // +N VS AYER viven en el BORDE DERECHO del altar
                          // (canon 324..342). Flexible dejaba ~23px de
                          // holgura y el delta leía 60px a la izquierda.
                          Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    const TextSpan(
                                      text: '#',
                                      style: TextStyle(
                                        fontFamily: F.fontDisplay,
                                        fontSize: 17,
                                        color: F.textDim,
                                      ),
                                    ),
                                    TextSpan(
                                      text: '${u.rank}',
                                      style: const TextStyle(
                                        fontFamily: F.fontDisplay,
                                        fontSize: 44,
                                        height: 1,
                                        color: F.cream,
                                        shadows: [
                                          Shadow(
                                            color: Color(0x1FFFE9B8),
                                            blurRadius: 22,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    dd > 0 ? '+$dd' : (dd < 0 ? '$dd' : '0'),
                                    style: TextStyle(
                                      fontFamily: F.fontNum,
                                      fontSize: 21,
                                      letterSpacing: .5,
                                      height: 1,
                                      color: dd > 0
                                          ? F.win
                                          : (dd < 0
                                                ? const Color(0xFFFF6A55)
                                                : F.textMid),
                                      shadows: dd > 0
                                          ? const [
                                              Shadow(
                                                color: Color(0x593FD97E),
                                                blurRadius: 16,
                                              ),
                                            ]
                                          : (dd < 0
                                                ? const [
                                                    Shadow(
                                                      color: Color(0x59FF5A3C),
                                                      blurRadius: 16,
                                                    ),
                                                  ]
                                                : null),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    dd == 0 ? 'COMO AYER' : 'VS AYER',
                                    style: const TextStyle(
                                      fontFamily: F.fontData,
                                      fontSize: 6.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                      color: F.textDim,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          ),
                        ],
                      ),
                      ), // v4.0 · D28 · cierre del ConstrainedBox del hero (106px)
                      // ═══ B2 · EL LEGADO ═══
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: _fmt(u.legacy),
                                        style: const TextStyle(
                                          fontFamily: F.fontData,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFFCFC8BA),
                                        ),
                                      ),
                                      const TextSpan(
                                        text: ' QUEMADOS',
                                        style: TextStyle(
                                          fontSize: 6.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.7,
                                          color: F.textDim,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                nx != null
                                    ? Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: _fmt(nx.min - u.legacy),
                                              style: TextStyle(
                                                fontFamily: F.fontNum,
                                                fontSize: 15,
                                                color: F.gold,
                                                shadows: [
                                                  Shadow(
                                                    color: FColors.goldAt(0.35),
                                                    blurRadius: 12,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const TextSpan(
                                              text: ' PARA ',
                                              style: TextStyle(
                                                fontSize: 6.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.7,
                                                color: F.textDim,
                                              ),
                                            ),
                                            TextSpan(
                                              text: nx.name,
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 2.2,
                                                color: _hex(nx.hex),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : Text(
                                        'LEYENDA',
                                        style: const TextStyle(
                                          fontFamily: F.fontData,
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 2.2,
                                          color: F.cream,
                                        ),
                                      ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 3,
                              child: LayoutBuilder(
                                builder: (ctx, c) {
                                  final w = c.maxWidth;
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        height: 3,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                          color: FColors.emberAt(0.12),
                                        ),
                                      ),
                                      FractionallySizedBox(
                                        widthFactor: pct / 100,
                                        child: Container(
                                          height: 3,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              2,
                                            ),
                                            gradient: LinearGradient(
                                              colors: [
                                                _hex(rk.hex),
                                                _hex(nx?.hex ?? '#FFF3D9'),
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: FColors.emberAt(0.38),
                                                blurRadius: 9,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      // sh2-leg-tip: la llamita de la meta al final del riel
                                      Positioned(
                                        left: (pct / 100) * w - 3.5,
                                        top: -2.75,
                                        child: svg(svgFlame24x28, w: 7, h: 8.5),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      _hr(),
                      // ═══ B3 · LA SEMANA ═══
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          children: [
                            const SizedBox(height: 11),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  u.you ? 'TU SEMANA' : 'SU SEMANA',
                                  style: const TextStyle(
                                    fontFamily: F.fontData,
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2.2,
                                    color: F.amber,
                                  ),
                                ),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: '${u.fire}',
                                        style: const TextStyle(
                                          fontFamily: F.fontDisplay,
                                          fontSize: 22,
                                          height: .9,
                                          color: Color(0xFFF5EFE6),
                                        ),
                                      ),
                                      const TextSpan(
                                        text: ' FUEGOS',
                                        style: TextStyle(
                                          fontSize: 7,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.5,
                                          color: F.textDim,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            _SheetWeekCells(u: u, liga: liga, plasma: plasma),
                          ],
                        ),
                      ),
                      _hr(),
                      // ═══ B4 · EL CUENTO ═══
                      Padding(
                        padding: const EdgeInsets.only(
                          left: 15,
                          right: 2,
                          top: 11,
                        ),
                        child: _Tale(u: u, liga: liga, g: g),
                      ),
                      // ═══ B5 · LA ACCIÓN ═══
                      const SizedBox(height: 13),
                      _SheetCta(u: u, liga: liga),
                      if (u.you) ...[
                        const SizedBox(height: 8),
                        // B6 · EL ECO
                        Container(
                          height: 38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: FColors.goldAt(0.3)),
                            color: FColors.emberAt(0.07),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                svg(
                                  svgShare,
                                  w: 12,
                                  h: 12,
                                  color: const Color(0xFFFFDF9E),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'COMPARTIR MI PUESTO',
                                  style: TextStyle(
                                    fontFamily: F.fontUi,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 2.4,
                                    color: Color(0xFFFFDF9E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // EL × (sh2-x · canon 4897-4903: top:22 right:12, 26px,
                // hairline .30) — v4.0: :active scale .9 y la DESPEDIDA:
                // la X arranca el cierre (la llama se despide .5s) en vez
                // de cortar la hoja de golpe.
                // v4.6 · LA X UN POCO MÁS ARRIBA (encargo): 22 → 10.
                // v1.5 · UN solo detector (tap + :active juntos): el
                // _XPress anidado ganaba la arena y el onTap del padre
                // NUNCA disparaba — el × de LA HOJA era mudo desde v4.0.
                Positioned(
                  top: 10,
                  right: 12,
                  child: Builder(
                    builder: (ctx) {
                      final app = AppScope.of(ctx);
                      return _XBtn(onTap: () => _close(app));
                    },
                  ),
                ),
                // v1.5 · EL BORDE — el tirador de 46px POR ENCIMA de todo
                // (translúcido: el × y el contenido reciben sus TAP; el
                // arrastre vertical es del borde y se lleva la hoja).
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: GestureDetector(
                    key: const ValueKey('hoja-edge'),
                    behavior: HitTestBehavior.translucent,
                    onVerticalDragUpdate: _dragUpdate,
                    onVerticalDragEnd: (d) => _dragEnd(d, app),
                    onVerticalDragCancel: _dragCancel,
                    child: const SizedBox(height: 46),
                  ),
                ),
              ],
            ),
        ); // v4.0 · D29: return Container — fin de _sheetBody
  }

  static String _fmt(int n) => n.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => '.',
  );
}

Widget _hr() => Container(
  height: 1,
  margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 11),
  decoration: BoxDecoration(
    gradient: LinearGradient(
      colors: [Colors.transparent, FColors.goldAt(0.16), Colors.transparent],
    ),
  ),
);

Color _hex(String h) => Color(int.parse('FF${h.substring(1)}', radix: 16));

/// El avatar-llama del altar: halo que respira + lecho de brasas + canvas.
class _AltarAv extends StatefulWidget {
  final User u;
  /// v4.0 · D30: la DESPEDIDA — true cuando la hoja se está cerrando.
  final bool farewell;
  const _AltarAv({required this.u, this.farewell = false});
  @override
  State<_AltarAv> createState() => _AltarAvState();
}

class _AltarAvState extends State<_AltarAv>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _ign = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 580),
  )..forward();
    _bye = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  }

  /// v4.0 · D30 · LA IGNICIÓN: sh2hi .58s kCuCasa — 0%: op0 scale .55
  /// translateY 18 brightness .3 · 55%: op1 brightness 1.85 + drop-shadow
  /// dorado · 100%: normal. Forward desde 0 al montar (nace, no aparece).
  late final AnimationController _ign;
  /// la despedida sh2bye .5s: 28% scale 1.1 brightness 1.9 · 100% op0
  late final AnimationController _bye;

  @override
  void didUpdateWidget(covariant _AltarAv old) {
    super.didUpdateWidget(old);
    if (widget.farewell && !old.farewell) {
      _bye.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ign.dispose();
    _bye.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    final ring =
        46.0 + tallaOf(u.today.toDouble()) * 2 + (u.today >= 90 ? 2 : 0);
    // canon: canvas interno a ring×3.7 (192px) PERO .sh2-av canvas{max-width/height:118px}
    // — el display lo reduce a 118 (FittedBox = max-width CSS). La llama
    // dibuja a resolución natural y el lienzo VISIBLE mide 118, como el HTML.
    final raw = (ring * 3.7).roundToDouble(); // v4.8 · canon 8573: duel 3.7 (medido 192×192, ring 52)
    const S = 118.0;
    final plasma = u.today >= 90;
    // v4.0 · D09 · EL HALO DINÁMICO (canon 4909-4914): α = .18 + HOY·.0055
    // — arde más cuanto mejor ardes HOY (no el .35 fijo de antes).
    final haloA = (.18 + u.today * .0055).clamp(.18, .73);
    return AnimatedBuilder(
      animation: Listenable.merge([_ign, _bye]),
      builder: (context, _) {
        // ignición (sh2hi) — y despedida (sh2bye) encima
        final it = _ign.value;
        final bt = _bye.value;
        final ignO = it.clamp(0.0, 1.0);
        // bye: 28% scale 1.1 brightness 1.9 · 100% op0 scale .7 translateY 14
        final byeO = 1.0 - bt;
        final op = ignO * byeO;
        double sc = .55 + .45 * Curves.easeOutCubic.transform(it);
        double ty = 18 * (1 - it);
        double bright = 1;
        if (it < 1 && it > .28) {
          // pico del 55%: brightness 1.85
          bright = 1 + .85 * math.sin(math.pi * it.clamp(0.0, 1.0));
        }
        if (bt > 0) {
          if (bt <= .28) {
            sc = 1 + .1 * (bt / .28);
            bright = 1.9;
          } else {
            final q = (bt - .28) / .72;
            sc = 1.1 - .4 * q; // → .7
            ty = 14 * q;
          }
        }
        return SizedBox(
          width: 104,
          height: 116,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // halo que respira con su HOY — α dinámica
              Positioned(
                left: (104 - 172) / 2,
                top: 116 * .46 - 172 / 2,
                child: Container(
                  width: 172,
                  height: 172,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        (plasma ? const Color(0xFF7AC8FF) : const Color(0xFFFF9628))
                            .withAlpha((255 * haloA).round()),
                        Colors.transparent,
                      ],
                      stops: [0, .66],
                    ),
                  ),
                ),
              ),
              // el lecho de brasas
              Positioned(
                left: (104 - 88) / 2,
                bottom: 3,
                child: _EmberBreath(
                  child: Container(
                    width: 88,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          plasma
                              ? const Color(0x422E6BFF)
                              : const Color(0x47FF781E),
                          Colors.transparent,
                        ],
                        stops: [0, .7],
                      ),
                    ),
                  ),
                ),
              ),
              // LA LLAMA (canon: canvas top:27px, centrado, display máx 118px)
              // v4.0 · D30: nace con sh2hi (op/scale/translate/brightness) y se
              // despide con sh2bye — el fuego SIEMPRE se ve (nunca transparente).
              Positioned(
                left: 104 / 2 - S / 2,
                top: 27,
                width: S,
                height: S,
                child: Opacity(
                  opacity: op.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, ty),
                    child: Transform.scale(
                      scale: sc,
                      child: ColorFiltered(
                        colorFilter: ColorFilter.matrix(<double>[
                          bright, 0, 0, 0, 0,
                          0, bright, 0, 0, 0,
                          0, 0, bright, 0, 0,
                          0, 0, 0, 1, 0,
                        ]),
                        child: SizedBox(
                          width: S,
                          height: S,
                          // el CSS max-width del canon, en Flutter: scaleDown
                          child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: raw,
                      height: raw,
                      child: FlameView(
                        spec: FlameSpec(
                          ring: ring,
                          seed: seedHash(u.name),
                          ev: evoToday(u.today.toDouble()),
                          duel: true,
                          mini: true,
                        ),
                      ),
                    ),
                  ),
                ),
                      ),
                    ),
                  ),
              ),
              ), // Positioned de la llama
            ],
          ),
        );
      },
    );
  }
}

class _EmberBreath extends StatefulWidget {
  final Widget child;
  const _EmberBreath({required this.child});
  @override
  State<_EmberBreath> createState() => _EmberBreathState();
}

class _EmberBreathState extends State<_EmberBreath>
    with SingleTickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);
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
      animation: _c,
      builder: (_, __) =>
          Opacity(opacity: .75 + .25 * _c.value, child: widget.child),
    );
  }
}

class _TickVeSmall extends StatelessWidget {
  const _TickVeSmall();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 13,
      height: 13,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-.32, -.44),
          colors: [Color(0xFF7BC8F8), Color(0xFF2196F3), Color(0xFF0C6BCB)],
          stops: [0, .48, 1],
        ),
      ),
      child: Center(child: svg(svgTickVe, w: 7.5, h: 7.5)),
    );
  }
}

class _Sh2TagYou extends StatelessWidget {
  const _Sh2TagYou();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(colors: [F.gold, F.amber]),
        boxShadow: [
          BoxShadow(
            color: FColors.emberAt(0.35),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Text(
        'TÚ',
        style: TextStyle(
          fontFamily: F.fontData,
          fontSize: 6.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.6,
          color: CX.chipYouInk,
        ),
      ),
    );
  }
}

class _Sh2TagRival extends StatelessWidget {
  const _Sh2TagRival();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: FColors.emberAt(0.1),
        border: Border.all(color: FColors.emberAt(0.45)),
      ),
      child: const Text(
        'RIVAL',
        style: TextStyle(
          fontFamily: F.fontData,
          fontSize: 6.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.6,
          color: F.amber,
        ),
      ),
    );
  }
}

class _Sh2TagPlasma extends StatelessWidget {
  const _Sh2TagPlasma();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: const Color(0x242E6BFF),
        border: Border.all(color: const Color(0x737AC8FF)),
        boxShadow: const [BoxShadow(color: Color(0x402E6BFF), blurRadius: 10)],
      ),
      child: const Text(
        'PLASMA',
        style: TextStyle(
          fontFamily: F.fontData,
          fontSize: 6.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.6,
          color: Color(0xFFBFE3FF),
        ),
      ),
    );
  }
}

/// Las celdas de LA SEMANA de la hoja (v 14/15px, plasma hoy azul).
class _SheetWeekCells extends StatelessWidget {
  final User u;
  final LigaState liga;
  final bool plasma;
  const _SheetWeekCells({
    required this.u,
    required this.liga,
    required this.plasma,
  });
  @override
  Widget build(BuildContext context) {
    final days = userWeek(u, liga.week, liga.todayIdx, liga.frozen);
    const letters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    final ti = liga.todayIdx;
    return Row(
      children: [
        for (int i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              decoration: i == ti
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: plasma
                          ? const Color(0x1F2E6BFF)
                          : FColors.emberAt(0.1),
                      border: Border.all(
                        color: plasma
                            ? const Color(0x737AC8FF)
                            : FColors.emberAt(0.42),
                      ),
                    )
                  : null,
              child: Column(
                children: [
                  Text(
                    letters[i],
                    style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: i == ti
                          ? (plasma ? const Color(0xFF9CCBFF) : F.amber)
                          : (i < ti ? F.textLow : const Color(0xFF3A382F)),
                    ),
                  ),
                  const SizedBox(height: 3.5),
                  Text(
                    i == ti ? '${u.today}' : (i < ti ? '${days[i]}' : '·'),
                    style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: (i == ti ? 15 : 14).toDouble(),
                      fontWeight: FontWeight.w600,
                      height: 1,
                      color: i == ti
                          ? (plasma ? const Color(0xFFD6F0FF) : F.gold)
                          : (i < ti ? F.textMid : const Color(0xFF3A382F)),
                      shadows: i == ti
                          ? [
                              Shadow(
                                color: plasma
                                    ? const Color(0xB37AC8FF)
                                    : FColors.goldAt(0.6),
                                blurRadius: 10,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// B4 · EL CUENTO — 9 estados con precedencia you→rival→portero→cazador→arriba→debajo.
class _Tale extends StatelessWidget {
  final User u;
  final LigaState liga;
  final ({User you, User gk, User hunter, bool inZone}) g;
  const _Tale({required this.u, required this.liga, required this.g});
  @override
  Widget build(BuildContext context) {
    final you = g.you;
    String k = '', n = '', nu = '', cls = 'gold';
    List<InlineSpan> t = [];
    bool duel = false;
    // v37 canon: el «LUNES 04:00» del encabezado del cuento vive SÓLO en
    // los estados de la frontera (DENTRO · A LA PUERTA · PORTERO · CAZADOR)
    bool showR = true;
    if (u.you) {
      if (g.inZone) {
        final m = math.max(you.fire - g.hunter.fire, 0);
        k = 'DENTRO DE LA PUERTA';
        n = '+$m';
        nu = 'MARGEN';
        cls = 'win';
        t = _t([
          _s('Margen sobre '),
          _b('${g.hunter.name.toUpperCase()}'),
          _s(
            ', el cazador. El lunes ascienden 7: caer al 8 es quedarte fuera. ',
          ),
          _b('Aviva y ensánchalo.'),
        ]);
      } else {
        final gap = math.max(g.gk.fire - you.fire, 1);
        k = 'A LA PUERTA';
        n = '$gap';
        nu = 'FUEGOS';
        cls = 'gold';
        t = _t([
          _b('${g.gk.name.toUpperCase()}'),
          _s(
            ', el portero, te lleva $gap. Estás a un día bueno de cruzar la línea: ',
          ),
          _b('tu sitio asciende contigo.'),
        ]);
      }
    } else if (!u.you && liga.duelRival == u.name) {
      duel = true;
      k = 'TU RIVAL DE HOY';
    } else if (u.rank == 7 && !g.inZone) {
      final gap = math.max(u.fire - you.fire, 1);
      k = 'EL PORTERO';
      n = '$gap';
      nu = 'TE LLEVA';
      cls = 'gold';
      t = _t([
        _b('${u.name.toUpperCase()}'),
        _s(
          ' custodia el último asiento que asciende. Te lleva $gap fuegos: supéralo esta semana ',
        ),
        _b('y la puerta cae.'),
      ]);
    } else if (u.rank == 8 && g.inZone) {
      final gap = math.max(you.fire - u.fire, 1);
      k = 'EL CAZADOR';
      n = '$gap';
      nu = 'DE TU PUESTO';
      cls = 'risk';
      t = _t([
        _b('${u.name.toUpperCase()}'),
        _s(
          ' quiere tu silla: está a $gap fueg${gap == 1 ? 'o' : 'os'}. Si hoy te gana, el lunes ',
        ),
        _b('el descenso lleva tu nombre.'),
      ]);
    } else if (u.rank < you.rank) {
      final gap = u.fire - you.fire;
      k = u.today >= 90 ? 'LA LLAMA DE PLASMA' : 'MIRA ARRIBA';
      n = '$gap';
      nu = 'TE LLEVA';
      cls = 'gold';
      showR = false; // arriba: sin reloj — la cima no vence lunes
      t = u.today >= 90
          ? _t([
              _s('Su llama arde en '),
              _b('PLASMA'),
              _s(
                ' (≥90 hoy): la excepción azul de la liga. Te lleva $gap fuegos — ',
              ),
              _b('se alcanza, no se hereda.'),
            ])
          : _t([
              _b('${u.name.toUpperCase()}'),
              _s(
                ' te saca $gap fueg${gap == 1 ? 'o' : 'os'} esta semana. La cima se caza fuego a fuego: ',
              ),
              _b('${gap + 1} y lo dejas atrás.'),
            ]);
    } else {
      final gap = you.fire - u.fire;
      k = 'VIENE POR TI';
      n = '$gap';
      nu = 'DETRÁS';
      cls = 'hi';
      showR = false; // debajo: sin reloj — la pelea es hoy
      t = _t([
        _b('${u.name.toUpperCase()}'),
        _s(
          ' sigue tu rastro a $gap fueg${gap == 1 ? 'o' : 'os'}. Los que suben desde abajo no descansan: ',
        ),
        _b('hoy también se defiende.'),
      ]);
    }

    final nColor = cls == 'win'
        ? F.win
        : cls == 'risk'
        ? const Color(0xFFFF6A55)
        : cls == 'hi'
        ? const Color(0xFFF5EFE6)
        : F.gold;

    return Container(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: F.gold, width: 2)),
      ),
      padding: const EdgeInsets.only(left: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                k,
                style: const TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                  color: F.amber,
                ),
              ),
              if (duel)
                Row(
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: F.amber,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'CIERRA EN 2H 12M',
                      style: TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: F.textDim,
                      ),
                    ),
                  ],
                )
              else if (showR)
                const Text(
                  'LUNES 04:00',
                  style: TextStyle(
                    fontFamily: F.fontData,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: F.textDim,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          if (duel)
            _DuelTale(u: u, liga: liga)
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 64,
                  child: Column(
                    children: [
                      Text(
                        n,
                        style: TextStyle(
                          fontFamily: F.fontDisplay,
                          fontSize: 33,
                          height: .95,
                          color: nColor,
                          shadows: [
                            Shadow(color: nColor.withAlpha(96), blurRadius: 16),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        nu,
                        style: const TextStyle(
                          fontFamily: F.fontData,
                          fontSize: 6.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          color: F.textDim,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(children: t),
                      style: const TextStyle(
                        fontFamily: F.fontData,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        height: 1.68,
                        letterSpacing: .2,
                        color: F.textMid,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  static List<InlineSpan> _t(List<InlineSpan> l) => l;
  static TextSpan _s(String t) => TextSpan(text: t);
  static TextSpan _b(String t) => TextSpan(
    text: t,
    style: const TextStyle(color: F.gold, fontWeight: FontWeight.w800),
  );
}

/// El cuento del RIVAL: la mini-cuerda con nudo.
class _DuelTale extends StatelessWidget {
  final User u;
  final LigaState liga;
  const _DuelTale({required this.u, required this.liga});
  @override
  Widget build(BuildContext context) {
    final mine = liga.you.today, theirs = u.today;
    final tot = math.max(1, mine + theirs);
    final lead = clampN(mine / tot, .12, .88);
    // v1.8 · LA CUERDA DEL CANON (encargo: «el duelo de su perfil sale muy
    // desplazado»): .sh2-vs es flex con gap:10 y la cuerda flex:1.15 — el
    // puerto escribía flex:115 (×100) y las cifras vivían en cajas de ~3px
    // que desbordaban por todos lados. Proporción y gaps del canon.
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$mine',
                    style: const TextStyle(
                      fontFamily: F.fontDisplay,
                      fontSize: 22,
                      height: 1,
                      color: F.gold,
                    ),
                  ),
                  const Text(
                    'TÚ · HOY',
                    style: TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: F.textDim,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 23, // canon flex:1.15 (1:1.15 → 20:23 en enteros)
              child: SizedBox(
                height: 2,
                child: LayoutBuilder(
                  builder: (_, c) => Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2),
                          gradient: LinearGradient(
                            colors: [
                              FColors.emberAt(0.05),
                              FColors.emberAt(0.35),
                              FColors.emberAt(0.05),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: lead * c.maxWidth - 4,
                        child: svg(svgFlame24x28, w: 8, h: 9.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$theirs',
                    style: const TextStyle(
                      fontFamily: F.fontDisplay,
                      fontSize: 22,
                      height: 1,
                      color: F.textHi,
                    ),
                  ),
                  Text(
                    '${u.name.toUpperCase()} · HOY',
                    style: const TextStyle(
                      fontFamily: F.fontData,
                      fontSize: 6.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: F.textDim,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            children: [
              mine == theirs
                  ? _p('Empate que no puntúa. Cierra a las ')
                  : (mine > theirs ? _p('Vas ganando por ') : _p('Te lleva ')),
              _b(mine == theirs ? '' : '${(mine - theirs).abs()}'),
              if (mine == theirs)
                _p2('23:59')
              else
                _p(mine > theirs ? '. Cierra a las ' : ' hoy. Cierra a las '),
              if (mine != theirs) _b('23:59'),
              _p(
                mine == theirs
                    ? ': el que más arda esta noche '
                    : (mine > theirs
                          ? ': no lo suelles.'
                          : ': aún hay tiempo de darle la vuelta.'),
              ),
              if (mine == theirs) _b('se lleva el botín'),
              if (mine == theirs) _p('.'),
            ],
          ),
        ),
      ],
    );
  }

  TextSpan _p(String t) => TextSpan(text: t);
  TextSpan _p2(String t) => TextSpan(
    text: t,
    style: const TextStyle(color: F.gold, fontWeight: FontWeight.w800),
  );
  TextSpan _b(String t) => TextSpan(
    text: t,
    style: const TextStyle(color: F.gold, fontWeight: FontWeight.w800),
  );
}

/// B5 · LA ACCIÓN — UNA sola, dorada.
class _SheetCta extends StatelessWidget {
  final User u;
  final LigaState liga;
  const _SheetCta({required this.u, required this.liga});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final isRival = !u.you && liga.duelRival == u.name;
    final label = isRival ? 'IR AL DUELO' : 'AVIVAR FUEGO';
    // v4.0 · D20 · LA CASA DE LOS BOTONES: el CTA del perfil es el DdpButton
    // FORJADO (52/r2/vertical) — con EL ROMBO viste la píldora de siempre.
    return CtaForjado(
      label: label,
      dark: true,
      rombo: liga.duelKnot == 'rombo',
      onTap: () {
        // v15.14.0 · AVIVAR ABRE EL MONJE (orden del Director): el
        // CTA del perfil YA NO suma fuego — mismo destino que el
        // AVIVAR del duelo: el bloque de foco del Monje. El rival
        // (IR AL DUELO) cierra la hoja y la vista enfoca el duelo.
        if (isRival) {
          app.closeProfile();
        } else {
          app.closeProfile();
          Navigator.of(context).push(
            FadeRoute(builder: (_) => const MonkModeScreen(minutes: 15)),
          );
        }
      },
    );
  }
}

/// v1.5 · EL × DE LA HOJA — un solo detector: el tap Y el :active
/// scale .9 (canon .sh2-x:active) viven en el MISMO GestureDetector.
/// (Antes: detector(onTap) → _XPress(detector) anidado — el reconocedor
/// interno ganaba la arena y el onTap del padre jamás disparaba.)
class _XBtn extends StatefulWidget {
  final VoidCallback onTap;
  const _XBtn({required this.onTap});
  @override
  State<_XBtn> createState() => _XBtnState();
}

class _XBtnState extends State<_XBtn> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('sh2-x'),
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? .9 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: F.glass,
            border: Border.all(color: FColors.emberAt(0.3)),
          ),
          child: const Center(
            child: Text(
              '×',
              style: TextStyle(
                fontSize: 13,
                height: 1,
                color: F.textMid,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
