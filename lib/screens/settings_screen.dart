// lib/screens/settings_screen.dart
// ─────────────────────────────
// v1.4.7: traducción 1:1 del SettingsOverlay de la preview web (page.tsx).
// Estructura: padding 60px 28px 32px, header "AJUSTES" letterSpacing 4,
// secciones ENFOQUE / ESTILO / CUENTA con cajas border 0.5px solid #1F1F1F.

import 'dart:io';
import 'fire_discovery_screen.dart';
import 'rescue_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/entitlement_service.dart';
import '../services/feature_flags.dart';
import '../services/near_miss.dart';
import '../services/rank_service.dart';
import 'week_review_screen.dart';
import '../services/fire_service.dart';
import '../services/secure_settings_service.dart';
import '../services/haptic_service.dart';
import '../services/audio_fade_service.dart';
import '../services/notario_service.dart';
import 'about_creator_screen.dart';
import 'blacklist_editor_screen.dart';
import 'escudo_screen.dart';
import 'favorite_apps_editor_screen.dart';
import 'liga_screen.dart'; // v8.0.0: la liga es el canon v37.20
import '../services/visual_prefs_service.dart';
import '../widgets/photo_frame.dart';
import '../theme/fuego_tokens.dart';
import '../theme/f_route.dart';
import '../services/app_version.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // v1.4.7: estado de los selectores (igual que useState de la preview).
  String _viewMode = 'lumina'; // 'estoic' | 'alchemical' | 'lumina'
  String _firePosition = 'top_right'; // 'center' | 'top_right'
  String _phraseStyle = 'chinese_rocks'; // 'spartan' | 'chinese_rocks'
  // v2.3.0 BUG 5: intensidad de vibración del peaje.
  VibrationIntensity _vibrationIntensity = VibrationIntensity.media;
  // v2.9.12: dev mode oculto — 7 toques en el número de versión.
  bool _devMode = false;
  int _versionTapCount = 0;

  // v8.0.0 «LA CASA ENTERA» · EL HUB DE LA .88: hub → visual/funciones.
  String _mode = 'hub'; // 'hub' | 'visual' | 'funciones'
  // v14.33 · el toggle de prueba del amanecer.
  bool _amanecerTest = false;
  String _phraseRest = 'velo'; // velo | visible (r88)

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() {
          _phraseRest = p.getString('fuego_phrase_rest') ?? 'velo';
        });
      }
    });
  }

  // v6.0.5 (Sprint T6): LA VERSIÓN VERDADERA. El indicador existía
  // «para que el usuario verifique que tiene el último APK»… y
  // llevaba congelado en v5.10.0 desde el UMBRAL: un detector de
  // versiones viejas que mentía sobre la suya propia. Ahora vive
  // aquí como CONSTANTE única y el QA del sprint (qa_sprint_t.py T6)
  // verifica que coincide con pubspec.yaml — que no vuelva a
  // envejecer en silencio.
  // v17.8.0 · LA VOZ ÚNICA: AppVersion.appVersion (mismo commit que
  // pubspec.yaml — el banco lo exige test/rescate_total_v1780_test.dart).
  static const String _kAppVersion = AppVersion.appVersion;

  @override
  void initState() {
    super.initState();
    // Cargar intensidad persistida.
    HapticService.load().then((_) {
      if (mounted) {
        setState(() => _vibrationIntensity = HapticService.current);
      }
    });
    // v14.33 · el toggle de prueba del amanecer.
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => _amanecerTest = p.getBool('amanecer.test') ?? false);
      }
    });
    // v2.9.13: sincronizar estado inicial con FireService.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fire = context.read<FireService>();
      setState(() {
        _viewMode = fire.viewMode;
        _firePosition = fire.firePosition;
        _phraseStyle = fire.phraseStyle;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final fire = Provider.of<FireService>(context);
    final lbFrozen = fire.leaderboardFrozen;
    final lbHours = fire.leaderboardFrozenRemaining.inHours;
    final lbMins = fire.leaderboardFrozenRemaining.inMinutes % 60;

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // ─── .st-bar — la barra pegadiza de la .88 ───
            _buildStBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(28, 6, 28, 32),
                children: [
                  if (_mode == 'hub') ..._buildHub(),
                  if (_mode == 'visual') ..._buildVisual(fire, lbFrozen, lbHours, lbMins),
                  if (_mode == 'funciones') ..._buildFunciones(fire, lbFrozen, lbHours, lbMins),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════ EL HUB DE LA .88 ═════════
  List<Widget> _buildHub() {
    return [
      const SizedBox(height: 14),
      // ─── .st-hub-grid — los DOS tiles del canon ───
      SizedBox(
        height: 190,
        child: Row(
          children: [
            Expanded(
              child: _StTile(
                title: 'VISUAL',
                onTap: () => setState(() => _mode = 'visual'),
                art: _VisualArt(),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: _StTile(
                title: 'FUNCIONES',
                onTap: () => setState(() => _mode = 'funciones'),
                art: _FuncionesArt(),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _settingRow(
        title: 'Sobre el creador',
        subtitle: 'Filosofía y notas de versión',
        onTap: () {
          Navigator.of(context).push(
            FadeRoute(builder: (_) => const AboutCreatorScreen()),
          );
        },
      ),
      const SizedBox(height: 12),
      _buildVersion(),
    ];
  }

  // ═════════ VISUAL — la casa que se ve ═════════
  List<Widget> _buildVisual(FireService fire, bool lbFrozen, int lbHours, int lbMins) {
    return [
      const SizedBox(height: 4),

      // ─── LA FOTO — el estudio del encuadre ───
      _sectionLabel('LA FOTO'),
      _settingBox(
        title: 'Tu foto',
        subtitle: 'El marco y el llenado — el estudio de la .88',
        child: Column(
          children: [
            // .st-photo-stage — la foto viva con su marco
            _PhotoStage(),
            const SizedBox(height: 12),
            // .st-frame-controls — el picker de marcos
            _FrameControls(onChanged: () => setState(() {})),
            const SizedBox(height: 12),
            // .st-fill-row — NORMAL / GRANDE
            _FillRow(onChanged: () => setState(() {})),
          ],
        ),
      ),
      const SizedBox(height: 12),

      // ─── LA FRASE — velo o siempre visible ───
      _settingBox(
        title: 'La frase',
        subtitle: _phraseRest == 'velo'
            ? 'Duerme tras el velo — despierta al buscar tus apps (la ley .88)'
            : 'Tu frase, siempre visible — la casa clásica',
        child: _segmentedSelector(
          options: [
            ('velo', 'TRAS EL VELO'),
            ('visible', 'SIEMPRE'),
          ],
          value: _phraseRest,
          onSelected: (v) async {
            setState(() => _phraseRest = v);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('fuego_phrase_rest', v);
          },
        ),
      ),
      const SizedBox(height: 12),

      // ─── EL TEMA — las diez casas ───
      _settingBox(
        title: 'El tema',
        subtitle: 'La temperatura de la casa — del negro puro al papel',
        child: _ThemeSwatches(onChanged: () => setState(() {})),
      ),
      const SizedBox(height: 12),

      // ─── LA TIPOGRAFÍA — las tres voces ───
      _settingBox(
        title: 'La tipografía',
        subtitle: 'Cada voz con su talla de fábrica',
        child: _VoiceRows(onChanged: () => setState(() {})),
      ),
      const SizedBox(height: 12),

      // ─── (migrado) Vista / posición / frase ───
      _settingBox(
        title: 'Vista del Fuego',
        subtitle: _viewModeSubtitle(_viewMode),
        child: _segmentedSelector(
          options: [
            ('estoic', 'Estoic'),
            ('alchemical', 'Alquímica'),
            ('lumina', 'Lumina'),
          ],
          value: _viewMode,
          onSelected: (v) {
            setState(() => _viewMode = v);
            context.read<FireService>().setViewMode(v);
          },
        ),
      ),
      const SizedBox(height: 12),
      _settingBox(
        title: 'Posición del Fuego',
        subtitle: _firePosition == 'top_right'
            ? 'Esquina superior derecha (al lado de la hora)'
            : 'Centro superior (40% reducido, la home respira)',
        child: _segmentedSelector(
          options: [
            ('center', 'Centro'),
            ('top_right', 'Esquina'),
          ],
          value: _firePosition,
          onSelected: (v) {
            setState(() => _firePosition = v);
            context.read<FireService>().setFirePosition(v);
          },
        ),
      ),
      const SizedBox(height: 12),
      _settingBox(
        title: 'Estilo de la Frase',
        subtitle: _phraseStyle == 'chinese_rocks'
            ? 'Bebas Neue Rugged · condensada con grano (default)'
            : 'Espartana · ultra-gorda w900',
        child: _segmentedSelector(
          options: [
            ('spartan', 'SPARTAN'),
            ('chinese_rocks', 'C.ROCKS'),
          ],
          value: _phraseStyle,
          onSelected: (v) {
            setState(() => _phraseStyle = v);
            context.read<FireService>().setPhraseStyle(v);
          },
          isBold: true,
        ),
      ),
      _buildVersion(),
    ];
  }

  // ═════════ FUNCIONES — la casa que obra ═════════
  List<Widget> _buildFunciones(FireService fire, bool lbFrozen, int lbHours, int lbMins) {
    return [
      // ─── ENFOQUE ───
      _sectionLabel('ENFOQUE'),

            // v15.1.0 (§7 MISIÓN) · EL DESCUBRIMIENTO DEL FUEGO: la
            // guía del sistema económico con los números REALES de
            // FireEconomy (misión §7.2: «no inventes X»).
            _settingBox(
              title: 'El Fuego · cómo funciona',
              subtitle:
                  'Qué es, cómo se gana y la recompensa mínima real de '
                  'cada bloque de foco.',
              onTap: () {
                Navigator.of(context).push(
                  FadeRoute(
                      builder: (_) => const FireDiscoveryScreen()),
                );
              },
            ),
            const SizedBox(height: 12),

            // Grayscale del launcher (capa A, sin permisos)
            _settingBox(
              title: 'Escala de grises del launcher',
              subtitle:
                  'Se activa automáticamente con el Modo Monje. Sin permisos especiales.',
            ),
            const SizedBox(height: 12),

            // Grayscale de todo el sistema (capa D, abre Ajustes)
            _settingBox(
              title: 'Escala de grises de todo el sistema',
              subtitle: 'Abre Ajustes de Android. Sin permisos especiales.',
              onTap: () async {
                await SecureSettingsService.openColorCorrectionSettings();
              },
            ),
            const SizedBox(height: 12),

            // v2.3.0 BUG 5: Vibración del Peaje — selector Baja/Media/Alta.
            _settingBox(
              title: 'Vibración del Peaje',
              subtitle: _vibrationSubtitle(_vibrationIntensity),
              child: _segmentedSelector(
                options: [
                  ('baja', 'Baja'),
                  ('media', 'Media'),
                  ('alta', 'Alta'),
                ],
                value: _vibrationIntensityToString(_vibrationIntensity),
                onSelected: (v) async {
                  final intensity = _stringToVibrationIntensity(v);
                  setState(() => _vibrationIntensity = intensity);
                  await HapticService.setIntensity(intensity);
                  // Vibración de prueba para que el usuario sienta el cambio.
                  HapticService.impact();
                },
              ),
            ),
            const SizedBox(height: 12),

            // v15.0.1 · §5 · EL AMANECER · SIMULACIÓN REAL (reparado):
            // antes el toggle solo sembraba la preferencia para el
            // PRÓXIMO arranque — un botón que no simulaba nada. Ahora,
            // al encender, congela YA la cosecha de muestra con la
            // MISMA lógica del amanecer de verdad (forzarAmanecerPrueba
            // → punto de sangre → cinemática → vuelo → rodillo → cobro
            // al deshielo), y al apagar la cancela sin cobro.
            _settingBox(
              title: 'El Amanecer · simulación',
              subtitle: _amanecerTest
                  ? 'ENCENDIDO: la cosecha de muestra está armada — al '
                      'volver a la casa, el punto rojo sobre la llama '
                      'abre la cinemática del alba. Apágalo para '
                      'cancelarla.'
                  : 'Apagado. Enciéndelo para simular el amanecer AHORA '
                      'con la lógica real (cosecha de muestra, sin '
                      'tocar tus datos).',
              child: Switch(
                value: _amanecerTest,
                onChanged: (v) async {
                  final prefs = await SharedPreferences.getInstance();
                  setState(() => _amanecerTest = v);
                  await prefs.setBool('amanecer.test', v);
                  if (v) {
                    // v15.0.1 · la simulación REAL, en el acto: la
                    // misma ruta de datos y teatro del amanecer diario.
                    context.read<FireService>().forzarAmanecerPrueba();
                  } else {
                    // Apagar = cancelar la cosecha armada (sin cobro,
                    // sin estado residual).
                    context.read<FireService>().cancelarAmanecerPrueba();
                  }
                },
              ),
            ),
            const SizedBox(height: 12),

            // v2.5.13: Sección PERMISOS — comprobar y activar cada permiso.
            // v2.8.2: añadir banner de estado global + botón de diagnóstico.
            _sectionLabel('PERMISOS'),

            // v2.8.2: Banner de estado global de permisos.
            // Carga los 4 permisos en paralelo y muestra un resumen.
            _PermissionStatusBanner(),

            const SizedBox(height: 12),

            // v2.9.3: "Acceso de Uso" eliminado — NO se usa. AccessibilityService
            // hace la detección. Mostrarlo confundía al usuario.
            // v5.2.0 (LA DEMOLICIÓN): la historia se invierte — el
            // AccessibilityService ya NO existe y el ACCESO DE USO es
            // el árbitro: alimenta a EL MURO y testifica la liga.

            // Acceso de uso (EL MURO + testigo de la liga).
            FutureBuilder<bool>(
              future: NotarioService.hasPermission(),
              builder: (context, snapshot) {
                // v6.6.0 (LA BRASA · FALSO NEGATIVO): un canal roto
                // pintaba «Inactivo» CON el permiso concedido — la
                // fila de permiso más crítica de la app mintiendo.
                // Sin datos: neutro honesto, jamás «Inactivo».
                final isUnknown =
                    !snapshot.hasData || snapshot.hasError;
                final isEnabled = snapshot.data ?? false;
                return _settingRow(
                  title: 'Acceso de uso · EL MURO',
                  subtitle: isUnknown
                      ? 'No se pudo comprobar · toca para revisarlo'
                      : isEnabled
                          ? 'Activo · guardián y testigo de la liga en marcha'
                          : 'Inactivo · sin él no hay muro ni liga',
                  subtitleColor: isUnknown
                      ? FColors.ink2
                      : isEnabled
                          ? FColors.leafSoft
                          : FColors.ash,
                  onTap: () async {
                    await NotarioService.openSettings();
                  },
                );
              },
            ),
            const SizedBox(height: 12),

            // Mostrar sobre otras apps (Overlay).
            FutureBuilder<bool>(
              future: AudioFadeService.hasOverlayPermission(),
              builder: (context, snapshot) {
                // v6.6.0 (LA BRASA · FALSO NEGATIVO): mismo guard que
                // el Notario — error de canal ≠ permiso denegado.
                final isUnknown =
                    !snapshot.hasData || snapshot.hasError;
                final hasOverlay = snapshot.data ?? false;
                return _settingRow(
                  title: 'Mostrar sobre otras apps',
                  subtitle: isUnknown
                      ? 'No se pudo comprobar · toca para revisarlo'
                      : hasOverlay
                          ? 'Activo · velo negro del Dopamine Fade'
                          : 'Inactivo · necesario para el fade visual',
                  subtitleColor: isUnknown
                      ? FColors.ink2
                      : hasOverlay
                          ? FColors.leafSoft
                          : FColors.ash,
                  onTap: () async {
                    await AudioFadeService.requestOverlayPermission();
                  },
                );
              },
            ),
            const SizedBox(height: 12),

            // v4.6.0: fila WRITE_SETTINGS ELIMINADA — el brillo del sistema
            // ya no se toca jamás (fix del oscurecimiento persistente).
            // El velo (overlay) hace el oscurecimiento visual del fade.

            // ─── ESTILO ───
            _sectionLabel('ESTILO'),

            // Vista del Fuego
            _settingBox(
              title: 'Vista del Fuego',
              subtitle: _viewModeSubtitle(_viewMode),
              child: _segmentedSelector(
                options: [
                  ('estoic', 'Estoic'),
                  ('alchemical', 'Alquímica'),
                  ('lumina', 'Lumina'),
                ],
                value: _viewMode,
                onSelected: (v) {
                  setState(() => _viewMode = v);
                  context.read<FireService>().setViewMode(v);
                },
              ),
            ),
            const SizedBox(height: 12),

            // Posición del Fuego
            _settingBox(
              title: 'Posición del Fuego',
              subtitle: _firePosition == 'top_right'
                  ? 'Esquina superior derecha (al lado de la hora)'
                  : 'Centro superior (40% reducido, la home respira)',
              child: _segmentedSelector(
                options: [
                  ('center', 'Centro'),
                  ('top_right', 'Esquina'),
                ],
                value: _firePosition,
                onSelected: (v) {
                  setState(() => _firePosition = v);
                  context.read<FireService>().setFirePosition(v);
                },
              ),
            ),
            const SizedBox(height: 12),

            // Estilo de la Frase
            _settingBox(
              title: 'Estilo de la Frase',
              subtitle: _phraseStyle == 'chinese_rocks'
                  ? 'Bebas Neue Rugged · condensada con grano (default)'
                  : 'Espartana · ultra-gorda w900',
              child: _segmentedSelector(
                options: [
                  ('spartan', 'SPARTAN'),
                  ('chinese_rocks', 'C.ROCKS'),
                ],
                value: _phraseStyle,
                onSelected: (v) {
                  setState(() => _phraseStyle = v);
                  context.read<FireService>().setPhraseStyle(v);
                },
                isBold: true,
              ),
            ),

            // ─── CUENTA ───
            _sectionLabel('CUENTA'),

            // Altar del Fuego (Leaderboard)
            _settingRow(
              title: 'Altar del Fuego',
              subtitle: lbFrozen
                  ? 'Congelado · ${lbHours}h ${lbMins}m'
                  : 'Tablón semanal global',
              subtitleColor: lbFrozen ? FColors.ash : FColors.ink2,
              disabled: lbFrozen,
              onTap: () {
                Navigator.of(context).push(
                  // v14.63 · PuertaRoute: entrada y salida de la Liga
                  // con el idioma de la puerta (salida al swipe →).
                  PuertaRoute(builder: (_) => const LigaScreen()),
                );
              },
            ),
            const SizedBox(height: 12),

            // Aplicaciones del escritorio
            _settingRow(
              title: 'Aplicaciones del escritorio',
              subtitle: 'Configura tus 4 apps esenciales',
              onTap: () {
                Navigator.of(context).push(
                  FadeRoute(
                      builder: (_) => const FavoriteAppsEditorScreen()),
                );
              },
            ),
            const SizedBox(height: 12),

            // v15.9.3 · EL CÓDIGO DE RESCATE — la cuenta de papel del
            // Director: exportar/importar la casa en un código FUEGO-…
            _settingRow(
              title: 'Código de rescate',
              subtitle: 'Guarda tu casa en papel · restáurala en otro móvil',
              onTap: () {
                Navigator.of(context).push(
                  FadeRoute(builder: (_) => const RescueScreen()),
                );
              },
            ),
            const SizedBox(height: 12),

            // v2.8.6: "Lista de apps bloqueadas" — bloqueo permanente.
            _settingRow(
              title: 'Lista de apps bloqueadas',
              subtitle: fire.blacklist.isEmpty
                  ? 'Ninguna app bloqueada · toca para gestionar'
                  : '${fire.blacklist.length} apps bloqueadas · toca para gestionar',
              onTap: () {
                Navigator.of(context).push(
                  FadeRoute(
                      builder: (_) => const BlacklistEditorScreen()),
                );
              },
            ),
            const SizedBox(height: 12),

            // v14.63 · EL ESCUDO DE RED — dominios bloqueados en TODOS
            // los navegadores (la investigación del §4 hecha carne).
            // v17.7 · LA EXCLUSIÓN REAL DE VPN: la fila del Escudo de
            // Red no se enseña en este build (el servicio vive retirado
            // en backup_vpn/ — ver lib/services/feature_flags.dart).
            if (FeatureFlags.enableVpnFeature)
              _settingRow(
                title: 'El Escudo de Red',
                subtitle:
                    'Bloquea webs concretas en Chrome y todos los navegadores',
                onTap: () {
                  Navigator.of(context).push(
                    FadeRoute(builder: (_) => const EscudoScreen()),
                  );
                },
              ),
            const SizedBox(height: 12),

            // Sobre el creador (extra, igual que preview tendría)
            _settingRow(
              title: 'Sobre el creador',
              subtitle: 'Filosofía y notas de versión',
              onTap: () {
                Navigator.of(context).push(
                  FadeRoute(builder: (_) => const AboutCreatorScreen()),
                );
              },
            ),
            const SizedBox(height: 12),

            // v2.9.12: Dev mode — solo visible tras 7 toques en versión.
            // v15.9.2: en RELEASE ni 70 toques — la Consola del
            // Fundador no viaja al build de producción (Play).
            if (_devMode && !kReleaseMode)
              _settingRow(
                // v15.9.2 · orden del Director: probar la regeneración
                // de pases sin esperar a las 04:00.
                title: 'DEV: Reiniciar pases agotados',
                subtitle: 'Pases usados hoy → 0 · sin esperar a las 04:00',
                onTap: () {
                  final fire = Provider.of<FireService>(context, listen: false);
                  fire.devResetPasses();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('DEV: pases libres otra vez (3/3)'),
                      backgroundColor: FColors.leaf,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            if (_devMode && !kReleaseMode)
              _settingRow(
                title: 'DEV: Forzar Peaje (4º intento)',
                subtitle: 'Establece pases a 3/3 · la próxima app restringida = Peaje',
                onTap: () async {
                  final fire = Provider.of<FireService>(context, listen: false);
                  await fire.devForcePeaje();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                      content: Text('DEV: 3/3 pases usados · próximo intento = Peaje'),
                      backgroundColor: FColors.warnDim,
                      duration: Duration(seconds: 3),
                    ),
                  );
                },
              ),
            // v5.10.0 EL UMBRAL: consola del Fundador — probar/conceder
            // premium en este dispositivo mientras el umbral duerme.
            if (_devMode)
              _settingRow(
                title: 'DEV: Consola del Fundador',
                subtitle: 'PRO de prueba · estado del UMBRAL (50.000) · mérito',
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => const _FounderConsoleDialog(),
                  );
                },
              ),
            // v15.9.4 · ORDEN DEL DIRECTOR: reiniciar pases agotados
            // (desarrollo — el dueño de la casa manda en su casa).
            if (_devMode)
              _settingRow(
                title: 'DEV: Reiniciar pases agotados',
                subtitle: 'Devuelve al banco los pases gastados hoy',
                onTap: () async {
                  final fire = Provider.of<FireService>(context, listen: false);
                  await fire.devReiniciarPases();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pases reiniciados.')),
                    );
                  }
                },
              ),
            // v14.49 · EL RITUAL DE LA SEMANA — el cine de los lunes
            // (orden del Director: «dame un botón de desarrollador
            // para activarlo y ver cómo funciona»). Proyecta el
            // ritual YA: con la cosecha real congelada si la hay, o
            // una semana de muestra para VERLO entero.
            if (_devMode)
              _settingRow(
                title: 'DEV: El Ritual de la Semana',
                subtitle: 'El cine de lo ganado esta semana · tal cual el original',
                onTap: () {
                  final fire = Provider.of<FireService>(context, listen: false);
                  Navigator.of(context).push(
                    CeremonyRoute(
                      builder: (_) => WeekReviewScreen(
                        data: _devDatosSemana(fire),
                        onSeen: () {},
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 12),

            // v2.9.6: Desactivar PiP de apps de vídeo (solución 100% fiable).
            // Abre Ajustes → Picture-in-Picture de YouTube para que el usuario
            // pueda revocar el permiso. Sin PiP, el vídeo no puede seguir
            // reproduciéndose en flotante tras la expulsión.
            _settingRow(
              title: 'Desactivar PiP de YouTube',
              subtitle: 'Evita que el vídeo siga flotando tras expulsar',
              onTap: () async {
                await AudioFadeService.openPipSettings('com.google.android.youtube');
              },
            ),
            const SizedBox(height: 12),

            _settingRow(
              title: 'Desactivar PiP de TikTok',
              subtitle: 'Evita que el vídeo siga flotando tras expulsar',
              onTap: () async {
                await AudioFadeService.openPipSettings('com.zhiliaoapp.musically');
              },
            ),
            const SizedBox(height: 12),

            _settingRow(
              title: 'Desactivar PiP de Instagram',
              subtitle: 'Evita que Reels siga flotando tras expulsar',
              onTap: () async {
                await AudioFadeService.openPipSettings('com.instagram.android');
              },
            ),

            const SizedBox(height: 24),

                        const SizedBox(height: 24),
      _buildVersion(),
    ];
  }

  /// v14.49 · Los datos del ritual DEV — la cosecha real si la
  /// semana cerró con fuego; si no, una semana de muestra (el cine
  /// se ve ENTERO igual: es una prueba, no una mentira — lo ganado
  /// de verdad ya lo contará el lunes).
  WeekReviewData _devDatosSemana(FireService fire) {
    final snap = fire.weekSnapshot;
    final rank = RankService.rankFor(fire.streakDays) ?? kFireRanks.first;
    final seal = RankService.instance.sealDateFor(rank.name);
    const meses = [
      'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
      'JUL', 'AGO', 'SEP', 'OCT', 'NOV', 'DIC'
    ];
    final real = snap != null && (((snap['fire'] as num?) ?? 0) > 0);
    final weekStartMs = real
        ? ((snap['weekStart'] as num?)?.toInt() ?? 0)
        : DateTime.now()
            .subtract(Duration(days: DateTime.now().weekday - 1))
            .millisecondsSinceEpoch;
    var rango = '';
    if (weekStartMs > 0) {
      final start = DateTime.fromMillisecondsSinceEpoch(weekStartMs);
      final end = start.add(const Duration(days: 6));
      rango = '${start.day}–${end.day} ${meses[start.month - 1]}';
    }
    return WeekReviewData(
      weekFire: real ? (snap!['fire'] as num).toInt() : 86,
      wallsResisted: real ? (snap!['walls'] as num?)?.toInt() ?? 0 : 23,
      cleanDays: real ? (snap!['cleanDays'] as num?)?.toInt() ?? 0 : 6,
      streakDays: fire.streakDays,
      rankName: rank.name,
      rankColor: Color(rank.colorValue),
      sealDate: seal != null ? RankService.sealShortFormat(seal) : '',
      flameSeed: fire.effectiveFlameSeed,
      crownColor: fire.flameCrownColor,
      midColor: fire.flameMidColor,
      coreColor: fire.flameCoreColor,
      emberColor: fire.flameParticleColor,
      dateRangeLabel: rango,
      nearMiss: WeekNearMiss.forWeek(
        cleanDays: real ? (snap!['cleanDays'] as num?)?.toInt() ?? 0 : 6,
        brasaEarned: real ? (snap!['brasa'] as bool?) ?? false : false,
      ),
    );
  }

  // ─── .st-version — el sello de la casa (7 toques = dev) ───
  Widget _buildVersion() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _versionTapCount++;
        if (!kReleaseMode && _versionTapCount >= 7 && !_devMode) {
          setState(() => _devMode = true);
          FireService.devModeEnabled = true;
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Modo desarrollador activado'),
                backgroundColor: FColors.warnDim,
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Dopamine Detox Phone v$_kAppVersion · LA CASA ENTERA',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 10,
            fontWeight: FontWeight.w400,
            color: FColors.border,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  // ─── .st-bar — la barra pegadiza (back + título + gemelo) ───
  Widget _buildStBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [FColors.bg, FColors.bg.withValues(alpha: 0)],
        ),
      ),
      child: Row(
        children: [
          // .st-bar-back — círculo 34×34
          GestureDetector(
            onTap: () {
              if (_mode == 'hub') {
                Navigator.of(context).pop();
              } else {
                setState(() => _mode = 'hub');
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: FColors.hairline, width: 0.5),
              ),
              child: Icon(
                _mode == 'hub' ? Icons.close : Icons.arrow_back_ios_new,
                size: 13,
                color: FColors.ink2,
              ),
            ),
          ),
          // .st-bar-title — centrado 11 ls4 ink2
          Expanded(
            child: Text(
              _mode == 'hub'
                  ? 'AJUSTES'
                  : _mode == 'visual'
                      ? 'VISUAL'
                      : 'FUNCIONES',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 4,
                color: FColors.ink2,
              ),
            ),
          ),
          // .st-bar-spacer — el gemelo del back
          const SizedBox(width: 34),
        ],
      ),
    );
  }

  // ─── Widgets auxiliares (traducción 1:1 del CSS de la preview) ──

  Widget _sectionLabel(String label) {
    // <div fontSize: 11, fontWeight: 400, letterSpacing: 2, color: #4A4A4A, margin: 12px 0 8px (o 20px arriba)>
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        label,
        style:       TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 2,
          color: FColors.ink3,
        ),
      ),
    );
  }

  Widget _settingBox({
    required String title,
    required String subtitle,
    Widget? child,
    VoidCallback? onTap,
  }) {
    // <div border: 0.5px solid #1F1F1F, padding: 16px 14px, marginBottom: 12>
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style:       TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: FColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style:       TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: FColors.ink2,
          ),
        ),
        if (child != null) ...[
          const SizedBox(height: 12),
          child,
        ],
      ],
    );
    if (onTap == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.hairline, width: 0.5),
        ),
        child: content,
      );
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.hairline, width: 0.5),
        ),
        child: content,
      ),
    );
  }

  Widget _settingRow({
    required String title,
    required String subtitle,
    Color? subtitleColor,
    bool disabled = false,
    VoidCallback? onTap,
  }) {
    // <div border: 0.5px solid #1F1F1F, padding: 14px, display: flex, justify-content: space-between>
    return InkWell(
      onTap: disabled ? null : onTap,
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: FColors.hairline, width: 0.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style:       TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w300,
                        color: FColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: subtitleColor ?? FColors.ink2,
                      ),
                    ),
                  ],
                ),
              ),
                    Text(
                '↗',
                style: TextStyle(
                  fontSize: 14,
                  color: FColors.ink3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segmentedSelector({
    required List<(String, String)> options,
    required String value,
    required ValueChanged<String> onSelected,
    bool isBold = false,
  }) {
    // <div display: flex, gap: 8>
    //   <div flex: 1, padding: 10px 0, textAlign: center,
    //    border: 0.5px solid (selected ? #EDEDED : #2A2A2A),
    //    color: (selected ? #0B0B0B : #8A8A8A),
    //    background: (selected ? #EDEDED : transparent),
    //    fontSize: 10, fontWeight: 400, letterSpacing: 1.5,
    //    textTransform: uppercase>
    return Row(
      children: options.map((opt) {
        final (key, label) = opt;
        final selected = key == value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
                right: key == options.last.$1 ? 0 : 8),
            child: GestureDetector(
              onTap: () => onSelected(key),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selected
                        ? FColors.ink
                        : FColors.hairline,
                    width: 0.5,
                  ),
                  color: selected
                      ? FColors.ink
                      : Colors.transparent,
                ),
                child: Text(
                  label.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    // v5.4 SORA TOTAL: w900 no existe en Sora (máx. 800;
                    // caía en fallback silencioso). Bold real (700) ya
                    // viaja en el APK — a 10 px con tracking 1.5 es la
                    // voz correcta para una pestaña seleccionada.
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                    letterSpacing: 1.5,
                    color: selected
                        ? FColors.bg
                        : FColors.ink2,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _viewModeSubtitle(String mode) {
    switch (mode) {
      case 'alchemical':
        return 'Alquímica · partículas orgánicas y cel-shading';
      case 'lumina':
        return 'Lumina · fotorrealista con chispas (default)';
      case 'estoic':
      default:
        return 'Estoica · lineal monocromática';
    }
  }

  // v2.3.0 BUG 5: helpers para Vibración del Peaje.
  String _vibrationSubtitle(VibrationIntensity v) {
    switch (v) {
      case VibrationIntensity.baja:
        return 'Baja · vibración mínima, ideal si te molesta';
      case VibrationIntensity.media:
        return 'Media · vibración estándar (default)';
      case VibrationIntensity.alta:
        return 'Alta · vibración contundente con patrón nativo';
    }
  }

  String _vibrationIntensityToString(VibrationIntensity v) {
    switch (v) {
      case VibrationIntensity.baja: return 'baja';
      case VibrationIntensity.media: return 'media';
      case VibrationIntensity.alta: return 'alta';
    }
  }

  VibrationIntensity _stringToVibrationIntensity(String s) {
    switch (s) {
      case 'baja': return VibrationIntensity.baja;
      case 'alta': return VibrationIntensity.alta;
      case 'media':
      default: return VibrationIntensity.media;
    }
  }
}

// ─── v2.8.2: Banner de estado global de permisos ──────────────────────
// v2.8.5: rediseñado para MENOR FRICCIÓN:
//   • Cada permiso es una fila individual táctil.
//   • Si está inactivo → tocarlo abre DIRECTAMENTE la página de ajustes
//     de ese permiso (no hay que buscar nada).
//   • Si está activo → muestra ✓ verde (no hace nada al tocar).
//   • Botón "Reiniciar servicio" solo cuando todo está OK.
class _PermissionStatusBanner extends StatefulWidget {
  @override
  State<_PermissionStatusBanner> createState() => _PermissionStatusBannerState();
}

class _PermissionStatusBannerState extends State<_PermissionStatusBanner> {
  // 4 permisos críticos. Cada uno tiene:
  //   - name: etiqueta corta
  //   - description: qué hace
  //   - check: función async que devuelve true/false
  //   - open: función async que abre la página exacta de ajustes
  late final List<_Permission> _permissions;
  Map<String, bool>? _status;
  bool _restarting = false;

  @override
  void initState() {
    super.initState();
    // v5.2.0 (LA DEMOLICIÓN): «Accesibilidad» retirada de la lista — el
    // AccessibilityService ya no existe y mostrarla era un semáforo
    // rojo ETERNO («Búnker con brechas» sin remedio). El árbitro real
    // es el ACCESO DE USO: alimenta a EL MURO y testifica la liga.
    _permissions = [
      _Permission(
        key: 'overlay',
        name: 'Mostrar sobre otras apps',
        description: 'Permite el velo del atardecer y el muro',
        check: () => AudioFadeService.hasOverlayPermission(),
        open: () => AudioFadeService.requestOverlayPermission(),
      ),
      _Permission(
        key: 'usage',
        name: 'Acceso de uso',
        description: 'EL MURO ve qué abres · testigo de la liga',
        check: () => NotarioService.hasPermission(),
        open: () => NotarioService.openSettings(),
      ),
      // v4.6.0: permiso writeSettings ELIMINADO (brillo del sistema intocable).
    ];
    _checkAll();
  }

  Future<void> _checkAll() async {
    final results = await Future.wait(_permissions.map((p) => p.check()));
    if (!mounted) return;
    setState(() {
      _status = {
        for (int i = 0; i < _permissions.length; i++)
          _permissions[i].key: results[i],
      };
    });
  }

  Future<void> _restartService() async {
    setState(() => _restarting = true);
    try {
      // v5.2.0: «startService» ahora asegura EL MURO (idempotente) —
      // el fix de HyperOS sigue siendo un tap, con dueño vivo.
      const dopamineChannel = MethodChannel('com.fuego.launcher/dopamine');
      await dopamineChannel.invokeMethod<bool>('startService');
    } catch (_) {}
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _restarting = false);
    _checkAll();
  }

  Future<void> _openPermission(_Permission p) async {
    await p.open();
    // Re-verificar al volver (dar tiempo a que el sistema actualice).
    Future.delayed(const Duration(milliseconds: 500), _checkAll);
  }

  @override
  Widget build(BuildContext context) {
    if (_status == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.hairline, width: 0.5),
        ),
        child:       Row(
          children: [
            SizedBox(
              width: 12, height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1, color: FColors.ink3,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Verificando permisos…',
              style: TextStyle(fontSize: 12, color: FColors.ink2),
            ),
          ],
        ),
      );
    }

    final activeCount = _status!.values.where((v) => v).length;
    final total = _permissions.length;
    final allOk = activeCount == total;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(
          color: allOk ? FColors.leafDim : FColors.ashBorder,
          width: 0.75,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: estado global + contador.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                allOk ? 'Búnker blindado' : 'Búnker con brechas',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: allOk ? FColors.leaf : FColors.ash,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                '$activeCount/$total',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: allOk ? FColors.leaf : FColors.ash,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Lista de permisos — cada uno táctil.
          ..._permissions.map((p) {
            final ok = _status![p.key] ?? false;
            return _PermissionRow(
              name: p.name,
              description: p.description,
              isActive: ok,
              onTap: ok ? null : () => _openPermission(p),
            );
          }),
          // Botón inferior: reiniciar servicio (solo si todo OK) o
          // "Re-verificar permisos" (si faltan).
          const SizedBox(height: 8),
          if (allOk)
            // v6.6.0 (LA BRASA · ÁREA TÁCTIL): la fila de acción
            // medía ~16 px de alto — padding 14 la lleva a 44+.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _restarting ? null : _restartService,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    if (_restarting)
                            SizedBox(
                        width: 10, height: 10,
                        child: CircularProgressIndicator(
                          strokeWidth: 1, color: FColors.ink2,
                        ),
                      )
                    else
                            Icon(Icons.refresh,
                          size: 11, color: FColors.ink2),
                    const SizedBox(width: 6),
                          Text(
                      'Reiniciar servicio (HyperOS fix)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: FColors.ink2,
                        decoration: TextDecoration.underline,
                        decorationColor: FColors.ink3,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            // v6.6.0 (LA BRASA · ÁREA TÁCTIL): ídem, 44 px.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _checkAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child:       Row(
                  children: [
                    Icon(Icons.refresh, size: 11, color: FColors.ink2),
                    SizedBox(width: 6),
                    Text(
                      'Re-verificar permisos',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        color: FColors.ink2,
                        decoration: TextDecoration.underline,
                        decorationColor: FColors.ink3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Modelo de un permiso individual.
class _Permission {
  final String key;
  final String name;
  final String description;
  final Future<bool> Function() check;
  final Future<void> Function() open;

  const _Permission({
    required this.key,
    required this.name,
    required this.description,
    required this.check,
    required this.open,
  });
}

/// Fila individual de un permiso. Táctil si está inactivo.
class _PermissionRow extends StatelessWidget {
  final String name;
  final String description;
  final bool isActive;
  final VoidCallback? onTap;

  const _PermissionRow({
    required this.name,
    required this.description,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? FColors.leaf : FColors.ash;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icono de estado.
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                isActive ? Icons.check_circle : Icons.error,
                size: 14,
                color: color,
              ),
            ),
            const SizedBox(width: 10),
            // Nombre + descripción.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: isActive
                          ? FColors.ink
                          : FColors.ash,
                      decoration: isActive ? TextDecoration.none : TextDecoration.underline,
                      decorationColor: FColors.ash,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style:       TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: FColors.fog,
                    ),
                  ),
                ],
              ),
            ),
            // Flecha si es accionable.
            if (!isActive)
                    Padding(
                padding: EdgeInsets.only(top: 2, left: 4),
                child: Icon(
                  Icons.arrow_forward,
                  size: 12,
                  color: FColors.ink2,
                ),
              )
            else
                    Padding(
                padding: EdgeInsets.only(top: 2, left: 4),
                child: Text(
                  'OK',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                    color: FColors.leaf,
                    letterSpacing: 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
// v5.10.0 EL UMBRAL · CONSOLA DEL FUNDADOR
// Solo visible en modo DEV (7 toques en la versión). El Director
// prueba y concede premium EN ESTE DISPOSITIVO mientras el umbral
// duerme: cero sincronización, cero servidor, cero agujeros.
// ════════════════════════════════════════════════════════════════════

class _FounderConsoleDialog extends StatefulWidget {
  const _FounderConsoleDialog();

  @override
  State<_FounderConsoleDialog> createState() => _FounderConsoleDialogState();
}

class _FounderConsoleDialogState extends State<_FounderConsoleDialog> {
  EntitlementService get _ent => EntitlementService.instance;

  Future<void> _toggleDevUnlock(bool on) async {
    await _ent.setDevUnlock(on);
    if (mounted) setState(() {});
  }

  Future<void> _toggleGateSim(bool on) async {
    await _ent.setGateSimulation(on);
    if (mounted) setState(() {});
  }

  String get _originLabel {
    switch (_ent.origin) {
      case ProOrigin.founder:
        return 'FUNDADOR';
      case ProOrigin.merit:
        return 'MÉRITO';
      case ProOrigin.purchase:
        return 'COMPRA';
      case ProOrigin.dev:
        return 'DEV (prueba)';
      case ProOrigin.free:
        return 'FREE';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ent = _ent;
    final until = ent.proUntil;
    return SimpleDialog(
      backgroundColor: const Color(0xFF111110),
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      title:       Text(
        'CONSOLA DEL FUNDADOR',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          letterSpacing: 3,
          color: FColors.ink,
        ),
      ),
      children: [
        // ── EL UMBRAL ──
        _consoleLine('UMBRAL', ent.gateStatusLabel),
        _consoleLine(
          'PRO efectivo',
          ent.canUsePremiumFeatures ? 'SÍ' : 'NO (dormido)',
        ),
        _consoleLine('Origen', _originLabel),
        _consoleLine(
          'Ventana PRO',
          until == null
              ? (ent.isFounder ? 'sin vencimiento' : '—')
              : '${until.day}/${until.month}/${until.year}'
                  ' (dormida hasta la apertura)',
        ),
        _consoleLine(
          'Mérito',
          '${ent.meritCleanDays}/7 días · '
          '${ent.meritGrantsTotal} ventana(s) ganada(s)',
        ),
        const SizedBox(height: 8),
              Divider(color: FColors.hairline, height: 1),
        const SizedBox(height: 4),

        // ── Overrides del Fundador ──
        SwitchListTile(
          value: ent.devUnlocked,
          onChanged: _toggleDevUnlock,
          activeColor: FColors.leaf,
          dense: true,
          contentPadding: EdgeInsets.zero,
          title:       Text(
            'PRO de prueba (este dispositivo)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: FColors.ink,
            ),
          ),
          subtitle:       Text(
            'Bypass total: prueba el premium YA, sin umbral.',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w400,
              color: FColors.ink2,
            ),
          ),
        ),
        SwitchListTile(
          value: ent.gateSimulationActive,
          onChanged: _toggleGateSim,
          activeColor: FColors.leaf,
          dense: true,
          contentPadding: EdgeInsets.zero,
          title:       Text(
            'Simular umbral ABIERTO',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: FColors.ink,
            ),
          ),
          subtitle:       Text(
            'Prueba la era post-50.000: el mérito despierta.',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w400,
              color: FColors.ink2,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          EntitlementService.umbralTeaser,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w400,
            fontStyle: FontStyle.italic,
            color: Color(0xFF5A5A4A),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child:       Padding(
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text(
                'CERRAR',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 2,
                  color: FColors.ink2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _consoleLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style:       TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                letterSpacing: 1,
                color: FColors.ink3,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: Color(0xFFB9B9B0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// v8.0.0 «LA CASA ENTERA» — LOS WIDGETS DEL HUB .88 (CSS st-*)
// Traducción 1:1 de las medidas del canon 51d0331947ee28d9.r88.css.
// ═══════════════════════════════════════════════════════════════════

/// ─── .st-tile — el tile del hub (18px radio, 108 arte, título ls4) ───
class _StTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  final Widget art;
  const _StTile({required this.title, required this.onTap, required this.art});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: FColors.hairline, width: 0.5),
        ),
        child: Stack(
          children: [
            // .st-tile-ix — el índice monoespaciado
            Positioned(
              top: 12,
              left: 14,
              child: Text(
                '01',
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  fontSize: 6.5,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.6,
                  color: FColors.ink3,
                ),
              ),
            ),
            // .st-tile-go — la esquina que invita
            Positioned(
              bottom: 14,
              right: 16,
              child: Icon(Icons.north_east,
                  size: 12, color: FColors.ink3),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // .st-tile-art — 108×108
                  SizedBox(
                    width: 108,
                    height: 108,
                    child: art,
                  ),
                  const SizedBox(height: 14),
                  // .st-tile-title — Sora 11 ls4
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 4,
                      color: FColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ─── EL ARTE DEL TILE VISUAL — la foto, la llama, la voz ───
class _VisualArt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(108, 108),
      painter: _VisualArtPainter(),
    );
  }
}

class _VisualArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // El marco de la foto (4:3 al centro)
    final photo = Rect.fromLTWH(w * 0.14, h * 0.08, w * 0.72, h * 0.5);
    final photoPaint = Paint()
      ..color = FColors.ink.withValues(alpha: .85);
    canvas.drawRRect(
        RRect.fromRectAndRadius(photo, const Radius.circular(3)), photoPaint);
    // La llama (la pira viva)
    final flame = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Color(0xFFE0421B), FColors.flame, FColors.ember],
      ).createShader(Rect.fromLTWH(0, h * 0.55, w, h * 0.42));
    final path = Path()
      ..moveTo(w * 0.50, h * 0.58)
      ..quadraticBezierTo(w * 0.36, h * 0.74, w * 0.46, h * 0.84)
      ..quadraticBezierTo(w * 0.50, h * 0.96, w * 0.60, h * 0.88)
      ..quadraticBezierTo(w * 0.68, h * 0.80, w * 0.50, h * 0.58);
    canvas.drawPath(path, Paint()..color = flame.color);
    // núcleo claro
    final core = Paint()..color = const Color(0xFFFFE27A);
    final corePath = Path()
      ..moveTo(w * 0.50, h * 0.70)
      ..quadraticBezierTo(w * 0.44, h * 0.80, w * 0.50, h * 0.88)
      ..quadraticBezierTo(w * 0.56, h * 0.80, w * 0.50, h * 0.70);
    canvas.drawPath(corePath, core);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// ─── EL ARTE DEL TILE FUNCIONES — las llaves y el muro ───
class _FuncionesArt extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(108, 108),
      painter: _FuncionesArtPainter(),
    );
  }
}

class _FuncionesArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ink = Paint()
      ..color = FColors.ink.withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    // El muro (arriba)
    for (var i = 0; i < 5; i++) {
      final x = w * (0.16 + i * 0.17);
      canvas.drawLine(Offset(x, h * 0.14), Offset(x, h * 0.30), ink);
    }
    canvas.drawLine(Offset(w * 0.10, h * 0.22), Offset(w * 0.90, h * 0.22), ink);
    // La llave (abajo)
    canvas.drawCircle(Offset(w * 0.34, h * 0.66), w * 0.07, ink);
    canvas.drawLine(Offset(w * 0.41, h * 0.66), Offset(w * 0.72, h * 0.66), ink);
    canvas.drawLine(Offset(w * 0.64, h * 0.66), Offset(w * 0.64, h * 0.74), ink);
    canvas.drawLine(Offset(w * 0.72, h * 0.66), Offset(w * 0.72, h * 0.76), ink);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// ─── .st-photo-stage — la foto viva con su marco ───
class _PhotoStage extends StatefulWidget {
  const _PhotoStage();

  @override
  State<_PhotoStage> createState() => _PhotoStageState();
}

class _PhotoStageState extends State<_PhotoStage> {
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => _photoPath = p.getString('fuego_photo_path'));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final frame = VisualPrefs.frameEnum;
    return Container(
      // .st-photo-stage — hairline + radius 12 + padding 12
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FColors.hairline, width: 0.5),
      ),
      padding: const EdgeInsets.all(12),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: PhotoFrame(
          frame: frame,
          child: _photoPath != null
              ? Image.file(
                  File(_photoPath!),
                  fit: BoxFit.cover,
                  // v15.8 · PERF: decodificación acotada (el marco de
                  // ajustes pinta la foto a ~120 px, no a 1080).
                  cacheWidth: 480,
                  errorBuilder: (_, __, ___) => _empty(),
                )
              : _empty(),
        ),
      ),
    );
  }

  Widget _empty() {
    return Container(
      color: FColors.surfaceAlt,
      child: Center(
        child: Text(
          'TU FOTO',
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 9,
            letterSpacing: 2,
            color: FColors.ink3,
          ),
        ),
      ),
    );
  }
}

