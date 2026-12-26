import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/dart_progress.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/library.dart';

void main() {
  late Directory dir;
  late File path;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('unai-progress-');
    path = File('${dir.path}/dart-progress-v1.json');
  });
  tearDown(() => dir.delete(recursive: true));

  test(
    'relaunch resumes the checkpoint without rewriting the project library',
    () async {
      final library = Library(File('${dir.path}/unai-library-v1.json'));
      final course = await library.add(voxelWorkshop());
      await library.complete(course, 1);
      final original = await library.file.readAsString();
      var progress = DartProgress(path);
      await progress.load();
      expect(progress.at('planks'), Milestone.newLesson);
      for (final mark in Milestone.values.skip(1)) {
        await progress.record('planks', mark);
        progress = DartProgress(path);
        await progress.load();
        expect(progress.at('planks'), mark);
      }
      expect(await library.file.readAsString(), original);
      expect(
        await path.readAsString(),
        '{"version":1,"lessons":{"planks":"mastered"}}',
      );
    },
  );

  test(
    'replays, queued writes and stale instances retain the furthest work',
    () async {
      final a = DartProgress(path), b = DartProgress(path);
      await b.load();
      await Future.wait([
        a.record('planks', Milestone.practiced),
        a.record('planks', Milestone.rebuilt),
      ]);
      await b.record('stock', Milestone.practiced);
      await b.record('planks', Milestone.practiced);
      await a.load();
      expect(a.at('planks'), Milestone.rebuilt);
      expect(a.at('stock'), Milestone.practiced);
      await expectLater(
        a.record('stock', Milestone.mastered),
        throwsStateError,
      );
      await a.record('stock', Milestone.rebuilt);
      await b.load();
      expect(b.at('stock'), Milestone.rebuilt);
    },
  );

  test('unrecognized data is left untouched', () async {
    final progress = DartProgress(path);
    for (final value in ['{', '{"version":2,"lessons":{}}']) {
      await path.writeAsString(value);
      await expectLater(progress.load(), throwsFormatException);
      await expectLater(
        progress.record('planks', Milestone.practiced),
        throwsFormatException,
      );
      expect(await path.readAsString(), value);
    }
  });
}
