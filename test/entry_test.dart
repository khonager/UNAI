import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/dart_lessons.dart';
import 'package:unai/core/dart_progress.dart';
import 'package:unai/core/library.dart';
import 'package:unai/main.dart';

class _Checkpoints extends DartProgress {
  _Checkpoints() : super(File('unused.json'));
  final marks = <String, Milestone>{};
  bool fail = false;
  @override
  Milestone at(String id) => marks[id] ?? Milestone.newLesson;
  @override
  Future<void> load() async {}
  @override
  Future<void> record(String id, Milestone passed) async {
    if (fail) throw const FileSystemException();
    marks[id] = passed;
  }
}

class _Library extends Library {
  _Library() : super(File('unused.json'));
  @override
  Future<void> read() async {}
  @override
  Future<Course> add(Course course) async {
    courses.add(course);
    return course;
  }
}

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final target = find.text(label).first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester,
    _Checkpoints progress, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(UnaiApp(progress: progress, library: _Library()));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tap(tester, 'Check answer');
  }

  testWidgets(
    'phone journey from app entry through mistakes, rebuild and new review',
    (tester) async {
      final progress = _Checkpoints();
      await open(tester, progress);
      expect(find.text('Locked'), findsNWidgets(4));
      await tap(tester, 'Start learning');
      expect(find.text('Plan the rule'), findsOneWidget);
      expect(find.textContaining('cutTiles', findRichText: true), findsNothing);
      await tap(tester, 'See worked example');
      expect(find.textContaining('cutTiles', findRichText: true), findsWidgets);
      await tap(tester, 'Try it');
      expect(find.textContaining('cutTiles', findRichText: true), findsNothing);
      await submit(tester, 'logs + 4');
      expect(find.textContaining('expected 0 and got 4'), findsOneWidget);
      expect(progress.marks, isEmpty);
      await tap(tester, 'Get a hint');
      await tap(tester, 'Another hint');
      expect(find.textContaining('Hint '), findsNWidgets(2));
      expect(find.textContaining('logs * 4', findRichText: true), findsNothing);
      progress.fail = true;
      await submit(tester, 'logs * 4');
      expect(find.textContaining('Could not save'), findsOneWidget);
      expect(progress.marks, isEmpty);
      progress.fail = false;
      await tap(tester, 'Check answer');
      expect(progress.at('planks'), Milestone.practiced);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(tester, 'Resume rebuild');
      expect(find.text('Rebuild from memory'), findsOneWidget);
      expect(find.text('Get a hint'), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await submit(tester, 'logs * 4');
      expect(progress.at('planks'), Milestone.practiced);
      await submit(tester, 'int craftPlanks(int logs) { return 4 * logs; }');
      expect(progress.at('planks'), Milestone.rebuilt);
      await tap(tester, 'Back to lessons');
      expect(find.text('Locked'), findsNWidgets(3));
      await tap(tester, 'Review Cut planks');
      expect(find.textContaining('makeTorches'), findsOneWidget);
      expect(find.text('Get a hint'), findsNothing);
      await submit(tester, 'int makeTorches(int sticks) => sticks * 4;');
      expect(progress.at('planks'), Milestone.rebuilt);
      await submit(tester, 'int makeTorches(int sticks) => sticks * 3;');
      expect(find.text('Skill mastered'), findsOneWidget);
      await tap(tester, 'Back to lessons');
      expect(find.textContaining('1 mastered'), findsOneWidget);
      expect(find.textContaining('Review queue'), findsNothing);
      await tap(tester, 'Continue learning');
      expect(find.text('Update stock'), findsOneWidget);
    },
  );

  testWidgets(
    'wide layout accepts keyboard checking and exposes named controls',
    (tester) async {
      final progress = _Checkpoints();
      await open(tester, progress, size: const Size(1200, 780));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tap(tester, 'Cut planks');
      await tap(tester, 'See worked example');
      await tap(tester, 'Try it');
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await tester.enterText(find.byType(TextField), '4 * logs');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('Expression passed'), findsOneWidget);
      await tap(tester, 'Rebuild from memory');
      expect(find.text('Your function'), findsOneWidget);
    },
  );

  testWidgets('large type fits a narrow path and short practice viewport', (
    tester,
  ) async {
    await open(tester, _Checkpoints(), size: const Size(320, 640), scale: 2);
    await tap(tester, 'Start learning');
    await tap(tester, 'See worked example');
    await tap(tester, 'Try it');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    await submit(tester, 'unknown');
    expect(find.textContaining('input name'), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
  });

  testWidgets(
    'tablet builds all five functions, clears review queue and opens the project',
    (tester) async {
      final progress = _Checkpoints();
      await open(tester, progress, size: const Size(1024, 720));
      const rules = [
        ('logs * 4', 'sticks + sticks + sticks'),
        ('pickedUp + stored', 'found - spent'),
        ('3 * red + 3 * gray', '4 * logs + stored'),
        ('crates < 5 ? 0 : 2', 'depth <= 8 ? 1 : 3'),
        (
          'held + found >= 12 ? 12 : found + held',
          'goal > held ? goal - held : 0',
        ),
      ];
      for (final (i, lesson) in dartLessons.indexed) {
        await tap(tester, i == 0 ? 'Start learning' : 'Continue learning');
        expect(find.text(lesson.title), findsOneWidget);
        await tap(tester, 'See worked example');
        await tap(tester, 'Try it');
        final rule = rules[i].$1;
        await submit(tester, rule);
        await tap(tester, 'Rebuild from memory');
        await submit(tester, '${lesson.practice.signature} => $rule;');
        await tap(tester, 'Back to lessons');
      }
      expect(find.text('Review queue · 5'), findsOneWidget);
      for (final (i, lesson) in dartLessons.indexed) {
        await tap(tester, 'Start review');
        expect(find.text(lesson.title), findsOneWidget);
        await submit(
          tester,
          '${lesson.review.signature} { return ${rules[i].$2}; }',
        );
        expect(progress.at(lesson.id), Milestone.mastered);
        await tap(tester, 'Back to lessons');
      }
      expect(find.textContaining('5 mastered'), findsOneWidget);
      await tap(tester, 'Explore projects');
      await tap(tester, 'Voxel workshop');
      expect(find.text('Project map'), findsOneWidget);
      await tap(tester, 'lib/crafting.dart');
      expect(find.text('Read the source'), findsOneWidget);
    },
  );
}
