import 'dart:convert';

const fileLimit = 8;
const sourceByteLimit = 128 * 1024;

const _languages = {
  'dart': 'Dart',
  'py': 'Python',
  'js': 'JavaScript',
  'mjs': 'JavaScript',
  'jsx': 'JavaScript',
  'ts': 'TypeScript',
  'tsx': 'TypeScript',
  'lua': 'Lua',
  'go': 'Go',
  'rs': 'Rust',
  'cs': 'C#',
  'c': 'C',
  'h': 'C/C++',
  'cc': 'C++',
  'cpp': 'C++',
  'hpp': 'C++',
  'java': 'Java',
  'kt': 'Kotlin',
  'swift': 'Swift',
  'rb': 'Ruby',
  'php': 'PHP',
  'gd': 'GDScript',
  'html': 'HTML',
  'css': 'CSS',
  'vue': 'Vue',
  'svelte': 'Svelte',
  'sh': 'Shell',
  'sql': 'SQL',
  'ex': 'Elixir',
  'zig': 'Zig',
};

String? languageOf(String path) =>
    _languages[path.split('.').last.toLowerCase()];

bool skipDirectory(String name) =>
    name.startsWith('.') ||
    const {
      'node_modules',
      'vendor',
      'third_party',
      'thirdparty',
      'dependencies',
      'build',
      'dist',
      'target',
      'coverage',
      '__pycache__',
      'Pods',
    }.contains(name);

bool isSource(String path) {
  final parts = path.split('/');
  return path.length <= 512 &&
      !path.contains('\\') &&
      parts.every((p) => p.isNotEmpty && !skipDirectory(p)) &&
      !path.endsWith('.min.js') &&
      !path.endsWith('.min.css') &&
      !path.endsWith('.g.dart') &&
      !path.endsWith('.d.ts') &&
      languageOf(path) != null;
}

int _rank(String path) {
  final parts = path.toLowerCase().split('/');
  final file = parts.last.split('.').first;
  final main = const {
    'main',
    'app',
    'index',
    'init',
    'server',
    'program',
  }.contains(file);
  final core = parts.any(const {'src', 'lib', 'app', 'core', 'cmd'}.contains);
  final auxiliary = parts.any(
    const {'test', 'tests', 'example', 'examples', 'docs'}.contains,
  );
  return (auxiliary ? 60 : 0) + (main ? 0 : 20) + (core ? 0 : 8) + parts.length;
}

int comparePaths(String a, String b) {
  final order = _rank(a).compareTo(_rank(b));
  return order == 0 ? a.compareTo(b) : order;
}

String? readSource(List<int> bytes) {
  if (bytes.isEmpty || bytes.length > sourceByteLimit || bytes.contains(0)) {
    return null;
  }
  try {
    final s = utf8.decode(bytes);
    return s.trim().isEmpty ? null : s.replaceAll('\r\n', '\n');
  } on FormatException {
    return null;
  }
}

class SourceFile {
  const SourceFile(this.path, this.text);
  final String path;
  final String text;
}
