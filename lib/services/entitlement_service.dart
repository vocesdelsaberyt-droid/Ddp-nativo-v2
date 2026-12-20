// lib/services/entitlement_service.dart
// ─────────────────────────────────────────────────────────────────
// FUEGO v4.7.0 — LA PUERTA PRO: mérito primero, dinero después.
// v5.10.0 — EL UMBRAL: el premium DUERME hasta los 50 (meta v16 · §12).
//
// FILOSOFÍA (la regla comercial del canon, decidida por el Director):
//   «FREE completo. PRO se gana o se compra — pero aquí el dinero NO
//   compra nada que el mérito no pueda conseguir.»
//
//   · FREE        → la app es COMPLETA para siempre: muro, pases,
//                   racha, liga, rituales. FUEGO no secuestra la
//                   recuperación detrás de un pago — sería cobrar por
//                   la medicina y regalar la enfermedad (el modelo de
//                   la industria que combatimos).
//   · PRO (MÉRITO)→ 7 DÍAS LIMPIOS = 30 DÍAS PRO. Repetible para
//                   siempre. El usuario adicto que más necesita las
//                   herramientas premium es el que MENOS fricción de
//                   pago puede tolerar: el mérito es su moneda.
//                   (Auto-eficacia de Bandura: la recompensa que se
//                   GANA refuerza la identidad más que la comprada.)
//   · PRO (COMPRA)→ llegará con Play Billing cuando el UMBRAL se abra.
//   · FUNDADOR    → precio vitalicio de lanzamiento (era abierta).
//                   Ser fundador es ESTATUS permanente (Carnegie).
//
// v5.10.0 · EL UMBRAL (decisión del Director, 30-08):
//   El premium NO está disponible hasta los 50 usuarios de comunidad.
//   Motivo: económico — sin ingresos no se sostiene una pasarela de
//   pago; a 50, activar premium = la evolución se sostiene
//   sola. Mientras tanto:
//     · La app sigue siendo 100 % FREE y COMPLETA (nada esencial
//       vivirá jamás detrás del premium).
//     · El CAMINO DEL MÉRITO SIGUE CORRIENDO EN SILENCIO: las
//       ventanas PRO que la disciplina gane hoy se ACUMULAN y
//       esperan al estreno. Los pioneros no pierden nada — llegan
//       al día de la apertura con la entrada ya ganada. (Equidad
//       procesal: el esfuerzo temprano jamás se confisca.)
//     · El Director prueba y concede premium con la CONSOLA DEL
//       FUNDADOR (modo DEV de Ajustes: 7 toques en la versión):
//       «PRO de prueba» LOCAL al dispositivo — sin sincronizar,
//       sin coste de servidor, sin agujero de seguridad. Cuando el
//       UMBRAL se abra, este override de test se retira o se
//       convierte en código de fundador.
//
//   CÓMO SE ABRE EL UMBRAL: `premiumGateOpen` (abajo) pasa a true
//   en la release que el Director decida. Una línea, en un APK
//   firmado — jamás un flag que un cliente pueda tocar.
//
// ESTADO TÉCNICO: Dart puro + SharedPreferences, cero dependencias
// nuevas, testable. El mérito corre desde v4.7 (contador de días
// limpios + concesión automática al séptimo). Las compras llegan
// con Play Billing tras el UMBRAL.

import 'package:flutter/foundation.dart'
    show visibleForTesting, debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

/// El origen del estado PRO (para UI y diagnóstico).
enum ProOrigin { free, merit, purchase, founder, dev }

class EntitlementService {
  EntitlementService._();
  static EntitlementService? _instance;
  static EntitlementService get instance => _instance ??= EntitlementService._();

  // ─── Claves persistentes ───
  static const _kMeritCleanDays = 'pro_merit_clean_days';
  static const _kMeritGrants = 'pro_merit_grants_total';
  static const _kProUntil = 'pro_until_iso';
  static const _kFounder = 'pro_founder';
  // v5.10.0 EL UMBRAL: overrides LOCALES del Fundador (modo DEV).
  static const _kDevUnlock = 'pro_dev_unlock';
  static const _kGateSim = 'pro_gate_sim';
  // v6.6.0 (TESTEO · GUARD PERSISTENTE): el día ya contado para el
  // mérito vivía SOLO en memoria — un proceso muerto en la estrecha
  // ventana entre la evaluación del día y el persist podía contar
  // el MISMO día dos veces y acelerar el PRO injustamente.
  static const _kLastCountedDay = 'pro_merit_last_counted_day';

