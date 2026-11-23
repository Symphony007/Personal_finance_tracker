/**
 * TopBar component:
 * Modern screen header featuring:
 * - Left-aligned circular Avatar with portrait photo & status ring
 * - Greeting and user name directly adjacent to the avatar
 * - Right-aligned naked white Fries Menu (no enclosing box)
 * - Animated dropdown menu for quick actions (Add Transaction, Add Investment, Profile)
 * - Automatic page redirection and sheet opening
 */

import React, { useState } from 'react'
import { View, Text, StyleSheet, Image, Modal, Pressable } from 'react-native'
import { useRouter, usePathname } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import { useProfile } from '../data/context'
import { useSheets } from './SheetContext'
import { useTabNavigation } from './TabNavigationContext'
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
  const { openAddExpense, openAddAsset } = useSheets()
  const { goToTab } = useTabNavigation()
  const isProfile = pathname === '/profile'
  const [imageError, setImageError] = useState(false)
  const [menuOpen, setMenuOpen] = useState(false)

  const handleProfileNavigation = () => {
    if (isProfile) {
      router.back()
    } else {
      router.push('/profile')
    }
  }

  const handleAddExpenseAction = () => {
    setMenuOpen(false)
    if (goToTab) {
      goToTab(1)
    } else {
      router.push('/spending')
    }
    setTimeout(() => {
      openAddExpense()
    }, 120)
  }

  const handleAddAssetAction = () => {
    setMenuOpen(false)
    if (goToTab) {
      goToTab(2)
    } else {
      router.push('/portfolio')
    }
    setTimeout(() => {
      openAddAsset()
    }, 120)
  }

  const handleOpenProfile = () => {
    setMenuOpen(false)
    router.push('/profile')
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

      {/* Right: Custom Action, Back Button, or Naked White Fries Menu */}
      {rightAction ? (
        rightAction
      ) : isProfile ? (
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="Back to home"
          onPress={handleProfileNavigation}
          haptic="selection"
          activeScale={0.92}
          style={styles.friesButton}
        >
          <Svg width={20} height={20} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.text} strokeWidth={2.4} strokeLinecap="round">
            <Path d="M19 12H5M12 19l-7-7 7-7" />
          </Svg>
        </ScalePressable>
      ) : (
        /* Naked White Fries Menu (no enclosing box) */
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="Open menu"
          onPress={() => setMenuOpen(true)}
          haptic="selection"
          activeScale={0.88}
          style={styles.friesButton}
        >
          <Svg width={22} height={20} viewBox="0 0 24 24" fill="none">
            <Path d="M4 5h16" stroke="#ededec" strokeWidth="2.8" strokeLinecap="round" />
            <Path d="M4 12h11" stroke="#ededec" strokeWidth="2.8" strokeLinecap="round" />
            <Path d="M4 19h16" stroke="#ededec" strokeWidth="2.8" strokeLinecap="round" />
          </Svg>
        </ScalePressable>
      )}

      {/* Dropdown Menu Modal */}
      <Modal
        visible={menuOpen}
        transparent
        animationType="fade"
        onRequestClose={() => setMenuOpen(false)}
      >
        <Pressable style={styles.scrim} onPress={() => setMenuOpen(false)}>
          <View style={styles.dropdownCard}>
            {/* Add Transaction Option */}
            <ScalePressable
              style={styles.dropdownItem}
              onPress={handleAddExpenseAction}
              haptic="selection"
            >
              <View style={[styles.itemIconWrap, { backgroundColor: 'rgba(200, 245, 66, 0.12)' }]}>
                <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.lime} strokeWidth={2.2} strokeLinecap="round" strokeLinejoin="round">
                  <Path d="M12 5v14M5 12h14" />
                </Svg>
              </View>
              <View style={styles.itemTextWrap}>
                <Text style={styles.itemTitle}>Add Transaction</Text>
                <Text style={styles.itemSub}>Log expense via UPI or Cash</Text>
              </View>
            </ScalePressable>

            {/* Add Investment Option */}
            <ScalePressable
              style={styles.dropdownItem}
              onPress={handleAddAssetAction}
              haptic="selection"
            >
              <View style={[styles.itemIconWrap, { backgroundColor: 'rgba(56, 189, 248, 0.12)' }]}>
                <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke="#38bdf8" strokeWidth={2.2} strokeLinecap="round" strokeLinejoin="round">
                  <Path d="M23 6l-9.5 9.5-5-5L1 18" />
                  <Path d="M17 6h6v6" />
                </Svg>
              </View>
              <View style={styles.itemTextWrap}>
                <Text style={styles.itemTitle}>Add Investment</Text>
                <Text style={styles.itemSub}>Stocks, Mutual Funds, Crypto</Text>
              </View>
            </ScalePressable>

            <View style={styles.dropdownDivider} />

            {/* Profile & Settings Option */}
            <ScalePressable
              style={styles.dropdownItem}
              onPress={handleOpenProfile}
              haptic="selection"
            >
              <View style={[styles.itemIconWrap, { backgroundColor: 'rgba(255, 255, 255, 0.08)' }]}>
                <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.text} strokeWidth={2} strokeLinecap="round">
                  <Circle cx="12" cy="8" r="4" />
                  <Path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6" />
                </Svg>
              </View>
              <View style={styles.itemTextWrap}>
                <Text style={styles.itemTitle}>Profile & Settings</Text>
                <Text style={styles.itemSub}>Account, limits & data</Text>
              </View>
            </ScalePressable>
          </View>
        </Pressable>
      </Modal>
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
  friesButton: {
    padding: 8,
    alignItems: 'center',
    justifyContent: 'center',
    // Naked icon with NO enclosing box or border
    backgroundColor: 'transparent',
    borderWidth: 0,
  },
  scrim: {
    flex: 1,
    backgroundColor: 'rgba(0, 0, 0, 0.45)',
  },
  dropdownCard: {
    position: 'absolute',
    top: 56,
    right: 20,
    minWidth: 235,
    backgroundColor: '#14161a',
    borderRadius: 20,
    borderWidth: 1.2,
    borderColor: 'rgba(255, 255, 255, 0.12)',
    padding: 6,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 12 },
    shadowOpacity: 0.7,
    shadowRadius: 20,
    elevation: 16,
  },
  dropdownItem: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 10,
    paddingHorizontal: 10,
    borderRadius: 14,
  },
  itemIconWrap: {
    width: 34,
    height: 34,
    borderRadius: 10,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 10,
  },
  itemTextWrap: {
    flex: 1,
  },
  itemTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.text,
  },
  itemSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10.5,
    color: TOKENS.colors.textWhite45,
    marginTop: 1,
  },
  dropdownDivider: {
    height: 1,
    backgroundColor: 'rgba(255, 255, 255, 0.06)',
    marginVertical: 4,
    marginHorizontal: 8,
  },
})
