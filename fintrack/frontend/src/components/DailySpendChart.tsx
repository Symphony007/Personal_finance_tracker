import React, { useState } from 'react'
import type { DailySpendItem } from '../types'
import { formatMoney } from '../utils'

interface DailySpendChartProps {
  data: DailySpendItem[]
}

export const DailySpendChart: React.FC<DailySpendChartProps> = ({ data }) => {
  const [hoveredDay, setHoveredDay] = useState<DailySpendItem | null>(null)

  if (!data || data.length === 0) {
    return <div className="chart-empty">No spending data for this month</div>
  }

  const maxSpend = Math.max(...data.map((d) => d.total_minor), 1000)

  return (
    <div className="daily-chart-container">
      <div className="daily-chart-header">
        <span className="section-title">Daily spending</span>
        {hoveredDay ? (
          <span className="chart-tooltip-text">
            {new Date(hoveredDay.date).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' })}: {formatMoney(hoveredDay.total_minor)}
          </span>
        ) : (
          <span className="chart-subtitle">{data.length} days</span>
        )}
      </div>

      <div className="daily-bars-row">
        {data.map((item) => {
          const heightPercent = item.total_minor > 0
            ? Math.max(8, Math.round((item.total_minor / maxSpend) * 100))
            : 3

          const isHovered = hoveredDay?.day === item.day

          return (
            <div
              key={item.day}
              className={`bar-column ${isHovered ? 'hovered' : ''}`}
              onMouseEnter={() => setHoveredDay(item)}
              onMouseLeave={() => setHoveredDay(null)}
              title={`${item.date}: ${formatMoney(item.total_minor)}`}
            >
              <div
                className={`bar-fill ${item.total_minor > 0 ? 'active' : 'zero'}`}
                style={{ height: `${heightPercent}%` }}
              />
              <span className="bar-day-label">
                {item.day === 1 || item.day === 10 || item.day === 20 || item.day === data.length
                  ? item.day
                  : ''}
              </span>
            </div>
          )
        })}
      </div>
    </div>
  )
}
