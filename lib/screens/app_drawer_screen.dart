// lib/screens/app_drawer_screen.dart
// ═══════════════════════════════════════════════════════════════════
// v8.0.0 «LA CASA ENTERA» — EL CAJÓN DE LA .88 (CSS dr-*).
//
// El cajón de la .88 no es una lista: ES LA BRUMA CON ORDEN.
// Cada medida viene del canon 51d0331947ee28d9.r88.css:
//   · .dr-head — cabecera con botón circular 38×38 (hairline .5px),
//     kicker Bebas 22px ls4 y sub 8.5px ls1.2 en ink3.
//   · .dr-search — la píldora de 46px (radio 23): al enfocar, su
//     borde se enciende ámbar y un resplandor de 18px nace dentro.
//   · .dr-sec — las LETRAS del alfabeto viven en secciones
//     PEGADIZAS: JetBrainsMono 10px ember con glow + regla + cuenta.
//   · .dr-row — filas de 15px/24px con el icono REAL de la app como
//     MÁSCARA monocroma (dr-ico-real) o el punto (dr-ico-dot 12px),
//     etiqueta 14px Sora y sellos: PASE (ember 8.5 ls1.5) · MURO
//     (caja con borde) · BLOQUEADA (fog + tachado rojo −5°).
//   · .dr-rail — el riel alfabético a la derecha (JetBrainsMono 8px,
//     top 112 · bottom 64 · right 3): tocar/deslizar salta de letra;
//     al arrastrar, LA BURBUJA (136px, Bebas 76px) grita la letra.
//   · .dr-sheet — mantener pulsada una app abre la hoja: grab bar
//     36×4, nombre 15px w300 y acciones de 72×54.
//
// La FUNCIÓN es la de siempre (motor .26 intacto): búsqueda que
// perdona tildes, orden con significado (útil → peaje → bloqueada),
// relevancia con letra, monje, pases, peaje, apertura real.
// ═══════════════════════════════════════════════════════════════════

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:device_apps/device_apps.dart';

import '../models/app_model.dart';
import '../services/fire_service.dart';
import '../services/audio_fade_service.dart';
import 'pass_selection_screen.dart';
import 'peaje_screen.dart';
import '../theme/fuego_tokens.dart';
import '../theme/f_route.dart';

class AppDrawerScreen extends StatefulWidget {
  final void Function(String packageName, String label)? onAppSelected;

  const AppDrawerScreen({super.key, this.onAppSelected});

  @override
  State<AppDrawerScreen> createState() => _AppDrawerScreenState();
}

class _AppDrawerScreenState extends State<AppDrawerScreen> {
  String _searchQuery = '';
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _letterKeys = {};
  bool _railDragging = false;
  String? _railBubble;

  /// v0.9.1: normaliza texto quitando tildes y minúsculas.
  String _normalize(String s) {
    final map = <String, String>{
      'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u',
      'Á': 'a', 'É': 'e', 'Í': 'i', 'Ó': 'o', 'Ú': 'u',
      'ü': 'u', 'Ü': 'u', 'ñ': 'n', 'Ñ': 'n',
    };
    return s.split('').map((c) => map[c] ?? c).join().toLowerCase();
  }

  /// v6.9.26 (LA RELEVANCIA MANDA): rango fino de coincidencia.
  int? _matchRank(String label, String queryNorm, String pkgNorm) {
    if (queryNorm.isEmpty) return 0;
    if (label == queryNorm) return 0;
    if (label.startsWith(queryNorm)) return 1;
    final words = label.split(RegExp(r'\s+'));
    if (words.any((w) => w.startsWith(queryNorm))) return 2;
    if (label.contains(queryNorm)) return 3;
    // errata: subsecuencia indulgente.
    var qi = 0;
    for (var i = 0; i < label.length && qi < queryNorm.length; i++) {
      if (label[i] == queryNorm[qi]) qi++;
    }
    if (qi == queryNorm.length) return 4;
    // iniciales.
    final initials = words.map((w) => w.isEmpty ? '' : w[0]).join();
    if (initials.startsWith(queryNorm)) return 5;
    if (pkgNorm.contains(queryNorm)) return 6;
    return null;
  }

