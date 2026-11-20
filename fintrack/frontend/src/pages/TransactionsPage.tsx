import React, { useEffect, useState, useMemo, useCallback } from 'react'
import type { Account, Category, Transaction } from '../types'
import { api } from '../api'
import { formatMoney, formatDateGroup, getCategoryColor } from '../utils'
import { CategoryPopover } from '../components/CategoryPopover'
import { Search, Trash2, Edit3, Check, X, AlertCircle } from 'lucide-react'

interface TransactionsPageProps {
  categories: Category[]
  accounts: Account[]
  onOpenQuickAdd: () => void
  onShowUndoToast: (message: string, undoAction: () => Promise<void>) => void
  initialFilterUncategorized?: boolean
}

export const TransactionsPage: React.FC<TransactionsPageProps> = ({
  categories,
  accounts,
  onOpenQuickAdd,
  onShowUndoToast,
  initialFilterUncategorized = false,
}) => {
  const [transactions, setTransactions] = useState<Transaction[]>([])
  const [loading, setLoading] = useState(true)
  const [searchQuery, setSearchQuery] = useState('')
  const [selectedCategory, setSelectedCategory] = useState<string>('all')
  const [selectedAccount, setSelectedAccount] = useState<string>('all')
  const [onlyNeedsCategory, setOnlyNeedsCategory] = useState(initialFilterUncategorized)

  // Editing state
  const [popoverTxn, setPopoverTxn] = useState<Transaction | null>(null)
  const [editingNoteId, setEditingNoteId] = useState<string | null>(null)
  const [editingNoteText, setEditingNoteText] = useState('')

  const fetchTransactions = useCallback(async () => {
    setLoading(true)
    try {
      const data = await api.getTransactions({ limit: 500 })
      setTransactions(data)
    } catch (err) {
      console.error('Failed to load transactions:', err)
    } finally {
      setLoading(false)
    }
  }, [])

  useEffect(() => {
    fetchTransactions()
  }, [fetchTransactions])

  // Count uncategorized transactions
  const uncategorizedCount = useMemo(() => {
    return transactions.filter((t) => !t.category_id && !t.is_transfer && t.direction === 'debit').length
  }, [transactions])

  // Filtered transactions
  const filteredTransactions = useMemo(() => {
    return transactions.filter((t) => {
      // 1. Uncategorized only toggle
      if (onlyNeedsCategory) {
        if (t.category_id !== null || t.is_transfer) return false
      }

      // 2. Category filter
      if (selectedCategory !== 'all') {
        if (selectedCategory === 'uncategorized') {
          if (t.category_id !== null) return false
        } else if (t.category_id !== selectedCategory) {
          return false
        }
      }

      // 3. Account filter
      if (selectedAccount !== 'all') {
        if (selectedAccount === 'cash') {
          const acct = accounts.find((a) => a.id === t.account_id)
          if (acct?.type !== 'cash') return false
        } else if (selectedAccount === 'bank') {
          const acct = accounts.find((a) => a.id === t.account_id)
          if (acct?.type === 'cash') return false
        } else if (t.account_id !== selectedAccount) {
          return false
        }
      }

      // 4. Search query
      if (searchQuery.trim()) {
        const q = searchQuery.toLowerCase().trim()
        const matchRaw = t.merchant_raw.toLowerCase().includes(q)
        const matchNorm = t.merchant_norm.toLowerCase().includes(q)
        const matchNote = t.notes?.toLowerCase().includes(q)
        const matchCat = t.category_name?.toLowerCase().includes(q)
        if (!matchRaw && !matchNorm && !matchNote && !matchCat) return false
      }

      return true
    })
  }, [transactions, onlyNeedsCategory, selectedCategory, selectedAccount, searchQuery, accounts])

  // Group by date (Today, Yesterday, then formatted date)
  const groupedTransactions = useMemo(() => {
    const groups: { [key: string]: { label: string; date: string; items: Transaction[] } } = {}

    for (const txn of filteredTransactions) {
      const dateKey = txn.ts.slice(0, 10)
      if (!groups[dateKey]) {
        groups[dateKey] = {
          date: dateKey,
          label: formatDateGroup(txn.ts),
          items: [],
        }
      }
      groups[dateKey].items.push(txn)
    }

    // Sort by date descending
    return Object.values(groups).sort((a, b) => b.date.localeCompare(a.date))
  }, [filteredTransactions])

  // Category change in popover
  const handleCategorySelect = async (categoryId: string | null, alwaysUse: boolean) => {
    if (!popoverTxn) return

    const txnId = popoverTxn.id
    try {
      const updated = await api.updateTransaction(txnId, {
        category_id: categoryId,
        always_categorize_merchant: alwaysUse,
      })

      // Update in local state
      setTransactions((prev) =>
        prev.map((t) => (t.id === txnId ? { ...t, ...updated } : t))
      )
    } catch (err) {
      console.error('Failed to update category:', err)
    }
  }

  // Delete transaction with undo toast
  const handleDeleteTransaction = async (txn: Transaction) => {
    // Optimistic removal
    setTransactions((prev) => prev.filter((t) => t.id !== txn.id))

    try {
      await api.deleteTransaction(txn.id)

      // Provide undo action
      onShowUndoToast(`Deleted "${txn.merchant_norm || txn.merchant_raw}"`, async () => {
        // Re-create transaction
        const restored = await api.createTransaction({
          account_id: txn.account_id,
          amount_minor: txn.amount_minor,
          currency: txn.currency,
          direction: txn.direction,
          merchant_raw: txn.merchant_raw,
          merchant_norm: txn.merchant_norm,
          category_id: txn.category_id,
          ts: txn.ts,
          source: txn.source,
          notes: txn.notes,
          is_transfer: txn.is_transfer,
        })
        setTransactions((prev) => [restored, ...prev])
      })
    } catch (err) {
      console.error('Failed to delete transaction:', err)
      // Rollback
      setTransactions((prev) => [txn, ...prev])
    }
  }

  // Save inline note
  const handleSaveNote = async (txnId: string) => {
    try {
      const updated = await api.updateTransaction(txnId, {
        notes: editingNoteText.trim() || null,
      })
      setTransactions((prev) =>
        prev.map((t) => (t.id === txnId ? { ...t, notes: updated.notes } : t))
      )
    } catch (err) {
      console.error('Failed to save note:', err)
    } finally {
      setEditingNoteId(null)
    }
  }

  return (
    <div className="transactions-page">
      <div className="page-header">
        <h1 className="page-title">Transactions</h1>
      </div>

      {/* Filter and Search Bar */}
      <div className="filters-bar">
        <div className="search-box">
          <Search size={15} className="search-icon" strokeWidth={1.5} />
          <input
            type="text"
            placeholder="Search transactions..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="search-input"
          />
          {searchQuery && (
            <button onClick={() => setSearchQuery('')} className="clear-search-btn" aria-label="Clear search">
              <X size={14} />
            </button>
          )}
        </div>

        <div className="filter-selects-row">
          {/* Category Dropdown */}
          <select
            value={selectedCategory}
            onChange={(e) => setSelectedCategory(e.target.value)}
            className="filter-select"
            aria-label="Filter by category"
          >
            <option value="all">All categories</option>
            <option value="uncategorized">Uncategorized</option>
            {categories.map((c) => (
              <option key={c.id} value={c.id}>
                {c.name}
              </option>
            ))}
          </select>

          {/* Account Filter */}
          <select
            value={selectedAccount}
            onChange={(e) => setSelectedAccount(e.target.value)}
            className="filter-select"
            aria-label="Filter by account"
          >
            <option value="all">All accounts</option>
            <option value="cash">Cash only</option>
            <option value="bank">Bank / UPI only</option>
          </select>

          {/* Needs Category Toggle */}
          <button
            onClick={() => setOnlyNeedsCategory(!onlyNeedsCategory)}
            className={`needs-cat-toggle ${onlyNeedsCategory ? 'active' : ''}`}
            aria-pressed={onlyNeedsCategory}
          >
            <AlertCircle size={14} strokeWidth={1.5} />
            <span>Needs category</span>
            <span className="count-badge tnum">{uncategorizedCount}</span>
          </button>
        </div>
      </div>

      {/* Transaction List Grouped by Day */}
      {loading ? (
        <div className="loading-placeholder">
          <div className="skeleton-row"></div>
          <div className="skeleton-row"></div>
          <div className="skeleton-row"></div>
        </div>
      ) : groupedTransactions.length === 0 ? (
        <div className="quiet-empty-state-large">
          <p>No transactions match your filters.</p>
          <button onClick={onOpenQuickAdd} className="btn-secondary">
            Add an expense with N
          </button>
        </div>
      ) : (
        <div className="transaction-groups">
          {groupedTransactions.map((group) => (
            <div key={group.date} className="day-group">
              <div className="day-header">
                <span className="day-title">{group.label}</span>
              </div>

              <div className="day-rows">
                {group.items.map((txn) => {
                  const isIncome = txn.direction === 'credit'
                  const isTransfer = txn.is_transfer
                  const dotColor = getCategoryColor(txn.category_id)
                  const isEditingThisNote = editingNoteId === txn.id

                  return (
                    <div key={txn.id} className="transaction-row">
                      <div className="txn-merchant-col">
                        <span className="txn-merchant-name">{txn.merchant_norm || txn.merchant_raw}</span>
                        {isEditingThisNote ? (
                          <div className="inline-note-edit">
                            <input
                              type="text"
                              value={editingNoteText}
                              onChange={(e) => setEditingNoteText(e.target.value)}
                              placeholder="Add a note..."
                              autoFocus
                              onKeyDown={(e) => {
                                if (e.key === 'Enter') handleSaveNote(txn.id)
                                if (e.key === 'Escape') setEditingNoteId(null)
                              }}
                              className="note-input"
                            />
                            <button onClick={() => handleSaveNote(txn.id)} className="icon-btn-confirm">
                              <Check size={14} />
                            </button>
                            <button onClick={() => setEditingNoteId(null)} className="icon-btn-cancel">
                              <X size={14} />
                            </button>
                          </div>
                        ) : txn.notes ? (
                          <span
                            className="txn-notes"
                            onClick={() => {
                              setEditingNoteId(txn.id)
                              setEditingNoteText(txn.notes || '')
                            }}
                            title="Click to edit note"
                          >
                            {txn.notes}
                          </span>
                        ) : null}
                      </div>

                      <div className="txn-meta-col">
                        {/* Account indicator */}
                        <span className="account-tag">{txn.account_name || (txn.account_id.includes('cash') ? 'Cash' : 'Bank')}</span>

                        {/* Category pill (clickable to open popover) */}
                        {isTransfer ? (
                          <span className="category-pill transfer-tag">Transfer</span>
                        ) : (
                          <button
                            type="button"
                            className={`category-pill ${!txn.category_id ? 'uncategorized' : ''}`}
                            onClick={() => setPopoverTxn(txn)}
                            title="Click to change category"
                          >
                            <span className="category-dot" style={{ backgroundColor: dotColor }} />
                            <span>{txn.category_name || 'Needs category'}</span>
                          </button>
                        )}
                      </div>

                      <div className="txn-amount-col">
                        <span className={`txn-amount tnum ${isIncome ? 'income' : 'expense'}`}>
                          {isIncome ? '+' : ''}
                          {formatMoney(txn.amount_minor)}
                        </span>
                      </div>

                      {/* Row actions */}
                      <div className="txn-actions-col">
                        {!txn.notes && !isEditingThisNote && (
                          <button
                            onClick={() => {
                              setEditingNoteId(txn.id)
                              setEditingNoteText('')
                            }}
                            className="row-action-btn"
                            title="Add note"
                            aria-label="Add note"
                          >
                            <Edit3 size={13} strokeWidth={1.5} />
                          </button>
                        )}
                        <button
                          onClick={() => handleDeleteTransaction(txn)}
                          className="row-action-btn delete"
                          title="Delete transaction"
                          aria-label="Delete transaction"
                        >
                          <Trash2 size={13} strokeWidth={1.5} />
                        </button>
                      </div>
                    </div>
                  )
                })}
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Category selector popover */}
      {popoverTxn && (
        <CategoryPopover
          transaction={popoverTxn}
          categories={categories}
          onSelectCategory={handleCategorySelect}
          onClose={() => setPopoverTxn(null)}
        />
      )}
    </div>
  )
}
