/**
 * ProgressRing component: Circular SVG progress ring for budget limits.
 */

import React from 'react'
import { View, Text, StyleSheet } from 'react-native'
import Svg, { Circle } from 'react-native-svg'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'

interface ProgressRingProps {
  percentage: number // 0 to 1+
  label?: string
  size?: number
}

export function ProgressRing({ percentage, label, size = 52 }: ProgressRingProps) {
  const strokeWidth = 4
  const radius = (size - strokeWidth) / 2
  const circumference = 2 * Math.PI * radius
  const clamped = Math.min(Math.max(0, percentage), 1.5)
  const strokeDashoffset = circumference - Math.min(1, clamped) * circumference
  const isOver = percentage > 1
  const strokeColor = isOver ? TOKENS.colors.bad : TOKENS.colors.lime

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
        {/* Progress arc */}
        <Circle
          cx={size / 2}
          cy={size / 2}
          r={radius}
          stroke={strokeColor}
          strokeWidth={strokeWidth}
          strokeDasharray={`${circumference} ${circumference}`}
          strokeDashoffset={strokeDashoffset}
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
}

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
