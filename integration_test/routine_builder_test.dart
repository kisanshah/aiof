import 'package:aiof/features/exercises/presentation/widgets/exercise_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers PRD 2.2 end-to-end: build a routine from the catalog, persist it, and
/// confirm it survives a reload of the list.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  /// Walks the "New Routine" flow and saves a template named [name] containing
  /// the first [exerciseCount] exercises offered by the picker.
  Future<void> createRoutine(
    WidgetTester tester, {
    required String name,
    int exerciseCount = 2,
  }) async {
    await tester.tapText('Create your first routine');

    expect(find.text('New Routine'), findsOneWidget);
    await tester.enterTextAt(0, name);

    await tester.tapText('Add exercises');
    expect(find.text('Add Exercises'), findsOneWidget);

    for (var i = 0; i < exerciseCount; i++) {
      await tester.tapOn(find.byType(ExerciseCard).at(i));
    }
    // The picker's confirm button is labelled "Add N exercises".
    await tester.tapOn(find.textContaining('Add $exerciseCount exercise'));

    await tester.tapText('Save Routine');
  }

  testWidgets('creates a routine and lists it', (tester) async {
    await bootApp(tester);

    await createRoutine(tester, name: 'Push Day');

    expect(find.text('Push Day'), findsOneWidget);
    expect(find.text('No routines yet'), findsNothing);
  });

  testWidgets('a saved routine survives a tab round-trip', (tester) async {
    await bootApp(tester);
    await createRoutine(tester, name: 'Pull Day');

    await tester.openTab(Tabs.progress);
    await tester.openTab(Tabs.routines);

    expect(find.text('Pull Day'), findsOneWidget);
  });

  testWidgets('deletes a routine after confirmation', (tester) async {
    await bootApp(tester);
    await createRoutine(tester, name: 'Leg Day');

    await tester.longPress(find.text('Leg Day'));
    await tester.pumpAndSettle();

    expect(find.text('Delete routine?'), findsOneWidget);
    await tester.tapText('Delete');

    expect(find.text('Leg Day'), findsNothing);
    expect(find.text('No routines yet'), findsOneWidget);
  });

  testWidgets('an empty routine name blocks the save', (tester) async {
    await bootApp(tester);

    await tester.tapText('Create your first routine');
    await tester.tapText('Save Routine');

    // Still on the editor — the routine list never appears behind it.
    expect(find.text('New Routine'), findsOneWidget);
  });
}
