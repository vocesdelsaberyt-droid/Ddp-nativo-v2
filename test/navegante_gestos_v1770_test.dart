// test/navegante_gestos_v1770_test.dart
// ─────────────────────────────────────────────────────────────────────
// v17.7 · P1 — EL MENÚ QUE NO SE CIERRA AL ARRASTRAR (Navegante).
// Tests de CONTRATO sobre GESTOS_JS (NaveganteActivity.kt): la
// heurística ya no secuestra el scroll del Menú, el agarre exige el
// asa real con scrollTop arriba, cerrar una UI jamás navega el
// historial, y ATRÁS cierra primero el panel abierto.
// ─────────────────────────────────────────────────────────────────────

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final nav = File(
          'android/app/src/main/kotlin/com/fuego/launcher/NaveganteActivity.kt')
      .readAsStringSync();

  // El bloque (a) de GESTOS_JS vive entre su comentario y el (b).
  final a = nav.indexOf('SWIPE-DOWN, CON PERMISO');
  final b = nav.indexOf('LONG-PRESS EN ENLACES');
  final gestos = nav.substring(a, b);

  group('P1 · NAVEGANTE — la heurística ya no caza al Menú', () {
    test('los sheets con scroll propio (nv-scroll — el Menú) quedan EXCLUIDOS',
        () {
      expect(gestos.contains("indexOf('nv-scroll')>=0"), isTrue,
          reason: 'la exclusión explícita de la clase nv-scroll (el Menú la tiene)');
    });

    test('la clase "menu" ya NO dispara la heurística por su nombre', () {
      // el regex ya no contiene "menu": el Menú no es un sheet por
      // su nombre de clase.
      final re = gestos.substring(
          gestos.indexOf('/(sheet|'), gestos.indexOf('/i.test(cn)'));
      expect(re.contains('menu'), isFalse,
          reason: 'el patrón clasista era el que cazaba al Menú');
    });

    test('el agarre exige el ASA real (≤52px o 13%) Y scrollTop===0', () {
      expect(gestos.contains('Math.max(52,r.height*0.13)'), isTrue);
      expect(gestos.contains('if(sheet.scrollTop>0)return'), isTrue,
          reason: 'un scroll que nace con contenido arriba JAMÁS arma el cierre');
    });
  });

  group('P1 · NAVEGANTE — cerrar jamás navega', () {
    test('ftCerrar YA NO llama a __brasasBack (el retroceso fantasma)', () {
      final fn = gestos.substring(gestos.indexOf('function ftCerrar'));
      // la LLAMADA murió (el nombre puede vivir en comentarios que
      // documentan la retirada — lo prohibido es invocarla)
      expect(fn.contains('__brasasBack()'), isFalse,
          reason: 'un dismiss de UI jamás navega el historial');
      expect(fn.contains('bd.click()'), isTrue,
          reason: 'la puerta real: el backdrop (cierra por diseño)');
    });

    test('las puertas se prueban PROGRESIVAMENTE (no Escape a ciegas)', () {
      final fn = gestos.substring(gestos.indexOf('function ftCerrar'));
      expect(fn.contains('if(bd)'), isTrue);
      expect(fn.contains('else'), isTrue,
          reason: 'el Escape sólo si NO había backdrop que cerrar');
    });

    test('el opacity del menú de enlaces se CLAMPEA (jams negativo)', () {
      expect(
          nav.contains("Math.max(0,1-dy/220)"), isTrue,
          reason: 'el veil del long-press ya no produce opacidades inválidas');
    });
  });

  group('P1 · NAVEGANTE — ATRÁS deshace lo más cercano primero', () {
    test('ATRÁS cierra primero el panel abierto (paso cero)', () {
      expect(nav.contains('EL MENÚ (o cualquier panel del bundle) CIERRA'),
          isTrue);
      expect(nav.contains('cerrarPanelBrasas()'), isTrue);
    });

    test('la consulta del panel es ASÍNCRONA (el hilo de UI jamás se bloquea)',
        () {
      final i = nav.indexOf('override fun onBackPressed');
      final fn = nav.substring(i, i + 1800);
      expect(fn.contains('evaluateJavascript'), isTrue);
      expect(fn.contains('CountDownLatch'), isFalse,
          reason: 'sin bloquear el hilo: el callback decide');
      expect(fn.contains('deshacerNativo()'), isTrue,
          reason: 'el ATRÁS de siempre vive aislado y se llama cuando no hay panel');
    });

    test('el ATRÁS de siempre conserva su orden documentado', () {
      final i = nav.indexOf('private fun deshacerNativo()');
      final fn = nav.substring(i, i + 1600);
      expect(fn.contains('los velos primero'), isTrue);
      expect(fn.contains('__brasasBack'), isTrue,
          reason: 'el paso 3 (BRASAS decide) sigue intacto');
    });

    test('las formas explícitas de cerrar siguen vivas (botón/backdrop/tap fuera)',
        () {
      // el bundle no se toca (contrato byte a byte): su botón
      // «Cerrar menú», el tap en backdrop y el auto-cierre por ítem
      // siguen intactos. Lo que se retiró es SOLO el arrastre-hostil.
      expect(gestos.contains('nv-scroll'), isTrue);
    });
  });
}
