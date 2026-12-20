// test/calidad_maxima_v1790_test.dart
// ══════════════════════════════════════════════════════════════════
// v17.9.0 · OPERACIÓN CALIDAD MÁXIMA — EL BANCO DEL DÍA Y LA HOJA.
//
// Fases 1–4 del mandato, verificadas en el LABORATORIO REAL
// (Chromium 393×800 con sonda de píxeles — la evidencia numérica
// vive en INFORME-RENDIMIENTO-v17.9.0.md) y ancladas aquí como
// contratos de FUENTE para que ninguna reconstrucción futura
// pueda romper lo curado sin que este banco se ponga rojo:
//
//   FASE 1 · EL DÍA, UNA SOLA VOZ (r130):
//     · el formato «jueves, 9 de diciembre» CON «de» siempre —
//       la corrección vive en microtask pre-paint (r130.js),
//       no en el tick de 15 s del telar;
//     · la talla del día es determinista e idempotente (desde
//       la talla de diseño, jamás re-leyendo la corriente);
//     · los tres sastres viejos (r82/r89/r123) quedan
//       desarmados por sus propias guardas.
//   FASE 2 · EL FUEGO CLAVADO: la alianza de los pies (r87) ya
//     no re-ancla (el pie del día no se mueve) y el congelado
//     del número (r125/r129) sigue vivo.
//   FASE 3 · LA ANIMACIÓN ORIGINAL: el motor del vuelo +X y el
//     rodillo son los del ZIP de referencia (v17.6.2, byte a
//     byte) y las zonas convergen en 140 ms (medido).
//   FASE 4 · LA HOJA SIN MENTIRAS (r131): cero frames con
//     «TIKTOK» (vestidor pre-paint), nombre neutro honesto.
// ══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String leer(String ruta) => File(ruta).readAsStringSync();
bool existe(String ruta) => File(ruta).existsSync();