  // ─── El canon del mérito ───
  static const meritDaysRequired = 7;
  static const meritGrantDays = 30;

  // ─── v5.10.0 EL UMBRAL ─────────────────────────────────────────
  /// El número del Director: usuarios activos a los que el premium
  /// se abre. Documentado en la consola y en la telemetría futura.
  // v16.2.0 · §16 (FASE 4, DEFINITIVO): la meta comunitaria es
  // 50.000. NOTA HONESTA: es una META DECLARATIVA — la casa es 100 %
  // local y NO existe contador local de usuarios; la apertura real es
  // premiumGateOpen=true EN CÓDIGO (nunca servidor, nunca cliente).
  static const premiumActivationUsers = 50000;

  /// EL INTERRUPTOR. false = premium dormido (era gratis, app 100 %
  /// completa). v17.6.0 — dos llaves, orden del Director:
  ///   1 · LA REMOTA (Supabase · tabla config · clave 'premium_gate',
  ///      valor 'si'): el día de los 50.000 se enciende con UNA fila
  ///      en la BD y TODAS las instalaciones la leen en el siguiente
  ///      sondeo de la liga — sin release, sin recompilar. La apertura
  ///      es un HECHO: una vez leída, el dispositivo la recuerda (la
  ///      orden no oscila con la red).
  ///   2 · LA LOCAL (constante de release): respaldo del día en que
  ///      el interruptor ya no deba depender de la red.
  /// Cualquiera de las dos enciende; NINGUNA apaga un hecho consumado.
  static const _kGateLocal = false;
  static bool _gateRemoto = false;

  /// EL INTERRUPTOR EFECTIVO (local O remota).
  static bool get premiumGateOpen => _kGateLocal || _gateRemoto;

  /// La orden remota de apertura — la siembra LeagueSync en cada foto
  /// del tablero (el único sitio que ya habla con Supabase).
  static void abrirRemoto() => _gateRemoto = true;

  /// La voz del umbral para las superficies futuras (una sola
  /// fuente de verdad para el copy): anticipación honesta + meta
  /// colectiva, sin fecha prometida que podamos romper.
  static const umbralTeaser =
      'El premium se abre a los 50.000. Tu disciplina ya está acumulando.';

  // ─── v15.0.0 · LA CAPA «PRÓXIMAMENTE» (orden del Director) ────
  /// Mientras EL INTERRUPTOR duerme, TODA superficie premium viste
  /// la cinta «PRÓXIMAMENTE»: los botones siguen en su sitio, el
  /// diseño no se rediseña, pero NINGUNA compra (ni demo) se
  /// completa y NINGÚN estado premium se enciende. Una sola
  /// fuente de verdad para toda la app — retirarla el día del
  /// lanzamiento es poner premiumGateOpen = true. Nada más.
  static bool get premiumProximamente => !premiumGateOpen;

  /// La cinta que viste las superficies premium mientras duerme el
  /// umbral. Elegante, discreta, coherente con la casa — y JAMÁS
  /// una cifra ni una promesa comercial (decisión del Director).
  static const proximamenteRibbon = 'PRÓXIMAMENTE';

  /// La línea honesta bajo la cinta: el valor existe, la puerta
  /// aún no. Sin fecha, sin precio, sin promesa.
  /// v17.6.0 · la voz del umbral dice el NÚMERO (orden del Director):
  /// toda superficie premium declara que llega con los 50.000.
  static const proximamenteLine =
      'El oro despierta cuando la casa llegue a los 50.000. '
      'Tu disciplina ya está acumulando.';

  // ─── Estado ───
  int _meritCleanDays = 0;
  int _meritGrantsTotal = 0;
  DateTime? _proUntil;
  bool _founder = false;
  bool _loaded = false;
  // v5.10.0: overrides del Fundador (solo su dispositivo).
  bool _devUnlock = false;
  bool _gateSim = false;

