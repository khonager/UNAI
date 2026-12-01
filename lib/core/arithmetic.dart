// A deliberately small exercise language. Repository text is never executed.
class IntExpression {
  IntExpression._(this.evaluate, this.names);
  final int Function(Map<String, int>) evaluate;
  final Set<String> names;

  static IntExpression? parse(String source) {
    if (source.length > 100) return null;
    final tokens = RegExp(r'[A-Za-z_][A-Za-z_0-9]*|[0-9]+|[^\s]')
        .allMatches(source)
        .map((m) => m[0]!)
        .toList();
    final parser = _Parser(tokens);
    try {
      final result = parser.sum();
      return parser.pos == tokens.length
          ? IntExpression._(result, parser.names)
          : null;
    } on FormatException {
      return null;
    }
  }
}

typedef _Expr = int Function(Map<String, int>);

class _Parser {
  _Parser(this.tokens);
  final List<String> tokens;
  final names = <String>{};
  int pos = 0;
  bool take(String token) {
    if (pos == tokens.length || tokens[pos] != token) return false;
    pos++;
    return true;
  }

  _Expr sum() {
    var value = product();
    while (pos < tokens.length && (tokens[pos] == '+' || tokens[pos] == '-')) {
      final add = tokens[pos++] == '+';
      final left = value, right = product();
      value = (env) => add ? left(env) + right(env) : left(env) - right(env);
    }
    return value;
  }

  _Expr product() {
    var value = atom();
    while (take('*')) {
      final left = value, right = atom();
      value = (env) => left(env) * right(env);
    }
    return value;
  }

  _Expr atom() {
    if (take('-')) {
      final child = atom();
      return (env) => -child(env);
    }
    if (take('(')) {
      final child = sum();
      if (!take(')')) throw const FormatException();
      return child;
    }
    if (pos == tokens.length) throw const FormatException();
    final token = tokens[pos++];
    if (RegExp(r'^\d{1,5}$').hasMatch(token)) return (_) => int.parse(token);
    if (!RegExp(r'^[A-Za-z_]\w*$').hasMatch(token)) {
      throw const FormatException();
    }
    names.add(token);
    return (env) => env[token]!;
  }
}

class FormulaLab {
  FormulaLab(this.original, this.target);
  final String original;
  final IntExpression target;
  Iterable<Map<String, int>> get cases sync* {
    final vars = target.names.toList();
    for (final (a, b) in [(0, 0), (1, 2), (3, 1), (7, 4), (2, 9), (5, 0)]) {
      yield {vars.first: a, if (vars.length == 2) vars.last: b};
    }
  }

  String? check(String answer, {int bonus = 0}) {
    final candidate = IntExpression.parse(answer);
    if (candidate == null || !target.names.containsAll(candidate.names)) {
      return 'Use the listed names, whole numbers, parentheses, and +, − or * (type - for minus).';
    }
    for (final inputs in cases) {
      final actual = candidate.evaluate(inputs),
          expected = target.evaluate(inputs) + bonus;
      if (actual != expected) {
        return 'For ${describe(inputs)}, expected $expected and got $actual.';
      }
    }
    return null;
  }

  static String describe(Map<String, int> values) =>
      values.entries.map((e) => '${e.key} = ${e.value}').join(', ');
}
