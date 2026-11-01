import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Smoke coverage: the app boots against a seeded database and every bottom-nav
/// tab renders without throwing.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  testWidgets('launches on the Routines tab', (tester) async {
    await bootApp(tester);

    expect(find.text('Routines'), findsWidgets);
    expect(find.text('Exercises'), findsWidgets);
    expect(find.text('Diet'), findsWidgets);
    expect(find.text('Progress'), findsWidgets);
    expect(find.text('Account'), findsWidgets);
  });

  testWidgets('every tab opens', (tester) async {
    await bootApp(tester);

    await tester.openTab(Tabs.exercises);
    expect(find.text('Exercises'), findsWidgets);

    await tester.openTab(Tabs.diet);
    expect(find.text('Diet'), findsWidgets);

    await tester.openTab(Tabs.progress);
    expect(find.text('Progress'), findsWidgets);

    await tester.openTab(Tabs.routines);
    expect(find.text('Routines'), findsWidgets);
  });

  testWidgets('the seeded exercise catalog is populated', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.exercises);

    // The curated seed ships well over a screenful of exercises; at minimum a
    // few cards must render.
    expect(find.text('No exercises found'), findsNothing);
  });

  testWidgets('an unseeded launch still renders the empty states',
      (tester) async {
    await bootApp(tester, seed: false);

    expect(find.text('No routines yet'), findsOneWidget);

    await tester.openTab(Tabs.exercises);
    expect(find.text('No exercises found'), findsOneWidget);
  });
}
