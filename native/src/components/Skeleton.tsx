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

/**
 * Ultra-smooth dark mode shimmer placeholder.
 * Runs an infinite opacity breathing cycle on the UI thread without re-rendering JS.
 */
export const Skeleton = React.memo(function Skeleton({
  width = '100%',
  height = 16,
  borderRadius = TOKENS.radii.sm,
  style,
}: SkeletonProps) {
  const opacity = useSharedValue(0.35)

  useEffect(() => {
    opacity.value = withRepeat(
      withSequence(
        withTiming(0.85, { duration: 800, easing: Easing.inOut(Easing.ease) }),
        withTiming(0.35, { duration: 800, easing: Easing.inOut(Easing.ease) })
      ),
      -1,
      true
    )
  }, [opacity])

  const animatedStyle = useAnimatedStyle(() => ({
    opacity: opacity.value,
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
      <Skeleton width={40} height={40} borderRadius={20} />
      <View style={styles.rowContent}>
        <Skeleton width="60%" height={14} borderRadius={4} style={{ marginBottom: 6 }} />
        <Skeleton width="35%" height={11} borderRadius={4} />
      </View>
      <Skeleton width={70} height={16} borderRadius={4} />
    </View>
  )
})

/**
 * Pre-composed Skeleton card representing hero metrics.
 */
export const SkeletonHeroCard = React.memo(function SkeletonHeroCard() {
  return (
    <View style={styles.heroCard}>
      <Skeleton width={90} height={12} borderRadius={4} style={{ marginBottom: 12 }} />
      <Skeleton width={180} height={34} borderRadius={8} style={{ marginBottom: 16 }} />
      <View style={styles.heroSubRow}>
        <Skeleton width={80} height={18} borderRadius={12} />
        <Skeleton width={100} height={18} borderRadius={12} />
      </View>
    </View>
  )
})

/**
 * Pre-composed Skeleton for chart blocks.
 */
export const SkeletonChart = React.memo(function SkeletonChart({ height = 180 }: { height?: number }) {
  return (
    <View style={[styles.chartCard, { height }]}>
      <View style={styles.chartHeader}>
        <Skeleton width={120} height={14} borderRadius={4} />
        <Skeleton width={60} height={14} borderRadius={4} />
      </View>
      <View style={styles.chartBody}>
        <Skeleton width="100%" height={height - 60} borderRadius={TOKENS.radii.md} />
      </View>
    </View>
  )
})

const styles = StyleSheet.create({
  container: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    overflow: 'hidden',
  },
  shimmer: {
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 12,
    paddingHorizontal: 16,
    backgroundColor: TOKENS.colors.card,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    marginBottom: 8,
  },
  rowContent: {
    flex: 1,
    marginLeft: 12,
  },
  heroCard: {
    padding: 20,
    backgroundColor: TOKENS.colors.card,
    borderRadius: TOKENS.radii.xxl,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    marginBottom: 16,
  },
  heroSubRow: {
    flexDirection: 'row',
    gap: 8,
  },
  chartCard: {
    padding: 16,
    backgroundColor: TOKENS.colors.card,
    borderRadius: TOKENS.radii.xl,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    marginBottom: 16,
  },
  chartHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: 16,
  },
  chartBody: {
    flex: 1,
    justifyContent: 'center',
    alignItems: 'center',
  },
})
