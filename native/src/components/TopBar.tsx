/**
 * TopBar component: Screen header with title, subtitle, and profile avatar button.
 * Uses ScalePressable with haptics for interactive profile avatar.
 */

import React from 'react'
import { View, Text, StyleSheet } from 'react-native'
import { useRouter, usePathname } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import { useProfile } from '../data/context'
import { ScalePressable } from './ScalePressable'
import Svg, { Circle, Path } from 'react-native-svg'

interface TopBarProps {
  title: string
  sub?: string
  rightAction?: React.ReactNode
}

export const TopBar = React.memo(function TopBar({ title, sub, rightAction }: TopBarProps) {
  const router = useRouter()
  const pathname = usePathname()
  const { profile } = useProfile()
  const isProfile = pathname === '/profile'

  const handleAvatarPress = () => {
    if (isProfile) {
      router.back()
    } else {
      router.push('/profile')
    }
  }

  const initial = profile.name ? profile.name.trim()[0]?.toUpperCase() : null

  return (
    <View style={styles.header}>
      <View style={styles.textContainer}>
        <Text style={styles.title} numberOfLines={1}>
          {title}
        </Text>
        {sub ? (
          <Text style={styles.sub} numberOfLines={1}>
            {sub}
          </Text>
        ) : null}
      </View>

      {rightAction ? (
        rightAction
      ) : (
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel={isProfile ? 'Back to home' : 'Open profile'}
          onPress={handleAvatarPress}
          haptic="selection"
          activeScale={0.93}
          style={[
            styles.avatarButton,
            isProfile && styles.avatarActive,
          ]}
        >
          {initial ? (
            <Text style={styles.avatarText}>{initial}</Text>
          ) : (
            <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.text} strokeWidth={1.8}>
              <Circle cx={12} cy={8} r={4} />
              <Path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6" />
            </Svg>
          )}
        </ScalePressable>
      )}
    </View>
  )
})

const styles = StyleSheet.create({
  header: {
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.lg,
    paddingBottom: TOKENS.spacing.md,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    minHeight: TOKENS.layout.headerHeight,
  },
  textContainer: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  title: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xl,
    lineHeight: TOKENS.lineHeights.xl,
    color: TOKENS.colors.text,
    letterSpacing: -0.3,
  },
  sub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    lineHeight: TOKENS.lineHeights.xs,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  avatarButton: {
    width: 44,
    height: 44,
    borderRadius: TOKENS.radii.full,
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    alignItems: 'center',
    justifyContent: 'center',
  },
  avatarActive: {
    borderColor: TOKENS.colors.lime,
    backgroundColor: TOKENS.colors.limeSubtle,
  },
  avatarText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.text,
  },
})
