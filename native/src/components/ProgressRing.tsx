/**
 * ProgressRing component: Animated circular SVG progress ring for budget limits.
 * Uses Reanimated to smoothly draw the stroke arc on the UI thread.
 */

import React, { useEffect } from 'react'
import { View, Text, StyleSheet } from 'react-native'
import Svg, { Circle } from 'react-native-svg'
import Animated, {
  useSharedValue,
  useAnimatedProps,
  withTiming,
  Easing,
} from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'

const AnimatedCircle = Animated.createAnimatedComponent(Circle)

interface ProgressRingProps {
  percentage: number // 0 to 1+
  label?: string
  size?: number
}

export const ProgressRing = React.memo(function ProgressRing({
  percentage,
  label,
  size = 52,
}: ProgressRingProps) {
  const strokeWidth = 4
  const radius = (size - strokeWidth) / 2
  const circumference = 2 * Math.PI * radius
  const clamped = Math.min(Math.max(0, percentage), 1.5)
  const targetOffset = circumference - Math.min(1, clamped) * circumference
  const isOver = percentage > 1
  const strokeColor = isOver ? TOKENS.colors.bad : TOKENS.colors.lime

  const strokeDashoffset = useSharedValue(circumference)

  useEffect(() => {
    strokeDashoffset.value = withTiming(targetOffset, {
      duration: 650,
      easing: Easing.out(Easing.cubic),
    })
  }, [targetOffset, strokeDashoffset])

  const animatedProps = useAnimatedProps(() => ({
    strokeDashoffset: strokeDashoffset.value,
  }))

  return (
    <View style={[styles.container, { width: size, height: size }]}>
      <Svg width={size} height={size} style={styles.svg}>
        {/* Background track */}
        <Circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke="rgba(255, 255, 255, 0.08)"
          strokeWidth={strokeWidth}
          fill="none"
        />
        {/* Animated Progress arc */}
        <AnimatedCircle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke={strokeColor}
          strokeWidth={strokeWidth}
          strokeDasharray={`${circumference} ${circumference}`}
          animatedProps={animatedProps}
          strokeLinecap="round"
          fill="none"
        />
      </Svg>
      <View style={styles.labelContainer}>
        <Text style={[styles.labelText, isOver && { color: TOKENS.colors.bad }]}>
          {label ?? `${Math.round(percentage * 100)}%`}
        </Text>
      </View>
    </View>
  )
})

const styles = StyleSheet.create({
  container: {
    position: 'relative',
    alignItems: 'center',
    justifyContent: 'center',
  },
  svg: {
    transform: [{ rotate: '-90deg' }],
  },
  labelContainer: {
    position: 'absolute',
    top: 0,
    left: 0,
    right: 0,
    bottom: 0,
    alignItems: 'center',
    justifyContent: 'center',
  },
  labelText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
})
