// ═══ LA SENDA · BUSCAR TRIBU (scrSearch 1:1) ═══
// La búsqueda que filtra (obRows/obListRender del canon): abiertas ·
// todas · de tus amigos · las llenas al final · PLAZAS y ARDE en Bebas.
import 'dart:math' as math;
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import 'senda_crest.dart';
import 'senda_view.dart';
import '../../../theme/fuego_tokens.dart';

const Color _kCream = Color(0xFFFFF3D9);
const Color _kAmber = FColors.ember;
const Color _kGold = FColors.gold;
const Color _kTextMid = Color(0xFFC9C2B4);
const Color _kTextLow = Color(0xFF8A8579);

// NT_FRIENDS del canon (línea 12841)
const Map<String, int> _kFriends = {'TRIBU MAREA': 2, 'LOS FAROS': 1};

String _ntType(WorldTribe t, int i, String privacy) {
  if (t.you) return privacy == 'privada' ? 'privada' : 'publica';
  return (i % 4 == 2) ? 'privada' : 'publica';
}

class _RowData {
  final WorldTribe t;
  final int i;
  final String type;
  final int fr;
  _RowData(this.t, this.i, this.type, this.fr);
}

/// obRows del canon: filtro + query + LAS LLENAS AL FINAL (sort estable).
List<_RowData> _obRows(String filter, String q, String privacy) {
  final needle = q.trim().toUpperCase();
  var list = <_RowData>[];
  for (int i = 0; i < WORLD.length; i++) {
    list.add(_RowData(WORLD[i], i, _ntType(WORLD[i], i, privacy),
        _kFriends[WORLD[i].nm] ?? 0));
  }
  if (filter == 'abiertas') list = list.where((x) => x.type == 'publica').toList();
  if (filter == 'amigos') list = list.where((x) => x.fr > 0).toList();
  if (needle.isNotEmpty) {
    list = list.where((x) => x.t.nm.contains(needle)).toList();
  }
  final lleno = (_RowData x) => (x.i % 3) == 0;
  list.sort((a, b) => (lleno(a) ? 1 : 0) - (lleno(b) ? 1 : 0));
  return list;
}

class SendaSearch extends StatefulWidget {
  final void Function(String) onToast;
  const SendaSearch({super.key, required this.onToast});
  @override
  State<SendaSearch> createState() => _SendaSearchState();
}

