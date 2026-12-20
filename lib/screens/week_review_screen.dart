// lib/screens/week_review_screen.dart
// ─────────────────────────────────────────────────────────────────────
// FUEGO v4.9.0 «LA ASCENSIÓN» — LA SEMANA EN EL FUEGO.
//
// EL LOOP SOCIAL. Cada lunes (el cron de la liga ya rueda) la app
// abre con el resumen de la semana que cerró: una tarjeta 9:16 con
// el fuego ganado, los muros resistidos, los días limpios y LA
// LLAMA GENERATIVA del usuario — lista para compartir como story.
//
// NEUROCIENCIA:
//   • IDENTIDAD SEÑALADA (Cialdini — consenso social + signaling):
//     cada story compartida es un anuncio gratis con el AVAL del
//     amigo. Duolingo y Strava crecen exactamente así. La marca ES
//     la estética (negro + llama + Sora): sin marca de agua agresiva.
//   • SDT — RELATEDNESS: la semana se comparte como LOGRO propio,
//     no como comparación («gané 120 fuego» ≠ «te adelanté») — la
//     línea roja de INVESTIGACION-NOTIFICACIONES.md se mantiene:
//     cero presión social, puro orgullo construible.
//   • PEAK-END SEMANAL: el lunes abre con la cosecha visible → el
//     goal gradient de la semana nueva arranca con endowed progress
//     real (la semana pasada existió, esta hereda el impulso).
//
//   • v5.15.0 «EL BUCLE» — LA LÍNEA DEL CASI (Arsenal §6.2): bajo la
//     tarjeta, en PRIVADO, la distancia exacta al ascenso cuando el
//     casi es real («A 2 DÍAS DE LA SEMANA PERFECTA» / «TE FALTARON
//     N PUNTOS» post-50k). SOLO clave de ascenso, jamás descenso,
//     nunca push — el dato espera aquí a que el usuario llegue. Y
//     NUNCA dentro de la tarjeta compartible: el casi es combustible
//     íntimo, no trofeo público (la story cuenta identidad, la línea
//     cuenta la semana que viene).
//
// COMPARTIR SIN DEPENDENCIAS NUEVAS (patrón de la casa):
//   RepaintBoundary → toImage(2,5×) → PNG bytes → MethodChannel
//   'com.fuego.launcher/share' → Kotlin escribe a cache →
//   FileProvider URI → Intent.ACTION_SEND (chooser del sistema).
//   Cero plugins, cero pesos al APK, degradación honesta si el
//   canal no existe (botón avisa «no disponible»).
//
// Lugar: lib/screens/week_review_screen.dart
// ─────────────────────────────────────────────────────────────────────

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../services/near_miss.dart';
import '../widgets/calm_flame.dart';
import '../widgets/count_up.dart';
import '../theme/fuego_tokens.dart';

/// Lo que la tarjeta necesita (del snapshot congelado por
/// FireService._captureWeekSnapshotIfClosing).
class WeekReviewData {
  const WeekReviewData({
    required this.weekFire,
    required this.wallsResisted,
    required this.cleanDays,
    required this.streakDays,
    required this.rankName,
    required this.rankColor,
    required this.sealDate,
    required this.flameSeed,
    required this.crownColor,
    required this.midColor,
    required this.coreColor,
    required this.emberColor,
    required this.dateRangeLabel,
    this.nearMiss,
  });

  final int weekFire;
  final int wallsResisted;
  final int cleanDays;
  final int streakDays;
  final String rankName;
  final Color rankColor;
  final String sealDate; // «DD/MM» o ''
  final int flameSeed;
  final Color crownColor;
  final Color midColor;
  final Color coreColor;
  final Color emberColor;
  final String dateRangeLabel; // «12–18 AGO»

  /// v5.15.0 «EL BUCLE»: LA LÍNEA DEL CASI (null = sin casi honesto:
  /// la semana se muestra sin línea — escasez de verdad).
  final NearMissLine? nearMiss;
}

class WeekReviewScreen extends StatefulWidget {
  const WeekReviewScreen({
    super.key,
    required this.data,
    required this.onSeen,
    this.onEspejo,
  });

  final WeekReviewData data;
  final VoidCallback onSeen;

  /// v14.54 · LA PUERTA AL ESPEJO — la verdad privada de la semana
  /// (la película del foco, en la casa). null = no hay casa viva
  /// (pantalla heredada) y el enlace calla.
  final VoidCallback? onEspejo;

