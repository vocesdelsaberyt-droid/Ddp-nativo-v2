// lib/screens/redemption_screen.dart
// ─────────────────────────────────────
// v4.5.0 (S3 EL JUEGO, decisión D5) — EL RITUAL DE REENCENDIDO.
//
// Reciclada del viejo «Pacto de Redención Estoica» (que estaba
// doblemente muerta: canRedeem era imposible y ninguna ruta llegaba
// a ella). Conserva lo mejor que tenía — el tono del copy: «el error
// se paga con disciplina» — y cambia la dosis y la recompensa:
//
//   • LA DOSIS: un bloque de respiración guiada de 10 minutos
//     (no sesenta de acero — disciplina inmediata y pequeña).
//   • LA RECOMPENSA: tus brasas vivas — la racha renace de ellas,
//     no desde cero.
//
// Ruta alternativa (informada en pantalla): el día limpio siguiente
// también recoge las brasas solo (reencendido automático del motor).
//
// Lugar: lib/screens/redemption_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/fire_service.dart';
import '../theme/fuego_tokens.dart';

class ReencendidoScreen extends StatefulWidget {
  const ReencendidoScreen({super.key});

  @override
  State<ReencendidoScreen> createState() => _ReencendidoScreenState();
}

class _ReencendidoScreenState extends State<ReencendidoScreen>
    with TickerProviderStateMixin {
  /// Fase 0 = carta del ritual · 1 = respirando · 2 = renació.
  int _phase = 0;

  // Respiración: ciclo de 8 s (4 inhala + 4 exhala) como la batalla.
  late final AnimationController _breath;
  // Progreso total del ritual: 10 minutos.
  late final AnimationController _total;
  DateTime? _endsAt;

  bool get _breathing => _phase == 1;
  bool get _done => _phase == 2;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _total = AnimationController(
      vsync: this,
      duration: Duration(minutes: FireService.reencendidoFocusMinutes),
    );
    _total.addListener(() {
      if (_total.isCompleted && _breathing && mounted) {
        _completarRitual();
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _breath.dispose();
    _total.dispose();
    super.dispose();
  }

  Future<void> _completarRitual() async {
    final fire = context.read<FireService>();
    final renacio = await fire.reencenderDesdeBrasas();
    if (!mounted) return;
    setState(() => _phase = 2);
    debugPrint('Reencendido: ritual completado — renació: $renacio');
  }

  String get _restante {
    if (_endsAt == null) {
      final mins = FireService.reencendidoFocusMinutes;
      return '$mins:00';
    }
    final left = _endsAt!.difference(DateTime.now());
    if (left.isNegative) return '0:00';
    final m = left.inMinutes;
    final s = left.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();
    final brasas = fire.brasaCount;

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              // v5.14.0 «FORJA-V»: la carta decide por estado —
              // brasas vivas (ritual), brasas frías + pluma (FÉNIX),
              // o brasas frías sin pluma (el cierre honesto).
              if (_phase == 0 && fire.brasasVivas) ..._carta(brasas, fire),
              if (_phase == 0 && !fire.brasasVivas && fire.brasaFrias > 0)
                ...(fire.featherCount > 0
                    ? _cartaFenix(fire)
                    : _cartaFriaySinPluma()),
              // v6.6.0 (LA BRASA · EL HOYO): fase 0 sin brasas vivas NI
              // frías montaba CERO cartas — Spacers vacíos y pantalla
              // muda sin salida. Puede pasar tras el vencimiento total
              // (el Motor ya purgó las frías del disco). La misma voz
              // del cierre honesto, con su botón de salida.
              if (_phase == 0 && !fire.brasasVivas && fire.brasaFrias == 0)
                ..._cartaHoyo(),
              if (_breathing) ..._ritual(),
              if (_done) ..._renacido(fire),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FASE 0: la carta del ritual ───────────────────────────────────
  List<Widget> _carta(int brasas, FireService fire) {
    return [
            Icon(
        Icons.local_fire_department_outlined,
        color: FColors.ember,
        size: 34,
      ),
      const SizedBox(height: 22),
            Text(
        'EL RITUAL DE REENCENDIDO',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 4,
          color: FColors.ink2,
        ),
      ),
      const SizedBox(height: 18),
      Text(
        // v6.0.3 (T4) — EL RELOJ FINO + la etiqueta Voss: la ventana
        // con grano de minutos (la misma verdad tipográfica que la
        // home: «23 H 40 MIN») y LA ETIQUETA DEL BAUTISMO — «Usted
        // es de los que vuelve» — exactamente la identidad que este
        // ritual ejecuta (Voss: la etiqueta que el usuario confirmó
        // con ASÍ ES, viva en el momento de demostrarla).
        'Su racha se rompió y dejó $brasas brasas.\n'
        'Tienen ${fire.brasaClockLabel} de vida.',
        textAlign: TextAlign.center,
        style:       TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          color: FColors.ink,
          height: 1.6,
        ),
      ),
      const SizedBox(height: 10),
            Text(
        'Usted es de los que vuelve.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.3,
          color: FColors.ember,
          height: 1.6,
        ),
      ),
      const SizedBox(height: 22),
            Text(
        'El error se paga con disciplina inmediata y pequeña:\n'
        'diez minutos de respiración ahora, y su racha\n'
        'renace de las brasas — no desde cero.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w300,
          color: FColors.ink2,
          height: 1.6,
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.hairline, width: 0.5),
        ),
        child: Column(
          children: [
            Text(
              '· ${FireService.reencendidoFocusMinutes} minutos de respiración guiada',
              style: _perk(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '· Su racha renace en $brasas · la ventana sigue viva',
              style: _perk(),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
            Text(
        'Sin ritual, el primer día limpio también las recoge —\n'
        'pero la ventana de 48 h no espera para siempre.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: FColors.ink3,
          height: 1.6,
        ),
      ),
      const SizedBox(height: 28),
      _botonPrincipal(
        'REENCENDER · ${FireService.reencendidoFocusMinutes} MIN',
        () {
          setState(() {
            _phase = 1;
            _endsAt = DateTime.now().add(
              Duration(minutes: FireService.reencendidoFocusMinutes),
            );
          });
          // v6.3.0 (AUDITORÍA · BUG DEL RITUAL RECORTADO): forward
          // SIEMPRE desde 0. Antes, «Detener el ritual» hacía
          // _total.stop() sin reset → reanudar a mitad dejaba el
          // anillo avanzado: un ritual de 10 min «completaba» en los
          // minutos restantes y disparaba _completarRitual() con el
          // contador visual aún vivo. El reloj real (_endsAt) ya era
          // correcto; el controller era el que mentía.
          _total.forward(from: 0);
        },
      ),
      const SizedBox(height: 14),
      TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child:       Text(
          // v6.0.3 (T4): la salida digna con la puerta explícita —
          // volver sin renacer NO es fracasar: la ventana sigue
          // viva y el día limpio también recoge (winback amable,
          // cero vergüenza — Brehm: la puerta abierta desarma la
          // reactancia).
          'Volver sin renacer · las brasas siguen ahí',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: FColors.ink3,
            letterSpacing: 0.5,
          ),
        ),
      ),
    ];
  }

  // ─── FASE 0 (FÉNIX): brasas frías + pluma guardada ──────────────
  // v5.14.0 «FORJA-V» — la recompensa-historia de la forja encuentra
  // su momento: la ventana venció, pero la PLUMA DE FÉNIX que el
  // usuario ganó (5 % diario) revive las brasas caducadas. Se
  // consume al usarse; tras revivir, la carta normal del ritual.
  List<Widget> _cartaFenix(FireService fire) {
    return [
            Icon(
        Icons.auto_awesome,
        color: FColors.gold,
        size: 34,
      ),
      const SizedBox(height: 22),
            Text(
        'LA PLUMA DE FÉNIX',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 4,
          color: FColors.ink2,
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Su ventana venció y ${fire.brasaFrias} brasas se enfriaron.\n'
        'Pero la forja le cantó la pluma — y usted la guardó.\n'
        'Un solo toque: las brasas vuelven a la ventana de 48 horas.',
        textAlign: TextAlign.center,
        style:       TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          color: FColors.ink,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 22),
            Text(
        'El error se paga con disciplina — no con memoria\n'
        'de elefante. Lo que fue suyo, la pluma se lo devuelve.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: FColors.ink2,
          height: 1.6,
        ),
      ),
      const SizedBox(height: 28),
      _botonPrincipal('USAR LA PLUMA · REVIVIR LAS BRASAS', () async {
        final revivieron = await fire.usePhoenixFeather();
        if (!mounted) return;
        if (revivieron) {
          // Las brasas vuelven a la ventana: la carta del ritual
          // toma el relevo (setState — watch ya notificó).
          setState(() {});
        }
      }),
      const SizedBox(height: 14),
      TextButton(
        onPressed: () => Navigator.of(context).maybePop(),
        child:       Text(
          'Guardar la pluma · volver al fuego',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: FColors.ink3,
            letterSpacing: 0.5,
          ),
        ),
      ),
    ];
  }

  // ─── FASE 0 (SIN PLUMA): brasas frías y adiós honesto ────────────
  // Cero vergüenza (canon de la casa): las brasas se enfriaron, la
  // racha empieza de cero — y mañana es otro día de fuego.
  List<Widget> _cartaFriaySinPluma() {
    return [
            Icon(
        Icons.local_fire_department_outlined,
        color: FColors.ink3,
        size: 34,
      ),
      const SizedBox(height: 22),
            Text(
        'LAS BRASAS SE ENFRIARON',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 4,
          color: FColors.ink2,
        ),
      ),
      const SizedBox(height: 18),
            Text(
        'La ventana de 48 horas venció y las brasas\n'
        'ya no pueden reencender la racha.\n'
        'No pasa nada: mañana amanece con la llama nueva.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w300,
          color: FColors.ink2,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 28),
      _botonPrincipal('VOLVER AL FUEGO', () {
        Navigator.of(context).maybePop();
      }),
    ];
  }

  // ─── FASE 0 (hoyo): nada que reencender — el cierre con salida ────
  // v6.6.0 (LA BRASA): sin brasas vivas ni frías, esta pantalla era
  // un muro mudo. Mismo esqueleto y voz que el cierre honesto.
  List<Widget> _cartaHoyo() {
    return [
            Icon(
        Icons.local_fire_department_outlined,
        color: FColors.ink3,
        size: 34,
      ),
      const SizedBox(height: 22),
            Text(
        'AQUÍ NO QUEDÓ NADA',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 4,
          color: FColors.ink2,
        ),
      ),
      const SizedBox(height: 18),
            Text(
        'No hay brasas que reclamar: la racha\n'
        'empezó de cero hace tiempo.\n'
        'El fuego de hoy es el único que existe.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w300,
          color: FColors.ink2,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 28),
      _botonPrincipal('VOLVER AL FUEGO', () {
        Navigator.of(context).maybePop();
      }),
    ];
  }

  // ─── FASE 1: el ritual (respiración guiada) ────────────────────────
  List<Widget> _ritual() {
    return [
      // Anillo de progreso total.
      SizedBox(
        width: 230,
        height: 230,
        child: AnimatedBuilder(
          animation: Listenable.merge([_breath, _total]),
          builder: (context, _) {
            final t = _breath.value; // 0..1 ciclo de 8 s.
            // Inhala (0→0.5) crece · exhala (0.5→1) mengua.
            final breathScale =
                t < 0.5 ? (t / 0.5) : 1.0 - ((t - 0.5) / 0.5);
            final size = 90.0 + breathScale * 60.0;
            return Stack(
              alignment: Alignment.center,
              children: [
                // Anillo del ritual (10 min).
                SizedBox(
                  width: 230,
                  height: 230,
                  child: CircularProgressIndicator(
                    value: _total.value,
                    strokeWidth: 1.2,
                    color: FColors.ember,
                    backgroundColor: FColors.hairline,
                  ),
                ),
                // El círculo que respira.
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: FColors.ember.withOpacity(0.55),
                      width: 1.2,
                    ),
                  ),
                ),
                Text(
                  t < 0.5 ? 'INHALA' : 'EXHALA',
                  style:       TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 4,
                    color: FColors.ink2,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      const SizedBox(height: 30),
      Text(
        _restante,
        style:       TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w200,
          letterSpacing: -1,
          color: FColors.ink,
        ),
      ),
      const SizedBox(height: 8),
            Text(
        'Respira con el círculo.\nEl fuego no se reenciende solo: lo enciendes tú.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: FColors.ink2,
          height: 1.6,
        ),
      ),
      const SizedBox(height: 30),
      TextButton(
        onPressed: () {
          _total.stop();
          setState(() => _phase = 0);
        },
        child:       Text(
          'Detener el ritual · sin castigo',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: FColors.ink3,
            letterSpacing: 0.5,
          ),
        ),
      ),
    ];
  }

  // ─── FASE 2: renació ───────────────────────────────────────────────
  List<Widget> _renacido(FireService fire) {
    return [
            Icon(
        Icons.local_fire_department,
        color: FColors.ember,
        size: 40,
      ),
      const SizedBox(height: 24),
            Text(
        'LA RACHA RENACIÓ',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          letterSpacing: 4,
          color: FColors.ink,
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'DÍA ${fire.streakDays}.\n'
        'Perdió el resto — no lo perdió todo.\n'
        'DELE LEÑA.',
        textAlign: TextAlign.center,
        style:       TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          color: FColors.ink,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 34),
      _botonPrincipal(
        'VOLVER AL FUEGO',
        () => Navigator.of(context).maybePop(),
      ),
    ];
  }

  // ─── Widgets comunes ───────────────────────────────────────────────
  Widget _botonPrincipal(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.ink, width: 0.5),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style:       TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: FColors.ink,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }

  TextStyle _perk() {
    return       TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: FColors.pearl,
      height: 1.5,
    );
  }
}
