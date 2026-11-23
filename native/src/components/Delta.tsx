/**
 * Delta component: Formatted monetary gain or loss with color and percentage.
 * Tabular numerals applied for clean alignment.
 */

import React from 'react'
import { Text, StyleSheet } from 'react-native'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'
import { formatPaise } from '../modules/money'

interface DeltaProps {
  amountPaise: number
  percentage?: number
  showSign?: boolean
}

export function Delta({ amountPaise, percentage, showSign = true }: DeltaProps) {
  const isPositive = amountPaise >= 0
  const color = isPositive ? TOKENS.colors.good : TOKENS.colors.bad
  const sign = showSign && isPositive ? '+' : ''
  const formatted = `${sign}${formatPaise(amountPaise)}`

  return (
    <Text style={[styles.text, { color }]}>
      {formatted}
      {percentage !== undefined && (
        <Text style={styles.percentage}> ({isPositive ? '+' : ''}{percentage.toFixed(1)}%)</Text>
      )}
    </Text>
  )
}

const styles = StyleSheet.create({
  text: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    ...TABULAR_NUMS,
  },
  percentage: {
    opacity: 0.75,
  },
})
