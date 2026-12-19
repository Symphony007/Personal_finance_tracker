/// Fixed component dimension tokens (all multiples of 4).
abstract final class KSize {
  static const touchMin = 48.0;
  static const button = 52.0;
  static const input = 56.0;
  static const keypadKey = 52.0;
  static const listRowMin = 64.0;

  /// `TxRow` height (`min-h-[68px]` in `src/ui.tsx` line 385).
  static const txRowMin = 68.0;
  static const iconCircle = 40.0;

  /// `TxRow` category tile (`h-11 w-11` = 44 dp in `src/ui.tsx` line 386).
  static const txTile = 44.0;
  static const tabBar = 60.0;
  static const addFab = 60.0;
  static const tabBarOffset = 16.0;
  static const handleWidth = 40.0;
  static const handleHeight = 4.0;
  static const barTrack = 8.0;
  static const scrollBottomPad = 120.0;
  static const fadeHeight = 32.0;
  static const glassBlur = 20.0;

  /// All component size tokens for validation and gallery display.
  static const values = <double>[
    touchMin,
    button,
    input,
    keypadKey,
    listRowMin,
    txRowMin,
    iconCircle,
    txTile,
    tabBar,
    addFab,
    tabBarOffset,
    handleWidth,
    handleHeight,
    barTrack,
    scrollBottomPad,
    fadeHeight,
    glassBlur,
  ];
}
