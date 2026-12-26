import 'dart_check.dart';

/// The checker calls only this trusted rule with its own integer samples.
class DartTask {
  const DartTask({
    required this.name,
    required this.inputs,
    required this.prompt,
    required this.expected,
    this.listInput = false,
    this.requiredFeatures = const {},
  });

  final String name;
  final List<String> inputs;
  final String prompt;

  /// For scalar tasks the arguments are packed in declaration order. For a
  /// list task the sample itself is passed to the rule, including empty lists.
  final int Function(List<int>) expected;
  final bool listInput;
  final Set<DartFeature> requiredFeatures;

  String get signature => listInput
      ? 'int $name(List<int> ${inputs.single})'
      : 'int $name(${inputs.map((input) => 'int $input').join(', ')})';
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

  bool get body => practice.requiredFeatures.isNotEmpty;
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
  DartLesson(
    id: 'recipe',
    title: 'Price a recipe',
    overview: 'Name an intermediate result with a local integer variable.',
    plan:
        'The carpenter buys logs and nails, then pays a single workshop '
        'fee. First work out the cost of the materials. Give that subtotal '
        'a name so you can use it when you add the fee.',
    example: '''int stoneCost(int packs) {
  final int stones = packs * 3;
  return stones * 2;
}''',
    walkthrough:
        'A local variable lives inside the braces where you declare '
        'it. The = stores the value on the right. The type int says stones '
        'holds an integer. The word final means you can assign it only once.\n\n'
        'With 4 packs, the first line stores 12 stones. At 2 coins each, '
        'the return line gives 24 coins. Each call gets fresh locals.',
    hints: const [
      'What would the receipt show before the workshop adds its fee?',
      'Try an order with two logs and one nail. The fee appears once '
          'on the receipt, even when you buy several items.',
    ],
    practice: DartTask(
      name: 'recipePrice',
      inputs: const ['logs', 'nails'],
      prompt:
          'Logs cost 3 coins each and nails cost 2 each. Store the '
          'materials cost in a local int. Return that cost plus a flat '
          '5 coins, even on an empty order.',
      requiredFeatures: const {DartFeature.local},
      expected: (v) => v[0] * 3 + v[1] * 2 + 5,
    ),
    review: DartTask(
      name: 'tileBalance',
      inputs: const ['packs', 'used'],
      prompt:
          'Each pack has 6 tiles. Store the unpacked tile count in a '
          'local int. Return the balance after use. A shortage is negative.',
      requiredFeatures: const {DartFeature.local},
      expected: (v) => v[0] * 6 - v[1],
    ),
  ),
  DartLesson(
    id: 'ready',
    title: 'Check supplies',
    overview: 'Store a yes or no answer in a boolean variable.',
    plan:
        'The builder starts only when there are enough beams for every '
        'wall. First decide whether the supplies cover the whole order. '
        'Use that decision to choose how many walls to build.',
    example: '''int entryFee(int badges) {
  final bool free = badges >= 2;
  return free ? 0 : 5;
}''',
    walkthrough:
        'A bool holds either true or false. The comparison asks '
        'whether the visitor has at least two badges. The variable free '
        'stores that answer.\n\n'
        'With 2 badges, free is true and the fee is 0. With 1 badge, '
        'free is false and the fee is 5. The function still returns an int.',
    hints: const [
      'For three walls, how many beams would be just enough?',
      'Give the decision a name. Test it with exactly enough supplies '
          'and again with one beam missing.',
    ],
    practice: DartTask(
      name: 'buildWalls',
      inputs: const ['beams', 'walls'],
      prompt:
          'Each wall needs 3 beams. Store in a bool whether you can '
          'build every requested wall. Return the requested wall count '
          'if you can, otherwise 0.',
      requiredFeatures: const {DartFeature.boolean},
      expected: (v) => v[0] >= v[1] * 3 ? v[1] : 0,
    ),
    review: DartTask(
      name: 'sellSpare',
      inputs: const ['stock', 'reserved'],
      prompt:
          'Use a bool to decide whether you have more stock than '
          'you reserved. Return the number of spare items you can sell, '
          'or 0 if there are none.',
      requiredFeatures: const {DartFeature.boolean},
      expected: (v) => v[0] > v[1] ? v[0] - v[1] : 0,
    ),
  ),
  DartLesson(
    id: 'balance',
    title: 'Track a balance',
    overview: 'Update a running value as events happen in order.',
    plan:
        'Open the shop with a starting balance. A sale brings in coins. '
        'Rent takes coins out. Follow the same balance through both events '
        'and report the closing amount.',
    example: '''int water(int tanks) {
  int liters = tanks * 5;
  liters -= 2;
  liters += 1;
  return liters;
}''',
    walkthrough:
        'An int declared without final can change. Each statement '
        'finishes before the next begins. The operator -= subtracts from '
        'the current value and += adds to it.\n\n'
        'Starting with 2 tanks gives 10 liters. After a leak there are 8. '
        'After a refill there are 9. Assigning with = replaces the value '
        'entirely.',
    hints: const [
      'Trace one day with no sales. Which transaction still changes the balance?',
      'Start the balance with coins you already own. Which event depends on '
          'the number sold and which happens only once?',
    ],
    practice: DartTask(
      name: 'closeShop',
      inputs: const ['coins', 'sold'],
      prompt:
          'Start with your coins. Earn 3 per item sold, then pay 4 '
          'in rent. Update a local int and return the closing balance. '
          'Debt is negative.',
      requiredFeatures: const {DartFeature.local, DartFeature.update},
      expected: (v) => v[0] + v[1] * 3 - 4,
    ),
    review: DartTask(
      name: 'toolCharge',
      inputs: const ['charge', 'hits'],
      prompt:
          'Each hit drains 2 units of charge. Update a local int '
          'and return the remaining charge, with a minimum of 0.',
      requiredFeatures: const {DartFeature.local, DartFeature.update},
      expected: (v) => v[0] >= 2 * v[1] ? v[0] - 2 * v[1] : 0,
    ),
  ),
  DartLesson(
    id: 'toll',
    title: 'Set a toll',
    overview: 'Choose which statements run with an if and an else.',
    plan:
        'The gatekeeper charges a base toll for a convoy. A large '
        'convoy earns a discount. A small one pays an escort fee. '
        'Apply just one adjustment, then collect the result.',
    example: '''int stamina(int steps) {
  int energy = 10;
  if (steps > 5) {
    energy -= 3;
  } else {
    energy -= 1;
  }
  return energy;
}''',
    walkthrough:
        'Put a true or false test in parentheses after if. '
        'When it is true, the first block runs. Otherwise the else block '
        'runs. You can omit else when the other case needs no change.\n\n'
        'At 5 steps the test is false and 9 energy remains. At 6 steps '
        'it is true and 7 remains. The final return runs either way.',
    hints: const [
      'Calculate the basic toll before considering either adjustment.',
      'Trace convoys of three and four carts. Only one should get '
          'the discount. Is your return after both possible adjustments?',
    ],
    practice: DartTask(
      name: 'gateToll',
      inputs: const ['carts'],
      prompt:
          'The toll starts at 3 coins per cart. Use an if to update '
          'the toll. With at least 4 carts subtract 2 coins once. '
          'Otherwise add 1 coin once, even for zero carts. Return the toll.',
      requiredFeatures: const {DartFeature.branch, DartFeature.update},
      expected: (v) => v[0] * 3 + (v[0] >= 4 ? -2 : 1),
    ),
    review: DartTask(
      name: 'buyLogs',
      inputs: const ['coins', 'logs'],
      prompt:
          'Logs cost 4 coins each. Use an if to update your balance '
          'only when you can pay for all the logs. Return the coins left '
          'after the attempt.',
      requiredFeatures: const {DartFeature.branch, DartFeature.update},
      expected: (v) => v[0] >= 4 * v[1] ? v[0] - 4 * v[1] : v[0],
    ),
  ),
  DartLesson(
    id: 'slots',
    title: 'Count slots',
    overview: 'Use the length of a list to count entries.',
    plan:
        'Every crate takes one slot on a shelf. A tag on each crate '
        'shows how many items are inside. To find the empty slots, '
        'count the tags. Even a tag showing zero takes up a slot.',
    example: '''int labels(List<int> boxes) {
  return boxes.length * 2;
}''',
    walkthrough:
        'A List<int> holds an ordered sequence of integers. '
        'The property .length counts entries. With [8, 0, 3], there '
        'are 3 boxes and each needs 2 labels, so the result is 6.\n\n'
        'An empty list is written []. Its length is 0. A list with one '
        'empty box, [0], has length 1.',
    hints: const [
      'Compare an empty shelf with a shelf holding one empty crate. '
          'How many slots would each leave?',
      'Try seven crates on the shelf. If more crates arrive than fit, '
          'what is the smallest sensible count of free slots?',
    ],
    practice: DartTask(
      name: 'freeSlots',
      inputs: const ['crates'],
      listInput: true,
      prompt:
          'A shelf has 6 slots. Each crate uses one slot, even if '
          'empty. Use the list length to return the free slots. '
          'Return 0 if all slots are taken.',
      requiredFeatures: const {DartFeature.length},
      expected: (v) => v.length < 6 ? 6 - v.length : 0,
    ),
    review: DartTask(
      name: 'cartFee',
      inputs: const ['loads'],
      listInput: true,
      prompt:
          'Use the list length to bill 2 coins per load plus a '
          'single booking fee of 3 coins. An empty list costs nothing. '
          'Return the bill.',
      requiredFeatures: const {DartFeature.length},
      expected: (v) => v.isEmpty ? 0 : v.length * 2 + 3,
    ),
  ),
  DartLesson(
    id: 'queue',
    title: 'Inspect the queue',
    overview: 'Check the length before reading a position in a list.',
    plan:
        'The noticeboard shows a queue of orders, oldest first. '
        'Decide whether an order exists before reading its size. '
        'Have a fallback ready when the queue is empty.',
    example: '''int oldest(List<int> orders) {
  return orders.length > 0
      ? orders[0]
      : 0;
}''',
    walkthrough:
        'Positions start at 0. In [7, 4, 9], orders[0] reads 7 '
        'and orders[2] reads 9. The length is 3, so position 3 would '
        'be outside the list.\n\n'
        'Only the chosen side of a conditional runs. For [], the test '
        'is false. The function returns 0 without trying to read an order.',
    hints: const [
      'Write the position numbers beneath three orders. Which position '
          'holds the newest one? Repeat with only one order.',
      'How does the final position compare with the length? '
          'Check that your calculation is used only when an order exists.',
    ],
    practice: DartTask(
      name: 'newest',
      inputs: const ['orders'],
      listInput: true,
      prompt:
          'Orders are listed oldest first. Check the length and '
          'use an index to return the newest order size. '
          'Return 0 for an empty queue.',
      requiredFeatures: const {DartFeature.length, DartFeature.indexing},
      expected: (v) => v.isEmpty ? 0 : v.last,
    ),
    review: DartTask(
      name: 'secondBid',
      inputs: const ['bids'],
      listInput: true,
      prompt:
          'Check the length and use an index to return the second '
          'bid in arrival order. Return 0 if fewer than two bids arrived.',
      requiredFeatures: const {DartFeature.length, DartFeature.indexing},
      expected: (v) => v.length < 2 ? 0 : v[1],
    ),
  ),
  DartLesson(
    id: 'haul',
    title: 'Total a haul',
    overview: 'Visit every entry with a for-in loop and keep a running total.',
    plan:
        'A convoy brings a different number of carts each day. '
        'Start with nothing unloaded. Visit each cart once, add its load '
        'to the running count, then report the total after the last cart.',
    example: '''int tiles(List<int> packs) {
  int total = 0;
  for (int pairs in packs) {
    total += pairs * 2;
  }
  return total;
}''',
    walkthrough:
        'A for-in loop gives pairs the next list value each time '
        'through the braces. The variable total lives outside the loop, '
        'so it keeps its value between visits. This is an accumulator.\n\n'
        'For [2, 1, 3], each pair gives two tiles. The total goes from 0 '
        'to 4, then 6, then 12. For [], the loop runs zero times and '
        'the starting value survives.',
    hints: const [
      'Try carts carrying 2 and 5 blocks. Which number should the second '
          'cart add to?',
      'If the total starts over on each visit, where could you put its '
          'declaration so it runs only once?',
    ],
    practice: DartTask(
      name: 'unload',
      inputs: const ['carts'],
      listInput: true,
      prompt:
          'Each number is the block count on one cart. '
          'Use a for-in loop to update a running total. Return all blocks '
          'delivered, or 0 if no carts arrived.',
      requiredFeatures: const {DartFeature.loop, DartFeature.update},
      expected: (v) => v.fold(0, (total, n) => total + n),
    ),
    review: DartTask(
      name: 'bridgeGap',
      inputs: const ['loads'],
      listInput: true,
      prompt:
          'A bridge needs 20 tiles. Each load supplies some tiles. '
          'Use a for-in loop to update a running count and return how '
          'many tiles are still missing. Extra tiles leave a gap of 0.',
      requiredFeatures: const {DartFeature.loop, DartFeature.update},
      expected: (v) {
        final total = v.fold<int>(0, (sum, n) => sum + n);
        return total >= 20 ? 0 : 20 - total;
      },
    ),
  ),
  DartLesson(
    id: 'filter',
    title: 'Filter stacks',
    overview: 'Decide which entries should change a running value.',
    plan:
        'Only large stacks qualify for bulk storage. Inspect each stack '
        'and count the ones that qualify. A stack earns a single tally '
        'mark regardless of how many blocks it contains.',
    example: '''int scraps(List<int> piles) {
  int saved = 0;
  for (int size in piles) {
    if (size < 3) {
      saved += size;
    }
  }
  return saved;
}''',
    walkthrough:
        'The if runs once per pile. Only small piles contribute '
        'to saved. For [2, 5, 1], the first pile adds 2, the middle '
        'one adds nothing and the last adds 1. That saves 3 blocks.\n\n'
        'The test decides which piles qualify. The update decides '
        'whether you measure blocks or piles.',
    hints: const [
      'Try two large stacks with different sizes. How many tally marks '
          'will the pair earn?',
      'Think about a stack exactly at the cutoff. Which block of code '
          'should it enter, and how much should that change the tally?',
    ],
    practice: DartTask(
      name: 'bulkCount',
      inputs: const ['stacks'],
      listInput: true,
      prompt:
          'Count stacks containing at least 5 blocks. Use an if '
          'inside a for-in loop to update the count. Return 0 when '
          'none qualify.',
      requiredFeatures: _conditionalLoop,
      expected: (v) => v.where((n) => n >= 5).length,
    ),
    review: DartTask(
      name: 'topUp',
      inputs: const ['bins'],
      listInput: true,
      prompt:
          'Every bin should contain at least 4 blocks. Use a for-in '
          'loop and an if to add up the blocks needed to fill short bins. '
          'Return the total needed. Leave surplus blocks in place.',
      requiredFeatures: _conditionalLoop,
      expected: (v) => v.fold(0, (total, n) => total + (n < 4 ? 4 - n : 0)),
    ),
  ),
  DartLesson(
    id: 'peak',
    title: 'Find the largest stack',
    overview: 'Keep a record of the best value seen so far.',
    plan:
        'The warehouse needs a lift strong enough for its heaviest '
        'stack. As you check each stack, keep the largest weight seen '
        'so far. An empty warehouse needs no lifting capacity.',
    example: '''int smallest(List<int> bins) {
  int low = bins.length > 0 ? bins[0] : 0;
  for (int n in bins) {
    if (n < low) {
      low = n;
    }
  }
  return low;
}''',
    walkthrough:
        'For [8, 3, 7], the first value sets the record at 8. '
        'The 3 replaces it and the 7 leaves it alone. For [], the fallback '
        'gives 0 and the loop never runs.\n\n'
        'Starting a minimum at 0 would give the wrong answer for [8, 3, 7]. '
        'Choose a starting value that makes sense for the record you want.',
    hints: const [
      'All weights are zero or greater. What value works before you '
          'have seen any stack?',
      'Trace [8, 3, 7]. Ask after each visit whether that stack needs '
          'a stronger lift than any earlier stack.',
    ],
    practice: DartTask(
      name: 'liftLimit',
      inputs: const ['weights'],
      listInput: true,
      prompt:
          'All weights are nonnegative. Use a for-in loop and an if '
          'to keep the heaviest weight seen. Return that weight, '
          'or 0 for an empty list.',
      requiredFeatures: _conditionalLoop,
      expected: (v) => v.fold(0, (best, n) => n > best ? n : best),
    ),
    review: DartTask(
      name: 'priceSpread',
      inputs: const ['bids'],
      listInput: true,
      prompt:
          'Use one for-in loop and if statements to track both the '
          'highest and lowest bid. Return their difference. An empty list '
          'or a single bid has a spread of 0.',
      requiredFeatures: _conditionalLoop,
      expected: (v) {
        if (v.isEmpty) return 0;
        final sorted = v.toList()..sort();
        return sorted.last - sorted.first;
      },
    ),
  ),
  DartLesson(
    id: 'dispatch',
    title: 'Ship an order',
    overview: 'Build a shipping rule where each choice changes the next one.',
    plan:
        'A cart has limited space. Visit the waiting stacks in order. '
        'Take a whole stack if it fits. Otherwise leave it and keep looking. '
        'The load after one decision becomes the starting point for the next.',
    example: '''int wallet(List<int> prices) {
  int left = 10;
  for (int price in prices) {
    if (price <= left) {
      left -= price;
    }
  }
  return left;
}''',
    walkthrough:
        'Start with 10 coins and prices [7, 5, 2]. The first '
        'purchase leaves 3. The next price is too high, so 3 coins remain. '
        'The last purchase leaves 1.\n\n'
        'The test reads the current balance each time. Comparing every '
        'price with the original budget would let you overspend. '
        'Skipping an item still lets you visit the next one.',
    hints: const [
      'Try stacks of 8, 6 and 3 blocks. After loading the first, '
          'which later stack still fits?',
      'Compare the possible new load with the limit before changing '
          'your running total. What happens when the cart would fill exactly?',
    ],
    practice: DartTask(
      name: 'shipOrder',
      inputs: const ['stacks'],
      listInput: true,
      prompt:
          'Load an empty cart with room for 12 blocks. Visit stacks '
          'in order. Take each whole stack that fits and skip the others. '
          'Use a for-in loop, an if and a running total. Return the number '
          'of blocks loaded.',
      requiredFeatures: _conditionalLoop,
      expected: (v) {
        var space = 12;
        for (final n in v) {
          if (n <= space) space -= n;
        }
        return 12 - space;
      },
    ),
    review: DartTask(
      name: 'dispatchPay',
      inputs: const ['orders'],
      listInput: true,
      prompt:
          'Fill orders in order from 15 blocks of stock. Skip any '
          'order you cannot fill in full. An order of zero earns nothing. '
          'Each filled positive order earns 2 coins plus 1 per block. '
          'Use a for-in loop, an if and a running balance. Return the coins earned.',
      requiredFeatures: _conditionalLoop,
      expected: (v) {
        var stock = 15;
        var filled = 0;
        for (final n in v) {
          if (n > 0 && n <= stock) {
            stock -= n;
            filled++;
          }
        }
        return 15 - stock + 2 * filled;
      },
    ),
  ),
];

const _conditionalLoop = {
  DartFeature.local,
  DartFeature.loop,
  DartFeature.branch,
  DartFeature.update,
};
