// lib/widgets/visual_anchor.dart
// ────────────────────────────────
// FUEGO v8.0.0 «LA CASA ENTERA» — EL ANCLA, LEY FINAL DE LA .88.
//
// R85 (capa final, palabra del Director) + R88 (la afinación):
//   «LA FRASE Y LA FOTO, SIN SOLAPE: la frase baja a su sitio —
//    bajo la foto, en el flujo. La foto nunca se encoge, nunca
//    queda detrás, y la racha la acompaña por debajo. Cero
//    superposición.»
//   «LA FRASE, SU HUECO (r88): en reposo la foto reina entera;
//    al revelarse, el hueco se abre (320 ms, la foto cede en el
//    mismo aliento) y la frase hace el fade de siempre (600 ms,
//    100 ms detrás). Cierre: ágil y limpio (salida < entrada).»
//
// La estructura ES la del canon (mode-actual):
//   .home-anchor
//     .anchor-outer.fx-*   → la foto (4:3 con aire · o fill-grande)
//     .anchor-phrase       → el hueco que respira (max-height 0→104)
//     .anchor-streak       → la racha, serena bajo la frase
//
// El marco (photoFx) y el llenado viajan desde Ajustes › Visual
// (VisualPrefs) — mismos ids que la .88.
// ────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/onboarding/tour_targets.dart';
import '../services/fire_service.dart';
import '../services/visual_prefs_service.dart';
import '../theme/f_route.dart';
import '../theme/fuego_tokens.dart';
import 'photo_frame.dart';

class VisualAnchor extends StatefulWidget {
  final bool phraseVisible;
  final bool appsRevealed;
  const VisualAnchor({super.key, this.phraseVisible = false, this.appsRevealed = false});

  @override
  State<VisualAnchor> createState() => VisualAnchorState();
}

