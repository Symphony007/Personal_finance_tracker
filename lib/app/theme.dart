import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Application theme derived exclusively from Koshya design tokens.
abstract final class KoshyaTheme {
  static final ColorScheme _lightColorScheme = const ColorScheme(
    brightness: Brightness.light,
    primary: KColors.ink,
    onPrimary: KColors.onInk,
    primaryContainer: KColors.surfaceMuted,
    onPrimaryContainer: KColors.ink,
    secondary: KColors.textSecondary,
    onSecondary: KColors.onInk,
    secondaryContainer: KColors.surfaceMuted,
    onSecondaryContainer: KColors.ink,
    tertiary: KColors.received,
    onTertiary: KColors.onInk,
    tertiaryContainer: KColors.surfaceMuted,
    onTertiaryContainer: KColors.received,
    error: KColors.destructive,
    onError: KColors.onInk,
    errorContainer: KColors.surfaceMuted,
    onErrorContainer: KColors.destructive,
    surface: KColors.surface,
    onSurface: KColors.ink,
    surfaceContainerLowest: KColors.surface,
    surfaceContainerLow: KColors.canvas,
    surfaceContainer: KColors.surface,
    surfaceContainerHigh: KColors.surfaceMuted,
    surfaceContainerHighest: KColors.surfaceMuted,
    onSurfaceVariant: KColors.textSecondary,
    outline: KColors.borderStrong,
    outlineVariant: KColors.hairline,
    shadow: KColors.shadow,
    scrim: KColors.scrim,
    inverseSurface: KColors.ink,
    onInverseSurface: KColors.onInk,
    inversePrimary: KColors.surface,
    surfaceTint: KColors.transparent,
  );

  static final TextTheme _textTheme = TextTheme(
    displayLarge: KText.hero.copyWith(color: KColors.ink),
    displayMedium: KText.serifDisplay.copyWith(color: KColors.ink),
    displaySmall: KText.serifMonth.copyWith(color: KColors.ink),
    headlineLarge: KText.title.copyWith(color: KColors.ink),
    headlineMedium: KText.title.copyWith(color: KColors.ink),
    headlineSmall: KText.sectionTitle.copyWith(color: KColors.ink),
    titleLarge: KText.sectionTitle.copyWith(color: KColors.ink),
    titleMedium: KText.rowTitle.copyWith(color: KColors.ink),
    titleSmall: KText.secondary.copyWith(color: KColors.textSecondary),
    bodyLarge: KText.rowTitle.copyWith(color: KColors.ink),
    bodyMedium: KText.body.copyWith(color: KColors.ink),
    bodySmall: KText.secondary.copyWith(color: KColors.textSecondary),
    labelLarge: KText.rowAmount.copyWith(color: KColors.ink),
    labelMedium: KText.caption.copyWith(color: KColors.ink),
    labelSmall: KText.caption.copyWith(color: KColors.textSecondary),
  );

