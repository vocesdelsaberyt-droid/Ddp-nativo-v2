// test/fase4_1_test.dart
// ═══════════════════════════════════════════════════════════════════════
// FUEGO v16.2.1 · FASE 4.1 «EL BASTIÓN DEFINITIVO» — PRUEBAS DE CONTRATO.
//
// ESTADO DE EVIDENCIA (canon §23): tests ESCRITOS e INSPECCIONADOS —
// NO EJECUTADOS (sin SDK/compilación en esta fase, prohibido compilar).
// Dos familias:
//   (A) CONTRATO DE FUENTE: leen el Kotlin/Dart real y exigen los
//       símbolos/contratos de cada corrección (el patrón de las fases
//       2-4: la fuente ES el contrato).
//   (B) LÓGICA PURA DART: ejecutan el espejo (catálogo, homógrafos,
//       copia del veredicto) — se ejecutarán con `flutter test` en la
//       validación Android.
// ═══════════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/services/domain_rules.dart';
import 'package:launcher_fuego/services/fire_economy.dart';
import 'package:launcher_fuego/casa/sangre_result_velo.dart';

String _k(String relativa) =>
    File('android/app/src/main/kotlin/com/fuego/launcher/$relativa')
        .readAsStringSync();
String _d(String relativa) => File('$relativa').readAsStringSync();

