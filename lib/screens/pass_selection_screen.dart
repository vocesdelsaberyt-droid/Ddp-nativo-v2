// lib/screens/pass_selection_screen.dart
// ──────────────────────────────────────
// Menú de los 3 Pases Mindful.
// Aparece cuando el usuario intenta abrir una app de la lista negra por 1ª–3ª vez
// en el día. Muestra las 4 duraciones posibles con su coste en fuego.
// El usuario también puede cancelar (regresa al escritorio sin coste, sin uso).
//
// v4.5.0 (S3 EL JUEGO, decisión D3):
//   • EL DEFAULT VISUAL ES 5 MIN — la dosis de uso real del 80 % de las
//     necesidades legítimas. El capricho de 15 min se busca a propósito.
//   • LA ETIQUETA DEL PORQUÉ: tras elegir duración, una pregunta opcional
//     de un solo toque («¿Qué te trajo aquí?»). Registrar el disparador
//     es la mitad de la cura (Eyal) — y el patrón semanal se muestra
//     al pie de la pantalla.
//
// Lugar: lib/screens/pass_selection_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/fire_service.dart';
import '../services/voss_interception.dart';
import '../theme/fuego_tokens.dart';
// v17.0.0 · F5/P0: import que faltaba en v16.2.2 — llamaba a
// mostrarPanelPremium50() (panel compartido §19) sin importarlo y la
// app no compilaba.
import '../widgets/premium_umbral_panel.dart';

class PassSelectionScreen extends StatefulWidget {
  final String appName;
  final void Function(int minutes)? onPassSelected;

  const PassSelectionScreen({
    super.key,
    required this.appName,
    this.onPassSelected,
  });

  @override
  State<PassSelectionScreen> createState() => _PassSelectionScreenState();
}

class _PassSelectionScreenState extends State<PassSelectionScreen> {

  // ═══════════════════════════════════════════════════════════════════
  // v16 · r20 (§11+§12) · EL PANEL PREMIUM DE LOS 50 — el "PRÓXIMAMENTE"
  // ahora abre algo real: la meta de 50 usuarios como objetivo de comunidad
  // (NO contador inventado), la sostenibilidad del proyecto y el futuro
  // Premium. Acción principal: COMPARTIR (nativo por channel existente);
  // secundaria: CONTINUAR. Cierra elegante. Diseño premium, tokens FUEGO.
    // v16 · r28: delega en el widget compartido premium_umbral_panel.dart
  // (§19 — una sola fuente de verdad del panel de los 50).
  void _abrirPanelPremium(BuildContext context) =>
      mostrarPanelPremium50(context);



  /// null = eligiendo duración · >= 0 = eligiendo el porqué (minutos ya fijados).
  int? _pendingMinutes;

  /// Orden D3: 5 (la dosis real) primero, 2 (la emergencia) después,
  /// luego 10 y el capricho de 15 — que se busca a propósito.
  static const List<int> _ordenD3 = [5, 2, 10, 15];

  String _etiqueta(int minutes) {
    switch (minutes) {
      case 5:
        return 'LA DOSIS REAL';
      case 2:
        return 'LA EMERGENCIA';
      case 15:
        return 'EL CAPRICHO';
      default:
        return '';
    }
  }

  void _elegirDuracion(int minutes) {
    setState(() => _pendingMinutes = minutes);
  }

