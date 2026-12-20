// ═══ A4 · EL MUNDO — todas las tribus, TODAS contra TODAS.
//     Puerto 1:1 de renderWorld/pdHTML/tcZoneHTML/tcWRingSVG del canon
//     (FUEGO-v37.19 líneas 12178-12424).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/svgs.dart';
import '../../core/tokens.dart';
import '../../data/canon_state.dart';
import 'crest.dart';
import 'tribu_kit.dart';
import '../../../theme/fuego_tokens.dart';

class WorldSection extends StatelessWidget {
  final AppState app;
  final TribuLocal local;
  final Key? youRowKey;
  final void Function(int worldIdx) onClan;
  const WorldSection({super.key, required this.app, required this.local, this.youRowKey, required this.onClan});

  /// v15.15.1 · EL MUNDO REAL (SQL v6.1): si la BD trae tribus de
  /// verdad (fn_tribe_world), ESTA lista manda; si no, el canon de
  /// siempre (WORLD). Se resuelve UNA vez por build — barato.
  List<WorldTribe> get tribes {
    final real = app.mundoReal;
    if (real == null || real.isEmpty) return WORLD;
    const motifs = [
      'rayo', 'volcan', 'faro', 'sol', 'brasa', 'cometa', 'marea',
      'eco', 'luna', 'chispa', 'corona', 'espada', 'montana',
      'viento', 'gota', 'trueno', 'estrella', 'ancla', 'hoja',
      'llave', 'torre', 'alba', 'ceniza',
    ];
    return [
      for (final r in real)
        WorldTribe(
          '${r['name'] ?? '—'}',
          (r['fire'] is num ? (r['fire'] as num).toInt() : 0),
          0, // prev: el canon no lo lleva a la BD aún — delta 0.
          _motifOf(r, motifs),
          '${r['lider'] ?? '—'}',
          you: r['you'] == true,
        ),
    ];
  }

  /// Motif del crest: si la BD lo trae y es del canon, ese; si no,
  /// uno ESTABLE derivado del nombre (la misma tribu siempre el
  /// mismo escudo — determinista, sin sorpresas).
  static String _motifOf(Map<String, dynamic> r, List<String> motifs) {
    final c = r['crest'];
    if (c is Map) {
      final m = '${c['motif'] ?? ''}';
      if (motifs.contains(m)) return m;
    }
    final nm = '${r['name'] ?? ''}';
    var h = 0;
    for (final ch in nm.codeUnits) {
      h = (h * 31 + ch) & 0x7fffffff;
    }
    return motifs[h % motifs.length];
  }

  int _fireOf(WorldTribe t) => t.you ? app.warYou : (t.war ? app.warRiv : t.fire);

  /// victorias del mundo (canon: WORLD[0..2].wins = 7/4/2; el resto 0)
  int worldWins(int i) => i == 0 ? 7 : (i == 1 ? 4 : (i == 2 ? 2 : 0));
  int _dlt(WorldTribe t) => _fireOf(t) - (t.prev != 0 ? t.prev : _fireOf(t));