/// DDP v6.8.2: estado PÚBLICO — el tour del onboarding reenvía el
/// long-press de la foto (paso 2) vía TourTargets.photo.currentState.
class VisualAnchorState extends State<VisualAnchor>
    with SingleTickerProviderStateMixin {
  static const _kPhotoKey = 'fuego_photo_path';
  static const _kPhraseKey = 'fuego_phrase';
  static const _kPhotoOffsetXKey = 'fuego_photo_offset_x';
  static const _kPhotoOffsetYKey = 'fuego_photo_offset_y';
  static const _kPhotoScaleKey = 'fuego_photo_scale';
  static const _kPhraseRestKey = 'fuego_phrase_rest'; // velo | visible

  String? _photoPath;
  String _phrase = '';
  Offset _offset = Offset.zero;
  double _photoScale = 1.0;
  String _phraseRest = 'velo'; // la ley .88: duerme tras el velo

  // v2.5.11: TransformationController para animar el reset del zoom.
  late final TransformationController _tf;
  late final AnimationController _anim;
  Animation<Matrix4>? _matrixAnim;
  Offset _doubleTapPosition = Offset.zero;

  // v15.9 · PERF: el ancho físico cacheado del marco de la foto —
  // se renueva SOLO cuando la geometría de verdad cambia (rotación,
  // resize), no en cada build.
  int _anchoCacheadoPx = 1080;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // v15.9 · PERF: UNA medición por cambio real de geometría.
    final px = (MediaQuery.sizeOf(context).width *
            MediaQuery.devicePixelRatioOf(context))
        .round();
    if (px != _anchoCacheadoPx) _anchoCacheadoPx = px;
  }

  @override
  void initState() {
    super.initState();
    _tf = TransformationController();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..addListener(() {
      if (_matrixAnim != null) {
        _tf.value = _matrixAnim!.value;
      }
    });
    _load();
  }

  void _animateTo(Matrix4 target) {
    _matrixAnim = Matrix4Tween(
      begin: _tf.value,
      end: target,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward(from: 0);
  }

  void _onDoubleTap() {
    final focal = _doubleTapPosition;
    final currentScale = _tf.value.getMaxScaleOnAxis();
    if (currentScale > 1.01) {
      _animateTo(Matrix4.identity());
    } else {
      final target = Matrix4.identity()
        ..translate(focal.dx, focal.dy)
        ..scale(2.0)
        ..translateByDouble(-focal.dx, -focal.dy, 0.0, 1.0);
      _animateTo(target);
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    var photoPath = prefs.getString(_kPhotoKey);
    // v16.1.2 · LA FOTO MUERTA NO MIENTE (adversarial N2): si el
    // archivo fue borrado (limpieza, restore, multiusuario), antes se
    // pintaba la foto rota Y setHasPhoto(true) contaminaba los gates
    // del onboarding. Ahora la clave se retira y el ancla vuelve a su
    // painter de invitación.
    if (photoPath != null && photoPath.isNotEmpty) {
      if (!File(photoPath).existsSync()) {
        await prefs.remove(_kPhotoKey);
        photoPath = null;
      }
    }
    setState(() {
      _photoPath = photoPath;
      _phrase = prefs.getString(_kPhraseKey) ?? '';
      _offset = Offset(
        prefs.getDouble(_kPhotoOffsetXKey) ?? 0.0,
        prefs.getDouble(_kPhotoOffsetYKey) ?? 0.0,
      );
      _photoScale = prefs.getDouble(_kPhotoScaleKey) ?? 1.0;
      _phraseRest = prefs.getString(_kPhraseRestKey) ?? 'velo';
    });
    // v6.6.0 (TESTEO · EL ENCUADRE EXISTE): el recorte elegido en
    // «ENCUADRE» se aplica al TransformationController.
    _tf.value = Matrix4.identity()
      ..translate(_offset.dx, _offset.dy)
      ..scale(_photoScale);
    if (mounted) {
      context
          .read<FireService>()
          .setHasPhoto(photoPath != null && photoPath.isNotEmpty);
    }
  }

  /// DDP v6.8.2: público — lo llama el tour del onboarding.
  Future<void> pickPhoto() => _pickPhoto();

  Future<void> _pickPhoto() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1080);
      if (xFile == null) return;
      if (!mounted) return;
      final result = await Navigator.of(context).push<_CropResult>(
        FadeRoute<_CropResult>(
          builder: (_) => _CropModeOverlay(photoPath: xFile.path),
        ),
      );
      if (result == null || !mounted) return;
      // v16 · r18 (§15 NOVA): la foto pasa a VIVIR en el directorio de la
      // app — copia física del binario, no la ruta de la caché del picker
      // (que Android limpia y borraba la foto de la home). Si la copia
      // falla, se conserva la ruta original (comportamiento anterior).
      String rutaViva = result.photoPath;
      try {
        // v16 · r18b: sin path_provider — usar el directorio de soporte de
        // la app vía MethodChannel existente o el path fijo de la app.
        final dirApp = Directory('/data/data/com.fuego.launcher/app_flutter');
        // v16.1.2 (adversarial N1): el directorio se CREA si no existe
        // (path_provider no está en pubspec y nadie lo garantizaba);
        // antes la copia fallaba en silencio y el bug original (foto
        // de caché) revivía en multiusuario/perfiles de trabajo.
        if (!dirApp.existsSync()) dirApp.createSync(recursive: true);
        final bytes = await File(result.photoPath).readAsBytes();
        final destino = File('${dirApp.path}/fuego_foto_permanente.jpg');
        await destino.writeAsBytes(bytes, flush: true);
        rutaViva = destino.path;
      } catch (e) {
        // v16.1.2 (adversarial N4): la caída ya no es invisible — sin
        // rastro no hay triaje posible.
        debugPrint('[NOVA] copia permanente falló ($e): ruta del picker');
      }
      setState(() {
        _photoPath = rutaViva;
        _offset = result.offset;
        _photoScale = result.scale;
      });
      final prefs = await SharedPreferences.getInstance();
      // v16.1.1 · LA RUTA VIVA (auditoría H4-Nova): se persistía la
      // ruta del picker (caché que Android borra) aunque la copia
      // permanente ya existía — la foto moría al reiniciar aunque el
      // binario seguía vivo en disco. Ahora se persiste rutaViva
      // (la copia permanente; si la copia falló, cae a la original).
      await prefs.setString(_kPhotoKey, rutaViva);
      await prefs.setDouble(_kPhotoOffsetXKey, result.offset.dx);
      await prefs.setDouble(_kPhotoOffsetYKey, result.offset.dy);
      await prefs.setDouble(_kPhotoScaleKey, result.scale);
      _tf.value = Matrix4.identity()
        ..translate(_offset.dx, _offset.dy)
        ..scale(_photoScale);
      if (mounted) {
        context.read<FireService>().setHasPhoto(true);
      }
    });
  }

  Future<void> _editPhrase() async {
    final controller = TextEditingController(text: _phrase);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: FColors.bg,
        title: Text('Tu frase', style: TextStyle(color: FColors.ink)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: FColors.ink),
          decoration: InputDecoration(
            hintText: 'Escribe tu compromiso…',
            hintStyle: TextStyle(color: FColors.ink3),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar', style: TextStyle(color: FColors.ink3)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text('Guardar', style: TextStyle(color: FColors.pearl)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && mounted) {
      setState(() => _phrase = result);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPhraseKey, result);
      if (mounted) {
        context.read<FireService>().refreshDreamFromPrefs();
      }
    }
  }

  /// ¿La frase respira ya? — el velo de apps se abre (revealed) o
  /// la casa pide la frase siempre visible (phraseRest: visible).
  bool get _phraseOpen =>
      widget.appsRevealed || widget.phraseVisible || _phraseRest == 'visible';

  @override
  void dispose() {
    _anim.dispose();
    _tf.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photoPath != null && _photoPath!.isNotEmpty;
    final hasPhrase = _phrase.isNotEmpty;
    final frame = VisualPrefs.frameEnum;
    final fillGrande = VisualPrefs.fill == 'grande';

    // ── EL ORDEN DEL CANON ── .home-anchor (column, centered):
    //   anchor-outer (flex) → anchor-phrase → anchor-streak
    return LayoutBuilder(
      builder: (context, constraints) {
        // El aire de la foto: 4:3 centrado con el margen canónico
        // (0 −8px: gana 16 px de ancho la foto, como el margin del
        // .anchor-outer del canon) — o TODO el espacio (grande).
        final maxW = constraints.maxWidth + 16;
        final maxH = constraints.maxHeight;
        double photoW, photoH;
        if (fillGrande) {
          photoW = constraints.maxWidth;
          photoH = maxH;
        } else {
          // el mayor 4:3 que quepa, centrado.
          photoW = maxW;
          photoH = photoW * 3 / 4;
          if (photoH > maxH) {
            photoH = maxH;
            photoW = photoH * 4 / 3;
          }
        }

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ─── 1 · LA FOTO · .anchor-outer.fx-* ───
            _AnchorOuter(
              width: photoW,
              height: photoH,
              frame: frame,
              child: _buildPhotoArea(hasPhoto),
            ),
            // ─── 2 · LA FRASE · SU HUECO ───
            // Reposo: la foto reina entera (hueco cerrado). Revelado:
            // el hueco se abre 320 ms y la frase hace el fade de
            // siempre, 100 ms detrás. Cierre: ágil (r88).
            _PhraseHole(
              open: _phraseOpen,
              child: InkWell(
                key: TourTargets.phrase,
                onTap: _editPhrase,
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    hasPhrase
                        ? _phrase.toUpperCase()
                        : 'NO APAGARÉ MI FUEGO INTERIOR POR UNA DISTRACCIÓN',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w400,
                      color: FColors.pearl,
                      height: 1.1,
                      letterSpacing: 1,
                      fontFamily: 'BebasNeue',
                    ),
                  ),
                ),
              ),
            ),
            // ─── 3 · LA RACHA · serena bajo la frase ───
            _buildStreak(),
          ],
        );
      },
    );
  }

  /// La zona de la foto (o el lienzo de invitación si aún no hay).
  Widget _buildPhotoArea(bool hasPhoto) {
    return hasPhoto
        ? GestureDetector(
            onDoubleTapDown: (TapDownDetails d) =>
                _doubleTapPosition = d.localPosition,
            onDoubleTap: _onDoubleTap,
            onLongPress: _pickPhoto,
            behavior: HitTestBehavior.translucent,
            child: InteractiveViewer(
              transformationController: _tf,
              onInteractionEnd: (_) {},
              boundaryMargin: const EdgeInsets.all(100),
              minScale: 1.0,
              maxScale: 5.0,
              scaleEnabled: true,
              panEnabled: true,
              constrained: true,
              clipBehavior: Clip.hardEdge,
              child: Image.file(
                File(_photoPath!),
                fit: BoxFit.cover,
                // v15.8 · PERF: decodificación limitada al ancho de
                // pantalla (×3 de dpr) — la foto ya no se decodifica
                // entera en cada frame de animación del anchor.
                // v15.9 · PERF: el ancho se cachea (didChangeDependencies)
                // — MediaQuery por build recalcaba el cacheWidth en cada
                // frame de la animación del anchor (jank gratis).
                cacheWidth: _anchoCacheadoPx,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, error, stack) {
                  return Container(
                    color: FColors.surfaceAlt,
                    child: Center(
                      child: Icon(Icons.broken_image_outlined,
                          color: FColors.ink3, size: 32),
                    ),
                  );
                },
              ),
            ),
          )
        : GestureDetector(
            onTap: _pickPhoto,
            behavior: HitTestBehavior.opaque,
            child: Container(
              color: Colors.transparent,
              child: CustomPaint(
                size: Size.infinite,
                painter: _MinimalistHintPainter(),
              ),
            ),
          );
  }

  /// R85-final · .anchor-streak (static): la racha acompaña el flujo
  /// — sin teatro, sin text-shadow (position:static, padding-top 6).
  Widget _buildStreak() {
    return Consumer<FireService>(
      builder: (context, fire, _) {
        final days = fire.streakDays;
        if (days < 1) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '$days ${days == 1 ? 'día' : 'días'} de consistencia',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w300,
              color: FColors.ink2,
              letterSpacing: 1.2,
              fontFamily: 'Sora',
            ),
          ),
        );
      },
    );
  }
}

