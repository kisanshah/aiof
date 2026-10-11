import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Builds the light and dark [ThemeData] from the shared [AppColors] tokens.
///
/// Every Material component that can appear in the app is themed here, so a
/// screen can drop in a stock `AlertDialog`, `Switch` or `TabBar` and get the
/// app's language for free. Nothing below reads a literal colour — the palette
/// is the only source of truth, which is what keeps light/dark at parity.
abstract final class AppTheme {
  static ThemeData get light => _build(AppColors.lightColors, Brightness.light);
  static ThemeData get dark => _build(AppColors.darkColors, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme =
        ColorScheme.fromSeed(seedColor: c.primary, brightness: brightness)
            .copyWith(
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primarySoft,
      onPrimaryContainer: c.onPrimarySoft,
      secondary: c.primary,
      onSecondary: c.onPrimary,
      secondaryContainer: c.primarySoft,
      onSecondaryContainer: c.onPrimarySoft,
      surface: c.surface,
      onSurface: c.textPrimary,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surfaceElevated,
      surfaceContainerHighest: c.surfaceSunken,
      onSurfaceVariant: c.textSecondary,
      error: c.danger,
      onError: Colors.white,
      errorContainer: c.danger.withValues(alpha: 0.12),
      onErrorContainer: c.danger,
      outline: c.border,
      outlineVariant: c.border,
      shadow: c.shadow,
      scrim: c.overlay,
      inverseSurface: c.textPrimary,
      onInverseSurface: c.background,
      inversePrimary: c.primarySoft,
    );

    final textTheme = AppTypography.textTheme(c.textPrimary);
    final overlayStyle =
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[c],
      splashFactory: InkRipple.splashFactory,
      splashColor: c.primary.withValues(alpha: 0.08),
      highlightColor: c.primary.withValues(alpha: 0.05),
      hoverColor: c.primary.withValues(alpha: 0.04),
      focusColor: c.primary.withValues(alpha: 0.10),
      dividerColor: c.border,
      disabledColor: c.textTertiary,
      shadowColor: c.shadow,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      iconTheme: IconThemeData(color: c.textSecondary, size: 22),
      primaryIconTheme: IconThemeData(color: c.textPrimary, size: 22),

      // ---------------------------------------------------------------- bars
      appBarTheme: _appBar(c, overlayStyle),
      bottomAppBarTheme: BottomAppBarTheme(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 62,
        padding: EdgeInsets.zero,
      ),
      bottomNavigationBarTheme: _bottomNav(c),
      navigationBarTheme: _navigationBar(c),
      navigationRailTheme: _navigationRail(c),
      tabBarTheme: _tabBar(c),

      // ------------------------------------------------------------- buttons
      filledButtonTheme: FilledButtonThemeData(style: _filledStyle(c)),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _elevatedStyle(c)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: _outlinedStyle(c)),
      textButtonTheme: TextButtonThemeData(style: _textStyle(c)),
      iconButtonTheme: IconButtonThemeData(style: _iconStyle(c)),
      segmentedButtonTheme: SegmentedButtonThemeData(style: _segmentedStyle(c)),
      toggleButtonsTheme: _toggleButtons(c),
      floatingActionButtonTheme: _fab(c),

