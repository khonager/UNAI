import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/dart_check.dart';
import 'core/dart_lessons.dart';
import 'core/dart_progress.dart';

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

  DartLesson get lesson => widget.lesson;
  late _Stage stage = widget.review
      ? _Stage.review
      : widget.progress.at(lesson.id) == Milestone.practiced
      ? _Stage.rebuild
      : _Stage.plan;
  bool get guided => stage == _Stage.guided;
  bool get review => stage == _Stage.review;
  DartTask get task => review ? lesson.review : lesson.practice;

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
      form: guided ? AnswerForm.expression : AnswerForm.function,
      name: task.name,
      inputs: task.inputs,
      expected: task.expected,
    );
    if (problem != null) {
      _error(problem);
      return;
    }
    setState(() => saving = true);
    try {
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
              ? 'Expression passed'
              : review
              ? 'Skill mastered'
              : 'Function rebuilt'
        : switch (stage) {
            _Stage.plan => 'Plan the rule',
            _Stage.example => 'Trace an example',
            _Stage.guided => 'Write the expression',
            _Stage.rebuild => 'Rebuild from memory',
            _Stage.review => 'Apply the skill',
          };
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: SafeArea(
        child: SingleChildScrollView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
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
                          const Text(
                            'First trace a similar rule. Then fill in the calculation and finally write the entire function without hints.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _actions('See worked example', () => _move(_Stage.example)),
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
    );
  }

  List<Widget> _success() => [
    _body(
      'Your answer passed all ${task.inputs.length == 1 ? 17 : 289} sample checks. Progress saved on this device.',
    ),
    const SizedBox(height: 16),
    _panel(
      _body(
        guided
            ? 'The example and your expression are hidden. Next, write the whole function from a blank editor.'
            : review
            ? 'You used the same skill to solve a new problem without hints. You can try it again from the lesson path.'
            : 'You wrote the whole function. The next step is a different problem using the same skill. Find it in your review queue.',
      ),
    ),
    const SizedBox(height: 24),
    _actions(
      guided ? 'Rebuild from memory' : 'Back to lessons',
      guided ? () => _move(_Stage.rebuild) : () => Navigator.pop(context),
    ),
  ];

  List<Widget> _exercise() {
    final theme = Theme.of(context);
    final inputNames = task.inputs.join(', ');
    return [
      _body(task.prompt),
      const SizedBox(height: 16),
      if (guided) ...[
        _code('${task.signature} => ____;'),
        const SizedBox(height: 14),
        Text(
          'Fill only the blank. Use $inputNames and whole numbers. Leave out the semicolon.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final values
                in task.inputs.length == 1
                    ? const [
                        [0],
                        [3],
                        [5],
                      ]
                    : const [
                        [0, 2],
                        [3, 4],
                        [8, 6],
                      ])
              Text(
                "(${values.join(', ')}) → ${task.expected(values)}",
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
              const Text(
                'Use int for every input and the result. Use an arrow or a single return statement.',
              ),
            ],
          ),
        ),
      const SizedBox(height: 20),
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, control: true):
              _check,
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _check,
        },
        child: TextField(
          key: ValueKey(stage),
          controller: answer,
          readOnly: saving,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          smartDashesType: SmartDashesType.disabled,
          smartQuotesType: SmartQuotesType.disabled,
          keyboardType: TextInputType.multiline,
          minLines: guided ? 2 : 4,
          maxLines: 8,
          maxLength: 512,
          onChanged: (_) {
            if (feedback != null) setState(() => feedback = null);
          },
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 16,
            height: 1.5,
          ),
          decoration: InputDecoration(
            labelText: guided ? 'Your expression' : 'Your function',
            alignLabelWithHint: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainerLowest,
          ),
        ),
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
        'Checked offline on sample inputs. Press Ctrl+Enter or Cmd+Enter to check.',
        style: theme.textTheme.bodySmall,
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