void main() {
  group('F4.1 §1 · SANGRE — contrato de fuente', () {
    test('cerrarSangreSiVencida: el bug de compilación v16.2.0 (pkg antes de declararse) está muerto',
        () {
      final par = _k('PeajeAlarmReceiver.kt');
      // La declaración de pkg vive AHORA antes de su primer uso.
      final iDecl = par.indexOf('val pkg = sp.getString("sangre_pkg", "")');
      final iUso = par.indexOf('usuarioDentro(context, pkg)');
      expect(iDecl, greaterThan(0));
      expect(iUso, greaterThan(0));
      expect(iDecl, lessThan(iUso),
          reason: 'v16.2.0 usaba pkg ANTES de declararlo (no compilaba)');
      // reevaluarSangre/usuarioDentro/tieneAccesoUso son top-level
      // (en v16.2.0 reevaluarSangre llamaba a un método de instancia:
      // segundo error de compilación latente).
      expect(par.contains('fun usuarioDentro(context: Context'), isTrue);
      expect(par.contains('fun tieneAccesoUso(context: Context'), isTrue);
    });

    test('la re-evaluación es tri-estado: INDETERMINADA sin conjeturas', () {
      final par = _k('PeajeAlarmReceiver.kt');
      expect(par.contains('"INDETERMINADA"'), isTrue);
      // El fallback por conjetura (foco actual) murió.
      expect(par.contains('return if (usuarioDentro(context, pkg)) "PERDIDA"'),
          isFalse);
      // DEVICE_SHUTDOWN/DEVICE_STARTUP procesados (API 29, valores 26/27).
      expect(par.contains('UsageEvents.Event.DEVICE_SHUTDOWN'), isTrue);
      expect(par.contains('UsageEvents.Event.DEVICE_STARTUP'), isTrue);
      // La salida INDETERMINADA encola su exit propio.
      expect(par.contains('"prorroga_indeterminada"'), isTrue);
    });

    test('el vigía de 700 ms consulta con VENTANA ANCLADA y permiso', () {
      final so = _k('SangreOverlay.kt');
      expect(so.contains('ANCLA_MS = 120_000L'), isTrue);
      expect(so.contains('sigueDentro(ctx, nacio - ANCLA_MS)'), isTrue);
      // La ventana rodante de 20 s (SALVADA falsa) murió en el vigía.
      expect(so.contains('queryEvents(now - 20_000'), isFalse);
      expect(so.contains('tieneAccesoUso(ctx)'), isTrue);
      // USER_INTERACTION: el «ojo verdadero» como evidencia.
      expect(so.contains('UsageEvents.Event.USER_INTERACTION'), isTrue);
      // Al vencer sin evidencia: INDETERMINADA, no PERDIDA.
      expect(so.contains('if (indeterminado) "INDETERMINADA" else "PERDIDA"'),
          isTrue);
    });

    test('el resultado persistido tiene pantalla Dart (peek → mostrar → limpiar)',
        () {
      final ma = _k('MainActivity.kt');
      expect(ma.contains('"peekSangreResult"'), isTrue);
      expect(ma.contains('"limpiarSangreResult"'), isTrue);
      final viva = _d('lib/casa/casa_viva_screen.dart');
      expect(viva.contains('_presentarSangre()'), isTrue);
      expect(viva.contains("mostrarVelaSangre(context, resultado)"), isTrue);
      // La vela limpia SÓLO tras presentar (contrato §1).
      final velo = _d('lib/casa/sangre_result_velo.dart');
      expect(velo.contains('await showDialog'), isTrue);
      final iDialog = velo.indexOf('await showDialog');
      final iLimpia = velo.indexOf('await limpiarSangreResult()');
      expect(iDialog, greaterThan(0));
      expect(iLimpia, greaterThan(iDialog),
          reason: 'no se consume antes de presentarlo');
    });

    test('onAxePeaje: prorroga_indeterminada = cero castigo (racha viva)', () {
      final fs = _d('lib/services/fire_service.dart');
      expect(fs.contains('case peajeExitProrrogaIndeterminada:'), isTrue);
      // La constante vive centralizada en la economía.
      expect(FireEconomy.peajeExitProrrogaIndeterminada,
          'prorroga_indeterminada');
    });

    test('PeajeScreen procesa TODAS las decisiones (antes sólo .last)', () {
      final ps = _d('lib/screens/peaje_screen.dart');
      expect(ps.contains('for (final raw in decisiones)'), isTrue);
      expect(ps.contains('decisiones.last'), isFalse);
      // El texto falso del hachazo (−50 % / liga congelada) murió.
      expect(ps.contains('Racha reiniciada · Fuego −50%'), isFalse);
      expect(ps.contains('La racha solo arde si te quedaste hasta el final'),
          isTrue);
    });
  });

  group('F4.1 §2 · CATÁLOGO v3 — lógica pura (ejecutable)', () {
    test('las categorías PORN y JUEGOS NO están vacías', () {
      final conteo = conteoPorCategoriaDart();
      expect(conteo[DomainCategory.social], greaterThanOrEqualTo(19));
      expect(conteo[DomainCategory.porn], greaterThanOrEqualTo(10));
      expect(conteo[DomainCategory.juegos], greaterThanOrEqualTo(29));
      expect(conteo[DomainCategory.otros], greaterThanOrEqualTo(3));
    });

    test('coincidencia exacta y por subdominio', () {
      expect(categoriaDeDart('youtube.com'), DomainCategory.social);
      expect(categoriaDeDart('m.youtube.com'), DomainCategory.social);
      expect(categoriaDeDart('www.poki.com'), DomainCategory.juegos);
      // Límites reales: ni texto dentro de la URL ni sufijo sin punto.
      expect(categoriaDeDart('youtube.com.evil.com'), isNull);
      expect(categoriaDeDart('notyoutube.com'), isNull);
      expect(categoriaDeDart('poki.com.evil.io'), isNull);
    });

    test('normalización de mayúsculas, puerto, usuario y punto final', () {
      expect(hostCanonicoDart('YouTube.com'), 'youtube.com');
      expect(hostCanonicoDart('youtube.com:443'), 'youtube.com');
      expect(hostCanonicoDart('user@youtube.com'), 'youtube.com');
      expect(hostCanonicoDart('youtube.com.'), 'youtube.com');
      expect(hostCanonicoDart('youtube.com/watch?v=1'), 'youtube.com');
      expect(hostCanonicoDart(''), isNull);
    });

    test('homógrafos: la copia cirílica/griega del dominio NO escapa', () {
      // у cirílica + outube latino → se dobla a youtube.com → SOCIAL.
      expect(categoriaDeDart('уoutube.com'), DomainCategory.social);
      // α griega → a: αmazon.com → amazon.com → OTROS.
      expect(categoriaDeDart('αmazon.com'), DomainCategory.otros);
      // Ancho completo (U+FF41..) → ASCII.
      final ancho = doblarConfusablesDart('ｙｏｕｔｕｂｅ.com');
      expect(ancho, 'youtube.com');
      // Un homógrafo de un dominio NO restringido sigue sin clasificar.
      expect(categoriaDeDart('еxample.org'), isNull);
    });

    test('el espejo Dart y el Kotlin comparten versión y contenido', () {
      final kt = _k('DomainRules.kt');
      expect(kt.contains('const val VERSION = 3'), isTrue);
      expect(kDomainRulesVersion, 3);
      // Cada dominio del espejo vive en el Kotlin (coherencia de tablas).
      for (final d in kDomainRules.keys) {
        expect(kt.contains('"$d" to Cat.'), isTrue,
            reason: 'falta $d en DomainRules.kt');
      }
      // La tabla de confusables es la MISMA en ambos lados.
      for (final c in kConfusables.keys) {
        expect(kt.contains("'$c' to"), isTrue,
            reason: 'falta el confusable $c en DomainRules.kt');
      }
    });
  });

  group('F4.1 §3/§9 · NAVEGANTE — contrato de fuente', () {
    test('el Navegante restaura FireState (pase web visible tras revivir)', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('FireState.attach(this)'), isTrue);
    });

    test('las descargas pasan por la puerta y el escudo', () {
      final na = _k('NaveganteActivity.kt');
      final iDesc = na.indexOf('fun descargar(');
      expect(iDesc, greaterThan(0));
      final cuerpo = na.substring(iDesc, iDesc + 900);
      expect(cuerpo.contains('Escudo.bloquea'), isTrue);
      expect(cuerpo.contains('laPuertaDejaPasar(url)'), isTrue);
    });

    test('el puente JS endurecido: copyText y share sólo http/https', () {
      final na = _k('NaveganteActivity.kt');
      final iCopy = na.indexOf('fun copyText(');
      expect(na.substring(iCopy, iCopy + 700).contains('s != "http" && s != "https"'),
          isTrue);
      final iShare = na.indexOf('fun share(url: String, title: String)');
      expect(na.substring(iShare, iShare + 800).contains('s != "http" && s != "https"'),
          isTrue);
    });

    test('cookies de terceros OFF + flush al pausar', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('setAcceptThirdPartyCookies(brasas, false)'), isTrue);
      expect(na.contains('setAcceptThirdPartyCookies(wv, false)'), isTrue);
      expect(na.contains('CookieManager.getInstance().flush()'), isTrue);
    });

    test('el vigía del pase web vela la capa real (contenido no sobrevive al pase)',
        () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('arrancarVigiaPaseWeb(hostDestino, url)'), isTrue);
      expect(na.contains('fun detenerVigiaPaseWeb()'), isTrue);
      expect(na.contains('fun peajeDeHost('), isTrue);
    });

    test('respaldo nativo del lanzamiento (plugin por reflexión)', () {
      final fs = _k('FireState.kt');
      expect(fs.contains('fun lanzamientoPermitido(pkg: String): Boolean'),
          isTrue);
      final pl = _d(
          'device_apps-2.2.0/android/src/main/kotlin/fr/g123k/deviceapps/DeviceAppsPlugin.kt');
      expect(pl.contains('fuegoPuertaPermite(context, packageName)'), isTrue);
      expect(pl.contains('fuegoAbrirPuerta(context, packageName, pm)'), isTrue);
      // PassAlarmReceiver ya no contamina el peaje con «web:host».
      final pa = _k('PassAlarmReceiver.kt');
      expect(pa.contains('!appPackage.startsWith("web:")'), isTrue);
    });
  });

  group('F4.1 §4 · COLA OFFLINE — contrato de fuente', () {
    test('cada operación lleva su clave de idempotencia', () {
      final ls = _d('lib/ligareal/net/league_sync.dart');
      expect(ls.contains("_nuevaOpId()"), isTrue);
      expect(ls.contains("'op': op,"), isTrue);
      expect(ls.contains("opId: op"), isTrue);
      final sl = _d('lib/ligareal/net/supabase_league.dart');
      expect(sl.contains("'p_op_id': opId"), isTrue);
    });

    test('el drain del boot ya no es un no-op (va tras el playerId)', () {
      final ls = _d('lib/ligareal/net/league_sync.dart');
      final iEnsure = ls.indexOf('await _ensurePlayerId();');
      final iDrain = ls.indexOf('await _drenarColaFire();');
      expect(iEnsure, greaterThan(0));
      expect(iDrain, greaterThan(iEnsure));
    });

    test('el SQL del contrato v7 existe y está marcado PENDIENTE', () {
      final sql = _d('sql/PENDIENTE-BACKEND-fn_add_fire-v7.sql');
      expect(sql.contains('fn_add_fire'), isTrue);
      expect(sql.contains('league_fire_ops'), isTrue);
      expect(sql.contains('on conflict (op_id) do nothing'), isTrue);
      expect(sql.contains('PENDIENTE DE DESPLIEGUE'), isTrue);
    });
  });

  group('F4.1 §5/§8 · COMPARTIR Y PREMIUM — contrato', () {
    test('example.org ya no viaja a los contactos del usuario', () {
      final cb = _d('lib/casa/casa_bridge.dart');
      expect(cb.contains('example.org'), isFalse);
      // El mensaje respaldo sigue siendo informativo (sin URL).
      expect(cb.contains('Búscala como'), isTrue);
    });

    test('el umbral 50.000 vive en TODAS las superficies', () {
      expect(_d('lib/services/entitlement_service.dart')
          .contains('premiumActivationUsers = 50000'), isTrue);
      expect(_d('lib/screens/pass_selection_screen.dart')
          .contains('50.000 usuarios'), isTrue);
      expect(_d('assets/web85/_r103/cartaviva.js')
          .contains('A LOS 50.000'), isTrue);
      // El «50» suelto de la carta web murió.
      expect(_d('assets/web85/_r103/cartaviva.js').contains('A LOS 50<'),
          isFalse);
    });
  });

  group('F4.1 §7 · LIGA — contrato', () {
    test('la vela nace fail-closed (sin ventana interactiva)', () {
      final lg = _d('lib/screens/liga_screen.dart');
      expect(lg.contains('bool _velaEscudos = true;'), isTrue);
    });

    test('el semantics de la vela anuncia el texto completo UNA vez', () {
      final ev = _d('lib/ligareal/widgets/escudos_vela.dart');
      expect(ev.contains('container: true,'), isTrue);
      // v17: el revert F4.2 usó el widget ExcludeSemantics propio
      // (los botones respiran para TalkBack).
      expect(ev.contains('return ExcludeSemantics('), isTrue);
    });

    test('la copia del veredicto cubre los 4 estados (lógica pura)', () {
      expect(kSangreCopia.containsKey(kSangreSalvada), isTrue);
      expect(kSangreCopia.containsKey(kSangrePerdida), isTrue);
      expect(kSangreCopia.containsKey(kSangreRechazada), isTrue);
      expect(kSangreCopia.containsKey(kSangreIndeterminada), isTrue);
      // El veredicto desconocido NUNCA inventa: genérico honesto.
      final c = copiaDe('VEREDICTO_DEL_FUTURO');
      expect(c.titulo, 'EL MINUTO SE CERRÓ');
      // SALVADA explica que salvar la racha NO conserva el acceso.
      expect(kSangreCopia[kSangreSalvada]!.cuerpo,
          contains('sigue tras su puerta'));
    });
  });

  group('F4.1 §6 · BRÚJULA Y PRECALENTADO — contrato', () {
    test('la rosa acompaña también la entrada por URL EN FRÍO', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('pendienteQuery.isNullOrBlank() || !pendienteUrl.isNullOrBlank()'),
          isTrue);
    });

    test('la capa real se precalienta SIN cargar contenido', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('PRECALENTADO SEGURO DE LA CAPA REAL'), isTrue);
      // Sólo construye (nada de loadUrl anticipado de contenido).
      final iPrecal = na.indexOf('construirCapaReal().also { capaReal = it }');
      expect(iPrecal, greaterThan(0));
      final contexto = na.substring(iPrecal - 900, iPrecal);
      expect(contexto.contains('MEJORA NO MEDIDA'), isTrue,
          reason: 'sin mediciones no se promete velocidad');
    });
  });
}
