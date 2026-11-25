/**
 * LockedScreen component:
 * Overlay wrapper for tabs under development (not in LIVE_TABS).
 * Binds children strictly to defaultMockDataProvider through DataProviderWrapper context,
 * disables pointer interactions, hides from accessibility, and displays a calm centered panel.
 */

import React from 'react'
import { View, Text, StyleSheet, Platform } from 'react-native'
import { BlurView } from 'expo-blur'
import { TOKENS } from '../theme/tokens'
import { LockIcon } from '../icons'
import { useReduceMotion } from '../hooks/useReduceMotion'
import { DataProviderWrapper, defaultMockDataProvider } from '../data/context'

const LOCKED_PAGE_DESCRIPTIONS: Record<string, string> = {
  index: 'A combined view of your spending and net worth.',
  home: 'A combined view of your spending and net worth.',
  portfolio: 'Investments, prices, and returns.',
  insights: 'Monthly analysis of your spending.',
}

export interface LockedScreenProps {
  tabKey: 'index' | 'home' | 'portfolio' | 'insights' | string
  children: React.ReactNode
}

export const LockedScreen = React.memo(function LockedScreen({
  tabKey,
  children,
}: LockedScreenProps) {
  const isReduceMotion = useReduceMotion()
  const description =
    LOCKED_PAGE_DESCRIPTIONS[tabKey] || 'This feature is currently under active development.'

  // Respect reduce effects or non-blur platforms with clean solid surface
  const useSolidOverlay = isReduceMotion || Platform.OS === 'web'

  return (
    <DataProviderWrapper provider={defaultMockDataProvider}>
      <View style={styles.container}>
        {/* Real page component as static preview: interactions disabled, hidden from accessibility */}
        <View
          style={styles.previewContainer}
          pointerEvents="none"
          accessibilityElementsHidden={true}
          importantForAccessibility="no-hide-descendants"
        >
          {children}
        </View>

        {/* Development Overlay with Centered Panel */}
        {useSolidOverlay ? (
          <View style={styles.solidOverlay}>
            <LockedPanel description={description} />
          </View>
        ) : (
          <BlurView intensity={35} tint="dark" style={styles.blurOverlay}>
            <View style={styles.tintLayer}>
              <LockedPanel description={description} />
            </View>
          </BlurView>
        )}
      </View>
    </DataProviderWrapper>
  )
})

function LockedPanel({ description }: { description: string }) {
  return (
    <View style={styles.panel}>
      <View style={styles.iconCircle}>
        <LockIcon size={22} color={TOKENS.colors.accent} strokeWidth={2} />
      </View>

      <Text style={styles.panelTitle}>Under development</Text>
      <Text style={styles.panelDescription}>{description}</Text>

      <View style={styles.demoBadge}>
        <View style={styles.demoDot} />
        <Text style={styles.demoBadgeText}>Demo data</Text>
      </View>
    </View>
  )
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    position: 'relative',
    backgroundColor: TOKENS.colors.canvas,
  },
  previewContainer: {
    flex: 1,
  },
  blurOverlay: {
    ...StyleSheet.absoluteFill,
    zIndex: 10,
    justifyContent: 'center',
    alignItems: 'center',
  },
  tintLayer: {
    ...StyleSheet.absoluteFill,
    backgroundColor: 'rgba(13, 14, 15, 0.72)',
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 24,
  },
  solidOverlay: {
    ...StyleSheet.absoluteFill,
    zIndex: 10,
    backgroundColor: 'rgba(13, 14, 15, 0.88)',
    justifyContent: 'center',
    alignItems: 'center',
    paddingHorizontal: 24,
  },
  panel: {
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.08)',
    paddingVertical: 28,
    paddingHorizontal: 24,
    alignItems: 'center',
    maxWidth: 320,
    width: '100%',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 10 },
    shadowOpacity: 0.5,
    shadowRadius: 20,
    elevation: 10,
  },
  iconCircle: {
    width: 46,
    height: 46,
    borderRadius: 23,
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: 14,
  },
  panelTitle: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 17,
    color: TOKENS.colors.textPrimary,
    marginBottom: 6,
    textAlign: 'center',
  },
  panelDescription: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 13,
    lineHeight: 18,
    color: TOKENS.colors.textSecondary,
    textAlign: 'center',
    marginBottom: 16,
  },
  demoBadge: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: TOKENS.colors.s2,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  demoDot: {
    width: 5,
    height: 5,
    borderRadius: 2.5,
    backgroundColor: TOKENS.colors.accent,
    marginRight: 6,
  },
  demoBadgeText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textSecondary,
  },
})