class _SendaSearchState extends State<SendaSearch> {
  final _qCtrl = TextEditingController();

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Column(
      children: [
        // ob-bar — la barra de búsqueda
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: const Color(0xA618140F).withValues(alpha: .65),
              border: Border.all(color: FColors.emberAt(0.25).withValues(alpha: .25)),
            ),
            child: Row(
              children: [
                svg(svgSearch, w: 13, h: 13, color: const Color(0xFF6E695C)),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _qCtrl,
                    onChanged: (v) => app.obSetQ(v),
                    style: const TextStyle(
                        fontFamily: F.fontUi,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .4,
                        color: _kCream),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Busca una tribu',
                      hintStyle: TextStyle(
                          fontFamily: F.fontUi,
                          fontSize: 10.5,
                          color: Color(0xFF6E695C)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // ob-chips
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(
            children: [
              for (final (label, key) in [
                ('PÚBLICAS', 'abiertas'),
                ('TODAS', 'todas'),
                ('DE TUS AMIGOS', 'amigos'),
              ]) ...[
                if (key != 'abiertas') const SizedBox(width: 6),
                _chip(label, key, app),
              ],
            ],
          ),
        ),
        // ob-list
        Expanded(
          child: AnimatedBuilder(
            animation: app,
            builder: (context, _) => _list(app),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, String key, AppState app) {
    final on = app.obFilter == key;
    return Pressable(
      onTap: () => app.obSetFilter(key),
      pressed: .95,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        constraints: const BoxConstraints(minHeight: 30),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: on
              ? const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [FColors.gold, FColors.ember])
              : null,
          color: on ? null : const Color(0x0AFFF4D9).withValues(alpha: .04),
          border: on
              ? null
              : Border.all(color: FColors.emberAt(0.18).withValues(alpha: .18)),
          boxShadow: on
              ? [
                  BoxShadow(
                      color: FColors.emberAt(0.5),
                      blurRadius: 16, offset: Offset(0, 5), spreadRadius: -6)
                ]
              : null,
        ),
        child: Text(label,
            style: TextStyle(
                fontFamily: F.fontUi,
                fontSize: 7.2,
                fontWeight: on ? FontWeight.w600 : FontWeight.w900,
                letterSpacing: on ? 2.4 : 2.4,
                color: on ? const Color(0xFF2B1400) : _kTextLow)),
      ),
    );
  }

  Widget _list(AppState app) {
    final q = app.obQ.trim().toUpperCase();
    final filter = app.obFilter;
    final rows = <Widget>[];
    void addSection(String label) {
      rows.add(Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 7),
        child: Row(
          children: [
            const Expanded(child: _Hairline(dir: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(label,
                  style: const TextStyle(
                      fontFamily: F.fontUi,
                      fontSize: 7.2,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.1,
                      color: Color(0xFFA99F87))),
            ),
            const Expanded(child: _Hairline(dir: -1)),
          ],
        ),
      ));
    }

    void addRows(List<_RowData> data) {
      for (int k = 0; k < data.length; k++) {
        rows.add(_tribeRow(app, data[k], k));
      }
    }

    if (q.isNotEmpty) {
      final r = _obRows(filter == 'amigos' ? 'todas' : filter, app.obQ, app.tpPrivacy)
          .take(8)
          .toList();
      addSection('RESULTADOS · «$q»');
      if (r.isEmpty) {
        rows.add(const _EmptyLabel('NADA ARDE CON ESE NOMBRE'));
      } else {
        addRows(r);
      }
    } else if (filter == 'amigos') {
      final r = _obRows('amigos', '', app.tpPrivacy);
      addSection('TRIBUS DE TUS AMIGOS');
      if (r.isEmpty) {
        rows.add(const _EmptyLabel('NINGUNA TODAVÍA'));
      } else {
        addRows(r);
      }
    } else if (filter == 'abiertas') {
      final r = _obRows('abiertas', '', app.tpPrivacy);
      addSection('COMO TÚ ARDES');
      addRows(r.take(3).toList());
      if (r.length > 3) {
        addSection('MÁS TRIBUS ABIERTAS');
        addRows(r.sublist(3, r.length.clamp(3, 8)));
      }
    } else {
      final r = _obRows('todas', '', app.tpPrivacy);
      addSection('EL MUNDO ENTERO');
      addRows(r.take(8).toList());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 104),
      children: rows,
    );
  }

  Widget _tribeRow(AppState app, _RowData x, int k) {
    final t = x.t;
    final memb = 10 - (x.i % 3);
    final libres = 10 - memb;
    final lit = clampN((t.fire / 588 * 5).round(), 1, 5);
    final hot = lit == 5;
    return Padding(
      // .ob-row v37.11: min-height 64 · padding 9 11 · gap 11 · margin 9
      padding: const EdgeInsets.only(bottom: 9),
      child: _RowIn(
        delay: Duration(milliseconds: 36 * (k.clamp(0, 6))),
        child: Pressable(
          onTap: () {
            if (x.type == 'publica') {
              app.obJoinDo();
              // obJoinDo del canon: el asiento es el que QUEDA (i%3)
              app.obCerSub =
                  'EL ${math.min(10 - (x.i % 3) + 1, 10)}º ASIENTO ES TUYO · MAÑANA HAY LEÑA';
              app.notify();
            } else {
              app.obGoScr(ObScr.code); // CON CÓDIGO — se pide al jefe
            }
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              // VERDAD CSS→FLUTTER: el fondo translúcido dejaba asomar la
              // sombra hot de Flutter POR DENTRO (CSS jamás la enseña) —
              // se pre-mezcla opaco sobre el fondo de la senda (#0C0B09)
              gradient: const LinearGradient(
                  begin: Alignment(-.3, -1), end: Alignment(.4, 1),
                  colors: [Color(0xFF1C1915), Color(0xFF14110E)]),
              border: Border.all(
                  color: hot
                      ? FColors.emberAt(0.35).withValues(alpha: .34)
                      : FColors.emberAt(0.16).withValues(alpha: .16)),
            ),
            foregroundDecoration: hot
                ? BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(13)),
                    gradient: RadialGradient(
                      center: Alignment(0, 0),
                      radius: 1.1,
                      colors: [FColors.flameAt(0.05), Colors.transparent],
                      stops: [.35, 1],
                    ),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // el escudo con su rescoldo
                SizedBox(
                  width: 40,
                  height: 44,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Positioned(
                        bottom: 0,
                        child: CustomPaint(
                            size: const Size(34, 10),
                            painter: _CrestEmberGlow()),
                      ),
                      Center(
                          child: crestSvg(t.crest, s: 34, shape: 'clasico')),
                    ],
                  ),
                ),
                const SizedBox(width: 11),
                // nombre + PLAZAS/ARDE
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(t.nm,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontFamily: F.fontUi,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .8,
                                    color: _kCream)),
                          ),
                          if (x.fr > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color:
                                    FColors.emberAt(0.1).withValues(alpha: .10),
                                border: Border.all(
                                    color: FColors.emberAt(0.26)
                                        .withValues(alpha: .26)),
                              ),
                              child: Text(
                                  '★ ${x.fr} ${x.fr == 1 ? 'AMIGO' : 'AMIGOS'}',
                                  style: const TextStyle(
                                      fontFamily: F.fontUi,
                                      fontSize: 6.6,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1,
                                      height: 1,
                                      color: _kAmber)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _plz('PLAZAS:', '$libres', libres > 0),
                          const SizedBox(width: 13),
                          _arde('ARDE:', '${t.fire}', hot),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 11),
                // tipo (chip) + botón — .rgt anclado al canto
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: x.type == 'publica'
                            ? FColors.emberAt(0.08).withValues(alpha: .08)
                            : const Color(0x0EFFF4D9).withValues(alpha: .055),
                        border: Border.all(
                            color: x.type == 'publica'
                                ? FColors.goldAt(0.3).withValues(alpha: .3)
                                : const Color(0x42FFF4D9).withValues(alpha: .26)),
                      ),
                      child: Text(x.type == 'publica' ? 'PÚBLICA' : 'PRIVADA',
                          style: TextStyle(
                              fontFamily: F.fontUi,
                              fontSize: 6.6,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              height: 1,
                              color: x.type == 'publica'
                                  ? _kGold
                                  : _kTextMid)),
                    ),
                    const SizedBox(height: 6),
                    _joinBtn(x.type == 'publica'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _plz(String label, String n, bool lib) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label,
            style: const TextStyle(
                fontFamily: F.fontUi,
                fontSize: 6.6,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
                color: Color(0xFFB3A98F))),
        const SizedBox(width: 3),
        Text(n,
            style: TextStyle(
                fontFamily: F.fontDisplay,
                fontSize: 11,
                letterSpacing: .6,
                height: 1,
                color: lib
                    ? FColors.gold
                    : const Color(0xFF9A9184),
                shadows: lib
                    ? [
                        Shadow(color: FColors.emberAt(0.42), blurRadius: 8)
                      ]
                    : null)),
      ],
    );
  }

  Widget _arde(String label, String n, bool hot) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label,
            style: const TextStyle(
                fontFamily: F.fontUi,
                fontSize: 6.6,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
                color: Color(0xFFB3A98F))),
        const SizedBox(width: 3),
        Text(n,
            style: TextStyle(
                fontFamily: F.fontDisplay,
                fontSize: 11,
                letterSpacing: .6,
                height: 1,
                color: hot ? const Color(0xFFFFD97A) : const Color(0xFFFFC46B),
                shadows: hot
                    ? [
                        Shadow(color: FColors.emberAt(0.55), blurRadius: 8)
                      ]
                    : null)),
      ],
    );
  }

  Widget _joinBtn(bool go) {
    return Container(
      // .ob-row .rgt .join (v37.13): padding 9 13 · radius 9 · el metal
      // quieto pre-mezclado opaco (la sombra blur:0 ya no sanga por dentro)
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(9),
        gradient: go
            ? const LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                stops: [0, .55, 1],
                colors: [FColors.gold, Color(0xFFF2A93C), Color(0xFFD98A24)])
            : const LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xFF241D13), Color(0xFF17130E)]),
        border: Border.all(
            color: go
                ? const Color(0x8C7A4A0A).withValues(alpha: .55)
                : FColors.goldAt(0.4).withValues(alpha: .4)),
        boxShadow: go
            ? [
                BoxShadow(
                    color: Color(0x42FF9628),
                    blurRadius: 15, offset: Offset(0, 5)),
                BoxShadow(
                    color: FColors.mist(0.5), blurRadius: 0, offset: Offset(0, 1)),
              ]
            : null,
      ),
      child: Stack(
        children: [
          // inset 0 1px 0 rgba(255,233,184,.1) — dentro, no detrás
          Positioned(
            top: 0,
            left: 2,
            right: 2,
            child: IgnorePointer(
              child: Container(
                  height: 1, color: const Color(0x1AFFE9B8)),
            ),
          ),
          Text(go ? 'UNIRME' : 'CON CÓDIGO',
              style: TextStyle(
                  fontFamily: F.fontData,
                  fontSize: 8.6,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  height: 1,
                  color: go ? const Color(0xFF2B1400) : FColors.gold)),
        ],
      ),
    );
  }
}