  void _registrarPorque(String? reason) {
    if (reason != null && _pendingMinutes != null) {
      // D3: un toque, opcional, sin fricción añadida.
      context.read<FireService>().recordPassReason(reason);
    }
    final minutes = _pendingMinutes;
    if (minutes == null) return;
    Navigator.of(context).pop(minutes);
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final passesLeft = fire.passesRemaining;
    final costs = FireService.passCosts;
    final pattern = fire.passReasonPattern;

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
          child: _pendingMinutes == null
              ? _pasoDuracion(fire, passesLeft, costs, pattern)
              : _pasoPorque(),
        ),
      ),
    );
  }

  // ─── Paso 1: la duración (5 min primero — D3) ──────────────────────
  // v5.13.0 (LA VOZ): la pantalla de pases también es punto de
  // intercepción (intento 1–3) — recibe la misma capa Voss que el
  // Peaje: etiquetado por franja arriba, reciprocidad en la intro,
  // espejo de SU FRASE y pregunta calibrada en la salida RESIST.
  Widget _pasoDuracion(
      FireService fire, int passesLeft, Map<int, int> costs,
      (String, int)? pattern) {
    final vossLine = VossInterception.lineFor(
      now: DateTime.now(),
      rotationSalt: fire.dailyAttempts,
      hasDream: fire.dream.trim().isNotEmpty,
    );
    final dreamMirror = VossInterception.mirrorFor(fire.dream);
    // v6.3.0 (AUDITORÍA · OVERFLOW): Column fija de ~660 px lógicos
    // con 4 opciones + Voss + espejo + patrón + salida → franjas
    // amarillas de RenderFlex overflow en pantallas ≤640 dp (gama
    // de entrada MUY común en el público objetivo). Ahora la columna
    // vive en un SingleChildScrollView (elástico) y el Spacer se
    // sustituye por aire fijo: en pantallas grandes se ve IDÉNTICO,
    // en pequeñas hace scroll en vez de romperse.
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$passesLeft pases conscientes restantes'.toUpperCase(),
            style:       TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 2,
              color: FColors.ink3,
            ),
          ),
          // v6.3.0 (AUDITORÍA · CONTEXTO PERDIDO): la pantalla recibía
          // appName y JAMÁS lo mostraba — en mitad del momento de la
          // tentación el usuario no sabía QUÉ app iba a abrirse con
          // el pase. La decisión consciente necesita el objeto de la
          // decisión delante (Voss: etiquetar el impulso concreto).
          if (widget.appName.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'VAS A ABRIR · ${widget.appName.trim().toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:       TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 2,
                color: FColors.ember,
              ),
            ),
          ],
          const SizedBox(height: 24),
          // v5.13.0: etiquetado Voss por franja (misma voz que el Peaje).
          Text(
            vossLine,
            style:       TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w300,
              color: FColors.ink,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          // v5.13.0: reciprocidad (Cialdini) — los pases son un regalo
          // diario, no un derecho. El coste visible lo lleva cada opción
          // (−N fuego); el sermón del «impuesto inevitable» se retira:
          // la planta de la distracción se queda (metáfora amada y
          // verificable). Registro tú (canon Arsenal §7).
          Text(
            'Un regalo diario, no un derecho. '
            'Elige cuánto tiempo vas a alimentar la distracción.',
            style:       TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: FColors.ink2,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),
          ..._ordenD3.map((minutes) {
            final cost = costs[minutes] ?? 0;
            return _PassOption(
              minutes: minutes,
              cost: cost,
              etiqueta: _etiqueta(minutes),
              destacado: minutes == 5,
              // v2.9.13 FIX: verificar canUsePass además de intensity >= cost.
              enabled: fire.intensity >= cost && fire.canUsePass,
              onTap: () => _elegirDuracion(minutes),
            );
          }),
          // D3: el patrón semanal del porqué — el espejo del disparador.
          if (pattern != null) ...[
            const SizedBox(height: 18),
            Text(
              'Esta semana: ${pattern.$2}% de tus pases fueron «${pattern.$1}».',
              style:       TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: FColors.ink3,
                height: 1.5,
              ),
            ),
          ],
          // v5.13.0: el espejo de SU FRASE antes de decidir (la misma
          // caja de resonancia del Peaje; abajo = cerca de la salida).
          if (dreamMirror != null) ...[
            // v14.54 · LA FRASE, EN SU SITIO — hairline sereno y la
            // voz desnuda (misma gramática que el peaje: una casa).
            const SizedBox(height: 14),
            Container(width: 34, height: 1, color: FColors.ink3),
            const SizedBox(height: 10),
            Text(
              dreamMirror,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:       TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w300,
                letterSpacing: .4,
                height: 1.65,
                color: FColors.ink2,
              ),
            ),
          ],
          // v15.9.4 · LA TREGUA — 30 min por semana, acumulables
          // hasta 1 h, racionada, sin coste de fuego. El interruptor
          // está AQUÍ (y en Ajustes·Funciones).
          _TreguaCard(fire: fire),
          const SizedBox(height: 14),
          // v15.9.2 · EL DORADO, PRÓXIMAMENTE — orden del Director:
          // en el pase que sale al abrir una app del cajón, la promesa
          // del premium ligada al hito colectivo (50 usuarios — meta real v16).
          // Persuasión honesta: el premium no se compra HOY; se
          // desbloquea cuando la casa llegue a 50.
          GestureDetector(
          onTap: () => _abrirPanelPremium(context),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: FColors.ember.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: FColors.ember, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EL DORADO · PRÓXIMAMENTE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: FColors.ember,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  // v16.2.1 · F4.1 §8: 50.000 en TODAS las superficies
                  // (antes «50 usuarios» — copy viejo contradictorio
                  // con premiumActivationUsers = 50000).
                  'Pases ilimitados, temas de fuego y más se desbloquean '
                  'para todos cuando la casa llegue a 50.000 usuarios — '
                  'la meta que sostiene la evolución de la casa. Cada día '
                  'limpio nos acerca.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w300,
                    height: 1.5,
                    color: FColors.ink2,
                  ),
                ),
              ],
            ),
          ),
          ), // v16 · r24: cierre del GestureDetector (wrap r20)
          const SizedBox(height: 24),
          // v5.13.0: pregunta calibrada de la salida RESIST (Arsenal §5)
          // — si no sabe responder qué quería conseguir, volver al
          // escritorio es fácil. El botón no cambia (cancelar siempre
          // es gratis: muro sin castigo).
          Text(
            VossInterception.exitQuestion(VossExit.resist),
            textAlign: TextAlign.center,
            style:       TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              fontStyle: FontStyle.italic,
              color: FColors.ink2,
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(-1),
              child:       Text(
                'Cancelar · regresar al escritorio',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink3,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // ─── Paso 2: el porqué (un toque, opcional — D3) ───────────────────
  Widget _pasoPorque() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(flex: 2),
              Text(
          '¿QUÉ TE TRAJO AQUÍ?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            letterSpacing: 4,
            color: FColors.ink2,
          ),
        ),
        const SizedBox(height: 16),
              Text(
          'Un toque. Opcional.\n'
          'Registrar el disparador es la mitad de la cura.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w300,
            color: FColors.ink,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 34),
        ...FireService.passReasons.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => _registrarPorque(r),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  border: Border.all(color: FColors.hairline, width: 0.5),
                ),
                child: Text(
                  r.toUpperCase(),
                  style:       TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: FColors.ink,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: TextButton(
            onPressed: () => _registrarPorque(null),
            child: Text(
              'Prefiero no decirlo · abrir el pase de ${_pendingMinutes ?? ''} min',
              style:       TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: FColors.ink3,
              ),
            ),
          ),
        ),
        const Spacer(flex: 2),
      ],
    );
  }
}

