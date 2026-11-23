import React, { useState } from 'react'
import {
  View,
  Text,
  StyleSheet,
  LayoutChangeEvent,
  StyleProp,
  ViewStyle,
} from 'react-native'
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withSpring,
} from 'react-native-reanimated'
import { ScalePressable } from './ScalePressable'
import { TOKENS } from '../theme/tokens'
import { MOTION } from '../theme/motion'

export interface SegmentOption<T extends string> {
  value: T
  label: string
}

export interface SlidingSegmentedControlProps<T extends string> {
  options: readonly SegmentOption<T>[] | SegmentOption<T>[]
  selectedValue: T
  onSelect: (value: T) => void
  style?: StyleProp<ViewStyle>
}

/**
 * Premium segmented toggle control with a sliding pill indicator.
 * Smoothly translates using spring physics underneath active tab item.
 */
export function SlidingSegmentedControl<T extends string>({
  options,
  selectedValue,
  onSelect,
  style,
}: SlidingSegmentedControlProps<T>) {
  const [containerWidth, setContainerWidth] = useState(0)
  const pillOffset = useSharedValue(0)
  const pillWidth = useSharedValue(0)

  const activeIndex = options.findIndex((o) => o.value === selectedValue)

  const handleLayout = (e: LayoutChangeEvent) => {
    const width = e.nativeEvent.layout.width
    setContainerWidth(width)
    if (options.length > 0) {
      const itemWidth = (width - 6) / options.length
      pillWidth.value = itemWidth
      pillOffset.value = activeIndex >= 0 ? 3 + activeIndex * itemWidth : 3
    }
  }

  React.useEffect(() => {
    if (containerWidth > 0 && options.length > 0) {
      const itemWidth = (containerWidth - 6) / options.length
      pillWidth.value = itemWidth
      const targetOffset = 3 + (activeIndex >= 0 ? activeIndex : 0) * itemWidth
      pillOffset.value = withSpring(targetOffset, MOTION.springs.snappy)
    }
  }, [activeIndex, containerWidth, options.length, pillOffset, pillWidth])

  const pillAnimatedStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: pillOffset.value }],
    width: pillWidth.value,
  }))

  return (
    <View style={[styles.container, style]} onLayout={handleLayout}>
      {containerWidth > 0 && (
        <Animated.View style={[styles.pill, pillAnimatedStyle]} />
      )}
      <View style={styles.tabsRow}>
        {options.map((opt) => {
          const isSelected = opt.value === selectedValue
          return (
            <ScalePressable
              key={opt.value}
              haptic="selection"
              onPress={() => onSelect(opt.value)}
              style={styles.tabItem}
            >
              <Text
                style={[
                  styles.tabText,
                  isSelected && styles.tabTextActive,
                ]}
              >
                {opt.label}
              </Text>
            </ScalePressable>
          )
        })}
      </View>
    </View>
  )
}

const styles = StyleSheet.create({
  container: {
    height: 38,
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.full,
    padding: 3,
    position: 'relative',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.borderSubtle,
  },
  pill: {
    position: 'absolute',
    top: 3,
    bottom: 3,
    backgroundColor: TOKENS.colors.cardElevated,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.25,
    shadowRadius: 4,
    elevation: 3,
  },
  tabsRow: {
    flexDirection: 'row',
    width: '100%',
    height: '100%',
  },
  tabItem: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
    zIndex: 1,
  },
  tabText: {
    fontSize: TOKENS.fontSizes.sm,
    fontFamily: TOKENS.fonts.medium,
    color: TOKENS.colors.textMuted,
  },
  tabTextActive: {
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.semiBold,
  },
})
