import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/tokens/tokens.dart';

void main() {
  test('KoshyaTheme.dark overrides Material 3 defaults with tokens', () {
    final theme = KoshyaTheme.dark;
    const p = KColors.dark;
    expect(theme.useMaterial3, isTrue);
    expect(theme.scaffoldBackgroundColor, p.canvas);
    expect(theme.colorScheme.primary, p.ink);
    expect(theme.colorScheme.onPrimary, p.onInk);
    expect(theme.colorScheme.surface, p.surface);
    expect(theme.colorScheme.error, p.destructive);
    expect(theme.colorScheme.surfaceTint, KColors.transparent);
    expect(theme.cardTheme.elevation, 0);
    expect(theme.cardTheme.surfaceTintColor, KColors.transparent);
    expect(theme.bottomSheetTheme.backgroundColor, p.surface);
    expect(theme.textTheme.displayLarge?.fontSize, KText.hero.fontSize);
    expect(theme.textTheme.bodyMedium?.fontSize, KText.body.fontSize);
    expect(theme.extension<KPalette>(), p);
  });
}
