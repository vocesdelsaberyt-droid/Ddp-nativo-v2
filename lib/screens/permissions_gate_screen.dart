// lib/screens/permissions_gate_screen.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v4.6.0 — PUERTA DE PERMISOS «LAS DOS LLAVES».
//
// v4.6.0 FIX CRÍTICO (bug del Director: «le doy al de acceso de uso
// y no va, no me lleva»): la pantalla AHORA ES UN WidgetsBindingObserver
// — al VOLVER de los Ajustes del sistema (resumed) re-verifica los
// permisos SOLA. Antes el único re-check era un Future.delayed de 1 s
// que disparaba MIENTRAS el usuario seguía dentro de Ajustes: volvía
// a la app y veía el estado VIEJO («sin conceder») aunque ya lo hubiera
// concedido → parecía que el botón no llevaba a ningún sitio.
//
// REGLA GUARDIA 2.0 (r12): el launcher funciona BIEN sin accesibilidad:
//   OBLIGATORIAS (las 2 llaves):
//     1. El Velo (SYSTEM_ALERT_WINDOW) — pantallas de FUEGO encima de todo.
//     2. Acceso de uso (PACKAGE_USAGE_STATS) — los ojos de EL MURO
//        (detección 1-2 s sin accesibilidad) + testigo de la liga + notario.
//
// v5.2.0 (LA DEMOLICIÓN): la 3ª tarjeta (EL ESCUDO · turbo) se retira
// — el AccessibilityService fue demolido y ofrecerlo era prometer un
// fantasma. Dos llaves, cero fricción fantasma.
//
// Estética: lenguaje DDP del onboarding (Sora + paleta fuego) para que
// la puerta sea una continuación natural del bautismo, no un parche.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../casa/casa_viva_screen.dart';
import '../services/fire_service.dart';
import '../services/notario_service.dart';
import '../services/haptic_service.dart';
import 'onboarding/tour_targets.dart' show DdpColors;
import 'onboarding/ddp_widgets.dart' show DdpType;
import '../theme/f_route.dart';
import '../theme/fuego_tokens.dart';

class PermissionsGateScreen extends StatefulWidget {
  const PermissionsGateScreen({super.key});

  @override
  State<PermissionsGateScreen> createState() => _PermissionsGateScreenState();
}

