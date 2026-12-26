import 'package:material_ui/material_ui.dart';

import 'core/arithmetic.dart';
import 'core/course.dart';
import 'core/library.dart';
import 'core/source_links.dart';

class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key, required this.course, required this.library});
  final Course course;
  final Library library;
  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  Future<void> _openLesson(int index, SourceLink? via) async {
    final course = widget.course;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(
          lesson: course.lessons[index],
          via: via,
          onComplete: () => widget.library.complete(course, index),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(course.title)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Project map',
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${course.origin} · ${course.completed.length} of ${course.lessons.length} complete',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Text(course.guide, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                ProjectFiles(course: course, onOpen: _openLesson),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension _CourseMap on Course {
  static final _workshopId = voxelWorkshop().id;
  bool get workshop => id == _workshopId;
  int get formula => lessons.indexWhere((lesson) => lesson.formula != null);

  // ZIPs may contain repeated paths. Don't guess at an ambiguous target.
  int uniqueIndex(String? path) {
    final match = lessons.indexWhere((lesson) => lesson.path == path);
    return lessons.lastIndexWhere((lesson) => lesson.path == path) == match
        ? match
        : -1;
  }

  Iterable<SourceLink> get resolvedLinks => links.where(
    (link) => uniqueIndex(link.from) >= 0 && uniqueIndex(link.to) >= 0,
  );

  String get guide =>
      switch ((workshop, resolvedLinks.isNotEmpty, formula >= 0)) {
        (true, _, _) => 'Start with crafting.dart to turn logs into planks. Follow them into storage in inventory.dart. Then see how workshop.dart joins both steps.',
        (_, true, _) => 'Start with the first file to trace a link in this sample. Follow an import to see what it brings in, or an export to see what it shares.',
        (_, _, true) => 'No file links found in this sample. Start with the first calculation. Predict its result, then rebuild it from memory.',
        _ => 'No file links found in this sample. Start with a familiar filename. Guess its job, then check the names in its excerpt.',
      };
}

/// A file map that leaves navigation and source visibility to its host.
/// Paths in [roles] and [entry] are relative to the project root.
class ProjectFiles extends StatelessWidget {
  const ProjectFiles({
    super.key,
    required this.course,
    required this.onOpen,
    this.roles,
    this.entry,
    this.revealed = true,
  });

  final Course course;
  final void Function(int index, SourceLink? via) onOpen;
  final Map<String, String>? roles;
  final String? entry;
  final bool revealed;

  @override
  Widget build(BuildContext context) {
    final links = course.resolvedLinks.toList();
    final first = course.uniqueIndex(entry);
    final formula = course.formula;
    // Keep progress keyed to original indices, even when reading out of order.
    final order = <int>{
      if (first >= 0) first,
      if (!course.workshop && links.isNotEmpty)
        for (final link in links) ...[
          course.uniqueIndex(link.from),
          course.uniqueIndex(link.to),
        ]
      else if (formula >= 0)
        formula,
      ...List.generate(course.lessons.length, (index) => index),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final index in order)
          _fileCard(context, index, index == first, [
            for (final link in links)
              if (link.from == course.lessons[index].path)
                (link, course.uniqueIndex(link.to)),
          ]),
      ],
    );
  }

  Widget _fileCard(
    BuildContext context,
    int index,
    bool isEntry,
    List<(SourceLink, int)> links,
  ) {
    final lesson = course.lessons[index];
    final role = roles?[lesson.path];
    final done = course.completed.contains(index);
    final colors = Theme.of(context).colorScheme;
    return Card.outlined(
      semanticContainer: false,
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Icon(
              done ? Icons.check_circle_outline : Icons.code,
              semanticLabel: done && role != null ? 'Complete' : null,
              color: colors.primary,
            ),
            title: isEntry
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Entry point',
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: colors.primary),
                      ),
                      Text(lesson.path),
                    ],
                  )
                : Text(lesson.path),
            subtitle: Text(
              role ??
                  '${done ? 'Complete · ' : ''}${lesson.language} · ${lesson.formula == null ? 'Source recall' : 'Predict, rebuild, and extend'}',
            ),
            onTap: () => onOpen(index, null),
          ),
          for (final (link, target) in links) ...[
            const Divider(height: 1),
            ListTile(
              tileColor: colors.surfaceContainerLow,
              leading: Icon(
                Icons.subdirectory_arrow_right,
                color: colors.primary,
              ),
              title: Text('${revealed ? 'Open' : 'Trace'} ${link.to}'),
              subtitle: Text(
                'Follow ${link.statement.startsWith('export') ? 'export' : 'import'} from line ${link.line}',
              ),
              onTap: () => onOpen(target, link),
            ),
          ],
        ],
      ),
    );
  }
}

