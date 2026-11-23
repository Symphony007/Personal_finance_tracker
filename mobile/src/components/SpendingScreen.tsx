import React from 'react'
import {
  Expense,
  calculateMonthlyTotal,
  calculateCategoryTotals,
  calculateSameElapsedDaysComparison,
  calculateCumulativeSeries,
  groupExpensesByDay,
} from '../modules/stats'
import { formatPaise } from '../modules/money'
import { CATEGORY_PALETTE } from '../modules/categorize'
import { UserProfile } from '../modules/storage'
import { TrendChart } from './TrendChart'
import { StackedCategoryBar } from './StackedCategoryBar'

interface SpendingScreenProps {
  expenses: Expense[]
  profile: UserProfile
  onOpenAddSheet: () => void
  onEditExpense: (expense: Expense) => void
  onRequestDelete: (expense: Expense) => void
}

export const SpendingScreen: React.FC<SpendingScreenProps> = ({
  expenses,
  profile,
  onOpenAddSheet,
  onEditExpense,
  onRequestDelete,
}) => {
  const now = new Date()
  const currentMonthKey = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`

  const monthName = now.toLocaleDateString('en-IN', { month: 'long', year: 'numeric' })
  const totalSpentPaise = calculateMonthlyTotal(expenses, currentMonthKey)
  const categoryTotals = calculateCategoryTotals(expenses, currentMonthKey)
  const comparison = calculateSameElapsedDaysComparison(expenses, now)
  const cumulativeSeries = calculateCumulativeSeries(expenses, now)

  // Current month expenses grouped by day
  const currentMonthExpenses = expenses.filter((e) => e.date.startsWith(currentMonthKey))
  const dayGroups = groupExpensesByDay(currentMonthExpenses, now)

  const budgetPaise = profile.monthlyBudgetPaise
  const budgetRatio = budgetPaise > 0 ? totalSpentPaise / budgetPaise : 0

  return (
    <div className="px-5 pb-28 space-y-7">
      {/* Hero: Spent this month */}
      <section className="card p-5">
        <div className="flex items-start justify-between">
          <div>
            <p className="label">Spent in {monthName}</p>
            <p className="text-4xl font-bold tracking-tight text-[#ededec] mt-1">
              {formatPaise(totalSpentPaise)}
            </p>

            {/* Same-elapsed-days comparison line */}
            <div className="mt-2 text-xs flex items-center gap-1.5">
              {comparison.prevPeriodTotalPaise > 0 && comparison.percentageDiff !== null ? (
                <>
                  <span
                    className="font-medium"
                    style={{ color: comparison.isHigher ? '#ff7a6b' : '#6fe3a1' }}
                  >
                    {comparison.isHigher ? '↑' : '↓'}{' '}
                    {Math.abs(comparison.percentageDiff).toFixed(1)}%
                  </span>
                  <span className="text-[#a1a1a6]">
                    vs last month so far (Day 1–{comparison.elapsedDays})
                  </span>
                </>
              ) : (
                <span className="text-[#848489]">
                  No previous month data for same-day comparison
                </span>
              )}
            </div>
          </div>

          {/* Optional budget progress ring */}
          {budgetPaise > 0 && (
            <div className="text-right shrink-0">
              <div className="text-xs font-semibold text-[#a1a1a6]">
                {Math.round(budgetRatio * 100)}% of limit
              </div>
              <div className="text-xs text-[#848489] mt-0.5">
                Limit {formatPaise(budgetPaise)}
              </div>
            </div>
          )}
        </div>

        {/* Cumulative Trend Line */}
        <div className="mt-5 pt-3 border-t border-[#27282b]">
          <p className="label mb-2">Cumulative Spending Trend</p>
          <TrendChart series={cumulativeSeries} />
        </div>
      </section>

      {/* Category Breakdown */}
      {categoryTotals.length > 0 && (
        <section className="card p-5">
          <div className="flex items-center justify-between mb-3">
            <h2 className="text-sm font-semibold text-[#ededec]">By Category</h2>
            <span className="text-xs text-[#a1a1a6]">
              {categoryTotals.length} {categoryTotals.length === 1 ? 'category' : 'categories'}
            </span>
          </div>

          <StackedCategoryBar breakdown={categoryTotals} totalPaise={totalSpentPaise} />

          <div className="mt-4 divide-y divide-[#27282b]">
            {categoryTotals.map((item) => {
              const color = CATEGORY_PALETTE[item.category] || CATEGORY_PALETTE['Other']
              return (
                <div key={item.category} className="row py-2.5">
                  <span
                    className="w-2.5 h-2.5 rounded-full shrink-0"
                    style={{ backgroundColor: color }}
                    aria-hidden="true"
                  />
                  <span className="flex-1 text-sm text-[#ededec] truncate font-medium">
                    {item.category}
                  </span>
                  <div className="text-right">
                    <span className="text-sm font-semibold text-[#ededec]">
                      {formatPaise(item.totalPaise)}
                    </span>
                    <span className="text-xs text-[#a1a1a6] ml-2 w-10 inline-block text-right">
                      {item.percentage.toFixed(0)}%
                    </span>
                  </div>
                </div>
              )
            })}
          </div>
        </section>
      )}

      {/* Transactions Grouped by Day */}
      <section className="space-y-4">
        <div className="flex items-center justify-between">
          <h2 className="text-sm font-semibold text-[#ededec]">Transactions</h2>
          <span className="text-xs text-[#a1a1a6]">
            {currentMonthExpenses.length} {currentMonthExpenses.length === 1 ? 'item' : 'items'}
          </span>
        </div>

        {dayGroups.length === 0 ? (
          <div className="card p-8 text-center">
            <p className="text-sm text-[#a1a1a6]">No expenses recorded yet this month.</p>
            <button
              type="button"
              onClick={onOpenAddSheet}
              className="mt-3 text-xs font-semibold text-[#c8f542] hover:underline"
            >
              + Add your first expense
            </button>
          </div>
        ) : (
          dayGroups.map((group) => (
            <div key={group.date} className="card p-4">
              {/* Day Header */}
              <div className="flex items-center justify-between pb-2 mb-2 border-b border-[#27282b] text-xs">
                <span className="font-semibold text-[#ededec]">{group.displayDate}</span>
                <span className="text-[#a1a1a6] font-medium">
                  {formatPaise(group.totalDayPaise)}
                </span>
              </div>

              {/* Transactions in Day */}
              <div className="divide-y divide-[#27282b]">
                {group.expenses.map((expense) => {
                  const color = CATEGORY_PALETTE[expense.category] || CATEGORY_PALETTE['Other']
                  const displayTitle = expense.note || expense.category
                  return (
                    <div
                      key={expense.id}
                      className="row min-h-[48px] py-2 flex items-center justify-between gap-3"
                    >
                      {/* Tap row to edit */}
                      <button
                        type="button"
                        onClick={() => onEditExpense(expense)}
                        className="flex-1 flex items-center gap-3 text-left min-h-[44px] focus-visible:outline-2 focus-visible:outline-[#c8f542] rounded-lg"
                      >
                        <span
                          className="w-9 h-9 rounded-full grid place-items-center text-xs font-bold text-[#0b0d06] shrink-0"
                          style={{ backgroundColor: color }}
                        >
                          {expense.category[0].toUpperCase()}
                        </span>
                        <div className="min-w-0 flex-1">
                          <p className="text-sm font-medium text-[#ededec] truncate">
                            {displayTitle}
                          </p>
                          <p className="text-xs text-[#a1a1a6] truncate">
                            {expense.category} &bull; {expense.method.toUpperCase()}
                          </p>
                        </div>
                        <span className="text-sm font-semibold text-[#ededec] shrink-0">
                          -{formatPaise(expense.amountPaise)}
                        </span>
                      </button>

                      {/* 44px Delete Button */}
                      <button
                        type="button"
                        onClick={() => onRequestDelete(expense)}
                        aria-label={`Delete ${displayTitle}`}
                        className="w-11 h-11 min-h-[44px] min-w-[44px] grid place-items-center text-[#848489] hover:text-[#ff7a6b] rounded-lg focus-visible:outline-2 focus-visible:outline-[#ff7a6b]"
                      >
                        <svg
                          width="18"
                          height="18"
                          viewBox="0 0 24 24"
                          fill="none"
                          stroke="currentColor"
                          strokeWidth="2"
                          strokeLinecap="round"
                        >
                          <path d="M3 6h18M19 6v14a2 2 0 01-2 2H7a2 2 0 01-2-2V6m3 0V4a2 2 0 012-2h4a2 2 0 012 2v2M10 11v6M14 11v6" />
                        </svg>
                      </button>
                    </div>
                  )
                })}
              </div>
            </div>
          ))
        )}
      </section>

      {/* Floating Action Button */}
      <button
        type="button"
        onClick={onOpenAddSheet}
        aria-label="Add new expense"
        className="fixed z-30 bottom-6 right-5 w-14 h-14 min-h-[56px] min-w-[56px] rounded-full bg-[#c8f542] text-[#0b0d06] text-3xl font-bold grid place-items-center shadow-lg shadow-black/80 hover:bg-[#b5e132] focus-visible:outline-2 focus-visible:outline-white transition-transform active:scale-95"
      >
        +
      </button>
    </div>
  )
}
