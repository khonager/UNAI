import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/dart_progress.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/library.dart';

void main() {
  late Directory dir;
  late File path;
  late DateTime clock;
  DartProgress open() => DartProgress(path, now: () => clock);

  Future<void> rebuild(DartProgress progress, String id) async {
    await progress.record(id, Milestone.practiced);
    await progress.record(id, Milestone.rebuilt);
  }

  setUp(() async {
    clock = DateTime.utc(2027, 4, 20, 12, 30);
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
      var progress = open();
      await progress.load();
      expect(progress.at('planks'), Milestone.newLesson);
      for (final mark in Milestone.values.skip(1)) {
        await progress.record('planks', mark);
        progress = open();
        await progress.load();
        expect(progress.at('planks'), mark);
      }
      expect(await library.file.readAsString(), original);
      expect(jsonDecode(await path.readAsString()), {
        'version': 2,
        'lessons': {'planks': 'mastered'},
        'reviews': {
          'planks': {'level': 1, 'nextReview': '2027-04-21T12:30:00.000Z'},
        },
      });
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

  test('v1 mastery survives opening and the first write to v2', () async {
    const v1 =
        '{"version":1,"lessons":{"old-id":"mastered","planks":"rebuilt","stock":"practiced"}}';
    await path.writeAsString(v1);
    final progress = open();
    await progress.load();
    expect(progress.at('old-id'), Milestone.mastered);
    expect(progress.due('old-id'), isTrue);
    expect(progress.level('old-id'), 0);
    expect(progress.nextReview('old-id'), isNull);
    expect(progress.due('planks'), isTrue);
    expect(progress.due('stock'), isFalse);
    expect(progress.due('unknown'), isFalse);
    expect(await path.readAsString(), v1);
    await progress.record('stock', Milestone.rebuilt);
    final reopened = open();
    await reopened.load();
    expect(reopened.at('old-id'), Milestone.mastered);
    expect(reopened.at('planks'), Milestone.rebuilt);
    expect(reopened.due('stock'), isTrue);
    await reopened.record('old-id', Milestone.mastered);
    expect(reopened.level('old-id'), 1);
    expect(reopened.due('old-id'), isFalse);
  });

  test('due exactly at each UTC interval, capped at 30 days', () async {
    clock = clock.toLocal();
    final progress = open();
    await rebuild(progress, 'planks');
    expect(progress.due('planks'), isTrue);
    const intervals = [1, 3, 7, 14, 30, 30];
    for (final (index, days) in intervals.indexed) {
      final expected = clock.toUtc().add(Duration(days: days));
      await progress.record('planks', Milestone.mastered);
      expect(progress.level('planks'), [1, 2, 3, 4, 5, 5][index]);
      expect(progress.nextReview('planks')!.isUtc, isTrue);
      expect(progress.nextReview('planks'), expected);
      expect(progress.due('planks'), isFalse);
      clock = expected.subtract(const Duration(microseconds: 1));
      expect(progress.due('planks'), isFalse);
      final before = await path.readAsString();
      await progress.record('planks', Milestone.mastered);
      await progress.record('planks', Milestone.rebuilt);
      expect(await path.readAsString(), before);
      clock = expected;
      await progress.load();
      expect(progress.due('planks'), isTrue);
    }
    clock = clock.add(const Duration(days: 60));
    await progress.record('planks', Milestone.mastered);
    expect(progress.nextReview('planks'), clock.add(const Duration(days: 30)));
  });

  test(
    'a lapse resets recall without erasing mastery or rewriting it twice',
    () async {
      final progress = open();
      await progress.miss('stock');
      expect(await path.exists(), isFalse);
      await rebuild(progress, 'planks');
      await progress.miss('planks');
      expect(progress.at('planks'), Milestone.rebuilt);
      await progress.record('planks', Milestone.mastered);
      clock = progress.nextReview('planks')!;
      await progress.record('planks', Milestone.mastered);
      expect(progress.level('planks'), 2);
      await progress.miss('planks');
      final reopened = open();
      await reopened.load();
      expect(reopened.at('planks'), Milestone.mastered);
      expect(reopened.level('planks'), 0);
      expect(reopened.nextReview('planks'), isNull);
      expect(reopened.due('planks'), isTrue);
      await path.setLastModified(DateTime.utc(2020));
      final modified = await path.lastModified();
      await reopened.miss('planks');
      expect(await path.lastModified(), modified);
      await reopened.record('planks', Milestone.mastered);
      expect(reopened.nextReview('planks'), clock.add(const Duration(days: 1)));
    },
  );

  test(
    'concurrent instances preserve both lessons and count a due review once',
    () async {
      final a = open(), b = open();
      await Future.wait([rebuild(a, 'planks'), rebuild(b, 'stock')]);
      await Future.wait([
        a.record('planks', Milestone.mastered),
        b.record('planks', Milestone.mastered),
        b.record('stock', Milestone.mastered),
        a.load(),
      ]);
      expect(a.level('planks'), 1);
      expect(a.level('stock'), 1);
      clock = a.nextReview('planks')!;
      await Future.wait([
        a.record('planks', Milestone.mastered),
        b.record('planks', Milestone.mastered),
        a.miss('stock'),
        b.load(),
      ]);
      expect(b.level('planks'), 2);
      expect(b.level('stock'), 0);
      expect(b.at('stock'), Milestone.mastered);
    },
  );

  test('unrecognized data is left untouched', () async {
    final progress = open();
    const valid = {'level': 1, 'nextReview': '2027-04-21T12:30:00.000Z'};
    for (final value in [
      '{',
      '{"version":2,"lessons":{}}',
      '{"version":3,"lessons":{},"reviews":{}}',
      '{"version":1,"lessons":{"planks":"unknown"}}',
      '{"version":1,"lessons":{"planks":4}}',
      '{"version":1,"lessons":{},"extra":[]}',
      for (final data in [
        {'stock': valid},
        {
          'planks': {...valid, 'level': 0},
        },
        {
          'planks': {...valid, 'level': 6},
        },
        {
          'planks': {...valid, 'level': 1.5},
        },
        {
          'planks': {...valid, 'extra': true},
        },
        {
          'planks': {...valid, 'nextReview': '2027-04-31T12:30:00.000Z'},
        },
        {
          'planks': {...valid, 'nextReview': '2027-04-21T12:30:00.000'},
        },
      ])
        jsonEncode({
          'version': 2,
          'lessons': {'planks': 'mastered'},
          'reviews': data,
        }),
    ]) {
      await path.writeAsString(value);
      await expectLater(progress.load(), throwsFormatException);
      await expectLater(
        progress.record('planks', Milestone.practiced),
        throwsFormatException,
      );
      await expectLater(progress.miss('planks'), throwsFormatException);
      expect(await path.readAsString(), value);
    }
  });
}
