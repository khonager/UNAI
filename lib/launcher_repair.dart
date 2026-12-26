part of 'reading_practice.dart';

enum _RepairStage { map, predict, files, edit, solved }

class _LauncherRepair extends StatefulWidget {
  const _LauncherRepair({required this.onSolved});

  final ValueChanged<String> onSolved;

  @override
  State<_LauncherRepair> createState() => _LauncherRepairState();
}

class _LauncherRepairState extends State<_LauncherRepair> {
  final scroll = ScrollController();
  final read = TextEditingController(text: "'channel'");
  final write = TextEditingController(text: "'channel'");
  final feedback = GlobalKey();
  var stage = _RepairStage.map;
  var file = screenFile;
  bool foundFile = false;
  bool testedStorage = false;
  bool usedHint = false;
  bool retried = false;
  RepairCheck? failure;

  String get result {
    if (usedHint && retried) return 'Solved on retry with a hint';
    if (usedHint) return 'Solved with a hint';
    if (retried) return 'Solved on retry';
    if (!foundFile || !testedStorage) return 'Solved after review';
    return 'Solved independently';
  }

  @override
  void dispose() {
    scroll.dispose();
    read.dispose();
    write.dispose();
    super.dispose();
  }

  void _show(_RepairStage next) {
    FocusScope.of(context).unfocus();
    setState(() => stage = next);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void _open(int index, SourceLink? via) {
    file = launcherProject.lessons[index].path;
    if (stage == _RepairStage.map) {
      foundFile = file == preferencesFile;
      _show(_RepairStage.predict);
    } else {
      _show(_RepairStage.files);
    }
  }

  void _predict(bool checksData) {
    testedStorage = checksData;
    _show(_RepairStage.files);
  }

  void _check() {
    final check = checkRepair(read.text, write.text);
    if (check == RepairCheck.passed) {
      widget.onSolved(result);
      _show(_RepairStage.solved);
      return;
    }
    setState(() {
      retried = true;
      failure = check;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = feedback.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target, alignment: .5);
      }
    });
  }

  Widget _heading(String text) => Semantics(
    header: true,
    liveRegion: true,
    child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _map() => ProjectFiles(
    course: launcherProject,
    roles: launcherRoles,
    entry: screenFile,
    revealed: stage == _RepairStage.files,
    onOpen: _open,
  );

  Widget _keyField(bool reading) => TextField(
    controller: reading ? read : write,
    autocorrect: false,
    enableSuggestions: false,
    smartDashesType: services.SmartDashesType.disabled,
    smartQuotesType: services.SmartQuotesType.disabled,
    maxLength: maxKeyLength,
    maxLengthEnforcement: services.MaxLengthEnforcement.none,
    style: const TextStyle(fontFamily: 'monospace'),
    textInputAction: reading
        ? services.TextInputAction.next
        : services.TextInputAction.done,
    onSubmitted: reading ? null : (_) => _check(),
    onChanged: (_) {
      if (failure != null) setState(() => failure = null);
    },
    decoration: InputDecoration(
      border: const OutlineInputBorder(),
      labelText: reading ? 'Read key' : 'Write key',
      prefixText: 'values[',
      suffixText: ']',
    ),
  );

  @override
  Widget build(BuildContext context) => _ReadingPage(
    title: launcherProject.title,
    controller: scroll,
    children: switch (stage) {
      _RepairStage.map => [
        _heading('One tap changes two projects'),
        const SizedBox(height: 10),
        const Text(
          'In this toy launcher, Sketchpad and Puzzlebox start on Stable. '
          'Choose Development for Sketchpad and Puzzlebox switches too.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Which file would you inspect first? Pick a file or trace an import. '
          'You can explore all three files after your prediction.',
        ),
        const SizedBox(height: 16),
        _map(),
      ],
      _RepairStage.predict => [
        _heading('Test your diagnosis'),
        const SizedBox(height: 10),
        Text('You picked $file.'),
        const SizedBox(height: 12),
        const Text(
          'Which check could show that the problem survives even without the screen?',
        ),
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => _predict(false),
          child: const Text('Redraw both selection highlights'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _predict(true),
          child: const Text('Reopen preferences and read both choices'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => _predict(false),
          child: const Text('Count the releases again'),
        ),
      ],
      _RepairStage.files => [
        _heading('Trace the saved choice'),
        const SizedBox(height: 10),
        Text(
          testedStorage
              ? 'Good test. Both reads return Development after reopening.'
              : 'Try reading the saved choices without drawing anything. '
                    'Both still return Development after reopening.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Repainting can hide the symptom while the next read still returns '
          'the wrong channel. Compare the two map accesses.',
        ),
        const SizedBox(height: 16),
        Text(file, style: Theme.of(context).textTheme.titleMedium),
        _code(launcherFiles[file]!),
        FilledButton(
          onPressed: () => _show(_RepairStage.edit),
          child: const Text('Edit preference keys'),
        ),
        const SizedBox(height: 16),
        _map(),
      ],
      _RepairStage.edit => [
        _heading('Repair both keys'),
        const SizedBox(height: 8),
        const Text(
          'Edit only the expression inside each pair of brackets. '
          'The map holds channel choices. Keep the Stable fallback.',
        ),
        const SizedBox(height: 12),
        const Text('Original code'),
        _code(
          "return values['channel'] ?? 'Stable';\nvalues['channel'] = choice;",
        ),
        const Text(
          'Use projectId or displayName as a variable, or a quoted key. '
          'This exercise accepts the original literal and simple interpolation '
          r'like "channel:$displayName". Two projects can have the same name.',
        ),
        const SizedBox(height: 16),
        _keyField(true),
        const SizedBox(height: 8),
        _keyField(false),
        if (failure case final problem?)
          Padding(
            key: feedback,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                problem.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        FilledButton(
          onPressed: _check,
          child: const Text('Test repair'),
        ),
        if (!usedHint)
          TextButton(
            onPressed: () => setState(() => usedHint = true),
            child: const Text('Show a hint'),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Imagine both tiles say Studio. Which argument stays unique '
              'when a project gets a new name? Use the same rule both ways.',
            ),
          ),
        TextButton(
          onPressed: () => _show(_RepairStage.files),
          child: const Text('Review files'),
        ),
      ],
      _RepairStage.solved => [
        _heading(result),
        const SizedBox(height: 12),
        Text(RepairCheck.passed.message),
        _code(
          "return values[${read.text.trim()}] ?? 'Stable';\n"
          "values[${write.text.trim()}] = choice;",
        ),
        const SizedBox(height: 16),
        const Text('✓  Fresh map · both Stable'),
        const SizedBox(height: 8),
        const Text('✓  Reopen · Sketchpad Development, Puzzlebox Stable'),
        const SizedBox(height: 8),
        const Text('✓  Switch choices · Sketchpad Stable, Puzzlebox Development'),
        const SizedBox(height: 8),
        const Text('✓  Both named Studio · still independent'),
        const SizedBox(height: 16),
        const Text(
          'Each stable project ID now selects its own entry. The screen and '
          'catalog can stay unchanged.',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Finish repair'),
        ),
      ],
    },
  );
}
