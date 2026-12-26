import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/dart_lessons.dart';
import 'core/dart_progress.dart';
import 'dart_practice.dart';
import 'review_date.dart';

const _ink = Color(0xff102f39);
const _mint = Color(0xff89f1d8);

class DartPath extends StatefulWidget {
  const DartPath({super.key, required this.progress, required this.onProjects});
  final DartProgress progress;
  final VoidCallback onProjects;

  @override
  State<DartPath> createState() => _DartPathState();
}

const _units = {
  0: 'Functions and expressions',
  5: 'Variables and decisions',
  9: 'Lists and loops',
  12: 'Inventory challenges',
};

class _DartPathState extends State<DartPath> with WidgetsBindingObserver {
  Timer? _refresh;
  bool showAllReviews = false;
  DateTime? get upcoming {
    final dates =
        dartLessons
            .where((lesson) => !widget.progress.due(lesson.id))
            .map((l) => widget.progress.nextReview(l.id))
            .nonNulls
            .toList()
          ..sort();
    return dates.firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  void _schedule() {
    _refresh?.cancel();
    final next = upcoming;
    if (next == null) return;
    final wait = next.difference(DateTime.now());
    if (wait.isNegative) return;
    _refresh = Timer(wait + const Duration(seconds: 1), _update);
  }

  void _update() {
    if (!mounted) return;
    _schedule();
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _update();
  }

  @override
  void dispose() {
    _refresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Milestone mark(DartLesson lesson) => widget.progress.at(lesson.id);

  Future<void> _open(DartLesson lesson, {bool review = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DartPractice(
          lesson: lesson,
          progress: widget.progress,
          review: review,
        ),
      ),
    );
    _update();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = dartLessons
        .where((l) => mark(l).index < Milestone.rebuilt.index)
        .firstOrNull;
    final ready = dartLessons.where((l) => widget.progress.due(l.id)).toList();
    final active = next == null
        ? dartLessons.length - 1
        : dartLessons.indexOf(next);
    final unit = _units.keys.lastWhere((i) => i <= active);
    final soon = upcoming;
    final mastered = dartLessons
        .where((l) => mark(l) == Milestone.mastered)
        .length;
    final rebuilt = dartLessons
        .where((l) => mark(l).index >= Milestone.rebuilt.index)
        .length;
    final total = dartLessons.length;
    final finished = mastered == total;
    final wide =
        MediaQuery.sizeOf(context).width >= 900 &&
        MediaQuery.textScalerOf(context).scale(16) <= 21;
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(22),
          ),
          padding: EdgeInsets.all(wide ? 26 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'VOXEL WORKSHOP',
                      style: theme.textTheme.labelLarge!.copyWith(
                        color: _mint,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ),
                  CustomPaint(
                    size: Size(wide ? 94 : 56, wide ? 72 : 43),
                    painter: const _Voxels(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Dart essentials',
                style: theme.textTheme.headlineLarge!.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                finished
                    ? 'You solved all $total challenges. Practice due skills or follow the workshop code in Projects.'
                    : next == null
                    ? 'You rebuilt every function. Apply each skill to a new problem without hints.'
                    : rebuilt == 0
                    ? 'Build a voxel game inventory in $total lessons. Trace each rule, then write it from memory.'
                    : 'Up next · ${next.title}\n${next.overview}',
                style: theme.textTheme.bodyLarge!.copyWith(
                  color: const Color(0xffd5e6e9),
                  height: 1.45,
                ),
              ),
              SizedBox(height: wide ? 22 : 16),
              Semantics(
                label: '$rebuilt of $total rebuilt, $mastered mastered',
                child: ExcludeSemantics(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final lesson in dartLessons)
                            Expanded(
                              child: Container(
                                margin: const EdgeInsets.only(right: 4),
                                height: 7,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: switch (mark(lesson)) {
                                    Milestone.mastered => const Color(
                                      0xffffcc72,
                                    ),
                                    Milestone.rebuilt => _mint,
                                    Milestone.practiced => const Color(
                                      0xff4ca6a3,
                                    ),
                                    Milestone.newLesson => const Color(
                                      0xff3d5961,
                                    ),
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$rebuilt of $total rebuilt    ·    $mastered mastered',
                          style: theme.textTheme.titleSmall!.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: wide ? 22 : 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _mint,
                  foregroundColor: _ink,
                ),
                onPressed: () {
                  if (next != null) {
                    _open(next);
                  } else if (ready.isNotEmpty) {
                    _open(ready.first, review: true);
                  } else {
                    widget.onProjects();
                  }
                },
                child: Text(
                  next == null
                      ? (ready.isEmpty ? 'Explore projects' : 'Start review')
                      : mark(next) == Milestone.practiced
                      ? 'Resume rebuild'
                      : rebuilt == 0
                      ? 'Start learning'
                      : 'Continue learning',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (ready.isNotEmpty)
          _reviewPanel(ready)
        else if (soon != null)
          _note(
            'Next review · ${reviewDate(context, soon)}. Practicing early keeps the same date.',
          )
        else if (wide)
          _note(
            'Rebuild each function to unlock the next lesson. Solve a different problem to earn mastery.',
          ),
        if (!wide && soon != null && ready.isEmpty) const SizedBox(height: 16),
      ],
    );
    final path = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Lesson path',
          style: theme.textTheme.headlineSmall!.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        for (final (n, start) in _units.keys.indexed)
          _chapter(n, start, unit, next),
        if (!wide && ready.isEmpty && soon == null)
          _note(
            'Rebuild a function to unlock the next lesson and a new review challenge.',
          ),
      ],
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, wide ? 40 : 18, 16, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 1088 : 620),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: intro),
                    const SizedBox(width: 42),
                    Expanded(flex: 6, child: path),
                  ],
                )
              : Column(children: [intro, path]),
        ),
      ),
    );
  }

  Widget _chapter(int n, int start, int unit, DartLesson? next) {
    final theme = Theme.of(context);
    final end =
        _units.keys.where((i) => i > start).firstOrNull ?? dartLessons.length;
    final built = dartLessons
        .sublist(start, end)
        .where((l) => mark(l).index >= Milestone.rebuilt.index)
        .length;
    return ExpansionTile(
      key: ValueKey((start, unit)),
      initiallyExpanded: start == unit,
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      childrenPadding: const EdgeInsets.only(top: 6, bottom: 6),
      title: Text(
        _units[start]!,
        style: theme.textTheme.titleMedium!.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text('Unit ${n + 1}  ·  $built of ${end - start} rebuilt'),
      children: [
        for (int i = start; i < end; i++) _tile(i, dartLessons[i], next),
      ],
    );
  }

  Widget _note(String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(Icons.school_outlined, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 12),
      Expanded(
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(height: 1.5),
        ),
      ),
    ],
  );

  Widget _reviewPanel(List<DartLesson> ready) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Review queue · ${ready.length}',
            style: theme.textTheme.titleLarge!.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Solve without hints. Successful reviews return after 1, 3, 7, 14 and 30 days.',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final lesson in ready.take(
                showAllReviews ? ready.length : 2,
              ))
                OutlinedButton(
                  onPressed: () => _open(lesson, review: true),
                  child: Text('Review ${lesson.title}'),
                ),
              if (ready.length > 2)
                TextButton(
                  onPressed: () =>
                      setState(() => showAllReviews = !showAllReviews),
                  child: Text(
                    showAllReviews
                        ? 'Show fewer'
                        : 'All ${ready.length} reviews',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tile(int i, DartLesson lesson, DartLesson? next) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final current = next == lesson;
    final state = mark(lesson);
    final locked = !current && state == Milestone.newLesson;
    final status = switch (state) {
      Milestone.practiced => 'Resume rebuild',
      Milestone.rebuilt => 'Rebuilt · Replay',
      Milestone.mastered =>
        widget.progress.due(lesson.id)
            ? 'Mastered · Due now'
            : 'Mastered · ${reviewDate(context, widget.progress.nextReview(lesson.id)!)}',
      Milestone.newLesson => locked ? 'Locked' : 'Up next',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: current ? colors.primary : colors.outlineVariant,
            width: current ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          enabled: !locked,
          hint: locked ? 'Rebuild the previous lesson to unlock.' : null,
          child: InkWell(
            onTap: locked
                ? null
                : () => _open(lesson, review: state == Milestone.mastered),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: current
                        ? colors.primary
                        : colors.surfaceContainerHigh,
                    foregroundColor: current
                        ? colors.onPrimary
                        : colors.onSurfaceVariant,
                    child: state == Milestone.mastered
                        ? const Icon(Icons.done_all_rounded)
                        : Text(
                            '${i + 1}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              lesson.title,
                              style: theme.textTheme.titleMedium!.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              status,
                              style: theme.textTheme.labelMedium!.copyWith(
                                color: locked
                                    ? colors.onSurfaceVariant
                                    : colors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          lesson.overview,
                          style: theme.textTheme.bodyMedium!.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    locked
                        ? Icons.lock_outline_rounded
                        : Icons.chevron_right_rounded,
                    size: 20,
                    color: locked ? colors.onSurfaceVariant : colors.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small stack of voxels, painted locally so the path needs no network assets.
class _Voxels extends CustomPainter {
  const _Voxels();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 110, size.height / 84);
    final paint = Paint();
    void cube(double x, double y, Color top, Color left, Color right) {
      final center = Offset(x, y);
      void face(Color color, Offset b, Offset c, Offset d) {
        final path = Path()..moveTo(x, y);
        for (final v in [b, c, d]) {
          final p = center + v;
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path..close(), paint..color = color);
      }

      const a = Offset(-16, -8), b = Offset(16, -8), drop = Offset(0, 18);
      face(left, a, a + drop, drop);
      face(right, b, b + drop, drop);
      face(top, a, a + b, b);
    }

    void teal(double x, double y) =>
        cube(x, y, _mint, const Color(0xff45b9ab), const Color(0xff188684));
    teal(20, 46);
    teal(89, 46);
    teal(54, 64);
    cube(
      54,
      27,
      const Color(0xffffe3a9),
      const Color(0xffffb453),
      const Color(0xffe98a3c),
    );
  }

  @override
  bool shouldRepaint(_Voxels oldDelegate) => false;
}
