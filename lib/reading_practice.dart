import 'package:flutter/services.dart' as services;
import 'package:material_ui/material_ui.dart';

import 'core/course.dart';
import 'core/launcher_repair.dart';
import 'core/library.dart';
import 'core/reading_cases.dart';
import 'core/reading_links.dart';
import 'core/source_links.dart';
import 'study.dart';

part 'launcher_repair.dart';

typedef PickCourse = Future<Course?> Function();

/// Short, replayable sessions. No practice answers or excerpts are saved here.
class ReadingShelf extends StatefulWidget {
  const ReadingShelf({
    super.key,
    required this.library,
    required this.pickZip,
    this.pickFolder,
  });

  final Library library;
  final PickCourse pickZip;
  final PickCourse? pickFolder;

  @override
  State<ReadingShelf> createState() => _ReadingShelfState();
}

class _ReadingShelfState extends State<ReadingShelf> {
  final checked = <String>{};
  String? repairResult;
  bool importing = false;
  String? error;

  Future<void> _pick(PickCourse pick) async {
    if (importing) return;
    setState(() {
      importing = true;
      error = null;
    });
    try {
      final project = await pick();
      if (mounted && project != null) await _open(project);
    } on FormatException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not open that project. Check the file and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  Future<void> _open(Course course, [ReadingCase? example]) async {
    final links = traceableLinks(course);
    // Work with the same saved sample. A file without a reliable edge
    // remains readable in the existing project viewer.
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => example == null && links.isEmpty
            ? CourseScreen(course: course, library: widget.library)
            : _ReadingRound(
                course: course,
                example: example,
                links: links,
                onDone: () {
                  if (mounted && example != null) {
                    setState(() => checked.add(example.id));
                  }
                },
              ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = widget.library.courses.where(
      (course) =>
          course.origin == 'Local folder' || course.origin == 'Local ZIP',
    );
    return _ReadingPage(
      title: 'Read unfamiliar code',
      children: [
        Text('Start with the map', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text(
          'Trace an order, a warning or a rental. Predict the result and decide what to change. Then compare your reasoning with the source.',
        ),
        const SizedBox(height: 16),
        Text(
          '${checked.length} of ${readingCases.length} checked this visit',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 10),
        for (final example in readingCases)
          Card.outlined(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              title: Text(
                example.course.title,
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(example.brief),
              trailing: checked.contains(example.id)
                  ? Icon(
                      Icons.check_circle_outline,
                      color: theme.colorScheme.primary,
                      semanticLabel: 'Checked',
                    )
                  : const Icon(Icons.chevron_right),
              onTap: importing ? null : () => _open(example.course, example),
            ),
          ),
        Card.outlined(
          margin: const EdgeInsets.only(top: 4, bottom: 8),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(
              'Launcher repair',
              style: theme.textTheme.titleMedium,
            ),
            subtitle: Text(
              repairResult == null
                  ? 'Optional · Find a shared setting and edit two map keys.'
                  : 'Optional · $repairResult this visit',
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: importing
                ? null
                : () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _LauncherRepair(
                        onSolved: (result) {
                          if (mounted) setState(() => repairResult = result);
                        },
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Text('Try your own project', style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Practice links from your saved sample. With no clear links, the regular map opens. Local imports save excerpts on this device. Code is never uploaded or run.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            if (widget.pickFolder case final select?)
              FilledButton.tonal(
                onPressed: importing ? null : () => _pick(select),
                child: const Text('Open folder'),
              ),
            OutlinedButton(
              onPressed: importing ? null : () => _pick(widget.pickZip),
              child: const Text('Import ZIP'),
            ),
          ],
        ),
        if (importing) const LinearProgressIndicator(),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        for (final course in local)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(course.title),
            subtitle: Text(
              traceableLinks(course).isEmpty
                  ? 'Open sample map'
                  : 'Practice mapped links',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: importing ? null : () => _open(course),
          ),
      ],
    );
  }
}

class _ReadingPage extends StatelessWidget {
  const _ReadingPage({
    required this.title,
    required this.children,
    this.controller,
  });
  final String title;
  final List<Widget> children;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: SingleChildScrollView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}

enum _Phase { map, check, source }

class _ReadingRound extends StatefulWidget {
  const _ReadingRound({
    required this.course,
    required this.example,
    required this.links,
    required this.onDone,
  });
  final Course course;
  final ReadingCase? example;
  final List<SourceLink> links;
  final VoidCallback onDone;

  @override
  State<_ReadingRound> createState() => _ReadingRoundState();
}

class _ReadingRoundState extends State<_ReadingRound> {
  final scroll = ScrollController();
  final feedbackKey = GlobalKey();
  _Phase phase = _Phase.map;
  int step = 0;
  int? choice;
  bool checked = false;
  bool started = false;
  bool get local => widget.example == null;
  late final questions =
      widget.example?.questions ??
      [for (final link in widget.links) _linkQuestion(link)];
  late final sample = local
      ? Course(
          widget.course.id,
          widget.course.title,
          widget.course.origin,
          widget.course.lessons,
          widget.course.completed,
          widget.links,
        )
      : widget.course;
  ReadingQuestion get question => questions[step];
  bool get correct => checked && choice == question.answer;
  bool get last => step == questions.length - 1;
  int file = 0;
  SourceLink? followed;

  ReadingQuestion _linkQuestion(SourceLink link) {
    final paths = widget.course.lessons.map((l) => l.path).toSet();
    if (paths.length > 2) paths.remove(link.from);
    final options = paths.toList()..sort();
    return ReadingQuestion(
      title: 'Recall a link',
      prompt:
          'On the sample map, where does line ${link.line} of ${link.from} point?',
      options: options,
      answer: options.indexOf(link.to),
      explanation:
          'The map links ${link.from} to ${link.to}. An import or export alone cannot tell you what runs.',
    );
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _move(_Phase next) {
    setState(() => phase = next);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void _check() {
    setState(() => checked = true);
    if (last && correct) widget.onDone();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = feedbackKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target, alignment: .55);
      }
    });
  }

  void _advance() {
    if (last) {
      if (local) {
        followed = widget.links.last;
        file = sample.lessons.indexWhere((l) => l.path == followed!.to);
      }
      _move(_Phase.source);
    } else {
      step++;
      checked = false;
      choice = null;
      _move(_Phase.check);
    }
  }

  void _trace(int index, SourceLink? via) {
    if (phase == _Phase.source) {
      setState(() {
        file = index;
        followed = via;
      });
      scroll.jumpTo(0);
      return;
    }
    final path = sample.lessons[index].path;
    final role = widget.example?.roles[path];
    final links = widget.links.where((l) => l.from == path || l.to == path);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(path, style: Theme.of(context).textTheme.titleLarge),
            if (role != null) Text(role),
            const SizedBox(height: 16),
            for (final link in links)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  '${link.from} · line ${link.line} → ${link.to}',
                  style: TextStyle(
                    fontWeight: link == via
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ),
            if (links.isEmpty)
              const Text('No verified links for this file in the sample.'),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to map'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showing = phase == _Phase.source;
    final lesson = sample.lessons[file];
    return _ReadingPage(
      title: sample.title,
      controller: scroll,
      children: [
        if (phase == _Phase.check)
          ..._quiz(theme)
        else ...[
          Semantics(
            header: true,
            child: Text(
              showing ? 'Inspect the source' : 'Project map',
              style: theme.textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 10),
          if (showing) ...[
            Text(
              questions.length == 1
                  ? 'Link checked. Follow the map below to compare files.'
                  : 'All ${questions.length} checked. Follow a link below to compare files.',
            ),
            const SizedBox(height: 14),
            if (followed case final link?) ...[
              Text('From ${link.from} · line ${link.line}'),
              _code(link.statement),
            ],
            Text(lesson.path, style: theme.textTheme.titleMedium),
            _code(lesson.excerpt),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Finish practice'),
            ),
          ] else ...[
            Text(
              widget.example?.brief ??
                  'This sample covers ${sample.lessons.length} files. Follow the marked links, then recall their destinations from memory.',
            ),
            const SizedBox(height: 10),
            Text(
              local
                  ? 'Checks come only from saved import and export lines. The map can miss links and does not predict behavior.'
                  : 'Explore each file’s job and its links. The source stays hidden until you pass the three checks.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          ProjectFiles(
            course: sample,
            entry: local ? null : 'lib/main.dart',
            roles:
                widget.example?.roles ??
                {
                  for (final lesson in sample.lessons)
                    lesson.path: '${lesson.language} · Sampled file',
                },
            revealed: showing,
            onOpen: _trace,
          ),
          if (!showing)
            FilledButton(
              onPressed: () {
                started = true;
                _move(_Phase.check);
              },
              child: Text(started ? 'Resume checks' : 'Start checks'),
            ),
        ],
      ],
    );
  }

  List<Widget> _quiz(ThemeData theme) => [
    Text(
      'Check ${step + 1} of ${questions.length}',
      style: theme.textTheme.labelLarge,
    ),
    const SizedBox(height: 8),
    LinearProgressIndicator(
      value: (step + (correct ? 1 : 0)) / questions.length,
      semanticsLabel: 'Checks passed',
    ),
    const SizedBox(height: 20),
    Semantics(
      header: true,
      liveRegion: true,
      child: Text(question.title, style: theme.textTheme.headlineSmall),
    ),
    const SizedBox(height: 8),
    Text(question.prompt, style: theme.textTheme.bodyLarge),
    const SizedBox(height: 18),
    for (final (i, option) in question.options.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Semantics(
          selected: choice == i,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              disabledForegroundColor: theme.colorScheme.onSurface,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              backgroundColor: choice == i
                  ? theme.colorScheme.primaryContainer
                  : null,
              foregroundColor: choice == i
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSurface,
            ),
            onPressed: correct
                ? null
                : () => setState(() {
                    choice = i;
                    checked = false;
                  }),
            child: Row(
              children: [
                Icon(
                  choice == i
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(option)),
              ],
            ),
          ),
        ),
      ),
    if (checked)
      Padding(
        key: feedbackKey,
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Semantics(
          liveRegion: true,
          child: Text(
            correct
                ? 'Correct. ${question.explanation}'
                : local
                ? 'Try again. Check the destination beside that line on the map.'
                : switch (step) {
                    0 => 'Try again. Read the file roles and follow the arrows from the entry point.',
                    1 => 'Try again. Trace the numbers one rule at a time. Watch for values right at a boundary.',
                    _ => 'Try again. Apply your change to each example in the question. Does every result still fit?',
                  },
            style: theme.textTheme.bodyLarge?.copyWith(
              color: correct
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
          ),
        ),
      ),
    const SizedBox(height: 8),
    FilledButton(
      onPressed: choice == null
          ? null
          : correct
          ? _advance
          : _check,
      child: Text(
        correct
            ? last
                  ? 'Open source'
                  : 'Next check'
            : 'Check answer',
      ),
    ),
    const SizedBox(height: 8),
    if (!correct)
      TextButton(
        onPressed: () => _move(_Phase.map),
        child: const Text('Review map'),
      ),
  ];
}

Widget _code(String text) => Container(
  padding: const EdgeInsets.all(14),
  margin: const EdgeInsets.only(top: 8, bottom: 16),
  decoration: BoxDecoration(
    color: const Color(0xff102f39),
    borderRadius: BorderRadius.circular(14),
  ),
  child: SelectableText(
    text,
    style: const TextStyle(
      fontFamily: 'monospace',
      color: Color(0xffa2f5e1),
      height: 1.6,
    ),
  ),
);
