import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import 'arithmetic.dart';
import 'sources.dart';
import 'source_links.dart';

class Lesson {
  const Lesson(
    this.path,
    this.firstLine,
    this.lines,
    this.focus,
    this.token,
    this.formula,
  );
  final String path, token;
  final int firstLine, focus;
  final List<String> lines;
  final String? formula;
  int get lineNumber => firstLine + focus;
  String get sourceLine => lines[focus];
  String get language => languageOf(path)!;
  FormulaLab? get lab => formula == null
      ? null
      : FormulaLab(formula!, IntExpression.parse(formula!)!);
  String get excerpt =>
      lines.indexed.map((e) => '${firstLine + e.$1}  ${e.$2}').join('\n');
  String get maskedLine =>
      sourceLine.replaceFirst(RegExp('\\b${RegExp.escape(token)}\\b'), '____');

  Map<String, dynamic> toJson() => {
    'path': path,
    'first': firstLine,
    'lines': lines,
    'focus': focus,
    'token': token,
    'formula': formula,
  };
  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
    j['path'],
    j['first'],
    List<String>.from(j['lines']),
    j['focus'],
    j['token'],
    j['formula'],
  );

  static Lesson? fromSource(SourceFile file) {
    final lines = file.text.split('\n');
    int? fallback, declaration;
    String? name, formula;
    final declarationPattern = RegExp(
      r'\b(?:class|def|function|func|fn|struct|interface|enum|const|let|var|typedef)\s+([A-Za-z_]\w*)',
    );
    final term = RegExp(r'[A-Za-z_][A-Za-z_0-9]*');
    final returned = RegExp(r'(?:^\s*return\s+|=>\s*)([^;{}]+?)\s*;?\s*$');
    var focus = -1;
    for (var i = 0; i < lines.length; i++) {
      final s = lines[i].trim();
      if (s.length > 200 ||
          s.length < 3 ||
          ['//', '/*', '*', '#', '--', '<!--'].any(s.startsWith)) {
        continue;
      }
      if (term.hasMatch(s)) fallback ??= i;
      final decl = declarationPattern.firstMatch(s);
      if (declaration == null && decl != null) {
        declaration = i;
        name = decl[1];
      }
      final expr = returned.firstMatch(s)?[1]?.trim();
      if (expr == null || !RegExp(r'[+*\-]').hasMatch(expr)) continue;
      final parsed = IntExpression.parse(expr);
      if (parsed == null || parsed.names.isEmpty || parsed.names.length > 2) {
        continue;
      }
      focus = i;
      formula = expr;
      name = parsed.names.first;
      break;
    }
    if (focus < 0) focus = declaration ?? fallback ?? -1;
    if (focus < 0) return null;
    name ??= term.firstMatch(lines[focus])![0]!;
    final start = math.max(0, focus - 3);
    final end = math.min(lines.length, focus + 4);
    final snippet = lines
        .sublist(start, end)
        .map((s) => s.length > 240 ? '${s.substring(0, 240)}…' : s)
        .toList();
    // The full focus line is always retained for the recall check.
    return Lesson(file.path, start + 1, snippet, focus - start, name, formula);
  }
}

class Course {
  Course(
    this.id,
    this.title,
    this.origin,
    this.lessons, [
    Set<int>? completed,
    this.links = const [],
  ]) : completed = completed ?? {};
  final String id, title, origin;
  final List<Lesson> lessons;
  final Set<int> completed;
  final List<SourceLink> links;

  factory Course.build(
    String title,
    String origin,
    Iterable<SourceFile> files,
  ) {
    final sorted = files.toList()..sort((a, b) => comparePaths(a.path, b.path));
    final lessons = sorted
        .map(Lesson.fromSource)
        .nonNulls
        .take(fileLimit)
        .toList();
    if (lessons.isEmpty) {
      throw const FormatException(
        'No readable source lessons were found in this import. Try a smaller project folder or ZIP containing source files.',
      );
    }
    final links = SourceLink.find(sorted, lessons.map((l) => l.path).toSet());
    final key = sha256
        .convert(
          utf8.encode(
            jsonEncode([
              origin,
              title,
              lessons.map((l) => l.toJson()).toList(),
              if (links.isNotEmpty) links.map((l) => l.toJson()).toList(),
            ]),
          ),
        )
        .toString();
    return Course(key, title, origin, lessons, null, links);
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'origin': origin,
    'lessons': lessons.map((l) => l.toJson()).toList(),
    'completed': completed.toList(),
    'links': links.map((l) => l.toJson()).toList(),
  };
  factory Course.fromJson(Map<String, dynamic> j) => Course(
    j['id'],
    j['title'],
    j['origin'],
    (j['lessons'] as List).map((l) => Lesson.fromJson(l)).toList(),
    Set<int>.from(j['completed']),
    ((j['links'] ?? []) as List).map((l) => SourceLink.fromJson(l)).toList(),
  );
}

Course voxelWorkshop() =>
    Course.build('Voxel workshop', 'Built-in practice project', const [
      SourceFile(
        'lib/crafting.dart',
        '// The sawmill cuts four planks from each log.\nint craftPlanks(int logs) {\n  return logs * 4;\n}',
      ),
      SourceFile(
        'lib/inventory.dart',
        '// Add the blocks picked up on this turn.\nint storeBlocks(int stored, int pickedUp) {\n  return stored + pickedUp;\n}',
      ),
      SourceFile(
        'lib/workshop.dart',
        "import 'crafting.dart';\nimport 'inventory.dart';\n\nint collectPlanks(int stored, int logs) {\n  return storeBlocks(stored, craftPlanks(logs));\n}",
      ),
    ]);
