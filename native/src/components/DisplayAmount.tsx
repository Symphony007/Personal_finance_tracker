/**
 * DisplayAmount component.
 * Decimal-decoupled precision currency display:
 * - Tabular numerals everywhere (zero layout jitter)
 * - Whole rupees: large, Geist-Medium / SemiBold with slightly tight tracking
 * - Paise decimals: ~55% scale, muted tertiary color
 * - Rupee symbol: ~70% scale, baseline-aligned
 * - Masked balance support: renders '₹ ••••••' when masked with smooth 150ms transition
 * - Hero roll: ~700ms ease-out count up on appearance & change
 */

import React, { useState, useEffect, useRef } from 'react'
import { Text, StyleSheet, TextStyle, StyleProp } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
} from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'
import { MOTION } from '../theme/motion'
import { useReduceMotion } from '../hooks/useReduceMotion'

export type DisplayAmountSize = 'sm' | 'base' | 'lg' | 'xl' | 'xxl' | 'hero'

export interface DisplayAmountProps {
  valuePaise: number
  masked?: boolean
  size?: DisplayAmountSize
  color?: string
  weight?: 'medium' | 'semiBold'
  showSign?: boolean
  style?: StyleProp<TextStyle>
}

const SIZE_SCALES: Record<
  DisplayAmountSize,
  { whole: number; symbol: number; paise: number; tracking: number }
> = {
  sm: { whole: 13, symbol: 10, paise: 8.5, tracking: -0.2 },
  base: { whole: 15, symbol: 11, paise: 9.5, tracking: -0.3 },
  lg: { whole: 17, symbol: 12.5, paise: 10.5, tracking: -0.4 },
  xl: { whole: 20, symbol: 14.5, paise: 12, tracking: -0.5 },
  xxl: { whole: 26, symbol: 18.5, paise: 14.5, tracking: -0.6 },
  hero: { whole: 34, symbol: 24, paise: 19, tracking: -0.8 },
}

export const DisplayAmount = React.memo(function DisplayAmount({
  valuePaise,
  masked = false,
  size = 'base',
  color = TOKENS.colors.textPrimary,
  weight = 'medium',
  showSign = false,
  style,
}: DisplayAmountProps) {
  const isReduceMotion = useReduceMotion()
  const scale = SIZE_SCALES[size]
  const fontFamily = weight === 'semiBold' ? TOKENS.fonts.semiBold : TOKENS.fonts.medium

  // Roll / count-up animation state
  const isHero = size === 'hero' || size === 'xxl'
  const [displayPaise, setDisplayPaise] = useState(isHero && !isReduceMotion ? 0 : valuePaise)
  const prevValRef = useRef(isHero && !isReduceMotion ? 0 : valuePaise)
  const animFrameRef = useRef<number | null>(null)

  // Mask fade transition
  const maskOpacity = useSharedValue(1)

  useEffect(() => {
    maskOpacity.value = withTiming(0.4, { duration: 75 }, () => {
      maskOpacity.value = withTiming(1, { duration: 75 })
    })
  }, [masked, maskOpacity])

  const maskAnimatedStyle = useAnimatedStyle(() => ({
    opacity: maskOpacity.value,
  }))

  useEffect(() => {
    if (isReduceMotion || !isHero) {
      setDisplayPaise(valuePaise)
      prevValRef.current = valuePaise
      return
    }

    const startVal = prevValRef.current
    const targetVal = valuePaise
    if (startVal === targetVal) {
      setDisplayPaise(targetVal)
      return
    }

    const startTime = Date.now()
    const duration = MOTION.durations.heroRoll

    const tick = () => {
      const elapsed = Date.now() - startTime
      const progress = Math.min(1, elapsed / duration)
      const eased = 1 - Math.pow(1 - progress, 3)
      const current = Math.round(startVal + (targetVal - startVal) * eased)
      setDisplayPaise(current)

      if (progress < 1) {
        animFrameRef.current = requestAnimationFrame(tick)
      } else {
        prevValRef.current = targetVal
      }
    }

    animFrameRef.current = requestAnimationFrame(tick)

    return () => {
      if (animFrameRef.current) cancelAnimationFrame(animFrameRef.current)
    }
  }, [valuePaise, isHero, isReduceMotion])

  if (masked) {
    return (
      <Animated.Text
        numberOfLines={1}
        style={[
          styles.row,
          {
            color,
            fontSize: scale.whole,
            fontFamily,
            letterSpacing: scale.tracking,
          },
          TABULAR_NUMS,
          maskAnimatedStyle,
          style,
        ]}
      >
        <Text style={{ fontSize: scale.symbol, color: TOKENS.colors.textTertiary }}>₹ </Text>
        <Text style={{ letterSpacing: 2 }}>••••••</Text>
      </Animated.Text>
    )
  }

  const isNegative = displayPaise < 0
  const absPaise = Math.abs(Math.round(displayPaise))
  const wholeRupees = Math.floor(absPaise / 100)
  const paise = absPaise % 100

  const formattedRupees = wholeRupees.toLocaleString('en-IN')
  const formattedPaise = paise.toString().padStart(2, '0')

  const sign = isNegative ? '-' : showSign && displayPaise > 0 ? '+' : ''

  return (
    <Animated.Text
      numberOfLines={1}
      style={[
        styles.row,
        {
          color,
          fontSize: scale.whole,
          fontFamily,
          letterSpacing: scale.tracking,
        },
        TABULAR_NUMS,
        maskAnimatedStyle,
        style,
      ]}
    >
      {sign ? <Text style={{ fontSize: scale.symbol, color }}>{sign}</Text> : null}
      <Text style={{ fontSize: scale.symbol, color: TOKENS.colors.textTertiary }}>₹</Text>
      <Text style={{ fontSize: scale.whole, fontFamily, color }}>{formattedRupees}</Text>
      <Text style={{ fontSize: scale.paise, color: TOKENS.colors.textMuted }}>.{formattedPaise}</Text>
    </Animated.Text>
  )
})

const styles = StyleSheet.create({
  row: {
    includeFontPadding: false,
    textAlignVertical: 'center',
  },
})