class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.lesson,
    required this.onComplete,
    this.via,
  });
  final Lesson lesson;
  final SourceLink? via;
  final Future<void> Function() onComplete;
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int step = 0;
  bool saving = false;
  String? feedback;
  final answer = TextEditingController();
  final scroll = ScrollController();
  @override
  void dispose() {
    answer.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _move(int to) {
    answer.clear();
    setState(() {
      step = to;
      feedback = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  static const _read = 'Read the source';
  List<String> get steps => widget.lesson.lab == null
      ? [_read, 'Find the missing name', 'Recall the source line']
      : [
          _read,
          'Predict the result',
          'Fix a broken calculation',
          'Rebuild the calculation',
          'Change the rule',
        ];

  Future<void> _submit() async {
    if (saving) return;
    if (step == 0) {
      _move(1);
      return;
    }
    final l = widget.lesson, lab = l.lab;
    final value = answer.text.trim();
    String? problem;
    if (value.isEmpty) {
      problem = 'Enter an answer first.';
    } else if (lab == null) {
      final expected = step == 1 ? l.token : l.sourceLine.trim();
      if (value != expected) {
        problem = step == 1 ? 'Use the exact name from the source line.' : 'Match the original line, including punctuation. You can revisit the source.';
      }
    } else if (step == 1) {
      final inputs = lab.cases.elementAt(2);
      if (int.tryParse(value) != lab.target.evaluate(inputs)) {
        problem =
            'Trace the calculation with ${FormulaLab.describe(inputs)} and try again.';
      }
    } else if (step <= 3) {
      problem = lab.check(value);
    } else {
      problem = lab.check(value, bonus: 1);
    }
    if (problem != null) {
      setState(() => feedback = problem);
      return;
    }
    if (step < steps.length - 1) {
      _move(step + 1);
      return;
    }
    setState(() => saving = true);
    try {
      await widget.onComplete();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          feedback = 'Progress could not be saved to this device. Try again.';
        });
      }
    }
  }

  String _intro(Lesson l) {
    if (l.lab != null) {
      return 'A return value is the result a function sends back. Read line ${l.lineNumber}. Follow the named inputs and the arithmetic to see how this result is made.';
    }
    final line = l.sourceLine.trimLeft();
    if (RegExp(r'\b(class|struct|interface|enum)\s').hasMatch(line)) {
      return 'Programs give names to types so other code can use them. Find the name introduced on line ${l.lineNumber} and notice the keyword before it.';
    }
    if (RegExp(r'\b(def|function|func|fn)\s').hasMatch(line)) {
      return 'A function is a named piece of work. Find its name on line ${l.lineNumber}, then look for the inputs it accepts.';
    }
    if (RegExp(r'\b(const|var|let)\s').hasMatch(line)) {
      return 'A declaration gives a name to a value. Look at the name and the expression around it on line ${l.lineNumber}.';
    }
    return 'A file path tells you where code lives in a project. The numbers below are line numbers. Read line ${l.lineNumber}, then look at its neighbors for context.';
  }

  Widget _code(String content) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: SelectableText(
      content,
      style: const TextStyle(fontFamily: 'monospace'),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final l = widget.lesson, lab = l.lab, theme = Theme.of(context).textTheme;
    final inputs = lab?.cases.elementAt(2);
    return Scaffold(
      appBar: AppBar(title: Text(l.path.split('/').last)),
      body: SafeArea(
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${l.language} · ${l.path} · Line ${l.lineNumber}',
                      style: theme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: (step + 1) / steps.length),
                    const SizedBox(height: 16),
                    Text(steps[step], style: theme.headlineSmall),
                    const SizedBox(height: 12),
                    if (step == 0) ...[
                      if (widget.via case final link?) ...[
                        Text('From ${link.from} · Line ${link.line}'),
                        const SizedBox(height: 8),
                        _code(link.statement),
                        const SizedBox(height: 16),
                      ],
                      Text(_intro(l)),
                      const SizedBox(height: 12),
                      _code(l.excerpt),
                    ],
                    if (step == 1 && lab != null) ...[
                      Text(
                        'Work with whole numbers. What does line ${l.lineNumber} return when ${FormulaLab.describe(inputs!)}?',
                      ),
                      const SizedBox(height: 8),
                      _code(l.sourceLine.trim()),
                    ],
                    if (step == 1 && lab == null) ...[
                      const Text('Fill in the name hidden on this line.'),
                      const SizedBox(height: 8),
                      _code(l.maskedLine.trim()),
                    ],
                    if (step == 2 && lab == null) ...[
                      const Text(
                        'Write the original line from memory. UNAI checks its text.',
                      ),
                      const SizedBox(height: 8),
                      _code(
                        l.lines.indexed
                            .map((e) => e.$1 == l.focus ? '…' : e.$2)
                            .join('\n'),
                      ),
                    ],
                    if (step >= 2 && lab != null) ...[
                      Text(switch (step) {
                        2 => 'This practice copy gives a result one lower than expected. Repair the expression so it passes the examples.',
                        3 => 'Recreate the calculation from these examples. An equivalent expression can pass.',
                        _ => 'Change the calculation so every result is one greater than before.',
                      }),
                      const SizedBox(height: 8),
                      if (step == 2) _code('(${lab.original}) - 1'),
                      _code(
                        lab.cases
                            .take(4)
                            .map(
                              (env) =>
                                  '${FormulaLab.describe(env)} → ${lab.target.evaluate(env) + (step == 4 ? 1 : 0)}',
                            )
                            .join('\n'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Available inputs: ${lab.target.names.join(', ')}. Use +, -, *, or parentheses.',
                      ),
                    ],
                    if (step > 0) ...[
                      const SizedBox(height: 16),
                      TextField(
                        key: ValueKey(step),
                        controller: answer,
                        enabled: !saving,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: lab != null && step >= 2
                              ? 'Your expression'
                              : 'Your answer',
                          border: const OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                    if (feedback != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            feedback!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: saving ? null : _submit,
                          child: Text(
                            step == 0
                                ? 'Start practice'
                                : step == steps.length - 1
                                ? 'Check and finish'
                                : 'Check answer',
                          ),
                        ),
                        if (step > 0)
                          TextButton(
                            onPressed: saving ? null : () => _move(0),
                            child: const Text('Review source'),
                          ),
                      ],
                    ),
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
