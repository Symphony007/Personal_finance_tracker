/**
 * Section component: Container for grouped screen content with header.
 */

import React from 'react'
import { View, Text, StyleSheet } from 'react-native'
import { TOKENS } from '../theme/tokens'

interface SectionProps {
  title: string
  action?: React.ReactNode
  children: React.ReactNode
}

export function Section({ title, action, children }: SectionProps) {
  return (
    <View style={styles.section}>
      <View style={styles.header}>
        <Text style={styles.title} numberOfLines={1}>
          {title}
        </Text>
        {action}
      </View>
      <View style={styles.content}>{children}</View>
    </View>
  )
}

const styles = StyleSheet.create({
  section: {
    marginBottom: TOKENS.spacing.xl,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 10,
    paddingHorizontal: 2,
  },
  title: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 12.5,
    letterSpacing: 0.2,
    color: TOKENS.colors.textWhite60,
    flexShrink: 1,
    marginRight: 8,
  },
  content: {
    width: '100%',
  },
})
