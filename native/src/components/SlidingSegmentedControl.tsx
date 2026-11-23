import React, { useState, useEffect } from 'react'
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
  withSequence,
  withTiming,
} from 'react-native-reanimated'
import { ScalePressable } from './ScalePressable'
import { TOKENS } from '../theme/tokens'
import { MOTION } from '../theme/motion'
import { useReduceMotion } from '../hooks/useReduceMotion'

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
 * Premium segmented toggle control with a sliding pill indicator that stretches slightly during transitions.
 * Smoothly translates using spring physics (MOTION.springs.stretch) and respects useReduceMotion().
 */
export function SlidingSegmentedControl<T extends string>({
  options,
  selectedValue,
  onSelect,
  style,
}: SlidingSegmentedControlProps<T>) {
  const isReduceMotion = useReduceMotion()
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

  useEffect(() => {
    if (containerWidth > 0 && options.length > 0) {
      const itemWidth = (containerWidth - 6) / options.length
      const targetOffset = 3 + (activeIndex >= 0 ? activeIndex : 0) * itemWidth

      if (isReduceMotion) {
        pillWidth.value = itemWidth
        pillOffset.value = withTiming(targetOffset, { duration: MOTION.durations.reducedFade })
      } else {
        // Stretch slightly during translation, then snap back cleanly
        pillWidth.value = withSequence(
          withTiming(itemWidth * 1.15, { duration: 90 }),
          withSpring(itemWidth, MOTION.springs.stretch)
        )
        pillOffset.value = withSpring(targetOffset, MOTION.springs.stretch)
      }
    }
  }, [activeIndex, containerWidth, options.length, pillOffset, pillWidth, isReduceMotion])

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
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.full,
    padding: 3,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    position: 'relative',
    height: 38,
    justifyContent: 'center',
  },
  pill: {
    position: 'absolute',
    top: 3,
    bottom: 3,
    left: 0,
    backgroundColor: TOKENS.colors.s3,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  tabsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    width: '100%',
    height: '100%',
  },
  tabItem: {
    flex: 1,
    height: '100%',
    alignItems: 'center',
    justifyContent: 'center',
    zIndex: 1,
  },
  tabText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13,
    color: TOKENS.colors.textSecondary,
  },
  tabTextActive: {
    fontFamily: TOKENS.fonts.semiBold,
    color: TOKENS.colors.text,
  },
})
