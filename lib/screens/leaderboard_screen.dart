// lib/screens/leaderboard_screen.dart
// ────────────────────────────────────────
// v6.5.0 — EL TABLÓN: la liga que se entiende.
//
// EL DIAGNÓSTICO (el Director: «está soso y no se entiende»):
//   La v5.1 era un archipiélago: 7 bloques con el MISMO peso visual
//   (todo a 8-11 px, todo hairline, todo grito tenue), sin tabla
//   continua — nunca veías DÓNDE estás ni a cuánto está el siguiente.
//   El percentil era una cifra que había que restar mentalmente y
//   la leyenda de tiers era una nota al pie críptica.
//
// EL REDISEÑO (qué hace mejor la competencia — y la ciencia):
//   • UNA sola columna de lectura (Duolingo: la liga que retiene es
//     una TABLA, no un collage). La cima → la escalera → TÚ.
//   • EL HÉROE ES EL PUESTO (Park 2021 — leaderboard design
//     principles: meta visible y personal; el «#4» grande es la meta).
//   • LA BARRA DE PERCENTIL sustituye a la leyenda: los tiers se
//     VEN como zonas del camino y tu brasa marca tu sitio. La meta
//     se vuelve espacial (Kosslyn: lo espacial se procesa de un
//     vistazo; lo numérico exige aritmética).
//   • NEAR-MISS SOLO ASCENDENTE: «+23» ámbar en el rival de arriba y
//     «A 23 DEL PUESTO Nº3» en el héroe (goal-gradient de Hull: el
//     esfuerzo crece al acercarse la meta). Los de abajo NO llevan
//     texto: su presencia en la tabla es la presión, jamás la letra
//     (canon v4.8.0: sin ansiedad de caída — Duolingo humilla con su
//     zona roja; FUEGO atrae hacia arriba).
//   • «SUBES N PUESTOS» efímero: solo se anuncia el ASCENSO (sesgo
//     de recompensa; las caídas se callan — el número ya está ahí).
//   • PODIO TABULAR: el Nº1 con metal dorado, sin bloques verticales
//     que rompen la tabla y comen pantalla.
//   • SALÓN DE LA FAMA compacto: la inmortalidad en una franja.
//   • LLEGADA EN CASCADA: cada fila asienta con 45 ms de retardo
//     (FM.settle) — la pantalla «llega», no «aparece».
//   • ESQUELETO de carga en vez de spinner (anti-«soso»).
//
// REGLA DEL TESTIGO (v4.3.0, sin cambios): sin Notario no se
// compite. La puerta sigue igual — el árbitro es sagrado.
//
// Estética: la casa — negro, ámbar, Sora, hairlines de 0.5. Los
// tiers añaden metal (oro/plata/bronce) sin romper la monotonía
// cálida: jerarquía de videojuego, no arcoíris.
// ─────────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/fire_service.dart';
import '../services/notario_service.dart';
import '../services/supabase_service.dart';
import '../widgets/count_up.dart';
import '../widgets/generative_avatar.dart';
import 'tribe_screen.dart';
import '../theme/fuego_tokens.dart';
import '../theme/f_route.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

