import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

import 'course.dart';
import 'sources.dart';

const zipByteLimit = 32 * 1024 * 1024;
const _listingLimit = 20000;

Course importZip(String name, Uint8List bytes) {
  if (bytes.length > zipByteLimit) {
    throw const FormatException(
      'Choose a ZIP under 32 MiB, or open a source folder on desktop.',
    );
  }
  final candidates = <ZipFileHeader>[];
  final directory = ZipDirectory();
  var entries = 0;
  try {
    for (final header in directory.headers(
      InputMemoryStream(bytes),
      verify: true,
    )) {
      if (++entries > _listingLimit) {
        throw const FormatException(
          'Choose a ZIP with fewer than 20,000 entries.',
        );
      }
      final mode = (header.externalFileAttributes >> 16) & 0xf000;
      if (mode == 0xa000 ||
          header.generalPurposeBitFlag.isOdd ||
          !{0, 8}.contains(header.compressionMethod)) {
        continue;
      }
      if (isSource(header.filename) &&
          header.uncompressedSize > 0 &&
          header.uncompressedSize <= sourceByteLimit) {
        candidates.add(header);
      }
    }
    if (directory.filePosition < 0) {
      throw const FormatException('Choose a valid ZIP file.');
    }
    candidates.sort((a, b) => comparePaths(a.filename, b.filename));
    final files = <SourceFile>[];
    for (final h in candidates) {
      final zipped = h.file!;
      zipped.verify = true;
      final text = readSource(zipped.getStream().toUint8List());
      if (text == null) continue;
      final file = SourceFile(h.filename, text);
      if (Lesson.fromSource(file) != null) files.add(file);
      if (files.length >= fileLimit) break;
    }
    return Course.build(p.basenameWithoutExtension(name), 'Local ZIP', files);
  } on ArchiveException {
    throw const FormatException(
      'This ZIP could not be read. Export an unencrypted ZIP of the source and try again.',
    );
  }
}

Future<Course> importFolder(String path) async {
  final root = Directory(path);
  final folders = [root];
  final candidates = <({String path, File file})>[];
  var entries = 0;
  while (folders.isNotEmpty && entries < _listingLimit) {
    final folder = folders.removeLast();
    await for (final e in folder.list(followLinks: false)) {
      if (++entries > _listingLimit) break;
      final name = p.basename(e.path);
      if (e is Directory && !skipDirectory(name)) folders.add(e);
      if (e is File) {
        final relative = p.split(p.relative(e.path, from: root.path)).join('/');
        if (isSource(relative)) candidates.add((path: relative, file: e));
      }
    }
    // Visit application and library directories before examples on a bounded scan.
    folders.sort((a, b) => comparePaths('${b.path}/_', '${a.path}/_'));
  }
  candidates.sort((a, b) => comparePaths(a.path, b.path));
  final files = <SourceFile>[];
  for (final item in candidates) {
    if (await item.file.length() > sourceByteLimit) continue;
    final reader = await item.file.open();
    try {
      final source = readSource(await reader.read(sourceByteLimit + 1));
      if (source != null) {
        final file = SourceFile(item.path, source);
        if (Lesson.fromSource(file) != null) files.add(file);
      }
    } finally {
      await reader.close();
    }
    if (files.length >= fileLimit) break;
  }
  return Course.build(p.basename(root.absolute.path), 'Local folder', files);
}
