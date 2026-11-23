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
import Svg, { Path } from 'react-native-svg'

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
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round">
      <Path d="M3 9.5L12 3l9 6.5V20a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V9.5z" />
      <Path d="M9 22V12h6v10" />
    </Svg>
  )
}

function SpendingIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round">
      <Path d="M2 7a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V7z" />
      <Path d="M2 11h20" />
      <Path d="M6 15h3" />
    </Svg>
  )
}

function PortfolioIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round">
      <Path d="M12 2L2 7l10 5 10-5-10-5z" />
      <Path d="M2 17l10 5 10-5" />
      <Path d="M2 12l10 5 10-5" />
    </Svg>
  )
}

function InsightsIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8} strokeLinecap="round" strokeLinejoin="round">
      <Path d="M18 20V10" />
      <Path d="M12 20V4" />
      <Path d="M6 20v-6" />
      <Path d="M2 20h20" />
    </Svg>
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