  static ThemeData get light {
    final pillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(KRadius.pill),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KRadius.input),
      borderSide: BorderSide.none,
    );
    final focusedInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KRadius.input),
      borderSide: const BorderSide(color: KColors.ink, width: KStroke.focus),
    );
    final errorInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(KRadius.input),
      borderSide: const BorderSide(
        color: KColors.destructive,
        width: KStroke.focus,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: _lightColorScheme,
      scaffoldBackgroundColor: KColors.canvas,
      canvasColor: KColors.canvas,
      cardColor: KColors.surface,
      dividerColor: KColors.hairline,
      fontFamily: KText.body.fontFamily,
      textTheme: _textTheme,
      primaryTextTheme: _textTheme,
      splashFactory: InkRipple.splashFactory,
      splashColor: KColors.ink.withValues(alpha: 0.06),
      highlightColor: KColors.ink.withValues(alpha: 0.04),
      hoverColor: KColors.ink.withValues(alpha: 0.04),
      focusColor: KColors.ink.withValues(alpha: 0.08),
      iconTheme: const IconThemeData(color: KColors.ink, size: KSpace.xl),
      appBarTheme: AppBarTheme(
        backgroundColor: KColors.canvas,
        foregroundColor: KColors.ink,
        surfaceTintColor: KColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: KText.sectionTitle.copyWith(color: KColors.ink),
      ),
      cardTheme: CardThemeData(
        color: KColors.surface,
        surfaceTintColor: KColors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.card),
          side: const BorderSide(
            color: KColors.hairline,
            width: KStroke.hairline,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: KColors.hairline,
        thickness: KStroke.hairline,
        space: KStroke.hairline,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KColors.ink,
          foregroundColor: KColors.onInk,
          disabledBackgroundColor: KColors.silver,
          disabledForegroundColor: KColors.textSecondary,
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
          foregroundColor: KColors.ink,
          disabledForegroundColor: KColors.textSecondary,
          minimumSize: const Size(KSize.touchMin, KSize.button),
          padding: const EdgeInsets.symmetric(
            horizontal: KSpace.xl,
            vertical: KSpace.md,
          ),
          side: const BorderSide(
            color: KColors.borderStrong,
            width: KStroke.hairline,
          ),
          shape: pillShape,
          textStyle: KText.rowTitle,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: KColors.ink,
          disabledForegroundColor: KColors.textSecondary,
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
            if (states.contains(WidgetState.selected)) {
              return KColors.ink;
            }
            return KColors.surfaceMuted;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return KColors.onInk;
            }
            return KColors.ink;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: KColors.hairline, width: KStroke.hairline),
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
        fillColor: KColors.surfaceMuted,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: focusedInputBorder,
        errorBorder: errorInputBorder,
        focusedErrorBorder: errorInputBorder,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: KSpace.lg,
          vertical: KSpace.lg,
        ),
        labelStyle: KText.secondary.copyWith(color: KColors.textSecondary),
        hintStyle: KText.body.copyWith(color: KColors.textSecondary),
        errorStyle: KText.secondary.copyWith(color: KColors.destructive),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: KColors.surface,
        surfaceTintColor: KColors.transparent,
        modalBackgroundColor: KColors.surface,
        modalBarrierColor: KColors.scrim,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(KRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KColors.surface,
        surfaceTintColor: KColors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.card),
          side: const BorderSide(
            color: KColors.hairline,
            width: KStroke.hairline,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KColors.ink,
        contentTextStyle: KText.body.copyWith(color: KColors.onInk),
        actionTextColor: KColors.onInk,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: pillShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: KColors.surfaceMuted,
        selectedColor: KColors.ink,
        disabledColor: KColors.silver,
        labelStyle: KText.secondary.copyWith(color: KColors.ink),
        secondaryLabelStyle: KText.secondary.copyWith(color: KColors.onInk),
        side: BorderSide.none,
        shape: pillShape,
        padding: const EdgeInsets.symmetric(
          horizontal: KSpace.md,
          vertical: KSpace.sm,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return KColors.onInk;
          }
          return KColors.ink;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return KColors.ink;
          }
          return KColors.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return KColors.transparent;
          }
          return KColors.borderStrong;
        }),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: KColors.surface,
        surfaceTintColor: KColors.transparent,
        headerBackgroundColor: KColors.surface,
        headerForegroundColor: KColors.ink,
        headerHeadlineStyle: KText.title.copyWith(color: KColors.ink),
        headerHelpStyle: KText.secondary.copyWith(color: KColors.textSecondary),
        weekdayStyle: KText.caption.copyWith(color: KColors.textSecondary),
        dayStyle: KText.body.copyWith(color: KColors.ink),
        yearStyle: KText.body.copyWith(color: KColors.ink),
        dividerColor: KColors.hairline,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KRadius.card),
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.onInk;
          if (states.contains(WidgetState.disabled)) return KColors.silver;
          return KColors.ink;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.ink;
          return KColors.transparent;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.onInk;
          return KColors.ink;
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.ink;
          return KColors.transparent;
        }),
        todayBorder: const BorderSide(color: KColors.borderStrong),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.onInk;
          if (states.contains(WidgetState.disabled)) return KColors.silver;
          return KColors.ink;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return KColors.ink;
          return KColors.transparent;
        }),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: KColors.ink),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: KColors.ink),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }
}
