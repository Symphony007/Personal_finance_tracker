/**
 * TrendChart component: SVG cumulative spending trend line.
 * Compares current month spending day-by-day against previous month.
 * Wrapped in React.memo and FadeIn for zero-lag 60fps rendering.
 */

import React from 'react'
import { View, StyleSheet, Dimensions } from 'react-native'
import Svg, { Path, Circle, Defs, LinearGradient, Stop } from 'react-native-svg'
import Animated, { FadeIn } from 'react-native-reanimated'
import { TOKENS } from '../theme/tokens'

interface TrendChartProps {
  currentSeries: (number | null)[]
  prevSeries: number[]
  maxVal?: number
}

export const TrendChart = React.memo(function TrendChart({
  currentSeries,
  prevSeries,
  maxVal,
}: TrendChartProps) {
  const width = Dimensions.get('window').width - TOKENS.spacing.xl * 2
  const height = 110

  const validCurrent = currentSeries.filter((v): v is number => v !== null && !isNaN(v))
  const max = maxVal && maxVal > 0 ? maxVal : Math.max(...validCurrent, ...prevSeries, 100)

  const numPoints = currentSeries.length || 30
  const getX = (index: number) => (index / (numPoints - 1)) * width
  const getY = (val: number) => height - 8 - (val / max) * (height - 24)

  // Previous month line
  const prevPath = prevSeries
    .map((val, idx) => {
      const x = (idx / (prevSeries.length - 1)) * width
      const y = getY(val)
      return `${idx === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`
    })
    .join(' ')

  // Current month line
  let curPath = ''
  let lastX = 0
  let lastY = height

  currentSeries.forEach((val, idx) => {
    if (val !== null && !isNaN(val)) {
      const x = getX(idx)
      const y = getY(val)
      curPath += `${curPath === '' ? 'M' : ' L'} ${x.toFixed(1)} ${y.toFixed(1)}`
      lastX = x
      lastY = y
    }
  })

  // Area under current month curve
  const areaPath = curPath ? `${curPath} L ${lastX.toFixed(1)} ${height} L 0 ${height} Z` : ''

  return (
    <Animated.View entering={FadeIn.duration(400)} style={styles.container}>
      <Svg width={width} height={height} viewBox={`0 0 ${width} ${height}`}>
        <Defs>
          <LinearGradient id="trendGradient" x1="0" y1="0" x2="0" y2="1">
            <Stop offset="0%" stopColor={TOKENS.colors.lime} stopOpacity="0.22" />
            <Stop offset="100%" stopColor={TOKENS.colors.lime} stopOpacity="0.0" />
          </LinearGradient>
        </Defs>

        {/* Previous Month Dashed Line */}
        {prevPath ? (
          <Path
            d={prevPath}
            fill="none"
            stroke="rgba(255, 255, 255, 0.22)"
            strokeWidth={1.5}
            strokeDasharray="4, 5"
          />
        ) : null}

        {/* Current Month Area Fill */}
        {areaPath ? <Path d={areaPath} fill="url(#trendGradient)" /> : null}

        {/* Current Month Line */}
        {curPath ? (
          <Path
            d={curPath}
            fill="none"
            stroke={TOKENS.colors.lime}
            strokeWidth={2.2}
            strokeLinecap="round"
            strokeLinejoin="round"
          />
        ) : null}

        {/* End Dot on Current Day */}
        {curPath ? (
          <Circle
            cx={lastX}
            cy={lastY}
            r={4.5}
            fill={TOKENS.colors.lime}
            stroke={TOKENS.colors.canvas}
            strokeWidth={1.5}
          />
        ) : null}
      </Svg>
    </Animated.View>
  )
})

const styles = StyleSheet.create({
  container: {
    width: '100%',
    alignItems: 'center',
    marginVertical: TOKENS.spacing.sm,
  },
})
