// lib/screens/tribe_screen.dart
// ─────────────────────────────────────
// v4.5.0 (S3 EL JUEGO, decisión D7) — LA TRIBU: el fuego compartido
// de 2 a 6 amigos.
//
// Las ligas dan competitividad; la tribu da responsabilidad.
//   • Cada día se ve quién encendió y a qué hora (llega con el
//     servidor de S4 — hoy tu fila ya es real).
//   • La tribu acumula una racha común que solo sobrevive si la
//     semana la aguanta el grupo.
//   • UN solo gesto social: ECHAR LEÑA — un toque, 1 por amigo y día.
//     Se da, no se compara: el gesto celebra al otro.
//
// Regla comercial (canon): UNA tribu es gratis para siempre.
//
// Lugar: lib/screens/tribe_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/fire_service.dart';
import '../services/tribe_service.dart';
import '../theme/fuego_tokens.dart';

class TribeScreen extends StatefulWidget {
  const TribeScreen({super.key});

  @override
  State<TribeScreen> createState() => _TribeScreenState();
}

class _TribeScreenState extends State<TribeScreen> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _friendCtrl = TextEditingController();
  bool _creando = false;

  @override
  void initState() {
    super.initState();
    // v4.6.0: al abrir la tribu, leer el estado REAL del servidor
    // (nombre + miembros que ya se unieron desde sus móviles).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // v17.1.0 · guarda de ciclo de vida: mismo patrón que el resto
      // de post-frames — el State puede estar difunto al dispararse.
      if (!mounted) return;
      context.read<TribeService>().fetchRemoteState();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _friendCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tribe = context.watch<TribeService>();
    final fire = context.watch<FireService>();

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          children: [
                  Text(
              'LA TRIBU',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                letterSpacing: 4,
                color: FColors.ink3,
              ),
            ),
            const SizedBox(height: 10),
                  Text(
              'El fuego compartido de 2 a 6 amigos.\n'
              'Se da, no se compara.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w300,
                color: FColors.ink,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 30),
            if (!tribe.hasTribe) ..._sinTribu(),
            if (tribe.hasTribe) ..._tribuViva(tribe, fire),
          ],
        ),
      ),
    );
  }

  // ─── Sin tribu: crear o unirse ─────────────────────────────────────
  List<Widget> _sinTribu() {
    if (!_creando) {
      return [
        _ghost('CREAR MI TRIBU', () => setState(() => _creando = true)),
        const SizedBox(height: 14),
              Text(
          'O únete con el código de un amigo',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            color: FColors.ink3,
          ),
        ),
        const SizedBox(height: 12),
        _campo(_codeCtrl, 'CÓDIGO · TRIBU-XXXX', _unirse),
        // v6.3.0 (AUDITORÍA · SALIDA INVISIBLE): unirse solo se podía
        // disparar con el botón ENVIAR del teclado. Si el teclado se
        // cerraba (tap fuera), NO había forma de enviar el código.
        // Botón visible de casa, siempre accesible.
        const SizedBox(height: 12),
        _ghost('UNIRME A ESA TRIBU', _unirse),
      ];
    }
    return [
      _campo(_nameCtrl, 'NOMBRE DE TU TRIBU', _crear),
      const SizedBox(height: 12),
      _ghost('CREAR · SE GENERA TU CÓDIGO', _crear),
      const SizedBox(height: 14),
      TextButton(
        onPressed: () => setState(() => _creando = false),
        child:       Text(
          'Mejor me uno por código',
          style: TextStyle(
            fontSize: 11,
            color: FColors.ink3,
            letterSpacing: 1,
          ),
        ),
      ),
    ];
  }

  Future<void> _crear() async {
    final tribe = context.read<TribeService>();
    await tribe.create(_nameCtrl.text);
    if (mounted) setState(() => _creando = false);
  }

  /// v6.3.0 (AUDITORÍA · AVISO EN CASA): snackbar con el lenguaje de
  /// la casa para los fallos de unión (código corto / no encontrado).
  void _aviso(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mensaje,
          style:       TextStyle(
            fontFamily: 'Sora',
            fontSize: 12,
            color: FColors.ink,
          ),
        ),
        backgroundColor: FColors.surface,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _unirse() async {
    final tribe = context.read<TribeService>();
    final code = _codeCtrl.text.trim();
    // v6.3.0 (AUDITORÍA · FALLO SILENCIOSO): códigos cortos y códigos
    // inexistentes se tragaban sin aviso — el usuario tecleaba, la
    // pantalla no hacía NADA y el código se perdía.
    if (code.length < 4) {
      _aviso('El código debe tener al menos 4 letras · TRIBU-XXXX');
      return;
    }
    final ok = await tribe.join(code);
    if (!mounted) return;
    if (!ok) {
      _aviso('Código no encontrado. Pídele a tu amigo que te lo reenvíe.');
      return;
    }
    _codeCtrl.clear();
  }

  // ─── La tribu viva ─────────────────────────────────────────────────
  List<Widget> _tribuViva(TribeService tribe, FireService fire) {
    return [
      // El frente de la tribu.
      Text(
        tribe.name ?? tribe.code!,
        textAlign: TextAlign.center,
        style:       TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w300,
          letterSpacing: 2,
          color: FColors.ember,
          height: 1.1,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'CÓDIGO ${tribe.code} · DÍA ${tribe.commonStreakDays} DE LA TRIBU',
        textAlign: TextAlign.center,
        style:       TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w400,
          letterSpacing: 2,
          color: FColors.ink3,
        ),
      ),
      const SizedBox(height: 24),

      // TU fila — la única 100 % real hoy.
      _FilaMiembro(
        nombre: 'TÚ',
        subtitulo: 'RACHA ${fire.streakDays} · ${fire.fireGainedThisWeek} FUEGO ESTA SEMANA',
        esYo: true,
      ),
      const SizedBox(height: 8),

      // Los amigos.
      for (final f in tribe.members)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _FilaMiembro(
            nombre: f,
            subtitulo: 'el fuego de tu tribu llega con la red',
            esYo: false, // v4.6.0 FIX COMPILACIÓN: param required sin valor
            lenaEchada: tribe.lenaSentToday(f),
            onLena: () => tribe.throwLena(f),
            onQuitar: () => tribe.removeFriend(f),
          ),
        ),

      // Invitar (si hay hueco).
      if (!tribe.full) ...[
        const SizedBox(height: 6),
        _campo(_friendCtrl, 'INVITAR A UN AMIGO · NOMBRE', _invitar),
        const SizedBox(height: 8),
      ] else
              Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            // v6.3.0 (AUDITORÍA · ORTOGRAFÍA): «6 fuegos son mejor
            // cuidado» → la forma correcta y natural.
            'Tribu completa · 6 fuegos se cuidan mejor',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color: FColors.ink3,
              letterSpacing: 1,
            ),
          ),
        ),

      const SizedBox(height: 22),
            Text(
        'Echar leña: +1 fuego a un amigo, un toque por amigo y día.\n'
        // v6.3.0 (AUDITORÍA · JERGA INTERNA): «(S4)» era jerga de
        // roadmap visible al usuario — lenguaje de persona.
        'La leña cruza al móvil de tu amigo con la sincronización —\n'
        'el gesto ya se cuenta desde hoy.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          color: FColors.ink3,
          height: 1.7,
        ),
      ),

      // DEV: probar el camino de RECEPCIÓN de leña.
      if (FireService.devModeEnabled) ...[
        const SizedBox(height: 18),
        _ghost('DEV · SIMULAR LEÑA RECIBIDA (+1)', () {
          fire.onLenaReceived('tribu');
        }),
      ],

      const SizedBox(height: 26),
      // v6.3.0 (AUDITORÍA · DESTRUCTIVA SIN RED): disolver una tribu
      // compartida por hasta 6 personas era un TextButton de UN toque
      // sin confirmación — un tap distraído destruía el vínculo social,
      // el principal ancla de retención. Confirmación breve y sin
      // dramatismo (la salida sigue siendo sin castigo).
      TextButton(
        onPressed: () async {
          final confirmado = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: FColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side:       BorderSide(
                    color: FColors.hairline, width: 0.5),
              ),
              title:       Text(
                'DISOLVER LA TRIBU',
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                  color: FColors.pearl,
                ),
              ),
              content:       Text(
                'La tribu se disuelve para ti, sin castigo.\n'
                'Tu fuego y tu racha no se tocan.\n\n'
                'Tu código dejará de funcionar para los demás.',
                style: TextStyle(
                  fontFamily: 'Sora',
                  fontSize: 13,
                  height: 1.6,
                  color: FColors.ink,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child:       Text(
                    'QUEDARME',
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      letterSpacing: 1.5,
                      color: FColors.ink2,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child:       Text(
                    'DISOLVER',
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                      color: FColors.ember,
                    ),
                  ),
                ),
              ],
            ),
          );
          if (confirmado == true && mounted) {
            await tribe.leave();
          }
        },
        child:       Text(
          'Disolver la tribu · sin castigo',
          style: TextStyle(
            fontSize: 11,
            color: FColors.ink3,
            letterSpacing: 1,
          ),
        ),
      ),
    ];
  }

  Future<void> _invitar() async {
    final tribe = context.read<TribeService>();
    final ok = await tribe.addFriend(_friendCtrl.text);
    if (ok && mounted) _friendCtrl.clear();
  }

  // ─── Widgets comunes ───────────────────────────────────────────────
  Widget _ghost(String texto, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(
              color: FColors.ember.withOpacity(0.5), width: 0.5),
        ),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style:       TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            letterSpacing: 3,
            color: FColors.ember,
          ),
        ),
      ),
    );
  }

  Widget _campo(TextEditingController ctrl, String hint, VoidCallback onDone) {
    return TextField(
      controller: ctrl,
      textCapitalization: TextCapitalization.characters,
      style:       TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w300,
        letterSpacing: 2,
        color: FColors.ink,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:       TextStyle(
          fontSize: 10,
          letterSpacing: 2,
          color: FColors.ink3,
        ),
        enabledBorder:       OutlineInputBorder(
          borderSide: BorderSide(color: FColors.hairline, width: 0.5),
        ),
        focusedBorder:       OutlineInputBorder(
          borderSide: BorderSide(color: FColors.ember, width: 0.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      onSubmitted: (_) => onDone(),
      // v6.3.0 (AUDITORÍA · DESCUBRIBILIDAD): acción «done» explícita
      // — el check del teclado cierra el teclado y deja el flujo listo
      // para el botón visible.
      textInputAction: TextInputAction.done,
    );
  }
}

// ─── Fila de miembro ────────────────────────────────────────────────
class _FilaMiembro extends StatelessWidget {
  final String nombre;
  final String subtitulo;
  final bool esYo;
  final bool lenaEchada;
  final VoidCallback? onLena;
  final VoidCallback? onQuitar;

  const _FilaMiembro({
    required this.nombre,
    required this.subtitulo,
    required this.esYo,
    this.lenaEchada = false,
    this.onLena,
    this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border.all(
          color: esYo
              ? FColors.ember.withOpacity(0.4)
              : FColors.hairline,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // El punto del fuego: tú siempre encendido (real), amigos en camino.
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: esYo ? FColors.ember : FColors.border,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: esYo ? FontWeight.w500 : FontWeight.w400,
                    letterSpacing: 1.5,
                    color: esYo ? FColors.ember : FColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitulo,
                  style:       TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.5,
                    color: FColors.ink3,
                  ),
                ),
              ],
            ),
          ),
          if (esYo) ...[
                  Icon(
              Icons.local_fire_department,
              size: 14,
              color: FColors.ember,
            ),
          ] else ...[
            // El único gesto social: ECHAR LEÑA.
            // v6.6.0 (LA BRASA · ÁREA TÁCTIL): el gesto central de la
            // tribu medía ~25 px de alto — el dedo falla, el gesto
            // social muere. Mínimo 44 de alto (canon Material táctil);
            // el chip no crece de ancho más que por su texto.
            GestureDetector(
              onTap: lenaEchada ? null : onLena,
              behavior: HitTestBehavior.opaque,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: lenaEchada
                        ? FColors.hairline
                        : FColors.ember.withOpacity(0.5),
                    width: 0.5,
                  ),
                ),
                child: Text(
                  lenaEchada ? 'LEÑA ECHADA' : 'ECHAR LEÑA +1',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 1.5,
                    color: lenaEchada
                        ? FColors.ink3
                        : FColors.ember,
                  ),
                ),
              ),
            ),
            if (onQuitar != null)
              // v6.3.0 (AUDITORÍA · ÁREA TÁCTIL): el icono de quitar
              // medía 12 px SIN padding — un tap accidental casi seguro
              // al alcanzar «ECHAR LEÑA». Ahora: área de 40×40 con el
              // icono centrado (guía Material: mínimo 48, 40 es el
              // límite honesto en una fila densa).
              GestureDetector(
                onTap: onQuitar,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(left: 4),
                  child:       Icon(
                      Icons.close, size: 14, color: FColors.border),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
