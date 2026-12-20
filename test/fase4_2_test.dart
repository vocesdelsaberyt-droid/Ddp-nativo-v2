// test/fase4_2_test.dart
// ═══════════════════════════════════════════════════════════════════════
// FUEGO v16.2.2 · FASE 4.2 — PRUEBAS DE CONTRATO de las correcciones.
//
// ESTADO DE EVIDENCIA: tests ESCRITOS e INSPECCIONADOS — NO EJECUTADOS
// (fase sin compilación, por restricción). Cada grupo declara:
// OBJETIVO · ESCENARIO · RESULTADO ESPERADO · DEFECTO QUE DETECTARÍA.
// ═══════════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:launcher_fuego/services/domain_rules.dart';
import 'package:launcher_fuego/services/fire_economy.dart';
import 'package:launcher_fuego/casa/sangre_result_velo.dart';

String _k(String r) =>
    File('android/app/src/main/kotlin/com/fuego/launcher/$r').readAsStringSync();
String _d(String r) => File(r).readAsStringSync();

void main() {
  group('F4.2 · COMPILACIÓN (los P0 de v16.2.1 están muertos)', () {
    // DEFECTO: const TextStyle(color: FColors.ink) con GETTER no compila
    // — v16.2.1 rompía app y 47 archivos de test.
    test('la vela del veredicto no usa const con getters de FColors', () {
      final v = _d('lib/casa/sangre_result_velo.dart');
      // FColors.ember ES const (legal); ink/ink2 son GETTERS (ilegal
      // en contexto const). Se examina cada bloque const TextStyle.
      for (final bloque in v.split('const TextStyle(').skip(1)) {
        final ventana = bloque.substring(0, bloque.indexOf(')'));
        expect(ventana.contains('FColors.ink'), isFalse,
            reason: 'const TextStyle con el getter FColors.ink');
      }
    });
    // DEFECTO: const Set = Map (kWebEnemiga) no compila.
    test('kWebEnemiga es final (getter .keys), no const', () {
      final d = _d('lib/services/domain_rules.dart');
      expect(d.contains('final Set<String> kWebEnemiga'), isTrue);
      expect(d.contains('const Set<String> kWebEnemiga'), isFalse);
    });
    // DEFECTO: proguard-rules.pro referenciado e inexistente (release
    // roto + reflexión muerta bajo R8).
    test('proguard-rules.pro existe con -dontobfuscate y keeps', () {
      final p = _d('android/app/proguard-rules.pro');
      expect(p.contains('-dontobfuscate'), isTrue);
      expect(p.contains('lanzamientoPermitido'), isTrue);
      expect(p.contains('PeajeDirecto'), isTrue);
    });
  });

  group('F4.2 §3 · SANGRE — contrato de fuente', () {
    // DEFECTO G-1: overlay zombi — la ventana-contador jamás se cerraba
    // en SALVADA/vencimiento y la siguiente oferta era un no-op.
    test('las ramas terminales cierran la ventana del overlay', () {
      final s = _k('SangreOverlay.kt');
      // vencimiento y SALVADA llaman cerrarVentana ANTES de escribir.
      final iVence = s.indexOf('val vencioDentro');
      final iCerrar1 = s.indexOf('cerrarVentana()', iVence);
      final iEscribir1 = s.indexOf('escribirResultado(ctx, finala)', iVence);
      expect(iCerrar1, greaterThan(0));
      expect(iCerrar1, lessThan(iEscribir1));
      final iSalva = s.indexOf('SALIÓ A TIEMPO');
      final iCerrar2 = s.indexOf('cerrarVentana()', iSalva);
      final iEscribir2 =
          s.indexOf('escribirResultado(ctx, "SALVADA_POR_SALIDA_ANTICIPADA")');
      expect(iCerrar2, greaterThan(0));
      expect(iCerrar2, lessThan(iEscribir2));
    });

    // DEFECTO D-1: una salida en el último ~0,7 s se cobraba PERDIDA.
    test('el vencimiento comprueba la salida una vez más', () {
      final s = _k('SangreOverlay.kt');
      expect(s.contains('val vencioDentro = transcurrido >= PROLONG_MS &&'),
          isTrue);
      expect(s.contains('sigueDentro(ctx, nacio - ANCLA_MS)\n                if (vencioDentro)'),
          isTrue);
    });

    // DEFECTO D-2: alarma tardía podía PISAR un veredicto definitivo.
    test('escribirResultado es CONDICIONAL (primer escritor = verdad)', () {
      final s = _k('SangreOverlay.kt');
      expect(s.contains('fun escribirResultado(ctx: Context, resultado: String): Boolean'),
          isTrue);
      expect(s.contains('if (sp.getString("sangre_result", "").isNotEmpty()) return false'),
          isTrue);
      // Los terminales sólo encolan si escribieron.
      expect(s.contains('val propio = escribirResultado(ctx, finala)'), isTrue);
      expect(s.contains('if (propio) {'), isTrue);
    });

    // DEFECTO B-3: pantalla bloqueada/apagada → PERDIDA injusta.
    test('keyguard/pantalla-off tras el último RESUMED = incierto', () {
      final s = _k('SangreOverlay.kt');
      expect(s.contains('UsageEvents.Event.KEYGUARD_SHOWN'), isTrue);
      expect(s.contains('UsageEvents.Event.SCREEN_NON_INTERACTIVE'), isTrue);
      expect(s.contains('tsPantalla > tsResumen -> {'), isTrue);
      // y en la re-evaluación post-hoc, la misma ley:
      final par = _k('PeajeAlarmReceiver.kt');
      expect(par.contains('tsPantalla > tsResumen -> "INDETERMINADA"'), isTrue);
    });

    // DEFECTO P0-3: la cola podía traer un timeout viejo + el veredicto
    // (verdad del PRIMERO, vela del ÚLTIMO).
    test('reemplazarPeajeExit: el veredicto PURGA los exits de ese paquete',
        () {
      final f = _k('FireState.kt');
      expect(f.contains('fun reemplazarPeajeExit'), isTrue);
      expect(f.contains('campos[1] != pkg'), isTrue);
      // Los terminales usan reemplazo, no enqueue simple.
      final s = _k('SangreOverlay.kt');
      expect(s.contains('FireState.reemplazarPeajeExit('), isTrue);
    });

    // DEFECTO P1-4: silencio de 12 s = RECHAZADA en pantalla con
    // «cero castigo» mientras se cobraba −10 %.
    test('el SILENCIO es un estado propio (−10 %, racha intacta)', () {
      final s = _k('SangreOverlay.kt');
      expect(s.contains('if (exitType == "timeout") "SILENCIO" else "RECHAZADA"'),
          isTrue);
      expect(kSangreSilencio, 'SILENCIO');
      expect(kSangreCopia.containsKey(kSangreSilencio), isTrue);
      expect(kSangreCopia[kSangreSilencio]!.cuerpo, contains('−10 %'));
    });

    // DEFECTO D-3: dedupe de peaje sólo en memoria (doble −10 % tras
    // muerte de proceso).
    test('onAxePeaje deduplica con el bloqueada-hoy PERSISTIDO', () {
      final fs = _d('lib/services/fire_service.dart');
      final i = fs.indexOf('Future<void> onAxePeaje');
      expect(fs.substring(i, i + 700).contains('_blockedAppsToday.contains(pkg)'),
          isTrue);
    });
  });

  group('F4.2 §4-5 · PUERTAS Y NAVEGANTE — contrato de fuente', () {
    // DEFECTO P1-3: un pase web:dominio abría CUALQUIER enemiga vía
    // grantPassAndOpen (las escaleras Dart sólo miraban «pase activo»).
    test('grantPassAndOpen comprueba el ALCANCE antes de lanzar', () {
      final ma = _k('MainActivity.kt');
      final i = ma.indexOf('"grantPassAndOpen"');
      final cuerpo = ma.substring(i, i + 3600);
      expect(cuerpo.contains('FireState.lanzamientoPermitido(pkg)'), isTrue);
      expect(cuerpo.indexOf('lanzamientoPermitido'), lessThan(
          cuerpo.indexOf('getLaunchIntentForPackage')));
    });

    // DEFECTO P1-2: la dobla de homógrafos era código muerto — la
    // puerta comparaba hosts sin doblar («уoutube.com» pasaba libre).
    test('matchDominio DOBLA homógrafos (protección cableada)', () {
      final nc = _k('NaveganteCore.kt');
      expect(nc.contains('DomainRules.doblarConfusables(java.net.IDN.toUnicode(h0))'),
          isTrue);
      // Dart puro: la dobla sigue clasificando el homógrafo.
      expect(categoriaDeDart('уoutube.com'), DomainCategory.social);
    });

    // DEFECTO P1-1: cookies 3P volvían a ON tras muerte del renderer.
    test('cookies 3P off también en el camino de recreación', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('setAcceptThirdPartyCookies(brasas, false)'), isTrue);
      expect(na.contains('setAcceptThirdPartyCookies(brasas, true)'), isFalse);
      expect(na.contains('setAcceptThirdPartyCookies(wv, false)'), isTrue);
    });

    // DEFECTO P2-2: el vigía vigilaba el host de la ENTRADA, no el de
    // la página actual (falsos cierres tras navegar dentro de la capa).
    test('el vigía del pase se re-arma en cada página', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('arrancarVigiaPaseWeb(hostNuevo, url)'), isTrue);
      expect(na.contains('var naveEnPantalla = false'), isTrue);
      expect(na.contains('val enPantalla = naveEnPantalla'), isTrue);
      // y las vars muertas murieron.
      expect(na.contains('hostBajoPase'), isFalse);
    });

    // DEFECTOS menores del motor: openReader sin candado, intent-data
    // case-sensitive, geometría sin clamp, carta flotante abierta a red.
    test('openReader exige http/https', () {
      final na = _k('NaveganteActivity.kt');
      final i = na.indexOf('fun openReader(');
      expect(na.substring(i, i + 500).contains('s0 != "http" && s0 != "https"'),
          isTrue);
    });
    test('intent-data http case-insensitive (onCreate y onNewIntent)', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('startsWith("http", ignoreCase = true)'), isTrue);
      expect(na.contains('takeIf { it.startsWith("http") }'), isFalse);
    });
    test('capaRect con clamp (phishing por geometría muerto)', () {
      final na = _k('NaveganteActivity.kt');
      expect(na.contains('coerceAtLeast(dp(40f))'), isTrue);
      expect(na.contains('coerceAtLeast(dp(20f))'), isTrue);
    });
    test('la carta flotante sólo respira del dominio local', () {
      final pf = _k('PaseFlotante.kt');
      expect(pf.contains('ByteArrayInputStream(ByteArray(0))'), isTrue);
    });
  });

  group('F4.2 §3 · VELA Y PANTALLA DEL PEAJE — contrato', () {
    // DEFECTO P0-1: excludeSemantics mataba el CTA para TalkBack.
    test('la vela conserva los botones y excluye SÓLO el typewriter', () {
      final ev = _d('lib/ligareal/widgets/escudos_vela.dart');
      expect(ev.contains('excludeSemantics: true,'), isFalse);
      expect(ev.contains('container: true,'), isTrue);
      // el título parcial va en ExcludeSemantics propio.
      expect(ev.contains('return ExcludeSemantics('), isTrue);
    });

    // DEFECTO P0-3/P1-1: context tras awaits; guard tras el primer cobro.
    test('el drain usa fire capturado y arma el guard tras el 1.er cobro',
        () {
      final ps = _d('lib/screens/peaje_screen.dart');
      expect(ps.contains('final fire = context.read<FireService>();'), isTrue);
      // context.read ya NO se usa tras el await del drain.
      expect(ps.contains('await context\n                    .read<FireService>()'),
          isFalse);
      expect(ps.contains('_axeAccounted = true;\n                await fire.onAxePeaje'),
          isTrue);
    });

    // DEFECTO P1-2: prórroga ofrecida tras veredicto (carrera de drains).
    test('la puerta de prórroga se cierra si hay veredicto persistido', () {
      final ps = _d('lib/screens/peaje_screen.dart');
      expect(ps.contains('!bloodYaUsada && !veredictoVivo'), isTrue);
    });

    // DEFECTO P2-2: nadie drenaba con la actividad en frente.
    test('el countdown agotado consulta la alarma (drain sin lifecycle)', () {
      final ps = _d('lib/screens/peaje_screen.dart');
      // En el timer del PEAJE (peajeUsageSeconds), no en el de la puerta.
      final i = ps.indexOf('Duration(seconds: FireService.peajeUsageSeconds));');
      final j = ps.indexOf('_checkAlarmFired();', i);
      expect(j, greaterThan(0));
      // v17: la prórroga se INICIALIZA (línea de estado) antes del
      // timer del peaje — no requiere el Duration literal.
      expect(ps.indexOf('bloodExtensionBonusSeconds'), lessThan(j));
    });

    // DEFECTO P2-4: la vela vivía sólo del resume.
    test('la casa consulta la vela también al nacer', () {
      final cv = _d('lib/casa/casa_viva_screen.dart');
      expect(cv.contains(
          'addPostFrameCallback((_) => _presentarSangre())'), isTrue);
    });

    // DEFECTO P1-5: setState sin mounted en el catch de la Liga.
    test('el catch de la Liga respeta mounted', () {
      final lg = _d('lib/screens/liga_screen.dart');
      expect(lg.contains('if (mounted) setState(() => _velaEscudos = true);'),
          isTrue);
    });
  });

  group('F4.2 §6 · COLA Y SQL — contrato', () {
    test('el flag _booted se arma DESPUÉS del alta', () {
      final ls = _d('lib/ligareal/net/league_sync.dart');
      final iEnsure = ls.indexOf('await _ensurePlayerId();');
      final iFlag = ls.indexOf('_booted = true;');
      expect(iEnsure, greaterThan(0));
      expect(iFlag, greaterThan(iEnsure));
    });

    test('SQL v7: poda FUERA del hot path y propiedad documentada', () {
      final sql = _d('sql/PENDIENTE-BACKEND-fn_add_fire-v7.sql');
      // la poda ya no corre dentro de la función RPC.
      final iEnd = sql.indexOf(r'end $$;');
      final iPoda = sql.indexOf('-- delete from public.league_fire_ops');
      expect(iPoda, greaterThan(iEnd));
      // la decisión de propiedad (auth.uid) está documentada.
      expect(sql.contains('DECISIÓN PENDIENTE DEL DUEÑO'), isTrue);
      expect(sql.contains('auth.uid()'), isTrue);
    });
  });

  group('F4.2 · LÓGICA PURA (ejecutable en validación Android)', () {
    // OBJETIVO: la dobla de homógrafos y el catálogo siguen íntegros.
    test('homógrafos: cirílico, griego y ancho completo siguen doblándose',
        () {
      expect(doblarConfusablesDart('уoutube'), 'youtube');
      expect(doblarConfusablesDart('αmazon'), 'amazon');
      expect(doblarConfusablesDart('ｐｏｋｉ'), 'poki');
      expect(categoriaDeDart('уoutube.com'), DomainCategory.social);
      expect(categoriaDeDart('αmazon.com'), DomainCategory.otros);
    });

    // OBJETIVO: la copia del veredicto cubre los 5 estados (+SILENCIO)
    // y el veredicto desconocido NUNCA miente.
    test('copia: 5 estados + fallback honesto', () {
      for (final k in [
        kSangreSalvada,
        kSangrePerdida,
        kSangreRechazada,
        kSangreIndeterminada,
        kSangreSilencio
      ]) {
        expect(kSangreCopia.containsKey(k), isTrue, reason: 'falta $k');
      }
      expect(FireEconomy.peajeExitProrrogaIndeterminada,
          'prorroga_indeterminada');
      expect(copiaDe('FUTURO').titulo, 'EL MINUTO SE CERRÓ');
    });
  });
}
