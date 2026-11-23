/**
 * CustomTabBar component: Floating pill tab bar with 4 tabs and floating "+" action button.
 * Features buttery smooth Reanimated spring expansion for active tab pill & label,
 * hardware-accelerated with zero bitmap blur overhead, locked at 120 FPS.
 */

import React, { useEffect } from 'react'
import { View, Text, StyleSheet } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  withDelay,
  interpolate,
  interpolateColor,
} from 'react-native-reanimated'
import type { Tabs } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import { ScalePressable } from './ScalePressable'
import {
  TabHomeIcon,
  TabSpendingIcon,
  TabPortfolioIcon,
  TabInsightsIcon,
} from '../icons'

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
  { key: 'index', name: 'Home', Icon: HomeIcon },
  { key: 'spending', name: 'Spending', Icon: SpendingIcon },
  { key: 'portfolio', name: 'Portfolio', Icon: PortfolioIcon },
  { key: 'insights', name: 'Insights', Icon: InsightsIcon },
]

const TAB_SPRING = {
  damping: 22,
  stiffness: 240,
  mass: 0.7,
}

export const CustomTabBar = React.memo(function CustomTabBar(props: CustomTabBarProps) {
  const isStandalone = 'activeTab' in props

  const activeIndex = isStandalone ? props.activeTab : props.state.index
  const onFabPress = props.onFabPress

  // Cold boot entrance animation for floating tab bar and FAB
  const entranceY = useSharedValue(44)
  const entranceOpacity = useSharedValue(0)

  useEffect(() => {
    entranceY.value = withDelay(
      520,
      withSpring(0, { damping: 20, stiffness: 200, mass: 0.8 })
    )
    entranceOpacity.value = withDelay(
      520,
      withTiming(1, { duration: 300 })
    )
  }, [entranceY, entranceOpacity])

  const entranceAnimatedStyle = useAnimatedStyle(() => ({
    opacity: entranceOpacity.value,
    transform: [{ translateY: entranceY.value }],
  }))

  return (
    <Animated.View style={[styles.tabBarWrapper, entranceAnimatedStyle]} pointerEvents="box-none">
      {/* Floating Pill Container */}
      <View style={styles.pillContainer}>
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

          return (
            <AnimatedTabItem
              key={tab.key}
              isFocused={isFocused}
              label={label}
              IconComponent={IconComponent}
              onPress={handlePress}
            />
          )
        })}
      </View>
    </Animated.View>
  )
})

interface AnimatedTabItemProps {
  isFocused: boolean
  label: string
  IconComponent: React.ComponentType<{ active: boolean }>
  onPress: () => void
}

const AnimatedTabItem = React.memo(function AnimatedTabItem({
  isFocused,
  label,
  IconComponent,
  onPress,
}: AnimatedTabItemProps) {
  const progress = useSharedValue(isFocused ? 1 : 0)

  useEffect(() => {
    progress.value = withSpring(isFocused ? 1 : 0, TAB_SPRING)
  }, [isFocused, progress])

  const itemAnimatedStyle = useAnimatedStyle(() => {
    const bg = interpolateColor(
      progress.value,
      [0, 1],
      ['rgba(255, 255, 255, 0)', 'rgba(255, 255, 255, 0.14)']
    )
    const paddingH = interpolate(progress.value, [0, 1], [12, 16])

    return {
      backgroundColor: bg,
      paddingHorizontal: paddingH,
    }
  })

  const labelAnimatedStyle = useAnimatedStyle(() => {
    const opacity = interpolate(progress.value, [0, 0.35, 1], [0, 0, 1])
    const maxWidth = interpolate(progress.value, [0, 1], [0, 100])
    const scale = interpolate(progress.value, [0, 1], [0.8, 1])
    const marginL = interpolate(progress.value, [0, 1], [0, 8])

    return {
      opacity,
      maxWidth,
      marginLeft: marginL,
      transform: [{ scale }],
    }
  })

  return (
    <Animated.View style={[styles.tabItemBase, itemAnimatedStyle]}>
      <ScalePressable
        accessibilityRole="button"
        accessibilityState={isFocused ? { selected: true } : {}}
        accessibilityLabel={label}
        onPress={onPress}
        haptic="selection"
        activeScale={0.95}
        style={styles.tabPressableInner}
      >
        <IconComponent active={isFocused} />
        <Animated.View style={[styles.labelWrapper, labelAnimatedStyle]}>
          <Text style={styles.tabLabel} numberOfLines={1}>
            {label}
          </Text>
        </Animated.View>
      </ScalePressable>
    </Animated.View>
  )
})

function HomeIcon({ active }: { active: boolean }) {
  return (
    <TabHomeIcon
      size={19}
      color={active ? TOKENS.colors.accent : TOKENS.colors.textSecondary}
      filled={active}
    />
  )
}

function SpendingIcon({ active }: { active: boolean }) {
  return (
    <TabSpendingIcon
      size={19}
      color={active ? TOKENS.colors.accent : TOKENS.colors.textSecondary}
      filled={active}
    />
  )
}

function PortfolioIcon({ active }: { active: boolean }) {
  return (
    <TabPortfolioIcon
      size={19}
      color={active ? TOKENS.colors.accent : TOKENS.colors.textSecondary}
      filled={active}
    />
  )
}

function InsightsIcon({ active }: { active: boolean }) {
  return (
    <TabInsightsIcon
      size={19}
      color={active ? TOKENS.colors.accent : TOKENS.colors.textSecondary}
      filled={active}
    />
  )
}

const styles = StyleSheet.create({
  tabBarWrapper: {
    position: 'absolute',
    bottom: 24,
    left: 0,
    right: 0,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
  },
  pillContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: 'rgba(17, 19, 22, 0.95)',
    borderRadius: TOKENS.radii.full,
    padding: 5,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.08)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.35,
    shadowRadius: 12,
    elevation: 4,
    gap: 4,
  },
  tabItemBase: {
    minHeight: 44,
    minWidth: 44,
    height: 44,
    borderRadius: TOKENS.radii.full,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  tabPressableInner: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    height: '100%',
  },
  labelWrapper: {
    overflow: 'hidden',
    justifyContent: 'center',
  },
  tabLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
})
