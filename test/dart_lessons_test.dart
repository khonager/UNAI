import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/dart_check.dart';
import 'package:unai/core/dart_lessons.dart';

import 'course_answers.dart';

String? _check(DartTask task, String answer, AnswerForm form) => checkDart(
  answer,
  form: form,
  name: task.name,
  inputs: task.inputs,
  expected: task.expected,
  listInput: task.listInput,
  requiredFeatures: task.requiredFeatures,
);

void main() {
  test('each lesson has a stable place in the path', () {
    expect(
      dartLessons.map((lesson) => lesson.id),
      orderedEquals(courseAnswers.keys),
    );
    for (final (index, lesson) in dartLessons.indexed) {
      expect(lesson.body, index >= 5);
      for (final task in [lesson.practice, lesson.review]) {
        expect(task.listInput, index >= 9);
        if (task.listInput) {
          expect(
            task.signature,
            'int ${task.name}(List<int> ${task.inputs.single})',
          );
        }
      }
    }
  });

  for (final lesson in dartLessons) {
    test('${lesson.title} checks practice, rebuild and transfer', () {
      final answer = courseAnswers[lesson.id]!;
      final practice = lesson.practice;
      final guided = lesson.body ? AnswerForm.body : AnswerForm.expression;
      expect(lesson.hints.toSet(), hasLength(2));
      // A realistic mistake should parse, then fail a behavioral sample.
      expect(_check(practice, answer.mistake, guided), contains('expected'));
      expect(_check(practice, answer.practice, guided), isNull);
      expect(_check(practice, answer.practice, AnswerForm.function), isNotNull);

      final rebuild = lesson.body
          ? '${practice.signature} {\n${answer.practice}\n}'
          : '${practice.signature} => ${answer.practice};';
      expect(_check(practice, rebuild, AnswerForm.function), isNull);
      expect(_check(lesson.review, rebuild, AnswerForm.function), isNotNull);
      expect(_check(lesson.review, answer.review, AnswerForm.function), isNull);
    });
  }

  test('every worked example fits the same grammar as learner answers', () {
    final examples = <String, (String, List<String>, int Function(List<int>))>{
      'planks': ('cutTiles', ['slabs'], (v) => v[0] * 2),
      'stock': ('woodLeft', ['logs', 'used'], (v) => v[0] - v[1]),
      'clay': ('seeds', ['pears', 'apples'], (v) => 2 * (v[0] + v[1])),
      'bonus': ('coins', ['gems'], (v) => v[0] >= 3 ? 5 : 1),
      'crate': (
        'fuel',
        ['left', 'added'],
        (v) => v[0] + v[1] > 6 ? 6 : v[0] + v[1],
      ),
      'recipe': ('stoneCost', ['packs'], (v) => 6 * v[0]),
      'ready': ('entryFee', ['badges'], (v) => v[0] < 2 ? 5 : 0),
      'balance': ('water', ['tanks'], (v) => v[0] * 5 - 1),
      'toll': ('stamina', ['steps'], (v) => v[0] <= 5 ? 9 : 7),
      'slots': ('labels', ['boxes'], (v) => 2 * v.length),
      'queue': ('oldest', ['orders'], (v) => v.isEmpty ? 0 : v.first),
      'haul': ('tiles', ['packs'], (v) => v.fold<int>(0, (a, b) => a + b) * 2),
      'filter': (
        'scraps',
        ['piles'],
        (v) => v.where((n) => n < 3).fold<int>(0, (a, b) => a + b),
      ),
      'peak': (
        'smallest',
        ['bins'],
        (v) => v.isEmpty ? 0 : v.reduce((a, b) => a < b ? a : b),
      ),
      'dispatch': (
        'wallet',
        ['prices'],
        (v) => v.fold<int>(
          10,
          (left, price) => price <= left ? left - price : left,
        ),
      ),
    };
    for (final lesson in dartLessons) {
      final (name, inputs, expected) = examples[lesson.id]!;
      expect(
        checkDart(
          lesson.example,
          form: AnswerForm.function,
          name: name,
          inputs: inputs,
          expected: expected,
          listInput: lesson.practice.listInput,
          requiredFeatures: lesson.practice.requiredFeatures,
        ),
        isNull,
        reason: lesson.title,
      );
    }
  });

  test('shipping decisions keep order and continue after a rejected stack', () {
    final project = dartLessons.last;
    expect(project.id, 'dispatch');
    for (final task in [project.practice, project.review]) {
      expect(
        task.requiredFeatures,
        containsAll([
          DartFeature.local,
          DartFeature.loop,
          DartFeature.branch,
          DartFeature.update,
        ]),
      );
      expect(task.expected([]), 0);
    }
    final missesExactFit = courseAnswers[project.id]!.practice.replaceFirst(
      '<= 12',
      '< 12',
    );
    expect(
      _check(project.practice, missesExactFit, AnswerForm.body),
      contains('expected'),
    );
    expect(project.practice.expected([8, 6, 3]), 11);
    expect(project.practice.expected([6, 8, 3]), 9);
    expect(project.practice.expected([9, 3, 5]), 12);
    expect(project.review.expected([0, 10, 7, 5]), 19);
    expect(project.review.expected([20, 0, 5]), 7);
  });
}
