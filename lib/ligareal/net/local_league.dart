// LA LIGA LOCAL — la simulación del canon como backend.
// La piscina de 30 de FUEGO-v37.19, TAL CUAL: la app funciona sola para
// siempre (modo por defecto, y red de seguridad del modo real).
import 'dart:math' as math;

import 'league_backend.dart';

class LocalLeague implements LeagueBackend {
  @override
  bool get isRemote => false;

  // ── v17.6.0 · EL INTERRUPTOR REMOTO: la casa local no decide nada
  // de puertas — null deja el premium como esté. (El contrato define
  // un cuerpo por defecto, pero «implements» lo descarta: hay que
  // escribirlo aquí o la clase no compila — el error del Director.)
  @override
  Future<bool?> fetchPremiumGate() async => null;

  // ── v15.17.0 · EL CANJE: la demo local no canjea — solo la BD
  // real (pro_codes del SQL v7) entrega el oro.
  @override
  Future<RedeemResult> redeemPro({
    required String playerId,
    required String code,
  }) async =>
      const RedeemResult(ok: false, why: 'local-demo');

  // ── v15.14.0 · LAS TRIBUS: la demo local no tiene tribus de BD.
  // La puerta queda CERRADA aquí a propósito: solo el backend remoto
  // (con la tabla tribe_creators del SQL v5) puede fundar de verdad.
  @override
  Future<TribeResult> tribeCreate({
    required String playerId,
    required String name,
    Map<String, dynamic>? crest,
  }) async =>
      const TribeResult(ok: false, why: 'local-demo');

  @override
  Future<TribeResult> tribeJoin({
    required String playerId,
    required String code,
  }) async =>
      const TribeResult(ok: false, why: 'local-demo');

  @override
  Future<TribeResult> tribeLeave({required String playerId}) async =>
      const TribeResult(ok: false, why: 'local-demo');

  @override
  Future<TribeResult> tribeMine({required String playerId}) async =>
      const TribeResult(ok: false, why: 'local-demo');

  /// v15.15.0 · El estilo NO viaja desde la demo local (la BD manda).
  @override
  Future<bool> setStyle({
    required String playerId,
    required Map<String, dynamic> style,
  }) async =>
      false;

  /// v15.15.0 · Los rangos tampoco: solo el fundador real (en BD).
  @override
  Future<TribeResult> tribeSetRole({
    required String leaderId,
    required String memberId,
    required String role,
  }) async =>
      const TribeResult(ok: false, why: 'local-demo');

  /// v15.15.1 · El mundo real vive en la BD: la demo local no tiene
  /// ranking global — null y la vista pinta el canon de siempre.
  @override
  Future<List<Map<String, dynamic>>?> tribeWorld({
    required String playerId,
  }) async =>
      null;

  // la piscina canónica (model.dart _initialPool, aquí en crudo para no
  // acoplar el net al modelo de la vista)
  static const _kPool = [
    // nombre, semana, hoy, ayer, racha, legado, premium
    ['Víctor', 187, 100, 92, 61, 16400],
    ['Nayeli', 172, 76, 70, 28, 9300],
    ['Iker', 158, 58, 64, 12, 6800],
    ['Sofía', 141, 69, 60, 44, 12400],
    ['Marco', 128, 52, 48, 9, 4100],
    ['Lucía', 118, 47, 47, 17, 5600],
    ['María', 98, 71, 63, 33, 3400],
    ['Bruno', 91, 62, 58, 6, 720],
    ['Elena', 84, 38, 31, 21, 3900],
    ['Quique', 81, 49, 44, 14, 2600],
    ['Rosa', 79, 26, 30, 5, 1900],
    ['Tomás', 76, 41, 36, 11, 1600],
    ['Vera', 74, 18, 14, 3, 350],
    ['Unai', 71, 33, 28, 9, 1100],
    ['Petra', 69, 0, 6, 2, 6100],
    ['Chano', 66, 29, 24, 8, 2400],
    ['Olga', 64, 36, 30, 13, 4200],
    ['Dani', 61, 14, 10, 4, 800],
    ['Nerea', 59, 31, 26, 7, 1750],
    ['Iván', 56, 7, 3, 2, 480],
    ['Salma', 54, 23, 19, 10, 2900],
    ['Leo', 51, 27, 22, 6, 950],
    ['Alma', 49, 2, 1, 1, 120],
    ['Gael', 47, 19, 15, 5, 2100],
    ['Nora', 45, 11, 7, 3, 640],
    ['Teo', 43, 24, 18, 8, 3300],
    ['Iris', 41, 6, 2, 2, 410],
    ['Marcos', 39, 16, 11, 4, 1600],
    ['Luz', 37, 3, 0, 6, 90],
  ];

  final String youName;
  final int youFire;
  final int youToday;
  final int youYday;
  final int youStreak;
  final int youLegacy;

  LocalLeague({
    this.youName = 'TÚ',
    this.youFire = 95,
    this.youToday = 62,
    this.youYday = 56,
    this.youStreak = 34,
    this.youLegacy = 2850,
  });

  BoardSnapshot _snap(String playerId) {
    final players = <RemotePlayer>[
      RemotePlayer(
        id: playerId,
        name: youName,
        weekFire: youFire,
        today: youToday,
        yday: youYday,
        streak: youStreak,
        legacy: youLegacy,
        isYou: true,
      ),
      for (final r in _kPool)
        RemotePlayer(
          id: 'local-${r[0]}',
          name: r[0] as String,
          weekFire: r[1] as int,
          today: r[2] as int,
          yday: r[3] as int,
          streak: r[4] as int,
          legacy: r[5] as int,
        ),
    ];
    return BoardSnapshot(players: players, league: 0);
  }

  @override
  Future<BoardSnapshot?> join({
    required String playerId,
    required String playerName,
  }) async =>
      _snap(playerId);

  @override
  Future<BoardSnapshot?> refresh({required String playerId}) async =>
      _snap(playerId);

  @override
  Future<AddFireResult?> addFire({
    required String playerId,
    required int amount,
    String? opId, // v16.2.1 · F4.1 §4 · local: no aplica dedupe
  }) async =>
      AddFireResult(
          ok: true,
          today: math.min(100, youToday + amount),
          weekFire: youFire + amount);
}
