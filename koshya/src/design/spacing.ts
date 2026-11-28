import { useSafeAreaInsets } from 'react-native-safe-area-context';

export const space = { xs: 4, sm: 8, md: 12, lg: 16, xl: 24, xxl: 32, huge: 48, giant: 64 } as const;
export const gutter = 20;
export const radius = { row: 12, sheet: 20, pill: 999 } as const;
export const minTouch = 48;

export const componentSizes = {
  buttonHeight: 48,
  addButtonSize: 56,
  addButtonPlusSize: 20,
  addButtonPlusStroke: 2,
  addPillHeight: 44,
  addPillPlusWidth: 10,
  addPillPlusHeight: 2,
  segmentedHeight: 40,
  segmentedPadding: 3,
  rowMinHeight: 56,
  rowDotSize: 8,
  sheetHandleWidth: 36,
  sheetHandleHeight: 4,
  keypadCellHeight: 56,
  dividerHeight: 1,

  tabBarHeight: 64,
  tabBarBottomGap: 12,      // gap between the bar and the bottom safe-area inset
  tabSlotHeight: 48,
  tabSlotCompact: 56,
  headerHeight: 56,         // fixed compact header row
  avatarSmall: 32,
  avatarLarge: 56,
  toggleTrackWidth: 44,
  toggleTrackHeight: 26,
  toggleThumb: 20,
  sheetMaxHeightRatio: 0.85,

  chartHeight: 180,
  chartLabelHeight: 24,
  chartBarGap: 3,
  chartBarRadius: 3,
  stripHeight: 8,
  stripGap: 2,
  chevronSize: 10,
  chevronStroke: 1.5,

  iconSize: {
    tab: 22,
    control: 20,
    add: 24,
  },
} as const;

export const gestureThresholds = {
  sheetDismissDistance: 120,
  sheetDismissVelocity: 800,
} as const;

export function useTabBarInset(): number {
  const insets = useSafeAreaInsets();
  return componentSizes.tabBarHeight + componentSizes.tabBarBottomGap + insets.bottom;
}

export function useAddButtonOffset(): number {
  const insets = useSafeAreaInsets();
  return (
    componentSizes.tabBarHeight +
    componentSizes.tabBarBottomGap +
    insets.bottom +
    space.md +
    componentSizes.addButtonSize
  );
}

export function useAddPillOffset(): number {
  return useAddButtonOffset();
}
