import 'package:material_ui/material_ui.dart';

import 'core/dart_check.dart';
import 'core/dart_lessons.dart';
import 'core/dart_progress.dart';
import 'dart_editor.dart';
import 'review_date.dart';

enum _Stage { plan, example, guided, rebuild, review }

class DartPractice extends StatefulWidget {
  const DartPractice({
    super.key,
    required this.lesson,
    required this.progress,
    required this.review,
  });
  final DartLesson lesson;
  final DartProgress progress;
  final bool review;

  @override
  State<DartPractice> createState() => _DartPracticeState();
}

class _DartPracticeState extends State<DartPractice> {
  final answer = TextEditingController();
  final scroll = ScrollController();
  final result = GlobalKey();
  int hints = 0;
  bool saving = false;
  bool passed = false;
  String? feedback;
  bool repeated = false;
  bool get project => lesson.id == 'dispatch';
  int get samples => task.listInput
      ? listSamples.length
      : task.inputs.length == 1
      ? 17
      : 289;

  DartLesson get lesson => widget.lesson;
  late _Stage stage = widget.review
      ? _Stage.review
      : widget.progress.at(lesson.id) == Milestone.practiced
      ? _Stage.rebuild
      : _Stage.plan;
  bool get guided => stage == _Stage.guided;
  bool get review => stage == _Stage.review;
  // Freeze the review variant before a miss resets the interval.
  late final bool recall = widget.progress.level(lesson.id).isOdd;
  DartTask get task => review && !recall ? lesson.review : lesson.practice;

