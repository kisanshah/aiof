import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/workout/domain/active_models.dart';
import 'package:aiof/features/workout/presentation/cubit/active_workout_cubit.dart';
import 'package:aiof/features/workout/presentation/widgets/live_set_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';

import '../helpers/test_helpers.dart';

void main() {
  /// Builds a row with every collaborator defaulted, so each test only states
  /// the part it cares about.
  Widget row(
    ActiveSet set, {
    TrackingType tracking = TrackingType.weightReps,
    VoidCallback? onToggleComplete,
    ValueChanged<double?>? onWeight,
    ValueNotifier<SetTimerState?>? setTimer,
    VoidCallback? onStartTimer,
    VoidCallback? onStopTimer,
  }) {
    return testHarness(LiveSetRow(
      position: 1,
      set: set,
      tracking: tracking,
      isCurrent: false,
      onTypeTap: () {},
      onToggleComplete: onToggleComplete ?? () {},
      onWeight: onWeight ?? (_) {},
      onReps: (_) {},
      onSeconds: (_) {},
      onDelete: () {},
      setTimer: setTimer ?? ValueNotifier<SetTimerState?>(null),
      onStartTimer: onStartTimer ?? () {},
      onStopTimer: onStopTimer ?? () {},
    ));
  }

  testWidgets('shows ghost targets and fires completion on tap', (tester) async {
    var toggled = false;
    await tester.pumpWidget(row(
      ActiveSet(id: 's1', targetWeight: 80, targetReps: 8),
      onToggleComplete: () => toggled = true,
    ));

    // Ghost placeholders reflect the plan (80 kg × 8 reps).
    expect(find.text('80'), findsWidgets);
    expect(find.text('8'), findsWidgets);
    // Working-set badge shows the ordinal.
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byIcon(HugeIcons.strokeRoundedTick02));
    expect(toggled, isTrue);
  });

  testWidgets('typing a weight reports the parsed value', (tester) async {
    double? reported;
    await tester.pumpWidget(row(
      ActiveSet(id: 's1', targetWeight: 80, targetReps: 8),
      onWeight: (v) => reported = v,
    ));

    await tester.enterText(find.byType(TextField).first, '92.5');
    expect(reported, 92.5);
  });

  group('timed sets', () {
    testWidgets('offer a start control that only weighted rows lack',
        (tester) async {
      await tester.pumpWidget(row(
        ActiveSet(id: 's1', targetSeconds: 60),
        tracking: TrackingType.timed,
      ));
      expect(find.byIcon(HugeIcons.strokeRoundedPlay), findsOneWidget);

      await tester.pumpWidget(row(ActiveSet(id: 's2', targetReps: 8)));
      expect(find.byIcon(HugeIcons.strokeRoundedPlay), findsNothing);
    });

    testWidgets('starting is reported to the cubit', (tester) async {
      var started = false;
      await tester.pumpWidget(row(
        ActiveSet(id: 's1', targetSeconds: 60),
        tracking: TrackingType.timed,
        onStartTimer: () => started = true,
      ));

      await tester.tap(find.byIcon(HugeIcons.strokeRoundedPlay));
      expect(started, isTrue);
    });

    testWidgets('a running hold replaces the field with a live countdown',
        (tester) async {
      final timer = ValueNotifier<SetTimerState?>(null);
      addTearDown(timer.dispose);

      await tester.pumpWidget(row(
        ActiveSet(id: 's1', targetSeconds: 60),
        tracking: TrackingType.timed,
        setTimer: timer,
      ));
      expect(find.byType(TextField), findsOneWidget);

      timer.value = const SetTimerState(
        exerciseId: 'e1',
        setId: 's1',
        elapsed: 15,
        target: 60,
      );
      await tester.pump();

      // 60s planned, 15s held — the row counts down the remaining 45.
      expect(find.text('00:45'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(HugeIcons.strokeRoundedStop), findsOneWidget);
    });

    testWidgets('a hold running on another set leaves this row alone',
        (tester) async {
      final timer = ValueNotifier<SetTimerState?>(
        const SetTimerState(
            exerciseId: 'e1', setId: 'other', elapsed: 15, target: 60),
      );
      addTearDown(timer.dispose);

      await tester.pumpWidget(row(
        ActiveSet(id: 's1', targetSeconds: 60),
        tracking: TrackingType.timed,
        setTimer: timer,
      ));

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(HugeIcons.strokeRoundedPlay), findsOneWidget);
    });

    testWidgets('shows the running total once the plan is beaten',
        (tester) async {
      final timer = ValueNotifier<SetTimerState?>(
        const SetTimerState(
          exerciseId: 'e1',
          setId: 's1',
          elapsed: 75,
          target: 60,
          reachedTarget: true,
        ),
      );
      addTearDown(timer.dispose);

      await tester.pumpWidget(row(
        ActiveSet(id: 's1', targetSeconds: 60),
        tracking: TrackingType.timed,
        setTimer: timer,
      ));

      // A 60s plan held for 75s: the total, not a countdown stuck at zero.
      expect(find.text('01:15'), findsOneWidget);
      expect(find.text('+00:15'), findsOneWidget);
      expect(find.byIcon(HugeIcons.strokeRoundedStop), findsOneWidget);
    });

    testWidgets('counts up when the set has no planned duration',
        (tester) async {
      final timer = ValueNotifier<SetTimerState?>(
        const SetTimerState(exerciseId: 'e1', setId: 's1', elapsed: 42),
      );
      addTearDown(timer.dispose);

      await tester.pumpWidget(row(
        ActiveSet(id: 's1'),
        tracking: TrackingType.timed,
        setTimer: timer,
      ));

      expect(find.text('00:42'), findsOneWidget);
    });
  });
}
