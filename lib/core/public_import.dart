import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'course.dart';
import 'sources.dart';

class RepoAddress {
  const RepoAddress(this.host, this.parts);
  final String host;
  final List<String> parts;
  String get name => parts.join('/');
  String get url => 'https://$host/$name';
  bool get gitlab => host == 'gitlab.com';
  factory RepoAddress.parse(String text) {
    final raw = text.trim();
    final uri = Uri.tryParse(raw.contains('://') ? raw : 'https://$raw');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !{'github.com', 'codeberg.org', 'gitlab.com'}.contains(uri.host)) {
      throw const FormatException(
        'Paste the HTTPS project URL from GitHub, Codeberg, or GitLab.com.',
      );
    }
    final parts = uri.pathSegments.toList();
    if (parts.isNotEmpty && parts.last.isEmpty) parts.removeLast();
    if (parts.length < 2 || (uri.host != 'gitlab.com' && parts.length != 2)) {
      throw const FormatException(
        'Use the repository home URL, such as github.com/owner/project.',
      );
    }
    parts[parts.length - 1] = parts.last.replaceFirst(RegExp(r'\.git$'), '');
    if (parts.any(
      (p) => !RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_.-]*$').hasMatch(p),
    )) {
      throw const FormatException(
        'Use the project home URL, without a file or branch path.',
      );
    }
    return RepoAddress(uri.host, parts);
  }
  Uri api(List<String> tail, [Map<String, String>? query]) {
    final base = switch (host) {
      'github.com' => ['repos', ...parts],
      'codeberg.org' => ['api', 'v1', 'repos', ...parts],
      _ => ['api', 'v4', 'projects', name],
    };
    return Uri(
      scheme: 'https',
      host: host == 'github.com' ? 'api.github.com' : host,
      pathSegments: [...base, ...tail],
      queryParameters: query,
    );
  }
}

class _FileTooLarge implements Exception {}

class PublicImporter {
  PublicImporter(this.client);
  final http.Client client;

  Future<Uint8List> _get(Uri url, int limit) async {
    final response = await client
        .send(
          http.Request('GET', url)..headers['User-Agent'] = 'UNAI-learning/0.1',
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200 || (response.contentLength ?? 0) > limit) {
      await response.stream.listen((_) {}).cancel();
      if (response.statusCode == 200) throw _FileTooLarge();
      if (response.statusCode == 403 || response.statusCode == 429) {
        throw const FormatException(
          'The host limited public access. Try again later or import a local ZIP.',
        );
      }
      if (response.statusCode == 404) {
        throw const FormatException(
          'Repository or revision unavailable. For a private project, use a folder or ZIP.',
        );
      }
      throw FormatException(
        'The repository host returned HTTP ${response.statusCode}.',
      );
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 20),
    )) {
      if (bytes.length + chunk.length > limit) throw _FileTooLarge();
      bytes.add(chunk);
    }
    return bytes.takeBytes();
  }

  Future<dynamic> _json(Uri url) async =>
      jsonDecode(utf8.decode(await _get(url, 4 * 1024 * 1024)));

  Future<Course> load(RepoAddress repo) async {
    final pending = <({String path, String id})>[(path: '', id: 'HEAD')];
    final files = <({String path, String id})>[];
    final revision = repo.gitlab
        ? (await _json(repo.api(['repository', 'commits', 'HEAD'])))['id']
              as String
        : '';
    // Sample a few high-priority directories, even for very large projects.
    for (var n = 0; n < 18 && pending.isNotEmpty; n++) {
      final dir = pending.removeAt(0);
      if (repo.gitlab) {
        for (var page = 1; page <= 3; page++) {
          final rows = (await _json(
            repo.api(
              ['repository', 'tree'],
              {
                'ref': revision,
                'path': dir.path,
                'per_page': '100',
                'page': '$page',
              },
            ),
          )) as List;
          for (final row in rows) {
            _collect(row, row['path'], row['id'], pending, files);
          }
          if (rows.length < 100) break;
        }
      } else {
        final data = await _json(repo.api(['git', 'trees', dir.id]));
        for (final row in data['tree']) {
          final path = [
            if (dir.path.isNotEmpty) dir.path,
            row['path'],
          ].join('/');
          _collect(row, path, row['sha'], pending, files);
        }
      }
      if (files.length >= 2 * fileLimit && n >= 1) break;
      pending.sort((a, b) => comparePaths('${a.path}/_', '${b.path}/_'));
    }
    files.sort((a, b) => comparePaths(a.path, b.path));
    final sources = <SourceFile>[];
    for (final f in files.take(fileLimit * 4)) {
      try {
        late List<int> bytes;
        if (repo.gitlab) {
          bytes = await _get(
            repo.api(['repository', 'blobs', f.id, 'raw']),
            sourceByteLimit,
          );
        } else {
          final json = jsonDecode(
            utf8.decode(
              await _get(repo.api(['git', 'blobs', f.id]), sourceByteLimit * 2),
            ),
          );
          if (json['encoding'] != 'base64') continue;
          bytes = base64Decode(
            (json['content'] as String).replaceAll(RegExp(r'\s'), ''),
          );
        }
        final source = readSource(bytes);
        if (source != null) {
          final file = SourceFile(f.path, source);
          if (Lesson.fromSource(file) != null) sources.add(file);
        }
      } on _FileTooLarge {
        continue;
      }
      if (sources.length == fileLimit) break;
    }
    return Course.build(repo.name, repo.url, sources);
  }

  void _collect(
    dynamic row,
    String path,
    String id,
    List<({String path, String id})> dirs,
    List<({String path, String id})> files,
  ) {
    if (row['type'] == 'tree' && !skipDirectory(path.split('/').last)) {
      dirs.add((path: path, id: id));
    } else if (row['type'] == 'blob' &&
        row['mode'] != '120000' &&
        isSource(path) &&
        (row['size'] ?? 0) <= sourceByteLimit) {
      files.add((path: path, id: id));
    }
  }
}

Future<Course> importPublic(String url) async {
  final repo = RepoAddress.parse(url);
  final client = http.Client();
  try {
    return await PublicImporter(client)
        .load(repo)
        .timeout(const Duration(minutes: 2));
  } on _FileTooLarge {
    throw const FormatException(
      'The project listing is too large to sample. Import a source folder or ZIP instead.',
    );
  } finally {
    client.close();
  }
}
