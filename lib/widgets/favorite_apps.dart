// lib/widgets/favorite_apps.dart
// ────────────────────────────────
// FUEGO v5.6.0 — TEXTURA TÁCTIL: las 4 apps de la home.
//
// EL MENÚ CONTEXTUAL (lo pidió el Director):
//   Mantener pulsada una app → la app se despega (escala + sombra +
//   háptico medio) y aparece la BARRA DE ACCIONES:
//     ℹ INFO        → Ajustes de Android de esa app (permisos, etc.)
//     ⌫ DESINSTALAR → diálogo nativo de Android (el usuario confirma)
//     ✎ NOMBRE      → renombrar la app EN TU HOME (alias privado)
//     ⛔ BLOQUEAR   → directo a la lista negra, sin pasar por Ajustes.
//                     El hueco queda libre al instante para algo mejor.
//
// EL REORDEN (también del Director):
//   Desde ese mismo long-press, ARRASTRA: los demás items hacen sitio
//   con muelle, el objetivo se recalcula en vivo y al soltar el orden
//   queda persistido (heavy háptico = commit). Sin arrastrar, el menú
//   queda abierto esperando la acción.
//
// EL FIX DEL PASE FANTASMA (auditoría maestra v2):
//   Los huecos vacíos ('— elegir —') y las apps desinstaladas YA NO
//   entran al flujo de pases: llevan directo al EDITOR de apps.
//   Antes, un hueco consumía un pase para abrir… nada.
//
// TARGETS 48dp (Material): cada item mide ≥48 px de alto. Los botones
// del menú, idem. La ventana de revelado de 5 s se PAUSA mientras el
// usuario interactúa (menú abierto o arrastre) — antes el drag moría
// a medias porque el velo se cerraba encima.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/fire_service.dart';
import '../theme/fuego_tokens.dart';

/// Altura de cada item (48dp Material + divisoria 0.5).
const double _kItemExtent = 51;

/// Canal nativo de permisos (mismos métodos que usa el resto de la app).
const _permissionsChannel = MethodChannel('com.fuego.launcher/permissions');

class FavoriteApps extends StatefulWidget {
  final List<String> favoriteLabels;
  /// v5.6.0: packageNames alineados con [favoriteLabels] (para las
  /// acciones del menú: info/desinstalar/renombrar/bloquear).
  final List<String> favoritePackages;
  final void Function(int index) onTap;

  /// v5.6.0: tap sobre un HUECO vacío (o app desinstalada) → abrir el
  /// editor de apps (fix del pase fantasma).
  final void Function(int index)? onEditSlot;

  /// v5.6.0: true cuando hay interacción activa (menú abierto o
  /// arrastre) → la home PAUSA el velo de 5 s.
  final void Function(bool active)? onInteractionChanged;

  const FavoriteApps({
    super.key,
    required this.favoriteLabels,
    required this.favoritePackages,
    required this.onTap,
    this.onEditSlot,
    this.onInteractionChanged,
  });

  @override
  State<FavoriteApps> createState() => _FavoriteAppsState();
}

