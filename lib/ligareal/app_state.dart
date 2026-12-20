// APP STATE v2 — el estado global de la casa completa.
// Espejo de los globales del canon: S (liga, en model.dart), OB (la senda),
// NT (pertenencia), TB/TP (tribu), TM (el mando), STYLE (tu estilo).
// Persistencia 1:1 con las claves localStorage del canon (tb2.*, ob.*, tc.*, lgEstilo).
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'core/firma_data.dart';
import 'data/canon_state.dart';
import 'data/model.dart';
import 'data/store.dart';
import '../services/entitlement_service.dart';
import 'net/league_backend.dart' show TribeResult;
import 'widgets/escudos_vela.dart' show Escudos;
import 'net/league_config.dart';
import 'net/league_sync.dart';

enum AppView { liga, cierre, sinEscudo, tribu, sinTribe, estilo }

/// Overlay abierto de TU TRIBU (solo uno a la vez, como el canon).
enum TribuSheet { none, tp, gw, mm, member, forge, clan, rw, kh }

/// Pantalla activa de LA SENDA (ob.scr del canon: cover|track|search|code|arma).
enum ObScr { cover, track, search, code, arma }

class AppState extends ChangeNotifier {
  LigaState liga = LigaState();

  /// v2.0 · LA LIGA REAL: el orquestador vive aquí. En modo LOCAL no
  /// toca nada (el canon manda); con league.json en modo supabase da de
  /// alta al dispositivo, sondea el tablón y reconcilia cada suma.
  LeagueSync? sync;
  LeagueConfig leagueCfg = LeagueConfig.fallback;

  bool get ligaReal => sync?.remoteActive ?? false;

  // ── navegación ──
  AppView view = AppView.liga;
  bool sheetOn = false; // la tabbar cede

  /// v37.17 · LA TABBAR CEDE DE VERDAD: con una hoja abierta (LA PUERTA,
  /// LA HOJA DE MANDO, tu perfil, EL BOTÍN) el dock baja el telón y la
  /// hoja manda hasta su último píxel — LOS AJUSTES DEL JEFE incluidos.
  bool get chromeCede => sheetOn || profileRank != null || botinOpen;

  // ── overlays de LA LIGA ──
  int? profileRank;
  bool botinOpen = false;
  bool rankupVeil = false;
  String rankupWhy = '';
  /// v4.0 · D26: la coreografía del ascenso vive en el teatro de la vista
  /// (AnimationController 2400ms); el seq cambia en cada subida y el teatro
  /// arranca desde 0. AppState NO programa timers del ascenso.
  int rankupSeq = 0;
  /// v4.0 · D26: el teatro avisa cuando termina (2400ms) y el velo se retira.
  void endRankupVeil() {
    if (rankupVeil) {
      rankupVeil = false;
      notifyListeners();
    }
  }
  String toastMsg = '';
  bool toastOn = false;
  bool pushShown = false;

  // ── skeleton + entrada coreografiada ──
  bool skeleton = true;
  bool desplSeen = false;

  /// v2.0 · ¿la app está en primer plano? El sondeo de la liga real
  /// SOLO respira con la app viva (nada de red en background).
  bool appResumed = true;

  // ═══ LA SENDA (OB) ═══
  ObScr obScr = ObScr.cover;
  int obStep = 0; // 0 = LA TRIBU · 1 = TU CAMINO
  bool obFed = false; // el leño ya voló en esta vida
  int obMax = 0;
  String obQ = '';
  String obFilter = 'abiertas'; // abiertas | todas | amigos
  bool obDemo = false; // probando premium (la llave de la demo)
  bool obKeyOpen = false; // LA LLAVE (overlay premium)
  bool obCerOn = false; // la bienvenida arde
  String obCerName = '';
  String obCerSub = '';
  bool obErr = false; // código no encontrado

  // ═══ PERTENENCIA (NT) ═══
  bool ntJoined = false;

  // ═══ TU TRIBU (TB / WAR / TP / TM) ═══
  String tbWar = 'ajustada';
  int warYou = WAR_SCEN['ajustada']!.you;
  int warRiv = WAR_SCEN['ajustada']!.riv;
  String tbLena = 'pendiente'; // pendiente | dada
  String? tbGivenTo; // a quién se la echaste
  String tbSeats = 'hueco'; // hueco | lleno
  int tbWins = 2;
  String tbFlames = 'finas'; // finas | grandes
  bool tcGemasOn = false; // la banda bajo el nombre — OFF por defecto (canon: tcLs('tc.gemas') === '1')
  String tcWorldMode = 'lista'; // lista | aros
  String tcAnimMode = 'caudal'; // caudal | orden (canon tcLs('tc.animMode') — LA RONDA)
  bool tcMandoHid = true; // el ojo: true = mando plegado
  String tpPrivacy = 'publica';
  List<TReq> tpReqs = const [
    TReq('ugo', 'Ugo', 100, 'DE LOS FAROS', 100, 12, 1, 53),
    TReq('petra', 'Petra', 44, 'DE TRIBU CENIZA', 44, 7, 2, 59),
  ];
  List<String> tpJoined = []; // ids acogidos por EL MANDO
  List<String> tpKicked = []; // ids expulsados
  Map<String, String> tbRanks = {}; // id → rango del canon (tb2.ranks)
  bool tpRenaming = false;
  String tribeName = TRIBE_NAME;

  // ── overlays de tribu ──
  TribuSheet tribuSheet = TribuSheet.none;
  int? mmCur; // id numérico del miembro en LA HOJA DE MANDO
  String mmMode = 'menu'; // menu | confirmKick
  int? memberIdx; // índice en tcSeatList del miembro abierto
  int? clanIdx; // índice en WORLD del clan abierto