/// v4.3.0 (FASE BLINDAJE): pantalla de PUERTA DE LA LIGA.
/// Lenguaje fácil: la liga es un torneo con árbitro. El Notario ES el
/// árbitro. Si lo apagas, puedes seguir entrenando (tu fuego es tuyo),
/// pero no cuentas para el ranking hasta volver a activarlo.
/// v5.0.0 (GUARDIA 2.0): el testigo es el ACCESO DE USO (sin
/// accesibilidad) — el mismo notario que alimenta EL MURO.
class _LeagueWitnessGate extends StatelessWidget {
  const _LeagueWitnessGate();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        // v6.9.13 (EL SWIPE CONTRARIO · pedido del Director: «el swipe
        // contrario vuelva a la home, igual que los demás swipes»):
        // la puerta de la liga también se cierra con el gesto — mismo
        // umbral y misma doble dirección que el cajón (vx ±60).
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx > 60 || vx < -60) Navigator.of(context).pop();
          },
          child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                    Text(
                'EL NOTARIO DECIDE\nQUIÉN COMPITE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                  color: FColors.ink,
                  letterSpacing: -0.5,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 24),
                    Text(
                'La liga es un torneo con árbitro.\n'
                'El Notario es el árbitro.\n\n'
                'Sin él, tu fuego sigue siendo tuyo\u2014\n'
                'pero no cuentas para el ranking.\n\n'
                'Todos los que compiten lo llevan activo.\n'
                'Nadie juega con reglas distintas.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: FColors.ink2,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 36),
              // Botón: activar el Notario (abre «Acceso de uso»).
              TextButton(
                onPressed: () => NotarioService.openSettings(),
                style: TextButton.styleFrom(
                  backgroundColor: FColors.ember,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(FR.r2),
                  ),
                ),
                child: const Text(
                  'ACTIVAR EL NOTARIO',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Volver sin drama: nada permanente.
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child:       Text(
                  'Seguir sin competir',
                  style: TextStyle(
                    fontSize: 12,
                    color: FColors.ink3,
                    letterSpacing: 1,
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
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  LeaderboardData? _data;
  bool _loading = true;
  StreamSubscription<LeaderboardData?>? _ligaSub;

  /// v6.5.0 — EL ANUNCIO DEL ASCENSO: recuerda el último puesto visto
  /// (por sesión). Si el servidor te sube, un aviso efímero lo CELEBRA;
  /// si te bajan, silencio (el canon manda: jamás ansiedad de caída).
  int? _lastRankSeen;
  int _riseSteps = 0;
  Timer? _riseTimer;

  @override
  void initState() {
    super.initState();
    _conectarLiga();
  }

  @override
  void dispose() {
    _ligaSub?.cancel();
    _riseTimer?.cancel();
    super.dispose();
  }

  /// v5.1.0: POLLING 30 s del contrato completo (top + around_me +
  /// champions + me). La anticipación es el motor; el chip EN VIVO
  /// late mientras la liga respira.
  void _conectarLiga() {
    // v6.6.0 (LA BRASA · VOZ): sin onError, un fallo del stream
    // dejaba el esqueleto latiendo para siempre. fetchLeagueData
    // ya degrada a datos fríos — esto es la red de seguridad.
    _ligaSub = SupabaseService.streamLeagueData().listen(
      _onData,
      onError: (_) {
        // v6.8.0: el esqueleto deja de latir — sin datos, la carta
        // «la liga viene en camino» toma el relevo (fix delsetState
        // imposible sobre el método _ligaEnCamino).
        if (mounted) {
          setState(() => _loading = false);
        }
      },
    );
  }

  void _onData(LeaderboardData? data) {
    if (!mounted || data == null) return;
    final rank = data.me?.rank;
    var rise = 0;
    if (rank != null && _lastRankSeen != null && rank < _lastRankSeen!) {
      rise = _lastRankSeen! - rank;
    }
    if (rank != null) _lastRankSeen = rank;
    setState(() {
      _data = data;
      _loading = false;
      if (rise > 0) {
        _riseSteps = rise;
        _riseTimer?.cancel();
        _riseTimer = Timer(const Duration(seconds: 5), () {
          if (mounted) setState(() => _riseSteps = 0);
        });
      }
    });
  }

  Future<void> _refrescar() async {
    final data = await SupabaseService.fetchLeagueData();
    if (!mounted || data == null) return;
    _onData(data);
  }

  /// Días hasta el próximo lunes (0 = hoy es lunes — folio en blanco).
  int get _diasParaLunes {
    final now = DateTime.now();
    return (DateTime.monday - now.weekday) % 7;
  }

  @override
  Widget build(BuildContext context) {
    final fire = context.watch<FireService>();

    // REGLA DEL TESTIGO: sin escudo, la puerta.
    if (!fire.leagueEligible) return const _LeagueWitnessGate();

    final diasLunes = _diasParaLunes;
    // v6.3.0 (AUDITORÍA · ORTOGRAFÍA): «EN 6 D» → «EN 6 DÍAS» — la
    // abreviatura unilateral rompía el registro sobrio de la casa.
    final lunes = diasLunes == 0
        ? 'HOY · FOLIO EN BLANCO'
        : 'EN $diasLunes DÍAS';

    return Scaffold(
      backgroundColor: FColors.bg,
      body: SafeArea(
        // v6.9.13 (EL SWIPE CONTRARIO · pedido del Director: «quiero que
        // al swipear abriendo el leaderboard, el swipe contrario vuelva
        // a la home (igual que los demás swipes)»). El tablón se abre
        // deslizando a la IZQUIERDA desde la home; su contrario (a la
        // derecha) lo devuelve — y por paridad con el cajón de apps,
        // AMBAS direcciones horizontales cierran. Umbral vx ±60, el
        // mismo del cajón: un solo lenguaje de gestos en toda la casa.
        // El ListView es vertical: cero conflicto con el scroll ni con
        // el RefreshIndicator (también vertical).
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx > 60 || vx < -60) Navigator.of(context).pop();
          },
          child: RefreshIndicator(
          color: FColors.ember,
          backgroundColor: FColors.bg,
          onRefresh: _refrescar,
          child: ListView(
            padding: const EdgeInsets.symmetric(
                horizontal: FS.s24, vertical: FS.s40),
            children: [
              // ─── La cabecera: QUIETA (el héroe es el puesto) ─────
              _StaggerIn(
                index: 0,
                child: _EncabezadoLiga(
                  vivo: _data?.isLive ?? false,
                  // v15.9.2 · HONESTIDAD (Play): sin conexión la Liga
                  // muestra rivales simulados — y lo DICE.
                  simulado: !(_data?.isLive ?? false),
                  lunes: lunes,
                ),
              ),
              const SizedBox(height: FS.s24),

              // ─── El contenido vivo ────────────────────────────────
              if (_loading)
                const _LoadingSkeleton()
              else if (_data == null)
                _ligaEnCamino()
              else ...[
                _StaggerIn(
                  index: 1,
                  child: _TarjetaPosicion(
                    fire: fire,
                    data: _data!,
                    riseSteps: _riseSteps,
                    objetivo: _siguienteObjetivo(),
                  ),
                ),
                const SizedBox(height: FS.s32),
                _StaggerIn(
                  index: 2,
                  child: _Tablon(
                    fire: fire,
                    data: _data!,
                  ),
                ),
                const SizedBox(height: FS.s32),
                if (_data!.champions.isNotEmpty) ...[
                  _StaggerIn(index: 3, child: _Campeones(data: _data!)),
                  const SizedBox(height: FS.s32),
                ],
                _StaggerIn(index: 4, child: _BotonTribu()),
                const SizedBox(height: FS.s24),
              ],
            ],
          ),
          ),
        ),
      ),
    );
  }

  /// El rival inmediatamente ENCIMA (para el verbo near-miss del héroe).
  /// Busca primero en around_me (los ±3 del contrato) y cae al top.
  LeaderRow? _siguienteObjetivo() {
    final me = _data?.me;
    if (me == null) return null;
    final around = _data!.aroundMe
        .where((r) => r.rank < me.rank)
        .toList()
      ..sort((a, b) => b.rank.compareTo(a.rank)); // el más cercano
    if (around.isNotEmpty) return around.first;
    final topAbove = _data!.top.where((r) => r.rank < me.rank).toList()
      ..sort((a, b) => b.rank.compareTo(a.rank));
    return topAbove.isNotEmpty ? topAbove.first : null;
  }

  // ─── Estado honesto: sin datos (sin red / sin migración) ──────────
  Widget _ligaEnCamino() {
    return       Padding(
      padding: EdgeInsets.symmetric(vertical: FS.s24),
      child: Column(
        children: [
          Text(
            'LA LIGA LLEGARÁ EN CUALQUIER MOMENTO',
            textAlign: TextAlign.center,
            style: FT.label,
          ),
          SizedBox(height: FS.s12),
          Text(
            'Sin red no hay tablero — pero tu fuego semanal\n'
            'sigue contando en tu móvil. Cuando la red vuelva,\n'
            'la semana entera se sincroniza sola.',
            textAlign: TextAlign.center,
            style: FT.bodyDim,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// LA CABECERA — un susurro: qué liga es y cuándo renace.
// ═══════════════════════════════════════════════════════════════════
class _EncabezadoLiga extends StatelessWidget {
  final bool vivo;
  // v15.9.3 · HONESTIDAD (cura del error v15.9.2): sin conexión la Liga
  // muestra rivales simulados — y lo DICE en el subtítulo.
  final bool simulado;
  final String lunes;

  const _EncabezadoLiga({
    required this.vivo,
    required this.simulado,
    required this.lunes,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
                  Text(
              'LIGA DE LA SEMANA',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 3,
                color: FColors.ink2,
              ),
            ),
            // v6.3.0 (AUDITORÍA · HONESTIDAD): el chip solo existe con
            // datos REALES del servidor — sobre la degradación local
            // prometía un latido que no existía. Sin servidor, sin
            // chip: el silencio es honesto.
            if (vivo) ...[
              const SizedBox(width: FS.s8),
              const _LiveChip(),
            ],
          ],
        ),
        const SizedBox(height: FS.s8),
        Text(
          simulado
              ? 'Rivales simulados · sin conexión con el Altar'
              : 'El folio renace el lunes · $lunes',
          textAlign: TextAlign.center,
          style: FT.caption.copyWith(
            fontSize: 10,
            letterSpacing: 1.5,
            color: FColors.ink3,
          ),
        ),
      ],
    );
  }
}

/// El chip EN VIVO — latido de brasa de 2 s. La liga está viva:
/// este punto late mientras alguien compite.
class _LiveChip extends StatefulWidget {
  const _LiveChip();

  @override
  State<_LiveChip> createState() => _LiveChipState();
}

class _LiveChipState extends State<_LiveChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: FColors.flame, width: 0.5),
        borderRadius: BorderRadius.circular(FR.r2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: Tween<double>(begin: 0.35, end: 1.0).animate(
              CurvedAnimation(parent: _ctl, curve: Curves.easeInOut),
            ),
            child: Container(
              width: 4,
              height: 4,
              decoration:       BoxDecoration(
                color: FColors.flame,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 6),
                Text(
            'EN VIVO',
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 8,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.5,
              color: FColors.ember,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// TU POSICIÓN — el héroe. El puesto ES la meta (Park 2021).
// ═══════════════════════════════════════════════════════════════════
class _TarjetaPosicion extends StatelessWidget {
  final FireService fire;
  final LeaderboardData data;
  final int riseSteps;
  final LeaderRow? objetivo;

  const _TarjetaPosicion({
    required this.fire,
    required this.data,
    required this.riseSteps,
    required this.objetivo,
  });

  @override
  Widget build(BuildContext context) {
    final me = data.me;

    // ── Aún sin competir esta semana: honesto y ascendente ──────────
    if (me == null) {
      return Container(
        padding: const EdgeInsets.symmetric(
            vertical: FS.s20, horizontal: FS.s16),
        decoration: BoxDecoration(
          border: Border.all(color: FColors.hairline, width: 0.5),
          borderRadius: BorderRadius.circular(FR.r12),
        ),
        child: Column(
          children: [
            CountUp(
              value: fire.fireGainedThisWeek,
              duration: const Duration(milliseconds: 900),
              style: FT.hero.copyWith(
                fontSize: 40,
                color: FColors.ember,
              ),
            ),
            const SizedBox(height: FS.s8),
            Text(
              'FUEGO DE ESTA SEMANA',
              style: FT.micro.copyWith(letterSpacing: 2, color: FColors.ink2),
            ),
            const SizedBox(height: FS.s12),
            Text(
              'Tu primer foco de hoy te siembra en la tabla.\n'
              'Toda leyenda empezó con 1 día.',
              textAlign: TextAlign.center,
              style: FT.caption.copyWith(height: 1.6),
            ),
          ],
        ),
      );
    }

    // ── Compitiendo: el PUESTO es el héroe ─────────────────────────
    final tier = SupabaseService.tierFromRank(me.rank, data.total);
    final tierInfo = _tierInfo(tier);

    return Container(
      padding: const EdgeInsets.fromLTRB(FS.s16, FS.s16, FS.s16, FS.s20),
      decoration: BoxDecoration(
        border: Border.all(color: tierInfo.color.withOpacity(0.35), width: 0.5),
        borderRadius: BorderRadius.circular(FR.r12),
        color: FColors.surfaceAlt,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // El sigilo propio — el yo que compite.
              GenerativeAvatar(
                username: fire.userName,
                seed: me.avatar,
                size: 52,
                highlight: true,
              ),
              const SizedBox(width: FS.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // EL PUESTO — la cifra que da sentido a todo.
                        CountUp(
                          value: me.rank,
                          duration: const Duration(milliseconds: 900),
                          prefix: '#',
                          style: FT.hero.copyWith(
                            fontSize: 38,
                            letterSpacing: -1.5,
                            color: FColors.ink,
                          ),
                        ),
                        const SizedBox(width: FS.s8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            'de ${data.total}',
                            style: FT.caption.copyWith(
                              fontSize: 11,
                              color: FColors.ink2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: FS.s8),
                    Row(
                      children: [
                        // El metal de identidad.
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            border:
                                Border.all(color: tierInfo.color, width: 0.5),
                            borderRadius: BorderRadius.circular(FR.r2),
                          ),
                          child: Text(
                            tierInfo.label,
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                              color: tierInfo.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: FS.s8),
                        Expanded(
                          child: Text(
                            _verboObjetivo(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                              color: FColors.ember,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: FS.s8),
              // El fuego semanal — la munición.
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  CountUp(
                    value: me.score,
                    duration: const Duration(milliseconds: 900),
                    style: FT.titleSm.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w300,
                      color: FColors.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'FUEGO',
                    style: FT.micro.copyWith(
                        letterSpacing: 2, color: FColors.ink3),
                  ),
                ],
              ),
            ],
          ),

          // v6.5.0 — EL ANUNCIO DEL ASCENSO: efímero, ámbar, solo
          // cuando el servidor te ha SUBIDO esta sesión.
          if (riseSteps > 0) ...[
            const SizedBox(height: FS.s12),
            _AvisoAscenso(steps: riseSteps),
          ],

          const SizedBox(height: FS.s16),
          // La banda de copy — SIEMPRE ascendente (canon v4.8.0).
          Text(
            _bandCopy(data.beatenPercent, me.rank, data.total),
            style: FT.caption.copyWith(fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: FS.s16),
          // LA BARRA — el mapa de la liga entera en una línea.
          _BarraPercentil(
            percentil: data.beatenPercent,
            miTier: tier,
          ),
        ],
      ),
    );
  }

  /// El verbo near-miss del héroe: a cuánto está el puesto de arriba.
  /// La meta cercana moviliza más que la meta lejana (goal-gradient).
  String _verboObjetivo() {
    final me = data.me!;
    if (me.rank <= 1) return 'DEFIENDES LA CIMA';
    final obj = objetivo;
    if (obj == null) return 'LA CIMA TE ESPERA';
    final delta = obj.score - me.score;
    if (delta <= 0) return 'EMPATE CON ${obj.name.toUpperCase()} — TU FOCO MANDA';
    return 'A $delta FUEGO DEL PUESTO Nº${obj.rank}';
  }

  /// Copy por banda — identidad de futuro, jamás castigo.
  String _bandCopy(double beats, int rank, int total) {
    if (rank <= 1) return 'El primer puesto se defiende con la guardia alta.';
    if (beats >= 95) return 'Casi toda la liga te mira desde abajo.';
    if (beats >= 75) return 'Ardes sobre la masa. El siguiente peldaño es la élite.';
    if (beats >= 50) return 'Mitad alta. El ascenso ya se ve desde aquí.';
    if (beats >= 25) return 'La liga entera te ve subir peldaño a peldaño.';
    if (beats > 0) return 'Toda leyenda empezó con 1 día. El fuego ya es tuyo.';
    return 'Tu primer foco de hoy te siembra en la tabla.';
  }
}

/// El aviso efímero de ascenso — se desvanece a los 5 s.
class _AvisoAscenso extends StatelessWidget {
  final int steps;

  const _AvisoAscenso({required this.steps});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: FColors.warnDim,
        borderRadius: BorderRadius.circular(FR.r2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
                Icon(Icons.north_east, size: 12, color: FColors.ember),
          const SizedBox(width: 6),
          Text(
            'SUBES $steps PUESTO${steps > 1 ? 'S' : ''}',
            style:       TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
              color: FColors.ember,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// LA BARRA DE PERCENTIL — la leyenda de tiers hecha ESPACIO.
// ═══════════════════════════════════════════════════════════════════
/// Zones (percentil 0-100, de izquierda a derecha):
///   bronce [0,40) · plata [40,75) · oro [75,95) · élite [95,100)
/// El extremo derecho es la CIMA (Nº1 = leyenda): una marca, no zona.
class _BarraPercentil extends StatefulWidget {
  final double percentil; // 0-100 (superado)
  final String miTier;

  const _BarraPercentil({required this.percentil, required this.miTier});

  @override
  State<_BarraPercentil> createState() => _BarraPercentilState();
}

class _BarraPercentilState extends State<_BarraPercentil>
    with SingleTickerProviderStateMixin {
  /// La brasa que marca tu sitio RESPIRA (2 s, alfa 0.65→1.0):
  /// tu posición está viva — el polling la puede mover.
  late final AnimationController _breath;

  static const _zones = <(String, double, Color)>[
    ('BRONCE', 40.0, FColors.tierBronze),
    ('PLATA', 35.0, FColors.tierSilver),
    ('ORO', 20.0, FColors.tierGold),
    ('ÉLITE', 5.0, FColors.tierElite),
  ];

  static const _tierZone = <String, String>{
    'bronze': 'BRONCE',
    'silver': 'PLATA',
    'gold': 'ORO',
    'elite': 'ÉLITE',
    'legend': 'ÉLITE',
  };

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = widget.percentil.clamp(0.0, 100.0);
    final miZona = _tierZone[widget.miTier] ?? 'BRONCE';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // El mapa: zonas + tu brasa. La pista vive abajo; la brasa
        // y su etiqueta se centran encima — el diamante PISA la línea.
        SizedBox(
          height: 34,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // La pista con sus zonas de metal.
              Positioned(
                left: 0,
                right: 0,
                bottom: 9,
                child: Row(
                  children: [
                    for (final (nombre, ancho, color) in _zones)
                      Expanded(
                        flex: ancho.round(),
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.only(right: 1),
                          decoration: BoxDecoration(
                            color: color.withOpacity(
                                nombre == miZona ? 0.55 : 0.22),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // La CIMA: marca final ámbar.
              Positioned(
                right: 0,
                bottom: 5,
                child: Container(
                  width: 2,
                  height: 12,
                  decoration: BoxDecoration(
                    color: FColors.ember.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
              // TU BRASA: desliza de 0 a tu percentil al llegar.
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: pct / 100),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final x = Alignment(t * 2 - 1, 0);
                  return Align(
                    alignment: x,
                    child: FadeTransition(
                      opacity: Tween<double>(begin: 0.65, end: 1.0)
                          .animate(CurvedAnimation(
                              parent: _breath, curve: Curves.easeInOut)),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'TÚ',
                            style: TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                              color: FColors.ember,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 7,
                            height: 7,
                            transformAlignment: Alignment.center,
                            // El diamante-brasa: cuadrado girado 45°.
                            transform: Matrix4.rotationZ(0.7853982),
                            decoration: BoxDecoration(
                              color: FColors.ember,
                              borderRadius: BorderRadius.circular(1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: FColors.ember.withOpacity(0.45),
                                  blurRadius: 6,
                                  spreadRadius: 0.5,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: FS.s8),
        // La nota al pie que MAPEA las zonas (sin aritmética mental).
        Text(
          'BRONCE · PLATA HASTA 40% · ORO HASTA 75% · ÉLITE HASTA 95% · Nº1 LEYENDA',
          textAlign: TextAlign.center,
          style: FT.micro.copyWith(fontSize: 8, letterSpacing: 1),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// EL TABLÓN — UNA tabla continua: la cima → tu escalera → TÚ.
// ═══════════════════════════════════════════════════════════════════
class _Tablon extends StatelessWidget {
  final FireService fire;
  final LeaderboardData data;

  const _Tablon({required this.fire, required this.data});

  /// Los vecinos del contrato (around_me, ±3) en su sitio de ranking:
  /// los de ENCIMA con su verbo ámbar (+N), TÚ en medio, los de
  /// DEBAJO en calma (su presencia ES la presión — sin letra).
  void _anadirVecinos(List<Widget> rows, LeaderRow me,
      {bool soloDebajo = false, Set<int> yaPintados = const {}}) {
    final antes = rows.length;
    final vecinos = data.aroundMe
        .where((r) =>
            r.rank != me.rank &&
            !yaPintados.contains(r.rank) &&
            r.rank > _topePintado &&
            (!soloDebajo || r.rank > me.rank))
        .toList()
      ..sort((a, b) => a.rank.compareTo(b.rank));
    var miFilaPuesta = false;
    for (final v in vecinos) {
      if (!miFilaPuesta && v.rank > me.rank) {
        rows.add(_FilaLiga(
          row: me,
          esMio: true,
          miNombre: fire.userName,
        ));
        miFilaPuesta = true;
      }
      rows.add(_FilaLiga(
        row: v,
        esMio: false,
        deltaArriba: v.rank < me.rank ? (v.score - me.score) : null,
      ));
    }
    // Sin vecinos (liga pequeña / primera semana): tu fila sola.
    if (!miFilaPuesta && rows.length == antes) {
      rows.add(_FilaLiga(
        row: me,
        esMio: true,
        miNombre: fire.userName,
      ));
    }
  }

  /// El último puesto ya pintado por la cima (0 si no hay top).
  int get _topePintado =>
      data.top.isEmpty ? 0 : data.top.take(3).last.rank;

  @override
  Widget build(BuildContext context) {
    final me = data.me;
    final rows = <Widget>[];

    // ── 1. LA CIMA: el top con metal (máx. 3 filas de gloria) ──────
    final cima = data.top.take(3).toList();
    var lastShownRank = 0;
    for (final row in cima) {
      final esMio = me != null && row.rank == me.rank;
      rows.add(_FilaLiga(
        row: row,
        esTop3: true,
        esMio: esMio,
        miNombre: esMio ? fire.userName : null,
      ));
      lastShownRank = row.rank;
    }

    if (cima.isEmpty) rows.add(const _FilaElipsis());
    // Los puestos ya pintados (para no repetirlos con los vecinos).
    final pintados = <int>{for (final r in cima) r.rank};
    if (me == null) {
      // ── Sin competir: la cima + el hueco que TE ESPERA ───────────
      if (cima.isNotEmpty) rows.add(const _FilaElipsis());
      rows.add(const _FilaFantasma());
    } else if (me.rank > lastShownRank) {
      // ── 2. LA ESCALERA: hueco + vecinos near-miss + TÚ ───────────
      if (lastShownRank > 0 && me.rank > lastShownRank + 1) {
        rows.add(_FilaElipsis(texto: '${me.rank - 1} PUESTOS HASTA LA CIMA'));
      }
      _anadirVecinos(rows, me, yaPintados: pintados);
    } else {
      // ── Estoy EN la cima: mi fila ya brilla arriba. El resto del
      //    top (si el servidor lo trajo y me rodea) fluye debajo.
      for (final row in data.top.skip(3)) {
        if (me.rank == row.rank) continue; // ya pintada arriba
        pintados.add(row.rank);
        rows.add(_FilaLiga(row: row, esMio: false));
      }
      // Vecinos por debajo que no vinieron en el top.
      _anadirVecinos(rows, me, soloDebajo: true, yaPintados: pintados);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
              Text(
          'EL TABLÓN',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w400,
            letterSpacing: 3,
            color: FColors.ink3,
          ),
        ),
        const SizedBox(height: FS.s8),
        // LA LEYENDA (una sola vez): el ámbar es la meta.
        Text(
          'EL ÁMBAR ES EL FUEGO QUE TE SEPARA DE LA CIMA · CADA MINUTO LIMPIO SUMA EN TU FILA',
          textAlign: TextAlign.center,
          style: FT.micro.copyWith(fontSize: 8, letterSpacing: 0.5),
        ),
        const SizedBox(height: FS.s16),
        ...rows,
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// LA FILA — la unidad del tablón. 48 px de alto; la tuya, 56.
// ═══════════════════════════════════════════════════════════════════
class _FilaLiga extends StatelessWidget {
  final LeaderRow row;

  /// ¿Top-3? → metalurgia (oro/plata/bronce en borde y medalla).
  final bool esTop3;

  /// ¿Es TU fila? → superficie elevada + borde ámbar + chip TÚ.
  final bool esMio;

  /// Nombre visible de tu fila (el del servidor puede ser «tú»).
  final String? miNombre;

  /// Fuego que te separa del rival de arriba (+N, ámbar).
  /// Solo para filas ENCIMA de la tuya — near-miss ascendente.
  final int? deltaArriba;

  const _FilaLiga({
    required this.row,
    this.esTop3 = false,
    this.esMio = false,
    this.miNombre,
    this.deltaArriba,
  });

  @override
  Widget build(BuildContext context) {
    final medalla = esTop3 ? _medallaDe(row.rank) : null;
    final nombre = esMio ? (miNombre ?? row.name) : row.name;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: EdgeInsets.symmetric(
        horizontal: esMio ? 14 : 12,
        vertical: esMio ? 12 : 10,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FR.r8),
        border: Border.all(
          color: esMio
              ? FColors.ember.withOpacity(0.55)
              : medalla != null
                  ? medalla.color.withOpacity(medalla.fuerza)
                  : FColors.hairline,
          width: 0.5,
        ),
        color: esMio
            ? FColors.surfaceAlt
            : medalla?.relleno ?? Colors.transparent,
      ),
      child: Row(
        children: [
          // La plaza: medalla (top-3) o número.
          SizedBox(
            width: 26,
            child: medalla != null
                ? Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: medalla.color.withOpacity(0.7), width: 0.5),
                      borderRadius: BorderRadius.circular(FR.r2),
                    ),
                    child: Text(
                      '${row.rank}',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: medalla.color,
                      ),
                    ),
                  )
                : Text(
                    '${row.rank}',
                    textAlign: TextAlign.center,
                    style:       TextStyle(
                      fontFamily: 'Sora',
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: FColors.ink3,
                    ),
                  ),
          ),
          const SizedBox(width: FS.s8),
          GenerativeAvatar(
            // Mi fila usa MI nombre → el MISMO sigilo del héroe.
            username: esMio ? (miNombre ?? row.name) : row.name,
            seed: row.avatar,
            size: esMio ? 34 : 26,
            highlight: esMio,
          ),
          const SizedBox(width: FS.s12),
          // Nombre (+ chip TÚ en tu fila).
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Sora',
                      fontSize: esMio ? 14 : 13,
                      fontWeight:
                          esMio ? FontWeight.w500 : FontWeight.w400,
                      letterSpacing: 0.2,
                      color: esMio ? FColors.ink : FColors.ink,
                    ),
                  ),
                ),
                if (esMio) ...[
                  const SizedBox(width: FS.s8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: FColors.ember.withOpacity(0.7), width: 0.5),
                      borderRadius: BorderRadius.circular(FR.r2),
                    ),
                    child:       Text(
                      'TÚ',
                      style: TextStyle(
                        fontFamily: 'Sora',
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        color: FColors.ember,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // La racha: años de disciplina en dos caracteres.
          if (row.streak != null && row.streak! > 0) ...[
            Text(
              '${row.streak}d',
              style:       TextStyle(
                fontFamily: 'Sora',
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: FColors.fog,
              ),
            ),
            const SizedBox(width: FS.s8),
          ],
          // EL ÁMBAR: el fuego que te separa de su puesto.
          if (deltaArriba != null && deltaArriba! > 0) ...[
            Text(
              '+$deltaArriba',
              style:       TextStyle(
                fontFamily: 'Sora',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
                color: FColors.ember,
              ),
            ),
            const SizedBox(width: FS.s8),
          ],
          // El fuego: la munición de la semana.
          Text(
            '${row.score}',
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: esMio ? 15 : 13,
              fontWeight: esMio ? FontWeight.w600 : FontWeight.w400,
              letterSpacing: -0.2,
              color: esMio
                  ? FColors.ember
                  : medalla?.color ?? FColors.ink2,
            ),
          ),
        ],
      ),
    );
  }
}

/// La metalurgia del top-3 (una sola fuente, junto a _tierInfo).
class _Medalla {
  final Color color;
  final double fuerza; // opacidad del borde
  final Color? relleno;
  const _Medalla(this.color, this.fuerza, this.relleno);
}

_Medalla? _medallaDe(int rank) {
  switch (rank) {
    case 1:
      return _Medalla(FColors.gold, 0.5, FColors.gold.withOpacity(0.06));
    case 2:
      // v6.6.0: el susurro de relleno ahora nace del TOKEN (antes
      // hex duplicado 0x0AB8B8C0) — mismo 4%, una sola fuente.
      return _Medalla(FColors.tierSilver, 0.35,
          FColors.tierSilver.withOpacity(0.04));
    case 3:
      return _Medalla(FColors.tierBronze, 0.35,
          FColors.tierBronze.withOpacity(0.04));
    default:
      return null;
  }
}

// ═══════════════════════════════════════════════════════════════════
// LA ELIPSIS — el hueco honesto entre la cima y tu escalera.
// ═══════════════════════════════════════════════════════════════════
class _FilaElipsis extends StatelessWidget {
  /// Texto opcional bajo los puntos (p. ej. puestos hasta la cima).
  final String? texto;

  const _FilaElipsis({this.texto});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: FS.s4),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _punto(),
              const SizedBox(width: FS.s8),
              _punto(),
              const SizedBox(width: FS.s8),
              _punto(),
            ],
          ),
          if (texto != null) ...[
            const SizedBox(height: 2),
            Text(
              texto!,
              style:       TextStyle(
                fontFamily: 'Sora',
                fontSize: 8,
                fontWeight: FontWeight.w400,
                letterSpacing: 1.5,
                color: FColors.ink3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _punto() => Container(
        width: 3,
        height: 3,
        decoration:       BoxDecoration(
          color: FColors.ink3,
          shape: BoxShape.circle,
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════
// LA FILA FANTASMA — tu asiento esperando (cuando aún no compites).
// ═══════════════════════════════════════════════════════════════════
/// Endowment (Kahneman): el hueco CON TU NOMBRE ya se siente tuyo.
/// El primer foco lo ocupa.
class _FilaFantasma extends StatelessWidget {
  const _FilaFantasma();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FR.r8),
        border: Border.all(color: FColors.border, width: 0.5),
      ),
      child: Row(
        children: [
                SizedBox(
            width: 26,
            child: Text(
              '?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Sora',
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: FColors.ink3,
              ),
            ),
          ),
          const SizedBox(width: FS.s8),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(FR.r2),
              border: Border.all(color: FColors.border, width: 0.5),
            ),
          ),
          const SizedBox(width: FS.s12),
          Expanded(
            child: Text(
              'TU FILA TE ESPERA',
              style: FT.caption.copyWith(
                fontSize: 12,
                letterSpacing: 0.5,
                color: FColors.ink2,
              ),
            ),
          ),
                Text(
            '1 FOCO',
            style: TextStyle(
              fontFamily: 'Sora',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: FColors.ember,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SALÓN DE LA FAMA — la inmortalidad en una franja.
// ═══════════════════════════════════════════════════════════════════
class _Campeones extends StatelessWidget {
  final LeaderboardData data;

  const _Campeones({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
              Text(
          'SALÓN DE LA FAMA · LA SEMANA PASADA',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w400,
            letterSpacing: 2.5,
            color: FColors.tierFame,
          ),
        ),
        const SizedBox(height: FS.s12),
        Container(
          padding: const EdgeInsets.symmetric(vertical: FS.s12, horizontal: FS.s12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FR.r8),
            border: Border.all(color: FColors.gold.withOpacity(0.18), width: 0.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final c in data.champions.take(3))
                SizedBox(
                  width: 88,
                  child: Column(
                    children: [
                      GenerativeAvatar(
                          username: c.name, seed: c.avatar, size: 32),
                      const SizedBox(height: FS.s8),
                      Text(
                        'Nº${c.rank}',
                        style:       TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          color: FColors.gold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:       TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0.3,
                          color: FColors.ink2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${c.score}',
                        style:       TextStyle(
                          fontFamily: 'Sora',
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: FColors.fog,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// TU TRIBU — el botón de la leña compartida (D7).
// ═══════════════════════════════════════════════════════════════════
class _BotonTribu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        FadeRoute(builder: (_) => const TribeScreen()),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: FS.s16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FR.r8),
          border: Border.all(color: FColors.ember.withOpacity(0.5), width: 0.5),
        ),
        child:       Text(
          'TU TRIBU · ECHAR LEÑA',
          textAlign: TextAlign.center,
          style: FT.label,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// LA CASCADA — cada bloque asienta con su retardo (llegada, no aparición).
// ═══════════════════════════════════════════════════════════════════
class _StaggerIn extends StatefulWidget {
  final int index;
  final Widget child;

  const _StaggerIn({required this.index, required this.child});

  @override
  State<_StaggerIn> createState() => _StaggerInState();
}

class _StaggerInState extends State<_StaggerIn> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    // Retardo escalonado: 60 ms base + 45 ms por bloque. El ojo lee
    // la cascada como INTENCIÓN (orden de lectura), no como retardo.
    Future.delayed(
      Duration(milliseconds: 60 + widget.index * 45),
      () {
        if (mounted) setState(() => _shown = true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: FM.settle,
      curve: FM.arrive,
      opacity: _shown ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: FM.settle,
        curve: FM.arrive,
        offset: _shown ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// EL ESQUELETO — la espera con forma de tablón (adiós, spinner).
// ═══════════════════════════════════════════════════════════════════
class _LoadingSkeleton extends StatefulWidget {
  const _LoadingSkeleton();

  @override
  State<_LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<_LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 0.6).animate(
        CurvedAnimation(parent: _ctl, curve: Curves.easeInOut),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // El héroe fantasma.
          Container(
            height: 128,
            decoration: BoxDecoration(
              color: FColors.surface,
              borderRadius: BorderRadius.circular(FR.r12),
            ),
          ),
          const SizedBox(height: FS.s32),
          // Cuatro filas fantasma — la forma del tablón que llega.
          for (var i = 0; i < 4; i++) ...[
            Container(
              height: i == 1 ? 56 : 48,
              decoration: BoxDecoration(
                color: FColors.surface,
                borderRadius: BorderRadius.circular(FR.r8),
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
      ),
    );
  }
}

// ─── La tabla de tiers (una sola fuente) ───────────────────────────
class _TierInfo {
  final String label;
  final Color color;
  const _TierInfo(this.label, this.color);
}

_TierInfo _tierInfo(String tier) {
  switch (tier) {
    case 'legend':
      return       _TierInfo('LEYENDA', FColors.ember);
    case 'elite':
      return       _TierInfo('ÉLITE', FColors.tierElite);
    case 'gold':
      return       _TierInfo('ORO', FColors.tierGold);
    case 'silver':
      return       _TierInfo('PLATA', FColors.tierSilver);
    default:
      return       _TierInfo('BRONCE', FColors.tierBronze);
  }
}
