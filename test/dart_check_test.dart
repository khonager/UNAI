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
}
