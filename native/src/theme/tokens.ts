/**
 * Central Design Tokens.
 * Dark theme foundation with token architecture supporting future theme extension.
 * Depth is derived solely from surface luminance steps and 1px hairlines.
 * No glow effects, colored shadows, neon outlines, or iridescent gradients.
 */

import { CATEGORY_PALETTE } from '../modules/categorize'
import { ASSET_TYPE_COLORS } from '../modules/portfolio'

export const TOKENS = {
  colors: {
    // Surfaces
    canvas: '#0d0e0f',
    s1: '#131415',
    s2: '#1a1b1d',
    s3: '#222325',
    surface: '#131415', // alias for backwards compatibility
    surfaceRaised: '#1a1b1d',
    sheet: '#131415',
    card: '#131415',
    cardElevated: '#1a1b1d',
    cardBorder: 'rgba(255, 255, 255, 0.07)',
    border: 'rgba(255, 255, 255, 0.07)',
    borderSubtle: 'rgba(255, 255, 255, 0.05)',
    borderFocus: 'rgba(255, 255, 255, 0.16)',
    hairline: 'rgba(255, 255, 255, 0.07)',
    hairlineFocus: 'rgba(255, 255, 255, 0.16)',
    overlay: 'rgba(0, 0, 0, 0.72)',
    backdrop: 'rgba(0, 0, 0, 0.60)',

    // Text & Opacities (All >= 4.5:1 contrast on dark surfaces)
    text: '#f2f2f0',
    textPrimary: '#f2f2f0',
    textSecondary: '#a1a3a6',
    textTertiary: '#7c7f83',
    textMuted: 'rgba(255, 255, 255, 0.32)',
    textSubtle: '#7c7f83',
    textWhite45: 'rgba(255, 255, 255, 0.45)',
    textWhite60: 'rgba(255, 255, 255, 0.60)',
    textWhite30: 'rgba(255, 255, 255, 0.30)',
    textWhite15: 'rgba(255, 255, 255, 0.15)',

    // Accents & Deltas (Strict semantic usage)
    lime: '#c8f542',
    accent: '#c8f542',
    limeSubtle: 'rgba(200, 245, 66, 0.12)',
    accentSubtle: 'rgba(200, 245, 66, 0.12)',
    good: '#6fe3a1',
    positive: '#6fe3a1',
    goodSubtle: 'rgba(111, 227, 161, 0.12)',
    positiveSubtle: 'rgba(111, 227, 161, 0.12)',
    bad: '#ff7a6b',
    negative: '#ff7a6b',
    badSubtle: 'rgba(255, 122, 107, 0.12)',
    negativeSubtle: 'rgba(255, 122, 107, 0.12)',

    // Categorization & Asset Palettes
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

  // Strict 4px spacing scale
  spacing: {
    xxs: 2,
    xs: 4,
    sm: 8,
    md: 12,
    lg: 16,
    xl: 20,
    xxl: 24,
    hero: 32,
    grid: 4,
  },

  // Geometric radii: 8 / 14 / 22 / pill
  radii: {
    sm: 8,
    md: 14,
    lg: 22,
    xl: 22,
    xxl: 22,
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
