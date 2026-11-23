/**
 * CustomTabBar component: Floating pill tab bar with 4 tabs and floating "+" action button.
 * Matches prototype layout: Active tab displays label and icon; inactive tabs show icon only.
 * Derives active tab strictly from state.index and passes route.key to navigateToTab.
 */

import React from 'react'
import { View, Text, StyleSheet, Pressable } from 'react-native'
import type { Tabs } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import Svg, { Path } from 'react-native-svg'

type BottomTabBarProps = Parameters<NonNullable<React.ComponentProps<typeof Tabs>['tabBar']>>[0]

interface CustomTabBarProps extends BottomTabBarProps {
  onFabPress: () => void
}

const TAB_ICONS: Record<string, React.ComponentType<{ active: boolean }>> = {
  index: HomeIcon,
  spending: SpendingIcon,
  portfolio: PortfolioIcon,
  insights: InsightsIcon,
}

const TAB_DEFAULT_LABELS: Record<string, string> = {
  index: 'Home',
  spending: 'Spending',
  portfolio: 'Portfolio',
  insights: 'Insights',
}

export function CustomTabBar({
  state,
  descriptors,
  emitter,
  navigateToTab,
  onFabPress,
}: CustomTabBarProps) {
  return (
    <View style={styles.tabBarWrapper} pointerEvents="box-none">
      {/* Floating Action Button (FAB) */}
      <Pressable
        accessibilityRole="button"
        accessibilityLabel="Add new item"
        onPress={onFabPress}
        style={({ pressed }) => [styles.fab, pressed && styles.fabPressed]}
      >
        <Text style={styles.fabText}>+</Text>
      </Pressable>

      {/* Floating Pill Container */}
      <View style={styles.pillContainer}>
        {state.routes.map((route, index) => {
          const isFocused = state.index === index
          const descriptor = descriptors[route.key]
          const options = descriptor?.options
          const IconComponent = TAB_ICONS[route.name] ?? HomeIcon
          const label = options?.title ?? TAB_DEFAULT_LABELS[route.name] ?? route.name

          const onPress = () => {
            const event = emitter.emit({
              type: 'tabPress',
              target: route.key,
              canPreventDefault: true,
            })

            if (!isFocused && !event.defaultPrevented) {
              navigateToTab(route.key)
            }
          }

          const onLongPress = () => {
            emitter.emit({
              type: 'tabLongPress',
              target: route.key,
            })
          }

          return (
            <Pressable
              key={route.key}
              accessibilityRole="button"
              accessibilityState={isFocused ? { selected: true } : {}}
              accessibilityLabel={options?.tabBarAccessibilityLabel ?? label}
              onPress={onPress}
              onLongPress={onLongPress}
              style={({ pressed }) => [
                styles.tabItem,
                isFocused && styles.tabItemActive,
                pressed && styles.tabPressed,
              ]}
            >
              <IconComponent active={isFocused} />
              {isFocused && <Text style={styles.tabLabel}>{label}</Text>}
            </Pressable>
          )
        })}
      </View>
    </View>
  )
}

function HomeIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8}>
      <Path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" />
      <Path d="M9 22V12h6v10" />
    </Svg>
  )
}

function SpendingIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8}>
      <Path d="M21 12V7H5a2 2 0 0 1 0-4h14v4" />
      <Path d="M3 7v14a2 2 0 0 0 2 2h16v-5" />
      <Path d="M18 12a2 2 0 0 0 0 4h4v-4z" />
    </Svg>
  )
}

function PortfolioIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8}>
      <Path d="M12 2v20" />
      <Path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6" />
    </Svg>
  )
}

function InsightsIcon({ active }: { active: boolean }) {
  const color = active ? TOKENS.colors.text : TOKENS.colors.textWhite45
  return (
    <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8}>
      <Path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z" />
    </Svg>
  )
}

const styles = StyleSheet.create({
  tabBarWrapper: {
    position: 'absolute',
    bottom: 20,
    left: 0,
    right: 0,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
  },
  pillContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: '#1b1d1f',
    borderRadius: TOKENS.radii.full,
    padding: 5,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.1)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.45,
    shadowRadius: 16,
    elevation: 10,
    gap: 4,
  },
  tabItem: {
    minHeight: 44,
    minWidth: 44,
    height: 44,
    borderRadius: TOKENS.radii.full,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 12,
  },
  tabItemActive: {
    backgroundColor: 'rgba(255, 255, 255, 0.14)',
    paddingHorizontal: 16,
    gap: 8,
  },
  tabLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  tabPressed: {
    opacity: 0.7,
  },
  fab: {
    position: 'absolute',
    bottom: 74,
    right: TOKENS.spacing.xl,
    width: 52,
    height: 52,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.lime,
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.5,
    shadowRadius: 12,
    elevation: 8,
  },
  fabPressed: {
    opacity: 0.85,
    transform: [{ scale: 0.94 }],
  },
  fabText: {
    fontSize: 30,
    fontFamily: TOKENS.fonts.regular,
    color: '#000000',
    lineHeight: 32,
    marginTop: -2,
  },
})
