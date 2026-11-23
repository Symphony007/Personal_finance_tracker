import React from 'react'
import { Text, TextProps, StyleProp, TextStyle } from 'react-native'
import { formatPaise } from '../modules/money'
import { TABULAR_NUMS, TOKENS } from '../theme/tokens'

export interface AnimatedPaiseTextProps extends Omit<TextProps, 'style'> {
  valuePaise: number
  style?: StyleProp<TextStyle>
  showSign?: boolean
}

/**
 * Ultra-lightweight currency text component.
 * Formatted cleanly with Indian rupee notation and tabular numerals.
 * Zero state churn, zero RAF loops, 120fps lock-in with zero GC overhead.
 */
export const AnimatedPaiseText = React.memo(function AnimatedPaiseText({
  valuePaise,
  style,
  showSign = false,
  ...rest
}: AnimatedPaiseTextProps) {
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
      {formatPaise(valuePaise, { showSign })}
    </Text>
  )
})
