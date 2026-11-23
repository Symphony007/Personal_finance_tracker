/**
 * Skeleton component.
 * Shimmering placeholder with exact surface tokens matching content:
 * - Base surface: TOKENS.colors.s1
 * - Shimmer shine: TOKENS.colors.s2
 * - Hairline borders: TOKENS.colors.hairline
 * - UI thread worklet breathing animation (zero JS re-render churn)
 */

import React, { useEffect } from 'react'
import { View, StyleSheet, StyleProp, ViewStyle, DimensionValue } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withRepeat,
  withSequence,
  withTiming,
  Easing,
} from 'react-native-reanimated'
import { TOKENS } from '../theme/tokens'

export interface SkeletonProps {
  width?: DimensionValue
  height?: DimensionValue
  borderRadius?: number
  style?: StyleProp<ViewStyle>
}

export const Skeleton = React.memo(function Skeleton({
  width = '100%',
  height = 16,
  borderRadius = TOKENS.radii.sm,
  style,
}: SkeletonProps) {
  const shimmerOpacity = useSharedValue(0.3)

  useEffect(() => {
    shimmerOpacity.value = withRepeat(
      withSequence(
        withTiming(0.9, { duration: 750, easing: Easing.inOut(Easing.ease) }),
        withTiming(0.3, { duration: 750, easing: Easing.inOut(Easing.ease) })
      ),
      -1,
      true
    )
  }, [shimmerOpacity])

  const animatedStyle = useAnimatedStyle(() => ({
    opacity: shimmerOpacity.value,
  }))

  return (
    <View
      style={[
        styles.container,
        {
          width,
          height,
          borderRadius,
        },
        style,
      ]}
    >
      <Animated.View style={[StyleSheet.absoluteFill, styles.shimmer, animatedStyle]} />
    </View>
  )
})

/**
 * Pre-composed Skeleton card representing a transaction or asset row.
 */
export const SkeletonRow = React.memo(function SkeletonRow() {
  return (
    <View style={styles.row}>
      <Skeleton width={36} height={36} borderRadius={TOKENS.radii.sm} />
      <View style={styles.rowContent}>
        <Skeleton width="55%" height={14} borderRadius={4} style={{ marginBottom: 6 }} />
        <Skeleton width="32%" height={11} borderRadius={4} />
      </View>
      <Skeleton width={68} height={15} borderRadius={4} />
    </View>
  )
})

/**
 * Pre-composed Skeleton card representing hero metrics.
 */
export const SkeletonHeroCard = React.memo(function SkeletonHeroCard() {
  return (
    <View style={styles.heroCard}>
      <Skeleton width={110} height={13} borderRadius={4} style={{ marginBottom: 10 }} />
      <Skeleton width={190} height={36} borderRadius={6} style={{ marginBottom: 14 }} />
      <View style={styles.heroSubRow}>
        <Skeleton width={80} height={18} borderRadius={TOKENS.radii.full} />
        <Skeleton width={110} height={18} borderRadius={TOKENS.radii.full} />
      </View>
    </View>
  )
})

/**
 * Full-screen skeleton view used across tabs when simulateLoading is active.
 */
export const TabSkeletonView = React.memo(function TabSkeletonView() {
  return (
    <View style={styles.tabSkeleton}>
      <SkeletonHeroCard />

      <View style={styles.quietStatsWrap}>
        <Skeleton width="48%" height={44} borderRadius={TOKENS.radii.md} />
        <Skeleton width="48%" height={44} borderRadius={TOKENS.radii.md} />
      </View>

      <View style={styles.listSection}>
        <Skeleton width={100} height={14} borderRadius={4} style={{ marginBottom: 12, marginHorizontal: 16 }} />
        <View style={styles.listCard}>
          <SkeletonRow />
          <SkeletonRow />
          <SkeletonRow />
          <SkeletonRow />
        </View>
      </View>
    </View>
  )
})

const styles = StyleSheet.create({
  container: {
    backgroundColor: TOKENS.colors.s1,
    overflow: 'hidden',
  },
  shimmer: {
    backgroundColor: TOKENS.colors.s2,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 12,
    paddingHorizontal: 16,
    backgroundColor: TOKENS.colors.s1,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.hairline,
    height: 60,
  },
  rowContent: {
    flex: 1,
    marginLeft: 12,
  },
  heroCard: {
    marginHorizontal: TOKENS.spacing.lg,
    padding: 20,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    marginBottom: 16,
  },
  heroSubRow: {
    flexDirection: 'row',
    gap: 8,
  },
  quietStatsWrap: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginHorizontal: TOKENS.spacing.lg,
    marginBottom: 20,
  },
  listSection: {
    marginTop: 6,
  },
  listCard: {
    marginHorizontal: TOKENS.spacing.lg,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    overflow: 'hidden',
  },
  tabSkeleton: {
    flex: 1,
    paddingTop: 10,
    paddingBottom: 110,
  },
})