class _PermissionsGateScreenState extends State<PermissionsGateScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.fuego.launcher/permissions');

  bool _overlayGranted = false;
  bool _usageGranted = false;
  // v6.3.0 (AUDITORÍA · BLINDAJE MUERTO): los handlers Kotlin de la
  // exención de batería existían desde v4.8.0 pero NADIE los llamaba
  // — en MIUI/HyperOS/EMUI el FGS muere al primer rato de reposo y la
  // app jamás ofrecía el diálogo. Ahora la puerta sugiere el blindaje
  // como llave OPCIONAL (solo tras conceder las dos obligatorias).
  bool _batteryGranted = false;
  // v5.2.0: _accessibilityGranted ELIMINADO — el Escudo fue demolido.
  bool _checking = true;
  bool _celebrated = false; // un solo latido de éxito al completar las llaves

  @override
  void initState() {
    super.initState();
    // v4.6.0: escuchar el ciclo de vida — el FIX del «no me lleva».
    WidgetsBinding.instance.addObserver(this);
    _checkAllPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // v4.6.0 FIX CRÍTICO: al VOLVER de Ajustes (resumed) re-verificar.
    // Es la única forma fiable de ver la concesión que el usuario acaba
    // de hacer en la pantalla del sistema (appOps no emite eventos).
    if (state == AppLifecycleState.resumed) {
      _checkAllPermissions();
    }
  }

  Future<void> _checkAllPermissions() async {
    if (mounted) setState(() => _checking = true);
    bool overlay = false, usage = false, battery = false;
    try {
      overlay = await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;
    } catch (_) {}
    try {
      usage = await NotarioService.hasPermission();
    } catch (_) {}
    try {
      battery = await _channel.invokeMethod<bool>('hasBatteryExemption') ?? false;
    } catch (_) {}
    if (mounted) {
      setState(() {
        _overlayGranted = overlay;
        _usageGranted = usage;
        _batteryGranted = battery;
        _checking = false;
      });
      // v4.6.0: latido de victoria UNA sola vez — cuando las 2 llaves
      // se completan (feedback neuro: recompensa inmediata al cerrar
      // la meta de permisos; después, silencio).
      if (_overlayGranted && _usageGranted && !_celebrated) {
        _celebrated = true;
        HapticService.impact();
      }
    }
  }

  Future<void> _requestOverlay() async {
    HapticService.impact();
    try {
      await _channel.invokeMethod<bool>('requestOverlayPermission');
    } catch (_) {}
    // El re-check serio lo hace didChangeAppLifecycleState al volver;
    // este delayed solo pinta el estado si el diálogo se cerró solo.
    Future.delayed(const Duration(seconds: 1), _checkAllPermissions);
  }

  Future<void> _requestUsage() async {
    HapticService.impact();
    try {
      await NotarioService.openSettings();
    } catch (_) {}
    Future.delayed(const Duration(seconds: 1), _checkAllPermissions);
  }

  /// v6.3.0: llave opcional — el blindaje de batería (supervivencia
  /// del guardián en los OEM que matan servicios en reposo).
  Future<void> _requestBattery() async {
    HapticService.impact();
    try {
      await _channel.invokeMethod<bool>('requestBatteryExemption');
    } catch (_) {}
    Future.delayed(const Duration(seconds: 1), _checkAllPermissions);
  }

  // v5.2.0: _openAccessibilitySettings ELIMINADO junto al Escudo —
  // ya no hay servicio de accesibilidad que encender.

  bool get _requiredGranted => _overlayGranted && _usageGranted;

  void _enterApp() async {
    HapticService.impact();
    // v9.1.0: tras los permisos se entra a LA CASA .85 — no a la
    // home nativa de la .26 (muerta). El fire se captura ANTES del
    // await: el context puede no vivir al volver.
    final fire = context.read<FireService>();
    final prefs = await SharedPreferences.getInstance();
    // v16.1.1 · LA VERDAD, NO LA FE (auditoría H4): el flag se
    // escribía SIEMPRE en true aunque faltaran las llaves — el
    // arranque siguiente lo corregía contra el sistema, pero toda
    // la sesión mentía. Ahora el flag registra el ESTADO REAL; la
    // puerta sigue SIN cerrojo (v15.9.4, orden del Director: la
    // casa se abre siempre, las llaves se recuerdan).
    await prefs.setBool('fuego_permissions_granted', _requiredGranted);
    if (mounted) {
      // v16.1.1 · LA PILA LIMPIA (auditoría H4): si esta puerta fue
      // EMPUJADA (p.ej. desde la vela de la Liga), pushReplacement
      // dejaba [LigaScreen → CasaViva] con la Liga suspendida
      // debajo — casa duplicada. Viniendo de un push se hace pop:
      // la Liga re-verifica los escudos al volver (su .then y su
      // lifecycle ya lo hacen). Desde la raíz (primer arranque),
      // pushReplacement como siempre.
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          FadeRoute(builder: (_) => CasaVivaScreen(fire: fire)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DdpColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 42, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Kicker + título (lenguaje DDP del bautismo) ──
              Text('LA PUERTA', style: DdpType.kicker),
              const SizedBox(height: 14),
              Text('Las dos llaves', style: DdpType.h2),
              const SizedBox(height: 8),
              Text(
                'Sin las dos llaves, FUEGO no puede protegerte.\nCon ellas, EL MURO vela por ti — sin accesibilidad.',
                style: DdpType.sub,
              ),
              const SizedBox(height: 10),
              // v6.0.5 (Sprint T6 · matriz Puerta de permisos ➕B
              // autoridad): LA PROMESA VERIFICABLE — la razón de cada
              // llave ya estaba; ahora también lo que NO hace. El
              // antídoto contra el oscurantismo: qué lee, qué NO lee,
              // dónde vive y cómo se revoca. Cuatro verdades
              // comprobables valen más que cualquier sello (la
              // confianza ES el producto — regla de matriz Settings).
                    Text(
                // v6.3.0 (AUDITORÍA · VOZ): esta pantalla mezclaba «tú»
                // («FUEGO no puede protegerte») y «usted» («su móvil»)
                // EN la misma tarjeta — la primera voz que oye el
                // usuario tras el bautismo no puede titubear. Canon:
                // TÚ en todo el producto; el «usted» ceremonial queda
                // SOLO para las cartas de ritual (redención/fénix).
                'Nada sale de tu móvil: ambas llaves son 100 % locales, '
                'no leen tu pantalla ni tus mensajes, y puedes '
                'revocarlas cuando quieras desde Ajustes.',
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  height: 1.6,
                  letterSpacing: 0.2,
                  color: DdpColors.muted,
                ),
              ),
              const SizedBox(height: 26),

              // ─── Llaves ──
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _KeyCard(
                      index: '1',
                      title: 'EL VELO',
                      subtitle: _overlayGranted
                          ? 'Concedido · las pantallas de FUEGO aparecen sobre todo.'
                          : 'Mostrar sobre otras apps: el peaje y el muro cubren a las enemigas.',
                      granted: _overlayGranted,
                      onTap: _overlayGranted ? null : _requestOverlay,
                    ),
                    const SizedBox(height: 10),
                    _KeyCard(
                      index: '2',
                      title: 'LOS OJOS · Acceso de uso',
                      subtitle: _usageGranted
                          ? 'Concedido · EL MURO ve qué abres y te protege en 1-2 s.'
                          : 'Control de uso: detecta apps enemigas SIN accesibilidad. También es testigo de la liga.',
                      granted: _usageGranted,
                      hint: 'En Xiaomi: Ajustes → Privacidad y protección → Permisos especiales → Control de uso.',
                      onTap: _usageGranted ? null : _requestUsage,
                    ),
                    // v6.3.0 (AUDITORÍA · BLINDAJE): la llave OPCIONAL —
                    // solo aparece con las dos obligatorias concedidas,
                    // para no ensuciar el primer encuentro con la puerta.
                    if (_requiredGranted && !_batteryGranted) ...[
                      const SizedBox(height: 10),
                      _KeyCard(
                        index: '+',
                        title: 'EL BLINDAJE · Batería sin restricciones',
                        subtitle:
                            'Opcional: Xiaomi, Huawei y OPPO apagan al guardián tras unos minutos en reposo. Con esto, EL MURO vela toda la noche.',
                        granted: _batteryGranted,
                        optional: true,
                        hint: 'En Xiaomi: Ajustes → Aplicaciones → FUEGO → Ahorro de batería → Sin restricciones.',
                        onTap: _requestBattery,
                      ),
                    ],
                  ],
                ),
              ),

              // ─── CTA ──
              const SizedBox(height: 14),
              if (_checking)
                      Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: DdpColors.deep,
                        strokeWidth: 1,
                      ),
                    ),
                  ),
                )
              else ...[
                // v16.1.1 · EL SELLO TYPEWRITER (mandato §9): al
                // conceder las dos llaves, la confirmación breve
                // teclea su línea antes de entrar — el teatro de
                // concesión pedido por el Director.
                if (_requiredGranted) ...[
                  const SizedBox(height: 12),
                  const _EscudosSello(),
                ],
                const SizedBox(height: 12),
                // v15.9.4 · LA PUERTA SIN CERROJO: la casa se abre
                // siempre; las llaves se recuerdan desde Ajustes ›
                // Funciones. Nada se pide «por la cara».
                _FireCta(label: 'ENTRAR AL FUEGO', onTap: _enterApp),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _enterApp,
                  child: Text(
                    'Las llaves pueden esperar · Ajustes › Funciones',
                    style: TextStyle(
                        fontFamily: 'Sora', fontSize: 11, color: DdpColors.deep),
                  ),
                ),
                // v15.9.4 · el aviso honesto (las llaves siguen
                // recordándose aquí mientras no se concedan):
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: DdpColors.border, width: 0.5),
                  ),
                  child: Text(
                    'Sin las llaves no hay muro ni liga · actívalas en Ajustes › Funciones',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: DdpColors.deep,
                      letterSpacing: 0.5,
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
}

