import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/dart_check.dart';

String? _check(
  String answer,
  int Function(List<int>) expected, {
  AnswerForm form = AnswerForm.expression,
  List<String> inputs = const ['x'],
}) => checkDart(
  answer,
  form: form,
  name: 'score',
  inputs: inputs,
  expected: expected,
);

int _identity(List<int> args) => args.first;

void main() {
  test('accepts equivalent arrow and block functions with exact headers', () {
    for (final answer in [
      'int score(int x, int y) => x + y * 2 - 1;',
      'int score(int x,int y){\n  return (y + y) - 1 + x;\n}',
      'int score ( int x , int y ) => x - -y + y - 1 ;',
    ]) {
      expect(
        _check(
          answer,
          (a) => a[0] + 2 * a[1] - 1,
          form: AnswerForm.function,
          inputs: ['x', 'y'],
        ),
        isNull,
        reason: answer,
      );
    }
    expect(_check('10 - x - 1', (a) => 9 - a.first), isNull);
    expect(_check('-(x + 1) * -2', (a) => 2 * (a.first + 1)), isNull);
  });

  test('comparison boundaries, grouping and nested choices', () {
    for (final answer in [
      '(x >= 10) ? x + 5 : x',
      '10 <= x ? x + 5 : x',
      'x + (x < 10 ? 0 : 5)',
      'x == 10 ? 15 : x > 10 ? x + 5 : x',
      '((x != 10)) ? (x * 2 > 20 ? x + 5 : x) : 15',
    ]) {
      expect(
        _check(answer, (a) => a.first < 10 ? a.first : a.first + 5),
        isNull,
        reason: answer,
      );
    }
    expect(
      _check('x > 10 ? 5 : 0', (a) => a.first >= 10 ? 5 : 0),
      'For x = 10, expected 5 and got 0.',
    );
    // Only the chosen branch is evaluated.
    expect(_check('x >= 0 ? x : 99999 * 99999', _identity), isNull);
  });

  test(
    'samples the full grid and reports the first mismatch deterministically',
    () {
      const samples = [
        0,
        1,
        2,
        3,
        4,
        5,
        6,
        7,
        8,
        9,
        10,
        12,
        15,
        20,
        25,
        30,
        100,
      ];
      final seen = <(int, int)>[];
      expect(
        _check('x', (a) {
          seen.add((a.first, a.last));
          return a.first;
        }, inputs: ['x', 'y']),
        isNull,
      );
      expect(seen, [
        for (final x in samples)
          for (final y in samples) (x, y),
      ]);
      expect(
        _check(
          'x',
          (a) => a[0] == 100 && a[1] == 25 ? 0 : a[0],
          inputs: ['x', 'y'],
        ),
        'For x = 100, y = 25, expected 0 and got 100.',
      );
    },
  );

  test('rejects invalid expressions before running any checks', () {
    for (final answer in [
      '',
      ' ',
      'x;',
      'return x;',
      'int score(int x) => x;',
      'x // comment',
      'x /* comment */',
      'x++',
      'x--0',
      '++x',
      '--x',
      'x = x',
      'x / 1',
      'x + 0.0',
      'x +',
      '(x',
      'x)',
      'x\u0000',
      'x != 0',
      'x ? x : x',
      'x > 1 ? x',
      'x < 0 ? (x < 1) : x',
      '(x == x) * x',
      '1 < x < 5 ? x : x',
      'x >= 0 ? x : missing',
      'x >= 0 ? x : score(x)',
      'x >= 0 ? x : 123456',
      'runPrivateCode()',
      'x; print(x)',
      'x + "x"',
      'x => x',
    ]) {
      expect(
        _check(answer, (_) => fail('Invalid expression was evaluated')),
        isNotNull,
        reason: answer,
      );
    }
    expect(
      _check('runPrivateCode()', _identity),
      isNot(contains('runPrivateCode')),
    );
  });

  test('requires one typed function with parameters in order', () {
    for (final answer in [
      'x',
      'score(int x, int y) => x;',
      'int wrong(int x, int y) => x;',
      'int score(int y, int x) => x;',
      'int score(int x, y) => x;',
      'int score(int x) => x;',
      'int score(int x, int y) => x',
      'int score(int x, int y) { return x }',
      'int score(int x, int y) { return x;',
      'int score(int x, int y) { return x; print(x); }',
      'int score(int x, int y) => x; void main() {}',
    ]) {
      expect(
        _check(
          answer,
          _identity,
          inputs: ['x', 'y'],
          form: AnswerForm.function,
        ),
        isNotNull,
        reason: answer,
      );
    }
  });

  test('bounds work and intermediate arithmetic before overflow', () {
    expect(_check('${' ' * 511}x', _identity), isNull);
    expect(_check('${' ' * 512}x', _identity), contains('512'));
    expect(_check('${'(' * 63}x${')' * 63}', _identity), isNull);
    expect(_check('${'(' * 64}x${')' * 64}', _identity), contains('128'));
    expect(_check('x + 99999 * 99999 * 0', _identity), contains('1,000,000'));
    expect(
      _check('x - (1000 * 1000 + 1) * 0', _identity),
      contains('1,000,000'),
    );
    expect(
      _check('x + (-1000 * 1000 - 1) * 0', _identity),
      contains('1,000,000'),
    );
    expect(_check('x + 1000 * 1000 * 0', _identity), isNull);
  });
  group('statement bodies', () {
    String? body(
      String answer, {
      Set<DartFeature> features = const {},
      int Function(List<int>) expected = _identity,
    }) => checkDart(
      answer,
      form: AnswerForm.body,
      name: 'score',
      inputs: ['x'],
      expected: expected,
      requiredFeatures: features,
    );

    test(
      'declares typed values and updates outer variables in either branch',
      () {
        const answer = '''
        final int start = x + 1;
        final bool discount = start > 10;
        int total = start;
        if (discount) {
          int amount = 2;
          total -= amount;
        } else {
          int amount = 3;
          total = total + amount;
        }
        return total;
      ''';
        expect(
          body(
            answer,
            features: {
              DartFeature.local,
              DartFeature.boolean,
              DartFeature.branch,
              DartFeature.update,
            },
            expected: (a) => a.first >= 10 ? a.first - 1 : a.first + 4,
          ),
          isNull,
        );
        expect(
          body(
            'bool ok = x >= 0; return ok ? x : 0;',
            features: {DartFeature.boolean},
          ),
          isNull,
        );
      },
    );

    test('unused locals and unreachable code do not satisfy requirements', () {
      for (final (source, feature) in [
        ('int unused = x; return x;', DartFeature.local),
        ('bool unused = true; return x;', DartFeature.boolean),
        ('int n = x; if (x < 0) { n += 1; } return n;', DartFeature.branch),
        ('int n = x; if (x < 0) { n += 1; } return n;', DartFeature.update),
        ('return x == 0 ? 0 : x;', DartFeature.branch),
      ]) {
        expect(body(source, features: {feature}), feature.message);
      }
    });

    test(
      'rejects invalid types, names, scopes and control flow before evaluation',
      () {
        for (final source in [
          '{ return x; }',
          'return x',
          'return x; return x;',
          'int f(int x) => x;',
          'int x = 5; return x;',
          'int n = n; return x;',
          'int n = x; int n = 0; return x;',
          'int 7x = x; return x;',
          'int _ = x; return x;',
          'int return = x; return x;',
          'if (true) { int inner = x; } return inner;',
          'int n = x; if (true) { int n = x; } return n;',
          'if (false) { int bad = hidden; } return x;',
          'if (x > 0) { return x; } return 0;',
          'if (x) { int n = x; } return x;',
          'int n = x; if (true) n += 0; return n;',
          'bool flag = x; return x;',
          'int n = x == 0; return x;',
          'bool ok = true; return ok;',
          'bool ok = true; ok = false; return x;',
          'final int n = x; n += 1; return x;',
          'x += 1; return x;',
          'int n = 0; n += false; return x;',
          'int n = 0; n++; return x;',
          'int n = 0; n *= 1; return x;',
          'while (true) { } return x;',
          'for (int item in x) { int n = item; } return x;',
          'if (false) { print(x); } return x;',
          'return x; // comment',
          'int n = x.length; return x;',
          'int n = x[0]; return x;',
        ]) {
          expect(
            body(
              source,
              expected: (_) => fail('Invalid body reached the grid'),
            ),
            isNotNull,
            reason: source,
          );
        }
        expect(
          body('int n = privateToken; return n;'),
          isNot(contains('privateToken')),
        );
      },
    );

    test('bounds unary nesting and compound assignment arithmetic', () {
      expect(body('return ${'- ' * 65}x;'), contains('64'));
      expect(
        body('int n = 1000 * 1000; n += 1; return x;'),
        contains('1,000,000'),
      );
      expect(
        body('int n = -1000 * 1000; n -= 1; return x;'),
        contains('1,000,000'),
      );
    });
  });

  group('one list parameter', () {
    String? checkList(
      String source, {
      AnswerForm form = AnswerForm.body,
      Set<DartFeature> features = const {},
      int Function(List<int>)? expected,
    }) => checkDart(
      source,
      form: form,
      name: 'score',
      inputs: ['items'],
      listInput: true,
      requiredFeatures: features,
      expected: expected ?? (a) => a.length,
    );

    test('passes each immutable list directly to the rule in order', () {
      final seen = <List<int>>[];
      expect(
        checkList(
          'int score(List<int> items) => items.length;',
          form: AnswerForm.function,
          expected: (a) {
            seen.add(a);
            return a.length;
          },
        ),
        isNull,
      );
      expect(seen, listSamples);
      expect(seen.length, 19);
      expect(
        seen,
        containsAll([
          [12],
          [8, 6, 3],
          [6, 8, 3],
          [0, 10, 7, 5],
        ]),
      );
      expect(seen.first, isEmpty);
      expect(seen.every((a) => a.length <= 10), isTrue);
      expect(seen.any((a) => a.length == 1 && a.first == 0), isTrue);
      expect(seen.any((a) => a.toSet().length < a.length), isTrue);
      expect(seen.expand((a) => a), contains(100));
      expect(() => seen.last[0] = 10, throwsUnsupportedError);
      expect(checkList('return 0;'), 'For items = [0], expected 1 and got 0.');
    });

    test('checks nested branches inside a loop with per-item locals', () {
      const answer = '''
        int score(List<int> items) {
          int total = 0;
          for (int item in items) {
            final int twice = item * 2;
            bool keep = twice > 8;
            if (keep) {
              if (item <= 10) { total += twice; }
            }
          }
          return items.length == 0 ? 0 : items[0] + total;
        }
      ''';
      expect(
        checkList(
          answer,
          form: AnswerForm.function,
          features: DartFeature.values.toSet(),
          expected: (a) => a.isEmpty
              ? 0
              : a.first +
                    a.fold<int>(
                      0,
                      (sum, n) => n > 4 && n <= 10 ? sum + n * 2 : sum,
                    ),
        ),
        isNull,
      );
      expect(
        checkList(
          'items.length == 0 ? 0 : items[items.length - 1]',
          form: AnswerForm.expression,
          features: {DartFeature.indexing, DartFeature.length},
          expected: (a) => a.isEmpty ? 0 : a.last,
        ),
        isNull,
      );
    });

    test(
      'checks indices only on the chosen path and requires real feature use',
      () {
        expect(checkList('return items[0];'), contains('empty list'));
        for (final index in ['-1', 'items.length']) {
          expect(
            checkList('return items.length == 0 ? 0 : items[$index];'),
            contains('index'),
          );
        }
        for (final feature in [DartFeature.loop, DartFeature.indexing]) {
          expect(
            checkList('return items.length;', features: {feature}),
            feature.message,
          );
        }
        expect(
          checkList(
            'return true ? items.length : items[0];',
            features: {DartFeature.indexing},
          ),
          DartFeature.indexing.message,
        );
        expect(
          checkList(
            'int n = 0; for (int item in items) { n += 1; } return n;',
            features: {DartFeature.length},
          ),
          DartFeature.length.message,
        );
      },
    );

    test('rejects extra loops, list writes and escaping loop variables', () {
      for (final source in [
        'return items;',
        'return items.isEmpty ? 0 : items.length;',
        'return items[true];',
        'items[0] = 0; return items.length;',
        'for (int item in items) { item += 1; } return items.length;',
        'for (int item in items) { int n = item; } return item;',
        'for (int item in items) { int n = item; } return n;',
        'for (int items in items) { int n = items; } return items.length;',
        'for (int item in other) { int n = item; } return items.length;',
        'for (int a in items) { for (int b in items) { int n = b; } } return items.length;',
        'for (int a in items) { int n = a; } for (int b in items) { int n = b; } return items.length;',
        'for (int i = 0; i < items.length; i++) { int n = i; } return items.length;',
      ]) {
        expect(
          checkList(
            source,
            expected: (_) => fail('Invalid list body reached the grid'),
          ),
          isNotNull,
          reason: source,
        );
      }
      for (final type in ['int', 'List', 'List<bool>', 'List<int>?']) {
        expect(
          checkList(
            'int score($type items) => items.length;',
            form: AnswerForm.function,
          ),
          isNotNull,
        );
      }
    });

    test('caps evaluation steps even for a short loop', () {
      final sum = List.filled(30, '0').join(' + ');
      expect(
        checkList(
          'int n = 0; for (int item in items) { n += $sum; } return items.length;',
        ),
        contains('512 steps'),
      );
    });
  });
}
