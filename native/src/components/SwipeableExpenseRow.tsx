/**
 * SwipeableExpenseRow component.
 * Features:
 * - Tap to edit
 * - Swipe left to delete with tactile haptic and smooth spring physics
 * - Merchant Monogram squircle tile
 * - Two-line row: Merchant title on top, Category dot + name below
 * - Right side: DisplayAmount on top, payment method (UPI / Cash) in small tertiary text below
 * - Memoized with shallow prop equality for 120 FPS list virtualization
 */

import React from 'react'
import { View, Text, StyleSheet } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  runOnJS,
} from 'react-native-reanimated'
import { PanGestureHandler } from 'react-native-gesture-handler'
import * as Haptics from 'expo-haptics'
import { TOKENS } from '../theme/tokens'
import { Expense } from '../modules/stats'
import { MonogramTile } from './MonogramTile'
import { DisplayAmount } from './DisplayAmount'
import { DeleteIcon } from '../icons'
import { ScalePressable } from './ScalePressable'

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
  const translateX = useSharedValue(0)
  const color = TOKENS.colors.category[expense.category] || TOKENS.colors.accent

  const triggerDelete = () => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium)
    onDelete()
  }

  const handleGestureEvent = (e: any) => {
    'worklet'
    // Only allow swiping left (negative translation)
    if (e.nativeEvent.translationX < 0) {
      translateX.value = Math.max(-100, e.nativeEvent.translationX)
    }
  }

  const handleGestureEnd = (e: any) => {
    'worklet'
    if (e.nativeEvent.translationX < -70) {
      translateX.value = withSpring(-350, { damping: 20, stiffness: 220 })
      runOnJS(triggerDelete)()
    } else {
      translateX.value = withSpring(0, { damping: 20, stiffness: 240 })
    }
  }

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
    <View style={styles.container}>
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
                <Text style={styles.categoryName}>{expense.category}</Text>
              </View>
            </View>

            <View style={styles.rightGroup}>
              <DisplayAmount valuePaise={-expense.amountPaise} size="base" />
              <Text style={styles.methodText}>{expense.method.toUpperCase()}</Text>
            </View>
          </ScalePressable>
        </Animated.View>
      </PanGestureHandler>
    </View>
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
    zIndex: 2,
  },
  pressableContent: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
    paddingVertical: 12,
    minHeight: 56,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.hairline,
  },
  details: {
    flex: 1,
    marginLeft: 12,
    marginRight: TOKENS.spacing.md,
  },
  title: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.textPrimary,
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    marginTop: 3,
  },
  categoryDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
  },
  categoryName: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textSecondary,
  },
  rightGroup: {
    alignItems: 'flex-end',
    justifyContent: 'center',
  },
  methodText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
    marginTop: 2,
  },
})