  @override
  Widget build(BuildContext context) {
    final max = _fireOf(tribes[0]).toDouble();
    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // la cabecera — el número y el verbo
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(right: 8, top: 2),
              decoration: BoxDecoration(shape: BoxShape.circle, color: F.amber, boxShadow: [BoxShadow(color: FColors.emberAt(0.9), blurRadius: 8)]),
            ),
            Tx('EL MUNDO', family: F.fontDisplay, size: 19, weight: FontWeight.w400, ls: 2.2, color: F.cream),
            const Spacer(),
            Tx('${tribes.length} TRIBUS ARDEN', size: 7.6, weight: FontWeight.w900, ls: 1.8, color: F.amber),
          ]),
        ),
        _podium(),
        _zoneOro(),
        // las filas — la ceniza abre al final del camino (margin-top 6)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (app.tcWorldMode == 'aros')
              ..._arosRows(max)
            else
              ..._listRows(max),
          ]),
        ),
      ]),
    );
  }

  // — el podio del mundo: tamaños = verdad —
  Widget _podium() {
    Widget pd(WorldTribe t, int rk, double cs) {
      final wi = tribes.indexOf(t);
      final wins = t.you ? app.tbWins : worldWins(wi);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final i = tcYouIdx(tribes);
          if (t.you) {
            app.openTribuSheet(TribuSheet.tp);
          } else {
            onClan(tribes.indexOf(t) >= 0 ? tribes.indexOf(t) : i);
          }
        },
        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          if (rk == 1)
            SizedBox(
              width: 23,
              height: 15.5,
              child: svg(svgCrownNew),
            ),
          const SizedBox(height: 2),
          SizedBox(height: cs * 1.15 + 2, child: Crest(t.crest, cs, shape: _shapeOf(t), verified: wins >= 3)),
          const SizedBox(height: 5),
          Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Tx(t.nm,
                  size: rk == 1 ? 8.6 : 7,
                  weight: FontWeight.w900,
                  ls: rk == 1 ? .9 : .6,
                  color: rk == 1 ? TC.ffe9b8 : F.textMid,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  height: 1.25,
                  shadows: rk == 1 ? [Shadow(color: FColors.goldAt(0.45), blurRadius: 10)] : const []),
            ),
            if (wins >= 3) ...[const SizedBox(width: 4), const Seal(s: 10)],
          ]),
          const SizedBox(height: 2),
          Tx('${_fireOf(t)}',
              family: F.fontNum,
              size: 14,
              weight: FontWeight.w400,
              ls: .5,
              color: rk == 1 ? F.cream : (rk == 2 ? const Color(0xFFD9DEE8) : const Color(0xFFE0A468)),
              shadows: rk == 1
                  ? [Shadow(color: FColors.goldAt(0.65), blurRadius: 14), Shadow(color: FColors.emberAt(0.35), blurRadius: 30)]
                  : (rk == 2 ? const [Shadow(color: Color(0x47C8D2E1), blurRadius: 10)] : const [])),
          const SizedBox(height: 4),
          Container(
            height: rk == 1 ? 52.0 : (rk == 2 ? 36.0 : 26.0),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
              gradient: rk == 1
                  ? LinearGradient(colors: [FColors.goldAt(0.22), FColors.emberAt(0.05)])
                  : (rk == 2
                      ? const LinearGradient(colors: [Color(0x24C9CDD6), Color(0x08C9CDD6)])
                      : const LinearGradient(colors: [Color(0x24D08A4E), Color(0x08D08A4E)])),
              border: Border(
                top: BorderSide(color: rk == 1 ? FColors.goldAt(0.5) : (rk == 2 ? const Color(0x57C9CDD6) : const Color(0x57D08A4E))),
                left: BorderSide(color: rk == 1 ? FColors.goldAt(0.5) : (rk == 2 ? const Color(0x57C9CDD6) : const Color(0x57D08A4E))),
                right: BorderSide(color: rk == 1 ? FColors.goldAt(0.5) : (rk == 2 ? const Color(0x57C9CDD6) : const Color(0x57D08A4E))),
              ),
            ),
            child: Center(
              child: Tx('$rk',
                  family: F.fontNum,
                  size: 12,
                  weight: FontWeight.w400,
                  ls: .5,
                  color: rk == 1 ? const Color(0xD9FFE9B8) : const Color(0x80FFF4D9),
                  shadows: rk == 1 ? [Shadow(color: FColors.goldAt(0.6), blurRadius: 10)] : const []),
            ),
          ),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(flex: 25, child: pd(tribes[1], 2, 31)),
        Expanded(flex: 29, child: pd(tribes[0], 1, 40)),
        Expanded(flex: 25, child: pd(tribes[2], 3, 27)),
      ]),
    );
  }

  // — la frontera del oro —
  Widget _zoneOro() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      height: 20,
      child: Row(children: [
        Expanded(child: Hairline(colors: [Colors.transparent, FColors.goldAt(0.5)], stops: [0, 1])),        Container(
          margin: const EdgeInsets.symmetric(horizontal: 7),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: FColors.goldAt(0.14),
            border: Border.all(color: FColors.goldAt(0.42)),
            boxShadow: [BoxShadow(color: FColors.goldAt(0.32), blurRadius: 12)],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 8, height: 9.2, child: svg(svgCoin)),
            const SizedBox(width: 4),
            Tx('EL ORO', size: 6.6, weight: FontWeight.w900, ls: 1.5, color: TC.ffe9b8, shadows: [Shadow(color: FColors.goldAt(0.5), blurRadius: 8)]),
          ]),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Tx('EL LUNES · CADA MIEMBRO GANA +10 · +7 · +5', size: 6.6, weight: FontWeight.w800, ls: 1.2, color: F.textDim),
          ),
        ),
        Expanded(child: Hairline(colors: [FColors.goldAt(0.5), Colors.transparent], stops: [0, 1])),      ]),
    );
  }

  Widget _zoneCeniza() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      height: 20,
      child: Row(children: [
        const Expanded(child: Hairline(colors: [Colors.transparent, Color(0x73FF5A3C)], stops: [0, 1])),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 7),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: const Color(0x1AFF5A3C),
            border: Border.all(color: const Color(0x61FF5A3C)),
          ),
          child: Tx('ZONA DE CENIZA', size: 6.6, weight: FontWeight.w900, ls: 1.5, color: const Color(0xFFFF8A72)),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Tx('ARDE Y SALES DE ELLA', size: 6.6, weight: FontWeight.w800, ls: 1.2, color: const Color(0xB3FF8A78)),
          ),
        ),
        const Expanded(child: Hairline(colors: [Color(0x73FF5A3C), Colors.transparent], stops: [0, 1])),
      ]),
    );
  }

  String _shapeOf(WorldTribe t) {
    // WSH del canon — el mundo de la demo jamás viste el rombo
    const wsh = ['torre', 'redondo', 'estela', 'espanol', 'punta', 'suizo', 'hexagono', 'clasico', 'cuspula', 'cuspula', 'banderin', 'iberico', 'redondo', 'hexagono', 'torre', 'estela', 'suizo', 'cuspula', 'clasico', 'punta', 'espanol', 'banderin', 'iberico', 'espanol'];
    if (t.you) return local.shape;
    return wsh[tribes.indexOf(t) % wsh.length];
  }

  List<Widget> _listRows(double max) {
    final cenI = tribes.length - 6;
    final out = <Widget>[];
    for (int i = 3; i < tribes.length; i++) {
      final t = tribes[i];
      final idx = i - 3;
      if (idx == cenI) out.add(_zoneCeniza());
      final ash = idx >= cenI;
      out.add(_listRow(t, i, max, ash));
    }
    return out;
  }

  Widget _ghost(bool you, bool ash, Widget child) {
    if (you) {
      return Opacity(
        opacity: .62,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .82, 0, 0, 0, 0, //
            0, .82, 0, 0, 0,
            0, 0, .82, 0, 0,
            0, 0, 0, 1, 0,
          ]),
          child: child,
        ),
      );
    }
    if (ash) {
      return Opacity(
        opacity: .6,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .5, 0, 0, 0, 0, //
            0, .5, 0, 0, 0,
            0, 0, .5, 0, 0,
            0, 0, 0, .78, 0,
          ]),
          child: child,
        ),
      );
    }
    return child;
  }

  Widget _listRow(WorldTribe t, int widx, double max, bool ash) {
    final you = t.you;
    final fire = _fireOf(t);
    final d = _dlt(t);
    final pct = (fire / max * 100).clamp(0.0, 100.0);
    final wi = tribes.indexOf(t);
    final wins = t.you ? app.tbWins : worldWins(wi);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => you ? app.openTribuSheet(TribuSheet.tp) : onClan(widx),
      child: _ghost(
        you,
        ash,
        Container(
          key: you ? youRowKey : null,
          height: 47, // canon .tc-row: 47 también para TÚ (con margin 1)
          margin: you ? const EdgeInsets.symmetric(vertical: 1) : EdgeInsets.zero,
          padding: const EdgeInsets.only(left: 9, right: 6),
          decoration: BoxDecoration(
            borderRadius: you ? BorderRadius.circular(8) : null,
            gradient: you
                ? LinearGradient(colors: [FColors.emberAt(0.07), FColors.emberAt(0.01), Colors.transparent], stops: [0, .75, 1])
                : null,
            border: you ? null : Border(bottom: BorderSide(color: FColors.emberAt(0.08))),
          ),
          child: Row(children: [
            SizedBox(
              width: 20,
              child: Tx('${widx + 1}', family: F.fontNum, size: 11, weight: FontWeight.w400, ls: .3, color: you ? F.gold : F.textDim),
            ),
            SizedBox(width: 22, child: Center(child: Crest(t.crest, 22, shape: _shapeOf(t), verified: wins >= 3))),
            const SizedBox(width: 9),
            SizedBox(
              width: 116,
              child: Row(children: [
                Flexible(
                  child: Tx(t.nm, size: 9.5, weight: FontWeight.w700, ls: .2, color: you ? F.cream : F.textMid),
                ),
                if (wins >= 3) ...[const SizedBox(width: 4), const Seal(s: 10)],
                if (t.war)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: const Color(0x21FF5A3C),
                      border: Border.all(color: const Color(0x52FF5A3C)),
                    ),
                    child: Tx('GUERRA', size: 6, weight: FontWeight.w900, ls: 1, color: TC.hotRed),
                  ),
              ]),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: SizedBox(
                height: 7,
                child: CustomPaint(painter: _BarPainter(pct / 100, you, ash)),
              ),
            ),
            const SizedBox(width: 9),
            SizedBox(
              width: 44,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Tx('$fire',
                    family: F.fontNum,
                    size: 13,
                    weight: FontWeight.w400,
                    ls: .3,
                    color: you ? TC.ffe9b8 : (ash ? F.textDim : F.textHi),
                    shadows: you ? [Shadow(color: FColors.emberAt(0.35), blurRadius: 10)] : const []),
                const SizedBox(height: 1.5),
                _dltText(d, 8),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _dltText(int d, double size) {
    if (d > 0) {
      return Tx('▲$d', family: F.fontNum, size: size, weight: FontWeight.w400, ls: .1, color: F.gold, shadows: [Shadow(color: FColors.goldAt(0.35), blurRadius: 8)]);
    }
    if (d < 0) {
      return Tx('▼${-d}', family: F.fontNum, size: size, weight: FontWeight.w400, ls: .1, color: TC.hotRed);
    }
    return Tx('=', family: F.fontNum, size: size, weight: FontWeight.w400, ls: .1, color: F.textLow);
  }

  List<Widget> _arosRows(double max) {
    final cenI = tribes.length - 6;
    final out = <Widget>[];
    for (int i = 3; i < tribes.length; i++) {
      final t = tribes[i];
      final idx = i - 3;
      if (idx == cenI) out.add(_zoneCeniza());
      out.add(_arosRow(t, i, max, idx >= cenI));
    }
    return out;
  }

  Widget _arosRow(WorldTribe t, int widx, double max, bool ash) {
    final you = t.you;
    final fire = _fireOf(t);
    final d = _dlt(t);
    final pct = (fire / max).clamp(0.0, 1.0);
    final wi = tribes.indexOf(t);
    final wins = t.you ? app.tbWins : worldWins(wi);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => you ? app.openTribuSheet(TribuSheet.tp) : onClan(widx),
      child: _ghost(
        you,
        ash,
        Container(
          key: you ? youRowKey : null,
          height: 56, // canon .tc-wrow: 56 (sin fondo ni para TÚ — solo .tc-row.you lo lleva)
          padding: const EdgeInsets.only(left: 4, right: 6),
          child: Row(children: [
            SizedBox(
              width: 20,
              child: Tx('${widx + 1}', family: F.fontNum, size: 12, weight: FontWeight.w400, ls: .3, color: you ? F.gold : (widx < 3 ? F.gold : F.textDim)),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 54,
              height: 54,
              child: Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RingPainter(
                      pct,
                      you ? FColors.flame : const Color(0xFFB07E2E),
                      you ? FColors.flameAt(0.3) : FColors.emberAt(0.14),
                    ),
                  ),
                ),
                Center(child: Crest(t.crest, 26, shape: _shapeOf(t), verified: wins >= 3)),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Row(children: [
                Flexible(child: Tx(t.nm, size: 9.5, weight: FontWeight.w700, ls: .2, color: you ? F.cream : F.textMid)),
                if (wins >= 3) ...[const SizedBox(width: 4), const Seal(s: 10)],
                if (t.war)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: const Color(0x21FF5A3C),
                      border: Border.all(color: const Color(0x52FF5A3C)),
                    ),
                    child: Tx('GUERRA', size: 6, weight: FontWeight.w900, ls: 1, color: TC.hotRed),
                  ),
              ]),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 52,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Tx('$fire',
                    family: F.fontNum,
                    size: 22,
                    weight: FontWeight.w400,
                    ls: .3,
                    color: you
                        ? F.gold
                        : (widx == 3
                            ? F.gold
                            : (widx == 4
                                ? const Color(0xFFD9DEE8)
                                : (widx == 5 ? const Color(0xFFE0A468) : (ash ? F.textDim : F.textHi)))),
                    shadows: widx == 3 ? [Shadow(color: FColors.goldAt(0.5), blurRadius: 14)] : const []),
                const SizedBox(height: 1.5),
                _dltText(d, 8),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// EL RIEL DE BRASAS — pista con cuentakilómetros y cabeza encendida.
class _BarPainter extends CustomPainter {
  final double pct;
  final bool you, ash;
  _BarPainter(this.pct, this.you, this.ash);

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4));
    canvas.drawRRect(r, Paint()..color = FColors.mist(0.05));
    // los cuentakilómetros: un tick cada 10%
    final tick = Paint()..color = FColors.mist(0.14)..strokeWidth = 1;
    for (int i = 1; i < 10; i++) {
      final x = size.width * i / 10;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), tick);
    }
    final w = size.width * pct;
    if (w <= 0) return;
    final fill = Rect.fromLTWH(0, 0, w, size.height);
    final colors = you
        ? const [Color(0xFF6B3208), Color(0xFFE0811F), FColors.ember]
        : (ash ? const [Color(0xFF262019), Color(0xFF4A423A)] : const [Color(0xFF331807), Color(0xFF8A5A1E), Color(0xFFC98F33), Color(0xFFE8A93E)]);
    canvas.drawRRect(RRect.fromRectAndCorners(fill, topLeft: const Radius.circular(4), bottomLeft: const Radius.circular(4)),
        Paint()..shader = LinearGradient(colors: colors, stops: colors.length == 4 ? const [0, .55, .88, 1] : (colors.length == 3 ? const [0, .55, 1] : const [0, 1])).createShader(fill));
    // la CABEZA ARDE
    final head = Offset(w.clamp(2.5, size.width - 2.5), size.height / 2);
    final headC = you ? F.cream : const Color(0xFFFFE3A6);
    final glow = ash ? 6.0 : 9.0;
    canvas.drawCircle(
      head,
      5,
      Paint()
        ..shader = RadialGradient(colors: [
          headC,
          headC.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: head, radius: glow)),
    );
    canvas.drawCircle(head, 2.5, Paint()..color = headC);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.pct != pct || old.you != you || old.ash != ash;
}

/// EL ARO DE PROGRESO (tcWRingSVG): stroke 3.4 · cap .90 · chispa.
class _RingPainter extends CustomPainter {
  final double pct;
  final Color col, dim;
  _RingPainter(this.pct, this.col, this.dim);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3.4 / 2 - 1;
    canvas.drawCircle(c, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..color = dim);
    final p = pct.clamp(0.0, 1.0);
    final cap = math.min(p, .90);
    if (cap > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius),
        -math.pi / 2,
        2 * math.pi * cap,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round
          ..color = col,
      );
    }
    if (p > .04) {
      final a = -math.pi / 2 + 2 * math.pi * math.min(p, .999);
      final sp = Offset(c.dx + (radius - .9) * math.cos(a), c.dy + (radius - .9) * math.sin(a));
      final g = Paint()
        ..shader = RadialGradient(colors: [F.cream, const Color(0x00FFF3D9)]).createShader(Rect.fromCircle(center: sp, radius: 5));
      canvas.drawCircle(sp, 5, g);
      canvas.drawCircle(sp, 2.1, Paint()..color = F.cream);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.pct != pct || old.col != col;
}
