import 'dart:convert';
import 'dart:io';

enum Milestone { newLesson, practiced, rebuilt, mastered }

const _days = [1, 3, 7, 14, 30];
typedef _Review = ({int level, DateTime next});
typedef _Checkpoint = ({Milestone mark, _Review? review});

/// Authored lessons have their own progress. Opening this path never edits
/// the user's existing project library or records text typed in the editor.
class DartProgress {
  DartProgress(this.file, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final File file;
  final DateTime Function() _now;
  Map<String, _Checkpoint> _marks = {};

  Milestone at(String id) => _marks[id]?.mark ?? Milestone.newLesson;
  int level(String id) => _marks[id]?.review?.level ?? 0;

  /// UTC, or null until a review passes and again after a lapse.
  DateTime? nextReview(String id) => _marks[id]?.review?.next;

  bool due(String id) {
    if (at(id).index < Milestone.rebuilt.index) return false;
    final next = nextReview(id);
    return next == null || !next.isAfter(_now());
  }

  Future<void> record(String id, Milestone passed) => _edit(id, (previous) {
    if (passed.index > previous.mark.index + 1) {
      throw StateError('Finish the earlier exercise first.');
    }
    if (passed == Milestone.mastered) {
      final now = _now().toUtc();
      final review = previous.review;
      // Practicing early is allowed but does not postpone the real review.
      if (review != null && review.next.isAfter(now)) return previous;
      final level = ((review?.level ?? 0) + 1).clamp(1, _days.length);
      final next = now.add(Duration(days: _days[level - 1]));
      return (mark: passed, review: (level: level, next: next));
    }
    if (passed.index <= previous.mark.index) return previous;
    return (mark: passed, review: null);
  });

  /// A miss cancels the interval, never the earned checkpoint.
  Future<void> miss(String id) =>
      _edit(id, (previous) => (mark: previous.mark, review: null));

  Future<Map<String, _Checkpoint>> _read() async {
    if (!await file.exists()) return {};
    final data = jsonDecode(await file.readAsString());
    const invalid = FormatException('Unrecognized lesson progress format.');
    if (data is! Map<String, dynamic> ||
        data['version'] is! int ||
        data['lessons'] is! Map<String, dynamic>) {
      throw invalid;
    }
    final version = data['version'];
    if (version == 1) {
      if (data.length != 2) throw invalid;
    } else if (version != 2 ||
        data.length != 3 ||
        data['reviews'] is! Map<String, dynamic>) {
      throw invalid;
    }

    final latest = <String, _Checkpoint>{};
    for (final entry in (data['lessons'] as Map<String, dynamic>).entries) {
      final mark = Milestone.values
          .where((m) => m.name == entry.value)
          .firstOrNull;
      if (entry.key.isEmpty || mark == null) throw invalid;
      latest[entry.key] = (mark: mark, review: null);
    }
    // Old mastered lessons keep their completion and are ready for recall.
    if (version == 1) return latest;
    for (final entry in (data['reviews'] as Map<String, dynamic>).entries) {
      final value = entry.value;
      if (latest[entry.key]?.mark != Milestone.mastered ||
          value is! Map<String, dynamic> ||
          value.length != 2) {
        throw invalid;
      }
      final level = value['level'], stamp = value['nextReview'];
      if (level is! int ||
          level < 1 ||
          level > _days.length ||
          stamp is! String) {
        throw invalid;
      }
      final next = DateTime.tryParse(stamp);
      if (next == null || !next.isUtc || next.toIso8601String() != stamp) {
        throw invalid;
      }
      latest[entry.key] = (
        mark: Milestone.mastered,
        review: (level: level, next: next),
      );
    }
    return latest;
  }

  // POSIX locks are process-wide. Also serialize instances in this isolate
  // so two saves cannot replace the same temporary file or lose an update.
  static final _pending = <String, Future<void>>{};
  Future<void> _queue(Future<void> Function() action) {
    final path = file.absolute.uri.normalizePath().toFilePath();
    final work = (_pending[path] ?? Future<void>.value()).then((_) => action());
    late final Future<void> tail;
    tail = work.catchError((Object _) {}).whenComplete(() {
      if (identical(_pending[path], tail)) _pending.remove(path);
    });
    _pending[path] = tail;
    return work;
  }

  Future<void> load() => _queue(() async {
    _marks = await _read();
  });

  Future<void> _edit(
    String id,
    _Checkpoint Function(_Checkpoint) change,
  ) => _queue(() async {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    await file.parent.create(recursive: true);
    final lock = await File('${file.path}.lock').open(mode: FileMode.append);
    try {
      await lock.lock(FileLock.blockingExclusive);
      final latest = await _read();
      final previous = latest[id] ?? (mark: Milestone.newLesson, review: null);
      final updated = change(previous);
      if (previous != updated) {
        latest[id] = updated;
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsString(
          jsonEncode({
            'version': 2,
            'lessons': latest.map((id, item) => MapEntry(id, item.mark.name)),
            'reviews': {
              for (final entry in latest.entries)
                if (entry.value.review case final review?)
                  entry.key: {
                    'level': review.level,
                    'nextReview': review.next.toIso8601String(),
                  },
            },
          }),
          flush: true,
        );
        await tmp.rename(file.path);
      }
      _marks = latest;
    } finally {
      await lock.close();
    }
  });
}
