import 'package:path/path.dart' as p;

import 'sources.dart';

/// A relative module reference whose target is present in the course sample.
class SourceLink {
  const SourceLink(this.from, this.line, this.statement, this.to);
  final String from, statement, to;
  final int line;

  Map<String, dynamic> toJson() => {
    'from': from,
    'line': line,
    'statement': statement,
    'to': to,
  };
  factory SourceLink.fromJson(Map<String, dynamic> j) =>
      SourceLink(j['from'], j['line'], j['statement'], j['to']);

  static List<SourceLink> find(List<SourceFile> files, Set<String> included) {
    final results = <SourceLink>[];
    final dartImport = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''');
    final jsImport = RegExp(
      r'''^\s*(?:import|export)\s+(?:(?:[^'";]+)\s+from\s*)?['"](\.[^'"]+)['"]''',
    );
    for (final file in files.where((f) => included.contains(f.path))) {
      final lang = languageOf(file.path);
      if (!{'JavaScript', 'TypeScript', 'Dart'}.contains(lang)) continue;
      final pattern = lang == 'Dart' ? dartImport : jsImport;
      for (final (i, line) in file.text.split('\n').indexed) {
        if (line.length > 220) continue;
        final spec = pattern.firstMatch(line)?[1];
        if (spec == null || spec.contains(':') || spec.startsWith('/')) {
          continue;
        }
        final relative = p.posix.normalize(
          p.posix.join(p.posix.dirname(file.path), spec),
        );
        final destinations = included.contains(relative)
            ? [relative]
            : [
                if (lang != 'Dart' && p.posix.extension(relative).isEmpty)
                  for (final ext in ['js', 'jsx', 'ts', 'tsx', 'mjs'])
                    for (final path in [
                      '$relative.$ext',
                      '$relative/index.$ext',
                    ])
                      if (included.contains(path)) path,
              ];
        if (destinations.length != 1 || destinations.single == file.path) {
          continue;
        }
        results.add(
          SourceLink(file.path, i + 1, line.trim(), destinations.single),
        );
        if (results.length == 3) return results;
      }
    }
    return results;
  }
}
