import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/reading_links.dart';
import 'package:unai/core/source_links.dart';
import 'package:unai/core/sources.dart';

Course _withLinks(Course course, List<SourceLink> links) =>
    Course(course.id, course.title, course.origin, course.lessons, null, links);

void main() {
  test('saved imports outside the excerpt still identify sampled files', () {
    final sample = Course.build('Demo', 'Local folder', const [
      SourceFile(
        'lib/main.dart',
        "import 'a.dart';\nexport 'b.dart';\n\n\n\n\nint twice(int x) => x * 2;",
      ),
      SourceFile('lib/a.dart', 'class A {}'),
      SourceFile('lib/b.dart', 'class B {}'),
    ]);
    final stored = Course.fromJson(sample.toJson());
    expect(stored.lessons.first.firstLine, greaterThan(2));
    final links = traceableLinks(stored);
    expect(links.map((link) => (link.line, link.to)), [
      (1, 'lib/a.dart'),
      (2, 'lib/b.dart'),
    ]);
    expect(links.first, same(stored.links.first));
    expect(traceableLinks(_withLinks(stored, [])), isEmpty);
  });

  test('keeps only uniquely resolved relative imports', () {
    final sample = Course.build('Demo', 'Local ZIP', const [
      SourceFile('src/main.ts', "import './parts';\nimport './config';"),
      SourceFile('src/parts/index.ts', 'export const count = 2;'),
      SourceFile('src/config.js', 'export const size = 5;'),
      SourceFile('src/config.ts', 'export const size = 6;'),
    ]);
    expect(traceableLinks(sample).single.to, 'src/parts/index.ts');
  });

  test('repeated origin or destination paths cannot become questions', () {
    const source = SourceFile('main.dart', "import 'a.dart';");
    const target = SourceFile('a.dart', 'class A {}');
    for (final duplicate in [source, target]) {
      final sample = Course.build('Demo', 'Local ZIP', [
        source,
        target,
        duplicate,
      ]);
      expect(sample.links, isNotEmpty);
      expect(traceableLinks(sample), isEmpty);
    }
  });

  test('ignores absent endpoints, self references and unsupported claims', () {
    final sample = Course.build('Demo', 'Local folder', const [
      SourceFile('main.dart', 'void main() { run(); }'),
      SourceFile('a.dart', 'void run() {}'),
    ]);
    expect(traceableLinks(sample), isEmpty);
    final stale = _withLinks(sample, const [
      SourceLink('main.dart', 1, "import 'a.dart';", 'a.dart'),
      SourceLink('gone.dart', 1, "import 'a.dart';", 'a.dart'),
      SourceLink('main.dart', 2, "import 'gone.dart';", 'gone.dart'),
      SourceLink('main.dart', 3, "import 'main.dart';", 'main.dart'),
      SourceLink('main.dart', 4, 'run();', 'a.dart'),
      SourceLink('main.dart', 5, "import 'other.dart';", 'a.dart'),
      SourceLink('main.dart', 0, "import 'a.dart';", 'a.dart'),
    ]);
    expect(traceableLinks(stale), isEmpty);
  });

  test('deduplicates in map order and checks conflicts before the cap', () {
    final sample = Course.build('Demo', 'Local ZIP', const [
      SourceFile(
        'main.dart',
        "import 'b.dart';\nimport 'a.dart';\nexport 'a.dart';\n"
            "import 'd.dart';\nimport 'c.dart';",
      ),
      SourceFile('a.dart', 'class A {}'),
      SourceFile('b.dart', 'class B {}'),
      SourceFile('c.dart', 'class C {}'),
      SourceFile('d.dart', 'class D {}'),
    ]);
    final saved = [
      ...sample.links,
      sample.links.first,
      const SourceLink('main.dart', 4, "import 'd.dart';", 'd.dart'),
      const SourceLink('main.dart', 5, "import 'c.dart';", 'c.dart'),
    ];
    final course = _withLinks(sample, saved);
    expect(traceableLinks(course).map((link) => link.line), [1, 2, 4]);
    final conflict = _withLinks(course, [
      ...saved,
      const SourceLink('main.dart', 1, "import 'c.dart';", 'c.dart'),
    ]);
    expect(traceableLinks(conflict).map((link) => link.line), [2, 4, 5]);
    expect(traceableLinks(course).map((link) => link.line), [1, 2, 4]);
    expect(course.links, hasLength(6));
  });
}