class _FavoriteAppsState extends State<FavoriteApps>
    with TickerProviderStateMixin {
  // ─── Estado del menú contextual + drag ──────────────────────────
  /// Índice con el menú de acciones abierto (null = cerrado).
  int? _menuIndex;
  /// Índice del item arrastrándose ahora mismo.
  int? _dragIndex;
  /// Offset vertical del arrastre (px desde el origen).
  double _dragOffset = 0;
  /// Posición destino calculada en vivo.
  int? _targetIndex;
  /// ¿El dedo se movió lo suficiente como para contar como arrastre?
  bool _dragged = false;
  /// Auto-cierre del menú si el usuario se va sin tocar nada.
  Timer? _menuAutoClose;

  // v2.9.25: AnimationControllers del efecto muelle de cada item.
  final List<AnimationController> _tapControllers = [];
  final List<Animation<double>> _tapAnimations = [];

  @override
  void initState() {
    super.initState();
    _initTapAnimations();
  }

  void _initTapAnimations() {
    _tapControllers.clear();
    _tapAnimations.clear();
    for (int i = 0; i < 4; i++) {
      final controller = AnimationController(
        duration: const Duration(milliseconds: 150),
        vsync: this,
      );
      _tapControllers.add(controller);
      _tapAnimations.add(
        Tween<double>(begin: 1.0, end: 0.97).animate(
          CurvedAnimation(parent: controller, curve: Curves.easeInOut),
        ),
      );
    }
  }

  @override
  void dispose() {
    _menuAutoClose?.cancel();
    for (final c in _tapControllers) {
      c.dispose();
    }
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════════

  String _pkgAt(int index) =>
      (index >= 0 && index < widget.favoritePackages.length)
          ? widget.favoritePackages[index]
          : '';

  bool _isGhost(int index) {
    // Hueco vacío O app ya desinstalada → llevar al editor.
    final pkg = _pkgAt(index);
    if (pkg.isEmpty) return true;
    final fire = context.read<FireService>();
    return !fire.isPackageInstalled(pkg);
  }

  void _notifyInteraction(bool active) =>
      widget.onInteractionChanged?.call(active);

  // ═══════════════════════════════════════════════════════════════
  // Tap: abrir app (hueco fantasma → editor)
  // ═══════════════════════════════════════════════════════════════

  void _onTapDown(int index) {
    HapticFeedback.lightImpact();
    if (index < _tapControllers.length) _tapControllers[index].forward();
  }

  void _onTapUp(int index) {
    if (index < _tapControllers.length) _tapControllers[index].reverse();
    // v5.6.0: cualquier tap cierra el menú si estaba abierto.
    if (_menuIndex != null) _closeMenu();
    if (_isGhost(index)) {
      // FIX PASE FANTASMA: el hueco NO consume pases — ofrece elegir.
      widget.onEditSlot?.call(index);
      return;
    }
    widget.onTap(index);
  }

  void _onTapCancel(int index) {
    if (index < _tapControllers.length) _tapControllers[index].reverse();
  }

  // ═══════════════════════════════════════════════════════════════
  // Long-press: menú contextual + arrastre
  // ═══════════════════════════════════════════════════════════════

  void _onLongPressStart(int index) {
    // Hueco fantasma: long-press = ir a elegir app (no hay nada más
    // que hacer con un hueco).
    if (_isGhost(index)) {
      HapticFeedback.lightImpact();
      widget.onEditSlot?.call(index);
      return;
    }
    // App real: despegar + menú + arrastre listo.
    HapticFeedback.mediumImpact();
    _menuAutoClose?.cancel();
    setState(() {
      _menuIndex = index;
      _dragIndex = index;
      _targetIndex = index;
      _dragOffset = 0;
      _dragged = false;
    });
    _notifyInteraction(true);
  }

  void _onLongPressMove(int index, Offset offsetFromOrigin) {
    if (_dragIndex != index) return;
    final dy = offsetFromOrigin.dy;
    // Margen muerto de 12 px: un long-press con pulso tembloroso no
    // debe reordenar por accidente (quería el menú, no mover).
    final effective = dy.abs() < 12 ? 0.0 : dy;
    final proposed =
        (index + (effective / _kItemExtent).round()).clamp(0, 3);
    if (proposed != _targetIndex) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _dragOffset = effective;
      _targetIndex = proposed;
      _dragged = _dragged || effective != 0;
    });
  }

  void _onLongPressEnd(int index) {
    if (_dragIndex != index) return;
    if (_dragged && _targetIndex != _dragIndex) {
      _reorderApps(_dragIndex!, _targetIndex!);
      HapticFeedback.heavyImpact();
      // Tras un REORDEN el menú se cierra: la acción era «mover».
      setState(() {
        _dragIndex = null;
        _targetIndex = null;
        _dragOffset = 0;
        _menuIndex = null;
      });
      _notifyInteraction(false);
      return;
    }
    // Sin arrastre: el menú queda ABIERTO esperando una acción.
    setState(() {
      _dragIndex = null;
      _targetIndex = null;
      _dragOffset = 0;
    });
    _armMenuAutoClose();
  }

  void _closeMenu() {
    _menuAutoClose?.cancel();
    if (_menuIndex == null) return;
    setState(() => _menuIndex = null);
    _notifyInteraction(false);
  }

  void _armMenuAutoClose() {
    _menuAutoClose?.cancel();
    _menuAutoClose = Timer(const Duration(seconds: 6), () {
      if (mounted && _menuIndex != null) {
        _closeMenu();
      }
    });
  }

  void _reorderApps(int oldIndex, int newIndex) {
    final fire = context.read<FireService>();
    final packages = List<String>.from(fire.favoritePackages);
    if (oldIndex < packages.length && newIndex < packages.length) {
      final pkg = packages.removeAt(oldIndex);
      packages.insert(newIndex, pkg);
      fire.setFavoritePackages(packages);
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Acciones del menú contextual
  // ═══════════════════════════════════════════════════════════════

  Future<void> _openAppInfo(String pkg) async {
    _closeMenu();
    HapticFeedback.lightImpact();
    try {
      await _permissionsChannel
          .invokeMethod('openAppDetails', {'package': pkg});
    } catch (e) {
      debugPrint('[FavoriteApps] openAppDetails no disponible: $e');
    }
  }

  Future<void> _uninstallApp(String pkg) async {
    _closeMenu();
    HapticFeedback.mediumImpact();
    try {
      await _permissionsChannel
          .invokeMethod('uninstallApp', {'package': pkg});
      // La confirmación la hace Android. Cuando el usuario vuelva a
      // FUEGO, la etiqueta caerá a «— elegir —» sola si ya no existe.
    } catch (e) {
      debugPrint('[FavoriteApps] uninstallApp no disponible: $e');
    }
  }

  Future<void> _renameApp(int index, String pkg) async {
    final fire = context.read<FireService>();
    final current = fire.customLabelFor(pkg) ??
        (index < widget.favoriteLabels.length
            ? widget.favoriteLabels[index]
            : '');
    _closeMenu();
    final name = await _showRenameDialog(current);
    if (name == null) return; // cancelado
    await fire.setCustomLabel(pkg, name);
    HapticFeedback.lightImpact();
  }

  Future<String?> _showRenameDialog(String current) async {
    final controller = TextEditingController(
        text: current == '— elegir —' ? '' : current);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side:       BorderSide(color: FColors.hairline, width: 0.5),
        ),
        title:       Text(
          'NOMBRE EN TU HOME',
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: FColors.pearl,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 18,
              cursorColor: FColors.ember,
              style:       TextStyle(
                fontFamily: 'Sora',
                fontSize: 15,
                color: FColors.ink,
              ),
              decoration:       InputDecoration(
                hintText: 'Ej: Mensajes',
                hintStyle: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 15,
                    color: FColors.ink3),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: FColors.hairline),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: FColors.ember),
                ),
              ),
            ),
            const SizedBox(height: 4),
                  Text(
              'Solo cambia aquí. El nombre real de la app no se toca.',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 10,
                color: FColors.ink2,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child:       Text(
              'CANCELAR',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                letterSpacing: 1.5,
                color: FColors.ink2,
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(ctx).pop(controller.text.trim()),
            child:       Text(
              'GUARDAR',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: FColors.ember,
              ),
            ),
          ),
        ],
      ),
    );
    // v6.3.0 (AUDITORÍA · FUGA): igual que el editor de frase — el
    // controller moría con el diálogo pero Flutter no lo sabía.
    controller.dispose();
    return result;
  }

  Future<void> _blockApp(int index, String pkg) async {
    final fire = context.read<FireService>();
    _closeMenu();
    // v6.3.0 (AUDITORÍA · ACCIÓN DESTRUCTIVA CIEGA): BLOQUEAR es
    // permanente (lista negra sin pases) + vacía el hueco de la
    // home + borra el alias — y se ejecutaba SIN confirmación y
    // SIN feedback. Un toque distraído en el menú contextual
    // destruía tres cosas sin avisar. Ahora: confirmación de un
    // toque (borrador consciente, no fricción) + snackbar que
    // confirma lo hecho y cómo deshacerlo.
    final appName = fire.customLabelFor(pkg) ??
        (index < widget.favoriteLabels.length
            ? widget.favoriteLabels[index]
            : '');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side:       BorderSide(color: FColors.hairline, width: 0.5),
        ),
        title:       Text(
          'BLOQUEAR PARA SIEMPRE',
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: FColors.pearl,
          ),
        ),
        content: Text(
          appName.isEmpty
              ? 'La app entra en la lista negra: sin pases, sin '
                  'peaje. Su hueco en la home queda libre.\n\nSe '
                  'deshace desde Ajustes → Lista negra.'
              : '«$appName» entra en la lista negra: sin pases, sin '
                  'peaje. Su hueco en la home queda libre.\n\nSe '
                  'deshace desde Ajustes → Lista negra.',
          style:       TextStyle(
            fontFamily: 'Sora',
            fontSize: 13,
            height: 1.6,
            color: FColors.ink,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:       Text(
              'NO',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                letterSpacing: 1.5,
                color: FColors.ink2,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:       Text(
              'BLOQUEAR',
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.5,
                color: FColors.ember,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    HapticFeedback.heavyImpact();
    // 1) A la lista negra (bloqueo PERMANENTE, sin pases).
    await fire.addToBlacklist(pkg);
    // 2) El hueco queda LIBRE en la home al instante: bloquear una
    //    app y verla seguir ahí sería castigo sin recompensa.
    await fire.setFavoriteApp(index, '');
    // Limpieza: el alias de una app bloqueada ya no pinta nada.
    if (fire.customLabelFor(pkg) != null) {
      await fire.setCustomLabel(pkg, '');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:       Text(
          'Bloqueada para siempre. Se deshace en Ajustes → Lista negra.',
          style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 12,
              color: FColors.ink),
        ),
        backgroundColor: FColors.surface,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Build
  // ═══════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final items = List<String>.generate(4, (i) {
      return i < widget.favoriteLabels.length
          ? widget.favoriteLabels[i]
          : '— elegir —';
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ─── BARRA DE ACCIONES (menú contextual) ──────────────────
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: _menuIndex != null
              ? _buildActionBar(_menuIndex!)
              : const SizedBox(width: double.infinity, height: 0),
        ),
        // ─── Los 4 items ──────────────────────────────────────────
        for (int i = 0; i < items.length; i++) ...[
          _buildAppItem(i, items[i]),
          if (i < items.length - 1)
                  Divider(
                height: 0.5, thickness: 0.5, color: FColors.hairline),
        ],
      ],
    );
  }

  /// Desplazamiento de los items que hacen sitio al arrastrado.
  double _shiftFor(int i) {
    if (_dragIndex == null || _targetIndex == _dragIndex) return 0;
    if (_dragIndex! < _targetIndex! &&
        i > _dragIndex! &&
        i <= _targetIndex!) {
      return -_kItemExtent;
    }
    if (_dragIndex! > _targetIndex! &&
        i < _dragIndex! &&
        i >= _targetIndex!) {
      return _kItemExtent;
    }
    return 0;
  }

  Widget _buildActionBar(int index) {
    final pkg = _pkgAt(index);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: FColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FColors.hairline, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ActionChip(
            icon: Icons.info_outline,
            label: 'INFO',
            onTap: () => _openAppInfo(pkg),
          ),
          _ActionChip(
            icon: Icons.delete_outline,
            label: 'DESINSTALAR',
            onTap: () => _uninstallApp(pkg),
          ),
          _ActionChip(
            icon: Icons.edit_outlined,
            label: 'NOMBRE',
            onTap: () => _renameApp(index, pkg),
          ),
          _ActionChip(
            icon: Icons.block,
            label: 'BLOQUEAR',
            accent: true, // el único con voz ámbar: es la acción fuerte
            onTap: () => _blockApp(index, pkg),
          ),
        ],
      ),
    );
  }

  Widget _buildAppItem(int index, String label) {
    final isDragging = _dragIndex == index;
    final isMenuOpen = _menuIndex == index;
    final isGhost = _isGhost(index);
    final shift = _shiftFor(index);

    return GestureDetector(
      onTapDown: (_) => _onTapDown(index),
      onTapUp: (_) => _onTapUp(index),
      onTapCancel: () => _onTapCancel(index),
      onLongPressStart: (_) => _onLongPressStart(index),
      onLongPressMoveUpdate: (details) =>
          _onLongPressMove(index, details.offsetFromOrigin),
      onLongPressEnd: (_) => _onLongPressEnd(index),
      child: AnimatedBuilder(
        animation: _tapAnimations[index],
        builder: (context, child) {
          final scale =
              isDragging ? 1.04 : _tapAnimations[index].value;
          return AnimatedContainer(
            duration: isDragging
                ? Duration.zero
                : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(
              0,
              isDragging ? _dragOffset : shift,
              0,
            ),
            child: Transform.scale(
              scale: scale,
              child: Container(
                constraints: const BoxConstraints(minHeight: 51),
                padding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                decoration: BoxDecoration(
                  color: isDragging || isMenuOpen
                      ? FColors.hairline.withValues(alpha: 0.18)
                      : (_tapControllers[index].isAnimating
                          ? FColors.hairline.withValues(alpha: 0.15)
                          : Colors.transparent),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isDragging
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 14,
                            spreadRadius: 1,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : null,
                  border: isMenuOpen && !isDragging
                      ? Border.all(
                          color: FColors.ember.withValues(
                              alpha: 0.35),
                          width: 0.5,
                        )
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // v6.6.0 (LA BRASA · OVERFLOW): mismo patrón del
                    // editor — Expanded para que el ellipsis VIVA con
                    // nombres largos; sin constraint la Row daba ancho
                    // infinito al Text y desbordaba.
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight:
                              isDragging ? FontWeight.w400 : FontWeight.w300,
                          color: isDragging
                              ? FColors.pearl
                              : isMenuOpen
                                  ? FColors.ember
                                  : FColors.ink,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      isDragging
                          ? Icons.drag_handle
                          : isGhost
                              ? Icons.add
                              : Icons.north_east,
                      size: 14,
                      color: isDragging
                          ? FColors.ink2
                          : isGhost
                              ? FColors.border
                              : FColors.ink3,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Botón de la barra de acciones: icono + microlabel, target 48×48.
class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ? FColors.ember : FColors.ink;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 64,
        height: 48,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color.withValues(alpha: 0.9)),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 8,
                fontWeight: FontWeight.w500,
                letterSpacing: 1,
                color: color.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
