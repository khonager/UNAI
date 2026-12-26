import 'dart:convert';
import 'dart:io';

enum Milestone { newLesson, practiced, rebuilt, mastered }

/// Authored lessons have their own progress. Opening this path never edits
/// the user's existing project library or records text typed in the editor.
class DartProgress {
  DartProgress(this.file);
  final File file;
  Map<String, Milestone> _marks = {};
  Future<void> _pending = Future.value();

  Milestone at(String id) => _marks[id] ?? Milestone.newLesson;

  Future<Map<String, Milestone>> _read() async {
    if (!await file.exists()) return {};
    final data = jsonDecode(await file.readAsString());
    if (data is! Map || data['version'] != 1 || data['lessons'] is! Map) {
      throw const FormatException('Unrecognized lesson progress format.');
    }
    return {
      for (final entry in (data['lessons'] as Map).entries)
        entry.key as String: Milestone.values.byName(entry.value as String),
    };
  }

  Future<void> load() async => _marks = await _read();

  Future<void> record(String id, Milestone passed) {
    final work = _pending.then((_) async {
      await file.parent.create(recursive: true);
      final lock = await File('${file.path}.lock').open(mode: FileMode.append);
      try {
        await lock.lock(FileLock.blockingExclusive);
        final latest = await _read();
        final previous = latest[id] ?? Milestone.newLesson;
        if (passed.index > previous.index + 1) {
          throw StateError('Finish the earlier exercise first.');
        }
        if (previous.index < passed.index) {
          latest[id] = passed;
          final tmp = File('${file.path}.tmp');
          await tmp.writeAsString(
            jsonEncode({
              'version': 1,
              'lessons': latest.map((id, mark) => MapEntry(id, mark.name)),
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
    _pending = work.catchError((Object _) {});
    return work;
  }
}
