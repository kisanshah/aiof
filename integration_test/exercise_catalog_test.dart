import 'package:aiof/features/exercises/presentation/widgets/exercise_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers the reusable exercise library: search, filtering, the detail sheet
/// and creating a custom exercise.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  testWidgets('the catalog lists seeded exercises', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    expect(find.byType(ExerciseCard), findsWidgets);
    expect(find.text('No exercises found'), findsNothing);
  });

  testWidgets('search narrows the list', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    final before = tester.widgetList(find.byType(ExerciseCard)).length;
    await tester.enterTextAt(0, 'bench');

    final after = tester.widgetList(find.byType(ExerciseCard)).length;
    expect(after, lessThanOrEqualTo(before));
    expect(after, greaterThan(0));
  });

  testWidgets('a nonsense search shows the empty state', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    await tester.enterTextAt(0, 'zzzzqqq');

    expect(find.text('No exercises found'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('clearing filters restores the full list', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    await tester.enterTextAt(0, 'zzzzqqq');
    await tester.tapText('Clear filters');

    expect(find.byType(ExerciseCard), findsWidgets);
  });

  testWidgets('tapping a card opens the detail sheet', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    await tester.tapOn(find.byType(ExerciseCard).first);

    // The detail sheet surfaces the execution guidance.
    expect(find.textContaining('Equipment'), findsWidgets);
  });

  testWidgets('a custom exercise can be created and is findable',
      (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    await tester.tapText('Create exercise');
    expect(find.text('New Exercise'), findsOneWidget);

    await tester.enterTextAt(0, 'Landmine Press');
    await tester.tapText('Target muscle');
    await tester.tapText('Chest');
    await tester.tapText('Create exercise');

    await tester.enterTextAt(0, 'Landmine');
    expect(find.text('Landmine Press'), findsWidgets);
  });
}
