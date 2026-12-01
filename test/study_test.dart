import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unai/core/course.dart';
import 'package:unai/study.dart';

void main() {
  testWidgets(
    'a learner retries, repairs, rebuilds and extends without a network or model',
    (tester) async {
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => LessonScreen(
                      lesson: voxelWorkshop().lessons.first,
                      onComplete: () async {
                        completed = true;
                      },
                    ),
                  ),
                ),
                child: const Text('Open workshop'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(String caption) async {
        final button = find.text(caption);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      Future<void> answer(String value, String button) async {
        await tester.enterText(find.byType(TextField), value);
        await tap(button);
      }

      await tap('Open workshop');
      await tap('Start practice');
      await answer('99', 'Check answer');
      expect(find.textContaining('try again'), findsOneWidget);
      await answer('12', 'Check answer');
      expect(find.text('Fix a broken calculation'), findsOneWidget);
      await answer('logs * 4', 'Check answer');
      expect(find.text('Rebuild the calculation'), findsOneWidget);
      await answer('4 * logs', 'Check answer');
      expect(find.text('Change the rule'), findsOneWidget);
      await answer('logs * 4', 'Check and finish');
      expect(completed, isFalse);
      await answer('logs * 4 + 1', 'Check and finish');
      expect(completed, isTrue);
      expect(find.text('Open workshop'), findsOneWidget);
    },
  );
}
