import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Application Light and Dark themes derived exclusively from [KPalette] tokens.
abstract final class KoshyaTheme {
  static ThemeData get light => _build(Brightness.light, KColors.light);

  static ThemeData get dark => _build(Brightness.dark, KColors.dark);

  static ThemeData _build(Brightness brightness, KPalette p) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.ink,
      onPrimary: p.onInk,
      primaryContainer: p.surfaceMuted,
      onPrimaryContainer: p.ink,
      secondary: p.textSecondary,
      onSecondary: p.onInk,
      secondaryContainer: p.surfaceMuted,
      onSecondaryContainer: p.ink,
      tertiary: p.received,
      onTertiary: p.onInk,
      tertiaryContainer: p.surfaceMuted,
      onTertiaryContainer: p.received,
      error: p.destructive,
      onError: p.onInk,
      errorContainer: p.surfaceMuted,
      onErrorContainer: p.destructive,
      surface: p.surface,
      onSurface: p.ink,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.canvas,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surfaceMuted,
      surfaceContainerHighest: p.surfaceMuted,
      onSurfaceVariant: p.textSecondary,
      outline: p.borderStrong,
      outlineVariant: p.hairline,
      shadow: p.shadow,
      scrim: p.scrim,
      inverseSurface: p.ink,
      onInverseSurface: p.onInk,
      inversePrimary: p.surface,
      surfaceTint: KColors.transparent,
    );

    final textTheme = TextTheme(
      displayLarge: KText.hero.copyWith(color: p.ink),
      displayMedium: KText.serifDisplay.copyWith(color: p.ink),
      displaySmall: KText.serifMonth.copyWith(color: p.ink),
      headlineLarge: KText.title.copyWith(color: p.ink),
      headlineMedium: KText.title.copyWith(color: p.ink),
      headlineSmall: KText.sectionTitle.copyWith(color: p.ink),
      titleLarge: KText.sectionTitle.copyWith(color: p.ink),
      titleMedium: KText.rowTitle.copyWith(color: p.ink),
      titleSmall: KText.secondary.copyWith(color: p.textSecondary),
      bodyLarge: KText.rowTitle.copyWith(color: p.ink),
      bodyMedium: KText.body.copyWith(color: p.ink),
      bodySmall: KText.secondary.copyWith(color: p.textSecondary),
      labelLarge: KText.rowAmount.copyWith(color: p.ink),
      labelMedium: KText.caption.copyWith(color: p.ink),
      labelSmall: KText.caption.copyWith(color: p.textSecondary),
    );

    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(KRadius.pill),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KRadius.input),
      borderSide: BorderSide.none,
    );
    final focusedInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KRadius.input),
      borderSide: BorderSide(color: p.ink, width: KStroke.focus),
    );
    final errorInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KRadius.input),
      borderSide: BorderSide(color: p.destructive, width: KStroke.focus),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[p],
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      cardColor: p.surface,
      dividerColor: p.hairline,
      fontFamily: KText.body.fontFamily,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      splashColor: p.ink.withValues(alpha: 0.06),
      highlightColor: p.ink.withValues(alpha: 0.04),
      hoverColor: p.ink.withValues(alpha: 0.04),
      focusColor: p.ink.withValues(alpha: 0.08),
      iconTheme: IconThemeData(color: p.ink, size: KSpace.xl),
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        surfaceTintColor: KColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: KText.sectionTitle.copyWith(color: p.ink),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: KColors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.card),
          side: BorderSide(color: p.hairline, width: KStroke.hairline),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: KStroke.hairline,
        space: KStroke.hairline,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.ink,
          foregroundColor: p.onInk,
          disabledBackgroundColor: p.silver,
          disabledForegroundColor: p.textSecondary,
          minimumSize: const Size(KSize.touchMin, KSize.button),
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.xl,
            vertical: KSpace.md,
          ),
          shape: pillShape,
          textStyle: KText.rowTitle,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          disabledForegroundColor: p.textSecondary,
          minimumSize: const Size(KSize.touchMin, KSize.button),
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.xl,
            vertical: KSpace.md,
          ),
          side: BorderSide(color: p.borderStrong, width: KStroke.hairline),
          shape: pillShape,
          textStyle: KText.rowTitle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.ink,
          disabledForegroundColor: p.textSecondary,
          minimumSize: const Size(KSize.touchMin, KSize.touchMin),
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.lg,
            vertical: KSpace.sm,
          ),
          shape: pillShape,
          textStyle: KText.rowTitle,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return p.ink;
            return p.surfaceMuted;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return p.onInk;
            return p.ink;
          }),
          side: WidgetStateProperty.all(
            BorderSide(color: p.hairline, width: KStroke.hairline),
          ),
          minimumSize: WidgetStateProperty.all(
            const Size(KSize.touchMin, KSize.touchMin),
          ),
          textStyle: WidgetStateProperty.all(KText.secondary),
          shape: WidgetStateProperty.all(pillShape),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceMuted,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: focusedInputBorder,
        errorBorder: errorInputBorder,
        focusedErrorBorder: errorInputBorder,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: KSpace.lg,
          vertical: KSpace.lg,
        ),
        labelStyle: KText.secondary.copyWith(color: p.textSecondary),
        hintStyle: KText.body.copyWith(color: p.textSecondary),
        errorStyle: KText.secondary.copyWith(color: p.destructive),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: KColors.transparent,
        modalBackgroundColor: p.surface,
        modalBarrierColor: p.scrim,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(KRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: KColors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.card),
          side: BorderSide(color: p.hairline, width: KStroke.hairline),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: KText.body.copyWith(color: p.onInk),
        actionTextColor: p.onInk,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: pillShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceMuted,
        selectedColor: p.ink,
        disabledColor: p.silver,
        labelStyle: KText.secondary.copyWith(color: p.ink),
        secondaryLabelStyle: KText.secondary.copyWith(color: p.onInk),
        side: BorderSide.none,
        shape: pillShape,
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.md,
          vertical: KSpace.sm,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onInk;
          return p.ink;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.ink;
          return p.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.transparent;
          return p.borderStrong;
        }),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: KColors.transparent,
        headerBackgroundColor: p.surface,
        headerForegroundColor: p.ink,
        headerHeadlineStyle: KText.title.copyWith(color: p.ink),
        headerHelpStyle: KText.secondary.copyWith(color: p.textSecondary),
        weekdayStyle: KText.caption.copyWith(color: p.textSecondary),
        dayStyle: KText.body.copyWith(color: p.ink),
        yearStyle: KText.body.copyWith(color: p.ink),
        dividerColor: p.hairline,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.card),
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onInk;
          if (states.contains(WidgetState.disabled)) return p.silver;
          return p.ink;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.ink;
          return KColors.transparent;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onInk;
          return p.ink;
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.ink;
          return KColors.transparent;
        }),
        todayBorder: BorderSide(color: p.borderStrong),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onInk;
          if (states.contains(WidgetState.disabled)) return p.silver;
          return p.ink;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.ink;
          return KColors.transparent;
        }),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: p.ink),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: p.ink),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }
}
