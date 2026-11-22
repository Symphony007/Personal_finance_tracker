import React from "react";
import { CategoryBreakdownItem, formatPaise } from "../api";

interface DoughnutChartProps {
  totalExpense: number; // in paise
  breakdown: CategoryBreakdownItem[];
}

export const DoughnutChart: React.FC<DoughnutChartProps> = ({
  totalExpense,
  breakdown,
}) => {
  const radius = 60;
  const strokeWidth = 24;
  const circumference = 2 * Math.PI * radius;

  // Render empty state if no expenses in this month
  if (totalExpense <= 0 || breakdown.length === 0) {
    return (
      <div className="chart-section">
        <h2 className="section-heading">Expense Breakdown</h2>
        <div className="chart-layout">
          <div className="chart-svg-container">
            <svg
              viewBox="0 0 200 200"
              className="doughnut-svg"
              aria-label="Empty expense chart"
            >
              <circle
                cx="100"
                cy="100"
                r={radius}
                fill="none"
                stroke="var(--color-border)"
                strokeWidth={strokeWidth}
                strokeDasharray="4 4"
              />
              <text
                x="100"
                y="96"
                textAnchor="middle"
                className="chart-center-label"
              >
                No Expenses
              </text>
              <text
                x="100"
                y="114"
                textAnchor="middle"
                className="chart-center-amount"
              >
                ₹0.00
              </text>
            </svg>
          </div>
          <div className="chart-empty-state">
            <p>No expenses recorded for this month.</p>
          </div>
        </div>
      </div>
    );
  }

  let accumulatedOffset = 0;
  const slices = breakdown.map((item) => {
    const fraction = totalExpense > 0 ? item.total / totalExpense : 0;
    const sliceLength = fraction * circumference;
    const offset = accumulatedOffset;
    accumulatedOffset += sliceLength;

    return {
      ...item,
      sliceLength,
      offset,
    };
  });

  return (
    <div className="chart-section">
      <h2 className="section-heading">Expense Breakdown</h2>
      <div className="chart-layout">
        <div className="chart-svg-container">
          <svg
            viewBox="0 0 200 200"
            className="doughnut-svg"
            aria-label="Doughnut chart of monthly expenses by category"
          >
            {slices.map((slice) => (
              <circle
                key={slice.category_id}
                cx="100"
                cy="100"
                r={radius}
                fill="none"
                stroke={`var(--${slice.color_key})`}
                strokeWidth={strokeWidth}
                strokeDasharray={`${slice.sliceLength} ${circumference}`}
                strokeDashoffset={-slice.offset}
                transform="rotate(-90 100 100)"
              />
            ))}
            <text
              x="100"
              y="95"
              textAnchor="middle"
              className="chart-center-label"
            >
              Total Spent
            </text>
            <text
              x="100"
              y="113"
              textAnchor="middle"
              className="chart-center-amount"
            >
              {formatPaise(totalExpense)}
            </text>
          </svg>
        </div>

        <ul className="legend-list" aria-label="Category expense breakdown list">
          {breakdown.map((item) => (
            <li key={item.category_id} className="legend-item">
              <div className="legend-category-group">
                <span
                  className={`category-swatch swatch-${item.color_key}`}
                  aria-hidden="true"
                />
                <span className="legend-category-name">{item.category_name}</span>
              </div>
              <div className="legend-figures">
                <span className="legend-percentage">
                  {item.percentage.toFixed(1)}%
                </span>
                <span className="legend-amount">{formatPaise(item.total)}</span>
              </div>
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
};
