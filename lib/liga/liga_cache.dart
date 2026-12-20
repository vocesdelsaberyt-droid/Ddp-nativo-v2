// lib/liga/liga_cache.dart
// ═══════════════════════════════════════════════════════════════════
// v14.25.0 «LA LIGA YA CARGADA» — el precalentamiento del app del ZIP.
//
// Orden del Director: «todo debe ir fluido y ya cargado, al igual que
// toda la app». La Liga nativa (lib/ligareal, el ZIP del Director
// TAL CUAL) arrancaba EN VIVO a cada entrada: SharedPreferences →
// league.json → boot → primer fotograma (la casa de la liga en negro
// con «LA LIGA») — el tirón que el Director vio en su móvil.
//
// Hoy la Liga nace ANTES de que se la pida:
//   · LA CASA DESPIERTA → 3 s de calma → LigaCache.warm() arranca el
//     AppState del ZIP en silencio (prefs + league.json + boot + la
//     primera foto del tablón). Sin robar un fotograma: puro I/O en
//     segundo plano.
//   · Swipe ← en la casa → LigaScreen entra AL INSTANTE: el estado
//     YA VIVE (cero placeholder, cero arranque en frío).
//   · El estado PERSISTE entre entradas (la misma piscina, el mismo
//     scroll, la misma vista): cerrar y volver a entrar es un pase
//     de página, no un reencuentro.
//   · La app del ZIP no se toca NI UNA LÍNEA: esto es la mano que
//     la sostiene, caliente.
// ═══════════════════════════════════════════════════════════════════

import 'dart:async';

import '../ligareal/app_state.dart';
import '../ligareal/boot.dart' as zip;

class LigaCache {
  LigaCache._();

  /// El estado vivo del app del ZIP — null hasta el primer warm.
  static AppState? _estado;

  /// El boot en vuelo (idempotente: mil llamadas, un solo arranque).
  static Future<AppState>? _bootEnVuelo;

  /// ¿Está YA caliente? (para la puerta de LigaScreen: si true, la
  /// entrada es instantánea sin await ninguno).
  static bool get caliente => _estado != null;


  /// v14.48 · EL ESTADO VIVO (para el espejo del duelo): la casa
  /// escribe el fuego real del motor en la liga SIN arrancarla.
  static AppState? get vivo => _estado;

  /// EL PRECALENTAMIENTO — lo llama la casa 3 s después de despertar
  /// (y otra vez a los 9 s si el primer intento no cuajó: la red o
  /// el disco pueden tardar; la liga JAMÁS se queda fría por un
  /// tropiezo puntual).
  static void warm() {
    boot();
  }

  /// El boot idempotente: la PRIMERA llamada paga el coste (prefs →
  /// league.json → boot); todas las demás reciben el futuro o el
  /// estado YA vivo. Es también la puerta de entrada de LigaScreen.
  static Future<AppState> boot() {
    final vivo = _estado;
    if (vivo != null) return Future.value(vivo);
    return _bootEnVuelo ??= _arrancar();
  }

  static Future<AppState> _arrancar() async {
    try {
      final st = await zip.bootLigaReal();
      _estado = st;
      return st;
    } catch (_) {
      // El ZIP nunca se rompe, pero si el disco tropezara, la
      // próxima llamada lo intenta de nuevo (limpio, sin futuro
      // muerto guardado).
      _bootEnVuelo = null;
      rethrow;
    }
  }

  /// LA LIGA SE CIERRA (LigaScreen.dispose): el estado VIVE (la
  /// próxima entrada es instantánea) pero su respiración se apaga —
  /// el sondeo del ZIP sólo corre con la app viva (appResumed=false
  /// hasta que una Liga vuelva a nacer). Cero coste en background.
  static void dormirse() {
    final st = _estado;
    if (st != null && st.appResumed) st.appResumed = false;
  }

  /// LA LIGA NACE (LigaScreen.initState): la respiración vuelve.
  static void despertarse() {
    final st = _estado;
    if (st != null && !st.appResumed) st.appResumed = true;
  }
}
