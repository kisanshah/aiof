import 'package:aiof/core/di/injection.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/core/settings/settings.dart';
import 'package:aiof/features/body/data/body_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers body tracking: logging, the one-entry-per-day rule, unit conversion
/// at the display boundary, and deletion.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  Future<void> openBody(WidgetTester tester) async {
    await tester.openTab(Tabs.progress);
    await tester.tapText('Body measurements');
    expect(find.text('Body'), findsWidgets);
  }

  testWidgets('shows the empty state before anything is logged',
      (tester) async {
    await bootApp(tester);
    await openBody(tester);

    expect(find.text('Nothing logged yet'), findsOneWidget);
  });

  testWidgets('logs a bodyweight entry', (tester) async {
    await bootApp(tester);
    await openBody(tester);

    await tester.tapOn(find.byIcon(Icons.add).hitTestable());
    expect(find.textContaining('Bodyweight'), findsWidgets);

    await tester.enterTextAt(0, '82.5');
    await tester.tapText('Save');

    final series = await getIt<BodyRepository>()
        .series(MeasurementType.bodyweight);
    expect(series.points, hasLength(1));
    expect(series.points.first.valueMetric, closeTo(82.5, 0.01));
  });

  testWidgets('a second entry on the same day replaces the first',
      (tester) async {
    await bootApp(tester);
    final repo = getIt<BodyRepository>();

    await repo.log(type: MeasurementType.bodyweight, valueMetric: 80);
    await repo.log(type: MeasurementType.bodyweight, valueMetric: 81);

    final series = await repo.series(MeasurementType.bodyweight);
    expect(series.points, hasLength(1));
    expect(series.points.single.valueMetric, closeTo(81, 0.01));
  });

  testWidgets('imperial input is converted to metric on save', (tester) async {
    await bootApp(tester);
    await getIt<SettingsCubit>().setUnitSystem(UnitSystem.imperial);
    await tester.pumpAndSettle();

    await openBody(tester);
    await tester.tapOn(find.byIcon(Icons.add).hitTestable());

    // 180 lb ≈ 81.65 kg.
    await tester.enterTextAt(0, '180');
    await tester.tapText('Save');

    final series = await getIt<BodyRepository>()
        .series(MeasurementType.bodyweight);
    expect(series.points.single.valueMetric, closeTo(81.65, 0.1));
  });

  testWidgets('body fat percent is never unit-converted', (tester) async {
    await bootApp(tester);
    await getIt<SettingsCubit>().setUnitSystem(UnitSystem.imperial);

    final repo = getIt<BodyRepository>();
    await repo.log(type: MeasurementType.bodyFat, valueMetric: 18.4);

    final series = await repo.series(MeasurementType.bodyFat);
    expect(series.points.single.valueMetric, closeTo(18.4, 0.001));
  });

  testWidgets('the chart renders a multi-point series', (tester) async {
    await bootApp(tester);
    final repo = getIt<BodyRepository>();
    final today = DateTime.now();

    for (var i = 6; i >= 0; i--) {
      await repo.log(
        type: MeasurementType.bodyweight,
        valueMetric: 80 + i.toDouble(),
        day: today.subtract(Duration(days: i)),
      );
    }

    await openBody(tester);

    final series = await repo.series(MeasurementType.bodyweight);
    expect(series.points, hasLength(7));
    expect(find.text('No data'), findsNothing);
  });

  testWidgets('an entry can be deleted', (tester) async {
    await bootApp(tester);
    final repo = getIt<BodyRepository>();
    await repo.log(type: MeasurementType.bodyweight, valueMetric: 79);

    await openBody(tester);
    await tester.drag(find.text('Entries'), const Offset(0, -200));
    await tester.pumpAndSettle();

    // Swipe the row away, then confirm.
    await tester.drag(
      find.textContaining('79').first,
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delete entry?'), findsOneWidget);
    await tester.tapText('Delete');

    final series = await repo.series(MeasurementType.bodyweight);
    expect(series.points, isEmpty);
  });

  testWidgets('switching measurement type changes the charted series',
      (tester) async {
    await bootApp(tester);
    final repo = getIt<BodyRepository>();
    await repo.log(type: MeasurementType.bodyweight, valueMetric: 80);
    await repo.log(type: MeasurementType.waist, valueMetric: 84);

    await openBody(tester);
    await tester.tapText('Waist');

    expect(find.text('Nothing logged yet'), findsNothing);
  });
}
