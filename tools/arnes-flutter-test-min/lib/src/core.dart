library flutter_test_min_core;

int _passed = 0;
int _failed = 0;
final List<String> _failures = [];
final List<String> _stack = [];

void group(String name, void Function() body) {
  _stack.add(name);
  try {
    body();
  } finally {
    _stack.removeLast();
  }
}

void test(String name, void Function() body) {
  final full = _stack.followedBy([name]).join(' › ');
  try {
    body();
    _passed++;
  } catch (e, st) {
    _failed++;
    _failures.add('$full\n    $e');
    print('✗ $full');
    print('    $e');
    final own = st.toString().split('\n').where((l) => l.contains('_test.dart')).take(2).join();
    if (own.isNotEmpty) print('    $own');
  }
}

class Matcher {
  final bool Function(dynamic actual) matches;
  final String description;
  const Matcher(this.matches, this.description);
  @override
  String toString() => description;
}

Matcher contains(dynamic expected) => Matcher(
      (a) {
        if (a is String) return expected is String && a.contains(expected);
        if (a is Iterable) {
          return a.any((e) => e == expected || (expected is Matcher && expected.matches(e)));
        }
        if (a is Map) {
          return a.keys.any((k) => k == expected || (expected is Matcher && expected.matches(k)));
        }
        return false;
      },
      'contains <$expected>',
    );

const Matcher isTrue = Matcher(_eqTrue, 'is true');
const Matcher isFalse = Matcher(_eqFalse, 'is false');
const Matcher isEmpty = Matcher(_emptyV, 'is empty');
const Matcher isNotEmpty = Matcher(_notEmptyV, 'is not empty');
Matcher equals(Object? expected) =>
    Matcher((a) => a == expected, 'equals <$expected>');
Matcher matches(dynamic pattern) => Matcher(
      (a) => a is String &&
          (pattern is RegExp
              ? pattern.hasMatch(a)
              : RegExp(pattern.toString()).hasMatch(a)),
      'matches <$pattern>',
    );
Matcher greaterThan(num n) =>
    Matcher((a) => a is num && a > n, 'greater than <$n>');
Matcher lessThan(num n) => Matcher((a) => a is num && a < n, 'less than <$n>');
Matcher greaterThanOrEqualTo(num n) =>
    Matcher((a) => a is num && a >= n, 'greater than or equal <$n>');
Matcher lessThanOrEqualTo(num n) =>
    Matcher((a) => a is num && a <= n, 'less than or equal <$n>');
const Matcher isNull = Matcher(_eqNull, 'is null');
const Matcher isNotNull = Matcher(_notNull, 'is not null');
Matcher isNullV() => isNull;
Matcher isNotNullV() => isNotNull;
Matcher endsWithV(String s) =>
    Matcher((a) => a is String && a.endsWith(s), 'ends with <$s>');
Matcher startsWithV(String s) =>
    Matcher((a) => a is String && a.startsWith(s), 'starts with <$s>');
Matcher hasLength(int n) => Matcher((a) {
      if (a is String) return a.length == n;
      if (a is Iterable) return a.length == n;
      if (a is Map) return a.length == n;
      return false;
    }, 'has length <$n>');

Matcher throwsA(Matcher matcher) {
  return Matcher((fn) {
    if (fn is! Function) return false;
    try {
      final r = (fn as dynamic)();
      if (r is Future) {
        throw StateError('async no soportado en throwsA del arnés');
      }
      return false;
    } catch (e) {
      return matcher.matches(e);
    }
  }, 'throws ${matcher.description}');
}

bool _eqNull(dynamic a) => a == null;
bool _notNull(dynamic a) => a != null;
bool _eqTrue(dynamic a) => a == true;
bool _eqFalse(dynamic a) => a == false;
bool _emptyV(dynamic a) =>
    (a is String && a.isEmpty) ||
    (a is Iterable && a.isEmpty) ||
    (a is Map && a.isEmpty);
bool _notEmptyV(dynamic a) =>
    (a is String && a.isNotEmpty) ||
    (a is Iterable && a.isNotEmpty) ||
    (a is Map && a.isNotEmpty);

void expect(dynamic actual, dynamic matcher, {String? reason}) {
  final m = matcher is Matcher ? matcher : equals(matcher);
  if (!m.matches(actual)) {
    final r = reason == null ? '' : ' ($reason)';
    throw 'Expected: ${m.description}$r\n  Actual  : ${_short(actual)}';
  }
}

String _short(Object? v) {
  if (v is String) {
    return v.length > 220 ? "'${v.substring(0, 220)}…'" : "'$v'";
  }
  if (v is Iterable) {
    return '[${v.take(6).join(', ')}${v.length > 6 ? ', …' : ''}]';
  }
  return '$v';
}

int finish() {
  if (_failed > 0) {
    print('');
    print('FALLOS ($_failed):');
    for (final f in _failures) {
      print('  ✗ $f');
    }
  }
  print('══════════════════════════════════════');
  print('$_passed pasados · $_failed fallidos');
  return _failed == 0 ? 0 : 1;
}
