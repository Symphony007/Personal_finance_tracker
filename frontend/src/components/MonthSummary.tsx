import React from "react";
import { formatPaise } from "../api";

interface MonthSummaryProps {
  totalExpense: number; // in paise
  totalIncome: number;  // in paise
  net: number;          // in paise
}

export const MonthSummary: React.FC<MonthSummaryProps> = ({
  totalExpense,
  totalIncome,
  net,
}) => {
  const netClass =
    net > 0
      ? "value-net-positive"
      : net < 0
      ? "value-net-negative"
      : "";

  return (
    <div className="summary-banner">
      <div className="summary-card">
        <div className="summary-card-label">Total Spent</div>
        <div className="summary-card-value value-expense">
          {formatPaise(totalExpense)}
        </div>
      </div>

      <div className="summary-card">
        <div className="summary-card-label">Total Income</div>
        <div className="summary-card-value value-income">
          {formatPaise(totalIncome)}
        </div>
      </div>

      <div className="summary-card">
        <div className="summary-card-label">Net</div>
        <div className={`summary-card-value ${netClass}`}>
          {formatPaise(net)}
        </div>
      </div>
    </div>
  );
};
