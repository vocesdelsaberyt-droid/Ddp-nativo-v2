// lib/screens/about_creator_screen.dart
// ──────────────────────────────────────
// Sección "Sobre el creador".
// Diseño limpio, sin miniaturas ni feed de vídeo.
// Un único enlace de texto hacia el canal de YouTube para educación profunda.
//
// v6.0.5 (Sprint T6 · matriz About): HISTORIA HONESTA — el creador
// peleó la misma guerra antes de escribir esta app (afinidad SIN
// culto a la personalidad: la historia sirve al usuario, no al
// ego). Y FUERA la «Versión 0.1.0» congelada — el número de
// versión vive SOLO en Ajustes (vigilado por QA del sprint).
//
// Lugar: lib/screens/about_creator_screen.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/fuego_tokens.dart';

class AboutCreatorScreen extends StatelessWidget {
  const AboutCreatorScreen({super.key});

  // v6.3.0 (AUDITORÍA · ENLACE MUERTO): el handle real del canal
  // se configura AQUÍ — una sola línea. Mientras esté vacío, la
  // sección de YouTube NO SE MUESTRA: el CTA heredado apuntaba a un
  // canal placeholder inexistente y rompía la confianza en la
  // única pantalla dedicada al creador. Cero enlaces muertos en
  // producción — el máximo estandar es no prometer lo que no existe.
  // REEMPLAZAR al tener el canal: p. ej.
  //    'https://www.youtube.com/@FuegoDetox'
  static const String? _youtubeUrl = null;

  Future<void> _openChannel(BuildContext context) async {
    final uri = Uri.parse(_youtubeUrl!);
    final ok =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      // v6.3.0: la rama de fallo prometía un snackbar que no
      // existía (bloque vacío) — si el móvil no tiene navegador
      // manejable, el usuario se quedaba sin explicación.
      ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
          backgroundColor: FColors.surface,
          content: Text(
            'No se pudo abrir el canal desde este móvil.',
            style: TextStyle(color: FColors.ink, fontSize: 12.5),
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FColors.bg,
      // v6.3.0 (AUDITORÍA · MARCA): la única pantalla con AppBar
      // «de sistema» — sin el tratamiento de casa se veía ajena al
      // resto del launcher. Fondo de casa + título con tracking de
      // casa + borde inferior sutil (mismo lenguaje que el editor
      // de lista negra).
      appBar: AppBar(
        backgroundColor: FColors.bg,
        elevation: 0,
        title:       Text(
          'SOBRE EL CREADOR',
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
            color: FColors.ink,
          ),
        ),
        iconTheme:       IconThemeData(color: FColors.ink2),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
                  Text(
              'Este Launcher nace de una convicción simple:',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w300, color: FColors.ink),
            ),
            const SizedBox(height: 18),
                  Text(
              'Tu atención es la leña. Lo que consumes cada día alimenta, o apaga, '
              'el fuego que te devuelve a ti mismo. No es un castigo: es un recordatorio '
              'amable de que mereces ser el héroe de tu propia vida, no el espectador '
              'de la de otros.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w300,
                color: FColors.ink2,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 18),
            // v6.0.5 (T6): LA HISTORIA HONESTA — afinidad sin culto.
            // El creador no predica desde un púlpito: admite haber
            // perdido las mismas tardes. La vulnerabilidad verificable
            // es la única autoridad que no caduca.
                  Text(
              'Esta app no la escribió un gurú: la escribió alguien que '
              'también perdió tardes enteras en el scroll y se cansó de '
              'perderlas. Cada mecánica que ves aquí nació de esa pelea '
              '— y de la terquedad de no rendirse.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: FColors.ink2,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 32),
            // v6.3.0: la sección solo existe con canal real
            // configurado — sin humo, sin placeholders.
            if (_youtubeUrl != null) ...[
                    Text(
                'Para educación profunda:',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 2,
                  color: FColors.ink3,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _openChannel(context),
                child:       Text(
                  'Visitar el canal de YouTube →',
                  style: TextStyle(
                    fontSize: 14,
                    decoration: TextDecoration.underline,
                    decorationColor: FColors.ink3,
                    decorationThickness: 0.5,
                    color: FColors.ink,
                  ),
                ),
              ),
            ],
            const Spacer(),
                  Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Hecho con calma',
                // v6.6.0 (LA BRASA · LEGIBILIDAD): hairline #1F1F1F es
                // color de LÍNEA, no de texto — casi invisible sobre bg.
                style: TextStyle(fontSize: 10, color: FColors.ink3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
