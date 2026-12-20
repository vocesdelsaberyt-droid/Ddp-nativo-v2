// ═══ LA HERRERÍA (openForge + buildForgeGrids) — sólo el creador
//     forja el escudo: LA FORMA · EL SÍMBOLO · EL COLOR DEL CAMPO ·
//     EL CAMPO · EL FILO · EL TIMBRE · TU FONDO. Todo se re-forja al
//     instante y la tribu entera se re-viste.
import 'package:flutter/material.dart';

import '../../app_state.dart';
import '../../core/tokens.dart';
import 'crest.dart';
import 'tribu_kit.dart';
import 'tribu_sheets2.dart' show SheetUp, SheetXKind;
import '../../../theme/fuego_tokens.dart';

class ForgeSheet extends StatelessWidget {
  final AppState app;
  final TribuLocal local;
  const ForgeSheet({super.key, required this.app, required this.local});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final locked = local.crestLocked(now);
    final cd = local.crestCdLeft(now);
    // v1.5 · cierra sellando la re-forja (lo sucio queda cementado)
    void forgeClose() {
      local.set(() {
        if (local.fdirty) {
          local.crestAt = DateTime.now().millisecondsSinceEpoch;
          local.fdirty = false;
        }
      });
      app.closeTribuSheet();
    }