/// ─── .st-frame-controls — el picker de marcos ───
class _FrameControls extends StatelessWidget {
  final VoidCallback onChanged;
  const _FrameControls({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final current = VisualPrefs.frame;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EL MARCO',
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 8,
            fontWeight: FontWeight.w500,
            letterSpacing: 2,
            color: FColors.ink3,
          ),
        ),
        const SizedBox(height: 8),
        // .st-presets — los moldes en flujo
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final f in FFrame.values)
              GestureDetector(
                onTap: () async {
                  await VisualPrefs.setFrame(f.id);
                  onChanged();
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  // .st-preset — radius 10, 9.5 Sora w500 ls1.8
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: current == f.id
                          ? FColors.emberAt(0.55)
                          : FColors.hairline,
                      width: 0.5,
                    ),
                    color: current == f.id
                        ? FColors.flameAt(0.05)
                        : Colors.transparent,
                  ),
                  child: Text(
                    f.nombre,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.8,
                      color: current == f.id ? FColors.pearl : FColors.ink,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          VisualPrefs.frameEnum.nota,
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 10,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: FColors.ink2,
          ),
        ),
      ],
    );
  }
}

/// ─── .st-fill-row — NORMAL / GRANDE ───
class _FillRow extends StatelessWidget {
  final VoidCallback onChanged;
  const _FillRow({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final current = VisualPrefs.fill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EL LLENADO',
          style: TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 8,
            fontWeight: FontWeight.w500,
            letterSpacing: 2,
            color: FColors.ink3,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final f in FFill.values) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await VisualPrefs.setFill(f.id);
                    onChanged();
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: current == f.id
                            ? FColors.emberAt(0.6)
                            : FColors.hairline,
                        width: 0.5,
                      ),
                      color: current == f.id
                          ? FColors.flameAt(0.06)
                          : Colors.transparent,
                    ),
                    child: Text(
                      f.nombre,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 8,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 1.6,
                        color: current == f.id ? FColors.pearl : FColors.ink3,
                      ),
                    ),
                  ),
                ),
              ),
              if (f != FFill.values.last) const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          VisualPrefs.fillEnum.nota,
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 10,
            fontWeight: FontWeight.w400,
            height: 1.5,
            color: FColors.ink2,
          ),
        ),
      ],
    );
  }
}

