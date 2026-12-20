// lib/screens/onboarding/ddp_enemy_screen.dart
// ──────────────────────────────────────────────────────
// DDP v6.8.5 — EL ENEMIGO (tras el tour, antes del Pacto).
//
// DETECCIÓN REAL DE LAS APPS DEL USUARIO (lo que el Director esperaba:
// «no detecta las apps del usuario. ¿No dijiste que sería detectando
// las apps del usuario?»). Al entrar, escaneamos el móvil con
// device_apps (el plugin ya parcheado del launcher):
//
//   · Las distracciones QUE EL USUARIO TIENE INSTALADAS salen
//     PRIMERAS y a plena luz, con su ICONO REAL (ApplicationWithIcon)
//     y un sello «EN SU MÓVIL» — el enemigo concreto de ESA persona,
//     no una lista genérica (personalización = persuasión).
//   · El resto de la lista curada (TikTok, Instagram, YouTube, X,
//     Snapchat, Facebook, Reddit, Netflix, Twitch, Discord, Pinterest,
//     WhatsApp) queda debajo con los iconos dibujados a mano, lista
//     por si la instala más adelante o quiere blindarse ya.
//   · Mientras escanea: chips tenues; al detectar, la rejilla se
//     reordena con una micro-animación (no bloquea la interacción).
//
// Selección con borde ember + glow (bloqueo total). Botón fantasma
// «NINGUNA, DE MOMENTO →» que se convierte en «BLOQUEO TOTAL (n)».
// La selección se guarda en SharedPreferences para el módulo real
// de bloqueo.

import 'dart:convert';
import 'dart:typed_data';

import 'package:device_apps/device_apps.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ddp_atmosphere.dart';
import 'ddp_pact_screen.dart';
import 'ddp_widgets.dart';
import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';
import '../../theme/f_route.dart';

class DdpEnemyScreen extends StatefulWidget {
  const DdpEnemyScreen({super.key});

  @override
  State<DdpEnemyScreen> createState() => _DdpEnemyScreenState();
}

/// App distractora detectada en el móvil del usuario.
class _DetectedApp {
  final String label; // nombre real que reporta el sistema
  final Uint8List? icon; // PNG real (icono de la app)
  const _DetectedApp({required this.label, this.icon});
}

class _DdpEnemyScreenState extends State<DdpEnemyScreen> {
  final Set<String> _selected = {};

  static const _apps = [
    'TikTok',
    'Instagram',
    'YouTube',
    'X',
    'Snapchat',
    'Facebook',
    'Reddit',
    'Netflix',
    'Twitch',
    'Discord',
    'Pinterest',
    'WhatsApp',
  ];

  /// Paquetes oficiales (y variantes regionales/lite) por distractora.
  static const Map<String, List<String>> _packages = {
    'TikTok': [
      'com.zhiliaoapp.musically',
      'com.ss.android.ugc.trill',
    ],
    'Instagram': ['com.instagram.android', 'com.instagram.lite'],
    'YouTube': [
      'com.google.android.youtube',
      'com.google.android.youtube.tv',
      'com.google.android.apps.youtube.kids',
      'com.google.android.apps.youtube.music',
      'com.vanced.android.youtube',
      'org.vanced.android.youtube',
    ],
    'X': ['com.twitter.android', 'com.twitter.android.lite'],
    'Snapchat': ['com.snapchat.android'],
    'Facebook': ['com.facebook.katana', 'com.facebook.lite'],
    'Reddit': ['com.reddit.frontpage', 'com.reddit.lite'],
    'Netflix': ['com.netflix.mediaclient', 'com.netflix.mediaclient.lite'],
    'Twitch': ['tv.twitch.android.app', 'tv.twitch.android.viewer'],
    'Discord': ['com.discord'],
    'Pinterest': ['com.pinterest', 'com.pinterest.tlt'],
    'WhatsApp': ['com.whatsapp', 'com.whatsapp.w4b'],
  };

  // ── Detección real (v6.8.5) ──
  final Map<String, _DetectedApp> _detected = {};
  bool _scanning = true;

  @override
  void initState() {
    super.initState();
    _detectInstalledApps();
  }

