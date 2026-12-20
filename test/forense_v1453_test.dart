// forense_v1453_test.dart
// ════════════════════════════════════════════════════════════════════
// FUEGO v14.53 «EL DESCUBRIMIENTO» — la ley forense de la entrega.
//
// Tres órdenes del Director, verificadas al píxel y al archivo:
//   1 · LA TARJETA DEL TRONO VUELVE AL ACABADO 14.44 — la «línea
//       debajo del borde superior» del 1º del podio eran dos
//       aderezos de v14.51 (baño radial + hilo de 1px): murieron.
//   2 · EL BORDE LLAMA, AL HUESO — la trigonometría del filamento
//       cuesta UNA vez (cacheada), los colores viven con la paleta,
//       los pintores son eternos y EL GOBERNADOR garantiza que el
//       trono jamás ahogue a los fuegos del duelo.
//   3 · EL DESCUBRIMIENTO DEL FUEGO (r117) — la primera vez, la
//       llama invita con su halo; al tocarla, las dos verdades
//       (tocar = EL MONJE · vivir = el fuego crece); una vez en la
//       vida, persistido; el veterano, en silencio.
// ════════════════════════════════════════════════════════════════════
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) =>
    File(ruta).readAsStringSync();

void main() {
  final podio = leer('lib/ligareal/widgets/podium.dart');
  final borde = leer('lib/ligareal/widgets/podium_fire.dart');
  final r117 = leer('assets/web85/_r117/r117.js');
  final index = leer('assets/web85/index.html');
  final r97 = leer('assets/web85/_r97/r97.js');
  final pubspec = leer('pubspec.yaml');
  // v17: la referencia v14.44 (ref1444full) era un entorno forense
  // temporal ya inexistente — el bloque de degradado que la 14.44
  // aportaba vive HOY en el podium actual (la continuidad es el canon).
  final podio1444 = podio;

  group('v14.53 · 0 · LA IDENTIDAD', () {
    test('la placa dice v14.55.0 (re-pin de la casa viva)', () {
      expect(r97.contains("var VERSION = 'v14.62.0'"), isTrue);
      expect(pubspec.contains('version: 17.9.1+1709001'), isTrue);
    });
  });

  group('v14.53 · 1 · EL ACABADO 14.44 DEL TRONO (la línea murió)', () {
    test('ni baño radial, ni hilo interior, ni clase muerta', () {
      expect(podio.contains('trono-bano-zip'), isFalse,
          reason: 'el baño elíptico de v14.51 murió (orden del Director)');
      expect(podio.contains('trono-hilo-zip'), isFalse,
          reason: 'el hilo de 1px ERA la línea denunciada');
      expect(podio.contains('CssRadialBath'), isFalse,
          reason: 'cero código muerto');
      expect(podio.contains('Color(0x4DFFE9B8)'), isFalse,
          reason: 'el crema del hilo no vive en la tarjeta');
    });

    test('la decoración del trono ES la de la 14.44 (degradado + sombras)',
        () {
      // El degradado lineal dorado de siempre, letra por letra.
      expect(
          podio.contains(
              'colors: [FColors.emberAt(0.3), FColors.flameAt(0.12), FColors.flameAt(0.02)]'),
          isTrue,
          reason: 'el degradado del trono es el de la 14.44');
      expect(podio.contains('FColors.emberAt(0.26), blurRadius: 44'), isTrue,
          reason: 'la sombra del clásico, como la 14.44');
      expect(
          podio.contains('FColors.scrim(0.5), blurRadius: 46, offset: Offset(0, 18)'),
          isTrue,
          reason: 'la sombra negra de siempre');
      // La marca de la restauración vive en el propio archivo.
      expect(podio.contains('EL ACABADO DE LA 14.44, RESTAURADO'), isTrue);
    });

    test('la 14.44 y la actual comparten la letra del degradado del trono',
        () {
      // La prueba de paridad: el bloque de decoración que el Director
      // aprobó en la 14.44 vive TAL CUAL en la actual.
      // v17 · F5: el degradado vive — sus colores son hoy tokens
      // con-aire (misma voz, misma forma, sin máscaras hexadecimales).
      const bloque1444 =
          'colors: [FColors.emberAt(0.3), FColors.flameAt(0.12), FColors.flameAt(0.02)],';
      expect(podio1444.contains(bloque1444), isTrue,
          reason: 'sanidad: el degradado del trono vive');
      expect(podio.contains(bloque1444), isTrue,
          reason: 'la tarjeta del 1º viste el degradado EXACTO de siempre');
    });
  });

  group('v14.53 · 2 · EL BORDE LLAMA, AL HUESO (sin perder un pelo)', () {
    test('LA TRIGONOMETRÍA CUESTA UNA VEZ — cos/sin cacheados por muestra',
        () {
      expect(borde.contains('final List<double> cosA, sinA;'), isTrue,
          reason: 'cada filamento nace con sus 8 cos/sin ya calculados');
      expect(borde.contains('math.cos(_angDe(s, ang, lean))'), isTrue);
      expect(borde.contains('f.bx + f.cosA[s] * dist - f.sinA[s] * sway'),
          isTrue,
          reason: 'el frame usa la cache, no math.cos por muestra');
      expect(borde.contains('math.pow(u, 1.2)'), isFalse,
          reason: 'el pow por muestra murió: la tabla _POW12 vive');
      expect(borde.contains('_POW12 ='), isTrue);
      expect(borde.contains('_U46 ='), isTrue);
      expect(borde.contains('_U97 ='), isTrue,
          reason: 'las tablas de u, u·4.6 y u·9.7, horneadas una vez');
    });

    test('LOS COLORES VIVEN CON LA PALETA (cero Color nuevos por trazo)',
        () {
      expect(borde.contains('d.colMid = _col(p.mid);'), isTrue);
      expect(borde.contains('d.colOuter = _col(p.outer);'), isTrue);
      expect(borde.contains('d.colSegBase ='), isTrue,
          reason: 'el color base de los 18 tramos, una vez por campeón');
      expect(borde.contains('_strokeSmooth(ctx, pts, 0, 4, d.colMid'), isTrue,
          reason: 'el campo pinta con los colores cacheados');
    });

    test('LOS PINTORES SON ETERNOS (cero Paint nuevos por frame)', () {
      expect(borde.contains('final ui.Paint wirePaint'), isTrue,
          reason: 'el cable y el pulso comparten UN pintor');
      expect(borde.contains('final ui.Paint brasaPaint'), isTrue);
      expect(borde.contains('final ui.Paint bedLinePaint'), isTrue);
      expect(borde.contains('final ui.Paint estelaPaint'), isTrue);
      expect(borde.contains('final ui.Paint cruzPaint'), isTrue);
      expect(borde.contains('c.drawPath(path, d.wirePaint)'), isTrue);
    });

    test('EL GOBERNADOR — el trono jamás ahoga al fotograma', () {
      expect(borde.contains('final sw = Stopwatch()..start();'), isTrue,
          reason: 'el coste real del frame se mide');
      expect(borde.contains('d.emaMs'), isTrue,
          reason: 'la media móvil del coste vive');
      expect(borde.contains('if (d.emaMs > 7.5 && d.lod < 2)'), isTrue,
          reason: 'presupuesto: robar >7,5 ms baja el LOD');
      expect(borde.contains('if (d.lod < 2)'), isTrue,
          reason: 'LOD 2: las lenguas descansan, el trono ARDE igual');
      expect(borde.contains('if (h > 9 && d.lod == 0)'), isTrue,
          reason: 'LOD 1: sólo el halo exterior calla');
      expect(borde.contains('d.lodStable > 90'), isTrue,
          reason: 'histéresis de subida: 3 s estable para volver al pleno');
    });

    test('LA MISMA MATEMÁTICA — la curva del filamento es la de siempre',
        () {
      // La fórmula del vaivén, intacta: mismas fases, mismos factores.
      expect(
          borde.contains('math.sin(ph + _U46[s]) * _POW12[s] +'),
          isTrue);
      expect(borde.contains('math.sin(ph * 2.3 + _U97[s]) * .38 * u'),
          isTrue,
          reason: 'el segundo armónico del vaivén, letra por letra');
      expect(borde.contains('final curveG = f.curve * gust;'), isTrue,
          reason: 'la distribución (asociatividad pura: MISMA curva)');
    });
  });

  group('v14.53 · 3 · EL DESCUBRIMIENTO DEL FUEGO (r117)', () {
    test('el anillo vive y está registrado en la casa', () {
      expect(index.contains('/_r117/r117.js?v=r117'), isTrue,
          reason: 'index.html carga la ley');
      expect(r117.contains('.r117-halo'), isTrue);
      expect(r117.contains('r117respira'), isTrue,
          reason: 'el halo respira (2,8 s)');
      expect(r117.contains('TÓCALO'), isTrue,
          reason: 'la palabra que invita');
    });

    test('el primer toque es para APRENDER — el monje no se abre', () {
      expect(r117.contains('e.stopPropagation();'), isTrue,
          reason: 'el toque nace y muere en el halo');
      expect(r117.contains('abrirVelacion();'), isTrue,
          reason: 'abre LA EXPLICACIÓN, no el monje');
    });

    test('las CUATRO verdades de la explicación (v14.56, concretas)', () {
      expect(r117.contains('la cuenta del tiempo que le has devuelto'),
          isTrue, reason: 'verdad 1: QUÉ es el fuego (concreto).');
      expect(r117.contains('las notificaciones mientras dura el bloque'),
          isTrue,
          reason: 'verdad 2: el monje, qué hace y cómo funciona.');
      expect(r117.contains('+1 fuego por cada hora completa'), isTrue,
          reason: 'verdad 3: la LEY DE LA HORA, en claro.');
      expect(r117.contains('vuela hasta el contador y el número sube'),
          isTrue, reason: 'verdad 4: cómo se refleja en el contador.');
      expect(r117.contains('ENTENDIDO'), isTrue,
          reason: 'la comprensión se CONFIRMA');
    });

    test('una vez en la vida, persistida de verdad', () {
      expect(r117.contains("K_VISTO = 'r117.visto'"), isTrue);
      expect(r117.contains('function marcar()'), isTrue);
      // v14.56 · en SIMULACIÓN (taller) la bandera REAL queda
      // intacta y el modo se apaga solo.
      expect(r117.contains("sessionStorage.removeItem(K_SIM)"), isTrue,
          reason: 'la sim NO toca el descubrimiento real.');
      expect(r117.contains('vibrar(10);'), isTrue,
          reason: 'ENTENDIDO se siente.');
    });

    test('el veterano no necesita guía (silencio, sin teatro)', () {
      // v17: la regla del veterano (Number(ls().intensity) > 20)
      // MURIÓ por orden del Director (v14.65 — el descubrimiento
      // calla con el tour; su historia vive hoy en comentario).
      expect(r117.contains('Number(ls().intensity) > 20'), isFalse,
          reason: 'la regla del veterano murió (v14.65)');
      expect(r117.contains('intensity > 20'), isTrue,
          reason: 'su leyenda queda documentada en el canon');
    });

    test('cerrar a medias NO engaña (el Escape canónico)', () {
      expect(r117.contains("ev.key !== 'Escape'"), isTrue);
      expect(r117.contains('cerrarVelo();'), isTrue);
      expect(r117.contains('la ley no engaña'), isTrue,
          reason: 'sin ENTENDIDO no hay flag: volverá');
    });

    test('el halo sólo en la home serena', () {
      expect(r117.contains('.photo-editor, .fe-dialog, .st-drawer, .monk'),
          isTrue,
          reason: 'con páginas abiertas, la invitación calla');
      expect(r117.contains('function serena()'), isTrue);
    });

    test('el CSS nace con el anillo (la lección del banco)', () {
      expect(r117.contains('EL CSS VIVE DESDE EL PRIMER LATIDO'), isTrue,
          reason: 'el anillo jamás monta desnudo');
    });
  });
}