  int _zoneOf(FireService fire, AppItem a) {
    if (fire.isBlacklisted(a.packageName)) return 2;
    if (fire.isRestricted(a.packageName)) return 1;
    return 0;
  }

  void _scrollToLetter(String letter) {
    final key = _letterKeys[letter];
    if (key == null) return;
    final ctx = key.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        alignment: 0.0);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final apps = fire.installedApps;

    final queryNorm = _normalize(_searchQuery);
    final hasQuery = queryNorm.isNotEmpty;
    final scored = <(AppItem, int)>[];
    for (final a in apps) {
      final rank = _matchRank(
          _normalize(a.label), queryNorm, _normalize(a.packageName));
      if (rank != null) scored.add((a, rank));
    }

    // v6.0.2 (T3): ORDEN CON SIGNIFICADO — lo útil primero, el
    // enemigo al fondo. Con letra: la relevancia manda.
    final sorted = [...scored]..sort((x, y) {
        if (hasQuery && x.$2 != y.$2) return x.$2.compareTo(y.$2);
        final za = _zoneOf(fire, x.$1);
        final zb = _zoneOf(fire, y.$1);
        if (za != zb) return za.compareTo(zb);
        return x.$1.label.toLowerCase().compareTo(y.$1.label.toLowerCase());
      });