  /// Escanea las apps instaladas del usuario (con iconos) y cruza con
  /// la lista curada de distractoras. Silencioso si falla: la rejilla
  /// curada siempre está disponible.
  ///
  /// v6.8.7 — FIX de YouTube (y otras pre-instaladas): muchas ROMs
  /// (Samsung, Xiaomi, Huawei) marcan YouTube como app de SISTEMA
  /// (FLAG_SYSTEM). El filtro por defecto del plugin las excluye →
  /// YouTube «no aparece» aunque esté instalada. Pasamos
  /// `includeSystemApps: true` para recibir TODO y filtrar por nuestra
  /// propia lista curada. Esto NO pregunta por apps del sistema que no
  /// nos importan: la intersección con [_packages] deja solo las
  /// 12 distractoras que el usuario puede bloquear.
  Future<void> _detectInstalledApps() async {
    try {
      final apps = await DeviceApps.getInstalledApplications(
        includeSystemApps: true,
        onlyAppsWithLaunchIntent: true,
        includeAppIcons: true,
      );
      if (!mounted) return;
      final byPackage = <String, Application>{};
      for (final a in apps) {
        byPackage[a.packageName] = a;
      }
      final found = <String, _DetectedApp>{};
      _packages.forEach((name, pkgs) {
        for (final p in pkgs) {
          final a = byPackage[p];
          if (a != null) {
            found[name] = _DetectedApp(
              label: a.appName,
              icon: a.icon,
            );
            break;
          }
        }
      });
      setState(() {
        _detected.addAll(found);
        _scanning = false;
      });
    } catch (_) {
      // Sin permiso de paquetes o plugin no disponible (tests): la
      // rejilla curada funciona igual, solo que sin detección.
      if (mounted) setState(() => _scanning = false);
    }
  }

  /// Orden con SIGNIFICADO: primero el enemigo REAL (lo instalado en
  /// el móvil del usuario), luego la lista curada restante.
  List<String> get _appsSorted {
    if (_detected.isEmpty) return _apps;
    final installed =
        _apps.where((n) => _detected.containsKey(n)).toList();
    final rest = _apps.where((n) => !_detected.containsKey(n)).toList();
    return [...installed, ...rest];
  }

  void _toggle(String name) {
    setState(() {
      if (_selected.contains(name)) {
        _selected.remove(name);
      } else {
        _selected.add(name);
      }
    });
  }