/// la entrada de cada fila (obIn con delay --i).
class _RowIn extends StatefulWidget {
  final Duration delay;
  final Widget child;
  const _RowIn({required this.delay, required this.child});
  @override
  State<_RowIn> createState() => _RowInState();
}

class _RowInState extends State<_RowIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _shown = false;
  /// v14.50 · el retraso del hallazgo, EN CASA (Timer cancelable).
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400));
    _t = Timer(widget.delay, () {
      if (mounted) {
        setState(() => _shown = true);
        _c.forward();
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shown) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: _c.value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - _c.value)),
          child: widget.child,
        ),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  final int dir; // 1 izquierda→derecha · -1 invertida
  const _Hairline({required this.dir});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-dir.toDouble(), 0),
          end: Alignment(dir.toDouble(), 0),
          colors: [
            Colors.transparent,
            FColors.emberAt(0.14),
            Colors.transparent
          ],
        ),
      ),
    );
  }
}

class _EmptyLabel extends StatelessWidget {
  final String text;
  const _EmptyLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
      child: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontFamily: F.fontUi,
              fontSize: 7.6,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
              height: 1.8,
              color: _kTextMid)),
    );
  }
}

/// el rescoldo bajo el escudo (ob-row .cr::before).
class _CrestEmberGlow extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2)
      ..shader = ui.Gradient.radial(
          Offset(size.width / 2, size.height / 2),
          size.width / 2,
          [FColors.flameAt(0.26), FColors.flameAt(0.07), Colors.transparent],          const [0, .55, .75]);
    canvas.drawOval(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _CrestEmberGlow old) => false;
}