    // ── Secciones por letra (solo sin búsqueda) ──
    final sections = <_DrSection>[];
    if (!hasQuery) {
      for (final (app, _) in sorted) {
        final letter = _letterOf(app.label);
        if (sections.isEmpty || sections.last.letter != letter) {
          sections.add(_DrSection(letter, <AppItem>[]));
        }
        sections.last.apps.add(app);
      }
    }

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx > 60 || vx < -60) Navigator.of(context).pop();
          },
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── .dr-head ── cabecera tallada ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 24, 8),
                    child: Row(
                      children: [
                        // .dr-back — círculo 38×38 con hairline .5px
                        _CircleButton(
                          size: 38,
                          onTap: () => Navigator.pop(context),
                          child: Icon(Icons.arrow_back_ios_new,
                              size: 13, color: FColors.ink2),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // .dr-title .kicker — Bebas 22 ls4
                              Text(
                                'APPS',
                                style: TextStyle(
                                  fontFamily: 'BebasNeue',
                                  fontSize: 22,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 4,
                                  height: 1,
                                  color: FColors.ink,
                                ),
                              ),
                              const SizedBox(height: 3),
                              // .dr-title .sub — 8.5 ls1.2 ink3
                              Text(
                                'LA BRUMA CON ORDEN · ${sorted.length}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Sora',
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 1.2,
                                  color: FColors.ink3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── .dr-search — la píldora que respira foco ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 6),
                    child: _DrSearchPill(
                      autofocus: true,
                      onChanged: (v) => setState(() => _searchQuery = _normalize(v)),
                    ),
                  ),

                  // ── LA LISTA (con secciones pegadizas) ──
                  Expanded(
                    child: sorted.isEmpty
                        ? _buildEmpty()
                        : _buildList(context, fire, sorted, sections, hasQuery),
                  ),
                ],
              ),

              // ── .dr-rail — el riel alfabético a la derecha ──
              if (!hasQuery && sections.length > 2) ...[
                Positioned(
                  top: 112,
                  bottom: 64,
                  right: 3,
                  child: _buildRail(sections),
                ),
                // LA BURBUJA del riel — Bebas 76px gritando la letra.
                if (_railDragging && _railBubble != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        color: Colors.black.withValues(alpha: .45),
                        child: Center(
                          child: _RailBubble(letter: _railBubble!),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _letterOf(String label) {
    final norm = _normalize(label);
    if (norm.isEmpty) return '#';
    final c = norm[0];
    return RegExp(r'[a-z]').hasMatch(c) ? c.toUpperCase() : '#';
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off, size: 34, color: FColors.ink3),
          const SizedBox(height: 14),
          Text(
            'SIN RESULTADOS',
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 2,
              color: FColors.ink3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    FireService fire,
    List<(AppItem, int)> sorted,
    List<_DrSection> sections,
    bool hasQuery,
  ) {
    if (hasQuery) {
      return ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 40),
        itemCount: sorted.length,
        itemBuilder: (_, i) => _buildRow(fire, sorted[i].$1),
      );
    }
    // CustomScrollView con SliverPersistentHeader pegadizo.
    // v17.7 · RENDIMIENTO DEL PRIMER SWIPE: RepaintBoundary aísla el
    // repintado del scroll del cajón (las filas se pintan en SU capa
    // — el primer swipe no repinta la casa debajo ni compite con su
    // WebView; cada fila es const-friendly y los iconos ya viajan
    // decodificados a 40px con cacheWidth).
    return RepaintBoundary(
      child: CustomScrollView(
      controller: _scroll,
      slivers: [
        for (final sec in sections)
          SliverMainAxisGroup(slivers: [
            SliverPersistentHeader(
              pinned: true,
              key: _letterKeys.putIfAbsent(
                  sec.letter, () => GlobalKey()),
              delegate: _DrSectionHeaderDelegate(
                letter: sec.letter,
                count: sec.apps.length,
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _buildRow(fire, sec.apps[i]),
                childCount: sec.apps.length,
              ),
            ),
          ]),
        const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
      ],
      ),
    );
  }

  /// ── .dr-row — la fila de la bruma ──
  Widget _buildRow(FireService fire, AppItem app) {
    final isBlocked = fire.isBlacklisted(app.packageName);
    final isRestricted = !isBlocked && fire.isRestricted(app.packageName);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) => _openSheet(app),
      onTap: () => _openApp(fire, app),
      child: Container(
        // .dr-row — 15px 24px, sin borde (el canon lo declara
        // transparente: la fila flota, la sección estructura).
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        child: Row(
          children: [
            // ── .dr-ico — icono real enmascarado o el punto ──
            SizedBox(
              width: 20,
              height: 20,
              child: Center(
                child: _DrAppIcon(
                  app: app,
                  color: isBlocked
                      ? FColors.fog
                      : FColors.ink2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // ── .label + tachado de la bloqueada ──
            Expanded(
              child: _StruckLabel(
                struck: isBlocked,
                child: Text(
                  app.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.2,
                    color: isBlocked
                        ? FColors.ink2
                        : FColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // ── .stamp — PASE · MURO · BLOQUEADA ──
            if (isBlocked)
              const _StampBlocked()
            else if (isRestricted)
              const _StampToll(),
          ],
        ),
      ),
    );
  }

  /// ── .dr-rail — el riel ──
  Widget _buildRail(List<_DrSection> sections) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => setState(() => _railDragging = true),
      onVerticalDragUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final pos = d.globalPosition;
        final local = box.globalToLocal(pos);
        const top = 112.0;
        final h = box.size.height - 112 - 64;
        final t = ((local.dy - top) / h).clamp(0.0, 1.0);
        final idx = (t * (sections.length - 1)).round().clamp(0, sections.length - 1);
        final letter = sections[idx].letter;
        if (_railBubble != letter) {
          setState(() => _railBubble = letter);
        }
      },
      onVerticalDragEnd: (_) {
        if (_railBubble != null) _scrollToLetter(_railBubble!);
        setState(() => _railDragging = false);
      },
      onTapUp: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final local = box.globalToLocal(d.globalPosition);
        const top = 112.0;
        final h = box.size.height - 112 - 64;
        final t = ((local.dy - top) / h).clamp(0.0, 1.0);
        final idx = (t * (sections.length - 1)).round().clamp(0, sections.length - 1);
        _scrollToLetter(sections[idx].letter);
      },
      child: Container(
        padding: const EdgeInsets.only(left: 26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final sec in sections)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Text(
                  sec.letter,
                  style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 8,
                    fontWeight: FontWeight.w500,
                    color: FColors.ink3,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════ ACCIONES (motor .26, intacto) ═══════════

  Future<void> _openApp(FireService fire, AppItem app) async {
    final isBlocked = fire.isBlacklisted(app.packageName);
    final isRestricted = fire.isRestricted(app.packageName);
    // v16.2.1 · F4.1 §3 (defecto D-17): la escalera del cajón NO miraba
    // «hacheada hoy» (la home sí) — una app expulsada por peaje se
    // abría igual desde el cajón (con pase activo, además). La misma
    // ley que la home: hasta las 04:00 descansa.
    final isBlockedToday = fire.isAppBlockedToday(app.packageName);

    // El Monje también mira al cajón.
    if (fire.monkModeActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Modo Monje activo · las apps esperan al bloque'),
          backgroundColor: FColors.ashDim,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (isBlocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('App bloqueada'),
          backgroundColor: FColors.ashDim,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }
    if (isBlockedToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('El peaje ya la cerró hoy · descansa'),
          backgroundColor: FColors.ashDim,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (isRestricted) {
      // v16.1.2 · DOPPELPASS CURADO: la verdad del pase es la UNIÓN de
      // Dart (timer) y del nativo (FireState: la carta pudo conceder
      // con el proceso Dart muerto). Antes sólo mirábamos el timer de
      // Dart y ofrecíamos PassSelection con el pase YA VIVO: doble
      // cobro y concesión pisada (grantPassAndOpen re-armaba y apagaba
      // el pase vivo).
      final paseVivo =
          fire.isPassActive || await AudioFadeService.isPassActiveNative();
      // v16.1.2 (revisión E2): el await cruza un posible desmonte del
      // cajón — sin esto, el Navigator de abajo revienta.
      if (!mounted) return;
      if (paseVivo) {
        AudioFadeService.setPeajeMode(true);
        await AudioFadeService.grantPassAndOpen(app.packageName);
        AudioFadeService.setPeajeMode(false);
        if (!mounted) return;
        Navigator.pop(context);
        return;
      }
      if (fire.treguaActiva) {
        // v15.9.2 · LA TREGUA: abre directo, sin pase y sin fuego.
        // v17.7.2 · LA UNIDAD DE LA TREGUA (auditoría economía #4):
        // antes 5*60*60 — el nativo lo interpreta en MINUTOS:
        // 18.000 min = 12,5 DÍAS de pase universal. El pase dura lo
        // que queda de banco de la tregua (mín. 1 min, máx. 1 h).
        final bancoMin =
            (fire.treguaMsDisponible / 60000).ceil().clamp(1, 60);
        await AudioFadeService.grantPassAndOpen(app.packageName, bancoMin);
        if (mounted) Navigator.pop(context);
        return;
      }
      if (fire.canUsePass) {
        final minutes = await Navigator.of(context).push<int>(
          FadeRoute(builder: (_) => PassSelectionScreen(appName: app.label)),
        );
        if (minutes == null || minutes < 0 || !mounted) return;
        AudioFadeService.setPeajeMode(true);
        await fire.onPassUsed(minutes, appPackage: app.packageName);
        final abierta =
            await AudioFadeService.grantPassAndOpen(app.packageName, minutes);
        if (!abierta) {
          // v17.8.0 · COBRO SIN ENTREGA, CURADO (auditoría adversarial
          // P1): el cajón cobraba el pase y abría SIN mirar el
          // resultado — si la app no abrió (desinstalada a mitad de
          // gesto, LAUNCH_ERROR nativo con su rollback), el fuego
          // cobrado vuelve ÍNTEGRO (mismo contrato que armarPase de
          // la casa web): nunca se cobra un pase que no entregó.
          fire.refundPass(minutes);
        }
        AudioFadeService.setPeajeMode(false);
        if (!mounted) return;
        Navigator.pop(context);
        return;
      }
      if (!mounted) return;
      await Navigator.of(context).push<bool>(
        FadeRoute(
          builder: (_) => PeajeScreen(
            appName: app.label,
            appPackage: app.packageName,
          ),
        ),
      );
      if (!mounted) return;
      Navigator.pop(context);
      return;
    }
    // App normal → abrir directamente.
    try {
      await DeviceApps.openApp(app.packageName);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('La app no respondió · vuelve a intentarlo'),
          backgroundColor: FColors.surface,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    if (widget.onAppSelected != null) {
      widget.onAppSelected!(app.packageName, app.label);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  /// ── .dr-sheet — la hoja de opciones (mantener pulsada) ──
  Future<void> _openSheet(AppItem app) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .58),
      isScrollControlled: true,
      builder: (ctx) {
        final fire = context.watch<FireService>();
        final isBlocked = fire.isBlacklisted(app.packageName);
        return _DrSheet(
          appName: app.label,
          isBlocked: isBlocked,
          onInfo: () {
            Navigator.pop(ctx);
            HapticFeedback.lightImpact();
            try {
              const MethodChannel('com.fuego.launcher/permissions')
                  .invokeMethod('openAppDetails', {'package': app.packageName});
            } catch (e) {
              debugPrint('[Cajón] openAppDetails no disponible: $e');
            }
          },
          onUninstall: () {
            Navigator.pop(ctx);
            HapticFeedback.mediumImpact();
            try {
              const MethodChannel('com.fuego.launcher/permissions')
                  .invokeMethod('uninstallApp', {'package': app.packageName});
            } catch (e) {
              debugPrint('[Cajón] uninstallApp no disponible: $e');
            }
          },
          onOpen: () {
            Navigator.pop(ctx);
            _openApp(fire, app);
          },
          onToggleWall: () async {
            Navigator.pop(ctx);
            if (isBlocked) {
              final ok = await fire.requestUnblock(app.packageName);
              if (ok && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${app.label} sale del muro'),
                    backgroundColor: FColors.leafDim,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            } else {
              await fire.addToBlacklist(app.packageName);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${app.label} tras el muro'),
                    backgroundColor: FColors.surface,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            }
          },
        );
      },
    );
  }
}

/// ── Sección lógica ──
class _DrSection {
  final String letter;
  final List<AppItem> apps;
  _DrSection(this.letter, this.apps);
}

/// ── .dr-back / botón circular con hairline ──
class _CircleButton extends StatelessWidget {
  final double size;
  final Widget child;
  final VoidCallback onTap;
  const _CircleButton({
    required this.size,
    required this.child,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: FColors.hairline, width: 0.5),
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// ── .dr-search — la píldora 46px con foco encendido ──
class _DrSearchPill extends StatefulWidget {
  final bool autofocus;
  final ValueChanged<String> onChanged;
  const _DrSearchPill({required this.autofocus, required this.onChanged});

  @override
  State<_DrSearchPill> createState() => _DrSearchPillState();
}

class _DrSearchPillState extends State<_DrSearchPill> {
  final _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() => _focused = _focus.hasFocus);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 46,
      decoration: BoxDecoration(
        color: FColors.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          width: 0.5,
          color: _focused ? FColors.emberAt(0.55) : FColors.hairline,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: FColors.flameAt(0.12),
                  blurRadius: 18,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.only(left: 18, right: 6),
      child: Row(
        children: [
          Icon(Icons.search,
              size: 17,
              color: _focused ? FColors.ember : FColors.ink3),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              focusNode: _focus,
              autofocus: widget.autofocus,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 14,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.2,
                color: FColors.ink,
              ),
              cursorColor: FColors.ember,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: 'Buscar app…',
                hintStyle: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink3,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _focus.unfocus(),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(Icons.close, size: 15, color: FColors.ink3),
            ),
          ),
        ],
      ),
    );
  }
}

/// ── .dr-sec — cabecera pegadiza de letra ──
class _DrSectionHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String letter;
  final int count;
  _DrSectionHeaderDelegate({required this.letter, required this.count});

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: FColors.bg,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 6),
      child: Row(
        children: [
          // .letter — JetBrainsMono 10px ember con su glow
          Text(
            letter,
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
              color: FColors.ember,
              shadows: [
                Shadow(
                    color: FColors.flameAt(0.3), blurRadius: 10),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // .rule — la regla que acompaña
          Expanded(
            child: Container(height: 0.5, color: FColors.hairline),
          ),
          const SizedBox(width: 10),
          // .count — JetBrainsMono 8px
          Text(
            '$count',
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: 8,
              color: FColors.ink3,
            ),
          ),
        ],
      ),
    );
  }

  @override
  double get maxExtent => 40;

  @override
  double get minExtent => 40;

  @override
  bool shouldRebuild(_DrSectionHeaderDelegate old) =>
      old.letter != letter || old.count != count;
}

/// ── .dr-ico — el icono real como máscara monocroma ──
class _DrAppIcon extends StatelessWidget {
  final AppItem app;
  final Color color;
  const _DrAppIcon({required this.app, required this.color});

  @override
  Widget build(BuildContext context) {
    final bytes = app.iconBytes;
    if (bytes == null || bytes.isEmpty) {
      // .dr-ico-dot — el punto 12px op .55
      return Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 1.4),
        ),
      );
    }
    return ColorFiltered(
      // LA MÁSCARA del canon: background:currentColor + mask — aquí,
      // srcIn con el color de fila (ink2 / fog si está bloqueada).
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: Image.memory(
        Uint8List.fromList(bytes),
        width: 20,
        height: 20,
        cacheWidth: 40,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.4),
          ),
        ),
      ),
    );
  }
}

