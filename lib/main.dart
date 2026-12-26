import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'core/course.dart';
import 'core/dart_progress.dart';
import 'core/library.dart';
import 'core/local_import.dart';
import 'core/public_import.dart';
import 'dart_path.dart';
import 'reading_practice.dart';
import 'study.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UnaiApp());
}

class UnaiApp extends StatelessWidget {
  const UnaiApp({super.key, this.library, this.progress});
  final Library? library;
  final DartProgress? progress;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UNAI',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: _Home(library: library, progress: progress),
  );
}

ThemeData _theme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xff00786c),
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xff70e5ce) : const Color(0xff006b60),
        surface: dark ? const Color(0xff101c22) : const Color(0xfff5f8f8),
        surfaceContainerLowest: dark ? const Color(0xff19292f) : Colors.white,
        onSurface: dark ? const Color(0xffedf5f5) : const Color(0xff142e38),
        outlineVariant: dark
            ? const Color(0xff43575d)
            : const Color(0xffd5e0e1),
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const size = Size(48, 48);
  return ThemeData(
    colorScheme: colors,
    visualDensity: VisualDensity.standard,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: size, shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: size, shape: shape),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: size, shape: shape),
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home({this.library, this.progress});
  final Library? library;
  final DartProgress? progress;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  bool projects = false;

  Future<DartProgress> _load() async {
    final store =
        widget.progress ??
        DartProgress(
          File(
            p.join(
              (widget.library?.file.parent ??
                      await getApplicationSupportDirectory())
                  .path,
              'dart-progress-v1.json',
            ),
          ),
        );
    await store.load();
    return store;
  }

  late Future<DartProgress> progress = _load();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget tab(bool library, String label, IconData icon) => Semantics(
      selected: projects == library,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          foregroundColor: projects == library
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurfaceVariant,
          backgroundColor: projects == library
              ? theme.colorScheme.primaryContainer
              : null,
        ),
        onPressed: () => setState(() => projects = library),
        icon: Icon(icon, size: 20),
        label: Text(label),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: theme.colorScheme.surfaceContainerLowest,
              alignment: Alignment.center,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 6,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.terminal_rounded,
                            size: 30,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'UNAI',
                            style: theme.textTheme.titleLarge!.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 4,
                        children: [
                          tab(false, 'Learn', Icons.layers_outlined),
                          tab(true, 'Projects', Icons.folder_outlined),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: projects
                  ? LibraryScreen(initial: widget.library)
                  : FutureBuilder(
                      future: progress,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                children: [
                                  const Text(
                                    'Could not open Dart progress. Your saved files are unchanged.',
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => progress = _load()),
                                    child: const Text('Try again'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        return DartPath(
                          progress: snapshot.requireData,
                          onProjects: () => setState(() => projects = true),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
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

  Future<Course?> _saveProject(Future<Course?> Function() pick) async {
    final course = await pick();
    if (course == null || !mounted) return null;
    return library!.add(course);
  }

  Future<void> _readCode() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ReadingShelf(
          library: library!,
          pickZip: () => _saveProject(_zip),
          pickFolder: _canPickFolder ? () => _saveProject(_folder) : null,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  bool get _canPickFolder =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<void> _import(Future<Course?> Function() getCourse) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final saved = await _saveProject(getCourse);
      if (saved != null && mounted) {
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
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
                      FilledButton.icon(
                        onPressed: busy ? null : _readCode,
                        icon: const Icon(Icons.account_tree_outlined),
                        label: const Text('Read unfamiliar code'),
                      ),
                      const SizedBox(height: 20),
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
                          if (_canPickFolder)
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
