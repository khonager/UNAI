/// A lesson asks for either a bare expression or a complete function.
enum AnswerForm { expression, function }

const _samples = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 20, 25, 30, 100];

/// Check a learner's answer against a trusted, authored [expected] rule.
///
/// [inputs] supplies one or two distinct parameter names in declaration order.
/// A null result means the answer passed the sample grid. Tests cannot prove
/// equivalence. No source text is compiled, executed or included in errors.
///
/// Only decimal integers, parameter reads, +, -, *, parentheses and integer
/// comparisons with ?: are supported. Functions use => or one return statement.
/// Limits: 512 UTF-16 code units, 128 tokens, 5 digits per literal, and a
/// magnitude of 1,000,000 for every evaluated intermediate result.
String? checkDart(
  String answer, {
  required AnswerForm form,
  required String name,
  required List<String> inputs,
  required int Function(List<int>) expected,
}) {
  if (inputs.isEmpty ||
      inputs.length > 2 ||
      inputs.toSet().length != inputs.length) {
    throw ArgumentError('Provide one or two distinct input names.');
  }
  if (answer.length > 512) return 'Keep your answer within 512 characters.';
  try {
    final run = _Parser(answer, inputs).parse(form, name);
    for (final first in _samples) {
      for (final second in inputs.length == 1 ? const [0] : _samples) {
        final args = [first, if (inputs.length == 2) second];
        final actual = run(args);
        final target = expected(args);
        if (actual != target) {
          final example = [
            for (var i = 0; i < inputs.length; i++) '${inputs[i]} = ${args[i]}',
          ].join(', ');
          return 'For $example, expected $target and got $actual.';
        }
      }
    }
    return null;
  } on FormatException catch (error) {
    return error.message;
  }
}

// A product of two bounded values is still exact before checking the limit.
int _bounded(int n) {
  if (n.abs() > 1000000) {
    throw const FormatException('Keep each calculation within ±1,000,000.');
  }
  return n;
}

typedef _Calculation = int Function(List<int>);

// Check types while parsing, including in branches no sample ever visits.
sealed class _Term {
  _Calculation get integer {
    final term = this;
    if (term is _Number) return term.calculate;
    throw const FormatException(
      'Use a comparison to choose between two numbers with ? and :.',
    );
  }
}

final class _Number extends _Term {
  _Number(this.calculate);
  final _Calculation calculate;
}

final class _Condition extends _Term {
  _Condition(this.test);
  final bool Function(List<int>) test;
}

class _Parser {
  _Parser(String text, this.inputs)
    : tokens = _token.allMatches(text).map((m) => m[0]!).toList();

  // Match unsupported ++ and -- as whole tokens. Never silently skip unknown
  // characters or reinterpret a decrement as subtraction of a negative.
  static final _token = RegExp(
    r'[A-Za-z_][A-Za-z_0-9]*|[0-9]+|=>|>=|<=|==|!=|\+\+|--|[^ \t\r\n]',
  );
  static const _comparisons = {'>', '<', '>=', '<=', '==', '!='};
  final List<String> tokens;
  final List<String> inputs;
  int _index = 0;

  String get _next => _index < tokens.length ? tokens[_index] : '';

  bool _take(String token) {
    if (_next != token || _next.isEmpty) return false;
    _index++;
    return true;
  }

  void _require(String token, String message) {
    if (!_take(token)) throw FormatException(message);
  }

  _Calculation parse(AnswerForm form, String name) {
    if (tokens.isEmpty) throw const FormatException('Enter an answer first.');
    if (tokens.length > 128) {
      throw const FormatException(
        'Simplify your answer to at most 128 tokens.',
      );
    }
    final function = form == AnswerForm.function;
    var block = false;
    if (function) {
      _require('int', 'Start with the integer return type.');
      _require(name, 'Check the function name and its capitalization.');
      _require('(', 'Open the parameter list with a parenthesis.');
      for (final (i, input) in inputs.indexed) {
        if (i > 0) _require(',', 'Separate parameters with a comma.');
        _require('int', 'Give each parameter its integer type.');
        _require(input, 'Check the parameter names and their order.');
      }
      _require(')', 'Close the parameter list after the required inputs.');
      block = _take('{');
      if (block) {
        _require('return', 'Use a single return statement inside the braces.');
      } else {
        _require('=>', 'Use an arrow or open a function body with a brace.');
      }
    }
    final result = _expression().integer;
    if (function) {
      _require(';', 'End the returned expression with a semicolon.');
      if (block) _require('}', 'Close the function body with a brace.');
    }
    if (_next.isNotEmpty) {
      throw FormatException(
        function
            ? 'Submit only one function.'
            : 'Enter a single expression without a declaration or semicolon.',
      );
    }
    return result;
  }

  _Term _expression() {
    final left = _sum();
    final op = _next;
    final _Term value;
    if (_comparisons.contains(op)) {
      _index++;
      final a = left.integer;
      final b = _sum().integer;
      value = _Condition(
        (args) => switch (op) {
          '>' => a(args) > b(args),
          '<' => a(args) < b(args),
          '>=' => a(args) >= b(args),
          '<=' => a(args) <= b(args),
          '==' => a(args) == b(args),
          '!=' => a(args) != b(args),
          _ => throw StateError('Unknown comparison'),
        },
      );
    } else {
      value = left;
    }
    if (!_take('?')) return value;
    if (value is! _Condition) {
      throw const FormatException(
        'Put an integer comparison before the question mark.',
      );
    }
    final test = value.test;
    final yes = _expression().integer;
    _require(':', 'Separate the two choices with a colon.');
    final no = _expression().integer;
    return _Number((args) => test(args) ? yes(args) : no(args));
  }

  _Term _sum() {
    var value = _product();
    while (_next == '+' || _next == '-') {
      final add = tokens[_index++] == '+';
      final a = value.integer;
      final b = _product().integer;
      value = _Number(
        (args) => _bounded(add ? a(args) + b(args) : a(args) - b(args)),
      );
    }
    return value;
  }

  _Term _product() {
    var value = _atom();
    while (_take('*')) {
      final a = value.integer;
      final b = _atom().integer;
      value = _Number((args) => _bounded(a(args) * b(args)));
    }
    return value;
  }

  _Term _atom() {
    if (_take('-')) {
      final child = _atom().integer;
      return _Number((args) => -child(args));
    }
    if (_take('(')) {
      final child = _expression();
      _require(')', 'Check for a missing closing parenthesis.');
      return child;
    }
    final token = _next;
    if (token.isEmpty) throw const FormatException('Finish the expression.');
    _index++;
    final index = inputs.indexOf(token);
    if (index >= 0) return _Number((args) => args[index]);
    if (RegExp(r'^\d+$').hasMatch(token)) {
      if (token.length > 5) {
        throw const FormatException('Use numbers with at most five digits.');
      }
      final n = int.parse(token);
      return _Number((_) => n);
    }
    throw const FormatException(
      'Use an input name, a whole number or a parenthesized expression.',
    );
  }
}