    return SheetUp(
      onClose: forgeClose,
      onX: forgeClose,
      x: SheetXKind.faint, // canon .tc-fg-x: top 7 · right 10
      xTop: 9,
      xRight: 10,
      maxH: .92,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      deco: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        gradient: const LinearGradient(colors: [Color(0xFD181410), Color(0xFD0F0B09)]),
        border: Border(top: BorderSide(color: FColors.goldAt(0.34))),
        boxShadow: [BoxShadow(color: FColors.scrim(0.7), blurRadius: 60, offset: Offset(0, -22))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // (el kicker tc-fg-k murió en el canon: display:none — la hoja
        // nace limpia; el × y el borde viven en la LOSA desde v1.5: aquí
        // su caja caía 18px FUERA del Stack de 8px — fantasma para el dedo)
        const SizedBox(height: 8),
        Center(child: Tx('LA HERRERÍA', family: F.fontDisplay, size: 22, weight: FontWeight.w400, ls: 2, color: F.cream)),
        // .tc-fg-cement — BUG DEL CANON replicado 1:1: su CSS (display:flex)
        // PISA el atributo hidden → la caja punteada roja SIEMPRE se ve,
        // VACÍA cuando el escudo no está cementado (341×16 en el teléfono)
        Container(
          margin: const EdgeInsets.fromLTRB(2, 7, 2, 0),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          constraints: const BoxConstraints(minHeight: 16),
          decoration: _CementDashDeco(
            border: const Color(0x61FF5A3C), // 1px dashed rgba(255,90,60,.38)
            fill: const Color(0x0FFF5A3C),
          ),
          child: locked
              ? Center(
                  child: Tx.rich('EL ESCUDO ESTÁ CEMENTADO · NACE DE NUEVO EN ', [TextSpan(text: _fmtCd(cd), style: const TextStyle(color: Color(0xFFFFB4A4)))],
                      size: 6.6, weight: FontWeight.w900, ls: 1.4, color: const Color(0xFFFF8A75)),
                )
              : null,
        ),
        _h('LA FORMA'),
        _grid(
          keys: kShieldShapes.keys.cast<String?>().toList(),
          isOn: (k) => k == local.shape,
          label: (k) => kShieldShapes[k]!.nm,
          crest: (k) => Crest(local.motif, 34, shape: k ?? 'clasico', tint: local.tint, img: local.img, div: local.div),
          onPick: (k) => _pick(() => local.shape = k ?? 'clasico'),
        ),
        _h('EL SÍMBOLO'),
        _grid(
          keys: kCrestLib.keys.cast<String?>().toList(),
          isOn: (k) => k == local.motif,
          label: (k) => kCrestNames[k] ?? (k ?? '').toUpperCase(),
          crest: (k) => Crest(k ?? 'rayo', 34, shape: local.shape, tint: local.tint, img: local.img, div: local.div),
          onPick: (k) => _pick(() => local.motif = k ?? 'rayo'),
        ),
        _h('EL COLOR DEL CAMPO'),
        _grid(
          keys: <String?>[null, ...kShieldTints.keys],
          isOn: (k) => k == local.tint || (k == null && local.tint == null),
          label: (k) => k == null ? 'EL DE LA CASA' : kShieldTints[k]!.nm,
          crest: (k) => Crest(local.motif, 26, shape: local.shape, tint: k, img: local.img, div: local.div),
          onPick: (k) => _pick(() => local.tint = k),
        ),
        _h('EL CAMPO — LA PARTICIÓN HERÁLDICA'),
        _grid(
          keys: kShieldFields.keys.cast<String?>().toList(),
          isOn: (k) => k == local.div || (k == 'liso' && local.div == null),
          label: (k) => kShieldFields[k]!.nm,
          crest: (k) => Crest(local.motif, 26, shape: local.shape, tint: local.tint, img: local.img, div: k == 'liso' ? null : k),
          onPick: (k) => _pick(() => local.div = k == 'liso' ? null : k),
        ),
        _h('EL FILO — EL METAL DEL BORDE'),
        _grid(
          keys: kShieldEdges.keys.cast<String?>().toList(),
          isOn: (k) => k == local.filo || (k == 'casa' && local.filo == null),
          label: (k) => kShieldEdges[k]!.nm,
          crest: (k) => Crest(local.motif, 26, shape: local.shape, tint: local.tint, img: local.img, div: local.div, filo: k == 'casa' ? null : k, timbre: local.timbre),
          onPick: (k) => _pick(() => local.filo = k == 'casa' ? null : k),
        ),
        _h('EL TIMBRE — LO QUE LO CORONA'),
        _grid(
          keys: kShieldCrests.keys.cast<String?>().toList(),
          isOn: (k) => k == local.timbre || (k == 'nada' && local.timbre == null),
          label: (k) => kShieldCrests[k]!.nm,
          crest: (k) => Crest(local.motif, 26, shape: local.shape, tint: local.tint, img: local.img, div: local.div, filo: local.filo, timbre: k == 'nada' ? null : k),
          onPick: (k) => _pick(() => local.timbre = k == 'nada' ? null : k),
        ),
        _h('TU FONDO — UNA IMAGEN PROPIA'),
        Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => app.tcToast('EN LA APP REAL · ELIGE TU IMAGEN'),
                child: Container(
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    color: FColors.emberAt(0.06), // v4.8 · 8 dígitos
                    border: Border.all(color: FColors.emberAt(0.5)),
                  ),
                  child: Center(child: Tx('ELEGIR IMAGEN', size: 8.5, weight: FontWeight.w800, ls: 1.4, color: F.gold)),
                ),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: GestureDetector(
                onTap: () => local.set(() => local.img = null),
                child: Opacity(
                  opacity: local.img != null ? 1 : .5,
                  child: Container(
                    height: 34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: const Color(0x14FF5A3C),
                      border: Border.all(color: const Color(0x73FF5A3C)),
                    ),
                    child: Center(child: const Tx('QUITAR EL FONDO', size: 8.5, weight: FontWeight.w800, ls: 1.4, color: Color(0xFFFF8A72))),
                  ),
                ),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Center(
            child: Tx(
              'TODO SE RE-FORJA AL INSTANTE Y LA TRIBU ENTERA SE RE-VISTE · CON 3 VICTORIAS, EL SELLO DE VERIFICADO · LA IMAGEN VIVE EN ESTE DISPOSITIVO — EN LA APP REAL, AL SERVIDOR DE LA TRIBU',
              size: 6.5,
              weight: FontWeight.w800,
              ls: 1.3,
              color: F.textDim,
              height: 1.7,
              maxLines: 4,
              overflow: TextOverflow.visible,
            ),
          ),
        ),
      ]),
    );
  }

  void _pick(void Function() f) {
    local.set(() {
      f();
      local.fdirty = true;
    });
  }

  Widget _h(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 11, 2, 0),
      child: Row(children: [
        Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.28), Colors.transparent])),        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Tx(label, size: 6.6, weight: FontWeight.w900, ls: 1.8, color: F.textLow),
        ),
        Expanded(child: Hairline(colors: [Colors.transparent, FColors.emberAt(0.28), Colors.transparent])),      ]),
    );
  }

  Widget _grid({
    required List<String?> keys,
    required bool Function(String? k) isOn,
    required String Function(String? k) label,
    required Widget Function(String? k) crest,
    required void Function(String? k) onPick,
  }) {
    final all = keys;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 7,
          crossAxisSpacing: 7,
          childAspectRatio: .96,
        ),
        itemCount: all.length,
        itemBuilder: (context, i) {
          final k = all[i];
          final on = isOn(k);
          return GestureDetector(
            onTap: () => onPick(k),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: on ? FColors.goldAt(0.1) : const Color(0x0AFFF4D9),
                border: Border.all(color: on ? FColors.goldAt(0.75) : FColors.emberAt(0.16)),
                boxShadow: on
                    ? [
                        BoxShadow(color: FColors.emberAt(0.22), blurRadius: 16),
                        BoxShadow(color: Color(0x26FFE9B8), blurRadius: 0, offset: Offset(0, 1)),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(height: 40, child: FittedBox(fit: BoxFit.scaleDown, child: crest(k))),
                const SizedBox(height: 3),
                Tx(label(k),
                    size: 5.8,
                    weight: FontWeight.w900,
                    ls: 1.1,
                    color: on ? F.gold : F.textLow,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// el cemento del forge: caja punteada roja 1:1 (dash 3.2/3.2, radius 9)
class _CementDashDeco extends Decoration {
  final Color border;
  final Color fill;
  const _CementDashDeco({required this.border, required this.fill});
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _CementDashPainter(border, fill);
}

class _CementDashPainter extends BoxPainter {
  final Color border;
  final Color fill;
  _CementDashPainter(this.border, this.fill);
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final rr = RRect.fromRectAndRadius(offset & size, const Radius.circular(9));
    canvas.drawRRect(rr, Paint()..color = fill);
    final p = Paint()
      ..color = border
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(rr);
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      bool on = true;
      const dash = 3.2, gap = 3.2;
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

/// fmtCd2 del canon: «4D 02H» / «06H 01M» (jamás °D ni superíndices)
String _fmtCd(int ms) {
  final s = ms ~/ 1000;
  final d = s ~/ 86400, h = (s % 86400) ~/ 3600, m = (s % 3600) ~/ 60;
  String two(int n) => n.toString().padLeft(2, '0');
  return d > 0 ? '${d}D ${two(h)}H' : '${two(h)}H ${two(m)}M';
}

/// El andamio de LA HERRERÍA (velo + hoja, versión local para importar
/// sin ciclo con tribu_sheets2).
