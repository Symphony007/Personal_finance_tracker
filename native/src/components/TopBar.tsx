/**
 * TopBar component.
 * Features:
 * - Left-aligned squircle Monogram Avatar (NO photo, NO status dot) that opens Profile
 * - Large title and subtitle that gracefully collapse into compact bar
 * - Optional right-aligned action (e.g. eye toggle for masking balances)
 * - Naked fries dropdown menu for quick redirection
 * - Built strictly with custom SVG icons
 */

import React, { useState } from 'react'
import { View, Text, StyleSheet, Modal, Pressable } from 'react-native'
import { useRouter, usePathname } from 'expo-router'
import { TOKENS } from '../theme/tokens'
import { useProfile, useExpenses } from '../data/context'
import { useSheets } from './SheetContext'
import { useTabNavigation } from './TabNavigationContext'
import { ScalePressable } from './ScalePressable'
import { BackIcon, AddIcon, CloseIcon, UserAvatarIcon } from '../icons'
import Svg, { Path } from 'react-native-svg'

interface TopBarProps {
  title: string
  sub?: string
  rightAction?: React.ReactNode
}

export const TopBar = React.memo(function TopBar({ title, sub, rightAction }: TopBarProps) {
  const router = useRouter()
  const pathname = usePathname()
  const { profile } = useProfile()
  const { expenses } = useExpenses()
  const { openAddExpense, openAddAsset } = useSheets()
  const { goToTab } = useTabNavigation()
  const isProfile = pathname === '/profile'
  const [menuOpen, setMenuOpen] = useState(false)

  const showBackupDot = React.useMemo(() => {
    if (expenses.length === 0) return false
    if (!profile.lastExportAt) return true
    const exportTime = new Date(profile.lastExportAt).getTime()
    const fourteenDaysMs = 14 * 24 * 60 * 60 * 1000
    return Date.now() - exportTime > fourteenDaysMs
  }, [expenses.length, profile.lastExportAt])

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
      {/* Left: Monogram Avatar + Title & Greeting Stack */}
      <View style={styles.leftGroup}>
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel={isProfile ? 'Back to previous screen' : 'Open profile'}
          onPress={handleProfileNavigation}
          haptic="light"
          activeScale={0.93}
          style={styles.avatarButton}
        >
          {isProfile ? (
            <View style={styles.backButtonTile}>
              <BackIcon size={18} color={TOKENS.colors.textPrimary} />
            </View>
          ) : (
            <View style={styles.monogramTile}>
              {profile.name?.trim() ? (
                <Text style={styles.monogramInitialText}>
                  {profile.name.trim()[0].toUpperCase()}
                </Text>
              ) : (
                <UserAvatarIcon size={20} color={TOKENS.colors.textPrimary} />
              )}
              {showBackupDot && <View style={styles.backupDot} />}
            </View>
          )}
        </ScalePressable>

        {/* Text Stack */}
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

      {/* Right: Custom Action or Naked White Fries Menu */}
      {rightAction ? (
        rightAction
      ) : isProfile ? null : (
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="Open menu"
          onPress={() => setMenuOpen(true)}
          haptic="selection"
          activeScale={0.88}
          style={styles.friesButton}
        >
          <Svg width={22} height={20} viewBox="0 0 24 24" fill="none">
            <Path d="M4 5h16" stroke={TOKENS.colors.textPrimary} strokeWidth="2.5" strokeLinecap="round" />
            <Path d="M4 12h11" stroke={TOKENS.colors.textPrimary} strokeWidth="2.5" strokeLinecap="round" />
            <Path d="M4 19h16" stroke={TOKENS.colors.textPrimary} strokeWidth="2.5" strokeLinecap="round" />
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
              <View style={[styles.itemIconWrap, { backgroundColor: TOKENS.colors.accentSubtle }]}>
                <AddIcon size={18} color={TOKENS.colors.accent} strokeWidth={2} />
              </View>
              <View style={styles.itemTextWrap}>
                <Text style={styles.itemTitle}>Add transaction</Text>
                <Text style={styles.itemSub}>Log expense via UPI or Cash</Text>
              </View>
            </ScalePressable>

            {/* Add Asset Option */}
            <ScalePressable
              style={styles.dropdownItem}
              onPress={handleAddAssetAction}
              haptic="selection"
            >
              <View style={[styles.itemIconWrap, { backgroundColor: 'rgba(133, 193, 233, 0.14)' }]}>
                <AddIcon size={18} color="#85c1e9" strokeWidth={2} />
              </View>
              <View style={styles.itemTextWrap}>
                <Text style={styles.itemTitle}>Add asset / investment</Text>
                <Text style={styles.itemSub}>Funds, stocks, crypto or cash</Text>
              </View>
            </ScalePressable>

            {/* Profile Option */}
            <ScalePressable
              style={[styles.dropdownItem, styles.itemBorderTop]}
              onPress={handleOpenProfile}
              haptic="selection"
            >
              <View style={[styles.itemIconWrap, { backgroundColor: TOKENS.colors.s3 }]}>
                <UserAvatarIcon size={18} color={TOKENS.colors.textPrimary} />
              </View>
              <View style={styles.itemTextWrap}>
                <Text style={styles.itemTitle}>Profile & settings</Text>
                <Text style={styles.itemSub}>Developer tools and limits</Text>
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
    height: 60,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.lg,
    backgroundColor: TOKENS.colors.canvas,
    zIndex: 10,
  },
  leftGroup: {
    flexDirection: 'row',
    alignItems: 'center',
    flex: 1,
    marginRight: TOKENS.spacing.sm,
    minWidth: 0,
  },
  avatarButton: {
    marginRight: 12,
  },
  monogramTile: {
    width: 38,
    height: 38,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
  },
  monogramText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 15,
    color: TOKENS.colors.textPrimary,
  },
  monogramInitialText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 15,
    color: TOKENS.colors.textPrimary,
  },
  backupDot: {
    position: 'absolute',
    top: -2,
    right: -2,
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: TOKENS.colors.accent,
    borderWidth: 1.5,
    borderColor: TOKENS.colors.canvas,
  },
  backButtonTile: {
    width: 38,
    height: 38,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
  },
  textContainer: {
    justifyContent: 'center',
    flex: 1,
    minWidth: 0,
  },
  subText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textSecondary,
    marginBottom: 1,
  },
  titleText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.textPrimary,
    letterSpacing: -0.3,
  },
  friesButton: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  scrim: {
    flex: 1,
    backgroundColor: 'rgba(0, 0, 0, 0.45)',
  },
  dropdownCard: {
    position: 'absolute',
    top: 58,
    right: 16,
    width: 250,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    paddingVertical: 6,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.45,
    shadowRadius: 16,
    elevation: 8,
  },
  dropdownItem: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 14,
    paddingVertical: 12,
  },
  itemBorderTop: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.hairline,
  },
  itemIconWrap: {
    width: 34,
    height: 34,
    borderRadius: TOKENS.radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 12,
  },
  profileItemMonogram: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13,
    color: TOKENS.colors.textPrimary,
  },
  itemTextWrap: {
    flex: 1,
  },
  itemTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.textPrimary,
  },
  itemSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textSecondary,
    marginTop: 1,
  },
})
