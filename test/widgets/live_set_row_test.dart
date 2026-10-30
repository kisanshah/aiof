import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/workout/domain/active_models.dart';
import 'package:aiof/features/workout/presentation/widgets/live_set_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';

import '../helpers/test_helpers.dart';

void main() {
  testWidgets('shows ghost targets and fires completion on tap', (tester) async {
    var toggled = false;
    final set = ActiveSet(id: 's1', targetWeight: 80, targetReps: 8);

    await tester.pumpWidget(testHarness(LiveSetRow(
      position: 1,
      set: set,
      tracking: TrackingType.weightReps,
      isCurrent: false,
      onTypeTap: () {},
      onToggleComplete: () => toggled = true,
      onWeight: (_) {},
      onReps: (_) {},
      onSeconds: (_) {},
      onDelete: () {},
    )));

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
    final set = ActiveSet(id: 's1', targetWeight: 80, targetReps: 8);

    await tester.pumpWidget(testHarness(LiveSetRow(
      position: 1,
      set: set,
      tracking: TrackingType.weightReps,
      isCurrent: false,
      onTypeTap: () {},
      onToggleComplete: () {},
      onWeight: (v) => reported = v,
      onReps: (_) {},
      onSeconds: (_) {},
      onDelete: () {},
    )));

    await tester.enterText(find.byType(TextField).first, '92.5');
    expect(reported, 92.5);
  });
}
