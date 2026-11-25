/**
 * Hand-drawn SVG Icon System (Strict Maximum 12 Icons).
 * Drawn on a 24x24 grid with 2px safe padding, consistent 1.75 stroke,
 * round caps, round joins, optical alignment, and distinct custom details.
 */

import React from 'react'
import Svg, { Path, Circle, Rect, G } from 'react-native-svg'
import { TOKENS } from '../theme/tokens'

export interface IconProps {
  size?: number
  color?: string
  filled?: boolean
  strokeWidth?: number
}

// 1. Tab Home Icon
export function TabHomeIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  filled = false,
  strokeWidth = 1.75,
}: IconProps) {
  if (filled) {
    return (
      <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
        <Path
          d="M3 10.5L12 3.5l9 7V20a1.5 1.5 0 0 1-1.5 1.5h-4.5V14a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v7.5H4.5A1.5 1.5 0 0 1 3 20v-9.5z"
          fill={color}
        />
      </Svg>
    )
  }
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M3 10.5L12 3.5l9 7V20a1.5 1.5 0 0 1-1.5 1.5h-4.5V14a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v7.5H4.5A1.5 1.5 0 0 1 3 20v-9.5z"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 2. Tab Spending Icon
export function TabSpendingIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  filled = false,
  strokeWidth = 1.75,
}: IconProps) {
  if (filled) {
    return (
      <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
        <Rect x="3" y="4.5" width="18" height="15" rx="2.5" fill={color} />
        <Path d="M3 9.5h18" stroke={TOKENS.colors.canvas} strokeWidth={strokeWidth} />
        <Path d="M6.5 14.5h4" stroke={TOKENS.colors.canvas} strokeWidth={2} strokeLinecap="round" />
      </Svg>
    )
  }
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Rect
        x="3"
        y="4.5"
        width="18"
        height="15"
        rx="2.5"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Path
        d="M3 9.5h18"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
      />
      <Path
        d="M6.5 14.5h4"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
      />
    </Svg>
  )
}

// 3. Tab Portfolio Icon
export function TabPortfolioIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  filled = false,
  strokeWidth = 1.75,
}: IconProps) {
  if (filled) {
    return (
      <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
        <Path d="M4 19.5h16" stroke={color} strokeWidth={strokeWidth} strokeLinecap="round" />
        <Rect x="5" y="14" width="3.5" height="5.5" rx="1" fill={color} />
        <Rect x="10.25" y="10" width="3.5" height="9.5" rx="1" fill={color} />
        <Rect x="15.5" y="5.5" width="3.5" height="14" rx="1" fill={color} />
      </Svg>
    )
  }
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path d="M4 19.5h16" stroke={color} strokeWidth={strokeWidth} strokeLinecap="round" />
      <Path
        d="M6.5 19.5v-5a1 1 0 0 1 1-1h1.5a1 1 0 0 1 1 1v5M11.75 19.5v-9a1 1 0 0 1 1-1h1.5a1 1 0 0 1 1 1v9M17 19.5v-13a1 1 0 0 1 1-1h1.5a1 1 0 0 1 1 1v13"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 4. Tab Insights Icon
export function TabInsightsIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  filled = false,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M3.5 17.5l5.5-5.5 4 4 6.5-7.5"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Circle
        cx="19.5"
        cy="8.5"
        r={filled ? 3 : 2.25}
        fill={filled ? color : 'none'}
        stroke={color}
        strokeWidth={strokeWidth}
      />
    </Svg>
  )
}

// 5. Add Icon
export function AddIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M12 5v14M5 12h14"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 6. Close Icon
export function CloseIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M6 6l12 12M18 6L6 18"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 7. Back Icon
export function BackIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M19 12H5M11 18l-6-6 6-6"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 8. Chevron Icon
export interface ChevronIconProps extends IconProps {
  direction?: 'up' | 'down' | 'left' | 'right'
}