  /// Origen de la ÚLTIMA ventana PRO activa (mérito o compra).
  ProOrigin _lastWindowOrigin = ProOrigin.free;

  /// El día que ya contó para el mérito (evita doble conteo del
  /// mismo día limpio en múltiples cierres).
  DateTime? _lastCountedDay;

  DateTime? get debugLastCountedDay => _lastCountedDay;

  // ─── Lecturas ───

  /// ¿PRO activo ahora mismo (por cualquier origen)?
  bool get isPro =>
      _founder || (_proUntil != null && _proUntil!.isAfter(DateTime.now()));

  /// ¿PRO activo con vencimiento (mérito o compra)? El fundador no vence.
  DateTime? get proUntil => _founder ? null : _proUntil;

  bool get isFounder => _founder;

  /// Progreso del mérito: 0..7 días limpios acumulados.
  int get meritCleanDays => _meritCleanDays.clamp(0, meritDaysRequired);

  /// Veces que la disciplina ha pagado 30 días PRO.
  int get meritGrantsTotal => _meritGrantsTotal;

  // ─── v5.10.0 · Lecturas del UMBRAL ────────────────────────────

  /// Override del Fundador: PRO de prueba en ESTE dispositivo.
  bool get devUnlocked => _devUnlock;

  /// ¿El umbral está abierto (o simulado abierto por el Fundador)?
  bool get gateOpenOrSimulated => premiumGateOpen || _gateSim;

  /// ¿La simulación DEV está activa? (para la consola)
  bool get gateSimulationActive => _gateSim;

  /// EL ACCESO EFECTIVO a superficies premium. Jerarquía (v15.17.0):
  ///   1. devUnlock → el Director (su build adopta el directorUuid:
  ///      fundador + PRO efectivo restaurados por identidad).
  ///   2. isPro     → PRO REAL ganado: canje de fundador (pro_codes,
  ///      premium en la BD del servidor) o mérito. El umbral de
  ///      50.000 sigue guardando la TIENDA (premiumProximamente),
  ///      no los premium ya ganados — cerrarlos también sería robar
  ///      lo entregado. Orden del Director: él y sus amigos son
  ///      premium YA; la compra pública espera al umbral.
  bool get canUsePremiumFeatures => _devUnlock || isPro;

  /// Estado del umbral para consola/diagnóstico.
  String get gateStatusLabel {
    if (premiumGateOpen) return 'ABIERTO';
    if (_gateSim) return 'SIMULADO ABIERTO (DEV)';
    return 'CERRADO — se abre a los $premiumActivationUsers';
  }

  ProOrigin get origin {
    if (_founder) return ProOrigin.founder;
    if (isPro) return _lastWindowOrigin;
    if (_devUnlock) return ProOrigin.dev;
    return ProOrigin.free;
  }

  // ─── Ciclo de vida ───