/// ─── .anchor-outer.fx-* — la foto en su molde ───
class _AnchorOuter extends StatelessWidget {
  final double width;
  final double height;
  final FFrame frame;
  final Widget child;
  const _AnchorOuter({
    required this.width,
    required this.height,
    required this.frame,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: child,
      ),
    );
    // EL MARCO del canon — el mismo id de Ajustes.
    return PhotoFrame(frame: frame, child: content);
  }
}

/// ─── LA FRASE, SU HUECO (r88) ───
/// Reposo: max-height 0, opacity 0, padding 0 — la foto reina entera.
/// Revelado: el hueco se abre (320 ms) y la tinta llega 100 ms
/// después con el fade de siempre (600 ms). Cierre: ágil (220 ms).
class _PhraseHole extends StatelessWidget {
  final bool open;
  final Widget child;
  const _PhraseHole({required this.open, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: open ? 320 : 300),
      curve: const Cubic(.33, 1, .68, 1),
      height: open ? null : 0,
      constraints: open
          ? const BoxConstraints(minHeight: 53, maxHeight: 104)
          : const BoxConstraints(maxHeight: 0),
      padding: open ? const EdgeInsets.fromLTRB(8, 14, 8, 5) : EdgeInsets.zero,
      alignment: Alignment.center,
      child: AnimatedOpacity(
        duration: Duration(milliseconds: open ? 600 : 220),
        curve: open ? const Cubic(.215, .61, .355, 1) : const Cubic(.4, 0, 1, 1),
        opacity: open ? 1 : 0,
        child: open ? child : const SizedBox.shrink(),
      ),
    );
  }
}

