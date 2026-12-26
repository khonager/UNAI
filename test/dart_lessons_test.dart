import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/dart_check.dart';
import 'package:unai/core/dart_lessons.dart';

String? _check(DartTask task, String answer, AnswerForm form) => checkDart(
  answer,
  form: form,
  name: task.name,
  inputs: task.inputs,
  expected: task.expected,
);

void main() {
  // Manually written attempts keep these tests independent of the callbacks.
  const answers = {
    'planks': (
      practice: 'logs * 4',
      review: 'int makeTorches(int sticks) => sticks * 3;',
      mistake: 'logs + 4',
    ),
    'stock': (
      practice: 'stored + pickedUp',
      review: 'int netChange(int found, int spent) { return found - spent; }',
      mistake: 'stored - pickedUp',
    ),
    'clay': (
      practice: '(red + gray) * 3',
      review: 'int collectPlanks(int stored, int logs) => stored + logs * 4;',
      mistake: 'red + gray * 3',
    ),
    'bonus': (
      practice: 'crates >= 5 ? 2 : 0',
      review: 'int lightCost(int depth) => depth > 8 ? 3 : 1;',
      mistake: 'crates > 5 ? 2 : 0',
    ),
    'crate': (
      practice: 'held + found > 12 ? 12 : held + found',
      review:
          'int missingBlocks(int goal, int held) => '
          'held >= goal ? 0 : goal - held;',
      mistake: 'held > 12 ? 12 : held + found',
    ),
  };

  test('each lesson has a stable place in the path', () {
    expect(dartLessons.map((lesson) => lesson.id), orderedEquals(answers.keys));
  });

  for (final lesson in dartLessons) {
    test('${lesson.title} checks practice, rebuild and transfer', () {
      final answer = answers[lesson.id]!;
      final practice = lesson.practice;
      expect(lesson.hints.toSet(), hasLength(2));
      expect(
        _check(practice, answer.mistake, AnswerForm.expression),
        isNotNull,
      );
      expect(_check(practice, answer.practice, AnswerForm.expression), isNull);
      expect(_check(practice, answer.practice, AnswerForm.function), isNotNull);

      final rebuild = '${practice.signature} => ${answer.practice};';
      expect(_check(practice, rebuild, AnswerForm.function), isNull);
      expect(_check(lesson.review, rebuild, AnswerForm.function), isNotNull);
      expect(_check(lesson.review, answer.review, AnswerForm.function), isNull);
    });
  }
}
