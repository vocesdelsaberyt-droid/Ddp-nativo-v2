// lib/casa/sangre_result_velo.dart
// ═══════════════════════════════════════════════════════════════════════
// FUEGO v16.2.1 · F4.1 §1 — LA VELA DEL RESULTADO DE LA SANGRE.
//
// La regla definitiva del producto: salir antes de los 30 s SALVA la
// racha pero NO conserva el acceso; quedarse hasta el vencimiento la
// PIERDE; rechazar no cuesta nada. El overlay nativo (SangreOverlay.kt
// + la re-evaluación de PeajeAlarmReceiver.kt) persiste el veredicto
// en «sangre_result» — y v16.2.0 dejaba ese resultado INVISIBLE para
// el usuario: los canales peekSangreResult/limpiarSangreResult vivían
// en MainActivity sin UN solo caller en Dart (el informe F4 lo admitía
// como «pantalla del resultado P3»).
//
// Esta vela lo completa: al volver a la casa (resume / «nacer» del
// nativo / al cerrar el peaje), la casa PEEK (sin consumir) el
// veredicto, lo presenta con la identidad visual de FUEGO y sólo
// entonces LO LIMPIA. Contrato §1: jamás se consume antes de
// presentarlo; si el usuario mata la app a mitad de vela, la próxima
// vuelta vuelve a encontrar el resultado (se repite la EXPLICACIÓN,
// jamás el cobro — la contabilidad viaja por la cola nativa
// consumePeajeExit, atómica, ya drenada).
// ═══════════════════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/fuego_tokens.dart';

/// Veredictos persistidos por el nativo (clave «sangre_result»).
const String kSangreSalvada = 'SALVADA_POR_SALIDA_ANTICIPADA';
const String kSangrePerdida = 'PERDIDA';
const String kSangreRechazada = 'RECHAZADA';
const String kSangreIndeterminada = 'INDETERMINADA';
/// v16.2.2 · F4.2 (P1-4): el silencio de 12 s ya no se disfraza de
/// RECHAZADA — paga el −10 % del timeout y la vela lo cuenta.
// v17.0.0 · F5/P0: v16.2.2 duplicó este const y la entrada del map
// (parche aplicado dos veces) — la app no compilaba. Una sola copia.
const String kSangreSilencio = 'SILENCIO';

const MethodChannel _canal = MethodChannel('com.fuego.launcher/peaje_alarm');

/// PEEK (sin consumir) del resultado persistido de la sangre: '' si no
/// hay nada pendiente. El can­al vive en MainActivity.kt.
Future<String> peekSangreResult() async {
  try {
    final r = await _canal.invokeMethod<String>('peekSangreResult');
    return r ?? '';
  } catch (_) {
    return '';
  }
}

/// Limpia el resultado — SOLO tras presentarlo (contrato §1).
Future<void> limpiarSangreResult() async {
  try {
    await _canal.invokeMethod<bool>('limpiarSangreResult');
  } catch (_) {}
}

/// La copia de cada veredicto — una sola fuente para la vela de la
/// casa y para la fase final de PeajeScreen (y para el test contrato).
class SangreCopia {
  final String kicker;
  final String titulo;
  final String cuerpo;
  const SangreCopia(this.kicker, this.titulo, this.cuerpo);
}

const Map<String, SangreCopia> kSangreCopia = {
  kSangreSalvada: SangreCopia(
    'EL PROGRAMA DE SANGRE',
    'RACHA SALVADA',
    'Saliste antes de que el latido se apagara: tu racha vive intacta '
        'y sin castigo. Lo que dejaste atrás sigue tras su puerta — '
        'volver a pedirlo pasa por el peaje, como siempre.',
  ),
  kSangrePerdida: SangreCopia(
    'EL PROGRAMA DE SANGRE',
    'LA RACHA ARDIÓ',
    'Te quedaste hasta el final del latido. La racha vuelve a cero y '
        'el fuego pierde un 10 %. La app queda bloqueada hasta mañana: '
        'la puerta decide tu regreso.',
  ),
  kSangreRechazada: SangreCopia(
    'EL PROGRAMA DE SANGRE',
    'OFERTA RECHAZADA',
    'Dijiste NO y saliste por tu pie: cero castigo, la racha intacta. '
        'La app queda bloqueada hoy — la conducta que se refuerza es '
        'la tuya.',
  ),
  kSangreSilencio: SangreCopia(
    'EL PROGRAMA DE SANGRE',
    'EL SILENCIO DECIDIÓ',
    'Dejaste pasar los 12 segundos sin responder: la ventana se tomó '
        'por un NO tardío. La racha sigue intacta, pero el fin del '
        'peaje cobra su −10 % de fuego. La app queda bloqueada hoy.',
  ),
  kSangreIndeterminada: SangreCopia(
    'EL PROGRAMA DE SANGRE',
    'SIN VEREDICTO',
    'El sistema no pudo demostrar qué pasó en esos 30 segundos (sin '
        'acceso de uso o eventos incompletos). Tu racha vive y el '
        'acceso sigue protegido por la puerta: ni castigo ni premio.',
  ),
};

SangreCopia copiaDe(String resultado) {
  final c = kSangreCopia[resultado];
  if (c != null) return c;
  // Veredicto desconocido (versión futura del nativo): honesto y
  // neutro, nunca inventa un resultado que no llegó.
  return const SangreCopia(
    'EL PROGRAMA DE SANGRE',
    'EL MINUTO SE CERRÓ',
    'El peaje terminó. La puerta decide tu regreso.',
  );
}

/// Presenta la vela del veredicto en la casa. Devuelve true si había
/// resultado y se mostró. Al CERRAR (CONTINUAR o toque fuera) se limpia
/// el estado: la interfaz ya lo presentó.
Future<bool> mostrarVelaSangre(BuildContext context, String resultado) async {
  if (resultado.isEmpty) return false;
  final copia = copiaDe(resultado);
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: FColors.scrim(0.53),
    builder: (ctx) => Dialog(
      backgroundColor: FColors.bg,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              copia.kicker,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9.5,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w600,
                color: FColors.ember,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              copia.titulo,
              textAlign: TextAlign.center,
              // v16.2.2 · F4.2 (P0-2): SIN const — FColors.ink es un
              // GETTER (no constante): con const el archivo NO compilaba
              // y arrastraba casa_viva/peaje/tests.
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 24,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
                color: FColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              copia.cuerpo,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 11.5,
                fontWeight: FontWeight.w300,
                height: 1.6,
                color: FColors.ink2,
              ),
            ),
            const SizedBox(height: 18),
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: FColors.ember,
                foregroundColor: const Color(0xFF141414),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'CONTINUAR',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  // La interfaz lo presentó: ahora sí, se consume.
  await limpiarSangreResult();
  return true;
}