  // ═══ MI NOMBRE (pedido del dueño: 1 cambio cada TRES MESES) ═══
  /// El nombre con el que el mundo te ve. Nace 'TÚ'; la primera forja
  /// es libre y después la forja se cierra 90 días (la cuenta atrás se
  /// narra como el canon: «2D 14H» con fmtCd2).
  String youName = 'TÚ';
  int? nameChangedAtMs; // epoch ms del último cambio (null = nunca)
  static const int kNameCooldownMs = 90 * 24 * 3600 * 1000; // TRES MESES

  bool get nameLocked =>
      nameChangedAtMs != null &&
      (DateTime.now().millisecondsSinceEpoch - nameChangedAtMs!) < kNameCooldownMs;

  Duration get nameCooldownLeft => nameLocked
      ? Duration(
          milliseconds: kNameCooldownMs -
              (DateTime.now().millisecondsSinceEpoch - nameChangedAtMs!))
      : Duration.zero;

  /// v37.20 · LA FIRMA: 24 LETRAS · SE CAMBIA CUANDO QUIERAS.
  void renameYou(String n) {
    final t = n.trim();
    if (t.isEmpty || t.length > 24) return;
    youName = t.toUpperCase();
    nameChangedAtMs = DateTime.now().millisecondsSinceEpoch;
    try {
      kv?.set('fuego.youName', youName);
      kv?.set('fuego.nameAt', '$nameChangedAtMs');
    } catch (_) {}
    sync?.rename(youName); // v2.0 · el tablón real conoce tu nombre nuevo
    notifyListeners();
  }

  /// El nombre con el que se pinta a un jugador (TÚ usa el suyo).
  String displayName(String name, {required bool you}) => you ? youName : name;

  // ═══ LA FIRMA · v37.20 — tu estilo de temporada (canon FIRMA_LIB) ═══
  String firmaStyle = 'casa'; // FIRMA.estilo
  String firmaLast = ''; // FIRMA.last — la temporada que la forjó
  bool presentaSeen = false; // tcLs('ob.presenta') — una vez en la vida
  bool presentaOn = false; // el overlay abierto tras la ceremonia

  /// El reloj de la casa (los tests pueden congelarlo).
  static DateTime? nowOverride;
  DateTime get now => nowOverride ?? DateTime.now();

  /// firmaWindowOpen del canon: la ventana abre con cada temporada nueva.
  bool firmaWindowOpen(DateTime n) => firmaLast != firmaSeasonKey(n);

  /// setFirma del canon: sólo desbloqueada + ventana abierta.
  bool setFirma(String k, DateTime n) {
    if (!kFirmaLib.any((f) => f.k == k)) return false;
    if (!firmaUnlocked(k, n)) return false;
    if (!firmaWindowOpen(n)) return false;
    firmaStyle = k;
    firmaLast = firmaSeasonKey(n);
    try {
      kv.set('lgFirma', jsonEncode({'estilo': firmaStyle, 'last': firmaLast}));
    } catch (_) {}
    return true;
  }

  // ═══ TU ESTILO (STYLE) ═══
  String styleCrown = 'real';
  String styleBorder = 'classic'; // v14.41 · el CLÁSICO, default de verdad
  bool styleTick = true;
  bool styleMedal = true;
  String styleKnot = 'brasa'; // brasa | rombo

  // ═══ v14.51 · LA CEREMONIA VIVA (canon v37.12 «LA CEREMONIA, MOMENTO») ═══
  // «el tab muere: la ceremonia aparece SOLA al cerrar la semana…
  // el banner de LA LIGA la devuelve si te la pierdes». La ventana:
  // del lunes 04:00 (el folio se blanquea) hasta 24 h después. El
  // ack viaja en kv ('cer.ack' = el lunes que abrió la semana vista)
  // — sobrevive a reinicios, sin doble cobro emocional.
  /// Fuerza EL RITUAL la próxima vez que la ceremonia tome la
  /// pantalla (el banner cuando la semana se perdió, el botón del
  /// taller del Director «DOMINGO 23:59»).
  bool cerForce = false;

  /// El lunes 04:00 que abrió ESTA semana (ms epoch).
  int get _cerSemanaAbierta =>
      nextMonday04(DateTime.now().millisecondsSinceEpoch) - 7 * 86400000;

  bool get _cerAck => int.tryParse(kv.get('cer.ack') ?? '') == _cerSemanaAbierta;