// ─── Minimalist hint painter (cuando no hay foto) ──
class _MinimalistHintPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = FColors.hairline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    final w = size.width;
    final h = size.height;
    final path = Path();
    path.moveTo(w * 0.1, h * 0.7);
    path.lineTo(w * 0.3, h * 0.4);
    path.lineTo(w * 0.5, h * 0.6);
    path.lineTo(w * 0.7, h * 0.3);
    path.lineTo(w * 0.9, h * 0.7);
    canvas.drawPath(path, paint);
    canvas.drawCircle(Offset(w * 0.75, h * 0.25), 8, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Crop result ──
class _CropResult {
  final String photoPath;
  final Offset offset;
  final double scale;
  const _CropResult({
    required this.photoPath,
    required this.offset,
    required this.scale,
  });
}

// ─── Crop mode overlay — EL ESTUDIO DEL ENCUADRE ──
// Tabs FOTO · ENCUADRE · MARCO (los tres gestos de la .88):
//   FOTO     → elegir la imagen de la galería.
//   ENCUADRE → tocar y arrastrar para encuadrarla (pan/zoom).
//   MARCO    → el molde (fx-*) con vista viva.
class _CropModeOverlay extends StatefulWidget {
  final String photoPath;
  const _CropModeOverlay({required this.photoPath});

  @override
  State<_CropModeOverlay> createState() => _CropModeOverlayState();
}

class _CropModeOverlayState extends State<_CropModeOverlay> {
  Offset _offset = Offset.zero;
  double _scale = 1.0;
  final TransformationController _tc = TransformationController();

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancelar', style: TextStyle(color: FColors.ink2)),
                  ),
                  Text('ENCUADRE', style: TextStyle(fontSize: 11, letterSpacing: 4, color: FColors.ink3)),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context, _CropResult(
                        photoPath: widget.photoPath,
                        offset: _offset,
                        scale: _scale,
                      ));
                    },
                    child: Text('Listo', style: TextStyle(color: FColors.pearl)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                transformationController: _tc,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                minScale: 0.5,
                maxScale: 4.0,
                onInteractionEnd: (details) {
                  final m = _tc.value;
                  setState(() {
                    _offset = Offset(m.getTranslation()[0], m.getTranslation()[1]);
                    _scale = m.getMaxScaleOnAxis();
                  });
                },
                child: Image.file(
                  File(widget.photoPath),
                  fit: BoxFit.cover,
                  // v15.8 · PERF: la vista ampliada decodifica a un
                  // máximo de 1440 px físicos (pantalla completa ×
                  // dpr 3) — nítida al zoom, sin decodificar 4000+ px
                  // de una foto de cámara.
                  cacheWidth: 1440,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
