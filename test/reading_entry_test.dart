import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/dart_progress.dart';
import 'package:unai/core/library.dart';
import 'package:unai/core/local_import.dart';
import 'package:unai/core/reading_cases.dart';
import 'package:unai/main.dart';
import 'package:unai/reading_practice.dart';
import 'package:unai/study.dart';

class PracticeLibrary extends Library {
  PracticeLibrary([Course? sample]) : super(File('unused.json')) {
    if (sample != null) courses.add(sample);
  }

  @override
  Future<void> read() async {}
}

class PracticeScores extends DartProgress {
  PracticeScores() : super(File('unused.json'));
  @override
  Future<void> load() async {}
  @override
  Milestone at(String id) =>
      id == 'planks' ? Milestone.mastered : Milestone.newLesson;
  @override
  Future<void> record(String id, Milestone passed) =>
      throw StateError('Reading must leave lesson progress alone.');
  @override
  Future<void> miss(String id) =>
      throw StateError('Reading must leave review dates alone.');
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label).first;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> openShelf(
  WidgetTester tester,
  PracticeLibrary library, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final app = UnaiApp(library: library, progress: PracticeScores());
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  await tapLabel(tester, 'Projects');
  await tapLabel(tester, 'Read unfamiliar code');
}

Future<void> answer(WidgetTester tester, String option) async {
  await tapLabel(tester, option);
  await tapLabel(tester, 'Check answer');
}

String visibleSource(WidgetTester tester) => tester
    .widgetList<SelectableText>(find.byType(SelectableText))
    .map((text) => text.data)
    .join('\n');

Course _sample({bool linked = true}) {
  final archive = Archive()
    ..add(ArchiveFile.string('lib/fees.dart', 'int fee(int n) => n * 3;'));
  if (linked) {
    archive.add(
      ArchiveFile.string(
        'lib/main.dart',
        "import 'fees.dart';\nvoid main() { print(fee(2)); }",
      ),
    );
  }
  return importZip(
    'demo.zip',
    Uint8List.fromList(ZipEncoder().encode(archive)),
  );
}

void main() {
  testWidgets(
    'Projects opens a map, allows retry and reveals files only after all three checks',
    (tester) async {
      final library = PracticeLibrary();
      await openShelf(tester, library);
      await tapLabel(tester, 'Poster checkout');
      expect(find.text('Entry point'), findsOneWidget);
      expect(visibleSource(tester), isEmpty);
      await tapLabel(tester, 'Trace lib/checkout.dart');
      expect(
        find.text('lib/checkout.dart · line 1 → lib/prices.dart'),
        findsOneWidget,
      );
      expect(visibleSource(tester), isEmpty);
      await tapLabel(tester, 'Back to map');
      await tapLabel(tester, 'Start checks');
      await answer(tester, 'lib/checkout.dart');
      expect(find.textContaining('Try again.'), findsOneWidget);
      expect(find.text('Open source'), findsNothing);
      await tapLabel(tester, 'Review map');
      expect(visibleSource(tester), isEmpty);
      await tapLabel(tester, 'Resume checks');
      await answer(tester, 'lib/prices.dart');
      await tapLabel(tester, 'Next check');
      await answer(tester, '22 coins');
      await tapLabel(tester, 'Next check');
      await answer(tester, 'Charge the fee only for delivered orders');
      expect(visibleSource(tester), isEmpty);
      await tapLabel(tester, 'Open source');
      expect(visibleSource(tester), contains('print(orderTotal(posters))'));
      await tapLabel(tester, 'Open lib/checkout.dart');
      expect(visibleSource(tester), contains('const delivery = 4;'));
      await tapLabel(tester, 'Finish practice');
      expect(find.text('1 of 3 checked this visit'), findsOneWidget);
      expect(library.courses, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Learn');
      expect(find.textContaining('1 mastered'), findsOneWidget);
    },
  );

  testWidgets('remaining projects work at tablet width with enlarged text', (
    tester,
  ) async {
    await openShelf(
      tester,
      PracticeLibrary(),
      size: const Size(920, 700),
      scale: 1.6,
    );
    for (final example in readingCases.skip(1)) {
      await tapLabel(tester, example.course.title);
      await tapLabel(tester, 'Start checks');
      for (final question in example.questions) {
        expect(find.text(question.title), findsOneWidget);
        await answer(tester, question.options[question.answer]);
        expect(find.textContaining(question.explanation), findsOneWidget);
        expect(visibleSource(tester), isEmpty);
        await tapLabel(
          tester,
          question == example.questions.last ? 'Open source' : 'Next check',
        );
      }
      expect(visibleSource(tester), contains('void main()'));
      await tapLabel(tester, 'Finish practice');
    }
    expect(find.text('2 of 3 checked this visit'), findsOneWidget);
  });

  testWidgets(
    'synthetic saved ZIP asks about a real link and preserves the sampled project',
    (tester) async {
      final course = Course.fromJson(_sample().toJson())..completed.add(0);
      final snapshot = jsonEncode(course.toJson());
      final library = PracticeLibrary(course);
      await openShelf(tester, library, size: const Size(320, 670), scale: 1.5);
      await tapLabel(tester, 'demo');
      expect(find.text('Trace lib/fees.dart'), findsOneWidget);
      expect(find.text('Entry point'), findsNothing);
      await tapLabel(tester, 'Start checks');
      await answer(tester, 'lib/main.dart');
      expect(find.textContaining('Try again.'), findsOneWidget);
      expect(visibleSource(tester), isEmpty);
      await answer(tester, 'lib/fees.dart');
      await tapLabel(tester, 'Open source');
      expect(visibleSource(tester), contains("import 'fees.dart';"));
      expect(visibleSource(tester), contains('n * 3'));
      await tapLabel(tester, 'Finish practice');
      expect(jsonEncode(library.courses.single.toJson()), snapshot);
      expect(find.text('0 of 3 checked this visit'), findsOneWidget);
    },
  );

  testWidgets(
    'cancelling is harmless and a ZIP without links opens the existing map',
    (tester) async {
      final library = PracticeLibrary();
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ReadingShelf(
            library: library,
            pickZip: () async {
              if (++calls == 1) return null;
              final course = _sample(linked: false);
              library.courses.add(course);
              return course;
            },
          ),
        ),
      );
      await tapLabel(tester, 'Import ZIP');
      expect(library.courses, isEmpty);
      await tapLabel(tester, 'Import ZIP');
      expect(find.byType(CourseScreen), findsOneWidget);
      expect(find.text('Project map'), findsOneWidget);
      expect(find.text('Start checks'), findsNothing);
      expect(library.courses.single.links, isEmpty);
    },
  );
}
