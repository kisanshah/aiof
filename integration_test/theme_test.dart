import 'package:aiof/core/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Guards the design system itself: every component theme must resolve in both
/// brightnesses, and the `AppColors` extension must be present on both.
///
/// These assertions are what stop a palette edit from silently leaving one mode
/// unthemed — the failure mode a visual review tends to miss.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    group('$name theme', () {
      test('carries the AppColors extension', () {
        expect(theme.extension<AppColors>(), isNotNull);
      });

      test('themes every surface component', () {
        expect(theme.appBarTheme.backgroundColor, isNotNull);
        expect(theme.bottomSheetTheme.backgroundColor, isNotNull);
        expect(theme.bottomSheetTheme.shape, isNotNull);
        expect(theme.dialogTheme.backgroundColor, isNotNull);
        expect(theme.dialogTheme.titleTextStyle, isNotNull);
        expect(theme.cardTheme.shape, isNotNull);
        expect(theme.drawerTheme.backgroundColor, isNotNull);
        expect(theme.popupMenuTheme.color, isNotNull);
        expect(theme.expansionTileTheme.shape, isNotNull);
      });

      test('themes every button variant', () {
        expect(theme.filledButtonTheme.style, isNotNull);
        expect(theme.elevatedButtonTheme.style, isNotNull);
        expect(theme.outlinedButtonTheme.style, isNotNull);
        expect(theme.textButtonTheme.style, isNotNull);
        expect(theme.iconButtonTheme.style, isNotNull);
        expect(theme.segmentedButtonTheme.style, isNotNull);
        expect(theme.floatingActionButtonTheme.backgroundColor, isNotNull);
        expect(theme.toggleButtonsTheme.fillColor, isNotNull);
      });

      test('themes every input and toggle', () {
        expect(theme.inputDecorationTheme.focusedBorder, isNotNull);
        expect(theme.inputDecorationTheme.errorBorder, isNotNull);
        expect(theme.textSelectionTheme.cursorColor, isNotNull);
        expect(theme.searchBarTheme.backgroundColor, isNotNull);
        expect(theme.switchTheme.trackColor, isNotNull);
        expect(theme.checkboxTheme.fillColor, isNotNull);
        expect(theme.radioTheme.fillColor, isNotNull);
        expect(theme.sliderTheme.activeTrackColor, isNotNull);
        expect(theme.chipTheme.labelStyle, isNotNull);
      });

      test('themes navigation, feedback and pickers', () {
        expect(theme.tabBarTheme.labelColor, isNotNull);
        expect(theme.navigationBarTheme.backgroundColor, isNotNull);
        expect(theme.bottomNavigationBarTheme.selectedItemColor, isNotNull);
        expect(theme.snackBarTheme.backgroundColor, isNotNull);
        expect(theme.bannerTheme.backgroundColor, isNotNull);
        expect(theme.tooltipTheme.decoration, isNotNull);
        expect(theme.badgeTheme.backgroundColor, isNotNull);
        expect(theme.progressIndicatorTheme.color, isNotNull);
        expect(theme.scrollbarTheme.thumbColor, isNotNull);
        expect(theme.datePickerTheme.backgroundColor, isNotNull);
        expect(theme.timePickerTheme.backgroundColor, isNotNull);
      });

      test('defines every semantic accent', () {
        final c = theme.extension<AppColors>()!;
        for (final token in <Color>[
          c.success,
          c.warning,
          c.danger,
          c.info,
          c.protein,
          c.carbs,
          c.fat,
          c.water,
          c.warmup,
          c.working,
          c.dropSet,
          c.failure,
          c.heatmap0,
          c.heatmap1,
          c.heatmap2,
          c.heatmap3,
        ]) {
          expect(token.a, 1.0, reason: 'accents must be fully opaque');
        }
      });

      test('reports the brightness it was built for', () {
        expect(
          theme.brightness,
          name == 'dark' ? Brightness.dark : Brightness.light,
        );
        expect(theme.colorScheme.brightness, theme.brightness);
      });
    });
  }

  test('both palettes define the same token set', () {
    // `AppColors` is a const class, so matching field counts is guaranteed by
    // construction — this asserts the two are genuinely distinct palettes
    // rather than one accidentally reused for both modes.
    expect(AppColors.lightColors.background,
        isNot(AppColors.darkColors.background));
    expect(AppColors.lightColors.textPrimary,
        isNot(AppColors.darkColors.textPrimary));
    expect(AppColors.lightColors.surface, isNot(AppColors.darkColors.surface));
  });

  test('macro accents are visually distinct from each other', () {
    for (final palette in [AppColors.lightColors, AppColors.darkColors]) {
      final macros = {palette.protein, palette.carbs, palette.fat};
      expect(macros, hasLength(3),
          reason: 'protein/carbs/fat must not collide — they share a legend');
    }
  });

  testWidgets('the running app resolves context.colors on every tab',
      (tester) async {
    await bootApp(tester);

    for (final tab in [Tabs.exercises, Tabs.diet, Tabs.progress, Tabs.routines]) {
      await tester.openTab(tab);
      final context = tester.element(find.text(tab).first);
      expect(Theme.of(context).extension<AppColors>(), isNotNull);
    }
  });
}