class _PassOption extends StatelessWidget {
  final int minutes;
  final int cost;
  final String etiqueta;
  final bool destacado;
  final bool enabled;
  final VoidCallback onTap;

  const _PassOption({
    required this.minutes,
    required this.cost,
    required this.etiqueta,
    required this.destacado,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // D3: el default visual (5 min) lleva el borde cálido de la marca.
    // v6.4.0 «LA PIEL»: las opciones son TARJETAS de verdad — radio
    // de casa (FR.r12), relleno de superficie (profundidad real, no
    // solo un contorno sobre negro) y el destacado con un aliento
    // ámbar en el fondo. El costo se lee como sello (11 w500).
    final borderColor = destacado
        ? FColors.ember.withOpacity(0.45)
        : (enabled ? FColors.hairline : FColors.hairline);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: const BorderRadius.all(Radius.circular(FR.r12)),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              color: destacado
                  ? FColors.ember.withOpacity(0.04)
                  : FColors.surface,
              borderRadius:
                  const BorderRadius.all(Radius.circular(FR.r12)),
              border: Border.all(color: borderColor, width: 0.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$minutes min',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.15,
                        color: enabled
                            ? FColors.ink
                            : FColors.ink3,
                      ),
                    ),
                    if (etiqueta.isNotEmpty)
                      Text(
                        etiqueta,
                        style: TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.5,
                          color: destacado
                              ? FColors.ember
                              : FColors.ink3,
                        ),
                      ),
                  ],
                ),
                Text(
                  '−$cost fuego',
                  style: TextStyle(
                    fontFamily: 'Sora',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: enabled
                        ? FColors.ink2
                        : FColors.ink3,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


// ═══════════════════════════════════════════════════════════════════
// v15.9.4 · LA TREGUA v2 — el comodín racionado (auditoría de
// producto): 30 min por SEMANA, acumulables hasta 1 h, sin coste de
// fuego. Encender/apagar a gusto: solo se cobran los minutos usados.
// ═══════════════════════════════════════════════════════════════════
class _TreguaCard extends StatelessWidget {
  final FireService fire;
  const _TreguaCard({required this.fire});

  String _fmt(int ms) {
    final m = (ms / 60000).round();
    if (m >= 60) return '${m ~/ 60} h ${m % 60} min';
    return '$m min';
  }

  @override
  Widget build(BuildContext context) {
    final disp = fire.treguaMsDisponible;
    final activa = fire.treguaActiva;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: activa ? FColors.bg : FColors.scrim(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: activa ? FColors.leaf : FColors.ink3, width: 0.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activa ? 'TREGUA ACTIVA' : 'LA TREGUA · COMODÍN',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                    color: activa ? FColors.leaf : FColors.ink2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activa
                      ? 'Apps restringidas abiertas · sin coste de fuego. '
                          'Quedan ${_fmt(disp)} del banco.'
                      : '30 min cada semana para emergencias '
                          '(${_fmt(disp)} en el banco). Sin coste de fuego; '
                          'se recarga sola cada lunes.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w300,
                    height: 1.45,
                    color: FColors.ink2,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch(
            value: activa,
            activeColor: FColors.leaf,
            onChanged: (v) => fire.setTregua(v),
          ),
        ],
      ),
    );
  }
}