  Future<void> _seal() async {
    // Persistir la selección para el módulo de bloqueo (futuro).
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'ddp_enemies_blocked', jsonEncode(_selected.toList()));
      // v6.8.4: fase 'pact' — reanudar aquí si la activity se recrea.
      await prefs.setString('ddp_onboarding_phase', 'pact');
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).push(
      FadeRoute(builder: (_) => const DdpPactScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSel = _selected.isNotEmpty;
    final detectedCount = _detected.length;
    return Scaffold(
      backgroundColor: DdpColors.bg,
      // v6.8.2 — atmósfera del prototipo (glow + grano).
      body: DdpAtmosphere(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('EL ENEMIGO', style: DdpType.kickerGlow),
              const SizedBox(height: 14),
              Text('¿Hay alguna que le haga daño?', style: DdpType.h2),
              const SizedBox(height: 10),
              Text(
                _scanning
                    ? 'Buscando en su móvil qué apps distractoras tiene '
                        'instaladas…\n\nLas grandes —TikTok, Instagram, '
                        'YouTube, WhatsApp— ya vienen con 3 pases al día. '
                        'Marque solo la que merezca bloqueo total.'
                    : detectedCount > 0
                        ? 'Detectadas $detectedCount en su móvil — van '
                            'primero y con su icono real.\n\nLas grandes '
                            'vienen con 3 pases al día; no las marque. '
                            'Marque solo la que merezca bloqueo total: ni '
                            'pases, ni excusa. Puede quitarla cuando quiera.'
                        : 'Las grandes —TikTok, Instagram, YouTube, '
                            'WhatsApp, los juegos— ya vienen con 3 pases al '
                            'día. No las marque.\n\nMarque solo la que '
                            'merezca bloqueo total: ni pases, ni excusa. '
                            'Puede quitarla cuando quiera.',
                style: DdpType.sub,
              ),
              const SizedBox(height: 16),
              // ── Rejilla 3×4 (detectadas primero) ──
              Expanded(
                child: GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.94,
                  children: [
                    // v14.29 · LA CELDA EN SU CAPA: ValueKey estable
                    // (el elemento se REUSA al reordenar) + su propio
                    // RepaintBoundary — al llegar la detección la
                    // rejilla reordena componiendo capas, sin re-
                    // rasterizar los 12 iconos de golpe (el tirón).
                    for (final name in _appsSorted)
                      RepaintBoundary(
                        key: ValueKey('enemy-$name'),
                        child: _enemyTile(name),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // ── Botón fantasma / sólido ──
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: hasSel ? DdpColors.fg : Colors.transparent,
                  border: Border.all(
                    color: hasSel ? DdpColors.fg : DdpColors.border,
                    width: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: hasSel
                      ? const [
                          BoxShadow(
                              color: Color(0x2EEDEDED),
                              blurRadius: 24,
                              spreadRadius: -8),
                        ]
                      : null,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _seal,
                    borderRadius: BorderRadius.circular(2),
                    child: Center(
                      child: Text(
                        hasSel
                            ? 'BLOQUEO TOTAL (${_selected.length})'
                            : 'NINGUNA, DE MOMENTO →',
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 2.5,
                          color: hasSel ? DdpColors.bg : DdpColors.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _enemyTile(String name) {
    final sel = _selected.contains(name);
    final detected = _detected[name];
    final isInstalled = detected != null;
    return GestureDetector(
      onTap: () => _toggle(name),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: sel
                ? [Color(0x991A0E05), FColors.scrim(0.3)]
                : isInstalled
                    ? [FColors.flameAt(0.03), FColors.scrim(0.15)]
                    : [FColors.mist(0.01), FColors.scrim(0.15)],
          ),
          color: DdpColors.card,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(
            color: sel
                ? DdpColors.rescalo
                : isInstalled
                    ? FColors.flameAt(0.2)
                    : DdpColors.borderHair,
            width: 0.5,
          ),
          boxShadow: sel
              ? [
                  BoxShadow(
                      color: Color(0x59E0421B),
                      blurRadius: 32,
                      spreadRadius: -6),
                  BoxShadow(
                      color: Color(0x40E0421B),
                      blurRadius: 0,
                      spreadRadius: 1),
                ]
              : isInstalled
                  ? [
                      BoxShadow(
                          color: FColors.flameAt(0.1),
                          blurRadius: 18,
                          spreadRadius: -6),
                      BoxShadow(
                          color: FColors.scrim(0.6),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                          spreadRadius: -10),
                    ]
                  : [
                      BoxShadow(
                          color: FColors.scrim(0.6),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                          spreadRadius: -10),
                    ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            // Icono: REAL si está instalada, artesanal si no.
            Container(
              decoration: sel
                  ? BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                            color: FColors.flameAt(0.45), blurRadius: 6),
                      ],
                    )
                  : null,
              child: _tileIcon(name, detected, sel),
            ),
            const SizedBox(height: 8),
            Text(
              isInstalled ? detected.label : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 10,
                fontWeight: sel ? FontWeight.w500 : FontWeight.w400,
                letterSpacing: 0.2,
                height: 1.2,
                color: sel
                    ? DdpColors.fg
                    : isInstalled
                        ? DdpColors.fg
                        : DdpColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            // Sello «EN SU MÓVIL» para las detectadas de verdad.
            // v6.1.0 (PULIDO): el registro del bautismo es USTED
            // ceremonial — el sello acompaña (era «EN TU MÓVIL»,
            // reliquia del prototipo; la regla del canon manda en
            // ceremonias y el bautismo lo es).
            if (isInstalled && !sel)
              Text(
                'EN SU MÓVIL',
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 8,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.2,
                  height: 1.1,
                  color: FColors.emberAt(0.7),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tileIcon(String name, _DetectedApp? detected, bool sel) {
    if (detected?.icon != null) {
      // Icono REAL de la app del usuario (decode barato: 30px).
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.memory(
          detected!.icon!,
          width: 30,
          height: 30,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => _drawnIcon(name, sel),
        ),
      );
    }
    return _drawnIcon(name, sel);
  }

  Widget _drawnIcon(String name, bool sel) {
    return DdpEnemyIcon(
      name: name,
      color: sel
          ? DdpColors.fireBright
          : _detected.containsKey(name)
              ? FColors.ink2
              : DdpColors.deep,
    );
  }
}
