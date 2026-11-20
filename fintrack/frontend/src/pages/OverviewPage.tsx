import React, { useEffect, useState, useCallback } from 'react'
import type { MonthlySummary } from '../types'
import { api } from '../api'
import { formatMoney, formatComparison } from '../utils'
import { DailySpendChart } from '../components/DailySpendChart'
import { CategoryBarList } from '../components/CategoryBarList'
import { ChevronLeft, ChevronRight } from 'lucide-react'

interface OverviewPageProps {
  currentYear: number
  currentMonth: number
  onChangeMonth: (year: number, month: number) => void
  onOpenQuickAdd: () => void
}

export const OverviewPage: React.FC<OverviewPageProps> = ({
  currentYear,
  currentMonth,
  onChangeMonth,
  onOpenQuickAdd,
}) => {
  const [summary, setSummary] = useState<MonthlySummary | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const fetchSummary = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const data = await api.getMonthlySummary(currentYear, currentMonth)
      setSummary(data)
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : 'Failed to load summary'
      setError(msg)
    } finally {
      setLoading(false)
    }
  }, [currentYear, currentMonth])

  useEffect(() => {
    fetchSummary()
  }, [fetchSummary])

  const handlePrevMonth = () => {
    if (currentMonth === 1) {
      onChangeMonth(currentYear - 1, 12)
    } else {
      onChangeMonth(currentYear, currentMonth - 1)
    }
  }

  const handleNextMonth = () => {
    if (currentMonth === 12) {
      onChangeMonth(currentYear + 1, 1)
    } else {
      onChangeMonth(currentYear, currentMonth + 1)
    }
  }

  const monthName = new Date(currentYear, currentMonth - 1, 1).toLocaleDateString('en-GB', {
    month: 'long',
    year: 'numeric',
  })

  return (
    <div className="overview-page">
      {/* Month Switcher Header */}
      <div className="month-switcher-row">
        <button onClick={handlePrevMonth} className="month-nav-btn" aria-label="Previous month">
          <ChevronLeft size={18} strokeWidth={1.5} />
        </button>
        <h1 className="month-current-title">{monthName}</h1>
        <button onClick={handleNextMonth} className="month-nav-btn" aria-label="Next month">
          <ChevronRight size={18} strokeWidth={1.5} />
        </button>
      </div>

      {loading ? (
        <div className="loading-placeholder">
          <div className="skeleton-hero"></div>
        </div>
      ) : error ? (
        <div className="error-notice">
          <span>{error}</span>
          <button onClick={fetchSummary} className="retry-btn">Try again</button>
        </div>
      ) : summary ? (
        <div className="overview-content">
          {/* Main Hero: The month's total spent is the one large, memorable element */}
          <section className="spending-hero">
            <span className="hero-label">Total spent</span>
            <div className="hero-amount tnum">
              {formatMoney(summary.total_expense_minor)}
            </div>

            {/* Plain language comparison */}
            <div className="hero-comparison">
              {formatComparison(
                summary.total_expense_minor,
                summary.prev_month_expense_minor,
                summary.prev_month_name || 'last month'
              )}
            </div>

            {/* Quiet secondary figures: Income and Saved */}
            <div className="secondary-metrics-row">
              <div className="metric-quiet">
                <span className="metric-label">Income</span>
                <span className="metric-value tnum positive">
                  {formatMoney(summary.total_income_minor)}
                </span>
              </div>
              <span className="metric-divider">/</span>
              <div className="metric-quiet">
                <span className="metric-label">Saved</span>
                <span className="metric-value tnum">
                  {formatMoney(summary.net_savings_minor)}
                  {summary.total_income_minor > 0 && (
                    <span className="saved-pct"> ({summary.savings_rate_pct.toFixed(0)}%)</span>
                  )}
                </span>
              </div>
            </div>
          </section>

          <hr className="section-hairline" />

          {/* Slim Daily Spend Bar Chart */}
          <section className="overview-section">
            <DailySpendChart data={summary.daily_spending} />
          </section>

          <hr className="section-hairline" />

          {/* Spending by Category */}
          <section className="overview-section">
            <div className="section-header-row">
              <h2 className="section-title">Spending by category</h2>
              <span className="section-meta tnum">
                {summary.spending_by_category.length} categories
              </span>
            </div>
            <CategoryBarList
              categories={summary.spending_by_category}
              totalExpenseMinor={summary.total_expense_minor}
            />
          </section>

          <hr className="section-hairline" />

          {/* Top Merchants List */}
          <section className="overview-section">
            <div className="section-header-row">
              <h2 className="section-title">Top merchants</h2>
              <span className="section-meta">Transfers excluded</span>
            </div>

            {summary.top_merchants.length === 0 ? (
              <div className="quiet-empty-state">No merchant spending recorded this month</div>
            ) : (
              <div className="top-merchants-list">
                {summary.top_merchants.map((merchant, idx) => (
                  <div key={merchant.merchant_norm} className="merchant-row">
                    <span className="merchant-rank">{idx + 1}</span>
                    <span className="merchant-name">{merchant.merchant_norm}</span>
                    <span className="merchant-count tnum">
                      {merchant.count} {merchant.count === 1 ? 'txn' : 'txns'}
                    </span>
                    <span className="merchant-total tnum">
                      {formatMoney(merchant.total_minor)}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </section>
        </div>
      ) : (
        <div className="empty-overview">
          <p>No transactions found for this month.</p>
          <button onClick={onOpenQuickAdd} className="btn-secondary">
            Add expense with N
          </button>
        </div>
      )}
    </div>
  )
}