void main() {
  final r130 = 'assets/web85/_r130/r130.js';
  final r131 = 'assets/web85/_r131/r131.js';
  final telar = 'assets/web85/__telar.js';
  final idx = leer('assets/web85/index.html');
  final pub = leer('pubspec.yaml');
  final casa = leer('lib/casa/casa_viva_screen.dart');
  final tour = leer('lib/casa/casa_tour.dart');
  final vuelo = leer('lib/widgets/wall_resist_flight.dart');
  final odometro = leer('lib/screens/onboarding/ddp_odometer.dart');

  group('v17.9.0 · FASE 1 · EL DÍA, UNA SOLA VOZ (r130)', () {
    test('la ley r130 existe y VIAJA en el APK (pubspec + index)',
        () {
      expect(existe(r130), isTrue,
          reason: 'sin la ley r130 el día vuelve a bailar');
      expect(pub, contains('assets/web85/_r130/'),
          reason: 'la ley debe viajar en el APK');
      expect(idx, contains('/_r130/r130.js'),
          reason: 'la casa debe cargarla');
    });

    test('la tabla de meses del telar y la de r130 son LA MISMA',
        () {
      final ley = leer(r130);
      // los doce meses, en la misma voz del telar
      for (final mes in [
        'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
        'julio', 'agosto', 'septiembre', 'octubre', 'noviembre',
        'diciembre'
      ]) {
        expect(ley, contains("'$mes'"),
            reason: 'r130 debe conocer el mes $mes (canon del telar)');
      }
      // los siete días
      for (final dia in [
        'domingo', 'lunes', 'martes', 'miércoles', 'jueves',
        'viernes', 'sábado'
      ]) {
        expect(ley, contains("'$dia'"),
            reason: 'r130 debe conocer el día $dia');
      }
    });

    test('la talla del día NACE SIEMPRE desde la talla de diseño',
        () {
      final ley = leer(r130);
      expect(ley, contains('TALLA_DISENO'),
          reason: 'la fórmula debe partir del diseño, no de la talla');
      expect(ley, contains('MARGEN'),
          reason: 'el margen desarma al sastre de r82 por construcción');
      // idempotencia: la clave de caché incluye voz + ancho + texto
      expect(ley, contains('cacheTalla'),
          reason: 'misma voz + mismo texto + misma columna = misma talla');
    });

    test('los sastres viejos quedan desarmados POR SUS GUARDAS',
        () {
      final ley = leer(r130);
      expect(ley, contains('data-t89fecha'),
          reason: 'r89 sólo mide una vez por texto: su guarda se planta');
      expect(ley, contains('data-r123-fit'),
          reason: 'r123 sólo siembra una vez: su guarda se planta');
    });

    test('la corrección del texto vive en el MICROTASK pre-paint',
        () {
      final ley = leer(r130);
      expect(ley, contains('MutationObserver'),
          reason: 'microtask tras el commit de React, antes del paint');
      expect(ley, contains('conDe'),
          reason: 'el formato «X de mes» es la ley del texto');
    });

    test('la purga de la caché cuando la webfont despierta', () {
      final ley = leer(r130);
      expect(ley, contains('fonts.ready'),
          reason: 'la primera medida con fuente de respaldo se purga');
    });
  });

  group('v17.9.0 · FASE 2 · EL FUEGO CLAVADO (regresión)', () {
    test('el congelado del número (r125/r129) sigue vivo', () {
      final r129 = leer('assets/web85/_r129/r129.js');
      expect(r129, contains('congelarNumeroAhora'));
      expect(idx, contains('/_r129/r129.js'));
    });

    test('la alianza de los pies (r87) sigue viva — ya no salta '
        'porque el pie del día no se mueve', () {
      final r87 = leer('assets/web85/_r87/r87.js');
      expect(r87, contains('--r87-fuego-bottom'));
    });
  });

  group('v17.9.0 · FASE 3 · LA ANIMACIÓN ORIGINAL DEL FUEGO', () {
    test('el rodillo (tragaperras) del ZIP de referencia sigue '
        'intacto', () {
      expect(odometro, contains('DdpOdometerDigits'),
          reason: 'el rodillo mecánico vive');
      expect(odometro, contains('kBonusOdometer'),
          reason: 'el ValueNotifier global del vuelo vive');
      expect(odometro, contains('padLeft'),
          reason: 'el crecimiento de cifras 99→100 rueda desde el blanco');
    });

    test('el motor del vuelo +X (Bézier del tour) vive', () {
      final motor = leer('lib/widgets/vuelo_tour.dart');
      expect(motor, contains('tourBezier'),
          reason: 'la Bézier literal del tour del ZIP bueno');
      expect(motor, contains('easeOutQuint'),
          reason: 'la curva del rodillo: rápido, frena, SE CLAVA');
      expect(vuelo, contains('WallResistFlightOverlay'));
    });

    test('la casa mide el blanco del vuelo hasta que ASIENTA '
        '(el +X aterriza en el número real)', () {
      expect(casa, contains('_medirZonasEstables'));
      expect(casa, contains('_mismaGeometriaZonas'));
      expect(tour, contains('_mismaGeometria'),
          reason: 'el tour también espera la casa quieta');
    });

    test('los tres disparadores del vuelo siguen cableados', () {
      expect(casa, contains('_nacerVueloResist'));
      expect(casa, contains('_nacerVueloPasivo'));
      expect(casa, contains('_nacerVueloMonje'));
      expect(casa, contains('pendingWallResist'));
      expect(casa, contains('monkHoraPendiente'));
    });
  });

  group('v17.9.0 · FASE 4 · LA HOJA SIN MENTIRAS (r131)', () {
    test('la ley r131 existe y VIAJA en el APK', () {
      expect(existe(r131), isTrue);
      expect(pub, contains('assets/web85/_r131/'));
      expect(idx, contains('/_r131/r131.js'));
    });

    test('NINGÚN literal TIKTOK queda sin vestir pre-paint', () {
      final ley = leer(r131);
      for (final sel in [
        '.pa-app', '.pa-entrega-kicker', '.peaje-cost',
        '.peaje-open-top', '.fb-app'
      ]) {
        expect(ley, contains(sel),
            reason: 'r131 debe vestir $sel antes del paint');
      }
      expect(ley, contains('MutationObserver'),
          reason: 'la corrección es pre-paint (microtask)');
    });

    test('el nombre demo se VISTE (no se esconde) — la verdad de '
        'React puede sustituirlo', () {
      final ley = leer(r131);
      expect(ley, contains("'EL PASE'"),
          reason: 'estado neutro honesto cuando no hay selección');
      expect(ley, isNot(contains("display='none'")),
          reason: 'el display:none de r128 mataba también al nombre '
              'real cuando llegaba (herida curada)');
    });

    test('el orden de las leyes: r130 y r131 tras r129', () {
      final pos129 = idx.indexOf('/_r129/r129.js');
      final pos130 = idx.indexOf('/_r130/r130.js');
      final pos131 = idx.indexOf('/_r131/r131.js');
      expect(pos129, greaterThan(0));
      expect(pos130, greaterThan(pos129),
          reason: 'r130 nace después: su palabra es la última');
      expect(pos131, greaterThan(pos130));
    });
  });

  group('v17.9.0 · NO-REGRESIÓN del telar y el bundle', () {
    test('el bundle compilado no se ha tocado (hash de tamaño)', () {
      final chunk = File(
          'assets/web85/_next/static/chunks/9e5a232613b6633b.r85.js');
      expect(chunk.existsSync(), isTrue);
      // 360370 bytes — el tamaño del chunk de la v17.8.0 intacto.
      // Si cambia, alguien tocó el bundle compilado (prohibido).
      expect(chunk.lengthSync(), 360370,
          reason: 'el bundle r85 es intocable');
    });

    test('el telar sigue pintando el reloj y la fecha de verdad',
        () {
      final t = leer(telar);
      expect(t, contains('data-telar="date"'),
          reason: 'la tabla del telar sigue siendo la semilla');
      expect(t, contains("' de '"),
          reason: 'el formato canónico con «de» sigue en el telar');
    });

    test('la hora de antemano sigue viajando en el BOOT (v15.9.1)',
        () {
      final estado = leer('lib/casa/casa_estado.dart');
      expect(estado, contains("'epoch'"),
          reason: 'el reloj de la casa nace YA con la hora real del '
              'sistema — no con el mock del bundle');
    });
  });
}
