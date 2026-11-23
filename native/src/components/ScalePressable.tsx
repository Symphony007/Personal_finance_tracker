import React, { useCallback } from 'react'
import {
  Pressable,
  PressableProps,
  StyleProp,
  ViewStyle,
} from 'react-native'
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withSpring,
} from 'react-native-reanimated'
import * as Haptics from 'expo-haptics'
import { MOTION } from '../theme/motion'

const AnimatedPressableBase = Animated.createAnimatedComponent(Pressable)

export type HapticFeedback = 'light' | 'medium' | 'heavy' | 'selection' | 'none'

export interface ScalePressableProps extends Omit<PressableProps, 'style'> {
  style?: StyleProp<ViewStyle>
  activeScale?: number
  activeOpacity?: number
  haptic?: HapticFeedback
  children: React.ReactNode
}

/**
 * Premium spring-physics pressable.
 * Runs completely on the UI thread with zero JS bridge lag.
 * Provides micro-scale animation and optional haptic click feedback.
 */
export const ScalePressable = React.memo(function ScalePressable({
  style,
  activeScale = 0.96,
  activeOpacity = 0.9,
  haptic = 'none',
  onPressIn,
  onPressOut,
  onPress,
  disabled,
  children,
  ...rest
}: ScalePressableProps) {
  const scale = useSharedValue(1)
  const opacity = useSharedValue(1)

  const triggerHaptic = useCallback(() => {
    if (disabled || haptic === 'none') return
    try {
      switch (haptic) {
        case 'light':
          Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light)
          break
        case 'medium':
          Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium)
          break
        case 'heavy':
          Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Heavy)
          break
        case 'selection':
          Haptics.selectionAsync()
          break
      }
    } catch {
      // Haptics not available on some platforms/emulators; safe fallback
    }
  }, [disabled, haptic])

  const handlePressIn = useCallback(
    (e: any) => {
      if (disabled) return
      scale.value = withSpring(activeScale, MOTION.springs.snappy)
      opacity.value = withSpring(activeOpacity, MOTION.springs.snappy)
      triggerHaptic()
      onPressIn?.(e)
    },
    [disabled, activeScale, activeOpacity, triggerHaptic, onPressIn, scale, opacity]
  )

  const handlePressOut = useCallback(
    (e: any) => {
      scale.value = withSpring(1, MOTION.springs.snappy)
      opacity.value = withSpring(1, MOTION.springs.snappy)
      onPressOut?.(e)
    },
    [scale, opacity, onPressOut]
  )

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
    opacity: opacity.value,
  }))

  return (
    <AnimatedPressableBase
      {...rest}
      disabled={disabled}
      onPressIn={handlePressIn}
      onPressOut={handlePressOut}
      onPress={onPress}
      style={[style, animatedStyle]}
    >
      {children}
    </AnimatedPressableBase>
  )
})
