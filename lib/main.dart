import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'core/course.dart';
import 'core/library.dart';
import 'core/local_import.dart';
import 'core/public_import.dart';
import 'study.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UnaiApp());
}

class UnaiApp extends StatelessWidget {
  const UnaiApp({super.key, this.library});
  final Library? library;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UNAI',
    debugShowCheckedModeBanner: false,
    home: LibraryScreen(initial: library),
  );
}

String _message(Object e) => switch (e) {
  FormatException() => e.message,
  TimeoutException() =>
    'The repository host took too long to respond. Retry or open a ZIP.',
  FileSystemException() => 'UNAI could not read or write the selected files. Check the folder permissions.',
  _ => 'Could not finish this action. Check the file or network connection and try again.',
};

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.initial});
  final Library? initial;
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final link = TextEditingController();
  Library? library;
  bool busy = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _openLibrary();
  }

  @override
  void dispose() {
    link.dispose();
    super.dispose();
  }

  Future<void> _openLibrary() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final store =
          widget.initial ??
          Library(
            File(
              p.join(
                (await getApplicationSupportDirectory()).path,
                'unai-library-v1.json',
              ),
            ),
          );
      await store.read();
      if (mounted) setState(() => library = store);
    } catch (e) {
      if (mounted) setState(() => error = _message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<Course?> _zip() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'ZIP archives',
          extensions: ['zip'],
          mimeTypes: ['application/zip', 'application/x-zip-compressed'],
          uniformTypeIdentifiers: [
            'public.zip-archive',
            'com.pkware.zip-archive',
          ],
        ),
      ],
    );
    if (file == null) return null;
    if (await file.length() > zipByteLimit) {
      throw const FormatException('Choose a ZIP under 32 MiB.');
    }
    final name = file.name, bytes = await file.readAsBytes();
    return Isolate.run(() => importZip(name, bytes));
  }

  Future<Course?> _folder() async {
    final dir = await getDirectoryPath();
    return dir == null ? null : importFolder(dir);
  }

  Future<void> _import(Future<Course?> Function() getCourse) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final course = await getCourse();
      if (course != null) {
        final saved = await library!.add(course);
        if (!mounted) return;
        // Hold the library's action lock while the course route is active.
        await _showCourse(saved);
      }
    } catch (e) {
      if (mounted) setState(() => error = _message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _showCourse(Course course) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CourseScreen(course: course, library: library!),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _remove(Course course) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove saved course?'),
        content: Text(
          'Remove the saved lessons and progress for ${course.title} from this device?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    try {
      await library!.remove(course);
    } catch (e) {
      if (mounted) setState(() => error = _message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('UNAI')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (busy) const LinearProgressIndicator(),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (library == null && !busy)
                      TextButton(
                        onPressed: _openLibrary,
                        child: const Text('Retry opening library'),
                      ),
                    if (library != null) ...[
                      Text('Your projects', style: textStyle.headlineSmall),
                      const SizedBox(height: 8),
                      const Text(
                        'Open a project to make short lessons from its source files. Your lessons and progress stay on this device.',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (Platform.isWindows ||
                              Platform.isLinux ||
                              Platform.isMacOS)
                            FilledButton.tonal(
                              onPressed: busy ? null : () => _import(_folder),
                              child: const Text('Open folder'),
                            ),
                          OutlinedButton(
                            onPressed: busy ? null : () => _import(_zip),
                            child: const Text('Import ZIP'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: link,
                        enabled: !busy,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Public repository URL',
                          hintText: 'GitHub, Codeberg, or GitLab.com',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) =>
                            _import(() => importPublic(link.text)),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton(
                          onPressed: busy
                              ? null
                              : () => _import(() => importPublic(link.text)),
                          child: const Text('Create lessons'),
                        ),
                      ),
                      const Divider(height: 36),
                      Text('Try a project', style: textStyle.titleLarge),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Voxel workshop'),
                        subtitle: const Text(
                          'Built-in · Learn how logs become planks, even offline.',
                        ),
                        onTap: busy
                            ? null
                            : () => _import(() async => voxelWorkshop()),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Luanti'),
                        subtitle: const Text(
                          'Public repository · Explore source files from a voxel game engine.',
                        ),
                        onTap: busy
                            ? null
                            : () => _import(
                                () => importPublic(
                                  'https://github.com/luanti-org/luanti',
                                ),
                              ),
                      ),
                      if (library!.courses.isNotEmpty) ...[
                        const Divider(height: 28),
                        Text('Saved courses', style: textStyle.titleLarge),
                        for (final c in library!.courses)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(c.title),
                            subtitle: Text(
                              '${c.completed.length} of ${c.lessons.length} lessons complete · ${c.origin}',
                            ),
                            onTap: busy ? null : () => _showCourse(c),
                            trailing: IconButton(
                              tooltip: 'Remove saved course',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: busy ? null : () => _remove(c),
                            ),
                          ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
