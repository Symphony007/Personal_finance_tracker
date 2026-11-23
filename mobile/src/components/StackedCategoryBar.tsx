import React from 'react'
import { CategoryBreakdown } from '../modules/stats'
import { CATEGORY_PALETTE } from '../modules/categorize'

interface StackedCategoryBarProps {
  breakdown: CategoryBreakdown[]
  totalPaise: number
}

export const StackedCategoryBar: React.FC<StackedCategoryBarProps> = ({
  breakdown,
  totalPaise,
}) => {
  const activeCategories = breakdown.filter((item) => item.totalPaise > 0)
  if (!activeCategories.length || totalPaise <= 0) return null

  return (
    <div className="w-full flex h-3 gap-1 overflow-hidden rounded-full bg-[#18191b] p-0.5 border border-[#27282b]">
      {activeCategories.map((item) => {
        const color = CATEGORY_PALETTE[item.category] || CATEGORY_PALETTE['Other']
        const widthPct = Math.max((item.totalPaise / totalPaise) * 100, 1.5)
        return (
          <div
            key={item.category}
            className="h-full rounded-full"
            style={{ width: `${widthPct}%`, backgroundColor: color }}
            title={`${item.category}: ${item.percentage.toFixed(1)}%`}
          />
        )
      })}
    </div>
  )
}