      // ----------------------------------------------------------- surfaces
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: c.shadow,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.rLg,
          side: BorderSide(color: c.border),
        ),
      ),
      bottomSheetTheme: _bottomSheet(c, isDark),
      dialogTheme: _dialog(c),
      drawerTheme: DrawerThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        scrimColor: c.overlay.withValues(alpha: 0.5),
        elevation: 0,
        shadowColor: c.shadow,
        width: 320,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(
            right: Radius.circular(AppRadii.xl),
          ),
        ),
      ),
      popupMenuTheme: _popupMenu(c),
      menuTheme: MenuThemeData(style: _menuStyle(c)),
      menuButtonTheme: MenuButtonThemeData(style: _menuButtonStyle(c)),
      menuBarTheme: MenuBarThemeData(style: _menuStyle(c)),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: AppTypography.bodyMd.copyWith(color: c.textPrimary),
        menuStyle: _menuStyle(c),
        inputDecorationTheme: _inputDecoration(c),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        backgroundColor: c.surface,
        collapsedBackgroundColor: c.surface,
        iconColor: c.primary,
        collapsedIconColor: c.textSecondary,
        textColor: c.textPrimary,
        collapsedTextColor: c.textPrimary,
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.rLg,
          side: BorderSide(color: c.border),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: AppRadii.rLg,
          side: BorderSide(color: c.border),
        ),
      ),

      // ------------------------------------------------------------- inputs
      inputDecorationTheme: _inputDecoration(c),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionColor: c.primary.withValues(alpha: 0.24),
        selectionHandleColor: c.primary,
      ),
      searchBarTheme: _searchBar(c),
      searchViewTheme: SearchViewThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        dividerColor: c.border,
        elevation: 0,
        side: BorderSide(color: c.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.rXl),
        headerTextStyle: AppTypography.bodyLg.copyWith(color: c.textPrimary),
        headerHintStyle: AppTypography.bodyLg.copyWith(color: c.textTertiary),
      ),

      // ------------------------------------------------------------ toggles
      switchTheme: _switch(c),
      checkboxTheme: _checkbox(c),
      radioTheme: _radio(c),
      sliderTheme: _slider(c),
      chipTheme: _chip(c),

      // -------------------------------------------------------- indicators
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        circularTrackColor: c.surfaceSunken,
        linearTrackColor: c.surfaceSunken,
        refreshBackgroundColor: c.surface,
        linearMinHeight: 6,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: c.primary,
        textColor: c.onPrimary,
        textStyle: AppTypography.overline.copyWith(
          color: c.onPrimary,
          letterSpacing: 0,
        ),
        smallSize: 8,
        largeSize: 18,
        padding: const EdgeInsets.symmetric(horizontal: 5),
      ),

      // -------------------------------------------------------- feedback
      snackBarTheme: _snackBar(c),
      bannerTheme: MaterialBannerThemeData(
        backgroundColor: c.primarySoft,
        surfaceTintColor: Colors.transparent,
        dividerColor: c.border,
        contentTextStyle:
            AppTypography.bodyMd.copyWith(color: c.onPrimarySoft),
        elevation: 0,
        padding: const EdgeInsets.all(AppSpacing.lg),
        leadingPadding: const EdgeInsets.only(right: AppSpacing.md),
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: AppMotion.slow,
        showDuration: const Duration(seconds: 2),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        textStyle: AppTypography.caption.copyWith(color: c.background),
        decoration: BoxDecoration(
          color: c.textPrimary,
          borderRadius: AppRadii.rSm,
        ),
      ),

      // ----------------------------------------------------------- lists
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        tileColor: Colors.transparent,
        selectedColor: c.primary,
        selectedTileColor: c.primarySoft,
        titleTextStyle: AppTypography.titleMd.copyWith(color: c.textPrimary),
        subtitleTextStyle:
            AppTypography.bodySm.copyWith(color: c.textSecondary),
        leadingAndTrailingTextStyle:
            AppTypography.label.copyWith(color: c.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        minVerticalPadding: AppSpacing.sm,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.rMd),
        horizontalTitleGap: AppSpacing.md,
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(c.borderStrong),
        thickness: const WidgetStatePropertyAll(4),
        radius: const Radius.circular(AppRadii.sm),
        crossAxisMargin: 2,
        mainAxisMargin: AppSpacing.sm,
        minThumbLength: 36,
        interactive: true,
      ),

      // ---------------------------------------------------------- pickers
      datePickerTheme: _datePicker(c),
      timePickerTheme: _timePicker(c),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  // ===========================================================================
  // Bars
  // ===========================================================================

  static AppBarTheme _appBar(AppColors c, SystemUiOverlayStyle overlay) {
    return AppBarTheme(
      backgroundColor: c.background,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      toolbarHeight: 56,
      titleSpacing: AppSpacing.screen,
      foregroundColor: c.textPrimary,
      titleTextStyle: AppTypography.headingLg.copyWith(color: c.textPrimary),
      toolbarTextStyle: AppTypography.bodyMd.copyWith(color: c.textPrimary),
      iconTheme: IconThemeData(color: c.textPrimary, size: 22),
      actionsIconTheme: IconThemeData(color: c.textSecondary, size: 22),
      systemOverlayStyle: overlay.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: c.background,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
  }

  static BottomNavigationBarThemeData _bottomNav(AppColors c) {
    return BottomNavigationBarThemeData(
      backgroundColor: c.surface,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: c.primary,
      unselectedItemColor: c.textTertiary,
      selectedIconTheme: IconThemeData(color: c.primary, size: 23),
      unselectedIconTheme: IconThemeData(color: c.textTertiary, size: 23),
      selectedLabelStyle: AppTypography.caption.copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelStyle: AppTypography.caption.copyWith(fontSize: 10.5),
      showSelectedLabels: true,
      showUnselectedLabels: true,
    );
  }

  static NavigationBarThemeData _navigationBar(AppColors c) {
    return NavigationBarThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      indicatorColor: c.primarySoft,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: AppRadii.rPill,
      ),
      elevation: 0,
      height: 62,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 23,
          color: states.contains(WidgetState.selected)
              ? c.primary
              : c.textTertiary,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppTypography.caption.copyWith(
          fontSize: 10.5,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? c.primary
              : c.textTertiary,
        ),
      ),
    );
  }

  static NavigationRailThemeData _navigationRail(AppColors c) {
    return NavigationRailThemeData(
      backgroundColor: c.surface,
      elevation: 0,
      useIndicator: true,
      indicatorColor: c.primarySoft,
      selectedIconTheme: IconThemeData(color: c.primary, size: 23),
      unselectedIconTheme: IconThemeData(color: c.textTertiary, size: 23),
      selectedLabelTextStyle: AppTypography.caption.copyWith(color: c.primary),
      unselectedLabelTextStyle:
          AppTypography.caption.copyWith(color: c.textTertiary),
    );
  }

  static TabBarThemeData _tabBar(AppColors c) {
    return TabBarThemeData(
      labelColor: c.primary,
      unselectedLabelColor: c.textTertiary,
      labelStyle: AppTypography.label.copyWith(fontWeight: FontWeight.w700),
      unselectedLabelStyle: AppTypography.label,
      indicatorColor: c.primary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: c.border,
      dividerHeight: 1,
      splashFactory: InkRipple.splashFactory,
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.06)),
      tabAlignment: TabAlignment.start,
    );
  }

  // ===========================================================================
  // Buttons — one shared geometry, four weights.
  // ===========================================================================

  static const Size _buttonMinSize = Size(0, 48);
  static const EdgeInsets _buttonPadding =
      EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md);

  static TextStyle get _buttonLabel => AppTypography.titleMd.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      );

  static ButtonStyle _baseButton(AppColors c) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(_buttonMinSize),
      padding: const WidgetStatePropertyAll(_buttonPadding),
      textStyle: WidgetStatePropertyAll(_buttonLabel),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.rMd),
      ),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: WidgetStatePropertyAll(c.shadow),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      splashFactory: InkRipple.splashFactory,
      animationDuration: AppMotion.fast,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
    );
  }

  static ButtonStyle _filledStyle(AppColors c) {
    return _baseButton(c).copyWith(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.primary.withValues(alpha: 0.4)
            : c.primary,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.onPrimary.withValues(alpha: 0.7)
            : c.onPrimary,
      ),
      overlayColor: WidgetStatePropertyAll(
        c.onPrimary.withValues(alpha: 0.12),
      ),
      iconColor: WidgetStatePropertyAll(c.onPrimary),
    );
  }

  static ButtonStyle _elevatedStyle(AppColors c) {
    return _baseButton(c).copyWith(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.surfaceSunken
            : c.surface,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.textTertiary
            : c.textPrimary,
      ),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.06)),
      side: WidgetStatePropertyAll(BorderSide(color: c.border)),
    );
  }

  static ButtonStyle _outlinedStyle(AppColors c) {
    return _baseButton(c).copyWith(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.textTertiary
            : c.textPrimary,
      ),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.06)),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled)
              ? c.border
              : states.contains(WidgetState.pressed)
                  ? c.primary
                  : c.borderStrong,
        ),
      ),
    );
  }

  static ButtonStyle _textStyle(AppColors c) {
    return _baseButton(c).copyWith(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.textTertiary
            : c.primary,
      ),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.08)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
    );
  }

  static ButtonStyle _iconStyle(AppColors c) {
    return ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.textTertiary
            : c.textSecondary,
      ),
      iconColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.textTertiary
            : c.textSecondary,
      ),
      iconSize: const WidgetStatePropertyAll(22),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.08)),
      shape: const WidgetStatePropertyAll(CircleBorder()),
      minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(AppSpacing.sm)),
      splashFactory: InkRipple.splashFactory,
      animationDuration: AppMotion.fast,
    );
  }

  /// Segmented controls read as a sunken track with a raised selected pill.
  static ButtonStyle _segmentedStyle(AppColors c) {
    return ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.surface
            : Colors.transparent,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.textPrimary
            : c.textSecondary,
      ),
      textStyle: WidgetStatePropertyAll(AppTypography.label),
      side: const WidgetStatePropertyAll(BorderSide.none),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.rSm),
      ),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.06)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      animationDuration: AppMotion.fast,
    );
  }

  static ToggleButtonsThemeData _toggleButtons(AppColors c) {
    return ToggleButtonsThemeData(
      borderRadius: AppRadii.rMd,
      borderColor: c.border,
      selectedBorderColor: c.primary,
      disabledBorderColor: c.border,
      color: c.textSecondary,
      selectedColor: c.onPrimary,
      disabledColor: c.textTertiary,
      fillColor: c.primary,
      splashColor: c.primary.withValues(alpha: 0.12),
      highlightColor: c.primary.withValues(alpha: 0.06),
      textStyle: AppTypography.label,
      constraints: const BoxConstraints(minHeight: 40, minWidth: 64),
    );
  }

  static FloatingActionButtonThemeData _fab(AppColors c) {
    return FloatingActionButtonThemeData(
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      splashColor: c.onPrimary.withValues(alpha: 0.12),
      focusColor: c.onPrimary.withValues(alpha: 0.10),
      hoverColor: c.onPrimary.withValues(alpha: 0.08),
      elevation: 3,
      focusElevation: 3,
      hoverElevation: 4,
      highlightElevation: 2,
      disabledElevation: 0,
      iconSize: 24,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.rLg),
      extendedPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      extendedIconLabelSpacing: AppSpacing.sm,
      extendedTextStyle: AppTypography.titleMd.copyWith(
        fontWeight: FontWeight.w700,
        color: c.onPrimary,
      ),
    );
  }

  // ===========================================================================
  // Surfaces
  // ===========================================================================

  static BottomSheetThemeData _bottomSheet(AppColors c, bool isDark) {
    return BottomSheetThemeData(
      backgroundColor: c.surface,
      modalBackgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: c.overlay.withValues(alpha: 0.5),
      shadowColor: c.shadow,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: false,
      dragHandleColor: c.borderStrong,
      dragHandleSize: const Size(40, 4),
      clipBehavior: Clip.antiAlias,
      // Sheets never span a tablet's full width — they stay thumb-reachable.
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xxl)),
      ),
    );
  }

  static DialogThemeData _dialog(AppColors c) {
    return DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      barrierColor: c.overlay.withValues(alpha: 0.5),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.xxl,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      titleTextStyle: AppTypography.headingMd.copyWith(color: c.textPrimary),
      contentTextStyle: AppTypography.bodyMd.copyWith(color: c.textSecondary),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.rXl,
        side: BorderSide(color: c.border),
      ),
    );
  }

  static PopupMenuThemeData _popupMenu(AppColors c) {
    return PopupMenuThemeData(
      color: c.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      elevation: 8,
      iconColor: c.textSecondary,
      iconSize: 20,
      textStyle: AppTypography.bodyMd.copyWith(color: c.textPrimary),
      labelTextStyle:
          WidgetStatePropertyAll(AppTypography.bodyMd.copyWith(color: c.textPrimary)),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.rLg,
        side: BorderSide(color: c.border),
      ),
    );
  }

  static MenuStyle _menuStyle(AppColors c) {
    return MenuStyle(
      backgroundColor: WidgetStatePropertyAll(c.surfaceElevated),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      shadowColor: WidgetStatePropertyAll(c.shadow),
      elevation: const WidgetStatePropertyAll(8),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(vertical: AppSpacing.xs),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: AppRadii.rLg,
          side: BorderSide(color: c.border),
        ),
      ),
    );
  }

  static ButtonStyle _menuButtonStyle(AppColors c) {
    return ButtonStyle(
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStatePropertyAll(c.textPrimary),
      iconColor: WidgetStatePropertyAll(c.textSecondary),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.08)),
      textStyle: WidgetStatePropertyAll(AppTypography.bodyMd),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.rSm),
      ),
    );
  }

  // ===========================================================================
  // Inputs
  // ===========================================================================

  static InputDecorationTheme _inputDecoration(AppColors c) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: AppRadii.rMd,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceSunken,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      hintStyle: AppTypography.bodyMd.copyWith(color: c.textTertiary),
      labelStyle: AppTypography.bodyMd.copyWith(color: c.textSecondary),
      floatingLabelStyle: AppTypography.label.copyWith(color: c.primary),
      helperStyle: AppTypography.caption.copyWith(color: c.textTertiary),
      errorStyle: AppTypography.caption.copyWith(color: c.danger),
      counterStyle: AppTypography.caption.copyWith(color: c.textTertiary),
      prefixStyle: AppTypography.bodyMd.copyWith(color: c.textSecondary),
      suffixStyle: AppTypography.bodyMd.copyWith(color: c.textSecondary),
      prefixIconColor: c.textTertiary,
      suffixIconColor: c.textTertiary,
      iconColor: c.textTertiary,
      border: OutlineInputBorder(
        borderRadius: AppRadii.rMd,
        borderSide: BorderSide.none,
      ),
      enabledBorder: border(c.border),
      focusedBorder: border(c.primary, 1.5),
      errorBorder: border(c.danger),
      focusedErrorBorder: border(c.danger, 1.5),
      disabledBorder: border(c.border.withValues(alpha: 0.6)),
    );
  }

  static SearchBarThemeData _searchBar(AppColors c) {
    return SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(c.surfaceSunken),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.06)),
      shadowColor: WidgetStatePropertyAll(c.shadow),
      elevation: const WidgetStatePropertyAll(0),
      side: WidgetStatePropertyAll(BorderSide(color: c.border)),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.rMd),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      textStyle: WidgetStatePropertyAll(
        AppTypography.bodyMd.copyWith(color: c.textPrimary),
      ),
      hintStyle: WidgetStatePropertyAll(
        AppTypography.bodyMd.copyWith(color: c.textTertiary),
      ),
      constraints: const BoxConstraints(minHeight: 46),
    );
  }

  // ===========================================================================
  // Toggles
  // ===========================================================================

  static SwitchThemeData _switch(AppColors c) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return c.textTertiary;
        return states.contains(WidgetState.selected) ? c.onPrimary : c.surface;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return c.surfaceSunken;
        }
        return states.contains(WidgetState.selected)
            ? c.primary
            : c.borderStrong;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? c.primary : c.borderStrong,
      ),
      trackOutlineWidth: const WidgetStatePropertyAll(1),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.10)),
      splashRadius: 20,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  static CheckboxThemeData _checkbox(AppColors c) {
    return CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return c.surfaceSunken;
        return states.contains(WidgetState.selected)
            ? c.primary
            : Colors.transparent;
      }),
      checkColor: WidgetStatePropertyAll(c.onPrimary),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.10)),
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected)
              ? c.primary
              : c.borderStrong,
          width: 1.6,
        ),
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.rSm),
      splashRadius: 18,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  static RadioThemeData _radio(AppColors c) {
    return RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return c.textTertiary;
        return states.contains(WidgetState.selected) ? c.primary : c.borderStrong;
      }),
      overlayColor: WidgetStatePropertyAll(c.primary.withValues(alpha: 0.10)),
      splashRadius: 18,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  static SliderThemeData _slider(AppColors c) {
    return SliderThemeData(
      activeTrackColor: c.primary,
      inactiveTrackColor: c.surfaceSunken,
      thumbColor: c.primary,
      overlayColor: c.primary.withValues(alpha: 0.12),
      valueIndicatorColor: c.textPrimary,
      activeTickMarkColor: c.onPrimary.withValues(alpha: 0.5),
      inactiveTickMarkColor: c.borderStrong,
      trackHeight: 5,
      trackShape: const RoundedRectSliderTrackShape(),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
      showValueIndicator: ShowValueIndicator.onlyForDiscrete,
      valueIndicatorTextStyle:
          AppTypography.caption.copyWith(color: c.background),
    );
  }

  static ChipThemeData _chip(AppColors c) {
    return ChipThemeData(
      backgroundColor: c.surface,
      selectedColor: c.primary,
      secondarySelectedColor: c.primary,
      disabledColor: c.surfaceSunken,
      deleteIconColor: c.textSecondary,
      checkmarkColor: c.onPrimary,
      shadowColor: c.shadow,
      surfaceTintColor: Colors.transparent,
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      labelStyle: AppTypography.label.copyWith(color: c.textSecondary),
      secondaryLabelStyle: AppTypography.label.copyWith(color: c.onPrimary),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      iconTheme: IconThemeData(color: c.textSecondary, size: 16),
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected) ? c.primary : c.border,
        ),
      ),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.rPill),
    );
  }

  // ===========================================================================
  // Feedback
  // ===========================================================================

  static SnackBarThemeData _snackBar(AppColors c) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.textPrimary,
      actionTextColor: c.primarySoft,
      disabledActionTextColor: c.textTertiary,
      contentTextStyle: AppTypography.bodyMd.copyWith(color: c.background),
      closeIconColor: c.background,
      elevation: 6,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.rMd),
    );
  }

  // ===========================================================================
  // Pickers
  // ===========================================================================

  static DatePickerThemeData _datePicker(AppColors c) {
    return DatePickerThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      elevation: 0,
      headerBackgroundColor: c.surface,
      headerForegroundColor: c.textPrimary,
      headerHeadlineStyle:
          AppTypography.headingLg.copyWith(color: c.textPrimary),
      headerHelpStyle: AppTypography.label.copyWith(color: c.textSecondary),
      weekdayStyle: AppTypography.caption.copyWith(color: c.textTertiary),
      dayStyle: AppTypography.bodyMd,
      yearStyle: AppTypography.bodyMd,
      dividerColor: c.border,
      rangeSelectionBackgroundColor: c.primarySoft,
      todayBorder: BorderSide(color: c.primary, width: 1.4),
      dayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return c.textTertiary;
        return states.contains(WidgetState.selected)
            ? c.onPrimary
            : c.textPrimary;
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.primary
            : Colors.transparent,
      ),
      dayOverlayColor: WidgetStatePropertyAll(
        c.primary.withValues(alpha: 0.08),
      ),
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? c.onPrimary : c.primary,
      ),
      yearForegroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? c.onPrimary : c.textPrimary,
      ),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.primary
            : Colors.transparent,
      ),
      cancelButtonStyle: _textStyle(c),
      confirmButtonStyle: _textStyle(c),
      inputDecorationTheme: _inputDecoration(c),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.rXl,
        side: BorderSide(color: c.border),
      ),
    );
  }

  static TimePickerThemeData _timePicker(AppColors c) {
    return TimePickerThemeData(
      backgroundColor: c.surface,
      elevation: 0,
      padding: const EdgeInsets.all(AppSpacing.xl),
      helpTextStyle: AppTypography.label.copyWith(color: c.textSecondary),
      dialBackgroundColor: c.surfaceSunken,
      dialHandColor: c.primary,
      dialTextColor: c.textPrimary,
      hourMinuteColor: c.surfaceSunken,
      hourMinuteTextColor: c.textPrimary,
      hourMinuteTextStyle: AppTypography.numericXl.copyWith(fontSize: 36),
      hourMinuteShape: const RoundedRectangleBorder(
        borderRadius: AppRadii.rMd,
      ),
      dayPeriodColor: c.primarySoft,
      dayPeriodTextColor: c.onPrimarySoft,
      dayPeriodBorderSide: BorderSide(color: c.border),
      dayPeriodShape: const RoundedRectangleBorder(
        borderRadius: AppRadii.rSm,
      ),
      entryModeIconColor: c.textSecondary,
      timeSelectorSeparatorColor: WidgetStatePropertyAll(c.textSecondary),
      cancelButtonStyle: _textStyle(c),
      confirmButtonStyle: _textStyle(c),
      inputDecorationTheme: _inputDecoration(c),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.rXl,
        side: BorderSide(color: c.border),
      ),
    );
  }
}