/// ─── .st-swatches — las diez casas ───
class _ThemeSwatches extends StatelessWidget {
  final VoidCallback onChanged;
  const _ThemeSwatches({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final current = VisualPrefs.theme;
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.55,
      children: [
        for (final (id, pal, nombre, dot) in FTheme.kCasas)
          GestureDetector(
            onTap: () async {
              await VisualPrefs.setTheme(id);
              onChanged();
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              // .st-swatch — radius 12, dot 30 + nm 7.5
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: current == id
                      ? FColors.emberAt(0.5)
                      : FColors.hairline,
                  width: 0.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dot,
                      border: Border.all(
                          color: const Color(0x29EDEDED), width: 1),
                      boxShadow: current == id
                          ? [
                              BoxShadow(
                                  color:
                                      FColors.emberAt(0.5),
                                  spreadRadius: 1.5)
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    nombre,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 7.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                      color: current == id ? FColors.pearl : FColors.ink3,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// ─── .st-fontline — las tres voces ───
class _VoiceRows extends StatelessWidget {
  final VoidCallback onChanged;
  const _VoiceRows({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final current = VisualPrefs.voice;
    return Column(
      children: [
        for (final (id, nombre, size, w, track, _, _) in FVoice.kVoces)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () async {
                await VisualPrefs.setVoice(id);
                onChanged();
              },
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: current == id ? FColors.ink : FColors.hairline,
                    width: 0.5,
                  ),
                  color: current == id
                      ? const Color(0x09EDEDED)
                      : Colors.transparent,
                ),
                child: Row(
                  children: [
                    // EL RELOJ de esa voz — se ve lo que se elige
                    Text(
                      '10:24',
                      style: TextStyle(
                        fontFamily:
                            id == 'sistema' ? 'Roboto' : (id == 'rajdani' ? 'Rajdhani' : 'Sora'),
                        fontSize: (size / 3.6).clamp(20.0, 26.0),
                        fontWeight: w,
                        letterSpacing: (track / 3).clamp(-1.0, 0.3),
                        color: FColors.ink,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombre,
                            style: TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 13,
                              fontWeight: FontWeight.w300,
                              color: FColors.ink,
                            ),
                          ),
                          Text(
                            '${size.round()}px · tracking ${track.toStringAsFixed(1)}',
                            style: TextStyle(
                              fontFamily: 'JetBrainsMono',
                              fontSize: 8,
                              color: FColors.ink3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (current == id)
                      Icon(Icons.check, size: 15, color: FColors.ember),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
