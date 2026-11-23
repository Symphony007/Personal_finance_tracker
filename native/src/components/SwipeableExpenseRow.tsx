/**
 * SwipeableExpenseRow component.
 * Features:
 * - Tap to edit
 * - Swipe left to delete with tactile haptic and smooth spring physics
 * - Merchant Monogram squircle tile
 * - Two-line row: Merchant title on top, Category dot + name below
 * - Right side: DisplayAmount on top, payment method (UPI / Cash) in small tertiary text below
 * - List motion: new items expand and fade in (~300ms); deleted items collapse and fade out (~300ms)
 * - Memoized with shallow prop equality for 120 FPS list virtualization
 */

import React, { useEffect, useRef } from 'react'
import { View, Text, StyleSheet } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  runOnJS,
} from 'react-native-reanimated'
import { PanGestureHandler } from 'react-native-gesture-handler'
import * as Haptics from 'expo-haptics'
import { TOKENS } from '../theme/tokens'
import { MOTION } from '../theme/motion'
import { Expense } from '../modules/stats'
import { MonogramTile } from './MonogramTile'
import { DisplayAmount } from './DisplayAmount'
import { DeleteIcon } from '../icons'
import { ScalePressable } from './ScalePressable'
import { useReduceMotion } from '../hooks/useReduceMotion'

export interface SwipeableExpenseRowProps {
  expense: Expense
  onPress: () => void
  onDelete: () => void
  isBorder?: boolean
}

export const SwipeableExpenseRow = React.memo(function SwipeableExpenseRow({
  expense,
  onPress,
  onDelete,
  isBorder = false,
}: SwipeableExpenseRowProps) {
  const isReduceMotion = useReduceMotion()
  const translateX = useSharedValue(0)
  const rowHeight = useSharedValue(isReduceMotion ? 60 : 0)
  const rowOpacity = useSharedValue(isReduceMotion ? 1 : 0)
  const isDeleting = useRef(false)

  const color = TOKENS.colors.category[expense.category] || TOKENS.colors.accent

  // On mount: expand height from 0 to 60 and fade in over 300ms
  useEffect(() => {
    if (isReduceMotion) {
      rowHeight.value = 60
      rowOpacity.value = 1
    } else {
      rowHeight.value = withTiming(60, {
        duration: MOTION.durations.listExpand,
        easing: MOTION.easings.easeOut,
      })
      rowOpacity.value = withTiming(1, {
        duration: MOTION.durations.listExpand,
        easing: MOTION.easings.easeOut,
      })
    }
  }, [isReduceMotion, rowHeight, rowOpacity])

  const finishDelete = () => {
    onDelete()
  }

  const triggerDelete = () => {
    if (isDeleting.current) return
    isDeleting.current = true
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium)

    if (isReduceMotion) {
      rowOpacity.value = withTiming(0, { duration: MOTION.durations.reducedFade }, () => {
        runOnJS(finishDelete)()
      })
    } else {
      // Collapse and fade out over 300ms
      rowOpacity.value = withTiming(0, {
        duration: MOTION.durations.listCollapse,
        easing: MOTION.easings.easeOut,
      })
      rowHeight.value = withTiming(
        0,
        {
          duration: MOTION.durations.listCollapse,
          easing: MOTION.easings.easeOut,
        },
        () => {
          runOnJS(finishDelete)()
        }
      )
    }
  }

  const handleGestureEvent = (e: any) => {
    'worklet'
    if (e.nativeEvent.translationX < 0) {
      translateX.value = Math.max(-100, e.nativeEvent.translationX)
    }
  }

  const handleGestureEnd = (e: any) => {
    'worklet'
    if (e.nativeEvent.translationX < -70) {
      translateX.value = withSpring(-350, MOTION.springs.snappy)
      runOnJS(triggerDelete)()
    } else {
      translateX.value = withSpring(0, MOTION.springs.snappy)
    }
  }

  const containerAnimatedStyle = useAnimatedStyle(() => ({
    height: rowHeight.value,
    opacity: rowOpacity.value,
  }))

  const rowAnimatedStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: translateX.value }],
  }))

  const deleteActionStyle = useAnimatedStyle(() => {
    const opacity = Math.min(1, Math.abs(translateX.value) / 60)
    return {
      opacity,
    }
  })

  return (
    <Animated.View style={[styles.container, containerAnimatedStyle]}>
      {/* Background Delete Indicator */}
      <Animated.View style={[styles.deleteBackground, deleteActionStyle]}>
        <DeleteIcon size={20} color={TOKENS.colors.negative} />
      </Animated.View>

      <PanGestureHandler
        activeOffsetX={[-12, 12]}
        failOffsetY={[-10, 10]}
        onGestureEvent={handleGestureEvent}
        onEnded={handleGestureEnd}
      >
        <Animated.View style={[styles.rowSurface, isBorder && styles.rowBorder, rowAnimatedStyle]}>
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel={`Edit ${expense.note}`}
            onPress={onPress}
            haptic="light"
            activeScale={0.98}
            style={styles.pressableContent}
          >
            <MonogramTile title={expense.note} category={expense.category} size={36} />

            <View style={styles.details}>
              <Text style={styles.title} numberOfLines={1}>
                {expense.note}
              </Text>
              <View style={styles.categoryRow}>
                <View style={[styles.categoryDot, { backgroundColor: color }]} />
                <Text style={styles.categoryName} numberOfLines={1} ellipsizeMode="tail">
                  {expense.category}
                </Text>
              </View>
            </View>

            <View style={styles.rightGroup}>
              <DisplayAmount valuePaise={-expense.amountPaise} size="base" />
              <Text style={styles.methodText}>{expense.method.toUpperCase()}</Text>
            </View>
          </ScalePressable>
        </Animated.View>
      </PanGestureHandler>
    </Animated.View>
  )
})

const styles = StyleSheet.create({
  container: {
    position: 'relative',
    backgroundColor: TOKENS.colors.s1,
    overflow: 'hidden',
  },
  deleteBackground: {
    position: 'absolute',
    right: 0,
    top: 0,
    bottom: 0,
    width: 80,
    backgroundColor: 'rgba(255, 122, 107, 0.15)',
    alignItems: 'center',
    justifyContent: 'center',
    zIndex: 1,
  },
  rowSurface: {
    backgroundColor: TOKENS.colors.s1,
    height: 60,
    justifyContent: 'center',
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.hairline,
  },
  pressableContent: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
    height: '100%',
  },
  details: {
    flex: 1,
    marginLeft: 12,
    marginRight: 10,
    justifyContent: 'center',
    minWidth: 0,
  },
  title: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.text,
    letterSpacing: -0.1,
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 2,
  },
  categoryDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    marginRight: 6,
  },
  categoryName: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textSecondary,
  },
  rightGroup: {
    alignItems: 'flex-end',
    justifyContent: 'center',
    flexShrink: 0,
  },
  methodText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10.5,
    color: TOKENS.colors.textTertiary,
    marginTop: 2,
    letterSpacing: 0.3,
  },
})
