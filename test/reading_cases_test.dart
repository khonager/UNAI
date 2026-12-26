import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/reading_cases.dart';

String _answer(ReadingCase project, int index) {
  final question = project.questions[index];
  return question.options[question.answer];
}

String _source(ReadingCase project, String path) => project.course.lessons
    .singleWhere((lesson) => lesson.path == path)
    .lines
    .join('\n');

void main() {
  const lengths = {
    'posters': {
      'lib/main.dart': 6,
      'lib/checkout.dart': 6,
      'lib/prices.dart': 3,
    },
    'restock': {'lib/main.dart': 7, 'lib/stock.dart': 5, 'lib/alert.dart': 3},
    'rental': {'lib/main.dart': 6, 'lib/fare.dart': 6, 'lib/intervals.dart': 4},
  };
  const links = {
    'posters': [
      ('lib/main.dart', 1, 'lib/checkout.dart'),
      ('lib/checkout.dart', 1, 'lib/prices.dart'),
    ],
    'restock': [
      ('lib/main.dart', 1, 'lib/stock.dart'),
      ('lib/main.dart', 2, 'lib/alert.dart'),
    ],
    'rental': [
      ('lib/main.dart', 1, 'lib/fare.dart'),
      ('lib/fare.dart', 1, 'lib/intervals.dart'),
    ],
  };

  test('reading projects have stable IDs and distinct courses', () {
    expect(readingCases.map((c) => c.id), orderedEquals(lengths.keys));
    expect(readingCases.map((c) => c.course.id).toSet(), hasLength(3));
  });

  for (final project in readingCases) {
    test('${project.id} retains all three files and their import lines', () {
      final course = Course.fromJson(project.course.toJson());
      final files = lengths[project.id]!;
      expect(course.lessons.first.path, 'lib/main.dart');
      expect(course.lessons.map((l) => l.path), unorderedEquals(files.keys));
      expect(project.roles.keys, unorderedEquals(files.keys));
      for (final lesson in course.lessons) {
        expect(project.roles[lesson.path], isNotEmpty);
        expect(lesson.firstLine, 1);
        expect(lesson.lines, hasLength(files[lesson.path]!));
        expect(lesson.lines.length, lessThanOrEqualTo(7));
        expect(lesson.lines.last, '}');
        expect(lesson.excerpt, isNot(contains('…')));
      }
      final entry = _source(project, 'lib/main.dart');
      expect(entry, contains('void main() {'));
      expect(entry, contains('print('));
      expect(
        course.links.map((l) => (l.from, l.line, l.to)),
        orderedEquals(links[project.id]!),
      );
      for (final link in course.links) {
        final file = course.lessons.singleWhere((l) => l.path == link.from);
        expect(file.lines[link.line - 1], link.statement);
        expect(link.statement, "import '${link.to.split('/').last}';");
      }
    });

    test('${project.id} offers three justified decisions before source', () {
      expect(project.brief, isNotEmpty);
      expect(project.questions, hasLength(3));
      expect(
        project.questions.first.options,
        unorderedEquals(project.roles.keys),
      );
      for (final q in project.questions) {
        expect(q.title, isNotEmpty);
        expect(q.prompt, isNotEmpty);
        expect(q.explanation, isNotEmpty);
        expect(q.options, hasLength(3));
        expect(q.options.toSet(), hasLength(3));
        expect(q.answer, inInclusiveRange(0, 2));
        for (final choice in q.options) {
          expect(choice, isNotEmpty);
          expect(choice, isNot(contains(RegExp(r'[;{}]|=>'))));
        }
      }
    });
  }

  test('poster printing and the single delivery charge stay separate', () {
    final project = readingCases[0];
    expect(_answer(project, 0), 'lib/prices.dart');
    expect(_source(project, 'lib/main.dart'), contains('posters = 3'));
    expect(_source(project, 'lib/prices.dart'), contains('posters * 6'));
    final checkout = _source(project, 'lib/checkout.dart');
    expect(checkout, contains('delivery = 4'));
    expect(checkout, contains('printCost(posters) + delivery'));
    const pickup = 3 * 6;
    expect(_answer(project, 1), '${pickup + 4} coins');
    expect(project.questions[1].explanation, contains('3 × 6 = $pickup'));
    expect(_answer(project, 2), 'Charge the fee only for delivered orders');
    expect(
      project.questions[2].explanation,
      contains('add 4 only for delivery'),
    );
  });

  test('shelf totals are correct, but the old rule excludes equality', () {
    final project = readingCases[1];
    expect(_answer(project, 0), 'lib/main.dart');
    expect(_source(project, 'lib/main.dart'), contains('[2, 0, 3]'));
    expect(_source(project, 'lib/stock.dart'), contains('units += n'));
    expect(_source(project, 'lib/alert.dart'), contains('units < 5'));
    const total = 2 + 0 + 3;
    expect(_answer(project, 1), 'No warning at a total of $total');
    expect(project.questions[1].explanation, contains('prints ${total < 5}'));
    expect(_answer(project, 2), 'Include 5 in the warning range');
    expect(project.questions[2].explanation, contains('5 or fewer'));
  });

  test('started periods round up before multiplication by the rate', () {
    final project = readingCases[2];
    expect(_answer(project, 0), 'lib/intervals.dart');
    expect(_source(project, 'lib/main.dart'), contains('minutes = 61'));
    final intervals = _source(project, 'lib/intervals.dart');
    expect(intervals, contains('span = 30'));
    expect(intervals, contains('(minutes + span - 1) ~/ span'));
    expect(_source(project, 'lib/fare.dart'), contains('rate = 3'));
    int cost(int minutes, int span) => (minutes / span).ceil() * 3;
    expect(_answer(project, 1), '${cost(61, 30)} coins');
    expect(project.questions[1].explanation, contains('3 × 3 = 9'));
    expect(_answer(project, 2), 'Round in 15-minute periods and keep the rate');
    expect(project.questions[2].explanation, contains('15-minute span'));
    expect([cost(15, 15), cost(16, 15)], [3, 6]);
  });
}
