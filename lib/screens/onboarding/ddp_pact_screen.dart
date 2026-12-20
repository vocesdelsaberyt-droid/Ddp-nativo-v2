// lib/screens/onboarding/ddp_pact_screen.dart
// ──────────────────────────────────────────────
// DDP v6.8.1 — EL PACTO (diseño con neurociencia).
// Timeline de 3 nodos (intenciones de implementación) + 3 promesas
// escaneables + botón de elección activa.
// ACEPTO MIS 3 AVISOS → LISTO — A VIVIRLO (ghost + ráfaga) → Home.
// Tipografía del prototipo: Bricolage (kicker/nombres/botones),
// JetBrains Mono (horas), Sora (cuerpos).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ddp_atmosphere.dart';
import 'ddp_widgets.dart';
import 'tour_targets.dart';
import '../../theme/fuego_tokens.dart';

class DdpPactScreen extends StatefulWidget {
  const DdpPactScreen({super.key});

  @override
  State<DdpPactScreen> createState() => _DdpPactScreenState();
}

class _DdpPactScreenState extends State<DdpPactScreen>
    with SingleTickerProviderStateMixin {
  bool _accepted = false;
  bool _shining = false;

  /// Ráfaga de brillo premium (escala 1 → 1.018 → 1 en 680ms).
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
  );

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    setState(() => _accepted = true);
    // v2.9.33 — PEDIR EL PERMISO DE NOTIFICACIONES AHORA. El Director:
    // «al darle a ACEPTO MIS 3 AVISOS no sale la pantalla del móvil
    // necesaria para permitir notificaciones». El método nativo existía
    // desde la v3.1.0 (POST_NOTIFICATIONS, requestCode 4701) pero nadie
    // lo invocaba → el diálogo del sistema jamás aparecía. En Android 13+
    // esto abre la pantalla nativa «Permitir notificaciones» encima de
    // la app; en Android 12- el permiso se concede solo al instalar.
    try {
      await const MethodChannel('com.fuego.launcher/permissions')
          .invokeMethod('requestNotificationPermission');
    } catch (_) {
      // Sin canal (p. ej. golden tests): seguir sin romper el flujo.
    }
  }

  Future<void> _liveIt() async {
    // Ráfaga de brillo premium → guardar pacto → a la homescreen a VIVIRLO.
    setState(() => _shining = true);
    _burst.forward(from: 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    await prefs.setString('ddp_onboarding_phase', 'done');
    await prefs.setBool('ddp_pact_accepted', true);
    await prefs.setBool('ddp_notify_morning', true);
    await prefs.setBool('ddp_notify_night', true);
    // v4.7.0 (R3) — LA PROMESA SE CUMPLE: los 3 avisos del pacto eran
    // PROMESA desde v6.8.1 (el permiso se pedía, los flags se guardaban…
    // y nadie los leía: cero notificaciones llegaban). Ahora VIVIRLO
    // programa de verdad EL ENCENDIDO (07:30) y LA VIGILIA (22:00) con
    // el motor nativo (RitualReceiver — AlarmManager exacto con auto-
    // reprogramación diaria y supervivencia al boot). LA TRIBU llega
    // sola con el servidor de S4 («solo si le necesitan»).
    try {
      await const MethodChannel('com.fuego.launcher/permissions')
          .invokeMethod('scheduleRituals');
    } catch (_) {
      // Sin canal (tests): se re-ancla en el próximo arranque de la app.
    }
    await Future.delayed(const Duration(milliseconds: 680));
    if (!mounted) return;
    // Volver al Home (ya activo debajo) cerrando todo el stack de onboarding.
    Navigator.of(context)
      ..popUntil((r) => r.isFirst);
  }

  Future<void> _decline() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    await prefs.setString('ddp_onboarding_phase', 'done');
    await prefs.setBool('ddp_pact_accepted', false);
    // v4.7.0 (R3): sin pacto no hay avisos — cancelar cualquier ritual
    // que existiera (idempotente) para no notificar sin permiso moral.
    try {
      await const MethodChannel('com.fuego.launcher/permissions')
          .invokeMethod('cancelRituals');
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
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
                Text('EL PACTO', style: DdpType.kickerGlow),
              SizedBox(height: 14),
              // h2-block — Bricolage 24 w300 (config del prototipo).
              Text(
                'Tres avisos al día.\nNi uno más.',
                style: DdpType.h2,
              ),
              SizedBox(height: 10),
              Text(
                'Su teléfono solo hablará tres veces. Cada aviso, un momento '
                'exacto.',
                style: DdpType.sub,
              ),
              SizedBox(height: 26),
              // ── Timeline de 3 nodos ──
              _timeline(),
              SizedBox(height: 8),
              // ── 3 promesas ──
              _promises(),
              const Spacer(),
              // ── Botón de elección activa ──
              _acceptButton(),
              SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _decline,
                  style: TextButton.styleFrom(
                    // v6.7.0 (EL RETORNO): link discreto de siempre.
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                  ),
                  child:       Text(
                    'prefiero sin avisos, por ahora →',
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 1,
                      color: DdpColors.deep,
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

  Widget _timeline() {
    Widget node(String time, String name, String msg, {bool last = false}) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hora — JetBrains Mono naranja con glow.
            SizedBox(
              width: 54,
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    time,
                    style: DdpType.mono.copyWith(
                      shadows: [
                        Shadow(color: FColors.flameAt(0.3), blurRadius: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Riel con punto glow.
            SizedBox(
              width: 14,
              child: Column(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 5),
                    decoration:       BoxDecoration(
                      shape: BoxShape.circle,
                      color: DdpColors.fireBright,
                      boxShadow: [
                        BoxShadow(
                            color: FColors.flameAt(0.6), blurRadius: 10),
                        BoxShadow(
                            color: FColors.flameAt(0.25), blurRadius: 20),
                      ],
                    ),
                  ),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 0.5,
                        color: DdpColors.border,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: 14),
            // Cuerpo.
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 6 : 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style:       TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                        height: 1.3,
                        color: DdpColors.fg,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      msg,
                      style:       TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 13,
                        fontWeight: FontWeight.w300,
                        height: 1.55,
                        letterSpacing: 0.2,
                        color: DdpColors.muted,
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

    return Column(
      children: [
        node('07:30', 'EL ENCENDIDO', '«Día 2. El fuego espera.»'),
        node('22:00', 'LA VIGILIA', '«El día se cierra en 60 minutos.»'),
        node('SOLO SI', 'LA TRIBU', '«La tribu le espera.» — únicamente si le necesitan.',
            last: true),
      ],
    );
  }

  Widget _promises() {
    const checks = [
      'Ninguno sin sentido',
      'Nunca publicidad',
      'Usted los apaga cuando quiera',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [FColors.mist(0.01), FColors.scrim(0.15)],
        ),
        color: DdpColors.card,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: DdpColors.border, width: 0.5),
        boxShadow: [
          BoxShadow(
              color: FColors.scrim(0.6),
              blurRadius: 22,
              offset: Offset(0, 8),
              spreadRadius: -12),
        ],
      ),
      child: Column(
        children: checks
            .map(
              (c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.5),
                child: Row(
                  children: [
                    // Check artesanal con glow (12px, stroke 1.6).
                    Container(
                      decoration:       BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                              color: FColors.flameSoft, blurRadius: 4),
                        ],
                      ),
                      child: DdpCheckIcon(
                          size: 12, strokeWidth: 1.6),
                    ),
                    SizedBox(width: 10),
                    Text(
                      c,
                      style:       TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.2,
                        color: DdpColors.fg,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _acceptButton() {
    if (!_accepted) {
      // Estado 1: botón sólido claro (gradiente premium).
      return DdpButton(label: 'ACEPTO MIS 3 AVISOS', onTap: _accept);
    }
    // Estado 2: LISTO — A VIVIRLO (ghost) + ráfaga de brillo al pulsar.
    return AnimatedBuilder(
      animation: _burst,
      builder: (context, _) {
        // pactBurst: 0% 1 · 35% 1.018 · 100% 1.
        final t = _burst.value;
        final scale = t < 0.35
            ? 1 + 0.018 * (t / 0.35)
            : 1.018 - 0.018 * ((t - 0.35) / 0.65);
        // v14.29 · LA RÁFAGA EN CAPA: el RepaintBoundary bajo el
        // Transform.scale cachea el raster — la ráfaga (scale
        // 1→1.018→1, 680 ms) compone la capa en GPU, no re-rasteriza
        // la pantalla por fotograma (el tirón del brillo).
        return Transform.scale(
          scale: _shining ? scale : 1,
          child: RepaintBoundary(child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: double.infinity,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              border: Border.all(
                color: _shining
                    ? DdpColors.fireBright
                    : FColors.emberAt(0.5),
                width: 0.5,
              ),
              color: _shining ? FColors.flameAt(0.12) : Colors.transparent,
              boxShadow: _shining
                  ?       [
                      BoxShadow(
                          color: FColors.emberAt(0.55), blurRadius: 46),
                      BoxShadow(
                          color: FColors.flameSoft, blurRadius: 90),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _shining ? null : _liveIt,
                borderRadius: BorderRadius.circular(2),
                child: Center(
                  child: Text(
                    'LISTO — A VIVIRLO',
                    style: DdpType.button.copyWith(
                      letterSpacing: 3,
                      color: DdpColors.fireBright,
                    ),
                  ),
                ),
              ),
            ),
          ),
          ),  // v14.29 · cierre del RepaintBoundary de la ráfaga
        );
      },
    );
  }
}
