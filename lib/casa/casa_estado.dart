// ════════════════════════════════════════════════════════════════════
// FUEGO v9.0.0 «LA CASA LITERAL» · CASA ESTADO
// ────────────────────────────────────────────────────────────────────
// El traductor de la verdad: el estado del MOTOR (.26/.13 — el que
// manda) al estado del WEB .85 (fuego_preview_state_r39 — el que
// pinta), y de vuelta los deseos del usuario al motor.
//
// REGLA DEL DIRECTOR: las funciones son de la base. Por eso:
//   · El fuego, la racha, los pases y los muros los lleva el MOTOR.
//   · La casa web los PINTA; cuando el usuario los toca, el evento
//     viaja aquí y el motor lo ejecuta con SU lógica (la base).
// ════════════════════════════════════════════════════════════════════
import 'package:shared_preferences/shared_preferences.dart';

import 'casa_prefs_visuales.dart';

import '../services/voss_interception.dart' show VossInterception;

import '../services/audio_fade_service.dart';
import '../services/fire_service.dart';
import '../services/rank_service.dart';
import '../services/supabase_service.dart';

class CasaEstado {
  final FireService fire;
  final void Function(String photoPath)? onPhotoChanged;

  CasaEstado({required this.fire, this.onPhotoChanged});

  // ──────────────────────────────────────────────────────────────
  // LA SEMILLA: motor → web (antes del primer latido de la casa).
  // ──────────────────────────────────────────────────────────────

  /// Construye el payload que el CasaServer inyecta en el index.
  /// [appsJson] es la lista JSON ya serializada:
  /// [{"pkg":"...","label":"...","icon":"data:image/png;base64,..."}]
  Future<Map<String, Object?>> buildBoot({
    required String appsJson,
    required String photoPath,
    required Map<String, String> perms,
    required String dnd,
  }) async {
    final rank = RankService.rankFor(fire.streakDays);
    final next = RankService.nextRankFor(fire.streakDays);
    // v14.58 · LA VERDAD VISUAL DEL MOTOR — se carga aquí (una
    // vez) y viaja con la semilla: el localStorage de la casa
    // nace ya con la verdad de las preferencias (adiós a la guerra
    // de escrituras del estado compartido).
    await CasaPrefsVisuales.cargar();

    final state = <String, Object?>{
      // ── el núcleo del motor ──
      'intensity': fire.intensity.toString(),
      'streakDays': fire.streakDays.toString(),
      'passesLeft': fire.passesRemaining,
      'passesTotal': FireService.maxDailyPasses,
      'passMinutes': 5,
      'socialPase': fire.restrictedAppsCache.isNotEmpty,
      'walledApps': fire.blacklist.toList(),
      // v14.65 · §8 · LA VERDAD DE LAS RESTRINGIDAS — la lista REAL
      // del motor (juegos del GameDetector y familias del
      // DistractorDetector incluidos): el cajón web la honra como
      // 'toll' aunque SU lista social no conozca a la app.
      'tollApps': fire.restrictedAppsCache.toList(),
      'monkUsed': fire.monkModeActive,
      'passOpen': null, // el pase vivo lo decide el motor en el push
      // ── la casa del usuario ──
      'favApps': fire.favoriteLabels,
      'phrase': await _frase(),
      // v14.32 · SIN IMAGEN PRE-PUESTA (orden del Director): quien
      // entra nuevo ve el marco vacío con el gesto minimalista de la
      // casa (la montaña y el sol a línea del fuente) y pone SU foto
      // en el tour o después. El anchor.png de stock, jamás impuesto.
      'photoUrl': photoPath.isEmpty ? '' : '/__photo',
      // ── la liga ──
      'rankName': rank?.name ?? 'BRASA',
      'rankColor': _hex(rank?.colorValue ?? 0xFFFF8A1F),
      'nextRankName': next?.name ?? '',
      'nextRankColor': _hex(next?.colorValue ?? 0xFFF8F9FA),
      // v14.54 · EL ESPEJO DE VERDAD: la semana real del usuario.
      ..._espejoSemilla(),
      // v14.57 · P10 · EL ASPECTO DE LA FORJA — si el cosmético
      // de 24 h vive (raro del martillo), la llama de la casa lo
      // viste: 'aura' (Aura del Fénix) o 'rescoldo' (Rescoldo).
      // Gratis durante las 24 h, sin Premium; al caducar, el push
      // devuelve la apariencia propia del usuario (auraBackup).
      if (fire.forgeCosmeticActive)
        'auraFenix': fire.forgeCosmeticId == 'rescoldoFenix'
            ? 'rescoldo'
            : 'aura'
      else if (fire.auraBackup != null)
        'auraFenix': fire.auraBackup,
      // ── v14.58 · las preferencias visuales del motor ──
      'flotanteFrase': CasaPrefsVisuales.flotanteFrase,
      'recompensaModo': CasaPrefsVisuales.recompensaModo,
      'desbloqueoVuelo': CasaPrefsVisuales.desbloqueoVuelo,
      'fotoZoom': CasaPrefsVisuales.fotoZoom,
      'forjaVista': CasaPrefsVisuales.forjaVista,
      'notifVuelo': CasaPrefsVisuales.notifVuelo,
    };

    return {
      'state': state,
      'apps': appsJson,
      'dnd': dnd,
      'perms': perms,
      'nube': await _nube(),
      // v15.9.1 · LA HORA DE ANTEMANO — el reloj de la casa nace YA
      // con el día y la hora reales (orden del Director: «fijas y
      // calculadas al día y la hora actual de antemano, no en el
      // momento»). El hook useNow del bundle lo lee ANTES del primer
      // render: adiós al mock «23:14 / jueves 11 de septiembre» y al
      // salto del segundo render (el recálculo que movía la home).
      'epoch': DateTime.now().millisecondsSinceEpoch,
    };
  }