  /// ¿La semana cerró y su ceremonia AÚN no se ha visto? (ventana
  /// viva: lunes 04:00 → +24 h). Ella SOLA toma la pantalla.
  bool cerPendiente() {
    if (testMode) return false;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _cerSemanaAbierta >= 24 * 3600000) return false;
    return !_cerAck;
  }

  /// ¿La ventana pasó y la ceremonia sigue sin verse? El banner de
  /// LA LIGA la devuelve (canon cerBanner: «TU SEMANA QUEMÓ»).
  bool cerPerdida() {
    if (testMode) return false;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _cerSemanaAbierta < 24 * 3600000) return false;
    return !_cerAck;
  }

  /// El CTA del ritual: ENTRAR EN LA NUEVA SEMANA sella lo visto.
  void cerAckSemana() {
    kv.set('cer.ack', '$_cerSemanaAbierta');
    cerForce = false;
  }

  /// El portero: al arrancar y al volver del segundo plano, si la
  /// semana cerró y nadie la vio, la ceremonia toma la pantalla.
  void revisarCeremonia() {
    if (testMode) return;
    if (view == AppView.cierre) return;
    if (cerPendiente()) {
      view = AppView.cierre;
      notifyListeners();
    }
  }

  /// La ceremonia, a mano (el banner de la liga, el taller del
  /// Director). `forzar` = EL RITUAL aunque la ventana haya pasado.
  void abrirCeremonia({bool forzar = false}) {
    cerForce = forzar;
    view = AppView.cierre;
    notifyListeners();
  }

  // ═══ persistencia ═══
  KVStore kv = MemoryKV();
  bool get isPersisted => _persisted;
  static bool _persisted = false;

  /// modo test: sin timers pendientes (FakeAsync exige cierre limpio)
  static bool testMode = false;

  /// v17.4.0 · EL AVISO HONRADO — los avisos diferidos (skeleton,
  /// toasts, errores de alta) viven más que la pantalla que los pidió:
  /// sin oyentes vivos no se notifica (notificar a un árbol ya
  /// desmontado es la semilla de la familia «unmounted»). El estado
  /// sí muta: al volver la Liga, lee la verdad fresca.
  void _avisar() {
    if (hasListeners) notifyListeners();
  }

  AppState() {
    if (!testMode) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (skeleton) {
          skeleton = false;
          _avisar();
        }
      });
    }
  }

  /// Arranque con persistencia real (main.dart la llama tras path_provider).
  void boot(KVStore store) {
    kv = store;
    _persisted = true;
    youName = kv.get('fuego.youName') ?? 'TÚ';
    nameChangedAtMs = int.tryParse(kv.get('fuego.nameAt') ?? '');
    try {
      final fj = jsonDecode(kv.get('lgFirma') ?? '{}');
      if (fj is Map) {
        firmaStyle = fj['estilo'] is String ? fj['estilo'] : 'casa';
        firmaLast = fj['last'] is String ? fj['last'] : '';
      }
    } catch (_) {}
    if (!kFirmaLib.any((f) => f.k == firmaStyle) ||
        !firmaUnlocked(firmaStyle, now)) {
      firmaStyle = 'casa';
    }
    presentaSeen = kv.get('ob.presenta') == '1';
    ntJoined = kv.get('tb2.joined') == '1';
    obStep = clampN(int.tryParse(kv.get('ob.step') ?? '0'), 0, 1).toInt();
    obFed = kv.get('ob.fed') == '1';
    obMax = clampN(int.tryParse(kv.get('ob.max') ?? '0'), 0, 1).toInt();
    obDemo = kv.get('ob.demo') == '1';
    tbLena = kv.get('tb2.lenaGiven') != null ? 'dada' : 'pendiente';
    tbGivenTo = kv.get('tb2.lenaGiven');
    tbWins = int.tryParse(kv.get('tb2.wins') ?? '') ?? 2;
    tbFlames = kv.get('tb2.flames') ?? 'finas';
    tpPrivacy = kv.get('tb2.privacy') ?? 'publica';
    tcGemasOn = kv.get('tc.gemas') == '1'; // canon: solo '1' explícito enciende la banda
    tcWorldMode = kv.get('tc.worldMode') ?? 'lista';
    tcAnimMode = kv.get('tc.animMode') == 'orden' ? 'orden' : 'caudal';
    tcMandoHid = kv.get('tc.mandoHid') != '0';
    tribeName = kv.get('tb2.name') ?? TRIBE_NAME;
    try {
      final st = jsonDecode(kv.get('lgEstilo') ?? '{}');
      styleCrown = st['crown'] ?? 'real';
      styleBorder = st['border'] ?? 'classic';
      // v14.41 · LA MIGRACIÓN DE UNA SOLA VEZ — quien traía el LLAMA
      // del viejo default (nadie lo eligió: era el amanecer) migra al
      // CLÁSICO hoy (el filete de oro, cero lag). Quien lo ELIGE de
      // verdad en ESTILO queda sellado para siempre: la marca
      // lgBorderElegido sólo la escribe el dedo del Director.
      if (kv.get('lgBorderElegido') != '1' && kv.get('lgBorderV1441') != '1') {
        styleBorder = 'classic';
        kv.set('lgBorderV1441', '1');
      }
      styleTick = st['tick'] ?? true;
      styleMedal = st['medal'] ?? true;
      styleKnot = st['duelKnot'] ?? 'brasa';
    } catch (_) {}
    _syncLigaStyle(); // v4.0 · D15: TU ESTILO viste LA LIGA desde el arranque
    _bootLeague();
    notifyListeners();
  }

  /// v2.0 · El arranque de LA LIGA REAL: lee assets/league.json, monta el
  /// orquestador y (si está activada) da de alta al dispositivo y trae la
  /// primera foto del tablón. Sin config o sin red: nada cambia.
  void _bootLeague() {
    if (testMode) return; // los tests inyectan su propio sync
    sync?.dispose();
    sync = LeagueSync(this, config: leagueCfg);
    sync!.boot();
    // v15.15.0 · MI TRIBU REAL (SQL v5/v6): si este dispositivo ya
    // tiene membresía, la tribu y LOS RANGOS viven en la BD — aquí
    // se hidratan (los roles del fundador pisan los locales). Sin
    // v5/v6 o sin tribu: la demo local de siempre, cero ruido.
    _hidratarTribuReal();
  }

  Future<void> _hidratarTribuReal() async {
    final s = sync;
    final me = s?.playerId;
    if (s == null || me == null || !s.remoteActive) return;
    try {
      final r = await s.backend.tribeMine(playerId: me);
      if (r.tribeId == null) return;
      tribuReal = r;
      // LOS RANGOS de la BD pisan los locales: así el rango que el
      // líder te dio TE aparece (y a todos los de la tribu).
      final roles = <String, String>{};
      for (final m in r.members) {
        final id = '${m['id'] ?? ''}';
        final role = '${m['role'] ?? ''}';
        if (id.isNotEmpty && role.isNotEmpty && role != 'member') {
          roles[id] = role.toUpperCase();
        }
      }
      if (roles.isNotEmpty) {
        tbRanks.addAll(roles);
        _kv('tb2.ranks', jsonEncode(tbRanks));
        notifyListeners();
      }
    } catch (_) {}
    // v15.15.1 · EL MUNDO REAL (SQL v6.1): el ranking global de
    // tribus vive en la BD — se hidrata junto a la tribu propia.
    // Sin v6.1 o sin tribus: null y la vista pinta el canon local.
    try {
      mundoReal = await s.backend.tribeWorld(playerId: me);
      if (mundoReal != null) notifyListeners();
    } catch (_) {}
  }

  /// v15.15.1 · EL MUNDO DE VERDAD: filas de fn_tribe_world (id,
  /// name, code, crest, fire, vivos, lider, you). null = canon.
  List<Map<String, dynamic>>? mundoReal;

  /// Arranque de la liga sin persistencia (main.dart sin prefs).
  void bootLeagueOnly() => _bootLeague();

  /// v2.0 · EL PULL de LA LIGA (liga_view RefreshIndicator): trae la
  /// foto fresca del tablón real — o avisa honesto en modo local.
  Future<void> leaguePull() async {
    final s = sync;
    if (s == null) {
      showToast('LA LIGA ARDE');
      return;
    }
    await s.refresh(force: true);
  }

  /// Carga la config de la liga (main.dart la llama antes del boot si puede).
  Future<void> loadLeagueConfig() async {
    leagueCfg = await LeagueConfig.load();
  }

  /// v4.0 · D15 · EL PUENTE: las dos fuentes de verdad eran gemelas muertas —
  /// los widgets de LA LIGA leen liga.crown/border/duelKnot/medal/tick y los
  /// setters solo escribían style*. Ahora cada cambio de estilo se refleja
  /// EN VIVO en el podio (corona+borde), el duelo (nudo) y las filas
  /// (medalla+sello), como el canon (renderDuel 9945 · renderPodium 10184).
  void _syncLigaStyle() {
    liga.crown = styleCrown;
    liga.border = styleBorder;
    liga.duelKnot = styleKnot;
    liga.medal = styleMedal;
    liga.tick = styleTick;
    // v15.15.0 · TU ESTILO VIAJA A LA BD (SQL v6): cómo te ven los
    // demás se decide EN EL SERVIDOR — el dispositivo lo propone,
    // fn_set_style lo sella. Fire-and-forget: sin v6, queda local.
    sync?.setStyle({
      'crown': styleCrown,
      'border': styleBorder,
      'knot': styleKnot,
      'tick': styleTick,
      'medal': styleMedal,
      if (firmaStyle.isNotEmpty) 'firma': firmaStyle,
    });
  }

  void _kv(String k, String v) => kv.set(k, v);

  void notify() => notifyListeners();

  // ═══════════════ NAVEGACIÓN ═══════════════

  void switchView(AppView v) {
    // v37 · SIN TRIBU hereda la pestaña TRIBU
    if (v == AppView.tribu && !ntJoined && !obDemo) {
      v = AppView.sinTribe;
      obEnter();
    }
    // v37.4 · volver a TU TRIBU por tu pie apaga el espejo demo
    if (v == AppView.tribu && ntJoined && obDemo) {
      obDemo = false;
      _kv('ob.demo', '');
      kv.remove('ob.demo');
    }
    if (v == AppView.estilo) {
      setEstiloBadge(false);
    }
    view = v;
    notifyListeners();
  }

  bool estiloBadge = false;
  void setEstiloBadge(bool on) {
    estiloBadge = on;
    notifyListeners();
  }

  /// v4.1 · conquerThrone COMPLETO como el canon (15988): TÚ toma el
  /// trono de VERDAD — su fuego pasa al del campeón +6, su hoy baja a
  /// 34 (canon: Math.max(you.today,34)) y rerank() lo corona; el podio
  /// repinta con LA PESTAÑA DEL TRONO sobre su tarjeta. v4.0 sólo
  /// encendía la badge: el trono NUNCA cambiaba de dueño (el golden
  /// r5-liga-tu1 lo cazó: Víctor seguía de #1).
  void conquerThrone() {
    final l = liga;
    final you = l.you;
    final champ = l.byRank(1);
    if (you != null && champ != null && you != champ) {
      you.fire = champ.fire + 6;
      you.today = math.max(you.today, 34);
      l.rerank();
    }
    if (!estiloBadge) {
      estiloBadge = true;
      showToast('EL TRONO ES TUYO · VÍSTELO EN TU ESTILO');
    } else {
      notifyListeners();
    }
  }

  // ═══════════════ TOAST / HÁPTICA VISUAL ═══════════════

  // v16 · r27b (§11): bandera que pide abrir el PANEL Premium de los
  // 50 — la Vista la atiende (app_state no tiene BuildContext).
  bool premiumPanelOn = false;

  void showToast(String msg) {
    toastMsg = msg;
    toastOn = true;
    notifyListeners();
    if (!testMode) {
      Future.delayed(const Duration(milliseconds: 1900), () {
        toastOn = false;
        _avisar();
      });
    }
  }

  String tcToastMsg = '';
  bool tcToastOn = false;
  void tcToast(String msg) {
    tcToastMsg = msg;
    tcToastOn = true;
    notifyListeners();
    if (!testMode) {
      Future.delayed(const Duration(milliseconds: 2100), () {
        tcToastOn = false;
        _avisar();
      });
    }
  }

  // ═══════════════ LA LIGA (delega en LigaState) ═══════════════

  void openProfile(int rank) {
    profileRank = rank;
    sheetOn = true;
    notifyListeners();
  }

  void closeProfile() {
    profileRank = null;
    sheetOn = false;
    notifyListeners();
  }

  void sumarFuego() {
    // v15.19.3 · §2.2 · EL GUARDIA DE LOS ESCUDOS — sin las dos
    // llaves (superposición + uso de apps) no hay participación
    // válida: la vela bloquea la UI y ESTO bloquea la lógica. Aunque
    // alguien llegara al AVIVAR por otra vía, nada se suma, nada se
    // reporta al servidor: la competición exige juego limpio
    // verificable.
    if (!Escudos.completos) return;
    final l = liga;
    if (!l.risen) {
      playRankup();
      return;
    }
    const gain = 2;
    final you = l.you;
    final prevRank = you.rank;
    you.fire += gain;
    you.today = (you.today + gain).clamp(0, 100);
    l.rerank();
    sync?.reportFire(gain); // v2.0 · reconciliar con el servidor real
    if (you.rank != prevRank) {
      // v4.0 · D26: la secuencia completa la dirige el teatro de la vista
      // (2400ms: toast 650 → cruce 900 → brasas → velo 1320). Sin timers aquí.
      rankupVeil = true;
      rankupSeq++;
      final above = l.byRank(you.rank - 1);
      rankupWhy = 'Pasas a ${above?.name ?? ''} · ${you.fire} > ${above != null ? above.fire : 0} fuegos';
      showToast('SUBES AL #${you.rank} · +$gain FUEGO');
    } else {
      showToast('BLOQUE DE FOCO · +$gain FUEGO');
    }
    if (you.rank == 1) conquerThrone(); // v4.0 · D35
    notifyListeners();
  }

  void playRankup() {
    final l = liga;
    final you = l.you;
    // canon 10573: el fuego sube lo justo para pasar — el cruce es de VERDAD
    final gk = l.byRank(you.rank - 1);
    you.fire = math.max(you.fire + 4, (gk != null ? gk.fire : you.fire + 4) + 1);
    you.today = (you.today + 4).clamp(0, 100);
    l.rerank();
    l.risen = true;
    rankupVeil = true;
    rankupSeq++;
    final above = l.byRank(you.rank - 1);
    rankupWhy = 'Pasas a ${above?.name ?? ''} · ${you.fire} > ${above != null ? above.fire : 0} fuegos';
    showToast('SUBES AL #${you.rank}');
    if (you.rank == 1) conquerThrone(); // v4.0 · D35
    notifyListeners();
  }

  void togglePool() {
    liga.expanded = !liga.expanded;
    if (!desplSeen) desplSeen = true;
    notifyListeners();
  }

  void setWeekOpen(int? rank) {
    liga.weekOpenRank = (liga.weekOpenRank == rank) ? null : rank;
    notifyListeners();
  }

  void toggleWeekPop() {
    liga.weekPopOpen = !liga.weekPopOpen;
    notifyListeners();
  }

  void closeDuel() {
    final l = liga;
    if (l.duelClosed) return;
    final mine = l.you.today, theirs = l.rival?.today ?? 0;
    l.duelClosed = true;
    l.duelWon = mine > theirs ? 'win' : (mine < theirs ? 'lose' : 'tie');
    if (l.duelWon == 'win') {
      openBotin();
    } else if (l.duelWon == 'lose') {
      l.duelRevancha = true;
      showToast('CAÍDO · MAÑANA REVANCHA');
    } else {
      showToast('EMPATE · MAÑANA NUEVA CUERDA');
    }
    notifyListeners();
  }

  void openBotin() {
    botinOpen = true;
    sheetOn = true;
    notifyListeners();
  }

  void collectBotin() {
    // v16.1.1/1.2 · EL GUARDIA TAMBIÉN EN EL BOTÍN (auditoría H3-Liga
    // + adversarial N1): sin escudos no se suma ni se reporta — y la
    // hoja se CIERRA. Antes el no-op dejaba botinOpen/sheetOn clavados
    // en true (hoja atascada y chrome cediendo para siempre).
    if (!Escudos.completos) {
      if (botinOpen) {
        botinOpen = false;
        sheetOn = false;
        notifyListeners();
      }
      return;
    }
    final l = liga;
    if (!botinOpen) return;
    botinOpen = false;
    sheetOn = false;
    final you = l.you;
    you.fire += 5;
    you.today += 5;
    l.rerank();
    sync?.reportFire(5); // v2.0 · el botín también es fuego real
    showToast('BOTÍN RECOGIDO · +5 AL TABLÓN');
    if (you.rank == 1) conquerThrone(); // v4.0 · D35
    notifyListeners();
  }

  // ═══════════════ LA SENDA ═══════════════

  /// obEnter: la senda renace — el leño SIEMPRE puede volver a volar.
  void obEnter() {
    if (!obFed) obResetFed();
    obGoScr(ObScr.track);
    goStep(0);
  }

  void obResetFed() {
    // el arranque renace la hoguera (v37.11): nada que hacer aquí
    // más allá del estado en memoria
  }

  void obGoScr(ObScr s) {
    obScr = s;
    notifyListeners();
  }

  void goStep(int n) {
    obStep = n.clamp(0, 1);
    if (obStep > obMax) {
      obMax = obStep;
      _kv('ob.max', '$obMax');
    }
    _kv('ob.step', '$obStep');
    notifyListeners();
  }

  void obSetQ(String q) {
    obQ = q;
    notifyListeners();
  }

  void obSetFilter(String f) {
    obFilter = f;
    notifyListeners();
  }

  /// EL LEÑO VUELA: echar leña al fuego del paso 1.
  void obFeedFire() {
    if (!obFed) {
      obFed = true;
      _kv('ob.fed', '1');
    }
    goStep(1);
    notifyListeners();
  }

  /// LA LLAVE premium.
  void openKey() {
    obKeyOpen = true;
    notifyListeners();
  }

  void closeKey() {
    obKeyOpen = false;
    notifyListeners();
  }

  /// PROBARLO EN LA DEMO: el espejo premium se enciende.
  /// v15.0.0 · LA CAPA PRÓXIMAMENTE — mientras el umbral duerme,
  /// la demo NO enciende NADA (orden del Director: ninguna compra,
  /// ni simulada, se completa). La lógica queda intacta para el
  /// día del lanzamiento.
  /// v15.14.0 · EL CREADOR FUNDA DE VERDAD: si el premium EFECTIVO
  /// está encendido (el Director con su PRO de prueba de la Consola
  /// del Fundador — un mecanismo SOLO local) y el backend remoto
  /// responde, la tribu NACE EN LA BASE DE DATOS (fn_tribe_create:
  /// solo tribe_creators autorizados — la BD manda, no el cliente).
  /// Sin red o sin v5: la demo de siempre, la app jamás se rompe.
  void obKeyDemoGo() {
    // v15.17.0 · la tienda espera al umbral; el PRO ganado
    // (Director por identidad, amigos por canje) entra YA.
    if (!EntitlementService.instance.canUsePremiumFeatures) {
      obKeyOpen = false;
      premiumPanelOn = true; showToast('LA META: LOS 50 · EL PANEL SE ABRE');
      notifyListeners();
      return;
    }
    _fundarTribuRealONada();
  }

  /// v15.14.0 · LA FUNDACIÓN REAL — el camino del creador. El
  /// servidor decide (tribe_creators): un premium forjado en un
  /// cliente modificado recibe 'no-creator' y la casa sigue en la
  /// demo honrada de LOS RESPLANDORES. Cero regalos, cero roturas.
  Future<void> _fundarTribuRealONada() async {
    final s = sync;
    final ent = EntitlementService.instance;
    if (s != null && ent.canUsePremiumFeatures && s.remoteActive) {
      final playerId = s.playerId;
      if (playerId != null) {
        try {
          final r = await s.backend.tribeCreate(
            playerId: playerId,
            name: 'LOS RESPLANDORES',
          );
          if (r.ok) {
            tribuReal = r;
            _kv('tb2.tribe_id', r.tribeId ?? '');
            _kv('tb2.tribe_code', r.tribeCode);
            obDemo = true; // la vista viste la ceremonia de siempre
            _kv('ob.demo', '1');
            obKeyOpen = false;
            obGoScr(ObScr.arma);
            notifyListeners();
            return;
          }
          if (r.why == 'no-creator') {
            // La BD no lo autoriza (aún): sembrar tribe_creators y
            // reintentar. La puerta sigue cerrada desde el servidor.
            showToast('LA FORJA ESPERA · SIEMBRA AL CREADOR EN LA BD');
            obKeyOpen = false;
            notifyListeners();
            return;
          }
          // 'no-net' u otros: caer a la demo sin ruido.
        } catch (_) {}
      }
    }
    obDemo = true;
    _kv('ob.demo', '1');
    obKeyOpen = false;
    obGoScr(ObScr.arma);
    notifyListeners();
  }

  /// v15.14.0 · LA TRIBU REMOTA VIVA (si la fundación real triunfó).
  TribeResult? tribuReal;

  /// v15.14.0 · ENTRAR CON CÓDIGO — el camino real primero: si el
  /// código abre una tribu de la BD, se entra EN VERDAD (membresía
  /// persistente en tribe_members). El código demo de siempre
  /// (FUEGO-7K2M) sigue vivo para el mundo sin red.
  void obCodeGo(String code) {
    final c = code.trim().toUpperCase();
    if (c == INVITE_CODE) {
      obJoinDo();
      return;
    }
    // ¿Código de una tribu REAL? (formato FUEGO-XXXX): preguntar a
    // la BD y entrar de verdad; si no, el error de siempre.
    _unirseTribuRealONada(c);
  }

  Future<void> _unirseTribuRealONada(String code) async {
    final s = sync;
    final playerId = s?.playerId;
    if (s != null && playerId != null && s.remoteActive) {
      try {
        final r = await s.backend.tribeJoin(
          playerId: playerId,
          code: code,
        );
        if (r.ok) {
          tribuReal = r;
          _kv('tb2.tribe_id', r.tribeId ?? '');
          _kv('tb2.tribe_code', r.tribeCode);
          obCerName = r.tribeName;
          obCerSub = 'EL 5º ASIENTO ES TUYO · MAÑANA HAY LEÑA';
          obCerOn = true;
          notifyListeners();
          if (!testMode) {
            Future.delayed(const Duration(milliseconds: 1900), _joinFinish);
          }
          return;
        }
      } catch (_) {}
    }
    obErr = true;
    notifyListeners();
    if (!testMode) {
      Future.delayed(const Duration(milliseconds: 1600), () {
        obErr = false;
        _avisar();
      });
    }
  }

  void _joinFinish() {
    obCerOn = false;
    // v37.20 · LA PRESENTACIÓN: la ceremonia entrega la tribu y AHÍ
    // nace tu identidad (ASÍ TE VERÁN) — una sola vez en la vida.
    if (!presentaSeen) {
      presentaOn = true;
      notifyListeners();
      return;
    }
    _landTribu();
  }

  void _landTribu() {
    ntJoined = true;
    _kv('tb2.joined', '1');
    switchView(AppView.tribu);
    tcToast('YA ARDES CON LOS TUYOS');
    notifyListeners();
  }

  /// ASÍ SOY · ENTRAR: la presentación se despide y la tribu recibe.
  void presentaDone(String name, String firma) {
    final t = name.trim();
    if (t.isNotEmpty && t != 'TÚ') renameYou(t);
    setFirma(firma, now);
    presentaSeen = true;
    presentaOn = false;
    _kv('ob.presenta', '1');
    _landTribu();
  }

  /// UNIRSE (desde lista o código) → la bienvenida ARDE → TU TRIBU.
  void obJoinDo() {
    obCerName = TRIBE_NAME;
    obCerSub = 'EL 5º ASIENTO ES TUYO · MAÑANA HAY LEÑA';
    obCerOn = true;
    notifyListeners();
    if (!testMode) {
      Future.delayed(const Duration(milliseconds: 1900), _joinFinish);
    }
  }

  /// El telón de la ceremonia cae (los 1900ms del canon) — en test el
  /// reloj es manual: el arnés llama aquí para vivir el aterrizaje.
  void obCerFinish() => _joinFinish();

  // ═══════════════ TU TRIBU ═══════════════

  /// tcSeatList del canon: TÚ + miembros vivos + acogidos, hasta TC_CAP.
  List<TMember> seatList() {
    final list = <TMember>[TC_YOU];
    for (final m in TC_MEMBERS) {
      if (tbSeats == 'hueco' && m.id == 'tomas') continue;
      if (tpKicked.contains(m.id)) continue;
      list.add(m);
    }
    return list.take(TC_CAP).toList();
  }

  /// tcTribeEv: la pira crece con la tribu (.2 → .92).
  double tribeEv() {
    final sum = seatList().fold<int>(0, (a, m) => a + clampN(m.today, 0, 100).toInt());
    return .2 + clampN((sum / 620 * 100).round(), 0, 100) / 100 * .72;
  }

  // ── el ojo y el mando ──
  void toggleMando() {
    tcMandoHid = !tcMandoHid;
    _kv('tc.mandoHid', tcMandoHid ? '1' : '0');
    notifyListeners();
  }

  void setGemas(bool on) {
    tcGemasOn = on;
    _kv('tc.gemas', on ? '1' : '0');
    notifyListeners();
  }

  void setFlames(String f) {
    tbFlames = f;
    _kv('tb2.flames', f);
    notifyListeners();
  }

  void setWorldMode(String m) {
    tcWorldMode = m;
    _kv('tc.worldMode', m);
    notifyListeners();
  }

  /// canon TC_ARCS.setMode + wireVista swC: CAUDAL VIVO ↔ EN ORDEN (LA RONDA).
  void setAnimMode(String m) {
    tcAnimMode = m == 'orden' ? 'orden' : 'caudal';
    _kv('tc.animMode', tcAnimMode);
    notifyListeners();
  }

  // ── LA LEÑA ──
  bool get lenaGiven => tbLena == 'dada';

  void giveLena(TMember to) {
    if (lenaGiven) return;
    tbLena = 'dada';
    tbGivenTo = to.name.toUpperCase();
    _kv('tb2.lenaGiven', tbGivenTo!);
    giftSeq++; // v4.3 · el ticket del regalo: dispara el arco + tcFlare
    notifyListeners();
  }

  /// v4.3 · contador de leñas dadas — el caudal lo vigila para volar la
  /// brasa del regalo (canon TC_ARCS.ceremony) hasta la pira.
  int giftSeq = 0;

  // ── LA GUERRA (escenarios del panel; en la app real, el servidor) ──
  void setWarScene(String k) {
    if (!WAR_SCEN.containsKey(k)) return;
    tbWar = k;
    warYou = WAR_SCEN[k]!.you;
    warRiv = WAR_SCEN[k]!.riv;
    notifyListeners();
  }

  // ── overlays ──
  void openTribuSheet(TribuSheet s, {int? idx, int? id}) {
    tribuSheet = s;
    memberIdx = s == TribuSheet.member ? idx : memberIdx;
    clanIdx = s == TribuSheet.clan ? idx : clanIdx;
    mmCur = s == TribuSheet.mm ? id : mmCur;
    if (s == TribuSheet.mm) mmMode = 'menu';
    sheetOn = s != TribuSheet.none;
    notifyListeners();
  }

  void closeTribuSheet() {
    tribuSheet = TribuSheet.none;
    sheetOn = profileRank != null || botinOpen;
    notifyListeners();
  }

  // ── LA PUERTA (tp): EL MANDO del jefe ──
  void tpAccept(String id) {
    tpReqs = tpReqs.where((r) => r.id != id).toList();
    tpJoined.add(id);
    notifyListeners();
  }

  void tpReject(String id) {
    tpReqs = tpReqs.where((r) => r.id != id).toList();
    notifyListeners();
  }

  void tpKick(String id) {
    if (!tpKicked.contains(id)) tpKicked.add(id);
    if (tpJoined.contains(id)) tpJoined.remove(id);
    notifyListeners();
  }

  void tpSetRanks(Map<String, String> ranks) {
    tbRanks = ranks;
    _kv('tb2.ranks', jsonEncode(ranks));
    notifyListeners();
  }

  void tpStartRename() {
    tpRenaming = true;
    notifyListeners();
  }

  void tpApplyRename(String name) {
    final nm = name.trim().toUpperCase();
    if (nm.isNotEmpty) {
      tribeName = nm;
      _kv('tb2.name', nm);
    }
    tpRenaming = false;
    notifyListeners();
  }

  void tpSetPrivacy(String p) {
    tpPrivacy = p;
    _kv('tb2.privacy', p);
    notifyListeners();
  }

  /// Abandonar la tribu (btnNoTribe del panel canon).
  void leaveTribe() {
    ntJoined = false;
    kv.remove('tb2.joined');
    notifyListeners();
  }

  // ── LA HOJA DE MANDO (mm) ──
  void mmSetMode(String m) {
    mmMode = m;
    notifyListeners();
  }

  void mmRangoApply(String id, String rango) {
    tbRanks[id] = rango;
    _kv('tb2.ranks', jsonEncode(tbRanks));
    mmMode = 'menu';
    tcToast('EL RANGO ES SUYO · $rango');
    notifyListeners();
    // v15.15.0 · EL RANGO VIAJA (SQL v6): fn_tribe_set_role lo sella
    // en tribe_members.role — SOLO el fundador puede. El miembro lo
    // VE al volver a entrar (fn_tribe_mine trae su role). Sin v6 o
    // sin corona: queda local como siempre, la app no se rompe.
    _subirRangoTribu(id, rango);
  }

  Future<void> _subirRangoTribu(String memberId, String rango) async {
    final s = sync;
    final me = s?.playerId;
    if (s == null || me == null || !s.remoteActive) return;
    try {
      await s.backend.tribeSetRole(
        leaderId: me,
        memberId: memberId,
        role: rango,
      );
    } catch (_) {}
  }

  // ═══════════════ TU ESTILO ═══════════════

  void _saveEstilo() {
    _kv('lgEstilo', jsonEncode({
      'crown': styleCrown,
      'border': styleBorder,
      'tick': styleTick,
      'medal': styleMedal,
      'duelKnot': styleKnot,
    }));
  }

  void setCrown(String k) {
    if (!CROWN_LABEL.containsKey(k)) return;
    styleCrown = k;
    _saveEstilo();
    _syncLigaStyle(); // v4.0 · D15
    notifyListeners();
  }

  void setBorder(String b) {
    if (!BORDER_LABEL.containsKey(b)) return;
    styleBorder = b;
    // v14.41 · EL SELLO DEL DEDO — elegir un borde es del Director:
    // a partir de aquí, ninguna migración lo toca jamás.
    if (isPersisted) kv.set('lgBorderElegido', '1');
    _saveEstilo();
    _syncLigaStyle(); // v4.0 · D15
    notifyListeners();
  }

  void toggleTick() {
    styleTick = !styleTick;
    _saveEstilo();
    _syncLigaStyle(); // v4.0 · D15
    showToast(styleTick ? 'EL SELLO SE MUESTRA' : 'EL SELLO OCULTO — sigue siendo tuyo');
    notifyListeners();
  }

  void toggleMedal() {
    styleMedal = !styleMedal;
    _saveEstilo();
    _syncLigaStyle(); // v4.0 · D15
    showToast(styleMedal ? 'LA MEDALLA SE MUESTRA' : 'LA MEDALLA SE OCULTA — sigues siendo EL DORADO');
    notifyListeners();
  }

  void toggleKnot() {
    styleKnot = styleKnot == 'rombo' ? 'brasa' : 'rombo';
    _saveEstilo();
    _syncLigaStyle(); // v4.0 · D15
    showToast(styleKnot == 'rombo'
        ? 'EL ROMBO VUELVE · LA GEMA DE SIEMPRE'
        : 'LA BRASA ARDE · LA LLAMA DE LA CASA');
    notifyListeners();
  }

  /// SER EL DORADO (demo): TÚ pasa a premium y la medalla se enciende.
  /// v15.0.0 · LA CAPA PRÓXIMAMENTE — bloqueado mientras el umbral
  /// duerme: NINGÚN camino enciende el premium (ni el estético).
  void becomeDorado() {
    if (!EntitlementService.instance.canUsePremiumFeatures) {
      // v17.6.0 · NADA MUERTO: el botón del estilo SIEMPRE contesta —
      // sin premium, la cinta PRÓXIMAMENTE (como todo lo dorado).
      showToast('EL DORADO · PRÓXIMAMENTE — despierta con los 50.000');
      return;
    }
    final you = liga.pool.firstWhere((u) => u.you, orElse: () => liga.you);
    if (!you.premium) {
      you.premium = true;
      liga.rerank();
      showToast('EL DORADO ERES TÚ (demo) · la tuya');
      notifyListeners();
    }
  }
  /// v17.4.0 · EL SONDEO MUERE CON SU ESTADO — en el camino solitario
  /// (sin cache, keepAlive=false) el AppState se dispone y su
  /// LeagueSync._timer debe parar con él (antes sólo paraba por
  /// suerte). El camino precalentado sigue dormido por appResumed.
  @override
  void dispose() {
    sync?.dispose();
    super.dispose();
  }

}

/// Scope heredable — un solo estado para toda la app.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState notifier, required super.child})
      : super(notifier: notifier);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
