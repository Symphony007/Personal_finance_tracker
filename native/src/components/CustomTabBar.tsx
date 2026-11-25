/**
 * CustomTabBar component.
 * Floating tab bar pill with:
 * - ONE sliding highlight shape that springs smoothly between tabs
 * - Solid, opaque surface (#131415 with hairline border) ensuring content NEVER bleeds through
 * - Separate circular "+" attached to the pill's right side on Home, Spending, and Portfolio
 * - Respects safe area insets and safe bottom padding
 * - Hardware-accelerated UI-thread transitions
 */

import React, { useEffect, useState } from 'react'
import { View, Text, StyleSheet, LayoutChangeEvent } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  withDelay,
} from 'react-native-reanimated'
import { useSafeAreaInsets } from 'react-native-safe-area-context'
import type { Tabs } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import { ScalePressable } from './ScalePressable'
import {
  TabHomeIcon,
  TabSpendingIcon,
  TabPortfolioIcon,
  TabInsightsIcon,
  AddIcon,
} from '../icons'
import { useSheets } from './SheetContext'
import { isTabLive } from '../config/features'

type BottomTabBarProps = Parameters<NonNullable<React.ComponentProps<typeof Tabs>['tabBar']>>[0]

export interface StandaloneTabBarProps {
  activeTab: number
  onSelectTab: (index: number) => void
  onFabPress?: () => void
}

export type CustomTabBarProps =
  | (BottomTabBarProps & { onFabPress?: () => void })
  | StandaloneTabBarProps

const TABS_CONFIG = [
  { key: 'index', name: 'Home', Icon: TabHomeIcon },
  { key: 'spending', name: 'Spending', Icon: TabSpendingIcon },
  { key: 'portfolio', name: 'Portfolio', Icon: TabPortfolioIcon },
  { key: 'insights', name: 'Insights', Icon: TabInsightsIcon },
]

const SLIDE_SPRING = {
  damping: 22,
  stiffness: 240,
  mass: 0.7,
}

