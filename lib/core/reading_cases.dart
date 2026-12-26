import 'course.dart';
import 'sources.dart';

/// Handwritten questions apply only to these bundled projects.
class ReadingCase {
  const ReadingCase({
    required this.id,
    required this.brief,
    required this.course,
    required this.roles,
    required this.questions,
  });

  final String id;
  final String brief;
  final Course course;
  final Map<String, String> roles;
  final List<ReadingQuestion> questions;
}

class ReadingQuestion {
  const ReadingQuestion({
    required this.title,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.explanation,
  });

  final String title;
  final String prompt;
  final List<String> options;
  final int answer;
  final String explanation;
}

// Keep each file within the excerpt around its focus line. A learner can then
// check the entire program using the same viewer as a personal import.
final readingCases = <ReadingCase>[
  ReadingCase(
    id: 'posters',
    brief:
        'A print shop needs a checkout total. Follow one order from '
        'the poster count to the amount on the receipt.',
    course: Course.build('Poster checkout', 'Built-in reading project', const [
      SourceFile('lib/main.dart', '''import 'checkout.dart';

void main() {
  const posters = 3;
  print(orderTotal(posters));
}'''),
      SourceFile('lib/checkout.dart', '''import 'prices.dart';

int orderTotal(int posters) {
  const delivery = 4;
  return printCost(posters) + delivery;
}'''),
      SourceFile('lib/prices.dart', '''int printCost(int posters) {
  return posters * 6;
}'''),
    ]),
    roles: const {
      'lib/main.dart': 'Starts the order and prints the total.',
      'lib/checkout.dart': 'Combines printing and delivery charges.',
      'lib/prices.dart': 'Calculates the cost of printing the posters.',
    },
    questions: const [
      ReadingQuestion(
        title: 'Find the price',
        prompt:
            'The shop changes its price per poster. Which file should '
            'you inspect first?',
        options: ['lib/checkout.dart', 'lib/prices.dart', 'lib/main.dart'],
        answer: 1,
        explanation:
            'The checkout asks prices.dart for the printing cost '
            'before adding delivery. Start there for a rate change.',
      ),
      ReadingQuestion(
        title: 'Predict the receipt',
        prompt:
            'The order has 3 posters at 6 coins each. Delivery costs '
            '4 coins per order. What total will the shop print?',
        options: ['18 coins', '30 coins', '22 coins'],
        answer: 2,
        explanation:
            'Printing costs 3 × 6 = 18 coins. One delivery adds 4, '
            'so the customer pays 22 coins.',
      ),
      ReadingQuestion(
        title: 'Offer pickup',
        prompt:
            'The same three posters should cost 18 coins at the counter '
            'and 22 when delivered. Which change keeps both totals right?',
        options: [
          'Charge the fee only for delivered orders',
          'Reduce the price of every poster by 4 coins',
          'Remove the fee from every order',
        ],
        answer: 0,
        explanation:
            'Give checkout the delivery choice. It can keep the '
            '18-coin printing cost and add 4 only for delivery.',
      ),
    ],
  ),
  ReadingCase(
    id: 'restock',
    brief:
        'A warehouse combines shelf counts into one stock alert. '
        'Trace a missed warning before opening the files.',
    course: Course.build('Stock alert', 'Built-in reading project', const [
      SourceFile('lib/main.dart', '''import 'stock.dart';
import 'alert.dart';
void main() {
  const shelves = [2, 0, 3];
  final units = totalStock(shelves);
  print(needsStock(units));
}'''),
      SourceFile('lib/stock.dart', '''int totalStock(List<int> shelves) {
  var units = 0;
  for (final n in shelves) units += n;
  return units;
}'''),
      SourceFile('lib/alert.dart', '''bool needsStock(int units) {
  return units < 5;
}'''),
    ]),
    roles: const {
      'lib/main.dart':
          'Passes the stock total to the alert and prints the result.',
      'lib/stock.dart': 'Adds the counts from all shelves.',
      'lib/alert.dart': 'Decides whether the total calls for a warning.',
    },
    questions: const [
      ReadingQuestion(
        title: 'Follow the handoff',
        prompt:
            'The two helper files never import each other. Where can '
            'you check which number reaches the warning rule?',
        options: ['lib/alert.dart', 'lib/stock.dart', 'lib/main.dart'],
        answer: 2,
        explanation:
            'Both imports start in main.dart. That file receives '
            'the total from stock.dart and passes it to alert.dart.',
      ),
      ReadingQuestion(
        title: 'Predict the warning',
        prompt:
            'Three shelves hold 2, 0 and 3 items. The current rule '
            'warns only when total stock is below 5. What happens?',
        options: [
          'No warning at a total of 5',
          'A warning because one shelf is empty',
          'A warning at a total of 5',
        ],
        answer: 0,
        explanation:
            'The total is 2 + 0 + 3 = 5. Exactly 5 is outside '
            'the current warning range, so the program prints false.',
      ),
      ReadingQuestion(
        title: 'Fix the missed alert',
        prompt:
            'The warehouse wants warnings at 4 and 5 items, but none '
            'at 6. The shelf totals are correct. What should change?',
        options: [
          'Warn whenever any shelf is empty',
          'Include 5 in the warning range',
          'Warn only at exactly 5 items',
        ],
        answer: 1,
        explanation:
            'Keep the shelf total intact. Change the alert to '
            'warn at 5 or fewer. That includes 4 and 5 and leaves 6 quiet.',
      ),
    ],
  ),
  ReadingCase(
    id: 'rental',
    brief:
        'A bike rental kiosk bills by time. Work out where it rounds '
        'a ride and how a new billing interval would affect the fare.',
    course: Course.build('Bike rental', 'Built-in reading project', const [
      SourceFile('lib/main.dart', '''import 'fare.dart';

void main() {
  const minutes = 61;
  print(rideFare(minutes));
}'''),
      SourceFile('lib/fare.dart', '''import 'intervals.dart';

int rideFare(int minutes) {
  const rate = 3;
  return startedPeriods(minutes) * rate;
}'''),
      SourceFile('lib/intervals.dart', '''int startedPeriods(int minutes) {
  const span = 30;
  return (minutes + span - 1) ~/ span;
}'''),
    ]),
    roles: const {
      'lib/main.dart': 'Supplies the ride duration and prints the fare.',
      'lib/fare.dart': 'Multiplies the number of periods by the rate.',
      'lib/intervals.dart': 'Rounds minutes up to whole billing periods.',
    },
    questions: const [
      ReadingQuestion(
        title: 'Locate the conversion',
        prompt:
            'The fare receives minutes but charges by period. '
            'Which file decides how many periods a ride uses?',
        options: ['lib/intervals.dart', 'lib/main.dart', 'lib/fare.dart'],
        answer: 0,
        explanation:
            'The fare asks intervals.dart for a period count. '
            'That is where a partial period becomes a whole one.',
      ),
      ReadingQuestion(
        title: 'Price a late return',
        prompt:
            'Each started 30-minute period costs 3 coins. '
            'How much does a 61-minute ride cost?',
        options: ['6 coins', '9 coins', '12 coins'],
        answer: 1,
        explanation:
            'Two periods cover 60 minutes. The extra minute '
            'starts a third period, so the fare is 3 × 3 = 9 coins.',
      ),
      ReadingQuestion(
        title: 'Shorten the interval',
        prompt:
            'The new policy charges 3 coins per started 15 minutes. '
            'A 15-minute ride should cost 3 and a 16-minute ride 6. '
            'Which change passes both checks?',
        options: [
          'Double the old rounded period count',
          'Keep 30-minute periods and double the rate',
          'Round in 15-minute periods and keep the rate',
        ],
        answer: 2,
        explanation:
            'The two rides used to share one period. Rounding '
            'in intervals.dart with a 15-minute span separates them '
            'into one and two periods before pricing.',
      ),
    ],
  ),
];