/// ── La etiqueta tachable (el tachado rojo −5° del canon) ──
class _StruckLabel extends StatelessWidget {
  final bool struck;
  final Widget child;
  const _StruckLabel({required this.struck, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!struck) return child;
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        child,
        // .label .t:after — rescalo 1.6px, rotado −5°, ±3px
        Positioned.fill(
          child: IgnorePointer(
            child: FractionalTranslation(
              translation: const Offset(-0.01, 0),
              child: Transform.rotate(
                angle: -5 * math.pi / 180,
                child: Container(
                  height: 1.6,
                  margin: const EdgeInsets.symmetric(horizontal: -3),
                  color: const Color(0xFFE0421B).withValues(alpha: .92), // --rescalo
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// ── .stamp.toll — PASE (ember 8.5 ls1.5) ──
class _StampToll extends StatelessWidget {
  const _StampToll();

  @override
  Widget build(BuildContext context) {
    return Text(
      'PASE',
      style: TextStyle(
        fontFamily: 'Sora',
        fontSize: 8.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.5,
        color: FColors.ember,
      ),
    );
  }
}

/// ── .stamp.blocked — BLOQUEADA (fog) ──
class _StampBlocked extends StatelessWidget {
  const _StampBlocked();

  @override
  Widget build(BuildContext context) {
    return Text(
      'BLOQUEADA',
      style: TextStyle(
        fontFamily: 'Sora',
        fontSize: 8.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.5,
        color: FColors.fog,
      ),
    );
  }
}

/// ── .dr-bubble — la burbuja del riel ──
class _RailBubble extends StatelessWidget {
  final String letter;
  const _RailBubble({required this.letter});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 136,
      height: 136,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xBD080808),
        border: Border.all(color: FColors.emberAt(0.42), width: 0.5),
        boxShadow: [
          BoxShadow(
              color: FColors.scrim(0.62), blurRadius: 60, offset: Offset(0, 18)),
          BoxShadow(color: FColors.flameAt(0.14), blurRadius: 46),        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // .ring — el aro punteado que gira
          Positioned.fill(
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: CustomPaint(
                  painter: _DashedRingPainter(
                      color: FColors.emberAt(0.26)),
                ),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // .big — Bebas 76px con su glow
              Text(
                letter,
                style: TextStyle(
                  fontFamily: 'BebasNeue',
                  fontSize: 76,
                  fontWeight: FontWeight.w400,
                  height: 0.88,
                  color: FColors.pearl,
                  shadows: [
                    Shadow(
                        color: FColors.emberAt(0.38), blurRadius: 28),
                  ],
                ),
              ),
              // .n — JetBrainsMono 8px ember
              Text(
                'SALTA A LA LETRA',
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 2.5,
                  color: FColors.ember,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;
  _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    final rect = Offset.zero & size;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    // punteado simple
    final dash = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..strokeCap = StrokeCap.round;
    const step = math.pi / 14;
    for (var a = 0.0; a < math.pi * 2; a += step * 2) {
      canvas.drawArc(rect, a, step * 0.6, false, dash);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// ── .dr-sheet — la hoja de opciones ──
class _DrSheet extends StatelessWidget {
  final String appName;
  final bool isBlocked;
  final VoidCallback onOpen;
  final VoidCallback onToggleWall;

  /// v14.52 · LOS BOTONES QUE NO HACÍAN NADA, EN TODA LA CASA: la
  /// denuncia del Director era de los favoritos (el canal errado),
  /// pero el cajón NI TENÍA info/desinstalar. Hoy la casa entera
  /// habla el mismo idioma: INFO (detalles de Android) y
  /// DESINSTALAR (diálogo nativo) también desde el cajón.
  final VoidCallback onInfo;
  final VoidCallback onUninstall;
  const _DrSheet({
    required this.appName,
    required this.isBlocked,
    required this.onOpen,
    required this.onToggleWall,
    required this.onInfo,
    required this.onUninstall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border.all(color: FColors.hairline, width: 0.5),
        boxShadow: [
          BoxShadow(
              color: FColors.scrim(0.65),
              blurRadius: 50,
              offset: const Offset(0, -18)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 7, 14, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // .dr-grabbar — 36×4 ink3 op .55
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: FColors.ink3,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 10),
            child: Row(
              children: [
                // .dr-sheet-name — 15px w300
                Expanded(
                  child: Text(
                    appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 15,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 0.2,
                      color: FColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                // .dr-close — 34×34
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: FColors.hairline, width: 0.5),
                    ),
                    child: Icon(Icons.close,
                        size: 14, color: FColors.ink2),
                  ),
                ),
              ],
            ),
          ),
          // .dr-actions — los chips de 72×54
          Container(
            decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(color: FColors.hairline, width: 0.5)),
            ),
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _DrChip(
                  icon: Icons.open_in_new,
                  label: 'ABRIR',
                  onTap: onOpen,
                ),
                _DrChip(
                  icon: isBlocked ? Icons.lock_open : Icons.block,
                  label: isBlocked ? 'SACAR' : 'MURO',
                  color: isBlocked ? FColors.leaf : FColors.ember,
                  onTap: onToggleWall,
                ),
                _DrChip(
                  icon: Icons.info_outline,
                  label: 'INFO',
                  onTap: onInfo,
                ),
                // v14.60 · §9.1 EL NOMBRE QUE DICE LO QUE HACE —
                // «QUITAR» era confuso (¿quitar del cajón? ¿del
                // móvil?): es LA DESINSTALACIÓN de verdad.
                _DrChip(
                  icon: Icons.delete_outline,
                  label: 'DESINSTALAR',
                  onTap: onUninstall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ── .dr-chip — 72×54, icono 20 + label 8 ls1 ──
class _DrChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _DrChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? FColors.ink;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 72,
        height: 54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: c.withValues(alpha: .9)),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 8,
                fontWeight: FontWeight.w500,
                letterSpacing: 1,
                color: c.withValues(alpha: .55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