  /// ¿Es el texto por defecto del bundle .85 (en cualquier
  /// caja)? La normalización quita caja, acentos y espacios.
  static bool _esFrasePredeterminada(String s) {
    String n(String x) => x.toLowerCase().replaceAll(' ', '');
    final t = n(s.trim());
    if (t.isEmpty) return true;
    final casa = n(VossInterception.kFraseCasa);
    final bundle = n('NO APAGARÉ MI FUEGO INTERIOR POR UNA DISTRACCIÓN');
    final vieja = n('No apagar mi fuego interior por una distracción');
    return t == casa || t == bundle || t == vieja;
  }

  /// v14.56 · UNA SOLA VERDAD — el usuario que NO personaliza
  /// conserva la frase de la casa: la semilla que viaja a la .85
  /// jamás es vacía (antes lo era y la hoja de pases se quedaba
  /// sin frase — el fallo denunciado por el Director). La fuente
  /// es kFraseCasa (voss_interception), la misma del peaje y de
  /// los pases Flutter.
  Future<String> _frase() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final propia = (prefs.getString('fuego_phrase') ?? '').trim();
      if (propia.isNotEmpty) return propia;
    } catch (_) {}
    return VossInterception.kFraseCasa;
  }

  Future<Map<String, Object?>?> _nube() async {
    if (!SupabaseService.isConfigured) return null;
    var me = 'TÚ';
    try {
      final name = (await SupabaseService.getUsername()).trim();
      if (name.isNotEmpty) {
        me = name.length > 24 ? name.substring(0, 24).toUpperCase() : name.toUpperCase();
      }
    } catch (_) {}
    return {
      'url': SupabaseService.kSupabaseUrl,
      'key': SupabaseService.kSupabaseAnonKey,
      'me': me,
      'on': true,
    };
  }

  static String _hex(int color) {
    final c = color & 0xFFFFFF;
    return '#${c.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// v14.54 · LA SEMILLA DEL ESPEJO — el contrato de la casa:
  ///   mirrorWeek: {paseMin, normalMin, monkMin, nightsKept} (lo
  ///               que la película lee),
  ///   espejoListo / espejoPermiso / espejoWeek: la verdad para el
  ///               velo honesto del anillo r118.
  Map<String, Object?> _espejoSemilla() {
    final d = fire.espejoDato;
    if (d == null) return const {};
    return {
      'mirrorWeek': {
        'paseMin': d['paseMin'] ?? 0,
        'normalMin': d['normalMin'] ?? 0,
        'monkMin': d['monkMin'] ?? 0,
        'nightsKept': d['nightsKept'] ?? 0,
      },
      'espejoListo': d['listo'] == true,
      'espejoPermiso': d['permiso'] == true,
      'espejoWeek': d['weekLabel'] ?? '',
    };
  }

  // ──────────────────────────────────────────────────────────────
  // EL PUSH: la verdad del motor, para pintar (motor → web).
  // ──────────────────────────────────────────────────────────────

  Map<String, Object?> buildPush({Map<String, Object?>? extra}) {
    final rank = RankService.rankFor(fire.streakDays);
    final next = RankService.nextRankFor(fire.streakDays);
    final ui = <String, Object?>{
      'intensity': fire.intensity.toString(),
      'streakDays': fire.streakDays.toString(),
      'passesLeft': fire.passesRemaining,
      'passesTotal': FireService.maxDailyPasses,
      'monkUsed': fire.monkModeActive,
      // v14.65 · §8 · la verdad de las restringidas viaja en CADA
      // push (instalado un juego nuevo: la casa lo sabe al instante).
      'tollApps': fire.restrictedAppsCache.toList(),
      'rankName': rank?.name ?? 'BRASA',
      'rankColor': _hex(rank?.colorValue ?? 0xFFFF8A1F),
      'nextRankName': next?.name ?? '',
      'nextRankColor': _hex(next?.colorValue ?? 0xFFF8F9FA),
      // v14.54 · EL ESPEJO DE VERDAD viaja con cada push (la casa
      // lo siembra: el espejo lee SU semana al montar).
      ..._espejoSemilla(),
      // v14.57 · P10 · el aura de la Forja (o la propia, restaurada).
      if (fire.forgeCosmeticActive)
        'auraFenix': fire.forgeCosmeticId == 'rescoldoFenix'
            ? 'rescoldo'
            : 'aura'
      else if (fire.auraBackup != null)
        'auraFenix': fire.auraBackup,
      // ── v14.58 · las preferencias visuales viajan con CADA
      //    push: el store de React las absorbe y las lleva en su
      //    persistencia — el localStorage no puede resucitar
      //    mentiras (causa raíz de P2).
      'flotanteFrase': CasaPrefsVisuales.flotanteFrase,
      'recompensaModo': CasaPrefsVisuales.recompensaModo,
      'desbloqueoVuelo': CasaPrefsVisuales.desbloqueoVuelo,
      'fotoZoom': CasaPrefsVisuales.fotoZoom,
      'forjaVista': CasaPrefsVisuales.forjaVista,
      'notifVuelo': CasaPrefsVisuales.notifVuelo,
      if (extra != null) ...extra,
    };
    return {'ui': ui};
  }

  // ──────────────────────────────────────────────────────────────
  // LA VOLUNTAD: web → motor (lo que el usuario toca, la base lo ejecuta).
  // ──────────────────────────────────────────────────────────────

  /// Aplica una persistencia de la casa al motor.
  /// [st] = estado .85 completo. [appsByLabel] = label→pkg del teléfono.
  Future<void> applyWebState(
    Map<String, dynamic> st,
    Map<String, String> appsByLabel,
  ) async {
    // ── EL MURO: las apps muertas no abren ni con pase ──
    try {
      final webWall = <String>{};
      for (final w in (st['walledApps'] as List? ?? <dynamic>[])) {
        final s = w.toString();
        if (s.isNotEmpty) webWall.add(s);
      }
      final motorWall = fire.blacklist;
      // Añadir las nuevas (por pkg o por label resuelta).
      for (final w in webWall) {
        final pkg = w.contains('.') ? w : (appsByLabel[w] ?? w);
        if (!motorWall.contains(pkg)) {
          await fire.addToBlacklist(pkg);
        }
      }
      // Soltar las que ya no están.
      for (final p in motorWall) {
        final stillThere = webWall.contains(p) ||
            appsByLabel.entries.any((e) => e.value == p && webWall.contains(e.key));
        if (!stillThere) {
          await fire.toggleBlacklist(p, isRemoving: true);
        }
      }
    } catch (_) {}

    // ── LAS CUATRO: las favoritas de la home ──
    try {
      final favs = <String>[];
      for (final f in (st['favApps'] as List? ?? <dynamic>[])) {
        final label = f.toString().trim();
        if (label.isEmpty || label == '— elegir —') {
          favs.add('');
        } else {
          favs.add(appsByLabel[label] ?? '');
        }
      }
      if (favs.length == 4) {
        await fire.setFavoritePackages(favs);
      }
    } catch (_) {}

    // ── LA FRASE: el alma de la casa ──
    try {
      var phrase = st['phrase']?.toString() ?? '';
      // v14.56 · el texto predeterminado del bundle (mayúsculas,
      // sin punto) no es una personalización: si llega, se traduce
      // a la frase de la casa para no ensuciar 'fuego_phrase'.
      if (_esFrasePredeterminada(phrase)) phrase = '';
      final cur = await _frase();
      if (phrase.isNotEmpty && phrase != cur) {
        fire.setDream(phrase); // síncrono en el motor de la base
      }
    } catch (_) {}

    // ── EL MONJE · v17.6.0 · LA LEY DEL .monk ──
    // monkUsed NO manda aquí nunca más: ese campo dice «el turno del
    // día se consumió» (el icono del muelle desaparece), NO «el voto
    // vive». El blanco y negro del launcher ahora nace del corazón:
    // la ley r116 observa el .monk de verdad (monta / muere) y le
    // cuenta al motor por el puente 'monkVida'. El gris vive SOLO
    // mientras corre un bloque real — decir «no» al sheet del pase
    // y salir ya no deja la casa en escala de grises (bug del
    // Director, cerrado de raíz).

    // ── v14.57 · P10 · EL AURA PROPIA — la casa dice qué aura
    // eligió el usuario ('aura' | 'rescoldo' | 'custom' | null).
    // El motor la guarda como backup: cuando el regalo de 24 h de
    // la Forja caduque, la llama vuelve a SU apariencia (nunca a
    // un default que pisaría su elección). Si el usuario cambia
    // el aura a mano DURANTE el regalo, su elección manda (el
    // regalo se retira y la suya queda).
    try {
      final a = st['auraFenix']?.toString();
      final aura = (a == 'aura' || a == 'rescoldo' || a == 'custom')
          ? a
          : null;
      fire.setWebAura(aura);
    } catch (_) {}
  }

  /// EL PASE NACIÓ en la casa web: el motor lo arma DE VERDAD —
  /// la lógica EXACTA de la base (onPassUsed + grantPassAndOpen).
  Future<void> armarPase({
    required String pkg,
    required int minutes,
  }) async {
    if (!fire.canUsePass) return;
    AudioFadeService.setPeajeMode(true);
    try {
      await fire.onPassUsed(minutes, appPackage: pkg);
      final abierta = await AudioFadeService.grantPassAndOpen(pkg, minutes);
      if (!abierta) {
        // v17.7.2 · COBRO SIN ENTREGA, CURADO (auditoría economía #9):
        // la app no abrió (LAUNCH_ERROR nativo — ya hizo rollback del
        // pase en su lado). El fuego cobrado vuelve ÍNTEGRO: el pase
        // murió sin usarse, cobrarlo era castigar dos veces.
        fire.refundPass(minutes);
      }
    } finally {
      AudioFadeService.setPeajeMode(false);
    }
  }

  /// ¿Hay pase universal vivo? (para saber si un launch entra directo).
  bool get paseVivo => fire.isPassActive;
}
