import 'package:aiof/features/exercises/presentation/widgets/exercise_card.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  testWidgets('renders identity and forwards taps', (tester) async {
    final db = await seededTestDb();
    addTearDown(db.close);
    final exercise = (await db.exerciseDao.getAll())
        .firstWhere((e) => e.name == 'Barbell Bench Press');

    var tapped = false;
    await tester.pumpWidget(testHarness(
      ExerciseCard(exercise: exercise, onTap: () => tapped = true),
    ));

    expect(find.text('Barbell Bench Press'), findsOneWidget);
    expect(find.text('Chest'), findsWidgets); // primary muscle label
    expect(find.text('Barbell'), findsWidgets); // equipment label

    await tester.tap(find.text('Barbell Bench Press'));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });
}