/// v16.1.1 · EL SELLO TYPEWRITER — la confirmación breve de concesión
/// de los escudos (mandato §9: «conserva la animación typewriter breve
/// tras conceder los permisos»). Autocontenida: 38 ms por carácter, un
/// solo ciclo, sin depender del teatro del onboarding.
class _EscudosSello extends StatefulWidget {
  const _EscudosSello();

  @override
  State<_EscudosSello> createState() => _EscudosSelloState();
}

class _EscudosSelloState extends State<_EscudosSello> {
  static const _texto = 'TUS ESCUDOS ESTÁN SELLADOS';
  int _n = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 38), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_n >= _texto.length) {
        t.cancel();
        return;
      }
      setState(() => _n++);
    });
  }

  // v16.1.2 (adversarial N3): cancelación determinista del timer —
  // no se espera al tick post-unmount para soltarlo.
  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _texto.substring(0, _n);
    return SizedBox(
      width: double.infinity,
      child: Text(
        visible.isEmpty ? ' ' : visible,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Sora',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 2.4,
          color: Color(0xFFE8A54A),
        ),
      ),
    );
  }
}

/// Llave de la puerta — tarjeta con estado (pendiente / concedida).
class _KeyCard extends StatelessWidget {
  final String index;
  final String title;
  final String subtitle;
  final bool granted;
  final bool optional;
  final String? hint; // v4.6.0: ayuda de ruta en fabricantes raros (HyperOS).
  final VoidCallback? onTap;

