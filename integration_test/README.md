# Integration tests

End-to-end tests that drive the real app (real router, real cubits, real Drift
database) against an **in-memory** executor. Nothing here touches the on-disk
`aiof_workout` database, so running them cannot damage your dev data.

## Running

A device or simulator must be booted — these are device tests, not `flutter test`
host tests.

```bash
# One file
flutter test integration_test/app_launch_test.dart

# Everything (iOS/Android device required)
flutter test integration_test
```

## How the harness works

`helpers/app_harness.dart` exposes `bootApp(tester)`, which:

1. resets the `get_it` container,
2. re-registers `AppDatabase` as `NativeDatabase.memory()` **before** anything
   resolves it, so every DAO picks up the test instance,
3. stubs `NotificationService` (the real plugin has no implementation under the
   test binding),
4. seeds the exercise + food catalogs (pass `seed: false` to skip),
5. loads settings, restores any active workout, and pumps `AiofApp`.

Always `tearDown(disposeApp)` so singletons don't leak between tests.

### Helpers on `WidgetTester`

| Helper | Use |
| --- | --- |
| `openTab(Tabs.diet)` | switch bottom-nav tabs |
| `tapStartWorkout()` | tap the centre Start button |
| `tapOn(finder)` / `tapText('Save')` | scroll into view, then tap |
| `enterTextAt(0, 'text')` | type into the nth `TextField` on screen |
| `pumpFor(duration)` | advance time **without** settling |
| `dismissSheet()` | tap the modal scrim |

### `pumpFor` vs `pumpAndSettle`

Once a workout is live, `ActiveWorkoutCubit` schedules a frame every second for
the stopwatch and rest timer. `pumpAndSettle` waits for the tree to go quiet and
will therefore **time out forever**. Use `pumpFor` in any test that has started a
session.

## Files

| File | Covers |
| --- | --- |
| `app_launch_test.dart` | boot, tab navigation, empty states |
| `theme_test.dart` | every component theme resolves in light **and** dark |
| `routine_builder_test.dart` | PRD 2.2 — create / persist / delete a routine |
| `exercise_catalog_test.dart` | search, filters, detail sheet, custom exercise |
| `live_workout_test.dart` | PRD 2.3 — Quick Start, logging, mini-player, finish |
| `workout_history_test.dart` | history list, detail, PRs, date filter, delete |
| `body_measurements_test.dart` | logging, one-entry-per-day, unit conversion |
| `diet_test.dart` | goal onboarding, meal logging, water tracker |
| `settings_test.dart` | theme mode, units, timers, profile, reset |

## Known fragility

These assert against **UI strings**. Renaming a button or empty-state message
will break the matching test — that is intentional (it catches copy drift), but
it means a failure is often a stale string rather than a real regression. Check
the string first.
