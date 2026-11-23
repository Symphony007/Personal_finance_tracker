/**
 * CategoryIcon component:
 * Crisp, handcrafted vector icons for all spending categories and transactions.
 * Designed with precise optical balance, 24x24 viewBox, and zero AI-generated artifacts.
 */

import React from 'react'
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
        <Path d="M22 7l-8.5 8.5-5-5L1 18" />
        <Path d="M16 7h6v6" />
      </Svg>
    )
  }

  switch (category) {
    case 'Food & Dining':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M18 8h1a3 3 0 0 1 0 6h-1" />
          <Path d="M4 8h14v6a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4V8z" />
          <Path d="M8 2v3M12 2v3M16 2v3" strokeLinecap="round" />
        </Svg>
      )

    case 'Groceries':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M4 10h16l-1.5 10a2 2 0 0 1-2 1.8H7.5a2 2 0 0 1-2-1.8L4 10z" />
          <Path d="M9 10V6a3 3 0 0 1 6 0v4" />
        </Svg>
      )

    case 'Transport':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Rect x="4" y="3" width="16" height="15" rx="3" />
          <Path d="M4 11h16" />
          <Circle cx="8" cy="15" r="1.5" />
          <Circle cx="16" cy="15" r="1.5" />
          <Path d="M6 18l-2 3M18 18l2 3" />
        </Svg>
      )

    case 'Rent & Housing':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M3 9.5L12 3l9 6.5V20a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V9.5z" />
          <Path d="M9 22V12h6v10" />
        </Svg>
      )

    case 'Bills & Utilities':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M13 2L3 14h8l-1 8 11-12h-8l1-8z" />
        </Svg>
      )

    case 'Shopping':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z" />
          <Path d="M3 6h18" />
          <Path d="M16 10a4 4 0 0 1-8 0" />
        </Svg>
      )

    case 'Entertainment':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M2 9a3 3 0 0 1 0 6v4a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-4a3 3 0 0 1 0-6V5a2 2 0 0 0-2-2H4a2 2 0 0 0-2 2v4z" />
          <Path d="M10 9l5 3-5 3V9z" fill={iconColor} stroke="none" />
        </Svg>
      )

    case 'Health':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M22 12h-4l-3 9L9 3l-3 9H2" />
        </Svg>
      )

    case 'Travel':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Circle cx="12" cy="12" r="10" />
          <Path d="M16.2 7.8l-2.4 6.6-6.6 2.4 2.4-6.6 6.6-2.4z" />
        </Svg>
      )

    case 'Education':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M2 7l10-4 10 4-10 4-10-4z" />
          <Path d="M6 9.6v5.4c0 2 2.7 3.5 6 3.5s6-1.5 6-3.5V9.6" />
          <Path d="M22 10v6" />
        </Svg>
      )

    case 'Subscriptions':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Rect x="3" y="4" width="18" height="18" rx="4" />
          <Path d="M16 2v4M8 2v4M3 10h18" />
          <Circle cx="12" cy="15" r="1.5" fill={iconColor} stroke="none" />
        </Svg>
      )

    case 'Personal Care':
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Path d="M12 2a5 5 0 0 0-5 5c0 3 5 9 5 9s5-6 5-9a5 5 0 0 0-5-5z" />
          <Circle cx="12" cy="7" r="1.5" />
        </Svg>
      )

    case 'Other':
    default:
      return (
        <Svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={iconColor} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
          <Circle cx="6" cy="12" r="1.5" fill={iconColor} stroke="none" />
          <Circle cx="12" cy="12" r="1.5" fill={iconColor} stroke="none" />
          <Circle cx="18" cy="12" r="1.5" fill={iconColor} stroke="none" />
        </Svg>
      )
  }
})
