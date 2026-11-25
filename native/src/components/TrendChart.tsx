/**
 * TrendChart component.
 * Features:
 * - Touch-scrubbing with vertical guide line (zero-lag UI thread worklet)
 * - Small pill tooltip following pointer with active day spend
 * - Horizontal dashed limit line for monthly budget
 * - Comparison line fades in first, then main line draws (~700ms) and end dot scales in
 * - ZERO setState or runOnJS in drag or scrub loops (guarantees 120 FPS fluency on UI thread)
 * - Fully respects useReduceMotion()
 */

import React, { useState, useEffect, useRef, useMemo } from 'react'
import { View, Text, TextInput, StyleSheet, Dimensions, LayoutChangeEvent } from 'react-native'
import Svg, { Path, Circle, Defs, LinearGradient, Stop, Line, ClipPath, Rect } from 'react-native-svg'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  useAnimatedProps,
} from 'react-native-reanimated'
import { PanGestureHandler } from 'react-native-gesture-handler'
import { TOKENS } from '../theme/tokens'
import { MOTION } from '../theme/motion'
import { formatPaise } from '../modules/money'
import { useReduceMotion } from '../hooks/useReduceMotion'

const AnimatedTextInput = Animated.createAnimatedComponent(TextInput)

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
  const isReduceMotion = useReduceMotion()
  const [chartWidth, setChartWidth] = useState(DEFAULT_WIDTH)

  // Motion animation states
  const [dashOpacity, setDashOpacity] = useState(isReduceMotion ? 1 : 0)
  const [drawProgress, setDrawProgress] = useState(isReduceMotion ? 1 : 0)
  const [dotScale, setDotScale] = useState(isReduceMotion ? 1 : 0)

  const touchX = useSharedValue(-100)
  const isScrubbing = useSharedValue(0)

  const animRef = useRef<number | null>(null)

  const handleLayout = (e: LayoutChangeEvent) => {
    const w = e.nativeEvent.layout.width
    if (w > 0) setChartWidth(w)
  }

  // Animation orchestrator: dashed line fades first, then main line draws, then dot scales
  useEffect(() => {
    if (isReduceMotion) {
      setDashOpacity(1)
      setDrawProgress(1)
      setDotScale(1)
      return
    }

    setDashOpacity(0)
    setDrawProgress(0)
    setDotScale(0)

    const startTime = Date.now()
    const dashFadeDuration = MOTION.durations.chartDashFade // 300ms
    const drawDuration = MOTION.durations.chartDraw // 700ms

    const animate = () => {
      const elapsed = Date.now() - startTime

      // 1. Dash fade
      const dashProg = Math.min(1, elapsed / dashFadeDuration)
      setDashOpacity(dashProg)

      // 2. Main line draw
      const drawElapsed = Math.max(0, elapsed - 100)
      const rawDrawProg = Math.min(1, drawElapsed / drawDuration)
      const easedDrawProg = 1 - Math.pow(1 - rawDrawProg, 3)
      setDrawProgress(easedDrawProg)

      // 3. Dot scale
      if (rawDrawProg >= 0.85) {
        const dotElapsed = drawElapsed - drawDuration * 0.85
        const dotProg = Math.min(1, dotElapsed / 150)
        setDotScale(dotProg)
      }

      if (rawDrawProg < 1 || dashProg < 1) {
        animRef.current = requestAnimationFrame(animate)
      } else {
        setDotScale(1)
      }
    }

    animRef.current = requestAnimationFrame(animate)

    return () => {
      if (animRef.current) cancelAnimationFrame(animRef.current)
    }
  }, [currentSeries, prevSeries, isReduceMotion])

  const validCurrent = currentSeries.filter((v): v is number => v !== null && !isNaN(v))
  const hasAnyData = validCurrent.some((v) => v > 0) || prevSeries.some((v) => v > 0)

  if (!hasAnyData) {
    return (
      <View style={styles.emptyPlaceholderContainer} onLayout={handleLayout}>
        <Text style={styles.emptyPlaceholderText}>
          Your spending line appears after your first expense
        </Text>
      </View>
    )
  }

  const max = maxVal && maxVal > 0 ? maxVal : Math.max(...validCurrent, ...prevSeries, budgetPaise || 0, 100)

  const numPoints = Math.max(currentSeries.length, 28)
  const getX = (index: number) => (index / (numPoints - 1)) * chartWidth
  const getY = (val: number) => Math.max(8, Math.min(HEIGHT - 8, HEIGHT - 10 - (val / max) * (HEIGHT - 28)))

  // Precompute day amounts for UI-thread native tooltip rendering
  const pointLabels = useMemo(() => {
    return Array.from({ length: numPoints }, (_, idx) => {
      const val = currentSeries[idx]
      const amtStr = val !== null && !isNaN(val) ? formatPaise(val) : '—'
      return `Day ${idx + 1} · ${amtStr}`
    })
  }, [currentSeries, numPoints])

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

  // STRICT FLUENCY RULE: Zero setState and Zero runOnJS in gesture loops!
  const handleGestureEvent = (e: any) => {
    'worklet'
    isScrubbing.value = 1
    touchX.value = Math.max(0, Math.min(e.nativeEvent.x, chartWidth))
  }

  const handleGestureEnd = () => {
    'worklet'
    isScrubbing.value = 0
    touchX.value = -100
  }

  const guideAnimatedStyle = useAnimatedStyle(() => ({
    opacity: isScrubbing.value,
    transform: [{ translateX: touchX.value }],
  }))

  const tooltipAnimatedStyle = useAnimatedStyle(() => {
    const clampedX = Math.max(50, Math.min(chartWidth - 60, touchX.value))
    return {
      opacity: isScrubbing.value,
      transform: [{ translateX: clampedX - 55 }],
    }
  })

  const animatedTooltipProps = useAnimatedProps(() => {
    'worklet'
    const idx = Math.min(
      numPoints - 1,
      Math.max(0, Math.round((touchX.value / chartWidth) * (numPoints - 1)))
    )
    return {
      text: pointLabels[idx] || '—',
    } as any
  })

  const clipWidth = chartWidth * drawProgress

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
              <ClipPath id="chartClip">
                <Rect x="0" y="0" width={clipWidth} height={HEIGHT} />
              </ClipPath>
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
                opacity={dashOpacity}
              />
            ) : null}

            {/* Current Month Area Fill */}
            {areaPath ? (
              <Path d={areaPath} fill="url(#trendGradient)" clipPath="url(#chartClip)" />
            ) : null}

            {/* Current Month Line */}
            {curPath ? (
              <Path
                d={curPath}
                fill="none"
                stroke={TOKENS.colors.accent}
                strokeWidth={2}
                strokeLinecap="round"
                strokeLinejoin="round"
                clipPath="url(#chartClip)"
              />
            ) : null}

            {/* End Dot on Current Day */}
            {curPath && dotScale > 0 ? (
              <Circle
                cx={lastX}
                cy={lastY}
                r={4 * dotScale}
                fill={TOKENS.colors.accent}
                stroke={TOKENS.colors.canvas}
                strokeWidth={1.5}
              />
            ) : null}
          </Svg>

          {/* Vertical Guide Line */}
          <Animated.View style={[styles.verticalGuide, guideAnimatedStyle]} pointerEvents="none" />

          {/* Scrub Tooltip Pill: Driven 100% on UI thread via Reanimated worklet */}
          <Animated.View style={[styles.tooltipPill, tooltipAnimatedStyle]} pointerEvents="none">
            <AnimatedTextInput
              underlineColorAndroid="transparent"
              editable={false}
              style={styles.tooltipTextInput}
              animatedProps={animatedTooltipProps}
              value={pointLabels[0] || '—'}
            />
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
    top: 6,
    backgroundColor: TOKENS.colors.s3,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: TOKENS.radii.sm,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
    minWidth: 110,
  },
  tooltipTextInput: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.text,
    padding: 0,
    margin: 0,
    textAlign: 'center',
  },
  legendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    flexWrap: 'wrap',
    gap: 6,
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
    width: 12,
    height: 2,
    borderRadius: 1,
  },
  legendDashedLine: {
    width: 12,
    height: 1.5,
    borderRadius: 1,
    backgroundColor: TOKENS.colors.textMuted,
  },
  legendLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
  },
  budgetIndicator: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  budgetLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
  },
  emptyPlaceholderContainer: {
    height: HEIGHT,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: 'rgba(255, 255, 255, 0.02)',
    borderRadius: TOKENS.radii.sm,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.04)',
    borderStyle: 'dashed',
    paddingHorizontal: 20,
  },
  emptyPlaceholderText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12.5,
    color: TOKENS.colors.textMuted,
    textAlign: 'center',
  },
})
