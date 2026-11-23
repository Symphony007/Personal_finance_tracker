import React from 'react'
import { CumulativeSeries } from '../modules/stats'

interface TrendChartProps {
  series: CumulativeSeries
}

export const TrendChart: React.FC<TrendChartProps> = ({ series }) => {
  const { currentDay, totalDaysInMonth, currentCumulativePaise, prevCumulativePaise, maxCumulativePaise } = series

  const width = 360
  const height = 110
  const paddingTop = 10
  const paddingBottom = 16

  const availableHeight = height - paddingTop - paddingBottom
  const numDays = totalDaysInMonth

  // Map day index (0..numDays-1) and paise to SVG coordinate
  const getX = (index: number) => {
    return (index / Math.max(numDays - 1, 1)) * width
  }

  const getY = (valPaise: number) => {
    const ratio = Math.min(Math.max(valPaise / Math.max(maxCumulativePaise, 1), 0), 1)
    return height - paddingBottom - ratio * availableHeight
  }

  // Build current month path (solid line)
  const currentPoints: [number, number][] = []
  for (let i = 0; i < currentCumulativePaise.length; i++) {
    const val = currentCumulativePaise[i]
    if (val !== null) {
      currentPoints.push([getX(i), getY(val)])
    }
  }

  const currentPath = currentPoints.length
    ? currentPoints.map(([x, y], idx) => `${idx === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`).join(' ')
    : ''

  // Build previous month path (dashed line)
  const prevPoints: [number, number][] = []
  for (let i = 0; i < prevCumulativePaise.length; i++) {
    // Map previous month's day onto current month scale
    const dayRatio = i / Math.max(prevCumulativePaise.length - 1, 1)
    const x = dayRatio * width
    const y = getY(prevCumulativePaise[i])
    prevPoints.push([x, y])
  }

  const prevPath = prevPoints.length
    ? prevPoints.map(([x, y], idx) => `${idx === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`).join(' ')
    : ''

  const lastCurrentPoint = currentPoints[currentPoints.length - 1]

  return (
    <div className="w-full">
      <div className="w-full h-28 relative">
        <svg
          viewBox={`0 0 ${width} ${height}`}
          className="w-full h-full overflow-visible"
          preserveAspectRatio="none"
          aria-label="Cumulative spending trend comparing current month to last month"
        >
          {/* Previous month dashed line */}
          {prevPath && (
            <path
              d={prevPath}
              fill="none"
              stroke="#848489"
              strokeWidth="1.5"
              strokeDasharray="4 4"
              vectorEffect="non-scaling-stroke"
            />
          )}

          {/* Current month solid line */}
          {currentPath && (
            <path
              d={currentPath}
              fill="none"
              stroke="#c8f542"
              strokeWidth="2.5"
              strokeLinecap="round"
              strokeLinejoin="round"
              vectorEffect="non-scaling-stroke"
            />
          )}

          {/* Current day indicator dot */}
          {lastCurrentPoint && (
            <circle
              cx={lastCurrentPoint[0]}
              cy={lastCurrentPoint[1]}
              r="4"
              fill="#c8f542"
            />
          )}
        </svg>
      </div>

      {/* Start and end day labels */}
      <div className="flex justify-between items-center text-xs text-[#a1a1a6] mt-1 px-1">
        <span>Day 1</span>
        <span>Day {currentDay}</span>
        <span>Day {totalDaysInMonth}</span>
      </div>

      {/* Legend */}
      <div className="flex gap-4 text-xs text-[#a1a1a6] mt-2 px-1">
        <span className="flex items-center gap-1.5">
          <i className="w-3 h-0.5 rounded-full bg-[#c8f542]" />
          This month
        </span>
        <span className="flex items-center gap-1.5">
          <i className="w-3 h-0.5 rounded-full bg-[#848489]" />
          Last month
        </span>
      </div>
    </div>
  )
}
