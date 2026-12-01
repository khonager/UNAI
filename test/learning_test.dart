import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:unai/core/course.dart';
import 'package:unai/core/library.dart';
import 'package:unai/core/local_import.dart';
import 'package:unai/core/public_import.dart';
import 'package:unai/core/sources.dart';

void main() {
  test('sample links record the actual relative import and its target', () {
    final c = Course.fromJson(voxelWorkshop().toJson());
    expect(c.links.map((l) => l.to), [
      'lib/crafting.dart',
      'lib/inventory.dart',
    ]);
    expect(c.links.first.from, 'lib/workshop.dart');
    expect(c.links.first.line, 1);
  });

  test('overlapping lesson completions are both retained on disk', () async {
    final dir = await Directory.systemTemp.createTemp('unai-progress-');
    addTearDown(() => dir.delete(recursive: true));
    final library = Library(File('${dir.path}/progress.json'));
    final c = await library.add(voxelWorkshop());
    await Future.wait([library.complete(c, 0), library.complete(c, 1)]);
    await library.read();
    expect(library.courses.single.completed, {0, 1});
  });

  test(
    'arithmetic is checked by behavior with named inputs and precedence',
    () {
      final lab = voxelWorkshop().lessons.first.lab!;
      expect(lab.check('logs + logs + logs + logs'), isNull);
      expect(lab.check('logs * 3'), contains('expected'));
      expect(lab.check('(logs + logs) * 2 + 1', bonus: 1), isNull);
      expect(lab.check('other + 4'), isNotNull);
      expect(lab.check('run()'), isNotNull);
      expect(lab.check('logs * 4 trailing'), isNotNull);
      expect(lab.check('logs * (4'), isNotNull);
    },
  );
  test('a declaration gets an exact reference and a recall task', () {
    final l = Lesson.fromSource(
      const SourceFile('src/cache.py', '# helper\nclass Cache:\n    pass\n'),
    )!;
    expect(l.formula, isNull);
    expect(l.lineNumber, 2);
    expect(l.maskedLine, 'class ____:');
    expect(l.sourceLine, 'class Cache:');
  });
  test(
    'ZIP and local folder accept source and omit dependencies and links',
    () async {
      final archive = Archive();
      for (final path in [
        'src/run.py',
        'vendor/fake.py',
        '../outside.py',
        '.git/secret.py',
      ]) {
        archive.add(ArchiveFile.string(path, 'def run():\n    pass'));
      }
      final zipped = importZip(
        'example.zip',
        Uint8List.fromList(ZipEncoder().encode(archive)),
      );
      expect(zipped.lessons.single.path, 'src/run.py');
      expect(
        () => importZip('bad.zip', Uint8List.fromList([1, 2])),
        throwsFormatException,
      );
      final temp = await Directory.systemTemp.createTemp('unai-test-');
      addTearDown(() => temp.delete(recursive: true));
      await File('${temp.path}/main.dart')
          .writeAsString('int twice(int x) => x * 2;');
      final deps = await Directory('${temp.path}/node_modules').create();
      await File('${deps.path}/main.ts').writeAsString('const hidden = 1;');
      if (!Platform.isWindows) {
        await Link('${temp.path}/link.dart').create('${temp.path}/main.dart');
      }
      final local = await importFolder(temp.path);
      expect(local.lessons.single.path, 'main.dart');
      expect(local.lessons.single.lab!.check('x+x'), isNull);
    },
  );
  test(
    'saved course reopens offline and identical imports retain progress',
    () async {
      final temp = await Directory.systemTemp.createTemp('unai-test-');
      addTearDown(() => temp.delete(recursive: true));
      final file = File('${temp.path}/library.json');
      final lib = Library(file);
      final c = await lib.add(voxelWorkshop());
      await lib.complete(c, 0);
      final reopened = Library(file);
      await reopened.read();
      final same = await reopened.add(voxelWorkshop());
      expect(reopened.courses.length, 1);
      expect(same.completed, {0});
      expect(same.lessons.first.lab!.check('4 * logs'), isNull);
      await reopened.remove(same);
      await lib.read();
      expect(lib.courses, isEmpty);
    },
  );
  for (final host in ['github.com', 'codeberg.org', 'gitlab.com']) {
    test('samples source and retrieves the immutable blob on $host', () async {
      final group = host == 'gitlab.com' ? 'team/subteam' : 'team';
      final repo = RepoAddress.parse('https://$host/$group/project.git/');
      final calls = <Uri>[];
      final client = MockClient((request) async {
        final u = request.url;
        calls.add(u);
        const source = 'int twice(int value) => value * 2;';
        if (u.path.endsWith('/HEAD') && repo.gitlab) {
          return http.Response('{"id":"revision"}', 200);
        }
        if (u.path.endsWith('/tree')) {
          expect(u.queryParameters['ref'], 'revision');
          expect(u.pathSegments, contains('team/subteam/project'));
          return http.Response(
            '[{"type":"blob","path":"main.dart","mode":"100644","id":"hash"}]',
            200,
          );
        }
        if (u.path.contains('/trees/')) {
          return http.Response(
            '{"tree":[{"type":"blob","path":"main.dart","mode":"100644","sha":"hash"}]}',
            200,
          );
        }
        expect(u.path, contains('/blobs/hash'));
        if (repo.gitlab) return http.Response(source, 200);
        return http.Response(
          jsonEncode({
            'encoding': 'base64',
            'content': base64Encode(utf8.encode(source)),
          }),
          200,
        );
      });
      final course = await PublicImporter(client).load(repo);
      expect(course.lessons.single.lab!.check('value+value'), isNull);
      expect(course.origin, 'https://$host/$group/project');
      expect(calls.length, repo.gitlab ? 3 : 2);
    });
  }
  test('invalid repository and rate limit produce actionable errors', () async {
    expect(
      () => RepoAddress.parse('https://example.com/team/project'),
      throwsFormatException,
    );
    expect(
      () => RepoAddress.parse('https://github.com/team/project/blob/main/x'),
      throwsFormatException,
    );
    final client = MockClient((_) async => http.Response('', 429));
    await expectLater(
      PublicImporter(client).load(RepoAddress.parse('github.com/team/project')),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'help',
          contains('ZIP'),
        ),
      ),
    );
  });
}
