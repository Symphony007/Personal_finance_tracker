import React, { useState, useEffect, useRef } from 'react'
import { Text, TextProps, StyleProp, TextStyle } from 'react-native'
import { formatPaise } from '../modules/money'
import { TABULAR_NUMS, TOKENS } from '../theme/tokens'
import { MOTION } from '../theme/motion'
import { useReduceMotion } from '../hooks/useReduceMotion'

export interface AnimatedPaiseTextProps extends Omit<TextProps, 'style'> {
  valuePaise: number
  style?: StyleProp<TextStyle>
  showSign?: boolean
  rollOnMount?: boolean
}

/**
 * Currency text component with 700ms ease-out count up / roll on first appearance and change.
 * Adheres strictly to MOTION.durations.heroRoll and respects useReduceMotion().
 */
export const AnimatedPaiseText = React.memo(function AnimatedPaiseText({
  valuePaise,
  style,
  showSign = false,
  rollOnMount = true,
  ...rest
}: AnimatedPaiseTextProps) {
  const isReduceMotion = useReduceMotion()
  const [displayPaise, setDisplayPaise] = useState(rollOnMount && !isReduceMotion ? 0 : valuePaise)
  const prevValRef = useRef(rollOnMount && !isReduceMotion ? 0 : valuePaise)
  const animFrameRef = useRef<number | null>(null)

  useEffect(() => {
    if (isReduceMotion) {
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
      // Ease-out cubic: 1 - Math.pow(1 - progress, 3)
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
  }, [valuePaise, isReduceMotion])

  return (
    <Text
      numberOfLines={1}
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
