import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/library.dart';
import 'package:unai/core/source_links.dart';
import 'package:unai/core/sources.dart';
import 'package:unai/study.dart';

void main() {
  Future<void> showMap(
    WidgetTester tester,
    Course course, {
    bool largeText = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: largeText ? ThemeData.dark() : ThemeData.light(),
        home: MediaQuery(
          data: MediaQueryData(
            textScaler: TextScaler.linear(largeText ? 2 : 1),
          ),
          child: CourseScreen(
            course: course,
            library: Library(File('unused.json')),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'a hidden map reports original file and link indices without reading code',
    (tester) async {
      final workshop = voxelWorkshop();
      final selected = <(int, SourceLink?)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProjectFiles(
                course: workshop,
                entry: 'lib/workshop.dart',
                roles: const {
                  'lib/workshop.dart': 'Combines crafting and storage.',
                },
                revealed: false,
                onOpen: (index, via) => selected.add((index, via)),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Entry point'), findsOneWidget);
      expect(find.text('Combines crafting and storage.'), findsOneWidget);
      expect(find.text('Open lib/crafting.dart'), findsNothing);
      final entry = find.text('lib/workshop.dart');
      expect(
        tester.getTopLeft(entry).dy,
        lessThan(tester.getTopLeft(find.text('lib/crafting.dart')).dy),
      );
      await tester.tap(entry);
      await tester.pumpAndSettle();
      for (final link in workshop.links) {
        await tester.tap(find.text('Trace ${link.to}'));
        await tester.pumpAndSettle();
        expect(find.textContaining(link.statement), findsNothing);
      }
      expect(selected, [
        (2, null),
        (0, workshop.links.first),
        (1, workshop.links.last),
      ]);
      expect(
        find.textContaining('storeBlocks', findRichText: true),
        findsNothing,
      );
      expect(find.byType(LessonScreen), findsNothing);
    },
  );

  testWidgets('follow an import to reveal its statement and target excerpt', (
    tester,
  ) async {
    final workshop = voxelWorkshop();
    await showMap(tester, workshop);
    expect(find.textContaining('Start with crafting.dart'), findsOneWidget);
    expect(find.textContaining('0 of 3 complete'), findsOneWidget);
    final statement = workshop.links.last.statement;
    expect(find.textContaining(statement), findsNothing);
    expect(find.textContaining('storeBlocks'), findsNothing);
    final follow = find.text('Follow import from line 2');
    await tester.ensureVisible(follow);
    await tester.pumpAndSettle();
    await tester.tap(follow);
    await tester.pumpAndSettle();
    expect(find.text('From lib/workshop.dart · Line 2'), findsOneWidget);
    expect(find.text(statement), findsOneWidget);
    expect(find.text('inventory.dart'), findsOneWidget);
    expect(
      find.textContaining('storeBlocks', findRichText: true),
      findsWidgets,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.textContaining('storeBlocks', findRichText: true),
      findsNothing,
    );
  });

  testWidgets(
    'keyboard selects the suggested file without reindexing progress',
    (tester) async {
      final course = Course.build('Demo', 'Local ZIP', const [
        SourceFile('lib/main.dart', 'void main() {}'),
        SourceFile('lib/calc.dart', 'int twice(int x) => x * 2;'),
      ]);
      course.completed.add(0);
      await showMap(tester, course);
      expect(find.textContaining('No file links found'), findsOneWidget);
      expect(find.textContaining('1 of 2 complete'), findsOneWidget);
      expect(find.text('Complete · Dart · Source recall'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('calc.dart'), findsOneWidget);
      expect(course.lessons.first.path, 'lib/main.dart');
      expect(course.completed, {0});
    },
  );

  testWidgets('a narrow dark map at 200% text handles cycles and long paths', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const longName = 'an_unusually_long_component_name.dart';
    final course = Course.build('Demo', 'Local folder', const [
      SourceFile('lib/main.dart', "export '$longName';"),
      SourceFile('lib/$longName', "import 'main.dart';"),
      SourceFile('lib/other.dart', 'class Other {}'),
    ]);
    await showMap(tester, course, largeText: true);
    expect(find.textContaining('Start with the first file'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Follow export from line 1'),
      250,
    );
    await tester.scrollUntilVisible(find.text('lib/other.dart'), 250);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ambiguous ZIP destinations do not suggest a link', (
    tester,
  ) async {
    final course = Course.build('Demo', 'Local ZIP', const [
      SourceFile('main.dart', "import 'part.dart';"),
      SourceFile('part.dart', 'class One {}'),
      SourceFile('part.dart', 'class Two {}'),
    ]);
    await showMap(tester, course);
    expect(find.textContaining('No file links found'), findsOneWidget);
    expect(find.textContaining('Follow import'), findsNothing);
    expect(find.text('part.dart'), findsNWidgets(2));
  });
}
