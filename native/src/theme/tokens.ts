/**
 * Central design tokens for the application.
 * Canvas, surfaces, typography, spacing, radii, and semantic colors.
 * Tabular numerals applied to all currency amounts.
 */

import { CATEGORY_PALETTE } from '../modules/categorize'
import { ASSET_TYPE_COLORS } from '../modules/portfolio'

export const TOKENS = {
  colors: {
    canvas: '#0d0e0f',
    surface: '#151617',
    surfaceRaised: '#18191b',
    sheet: '#17181a',
    card: '#151617',
    cardElevated: '#1a1b1d',
    cardBorder: 'rgba(255, 255, 255, 0.08)',
    border: '#242528',
    borderSubtle: 'rgba(255, 255, 255, 0.06)',
    borderFocus: '#404349',
    overlay: 'rgba(0, 0, 0, 0.72)',
    backdrop: 'rgba(0, 0, 0, 0.55)',

    // Text & Opacities
    text: '#ededec',
    textMuted: '#a1a1a6',
    textSubtle: '#6f7376',
    textWhite45: 'rgba(255, 255, 255, 0.45)',
    textWhite60: 'rgba(255, 255, 255, 0.60)',
    textWhite30: 'rgba(255, 255, 255, 0.30)',
    textWhite15: 'rgba(255, 255, 255, 0.15)',

    // Accents
    lime: '#c8f542',
    limeSubtle: 'rgba(200, 245, 66, 0.12)',
    good: '#6fe3a1',
    goodSubtle: 'rgba(111, 227, 161, 0.12)',
    bad: '#ff7a6b',
    badSubtle: 'rgba(255, 122, 107, 0.12)',

    // Palettes
    category: CATEGORY_PALETTE,
    asset: ASSET_TYPE_COLORS,
  },

  fonts: {
    regular: 'Geist-Regular',
    medium: 'Geist-Medium',
    semiBold: 'Geist-SemiBold',
  },

  fontSizes: {
    xs: 12,
    sm: 13,
    base: 15,
    lg: 17,
    xl: 20,
    xxl: 26,
    hero: 34,
  },

  lineHeights: {
    xs: 16,
    sm: 18,
    base: 22,
    lg: 24,
    xl: 28,
    xxl: 34,
    hero: 42,
  },

  spacing: {
    xxs: 2,
    xs: 4,
    sm: 8,
    md: 12,
    lg: 16,
    xl: 20,
    xxl: 24,
    hero: 32,
  },

  radii: {
    sm: 8,
    md: 12,
    lg: 16,
    xl: 20,
    xxl: 24,
    full: 9999,
  },

  layout: {
    minTouchTarget: 44,
    tabBarHeight: 60,
    headerHeight: 56,
  },
} as const

export const TABULAR_NUMS = {
  fontVariant: ['tabular-nums'] as ['tabular-nums'],
}
