/**
 * MonogramTile component:
 * Squircle monogram tile (first letter, low-chroma tint from category hue).
 * Merchant rows use this squircle monogram tile; no category icon tiles.
 */

import React from 'react'
import { View, Text, StyleSheet } from 'react-native'
import { TOKENS } from '../theme/tokens'

export interface MonogramTileProps {
  title?: string
  category: string
  size?: number
  radius?: number
}

export const MonogramTile = React.memo(function MonogramTile({
  title,
  category,
  size = 36,
  radius = TOKENS.radii.sm,
}: MonogramTileProps) {
  const initial = (title?.trim() || category.trim() || '?').charAt(0).toUpperCase()
  const catColor = TOKENS.colors.category[category] || TOKENS.colors.textSecondary

  return (
    <View
      style={[
        styles.tile,
        {
          width: size,
          height: size,
          borderRadius: radius,
          backgroundColor: TOKENS.colors.s2,
          borderWidth: 1,
          borderColor: TOKENS.colors.hairline,
        },
      ]}
    >
      <Text
        style={[
          styles.initialText,
          {
            color: catColor,
            fontSize: Math.round(size * 0.42),
          },
        ]}
      >
        {initial}
      </Text>
    </View>
  )
})

const styles = StyleSheet.create({
  tile: {
    alignItems: 'center',
    justifyContent: 'center',
  },
  initialText: {
    fontFamily: TOKENS.fonts.semiBold,
    includeFontPadding: false,
  },
})