  @override
  void dispose() {
    answer.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _move(_Stage to) {
    FocusScope.of(context).unfocus();
    answer.clear();
    setState(() {
      stage = to;
      hints = 0;
      passed = false;
      feedback = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void _error(String message) {
    setState(() => feedback = message);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && result.currentContext != null) {
        Scrollable.ensureVisible(result.currentContext!, alignment: 0.6);
      }
    });
  }

  Future<void> _check() async {
    if (saving || passed) return;
    final problem = checkDart(
      answer.text,
      form: guided
          ? lesson.body
                ? AnswerForm.body
                : AnswerForm.expression
          : AnswerForm.function,
      listInput: task.listInput,
      requiredFeatures: task.requiredFeatures,
      name: task.name,
      inputs: task.inputs,
      expected: task.expected,
    );
    if (problem != null) {
      if (review &&
          answer.text.trim().isNotEmpty &&
          widget.progress.nextReview(lesson.id) != null) {
        setState(() => saving = true);
        try {
          await widget.progress.miss(lesson.id);
        } catch (_) {
          if (mounted) {
            _error('$problem Could not update the review date on this device.');
          }
          return;
        } finally {
          if (mounted) setState(() => saving = false);
        }
        if (!mounted) return;
      }
      _error(problem);
      return;
    }
    setState(() => saving = true);
    try {
      repeated = widget.progress.at(lesson.id) == Milestone.mastered;
      await widget.progress.record(
        lesson.id,
        guided
            ? Milestone.practiced
            : review
            ? Milestone.mastered
            : Milestone.rebuilt,
      );
    } catch (_) {
      if (mounted) {
        _error(
          'Correct answer. Could not save progress on this device. Check storage and try again.',
        );
      }
      return;
    } finally {
      if (mounted) setState(() => saving = false);
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    answer.clear();
    setState(() {
      passed = true;
      feedback = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final number = dartLessons.indexOf(lesson) + 1;
    final title = passed
        ? guided
              ? lesson.body
                    ? 'Function body passed'
                    : 'Expression passed'
              : review
              ? repeated
                    ? 'Review complete'
                    : project
                    ? 'Project complete'
                    : 'Skill mastered'
              : 'Function rebuilt'
        : switch (stage) {
            _Stage.plan => 'Plan the rule',
            _Stage.example => 'Trace an example',
            _Stage.guided =>
              lesson.body ? 'Write the function body' : 'Write the expression',
            _Stage.rebuild => 'Rebuild from memory',
            _Stage.review =>
              project && !recall
                  ? 'Final challenge'
                  : recall
                  ? 'Recall the rule'
                  : 'Apply the skill',
          };
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(title: Text(lesson.title)),
        body: SafeArea(
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      review
                          ? 'REVIEW   /   LESSON $number'
                          : 'LESSON $number   /   STEP ${stage.index + 1} OF 4',
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: theme.colorScheme.primary,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (!review)
                      LinearProgressIndicator(
                        value: (stage.index + 1) / 4,
                        semanticsLabel: 'Lesson step',
                      ),
                    const SizedBox(height: 20),
                    Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        title,
                        style: theme.textTheme.headlineMedium!.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (passed)
                      ..._success()
                    else if (stage == _Stage.plan) ...[
                      _body(lesson.plan),
                      const SizedBox(height: 24),
                      _panel(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your goal',
                              style: theme.textTheme.titleMedium!.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _body(lesson.overview),
                            const SizedBox(height: 12),
                            Text(
                              lesson.body
                                  ? 'Trace a similar rule. Practice the statements inside the braces, then write the whole function without hints.'
                                  : 'First trace a similar rule. Then fill in the calculation and finally write the entire function without hints.',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _actions(
                        'See worked example',
                        () => _move(_Stage.example),
                      ),
                    ] else if (stage == _Stage.example) ...[
                      _code(lesson.example),
                      const SizedBox(height: 18),
                      _body(lesson.walkthrough),
                      const SizedBox(height: 24),
                      _actions(
                        'Try it',
                        () => _move(_Stage.guided),
                        back: _Stage.plan,
                      ),
                    ] else
                      ..._exercise(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _success() => [
    _body(
      'Your answer passed all $samples sample checks. Progress saved on this device.',
    ),
    const SizedBox(height: 16),
    _panel(
      _body(
        guided
            ? 'Your work is hidden. Next, write the whole function from a blank editor.'
            : review
            ? project && !recall
                  ? 'You combined inventory tracking, a loop and decisions to calculate the final payout.'
                  : 'You solved the challenge without hints. Practice early anytime or come back when the skill is due.'
            : project
            ? 'The cart is ready. Next, design a payout rule for a new batch of orders, without any hints.'
            : 'You wrote the whole function. The next step is a different problem using the same skill. Find it in your review queue.',
      ),
    ),
    if (review)
      if (widget.progress.nextReview(lesson.id) case final date?) ...[
        const SizedBox(height: 12),
        _body('Next review · ${reviewDate(context, date)}'),
      ],
    const SizedBox(height: 24),
    if (project && stage == _Stage.rebuild && !repeated) ...[
      _actions('Take final challenge', () => _move(_Stage.review)),
      const SizedBox(height: 10),
    ],
    _actions(
      guided ? 'Rebuild from memory' : 'Back to lessons',
      guided ? () => _move(_Stage.rebuild) : () => Navigator.pop(context),
    ),
  ];

  List<Widget> _exercise() {
    final theme = Theme.of(context);
    final inputNames = task.inputs.join(', ');
    final examples = task.listInput
        ? const [
            <int>[],
            [5],
            [8, 3, 7, 2],
          ]
        : task.inputs.length == 1
        ? const [
            [0],
            [3],
            [5],
          ]
        : const [
            [0, 2],
            [3, 4],
            [8, 6],
          ];
    return [
      _body(task.prompt),
      const SizedBox(height: 16),
      if (guided) ...[
        _code(
          lesson.body
              ? '${task.signature} {\n  ____\n}'
              : '${task.signature} => ____;',
        ),
        const SizedBox(height: 14),
        Text(
          lesson.body
              ? 'Write only the statements inside the braces. Finish with one return statement.'
              : 'Fill only the blank. Use $inputNames and whole numbers. Leave out the semicolon.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final values in examples)
              Text(
                '${task.listInput ? values : "(${values.join(', ')})"} → ${task.expected(values)}',
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontFamily: 'monospace',
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),
      ] else
        _panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _body('Write a complete function named ${task.name}.'),
              const SizedBox(height: 8),
              Text(
                '${task.inputs.length == 1 ? 'Input' : 'Inputs in order'} · $inputNames',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                lesson.body
                    ? task.listInput
                          ? 'Take a List<int> and return an int. Use a block with one final return statement.'
                          : 'Use int inputs and result. Write a block with one final return statement.'
                    : 'Use int for every input and the result. Use an arrow or a single return statement.',
              ),
            ],
          ),
        ),
      const SizedBox(height: 20),
      DartEditor(
        key: ValueKey(stage),
        controller: answer,
        label: guided
            ? lesson.body
                  ? 'Your statements'
                  : 'Your expression'
            : 'Your function',
        lines: guided && !lesson.body
            ? 2
            : lesson.body
            ? 5
            : 4,
        onCheck: _check,
        readOnly: saving,
        onEdit: () {
          if (feedback != null) setState(() => feedback = null);
        },
      ),
      if (feedback != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            key: result,
            liveRegion: true,
            child: Text(
              feedback!,
              style: theme.textTheme.bodyLarge!.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          FilledButton(
            onPressed: saving ? null : _check,
            child: Text(saving ? 'Saving…' : 'Check answer'),
          ),
          if (guided && hints < lesson.hints.length)
            OutlinedButton(
              onPressed: saving ? null : () => setState(() => hints++),
              child: Text(hints == 0 ? 'Get a hint' : 'Another hint'),
            ),
        ],
      ),
      for (int i = 0; i < hints; i++)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: _panel(Text('Hint ${i + 1} · ${lesson.hints[i]}')),
          ),
        ),
      const SizedBox(height: 12),
      Text(
        MediaQuery.sizeOf(context).width < 600
            ? 'Checked offline on $samples samples.'
            : 'Checked offline on $samples samples. Press Ctrl+Enter or Cmd+Enter to check.',
        style: theme.textTheme.bodySmall,
      ),
      if (lesson.body)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Supported Dart syntax'),
          children: const [
            Text(
              'Use int and bool locals, optional final, integer arithmetic (+, −, *), comparisons and ?: choices. Use braces for if and else. Update a local integer with =, += or -=.',
            ),
            SizedBox(height: 8),
            Text(
              'A list supports .length, indexing and one for-in loop with a typed int item. Put a single return at the end. Calls, comments, && and || are outside this subset.',
            ),
            SizedBox(height: 12),
          ],
        ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: saving
              ? null
              : () => _move(guided ? _Stage.example : _Stage.plan),
          child: Text(guided ? 'Revisit example' : 'Restart lesson'),
        ),
      ),
    ];
  }

  Widget _body(String text) => Text(
    text,
    style: Theme.of(context).textTheme.bodyLarge!.copyWith(height: 1.55),
  );

  Widget _panel(Widget content) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: content,
  );

  Widget _code(String content) => Container(
    decoration: BoxDecoration(
      color: const Color(0xff102f39),
      borderRadius: BorderRadius.circular(16),
    ),
    padding: const EdgeInsets.all(20),
    child: SelectableText(
      content,
      minLines: 2,
      style: const TextStyle(
        fontFamily: 'monospace',
        height: 1.6,
        fontSize: 17,
        color: Color(0xff95f3d9),
      ),
    ),
  );

  Widget _actions(String label, VoidCallback onPressed, {_Stage? back}) => Wrap(
    spacing: 12,
    runSpacing: 8,
    children: [
      FilledButton(onPressed: onPressed, child: Text(label)),
      if (back != null)
        TextButton(
          onPressed: () => _move(back),
          child: const Text('Back to plan'),
        ),
    ],
  );
}