  /// v15.17.0 · RE-CHEQUEO DEL DIRECTOR — tras la siembra del
  /// playerId (league_sync), la identidad puede haber cambiado de
  /// '' al UUID del Director: este método re-evalúa la llave sin
  /// re-leer todo el disco (idempotente, barato).
  Future<void> recheckDirector() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pid = prefs.getString('fuego.playerId');
      if (esDirector(pid) && (!_founder || !_devUnlock)) {
        _founder = true;
        _devUnlock = true;
        await _persist();
      }
    } catch (_) {}
  }

  Future<void> load() async {
    if (_loaded) {
      // v15.17.0 · ya cargado: sólo re-chequear la identidad (la
      // siembra del UUID del Director puede llegar después).
      await recheckDirector();
      return;
    }
    // v15.18 · D10 · "cargado" SOLO si la lectura vivió.
    var needsPersist = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      _meritCleanDays = prefs.getInt(_kMeritCleanDays) ?? 0;
      _meritGrantsTotal = prefs.getInt(_kMeritGrants) ?? 0;
      _founder = prefs.getBool(_kFounder) ?? false;
      _devUnlock = prefs.getBool(_kDevUnlock) ?? false;
      _gateSim = prefs.getBool(_kGateSim) ?? false;
      final until = prefs.getString(_kProUntil);
      if (until != null) {
        _proUntil = DateTime.tryParse(until);
      }
      // v6.6.0 (TESTEO · GUARD PERSISTENTE): restaurar el día ya
      // contado para que un reinicio NO permita doble conteo.
      final lastCounted = prefs.getString(_kLastCountedDay);
      if (lastCounted != null) {
        _lastCountedDay = DateTime.tryParse(lastCounted);
      }
      // v15.15.1 · EL DIRECTOR (ver restaurarDirector abajo): el
      // playerId de LA LIGA ya vive en prefs cuando esto carga.
      final pid = prefs.getString('fuego.playerId');
      if (esDirector(pid) && (!_founder || !_devUnlock)) {
        _founder = true;
        _devUnlock = true;
        needsPersist = true;
      }
    } catch (_) {
      // Sin prefs (tests): estado en memoria.
    }
    if (needsPersist) {
      try {
        await _persist();
        debugPrint('Entitlement/DIRECTOR: fundador + PRO efectivo '
            'restaurados por identidad (playerId sembrado).');
      } catch (_) {}
    }
    // v15.18 · D10 · la marca vive AQUÍ: tras la lectura, nunca antes.
    _loaded = true;
  }

  /// v15.15.1 · EL UUID DEL DIRECTOR (la semilla de la casa).
  static const directorUuid = '00aeda37-49cf-4db8-ac4a-a65ccdd13489';

  /// v16.1.1 · ¿ESTA build es la del DIRECTOR? (auditoría H1-Liga).
  /// La siembra de identidad (league_sync) es un regalo del build
  /// PERSONAL del Director: en una instalación NUEVA con la liga
  /// remota viva, sembrar el UUID del Director COLISIONA en la BD
  /// (cada instalación nueva sería PENEGORDODETOR: fundador, PRO y
  /// medalla en el tablón ajeno). true = comportamiento de siempre
  /// (build privada, sin cambio de regla). El día de DISTRIBUIR la
  /// app a los 50, poner en false: cada instalación nace con su UUID
  /// propio y la identidad del Director se migra con el CÓDIGO DE
  /// RESCATE (que ya viaja sano desde v16.1.1).
  static const bool esBuildDelDirector = true;

  /// v15.15.1 · ¿este dispositivo ES el del Director? Lo dice la
  /// identidad de LA LIGA (fuego.playerId): el UUID coincide solo
  /// en el dispositivo donde la BD lo tiene sembrado. Otro jugador
  /// puede VER el UUID del Director en el tablón, pero su playerId
  /// nunca lo será — la comprobación es contra la identidad REAL
  /// del dispositivo, no contra nada que un APK pueda tocar.
  static bool esDirector(String? playerId) =>
      playerId != null && playerId == directorUuid;

  // ─── v5.10.0 · Overrides del Fundador (CONSOLA, modo DEV) ─────

  /// PRO de prueba en este dispositivo. PERSISTE en disco (el
  /// Fundador lo enciende una vez y prueba con calma). NO viaja a
  /// Supabase: no hay columna, no hay RPC, no hay superficie que
  /// un APK modificado pueda tocar.
  Future<void> setDevUnlock(bool on) async {
    if (!_loaded) await load();
    _devUnlock = on;
    await _persist();
    debugPrint('Entitlement/UMBRAL: PRO de prueba '
        '${on ? 'ACTIVADO' : 'apagado'} (solo este dispositivo).');
  }

  /// Simula el umbral ABIERTO para probar la experiencia post-
  /// 50.000 sin tocar la constante de release. También local.
  Future<void> setGateSimulation(bool on) async {
    if (!_loaded) await load();
    _gateSim = on;
    await _persist();
    debugPrint('Entitlement/UMBRAL: simulación de puerta abierta '
        '${on ? 'ACTIVADA' : 'apagada'} (solo este dispositivo).');
  }

  // ─── EL CAMINO DEL MÉRITO ────────────────────────────────────────

  /// El notario cerró el día: si fue LIMPIO, cuenta para el mérito.
  /// Al 7.º día limpio: +30 días PRO (extensión, no reemplazo: el
  /// mérito ACUMULA — dos ciclos seguidos = 60 días) y contador a 0.
  ///
  /// Devuelve true SI ESTE día consumó la concesión (para que la UI
  /// pueda celebrarlo con el motor RPE — tier fijo ALTO: la disciplina
  /// merece más que la suerte).
  ///
  /// v5.10.0: con el UMBRAL cerrado la ventana se concede IGUAL —
  /// duerme en el disco y despierta el día de la apertura. El mérito
  /// de los pioneros no se congela, se acumula.
  Future<bool> onCleanDayClosed(DateTime day) async {
    if (!_loaded) await load();
    if (_lastCountedDay != null && _isSameDay(_lastCountedDay!, day)) {
      return false; // ya contado
    }
    _lastCountedDay = day;
    _meritCleanDays += 1;

    var granted = false;
    if (_meritCleanDays >= meritDaysRequired) {
      _meritCleanDays = 0;
      _meritGrantsTotal += 1;
      granted = true;
      final base = (_proUntil != null && _proUntil!.isAfter(day))
          ? _proUntil!
          : day;
      _proUntil = base.add(const Duration(days: meritGrantDays));
      _lastWindowOrigin = ProOrigin.merit;
      debugPrint('Entitlement/MÉRITO: 7 días limpios → +$meritGrantDays '
          'días PRO (concesión #$_meritGrantsTotal). Hasta: $_proUntil'
          '${premiumGateOpen ? '' : ' (ventana dormida: umbral cerrado)'}');
    }
    await _persist();
    return granted;
  }

  /// La racha murió: el contador de mérito vuelve a 0 (la ventana de
  /// PRO ya ganada NO se toca — lo ganado es del usuario PARA SIEMPRE).
  Future<void> onStreakDied() async {
    if (_meritCleanDays == 0) return;
    _meritCleanDays = 0;
    await _persist();
  }

  // ─── Compras (Play Billing llega tras el UMBRAL — la concesión
  //        ya funciona y se prueba con la consola del Fundador) ────

  /// Concede PRO por compra: extiende la ventana activa.
  Future<void> grantPurchaseDays(int days) async {
    if (days <= 0) return;
    if (!_loaded) await load();
    final now = DateTime.now();
    final base = (_proUntil != null && _proUntil!.isAfter(now))
        ? _proUntil!
        : now;
    _proUntil = base.add(Duration(days: days));
    _lastWindowOrigin = ProOrigin.purchase;
    await _persist();
  }

  /// Activación del FUNDADOR (compra vitalicia de lanzamiento).
  Future<void> activateFounder() async {
    _founder = true;
    await _persist();
  }

  // ─── Persistencia ───

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kMeritCleanDays, _meritCleanDays);
      await prefs.setInt(_kMeritGrants, _meritGrantsTotal);
      await prefs.setBool(_kFounder, _founder);
      await prefs.setBool(_kDevUnlock, _devUnlock);
      await prefs.setBool(_kGateSim, _gateSim);
      if (_proUntil != null) {
        await prefs.setString(_kProUntil, _proUntil!.toIso8601String());
      }
      // v6.6.0 (TESTEO · GUARD PERSISTENTE): el día contado viaja al
      // disco con cada persist — el doble conteo muere con el proceso.
      if (_lastCountedDay != null) {
        await prefs.setString(
            _kLastCountedDay, _lastCountedDay!.toIso8601String());
      }
    } catch (_) {}
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ─── Hooks de test ───

  @visibleForTesting
  static void debugResetForTest() {
    final s = instance;
    s._meritCleanDays = 0;
    s._meritGrantsTotal = 0;
    s._proUntil = null;
    s._founder = false;
    s._devUnlock = false;
    s._gateSim = false;
    s._loaded = true;
    s._lastCountedDay = null;
    s._lastWindowOrigin = ProOrigin.free;
  }

  /// Relee el disco desde cero (tests de persistencia y consola).
  @visibleForTesting
  static Future<void> debugReloadFromDisk() async {
    final s = instance;
    s._loaded = false;
    s._meritCleanDays = 0;
    s._meritGrantsTotal = 0;
    s._proUntil = null;
    s._founder = false;
    s._devUnlock = false;
    s._gateSim = false;
    s._lastCountedDay = null;
    s._lastWindowOrigin = ProOrigin.free;
    await s.load();
  }

  @visibleForTesting
  static Future<bool> debugCleanDay(DateTime d) => instance.onCleanDayClosed(d);
}
