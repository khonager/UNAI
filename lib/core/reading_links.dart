import 'course.dart';
import 'source_links.dart';
import 'sources.dart';

/// Pick up to three unambiguous references in saved map order. An import or
/// export establishes a file reference only. It cannot tell us what runs.
List<SourceLink> traceableLinks(Course course) {
  final paths = <String>{};
  final repeated = <String>{};
  for (final lesson in course.lessons) {
    if (!paths.add(lesson.path)) repeated.add(lesson.path);
  }

  // Check all claims before taking the first three. Even a later claim with
  // a missing target makes the original question ambiguous.
  final targets = <(String, int), Set<String>>{};
  for (final link in course.links) {
    (targets[(link.from, link.line)] ??= <String>{}).add(link.to);
  }

  final result = <SourceLink>[];
  final seen = <(String, String)>{};
  for (final link in course.links) {
    if (link.line < 1 ||
        link.from == link.to ||
        !paths.contains(link.from) ||
        !paths.contains(link.to) ||
        repeated.contains(link.from) ||
        repeated.contains(link.to) ||
        targets[(link.from, link.line)]!.length != 1 ||
        link.statement.contains('\n')) {
      continue;
    }

    final origin = course.lessons.firstWhere((item) => item.path == link.from);
    final offset = link.line - origin.firstLine;
    if (offset >= 0 &&
        offset < origin.lines.length &&
        origin.lines[offset].trim() != link.statement.trim()) {
      continue;
    }

    // The saved reference can lie outside the short lesson excerpt. Resolve
    // its original statement against this sample using the importer's rules.
    final evidence = SourceLink.find([
      SourceFile(link.from, link.statement),
    ], paths);
    if (evidence.length != 1 || evidence.single.to != link.to) continue;
    if (!seen.add((link.from, link.to))) continue;
    result.add(link);
    if (result.length == 3) break;
  }
  return result;
}
