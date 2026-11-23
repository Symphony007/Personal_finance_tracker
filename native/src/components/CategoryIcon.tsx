/**
 * CategoryIcon component:
 * Crisp, stylized SVG category icons for transactions and spending.
 */

import React from 'react'
import { View, StyleSheet } from 'react-native'
import Svg, { Path, Rect, Circle } from 'react-native-svg'
import { TOKENS } from '../theme/tokens'

interface CategoryIconProps {
  category: string
  color?: string
  size?: number
  isInvestment?: boolean
}

export const CategoryIcon = React.memo(function CategoryIcon({
  category,
  color,
  size = 18,
  isInvestment = false,
}: CategoryIconProps) {
  const iconColor = color || TOKENS.colors.text

  if (isInvestment) {
    return (
      <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
        <Path d="M23 6l-9.5 9.5-5-5L1 18" />
        <Path d="M17 6h6v6" />
      </Svg>
    )
  }

  switch (category) {
    case 'Food & Dining':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M18 8h1a4 4 0 0 1 0 8h-1" />
          <Path d="M2 8h16v9a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4V8z" />
          <Path d="M6 1v3M10 1v3M14 1v3" />
        </Svg>
      )
    case 'Groceries':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z" />
          <Path d="M3 6h18" />
          <Path d="M16 10a4 4 0 0 1-8 0" />
        </Svg>
      )
    case 'Transport':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Rect x="3" y="11" width="18" height="9" rx="2" />
          <Path d="M5 11l2-6h10l2 6" />
          <Circle cx="7.5" cy="16.5" r="1.5" />
          <Circle cx="16.5" cy="16.5" r="1.5" />
        </Svg>
      )
    case 'Bills & Utilities':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M13 2L3 14h9l-1 8 10-12h-9l1-8z" />
        </Svg>
      )
    case 'Shopping':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M20.59 13.41l-7.17 7.17a2 2 0 0 1-2.83 0L2 12V2h10l8.59 8.59a2 2 0 0 1 0 2.82z" />
          <Circle cx="7" cy="7" r="1.5" />
        </Svg>
      )
    case 'Entertainment':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Rect x="2" y="2" width="20" height="20" rx="2.18" ry="2.18" />
          <Path d="M7 2v20M17 2v20M2 12h20M2 7h5M2 17h5M17 17h5M17 7h5" />
        </Svg>
      )
    case 'Rent & Housing':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" />
          <Path d="M9 22V12h6v10" />
        </Svg>
      )
    case 'Health':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z" />
        </Svg>
      )
    case 'Subscriptions':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M9 18V5l12-2v13" />
          <Circle cx="6" cy="18" r="3" />
          <Circle cx="18" cy="16" r="3" />
        </Svg>
      )
    default:
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Circle cx="12" cy="12" r="10" />
          <Path d="M12 6v6l4 2" />
        </Svg>
      )
  }
})
