import React from 'react'
import type { CategorySpendBreakdown } from '../types'
import { formatMoney, getCategoryColor } from '../utils'

interface CategoryBarListProps {
  categories: CategorySpendBreakdown[]
  totalExpenseMinor?: number
}

export const CategoryBarList: React.FC<CategoryBarListProps> = ({ categories }) => {
  if (!categories || categories.length === 0) {
    return <div className="quiet-empty-state">No categorized expenses this month</div>
  }

  // Max category amount for relative bar scale
  const maxCategoryAmount = Math.max(...categories.map((c) => c.total_minor), 1)

  return (
    <div className="category-bar-list">
      {categories.map((cat) => {
        const dotColor = getCategoryColor(cat.category_id)
        const barWidthPct = Math.max(2, Math.round((cat.total_minor / maxCategoryAmount) * 100))

        return (
          <div key={cat.category_id || 'uncat'} className="category-bar-row">
            <div className="category-label-col">
              <span className="category-dot" style={{ backgroundColor: dotColor }} />
              <span className="category-name">{cat.category_name}</span>
            </div>

            <div className="category-track-col">
              <div className="category-bar-fill" style={{ width: `${barWidthPct}%` }} />
            </div>

            <div className="category-stats-col">
              <span className="category-amount tnum">{formatMoney(cat.total_minor)}</span>
              <span className="category-pct tnum">{cat.percentage.toFixed(1)}%</span>
            </div>
          </div>
        )
      })}
    </div>
  )
}