export const CustomTabBar = React.memo(function CustomTabBar(props: CustomTabBarProps) {
  const insets = useSafeAreaInsets()
  const { openAddExpense, openAddAsset } = useSheets()

  const isStandalone = 'activeTab' in props
  const activeIndex = isStandalone ? props.activeTab : props.state.index
  const onFabPress = props.onFabPress

  // Tab widths and positions for the sliding highlight shape
  const [tabLayouts, setTabLayouts] = useState<Array<{ x: number; width: number }>>([])
  const highlightX = useSharedValue(0)
  const highlightWidth = useSharedValue(0)
  const highlightOpacity = useSharedValue(0)

  // Cold boot entrance animation
  const entranceY = useSharedValue(44)
  const entranceOpacity = useSharedValue(0)

  useEffect(() => {
    entranceY.value = withDelay(400, withSpring(0, { damping: 20, stiffness: 200, mass: 0.8 }))
    entranceOpacity.value = withDelay(400, withTiming(1, { duration: 250 }))
  }, [entranceY, entranceOpacity])

  // Update sliding highlight whenever activeIndex or layouts change
  useEffect(() => {
    if (tabLayouts[activeIndex]) {
      const { x, width } = tabLayouts[activeIndex]
      highlightX.value = withSpring(x, SLIDE_SPRING)
      highlightWidth.value = withSpring(width, SLIDE_SPRING)
      highlightOpacity.value = withTiming(1, { duration: 150 })
    }
  }, [activeIndex, tabLayouts, highlightX, highlightWidth, highlightOpacity])

  const highlightAnimatedStyle = useAnimatedStyle(() => ({
    opacity: highlightOpacity.value,
    transform: [{ translateX: highlightX.value }],
    width: highlightWidth.value,
  }))

  const entranceAnimatedStyle = useAnimatedStyle(() => ({
    opacity: entranceOpacity.value,
    transform: [{ translateY: entranceY.value }],
  }))

  const handleFabPress = () => {
    if (onFabPress) {
      onFabPress()
      return
    }
    if (activeIndex === 2) {
      openAddAsset()
    } else {
      openAddExpense()
    }
  }

  // Show circular "+" ONLY on tabs that are live in LIVE_TABS
  const currentTabKey = TABS_CONFIG[activeIndex]?.key || 'spending'
  const showFab = isTabLive(currentTabKey)

  const bottomInset = Math.max(16, insets.bottom + 8)

  return (
    <Animated.View
      style={[styles.tabBarWrapper, { bottom: bottomInset }, entranceAnimatedStyle]}
      pointerEvents="box-none"
    >
      <View style={styles.barRow}>
        {/* Main Floating Pill Container */}
        <View style={styles.pillContainer}>
          {/* ONE continuous sliding highlight shape */}
          <Animated.View style={[styles.slidingHighlight, highlightAnimatedStyle]} />

          {TABS_CONFIG.map((tab, index) => {
            const isFocused = activeIndex === index
            const IconComponent = tab.Icon
            const label = tab.name

            const handlePress = () => {
              if (isStandalone) {
                props.onSelectTab(index)
              } else {
                const route = props.state.routes[index]
                if (!route) return
                const event = props.emitter.emit({
                  type: 'tabPress',
                  target: route.key,
                  canPreventDefault: true,
                })
                if (!isFocused && !event.defaultPrevented) {
                  props.navigateToTab(route.key)
                }
              }
            }

            const onLayout = (e: LayoutChangeEvent) => {
              const { x, width } = e.nativeEvent.layout
              setTabLayouts((prev) => {
                const updated = [...prev]
                updated[index] = { x, width }
                return updated
              })
            }

            return (
              <ScalePressable
                key={tab.key}
                accessibilityRole="button"
                accessibilityState={isFocused ? { selected: true } : {}}
                accessibilityLabel={label}
                onPress={handlePress}
                onLayout={onLayout}
                haptic="selection"
                activeScale={0.94}
                style={[styles.tabItem, isFocused && styles.tabItemFocused]}
              >
                <IconComponent
                  size={19}
                  color={isFocused ? TOKENS.colors.accent : TOKENS.colors.textSecondary}
                  filled={isFocused}
                />
                {isFocused && (
                  <Text style={styles.tabLabelFocused} numberOfLines={1}>
                    {label}
                  </Text>
                )}
              </ScalePressable>
            )
          })}
        </View>

        {/* Separate circular "+" attached to pill's right side on Home, Spending, and Portfolio */}
        {showFab && (
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="Add new item"
            onPress={handleFabPress}
            haptic="medium"
            activeScale={0.90}
            style={styles.fabButton}
          >
            <AddIcon size={22} color={TOKENS.colors.canvas} strokeWidth={2.4} />
          </ScalePressable>
        )}
      </View>
    </Animated.View>
  )
})

const styles = StyleSheet.create({
  tabBarWrapper: {
    position: 'absolute',
    left: 0,
    right: 0,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: TOKENS.spacing.md,
    zIndex: 100,
  },
  barRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  pillContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: TOKENS.colors.s1, // Completely opaque, content never bleeds through
    borderRadius: TOKENS.radii.full,
    padding: 4,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.45,
    shadowRadius: 14,
    elevation: 8,
    position: 'relative',
  },
  slidingHighlight: {
    position: 'absolute',
    top: 4,
    bottom: 4,
    backgroundColor: TOKENS.colors.s2,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairlineFocus,
    zIndex: 1,
  },
  tabItem: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 11,
    paddingVertical: 8,
    minHeight: 38,
    borderRadius: TOKENS.radii.full,
    gap: 6,
    zIndex: 2,
  },
  tabItemFocused: {
    paddingHorizontal: 13,
  },
  tabLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 12.5,
  },
  tabLabelFocused: {
    color: TOKENS.colors.textPrimary,
  },
  tabLabelMuted: {
    color: TOKENS.colors.textSecondary,
  },
  fabButton: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: TOKENS.colors.accent,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.12)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.4,
    shadowRadius: 10,
    elevation: 8,
  },
})
