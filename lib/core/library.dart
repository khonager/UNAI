import 'dart:convert';
import 'dart:io';

import 'course.dart';

class Library {
  Library(this.file);
  final File file;
  List<Course> courses = [];
  Future<void> _pending = Future.value();

  Future<List<Course>> _readFile() async {
    if (!await file.exists()) return [];
    final json = jsonDecode(await file.readAsString());
    if (json['version'] != 1) {
      throw const FormatException(
        'This library requires a different version of UNAI.',
      );
    }
    return (json['courses'] as List).map((c) => Course.fromJson(c)).toList();
  }

  Future<void> read() async => courses = await _readFile();

  Future<T> _edit<T>(T Function(List<Course>) change) {
    final work = _pending.then((_) async {
      await file.parent.create(recursive: true);
      // A second desktop instance may have finished a different lesson.
      final lock = await File('${file.path}.lock').open(mode: FileMode.append);
      try {
        await lock.lock(FileLock.blockingExclusive);
        final latest = await _readFile();
        final result = change(latest);
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsString(
          jsonEncode({
            'version': 1,
            'courses': latest.map((c) => c.toJson()).toList(),
          }),
          flush: true,
        );
        await tmp.rename(file.path);
        courses = latest;
        return result;
      } finally {
        await lock.close();
      }
    });
    _pending = work.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return work;
  }

  Future<Course> add(Course course) => _edit((latest) {
    for (final existing in latest) {
      if (existing.id == course.id) return existing;
    }
    latest.insert(0, course);
    return course;
  });

  Future<void> complete(Course course, int index) async {
    final completed = await _edit((latest) {
      final current = latest.firstWhere((c) => c.id == course.id);
      current.completed.add(index);
      return current.completed;
    });
    course.completed.addAll(completed);
  }

  Future<void> remove(Course course) =>
      _edit((latest) => latest.removeWhere((c) => c.id == course.id));
}
