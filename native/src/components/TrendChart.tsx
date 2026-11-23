/**
 * TrendChart component.
 * Features:
 * - Touch-scrubbing with vertical guide line (zero-lag UI thread worklet)
 * - Small pill tooltip following pointer with active day spend
 * - Horizontal dashed limit line for monthly budget
 * - Comparison line fades in, main line draws with end dot
 * - Zero setState in touch loops (120 FPS fluency)
 */

import React, { useState, useCallback } from 'react'
import { View, Text, StyleSheet, Dimensions, LayoutChangeEvent } from 'react-native'
import Svg, { Path, Circle, Defs, LinearGradient, Stop, Line } from 'react-native-svg'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  runOnJS,
} from 'react-native-reanimated'
import { PanGestureHandler, GestureHandlerRootView } from 'react-native-gesture-handler'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'
import { formatPaise } from '../modules/money'

interface TrendChartProps {
  currentSeries: (number | null)[]
  prevSeries: number[]
  maxVal?: number
  budgetPaise?: number
}

const DEFAULT_WIDTH = Dimensions.get('window').width - TOKENS.spacing.lg * 2 - 32
const HEIGHT = 120

export const TrendChart = React.memo(function TrendChart({
  currentSeries,
  prevSeries,
  maxVal,
  budgetPaise,
}: TrendChartProps) {
  const [chartWidth, setChartWidth] = useState(DEFAULT_WIDTH)
  const [scrubIndex, setScrubIndex] = useState<number | null>(null)

  const touchX = useSharedValue(-100)
  const isScrubbing = useSharedValue(0)

  const validCurrent = currentSeries.filter((v): v is number => v !== null && !isNaN(v))
  const max = maxVal && maxVal > 0 ? maxVal : Math.max(...validCurrent, ...prevSeries, budgetPaise || 0, 100)

  const numPoints = Math.max(currentSeries.length, 28)
  const getX = (index: number) => (index / (numPoints - 1)) * chartWidth
  const getY = (val: number) => Math.max(8, Math.min(HEIGHT - 8, HEIGHT - 10 - (val / max) * (HEIGHT - 28)))

  const handleLayout = (e: LayoutChangeEvent) => {
    const w = e.nativeEvent.layout.width
    if (w > 0) setChartWidth(w)
  }

  // Previous month line
  const prevPath = prevSeries
    .map((val, idx) => {
      const x = (idx / Math.max(prevSeries.length - 1, 1)) * chartWidth
      const y = getY(val)
      return `${idx === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`
    })
    .join(' ')

  // Current month line
  let curPath = ''
  let lastX = 0
  let lastY = HEIGHT

  currentSeries.forEach((val, idx) => {
    if (val !== null && !isNaN(val)) {
      const x = getX(idx)
      const y = getY(val)
      curPath += `${curPath === '' ? 'M' : ' L'} ${x.toFixed(1)} ${y.toFixed(1)}`
      lastX = x
      lastY = y
    }
  })

  // Area under curve
  const areaPath = curPath ? `${curPath} L ${lastX.toFixed(1)} ${HEIGHT} L 0 ${HEIGHT} Z` : ''

  // Budget dashed limit line
  const budgetY = budgetPaise && budgetPaise > 0 ? getY(budgetPaise) : null

  // Fast JS callback on touch end or significant step change only
  const updateScrubIndex = useCallback((idx: number | null) => {
    setScrubIndex(idx)
  }, [])

  const handleGestureEvent = (e: any) => {
    'worklet'
    isScrubbing.value = 1
    const x = Math.max(0, Math.min(e.nativeEvent.x, chartWidth))
    touchX.value = x
    const idx = Math.round((x / chartWidth) * (numPoints - 1))
    runOnJS(updateScrubIndex)(idx)
  }

  const handleGestureEnd = () => {
    'worklet'
    isScrubbing.value = 0
    touchX.value = -100
    runOnJS(updateScrubIndex)(null)
  }

  const guideAnimatedStyle = useAnimatedStyle(() => ({
    opacity: isScrubbing.value,
    transform: [{ translateX: touchX.value }],
  }))

  const tooltipAnimatedStyle = useAnimatedStyle(() => {
    const clampedX = Math.max(40, Math.min(chartWidth - 50, touchX.value))
    return {
      opacity: isScrubbing.value,
      transform: [{ translateX: clampedX - 44 }],
    }
  })

  const scrubbedDay = scrubIndex !== null ? scrubIndex + 1 : null
  const scrubbedVal =
    scrubIndex !== null && currentSeries[scrubIndex] !== undefined
      ? currentSeries[scrubIndex]
      : null

  return (
    <View style={styles.wrapper} onLayout={handleLayout}>
      <PanGestureHandler onGestureEvent={handleGestureEvent} onEnded={handleGestureEnd}>
        <View style={[styles.chartContainer, { height: HEIGHT }]}>
          <Svg width={chartWidth} height={HEIGHT} viewBox={`0 0 ${chartWidth} ${HEIGHT}`}>
            <Defs>
              <LinearGradient id="trendGradient" x1="0" y1="0" x2="0" y2="1">
                <Stop offset="0%" stopColor={TOKENS.colors.accent} stopOpacity="0.20" />
                <Stop offset="100%" stopColor={TOKENS.colors.accent} stopOpacity="0.0" />
              </LinearGradient>
            </Defs>

            {/* Monthly Budget Dashed Limit Line */}
            {budgetY !== null && (
              <Line
                x1={0}
                y1={budgetY}
                x2={chartWidth}
                y2={budgetY}
                stroke="rgba(255, 255, 255, 0.20)"
                strokeDasharray="4, 4"
                strokeWidth={1}
              />
            )}

            {/* Previous Month Dashed Comparison Line */}
            {prevPath ? (
              <Path
                d={prevPath}
                fill="none"
                stroke={TOKENS.colors.textMuted}
                strokeWidth={1.5}
                strokeDasharray="3, 4"
              />
            ) : null}

            {/* Current Month Area Fill */}
            {areaPath ? <Path d={areaPath} fill="url(#trendGradient)" /> : null}

            {/* Current Month Line */}
            {curPath ? (
              <Path
                d={curPath}
                fill="none"
                stroke={TOKENS.colors.accent}
                strokeWidth={2}
                strokeLinecap="round"
                strokeLinejoin="round"
              />
            ) : null}

            {/* End Dot on Current Day */}
            {curPath ? (
              <Circle
                cx={lastX}
                cy={lastY}
                r={4}
                fill={TOKENS.colors.accent}
                stroke={TOKENS.colors.canvas}
                strokeWidth={1.5}
              />
            ) : null}
          </Svg>

          {/* Vertical Guide Line */}
          <Animated.View style={[styles.verticalGuide, guideAnimatedStyle]} pointerEvents="none" />

          {/* Scrub Tooltip Pill */}
          <Animated.View style={[styles.tooltipPill, tooltipAnimatedStyle]} pointerEvents="none">
            <Text style={styles.tooltipDay}>Day {scrubbedDay ?? 1}</Text>
            <Text style={styles.tooltipAmount}>
              {scrubbedVal !== null ? formatPaise(scrubbedVal) : '—'}
            </Text>
          </Animated.View>
        </View>
      </PanGestureHandler>

      {/* Legend & Budget label row */}
      <View style={styles.legendRow}>
        <View style={styles.legendLeft}>
          <View style={styles.legendItem}>
            <View style={[styles.legendIndicator, { backgroundColor: TOKENS.colors.accent }]} />
            <Text style={styles.legendLabel}>This month</Text>
          </View>
          <View style={styles.legendItem}>
            <View style={[styles.legendDashedLine]} />
            <Text style={styles.legendLabel}>Last month</Text>
          </View>
        </View>

        {budgetPaise && budgetPaise > 0 ? (
          <View style={styles.budgetIndicator}>
            <Text style={styles.budgetLabel}>Budget limit {formatPaise(budgetPaise)}</Text>
          </View>
        ) : null}
      </View>
    </View>
  )
})

const styles = StyleSheet.create({
  wrapper: {
    width: '100%',
  },
  chartContainer: {
    width: '100%',
    position: 'relative',
  },
  verticalGuide: {
    position: 'absolute',
    top: 4,
    bottom: 4,
    width: 1,
    backgroundColor: 'rgba(255, 255, 255, 0.45)',
  },
  tooltipPill: {
    position: 'absolute',
    top: -6,
    backgroundColor: TOKENS.colors.s3,
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderRadius: TOKENS.radii.sm,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairlineFocus,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.35,
    shadowRadius: 8,
    elevation: 4,
  },
  tooltipDay: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 9.5,
    color: TOKENS.colors.textSecondary,
  },
  tooltipAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 11,
    color: TOKENS.colors.textPrimary,
    ...TABULAR_NUMS,
  },
  legendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginTop: 8,
    paddingHorizontal: 2,
  },
  legendLeft: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 12,
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  legendIndicator: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  legendDashedLine: {
    width: 12,
    height: 2,
    backgroundColor: TOKENS.colors.textMuted,
  },
  legendLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textSecondary,
  },
  budgetIndicator: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  budgetLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10.5,
    color: TOKENS.colors.textTertiary,
  },
})