  const _KeyCard({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.granted,
    this.optional = false,
    this.hint,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DdpColors.card,
          border: Border.all(
            color: granted
                ? DdpColors.fire.withValues(alpha: 0.45)
                : (optional ? FColors.warnDim : DdpColors.border),
            width: granted ? 1 : 0.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Círculo de estado: número → check fuego.
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: granted
                      ? DdpColors.fire
                      : (optional ? FColors.warnDim : DdpColors.deep),
                  width: granted ? 1.2 : 0.5,
                ),
                color: granted ? DdpColors.fire.withValues(alpha: 0.08) : null,
              ),
              child: Center(
                child: granted
                    ?       Icon(Icons.check, size: 14, color: DdpColors.fireBright)
                    : Text(
                        index,
                        style:       TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: DdpColors.deep,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style:       TextStyle(
                            fontFamily: 'Sora',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.3,
                            color: DdpColors.fg,
                          ),
                        ),
                      ),
                      if (optional) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: DdpColors.fireBright, width: 0.5),
                          ),
                          child:       Text(
                            'OPCIONAL',
                            style: TextStyle(
                              fontFamily: 'Sora',
                              fontSize: 8,
                              letterSpacing: 1,
                              color: DdpColors.fireBright,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style:       TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: DdpColors.muted,
                      height: 1.45,
                    ),
                  ),
                  if (hint != null && !granted) ...[
                    const SizedBox(height: 6),
                    Text(
                      hint!,
                      style:       TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: DdpColors.deep,
                        height: 1.4,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  if (!granted && onTap != null) ...[
                    const SizedBox(height: 8),
                          Text(
                      'TOCA PARA ABRIR LOS AJUSTES',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        color: DdpColors.fireBright,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// CTA principal — botón claro (el estilo «CONTINUAR» del bautismo).
class _FireCta extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FireCta({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: DdpColors.fg,
          border: Border.all(color: DdpColors.fg, width: 0.5),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style:       TextStyle(
            fontFamily: 'Sora',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: DdpColors.bg,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
