/**
 * SwipeToConfirm component.
 * Deliberate, tactile swipe gesture required for dangerous/destructive actions
 * (e.g., clearing demo data).
 * Follows design reference ref-4.
 */

import React from 'react'
import { View, Text, StyleSheet, LayoutChangeEvent } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  runOnJS,
} from 'react-native-reanimated'
import { PanGestureHandler, GestureHandlerRootView } from 'react-native-gesture-handler'
import * as Haptics from 'expo-haptics'
import { TOKENS } from '../theme/tokens'
import { ChevronIcon } from '../icons'

export interface SwipeToConfirmProps {
  label: string
  confirmText?: string
  onConfirm: () => void
  disabled?: boolean
}

export const SwipeToConfirm = React.memo(function SwipeToConfirm({
  label,
  confirmText = 'Confirmed',
  onConfirm,
  disabled = false,
}: SwipeToConfirmProps) {
  const [trackWidth, setTrackWidth] = React.useState(280)
  const [confirmed, setConfirmed] = React.useState(false)

  const translateX = useSharedValue(0)
  const KNOB_WIDTH = 48

  const handleLayout = (e: LayoutChangeEvent) => {
    setTrackWidth(e.nativeEvent.layout.width)
  }

  const triggerConfirm = () => {
    setConfirmed(true)
    Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success)
    onConfirm()
    setTimeout(() => {
      setConfirmed(false)
      translateX.value = withSpring(0, { damping: 20, stiffness: 220 })
    }, 1500)
  }

  const handleGestureEvent = (e: any) => {
    'worklet'
    const maxSlide = trackWidth - KNOB_WIDTH - 8
    const clamped = Math.max(0, Math.min(e.nativeEvent.translationX, maxSlide))
    translateX.value = clamped
  }

  const handleGestureEnd = (e: any) => {
    'worklet'
    const maxSlide = trackWidth - KNOB_WIDTH - 8
    if (e.nativeEvent.translationX >= maxSlide * 0.85) {
      translateX.value = withSpring(maxSlide)
      runOnJS(triggerConfirm)()
    } else {
      translateX.value = withSpring(0, { damping: 20, stiffness: 220 })
    }
  }

  const knobStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: translateX.value }],
  }))

  const fillStyle = useAnimatedStyle(() => ({
    width: translateX.value + KNOB_WIDTH + 8,
  }))

  return (
    <View style={styles.container} onLayout={handleLayout}>
      <Animated.View style={[styles.activeFill, fillStyle]} />

      <Text style={styles.trackLabel}>{confirmed ? confirmText : label}</Text>

      <PanGestureHandler
        onGestureEvent={handleGestureEvent}
        onEnded={handleGestureEnd}
        enabled={!disabled && !confirmed}
      >
        <Animated.View style={[styles.knob, knobStyle]}>
          <ChevronIcon size={18} color={TOKENS.colors.canvas} direction="right" strokeWidth={2.4} />
        </Animated.View>
      </PanGestureHandler>
    </View>
  )
})

const styles = StyleSheet.create({
  container: {
    height: 52,
    backgroundColor: TOKENS.colors.s2,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    justifyContent: 'center',
    paddingHorizontal: 4,
    overflow: 'hidden',
    position: 'relative',
  },
  activeFill: {
    position: 'absolute',
    left: 0,
    top: 0,
    bottom: 0,
    backgroundColor: 'rgba(255, 122, 107, 0.20)',
    borderRadius: TOKENS.radii.full,
  },
  trackLabel: {
    position: 'absolute',
    left: 0,
    right: 0,
    textAlign: 'center',
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.textSecondary,
    pointerEvents: 'none',
  },
  knob: {
    width: 44,
    height: 44,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.negative,
    alignItems: 'center',
    justifyContent: 'center',
    zIndex: 2,
  },
})
