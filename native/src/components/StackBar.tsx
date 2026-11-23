/**
 * StackBar component: Multi-colored segmented bar showing proportional breakdown.
 */

import React from 'react'
import { View, StyleSheet } from 'react-native'
import { TOKENS } from '../theme/tokens'

export interface StackBarPart {
  key: string
  value: number
  color: string
}

interface StackBarProps {
  parts: StackBarPart[]
  height?: number
}

export function StackBar({ parts, height = 10 }: StackBarProps) {
  const activeParts = parts.filter((p) => p.value > 0)
  const total = activeParts.reduce((sum, p) => sum + p.value, 0) || 1

  return (
    <View style={[styles.container, { height }]}>
      {activeParts.map((part, index) => {
        const widthPct = `${Math.max(2, (part.value / total) * 100)}%` as const
        const isFirst = index === 0
        const isLast = index === activeParts.length - 1

        return (
          <View
            key={part.key}
            style={[
              styles.segment,
              {
                width: widthPct,
                backgroundColor: part.color,
                borderTopLeftRadius: isFirst ? TOKENS.radii.full : 0,
                borderBottomLeftRadius: isFirst ? TOKENS.radii.full : 0,
                borderTopRightRadius: isLast ? TOKENS.radii.full : 0,
                borderBottomRightRadius: isLast ? TOKENS.radii.full : 0,
              },
            ]}
          />
        )
      })}
    </View>
  )
}

const styles = StyleSheet.create({
  container: {
    width: '100%',
    flexDirection: 'row',
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.full,
    overflow: 'hidden',
    gap: 2,
  },
  segment: {
    height: '100%',
  },
})
