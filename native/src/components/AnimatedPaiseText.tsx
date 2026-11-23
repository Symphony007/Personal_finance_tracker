import React, { useEffect, useRef, useState } from 'react'
import { Text, TextProps, StyleProp, TextStyle } from 'react-native'
import { formatPaise } from '../modules/money'
import { TABULAR_NUMS, TOKENS } from '../theme/tokens'

export interface AnimatedPaiseTextProps extends Omit<TextProps, 'style'> {
  valuePaise: number
  style?: StyleProp<TextStyle>
  durationMs?: number
  showSign?: boolean
}

/**
 * Buttery smooth number ticker for currency amounts.
 * Interpolates from previous value to current value in ~350ms,
 * formatted cleanly with Indian rupee notation and tabular numerals.
 */
export const AnimatedPaiseText = React.memo(function AnimatedPaiseText({
  valuePaise,
  style,
  durationMs = 380,
  showSign = false,
  ...rest
}: AnimatedPaiseTextProps) {
  const [displayPaise, setDisplayPaise] = useState(valuePaise)
  const prevValueRef = useRef(valuePaise)
  const animFrameRef = useRef<number | null>(null)

  useEffect(() => {
    const startValue = prevValueRef.current
    const targetValue = valuePaise
    prevValueRef.current = targetValue

    if (startValue === targetValue) {
      setDisplayPaise(targetValue)
      return
    }

    const startTime = performance.now()

    const step = (now: number) => {
      const elapsed = now - startTime
      const progress = Math.min(1, elapsed / durationMs)
      
      // Quartic ease-out for a snappy deceleration
      const ease = 1 - Math.pow(1 - progress, 4)
      const current = Math.round(startValue + (targetValue - startValue) * ease)

      setDisplayPaise(current)

      if (progress < 1) {
        animFrameRef.current = requestAnimationFrame(step)
      } else {
        setDisplayPaise(targetValue)
      }
    }

    animFrameRef.current = requestAnimationFrame(step)

    return () => {
      if (animFrameRef.current !== null) {
        cancelAnimationFrame(animFrameRef.current)
      }
    }
  }, [valuePaise, durationMs])

  return (
    <Text
      {...rest}
      style={[
        TABULAR_NUMS,
        {
          color: TOKENS.colors.text,
          fontFamily: TOKENS.fonts.semiBold,
        },
        style,
      ]}
    >
      {formatPaise(displayPaise, { showSign })}
    </Text>
  )
})
