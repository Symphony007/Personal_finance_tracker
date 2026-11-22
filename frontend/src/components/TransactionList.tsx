import React, { useState } from "react";
import { Category, Transaction, formatPaise } from "../api";

interface TransactionListProps {
  transactions: Transaction[];
  categories: Category[];
  onEdit: (tx: Transaction) => void;
  onDelete: (id: string) => Promise<void>;
  onOpenAddModal: () => void;
}

export const TransactionList: React.FC<TransactionListProps> = ({
  transactions,
  categories,
  onEdit,
  onDelete,
  onOpenAddModal,
}) => {
  const [deleteConfirmId, setDeleteConfirmId] = useState<string | null>(null);
  const [isDeleting, setIsDeleting] = useState<boolean>(false);
  const [searchQuery, setSearchQuery] = useState<string>("");
  const [selectedCategory, setSelectedCategory] = useState<string>("all");

  if (transactions.length === 0) {
    return (
      <div className="transactions-section">
        <div className="transactions-header">
          <h2 className="section-heading" style={{ margin: 0, border: "none" }}>
            Transactions
          </h2>
          <button
            type="button"
            className="btn btn-primary btn-sm"
            onClick={onOpenAddModal}
          >
            + Add Transaction
          </button>
        </div>
        <div className="empty-box">
          <p>No transactions found for this month.</p>
        </div>
      </div>
    );
  }

  // Filter transactions by note text (case-insensitive) and category
  const filteredTransactions = transactions.filter((tx) => {
    const matchesNote =
      !searchQuery.trim() ||
      (tx.note && tx.note.toLowerCase().includes(searchQuery.trim().toLowerCase()));
    const matchesCategory =
      selectedCategory === "all" || tx.category_id === selectedCategory;
    return matchesNote && matchesCategory;
  });

  // Group filtered transactions by day (YYYY-MM-DD), maintaining order (newest first)
  const groupedByDay: { [dateStr: string]: Transaction[] } = {};
  for (const tx of filteredTransactions) {
    if (!groupedByDay[tx.date]) {
      groupedByDay[tx.date] = [];
    }
    groupedByDay[tx.date].push(tx);
  }

  // Sorted days descending
  const sortedDays = Object.keys(groupedByDay).sort((a, b) => b.localeCompare(a));

  const formatDayHeader = (dateStr: string) => {
    const [y, m, d] = dateStr.split("-").map(Number);
    const dateObj = new Date(y, m - 1, d);
    return dateObj.toLocaleDateString("en-IN", {
      weekday: "short",
      day: "numeric",
      month: "short",
      year: "numeric",
    });
  };

  const handleDelete = async (id: string) => {
    setIsDeleting(true);
    try {
      await onDelete(id);
      setDeleteConfirmId(null);
    } finally {
      setIsDeleting(false);
    }
  };

  return (
    <div className="transactions-section">
      <div className="transactions-header">
        <h2 className="section-heading" style={{ margin: 0, border: "none" }}>
          Transactions
        </h2>
        <button
          type="button"
          className="btn btn-primary btn-sm"
          onClick={onOpenAddModal}
        >
          + Add Transaction
        </button>
      </div>

      {/* Filter Bar: search notes & category dropdown */}
      <div className="tx-filter-bar">
        <input
          type="text"
          className="tx-filter-search"
          placeholder="Search notes..."
          value={searchQuery}
          onChange={(e) => setSearchQuery(e.target.value)}
          aria-label="Search notes"
        />
        <select
          className="tx-filter-select"
          value={selectedCategory}
          onChange={(e) => setSelectedCategory(e.target.value)}
          aria-label="Filter by category"
        >
          <option value="all">All Categories</option>
          {categories.map((cat) => (
            <option key={cat.id} value={cat.id}>
              {cat.name} ({cat.type})
            </option>
          ))}
        </select>
      </div>

      {filteredTransactions.length === 0 ? (
        <div className="empty-box">
          <p>No transactions match your search or filter.</p>
        </div>
      ) : (
        <div className="tx-groups">
          {sortedDays.map((day) => {
            const dayTxList = groupedByDay[day];
            const dayExpense = dayTxList
              .filter((t) => t.type === "expense")
              .reduce((sum, t) => sum + t.amount, 0);
            const dayIncome = dayTxList
              .filter((t) => t.type === "income")
              .reduce((sum, t) => sum + t.amount, 0);

            return (
              <div key={day} className="day-group">
                <div className="day-header">
                  <span>{formatDayHeader(day)}</span>
                  <div className="day-header-totals">
                    {dayExpense > 0 && (
                      <span className="value-expense">
                        Spent: {formatPaise(dayExpense)}
                      </span>
                    )}
                    {dayIncome > 0 && (
                      <span className="value-income">
                        Income: {formatPaise(dayIncome)}
                      </span>
                    )}
                  </div>
                </div>

                <div className="tx-list">
                  {dayTxList.map((tx) => (
                    <div key={tx.id} className="tx-row">
                      <div className="tx-left">
                        <div className="category-badge">
                          <span
                            className={`category-swatch swatch-${tx.category_color_key}`}
                            aria-hidden="true"
                          />
                          <span>{tx.category_name}</span>
                        </div>
                        <span className="method-tag">{tx.payment_method}</span>
                        {tx.note && <span className="tx-note">{tx.note}</span>}
                      </div>

                      <div className="tx-right">
                        <span
                          className={`tx-amount ${
                            tx.type === "expense" ? "value-expense" : "value-income"
                          }`}
                        >
                          {tx.type === "expense" ? "-" : "+"}
                          {formatPaise(tx.amount)}
                        </span>

                        {deleteConfirmId === tx.id ? (
                          <div className="tx-actions">
                            <button
                              type="button"
                              className="btn btn-sm btn-danger"
                              onClick={() => handleDelete(tx.id)}
                              disabled={isDeleting}
                            >
                              {isDeleting ? "..." : "Confirm Delete"}
                            </button>
                            <button
                              type="button"
                              className="btn btn-sm"
                              onClick={() => setDeleteConfirmId(null)}
                              disabled={isDeleting}
                            >
                              Cancel
                            </button>
                          </div>
                        ) : (
                          <div className="tx-actions">
                            <button
                              type="button"
                              className="btn btn-sm"
                              onClick={() => onEdit(tx)}
                              title="Edit transaction"
                            >
                              Edit
                            </button>
                            <button
                              type="button"
                              className="btn btn-sm btn-danger"
                              onClick={() => setDeleteConfirmId(tx.id)}
                              title="Delete transaction"
                            >
                              Delete
                            </button>
                          </div>
                        )}
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};
