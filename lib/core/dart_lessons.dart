/// The checker calls only this trusted rule with its own integer samples.
class DartTask {
  const DartTask({
    required this.name,
    required this.inputs,
    required this.prompt,
    required this.expected,
  });

  final String name;
  final List<String> inputs;
  final String prompt;
  final int Function(List<int>) expected;

  String get signature =>
      'int $name(${inputs.map((input) => 'int $input').join(', ')})';
}

class DartLesson {
  const DartLesson({
    required this.id,
    required this.title,
    required this.overview,
    required this.plan,
    required this.example,
    required this.walkthrough,
    required this.hints,
    required this.practice,
    required this.review,
  });

  /// Stable across copy edits. Change this if the assessed skill changes.
  final String id;
  final String title;
  final String overview;
  final String plan;
  final String example;
  final String walkthrough;
  final List<String> hints;
  final DartTask practice;
  final DartTask review;
}

final dartLessons = <DartLesson>[
  DartLesson(
    id: 'planks',
    title: 'Cut planks',
    overview: 'Write a function that turns one count into another.',
    plan:
        'A function is a named rule. Give it a count of logs. Each log '
        'yields the same number of planks. The result is a count of planks '
        'you can pass to the next step.',
    example: 'int cutTiles(int slabs) => slabs * 2;',
    walkthrough:
        'Read the header first. The first int says the result is '
        'an integer. The function is named cutTiles. Inside the parentheses, '
        'int slabs names one integer input.\n\n'
        'The arrow => returns the value of the expression that follows. '
        'The * multiplies and the semicolon ends the rule. '
        'With 3 slabs, 3 × 2 gives 6 tiles.',
    hints: const [
      'Picture two logs side by side. How many sets of planks do you get?',
      'One factor stays fixed. Use the input name for the factor that changes.',
    ],
    practice: DartTask(
      name: 'craftPlanks',
      inputs: const ['logs'],
      prompt: 'Each log makes 4 planks. Return the total number of planks.',
      expected: (v) => v[0] * 4,
    ),
    review: DartTask(
      name: 'makeTorches',
      inputs: const ['sticks'],
      prompt: 'You make 3 torches per stick. Return the total torch count.',
      expected: (v) => v[0] * 3,
    ),
  ),
  DartLesson(
    id: 'stock',
    title: 'Update stock',
    overview: 'Give two inputs different jobs in one function.',
    plan:
        'Start with the blocks in storage and the blocks you picked up. '
        'Keep both counts separate until you know how they change the stock. '
        'Return the new total.',
    example: 'int woodLeft(int logs, int used) {\n  return logs - used;\n}',
    walkthrough:
        'A comma separates the two inputs. The first count is '
        'what you had, the second is what you spent. With 7 logs and 2 used, '
        'subtraction leaves 5. Use + when a count grows.\n\n'
        'The braces enclose the body. The word return sends the result back. '
        'A short rule like this can also use the arrow form.',
    hints: const [
      'Imagine an empty store. Where should every block you just found go?',
      'Try starting with 3 and picking up 2. Choose the operation that keeps '
          'all 5 blocks, then use both input names.',
    ],
    practice: DartTask(
      name: 'storeBlocks',
      inputs: const ['stored', 'pickedUp'],
      prompt:
          'Keep every stored block and every block picked up. '
          'Return the new total.',
      expected: (v) => v[0] + v[1],
    ),
    review: DartTask(
      name: 'netChange',
      inputs: const ['found', 'spent'],
      prompt:
          'Return the change in gems this turn. Gems found increase '
          'the count and gems spent decrease it. A loss is negative.',
      expected: (v) => v[0] - v[1],
    ),
  ),
  DartLesson(
    id: 'clay',
    title: 'Mix clay',
    overview: 'Group the counts that belong together before multiplying.',
    plan:
        'You have red clay and gray clay. Both colors give the same '
        'number of bricks per lump. Count all the lumps first, then turn '
        'the whole batch into bricks.',
    example: 'int seeds(int pears, int apples) =>\n    (pears + apples) * 2;',
    walkthrough:
        'With 2 pears and 3 apples, the parentheses give 5 fruits '
        'first. At 2 seeds each that makes 10 seeds.\n\n'
        'Dart multiplies before it adds. Without the parentheses only the '
        'apples would be doubled, giving 8.',
    hints: const [
      'Check two batches, one with only red clay and one with only gray. '
          'Each color should give the same yield.',
      'Which part of your calculation counts all the clay? '
          'Put parentheses around that part.',
    ],
    practice: DartTask(
      name: 'makeBricks',
      inputs: const ['red', 'gray'],
      prompt:
          'Each lump of red or gray clay makes 3 bricks. '
          'Return the total number of bricks.',
      expected: (v) => (v[0] + v[1]) * 3,
    ),
    review: DartTask(
      name: 'collectPlanks',
      inputs: const ['stored', 'logs'],
      prompt:
          'You have planks in storage. Cut 4 new planks per log. '
          'Return the total number of planks after cutting.',
      expected: (v) => v[0] + v[1] * 4,
    ),
  ),
  DartLesson(
    id: 'bonus',
    title: 'Earn a bonus',
    overview: 'Choose between two results using a threshold.',
    plan:
        'Count the crates in a shipment. Decide whether the count '
        'qualifies for a bonus, then return the reward for that case. '
        'Check what happens exactly at the cutoff.',
    example: 'int coins(int gems) => gems >= 3 ? 5 : 1;',
    walkthrough:
        'The comparison >= asks “at least?” and gives true or '
        'false. The value after ? is for true. The value after : is for '
        'false.\n\n'
        'With 2 gems you get 1 coin. With exactly 3 you get 5 coins. '
        'Use > for “more than” to exclude the cutoff itself.',
    hints: const [
      'Compare a shipment of 4 with a shipment of 5. Which earns the bonus?',
      'Pick a comparison that includes the cutoff. Decide which reward '
          'belongs after the question mark.',
    ],
    practice: DartTask(
      name: 'crateBonus',
      inputs: const ['crates'],
      prompt:
          'Return 2 bonus coins for a shipment of at least 5 crates. '
          'Otherwise return 0.',
      expected: (v) => v[0] >= 5 ? 2 : 0,
    ),
    review: DartTask(
      name: 'lightCost',
      inputs: const ['depth'],
      prompt:
          'A tunnel deeper than 8 blocks needs 3 torches. '
          'All other tunnels need 1. Return the torch count.',
      expected: (v) => v[0] > 8 ? 3 : 1,
    ),
  ),
  DartLesson(
    id: 'crate',
    title: 'Pack a crate',
    overview: 'Combine a calculation and a choice to enforce a limit.',
    plan:
        'Count the blocks already in the crate and the new ones. '
        'Compare their total with the capacity. Return the number that '
        'fits and leave any overflow outside.',
    example:
        'int fuel(int left, int added) =>\n'
        '    left + added > 6 ? 6 : left + added;',
    walkthrough:
        'Dart adds before comparing. With 2 units left and 3 '
        'added, the total is 5, so the last expression returns 5. '
        'With 4 left and 3 added, the total is 7, so the tank holds 6.\n\n'
        'Either branch can return a calculation. The comparison decides '
        'which one to use.',
    hints: const [
      'Try 7 blocks already packed and 6 new ones. Neither count alone '
          'tells you the crate is full.',
      'One outcome is fixed by the capacity. The other should change '
          'when either count changes.',
    ],
    practice: DartTask(
      name: 'packBlocks',
      inputs: const ['held', 'found'],
      prompt:
          'The crate holds at most 12 blocks. Combine blocks held '
          'and blocks found. Return how many fit, up to 12.',
      expected: (v) => v[0] + v[1] > 12 ? 12 : v[0] + v[1],
    ),
    review: DartTask(
      name: 'missingBlocks',
      inputs: const ['goal', 'held'],
      prompt:
          'Return how many more blocks you need to reach the goal. '
          'If you already hold enough, return 0.',
      expected: (v) => v[0] > v[1] ? v[0] - v[1] : 0,
    ),
  ),
];
