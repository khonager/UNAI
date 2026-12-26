import 'package:flutter/services.dart' as services;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unai/core/launcher_repair.dart';

import 'reading_entry_test.dart'
    show PracticeLibrary, openShelf, tapLabel, visibleSource;

Future<void> _editKeys(WidgetTester tester, String read, String write) async {
  final fields = find.byType(TextField);
  expect(fields, findsNWidgets(2));
  for (final (index, key) in [read, write].indexed) {
    await tester.ensureVisible(fields.at(index));
    await tester.enterText(fields.at(index), key);
    await tester.pumpAndSettle();
  }
}

Future<void> _diagnose(WidgetTester tester) async {
  await tapLabel(tester, 'Launcher repair');
  await tapLabel(tester, 'Trace $preferencesFile');
  await tapLabel(tester, 'Reopen preferences and read both choices');
  await tapLabel(tester, 'Edit preference keys');
}

void main() {
  test('the synthetic map shows both real imports and the two faulty keys', () {
    expect(
      launcherProject.lessons.map((l) => l.path),
      unorderedEquals(launcherFiles.keys),
    );
    expect(launcherRoles.keys, unorderedEquals(launcherFiles.keys));
    expect(launcherProject.links.map((l) => l.from), [screenFile, screenFile]);
    expect(launcherProject.links.map((l) => l.to), [
      preferencesFile,
      catalogFile,
    ]);
    expect(
      launcherFiles[screenFile],
      contains('save(projectId, displayName, choice)'),
    );
    expect(
      launcherFiles[preferencesFile]!.split("values['channel']"),
      hasLength(3),
    );
  });

  test('shared, mismatched and duplicate-name keys fail different probes', () {
    expect(checkRepair("'channel'", '"channel"'), RepairCheck.shared);
    expect(checkRepair('projectId', "'channel'"), RepairCheck.restore);
    expect(checkRepair("'channel'", 'projectId'), RepairCheck.restore);
    expect(checkRepair('displayName', 'displayName'), RepairCheck.collision);
    const named = r'"channel:$displayName"';
    expect(checkRepair(named, named), RepairCheck.collision);
  });

  test('stable keys survive reopening, independent writes and matching names', () {
    expect(checkRepair('projectId', 'projectId'), RepairCheck.passed);
    expect(checkRepair(' projectId ', r'"${projectId}"'), RepairCheck.passed);
    const short = r"'channel:$projectId'";
    const long = r'"channel:${projectId}"';
    expect(checkRepair(short, long), RepairCheck.passed);
    expect(checkRepair('projectId', long), RepairCheck.restore);
    expect(checkRepair("'channel'", "'channel'"), RepairCheck.shared);
  });

  test('key checks reject code, guessed IDs, extra syntax and oversized text', () {
    for (final invalid in [
      '',
      'channel',
      '"projectId"',
      "'p17'",
      'values[projectId]',
      'projectId.toString()',
      'projectId; run()',
      'projectId\n',
      'ProjectID',
      r'"channel:${run()}"',
      r'"$projectId_suffix"',
      r'"$projectId$projectId"',
      r'"\$projectId"',
      'projectId'.padRight(maxKeyLength + 1),
      'x' * 5000,
    ]) {
      expect(checkRepair(invalid, 'projectId'), RepairCheck.readSyntax);
      expect(checkRepair('projectId', invalid), RepairCheck.writeSyntax);
    }
  });

  testWidgets('wrong guesses still open every file and preserve the draft', (tester) async {
    final library = PracticeLibrary();
    await openShelf(tester, library);
    await tapLabel(tester, 'Launcher repair');
    expect(find.text('Entry point'), findsOneWidget);
    expect(visibleSource(tester), isEmpty);
    expect(find.byType(TextField), findsNothing);
    await tapLabel(tester, screenFile);
    expect(visibleSource(tester), isEmpty);
    await tapLabel(tester, 'Redraw both selection highlights');
    expect(visibleSource(tester), launcherFiles[screenFile]);
    expect(find.textContaining('Repainting can hide'), findsOneWidget);
    await tapLabel(tester, 'Open $catalogFile');
    expect(visibleSource(tester), launcherFiles[catalogFile]);
    await tapLabel(tester, 'Open $preferencesFile');
    expect(visibleSource(tester), launcherFiles[preferencesFile]);
    await tapLabel(tester, 'Edit preference keys');
    await tapLabel(tester, 'Test repair');
    expect(find.text(RepairCheck.shared.message), findsOneWidget);
    await _editKeys(tester, 'displayName', 'displayName');
    await tapLabel(tester, 'Test repair');
    expect(find.text(RepairCheck.collision.message), findsOneWidget);
    await tapLabel(tester, 'Review files');
    await tapLabel(tester, 'Edit preference keys');
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.controller!.text, 'displayName');
    await tapLabel(tester, 'Show a hint');
    expect(find.textContaining('Imagine both tiles'), findsOneWidget);
    await _editKeys(tester, 'projectId', 'projectId');
    await tapLabel(tester, 'Test repair');
    expect(find.text('Solved on retry with a hint'), findsOneWidget);
    await tapLabel(tester, 'Finish repair');
    expect(
      find.textContaining('Solved on retry with a hint this visit'),
      findsOneWidget,
    );
    expect(find.text('0 of 3 checked this visit'), findsOneWidget);
    expect(library.courses, isEmpty);
  });

  testWidgets('a keyboard repair works at large text and leaves mastery alone', (tester) async {
    await openShelf(
      tester,
      PracticeLibrary(),
      size: const Size(340, 760),
      scale: 1.5,
    );
    await _diagnose(tester);
    await _editKeys(tester, 'projectId', 'projectId');
    await tester.testTextInput.receiveAction(services.TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Solved independently'), findsOneWidget);
    expect(find.text(RepairCheck.passed.message), findsOneWidget);
    await tapLabel(tester, 'Finish repair');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Learn');
    expect(find.textContaining('1 mastered'), findsOneWidget);
  });

  testWidgets('one-sided edits can be retried without using a hint', (tester) async {
    await openShelf(tester, PracticeLibrary(), size: const Size(900, 740));
    await _diagnose(tester);
    await _editKeys(tester, 'projectId', "'channel'");
    await tapLabel(tester, 'Test repair');
    expect(find.text(RepairCheck.restore.message), findsOneWidget);
    await _editKeys(tester, 'projectId', 'projectId');
    await tapLabel(tester, 'Test repair');
    expect(find.text('Solved on retry'), findsOneWidget);
    await tapLabel(tester, 'Finish repair');
    await _diagnose(tester);
    for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(field.controller!.text, "'channel'");
    }
  });
}
