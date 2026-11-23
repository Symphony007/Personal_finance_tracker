/**
 * CategoryIcon component:
 * Crisp, handcrafted vector icons for all spending categories and asset types.
 * Designed on a 24x24 grid with optical balance, 1.75 stroke, round caps/joins,
 * and elegant monochrome aesthetics.
 */

import React from 'react'
import Svg, { Path, Rect, Circle } from 'react-native-svg'
import { TOKENS } from '../theme/tokens'

export interface CategoryIconProps {
  category: string
  color?: string
  size?: number
  strokeWidth?: number
  isInvestment?: boolean
}

export const CategoryIcon = React.memo(function CategoryIcon({
  category,
  color,
  size = 18,
  strokeWidth = 1.75,
  isInvestment = false,
}: CategoryIconProps) {
  const iconColor = color || TOKENS.colors.textPrimary

  if (isInvestment || category === 'Investments' || category === 'stock') {
    return (
      <Svg
        width={size}
        height={size}
        viewBox="0 0 24 24"
        fill="none"
        stroke={iconColor}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <Path d="M22 7l-8.5 8.5-5-5L1 18" />
        <Path d="M16 7h6v6" />
      </Svg>
    )
  }

  switch (category) {
    case 'Food & Dining':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          {/* Fork on left */}
          <Path d="M5 3v5a2 2 0 0 0 4 0V3M7 8v13" />
          {/* Knife on right */}
          <Path d="M17 3v7a2 2 0 0 1-2 2v9" />
        </Svg>
      )

    case 'Groceries':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Circle cx="9" cy="20" r="1.5" />
          <Circle cx="18" cy="20" r="1.5" />
          <Path d="M3 4h3l2.2 10.5a2 2 0 0 0 2 1.5h7.6a2 2 0 0 0 2-1.5L21 7H7" />
        </Svg>
      )

    case 'Transport':
    case 'Transportation':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M5 11l1.5-4.5A2 2 0 0 1 8.4 5h7.2a2 2 0 0 1 1.9 1.5L19 11" />
          <Rect x="3" y="11" width="18" height="7" rx="2" />
          <Circle cx="7" cy="15" r="1.5" />
          <Circle cx="17" cy="15" r="1.5" />
        </Svg>
      )

    case 'Rent & Housing':
    case 'Housing & Rent':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M3 10.5L12 3.5l9 7V20a1.5 1.5 0 0 1-1.5 1.5H4.5A1.5 1.5 0 0 1 3 20v-9.5z" />
          <Path d="M9.5 21v-7h5v7" />
        </Svg>
      )

    case 'Bills & Utilities':
    case 'Utilities & Bills':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M13 2L4 13h7l-1 9 10-12h-7l1-8z" />
        </Svg>
      )

    case 'Shopping':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M7 8V6a5 5 0 0 1 10 0v2" />
          <Path d="M4 8h16l-1.5 12.5a2 2 0 0 1-2 1.5H7.5a2 2 0 0 1-2-1.5L4 8z" />
        </Svg>
      )

    case 'Entertainment':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Rect x="3" y="5" width="18" height="14" rx="2.5" />
          <Path d="M10 9l5 3-5 3V9z" fill={iconColor} stroke="none" />
        </Svg>
      )

    case 'Health':
    case 'Health & Fitness':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M22 12h-4l-3 8-5-16-4 8H2" />
        </Svg>
      )

    case 'Travel':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M22 2L11 13M22 2l-7 20-4-9-9-4 20-7z" />
        </Svg>
      )

    case 'Education':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M2 8l10-5 10 5-10 5-10-5z" />
          <Path d="M6 10.5v5c0 2 2.7 3.5 6 3.5s6-1.5 6-3.5v-5" />
          <Path d="M22 10v6" />
        </Svg>
      )

    case 'Subscriptions':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Rect x="3" y="4" width="18" height="16" rx="2.5" />
          <Path d="M16 2v4M8 2v4M3 10h18" />
          <Circle cx="12" cy="15" r="1.5" fill={iconColor} stroke="none" />
        </Svg>
      )

    case 'Personal Care':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M12 3l1.8 4.7L18.5 9.5 13.8 11.3 12 16l-1.8-4.7L5.5 9.5l4.7-1.8L12 3z" />
          <Path d="M19 16l.8 2.2L22 19l-2.2.8L19 22l-.8-2.2L16 19l2.2-.8L19 16z" />
        </Svg>
      )

    case 'mf':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M3 20h18M6 16v-4M12 16V8M18 16v-9" />
        </Svg>
      )

    case 'crypto':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Path d="M12 2l8 4.5v9L12 20l-8-4.5v-9L12 2z" />
          <Path d="M12 6.5v11M7.5 9l9 5M7.5 15l9-5" />
        </Svg>
      )

    case 'savings':
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Rect x="3" y="4" width="18" height="16" rx="3" />
          <Circle cx="12" cy="12" r="3" />
          <Path d="M12 9v1.5M12 13.5V15M9 12h1.5M13.5 12H15" />
        </Svg>
      )

    case 'Other':
    default:
      return (
        <Svg
          width={size}
          height={size}
          viewBox="0 0 24 24"
          fill="none"
          stroke={iconColor}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <Circle cx="6" cy="12" r="1.5" fill={iconColor} stroke="none" />
          <Circle cx="12" cy="12" r="1.5" fill={iconColor} stroke="none" />
          <Circle cx="18" cy="12" r="1.5" fill={iconColor} stroke="none" />
        </Svg>
      )
  }
})
