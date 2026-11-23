/**
 * MonogramTile component.
 * Squircle tile displaying the first letter of merchant/note in a low-chroma tint
 * derived from the transaction category hue.
 * No decorative icon libraries.
 */

import React from 'react'
import { View, Text, StyleSheet } from 'react-native'
import { TOKENS } from '../theme/tokens'

export interface MonogramTileProps {
  title: string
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
  const categoryColor =
    TOKENS.colors.category[category] ||
    TOKENS.colors.asset[category as keyof typeof TOKENS.colors.asset] ||
    TOKENS.colors.accent

  const letter = (title.trim()[0] || '?').toUpperCase()

  // 12% opacity tint background for low-chroma squircle
  const backgroundColor = `${categoryColor}1f`

  return (
    <View
      style={[
        styles.tile,
        {
          width: size,
          height: size,
          borderRadius: radius,
          backgroundColor,
        },
      ]}
    >
      <Text
        style={[
          styles.letter,
          {
            color: categoryColor,
            fontSize: Math.round(size * 0.44),
          },
        ]}
      >
        {letter}
      </Text>
    </View>
  )
})

const styles = StyleSheet.create({
  tile: {
    alignItems: 'center',
    justifyContent: 'center',
  },
  letter: {
    fontFamily: TOKENS.fonts.medium,
    lineHeight: undefined,
    includeFontPadding: false,
  },
})
