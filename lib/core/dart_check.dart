/// Bodies include the final return statement and omit the surrounding braces.
enum AnswerForm { expression, function, body }

enum DartFeature {
  local('Store a value in a local integer and use it.'),
  boolean('Store a decision in a local bool and use it.'),
  branch('Use an if block that runs for at least one sample.'),
  loop('Visit the list items with a for-in loop.'),
  length('Use the length of the list.'),
  indexing('Read a list item by its index.'),
  update('Change the value of a local integer after declaring it.');

  const DartFeature(this.message);
  final String message;
}

const _samples = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 15, 20, 25, 30, 100];

/// The entire input domain sampled by list lessons, including the empty list.
const listSamples = <List<int>>[
  [],
  [0],
  [1],
  [5],
  [12],
  [100],
  [1, 2],
  [2, 1],
  [0, 0],
  [5, 5],
  [4, 5, 6],
  [8, 6, 3],
  [6, 8, 3],
  [0, 10, 7, 5],
  [0, 10, 0],
  [8, 3, 7, 2],
  [10, 11, 12, 13],
  [100, 0, 9, 25, 100],
  [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
];

Iterable<List<int>> _integerSamples(int count) sync* {
  for (final first in _samples) {
    if (count == 1) {
      yield [first];
    } else {
      for (final second in _samples) {
        yield [first, second];
      }
    }
  }
}

/// Compare a learner's answer to an authored [expected] rule on a finite grid.
/// [inputs] gives one or two integer parameter names, or a single `List<int>`
/// parameter if [listInput] is true. In that case [expected] receives the list
/// itself. No source text is compiled, executed or echoed in diagnostics.
///
/// [requiredFeatures] must occur on paths reached by the samples. A local
/// counts on a read, so adding an unused declaration cannot earn credit.
/// Limits are 512 UTF-16 code units, 128 tokens, 64 levels of nesting, 5 digits
/// per literal, one for-in loop, 512 steps per sample and magnitudes up to
/// 1,000,000 for each evaluated arithmetic result.
String? checkDart(
  String answer, {
  required AnswerForm form,
  required String name,
  required List<String> inputs,
  required int Function(List<int>) expected,
  bool listInput = false,
  Set<DartFeature> requiredFeatures = const {},
}) {
  if (inputs.isEmpty ||
      inputs.length > (listInput ? 1 : 2) ||
      inputs.toSet().length != inputs.length) {
    throw ArgumentError(
      'Provide one list name or one or two distinct integer names.',
    );
  }
  if (answer.length > 512) return 'Keep your answer within 512 characters.';
  try {
    final run = _Parser(answer, inputs, listInput).parse(form, name);
    final used = <DartFeature>{};
    final samples = listInput ? listSamples : _integerSamples(inputs.length);
    for (final args in samples) {
      final actual = run(_Frame(args, used));
      final target = expected(args);
      if (actual != target) {
        final example = listInput
            ? '${inputs.single} = $args'
            : [
                for (var i = 0; i < inputs.length; i++)
                  '${inputs[i]} = ${args[i]}',
              ].join(', ');
        return 'For $example, expected $target and got $actual.';
      }
    }
    for (final feature in DartFeature.values) {
      if (requiredFeatures.contains(feature) && !used.contains(feature)) {
        return feature.message;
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

/// Only feature coverage is shared between samples. Names are statically
/// scoped and cannot shadow other bindings. Every read follows initialization.
class _Frame {
  _Frame(this.args, this.used);
  final List<int> args;
  final Set<DartFeature> used;
  final numbers = <String, int>{};
  final flags = <String, bool>{};
  int steps = 0;

  void step() {
    if (++steps > 512) {
      throw const FormatException(
        'Simplify the calculation to stay within 512 steps per example.',
      );
    }
  }
}

typedef _Calculation = int Function(_Frame);
typedef _Test = bool Function(_Frame);
typedef _Statement = void Function(_Frame);

// Check types while parsing, including in branches no sample ever visits.
sealed class _Term {
  _Calculation get integer {
    final term = this;
    if (term is _Number) return term.calculate;
    throw const FormatException('This expression must give an integer.');
  }

  _Test get boolean {
    final term = this;
    if (term is _Condition) return term.test;
    throw const FormatException(
      'Use a comparison or a boolean value for this decision.',
    );
  }
}

final class _Number extends _Term {
  _Number(this._run);
  final _Calculation _run;
  int calculate(_Frame frame) {
    frame.step();
    return _run(frame);
  }
}

final class _Condition extends _Term {
  _Condition(this._run);
  final _Test _run;
  bool test(_Frame frame) {
    frame.step();
    return _run(frame);
  }
}

enum _Binding { variable, constant, flag, item }

class _Parser {
  _Parser(String text, this.inputs, this.listInput)
    : tokens = _token.allMatches(text).map((m) => m[0]!).toList();

  // Match unsupported ++ and -- as whole tokens. Never silently skip unknown
  // characters or reinterpret a decrement as subtraction of a negative.
  static final _token = RegExp(
    r'[A-Za-z_][A-Za-z_0-9]*|[0-9]+|=>|>=|<=|==|!=|\+=|-=|\+\+|--|[^ \t\r\n]',
  );
  static final _identifier = RegExp(r'^[a-zA-Z_]\w*$');
  static const _reserved = {
    '_',
    'int',
    'bool',
    'List',
    'assert',
    'break',
    'case',
    'catch',
    'class',
    'const',
    'continue',
    'default',
    'do',
    'else',
    'enum',
    'extends',
    'false',
    'final',
    'finally',
    'for',
    'if',
    'in',
    'is',
    'new',
    'null',
    'rethrow',
    'return',
    'super',
    'switch',
    'this',
    'throw',
    'true',
    'try',
    'var',
    'void',
    'while',
    'with',
  };
  static const _comparisons = {'>', '<', '>=', '<=', '==', '!='};
  final List<String> tokens;
  final List<String> inputs;
  final bool listInput;
  var _locals = <String, _Binding>{};
  bool _hasLoop = false;
  int _index = 0;
  int _depth = 0;

  String get _next => _index < tokens.length ? tokens[_index] : '';

  bool _take(String token) {
    if (_next != token || _next.isEmpty) return false;
    _index++;
    return true;
  }

  void _require(String token, String message) {
    if (!_take(token)) throw FormatException(message);
  }

  T _nested<T>(T Function() parse) {
    if (++_depth > 64) {
      throw const FormatException('Keep nesting within 64 levels.');
    }
    final result = parse();
    _depth--;
    return result;
  }

  _Calculation parse(AnswerForm form, String name) {
    if (tokens.isEmpty) throw const FormatException('Enter an answer first.');
    if (tokens.length > 128) {
      throw const FormatException(
        'Simplify your answer to at most 128 tokens.',
      );
    }
    final function = form == AnswerForm.function;
    if (function) _header(name);
    final block = function && _take('{');
    final _Statement? statements;
    if (block || form == AnswerForm.body) {
      statements = _statements();
      _require('return', 'Finish the body with one return statement.');
    } else {
      if (function) {
        _require('=>', 'Use an arrow or open a function body with a brace.');
      }
      statements = null;
    }
    final result = _expression().integer;
    if (form != AnswerForm.expression) {
      _require(';', 'End the returned expression with a semicolon.');
    }
    if (block) {
      _require('}', 'Close the body immediately after the final return.');
    }
    if (_next.isNotEmpty) {
      throw FormatException(switch (form) {
        AnswerForm.function => 'Submit only one function.',
        AnswerForm.body =>
          'End the body at the return statement. Leave out the outer braces.',
        AnswerForm.expression =>
          'Enter a single expression without a declaration or semicolon.',
      });
    }
    return (frame) {
      statements?.call(frame);
      return result(frame);
    };
  }

  void _header(String name) {
    _require('int', 'Start with the integer return type.');
    _require(name, 'Check the function name and its capitalization.');
    _require('(', 'Open the parameter list with a parenthesis.');
    for (final (i, input) in inputs.indexed) {
      if (i > 0) _require(',', 'Separate parameters with a comma.');
      if (listInput) {
        for (final token in ['List', '<', 'int', '>']) {
          _require(token, 'Give the parameter the type List<int>.');
        }
      } else {
        _require('int', 'Give each parameter its integer type.');
      }
      _require(input, 'Check the parameter names and their order.');
    }
    _require(')', 'Close the parameter list after the required inputs.');
  }

  _Statement _statements() {
    final actions = <_Statement>[];
    while (_next.isNotEmpty && _next != '}' && _next != 'return') {
      if (_take('if')) {
        actions.add(_branch());
      } else if (_take('for')) {
        actions.add(_loop());
      } else {
        final declaration =
            _next == 'int' || _next == 'bool' || _next == 'final';
        actions.add(declaration ? _declare() : _update());
        _require(';', 'End each statement with a semicolon.');
      }
    }
    return (frame) {
      for (final action in actions) {
        frame.step();
        action(frame);
      }
    };
  }

  _Statement _block({String? item}) {
    _require('{', 'Open a block with a brace.');
    if (_next == '}') {
      throw const FormatException('Add a statement inside the block.');
    }
    final outer = _locals;
    _locals = {...outer, ?item: _Binding.item};
    final run = _nested(_statements);
    _locals = outer;
    if (_next == 'return') {
      throw const FormatException(
        'Place one return at the end, outside branches and loops.',
      );
    }
    _require('}', 'Close the block with a brace.');
    return run;
  }

  _Statement _branch() {
    _require('(', 'Put the decision inside parentheses.');
    final condition = _expression().boolean;
    _require(')', 'Close the decision with a parenthesis.');
    final yes = _block();
    final no = _take('else') ? _block() : null;
    return (frame) {
      final action = condition(frame) ? yes : no;
      if (action != null) {
        frame.used.add(DartFeature.branch);
        action(frame);
      }
    };
  }

  _Statement _loop() {
    if (_hasLoop || !listInput) {
      throw const FormatException(
        'Use at most one for-in loop over the list parameter.',
      );
    }
    _hasLoop = true;
    _require('(', 'Open the loop header with a parenthesis.');
    _require('int', 'Give the loop item an integer type.');
    final item = _newName();
    _require('in', 'Use in to visit each list item.');
    _require(inputs.single, 'Loop over the list parameter.');
    _require(')', 'Close the loop header with a parenthesis.');
    final body = _block(item: item);
    return (frame) {
      for (final value in frame.args) {
        frame.step();
        frame.used.add(DartFeature.loop);
        frame.numbers[item] = value;
        body(frame);
      }
    };
  }

  String _newName() {
    final name = _next;
    if (!_identifier.hasMatch(name) ||
        _reserved.contains(name) ||
        inputs.contains(name) ||
        _locals.containsKey(name)) {
      throw const FormatException(
        'Choose a fresh variable name that is not a keyword.',
      );
    }
    _index++;
    return name;
  }

  _Statement _declare() {
    final fixed = _take('final');
    final flag = _take('bool');
    if (!flag) _require('int', 'Use int or bool for a local value.');
    final name = _newName();
    _require('=', 'Give the local its initial value.');
    final value = _expression();
    if (flag) {
      final test = value.boolean;
      _locals[name] = _Binding.flag;
      return (frame) => frame.flags[name] = test(frame);
    }
    final calculate = value.integer;
    _locals[name] = fixed ? _Binding.constant : _Binding.variable;
    return (frame) => frame.numbers[name] = calculate(frame);
  }

  _Statement _update() {
    final name = _next;
    if (_locals[name] != _Binding.variable) {
      throw const FormatException(
        'Only a previously declared, mutable int local can change.',
      );
    }
    _index++;
    final op = _next;
    if (!_take('=') && !_take('+=') && !_take('-=')) {
      throw const FormatException('Use =, += or -= to update a local integer.');
    }
    final calculate = _expression().integer;
    return (frame) {
      frame.used.add(DartFeature.update);
      final previous = frame.numbers[name]!;
      final value = calculate(frame);
      frame.numbers[name] = switch (op) {
        '+=' => _bounded(previous + value),
        '-=' => _bounded(previous - value),
        _ => value,
      };
    };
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
        (frame) => switch (op) {
          '>' => a(frame) > b(frame),
          '<' => a(frame) < b(frame),
          '>=' => a(frame) >= b(frame),
          '<=' => a(frame) <= b(frame),
          '==' => a(frame) == b(frame),
          '!=' => a(frame) != b(frame),
          _ => throw StateError('Unknown comparison'),
        },
      );
    } else {
      value = left;
    }
    if (!_take('?')) return value;
    final test = value.boolean;
    final yes = _nested(_expression).integer;
    _require(':', 'Separate the two choices with a colon.');
    final no = _nested(_expression).integer;
    return _Number((frame) => test(frame) ? yes(frame) : no(frame));
  }

  _Term _sum() {
    var value = _product();
    while (_next == '+' || _next == '-') {
      final add = tokens[_index++] == '+';
      final a = value.integer;
      final b = _product().integer;
      value = _Number(
        (frame) => _bounded(add ? a(frame) + b(frame) : a(frame) - b(frame)),
      );
    }
    return value;
  }

  _Term _product() {
    var value = _atom();
    while (_take('*')) {
      final a = value.integer;
      final b = _atom().integer;
      value = _Number((frame) => _bounded(a(frame) * b(frame)));
    }
    return value;
  }

  _Term _atom() {
    if (_take('-')) {
      final child = _nested(_atom).integer;
      return _Number((frame) => -child(frame));
    }
    if (_take('(')) {
      final child = _nested(_expression);
      _require(')', 'Check for a missing closing parenthesis.');
      return child;
    }
    final token = _next;
    if (token.isEmpty) throw const FormatException('Finish the expression.');
    _index++;
    if (token == 'true' || token == 'false') {
      return _Condition((_) => token == 'true');
    }
    final index = inputs.indexOf(token);
    if (index >= 0) {
      if (listInput) return _listRead();
      return _Number((frame) => frame.args[index]);
    }
    final binding = _locals[token];
    if (binding == _Binding.flag) {
      return _Condition((frame) {
        frame.used.add(DartFeature.boolean);
        return frame.flags[token]!;
      });
    }
    if (binding != null) {
      return _Number((frame) {
        if (binding != _Binding.item) frame.used.add(DartFeature.local);
        return frame.numbers[token]!;
      });
    }
    if (RegExp(r'^\d+$').hasMatch(token)) {
      if (token.length > 5) {
        throw const FormatException('Use numbers with at most five digits.');
      }
      final n = int.parse(token);
      return _Number((_) => n);
    }
    throw const FormatException(
      'Check the input names and declare each local before reading it.',
    );
  }

  _Number _listRead() {
    if (_take('.')) {
      _require('length', 'Use length to count the list items.');
      return _Number((frame) {
        frame.used.add(DartFeature.length);
        return frame.args.length;
      });
    }
    _require('[', 'Use the list length or read one item by index.');
    final index = _nested(_expression).integer;
    _require(']', 'Close the index with a square bracket.');
    return _Number((frame) {
      frame.used.add(DartFeature.indexing);
      final i = index(frame);
      if (i < 0 || i >= frame.args.length) {
        throw FormatException(
          frame.args.isEmpty
              ? 'The empty list has no first item. Check the length before reading.'
              : 'Check the index. It must start at zero and stay below the list length.',
        );
      }
      return frame.args[i];
    });
  }
}
