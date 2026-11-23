/**
 * MonogramTile component:
 * Squircle tile displaying the apt vector category icon in monochrome dark aesthetic.
 * Constant, high-contrast, clean B&W design without rainbow pastel tints.
 */

import React from 'react'
import { View, StyleSheet } from 'react-native'
import { TOKENS } from '../theme/tokens'
import { CategoryIcon } from './CategoryIcon'

export interface MonogramTileProps {
  title?: string
  category: string
  size?: number
  radius?: number
}

export const MonogramTile = React.memo(function MonogramTile({
  category,
  size = 36,
  radius = TOKENS.radii.sm,
}: MonogramTileProps) {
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
      <CategoryIcon
        category={category}
        size={Math.round(size * 0.52)}
        color={TOKENS.colors.textPrimary}
      />
    </View>
  )
})

const styles = StyleSheet.create({
  tile: {
    alignItems: 'center',
    justifyContent: 'center',
  },
})