  @override
  State<WeekReviewScreen> createState() => _WeekReviewScreenState();
}

class _WeekReviewScreenState extends State<WeekReviewScreen> {
  static const _shareChannel =
      MethodChannel('com.fuego.launcher/share');

  final GlobalKey _cardKey = GlobalKey();
  bool _sharing = false;
  bool _seenMarked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_seenMarked) {
        _seenMarked = true;
        widget.onSeen();
      }
    });
  }

  /// Captura la tarjeta (2,5× el pixel ratio lógico → nitidez de
  /// story incluso en pantallas QHD) y la manda al share sheet.
  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final boundary = _cardKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('boundary null');
      final image = await boundary.toImage(pixelRatio: 2.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('png null');
      await _shareChannel.invokeMethod('sharePng', {
        'bytes': data.buffer.asUint8List(),
        'fileName':
            'fuego-semana-${DateTime.now().millisecondsSinceEpoch}.png',
      });
    } on PlatformException {
      _avisoNoDisponible();
    } catch (_) {
      // v6.3.0 (AUDITORÍA): MissingPluginException u otros fallos
      // caían aquí EN SILENCIO — el spinner terminaba y el usuario
      // no sabía si se compartió. Ahora TODO fallo avisa: el botón
      // nunca muere sin explicar.
      _avisoNoDisponible();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _avisoNoDisponible() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
        content: Text('Compartir no disponible en este dispositivo.'),
        backgroundColor: FColors.surface,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final screenW = MediaQuery.sizeOf(context).width;
    final cardW = (screenW * 0.78).clamp(260.0, 360.0);
    final cardH = cardW * 16 / 9;

    return Scaffold(
      backgroundColor: FColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title:       Text(
          'LA SEMANA EN EL FUEGO',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            letterSpacing: 3,
            color: FColors.ink2,
          ),
        ),
        iconTheme:       IconThemeData(color: FColors.ink2),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            // ── LA TARJETA (lo que se comparte — exactamente esto) ──
            RepaintBoundary(
              key: _cardKey,
              child: _WeekCard(data: d, width: cardW, height: cardH),
            ),
            const Spacer(),
            // ── LA LÍNEA DEL CASI (v5.15.0 · Arsenal §6.2) ──
            // PRIVADA: vive FUERA del RepaintBoundary — jamás viaja
            // en la story. El casi es combustible íntimo: la tarjeta
            // se comparte para decir quién eres; la línea se lee
            // para saber a qué distancia está la próxima victoria.
            if (d.nearMiss != null) ...[
              _NearMissLine(line: d.nearMiss!),
              const SizedBox(height: 22),
            ],
            // ── LA ACCIÓN (compartir la story; enviar al guardián;
            // cerrar, arriba) ──
            Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ShareButton(
                    busy: _sharing,
                    color: d.rankColor,
                    onPressed: _share,
                  ),
                  const SizedBox(height: 10),
                  // v6.0.4 (Sprint T5 · matriz TU TRIBU): EL GUARDIÁN.
                  // La díada 1:1 de rendición de cuentas — la evidencia
                  // (35 % → 70 % al compartir progreso semanal con una
                  // pareja) hecha un solo botón: el MISMO resumen
                  // sellado, intención distinta (rendir cuentas, no
                  // presumir). Sin backend, sin feed, sin ranking: la
                  // hoja de compartir del SO y el chat del guardián —
                  // cero infraestructura, cero presión por push.
                  TextButton(
                    onPressed: _sharing ? null : _share,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      minimumSize: const Size(44, 44),
                    ),
                    child:       Text(
                      'enviar a mi guardián →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 1.2,
                        color: FColors.ink2,
                      ),
                    ),
                  ),
                  // v14.54 · LA VERDAD PRIVADA — la tarjeta es lo que
                  // se comparte; el espejo es lo que se mira. El
                  // mismo domingo, las dos caras de la semana.
                  if (widget.onEspejo != null)
                    TextButton(
                      onPressed: widget.onEspejo,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        minimumSize: const Size(44, 44),
                      ),
                      child:       Text(
                        'ver El espejo de la semana →',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 1.2,
                          color: FColors.ink3,
                        ),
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

/// LA TARJETA 9:16 — cada píxel es FUEGO: negro profundo, UN acento,
/// Sora, la llama generativa y los números que importan. Sin marca
/// de agua agresiva: la estética ES la marca.
class _WeekCard extends StatelessWidget {
  const _WeekCard({
    required this.data,
    required this.width,
    required this.height,
  });

