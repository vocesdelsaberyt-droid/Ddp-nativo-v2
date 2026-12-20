// ═══════════════════════════════════════════════════════════════════════
// v16 · r26 (§11+§12) · EL PANEL PREMIUM DE LOS 50 — widget compartido.
// La acción «PRÓXIMAMENTE» de TODA la casa abre ESTE panel: la meta de
// 50 usuarios como objetivo de comunidad (NO contador inventado — §12.1
// no hay backend de recuento), la sostenibilidad del proyecto sin cifras
// inventadas, y el futuro Premium con garantías. Acción principal:
// COMPARTIR (nativo por channel com.fuego.launcher/share, §12.5 —
// ACTION_SEND + chooser, nunca contactos ni envío automático);
// secundaria: CONTINUAR. Entrada/salida cuidadas, tokens FUEGO.
// ═══════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/fuego_tokens.dart';

/// Abre el panel Premium de los 50 (usar desde cualquier superficie
/// PRÓXIMAMENTE). barrierDismissible + CONTINUAR cierran elegante.
Future<void> mostrarPanelPremium50(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
        decoration: BoxDecoration(
          color: const Color(0xFF101010),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: FColors.ember.withValues(alpha: 0.35), width: 0.6),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 42,
                offset: const Offset(0, 18)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'AYÚDANOS A LLEGAR A LOS 50.000',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.5,
                color: FColors.ember,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Dopamine Detox Phone nace para ayudarte a recuperar el '
              'control de tu tiempo y construir hábitos digitales más '
              'conscientes.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5, height: 1.55, color: Color(0xFFEDEDED)),
            ),
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: FColors.ember.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: FColors.ember.withValues(alpha: 0.25),
                    width: 0.5),
              ),
              child: const Column(children: [
                Text('LA META DE COMUNIDAD',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 9.5,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB8B8C0))),
                SizedBox(height: 6),
                Text('50.000',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: FColors.gold,
                        height: 1.0)),
                SizedBox(height: 6),
                Text(
                  'Un primer paso para valorar la sostenibilidad del '
                  'proyecto y preparar una futura modalidad Premium con '
                  'garantías. No es un contador en vivo: es el objetivo '
                  'que sostiene la evolución de la casa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10.5,
                      height: 1.5,
                      color: Color(0xFF9A9AA0)),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            const Text(
              'Mantener la app requiere trabajo e inversión real: '
              'desarrollo, mantenimiento, seguridad, herramientas y '
              'gestión de la actividad que la sostiene desde España. Si '
              'FUEGO te ayuda, compartirla con alguien a quien también '
              'pueda servirle es la forma más sencilla de ayudarla a '
              'crecer.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.5, height: 1.55, color: Color(0xFF9A9AA0)),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: FColors.ember,
                  foregroundColor: const Color(0xFF141414),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13)),
                ),
                onPressed: () async {
                  try {
                    const ch = MethodChannel('com.fuego.launcher/share');
                    await ch.invokeMethod('shareText', {
                      'texto':
                          'FUEGO · Dopamine Detox Phone — recupera el '
                          'control de tu tiempo. App de código libre para '
                          'Android: búscala como com.fuego.launcher. '
                          'Ayúdanos a llegar a los 50.000. 🔥',
                    });
                  } catch (_) {/* el chooser del sistema decide */}
                },
                child: const Text(
                  'COMPARTIR DOPAMINE DETOX PHONE',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2,
                      color: Color(0xFF141414)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF8A8A92),
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('CONTINUAR',
                  style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    ),
  );
}