export function ChevronIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  direction = 'right',
  strokeWidth = 1.75,
}: ChevronIconProps) {
  let rotation = 0
  if (direction === 'down') rotation = 90
  else if (direction === 'left') rotation = 180
  else if (direction === 'up') rotation = 270

  return (
    <Svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      style={{ transform: [{ rotate: `${rotation}deg` }] }}
    >
      <Path
        d="M9 5.5l6.5 6.5-6.5 6.5"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 9. Eye Icon (Show balance)
export function EyeIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M2.5 12s3.8-7 9.5-7 9.5 7 9.5 7-3.8 7-9.5 7-9.5-7-9.5-7z"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Circle
        cx="12"
        cy="12"
        r="3"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 10. Eye-Off Icon (Hide balance)
export function EyeOffIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M3 3l18 18M10.6 10.6a3 3 0 0 0 4.24 4.24M9.36 5.37A10.8 10.8 0 0 1 12 5c5.7 0 9.5 7 9.5 7a13.3 13.3 0 0 1-3.66 4.67M6.61 6.61A13.4 13.4 0 0 0 2.5 12s3.8 7 9.5 7a10.7 10.7 0 0 0 4.41-.93"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 11. Delete Icon (Destructive action)
export function DeleteIcon({
  size = 24,
  color = TOKENS.colors.negative,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M4 6.5h16M9 6.5V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2.5M6 6.5l1.2 12.8a2 2 0 0 0 2 1.7h5.6a2 2 0 0 0 2-1.7L18 6.5"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Path
        d="M10 11v6M14 11v6"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
      />
    </Svg>
  )
}

// 12. Check Icon (Confirmation)
export function CheckIcon({
  size = 24,
  color = TOKENS.colors.positive,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M4.5 12.5l5 5 10-10"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 13. Default User Avatar Icon
export function UserAvatarIcon({
  size = 20,
  color = TOKENS.colors.textPrimary,
  strokeWidth = 1.75,
}: IconProps) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Circle
        cx="12"
        cy="8"
        r="4"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Path
        d="M4.5 20c0-3.3 3.35-6 7.5-6s7.5 2.7 7.5 6"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// 14. Lock Icon (13th vector in spec for security & locked previews)
export function LockIcon({
  size = 24,
  color = TOKENS.colors.textPrimary,
  filled = false,
  strokeWidth = 1.75,
}: IconProps) {
  if (filled) {
    return (
      <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
        <Path
          d="M7 11V7a5 5 0 0 1 10 0v4"
          stroke={color}
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        />
        <Rect x="5" y="11" width="14" height="10" rx="2.5" fill={color} />
        <Circle cx="12" cy="15.5" r="1.2" fill={TOKENS.colors.canvas} />
        <Path d="M12 16.7v2" stroke={TOKENS.colors.canvas} strokeWidth={1.5} strokeLinecap="round" />
      </Svg>
    )
  }
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" fill="none">
      <Path
        d="M7 11V7a5 5 0 0 1 10 0v4"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Rect
        x="5"
        y="11"
        width="14"
        height="10"
        rx="2.5"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <Circle cx="12" cy="15.5" r="1.2" fill={color} />
      <Path
        d="M12 16.7v2"
        stroke={color}
        strokeWidth={strokeWidth}
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </Svg>
  )
}

// Registry for developer Icon Sheet
export const ICON_REGISTRY = [
  { id: 'tab-home', name: 'Tab Home', Component: TabHomeIcon, hasFilled: true },
  { id: 'tab-spending', name: 'Tab Spending', Component: TabSpendingIcon, hasFilled: true },
  { id: 'tab-portfolio', name: 'Tab Portfolio', Component: TabPortfolioIcon, hasFilled: true },
  { id: 'tab-insights', name: 'Tab Insights', Component: TabInsightsIcon, hasFilled: true },
  { id: 'add', name: 'Add Action', Component: AddIcon, hasFilled: false },
  { id: 'close', name: 'Close / Dismiss', Component: CloseIcon, hasFilled: false },
  { id: 'back', name: 'Back Retreat', Component: BackIcon, hasFilled: false },
  { id: 'chevron', name: 'Chevron', Component: ChevronIcon, hasFilled: false },
  { id: 'eye', name: 'Eye Reveal', Component: EyeIcon, hasFilled: false },
  { id: 'eye-off', name: 'Eye-Off Mask', Component: EyeOffIcon, hasFilled: false },
  { id: 'delete', name: 'Delete Destructive', Component: DeleteIcon, hasFilled: false },
  { id: 'check', name: 'Check Confirm', Component: CheckIcon, hasFilled: false },
  { id: 'lock', name: 'Lock Security', Component: LockIcon, hasFilled: true },
  { id: 'user-avatar', name: 'User Avatar', Component: UserAvatarIcon, hasFilled: false },
] as const