  final WeekReviewData data;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final d = data;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: FColors.bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FColors.hairline, width: 1),
      ),
      child: Stack(
        children: [
          // Resplandor del acento detrás de la llama.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  radius: 0.85,
                  colors: [
                    d.rankColor.withValues(alpha: 0.07),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: width * 0.10, vertical: height * 0.055),
            child: Column(
              children: [
                // ── CABECERA: rango + rango de fechas ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      d.rankName,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 3,
                        color: d.rankColor.withValues(alpha: 0.9),
                      ),
                    ),
                    Text(
                      d.dateRangeLabel,
                      style:       TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 2,
                        color: FColors.fog,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: height * 0.030),
                // ── EL TITULAR ──
                      Text(
                  'LA SEMANA\nEN EL FUEGO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 4,
                    height: 1.35,
                    color: FColors.ink,
                  ),
                ),
                SizedBox(height: height * 0.010),
                // ── LA LLAMA GENERATIVA (SU llama — la identidad) ──
                CalmFlame(
                  size: width * 0.52,
                  seed: d.flameSeed,
                  crownColor: d.crownColor,
                  midColor: d.midColor,
                  coreColor: d.coreColor,
                  emberColor: d.emberColor,
                  intensity: 1.0,
                ),
                SizedBox(height: height * 0.012),
                // ── EL NÚMERO GRANDE: fuego de la semana ──
                CountUp(
                  value: d.weekFire,
                  duration: const Duration(milliseconds: 1100),
                  style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w200,
                    letterSpacing: -1,
                    height: 1.0,
                    color: d.rankColor,
                  ),
                ),
                const SizedBox(height: 4),
                      Text(
                  'FUEGO GANADO',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 3,
                    color: FColors.ink2,
                  ),
                ),
                const Spacer(),
                // ── LOS TRES DATOS DUROS ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _Stat(
                        value: d.wallsResisted,
                        label: 'MUROS',
                        color: FColors.ink),
                    _Stat(
                        value: d.cleanDays,
                        label: 'DÍAS LIMPIOS',
                        color: FColors.ink),
                    _Stat(
                        value: d.streakDays,
                        label: 'RACHA',
                        color: FColors.ember),
                  ],
                ),
                const Spacer(),
                // ── EL PIE: sello + marca (la estética ES la marca) ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      d.sealDate.isEmpty
                          ? 'DOPAMINE DETOX PHONE'
                          : '${d.rankName} DESDE ${d.sealDate} · DOPAMINE DETOX PHONE',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 2,
                        color: FColors.fog
                            .withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.color,
  });

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CountUp(
          value: value,
          duration: const Duration(milliseconds: 900),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w300,
            height: 1.0,
            color: color,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style:       TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w400,
            letterSpacing: 2,
            color: FColors.ink2,
          ),
        ),
      ],
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({
    required this.busy,
    required this.color,
    required this.onPressed,
  });

  final bool busy;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 52,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: busy ? null : onPressed,
          borderRadius: BorderRadius.circular(4),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                  color: color.withValues(alpha: 0.65), width: 1),
              color: color.withValues(alpha: 0.08),
            ),
            child: Center(
              child: busy
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(color),
                      ),
                    )
                  : Text(
                      'COMPARTIR MI SEMANA',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 3,
                        color: color.withValues(alpha: 0.95),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// v5.15.0 «EL BUCLE» — LA LÍNEA DEL CASI (Arsenal §6.2).
///
/// La distancia exacta al ascenso, en clave de ascenso SIEMPRE:
/// un filete de luz (0,5 px ámbar), el titular y UNA frase que
/// apunta a la semana que empieza. Nada más: el casi no necesita
/// adorno — necesita ser creíble. Sin botones (no empuja: espera),
/// sin color de alarma (no es una deuda: es una puerta).
class _NearMissLine extends StatelessWidget {
  const _NearMissLine({required this.line});

  final NearMissLine line;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 0.5,
          color: FColors.ember.withValues(alpha: 0.35),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            line.headline,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 3,
              height: 1.6,
              color: FColors.ember.withValues(alpha: 0.9),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 44),
          child: Text(
            line.body,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style:       TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1.65,
              letterSpacing: 0.3,
              color: FColors.ink2,
            ),
          ),
        ),
      ],
    );
  }
}
