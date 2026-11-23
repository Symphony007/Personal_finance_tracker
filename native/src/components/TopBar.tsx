/**
 * TopBar component:
 * Modern screen header featuring:
 * - Left-aligned circular Avatar with portrait photo & status ring
 * - Greeting and user name directly adjacent to the avatar
 * - Right-aligned glass circular Hamburger / Settings menu button
 * - Context-aware back navigation when on the Profile screen
 */

import React, { useState } from 'react'
import { View, Text, StyleSheet, Image } from 'react-native'
import { useRouter, usePathname } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import { useProfile } from '../data/context'
import { ScalePressable } from './ScalePressable'
import Svg, { Path, Circle, Defs, LinearGradient, Stop } from 'react-native-svg'

// Curated modern 3D tech avatar portrait
const DEFAULT_AVATAR_URI =
  'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80'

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
  const [imageError, setImageError] = useState(false)

  const handleProfileNavigation = () => {
    if (isProfile) {
      router.back()
    } else {
      router.push('/profile')
    }
  }

  return (
    <View style={styles.header}>
      {/* Left: Avatar + Title & Greeting Stack */}
      <View style={styles.leftGroup}>
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel={isProfile ? 'Back to home' : 'Open profile'}
          onPress={handleProfileNavigation}
          haptic="light"
          activeScale={0.93}
          style={[styles.avatarButton, isProfile && styles.avatarActive]}
        >
          {!imageError ? (
            <Image
              source={{ uri: DEFAULT_AVATAR_URI }}
              style={styles.avatarImage}
              onError={() => setImageError(true)}
            />
          ) : (
            /* Offline / Fallback Illustrated Vector Avatar */
            <Svg width={38} height={38} viewBox="0 0 38 38" fill="none">
              <Defs>
                <LinearGradient id="avatarGrad" x1="0" y1="0" x2="38" y2="38" gradientUnits="userSpaceOnUse">
                  <Stop stopColor="#25282c" />
                  <Stop offset="1" stopColor="#17191b" />
                </LinearGradient>
              </Defs>
              <Circle cx="19" cy="19" r="19" fill="url(#avatarGrad)" />
              <Circle cx="19" cy="14" r="6" fill="#c8f542" fillOpacity={0.85} />
              <Path d="M8 32c2-6 6.5-9 11-9s9 3 11 9" fill="#ededec" fillOpacity={0.7} />
            </Svg>
          )}

          {/* Active Status Ring Indicator */}
          <View style={styles.statusDot} />
        </ScalePressable>

        {/* Text Stack: Greeting on top, Name/Screen below */}
        <View style={styles.textContainer}>
          {sub ? (
            <Text style={styles.subText} numberOfLines={1}>
              {sub}
            </Text>
          ) : null}
          <Text style={styles.titleText} numberOfLines={1}>
            {title}
          </Text>
        </View>
      </View>

      {/* Right: Custom Action or Back button if in Profile */}
      {rightAction ? (
        rightAction
      ) : isProfile ? (
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="Back to home"
          onPress={handleProfileNavigation}
          haptic="selection"
          activeScale={0.92}
          style={styles.menuButton}
        >
          <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.text} strokeWidth={2.2} strokeLinecap="round">
            <Path d="M19 12H5M12 19l-7-7 7-7" />
          </Svg>
        </ScalePressable>
      ) : null}
    </View>
  )
})

const styles = StyleSheet.create({
  header: {
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.md,
    paddingBottom: TOKENS.spacing.md,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    minHeight: TOKENS.layout.headerHeight,
  },
  leftGroup: {
    flexDirection: 'row',
    alignItems: 'center',
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  avatarButton: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: '#16181a',
    borderWidth: 1.5,
    borderColor: 'rgba(255, 255, 255, 0.12)',
    overflow: 'hidden',
    alignItems: 'center',
    justifyContent: 'center',
  },
  avatarActive: {
    borderColor: TOKENS.colors.lime,
  },
  avatarImage: {
    width: '100%',
    height: '100%',
    borderRadius: 22,
  },
  statusDot: {
    position: 'absolute',
    bottom: 1.5,
    right: 1.5,
    width: 9,
    height: 9,
    borderRadius: 5,
    backgroundColor: TOKENS.colors.good,
    borderWidth: 1.5,
    borderColor: TOKENS.colors.canvas,
  },
  textContainer: {
    marginLeft: 12,
    flex: 1,
    justifyContent: 'center',
  },
  subText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    lineHeight: 16,
    color: TOKENS.colors.textWhite60,
    letterSpacing: -0.1,
  },
  titleText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 18,
    lineHeight: 23,
    color: TOKENS.colors.text,
    letterSpacing: -0.3,
  },
  menuButton: {
    width: 42,
    height: 42,
    borderRadius: 21,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.08)',
    alignItems: 'center',
    justifyContent: 'center',
  },
})
