// Genera _runner_autogen.dart con las suites de contrato PURAS
// (sólo dart:io + flutter_test, sin API de widgets ni imports de la
// app) — las que el arnés mínimo puede ejecutar sin Flutter.
// Uso: dart tools/arnes-flutter-test-min/gen_runner.dart
import 'dart:io';

void main() {
  final dir = Directory('test');
  final pure = <String>[];
  final real = <String>[];
  for (final f in dir.listSync().whereType<File>()) {
    if (!f.path.endsWith('_test.dart')) continue;
    final txt = f.readAsStringSync();
    final imports = RegExp(r"import '([^']+)';")
        .allMatches(txt)
        .map((m) => m.group(1)!)
        .where((i) =>
            !i.startsWith('dart:') && !i.startsWith('package:flutter_test/'))
        .toList();
    final hasWidgetApi = RegExp(
            r'testWidgets|pumpWidget|findsOne|findsNothing| tester\.|find\.')
        .hasMatch(txt);
    if (hasWidgetApi ||
        imports.any((i) => i.startsWith('package:flutter/')) ||
        imports.isNotEmpty) {
      real.add(f.path.replaceAll('\\', '/'));
    } else {
      pure.add(f.path.replaceAll('\\', '/'));
    }
  }
  pure.sort();
  final buf = StringBuffer()
    ..writeln(
        '// AUTOGENERADO — suites de contrato puras (${pure.length}).')
    ..writeln(
        '// Los ${real.length} suites que requieren Flutter real no se')
    ..writeln('// ejecutan aquí: usar `flutter test` en tu PC.')
    ..writeln("import 'dart:io';")
    ..writeln("import 'package:flutter_test/flutter_test.dart' as ft;");
  for (var i = 0; i < pure.length; i++) {
    buf.writeln("import '${pure[i]}' as t$i;");
  }
  buf.writeln('void main() {');
  for (var i = 0; i < pure.length; i++) {
    buf.writeln('  t$i.main();');
  }
  buf.writeln('  exit(ft.finish());');
  buf.writeln('}');
  File('_runner_autogen.dart').writeAsStringSync(buf.toString());
  File('test/_no_ejecutables.json').writeAsStringSync(
      real.map((r) => '  $r').join(',\n').replaceFirst('  ', '[\n  ') + '\n]\n');
  print('${pure.length} puras · ${real.length} requieren Flutter real');
}
